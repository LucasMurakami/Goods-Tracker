import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

import { trackDailyRequest } from '../src/alerts.ts';
import { runDailyBackup } from '../src/backup.ts';
import { handleRequest } from '../src/index.ts';
import { resetRateLimitsForTest } from '../src/rate_limit.ts';
import type {
  D1Database,
  D1ExecResult,
  D1PreparedStatement,
  D1Result,
  Env,
  R2BucketLike,
  R2ObjectBodyLike,
} from '../src/types.ts';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const MIGRATION_PATH = path.resolve(__dirname, '../migrations/0001_init.sql');
const MIGRATION_0002_PATH = path.resolve(__dirname, '../migrations/0002_storage_and_backups.sql');
const MIGRATION_0003_PATH = path.resolve(__dirname, '../migrations/0003_daily_usage.sql');

class MemoryR2Bucket implements R2BucketLike {
  readonly objects = new Map<string, { bytes: Uint8Array; contentType?: string }>();
  throwOnPut = false;

  async put(
    key: string,
    value: ArrayBuffer | Uint8Array | string | ReadableStream<Uint8Array>,
    options?: { httpMetadata?: { contentType?: string } },
  ): Promise<void> {
    if (this.throwOnPut) {
      throw new Error('Simulated R2 outage');
    }
    let bytes: Uint8Array;
    if (value instanceof Uint8Array) {
      bytes = value;
    } else if (value instanceof ArrayBuffer) {
      bytes = new Uint8Array(value);
    } else if (typeof value === 'string') {
      bytes = new TextEncoder().encode(value);
    } else {
      bytes = new Uint8Array(await new Response(value).arrayBuffer());
    }
    this.objects.set(key, { bytes, contentType: options?.httpMetadata?.contentType });
  }

  async get(key: string): Promise<R2ObjectBodyLike | null> {
    const entry = this.objects.get(key);
    if (!entry) return null;
    const bytes = entry.bytes;
    return {
      body: null,
      size: bytes.byteLength,
      httpMetadata: { contentType: entry.contentType },
      async arrayBuffer() {
        return bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength);
      },
    };
  }

  async delete(keys: string | string[]): Promise<void> {
    const list = Array.isArray(keys) ? keys : [keys];
    for (const k of list) {
      this.objects.delete(k);
    }
  }

  async list(options?: { prefix?: string }): Promise<{
    objects: Array<{ key: string; size: number }>;
    truncated: boolean;
  }> {
    const prefix = options?.prefix ?? '';
    const objects: Array<{ key: string; size: number }> = [];
    for (const [key, entry] of this.objects.entries()) {
      if (key.startsWith(prefix)) {
        objects.push({ key, size: entry.bytes.byteLength });
      }
    }
    return { objects, truncated: false };
  }
}

class SqliteD1Adapter implements D1Database {
  readonly db: DatabaseSync;

  constructor() {
    this.db = new DatabaseSync(':memory:');
    this.db.exec('PRAGMA foreign_keys = ON;');
  }

  prepare(query: string): D1PreparedStatement {
    return new SqliteD1PreparedStatement(this.db, query, []);
  }

  async batch<T = Record<string, unknown>>(
    statements: D1PreparedStatement[],
  ): Promise<D1Result<T>[]> {
    this.db.exec('BEGIN');
    try {
      const results: D1Result<T>[] = [];
      for (const stmt of statements) {
        results.push(await stmt.run<T>());
      }
      this.db.exec('COMMIT');
      return results;
    } catch (err) {
      this.db.exec('ROLLBACK');
      throw err;
    }
  }

  async exec(query: string): Promise<D1ExecResult> {
    const start = Date.now();
    this.db.exec(query);
    return { count: 1, duration: Date.now() - start };
  }
}

class SqliteD1PreparedStatement implements D1PreparedStatement {
  private readonly db: DatabaseSync;
  private readonly query: string;
  private readonly params: unknown[];

  constructor(db: DatabaseSync, query: string, params: unknown[]) {
    this.db = db;
    this.query = query;
    this.params = params;
  }

  bind(...values: unknown[]): D1PreparedStatement {
    return new SqliteD1PreparedStatement(this.db, this.query, values);
  }

