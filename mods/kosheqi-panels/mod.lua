-- SPDX-License-Identifier: Apache-2.0
-- Kosheqi's instrument panels as a mod. The page script is Kosheqi's own under another name; build.py makes it. Keep this
-- mod last in enabled.lua: it looks for Reaktor and Kontakt instruments by their parameters, so panels that know a
-- plug-in by its name should be asked first.
return { id = "kosheqi-panels", name = "Kosheqi's instrument panels", version = "dfa8d84", api = 1, setup = function(mods)
    local page = mods.page{ module = "Scripts/Mods/kosheqi-panels/KosheqiPanelPage", class = "KosheqiPanelPage",
                            ready = function(page) KosheqiPanelPage.PageID = page.id end }
    mods.panel{
        match = function()
            local Page = rawget(_G, "KosheqiPanelPage")
            return Page and Page.getFocusPanel() ~= nil
        end,
        open = page.open,
    }
end }
