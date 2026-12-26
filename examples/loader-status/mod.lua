-- SHIFT + AUTO opens a page with the state of the loader. Also counts how often the plug-in page ran a hook.
return { id = "loader-status", name = "Loader status", version = "1", api = 1, setup = function(mods)
    mods.hookCount = 0
    local page = mods.page{ module = "Scripts/Mods/loader-status/ModStatusPage", class = "ModStatusPage" }
    mods.shiftButton("BUTTON_AUTO_WRITE", function(pressed) if pressed then page.open() end end)
    -- the ids of buttons pressed with SHIFT, to see which one AUTO really sends
    mods.wrap("Scripts/Maschine/HardwareControllerBase", "onSwitchEvent", function(next, self, id, pressed)
        if pressed and self:getShiftPressed() then
            mods.trace("SHIFT + button "..tostring(id)..", AUTO_WRITE is "..tostring(NI.HW.BUTTON_AUTO_WRITE)
                ..", AUTO is "..tostring(NI.HW.BUTTON_AUTO))
        end
        return next(id, pressed)
    end)
    mods.wrap("Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3", "setupScreenButton4", function(next, self)
        mods.hookCount = mods.hookCount + 1
        return next()
    end)
end }
