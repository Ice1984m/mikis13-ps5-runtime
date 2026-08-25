#!/usr/bin/env bash
set -Eeuo pipefail

echo
echo "================================"
echo " SHARPEMU UPSTREAM SYNC"
echo "================================"

git fetch upstream
git fetch origin

git checkout main

ORIGIN="$(git rev-parse origin/main)"
UPSTREAM="$(git rev-parse upstream/main)"

echo "origin  : ${ORIGIN:0:12}"
echo "upstream: ${UPSTREAM:0:12}"

if [ "$ORIGIN" = "$UPSTREAM" ]
then
  echo "✅ Runtime is reeds gelijk aan upstream"
  exit 0
fi

BRANCH="autodev/upstream-$(date +%Y%m%d-%H%M%S)"

git checkout \
  -B "$BRANCH" \
  origin/main

if ! git merge \
  --no-edit \
  upstream/main
then

  git merge --abort || true

  echo "❌ Upstream heeft mergeconflicten"
  echo "Geen code automatisch overschreven."

  exit 1
fi

git push \
  -u origin "$BRANCH"

URL="$(
  gh pr create \
    --base main \
    --head "$BRANCH" \
    --title "Sync SharpEmu upstream" \
    --body "Automatische upstream-sync. Eerst CI controleren; niet automatisch mergen bij conflicten."
)"

echo
echo "✅ Upstream PR:"
echo "$URL"
