#!/usr/bin/env bash
set -Eeuo pipefail

REPO="Ice1984m/mikis13-ps5-runtime"

echo
echo "=== Laatste workflows ==="

gh run list \
  --repo "$REPO" \
  --limit 15

echo
echo "=== Laatste failure ==="

RUN="$(
  gh run list \
    --repo "$REPO" \
    --status failure \
    --limit 1 \
    --json databaseId,name,url \
    2>/dev/null ||
  echo '[]'
)"

if [ "$(echo "$RUN" | jq 'length')" -eq 0 ]
then
  echo "✅ Geen workflow failure"
  exit 0
fi

echo "$RUN" | jq .

ID="$(
  echo "$RUN" |
  jq -r '.[0].databaseId'
)"

echo
echo "Mislukte logs:"
echo

gh run view "$ID" \
  --repo "$REPO" \
  --log-failed ||
true
