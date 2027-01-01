#!/usr/bin/env bash

OUT_FILE="webkit-deep-debug.log"
TEST_FILTER="Dragging from level 1 to level 0"

echo "=========================================="
echo "Capturando ejecución detallada en WebKit"
echo "=========================================="

rm -f "$OUT_FILE"

# Forzar captura total de la consola del navegador y traza de Playwright
DEBUG=pw:api,pw:browser* npx playwright test \
  -g "$TEST_FILTER" \
  --project=webkit \
  --reporter=list \
  2>&1 | tee "$OUT_FILE"

echo ""
echo "Logs guardados en $OUT_FILE"
