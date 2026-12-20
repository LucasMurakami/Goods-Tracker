const buckets = new Map<string, number[]>();

function extractClientIp(request: Request): string {
  const cfIp = request.headers.get('CF-Connecting-IP')?.trim();
  if (cfIp) return cfIp;

  const xff = request.headers.get('X-Forwarded-For');
  if (xff) {
    const first = xff.split(',')[0]?.trim();
    if (first) return first;
  }
  return 'unknown';
}

export function checkRateLimit(
  request: Request,
  bucket: string,
  maxRequests: number,
  windowMs: number,
): { allowed: true } | { allowed: false; retryAfterSec: number } {
  const now = Date.now();
  const cutoff = now - windowMs;
  const key = `${bucket}:${extractClientIp(request)}`;

  const existing = buckets.get(key) ?? [];
  const active = existing.filter((ts) => ts > cutoff);

  if (active.length >= maxRequests) {
    buckets.set(key, active);
    const oldest = active[0] ?? now;
    const retryAfterSec = Math.max(1, Math.ceil((oldest + windowMs - now) / 1000));
    return { allowed: false, retryAfterSec };
  }

  active.push(now);
  buckets.set(key, active);

  if (buckets.size > 1000) {
    for (const [k, timestamps] of buckets.entries()) {
      const pruned = timestamps.filter((ts) => ts > cutoff);
      if (pruned.length === 0) {
        buckets.delete(k);
      } else {
        buckets.set(k, pruned);
      }
    }
  }

  return { allowed: true };
}

export function resetRateLimitsForTest(): void {
  buckets.clear();
}
