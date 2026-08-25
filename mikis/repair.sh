#!/usr/bin/env bash
set -Eeuo pipefail

REPO="Ice1984m/mikis13-ps5-runtime"
MAX=3

echo
echo "================================"
echo " PS5 RUNTIME REPAIR"
echo "================================"

./mikis/doctor.sh

for TRY in $(seq 1 "$MAX")
do

  echo
  echo "Repair ronde $TRY/$MAX"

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
    echo "✅ Geen mislukte workflows"
    exit 0
  fi

  ID="$(
    echo "$RUN" |
    jq -r '.[0].databaseId'
  )"

  NAME="$(
    echo "$RUN" |
    jq -r '.[0].name'
  )"

  echo "Workflow: $NAME"
  echo "Run: $ID"

  if ! gh run rerun "$ID" \
    --repo "$REPO" \
    --failed
  then
    echo "⚠️ Rerun kon niet starten"
    continue
  fi

  sleep 8

  if timeout 30m \
    gh run watch "$ID" \
      --repo "$REPO" \
      --exit-status
  then

    echo
    echo "✅ Workflow gerepareerd"
    exit 0
  fi

done

echo
echo "⚠️ Workflow blijft falen."
echo "Logs:"
echo

./mikis/workflow-doctor.sh

exit 1
