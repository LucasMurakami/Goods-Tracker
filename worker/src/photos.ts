import { checkUploadQuota, recordR2Operation } from './alerts.ts';
import { authenticateFamilyMember, getSessionSecret } from './auth.ts';
import { type Env, errorResponse, jsonResponse } from './types.ts';

export const MAX_PHOTO_BYTES = 300 * 1024; // 300 KB
const ALLOWED_TYPES = new Set(['image/jpeg', 'image/png', 'image/webp']);
const encoder = new TextEncoder();

async function signPhotoPath(
  familyId: string,
  productSyncId: string,
  version: string,
  secret: string,
): Promise<string> {
  const key = await crypto.subtle.importKey(
    'raw',
    encoder.encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const msg = `${familyId}:${productSyncId}:${version}`;
  const sig = await crypto.subtle.sign('HMAC', key, encoder.encode(msg));
  const bytes = new Uint8Array(sig);
  let hex = '';
  for (let i = 0; i < 16; i++) {
    hex += bytes[i].toString(16).padStart(2, '0');
  }
  return hex;
}

export async function handleUploadPhoto(
  request: Request,
  env: Env,
  familyId: string,
  productSyncId: string,
): Promise<Response> {
  const authResult = await authenticateFamilyMember(request, env, familyId);
  if (!authResult.ok) return authResult.response;

  if (!env.STORAGE) {
    return errorResponse('storage_unavailable', 'R2 storage is not configured', 503);
  }

  const contentType = (request.headers.get('Content-Type') ?? 'image/jpeg')
    .split(';')[0]
    .trim()
    .toLowerCase();
  if (!ALLOWED_TYPES.has(contentType)) {
    return errorResponse('invalid_content_type', 'Only JPEG, PNG, and WebP are allowed', 400);
  }

  const buf = await request.arrayBuffer();
  if (buf.byteLength === 0) {
    return errorResponse('empty_body', 'Photo body cannot be empty', 400);
  }
  if (buf.byteLength > MAX_PHOTO_BYTES) {
    return errorResponse(
      'payload_too_large',
      `Photo must be at most ${MAX_PHOTO_BYTES} bytes`,
      413,
    );
  }

  const quota = await checkUploadQuota(env, buf.byteLength);
  if (quota.blocked) {
    return errorResponse('quota_guard_limit', quota.reason ?? 'Quota guard limit reached', 507);
  }

  const key = `photos/${familyId}/${productSyncId}`;
  await env.STORAGE.put(key, buf, { httpMetadata: { contentType } });

  const now = Date.now();
  await recordR2Operation(env, {
    classA: 1,
    putKey: key,
    putSize: buf.byteLength,
    nowMs: now,
  });

  const version = String(now);
  const sig = await signPhotoPath(familyId, productSyncId, version, getSessionSecret(env));
  const origin = new URL(request.url).origin;
  const imageUrl = `${origin}/v1/photos/${encodeURIComponent(familyId)}/${encodeURIComponent(productSyncId)}/${version}/${sig}`;

  await env.DB.prepare(
    `UPDATE sync_products
     SET image_url = ?, server_updated_at = MAX(?, server_updated_at + 1)
     WHERE sync_id = ? AND family_id = ?`,
  )
    .bind(imageUrl, now, productSyncId, familyId)
    .run();

  return jsonResponse({
    imageUrl,
    sizeBytes: buf.byteLength,
  });
}

export async function handleGetPhoto(
  env: Env,
  familyId: string,
  productSyncId: string,
  version: string,
  sig: string,
): Promise<Response> {
  if (!env.STORAGE) {
    return errorResponse('storage_unavailable', 'R2 storage is not configured', 503);
  }

  const expectedSig = await signPhotoPath(familyId, productSyncId, version, getSessionSecret(env));
  if (sig !== expectedSig) {
    return errorResponse('forbidden', 'Invalid photo signature', 403);
  }

  const key = `photos/${familyId}/${productSyncId}`;
  const obj = await env.STORAGE.get(key);
  if (!obj) {
    return errorResponse('not_found', 'Photo not found', 404);
  }

  await recordR2Operation(env, { classB: 1 });

  const body = await obj.arrayBuffer();
  return new Response(body, {
    status: 200,
    headers: {
      'Content-Type': obj.httpMetadata?.contentType ?? 'image/jpeg',
      'Cache-Control': 'public, max-age=31536000, immutable',
    },
  });
}
