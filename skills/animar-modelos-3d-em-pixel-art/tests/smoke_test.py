#!/usr/bin/env python3
"""Smoke token-free da skill animar — exercita inspect_3mf sem Blender nem assets pesados.

    python3 skills/animar-modelos-3d-em-pixel-art/tests/smoke_test.py
"""

from __future__ import annotations

import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
SKILL = os.path.dirname(HERE)
SCRIPTS = os.path.join(SKILL, "scripts")
INSPECT = os.path.join(SCRIPTS, "inspect_3mf.py")

MINIMAL_MODEL = """<?xml version="1.0" encoding="UTF-8"?>
<model unit="millimeter" xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02">
  <resources>
    <object id="1" name="smoke-cube">
      <mesh>
        <vertices>
          <vertex x="0" y="0" z="0"/>
          <vertex x="1" y="0" z="0"/>
          <vertex x="0" y="1" z="0"/>
        </vertices>
        <triangles>
          <triangle v1="0" v2="1" v3="2"/>
        </triangles>
      </mesh>
    </object>
  </resources>
  <build>
    <item objectid="1"/>
  </build>
</model>
"""

failures: list[str] = []


def check(cond: bool, msg: str) -> None:
    if cond:
        print(f"  ok  {msg}")
    else:
        print(f" FAIL {msg}")
        failures.append(msg)


def load_inspect():
    spec = importlib.util.spec_from_file_location("inspect_3mf", INSPECT)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def make_minimal_3mf(path: str) -> None:
    with zipfile.ZipFile(path, "w") as archive:
        archive.writestr("3D/smoke.model", MINIMAL_MODEL)


print("== inspect_3mf (import) ==")
inspect_mod = load_inspect()
from io import BytesIO

parsed = inspect_mod.inspect_model(BytesIO(MINIMAL_MODEL.encode("utf-8")))
check(parsed.get("unit") == "millimeter", "unit = millimeter")
check(len(parsed.get("resources", [])) == 1, "um resource")
res = parsed["resources"][0]
check(res["name"] == "smoke-cube", "object name")
check(res["vertices"] == 3 and res["triangles"] == 1, "mesh counts")
check(len(parsed.get("build", [])) == 1, "build item")

print("== inspect_3mf (CLI) ==")
with tempfile.TemporaryDirectory() as tmp:
    model_path = os.path.join(tmp, "smoke.3mf")
    make_minimal_3mf(model_path)
    proc = subprocess.run(
        [sys.executable, INSPECT, model_path],
        capture_output=True,
        text=True,
        check=False,
    )
    check(proc.returncode == 0, f"CLI exit 0 (stderr: {proc.stderr[:200]!r})")
    if proc.returncode == 0:
        report = json.loads(proc.stdout)
        check("3D/smoke.model" in report, "report key for .model member")
        inner = report["3D/smoke.model"]
        check(inner["resources"][0]["triangles"] == 1, "CLI mesh triangles")

print("== artefatos da skill ==")
check(os.path.isfile(os.path.join(SKILL, "scripts", "inspect_3mf.py")), "inspect_3mf.py")
check(os.path.isfile(os.path.join(SKILL, "references", "workflow.md")), "workflow.md")

if failures:
    print(f"\n{len(failures)} failure(s)")
    sys.exit(1)
print("\nPASS")