import type { Env } from './types.ts';

// Cloudflare R2 Free Tier monthly limits
export const R2_FREE_STORAGE_BYTES = 10 * 1024 * 1024 * 1024; // 10 GB
export const R2_FREE_CLASS_A_OPS = 1_000_000;
export const R2_FREE_CLASS_B_OPS = 10_000_000;

// Cloudflare Workers & D1 Free Tier daily limits
export const WORKERS_FREE_DAILY_REQUESTS = 100_000;
export const D1_FREE_DAILY_READS = 5_000_000;
export const D1_FREE_DAILY_WRITES = 100_000;

export const DAILY_ALERT_MILESTONES = [10, 25, 50, 70, 85, 95];

export const WARN_RATIO = 0.70;
export const HARD_BLOCK_RATIO = 0.85;

function currentDayKey(nowMs = Date.now()): string {
  return new Date(nowMs).toISOString().slice(0, 10);
}

function currentMonthKey(nowMs = Date.now()): string {
  return new Date(nowMs).toISOString().slice(0, 7);
}

export async function sendTelegramAlert(env: Env, text: string): Promise<boolean> {
  const token = env.TELEGRAM_BOT_TOKEN?.trim();
  const chatId = env.TELEGRAM_CHAT_ID?.trim();
  if (!token || !chatId) {
    console.warn(
      JSON.stringify({
        event: 'telegram_alert_skipped_unconfigured',
        text,
      }),
    );
    return false;
  }

  try {
    const res = await fetch(`https://api.telegram.org/bot${token}/sendMessage`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        chat_id: chatId,
        text,
        disable_web_page_preview: true,
      }),
    });
    if (!res.ok) {
      console.error(
        JSON.stringify({
          event: 'telegram_alert_failed',
          status: res.status,
        }),
      );
      return false;
    }
    return true;
  } catch (err) {
    console.error(
      JSON.stringify({
        event: 'telegram_alert_error',
        message: err instanceof Error ? err.message : String(err),
      }),
    );
    return false;
  }
}

async function getUsageSnapshot(env: Env, month: string): Promise<{
  storageBytes: number;
  classAOps: number;
  classBOps: number;
  warned70At: number | null;
  warned85At: number | null;
}> {
  const [storageRow, opsRow] = await Promise.all([
    env.DB.prepare('SELECT COALESCE(SUM(size_bytes), 0) AS total FROM r2_objects_meta')
      .first<{ total: number }>(),
    env.DB.prepare(
      `SELECT class_a_ops, class_b_ops, warned_70_at, warned_85_at
       FROM r2_usage_monthly
       WHERE month = ?`,
    )
      .bind(month)
      .first<{
        class_a_ops: number;
        class_b_ops: number;
        warned_70_at: number | null;
        warned_85_at: number | null;
      }>(),
  ]);

  return {
    storageBytes: storageRow?.total ?? 0,
    classAOps: opsRow?.class_a_ops ?? 0,
    classBOps: opsRow?.class_b_ops ?? 0,
    warned70At: opsRow?.warned_70_at ?? null,
    warned85At: opsRow?.warned_85_at ?? null,
  };
}

export async function checkUploadQuota(
  env: Env,
  incomingBytes: number,
  nowMs = Date.now(),
): Promise<{ blocked: boolean; reason?: string }> {
  const month = currentMonthKey(nowMs);
  const snap = await getUsageSnapshot(env, month);

  const projectedStorage = snap.storageBytes + incomingBytes;
  const projectedClassA = snap.classAOps + 1;

  const storageBlocked = projectedStorage >= R2_FREE_STORAGE_BYTES * HARD_BLOCK_RATIO;
  const classABlocked = projectedClassA >= R2_FREE_CLASS_A_OPS * HARD_BLOCK_RATIO;

  if (storageBlocked || classABlocked) {
    if (snap.warned85At === null) {
      await env.DB.prepare(
        `INSERT INTO r2_usage_monthly (month, class_a_ops, class_b_ops, warned_85_at)
         VALUES (?, 0, 0, ?)
         ON CONFLICT(month) DO UPDATE SET warned_85_at = COALESCE(warned_85_at, excluded.warned_85_at)`,
      )
        .bind(month, nowMs)
        .run();

      const mb = (projectedStorage / (1024 * 1024)).toFixed(1);
      await sendTelegramAlert(
        env,
        `🚨 [Despensa Livre] TRAVA DE COTA R2 ATIVADA (85% da cota gratuita)\n` +
          `Storage: ${mb} MB / 10240 MB\n` +
          `Uploads mês: ${projectedClassA} / ${R2_FREE_CLASS_A_OPS}\n` +
          `Novos uploads de fotos foram bloqueados para evitar cobranças.`,
      );
    }
    return {
      blocked: true,
      reason: 'Limite de proteção da cota gratuita R2 atingido (85%).',
    };
  }

  return { blocked: false };
}

