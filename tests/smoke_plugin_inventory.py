#!/usr/bin/env python3
"""Smoke: inventário do plugin bate com skills/ e agents/ no disco."""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKILLS = ROOT / "skills"
AGENTS = ROOT / "agents"


def frontmatter_name(skill_md: Path) -> str | None:
    text = skill_md.read_text(encoding="utf-8")
    if not text.startswith("---\n"):
        return None
    match = re.search(r"^name:\s*(\S+)\s*$", text, re.MULTILINE)
    return match.group(1) if match else None


def main() -> int:
    failures: list[str] = []

    skill_dirs = sorted(p for p in SKILLS.iterdir() if p.is_dir())
    if not skill_dirs:
        failures.append("nenhum diretório em skills/")
    skill_slugs: list[str] = []
    for skill_dir in skill_dirs:
        slug = skill_dir.name
        skill_md = skill_dir / "SKILL.md"
        if not skill_md.is_file():
            failures.append(f"skills/{slug}/ sem SKILL.md")
            continue
        skill_slugs.append(slug)
        name = frontmatter_name(skill_md)
        if name != slug:
            failures.append(f"skills/{slug}/SKILL.md: name deve ser {slug!r}, veio {name!r}")

    agent_files = sorted(AGENTS.glob("*.md"))
    if not agent_files:
        failures.append("nenhum agent em agents/")
    for agent_md in agent_files:
        if not agent_md.read_text(encoding="utf-8").startswith("---\n"):
            failures.append(f"{agent_md.relative_to(ROOT)} sem frontmatter ---")

    for manifest in (ROOT / ".claude-plugin/plugin.json", ROOT / ".cursor-plugin/plugin.json"):
        desc = manifest.read_text(encoding="utf-8")
        for slug in skill_slugs:
            if slug not in desc:
                failures.append(f"{manifest.relative_to(ROOT)} não menciona skill {slug}")

    proc = subprocess.run(
        ["bash", str(ROOT / "scripts/validate-plugin-structure.sh")],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        failures.append("validate-plugin-structure.sh falhou:\n" + (proc.stderr or proc.stdout))

    if failures:
        for item in failures:
            print(f"FAIL {item}", file=sys.stderr)
        return 1

    print(f"smoke_plugin_inventory ok ({len(skill_slugs)} skills, {len(agent_files)} agents)")
    return 0


if __name__ == "__main__":
    sys.exit(main())