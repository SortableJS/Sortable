#!/usr/bin/env bash

LOG_FILE="playwright-debug.log"
TEST_FILTER="${1:-Dragging from level 1 to level 0}"

echo "=========================================="
echo "Ejecutando test en WebKit para: '$TEST_FILTER'"
echo "Guardando logs detallados en: $LOG_FILE"
echo "=========================================="

rm -f "$LOG_FILE"

DEBUG=pw:api npx playwright test \
  -g "$TEST_FILTER" \
  --project=webkit \
  --reporter=list,line \
  --trace=on \
  2>&1 | tee "$LOG_FILE"

TEST_EXIT_CODE=${PIPESTATUS[0]}

echo ""
if [ $TEST_EXIT_CODE -ne 0 ]; then
  echo "❌ El test ha fallado."
else
  echo "✅ El test ha pasado correctamente."
fi

exit $TEST_EXIT_CODE
