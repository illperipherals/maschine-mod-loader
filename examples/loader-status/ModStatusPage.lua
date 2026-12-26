require "Scripts/Shared/Pages/PageMaschine"
require "Scripts/Shared/Components/ScreenMaschine"

local class = require 'Scripts/Shared/Helpers/classy'
ModStatusPage = class('ModStatusPage', PageMaschine)

local REPORT = "/run/media/mmcblk0p1/Native Instruments/Maschine Resources/Custom/3.7.3/Scripts/Mods/test-report.txt"

function ModStatusPage:__init(Controller)
    PageMaschine.__init(self, "ModStatusPage", Controller)
    self.PageLEDs = {}
    -- only the button row, because it is styled by Maschine itself and needs no stylesheet from a mod
    self.Screen = ScreenMaschine(self)
    self.Screen:addScreenButtonBar(self.Screen.ScreenLeft, { "BACK", "LOADER OK", "", "" }, "HeadButton")
    self.Screen:addScreenButtonBar(self.Screen.ScreenRight, { "", "", "", "" }, "HeadButton")
end

function ModStatusPage:onShow(Show)
    PageMaschine.onShow(self, Show)
    if not Show then return end
    pcall(function() -- the report is a help for reading the result later; the page works without it
        local File = io.open(REPORT, "w")
        if not File then return end
        File:write("mods ", #MaschineMods.loaded, ", hook calls ", MaschineMods.hookCount, "\n")
        for _, Entry in ipairs(MaschineMods.log) do File:write(Entry.mod, ": ", Entry.text, "\n") end
        File:close()
    end)
end

function ModStatusPage:updateScreenButtons(ForceUpdate)
    local Buttons = self.Screen.ScreenButton
    local Texts = { "BACK", "LOADER OK", #MaschineMods.loaded.." MODS", MaschineMods.hookCount.." HOOKS",
                    #MaschineMods.log.." ERRORS", "", "", "" }
    for Index = 1, 8 do
        Buttons[Index]:setText(Texts[Index])
        Buttons[Index]:setVisible(Texts[Index] ~= "")
        Buttons[Index]:setEnabled(Index == 1)
    end
    PageMaschine.updateScreenButtons(self, ForceUpdate)
end

function ModStatusPage:onScreenButton(Index, Pressed)
    if Index == 1 then
        if Pressed then NHLController:getPageStack():popPage() end
        return
    end
    PageMaschine.onScreenButton(self, Index, Pressed)
end
