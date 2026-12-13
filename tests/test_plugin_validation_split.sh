#!/usr/bin/env bash
# Garante que o inventário dinâmico não voltou para validate-plugin-structure.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STRUCTURE="$ROOT/scripts/validate-plugin-structure.sh"
RUN_SH="$ROOT/.agents/skills/smoke-test-skills/run.sh"
WORKFLOW="$ROOT/.github/workflows/smoke-test.yml"

if grep -q 'fillings_from_description' "$STRUCTURE"; then
  echo "FAIL: inventário duplicado em validate-plugin-structure.sh — use tests/smoke_plugin_inventory.py" >&2
  exit 1
fi

if grep -q '== skill frontmatter ==' "$STRUCTURE"; then
  echo "FAIL: frontmatter de skills voltou ao bash — use smoke_plugin_inventory.py" >&2
  exit 1
fi

if ! grep -Eq '^[[:space:]]*python3 .*tests/smoke_plugin_inventory\.py' "$RUN_SH"; then
  echo "FAIL: run.sh não invoca python3 tests/smoke_plugin_inventory.py" >&2
  exit 1
fi

if grep -Eq 'validate-plugin-structure\.sh' "$RUN_SH"; then
  echo "FAIL: run.sh não deve invocar validate-plugin-structure.sh" >&2
  exit 1
fi

STRUCTURE_NON_COMMENT="$(grep -v '^[[:space:]]*#' "$STRUCTURE")"
WEB_VITALS_STRUCTURE_PATTERNS=(
  'node -e'
  'total-blocking-time'
  'test:web-vitals'
  '--no-sandbox'
  'settings\.chromeFlags'
  'node-runner\.js'
  'No usable sandbox'
  'NO_COLOR'
)
for pat in "${WEB_VITALS_STRUCTURE_PATTERNS[@]}"; do
  if echo "$STRUCTURE_NON_COMMENT" | grep -Eq -- "$pat"; then
    echo "FAIL: checks semânticos de web-vitals-ci em validate-plugin-structure.sh (padrão: $pat) — use skills/web-vitals-ci/tests/smoke_test.py" >&2
    exit 1
  fi
done

if ! grep -Eq '^[[:space:]]*run:[[:space:]]*python3 skills/web-vitals-ci/tests/smoke_test\.py' "$WORKFLOW"; then
  echo "FAIL: smoke-test.yml deve executar python3 skills/web-vitals-ci/tests/smoke_test.py (linha run: não comentada)" >&2
  exit 1
fi

python3 "$ROOT/tests/test_smoke_plugin_inventory_frontmatter.py"

echo "test_plugin_validation_split: OK"
