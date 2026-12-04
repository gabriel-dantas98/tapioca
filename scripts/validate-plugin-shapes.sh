#!/usr/bin/env bash
# Valida shapes jq de plugin.json + marketplace (Claude + Cursor).
# Usado pela validação estrutural e pelo eval estático de Google Sheets.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

command -v jq >/dev/null 2>&1 || {
  echo "jq não encontrado no PATH" >&2
  exit 1
}

jq -e '.name == "tapioca" and (.version | length > 0)' .claude-plugin/plugin.json >/dev/null
jq -e '.name == "tapioca" and (.plugins | length > 0) and (.plugins[0].source == "./")' \
  .claude-plugin/marketplace.json >/dev/null
jq -e '.name == "tapioca" and (.plugins | length > 0) and (.plugins[0].source == "./")' \
  .cursor-plugin/marketplace.json >/dev/null
jq -e '.skills == "./skills/" and .agents == "./agents/"' .cursor-plugin/plugin.json >/dev/null

claude_version="$(jq -r '.version' .claude-plugin/plugin.json)"
cursor_version="$(jq -r '.version' .cursor-plugin/plugin.json)"
if [[ "$claude_version" != "$cursor_version" ]]; then
  echo "plugin.json: version diverge (claude=$claude_version, cursor=$cursor_version)" >&2
  exit 1
fi

claude_keywords="$(jq -c '.keywords' .claude-plugin/plugin.json)"
cursor_keywords="$(jq -c '.keywords' .cursor-plugin/plugin.json)"
if [[ "$claude_keywords" != "$cursor_keywords" ]]; then
  echo "plugin.json: keywords divergem entre Claude e Cursor" >&2
  exit 1
fi
