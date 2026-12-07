import {
  authenticateFamilyMember,
  generateInviteCode,
  getSessionSecret,
  normalizeInviteCode,
  sha256Hex,
  signSessionToken,
} from './auth.ts';
import { type Env, errorResponse, jsonResponse } from './types.ts';

const INVITE_TTL_MS = 24 * 60 * 60 * 1000;
const MAX_FAMILY_MEMBERS = 5;

async function readJsonBody(request: Request): Promise<Record<string, unknown> | null> {
  try {
    const data = await request.json();
    if (data && typeof data === 'object' && !Array.isArray(data)) {
      return data as Record<string, unknown>;
    }
    return null;
  } catch {
    return null;
  }
}

export async function handleCreateFamily(request: Request, env: Env): Promise<Response> {
  const body = await readJsonBody(request);
  if (!body) {
    return errorResponse('invalid_json', 'Request body must be a JSON object', 400);
  }

  const familyName = typeof body.familyName === 'string' ? body.familyName.trim() : '';
  const displayName = typeof body.displayName === 'string' ? body.displayName.trim() : '';

  if (!familyName || !displayName) {
    return errorResponse(
      'validation_error',
      'familyName and displayName are required',
      400,
    );
  }
  if (familyName.length > 60 || displayName.length > 60) {
    return errorResponse(
      'validation_error',
      'familyName and displayName must be at most 60 characters',
      400,
    );
  }

  const now = Date.now();
  const familyId = crypto.randomUUID();
  const memberId = crypto.randomUUID();
  const inviteCode = generateInviteCode(8);
  const inviteCodeHash = await sha256Hex(inviteCode);
  const inviteExpiresAt = now + INVITE_TTL_MS;

  const sessionToken = await signSessionToken(
    { familyId, memberId, issuedAt: now },
    getSessionSecret(env),
  );
  const tokenHash = await sha256Hex(sessionToken);

  await env.DB.batch([
    env.DB.prepare(
      `INSERT INTO families (id, name, invite_code_hash, invite_expires_at, created_at)
       VALUES (?, ?, ?, ?, ?)`,
    ).bind(familyId, familyName, inviteCodeHash, inviteExpiresAt, now),
    env.DB.prepare(
      `INSERT INTO family_members (id, family_id, display_name, token_hash, joined_at, left_at)
       VALUES (?, ?, ?, ?, ?, NULL)`,
    ).bind(memberId, familyId, displayName, tokenHash, now),
  ]);

  return jsonResponse(
    {
      familyId,
      familyName,
      memberId,
      displayName,
      sessionToken,
      inviteCode,
      inviteExpiresAt,
    },
    201,
  );
}

export async function handleJoinFamily(request: Request, env: Env): Promise<Response> {
  const body = await readJsonBody(request);
  if (!body) {
    return errorResponse('invalid_json', 'Request body must be a JSON object', 400);
  }

  const rawCode = typeof body.inviteCode === 'string' ? body.inviteCode : '';
  const inviteCode = normalizeInviteCode(rawCode);
  const displayName = typeof body.displayName === 'string' ? body.displayName.trim() : '';

  if (!inviteCode || !displayName) {
    return errorResponse(
      'validation_error',
      'inviteCode and displayName are required',
      400,
    );
  }
  if (displayName.length > 60) {
    return errorResponse(
      'validation_error',
      'displayName must be at most 60 characters',
      400,
    );
  }

  const inviteCodeHash = await sha256Hex(inviteCode);
  const family = await env.DB.prepare(
    `SELECT id, name, invite_expires_at
     FROM families
     WHERE invite_code_hash = ?`,
  )
    .bind(inviteCodeHash)
    .first<{ id: string; name: string; invite_expires_at: number }>();

  if (!family) {
    return errorResponse('invalid_invite', 'Invite code not found', 404);
  }

  const now = Date.now();
  if (family.invite_expires_at <= now) {
    return errorResponse('invite_expired', 'Invite code has expired', 410);
  }

  const memberId = crypto.randomUUID();
  const sessionToken = await signSessionToken(
    { familyId: family.id, memberId, issuedAt: now },
    getSessionSecret(env),
  );
  const tokenHash = await sha256Hex(sessionToken);

  const insertResult = await env.DB.prepare(
    `INSERT INTO family_members (id, family_id, display_name, token_hash, joined_at, left_at)
     SELECT ?, ?, ?, ?, ?, NULL
     WHERE (
       SELECT COUNT(*)
       FROM family_members
       WHERE family_id = ? AND left_at IS NULL
     ) < ?`,
  )
    .bind(memberId, family.id, displayName, tokenHash, now, family.id, MAX_FAMILY_MEMBERS)
    .run();

  if (!insertResult.meta?.changes || insertResult.meta.changes === 0) {
    return errorResponse(
      'family_full',
      'Family has reached the maximum of 5 active members',
      409,
    );
  }

  return jsonResponse({
    familyId: family.id,
    familyName: family.name,
    memberId,
    displayName,
    sessionToken,
  });
}

