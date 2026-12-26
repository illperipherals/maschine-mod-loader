#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Installs mods for the shared Maschine+ mod loader.

    python3 modtool.py install <Custom/version> <mod folder>...
    python3 modtool.py remove  <Custom/version> <mod id>...
    python3 modtool.py list    <Custom/version>

<Custom/version> is a folder such as "Native Instruments/Maschine Resources/Custom/3.7.3" on the card. The first mod with a
stylesheet also needs Maschine's own files: press EXPORT in Settings > SYSTEM > ADVANCED > Custom Resources, which
puts them in Built-in/version next to Custom. Use --builtin <folder> if they are somewhere else.

Press RELOAD on the Maschine+ afterwards. Needs Python 3 only.
"""
import argparse
import re
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
HW = "Maschine/HW/MaschineMH1071/"
ENTRY = "Scripts/Maschine/Controllers.lua"
MODS = "Scripts/Mods"
STYLES = "stylesheets/" + HW + "Mods"
PICTURES = "pictures/Maschine/HW/MH1071/Mods"
# Maschine's skin imports this small stylesheet, and no known mod changes it. It carries the imports of all mods.
HOST = "stylesheets/" + HW + "ExpandYourSoundPage.txt"
BEGIN, END = "// MODS BEGIN (written by modtool.py)", "// MODS END"
ID = re.compile(r"[a-z0-9]+(-[a-z0-9]+)+")


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    # A stopped copy must not leave half a script: Maschine would drop the whole Custom folder
    new = path.with_name(path.name + ".new")
    new.write_bytes(text.encode("utf-8"))
    new.replace(path)


def enabled(custom):
    path = custom / MODS / "enabled.lua"
    return re.findall(r'"([^"]+)"', path.read_text(encoding="utf-8")) if path.exists() else []


def read_mod(folder):
    """Checks a mod folder and returns its id. Everything is checked before anything is written."""
    if not (folder / "mod.lua").is_file():
        sys.exit(f"{folder}: no mod.lua")
    found = re.search(r'\bid\s*=\s*"([^"]*)"', (folder / "mod.lua").read_text(encoding="utf-8"))
    if not found or not ID.fullmatch(found[1]):
        sys.exit(f"{folder}: mod.lua needs an id such as author-name: lower-case letters, digits and dashes")
    if folder.resolve().name != found[1]:
        sys.exit(f"{folder}: the folder must have the name of the mod, {found[1]}")
    style = folder / "style.txt"
    if style.exists():
        text = style.read_text(encoding="utf-8")
        if "@import" in text:
            sys.exit(f"{style}: a mod's stylesheet can't import others")
        if text.count("{") != text.count("}"):
            sys.exit(f"{style}: the numbers of {{ and }} differ")
        for path in re.findall(r'url\("([^"]+)"\)', text):
            own = f"Maschine/HW/MH1071/Mods/{found[1]}/"
            if path.startswith(own) and not (folder / "pictures" / path[len(own):]).is_file():
                sys.exit(f"{style}: picture missing: {path[len(own):]}")
    return found[1]


def strip(text):
    if BEGIN not in text:
        return text
    return text[:text.index(BEGIN)] + text[text.index(END) + len(END):].lstrip("\r\n")


def host_text(custom, builtin):
    """The stylesheet that carries the imports, without them. None when it can't be found."""
    for path in (custom / HOST, builtin / HOST):
        if path.exists():
            return strip(path.read_text(encoding="utf-8"))
    return None


def write_host(custom, builtin, ids):
    styled = [i for i in ids if (custom / STYLES / f"{i}.txt").exists()]
    path = custom / HOST
    if not styled:
        if path.exists() and BEGIN in path.read_text(encoding="utf-8"):
            write(path, strip(path.read_text(encoding="utf-8")))
        return
    imports = [f'@import url("{HW}Mods/{i}.txt");' for i in styled]
    write(path, "\n".join([BEGIN, *imports, END, "", ""]) + host_text(custom, builtin))


def write_enabled(custom, ids):
    write(custom / MODS / "enabled.lua", "return {" + "".join(f'\n    "{i}",' for i in ids) + "\n}\n")


def check_entry(custom):
    entry = custom / ENTRY
    if entry.exists() and "Scripts/Mods/loader" not in entry.read_text(encoding="utf-8"):
        sys.exit(f"{entry} belongs to another mod. Nothing was changed.")


def drop_files(custom, mod):
    for folder in (custom / MODS / mod, custom / PICTURES / mod):
        if folder.exists():
            shutil.rmtree(folder)
    (custom / STYLES / f"{mod}.txt").unlink(missing_ok=True)


def install(custom, builtin, folders):
    check_entry(custom)
    mods = {read_mod(folder): folder for folder in folders}
    if any((folder / "style.txt").exists() for folder in folders) and host_text(custom, builtin) is None:
        sys.exit(f"{builtin / HOST} not found. Press EXPORT on the Maschine+ first, or use --builtin.")
    ids = enabled(custom)
    before = [i for i in ids if i not in mods]
    for mod, folder in mods.items():
        # Off while its files change
        write_enabled(custom, before)
        drop_files(custom, mod)
        shutil.copytree(folder, custom / MODS / mod,
                        ignore=shutil.ignore_patterns("pictures", "style.txt", ".*", "__pycache__", "*.py"))
        if (folder / "style.txt").exists():
            write(custom / STYLES / f"{mod}.txt", (folder / "style.txt").read_text(encoding="utf-8"))
        if (folder / "pictures").exists():
            shutil.copytree(folder / "pictures", custom / PICTURES / mod, ignore=shutil.ignore_patterns(".*"))
    ids = ids + [i for i in mods if i not in ids]      # an update keeps its place in the order
    write_host(custom, builtin, ids)
    write_enabled(custom, ids)
    write(custom / MODS / "loader.lua", (HERE / "loader" / MODS / "loader.lua").read_text(encoding="utf-8"))
    # Last, because this is the file that starts everything
    write(custom / ENTRY, (HERE / "loader" / ENTRY).read_text(encoding="utf-8"))


def remove(custom, builtin, gone):
    ids = enabled(custom)
    for mod in gone:
        if mod not in ids:
            sys.exit(f"{mod} is not installed")
    ids = [i for i in ids if i not in gone]
    write_enabled(custom, ids)
    write_host(custom, builtin, ids)
    for mod in gone:
        drop_files(custom, mod)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["install", "remove", "list"])
    parser.add_argument("custom", type=Path)
    parser.add_argument("mods", nargs="*")
    parser.add_argument("--builtin", type=Path)
    args = parser.parse_args()
    custom = args.custom.resolve()
    if custom.parent.name != "Custom":
        sys.exit(f"{custom} is not a Custom/version folder")
    builtin = args.builtin or custom.parent.parent / "Built-in" / custom.name
    if args.command != "list" and not args.mods:
        parser.error("name at least one mod")
    if args.command == "install":
        install(custom, builtin, [Path(m) for m in args.mods])
    elif args.command == "remove":
        remove(custom, builtin, args.mods)
    print("mods: " + (", ".join(enabled(custom)) or "none"))


if __name__ == "__main__":
    main()
