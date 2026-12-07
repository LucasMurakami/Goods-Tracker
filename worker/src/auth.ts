import { type AuthContext, type Env, errorResponse } from './types.ts';

const INVITE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const DEFAULT_DEV_SECRET = 'dispensa-livre-dev-secret-change-in-prod';

const encoder = new TextEncoder();
const decoder = new TextDecoder();

export function getSessionSecret(env: Env): string {
  if (env.SESSION_SECRET && env.SESSION_SECRET.length > 0) {
    return env.SESSION_SECRET;
  }
  if (env.AUTH_SECRET && env.AUTH_SECRET.length > 0) {
    return env.AUTH_SECRET;
  }
  return DEFAULT_DEV_SECRET;
}

export async function sha256Hex(input: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', encoder.encode(input));
  const bytes = new Uint8Array(digest);
  let hex = '';
  for (let i = 0; i < bytes.length; i++) {
    hex += bytes[i].toString(16).padStart(2, '0');
  }
  return hex;
}

export function generateInviteCode(length = 8): string {
  const randomBytes = new Uint8Array(length);
  crypto.getRandomValues(randomBytes);
  let code = '';
  for (let i = 0; i < length; i++) {
    code += INVITE_ALPHABET[randomBytes[i] % INVITE_ALPHABET.length];
  }
  return code;
}

export function normalizeInviteCode(code: string): string {
  return code.trim().toUpperCase().replace(/[\s-]+/g, '');
}

function toBase64Url(bytes: Uint8Array): string {
  let binary = '';
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
}

function fromBase64Url(str: string): Uint8Array | null {
  try {
    const padded = str.replace(/-/g, '+').replace(/_/g, '/') + '='.repeat((4 - (str.length % 4)) % 4);
    const binary = atob(padded);
    const bytes = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i++) {
      bytes[i] = binary.charCodeAt(i);
    }
    return bytes;
  } catch {
    return null;
  }
}

async function importHmacKey(secret: string): Promise<CryptoKey> {
  return crypto.subtle.importKey(
    'raw',
    encoder.encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign', 'verify'],
  );
}

export interface SessionTokenPayload {
  familyId: string;
  memberId: string;
  issuedAt: number;
}

export async function signSessionToken(
  payload: SessionTokenPayload,
  secret: string,
): Promise<string> {
  const payloadB64 = toBase64Url(encoder.encode(JSON.stringify(payload)));
  const key = await importHmacKey(secret);
  const sigBuffer = await crypto.subtle.sign('HMAC', key, encoder.encode(payloadB64));
  const sigB64 = toBase64Url(new Uint8Array(sigBuffer));
  return `${payloadB64}.${sigB64}`;
}

export async function verifySessionToken(
  token: string,
  secret: string,
): Promise<SessionTokenPayload | null> {
  const dotIdx = token.indexOf('.');
  if (dotIdx <= 0 || dotIdx === token.length - 1) return null;

  const payloadB64 = token.slice(0, dotIdx);
  const sigB64 = token.slice(dotIdx + 1);
  const sigBytes = fromBase64Url(sigB64);
  if (!sigBytes) return null;

  const key = await importHmacKey(secret);
  const valid = await crypto.subtle.verify(
    'HMAC',
    key,
    sigBytes,
    encoder.encode(payloadB64),
  );
  if (!valid) return null;

  const payloadBytes = fromBase64Url(payloadB64);
  if (!payloadBytes) return null;

  try {
    const parsed = JSON.parse(decoder.decode(payloadBytes)) as Partial<SessionTokenPayload>;
    if (
      typeof parsed.familyId === 'string' &&
      typeof parsed.memberId === 'string' &&
      typeof parsed.issuedAt === 'number'
    ) {
      return parsed as SessionTokenPayload;
    }
    return null;
  } catch {
    return null;
  }
}

export async function authenticateFamilyMember(
  request: Request,
  env: Env,
  expectedFamilyId: string,
): Promise<{ ok: true; auth: AuthContext } | { ok: false; response: Response }> {
  const authHeader = request.headers.get('Authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return { ok: false, response: errorResponse('unauthorized', 'Missing Bearer token', 401) };
  }

  const token = authHeader.slice('Bearer '.length).trim();
  if (!token) {
    return { ok: false, response: errorResponse('unauthorized', 'Empty Bearer token', 401) };
  }

  const primarySecret = getSessionSecret(env);
  let payload = await verifySessionToken(token, primarySecret);
  if (!payload && primarySecret !== DEFAULT_DEV_SECRET) {
    payload = await verifySessionToken(token, DEFAULT_DEV_SECRET);
  }
  if (!payload) {
    return { ok: false, response: errorResponse('unauthorized', 'Invalid session token', 401) };
  }

  if (payload.familyId !== expectedFamilyId) {
    return { ok: false, response: errorResponse('forbidden', 'Token does not belong to this family', 403) };
  }

  const tokenHash = await sha256Hex(token);
  const member = await env.DB.prepare(
    `SELECT id, family_id, display_name
     FROM family_members
     WHERE id = ? AND family_id = ? AND token_hash = ? AND left_at IS NULL`,
  )
    .bind(payload.memberId, expectedFamilyId, tokenHash)
    .first<{ id: string; family_id: string; display_name: string }>();

  if (!member) {
    return {
      ok: false,
      response: errorResponse('forbidden', 'Member is not active in this family', 403),
    };
  }

  return {
    ok: true,
    auth: {
      familyId: member.family_id,
      memberId: member.id,
      displayName: member.display_name,
    },
  };
}
