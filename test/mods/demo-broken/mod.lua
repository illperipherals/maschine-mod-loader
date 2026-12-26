return { id = "demo-broken", name = "Hooks that fail", version = "1", api = 1, setup = function(mods)
    local PAGE = "Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3"
    mods.wrap(PAGE, "setupScreenButton4", function(next, self) next() BROKEN = (BROKEN or 0) + 1 error("bug after next") end)
    mods.wrap(PAGE, "noSuchMethod", function() end)
    mods.page{ module = "Scripts/Mods/demo-broken/Missing", class = "Missing" }
end }