export async function recordR2Operation(
  env: Env,
  opts: {
    classA?: number;
    classB?: number;
    putKey?: string;
    putSize?: number;
    deleteKeys?: string[];
    nowMs?: number;
  },
): Promise<void> {
  const nowMs = opts.nowMs ?? Date.now();
  const month = currentMonthKey(nowMs);
  const classA = opts.classA ?? 0;
  const classB = opts.classB ?? 0;

  const stmts = [
    env.DB.prepare(
      `INSERT INTO r2_usage_monthly (month, class_a_ops, class_b_ops)
       VALUES (?, ?, ?)
       ON CONFLICT(month) DO UPDATE SET
         class_a_ops = class_a_ops + excluded.class_a_ops,
         class_b_ops = class_b_ops + excluded.class_b_ops`,
    ).bind(month, classA, classB),
  ];

  if (opts.putKey !== undefined && opts.putSize !== undefined) {
    stmts.push(
      env.DB.prepare(
        `INSERT INTO r2_objects_meta (key, size_bytes, updated_at)
         VALUES (?, ?, ?)
         ON CONFLICT(key) DO UPDATE SET
           size_bytes = excluded.size_bytes,
           updated_at = excluded.updated_at`,
      ).bind(opts.putKey, opts.putSize, nowMs),
    );
  }

  if (opts.deleteKeys && opts.deleteKeys.length > 0) {
    for (const key of opts.deleteKeys) {
      stmts.push(env.DB.prepare('DELETE FROM r2_objects_meta WHERE key = ?').bind(key));
    }
  }

  await env.DB.batch(stmts);

  // Check 70% warning threshold once per month
  const snap = await getUsageSnapshot(env, month);
  const hit70 =
    snap.storageBytes >= R2_FREE_STORAGE_BYTES * WARN_RATIO ||
    snap.classAOps >= R2_FREE_CLASS_A_OPS * WARN_RATIO ||
    snap.classBOps >= R2_FREE_CLASS_B_OPS * WARN_RATIO;

  if (hit70 && snap.warned70At === null) {
    await env.DB.prepare('UPDATE r2_usage_monthly SET warned_70_at = ? WHERE month = ?')
      .bind(nowMs, month)
      .run();

    const mb = (snap.storageBytes / (1024 * 1024)).toFixed(1);
    await sendTelegramAlert(
      env,
      `⚠️ [Despensa Livre] R2 atingiu 70% da cota gratuita (${month})\n` +
        `Storage: ${mb} MB / 10240 MB\n` +
        `Uploads (Class A): ${snap.classAOps} / ${R2_FREE_CLASS_A_OPS}\n` +
        `Leituras (Class B): ${snap.classBOps} / ${R2_FREE_CLASS_B_OPS}`,
    );
  }
}

