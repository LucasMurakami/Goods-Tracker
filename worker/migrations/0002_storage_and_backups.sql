-- R2 quota tracking & daily D1 backup logs

CREATE TABLE IF NOT EXISTS r2_usage_monthly (
    month TEXT PRIMARY KEY,
    class_a_ops INTEGER NOT NULL DEFAULT 0,
    class_b_ops INTEGER NOT NULL DEFAULT 0,
    warned_70_at INTEGER,
    warned_85_at INTEGER
);

CREATE TABLE IF NOT EXISTS r2_objects_meta (
    key TEXT PRIMARY KEY,
    size_bytes INTEGER NOT NULL,
    updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS backup_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    backup_key TEXT NOT NULL,
    status TEXT NOT NULL,
    size_bytes INTEGER NOT NULL DEFAULT 0,
    deleted_count INTEGER NOT NULL DEFAULT 0,
    error_message TEXT,
    created_at INTEGER NOT NULL
);
