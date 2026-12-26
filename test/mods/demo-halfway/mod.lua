return { id = "demo-halfway", name = "Setup that fails", version = "1", api = 1, setup = function(mods)
    mods.wrap("Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3", "setupScreenButton4", function(next, self) next() HALF = true end)
    error("bug in setup")
end }
