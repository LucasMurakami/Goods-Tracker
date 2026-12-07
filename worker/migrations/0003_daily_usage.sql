-- Daily Workers & D1 quota tracking for percentage alerts

CREATE TABLE IF NOT EXISTS daily_usage (
    day TEXT PRIMARY KEY,
    worker_requests INTEGER NOT NULL DEFAULT 0,
    d1_reads INTEGER NOT NULL DEFAULT 0,
    d1_writes INTEGER NOT NULL DEFAULT 0,
    last_alert_pct INTEGER NOT NULL DEFAULT 0
);
