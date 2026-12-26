return { id = "demo-lfo", name = "Page on SHIFT + AUTO", version = "1", api = 1, setup = function(mods)
    local page = mods.page{ module = "Scripts/Mods/demo-lfo/DemoPage", class = "DemoPage" }
    mods.shiftButton("BUTTON_AUTO_WRITE", function(pressed) if pressed then page.open() end end)
    mods.panel{ match = function() return FOCUS == "lfo" end, open = page.open }
    mods.wrap("Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3", "setupScreenButton4", function(next, self) next() ORDER[#ORDER+1] = "lfo" end)
end }
