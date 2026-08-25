#!/usr/bin/env bash
set -Eeuo pipefail

FAIL=0

ROOT="$(
  git rev-parse \
    --show-toplevel \
    2>/dev/null ||
  pwd
)"

cd "$ROOT"

ok(){ echo "✅ $*"; }
warn(){ echo "⚠️ $*"; }
bad(){
  echo "❌ $*"
  FAIL=1
}

echo
echo "================================"
echo " MIKIS13 PS5 RUNTIME V6 HEALTH"
echo "================================"

command -v git >/dev/null 2>&1 &&
  ok git ||
  bad "git ontbreekt"

command -v dotnet >/dev/null 2>&1 &&
  ok dotnet ||
  bad "dotnet ontbreekt op deze host"

[ -s SharpEmu.slnx ] &&
  ok SharpEmu.slnx ||
  bad "SharpEmu.slnx ontbreekt"

[ -s global.json ] &&
  ok global.json ||
  warn "global.json ontbreekt"

if git remote get-url upstream >/dev/null 2>&1; then
  ok "upstream remote"
else
  bad "upstream remote ontbreekt"
fi

echo
echo "=== Beschermde lokale content ==="

for d in \
  games \
  firmware \
  keys \
  dumps \
  private
do
  if git ls-files "$d" 2>/dev/null | grep -q .; then
    bad "verboden tracked content: $d"
  fi
done

echo
echo "=== Secrets controle ==="

PATTERN='github_pat_[A-Za-z0-9_]{20,}|gh[pousr]_[A-Za-z0-9_]{20,}|sk-proj-[A-Za-z0-9_-]{20,}'

while IFS= read -r f
do
  [ -f "$f" ] || continue

  if grep -E \
    "$PATTERN" \
    "$f" \
    >/dev/null 2>&1
  then
    bad "mogelijke secret in $f"
  fi
done < <(git ls-files)

if command -v dotnet >/dev/null 2>&1; then
  echo
  echo "=== .NET ==="

  dotnet --version ||
    bad ".NET versiecontrole"
fi

if [ "$FAIL" -eq 0 ]; then
  echo
  ok "V6 HEALTH PASS"
else
  echo
  bad "V6 HEALTH FAIL"
fi

exit "$FAIL"
