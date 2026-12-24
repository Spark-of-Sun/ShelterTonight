# AWS Amplify skill: installed and used

**Installed:** [`amplify-skill-install.log`](amplify-skill-install.log) is the output of
`aws agent-toolkit add-skill --skill-name aws-amplify` on 22 December 2026 (skill version 3, AWS CLI 2.44.6).

**Used:** the app was built with an AI coding agent that loaded the skill. Its guidance is visible in the code:

| Skill guidance | Where it shows |
|---|---|
| Gen 3 for new web apps, configured in one file | `amplify.jsonc`, `@aws-amplifygen3/adapter-astro` |
| Schema changes are new files in `migrations/`, never edits to applied ones | `migrations/` |
| New tables have row level security | every `create table` for app data in `migrations/` |
| Gen 3 has no scheduled jobs, and `pg_cron` is not available | sample data restages itself on a search: `migrations/20261224060500_demo_keeps_itself_fresh.sql` |
| Secrets go in with `var set --secret`, never in code | `REPORT_SECRET`, see `DEPLOYMENT.md` step 5 |
| Test on the local stack before deploying | `aws amplifygen3 local run`, `npm run check:rls` |
