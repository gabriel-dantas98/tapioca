#!/usr/bin/env python3
"""Testes unitários do inventário de skills (frontmatter)."""

from __future__ import annotations

import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))

from smoke_plugin_inventory import validate_skill_md  # noqa: E402

SMOKE = ROOT / "tests" / "smoke_plugin_inventory.py"


def check(cond: bool, msg: str) -> None:
    if not cond:
        print(f"FAIL {msg}", file=sys.stderr)
        sys.exit(1)


def main() -> int:
    with tempfile.TemporaryDirectory() as tmp:
        skill_md = Path(tmp) / "SKILL.md"
        skill_md.write_text("---\nname: no-desc\n---\n# body\n", encoding="utf-8")
        errs = validate_skill_md(skill_md, "no-desc")
        check(any("sem description:" in e for e in errs), "deveria falhar sem description:")

        skill_md.write_text("---\nname:no-space\n---\n", encoding="utf-8")
        errs = validate_skill_md(skill_md, "no-space")
        check(any("sem name:" in e for e in errs), "name sem espaço após : deve falhar")

        proc = subprocess.run(
            [sys.executable, str(SMOKE)],
            cwd=ROOT,
            capture_output=True,
            text=True,
        )
        check(proc.returncode == 0, f"smoke_plugin_inventory.py no repo real: {proc.stderr or proc.stdout}")

    print("test_smoke_plugin_inventory_frontmatter: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())