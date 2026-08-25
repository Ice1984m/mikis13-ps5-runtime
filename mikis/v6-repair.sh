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

MAX="${MIKIS_REPAIR_MAX:-3}"

echo
echo "================================"
echo " MIKIS13 V6 SAFE REPAIR"
echo "================================"

./mikis/doctor.sh

# Alleen reproduceerbare build/tooling-problemen herstellen.
# Geen games, firmware, keys of emulatorcore herschrijven
# op basis van giswerk.

if command -v dotnet >/dev/null 2>&1; then

  for try in $(seq 1 "$MAX")
  do
    echo
    echo "Build repair ronde $try/$MAX"

    rm -rf \
      -- */bin */obj artifacts package \
      2>/dev/null ||
      true

    dotnet nuget locals \
      all \
      --clear \
      >/dev/null 2>&1 ||
      true

    if \
      dotnet restore SharpEmu.slnx &&
      dotnet build \
        SharpEmu.slnx \
        -c Release \
        --no-restore
    then
      echo
      echo "✅ Lokale build gerepareerd"
      exit 0
    fi
  done
fi

echo
echo "=== GitHub repair ==="

if \
  command -v gh >/dev/null 2>&1 &&
  gh auth status >/dev/null 2>&1
then

  RUN_ID="$(
    gh run list \
      --repo "$REPO" \
      --workflow "Mikis13 PS5 Runtime V6 Windows" \
      --status failure \
      --limit 1 \
      --json databaseId \
      --jq '.[0].databaseId // empty' \
      2>/dev/null ||
    true
  )"

  if [ -n "$RUN_ID" ]; then

    echo "Mislukte run: $RUN_ID"
    echo "Failed jobs opnieuw starten..."

    gh run rerun \
      "$RUN_ID" \
      --repo "$REPO" \
      --failed ||
      true

    if timeout 35m \
      gh run watch \
        "$RUN_ID" \
        --repo "$REPO" \
        --exit-status
    then
      echo "✅ GitHub build hersteld"
      exit 0
    fi
  fi
fi

echo
echo "❌ Repair kon probleem niet veilig oplossen."
echo
echo "De emulatorcore wordt niet automatisch"
echo "herschreven wanneer SharpEmu een PS5-functie"
echo "nog niet ondersteunt."

exit 1
