dofile((arg[0]:gsub("run%.lua$", "boot.lua")))
print("booted", ControllerScriptInterface ~= nil)
if MaschineMods then for _, l in ipairs(MaschineMods.log) do print("  log", l.mod, l.text) end end
