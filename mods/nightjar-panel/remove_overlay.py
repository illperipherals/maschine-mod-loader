#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Takes the changes of Nightjar's make_overlay.py out of a Custom/version folder, so that the mod can replace them:

    python3 remove_overlay.py <Custom/version>

Other mods' changes in the same three files stay as they are. Nightjar's own old files stay too; nothing loads them.
"""
import re
import sys
from pathlib import Path

if len(sys.argv) != 2:
    sys.exit(__doc__)
custom = Path(sys.argv[1])

CUTS = {
    "Scripts/Maschine/MaschineMH1071/MaschineControllerMH1071.lua":
        r"\n    -- Nightjar's PANEL page, on a page id .*?\n    end\n",
    "Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3.lua":
        r"\n-- NIGHTJAR PANELS BEGIN .*?-- NIGHTJAR PANELS END\n",
    "stylesheets/Maschine/HW/MaschineMH1071/MaschineMH1071Styles.txt":
        r'@import url\("Maschine/HW/MaschineMH1071/NightjarPanelPage\.txt"\);\n',
}
changed = {}
for name, cut in CUTS.items():
    path = custom / name
    if not path.exists():
        continue
    text = path.read_bytes().decode("utf-8")
    new, count = re.subn(cut, "", text, flags=re.S)
    if count > 1 or "Nightjar" in new:
        sys.exit(f"{path}: not as make_overlay.py leaves it. Nothing was changed.")
    if count:
        changed[path] = new
for path, text in changed.items():
    path.write_bytes(text.encode("utf-8"))
    print(f"cleaned {path}")
