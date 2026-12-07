import { recordR2Operation, sendDailyUsageSummary, sendTelegramAlert } from './alerts.ts';
import type { Env } from './types.ts';

const BACKUP_RETENTION_DAYS = 3;

async function gzipString(input: string): Promise<Uint8Array> {
  const stream = new Blob([input])
    .stream()
    .pipeThrough(new CompressionStream('gzip'));
  const buf = await new Response(stream).arrayBuffer();
  return new Uint8Array(buf);
}

export async function runDailyBackup(
  env: Env,
  dateStr = new Date().toISOString().slice(0, 10),
): Promise<{ ok: boolean; backupKey: string; deletedCount: number; error?: string }> {
  const backupKey = `backups/d1-${dateStr}.json.gz`;
  const now = Date.now();

  try {
    if (!env.STORAGE) {
      throw new Error('R2 STORAGE binding is not configured');
    }

    const [families, members, products, items, events, usage, meta] = await Promise.all([
      env.DB.prepare('SELECT * FROM families').all(),
      env.DB.prepare('SELECT * FROM family_members').all(),
      env.DB.prepare('SELECT * FROM sync_products').all(),
      env.DB.prepare('SELECT * FROM sync_pantry_items').all(),
      env.DB.prepare('SELECT * FROM sync_consumption_events').all(),
      env.DB.prepare('SELECT * FROM r2_usage_monthly').all(),
      env.DB.prepare('SELECT * FROM r2_objects_meta').all(),
    ]);

    const payload = JSON.stringify({
      exportedAt: new Date(now).toISOString(),
      tables: {
        families: families.results,
        family_members: members.results,
        sync_products: products.results,
        sync_pantry_items: items.results,
        sync_consumption_events: events.results,
        r2_usage_monthly: usage.results,
        r2_objects_meta: meta.results,
      },
    });

    const compressed = await gzipString(payload);
    await env.STORAGE.put(backupKey, compressed, {
      httpMetadata: { contentType: 'application/gzip' },
    });

    const listed = await env.STORAGE.list({ prefix: 'backups/d1-' });
    const sortedKeys = listed.objects
      .map((o) => o.key)
      .sort((a, b) => b.localeCompare(a)); // newest YYYY-MM-DD first
    const keysToDelete = sortedKeys.slice(BACKUP_RETENTION_DAYS);

    if (keysToDelete.length > 0) {
      await env.STORAGE.delete(keysToDelete);
    }

    await recordR2Operation(env, {
      classA: 2 + keysToDelete.length, // put + list + deletes
      putKey: backupKey,
      putSize: compressed.byteLength,
      deleteKeys: keysToDelete,
      nowMs: now,
    });

    await env.DB.prepare(
      `INSERT INTO backup_logs (backup_key, status, size_bytes, deleted_count, error_message, created_at)
       VALUES (?, 'ok', ?, ?, NULL, ?)`,
    )
      .bind(backupKey, compressed.byteLength, keysToDelete.length, now)
      .run();

    await sendDailyUsageSummary(env, {
      backupKey,
      backupSizeBytes: compressed.byteLength,
      deletedCount: keysToDelete.length,
      nowMs: now,
    });

    return {
      ok: true,
      backupKey,
      deletedCount: keysToDelete.length,
    };
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    console.error(
      JSON.stringify({
        event: 'daily_backup_failed',
        backupKey,
        message,
      }),
    );

    try {
      await env.DB.prepare(
        `INSERT INTO backup_logs (backup_key, status, size_bytes, deleted_count, error_message, created_at)
         VALUES (?, 'error', 0, 0, ?, ?)`,
      )
        .bind(backupKey, message, now)
        .run();
    } catch {
      // Ignore secondary D1 error
    }

    await sendTelegramAlert(
      env,
      `❌ [Despensa Livre] Falha no backup diário (${dateStr})\n` +
        `Arquivo: ${backupKey}\n` +
        `Erro: ${message}`,
    );

    return {
      ok: false,
      backupKey,
      deletedCount: 0,
      error: message,
    };
  }
}
