#!/usr/bin/env bash
# Garante que o inventário dinâmico não voltou para validate-plugin-structure.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STRUCTURE="$ROOT/scripts/validate-plugin-structure.sh"
RUN_SH="$ROOT/.agents/skills/smoke-test-skills/run.sh"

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

if grep -q 'total-blocking-time' "$STRUCTURE"; then
  echo "FAIL: checks semânticos de web-vitals-ci em validate-plugin-structure.sh — use skills/web-vitals-ci/tests/smoke_test.py" >&2
  exit 1
fi

python3 "$ROOT/tests/test_smoke_plugin_inventory_frontmatter.py"

echo "test_plugin_validation_split: OK"