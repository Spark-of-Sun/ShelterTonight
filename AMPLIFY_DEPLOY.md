# Deploy ShelterTonight on AWS Amplify, with a Cloudflare domain

Everything happens in your browser: the **AWS website**, **AWS CloudShell** (a terminal inside the AWS website) and **Cloudflare**.
Nothing to install on your computer.

Amplify runs the website, database and sign-in. Cloudflare only points your name at Amplify (DNS).

| Part | Steps | Where |
|---|---|---|
| A. Put the site online | 1–2 | AWS website |
| B. Add the database, secret and accounts | 3–7 | CloudShell, one click on the AWS website |
| C. Your own domain | 8–11 | AWS website and Cloudflare |
| D. Afterwards | 12–14 | AWS website |

> **Do not skip step 4.** Creating the app with clicks does **not** create the database. AWS only creates it from a command.

Already have the app online? Start at step 3.

## A. Put the site online

### 1. Sign in to AWS

1. Sign in at [console.aws.amazon.com](https://console.aws.amazon.com). Use an IAM user with `AdministratorAccess`, not the root user.
2. Look at the **region** at the top right and remember it. Use the same region in every step.
3. Recommended: set a $5 budget alert under **Billing → Budgets**.

### 2. Create the app from GitHub

1. Open the [new Amplify console](https://us-east-2.console.aws.amazon.com/amplifygen3/home). If you use another region, change it at the top right.
2. Under create app, choose **Deploy from GitHub**.
3. Install Amplify on your GitHub account when asked, choose **Only select repositories**, and pick `ShelterTonight`.
4. Fill in the form:

| Field | Enter |
|---|---|
| Repository | `Spark-of-Sun/ShelterTonight` |
| Branch | `main` |
| App name | `sheltertonight` (exactly this: it must match `name` in `amplify.jsonc`) |
| Root directory | `./` |
| Everything else | Leave as it is |

5. Choose **Create and Deploy**.

This first version has no database yet, so it can fail or show no shelters. That is expected. Go on to step 3.

## B. Add the database, secret and accounts

### 3. Open CloudShell and get the code

1. Choose the CloudShell icon (`>_`) at the top of the AWS website. Check that the region is the same as your app's.
2. Paste:

```bash
git clone https://github.com/Spark-of-Sun/ShelterTonight.git
cd ShelterTonight
aws amplifygen3 app list
```

The list must show `sheltertonight`. You are already signed in here, so there is no `aws login`.

- **`amplifygen3` is not a valid choice?** Update the AWS CLI, see [If something goes wrong](#if-something-goes-wrong).
- **The list is empty?** CloudShell is in another region than your app. Switch the region and open CloudShell again.

CloudShell closes after 20–30 minutes without typing. Your files stay. Open it again and run `cd ShelterTonight`.

### 4. Create the database

```bash
aws amplifygen3 env edit --app sheltertonight --env preview --deploy-on-fork-pull-request disable
aws amplifygen3 app edit --app sheltertonight --backend add
```

The first line stops strangers' pull requests from being deployed. AWS refuses to add a database while that is on.

Check it:

```bash
aws amplifygen3 app get --app sheltertonight --output json | jq .Backend
```

`CREATING` means wait a few minutes and check again. Go on when it says `READY`.

### 5. Set the report secret

It protects the "wrong information" form from bots:

```bash
openssl rand -hex 32 | tr -d '\n' | aws amplifygen3 var set REPORT_SECRET --secret --app sheltertonight -e production
```

With clicks instead: your app → **Environment variables** → **Add** → **Manual**, key `REPORT_SECRET`, a long random value, select **Secret**, keep `production`, **Save**.

### 6. Deploy again

This deploy creates all tables and sample shelters, and turns the secret on.

1. In the Amplify console, open **sheltertonight** → **Deployments**.
2. Choose **New deployment**, choose the GitHub source with branch `main`, then **Deploy**.

It can stay on **Queued** for up to an hour the first time, while the database is created. Then building takes 5 to 10 minutes.
When it has succeeded, open the site's address: the home page shows the sample shelters.

Prefer a command? In CloudShell: `aws amplifygen3 deploy -e production`

### 7. Create the accounts

In CloudShell, choose one password for all demo accounts (12 or more characters). Nothing shows while you type:

```bash
cd ~/ShelterTonight
read -rs DEMO_PASSWORD; export DEMO_PASSWORD
./scripts/demo-users.sh production
```

Each line says `created` or `exists`, and the last line is `Done`. If a line says `FAILED`, the script stops and shows the real reason.
It is safe to run again.

**Your own developer account**, to approve organizations: sign up on the live site, confirm your email, then run this with your address:

```bash
DEV_EMAIL=you@example.com ./scripts/demo-users.sh production
```

Now test on a phone:

- [ ] Home page → **Women** → `98104` → **Search** shows shelters
- [ ] `/demo` → **Full** on the first shelter changes the visitor's side
- [ ] Sign in as `demo.manager1@example.org`, change a bed count, press **Save and update**

## C. Your own domain

`ganpatikrsah.site` is already hosted on Cloudflare, so the site gets a subdomain of it: `XXX.ganpatikrsah.site`.
This guide uses `sheltertonight.ganpatikrsah.site`.

**Do not change the nameservers**, and do not create the subdomain first: the records in step 9 create it.
Your main site and its other records are not touched.

Another name? Also change `SITE_HOST` in `src/lib/site.ts` to it. It is the address in the `/help` QR code.

### 8. Add the domain in Amplify

1. In the Amplify console, open **sheltertonight** → **Domains** → **Add custom domain**.
2. Enter `sheltertonight.ganpatikrsah.site` and choose **Select domain**.
3. Choose **Manually managed**, then **Configure domain**. Do not choose *Amplify managed*: it would ask you to move DNS away from Cloudflare.
4. Under **Target**, choose **Connect to an environment** → **production**.
5. Choose **Add domain**. Under **Activation progress** Amplify shows the DNS records to add. Keep this page open.

In CloudShell instead: `aws amplifygen3 domain add sheltertonight.ganpatikrsah.site --app sheltertonight -e production --dns-type manual`

### 9. Add the records in Cloudflare

1. In another tab, open [dash.cloudflare.com](https://dash.cloudflare.com) and choose **ganpatikrsah.site**.
2. Go to **DNS → Records** and press **Add record**.
3. Add **every** record Amplify shows:

| Cloudflare field | What to enter |
|---|---|
| Type | The type Amplify shows (for example `CNAME` or `TXT`) |
| Name | The name Amplify shows **without** `.ganpatikrsah.site`. For the site itself that is your `XXX`, here `sheltertonight` |
| Target or Content | The value Amplify shows, copied exactly |
| Proxy status | **DNS only (grey cloud)**, not Proxied (orange cloud) |
| TTL | Auto |

4. Press **Save** after each one.

> **Why the grey cloud?** With the orange cloud, Cloudflare answers with its own addresses, so Amplify cannot see your record and
> cannot issue or renew the certificate. It would also hide each visitor's address, and the limit of 5 reports per visitor would
> count many people as one. Amplify already gives you HTTPS and a worldwide CDN, so you lose nothing.

If **DNS → Records** has any `CAA` record, also add this one so Amazon may issue the certificate:
Type `CAA`, Name `@`, Tag **Only allow specific hostnames**, CA domain name `amazon.com`. No CAA records? Skip this.

### 10. Wait until it is active

The domain page in Amplify updates by itself. **Verifying** means wait: often minutes, sometimes hours.
Everything must be in place within 72 hours, or the domain changes to an error.

You do not need to deploy again. Sign-in accepts the new domain by itself.

### 11. Test the domain

Open `https://sheltertonight.ganpatikrsah.site`:

- [ ] The browser shows a lock and no warning
- [ ] `/help`: scan the QR code with another phone. It opens this site
- [ ] Sign up with an email you can read. The link returns to this domain
- [ ] As `demo.admin@example.org`, invite a second email of yours as a manager. The link opens **Choose your password**
- [ ] Send a "wrong information" report and see it under **Reports**
- [ ] Print door posters **from this address**: their QR code uses the address you open them on

## D. Afterwards

### 12. Publish a change

Push to `main` on GitHub. **Amplify deploys it to the public site by itself.** A push to any other branch goes to the private preview,
which has its own empty database, secret and accounts.
Builds use the monthly free compute, so push when a change is ready.

### 13. Undo a bad deploy

1. In the Amplify console, open **Deployments** and choose the last good one.
2. Choose **Actions** → **Promote to environment URL** → **production** → **Promote**.

This brings back the previous website. It does not undo database changes.

### 14. After the hackathon

The site opens in Demo. When real shelters have joined, set `DEFAULT_MODE` to `'live'` in `src/lib/site.ts` and push to `main`.

## If something goes wrong

| What you see | What to do |
|---|---|
| Deploy failed | Amplify console → **Deployments** → choose it → read the build log |
| Site opens but shows no shelters | The database is missing or was added after the last deploy. Do steps 4 and 6 |
| `FAILED` in step 7 | Read the message below it. The database must be `READY` (step 4) and step 6 must have succeeded |
| Two apps in the Amplify console | The app name did not match `amplify.jsonc`. Use the one called `sheltertonight` |
| Docker or `psql` error with `DEV_EMAIL` | See below |
| No **production** under Target in step 8 | Production has no successful deployment yet. Do step 6 first |
| Domain stays on verifying | Every record is on **DNS only**; the name is not doubled (`sheltertonight.ganpatikrsah.site.ganpatikrsah.site`); no older record uses the same name |
| Domain shows an error | The domain page shows the reason. Often a `CAA` record (step 9) |
| Too many redirects | A record is on the orange cloud. Switch it to **DNS only** |
| No email arrives | Check spam. The free sender allows up to 100 emails a day |
| Migration error | `aws amplifygen3 logs get --app sheltertonight --log-type database -e production --since 1h` |

**Update the AWS CLI in CloudShell** (only if `amplifygen3` is not known):

```bash
cd ~ && curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o awscliv2.zip && unzip -q awscliv2.zip
sudo ./aws/install --update --install-dir ~/usr/local/aws-cli --bin-dir ~/usr/local/bin
export PATH=~/usr/local/bin:$PATH && rm -rf aws awscliv2.zip && cd ShelterTonight
```

**Docker or `psql` error with `DEV_EMAIL`:** that one step talks to the database directly and uses Docker, which CloudShell offers in most
regions. Without Docker, install the PostgreSQL 16 client and run it again:

```bash
sudo dnf install -y --allowerasing postgresql16
export AWS_AMPLIFY_PSQL_BIN=$(command -v psql)
```

## Prefer your own terminal?

The same commands work there after `aws login`, with AWS CLI v2 and `jq` installed. Local development is in [DEPLOYMENT.md](DEPLOYMENT.md).

## What it costs

$0 a month on the Amplify Basic plan and the Cloudflare Free plan, plus the yearly price of the domain you already own.
Overage is off on Basic, so you are not billed for more; past the monthly limits the site can stop until the next month.
Limits: [DEPLOYMENT.md](DEPLOYMENT.md#11-costs-and-free-plan-limits).