  async first<T = Record<string, unknown>>(colName?: string): Promise<T | null> {
    const stmt = this.db.prepare(this.query);
    const row = stmt.get(...(this.params as never[])) as Record<string, unknown> | undefined;
    if (!row) return null;
    if (colName) {
      return (row[colName] as T) ?? null;
    }
    return row as T;
  }

  async run<T = Record<string, unknown>>(): Promise<D1Result<T>> {
    const stmt = this.db.prepare(this.query);
    const info = stmt.run(...(this.params as never[]));
    return {
      results: [],
      success: true,
      meta: {
        changes: Number(info.changes),
        last_row_id: Number(info.lastInsertRowid),
      },
    };
  }

  async all<T = Record<string, unknown>>(): Promise<D1Result<T>> {
    const stmt = this.db.prepare(this.query);
    const rows = stmt.all(...(this.params as never[])) as T[];
    return {
      results: rows,
      success: true,
      meta: {
        changes: 0,
      },
    };
  }
}

function createTestEnv(): { env: Env; adapter: SqliteD1Adapter; r2: MemoryR2Bucket } {
  resetRateLimitsForTest();
  const adapter = new SqliteD1Adapter();
  const r2 = new MemoryR2Bucket();
  adapter.db.exec(fs.readFileSync(MIGRATION_PATH, 'utf8'));
  adapter.db.exec(fs.readFileSync(MIGRATION_0002_PATH, 'utf8'));
  adapter.db.exec(fs.readFileSync(MIGRATION_0003_PATH, 'utf8'));
  const env: Env = {
    DB: adapter,
    STORAGE: r2,
    SESSION_SECRET: 'test-secret-for-unit-tests',
  };
  return { env, adapter, r2 };
}

