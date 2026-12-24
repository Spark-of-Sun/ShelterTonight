import { anon } from './backend';
import { readPlace, zipIn } from './places';
import { FRESH_FOR, HIDE_AFTER } from './limits';

export const GROUPS = ['men', 'women', 'families'] as const;
export type Group = (typeof GROUPS)[number];

/** A shelter in a link: its short name, or the long id on older posters. */
export const isShelterRef = (x: unknown): x is string => typeof x === 'string' && /^[a-z0-9-]{1,80}$/i.test(x);

/** A shelter's address on this site: /98104/pioneer-square-womens-place (the state if it has no ZIP code). */
export const shelterPath = (s: { slug: string; zip?: string | null; state?: string }) => `/${s.zip || (s.state ?? 'us').toLowerCase()}/${s.slug}`;

/** Under 4 h: Confirmed. 4 to 24 h: Call first. Older: the number is hidden. */
export function freshness(updatedAt: string | null): 'confirmed' | 'callFirst' | 'hidden' {
  if (!updatedAt) return 'hidden';
  const h = (Date.now() - new Date(updatedAt).getTime()) / 36e5;
  return h < FRESH_FOR ? 'confirmed' : h <= HIDE_AFTER ? 'callFirst' : 'hidden';
}

export function ageText(updatedAt: string | null, t: any): string {
  if (!updatedAt) return t.never;
  const m = Math.max(0, Math.round((Date.now() - new Date(updatedAt).getTime()) / 6e4));
  return m < 60 ? `${m} ${t.minutes} ${t.ago}` : `${Math.round(m / 60)} ${t.hours} ${t.ago}`;
}

export function clock(time: string | null, lang = 'en'): string {
  if (!time) return '';
  const [h, m] = time.split(':').map(Number);
  if (lang === 'es') return `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
  return `${h % 12 || 12}${m ? ':' + String(m).padStart(2, '0') : ''} ${h < 12 ? 'AM' : 'PM'}`;
}

/** The number to dial, without an extension: "206-555-0142 ext. 3" must not become one long number. */
export const tel = (p: string | null) => (p ? `tel:${p.replace(/\s*(ext|x|#|,|;|\/|\bor\b).*$/i, '').replace(/[^\d+]/g, '')}` : '');
export const mapsLink = (lat: number, lng: number) => `https://www.google.com/maps/dir/?api=1&destination=${lat},${lng}&travelmode=walking`;

/** Turns typed ZIP or "City, ST" into a point. Returns null when not found; throws when the database cannot answer. */
export async function geocode(input: string): Promise<{ lat: number; lng: number; label: string; area: string } | null> {
  const text = input.trim().slice(0, 80), zip = zipIn(text);
  if (zip) {
    const { data, error } = await anon().from('zip_codes').select('lat,lng').eq('zip', zip).maybeSingle();
    if (error) throw new Error('unavailable');   // an outage must not look like a mistyped ZIP code
    if (data) return { lat: data.lat, lng: data.lng, label: zip, area: `zip:${zip.slice(0, 3)}` };
  }
  for (const { key, state } of readPlace(zip ? text.replace(/[\s,]*\d{5}(-\d{4})?$/, '') : text)) {
    let q = anon().from('places').select('name,state,lat,lng').eq('search_key', key);
    if (state) q = q.eq('state', state);
    const { data, error } = await q.order('land_area', { ascending: false }).limit(1);
    if (error) throw new Error('unavailable');
    const p = data?.[0];
    if (p) return { lat: p.lat, lng: p.lng, label: `${p.name}, ${p.state}`, area: gridArea(p.lat, p.lng) };
  }
  return null;
}

/** About 10 km grid cell: broad enough that it never points at a person. */
export const gridArea = (lat: number, lng: number) => `g:${(Math.round(lat * 10) / 10).toFixed(1)},${(Math.round(lng * 10) / 10).toFixed(1)}`;

export function isGroup(g: unknown): g is Group {
  return typeof g === 'string' && (GROUPS as readonly string[]).includes(g);
}

/** Only allow relative paths, so links like ?back=//evil.com cannot redirect elsewhere. */
export const safeBack = (b: string | null) => (b && /^\/(?!\/)[^\\\s\x00-\x1f]*$/.test(b) ? b : '/');
