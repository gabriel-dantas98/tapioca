#!/usr/bin/env bash
# Presença de arquivos shipados + shapes jq (token-free).
# Inventário dinâmico (skills/, agents/, fillings) fica em tests/smoke_plugin_inventory.py.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "== plugin and marketplace manifests =="
bash "$ROOT/scripts/validate-plugin-shapes.sh"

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