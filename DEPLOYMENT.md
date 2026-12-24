# Deploying ShelterTonight to AWS Amplify

This guide covers running ShelterTonight on your computer and deploying it to the **new AWS Amplify** (Gen 3)
on the free Basic plan. One deploy creates the website, the PostgreSQL database and sign-in.
Nothing here uses a separately billed AWS service: no SES, SMS, S3 or paid maps.

All commands run from the project folder.

Just want it online from the browser, with CloudShell and a domain on Cloudflare? Follow [AMPLIFY_DEPLOY.md](AMPLIFY_DEPLOY.md).

## Contents

1. [Requirements](#1-requirements)
2. [Environment variables](#2-environment-variables)
3. [Run locally](#3-run-locally)
4. [Deploy to preview](#4-deploy-to-preview)
5. [Set the report secret](#5-set-the-report-secret)
6. [Create the demo accounts](#6-create-the-demo-accounts)
7. [Verify the live site](#7-verify-the-live-site)
8. [Deploy to production](#8-deploy-to-production)
9. [GitHub and automatic deploys](#9-github-and-automatic-deploys)
10. [Database changes](#10-database-changes)
11. [Costs and free-plan limits](#11-costs-and-free-plan-limits)
12. [Troubleshooting](#12-troubleshooting)

## 1. Requirements

| Tool | Version | Why |
|---|---|---|
| Node.js | 22.18 or later (tested on 24) | Build and dev server |
| AWS CLI v2 | latest | `aws amplifygen3` commands: [install guide](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) |
| Docker | any recent | Local backend (database, sign-in, Data API, test mail inbox) |
| jq | any | Only for the verification step |

AWS account setup, once:

1. Sign in as an **IAM user, not the root user**: `aws login`, or `aws configure` with that user's access keys.
   For a hackathon, an IAM user with `AdministratorAccess` is simplest. Amplify creates IAM roles for the app,
   so it needs IAM permissions.
2. Check access: `aws amplifygen3 app list` prints your apps or "No apps found".
3. Recommended: create a $5 budget alert in the AWS Billing console.

## 2. Environment variables

Copy the example and fill it in. `.env` is ignored by git.

```bash
cp .env.example .env
openssl rand -hex 32     # paste the result as REPORT_SECRET
```

| Variable | Used by | Local value | Deployed |
|---|---|---|---|
| `AMPLIFY_BACKEND_URL` | App | `http://localhost:3001` | Set by Amplify automatically |
| `AMPLIFY_BACKEND_PUBLISHABLE_KEY` | App | `hpk_v1.local` | Set by Amplify automatically |
| `REPORT_SECRET` | App: signs the report form's bot-check token | Any long random value | Set as a secret (step 5) |
| `CHECK_PASSWORD` | `scripts/check-rls.mjs` | Demo account password | Same, when checking a deployed site |
| `DEMO_PASSWORD` | `scripts/local-demo-password.mjs`, `scripts/demo-users.sh` | Password for demo accounts | Same |

`npm run dev` and `npm run check:rls` read `.env`. A deployed app never reads `.env`.

## 3. Run locally

```bash
npm ci
aws amplifygen3 local run
```

`local run` starts the backend in Docker, applies everything in `migrations/` and starts the site.
Open the printed address, usually http://localhost:4321.

Once the backend containers are running, you can start only the site with `npm run dev`.

| Local address | What |
|---|---|
| http://localhost:4321 | ShelterTonight |
| http://localhost:3001 | Backend gateway (Data API and `/auth`) |
| http://localhost:8025 | Mail inbox: confirmation and invitation emails land here |
| http://localhost:54323 | Database console |

Create the local demo accounts, using the `DEMO_PASSWORD` from your `.env` (12 or more characters). The sample data
only holds their invitations; this makes the sign-in users:

```bash
set -a; . ./.env; set +a
printf %s "$DEMO_PASSWORD" | aws amplifygen3 local backend user create --email demo.dev@example.org --email-verified
DEV_EMAIL=demo.dev@example.org ./scripts/demo-users.sh local
```

To change their password later: `node --env-file=.env scripts/local-demo-password.mjs`.

Then check everything:

```bash
npm test            # weather alert rules, no backend needed
npm run check:rls   # 57 access rules, against the running local backend (set CHECK_PASSWORD to the same password)
```

Demo accounts: `demo.admin@example.org` (organization admin), `demo.manager1@example.org` (manager of Pine Street Night Shelter),
`demo.harbor.admin@example.org` (admin of a second organization) `demo.dev@example.org` (developer review) and `demo.api@example.org` (API account, no organization).

Backend request log: `./scripts/backend-log.sh` (add `db` for the database log).

## 4. Deploy to preview

```bash
aws amplifygen3 deploy
```

- The first deploy creates the app and its database. It can wait in `Queued` for up to an hour while the database
  is created. Then it applies every file in `migrations/`: the schema and access rules, the US ZIP and city table,
  and the Seattle sample data.
- It prints a `Visit:` URL. That is your live preview link.
- Build settings come from `amplify.jsonc` (`npm ci`, `npm run build`, output `.amplify`).

## 5. Set the report secret

The visitor report form signs a hidden token so bots that skip the page are rejected. Every server instance must
use the same secret:

```bash
openssl rand -hex 32 | tr -d '\n' | aws amplifygen3 var set REPORT_SECRET --secret -e preview
aws amplifygen3 deploy
```

Without it, each instance makes its own secret and a few visitors may be asked to send their report again.

## 6. Create the demo accounts

```bash
DEMO_PASSWORD='pick-a-long-password' ./scripts/demo-users.sh preview
```

To get the developer review screens yourself: sign up on the live site with your email, confirm it, then run

```bash
DEV_EMAIL=you@yourmail.com DEMO_PASSWORD='same-password' ./scripts/demo-users.sh preview
```

## 7. Verify the live site

Run the 57 access-rule checks against preview:

```bash
INFO=$(aws amplifygen3 backend info -e preview --output json)
AMPLIFY_BACKEND_URL=$(echo "$INFO" | jq -r .BackendUrl) \
AMPLIFY_BACKEND_PUBLISHABLE_KEY=$(echo "$INFO" | jq -r .PublishableKey) \
CHECK_PASSWORD='pick-a-long-password' node scripts/check-rls.mjs
```

Every line should say PASS. Then check by hand:

1. On a phone, open the `Visit:` URL, choose **Women**, type `98101`, and check the list. Tap **Call** and **Directions**.
   Then open `/demo`, tap **Full** on the first shelter and see the visitor's side change.
2. Sign in as `demo.manager1@example.org`, change a bed count, and see it on the visitor results.
3. Sign in as `demo.admin@example.org`, open **Team**, invite an email you can read as the manager of a shelter, and open the invitation.
4. Sign in as `demo.api@example.org` (an API account), create a key at `/dash/api-keys`, then:
   `curl -H "X-API-Key: YOUR_KEY" "https://<your-url>/api/v1/shelters?zip=98101"`

## 8. Deploy to production

Only when preview looks right:

```bash
openssl rand -hex 32 | tr -d '\n' | aws amplifygen3 var set REPORT_SECRET --secret -e production
aws amplifygen3 deploy -e production
DEMO_PASSWORD='...' ./scripts/demo-users.sh production
```

Preview and production have separate databases, so test data never reaches the public site.

### Going live after the hackathon

The site opens in Demo. When real shelters have joined, set `DEFAULT_MODE` to `'live'` in `src/lib/site.ts` and deploy.

## 9. GitHub and automatic deploys

The folder is already a git repository with a first commit on `main`. Create an **empty** repository on GitHub
(no README or license), then:

```bash
git remote add origin https://github.com/<you>/sheltertonight.git
git push -u origin main
```

`.gitignore` keeps `.env`, `.secrets/`, `amplify.local.json`, `.amplify/`, `dist/` and `node_modules/` out.

Optional, deploy on every push to `main`:

```bash
aws amplifygen3 app edit --git . --git-branch main
```

## 10. Database changes

- Add a new file in `migrations/` for every change. Never edit a migration that has already been applied.
- Each migration file must stay under 1 MiB. That is why the ZIP table is split into several files.
- Local: `aws amplifygen3 local run` applies new migrations on start. Deployed: the next `deploy` applies them.

## 11. Costs and free-plan limits

| Item | Cost |
|---|---|
| Amplify Basic plan: hosting, database, sign-in, Data API | $0 |
| Sign-in and invitation emails (shared Amplify sender, up to 100 a day) | $0 |
| OpenStreetMap tiles and Leaflet (map loads only on request) | $0 |
| Custom domain (optional) | about $10–20 a year |

Basic plan allowances per month, shared by the whole AWS account: 1 million CDN requests, 100 GB of data transfer,
5 vCPU-hours of server compute and 100 backend compute hours
([Amplify pricing](https://docs.aws.amazon.com/amplify/latest/userguide/pricing.md)). Overage is off on Basic,
so you are not billed for more. Builds use the same 5 vCPU-hours, so deploy when a change is ready, not after every edit. Every developer API call runs on the server and counts toward these allowances.

## 12. Troubleshooting

| Problem | What to run or check |
|---|---|
| Deploy failed | `aws amplifygen3 deploy --logs` shows the build output |
| Migration error | `aws amplifygen3 logs get --log-type database -e preview --since 1h` |
| Sign-in fails locally | Check `.env` has the local gateway URL and key, and that Docker is running |
| `local reset` fails with `function "is_developer" already exists` | Reset keeps the `private` schema. To start over (this deletes the local database): `aws amplifygen3 local destroy`, then `aws amplifygen3 local run` |
| No emails locally | Open the mail inbox at http://localhost:8025 |
| Map says "Access blocked" | Keep `Referrer-Policy: strict-origin-when-cross-origin` in `src/middleware.ts` |
| API returns 401 | The key is missing, mistyped or revoked; send it in the `X-API-Key` header |
| A report asks to send again | Set `REPORT_SECRET` (step 5) |
