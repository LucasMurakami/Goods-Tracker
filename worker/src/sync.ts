import { authenticateFamilyMember } from './auth.ts';
import {
  type D1PreparedStatement,
  type Env,
  type FieldTsMap,
  type SyncConsumptionEventRecord,
  type SyncMutation,
  type SyncPantryItemRecord,
  type SyncProductRecord,
  type SyncResponse,
  errorResponse,
  jsonResponse,
} from './types.ts';

const MAX_MUTATIONS_PER_SYNC = 100;
const D1_IN_CHUNK_SIZE = 45;

function chunkArray<T>(items: T[], size: number): T[][] {
  const chunks: T[][] = [];
  for (let i = 0; i < items.length; i += size) {
    chunks.push(items.slice(i, i + size));
  }
  return chunks;
}

const SNAKE_TO_CAMEL: Record<string, string> = {
  product_sync_id: 'productSyncId',
  pantry_item_sync_id: 'pantryItemSyncId',
  quantity_label: 'quantityLabel',
  image_url: 'imageUrl',
  category_key: 'categoryKey',
  price_cents: 'priceCents',
  expiration_date: 'expirationDate',
  added_at: 'addedAt',
  closed_at: 'closedAt',
  fullness_percent: 'fullnessPercent',
  opened_at: 'openedAt',
  updated_by_name: 'updatedByName',
  recorded_at: 'recordedAt',
  deleted_at: 'deletedAt',
};

function normalizePayload(raw: Record<string, unknown>): Record<string, unknown> {
  const out: Record<string, unknown> = { ...raw };
  for (const [snake, camel] of Object.entries(SNAKE_TO_CAMEL)) {
    if (!(camel in out) && snake in out) {
      out[camel] = out[snake];
    }
  }
  if (!out.fieldTs && typeof out.field_ts_json === 'string' && out.field_ts_json.length > 0) {
    try {
      const parsed = JSON.parse(out.field_ts_json);
      if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
        out.fieldTs = parsed;
      }
    } catch {
      // Ignore malformed JSON
    }
  }
  return out;
}

function parseFieldTs(raw: string | null | undefined): FieldTsMap {
  if (!raw) return {};
  try {
    const parsed = JSON.parse(raw);
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
      return parsed as FieldTsMap;
    }
    return {};
  } catch {
    return {};
  }
}

function maxFieldTs(fieldTs: FieldTsMap, excludeKeys: string[] = []): number {
  let max = 0;
  for (const [k, v] of Object.entries(fieldTs)) {
    if (excludeKeys.includes(k)) continue;
    if (typeof v === 'number' && v > max) {
      max = v;
    }
  }
  return max;
}

function getIncomingFieldTs(
  payload: Record<string, unknown>,
  fallbackTs: number,
  fieldNames: string[],
): FieldTsMap {
  const rawFieldTs =
    payload.fieldTs && typeof payload.fieldTs === 'object' && !Array.isArray(payload.fieldTs)
      ? (payload.fieldTs as Record<string, unknown>)
      : {};

  const result: FieldTsMap = {};
  for (const field of fieldNames) {
    if (typeof rawFieldTs[field] === 'number') {
      result[field] = rawFieldTs[field] as number;
    } else if (field in payload) {
      result[field] = fallbackTs;
    }
  }
  if (typeof rawFieldTs.deletedAt === 'number') {
    result.deletedAt = rawFieldTs.deletedAt as number;
  }
  return result;
}

function mergeField<T>(
  field: string,
  existingVal: T,
  incomingVal: T | undefined,
  existingTs: FieldTsMap,
  incomingTs: FieldTsMap,
  mergedTs: FieldTsMap,
  hasIncoming: boolean,
): T {
  const prevT = existingTs[field] ?? 0;
  const nextT = incomingTs[field] ?? 0;
  if (hasIncoming && nextT >= prevT) {
    mergedTs[field] = nextT;
    return incomingVal as T;
  }
  if (prevT > 0) {
    mergedTs[field] = prevT;
  }
  return existingVal;
}