async function apiJson(
  env: Env,
  method: string,
  urlPath: string,
  body?: unknown,
  token?: string,
): Promise<{ status: number; data: Record<string, unknown> }> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
  };
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }
  const req = new Request(`https://worker.test${urlPath}`, {
    method,
    headers,
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  const res = await handleRequest(req, env);
  const data = (await res.json()) as Record<string, unknown>;
  return { status: res.status, data };
}

test('0001_init.sql pull queries use composite indexes (no full table scan)', () => {
  const { adapter } = createTestEnv();

  const queries = [
    {
      index: 'idx_sync_products_pull',
      sql: 'EXPLAIN QUERY PLAN SELECT * FROM sync_products WHERE family_id = ? AND server_updated_at > ? ORDER BY server_updated_at ASC',
    },
    {
      index: 'idx_sync_items_pull',
      sql: 'EXPLAIN QUERY PLAN SELECT * FROM sync_pantry_items WHERE family_id = ? AND server_updated_at > ? ORDER BY server_updated_at ASC',
    },
    {
      index: 'idx_sync_events_pull',
      sql: 'EXPLAIN QUERY PLAN SELECT * FROM sync_consumption_events WHERE family_id = ? AND server_updated_at > ? ORDER BY server_updated_at ASC',
    },
  ];

  for (const q of queries) {
    const rows = adapter.db.prepare(q.sql).all('fam-1', 0) as Array<{ detail: string }>;
    const plan = rows.map((r) => r.detail).join(' | ');
    assert.match(plan, new RegExp(q.index), `Expected ${q.index} in plan: ${plan}`);
    assert.doesNotMatch(plan, /SCAN\s+sync_/i, `Unexpected full table scan in plan: ${plan}`);
  }
});

test('create, join up to 5 members (6th -> 409), rotate invite, expired invite (410), auth (401/403), leave', async () => {
  const { env, adapter } = createTestEnv();

  // 1. Create family (member 1)
  const createRes = await apiJson(env, 'POST', '/v1/families', {
    familyName: 'Casa Silva',
    displayName: 'Maria',
  });
  assert.equal(createRes.status, 201);
  const familyId = createRes.data.familyId as string;
  const ownerToken = createRes.data.sessionToken as string;
  const inviteCode = createRes.data.inviteCode as string;
  assert.equal(inviteCode.length, 8);
  assert.doesNotMatch(inviteCode, /[0O1I]/);

  // 2. Unauthorized access checks
  const noAuth = await apiJson(env, 'POST', `/v1/families/${familyId}/sync`, {
    cursor: 0,
    mutations: [],
  });
  assert.equal(noAuth.status, 401);

  const wrongFamily = await apiJson(
    env,
    'POST',
    '/v1/families/other-family-id/sync',
    { cursor: 0, mutations: [] },
    ownerToken,
  );
  assert.equal(wrongFamily.status, 403);

  // 3. Join members 2..5
  const memberTokens: string[] = [ownerToken];
  for (let i = 2; i <= 5; i++) {
    const joinRes = await apiJson(env, 'POST', '/v1/families/join', {
      inviteCode,
      displayName: `Membro ${i}`,
    });
    assert.equal(joinRes.status, 200);
    memberTokens.push(joinRes.data.sessionToken as string);
  }

  // 4. 6th member rejected with 409 Conflict
  const sixthRes = await apiJson(env, 'POST', '/v1/families/join', {
    inviteCode,
    displayName: 'Membro 6',
  });
  assert.equal(sixthRes.status, 409);
  assert.equal(sixthRes.data.error, 'family_full');

  // 5. Rotate invite invalidates old code
  const rotateRes = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/invite/rotate`,
    {},
    ownerToken,
  );
  assert.equal(rotateRes.status, 200);
  const newInviteCode = rotateRes.data.inviteCode as string;
  assert.notEqual(newInviteCode, inviteCode);

  const oldCodeRes = await apiJson(env, 'POST', '/v1/families/join', {
    inviteCode,
    displayName: 'Alguem',
  });
  assert.equal(oldCodeRes.status, 404);

  // 6. Expired invite returns 410 Gone
  adapter.db
    .prepare('UPDATE families SET invite_expires_at = ? WHERE id = ?')
    .run(Date.now() - 1000, familyId);
  const expiredRes = await apiJson(env, 'POST', '/v1/families/join', {
    inviteCode: newInviteCode,
    displayName: 'Atrasado',
  });
  assert.equal(expiredRes.status, 410);
  assert.equal(expiredRes.data.error, 'invite_expired');

  // 7. Leave family returns remainingMembersCount and revokes token
  for (let i = 0; i < memberTokens.length; i++) {
    const leaveRes = await apiJson(
      env,
      'POST',
      `/v1/families/${familyId}/leave`,
      {},
      memberTokens[i],
    );
    assert.equal(leaveRes.status, 200);
    assert.equal(leaveRes.data.remainingMembersCount, memberTokens.length - 1 - i);
  }

  const afterLeave = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    { cursor: 0, mutations: [] },
    ownerToken,
  );
  assert.equal(afterLeave.status, 403);
});

test('sync: field-level merge, edit-wins-over-delete, and tombstone restore', async () => {
  const { env } = createTestEnv();

  const createRes = await apiJson(env, 'POST', '/v1/families', {
    familyName: 'Familia Merge',
    displayName: 'Ana',
  });
  const familyId = createRes.data.familyId as string;
  const tokenA = createRes.data.sessionToken as string;
  const inviteCode = createRes.data.inviteCode as string;

  const joinRes = await apiJson(env, 'POST', '/v1/families/join', {
    inviteCode,
    displayName: 'Bruno',
  });
  const tokenB = joinRes.data.sessionToken as string;

  const productSyncId = 'prod-milk-1';
  const itemSyncId = 'item-milk-1';

  // Member A creates product + item at t=1000
  const pushA1 = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    {
      cursor: 0,
      mutations: [
        {
          mutationId: 'm1',
          entityType: 'product',
          entitySyncId: productSyncId,
          op: 'upsert',
          clientTs: 1000,
          payload: {
            barcode: '7891000100103',
            name: 'Leite Integral',
            categoryKey: 'dairy',
            source: 'manual',
          },
        },
        {
          mutationId: 'm2',
          entityType: 'pantry_item',
          entitySyncId: itemSyncId,
          op: 'upsert',
          clientTs: 1000,
          payload: {
            productSyncId,
            quantity: 2,
            expirationDate: 1700000000000,
            location: 'fridge',
            status: 'active',
            addedAt: 1000,
          },
        },
      ],
    },
    tokenA,
  );
  assert.equal(pushA1.status, 200);
  assert.deepEqual(pushA1.data.appliedIds, ['m1', 'm2']);

  // Member A edits expirationDate at t=2000; Member B edits quantity & location at t=2500
  await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    {
      cursor: 0,
      mutations: [
        {
          mutationId: 'm3',
          entityType: 'pantry_item',
          entitySyncId: itemSyncId,
          op: 'upsert',
          clientTs: 2000,
          payload: {
            expirationDate: 1750000000000,
            fieldTs: { expirationDate: 2000 },
          },
        },
      ],
    },
    tokenA,
  );

  const pushB1 = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    {
      cursor: 0,
      mutations: [
        {
          mutationId: 'm4',
          entityType: 'pantry_item',
          entitySyncId: itemSyncId,
          op: 'upsert',
          clientTs: 2500,
          payload: {
            quantity: 5,
            location: 'pantry',
            fieldTs: { quantity: 2500, location: 2500 },
          },
        },
      ],
    },
    tokenB,
  );
  assert.equal(pushB1.status, 200);
  const itemsAfterMerge = pushB1.data.items as Array<Record<string, unknown>>;
  assert.equal(itemsAfterMerge.length, 1);
  assert.equal(itemsAfterMerge[0].expirationDate, 1750000000000);
  assert.equal(itemsAfterMerge[0].quantity, 5);
  assert.equal(itemsAfterMerge[0].location, 'pantry');

  // Edit-wins-over-delete: Member B sends stale delete at t=2200 (< 2500 active edit)
  const staleDelete = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    {
      cursor: 0,
      mutations: [
        {
          mutationId: 'm5',
          entityType: 'pantry_item',
          entitySyncId: itemSyncId,
          op: 'delete',
          clientTs: 2200,
          payload: { deletedAt: 2200 },
        },
      ],
    },
    tokenB,
  );
  assert.equal(staleDelete.status, 200);
  const itemsAfterStaleDelete = staleDelete.data.items as Array<Record<string, unknown>>;
  assert.equal(itemsAfterStaleDelete[0].deletedAt, null);
  assert.equal(itemsAfterStaleDelete[0].status, 'active');

  // Newer delete at t=3000 succeeds
  const validDelete = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    {
      cursor: 0,
      mutations: [
        {
          mutationId: 'm6',
          entityType: 'pantry_item',
          entitySyncId: itemSyncId,
          op: 'delete',
          clientTs: 3000,
          payload: { deletedAt: 3000 },
        },
      ],
    },
    tokenB,
  );
  assert.equal(validDelete.status, 200);
  const itemsAfterDelete = validDelete.data.items as Array<Record<string, unknown>>;
  assert.equal(itemsAfterDelete[0].deletedAt, 3000);

  // Tombstone restore (Undo) at t=3500
  const restoreRes = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    {
      cursor: 0,
      mutations: [
        {
          mutationId: 'm7',
          entityType: 'pantry_item',
          entitySyncId: itemSyncId,
          op: 'upsert',
          clientTs: 3500,
          payload: {
            deletedAt: null,
            status: 'active',
            fieldTs: { status: 3500 },
          },
        },
      ],
    },
    tokenA,
  );
  assert.equal(restoreRes.status, 200);
  const itemsAfterRestore = restoreRes.data.items as Array<Record<string, unknown>>;
  assert.equal(itemsAfterRestore[0].deletedAt, null);
  assert.equal(itemsAfterRestore[0].status, 'active');
});

test('sync: accepts legacy snake_case payloads and preserves productSyncId', async () => {
  const { env } = createTestEnv();

  const createRes = await apiJson(env, 'POST', '/v1/families', {
    familyName: 'Familia Legacy',
    displayName: 'Maria',
  });
  const familyId = createRes.data.familyId as string;
  const token = createRes.data.sessionToken as string;

  const prodSyncId = 'prod-snake-1';
  const itemSyncId = 'item-snake-1';

  const res = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    {
      cursor: 0,
      mutations: [
        {
          mutationId: 'ms1',
          entityType: 'product',
          entitySyncId: prodSyncId,
          op: 'upsert',
          clientTs: 1000,
          payload: {
            sync_id: prodSyncId,
            name: 'Cafe',
            category_key: 'beverages',
            quantity_label: '500g',
            field_ts_json: JSON.stringify({ name: 1000, categoryKey: 1000 }),
          },
        },
        {
          mutationId: 'ms2',
          entityType: 'pantry_item',
          entitySyncId: itemSyncId,
          op: 'upsert',
          clientTs: 1000,
          payload: {
            sync_id: itemSyncId,
            product_sync_id: prodSyncId,
            quantity: 3,
            price_cents: 1990,
            expiration_date: 1800000000000,
            location: 'pantry',
            status: 'active',
            added_at: 1000,
            field_ts_json: JSON.stringify({ quantity: 1000, priceCents: 1000 }),
          },
        },
      ],
    },
    token,
  );

  assert.equal(res.status, 200);
  const products = res.data.products as Array<Record<string, unknown>>;
  const items = res.data.items as Array<Record<string, unknown>>;
  assert.equal(products.length, 1);
  assert.equal(products[0].categoryKey, 'beverages');
  assert.equal(products[0].quantityLabel, '500g');
  assert.equal(items.length, 1);
  assert.equal(items[0].productSyncId, prodSyncId);
  assert.equal(items[0].priceCents, 1990);
  assert.equal(items[0].expirationDate, 1800000000000);
});

test('members: remove another member succeeds (200) and removing self returns 400', async () => {
  const { env } = createTestEnv();
  const createRes = await apiJson(env, 'POST', '/v1/families', {
    familyName: 'Familia Remove',
    displayName: 'Dono',
  });
  const familyId = createRes.data.familyId as string;
  const ownerId = createRes.data.memberId as string;
  const ownerToken = createRes.data.sessionToken as string;
  const inviteCode = createRes.data.inviteCode as string;

  const joinRes = await apiJson(env, 'POST', '/v1/families/join', {
    inviteCode,
    displayName: 'Convidado',
  });
  const guestId = joinRes.data.memberId as string;
  const guestToken = joinRes.data.sessionToken as string;

  const removeCreator = await apiJson(
    env,
    'DELETE',
    `/v1/families/${familyId}/members/${ownerId}`,
    undefined,
    guestToken,
  );
  assert.equal(removeCreator.status, 403);
  assert.equal(removeCreator.data.error, 'cannot_remove_creator');

  const selfDel = await apiJson(
    env,
    'DELETE',
    `/v1/families/${familyId}/members/${ownerId}`,
    undefined,
    ownerToken,
  );
  assert.equal(selfDel.status, 400);
  assert.equal(selfDel.data.error, 'cannot_remove_self');

  const guestDel = await apiJson(
    env,
    'DELETE',
    `/v1/families/${familyId}/members/${guestId}`,
    undefined,
    ownerToken,
  );
  assert.equal(guestDel.status, 200);
  assert.equal(guestDel.data.remainingMembersCount, 1);
});

test('sync: handles duplicate barcode across different syncIds without 500', async () => {
  const { env } = createTestEnv();
  const createRes = await apiJson(env, 'POST', '/v1/families', {
    familyName: 'Familia Barcode',
    displayName: 'Ana',
  });
  const familyId = createRes.data.familyId as string;
  const token = createRes.data.sessionToken as string;

  const res1 = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    {
      cursor: 0,
      mutations: [
        {
          mutationId: 'b1',
          entityType: 'product',
          entitySyncId: 'prod-1',
          op: 'upsert',
          clientTs: 1000,
          payload: { name: 'Arroz', barcode: '7890001112223', categoryKey: 'grains' },
        },
      ],
    },
    token,
  );
  assert.equal(res1.status, 200);

  const res2 = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    {
      cursor: 0,
      mutations: [
        {
          mutationId: 'b2',
          entityType: 'product',
          entitySyncId: 'prod-2',
          op: 'upsert',
          clientTs: 2000,
          payload: { name: 'Arroz Tipo 1', barcode: '7890001112223', categoryKey: 'grains' },
        },
        {
          mutationId: 'b3',
          entityType: 'pantry_item',
          entitySyncId: 'item-2',
          op: 'upsert',
          clientTs: 2000,
          payload: {
            productSyncId: 'prod-2',
            quantity: 1,
            location: 'pantry',
            status: 'active',
            addedAt: 2000,
          },
        },
      ],
    },
    token,
  );
  assert.equal(res2.status, 200);
  const products = res2.data.products as Array<Record<string, unknown>>;
  const items = res2.data.items as Array<Record<string, unknown>>;
  assert.equal(products.length, 1);
  assert.equal(products[0].name, 'Arroz Tipo 1');
  assert.equal(items.length, 1);
  assert.equal(items[0].productSyncId, 'prod-1');

  // Second pull with newCursor and no new mutations must return 0 records
  const pullAgain = await apiJson(
    env,
    'POST',
    `/v1/families/${familyId}/sync`,
    { cursor: res2.data.newCursor, mutations: [] },
    token,
  );
  assert.equal(pullAgain.status, 200);
  assert.equal((pullAgain.data.products as unknown[]).length, 0);
  assert.equal((pullAgain.data.items as unknown[]).length, 0);
});

test('photos: upload to R2, signed GET download (200/403), and >300KB limit (413)', async () => {
  const { env } = createTestEnv();
  const createRes = await apiJson(env, 'POST', '/v1/families', {
    familyName: 'Familia Fotos',
    displayName: 'Ana',
  });
  const familyId = createRes.data.familyId as string;
  const token = createRes.data.sessionToken as string;

  const sampleJpg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]);
  const uploadRes = await handleRequest(
    new Request(`https://worker.test/v1/families/${familyId}/photos/prod-foto-1`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'image/jpeg',
        Authorization: `Bearer ${token}`,
      },
      body: sampleJpg,
    }),
    env,
  );
  assert.equal(uploadRes.status, 200);
  const uploadData = (await uploadRes.json()) as { imageUrl: string; sizeBytes: number };
  assert.equal(uploadData.sizeBytes, sampleJpg.byteLength);
  assert.ok(uploadData.imageUrl.includes('/v1/photos/'));

  const getOk = await handleRequest(new Request(uploadData.imageUrl, { method: 'GET' }), env);
  assert.equal(getOk.status, 200);
  assert.equal(getOk.headers.get('Content-Type'), 'image/jpeg');
  const downloaded = new Uint8Array(await getOk.arrayBuffer());
  assert.deepEqual(downloaded, sampleJpg);

  const tamperedUrl = uploadData.imageUrl.replace(/.$/, (c) => (c === 'a' ? 'b' : 'a'));
  const getBadSig = await handleRequest(new Request(tamperedUrl, { method: 'GET' }), env);
  assert.equal(getBadSig.status, 403);

  const tooBig = new Uint8Array(301 * 1024);
  const bigRes = await handleRequest(
    new Request(`https://worker.test/v1/families/${familyId}/photos/prod-foto-2`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'image/jpeg',
        Authorization: `Bearer ${token}`,
      },
      body: tooBig,
    }),
    env,
  );
  assert.equal(bigRes.status, 413);
});

