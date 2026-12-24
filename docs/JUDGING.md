# Evidence guide

Where to find and check each claim, arranged by the competition's four criteria. Every line points to a page, a file or a
command. The site has two modes: Live shows only real shelters (none has joined yet) and Demo shows only labelled samples. It opens in Demo; press **Exit demo mode** at the top for Live. Weather alerts are real.

## Fastest check (two minutes, no account)

1. Open `/demo`. Tap **Full** on the first shelter. The visitor's side changes and points to the next place.
2. Open `/results?g=women&q=98104&mode=demo`. Read a card: free beds, how fresh the count is, when the door closes.
3. Run `npm ci && npm test`. No backend is needed.

## 1. Technical innovation and originality

| Claim | Check it |
|---|---|
| One manager per shelter and one admin per organization, held by unique indexes, not just by the screens | `migrations/20261224120000_one_admin_one_manager.sql` |
| Bed counts lose trust with age and then disappear | `freshness()` in `src/lib/util.ts` |
| The database is the security boundary: an organization's own admin cannot change a bed count, even with a direct API call | `migrations/20261222125943_core_schema_and_access_rules.sql`, `npm run check:rls` |
| Amplify Gen 3 has no scheduled jobs, so sample data restages itself when someone searches | `migrations/20261224060500_demo_keeps_itself_fresh.sql` |

## 2. Craft and execution

| Claim | Check it |
|---|---|
| Unit tests and a production build on every push | `.github/workflows/ci.yml` |
| Live and Demo are separated in the database, and every public database function and the API default to Live | `migrations/20261224180000_live_and_demo.sql` |
| 57 access rules tested as real signed-in users | `scripts/check-rls.mjs` |
| No WCAG 2.2 A or AA violations found by axe-core on 23 visitor and staff pages (24 December 2026, automated checks only) | Run axe on any page |
| Small pages: home under 5 KB (CI fails above 50 KB unpacked), results about 5 KB, gzipped | `npm run check:size -- <url>`, `curl -s <url> \| gzip -9 \| wc -c` |
| Works without JavaScript | Turn it off and repeat the fastest check |
| Fails gently: weather times out after 1.5 seconds, and a database failure still shows emergency numbers | `src/lib/weather.ts`, `src/pages/500.astro`, `public/offline.html` |
| Someone else can run it | [DEPLOYMENT.md](../DEPLOYMENT.md), tested from an empty database |

## 3. Usefulness and impact

- **Who it is for:** someone with an old or borrowed phone who needs a bed tonight, and the front-desk worker who knows the real count.
- **The problem:** HUD's January 2026 count found
  [698,425 people](https://wrenews.com/hud-2026-homelessness-count-698425-down-6-percent/) experiencing homelessness in one
  night. A full or closed shelter costs one of them a walk, a fare and perhaps the last open door.
- **What helps them:** fresh counts, closing times, "Full? Try these", large text, Spanish, a screen to show a passer-by, door posters
  with QR codes, live hazard alerts, 211 and crisis lines on every page.
- **What is not proven yet:** no real shelter has joined and there is no user study. See [research-report.md](research-report.md) for the pilot plan.

## 4. Creativity and storytelling

The article and video open with the problem, show one shelter filling up and the visitor's phone changing, and share what went wrong
along the way. The planning documents are kept as they were written: [PRD.md](PRD.md), [research-report.md](research-report.md).

## Competition requirements

| Requirement | Where |
|---|---|
| Amplify skill installed and used | [proof/](../proof/README.md) |
| Amplify front end on the free Basic plan | `amplify.jsonc`, [DEPLOYMENT.md](../DEPLOYMENT.md#11-costs-and-free-plan-limits) |
| Public repository with an OSI license and README | [LICENSE](../LICENSE) (MIT), [README.md](../README.md) |
| Category | Social good, `#social-good` |
