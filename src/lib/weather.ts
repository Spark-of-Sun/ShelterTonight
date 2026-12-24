// Live hazard alerts from the US National Weather Service (api.weather.gov): free, public, no key.
// We send only a point rounded to about 10 km, from our server, so the service never sees the visitor.
// Weather is a bonus: if the service is slow or down, the page simply shows no alert.
import { pickAlert, type Alert } from './hazards';

const KEEP_MS = 10 * 60_000, WAIT_MS = 1500;
const cache = new Map<string, { at: number; alert: Alert | null }>();

export async function hazardNear(lat: number, lng: number): Promise<Alert | null> {
  const cell = `${lat.toFixed(1)},${lng.toFixed(1)}`;
  const hit = cache.get(cell);
  if (hit && Date.now() - hit.at < KEEP_MS) return hit.alert;
  let alert: Alert | null = null;
  try {
    const res = await fetch(`https://api.weather.gov/alerts/active?point=${cell}`, {
      headers: { 'User-Agent': 'ShelterTonight (open source shelter finder)', Accept: 'application/geo+json' },
      signal: AbortSignal.timeout(WAIT_MS),
    });
    // 4xx means "outside the US" or similar: remember that too. 5xx is retried after a minute.
    if (res.ok) alert = pickAlert(((await res.json()).features ?? []).map((f: any) => f.properties));
    else if (res.status >= 500) throw new Error(String(res.status));
  } catch {
    cache.set(cell, { at: Date.now() - KEEP_MS + 60_000, alert: null });
    return null;
  }
  if (cache.size > 2000) cache.clear();
  cache.set(cell, { at: Date.now(), alert });
  return alert;
}
