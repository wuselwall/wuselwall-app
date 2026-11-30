#!/usr/bin/env bash
# The daily allowance of pocket money (specs/31): books every child's allowance that is due, in
# each household's own time zone, where the family switched pocket money on. For a server that
# schedules its jobs from the host's cron instead of pg_cron (infra/jobs/schedule.sql; never
# both). Cron: `30 0 * * *`.
#
# There is no Edge Function for it: the call goes to api.pocket_money_nightly through the REST
# gateway, which takes only the service role. KEY_FILE holds the same value as
# SERVICE_ROLE_KEY in the stack's .env (root-only). The call stays on the host: the gateway
# listens on the Docker bridge and nothing leaves the machine.
set -euo pipefail
KEY_FILE=${KEY_FILE:?set KEY_FILE to the file holding SERVICE_ROLE_KEY}
URL=${URL:-http://172.17.0.1:54421/rest/v1/rpc/pocket_money_nightly}

key=$(cat "$KEY_FILE")
# --fail-with-body: a 401 or 500 makes the cron log show the reason and exits non-zero.
curl -sS --fail-with-body --max-time 120 -X POST \
  -H "apikey: $key" -H "authorization: Bearer $key" -H 'content-type: application/json' --data '{}' "$URL"
echo