test('quota guard: blocks uploads at 85% of R2 free tier (507)', async () => {
  const { adapter, env } = createTestEnv();
  const createRes = await apiJson(env, 'POST', '/v1/families', {
    familyName: 'Familia Cota',
    displayName: 'Bia',
  });
  const familyId = createRes.data.familyId as string;
  const token = createRes.data.sessionToken as string;

  adapter.db
    .prepare('INSERT INTO r2_objects_meta (key, size_bytes, updated_at) VALUES (?, ?, ?)')
    .run('photos/seed/huge', Math.ceil(8.5 * 1024 * 1024 * 1024), Date.now());

  const res = await handleRequest(
    new Request(`https://worker.test/v1/families/${familyId}/photos/prod-cota-1`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'image/jpeg',
        Authorization: `Bearer ${token}`,
      },
      body: new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]),
    }),
    env,
  );
  assert.equal(res.status, 507);
  const body = (await res.json()) as { error: string };
  assert.equal(body.error, 'quota_guard_limit');
});

test('backup: keeps last 3 daily backups in R2 and logs error on failure', async () => {
  const { adapter, r2, env } = createTestEnv();

  for (const date of ['2026-12-01', '2026-12-02', '2026-12-03', '2026-12-04', '2026-12-05']) {
    const res = await runDailyBackup(env, date);
    assert.equal(res.ok, true);
  }

  const remaining = [...r2.objects.keys()].sort();
  assert.deepEqual(remaining, [
    'backups/d1-2026-12-03.json.gz',
    'backups/d1-2026-12-04.json.gz',
    'backups/d1-2026-12-05.json.gz',
  ]);

  r2.throwOnPut = true;
  const failRes = await runDailyBackup(env, '2026-12-06');
  assert.equal(failRes.ok, false);
  const errRow = adapter.db
    .prepare("SELECT status, error_message FROM backup_logs WHERE backup_key = 'backups/d1-2026-12-06.json.gz'")
    .get() as { status: string; error_message: string };
  assert.equal(errRow.status, 'error');
  assert.ok(errRow.error_message.includes('Simulated R2 outage'));
});

