// GET /api/v1/shelters                    every listed shelter
// GET /api/v1/shelters?zip=98101          within ?radius miles (default 25, max 50) of a ZIP, nearest first
// GET /api/v1/shelters?lat=47.61&lng=-122.33
// Optional: group=men|women|families, open_now=1, mode=demo (sample shelters instead of real ones)
import type { APIRoute } from 'astro';
import { allShelters, modeOf, json, near, ATTRIBUTION } from '../../../lib/open';
import { geocode } from '../../../lib/util';
export const prerender = false;
export const GET: APIRoute = async ({ url }) => {
  const q = url.searchParams;
  const radius = Math.min(Math.max(Number(q.get('radius') ?? 25) || 25, 1), 50);
  try {
    let list = await allShelters(modeOf(url) === 'demo');
    let point: { lat: number; lng: number } | null = null;
    if (q.has('zip')) {
      const zip = String(q.get('zip'));
      if (!/^\d{5}$/.test(zip)) return json({ error: 'zip must be 5 digits' }, 400);
      point = await geocode(zip);
      if (!point) return json({ error: 'Unknown ZIP code' }, 404);
    } else if (q.has('lat') || q.has('lng')) {
      const lat = Number(q.get('lat')), lng = Number(q.get('lng'));
      if (!q.get('lat') || !q.get('lng') || !Number.isFinite(lat) || !Number.isFinite(lng) || Math.abs(lat) > 90 || Math.abs(lng) > 180) return json({ error: 'lat and lng must both be given as valid numbers' }, 400);
      point = { lat, lng };
    }
    const group = q.get('group');
    if (group) {
      if (!['men', 'women', 'families'].includes(group)) return json({ error: 'group must be men, women or families' }, 400);
      list = list.filter((s) => s.serves[group]);
    }
    if (q.get('open_now') === '1') list = list.filter((s) => s.status.open && s.intake.open_now);
    if (point) list = near(list, point.lat, point.lng, radius);   // last, because it keeps only the nearest 50
    return json({ ...ATTRIBUTION, mode: modeOf(url), updated_at: new Date().toISOString(), count: list.length, shelters: list });
  } catch { return json({ error: 'Temporarily unavailable' }, 503); }
};
