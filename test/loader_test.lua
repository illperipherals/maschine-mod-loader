-- The loader against small stand-ins, without any of Maschine's files: lua test/loader_test.lua (from the repository)
local searchers = package.searchers or package.loaders
local source = {}
table.insert(searchers, 1, function(name) return source[name] or "\n\tno "..name end)

local stack = {}
NHLController = { getPageStack = function() return {
    getTopPage = function() return stack[#stack] end,
    pushPage = function(_, id) stack[#stack + 1] = id end,
    popPage = function() stack[#stack] = nil end } end }
NI = { HW = { PAGE_NAVIGATE = 1, PAGE_CONTROL = 2, PAGE_ARPEGGIATOR = 7, PAGE_DEMO = 8, BUTTON_NOTES = 20, BUTTON_LISTED = 21, BUTTON_ARRANGE = 22, BUTTON_SCREEN_4 = 23 } }
local plugins = true
MaschineHelper = { isShowingPlugins = function() return plugins end }

local CONTROL = "Scripts/Maschine/MaschineMK3/Pages/ControlPageMK3"
source["Scripts/Maschine/PageManager"] = function()
    PageManager = {}
    function PageManager:register(id, page) self.Pages[id] = { Page = page } end
    function PageManager:getPage(id) return self.Pages[id] and self.Pages[id].Page end
end
source[CONTROL] = function()
    ControlPageMK3 = { factory = 0 }
    function ControlPageMK3:setupScreenButton4() self.factory = self.factory + 1 return "factory", nil, 3 end
    function ControlPageMK3:onScreenButtonDefault(index) self.pressed = index end
    function ControlPageMK3:fails() error("Maschine's own") end
    function ControlPageMK3:hidePresets() end
end

source["Scripts/Maschine/HardwareControllerBase"] = function()
    HardwareControllerBase = {}
    function HardwareControllerBase:onControllerTimer() if self.pageTimer then self.pageTimer() end end
    function HardwareControllerBase:updatePageSync() self.shown = stack[2] and self.PageManager:getPage(8).name or "plug-in page" end
end

local order, focus, ready = {}, nil, nil
local function page(name) return function() rawset(_G, name, function() return { name = name } end) end end
source["Scripts/Mods/one/P"], source["Scripts/Mods/two/P"] = page("PageOne"), page("PageTwo")
local function mod(id, setup, api)
    source["Scripts/Mods/"..id.."/mod"] = function() return { id = id, api = api or 1, setup = setup } end
end
local one, two
mod("a-one", function(mods)
    one = mods.page{ module = "Scripts/Mods/one/P", class = "PageOne", ready = function(p) ready = p.id end }
    mods.panel{ match = function() return focus == "one" end, open = one.open }
    mods.shiftButton("BUTTON_NOTES", function(pressed) if pressed then one.open() end end)
    mods.wrap(CONTROL, "setupScreenButton4", function(next, self) order[#order + 1] = "one" return next() end)
    mods.wrap(CONTROL, "onControllerTimer", function(next, self) next() self.ticks = (self.ticks or 0) + 1 end, true)
end)
mod("a-two", function(mods)
    two = mods.page{ module = "Scripts/Mods/two/P", class = "PageTwo" }
    mods.panel{ match = function() return focus == "two" end, open = two.open }
    mods.shiftButton("BUTTON_NOTES", function() error("must not run") end)
    mods.wrap(CONTROL, "setupScreenButton4", function(next, self) order[#order + 1] = "two" return next() end)
    mods.wrap(CONTROL, "fails", function(next, self) return next() end)
end)
local broken = 0
mod("a-broken", function(mods)
    mods.wrap(CONTROL, "setupScreenButton4", function(next, self) next() broken = broken + 1 error("after next") end)
    mods.wrap(CONTROL, "noSuchMethod", function() end)
    mods.shiftButton("BUTTON_LISTED", function() error("bug") end)
    for _, name in ipairs{ "BUTTON_ARRANGE", "BUTTON_SCREEN_4" } do
        assert(mods.shiftButton(name, function() end) == false)
    end
end)
mod("a-halfway", function(mods)
    mods.wrap(CONTROL, "setupScreenButton4", function() order[#order + 1] = "halfway" end)
    error("bug in setup")
end)
mod("a-newer", function() order[#order + 1] = "newer" end, 99)
source["Scripts/Mods/enabled"] = function() return { "a-one", "a-two", "a-broken", "a-halfway", "a-newer", "a-missing" } end

local quiet = print
print = function() end
dofile("loader/Scripts/Mods/loader.lua")
print = quiet
local mods = MaschineMods

local function logged(id, text)
    for _, entry in ipairs(mods.log) do if entry.mod == id and entry.text:find(text, 1, true) then return true end end
end
local function silent(fn, ...) print = function() end local r = { pcall(fn, ...) } print = quiet return unpack and unpack(r) or table.unpack(r) end

assert(#mods.loaded == 3)
assert(logged("a-halfway", "bug in setup") and logged("a-newer", "newer loader") and logged("a-missing", "a-missing"))
assert(logged("a-two", "already taken by a-one"))

silent(require, "Scripts/Maschine/PageManager")
silent(require, CONTROL)
silent(require, "Scripts/Maschine/HardwareControllerBase")
assert(logged("a-broken", "no method noSuchMethod"))
local manager = setmetatable({ Pages = {} }, { __index = PageManager })
manager.Controller = { PageManager = manager, SwitchHandlerShift = { [21] = print }, getShiftPressed = function() return false end }
manager:register(1, "navigate") manager:register(2, "control") manager:register(7, "taken")
silent(manager.getPage, manager, 2)
assert(ready == 8 and one.id == 8 and two.id == 8, "the first free page id, shared")
for _, name in ipairs{ "LISTED", "ARRANGE", "SCREEN_4" } do
    assert(logged("a-broken", "BUTTON_"..name.." is already used by Maschine"))
end
assert(manager.Controller.SwitchHandlerShift[22] == nil and manager.Controller.SwitchHandlerShift[23] == nil)

-- hooks: both mods ran, a failing one runs once, results pass through with their nils
local button = {} for _, m in ipairs{ "setVisible", "setEnabled", "setSelected" } do button[m] = function() end end
function button:style(text) self.text = text end
local control = setmetatable({ Controller = manager.Controller, Screen = { ScreenButton = { [4] = button } } }, { __index = ControlPageMK3 })
order = {}
silent(control.setupScreenButton4, control)
local r = { n = select("#", control:setupScreenButton4()), control:setupScreenButton4() }
assert(control.factory == 3 and broken == 1 and table.concat(order, ",") == "two,one,two,one,two,one")
control:onControllerTimer() control:onControllerTimer()
assert(control.ticks == 2, "a method that Maschine doesn't have")
local ok, err = pcall(control.fails, control)
assert(not ok and tostring(err):find("Maschine's own", 1, true) and not logged("a-two", "switched off"))

-- pages: two mods, one id
stack = { 2 }
focus = "one" control:setupScreenButton4() assert(button.text == "PANEL")
control:onScreenButtonDefault(4) assert(stack[2] == 8 and manager:getPage(8).name == "PageOne")
two.open() assert(#stack == 2 and manager:getPage(8).name == "PageTwo")
one.close() assert(#stack == 2, "only the page that shows can close")
two.close() assert(#stack == 1)

-- PANEL follows the focus from one mod's plug-in to another's, and past one without a panel, until the player closes it
local function tick() control:onControllerTimer() end
local function top() return stack[2] and manager:getPage(8).name end
focus = "one" control:onScreenButtonDefault(4) tick() assert(top() == "PageOne")
focus = "two" one.close() tick() assert(top() == "PageTwo")
focus = nil two.close() tick() tick() assert(not top())
focus = "two" tick() assert(top() == "PageTwo")
-- from panel to panel without the plug-in page, although the old page closes its id when the focus isn't on it
local base = setmetatable(manager.Controller, { __index = HardwareControllerBase })
base.shown = "PageTwo"
base.pageTimer = function() if base.shown == "PageTwo" and focus ~= "two" then stack[#stack] = nil end end
focus = "one" base:onControllerTimer()
assert(top() == "PageOne" and base.shown == "PageOne" and #stack == 2)
base.pageTimer = nil base:onControllerTimer() assert(top() == "PageOne")
focus = "two" base:onControllerTimer() assert(top() == "PageTwo")
two.close() tick() assert(not top()) focus = "one" tick() assert(not top(), "closed by the player")
control.PresetList = { isVisible = function() return true end }
control:onScreenButtonDefault(4) focus = "two" one.close() tick() assert(not top(), "not over the list of presets")
control.PresetList = nil tick() assert(top() == "PageTwo") two.close() tick()

focus = nil control:onScreenButtonDefault(4) assert(#stack == 1 and control.pressed == 4)
focus = "one" plugins = false control:onScreenButtonDefault(4) assert(#stack == 1)
manager.Controller.SwitchHandlerShift[20](true) assert(manager:getPage(8).name == "PageOne" and #stack == 2)
print("loader ok")
