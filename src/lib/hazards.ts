// Turns official weather alerts into the few kinds that matter to someone outside tonight.
export type Kind = 'Cold' | 'Snow' | 'Heat' | 'Flood' | 'Wind' | 'Air';
export type Alert = { kind: Kind; icon: string; event: string; ends: string | null; severity: string };

const RULES: [RegExp, Kind, string][] = [
  [/cold|chill|freez|frost/i, 'Cold', '🥶'],
  [/winter|snow|blizzard|ice storm|avalanche/i, 'Snow', '🌨️'],
  [/heat/i, 'Heat', '🥵'],
  [/flood|tsunami|surge/i, 'Flood', '🌊'],
  [/wind|tornado|thunderstorm|hurricane|tropical/i, 'Wind', '💨'],
  [/fire|smoke|air quality|ashfall/i, 'Air', '😷'],
];
const RANK: Record<string, number> = { Extreme: 3, Severe: 2, Moderate: 1 };

export function classify(event: string): [Kind, string] | null {
  if (/marine|small craft|gale|rip current|surf|freezing spray|test/i.test(event)) return null;   // at sea, or not real
  const r = RULES.find(([re]) => re.test(event));
  return r ? [r[1], r[2]] : null;
}

/** The single most serious alert that matters on foot, or null. */
export function pickAlert(list: any[], now = Date.now()): Alert | null {
  let best: Alert | null = null;
  for (const p of list) {
    const k = classify(String(p?.event ?? ''));
    const ends = p?.ends ?? p?.expires ?? null;
    if (!k || p.status !== 'Actual' || p.messageType === 'Cancel' || !RANK[p.severity] || (ends && Date.parse(ends) <= now)) continue;
    if (!best || RANK[p.severity] > RANK[best.severity]) best = { kind: k[0], icon: k[1], event: p.event, ends, severity: p.severity };
  }
  return best;
}
