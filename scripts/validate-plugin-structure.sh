#!/usr/bin/env bash
# Validação estrutural token-free do plugin (manifests, skills, fixtures).
# Fonte única: CI e run.sh marketplace (ver .agents/rules/local-testing.md).

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "== plugin and marketplace manifests =="
bash "$ROOT/scripts/validate-plugin-shapes.sh"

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
mapfile -t skill_slugs_sorted < <(printf '%s\n' "${skill_slugs[@]}" | sort)

echo "== skill frontmatter =="
for skill in "${skill_slugs_sorted[@]}"; do
  skill_md="skills/$skill/SKILL.md"
  head -1 "$skill_md" | grep -q '^---$'
  grep -q "^name: $skill$" "$skill_md"
  grep -q '^description:' "$skill_md"
done

echo "== plugin description lista cada skill =="
claude_desc="$(jq -r '.description' .claude-plugin/plugin.json)"
cursor_desc="$(jq -r '.description' .cursor-plugin/plugin.json)"
for skill in "${skill_slugs_sorted[@]}"; do
  grep -q "$skill" <<<"$claude_desc" || {
    echo ".claude-plugin/plugin.json não menciona $skill na description" >&2
    exit 1
  }
  grep -q "$skill" <<<"$cursor_desc" || {
    echo ".cursor-plugin/plugin.json não menciona $skill na description" >&2
    exit 1
  }
done

echo "== agent frontmatter =="
shopt -s nullglob
agent_files=(agents/*.md)
if ((${#agent_files[@]} == 0)); then
  echo "nenhum agent em agents/" >&2
  exit 1
fi
for agent_md in "${agent_files[@]}"; do
  head -1 "$agent_md" | grep -q '^---$'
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
