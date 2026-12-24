// Reads what people type as a place: "98104", "Seattle", "Seattle,WA", "St Louis, Missouri", "Seattle WA 98104".
const STATES: Record<string, string> = {
  alabama: 'AL', alaska: 'AK', arizona: 'AZ', arkansas: 'AR', california: 'CA', colorado: 'CO', connecticut: 'CT', delaware: 'DE', 'district of columbia': 'DC',
  florida: 'FL', georgia: 'GA', hawaii: 'HI', idaho: 'ID', illinois: 'IL', indiana: 'IN', iowa: 'IA', kansas: 'KS', kentucky: 'KY', louisiana: 'LA', maine: 'ME',
  maryland: 'MD', massachusetts: 'MA', michigan: 'MI', minnesota: 'MN', mississippi: 'MS', missouri: 'MO', montana: 'MT', nebraska: 'NE', nevada: 'NV',
  'new hampshire': 'NH', 'new jersey': 'NJ', 'new mexico': 'NM', 'new york': 'NY', 'north carolina': 'NC', 'north dakota': 'ND', ohio: 'OH', oklahoma: 'OK',
  oregon: 'OR', pennsylvania: 'PA', 'puerto rico': 'PR', 'rhode island': 'RI', 'south carolina': 'SC', 'south dakota': 'SD', tennessee: 'TN', texas: 'TX',
  utah: 'UT', vermont: 'VT', virginia: 'VA', washington: 'WA', 'west virginia': 'WV', wisconsin: 'WI', wyoming: 'WY',
};
const CODES = new Set(Object.values(STATES));

const plain = (name: string) => name.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/['’`.]/g, '').replace(/[^a-z0-9]+/g, ' ').trim();
const short = (name: string) => name.replace(/\bsaint\b/g, 'st').replace(/\bfort\b/g, 'ft').replace(/\bmount\b/g, 'mt');
/** One spelling for the same name. places.search_key in the database is made by the same steps (private.place_key). */
export const placeKey = (name: string) => short(plain(name));

/** The ZIP code at the end of the text, if there is one. */
export const zipIn = (text: string) => text.trim().match(/(?:^|[\s,])(\d{5})(?:-\d{4})?$/)?.[1] ?? null;

/** What to look up, best reading first. "Santa Fe" is only a city; "Port Washington" may be a city or "Port" in Washington. */
export function readPlace(text: string): { key: string; state?: string }[] {
  const words = plain(text).split(' ').filter(Boolean), out: { key: string; state?: string }[] = [];
  for (const n of [3, 2, 1]) {
    if (words.length <= n) continue;
    const end = words.slice(-n).join(' '), state = STATES[end] ?? (n === 1 && CODES.has(end.toUpperCase()) ? end.toUpperCase() : undefined);
    if (state) { out.push({ key: short(words.slice(0, -n).join(' ')), state }); break; }
  }
  if (words.length) out.push({ key: short(words.join(' ')) });
  return out;
}
