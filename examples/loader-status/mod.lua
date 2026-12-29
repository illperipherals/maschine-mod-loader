-- SHIFT + NOTES opens a page with the state of the loader. Also counts how often the plug-in page ran a hook.
return { id = "loader-status", name = "Loader status", version = "1", api = 1, setup = function(mods)
    mods.hookCount = 0
    local page = mods.page{ module = "Scripts/Mods/loader-status/ModStatusPage", class = "ModStatusPage" }
    mods.shiftButton("BUTTON_NOTES", function(pressed) if pressed then page.open() end end)
    mods.wrap("Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3", "setupScreenButton4", function(next, self)
        mods.hookCount = mods.hookCount + 1
        return next()
    end)
end }
