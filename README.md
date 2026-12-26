# Maschine+ mod loader

Lets several script mods run side by side on a Maschine+ with Custom Resources.

Today every mod ships its own changed copies of the same few Maschine files, so installing one mod removes another. With
the loader no mod changes a Maschine file. Each mod is a folder of its own, and the loader starts them all.

**Early version.** The loader ran on a Maschine+ (3.7.3) on 25 December 2026 with two small test mods, next to other
people's mods, and later that evening with Nightjar's panel as a real mod with its own stylesheet and pictures. This is
not made or supported by Native Instruments.

## Install a mod

You need Python 3 and the card of your Maschine+ on the computer. Back up `Maschine Resources/Custom` first.

    python3 modtool.py install "<card>/Native Instruments/Maschine Resources/Custom/3.7.3" path/to/author-mod
    python3 modtool.py list    "<card>/Native Instruments/Maschine Resources/Custom/3.7.3"
    python3 modtool.py remove  "<card>/Native Instruments/Maschine Resources/Custom/3.7.3" author-mod

Then press RELOAD in Settings > SYSTEM > ADVANCED > Custom Resources. A mod with a stylesheet also needs EXPORT pressed
there once, because the tool adds one import to a copy of a Maschine stylesheet, and that copy comes from your own device.

**Something wrong?** `Scripts/Mods/loader-log.txt` in the same folder says what each mod did. To switch the loader and all
its mods off, delete `Scripts/Maschine/Controllers.lua` and press RELOAD.

## Write a mod

See [docs/WRITING-MODS.md](docs/WRITING-MODS.md). The smallest complete one is
[examples/loader-status](examples/loader-status); [mods/nightjar-panel](mods/nightjar-panel) is a real one, and
[mods/kosheqi-panels](mods/kosheqi-panels) turns panels that replace CreativeCave's into a mod beside them.

Panels made from Native Instruments' example, such as CreativeCave's, are not mods for the loader yet.
[mods/compat-panelpage](mods/compat-panelpage) lets PANEL follow the selected sound to those as well.

## What it changes on the card

| File | Why |
|---|---|
| `Scripts/Maschine/Controllers.lua` | Starts the loader, then Maschine as usual. Written from scratch, no Maschine code in it |
| `Scripts/Mods/` | The loader, the list of enabled mods and one folder per mod |
| `stylesheets/.../ExpandYourSoundPage.txt` | One import per mod that has a stylesheet. Your own copy, only when needed |
| `stylesheets/.../MaschineMH1071/Mods/`, `pictures/.../MH1071/Mods/` | The mods' own stylesheets and pictures |

Mods that still replace Maschine's files keep working next to it, as long as they leave `Controllers.lua` and
`ExpandYourSoundPage.txt` alone.

## Tests

`test/run.sh` runs what needs no Maschine files. With an export of your own it also boots Maschine's real controller script on
the computer; the script's header says how.

## Licence

Apache License 2.0, see [LICENSE](LICENSE). No files of Native Instruments are in this repository: please keep it so, and
don't publish an export. Maschine is a trademark of its owner.
