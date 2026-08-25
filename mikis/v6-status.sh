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
echo " MIKIS13 PS5 V6 STATUS"
echo "================================"

git status \
  --short \
  --branch

echo
echo "=== Remotes ==="

git remote -v

echo
echo "=== Laatste builds ==="

if command -v gh >/dev/null 2>&1; then
  gh run list \
    --repo "$REPO" \
    --limit 8 ||
    true
fi
