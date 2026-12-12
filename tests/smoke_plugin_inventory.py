#!/usr/bin/env python3
"""Smoke: inventário do plugin bate com skills/ e agents/ no disco.

Fonte única do inventário (frontmatter, fillings, slug na description).
Chama scripts/validate-plugin-structure.sh só para presença de artefatos shipados.
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKILLS = ROOT / "skills"
AGENTS = ROOT / "agents"

FILLINGS_RE = re.compile(r"fillings include (.+?)\.\s*$")
SLUG_TOKEN_RE = re.compile(r"(^|[^A-Za-z0-9-])({slug})([^A-Za-z0-9-]|$)")


def frontmatter_name(md_path: Path) -> str | None:
    text = md_path.read_text(encoding="utf-8")
    if not text.startswith("---\n"):
        return None
    match = re.search(r"^name:\s*(\S+)\s*$", text, re.MULTILINE)
    return match.group(1) if match else None


def parse_fillings(description: str) -> list[str]:
    match = FILLINGS_RE.search(description)
    if not match:
        raise ValueError("description sem 'fillings include …'")
    return [part.strip() for part in match.group(1).split(",") if part.strip()]


def slug_token_in_description(slug: str, description: str) -> bool:
    pattern = SLUG_TOKEN_RE.pattern.format(slug=re.escape(slug))
    return re.search(pattern, description) is not None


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

    shipped_agents = ("humanizer-br", "usabilidade-br")
    for agent_stem in shipped_agents:
        if not (AGENTS / f"{agent_stem}.md").is_file():
            failures.append(f"agents/{agent_stem}.md ausente (agent shipado)")

    agent_files = sorted(AGENTS.glob("*.md"))
    if not agent_files:
        failures.append("nenhum agent em agents/")
    for agent_md in agent_files:
        stem = agent_md.stem
        text = agent_md.read_text(encoding="utf-8")
        if not text.startswith("---\n"):
            failures.append(f"{agent_md.relative_to(ROOT)} sem frontmatter ---")
            continue
        name = frontmatter_name(agent_md)
        if name != stem:
            failures.append(f"{agent_md.relative_to(ROOT)}: name deve ser {stem!r}, veio {name!r}")

    disk_sorted = sorted(skill_slugs)
    for manifest in (ROOT / ".claude-plugin/plugin.json", ROOT / ".cursor-plugin/plugin.json"):
        rel = manifest.relative_to(ROOT)
        data = json.loads(manifest.read_text(encoding="utf-8"))
        description = data.get("description", "")
        if not isinstance(description, str):
            failures.append(f"{rel}: description inválida")
            continue
        try:
            manifest_slugs = sorted(parse_fillings(description))
        except ValueError as exc:
            failures.append(f"{rel}: {exc}")
            continue
        if manifest_slugs != disk_sorted:
            failures.append(
                f"{rel}: fillings na description {manifest_slugs!r} != skills/ no disco {disk_sorted!r}"
            )
        for slug in skill_slugs:
            if not slug_token_in_description(slug, description):
                failures.append(f"{rel}: slug {slug!r} não aparece como token na description")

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