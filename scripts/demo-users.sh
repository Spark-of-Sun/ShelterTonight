#!/usr/bin/env bash
# Creates the demo sign-in accounts (verified, so their invitations link on first sign-in)
# and makes DEV_EMAIL a developer. Safe to run again: accounts that already exist are left as they are.
#   DEMO_PASSWORD='choose-a-long-one' DEV_EMAIL=you@example.com ./scripts/demo-users.sh preview
# Environment: local | preview | production (production only after you are sure).
set -euo pipefail
ENV="${1:-preview}"
: "${DEMO_PASSWORD:?Set DEMO_PASSWORD (12+ characters)}"
[ "${#DEMO_PASSWORD}" -ge 12 ] || { echo "DEMO_PASSWORD needs 12 or more characters" >&2; exit 1; }
EMAILS="demo.admin demo.manager1 demo.manager2 demo.manager3 demo.manager4 demo.manager5 demo.manager6 demo.harbor.admin demo.harbor.manager demo.harbor.manager2 demo.eastside.admin demo.eastside.manager demo.eastside.manager2 demo.eastside.manager3 demo.api"
# The environment goes after the command name: `backend user create --env production`.
if [ "$ENV" = local ]; then CREATE=(aws amplifygen3 local backend user create); QUERY=(aws amplifygen3 local db query)
else CREATE=(aws amplifygen3 backend user create --env "$ENV"); QUERY=(aws amplifygen3 db query --env "$ENV"); fi
made=0; had=0
for e in $EMAILS; do
  if out=$(printf %s "$DEMO_PASSWORD" | "${CREATE[@]}" --email "$e@example.org" --email-verified 2>&1); then
    made=$((made + 1)); echo "created  $e@example.org"
  elif grep -qiE 'already[ _]exists|USER_ALREADY_EXISTS' <<<"$out"; then
    had=$((had + 1)); echo "exists   $e@example.org"
  else
    printf 'FAILED   %s@example.org\n%s\n' "$e" "$out" >&2; exit 1   # every other account would fail the same way
  fi
done
echo "Done: $made created, $had already there."
if [ -n "${DEV_EMAIL:-}" ]; then
  case "$DEV_EMAIL" in *"'"*) echo "bad email" >&2; exit 1;; esac
  "${QUERY[@]}" "insert into public.developers (user_id) select id from auth.\"user\" where lower(email) = lower('$DEV_EMAIL') on conflict do nothing"
  echo "Developer: $DEV_EMAIL (they must have signed up first)"
fi
