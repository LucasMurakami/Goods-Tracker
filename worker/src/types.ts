export interface D1Result<T = Record<string, unknown>> {
  results: T[];
  success: boolean;
  meta: {
    changes?: number;
    last_row_id?: number;
    duration?: number;
  };
}

export interface D1PreparedStatement {
  bind(...values: unknown[]): D1PreparedStatement;
  first<T = Record<string, unknown>>(colName?: string): Promise<T | null>;
  run<T = Record<string, unknown>>(): Promise<D1Result<T>>;
  all<T = Record<string, unknown>>(): Promise<D1Result<T>>;
}

export interface D1ExecResult {
  count: number;
  duration: number;
}

export interface D1Database {
  prepare(query: string): D1PreparedStatement;
  batch<T = Record<string, unknown>>(statements: D1PreparedStatement[]): Promise<D1Result<T>[]>;
  exec(query: string): Promise<D1ExecResult>;
}

export interface R2ObjectBodyLike {
  body: ReadableStream<Uint8Array> | null;
  arrayBuffer(): Promise<ArrayBuffer>;
  size: number;
  httpMetadata?: {
    contentType?: string;
  };
}

export interface R2ListedObjectLike {
  key: string;
  size: number;
}

export interface R2BucketLike {
  put(
    key: string,
    value: ArrayBuffer | Uint8Array | string | ReadableStream<Uint8Array>,
    options?: { httpMetadata?: { contentType?: string } },
  ): Promise<unknown>;
  get(key: string): Promise<R2ObjectBodyLike | null>;
  delete(keys: string | string[]): Promise<void>;
  list(options?: { prefix?: string; cursor?: string }): Promise<{
    objects: R2ListedObjectLike[];
    truncated: boolean;
    cursor?: string;
  }>;
}

export interface Env {
  DB: D1Database;
  STORAGE?: R2BucketLike;
  SESSION_SECRET?: string;
  AUTH_SECRET?: string;
  TELEGRAM_BOT_TOKEN?: string;
  TELEGRAM_CHAT_ID?: string;
}

export interface AuthContext {
  familyId: string;
  memberId: string;
  displayName: string;
}

export type FieldTsMap = Record<string, number>;

export type SyncEntityType = 'product' | 'pantry_item' | 'consumption_event';
export type SyncOp = 'upsert' | 'delete';

export interface SyncMutation {
  mutationId?: string;
  entityType: SyncEntityType;
  entitySyncId: string;
  op: SyncOp;
  clientTs: number;
  payload: Record<string, unknown>;
}

export interface SyncProductRecord {
  syncId: string;
  familyId: string;
  barcode: string | null;
  name: string;
  brand: string | null;
  quantityLabel: string | null;
  imageUrl: string | null;
  categoryKey: string;
  source: string;
  fieldTs: FieldTsMap;
  serverUpdatedAt: number;
  deletedAt: number | null;
}

export interface SyncPantryItemRecord {
  syncId: string;
  familyId: string;
  productSyncId: string;
  quantity: number;
  priceCents: number | null;
  expirationDate: number | null;
  location: string;
  status: string;
  addedAt: number;
  closedAt: number | null;
  fullnessPercent: number | null;
  openedAt: number | null;
  updatedByName: string | null;
  fieldTs: FieldTsMap;
  serverUpdatedAt: number;
  deletedAt: number | null;
}

export interface SyncConsumptionEventRecord {
  syncId: string;
  familyId: string;
  pantryItemSyncId: string;
  type: string;
  amount: number;
  recordedAt: number;
  serverUpdatedAt: number;
  deletedAt: number | null;
}

export interface SyncRequest {
  cursor: number;
  mutations: SyncMutation[];
}

export interface SyncResponse {
  newCursor: number;
  products: SyncProductRecord[];
  items: SyncPantryItemRecord[];
  events: SyncConsumptionEventRecord[];
  appliedIds: string[];
}

export function jsonResponse(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
    },
  });
}

export function errorResponse(code: string, message: string, status: number): Response {
  return jsonResponse({ error: code, message }, status);
}
