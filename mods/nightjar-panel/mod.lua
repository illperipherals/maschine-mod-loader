-- SPDX-License-Identifier: Apache-2.0
-- Nightjar's panels as a mod. The page script is Nightjar's own, unchanged; build.py puts it beside this file. This
-- file does what make_overlay.py does today by editing ControlPageMK3.lua and MaschineControllerMH1071.lua.
local PAGE = "Scripts/Mods/nightjar-panel/NightjarPanelPage"
local CONTROL = "Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3"

-- Nil until the page is loaded, and for a plug-in that is not Nightjar's
local function focusPanel()
    local Page = rawget(_G, "NightjarPanelPage")
    return Page and Page.getFocusPanel()
end

local function picture(kind, index)
    local Page = rawget(_G, "NightjarPanelPage")
    return Page and Page.getPicture(kind, index)
end

return { id = "nightjar-panel", name = "Nightjar panels", version = "0.5.6", api = 1, setup = function(mods)

    -- The page closes itself when the focus moves to another plug-in. For that it has to know its page id.
    local page = mods.page{ module = PAGE, class = "NightjarPanelPage",
                            ready = function(page) NightjarPanelPage.PageID = page.id end }

    mods.panel{ match = focusPanel, open = page.open }

    -- Thumbnail and logo of a Nightjar plug-in. Every other plug-in keeps what it had.
    mods.wrap("Scripts/Shared/Components/SlotStackStudio", "getPluginPicture", function(next, self, index)
        return picture("icon", index) or next(index)
    end)
    mods.wrap(CONTROL, "getFocusPluginLogoAndColor", function(next, self)
        local logo = picture("logo", NI.DATA.StateHelper.getFocusSlotIndex(App))
        if logo then return logo, nil, "" end
        return next()
    end)

    -- Maschine does not announce every text that a plug-in changes by itself, so the plug-in page looks five times a
    -- second and redraws the values when a text changed
    mods.wrap(CONTROL, "onControllerTimer", function(next, self)
        next()
        self.NightjarTicks = (rawget(self, "NightjarTicks") or 0) + 1
        if self.NightjarTicks % 10 ~= 0 or self.SetupParametersFunc or not MaschineHelper:isShowingPlugins()
            or not focusPanel() then
            return
        end
        local params, texts = {}, {}
        for index = 1, 8 do
            -- fresh ones: those of the last update may belong to a plug-in that is gone
            local param = NI.DATA.ParameterCache.getParameterByPosition(App, index - 1)
            params[index] = param
            texts[index] = param
                and NI.GUI.ParameterWidgetHelper.getValueString(param, MaschineHelper.isAutoWriting()) or ""
        end
        local seen = table.concat(texts, "\n")
        if seen ~= self.NightjarSeen then
            self.NightjarSeen = seen
            for index = 1, 8 do self.ParameterHandler.Parameters[index] = params[index] end
            self.ParameterHandler:updateParamWidgets()
        end
    end, true)
end }
