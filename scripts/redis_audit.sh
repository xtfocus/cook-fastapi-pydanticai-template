#!/usr/bin/env bash
set -euo pipefail

# This script inspects Redis inside docker compose, without hardcoding network names.
# It uses `docker compose exec` to run redis-cli in the redis service container.

REDIS_URL="${REDIS_URL:-redis://redis:6379/0}"

echo "Listing keys in $REDIS_URL" >&2

# List keys via compose exec (no TTY)
if ! KEYS=$(docker compose exec -T redis redis-cli -u "$REDIS_URL" KEYS "*"); then
  echo "Failed to contact redis via docker compose exec. Is the stack up?" >&2
  exit 1
fi

if [[ -z "$KEYS" ]]; then
  echo "(no keys)" >&2
  exit 0
fi

echo "$KEYS" | while read -r k; do
  [[ -z "$k" ]] && continue
  echo "--- $k ---"
  docker compose exec -T redis redis-cli -u "$REDIS_URL" GET "$k"
  echo
done
