#!/usr/bin/env python3
"""Smoke token-free dos templates web-vitals-ci (contrato LHCI + docs da skill).

    python3 skills/web-vitals-ci/tests/smoke_test.py
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
SKILL = HERE.parent
TEMPLATES = SKILL / "templates"
SKILL_MD = SKILL / "SKILL.md"
DESIGN_MD = SKILL / "DESIGN.md"

REQUIRED_TEMPLATE_FILES = (
    "lighthouserc.cjs",
    "workflow-job.yml",
    "docs-web-vitals.md",
    "package-scripts.json",
    "gitignore-snippet.txt",
)

LIGHTHOUSE_CJS = TEMPLATES / "lighthouserc.cjs"
WORKFLOW_YML = TEMPLATES / "workflow-job.yml"
PACKAGE_SCRIPTS = TEMPLATES / "package-scripts.json"

SKILL_MD_SNIPPETS = (
    "test:web-vitals",
    "settings.chromeFlags",
    "node-runner.js",
    "No usable sandbox",
    "NO_COLOR",
)

LIGHTHOUSE_CJS_SNIPPETS = (
    "total-blocking-time",
    "--no-sandbox",
    "--disable-setuid-sandbox",
    "--disable-dev-shm-usage",
    "NO_COLOR=1",
    "http://127",
)

failures: list[str] = []


def check(cond: bool, msg: str) -> None:
    if cond:
        print(f"  ok  {msg}")
    else:
        print(f" FAIL {msg}")
        failures.append(msg)


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


print("== artefatos ==")
check(DESIGN_MD.is_file(), "DESIGN.md presente")
for name in REQUIRED_TEMPLATE_FILES:
    check((TEMPLATES / name).is_file(), f"templates/{name} presente")
check(HERE.joinpath("smoke_test.py").is_file(), "tests/smoke_test.py (este arquivo)")

print("== lighthouserc.cjs (texto) ==")
lhci_text = read_text(LIGHTHOUSE_CJS)
for snippet in LIGHTHOUSE_CJS_SNIPPETS:
    check(snippet in lhci_text, f"lighthouserc.cjs contém {snippet!r}")

print("== lighthouserc.cjs (Node require) ==")
node_check = r"""
const c = require(process.argv[1]);
if (!c.ci?.collect?.settings?.chromeFlags) {
  console.error('missing ci.collect.settings.chromeFlags');
  process.exit(1);
}
if (c.ci.collect.chromeFlags) {
  console.error('top-level collect.chromeFlags must be omitted (NodeRunner ignores it)');
  process.exit(1);
}
"""
proc = subprocess.run(
    ["node", "-e", node_check, str(LIGHTHOUSE_CJS)],
    capture_output=True,
    text=True,
)
check(proc.returncode == 0, "Node valida shape de lighthouserc.cjs")
if proc.returncode != 0 and proc.stderr.strip():
    print(proc.stderr.strip())

print("== SKILL.md (gotchas documentados) ==")
skill_text = read_text(SKILL_MD)
for snippet in SKILL_MD_SNIPPETS:
    check(snippet in skill_text, f"SKILL.md contém {snippet!r}")

print("== package-scripts.json ==")
pkg = json.loads(read_text(PACKAGE_SCRIPTS))
scripts = pkg.get("scripts") or {}
check(
    scripts.get("test:web-vitals") == "lhci autorun --config=lighthouserc.cjs",
    "package-scripts.json define test:web-vitals → lhci autorun",
)
check("@lhci/cli" in (pkg.get("devDependencies") or {}), "package-scripts.json lista @lhci/cli")

print("== workflow-job.yml ==")
workflow = read_text(WORKFLOW_YML)
check("test:web-vitals" in workflow, "workflow-job.yml invoca test:web-vitals")
check("CHROME_PATH" in workflow, "workflow-job.yml exporta CHROME_PATH")
check("collect.settings.chromeFlags" in workflow or "settings.chromeFlags" in workflow, "workflow-job.yml documenta chromeFlags")

if failures:
    print(f"\n{len(failures)} falha(s)")
    sys.exit(1)

print("\nPASSOU: web-vitals-ci smoke")