export async function trackDailyRequest(
  env: Env,
  opts: { reads?: number; writes?: number; nowMs?: number } = {},
): Promise<void> {
  const nowMs = opts.nowMs ?? Date.now();
  const day = currentDayKey(nowMs);
  const reads = opts.reads ?? 1;
  const writes = opts.writes ?? 0;

  try {
    await env.DB.prepare(
      `INSERT INTO daily_usage (day, worker_requests, d1_reads, d1_writes, last_alert_pct)
       VALUES (?, 1, ?, ?, 0)
       ON CONFLICT(day) DO UPDATE SET
         worker_requests = worker_requests + 1,
         d1_reads = d1_reads + excluded.d1_reads,
         d1_writes = d1_writes + excluded.d1_writes`,
    )
      .bind(day, reads, writes)
      .run();

    const row = await env.DB.prepare(
      `SELECT worker_requests, d1_reads, d1_writes, last_alert_pct
       FROM daily_usage
       WHERE day = ?`,
    )
      .bind(day)
      .first<{
        worker_requests: number;
        d1_reads: number;
        d1_writes: number;
        last_alert_pct: number;
      }>();
    if (!row) return;

    const reqPct = (row.worker_requests / WORKERS_FREE_DAILY_REQUESTS) * 100;
    const readPct = (row.d1_reads / D1_FREE_DAILY_READS) * 100;
    const writePct = (row.d1_writes / D1_FREE_DAILY_WRITES) * 100;
    const maxPct = Math.max(reqPct, readPct, writePct);

    let crossed = 0;
    for (const m of DAILY_ALERT_MILESTONES) {
      if (maxPct >= m && m > row.last_alert_pct) {
        crossed = m;
      }
    }

    if (crossed > 0) {
      await env.DB.prepare('UPDATE daily_usage SET last_alert_pct = ? WHERE day = ?')
        .bind(crossed, day)
        .run();

      await sendTelegramAlert(
        env,
        `📊 [Despensa Livre] Consumo diário atingiu ${crossed}% da cota grátis (${day})\n` +
          `• Workers Requests: ${row.worker_requests}/${WORKERS_FREE_DAILY_REQUESTS} (${reqPct.toFixed(1)}%)\n` +
          `• D1 Leituras: ${row.d1_reads}/${D1_FREE_DAILY_READS} (${readPct.toFixed(2)}%)\n` +
          `• D1 Escritas: ${row.d1_writes}/${D1_FREE_DAILY_WRITES} (${writePct.toFixed(1)}%)`,
      );
    }
  } catch (err) {
    console.error(
      JSON.stringify({
        event: 'track_daily_request_failed',
        message: err instanceof Error ? err.message : String(err),
      }),
    );
  }
}

export async function sendDailyUsageSummary(
  env: Env,
  opts: {
    backupKey: string;
    backupSizeBytes: number;
    deletedCount: number;
    nowMs?: number;
  },
): Promise<void> {
  const nowMs = opts.nowMs ?? Date.now();
  const yesterdayKey = currentDayKey(nowMs - 24 * 60 * 60 * 1000);
  const month = currentMonthKey(nowMs);

  const [dailyRow, r2Snap] = await Promise.all([
    env.DB.prepare(
      `SELECT worker_requests, d1_reads, d1_writes
       FROM daily_usage
       WHERE day = ?`,
    )
      .bind(yesterdayKey)
      .first<{ worker_requests: number; d1_reads: number; d1_writes: number }>(),
    getUsageSnapshot(env, month),
  ]);

  const wReq = dailyRow?.worker_requests ?? 0;
  const d1R = dailyRow?.d1_reads ?? 0;
  const d1W = dailyRow?.d1_writes ?? 0;

  const wPct = ((wReq / WORKERS_FREE_DAILY_REQUESTS) * 100).toFixed(2);
  const rPct = ((d1R / D1_FREE_DAILY_READS) * 100).toFixed(3);
  const wrPct = ((d1W / D1_FREE_DAILY_WRITES) * 100).toFixed(2);
  const r2Mb = (r2Snap.storageBytes / (1024 * 1024)).toFixed(2);
  const r2StoragePct = ((r2Snap.storageBytes / R2_FREE_STORAGE_BYTES) * 100).toFixed(3);
  const r2APct = ((r2Snap.classAOps / R2_FREE_CLASS_A_OPS) * 100).toFixed(3);
  const r2BPct = ((r2Snap.classBOps / R2_FREE_CLASS_B_OPS) * 100).toFixed(3);
  const bkpKb = (opts.backupSizeBytes / 1024).toFixed(1);

  await sendTelegramAlert(
    env,
    `📦 [Despensa Livre] Resumo Diário & Backup (${yesterdayKey})\n` +
      `✅ Backup: ${opts.backupKey} (${bkpKb} KB, ${opts.deletedCount} antigo(s) removido(s))\n\n` +
      `📈 Uso de ontem (cota diária grátis):\n` +
      `• Workers: ${wReq}/${WORKERS_FREE_DAILY_REQUESTS} (${wPct}%)\n` +
      `• D1 Leituras: ${d1R}/${D1_FREE_DAILY_READS} (${rPct}%)\n` +
      `• D1 Escritas: ${d1W}/${D1_FREE_DAILY_WRITES} (${wrPct}%)\n\n` +
      `💾 R2 no mês (${month}):\n` +
      `• Storage: ${r2Mb} MB / 10240 MB (${r2StoragePct}%)\n` +
      `• Uploads (Class A): ${r2Snap.classAOps}/${R2_FREE_CLASS_A_OPS} (${r2APct}%)\n` +
      `• Leituras (Class B): ${r2Snap.classBOps}/${R2_FREE_CLASS_B_OPS} (${r2BPct}%)`,
  );
}
