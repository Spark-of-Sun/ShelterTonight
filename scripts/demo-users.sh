#!/usr/bin/env bash
# Creates the demo sign-in accounts (verified, so their invitations link on first sign-in)
# and makes DEV_EMAIL a developer.
#   DEMO_PASSWORD='choose-a-long-one' DEV_EMAIL=you@example.com ./scripts/demo-users.sh preview
# Environment: local | preview | production (production only after you are sure).
set -euo pipefail
ENV="${1:-preview}"
: "${DEMO_PASSWORD:?Set DEMO_PASSWORD (12+ characters)}"
EMAILS="demo.admin demo.manager1 demo.manager2 demo.manager3 demo.manager4 demo.manager5 demo.manager6 demo.harbor.admin demo.harbor.manager demo.harbor.manager2 demo.eastside.admin demo.eastside.manager demo.eastside.manager2 demo.eastside.manager3 demo.api"
if [ "$ENV" = local ]; then USER_CMD="aws amplifygen3 local backend user"; DB_CMD="aws amplifygen3 local db query"
else USER_CMD="aws amplifygen3 backend user --env $ENV"; DB_CMD="aws amplifygen3 db query --env $ENV"; fi
for e in $EMAILS; do
  printf %s "$DEMO_PASSWORD" | $USER_CMD create --email "$e@example.org" --email-verified || echo "($e may already exist)"
done
if [ -n "${DEV_EMAIL:-}" ]; then
  case "$DEV_EMAIL" in *"'"*) echo "bad email" >&2; exit 1;; esac
  $DB_CMD "insert into public.developers (user_id) select id from auth.\"user\" where lower(email) = lower('$DEV_EMAIL') on conflict do nothing"
  echo "Developer: $DEV_EMAIL (they must have signed up first)"
fi
