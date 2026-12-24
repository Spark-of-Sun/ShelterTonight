// One-time generator: writes the ZIP/city lookup migration, the demo-data migration and public/offline.html.
// Run: node scripts/gen-data.mjs   (needs the Census Gazetteer files in data/raw/, see README)
// Do not re-run after the migrations are applied anywhere: an applied migration must never change.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { orgs, shelters, members } from '../data/seattle-demo.mjs';

const q = (v) => (v === undefined || v === null || v === '' ? 'null' : `'${String(v).replace(/'/g, "''")}'`);
const b = (v) => (v === undefined || v === null ? 'null' : v ? 'true' : 'false');

// ---------- ZIP and city lookup (US Census Gazetteer 2024, public domain)
function rows(file) {
  const [head, ...lines] = readFileSync(file, 'utf8').trim().split('\n');
  const cols = head.split('\t').map((c) => c.trim());
  return lines.map((l) => Object.fromEntries(l.split('\t').map((v, i) => [cols[i], v.trim()])));
}
const zips = rows('data/raw/2024_Gaz_zcta_national.txt');
const placeMap = new Map();
for (const p of rows('data/raw/2024_Gaz_place_national.txt')) {
  const name = p.NAME.replace(/ (city and borough|city|town|village|CDP|borough|municipality|comunidad|zona urbana|urban county|metropolitan government.*|consolidated government.*|unified government.*)$/i, '').replace(/ \(balance\)$/, '');
  const key = `${name.toLowerCase()}|${p.USPS}`;
  const land = Number(p.ALAND);
  if (!placeMap.has(key) || placeMap.get(key).land < land)
    placeMap.set(key, { name, state: p.USPS, lat: (+p.INTPTLAT).toFixed(4), lng: (+p.INTPTLONG).toFixed(4), land });
}
let sql = `-- us zip and city lookup
-- US Census Bureau 2024 Gazetteer files (ZCTA and places), public domain. Used to turn a typed ZIP or city into a point.
create table public.zip_codes (zip text primary key, lat double precision not null, lng double precision not null);
create table public.places (id bigint generated always as identity primary key, name text not null,
  name_key text generated always as (lower(name)) stored, state text not null, lat double precision not null, lng double precision not null, land_area bigint);
create index places_name_key_idx on public.places (name_key);
alter table public.zip_codes enable row level security;
alter table public.places enable row level security;
create policy "zip_public_read" on public.zip_codes for select to anon, authenticated using (true);
create policy "places_public_read" on public.places for select to anon, authenticated using (true);
grant select on public.zip_codes, public.places to anon, authenticated;
`;
const chunk = (arr, n) => Array.from({ length: Math.ceil(arr.length / n) }, (_, i) => arr.slice(i * n, i * n + n));
// The backend accepts at most 1 MiB per migration, so the data goes in several files.
const stamps = ['20261222125945', '20261222125946', '20261222125948', '20261222125949', '20261222125950', '20261222125951', '20261222125952'];
const files = [sql];
const add = (stmt) => { if (files[files.length - 1].length + stmt.length > 700_000) files.push('-- us zip and city lookup (continued)\n'); files[files.length - 1] += stmt; };
for (const c of chunk(zips, 1000))
  add(`insert into public.zip_codes (zip, lat, lng) values\n${c.map((z) => `('${z.GEOID}',${(+z.INTPTLAT).toFixed(4)},${(+z.INTPTLONG).toFixed(4)})`).join(',\n')};\n`);
for (const c of chunk([...placeMap.values()], 1000))
  add(`insert into public.places (name, state, lat, lng, land_area) values\n${c.map((p) => `(${q(p.name)},'${p.state}',${p.lat},${p.lng},${p.land})`).join(',\n')};\n`);
if (files.length > stamps.length) throw new Error('too many lookup files');
files.forEach((f, i) => writeFileSync(`migrations/${stamps[i]}_us_zip_and_city_lookup${i ? '_part' + (i + 1) : ''}.sql`, f));
console.log(`zip_codes: ${zips.length}, places: ${placeMap.size}`);

