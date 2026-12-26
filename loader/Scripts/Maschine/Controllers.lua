-- SPDX-License-Identifier: Apache-2.0
-- Entry point of the shared mod loader. It takes the place of Maschine's own Controllers.lua, which only picks the
-- controller script for the connected hardware. If the loader itself fails, Maschine starts as if it were not there.
if NHLController:getControllerAcronym() == "MH1071" then
    local Ok, Error = pcall(require, "Scripts/Mods/loader")
    if not Ok then
        print("[mods] loader did not start: "..tostring(Error))
        pcall(function()
            local File = io.open("/run/media/mmcblk0p1/Native Instruments/Maschine Resources/Custom/3.7.3/Scripts/Mods/loader-log.txt", "a")
            File:write("loader did not start: ", tostring(Error), "\n")
            File:close()
        end)
    end
end

require "Scripts/Maschine/MaschineMH1071/MaschineControllerMH1071"
