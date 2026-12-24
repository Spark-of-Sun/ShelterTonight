# Deploy ShelterTonight on AWS Amplify, with a Cloudflare domain

Every step from an empty AWS account to `https://sheltertonight.ganpatikrsah.site`.
Amplify runs the website, database and sign-in. **Cloudflare only points the name at Amplify (DNS).**

Do the steps in order. Background and local development are in [DEPLOYMENT.md](DEPLOYMENT.md).

| Part | Steps | You need |
|---|---|---|
| A. Prepare | 1–3 | AWS account, this repository |
| B. Preview: a private test copy | 4–6 | Part A |
| C. Production: the public site | 7–8 | A preview that works |
| D. Your domain | 9–12 | Cloudflare login for `ganpatikrsah.site` |
| E. Afterwards | 13–15 | |

## A. Prepare

### 1. Install the tools

- **AWS CLI v2, latest version**: [install guide](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- **Node.js 22.18 or later**
- **jq**, used in step 6

Check that your AWS CLI knows the new Amplify. If this prints an error, update the CLI:

```bash
aws amplifygen3 help
```

### 2. Sign in to AWS

```bash
aws login
aws sts get-caller-identity
```

Use an IAM user, not the root user. It needs permission to create IAM roles; `AdministratorAccess` is the simplest for a hackathon.
Recommended: set a $5 budget alert in the AWS Billing console.

### 3. Get the code

Deploys upload the folder you are in, so start from an up-to-date `main`:

```bash
git clone https://github.com/Spark-of-Sun/ShelterSafe.git
cd ShelterSafe
```

`amplify.jsonc` already holds the build settings and the sign-in rules. There is nothing to click in the AWS console.
Its `name` becomes part of the free address (`<name>.amplify.app`). To change it, do it before the first deploy.

Choose one password for the demo accounts (12 or more characters) and keep it for this terminal:

```bash
read -rs DEMO_PASSWORD; export DEMO_PASSWORD
```

## B. Preview

### 4. First deploy

```bash
aws amplifygen3 deploy
```

- This creates the app, the database, and every table with the sample shelters.
- The first time it can stay on `Queued` for up to an hour while the database is created. That is normal.
- At the end it prints `Visit:` and an address. Open it: the site is running.

### 5. Set the report secret

It protects the "wrong information" form from bots. A secret starts working at the next deploy, so deploy again:

```bash
openssl rand -hex 32 | tr -d '\n' | aws amplifygen3 var set REPORT_SECRET --secret -e preview
aws amplifygen3 deploy
```

### 6. Create the demo accounts and test

```bash
./scripts/demo-users.sh preview

INFO=$(aws amplifygen3 backend info -e preview --output json)
AMPLIFY_BACKEND_URL=$(echo "$INFO" | jq -r .BackendUrl) \
AMPLIFY_BACKEND_PUBLISHABLE_KEY=$(echo "$INFO" | jq -r .PublishableKey) \
CHECK_PASSWORD="$DEMO_PASSWORD" node scripts/check-rls.mjs
```

It must end with `All checks passed`. Then try it by hand on a phone:

- [ ] Home page → **Women** → `98104` → **Search** shows shelters
- [ ] `/demo` → **Full** on the first shelter changes the visitor's side
- [ ] Sign in as `demo.manager1@example.org`, change a bed count, press **Save and update**
- [ ] Sign up with your own email and open the confirmation link

## C. Production

### 7. Deploy the public site

Production has its own database and its own secret:

```bash
aws amplifygen3 deploy -e production
openssl rand -hex 32 | tr -d '\n' | aws amplifygen3 var set REPORT_SECRET --secret -e production
aws amplifygen3 deploy -e production
```

Note the `Visit:` address. It keeps working after you add your own domain.

### 8. Create the demo accounts and your developer account

```bash
./scripts/demo-users.sh production
```

To approve organizations yourself: sign up on the live site, confirm your email, then run

```bash
DEV_EMAIL=you@example.com ./scripts/demo-users.sh production
```

"Already exists" messages the second time are fine.

## D. Your domain on Cloudflare

`ganpatikrsah.site` is already hosted on Cloudflare, so the site gets a subdomain of it: `XXX.ganpatikrsah.site`.
**Do not change the nameservers**, and do not create the subdomain first: adding the records in step 10 creates it.
Your main site and its other records are not touched.

Choose the name and keep it for this terminal. This guide uses `sheltertonight`:

```bash
SITE=sheltertonight.ganpatikrsah.site
```

Another name? Also change `SITE_HOST` in `src/lib/site.ts` to it. It is the address in the `/help` QR code.

### 9. Ask Amplify for the DNS records

```bash
aws amplifygen3 domain add $SITE -e production --dns-type manual
```

It prints the records to create. To see them again: `aws amplifygen3 domain get $SITE`

### 10. Add the records in Cloudflare

1. Open [dash.cloudflare.com](https://dash.cloudflare.com) and choose **ganpatikrsah.site**.
2. Go to **DNS → Records** and press **Add record**.
3. Add **every** record Amplify printed:

| Cloudflare field | What to enter |
|---|---|
| Type | The type Amplify printed (for example `CNAME` or `TXT`) |
| Name | The printed name **without** `.ganpatikrsah.site`. For the site itself that is your `XXX`, here `sheltertonight` |
| Target or Content | The printed value, copied exactly |
| Proxy status | **DNS only (grey cloud)**, not Proxied (orange cloud) |
| TTL | Auto |

4. Press **Save** after each one.

> **Why the grey cloud?** With the orange cloud, Cloudflare answers with its own addresses, so Amplify cannot see your record and
> cannot issue or renew the certificate. It would also hide each visitor's address, and the limit of 5 reports per visitor would
> count many people as one. Amplify already gives you HTTPS and a worldwide CDN, so you lose nothing.

If **DNS → Records** has any `CAA` record, also add this one so Amazon may issue the certificate:
Type `CAA`, Name `@`, Tag **Only allow specific hostnames**, CA domain name `amazon.com`. No CAA records? Skip this.

### 11. Wait for it to become active

```bash
aws amplifygen3 domain verify $SITE --watch --timeout 30m
```

`verifying` means wait: DNS often takes minutes, sometimes hours. Everything must be in place within 72 hours, or the domain changes to `error`.

### 12. Deploy once more, then test the domain

Sign-in and its emails accept a new domain from the next deploy on:

```bash
aws amplifygen3 deploy -e production
curl -I https://$SITE
```

The first line should say `200`. Then check on the real address:

- [ ] The browser shows a lock and no warning
- [ ] `/help`: scan the QR code with another phone. It opens this site
- [ ] Sign up with an email you can read. The link returns to this domain
- [ ] As `demo.admin@example.org`, invite a second email of yours as a manager. The link opens **Choose your password**
- [ ] Send a "wrong information" report and see it under **Reports**
- [ ] Print door posters **from this address**: their QR code uses the address you open them on

## E. Afterwards

### 13. Publish a change

```bash
aws amplifygen3 deploy                 # preview: look at it first
aws amplifygen3 deploy -e production   # then the public site
```

Or deploy on every push to GitHub `main`:

```bash
aws amplifygen3 app edit --git https://github.com/Spark-of-Sun/ShelterSafe --git-branch main
```

After that, **a push to `main` goes straight to the public site**. Builds use the monthly free compute, so push when a change is ready.

### 14. Undo a bad deploy

```bash
aws amplifygen3 rollback -e production
```

This brings back the previous website. It does not undo database changes.

### 15. After the hackathon

The site opens in Demo. When real shelters have joined, set `DEFAULT_MODE` to `'live'` in `src/lib/site.ts` and deploy to production.

## If something goes wrong

| What you see | What to do |
|---|---|
| `Your session has expired` | `aws login` |
| Deploy failed | `aws amplifygen3 deploy --logs` shows the build |
| `Could not resolve the environment alias` at `domain add` | Production has no deployment yet. Do step 7 first |
| Domain stays `verifying` | Every record is on **DNS only**; the name is not doubled (`sheltertonight.ganpatikrsah.site.ganpatikrsah.site`); no older record uses the same name |
| Domain says `error` | `aws amplifygen3 domain get $SITE` shows the reason. Often a `CAA` record (step 10) |
| Too many redirects | A record is on the orange cloud. Switch it to **DNS only** |
| Sign-up or email link refused on the new domain | You skipped the deploy in step 12 |
| No email arrives | Check spam. The free sender allows up to 100 emails a day |
| Migration error | `aws amplifygen3 logs get --log-type database -e production --since 1h` |

## What it costs

$0 a month on the Amplify Basic plan and the Cloudflare Free plan, plus the yearly price of the domain you already own.
Overage is off on Basic, so you are not billed for more; past the monthly limits the site can stop until the next month.
Limits: [DEPLOYMENT.md](DEPLOYMENT.md#11-costs-and-free-plan-limits).