// ---------- Seattle demo data
const orgId = (k) => `(select id from public.organizations where legal_name = ${q(orgs.find((o) => o.key === k).name)})`;
let demo = `-- seattle demo data
-- Fictional organizations, shelters and phone numbers (555-01xx) for the hackathon demo. All rows are marked is_demo.
`;
for (const o of orgs)
  demo += `insert into public.organizations (legal_name, org_type, website, public_phone, service_area, status, is_demo, created_by, agreed_at, proof)
values (${q(o.name)}, '${o.type}', ${q(o.website)}, ${q(o.phone)}, ${q(o.area)}, '${o.status}', true, null, now(), 'Demo organization: no verification performed.');\n`;
shelters.forEach((s, i) => {
  demo += `insert into public.shelters (id, org_id, name, address, city, zip, lat, lng, phone, landmark, bus_stop, bus_route, free_ride, directions,
  serves_men, serves_women, serves_families, serves_youth, serves_veterans, gender_policy, age_limits, children_policy, id_policy,
  checkout_time, cost, max_stay, curfew, meals, showers, bag_limits, main_rules, accepts_pets, pet_policy, wheelchair, languages,
  what_to_bring, approval, is_demo)
values ('00000000-0000-4000-8000-${String(i + 1).padStart(12, '0')}', ${orgId(s.org)}, ${q(s.name)}, ${q(s.address)}, ${q(s.city)}, ${q(s.zip)}, ${s.lat}, ${s.lng},
  ${q(s.phone)}, ${q(s.landmark)}, ${q(s.bus_stop)}, ${q(s.bus_route)}, ${q(s.free_ride)}, ${q(s.directions)},
  ${b(!!s.men)}, ${b(!!s.women)}, ${b(!!s.families)}, ${b(!!s.youth)}, ${b(!!s.veterans)}, ${q(s.gender)}, ${q(s.age)}, ${q(s.children)}, ${q(s.id_policy)},
  ${q(s.checkout)}, ${q(s.cost)}, ${q(s.max_stay)}, ${q(s.curfew)}, ${q(s.meals)}, ${q(s.showers)}, ${q(s.bags)}, ${q(s.rules)}, ${b(s.pets)}, ${q(s.pet_policy)},
  ${b(s.wheelchair)}, ${q(s.languages)}, ${q(s.bring)}, '${s.approval || 'approved'}', true);\n`;
  const id = `'00000000-0000-4000-8000-${String(i + 1).padStart(12, '0')}'`;
  demo += `insert into public.shelter_hours (shelter_id, day, intake_start, intake_end) select ${id}, d, '${s.hours[0]}', '${s.hours[1]}' from generate_series(0, 6) d;\n`;
  for (const [grp, [cap, free, mins, unit]] of Object.entries(s.beds))
    demo += `insert into public.availability (shelter_id, grp, capacity, free_count, unit, updated_at, updated_by_name) values (${id}, '${grp}', ${cap}, ${free}, '${unit || 'beds'}', now() - interval '${mins} minutes', 'Demo manager');\n`;
});
for (const m of members) {
  demo += `insert into public.memberships (org_id, invite_email, display_name, role) values (${orgId(m.org)}, ${q(m.email)}, ${q(m.name)}, '${m.role}');\n`;
  for (const i of m.shelters || [])
    demo += `insert into public.assignments (membership_id, shelter_id) select id, '00000000-0000-4000-8000-${String(i + 1).padStart(12, '0')}' from public.memberships where invite_email = ${q(m.email)};\n`;
}
demo += `insert into public.reports (shelter_id, reason, note, times) values ('00000000-0000-4000-8000-000000000001', 'full', 'Demo report: they said they were full at 9 PM.', 2);\n`;
writeFileSync('migrations/20261222130000_seattle_demo_data.sql', demo);

// ---------- static fallback page (works when the backend is down)
mkdirSync('public', { recursive: true });
writeFileSync('public/offline.html', `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>ShelterTonight: emergency numbers</title><style>body{font:18px/1.5 system-ui,sans-serif;max-width:40rem;margin:0 auto;padding:1rem;color:#111}a{color:#a84300}li{margin:.4rem 0}.b{background:#fff3cd;padding:.6rem;border:2px solid #8a6d00}</style></head><body>
<h1>ShelterTonight</h1><p class="b">Bed counts are not available right now. Please call before you travel.</p>
<h2>Emergency numbers</h2><ul>
<li><a href="tel:911">911</a>: immediate danger</li><li><a href="tel:988">988</a>: mental health crisis</li>
<li><a href="tel:211">211</a>: local services and shelter referrals</li>
<li><a href="tel:18007997233">1-800-799-7233</a>: National Domestic Violence Hotline (or text START to 88788)</li>
<li><a href="tel:18007862929">1-800-786-2929</a>: National Runaway Safeline (youth)</li>
<li><a href="tel:18774243838">1-877-424-3838</a>: homeless veterans line</li></ul>
</body></html>
`);
console.log('demo shelters:', shelters.length, '| offline.html written');
