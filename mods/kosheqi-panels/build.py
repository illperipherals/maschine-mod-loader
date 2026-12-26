#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Builds Kosheqi's instrument panels as a mod folder, from a checkout of Kosheqi/maschine-plus-mods:

    python3 build.py <maschine-plus-mods> <new folder>/kosheqi-panels

Their page is an extended copy of CreativeCave's PANEL page and replaces it. Here it gets names of its own, so that both
can be installed, and only the 12 panels that Kosheqi added: CreativeCave's own copy keeps showing the others.
"""
import re
import shutil
import sys
from pathlib import Path

KEYS = {"monark", "prism", "massive", "massivelive", "kontaktlive", "fm8", "carbon2", "lazerbass", "newscool",
        "spacedrone", "retromachines", "feelit"}
PICTURES = "Maschine/HW/MH1071/"


def key_of(panel):
    """The panel that a page such as monarkp1 belongs to."""
    return re.sub(r"p\d+$", "", panel)


def convert_script(text):
    text = re.sub(r"\bPanelPage\b", "KosheqiPanelPage", text)
    # Widget names and styles: "PanelKnob"..Index, "PanelBackgroundLeft"
    return re.sub(r'"Panel(?=[A-Z])', '"KosheqiPanel', text)


def convert_style(text):
    head = re.match(r"(?://[^\n]*\n|\s)*", text)[0]
    out = [head]
    for selector, body in re.findall(r"([^{}]+)\{([^{}]*)\}", re.sub(r"//[^\n]*", "", text)):
        selector = selector.strip()
        name = re.fullmatch(r"(?:Label|Bar)[#.](\w+)(?:\[(panel|frame)=(\w+)\])?", selector)
        if not name:
            sys.exit(f"the stylesheet has a form that this script does not know: {selector}")
        if not name[1].startswith("Panel") or name[2] == "panel" and key_of(name[3]) not in KEYS:
            continue
        if name[1] == "PanelTable":
            body = re.sub(r"\n\s*panel-(\w+):[^\n]*", lambda m: m[0] if m[1] in KEYS else "", body)
        out.append(re.sub(r"(?<=[#.])Panel", "KosheqiPanel", selector) + "\n{" + body + "}\n")
    return "".join(out).replace(f'url("{PICTURES}', f'url("{PICTURES}Mods/kosheqi-panels/')


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    source, out = map(Path, sys.argv[1:])
    if out.name != "kosheqi-panels" or out.exists():
        sys.exit("the last argument must be a new folder called kosheqi-panels")
    custom = source / "panels/Custom/3.7.3"
    script = (custom / "Scripts/Maschine/MaschineMH1071/Pages/PanelPage.lua").read_text(encoding="utf-8")
    style = convert_style((custom / "stylesheets/Maschine/HW/MaschineMH1071/PanelPage.txt").read_text(encoding="utf-8"))
    found = set(re.findall(r"panel-(\w+):", style))
    if found != KEYS:
        sys.exit(f"the panels have changed: {sorted(found ^ KEYS)}")
    out.mkdir(parents=True)
    shutil.copy(Path(__file__).with_name("mod.lua"), out)
    shutil.copy(source / "panels/LICENSE-PanelPage.txt", out)
    (out / "KosheqiPanelPage.lua").write_text(convert_script(script), encoding="utf-8")
    (out / "style.txt").write_text(style, encoding="utf-8")
    shutil.copytree(custom / "pictures" / PICTURES, out / "pictures")
    print(f"built {out}")


main()
