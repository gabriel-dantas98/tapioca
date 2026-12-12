#!/usr/bin/env bash
# Garante que o inventário dinâmico não voltou para validate-plugin-structure.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STRUCTURE="$ROOT/scripts/validate-plugin-structure.sh"

if grep -q 'fillings_from_description' "$STRUCTURE"; then
  echo "FAIL: inventário duplicado em validate-plugin-structure.sh — use tests/smoke_plugin_inventory.py" >&2
  exit 1
fi

if grep -q '== skill frontmatter ==' "$STRUCTURE"; then
  echo "FAIL: frontmatter de skills voltou ao bash — use smoke_plugin_inventory.py" >&2
  exit 1
fi

echo "test_plugin_validation_split: OK"