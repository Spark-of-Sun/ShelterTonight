// The search for tonight: shared by the results page and the "Try both sides" demo.
import { anon } from './backend';
import { freshness } from './util';

export type Point = { lat: number; lng: number };
export type Filters = { open?: boolean; noid?: boolean; pets?: boolean; wheel?: boolean; youth?: boolean; vet?: boolean };

/** "Tonight" reaches this far ahead: a morning search still includes doors that open this evening. */
export const TONIGHT_MIN = 14 * 60;

let lastFresh = 0;
/** Sample listings have no staff, so the database restages them when they get old. Real listings are never touched. */
export async function keepDemoFresh() {
  if (Date.now() - lastFresh < 60_000) return;
  lastFresh = Date.now();
  try { await anon().rpc('demo_keep_fresh'); } catch { /* the search still works with older counts */ }
}

export type Totals = { shelters: number; beds: number; beds_free: number; rooms: number; rooms_free: number };
const totals = new Map<boolean, { at: number; data: Totals }>();
/** Numbers for the front page, remembered for 30 seconds. Null when the database is slow or down: the page works without them. */
export async function shelterTotals(demo: boolean): Promise<Totals | null> {
  const c = totals.get(demo);
  if (c && Date.now() - c.at < 30_000) return c.data;
  const ask = (async () => {
    if (demo) await keepDemoFresh();
    const { data, error } = await anon().rpc('shelter_totals', { p_demo: demo });
    if (error || !data) return null;
    if (data.shelters > 0) totals.set(demo, { at: Date.now(), data });   // zero is not remembered: the first shelter shows at once
    return data as Totals;
  })().catch(() => null);
  return Promise.race([ask, new Promise<null>((r) => setTimeout(() => r(null), 2000))]);
}

/** Shelters for a group near a point, nearest first, each with minutes until its door opens and closes. Null when the backend is down. */
export async function searchTonight(point: Point, group: string, f: Filters = {}, demo = false): Promise<any[] | null> {
  if (demo) await keepDemoFresh();
  const { data, error } = await anon().rpc('search_shelters', {
    p_lat: point.lat, p_lng: point.lng, p_group: group, p_open_now: !!f.open, p_no_id: !!f.noid, p_pets: !!f.pets,
    p_wheelchair: !!f.wheel, p_youth: !!f.youth, p_veterans: !!f.vet, p_limit: 20, p_demo: demo,
  });
  if (error) return null;
  const rows = data ?? [];
  if (!rows.length) return rows;
  const { data: win, error: e2 } = await anon().rpc('intake_windows', { p_ids: rows.map((s: any) => s.id) });
  if (e2) return null;
  const byId = new Map((win ?? []).map((w: any) => [w.id, w]));
  const none = { opens_in: null, closes_in: null, opens_at: null, closes_at: null, for_youth: false, for_veterans: false };
  return rows.map((s: any) => ({ ...s, ...none, ...(byId.get(s.id) as any) }));
}

export const opensTonight = (s: any) => s.status === 'open' && s.opens_in !== null && s.opens_in <= TONIGHT_MIN;
export const knownFull = (s: any) => s.free_count === 0 && freshness(s.updated_at) !== 'hidden';
/** A youth or veterans shelter may turn everyone else away, so it needs the visitor to say they belong. */
export const needsGroup = (s: any, f: Filters) => (s.for_youth && !f.youth) || (s.for_veterans && !f.vet);

/** Can this person still get in here tonight, as far as we know? */
export const possible = (s: any, f: Filters) => (opensTonight(s) || (s.status === 'open' && !s.has_hours)) && !knownFull(s) && !needsGroup(s, f);
/** For a shelter that is full or closed: the next two nearest places that are not. */
export const tryInstead = (s: any, rows: any[], f: Filters) => (possible({ ...s, for_youth: false, for_veterans: false }, f) ? [] : rows.filter((a) => a.id !== s.id && possible(a, f)).slice(0, 2));

/** Clock time in the shelter's own time zone. */
export const clockAt = (when: string | number, tz: string, lang: string) =>
  new Date(when).toLocaleTimeString(lang === 'es' ? 'es-US' : 'en-US', { timeZone: tz, hour: 'numeric', minute: '2-digit' }).replace(':00', '');
