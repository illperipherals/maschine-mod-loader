# Writing a mod

A mod is a folder named after its id:

    author-name/
        mod.lua          required
        *.lua            your pages and helpers
        style.txt        optional stylesheet
        pictures/        optional pictures

The id has lower-case letters, digits and dashes, and at least one dash. No dots: Lua reads them as folders.

```lua
return { id = "author-name", name = "Name", version = "1.0", api = 1, setup = function(mods)
    local page = mods.page{ module = "Scripts/Mods/author-name/MyPage", class = "MyPage" }
    mods.shiftButton("BUTTON_NOTES", function(pressed) if pressed then page.open() end end)
end }
```

`setup` runs before Maschine loads its own scripts, so none of its classes exist yet. Do the work in the calls below.

## Calls

**`mods.wrap(module, method, fn, optional)`** runs `fn(next, self, ...)` around a method of the class in that script.
`next(...)` is what was there before: Maschine's method, or another mod's wrap around it. Pass its results on. The last
mod in the list is the outermost. If Maschine may not have the method, pass `true` last; `next()` then does nothing.

```lua
mods.wrap("Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3", "setupScreenButton4", function(next, self)
    next()
    -- your change
end)
```

**`mods.after(module, fn)`** runs `fn(class)` once, right after Maschine loads that script.

**`mods.page{ module=, class=, ready= }`** adds a page. It returns a table with `open()` and `close()`, and, once Maschine
has started, `id` and `instance`. `ready(page)` is optional and runs at that moment. All mods share one page id, because
Maschine has few spare ones: use `page.open()` and never push an id yourself.

**`mods.panel{ match=, open= }`** puts PANEL on button 4 of the plug-in page while `match()` is true. The first mod that
matches gets it, so match only your own plug-ins. Once a panel is open, PANEL follows the selected sound to other plug-ins with
a panel, also those of other mods, until the player presses BACK. For that your page has to close itself (`page.close()`)
when the focus is no longer on one of your plug-ins; look in its `onControllerTimer`.

**`mods.shiftButton(name, fn)`** claims SHIFT and a button, by its name in `NI.HW`. `fn(pressed)` runs for press and
release. Returns false, with a line in the log, when another mod has it or when Maschine uses SHIFT with that button itself:
ARRANGER, AUTO, BROWSER, CHORDS, DUPLICATE, FILE, FIXED VEL, FOLLOW, KEYBOARD, LOCK, MACRO, MUTE, NOTE REPEAT, PAD MODE,
PATTERN, PERFORM, PLAY, REC, RESTART, SCENE, SELECT, STEP, TAP, VARIATION, the group buttons, the buttons above the screens,
the arrows and the wheel. This list is from Maschine 3.7.3.

Free are, for example, `BUTTON_PITCH` and `BUTTON_NOTES` (used by the example loader-status). Taken by mods so far: `BUTTON_MIX` (Nightjar
mixer) and `BUTTON_SAMPLE` (Nightjar Drop). The loader can't see buttons that mods outside it use.

**`mods.trace(text)`** adds a line to `Scripts/Mods/loader-log.txt` (200 lines per start).

## Stylesheets and pictures

Put rules in `style.txt`. Prefix every selector with your mod's name, since all mods share one skin. No `@import`. Pictures
go in `pictures/` and are named like this:

    image: url("Maschine/HW/MH1071/Mods/author-name/knob.png");

## Things that catch people out

- Reading a global that doesn't exist is an error on the device. Use `rawget(_G, "Name")`.
- There is no global `unpack`.
- A script that runs too long restarts Maschine.
- An error in a wrap switches that one wrap off until the next RELOAD. An error in `setup` drops the whole mod. Other
  mods keep running either way, and the log has the message.
- `modtool.py` does not copy files that end in `.py`, so a mod with a Python helper needs an installer of its own.
- Don't ship changed copies of Maschine's files. That is what this replaces.

## Tell people about it

Open an issue or a pull request with a line for the [list of mods](../README.md#mods-made-for-it): what it does, how it opens,
and where to get it.
