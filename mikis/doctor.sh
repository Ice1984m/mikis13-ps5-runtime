#!/usr/bin/env bash
set -Eeuo pipefail

FAIL=0

echo
echo "================================"
echo " PS5 RUNTIME DOCTOR"
echo "================================"

echo
echo "=== Repository ==="

git rev-parse \
  --is-inside-work-tree \
  >/dev/null ||
FAIL=1

echo "✅ Git repository"

echo
echo "=== Upstream ==="

if ! git remote get-url upstream >/dev/null 2>&1
then
    echo "ℹ️ upstream ontbreekt; standaard SharpEmu upstream toevoegen"
    git remote add upstream https://github.com/sharpemu/sharpemu.git
fi


if git remote get-url upstream >/dev/null 2>&1
then
  echo "✅ upstream remote"
else
  echo "❌ upstream ontbreekt"
  FAIL=1
fi

echo
echo "=== SharpEmu solution ==="

if [ -s SharpEmu.slnx ]
then
  echo "✅ SharpEmu.slnx"
else
  echo "❌ SharpEmu.slnx ontbreekt"
  FAIL=1
fi

echo
echo "=== .NET config ==="

if [ -s global.json ]
then
  echo "✅ global.json"
else
  echo "⚠️ global.json ontbreekt"
fi

echo
echo "=== Verboden lokale content ==="

for D in \
  games \
  firmware \
  keys \
  dumps \
  private
do
  if git ls-files "$D" | grep -q .
  then
    echo "❌ Tracked verboden map: $D"
    FAIL=1
  fi
done

echo
echo "=== Secrets ==="

PATTERN='github_pat_[A-Za-z0-9_]{20,}|gh[pousr]_[A-Za-z0-9_]{20,}|sk-proj-[A-Za-z0-9_-]{20,}'

while IFS= read -r F
do
  [ -f "$F" ] || continue

  if grep -E "$PATTERN" "$F" >/dev/null 2>&1
  then
    echo "❌ Mogelijke secret: $F"
    FAIL=1
  fi

done < <(git ls-files)

if [ "$FAIL" -eq 0 ]
then
  echo
  echo "✅ DOCTOR PASS"
else
  echo
  echo "❌ DOCTOR FAIL"
fi

exit "$FAIL"
