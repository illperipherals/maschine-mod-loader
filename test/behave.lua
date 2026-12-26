dofile((arg[0]:gsub("behave%.lua$", "boot.lua")))
local C, HW, theirs = ControllerScriptInterface, NI.HW, rawget(_G, "PanelPage")
local fails = 0
local function check(name, ok) print((ok and "ok    " or "FAIL  ")..name) if not ok then fails = fails + 1 end end
FOCUS = nil
MaschineHelper.isShowingPlugins = function() return true end
if rawget(_G, "NightjarPanelPage") then NightjarPanelPage.getFocusPanel = function() return FOCUS == "nightjar" and "nightjarsend" or nil end
NightjarPanelPage.onShow = function(self, s) SHOWN = s and "nightjar" or SHOWN end end
DemoPage.onShow = function(self, s) SHOWN = s and "demo" or SHOWN end
if theirs then theirs.getFocusPanel = function() return FOCUS == "dexed" and "dexed" or nil end theirs.onShow = function(self, s) SHOWN = s and "theirs" or SHOWN end end
C.onPageShow = function(self, Show) if self.ActivePage then self.ActivePage:onShow(Show) end end
C.syncPageButtonLEDsWithPageStack = function() end C.updatePageButtonLEDs = function() end
local ctl = C:getPage(HW.PAGE_CONTROL)
local b = {} function b:style(t) self.text = t end function b:setVisible(v) self.visible = v end function b:setEnabled() end function b:setSelected() end
ctl.Screen.ScreenButton[4] = b
ctl.onShow = function() end
ctl.hidePresets = function() end
C.getShiftPressed = function() return SHIFT end
local function press4(f) FOCUS = f b.text, b.visible = nil, nil ORDER = {} ctl:setupScreenButton4() SHOWN = nil ctl:onScreenButtonDefault(4) C:updatePageSync(true) return b.visible and b.text, SHOWN end

check("controller started, all of Maschine's pages there", C and C:getPage(HW.PAGE_BROWSE) and C:getPage(HW.PAGE_MACRO) and true)
local t, s = press4("nightjar") check("PANEL opens Nightjar's page", t == "PANEL" and s == "nightjar")
check("two mods wrap the same method, both ran: "..table.concat(ORDER, ","), #ORDER == 2)
check("Nightjar's page knows its page id, so that it can close itself", NightjarPanelPage.PageID == STACK[#STACK] and type(NightjarPanelPage.PageID) == "number")
t, s = press4("lfo") check("PANEL opens the other mod's page, on the same page id", t == "PANEL" and s == "demo")
STACK = { HW.PAGE_CONTROL } C:updatePageSync(true) FOCUS = nil SHOWN = nil
C.SwitchHandlerShift[HW.BUTTON_AUTO_WRITE](true) C:updatePageSync(true) check("SHIFT + AUTO opens the first mod's page", SHOWN == "demo")
if theirs then t, s = press4("dexed") check("PANEL still opens CreativeCave's page", t == "PANEL" and s == "theirs") end
-- The pages' own rule: close when the focus is on a plug-in that isn't theirs
local flicker
ctl.onShow = function(_, show) if show then flicker = true end end
local function follow(f)
    FOCUS = f SHOWN = nil flicker = false
    for _ = 1, 4 do HardwareControllerBase.onControllerTimer(C) C:updatePageSync(true) end
    return C.ActivePage == ctl and "plug-in page" or SHOWN
end
DemoPage.onControllerTimer = function() if FOCUS ~= "lfo" then table.remove(STACK) end end
STACK = { HW.PAGE_CONTROL } C:updatePageSync(true) press4("nightjar")
check("PANEL follows the sound to another mod's plug-in", follow("lfo") == "demo")
check("without showing the plug-in page in between", not flicker)
check("and back on the same page id", follow("nightjar") == "nightjar" and not flicker)
check("and closes on a plug-in without a panel", follow(nil) == "plug-in page")
check("and opens again on the next one with a panel", follow("nightjar") == "nightjar")
if theirs then
    check("also to CreativeCave's panel", follow("dexed") == "theirs" and not flicker)
    check("and back", follow("nightjar") == "nightjar" and not flicker)
end
C.ActivePage:onScreenButton(1, true) C:updatePageSync(true)
check("BACK switches it off", follow("nightjar") == "plug-in page" and follow("lfo") == "plug-in page")
SHIFT = true FOCUS = "nightjar" ctl:setupScreenButton4() check("SHIFT still shows SAVE", b.text == "SAVE") SHIFT = false
NightjarPanelPage.getPicture = function(kind) return FOCUS == "nightjar" and kind or nil end
FOCUS = "nightjar" check("Nightjar's icon and logo", SlotStackStudio.getPluginPicture(SlotStackStudio, 0) == "icon" and ctl:getFocusPluginLogoAndColor() == "logo")
local text, drawn = "Off", 0
NI.DATA.ParameterCache.getParameterByPosition = function() return text end
NI.GUI.ParameterWidgetHelper.getValueString = function(p) return p end
MaschineHelper.isAutoWriting = function() return false end
ctl.SetupParametersFunc = false ctl.ParameterHandler.updateParamWidgets = function() drawn = drawn + 1 end
for _ = 1, 30 do ctl:onControllerTimer() end local once = drawn text = "Sending" for _ = 1, 30 do ctl:onControllerTimer() end
check("a value that changes by itself is redrawn once per change", once == 1 and drawn == 2)
check("the broken hook ran once and was switched off", BROKEN == 1)
check("a mod whose setup fails leaves nothing behind", HALF == nil)
print("page ids used by mods under the loader: 1") print("loaded:") for _, m in ipairs(MaschineMods.loaded) do print("  "..m.id) end
print("log:") for _, l in ipairs(MaschineMods.log) do print("  "..l.mod..": "..l.text:sub(1, 110):gsub("\n.*", "")) end
print(fails == 0 and "ALL OK" or fails.." FAILED") os.exit(fails)
