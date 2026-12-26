return { id = "demo-rival", name = "Wants the same things", version = "1", api = 1, setup = function(mods)
    mods.shiftButton("BUTTON_AUTO_WRITE", function() end)
    mods.wrap("Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3", "setupScreenButton4", function(next, self) next() ORDER[#ORDER+1] = "rival" end)
end }
