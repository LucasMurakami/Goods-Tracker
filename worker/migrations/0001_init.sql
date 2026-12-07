-- Despensa em Familia - D1 Initial Schema
-- Etapa 2: Cloudflare Workers + D1

CREATE TABLE IF NOT EXISTS families (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    invite_code_hash TEXT NOT NULL,
    invite_expires_at INTEGER NOT NULL,
    created_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_families_invite_hash
    ON families(invite_code_hash);

CREATE TABLE IF NOT EXISTS family_members (
    id TEXT PRIMARY KEY,
    family_id TEXT NOT NULL REFERENCES families(id),
    display_name TEXT NOT NULL,
    token_hash TEXT NOT NULL,
    joined_at INTEGER NOT NULL,
    left_at INTEGER
);

CREATE INDEX IF NOT EXISTS idx_family_members_family_active
    ON family_members(family_id, left_at);

CREATE INDEX IF NOT EXISTS idx_family_members_token_hash
    ON family_members(token_hash);

CREATE TABLE IF NOT EXISTS sync_products (
    sync_id TEXT PRIMARY KEY,
    family_id TEXT NOT NULL REFERENCES families(id),
    barcode TEXT,
    name TEXT NOT NULL,
    brand TEXT,
    quantity_label TEXT,
    image_url TEXT,
    category_key TEXT NOT NULL,
    source TEXT NOT NULL,
    field_ts_json TEXT NOT NULL DEFAULT '{}',
    server_updated_at INTEGER NOT NULL,
    deleted_at INTEGER
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sync_products_family_barcode
    ON sync_products(family_id, barcode)
    WHERE barcode IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_sync_products_pull
    ON sync_products(family_id, server_updated_at);

CREATE TABLE IF NOT EXISTS sync_pantry_items (
    sync_id TEXT PRIMARY KEY,
    family_id TEXT NOT NULL REFERENCES families(id),
    product_sync_id TEXT NOT NULL,
    quantity INTEGER NOT NULL,
    price_cents INTEGER,
    expiration_date INTEGER,
    location TEXT NOT NULL,
    status TEXT NOT NULL,
    added_at INTEGER NOT NULL,
    closed_at INTEGER,
    fullness_percent INTEGER,
    opened_at INTEGER,
    updated_by_name TEXT,
    field_ts_json TEXT NOT NULL DEFAULT '{}',
    server_updated_at INTEGER NOT NULL,
    deleted_at INTEGER
);

CREATE INDEX IF NOT EXISTS idx_sync_items_pull
    ON sync_pantry_items(family_id, server_updated_at);

CREATE TABLE IF NOT EXISTS sync_consumption_events (
    sync_id TEXT PRIMARY KEY,
    family_id TEXT NOT NULL REFERENCES families(id),
    pantry_item_sync_id TEXT NOT NULL,
    type TEXT NOT NULL,
    amount INTEGER NOT NULL,
    recorded_at INTEGER NOT NULL,
    server_updated_at INTEGER NOT NULL,
    deleted_at INTEGER
);

CREATE INDEX IF NOT EXISTS idx_sync_events_pull
    ON sync_consumption_events(family_id, server_updated_at);
