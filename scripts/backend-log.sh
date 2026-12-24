#!/usr/bin/env bash
# Live, readable request log of the LOCAL Amplify backend (Data API /rest and sign-in /auth).
#   ./scripts/backend-log.sh            follow new requests
#   ./scripts/backend-log.sh db         follow the Postgres log instead
C=$(docker ps --format '{{.Names}}' | grep -E '^amplify_shelter(safe|tonight)-[0-9a-f]+$' | head -1)
[ -z "$C" ] && { echo "Local backend is not running. Start it first (see README)."; exit 1; }
F=/var/log/amplify/telemetry/backend-access-log.ndjson
[ "$1" = db ] && F=/var/log/amplify/telemetry/database-log.ndjson
docker exec "$C" tail -n 20 -F "$F" | python3 -u -c "
import sys, json, datetime
db = '$1' == 'db'
for line in sys.stdin:
    try: r = json.loads(line)
    except Exception: continue
    t = datetime.datetime.fromtimestamp(int(r['timestamp']) / 1000).strftime('%H:%M:%S')
    if db:
        print(f\"{t} {r.get('error_severity')} {r.get('event_message', '')[:160]}\")
    else:
        q = '?' + r['query_string'] if r.get('query_string', '-') != '-' else ''
        print(f\"{t} {r['status_code']} {r['method']:6} {r['path']}{q[:80]}  [{r.get('auth_role', '-')}] {r.get('time_taken_ms')}ms\")
"