const PRODUCT_FIELDS = [
  'barcode',
  'name',
  'brand',
  'quantityLabel',
  'imageUrl',
  'categoryKey',
  'source',
];

interface ExistingProductRow {
  sync_id: string;
  family_id: string;
  barcode: string | null;
  name: string;
  brand: string | null;
  quantity_label: string | null;
  image_url: string | null;
  category_key: string;
  source: string;
  field_ts_json: string;
  server_updated_at: number;
  deleted_at: number | null;
}

interface ExistingPantryItemRow {
  sync_id: string;
  family_id: string;
  product_sync_id: string;
  quantity: number;
  price_cents: number | null;
  expiration_date: number | null;
  location: string;
  status: string;
  added_at: number;
  closed_at: number | null;
  fullness_percent: number | null;
  opened_at: number | null;
  updated_by_name: string | null;
  field_ts_json: string;
  server_updated_at: number;
  deleted_at: number | null;
}

function buildProductMutationStatement(
  env: Env,
  familyId: string,
  mutation: SyncMutation,
  serverNow: number,
  bySyncId: Map<string, ExistingProductRow>,
  byBarcode: Map<string, ExistingProductRow>,
  productSyncIdRemap: Map<string, string>,
): D1PreparedStatement {
  const p = normalizePayload(mutation.payload);
  const syncId = mutation.entitySyncId;
  const incomingTs = getIncomingFieldTs(p, mutation.clientTs, PRODUCT_FIELDS);
  const incomingBarcode = typeof p.barcode === 'string' && p.barcode.length > 0 ? p.barcode : null;

  const existing =
    bySyncId.get(syncId) ?? (incomingBarcode ? byBarcode.get(incomingBarcode) : undefined);

  if (existing && existing.sync_id !== syncId) {
    productSyncIdRemap.set(syncId, existing.sync_id);
  }

  if (!existing) {
    const deletedAt =
      mutation.op === 'delete'
        ? (typeof p.deletedAt === 'number' ? p.deletedAt : mutation.clientTs)
        : (typeof p.deletedAt === 'number' ? p.deletedAt : null);
    if (deletedAt !== null) {
      incomingTs.deletedAt = incomingTs.deletedAt ?? mutation.clientTs;
    }

    const row: ExistingProductRow = {
      sync_id: syncId,
      family_id: familyId,
      barcode: typeof p.barcode === 'string' ? p.barcode : null,
      name: typeof p.name === 'string' ? p.name : 'Produto',
      brand: typeof p.brand === 'string' ? p.brand : null,
      quantity_label: typeof p.quantityLabel === 'string' ? p.quantityLabel : null,
      image_url: typeof p.imageUrl === 'string' ? p.imageUrl : null,
      category_key: typeof p.categoryKey === 'string' ? p.categoryKey : 'other',
      source: typeof p.source === 'string' ? p.source : 'manual',
      field_ts_json: JSON.stringify(incomingTs),
      server_updated_at: serverNow,
      deleted_at: deletedAt,
    };
    bySyncId.set(syncId, row);
    if (row.barcode) byBarcode.set(row.barcode, row);

    return env.DB.prepare(
      `INSERT INTO sync_products (
        sync_id, family_id, barcode, name, brand, quantity_label, image_url,
        category_key, source, field_ts_json, server_updated_at, deleted_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    ).bind(
      row.sync_id,
      row.family_id,
      row.barcode,
      row.name,
      row.brand,
      row.quantity_label,
      row.image_url,
      row.category_key,
      row.source,
      row.field_ts_json,
      row.server_updated_at,
      row.deleted_at,
    );
  }

  const existingTs = parseFieldTs(existing.field_ts_json);
  const mergedTs: FieldTsMap = {};

  const barcode = mergeField(
    'barcode',
    existing.barcode,
    typeof p.barcode === 'string' || p.barcode === null ? (p.barcode as string | null) : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'barcode' in p,
  );
  const name = mergeField(
    'name',
    existing.name,
    typeof p.name === 'string' ? p.name : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'name' in p,
  );
  const brand = mergeField(
    'brand',
    existing.brand,
    typeof p.brand === 'string' || p.brand === null ? (p.brand as string | null) : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'brand' in p,
  );
  const quantityLabel = mergeField(
    'quantityLabel',
    existing.quantity_label,
    typeof p.quantityLabel === 'string' || p.quantityLabel === null
      ? (p.quantityLabel as string | null)
      : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'quantityLabel' in p,
  );
  const imageUrl = mergeField(
    'imageUrl',
    existing.image_url,
    typeof p.imageUrl === 'string' || p.imageUrl === null ? (p.imageUrl as string | null) : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'imageUrl' in p,
  );
  const categoryKey = mergeField(
    'categoryKey',
    existing.category_key,
    typeof p.categoryKey === 'string' ? p.categoryKey : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'categoryKey' in p,
  );
  const source = mergeField(
    'source',
    existing.source,
    typeof p.source === 'string' ? p.source : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'source' in p,
  );

  let deletedAt = existing.deleted_at;
  const maxActiveTs = maxFieldTs(mergedTs, ['deletedAt']);
  if (mutation.op === 'delete' || typeof p.deletedAt === 'number') {
    const deleteTs = incomingTs.deletedAt ?? mutation.clientTs;
    if (existing.deleted_at === null && maxActiveTs > deleteTs) {
      deletedAt = null;
    } else {
      deletedAt = typeof p.deletedAt === 'number' ? p.deletedAt : mutation.clientTs;
      mergedTs.deletedAt = deleteTs;
    }
  } else if (mutation.op === 'upsert' && p.deletedAt === null) {
    deletedAt = null;
    delete mergedTs.deletedAt;
  }

  const updatedRow: ExistingProductRow = {
    sync_id: existing.sync_id,
    family_id: familyId,
    barcode,
    name,
    brand,
    quantity_label: quantityLabel,
    image_url: imageUrl,
    category_key: categoryKey,
    source,
    field_ts_json: JSON.stringify(mergedTs),
    server_updated_at: serverNow,
    deleted_at: deletedAt,
  };
  bySyncId.set(existing.sync_id, updatedRow);
  if (barcode) byBarcode.set(barcode, updatedRow);

  return env.DB.prepare(
    `UPDATE sync_products
     SET barcode = ?, name = ?, brand = ?, quantity_label = ?, image_url = ?,
         category_key = ?, source = ?, field_ts_json = ?, server_updated_at = ?, deleted_at = ?
     WHERE sync_id = ? AND family_id = ?`,
  ).bind(
    barcode,
    name,
    brand,
    quantityLabel,
    imageUrl,
    categoryKey,
    source,
    updatedRow.field_ts_json,
    serverNow,
    deletedAt,
    existing.sync_id,
    familyId,
  );
}

const ITEM_FIELDS = [
  'productSyncId',
  'quantity',
  'priceCents',
  'expirationDate',
  'location',
  'status',
  'addedAt',
  'closedAt',
  'fullnessPercent',
  'openedAt',
  'updatedByName',
];

function buildPantryItemMutationStatement(
  env: Env,
  familyId: string,
  memberDisplayName: string,
  mutation: SyncMutation,
  serverNow: number,
  bySyncId: Map<string, ExistingPantryItemRow>,
  productSyncIdRemap: Map<string, string>,
): D1PreparedStatement {
  const p = normalizePayload(mutation.payload);
  const syncId = mutation.entitySyncId;
  const incomingTs = getIncomingFieldTs(p, mutation.clientTs, ITEM_FIELDS);
  if (typeof p.productSyncId === 'string' && productSyncIdRemap.has(p.productSyncId)) {
    p.productSyncId = productSyncIdRemap.get(p.productSyncId);
  }

  const existing = bySyncId.get(syncId);

  if (!existing) {
    const deletedAt =
      mutation.op === 'delete'
        ? (typeof p.deletedAt === 'number' ? p.deletedAt : mutation.clientTs)
        : (typeof p.deletedAt === 'number' ? p.deletedAt : null);
    if (deletedAt !== null) {
      incomingTs.deletedAt = incomingTs.deletedAt ?? mutation.clientTs;
    }

    const row: ExistingPantryItemRow = {
      sync_id: syncId,
      family_id: familyId,
      product_sync_id: typeof p.productSyncId === 'string' ? p.productSyncId : '',
      quantity: typeof p.quantity === 'number' ? p.quantity : 1,
      price_cents: typeof p.priceCents === 'number' ? p.priceCents : null,
      expiration_date: typeof p.expirationDate === 'number' ? p.expirationDate : null,
      location: typeof p.location === 'string' ? p.location : 'pantry',
      status: typeof p.status === 'string' ? p.status : 'active',
      added_at: typeof p.addedAt === 'number' ? p.addedAt : mutation.clientTs,
      closed_at: typeof p.closedAt === 'number' ? p.closedAt : null,
      fullness_percent: typeof p.fullnessPercent === 'number' ? p.fullnessPercent : null,
      opened_at: typeof p.openedAt === 'number' ? p.openedAt : null,
      updated_by_name: typeof p.updatedByName === 'string' ? p.updatedByName : memberDisplayName,
      field_ts_json: JSON.stringify(incomingTs),
      server_updated_at: serverNow,
      deleted_at: deletedAt,
    };
    bySyncId.set(syncId, row);

    return env.DB.prepare(
      `INSERT INTO sync_pantry_items (
        sync_id, family_id, product_sync_id, quantity, price_cents, expiration_date,
        location, status, added_at, closed_at, fullness_percent, opened_at,
        updated_by_name, field_ts_json, server_updated_at, deleted_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    ).bind(
      row.sync_id,
      row.family_id,
      row.product_sync_id,
      row.quantity,
      row.price_cents,
      row.expiration_date,
      row.location,
      row.status,
      row.added_at,
      row.closed_at,
      row.fullness_percent,
      row.opened_at,
      row.updated_by_name,
      row.field_ts_json,
      row.server_updated_at,
      row.deleted_at,
    );
  }

  const existingTs = parseFieldTs(existing.field_ts_json);
  const mergedTs: FieldTsMap = {};

  const productSyncId = mergeField(
    'productSyncId',
    existing.product_sync_id,
    typeof p.productSyncId === 'string' && p.productSyncId.length > 0 ? p.productSyncId : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    typeof p.productSyncId === 'string' && p.productSyncId.length > 0,
  );
  const quantity = mergeField(
    'quantity',
    existing.quantity,
    typeof p.quantity === 'number' ? p.quantity : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'quantity' in p,
  );
  const priceCents = mergeField(
    'priceCents',
    existing.price_cents,
    typeof p.priceCents === 'number' || p.priceCents === null ? (p.priceCents as number | null) : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'priceCents' in p,
  );
  const expirationDate = mergeField(
    'expirationDate',
    existing.expiration_date,
    typeof p.expirationDate === 'number' || p.expirationDate === null
      ? (p.expirationDate as number | null)
      : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'expirationDate' in p,
  );
  const location = mergeField(
    'location',
    existing.location,
    typeof p.location === 'string' ? p.location : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'location' in p,
  );
  let status = mergeField(
    'status',
    existing.status,
    typeof p.status === 'string' ? p.status : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'status' in p,
  );
  const addedAt = mergeField(
    'addedAt',
    existing.added_at,
    typeof p.addedAt === 'number' ? p.addedAt : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'addedAt' in p,
  );
  const closedAt = mergeField(
    'closedAt',
    existing.closed_at,
    typeof p.closedAt === 'number' || p.closedAt === null ? (p.closedAt as number | null) : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'closedAt' in p,
  );
  const fullnessPercent = mergeField(
    'fullnessPercent',
    existing.fullness_percent,
    typeof p.fullnessPercent === 'number' || p.fullnessPercent === null
      ? (p.fullnessPercent as number | null)
      : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'fullnessPercent' in p,
  );
  const openedAt = mergeField(
    'openedAt',
    existing.opened_at,
    typeof p.openedAt === 'number' || p.openedAt === null ? (p.openedAt as number | null) : undefined,
    existingTs,
    incomingTs,
    mergedTs,
    'openedAt' in p,
  );
  const updatedByName = mergeField(
    'updatedByName',
    existing.updated_by_name,
    typeof p.updatedByName === 'string' ? p.updatedByName : memberDisplayName,
    existingTs,
    incomingTs,
    mergedTs,
    true,
  );

  // Edit-wins-over-delete rule:
  // If a member deletes (or marks discarded) while another member edited an active field more recently,
  // keep the item active (deletedAt = null, status = 'active').
  let deletedAt = existing.deleted_at;
  const maxActiveTs = maxFieldTs(mergedTs, ['deletedAt', 'updatedByName', 'status', 'closedAt']);
  if (mutation.op === 'delete' || typeof p.deletedAt === 'number') {
    const deleteTs = incomingTs.deletedAt ?? mutation.clientTs;
    if (existing.deleted_at === null && maxActiveTs > deleteTs) {
      deletedAt = null;
      if (status === 'discarded') {
        status = 'active';
      }
    } else {
      deletedAt = typeof p.deletedAt === 'number' ? p.deletedAt : mutation.clientTs;
      mergedTs.deletedAt = deleteTs;
    }
  } else if (mutation.op === 'upsert' && (p.deletedAt === null || p.deletedAt === undefined)) {
    const incomingActiveTs = maxFieldTs(incomingTs, ['deletedAt', 'updatedByName']);
    const existingDeleteTs = existingTs.deletedAt ?? existing.deleted_at ?? 0;
    if (p.deletedAt === null || incomingActiveTs > existingDeleteTs) {
      deletedAt = null;
      delete mergedTs.deletedAt;
    }
  }

  const updatedRow: ExistingPantryItemRow = {
    sync_id: syncId,
    family_id: familyId,
    product_sync_id: productSyncId,
    quantity,
    price_cents: priceCents,
    expiration_date: expirationDate,
    location,
    status,
    added_at: addedAt,
    closed_at: closedAt,
    fullness_percent: fullnessPercent,
    opened_at: openedAt,
    updated_by_name: updatedByName,
    field_ts_json: JSON.stringify(mergedTs),
    server_updated_at: serverNow,
    deleted_at: deletedAt,
  };
  bySyncId.set(syncId, updatedRow);

  return env.DB.prepare(
    `UPDATE sync_pantry_items
     SET product_sync_id = ?, quantity = ?, price_cents = ?, expiration_date = ?,
         location = ?, status = ?, added_at = ?, closed_at = ?, fullness_percent = ?,
         opened_at = ?, updated_by_name = ?, field_ts_json = ?, server_updated_at = ?, deleted_at = ?
     WHERE sync_id = ? AND family_id = ?`,
  ).bind(
    productSyncId,
    quantity,
    priceCents,
    expirationDate,
    location,
    status,
    addedAt,
    closedAt,
    fullnessPercent,
    openedAt,
    updatedByName,
    updatedRow.field_ts_json,
    serverNow,
    deletedAt,
    syncId,
    familyId,
  );
}

function buildConsumptionEventMutationStatement(
  env: Env,
  familyId: string,
  mutation: SyncMutation,
  serverNow: number,
  existingIds: Set<string>,
): D1PreparedStatement {
  const p = normalizePayload(mutation.payload);
  const syncId = mutation.entitySyncId;
  const deletedAt =
    mutation.op === 'delete'
      ? (typeof p.deletedAt === 'number' ? p.deletedAt : mutation.clientTs)
      : (typeof p.deletedAt === 'number' ? p.deletedAt : null);

  if (!existingIds.has(syncId)) {
    existingIds.add(syncId);
    return env.DB.prepare(
      `INSERT INTO sync_consumption_events (
        sync_id, family_id, pantry_item_sync_id, type, amount, recorded_at, server_updated_at, deleted_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    ).bind(
      syncId,
      familyId,
      typeof p.pantryItemSyncId === 'string' ? p.pantryItemSyncId : '',
      typeof p.type === 'string' ? p.type : 'consumed',
      typeof p.amount === 'number' ? p.amount : 1,
      typeof p.recordedAt === 'number' ? p.recordedAt : mutation.clientTs,
      serverNow,
      deletedAt,
    );
  }

  return env.DB.prepare(
    `UPDATE sync_consumption_events
     SET server_updated_at = ?, deleted_at = ?
     WHERE sync_id = ? AND family_id = ?`,
  ).bind(serverNow, deletedAt, syncId, familyId);
}

export async function handleSyncFamily(
  request: Request,
  env: Env,
  familyId: string,
): Promise<Response> {
  const authResult = await authenticateFamilyMember(request, env, familyId);
  if (!authResult.ok) return authResult.response;

  let body: Record<string, unknown>;
  try {
    const parsed = await request.json();
    if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
      return errorResponse('invalid_json', 'Request body must be a JSON object', 400);
    }
    body = parsed as Record<string, unknown>;
  } catch {
    return errorResponse('invalid_json', 'Request body must be valid JSON', 400);
  }

  const cursor = typeof body.cursor === 'number' && body.cursor >= 0 ? body.cursor : 0;
  const mutations = Array.isArray(body.mutations) ? (body.mutations as SyncMutation[]) : [];
  if (mutations.length > MAX_MUTATIONS_PER_SYNC) {
    return errorResponse(
      'payload_too_large',
      `At most ${MAX_MUTATIONS_PER_SYNC} mutations are allowed per sync request`,
      400,
    );
  }

  const productSyncIds = new Set<string>();
  const productBarcodes = new Set<string>();
  const itemSyncIds = new Set<string>();
  const eventSyncIds = new Set<string>();

  for (const mutation of mutations) {
    if (!mutation || typeof mutation !== 'object') continue;
    if (typeof mutation.entitySyncId !== 'string' || !mutation.entitySyncId) continue;
    if (mutation.entityType === 'product') {
      productSyncIds.add(mutation.entitySyncId);
      const barcode = mutation.payload?.barcode;
      if (typeof barcode === 'string' && barcode.length > 0) {
        productBarcodes.add(barcode);
      }
    } else if (mutation.entityType === 'pantry_item') {
      itemSyncIds.add(mutation.entitySyncId);
    } else if (mutation.entityType === 'consumption_event') {
      eventSyncIds.add(mutation.entitySyncId);
    }
  }

  const productSyncChunks = chunkArray([...productSyncIds], D1_IN_CHUNK_SIZE);
  const productBarcodeChunks = chunkArray([...productBarcodes], D1_IN_CHUNK_SIZE);
  const itemSyncChunks = chunkArray([...itemSyncIds], D1_IN_CHUNK_SIZE);
  const eventSyncChunks = chunkArray([...eventSyncIds], D1_IN_CHUNK_SIZE);

  const [productBySyncResults, productByBarcodeResults, existingItemsResults, existingEventsResults] =
    await Promise.all([
      Promise.all(
        productSyncChunks.map((chunk) =>
          env.DB.prepare(
            `SELECT sync_id, family_id, barcode, name, brand, quantity_label, image_url,
                    category_key, source, field_ts_json, server_updated_at, deleted_at
             FROM sync_products
             WHERE family_id = ? AND sync_id IN (${chunk.map(() => '?').join(', ')})`,
          )
            .bind(familyId, ...chunk)
            .all<ExistingProductRow>(),
        ),
      ),
      Promise.all(
        productBarcodeChunks.map((chunk) =>
          env.DB.prepare(
            `SELECT sync_id, family_id, barcode, name, brand, quantity_label, image_url,
                    category_key, source, field_ts_json, server_updated_at, deleted_at
             FROM sync_products
             WHERE family_id = ? AND barcode IN (${chunk.map(() => '?').join(', ')})`,
          )
            .bind(familyId, ...chunk)
            .all<ExistingProductRow>(),
        ),
      ),
      Promise.all(
        itemSyncChunks.map((chunk) =>
          env.DB.prepare(
            `SELECT sync_id, family_id, product_sync_id, quantity, price_cents, expiration_date,
                    location, status, added_at, closed_at, fullness_percent, opened_at,
                    updated_by_name, field_ts_json, server_updated_at, deleted_at
             FROM sync_pantry_items
             WHERE family_id = ? AND sync_id IN (${chunk.map(() => '?').join(', ')})`,
          )
            .bind(familyId, ...chunk)
            .all<ExistingPantryItemRow>(),
        ),
      ),
      Promise.all(
        eventSyncChunks.map((chunk) =>
          env.DB.prepare(
            `SELECT sync_id
             FROM sync_consumption_events
             WHERE family_id = ? AND sync_id IN (${chunk.map(() => '?').join(', ')})`,
          )
            .bind(familyId, ...chunk)
            .all<{ sync_id: string }>(),
        ),
      ),
    ]);

  const productsBySyncId = new Map<string, ExistingProductRow>();
  const productsByBarcode = new Map<string, ExistingProductRow>();
  for (const res of [...productBySyncResults, ...productByBarcodeResults]) {
    for (const row of res.results) {
      productsBySyncId.set(row.sync_id, row);
      if (row.barcode) productsByBarcode.set(row.barcode, row);
    }
  }

  const itemsBySyncId = new Map<string, ExistingPantryItemRow>();
  for (const res of existingItemsResults) {
    for (const row of res.results) {
      itemsBySyncId.set(row.sync_id, row);
    }
  }

  const existingEventIds = new Set<string>();
  for (const res of existingEventsResults) {
    for (const r of res.results) {
      existingEventIds.add(r.sync_id);
    }
  }

  let maxExistingTs = cursor;
  for (const row of productsBySyncId.values()) {
    if (row.server_updated_at > maxExistingTs) maxExistingTs = row.server_updated_at;
  }
  for (const row of itemsBySyncId.values()) {
    if (row.server_updated_at > maxExistingTs) maxExistingTs = row.server_updated_at;
  }
  const serverNow = Math.max(Date.now(), maxExistingTs + 1);
  const appliedIds: string[] = [];
  const statements: D1PreparedStatement[] = [];
  const productSyncIdRemap = new Map<string, string>();

  for (const mutation of mutations) {
    if (!mutation || typeof mutation !== 'object') continue;
    if (typeof mutation.entitySyncId !== 'string' || !mutation.entitySyncId) continue;

    if (mutation.entityType === 'product') {
      statements.push(
        buildProductMutationStatement(
          env,
          familyId,
          mutation,
          serverNow,
          productsBySyncId,
          productsByBarcode,
          productSyncIdRemap,
        ),
      );
    } else if (mutation.entityType === 'pantry_item') {
      statements.push(
        buildPantryItemMutationStatement(
          env,
          familyId,
          authResult.auth.displayName,
          mutation,
          serverNow,
          itemsBySyncId,
          productSyncIdRemap,
        ),
      );
    } else if (mutation.entityType === 'consumption_event') {
      statements.push(
        buildConsumptionEventMutationStatement(
          env,
          familyId,
          mutation,
          serverNow,
          existingEventIds,
        ),
      );
    } else {
      continue;
    }

    appliedIds.push(mutation.mutationId ?? mutation.entitySyncId);
  }

  if (statements.length > 0) {
    await env.DB.batch(statements);
  }

  const [productsRes, itemsRes, eventsRes] = await Promise.all([
    env.DB.prepare(
      `SELECT sync_id, family_id, barcode, name, brand, quantity_label, image_url,
              category_key, source, field_ts_json, server_updated_at, deleted_at
       FROM sync_products
       WHERE family_id = ? AND server_updated_at > ?
       ORDER BY server_updated_at ASC`,
    )
      .bind(familyId, cursor)
      .all<{
        sync_id: string;
        family_id: string;
        barcode: string | null;
        name: string;
        brand: string | null;
        quantity_label: string | null;
        image_url: string | null;
        category_key: string;
        source: string;
        field_ts_json: string;
        server_updated_at: number;
        deleted_at: number | null;
      }>(),
    env.DB.prepare(
      `SELECT sync_id, family_id, product_sync_id, quantity, price_cents, expiration_date,
              location, status, added_at, closed_at, fullness_percent, opened_at,
              updated_by_name, field_ts_json, server_updated_at, deleted_at
       FROM sync_pantry_items
       WHERE family_id = ? AND server_updated_at > ?
       ORDER BY server_updated_at ASC`,
    )
      .bind(familyId, cursor)
      .all<{
        sync_id: string;
        family_id: string;
        product_sync_id: string;
        quantity: number;
        price_cents: number | null;
        expiration_date: number | null;
        location: string;
        status: string;
        added_at: number;
        closed_at: number | null;
        fullness_percent: number | null;
        opened_at: number | null;
        updated_by_name: string | null;
        field_ts_json: string;
        server_updated_at: number;
        deleted_at: number | null;
      }>(),
    env.DB.prepare(
      `SELECT sync_id, family_id, pantry_item_sync_id, type, amount, recorded_at,
              server_updated_at, deleted_at
       FROM sync_consumption_events
       WHERE family_id = ? AND server_updated_at > ?
       ORDER BY server_updated_at ASC`,
    )
      .bind(familyId, cursor)
      .all<{
        sync_id: string;
        family_id: string;
        pantry_item_sync_id: string;
        type: string;
        amount: number;
        recorded_at: number;
        server_updated_at: number;
        deleted_at: number | null;
      }>(),
  ]);

  let newCursor = cursor;

  const products: SyncProductRecord[] = productsRes.results.map((r) => {
    if (r.server_updated_at > newCursor) newCursor = r.server_updated_at;
    return {
      syncId: r.sync_id,
      familyId: r.family_id,
      barcode: r.barcode,
      name: r.name,
      brand: r.brand,
      quantityLabel: r.quantity_label,
      imageUrl: r.image_url,
      categoryKey: r.category_key,
      source: r.source,
      fieldTs: parseFieldTs(r.field_ts_json),
      serverUpdatedAt: r.server_updated_at,
      deletedAt: r.deleted_at,
    };
  });

  const items: SyncPantryItemRecord[] = itemsRes.results.map((r) => {
    if (r.server_updated_at > newCursor) newCursor = r.server_updated_at;
    return {
      syncId: r.sync_id,
      familyId: r.family_id,
      productSyncId: r.product_sync_id,
      quantity: r.quantity,
      priceCents: r.price_cents,
      expirationDate: r.expiration_date,
      location: r.location,
      status: r.status,
      addedAt: r.added_at,
      closedAt: r.closed_at,
      fullnessPercent: r.fullness_percent,
      openedAt: r.opened_at,
      updatedByName: r.updated_by_name,
      fieldTs: parseFieldTs(r.field_ts_json),
      serverUpdatedAt: r.server_updated_at,
      deletedAt: r.deleted_at,
    };
  });

  const events: SyncConsumptionEventRecord[] = eventsRes.results.map((r) => {
    if (r.server_updated_at > newCursor) newCursor = r.server_updated_at;
    return {
      syncId: r.sync_id,
      familyId: r.family_id,
      pantryItemSyncId: r.pantry_item_sync_id,
      type: r.type,
      amount: r.amount,
      recordedAt: r.recorded_at,
      serverUpdatedAt: r.server_updated_at,
      deletedAt: r.deleted_at,
    };
  });

  const response: SyncResponse = {
    newCursor,
    products,
    items,
    events,
    appliedIds,
  };

  return jsonResponse(response);
}