export async function handleRotateInvite(
  request: Request,
  env: Env,
  familyId: string,
): Promise<Response> {
  const authResult = await authenticateFamilyMember(request, env, familyId);
  if (!authResult.ok) return authResult.response;

  const now = Date.now();
  const inviteCode = generateInviteCode(8);
  const inviteCodeHash = await sha256Hex(inviteCode);
  const inviteExpiresAt = now + INVITE_TTL_MS;

  await env.DB.prepare(
    `UPDATE families
     SET invite_code_hash = ?, invite_expires_at = ?
     WHERE id = ?`,
  )
    .bind(inviteCodeHash, inviteExpiresAt, familyId)
    .run();

  return jsonResponse({
    inviteCode,
    inviteExpiresAt,
  });
}

export async function handleLeaveFamily(
  request: Request,
  env: Env,
  familyId: string,
): Promise<Response> {
  const authResult = await authenticateFamilyMember(request, env, familyId);
  if (!authResult.ok) return authResult.response;

  const now = Date.now();
  await env.DB.prepare(
    `UPDATE family_members
     SET left_at = ?
     WHERE id = ? AND family_id = ? AND left_at IS NULL`,
  )
    .bind(now, authResult.auth.memberId, familyId)
    .run();

  const countRow = await env.DB.prepare(
    `SELECT COUNT(*) AS cnt
     FROM family_members
     WHERE family_id = ? AND left_at IS NULL`,
  )
    .bind(familyId)
    .first<{ cnt: number }>();

  return jsonResponse({
    familyId,
    memberId: authResult.auth.memberId,
    remainingMembersCount: countRow?.cnt ?? 0,
  });
}


export async function handleListMembers(
  request: Request,
  env: Env,
  familyId: string,
): Promise<Response> {
  const authResult = await authenticateFamilyMember(request, env, familyId);
  if (!authResult.ok) return authResult.response;

  const result = await env.DB.prepare(
    `SELECT id, display_name, joined_at, left_at
     FROM family_members
     WHERE family_id = ?
     ORDER BY joined_at ASC`,
  )
    .bind(familyId)
    .all<{
      id: string;
      display_name: string;
      joined_at: number;
      left_at: number | null;
    }>();

  const allRows = result.results ?? [];
  const creatorRow = allRows[0] ?? null;
  const creatorMemberId = creatorRow?.id ?? null;
  const creatorName = creatorRow?.display_name ?? null;

  const members = allRows
    .filter((row) => row.left_at == null)
    .map((row) => ({
      memberId: row.id,
      displayName: row.display_name,
      joinedAt: row.joined_at,
      isCreator: row.id === creatorMemberId,
    }));

  return jsonResponse({
    familyId,
    creatorMemberId,
    creatorName,
    members,
  });
}

export async function handleRemoveMember(
  request: Request,
  env: Env,
  familyId: string,
  targetMemberId: string,
): Promise<Response> {
  const authResult = await authenticateFamilyMember(request, env, familyId);
  if (!authResult.ok) return authResult.response;

  if (targetMemberId === authResult.auth.memberId) {
    return errorResponse(
      'cannot_remove_self',
      'Use /leave to leave the family',
      400,
    );
  }

  const creatorRow = await env.DB.prepare(
    `SELECT id
     FROM family_members
     WHERE family_id = ?
     ORDER BY joined_at ASC
     LIMIT 1`,
  )
    .bind(familyId)
    .first<{ id: string }>();

  if (creatorRow && targetMemberId === creatorRow.id) {
    return errorResponse(
      'cannot_remove_creator',
      'The family creator cannot be removed',
      403,
    );
  }

  const now = Date.now();
  const updateResult = await env.DB.prepare(
    `UPDATE family_members
     SET left_at = ?
     WHERE id = ? AND family_id = ? AND left_at IS NULL`,
  )
    .bind(now, targetMemberId, familyId)
    .run();

  if (!updateResult.meta?.changes || updateResult.meta.changes === 0) {
    return errorResponse('member_not_found', 'Active member not found', 404);
  }

  const remainingRow = await env.DB.prepare(
    `SELECT COUNT(*) AS cnt
     FROM family_members
     WHERE family_id = ? AND left_at IS NULL`,
  )
    .bind(familyId)
    .first<{ cnt: number }>();

  return jsonResponse({
    familyId,
    removedMemberId: targetMemberId,
    remainingMembersCount: remainingRow?.cnt ?? 0,
  });
}
