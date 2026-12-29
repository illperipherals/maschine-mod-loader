-- SPDX-License-Identifier: Apache-2.0
-- Shared mod loader for Maschine+ (API 1).
--
-- No mod edits a Maschine script. A mod is a folder Scripts/Mods/<id>/ with a mod.lua that returns
--     { id = "author-name", name = "Name", version = "1.0", api = 1, setup = function(mods) ... end }
-- (no dots in the id: Lua would read them as folders) and Scripts/Mods/enabled.lua returns the list of ids to start, in order.
--
-- In setup a mod can call:
--     mods.wrap(module, method, fn)   fn(next, self, ...) runs around a method. next(...) is what was there before.
--                                     A method that Maschine may not have (onControllerTimer on some pages) needs
--                                     true as a fourth argument; next() then does nothing.
--     mods.after(module, fn)          fn(class) runs once, right after Maschine loads that script
--     mods.page{ module=, class= }    adds a page and returns it: page.open(), page.close(), page.id, page.instance.
--                                     ready=fn is optional: fn(page) runs once the page exists and has its id
--     mods.panel{ match=, open= }     PANEL on button 4 of the plug-in page when match() is true. Once opened, panels
--                                     follow the selected sound, whoever made them, until the player leaves one
--     mods.shiftButton(name, fn)      claims SHIFT + a button, e.g. "BUTTON_NOTES". Returns false if it isn't free
--
-- An error in a mod switches that one hook or mod off and is noted in mods.log. The others keep running.

local API = 1
local unpack = table.unpack or rawget(_G, "unpack")   -- Maschine makes reading an undefined global an error
local realRequire = require
local mods = { api = API, loaded = {}, log = {} }
rawset(_G, "MaschineMods", mods)

local current           -- id of the mod whose setup is running
local after = {}        -- module -> list of {id, fn}
local seen = {}         -- scripts that Maschine has asked for since the loader started
local pages, panels, buttons = {}, {}, {}
local hostID, controller

-- The log is also a file on the card, so that a problem can be read without the device. New at each start.
local LOG = "/run/media/mmcblk0p1/Native Instruments/Maschine Resources/Custom/3.7.3/Scripts/Mods/loader-log.txt"
local lines = 0
local function write(text, mode)
    lines = lines + 1
    if lines > 200 then return end      -- a mod that fails all the time must not fill the card
    pcall(function()
        local file = io.open(LOG, mode or "a")
        if file then file:write(text, "\n") file:close() end
    end)
end
mods.trace = write
write("loader started, API "..API, "w")

