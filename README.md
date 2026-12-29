# Maschine+ mod loader

Lets several script mods run side by side on a Maschine+ with Custom Resources.

Today every mod ships its own changed copies of the same few Maschine files, so installing one mod removes another. With
the loader no mod changes a Maschine file. Each mod is a folder of its own, and the loader starts them all.

**Early version.** So far it has run on one Maschine+ (3.7.3), since 25 December 2026, with the first four mods below side
by side and next to other people's mods. This is not made or supported by Native Instruments.

## Mods made for it

| Mod | What it does | Opens with | Get it |
|---|---|---|---|
| Nightjar panels | Front panels for the plug-ins Nightjar Send and Receive | PANEL | [Web installer][nj-web], or [build it](mods/nightjar-panel) |
| [Nightjar mixer][nj-mixer] | All Sends and Receives on one page | SHIFT + MIXER | [Web installer][nj-web], or [download][nj-rel] |
| [Nightjar Drop][nj-drop], a pre-release | People send sounds from their phones, and you put them on pads | SHIFT + SAMPLE | [Web installer][nj-web], or [by hand][nj-hand]. Not with `modtool.py` |
| [Kosheqi's instrument panels][ko] | Monark, Prism, Massive, FM8, Carbon 2 and more | PANEL | [Build it](mods/kosheqi-panels) |
| [Panels not made for the loader](mods/compat-panelpage) | PANEL follows the selected sound to CreativeCave's panels and others like them | | In this repository |

The web installer works in Chrome or Edge. It puts the loader on the card too, and keeps the mods that are there.

**Made one?** Open an issue or a pull request, and it goes on this list.

## Mods that can run beside it

These are not made for the loader. They change some of Maschine's files themselves, but not the two that the loader needs.

| Mod | Next to the loader |
|---|---|
| [CreativeCave's instruments](https://github.com/photogeen/creativecave-plugins) and their panels | Works on our Maschine+ |
| [Kosheqi's Ableton export](https://github.com/Kosheqi/maschine-plus-mods) | On our card with the loader. The export itself was not checked |
| [JC-303](https://github.com/unbrokendub/maschineplus) and its panel | On our card with the loader. The panel was not checked |
| [LoopERER](https://github.com/newworldsila/LoopERER) | Not tried, only its code read |
| [Melodic Step Recorder](https://github.com/JK0N/maschine-plus-melodic-step-recorder) | Not tried, only its code read |
| [prodbysmolec's mods](https://github.com/prodbysmolec/maschine-plus-mods) | Not tried, only the code read. **Wenn** uses SHIFT + SAMPLE for its fill, so Nightjar Drop would not open |

They were read on 29 December 2026 and can change. They may also get in each other's way: several change the same files of
Maschine. Back up your Custom folder first, and read what each installer says about other mods.

[nj-web]: https://illperipherals.github.io/nightjar-network-audio/
[nj-mixer]: https://github.com/illperipherals/nightjar-network-audio/blob/main/docs/USER-GUIDE.md#the-network-mixer
[nj-drop]: https://github.com/illperipherals/nightjar-network-audio/blob/main/docs/DROP.md
[nj-hand]: https://github.com/illperipherals/nightjar-network-audio/blob/main/docs/DROP.md#install
[nj-rel]: https://github.com/illperipherals/nightjar-network-audio/releases
[ko]: https://kosheqi.github.io/maschine-plus-mods/panels.html

## Install a mod

Nightjar's mods have the [web installer][nj-web]. For any other mod you need Python 3 and the card of your Maschine+ on the
computer. Back up `Maschine Resources/Custom` first.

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

## What it changes on the card

| File | Why |
|---|---|
| `Scripts/Maschine/Controllers.lua` | Starts the loader, then Maschine as usual. Written from scratch, no Maschine code in it |
| `Scripts/Mods/` | The loader, the list of enabled mods and one folder per mod |
| `stylesheets/.../ExpandYourSoundPage.txt` | One import per mod that has a stylesheet. Your own copy, only when needed |
| `stylesheets/.../MaschineMH1071/Mods/`, `pictures/.../MH1071/Mods/` | The mods' own stylesheets and pictures |

[Mods that replace Maschine's files](#mods-that-can-run-beside-it) can run next to it, as long as they leave `Controllers.lua`
and `ExpandYourSoundPage.txt` alone.

## Tests

`test/run.sh` runs what needs no Maschine files. With an export of your own it also boots Maschine's real controller script on
the computer; the script's header says how.

## Licence

Apache License 2.0, see [LICENSE](LICENSE). No files of Native Instruments are in this repository: please keep it so, and
don't publish an export. Maschine is a trademark of its owner.
