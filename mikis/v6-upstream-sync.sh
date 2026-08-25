#!/usr/bin/env bash
set -Eeuo pipefail

REPO="Ice1984m/mikis13-ps5-runtime"

ROOT="$(
  git rev-parse \
    --show-toplevel \
    2>/dev/null ||
  pwd
)"

cd "$ROOT"

echo
echo "================================"
echo " MIKIS13 V6 UPSTREAM SYNC"
echo "================================"

git fetch origin --prune
git fetch upstream --prune

git checkout main
git reset --hard origin/main

BASE="$(git rev-parse origin/main)"
UP="$(git rev-parse upstream/main)"

echo "Origin  : ${BASE:0:12}"
echo "Upstream: ${UP:0:12}"

if [ "$BASE" = "$UP" ]; then
  echo "✅ Geen nieuwe upstream commit"
  exit 0
fi

BRANCH="autodev/v6-upstream-$(date +%Y%m%d-%H%M%S)"

git checkout \
  -B "$BRANCH" \
  origin/main

if ! git merge \
  --no-edit \
  upstream/main
then

  git merge --abort ||
    true

  git checkout main

  echo
  echo "❌ Upstream merge conflict."
  echo "Geen bestaande code geforceerd overschreven."

  exit 1
fi

./mikis/doctor.sh

git push \
  -u origin "$BRANCH"

COUNT="$(
  gh pr list \
    --repo "$REPO" \
    --head "$BRANCH" \
    --json number \
    --jq 'length'
)"

if [ "$COUNT" = "0" ]; then

  gh pr create \
    --repo "$REPO" \
    --base main \
    --head "$BRANCH" \
    --title "V6 safe sync SharpEmu upstream" \
    --body \
"Automatische Mikis13 V6 upstream-sync.

De upstream-code werd zonder conflicts gemerged.

Voorwaarden:
- doctor moet slagen
- Windows CI moet slagen
- geen firmware/gamebestanden
- geen geforceerde conflict-resolutie

Merge pas wanneer CI groen is."
fi

echo
echo "✅ Nieuwe SharpEmu code als veilige PR voorbereid"