local function note(id, text)
    mods.log[#mods.log + 1] = { mod = id, text = tostring(text) }
    print("[mods] "..tostring(id)..": "..tostring(text))
    write("ERROR "..tostring(id)..": "..tostring(text))
end

local function guard(id, fn, ...)
    local ok, result = pcall(fn, ...)
    if not ok then note(id, result) end
    return ok, result
end

local function pack(...) return { n = select("#", ...), ... } end

----------------------------------------------------------------------------------------------------------------------
-- Hooks that run when Maschine loads a script. Base classes load before the classes built on them, so a changed
-- method reaches those as well.

local function fire(module)
    local list = after[module]
    if not list then return end
    after[module] = nil
    local class = rawget(_G, module:match("([^/]+)$"))
    for _, hook in ipairs(list) do
        if class == nil then note(hook.id, "no class in "..module) else guard(hook.id, hook.fn, class) end
    end
end

rawset(_G, "require", function(module)
    local result = realRequire(module)
    if not seen[module] then
        seen[module] = true
        fire(module)
    end
    return result
end)

local function addAfter(id, module, fn)
    after[module] = after[module] or {}
    table.insert(after[module], { id = id, fn = fn })
    if seen[module] then fire(module) end
end

function mods.after(module, fn) addAfter(current, module, fn) end

local function addWrap(id, module, method, fn, optional)
    addAfter(id, module, function(class)
        local previous = class[method]
        if previous == nil and optional then previous = function() end end
        if type(previous) ~= "function" then error(module.." has no method "..method) end
        local off = false
        class[method] = function(self, ...)
            if off then return previous(self, ...) end
            local called, results, inner = false, nil, nil
            local function next(...)
                called = true
                local r = pack(pcall(previous, self, ...))
                if not r[1] then inner = r[2] or "error" error(inner, 0) end
                results = r
                return unpack(r, 2, r.n)
            end
            local r = pack(pcall(fn, next, self, ...))
            if r[1] then return unpack(r, 2, r.n) end
            if inner then error(inner, 0) end           -- Maschine's own error, not the mod's
            off = true
            note(id, method.." switched off: "..tostring(r[2]))
            if called then return unpack(results, 2, results.n) end
            return previous(self, ...)
        end
    end)
end

function mods.wrap(module, method, fn, optional) addWrap(current, module, method, fn, optional) end

----------------------------------------------------------------------------------------------------------------------
-- Pages. Maschine has only a few page ids that nothing uses, so all pages of all mods share one: the page that was
-- opened last is the one Maschine finds under it.

function mods.page(spec)
    local page = { mod = current, module = spec.module, class = spec.class, ready = spec.ready }
    function page.open()
        write("open "..page.class..", page id "..tostring(hostID)..", ready "..tostring(page.instance ~= nil))
        if not page.instance then return false end
        local stack = NHLController:getPageStack()
        if stack:getTopPage() == hostID then stack:popPage() end   -- another mod's page is open: this one replaces it
        controller.PageManager.Pages[hostID].Page = page.instance
        stack:pushPage(hostID)
        return true
    end
    function page.close()
        local stack = NHLController:getPageStack()
        if page.instance and controller.PageManager.Pages[hostID].Page == page.instance
            and stack:getTopPage() == hostID then
            stack:popPage()
        end
    end
    pages[#pages + 1] = page
    return page
end

local function start(manager)
    write("Maschine's pages are registered")
    controller = manager.Controller
    if #pages > 0 then
        for _, name in ipairs({ "PAGE_FIXED_VELOCITY", "PAGE_ARPEGGIATOR", "PAGE_TAP_TEMPO", "PAGE_DEMO" }) do
            local id = NI.HW[name]
            write("page id "..name.." = "..tostring(id)..(id and manager.Pages[id] and ", used" or ""))
            if id and not manager.Pages[id] then hostID = id break end
        end
        if not hostID then note("loader", "no free page id") end
    end
    for _, page in ipairs(hostID and pages or {}) do
        guard(page.mod, function()
            require(page.module)
            local instance = rawget(_G, page.class)(controller)
            page.id, page.instance = hostID, instance
            manager.Pages[hostID] = manager.Pages[hostID]
                or { Page = instance, Module = page.module, ClassName = page.class }
            write("page "..page.class.." ready")
            if page.ready then page.ready(page) end
        end)
    end
    for name, claim in pairs(buttons) do
        local id = NI.HW[name]
        if not id then
            note(claim.mod, "no button "..name)
        elseif controller.SwitchHandlerShift[id] then
            note(claim.mod, "SHIFT + "..name.." is already used by Maschine")
        else
            controller.SwitchHandlerShift[id] = function(pressed) guard(claim.mod, claim.fn, pressed) end
            write("SHIFT + "..name.." = "..tostring(id).." goes to "..claim.mod)
        end
    end
end

-- The first request for a page from outside register() comes when Maschine has registered all of its own
addAfter("loader", "Scripts/Maschine/PageManager", function(class)
    local register, getPage, depth, started = class.register, class.getPage, 0, false
    function class:register(...)
        depth = depth + 1
        register(self, ...)
        depth = depth - 1
    end
    function class:getPage(id)
        if not started and depth == 0 and self.Pages[NI.HW.PAGE_NAVIGATE] then
            started = true
            guard("loader", start, self)
        end
        return getPage(self, id)
    end
end)

----------------------------------------------------------------------------------------------------------------------
-- Things that several mods want at once: the first claim wins, and the second is reported

-- Buttons that do something of their own with SHIFT in Maschine 3.7.3, but not in the list that start() checks: Maschine
-- handles them in the button's normal function, or in the page that shows. A claim would hide that.
local reserved = {}
for name in ([[ARRANGE AUTO_WRITE BROWSE CHORDS DUPLICATE FILE FIX_VELOCITY FOLLOW KEYBOARD LEFT LOCK MACRO MUTE NAVIGATE
    NOTE_REPEAT PAD_MODE PATTERN PERFORM RIGHT SCENE SELECT SHIFT STEP TAP TRANSPORT_GRID TRANSPORT_LOOP TRANSPORT_NEXT
    TRANSPORT_PLAY TRANSPORT_PREV TRANSPORT_RECORD VARIATION WHEEL WHEEL_DOWN WHEEL_LEFT WHEEL_RIGHT WHEEL_UP]]):gmatch("%S+") do
    reserved["BUTTON_"..name] = true
end

function mods.shiftButton(name, fn)
    if reserved[name] or name:find("^BUTTON_SCREEN_") or name:find("^BUTTON_GROUP_") then
        note(current, "SHIFT + "..name.." is already used by Maschine")
        return false
    end
    if buttons[name] then
        note(current, "SHIFT + "..name.." is already taken by "..buttons[name].mod)
        return false
    end
    buttons[name] = { mod = current, fn = fn }
    return true
end

-- PANEL stays on while the focus moves between plug-ins. A panel page closes itself when the focus leaves its own
-- plug-ins, so the loader looks first: if the new plug-in has another panel, that one takes its place before the
-- plug-in page can show. Past a plug-in without a panel, the next panel opens from the plug-in page. When that page comes
-- back and the focus is still on the same panel, the player closed it, and PANEL is off again.
local lastPanel, panelPage      -- the panel that was open last, and its page id. panelPage is nil while PANEL is off

local function openPanel(panel)
    local stack = NHLController:getPageStack()
    local before = stack:getTopPage()
    guard(panel.mod, panel.open)
    local top = stack:getTopPage()
    lastPanel, panelPage = panel, top ~= before and top or nil
end

local function switchPanel(controller)
    local stack = NHLController:getPageStack()
    if not panelPage or stack:getTopPage() ~= panelPage then return end
    local panel = mods.focusPanel()
    if not panel or panel == lastPanel then return end
    write("PANEL goes from "..lastPanel.mod.." to "..panel.mod)
    stack:popPage()
    openPanel(panel)
    -- Now, not at Maschine's next turn: the old page may share its id with the new one, and would close it
    controller:updatePageSync(true)
end

local function followFocus(page)
    if not panelPage or NHLController:getPageStack():getTopPage() == panelPage then return end
    if page.PresetList and page.PresetList:isVisible() then return end
    local panel = mods.focusPanel()
    if panel and panel == lastPanel then
        panelPage = nil
    elseif panel then
        write("PANEL opens "..panel.mod.." from the plug-in page")
        openPanel(panel)
    else
        lastPanel = nil         -- a plug-in without a panel: the next one that has a panel opens it, even the same one
    end
end

function mods.panel(spec)
    if #panels == 0 then
        local PAGE = "Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3"
        addWrap("loader", PAGE, "setupScreenButton4", function(next, self)
            next()
            if not self.Controller:getShiftPressed() and mods.focusPanel() then
                local button = self.Screen.ScreenButton[4]
                button:style("PANEL", "HeadButton")
                button:setVisible(true)
                button:setEnabled(true)
                button:setSelected(false)
            end
        end)
        addWrap("loader", PAGE, "onScreenButtonDefault", function(next, self, index)
            local panel = index == 4 and mods.focusPanel()
            if not panel then return next(index) end
            self:hidePresets()
            openPanel(panel)
        end)
        addWrap("loader", "Scripts/Maschine/HardwareControllerBase", "onControllerTimer", function(next, self)
            switchPanel(self)               -- before the page that shows gets its turn
            next()
        end)
        addWrap("loader", PAGE, "onControllerTimer", function(next, self)
            next()
            followFocus(self)
        end, true)
    end
    panels[#panels + 1] = { mod = current, match = spec.match, open = spec.open }
end

function mods.focusPanel()
    if not MaschineHelper:isShowingPlugins() then return nil end
    for _, panel in ipairs(panels) do
        if not panel.off then
            local ok, match = guard(panel.mod, panel.match)
            if not ok then panel.off = true elseif match then return panel end
        end
    end
end

----------------------------------------------------------------------------------------------------------------------

-- A mod whose setup fails is left out completely, with everything it had asked for so far
local function drop(id)
    local function keep(list)
        for i = #list, 1, -1 do if (list[i].mod or list[i].id) == id then table.remove(list, i) end end
    end
    keep(pages) keep(panels)
    for _, list in pairs(after) do keep(list) end
    for name, claim in pairs(buttons) do if claim.mod == id then buttons[name] = nil end end
end

for _, id in ipairs(realRequire("Scripts/Mods/enabled")) do
    current = id
    local ok = guard(id, function()
        local mod = realRequire("Scripts/Mods/"..id.."/mod")
        if mod.api > API then error("needs a newer loader (API "..mod.api..")", 0) end
        mod.setup(mods)
        mods.loaded[#mods.loaded + 1] = mod
        write("mod "..id.." loaded")
    end)
    if not ok then drop(id) end
end
current = nil

return mods
