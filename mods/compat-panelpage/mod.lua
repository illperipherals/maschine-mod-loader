-- SPDX-License-Identifier: Apache-2.0
-- Panels made from Native Instruments' example call their page PanelPage and install it by changing Maschine's scripts.
-- This tells the loader about them, so that PANEL follows the selected sound to them too. Does nothing without them.
return { id = "compat-panelpage", name = "Panels not made for the loader", version = "1", api = 1, setup = function(mods)
    mods.panel{
        match = function()
            local Page = rawget(_G, "PanelPage")
            return Page and Page.getFocusPanel() ~= nil
        end,
        open = function() PanelPage.open() end,
    }
end }
