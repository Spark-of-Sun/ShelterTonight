import { readFile } from 'node:fs/promises';
// The home page has to open on a weak signal: everything it loads must stay under 50 KB, uncompressed.
//   npm run check:size -- http://localhost:3000
const base = process.argv[2] ?? 'http://localhost:4321', LIMIT = 50_000;
const page = await fetch(base);
if (!page.ok) throw new Error(`home page answered ${page.status}`);
const html = await page.text();
const files = [...html.matchAll(/<(?:script|img|link)\b[^>]*?(?:src|href)="([^"]+)"/g)].map((m) => new URL(m[1], base)).filter((u) => u.origin === new URL(base).origin);
let total = Buffer.byteLength(html);
console.log(`${total}  home page`);
for (const u of new Set(files.map(String))) { 
  const r = await fetch(u), path = new URL(u).pathname;
  // On Amplify, static files come from the CDN. The app server alone does not have them, so read them from the build.
  const n = r.ok ? (await r.arrayBuffer()).byteLength : (await readFile(`.amplify/static${path}`)).byteLength;
  total += n; console.log(`${n}  ${path}`);
}
console.log(`${total}  total, limit ${LIMIT}`);
if (total > LIMIT) { console.error('Too big'); process.exitCode = 1; }
