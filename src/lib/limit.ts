// A small per-minute counter, kept in memory by each server instance. The database has its own limits as well.
const seen = new Map<string, { min: number; n: number }>();
/** True while `key` has made at most `max` requests this minute. */
export function slowDown(key: string, max: number, now = Date.now()): boolean {
  const min = Math.floor(now / 60_000), h = seen.get(key);
  if (!h || h.min !== min) { if (seen.size > 50_000) seen.clear(); seen.set(key, { min, n: 1 }); return true; }
  return ++h.n <= max;
}
