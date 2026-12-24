# ShelterTonight

**A free bed count you can trust tonight, because one person at the door answers for it.**

[![CI](https://github.com/Spark-of-Sun/ShelterTonight/actions/workflows/ci.yml/badge.svg)](https://github.com/Spark-of-Sun/ShelterTonight/actions/workflows/ci.yml)

A free bed on a screen can be gone by the time you arrive. ShelterTonight puts one person behind every number: each
shelter has one manager, one screen and three big buttons. Visitors see how old each count is, and a number nobody has
confirmed for 24 hours disappears.

<img src="docs/images/demo.png" alt="What a visitor sees, next to the front desk buttons that change it" width="820">

Built for the AWS "Amplify Your Ideas" competition (social good) on the **new AWS Amplify** (Gen 3).

> ⚠️ Sample data: every organization, shelter and phone number (555-01xx) is fictional (Seattle / King County).
> Weather alerts are real and live. For real help in the US, call **211**.

## Try it in two minutes

The site has two modes, and the button at the top of every page switches between them. **Demo** (the default during the hackathon)
shows only sample shelters and says so on every page. **Live** shows only real, approved shelters. The database keeps them apart,
so a sample can never appear in Live.

1. Open **`/demo`**. No account needed. Tap **Full** on the first shelter: the visitor's side says so and points to the next place.
2. Open the home page, press **Women**, type `98104`, and read the list: beds, how fresh the count is, and when each door closes.
3. Turn off JavaScript and do it again. It still works.

Checking claims? **[docs/JUDGING.md](docs/JUDGING.md)** lists where to verify each one.

## What is different

- **One shelter, one manager.** Each shelter has one manager and each organization one admin, held by unique indexes in the
  database. Only that manager can change its count, and row level security refuses everyone else, even the admin.
- **Counts that age honestly.** Under 4 hours: *Confirmed*. 4 to 24 hours: *Call first*. Older: the number is hidden.
- **It will not send you to the wrong door.** A full or closed shelter points to the next two that are open. Youth and veterans
  shelters are suggested only if you say you belong there.
- **Live hazard alerts** from the US National Weather Service, in plain words with one thing to do.
- **Made for bad phones.** Home page under 5 KB and a full page of results about 5 KB, gzipped. No JavaScript needed.
- **A noren for a door.** The orange cloth on top of the visitor pages is a noren, which a Japanese doorway hangs out when it is
  open. The orange is daidai-iro, always with dark text on it: white would fail contrast. axe-core finds no WCAG A or AA
  violations on the 23 pages checked.

| Visitor | Front desk |
|---|---|
| <img src="docs/images/results.png" alt="Search results on a phone" width="260"> | <img src="docs/images/dashboard.png" alt="The manager's page: free beds with large plus, minus and Full buttons" width="520"> |

## Who it is for

### People looking for a bed
No account, no name. Location is optional, rounded to about 1 km and never stored.

- Three big choices (Men, Women, Families with children), then "Use my location" or a ZIP code or city.
- A list by distance with free beds, a freshness label, open or closed, "Closing soon" for check-in,
  landmark, bus route, and **Call** and **Directions** buttons.
- Counts that age honestly: under 4 hours **Confirmed**, 4 to 24 hours **Call first**, older than 24 hours the number is hidden.
- "Full? Try these" suggests the next open places. Filters for open now, no ID, pets, wheelchair access, youth and veterans.
- Full details: entry rules, stay, access, travel and what to bring.
- English and Spanish, a large-text switch, and an emergency bar on every page (911, 988, 211, domestic violence hotline).
- A map that loads only when asked for, door posters with QR codes, and a "wrong information" report form.
- Works without JavaScript. The home page is under **5 KB** gzipped (10 KB unpacked; CI fails above 50 KB).

### Shelter organizations (`/dash`)
- **One admin per organization** adds shelters, makes them public, sets capacity and chooses each shelter's manager. The admin
  sees every count, report and change, can hand the role over, and cannot change a count.
- **One manager per shelter** gets one screen: **−**, **+**, **Full** and **Update status**. Nothing
  reaches visitors until **Save**, a lost connection or a second device is flagged, and a save can be undone.
- **Reports:** when a visitor says something is wrong, the admin sees their note next to what the listing says, asks the manager
  with one tap or edits the listing, and closes the report. No answer in 2 hours brings it back to the admin.
- **Activity** lists what each account has done. The admin also sees what every manager did.
- **Messages** between people who work together: managers and their admins, admins and ShelterTonight developers.
- A role guide, help on every page, and confirmation cards before high-impact actions.

### ShelterTonight developers (`/dev`)
Review new organizations, approve, reject with a reason, or suspend. Suspending hides all of an organization's listings at once.

### Other developers (`/developers`)
A free, read-only JSON API with live shelter data. Create a free **API account** at `/signup?for=api`, make a key at `/dash/api-keys`, and send it in the
`X-API-Key` header:

```bash
curl -H "X-API-Key: YOUR_KEY" "https://<site>/api/v1/shelters?zip=98101&group=women&open_now=1"
```

Search by ZIP or by point, filter by group or open now, or fetch one shelter. Limit: 10 requests per second per key.

## How it is built

| Part | Technology |
|---|---|
| Website | Astro with server rendering; React only on staff pages |
| Hosting | AWS Amplify Gen 3 (`@aws-amplifygen3/adapter-astro`) |
| Database | Amplify serverless PostgreSQL with row level security |
| Sign-in | Amplify sign-in (Better Auth) with email confirmation |
| Data access | Amplify Data API (PostgREST-compatible) |
| Weather | api.weather.gov, called from the server with a point rounded to about 10 km |
| Map | OpenStreetMap tiles and Leaflet, loaded on request |
| ZIP and city lookup | US Census 2024 data, stored in the database |

Developed with the AWS Amplify skill from the AWS Agent Toolkit ([proof](proof/README.md)).

## How the data is protected

- Row level security is on for every table. Visitors never read tables directly: they call functions that return
  only the public fields of approved shelters from approved organizations.
- Bed counts and status have no write permission. Only database functions can change them, and those check that
  the caller is that shelter's manager. An admin is refused even with a direct API request.
- Each organization sees only its own shelters, staff and reports.
- Invitations link to an account only through a confirmed email.
- API keys belong to API accounts only. The database refuses managers, admins and developers, and a key stops working if its owner gets a staff role.
- API keys are stored only as hashes and can be revoked at any time.
- The report form has invisible bot checks (signed token, minimum time, hidden field, per-address limit),
  so real visitors never see an extra step.
- The public demo page can change only sample counts, through one narrow database function. Samples reset themselves.
- `scripts/check-rls.mjs` runs 57 access-rule checks, including Live and Demo never mixing, isolation between two organizations, view-only admins and one manager per shelter.

## Project layout

```
amplify.jsonc          Amplify app: build settings and sign-in config
migrations/            Schema and access rules, US ZIP/city table, sample data, later changes
src/pages/             Visitor pages (home, results, shelter details, report, help, emergency, poster)
src/pages/dash/        Staff dashboard, messages, API keys
src/pages/dev/         Developer review
src/pages/api/v1/      Read-only shelter API (key required)
src/components/        Visitor components; staff/ holds the React islands
src/lib/               Backend client, weather, translations, helpers, API and bot-check code
tests/                 Unit tests: npm test
docs/                  Product requirements and research report
scripts/               Data generator, demo accounts, access-rule checks, log viewer
```

## Getting started

```bash
cp .env.example .env
npm ci
aws amplifygen3 local run
```

Full local setup, deployment, environment variables, verification and troubleshooting are in
**[DEPLOYMENT.md](DEPLOYMENT.md)**.
To put it online from the browser (AWS website, CloudShell, Cloudflare domain): **[AMPLIFY_DEPLOY.md](AMPLIFY_DEPLOY.md)**.

## Running costs

$0 on the Amplify Basic plan. No separately billed AWS services are used. See
[DEPLOYMENT.md](DEPLOYMENT.md#11-costs-and-free-plan-limits) for the free-plan allowances.

## Known limits

- Sample data only. No real shelter has joined yet.
- Distances are straight lines, not walking routes.
- The capacity form sets one check-in window for every day. Exceptions go in a note.
- A new location's map pin comes from its ZIP code's center unless coordinates are typed in.
- Not built yet: email reminders, CSV upload, listings of warming and cooling centers, text and voice access.
- Very old phones may not support current HTTPS. This still needs testing on a real device.
- The project was first called ShelterSafe. The planning documents and some internal ids still use that name.

## License

Code: MIT ([LICENSE](LICENSE)). Shelter data from the API: CC BY 4.0 ([LICENSE-DATA.md](LICENSE-DATA.md)).
