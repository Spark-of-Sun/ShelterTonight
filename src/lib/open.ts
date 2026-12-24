// Read-only shelter API (/api/v1). Every request needs an API key in the X-API-Key header.
// Keys are created at /dash/api-keys by API accounts; staff accounts cannot hold keys.
// Load protection, all free:
// - One in-memory copy of the shelter list is shared by every request for MEMORY_SECONDS,
//   so the database is read about once per MEMORY_SECONDS per server instance.
// - Key checks are remembered for KEY_SECONDS, so a revoked key stops within that time.
// - Each key may make PER_SECOND requests a second; each IP address may send FAILS_PER_MINUTE bad keys a minute.
import { createHash, randomBytes } from 'node:crypto';
import { anon } from './backend';
import { miles } from './geo';
import { keepDemoFresh } from './tonight';

const MEMORY_SECONDS = 10;
const KEY_SECONDS = 60;
const PER_SECOND = 10;
const FAILS_PER_MINUTE = 20;

const base = { 'Content-Type': 'application/json; charset=utf-8', 'Access-Control-Allow-Origin': '*', 'Cache-Control': 'private, no-store' };
export const json = (body: unknown, status = 200, extra: Record<string, string> = {}) =>
  new Response(JSON.stringify(body), { status, headers: { ...base, ...extra } });
export const notFound = (message = 'Not found') => json({ error: message }, 404);

export const ATTRIBUTION = { source: 'ShelterTonight', license: 'CC BY 4.0', license_url: 'https://creativecommons.org/licenses/by/4.0/', docs: '/developers' };

// ---- keys
export const hashKey = (key: string) => createHash('sha256').update(key).digest('hex');
export const newKey = () => { const key = `ss_${randomBytes(24).toString('base64url')}`; return { key, prefix: key.slice(0, 10), hash: hashKey(key) }; };

const keyCache = new Map<string, { id: number | null; at: number }>();
async function keyId(key: string): Promise<number | null> {
  if (!/^ss_[A-Za-z0-9_-]{32}$/.test(key)) return null;
  const hash = hashKey(key);
  const c = keyCache.get(hash);
  if (c && Date.now() - c.at < KEY_SECONDS * 1000) return c.id;
  const { data, error } = await anon().rpc('api_key_check', { p_hash: hash });
  if (error) throw new Error('unavailable');
  if (keyCache.size > 20000) keyCache.clear();
  keyCache.set(hash, { id: data ?? null, at: Date.now() });
  return data ?? null;
}

// ---- simple in-memory counters (per server instance)
const perSec = new Map<string, { sec: number; n: number }>();
const fails = new Map<string, { min: number; n: number }>();
function bump(map: Map<string, any>, k: string, unit: number) {
  const slot = Math.floor(Date.now() / unit), h = map.get(k);
  if (!h || (h.sec ?? h.min) !== slot) { if (map.size > 50000) map.clear(); map.set(k, unit === 1000 ? { sec: slot, n: 1 } : { min: slot, n: 1 }); return 1; }
  return ++h.n;
}

/** Returns a Response to send instead of the API result, or null when the request may continue. */
export async function guard(request: Request, ip: string): Promise<Response | null> {
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: { ...base, 'Access-Control-Allow-Headers': 'X-API-Key', 'Access-Control-Allow-Methods': 'GET' } });
  if (request.method !== 'GET') return json({ error: 'Read only. Use GET.' }, 405);
  const f = fails.get(ip);
  if (f && f.min === Math.floor(Date.now() / 60000) && f.n >= FAILS_PER_MINUTE) return json({ error: 'Too many bad keys. Wait a minute.' }, 429, { 'Retry-After': '60' });
  const key = request.headers.get('x-api-key') ?? '';
  let id: number | null;
  try { id = await keyId(key); } catch { return json({ error: 'Temporarily unavailable' }, 503); }
  if (!id) {
    bump(fails, ip, 60000);
    return json({ error: key ? 'Unknown or revoked API key.' : 'Missing API key. Send it in the X-API-Key header. Get one with a free API account: /developers.' }, 401);
  }
  if (bump(perSec, `k${id}`, 1000) > PER_SECOND) return json({ error: 'Too many requests. Limit is 10 per second per key.' }, 429, { 'Retry-After': '1' });
  return null;
}

// Prefer the address the adapter reports; a client can put anything at the front of X-Forwarded-For.
export function clientIp(request: Request, fallback?: string): string {
  return fallback || request.headers.get('x-forwarded-for')?.split(',').pop()?.trim() || 'unknown';
}

// ---- data
const cache = new Map<boolean, { at: number; data: any[] }>();
const pending = new Map<boolean, Promise<any[]>>();
/** Real shelters, or the samples when `demo` is set. Never both. */
export async function allShelters(demo = false): Promise<any[]> {
  const c = cache.get(demo);
  if (c && Date.now() - c.at < MEMORY_SECONDS * 1000) return c.data;
  if (!pending.has(demo)) pending.set(demo, (async () => {
    try {
      if (demo) await keepDemoFresh();
      const { data, error } = await anon().rpc('open_shelters', { p_demo: demo });
      if (error) throw new Error(error.message);
      cache.set(demo, { at: Date.now(), data: data ?? [] });
      return data ?? [];
    } finally { pending.delete(demo); }
  })());
  try { return await pending.get(demo)!; } catch { if (c) return c.data; throw new Error('unavailable'); }
}
export const modeOf = (url: URL) => (url.searchParams.get('mode') === 'demo' ? 'demo' : 'live');

export const near = (list: any[], lat: number, lng: number, max: number) =>
  list.map((s) => ({ ...s, distance_miles: Math.round(miles(lat, lng, s.lat, s.lng) * 10) / 10 }))
    .filter((s) => s.distance_miles <= max)
    .sort((a, b) => a.distance_miles - b.distance_miles)
    .slice(0, 50);
