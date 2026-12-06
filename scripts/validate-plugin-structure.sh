#!/usr/bin/env bash
# Validação estrutural token-free do plugin (manifests, skills, fixtures).
# Fonte única: CI e run.sh marketplace (ver .agents/rules/local-testing.md).

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "== plugin and marketplace manifests =="
bash "$ROOT/scripts/validate-plugin-shapes.sh"

# Lista ordenada de slugs a partir de fillings include … na description (bash 3.2).
fillings_from_description() {
  local desc="$1"
  if [[ "$desc" != *"fillings include "* ]]; then
    echo "description sem 'fillings include'" >&2
    return 1
  fi
  local rest="${desc#*fillings include }"
  rest="${rest%.}"
  local part
  while IFS= read -r part || [[ -n "$part" ]]; do
    part="${part#"${part%%[![:space:]]*}"}"
    part="${part%"${part##*[![:space:]]}"}"
    [[ -n "$part" ]] && printf '%s\n' "$part"
  done < <(printf '%s\n' "$rest" | tr ',' '\n') | sort
}

echo "== skill inventory (disco do skills/) =="
shopt -s nullglob
skill_slugs=()
for skill_dir in skills/*/; do
  skill="$(basename "$skill_dir")"
  skill_md="skills/$skill/SKILL.md"
  if [[ ! -f "$skill_md" ]]; then
    echo "skills/$skill sem SKILL.md" >&2
    exit 1
  fi
  skill_slugs+=("$skill")
done
if ((${#skill_slugs[@]} == 0)); then
  echo "nenhuma skill em skills/" >&2
  exit 1
fi
skill_slugs_sorted=()
while IFS= read -r _slug; do
  skill_slugs_sorted+=("$_slug")
done < <(printf '%s\n' "${skill_slugs[@]}" | sort)

echo "== skill frontmatter =="
for skill in "${skill_slugs_sorted[@]}"; do
  skill_md="skills/$skill/SKILL.md"
  if ! head -1 "$skill_md" | grep -q '^---$'; then
    echo "skills/$skill/SKILL.md sem --- inicial" >&2
    exit 1
  fi
  if ! grep -q "^name: $skill$" "$skill_md"; then
    echo "skills/$skill/SKILL.md sem name: $skill" >&2
    exit 1
  fi
  if ! grep -q '^description:' "$skill_md"; then
    echo "skills/$skill/SKILL.md sem description:" >&2
    exit 1
  fi
done

echo "== plugin description fillings == skills/ =="
disk_fillings="$(printf '%s\n' "${skill_slugs_sorted[@]}")"
for manifest in .claude-plugin/plugin.json .cursor-plugin/plugin.json; do
  desc="$(jq -r '.description' "$manifest")"
  if ! manifest_fillings="$(fillings_from_description "$desc")"; then
    echo "$manifest: não foi possível ler fillings include na description" >&2
    exit 1
  fi
  if [[ "$disk_fillings" != "$manifest_fillings" ]]; then
    echo "$manifest: fillings na description não batem com skills/ no disco" >&2
    echo "  disco:" >&2
    printf '    %s\n' "${skill_slugs_sorted[@]}" >&2
    echo "  manifest (fillings include …):" >&2
    printf '%s\n' "$manifest_fillings" | sed 's/^/    /' >&2
    exit 1
  fi
done

echo "== agent frontmatter =="
for agent in humanizer-br usabilidade-br; do
  if [[ ! -f "agents/$agent.md" ]]; then
    echo "agents/$agent.md ausente (agent shipado)" >&2
    exit 1
  fi
done
shopt -s nullglob
agent_files=(agents/*.md)
if ((${#agent_files[@]} == 0)); then
  echo "nenhum agent em agents/" >&2
  exit 1
fi
for agent_md in "${agent_files[@]}"; do
  agent_stem="$(basename "$agent_md" .md)"
  if ! head -1 "$agent_md" | grep -q '^---$'; then
    echo "$agent_md sem --- inicial" >&2
    exit 1
  fi
  if ! grep -q "^name: $agent_stem$" "$agent_md"; then
    echo "$agent_md sem name: $agent_stem" >&2
    exit 1
  fi
done

echo "== usabilidade-br fixtures =="
test -f tests/fixtures/usabilidade-br/bad-page.html
test -f tests/fixtures/usabilidade-br/expected-violations.md

echo "== multi-gen present =="
test -f skills/multi-gen/run_engines.py
test -f skills/multi-gen/build_preview.py
test -f skills/multi-gen/DESIGN.md
test -f skills/multi-gen/tests/smoke_test.py

echo "== google-sheets-apps-script present =="
test -f skills/google-sheets-apps-script/scripts/sheets_agent.py
test -f skills/google-sheets-apps-script/templates/Code.gs
test -f skills/google-sheets-apps-script/DESIGN.md
test -f skills/google-sheets-apps-script/evals/run_static.py

echo "== web-vitals-ci present =="
test -f skills/web-vitals-ci/DESIGN.md
test -f skills/web-vitals-ci/templates/lighthouserc.cjs
test -f skills/web-vitals-ci/templates/workflow-job.yml
test -f skills/web-vitals-ci/templates/docs-web-vitals.md
test -f skills/web-vitals-ci/templates/package-scripts.json
test -f skills/web-vitals-ci/templates/gitignore-snippet.txt
grep -q 'total-blocking-time' skills/web-vitals-ci/templates/lighthouserc.cjs
grep -q 'test:web-vitals' skills/web-vitals-ci/SKILL.md
grep -q -- '--no-sandbox' skills/web-vitals-ci/templates/lighthouserc.cjs
grep -q -- '--disable-setuid-sandbox' skills/web-vitals-ci/templates/lighthouserc.cjs
grep -q -- '--disable-dev-shm-usage' skills/web-vitals-ci/templates/lighthouserc.cjs
grep -q 'NO_COLOR=1' skills/web-vitals-ci/templates/lighthouserc.cjs
grep -q 'http://127' skills/web-vitals-ci/templates/lighthouserc.cjs
grep -q 'settings.chromeFlags' skills/web-vitals-ci/SKILL.md
grep -q 'node-runner.js' skills/web-vitals-ci/SKILL.md
grep -q 'No usable sandbox' skills/web-vitals-ci/SKILL.md
grep -q 'NO_COLOR' skills/web-vitals-ci/SKILL.md
node -e "const c=require('./skills/web-vitals-ci/templates/lighthouserc.cjs'); if(!c.ci.collect.settings.chromeFlags) process.exit(1); if(c.ci.collect.chromeFlags) { console.error('top-level collect.chromeFlags should be omitted (NodeRunner ignores it)'); process.exit(1); }"

echo "== aws-secrets present =="
test -f skills/aws-secrets/package-lock.json
test -f skills/aws-secrets/DESIGN.md
test -f skills/aws-secrets/scripts/bootstrap.sh
test -f skills/aws-secrets/evals/evals.json
test -x skills/aws-secrets/evals/run_behavior.ts

echo "== animar-modelos-3d-em-pixel-art present =="
test -f skills/animar-modelos-3d-em-pixel-art/scripts/inspect_3mf.py
test -f skills/animar-modelos-3d-em-pixel-art/references/workflow.md
test -f skills/animar-modelos-3d-em-pixel-art/tests/smoke_test.py

echo "== chrome-extension-development present =="
test -f skills/chrome-extension-development/references/setup.md
test -f skills/chrome-extension-development/examples/autoscroll/wxt.config.ts
test -f skills/chrome-extension-development/examples/autoscroll/tests/autoscroll.spec.ts

echo "validate-plugin-structure: OK"