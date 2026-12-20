import { trackDailyRequest } from './alerts.ts';
import { runDailyBackup } from './backup.ts';
import {
  handleCreateFamily,
  handleJoinFamily,
  handleLeaveFamily,
  handleListMembers,
  handleRemoveMember,
  handleRotateInvite,
} from './families.ts';
import { handleGetPhoto, handleUploadPhoto } from './photos.ts';
import { checkRateLimit } from './rate_limit.ts';
import { handleSyncFamily } from './sync.ts';
import { type Env, errorResponse, jsonResponse } from './types.ts';

export async function handleRequest(request: Request, env: Env): Promise<Response> {
  const url = new URL(request.url);
  const path = url.pathname;
  const method = request.method.toUpperCase();

  if (method === 'GET' && path === '/health') {
    return jsonResponse({ ok: true });
  }

  if (method === 'POST' && path === '/v1/families') {
    const rl = checkRateLimit(request, 'create_family', 5, 60_000);
    if (!rl.allowed) {
      const res = errorResponse('rate_limited', 'Too many requests, please try again later', 429);
      res.headers.set('Retry-After', String(rl.retryAfterSec));
      return res;
    }
    return handleCreateFamily(request, env);
  }

  if (method === 'POST' && path === '/v1/families/join') {
    const rl = checkRateLimit(request, 'join_family', 10, 60_000);
    if (!rl.allowed) {
      const res = errorResponse('rate_limited', 'Too many requests, please try again later', 429);
      res.headers.set('Retry-After', String(rl.retryAfterSec));
      return res;
    }
    return handleJoinFamily(request, env);
  }

  const rotateMatch = path.match(/^\/v1\/families\/([^/]+)\/invite\/rotate$/);
  if (method === 'POST' && rotateMatch) {
    return handleRotateInvite(request, env, decodeURIComponent(rotateMatch[1]));
  }

  const leaveMatch = path.match(/^\/v1\/families\/([^/]+)\/leave$/);
  if (method === 'POST' && leaveMatch) {
    return handleLeaveFamily(request, env, decodeURIComponent(leaveMatch[1]));
  }

  const membersMatch = path.match(/^\/v1\/families\/([^/]+)\/members$/);
  if (method === 'GET' && membersMatch) {
    return handleListMembers(request, env, decodeURIComponent(membersMatch[1]));
  }

  const removeMemberMatch = path.match(/^\/v1\/families\/([^/]+)\/members\/([^/]+)$/);
  if (method === 'DELETE' && removeMemberMatch) {
    return handleRemoveMember(
      request,
      env,
      decodeURIComponent(removeMemberMatch[1]),
      decodeURIComponent(removeMemberMatch[2]),
    );
  }

  const syncMatch = path.match(/^\/v1\/families\/([^/]+)\/sync$/);
  if (method === 'POST' && syncMatch) {
    return handleSyncFamily(request, env, decodeURIComponent(syncMatch[1]));
  }

  const uploadPhotoMatch = path.match(/^\/v1\/families\/([^/]+)\/photos\/([^/]+)$/);
  if (method === 'PUT' && uploadPhotoMatch) {
    return handleUploadPhoto(
      request,
      env,
      decodeURIComponent(uploadPhotoMatch[1]),
      decodeURIComponent(uploadPhotoMatch[2]),
    );
  }

  const getPhotoMatch = path.match(/^\/v1\/photos\/([^/]+)\/([^/]+)\/([^/]+)\/([^/]+)$/);
  if (method === 'GET' && getPhotoMatch) {
    return handleGetPhoto(
      env,
      decodeURIComponent(getPhotoMatch[1]),
      decodeURIComponent(getPhotoMatch[2]),
      decodeURIComponent(getPhotoMatch[3]),
      decodeURIComponent(getPhotoMatch[4]),
    );
  }

  return errorResponse('not_found', `Route not found: ${method} ${path}`, 404);
}

export default {
  async fetch(
    request: Request,
    env: Env,
    ctx?: { waitUntil(promise: Promise<unknown>): void },
  ): Promise<Response> {
    try {
      const response = await handleRequest(request, env);
      const trackPromise = trackDailyRequest(env, { reads: 2, writes: 1 });
      if (ctx) {
        ctx.waitUntil(trackPromise);
      } else {
        await trackPromise;
      }
      return response;
    } catch (err) {
      console.error(
        JSON.stringify({
          event: 'unhandled_worker_error',
          message: err instanceof Error ? err.message : String(err),
        }),
      );
      return errorResponse('internal_error', 'Internal server error', 500);
    }
  },
  async scheduled(
    _event: unknown,
    env: Env,
    ctx: { waitUntil(promise: Promise<unknown>): void },
  ): Promise<void> {
    ctx.waitUntil(runDailyBackup(env));
  },
};
