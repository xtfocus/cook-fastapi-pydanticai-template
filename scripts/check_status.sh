#!/usr/bin/env bash
set -euo pipefail

API="${API:-http://localhost:8000}"
TASK_ID="${1:-}"

if [[ -z "$TASK_ID" ]]; then
  echo "Usage: $0 <task_id> [poll_count]" >&2
  exit 1
fi

COUNT="${2:-1}"

for ((i=1; i<=COUNT; i++)); do
  echo "[#${i}] GET $API/status/$TASK_ID" >&2
  curl -sS "$API/status/$TASK_ID" || true
  echo
  sleep 2
done
