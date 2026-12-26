#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Builds Nightjar's panel as a mod folder, from a checkout of nightjar-network-audio:

    python3 build.py <nightjar-network-audio> <Built-in/version> <new folder>/nightjar-panel

Runs Nightjar's own make_overlay.py in a scratch folder and takes only Nightjar's files from it: the page, the stylesheet
and the pictures. The changed copies of Maschine's files are thrown away.
"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

if len(sys.argv) != 4:
    sys.exit(__doc__)
nightjar, builtin, out = map(Path, sys.argv[1:])
if out.name != "nightjar-panel" or out.exists():
    sys.exit("the last argument must be a new folder called nightjar-panel")

OLD, NEW = "Maschine/HW/MH1071/Panel/", "Maschine/HW/MH1071/Mods/nightjar-panel/"
with tempfile.TemporaryDirectory() as scratch:
    scratch = Path(scratch)
    subprocess.run([sys.executable, nightjar / "panel/make_overlay.py", builtin, scratch], check=True,
                   stdout=subprocess.DEVNULL)
    out.mkdir(parents=True)
    shutil.copy(Path(__file__).with_name("mod.lua"), out)
    shutil.copy(scratch / "Scripts/Maschine/MaschineMH1071/Pages/NightjarPanelPage.lua", out)
    style = (scratch / "stylesheets/Maschine/HW/MaschineMH1071/NightjarPanelPage.txt").read_text(encoding="utf-8")
    (out / "style.txt").write_text(style.replace(OLD, NEW), encoding="utf-8")
    shutil.copytree(scratch / "pictures" / OLD, out / "pictures")
print(f"built {out}")