test('daily quota: tracks usage and triggers milestone alerts (10%, 25%, ...)', async () => {
  const { adapter, env } = createTestEnv();
  const fixedDayMs = Date.UTC(2026, 11, 7, 12, 0, 0);

  // Seed 9,999 requests (9.999% of 100k) -> no milestone yet
  adapter.db
    .prepare(
      "INSERT INTO daily_usage (day, worker_requests, d1_reads, d1_writes, last_alert_pct) VALUES ('2026-12-07', 9999, 20000, 100, 0)",
    )
    .run();

  await trackDailyRequest(env, { reads: 2, writes: 1, nowMs: fixedDayMs });

  const rowAfter10 = adapter.db
    .prepare("SELECT worker_requests, last_alert_pct FROM daily_usage WHERE day = '2026-12-07'")
    .get() as { worker_requests: number; last_alert_pct: number };
  assert.equal(rowAfter10.worker_requests, 10000);
  assert.equal(rowAfter10.last_alert_pct, 10);
});

test('security: rejects fake image magic bytes and path traversal ids', async () => {
  const { env } = createTestEnv();
  const createRes = await apiJson(env, 'POST', '/v1/families', {
    familyName: 'Familia Seg',
    displayName: 'Carlos',
  });
  const familyId = createRes.data.familyId as string;
  const token = createRes.data.sessionToken as string;

  const fakeJpgRes = await handleRequest(
    new Request(`https://worker.test/v1/families/${familyId}/photos/prod-fake-1`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'image/jpeg',
        Authorization: `Bearer ${token}`,
      },
      body: new TextEncoder().encode('<script>alert(1)</script>'),
    }),
    env,
  );
  assert.equal(fakeJpgRes.status, 400);
  const fakeBody = (await fakeJpgRes.json()) as { error: string };
  assert.equal(fakeBody.error, 'invalid_image_data');

  const traversalRes = await handleRequest(
    new Request(`https://worker.test/v1/families/${familyId}/photos/..%2Fsecret`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'image/jpeg',
        Authorization: `Bearer ${token}`,
      },
      body: new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10]),
    }),
    env,
  );
  assert.equal(traversalRes.status, 400);
  const travBody = (await traversalRes.json()) as { error: string };
  assert.equal(travBody.error, 'invalid_id');
});

test('security: rate limits POST /v1/families after 5 requests per IP', async () => {
  const { env } = createTestEnv();
  for (let i = 0; i < 5; i++) {
    const res = await handleRequest(
      new Request('https://worker.test/v1/families', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'CF-Connecting-IP': '203.0.113.42',
        },
        body: JSON.stringify({ familyName: `Fam ${i}`, displayName: 'Ana' }),
      }),
      env,
    );
    assert.equal(res.status, 201);
  }

  const blocked = await handleRequest(
    new Request('https://worker.test/v1/families', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'CF-Connecting-IP': '203.0.113.42',
      },
      body: JSON.stringify({ familyName: 'Fam 6', displayName: 'Ana' }),
    }),
    env,
  );
  assert.equal(blocked.status, 429);
  assert.ok(blocked.headers.get('Retry-After'));
});
