-- Boots Maschine's real controller script against stand-ins: lua5.4 boot.lua <builtin> <custom dir>...  (later dirs win)
local roots = {} for i = 1, #arg do roots[i] = arg[i] end
local mt = {} local counter = 1000
local function mock(name) return setmetatable({}, setmetatable({ name = name }, { __index = mt })) end
NAME = setmetatable({}, { __mode = "k" })
-- what a stand-in returns, by the name it was called under
function RESULT(k)
  k = tostring(k)
  if k:match("^is%u") or k:match("^has%u") or k:match("^can%u") then return false end
  if k:match("^size$") or k:match("Num%u") or k:match("Count$") or k:match("Index$") or k:match("Size$") or k:match("Width$") or k:match("Height$") or k:match("^calc") then return 0 end
  if k:match("Name$") or k:match("String$") or k:match("Text$") then return "" end
  return MOCK("r")
end
local function fix(m) -- each mock gets its own metatable with the shared behaviour
  local o = {} NAME[o] = m return setmetatable(o, { __index = function(t, k) local v = MOCK(k) rawset(t, k, v) return v end,
    __call = function() return RESULT(NAME[o]) end, __lt = function() return false end, __le = function() return false end,
    __add = function() return 0 end, __sub = function() return 0 end, __mul = function() return 0 end, __div = function() return 0 end, __mod = function() return 0 end, __unm = function() return 0 end,
    __concat = function() return "" end, __len = function() return 0 end, __tostring = function() return "mock" end })
end
function MOCK(k) return fix(k) end
local function enum() return setmetatable({}, { __index = function(t, k) if k:match("^%l") then local v = MOCK(k) rawset(t, k, v) return v end counter = counter + 1 rawset(t, k, counter) return counter end }) end
NI = MOCK() rawset(NI, "HW", enum())
rawset(NI.HW, "FEATURE", MOCK("FEATURE"))
App = MOCK()
STACK = {}
local stack = MOCK()
rawset(stack, "pushPage", function(_, id) for i = #STACK, 1, -1 do if STACK[i] == id then table.remove(STACK, i) end end STACK[#STACK+1] = id end)
rawset(stack, "popPage", function() table.remove(STACK) end)
rawset(stack, "getTopPage", function() return STACK[#STACK] end)
rawset(stack, "getNumPages", function() return #STACK end)
rawset(stack, "getPageAt", function(_, i) return STACK[i+1] end)
rawset(stack, "isPageStackChanged", function() return true end)
NHLController = MOCK()
rawset(NHLController, "getControllerAcronym", function() return "MH1071" end)
rawset(NHLController, "getPageStack", function() return stack end)
TickFloatMap = MOCK("TickFloatMap")
ORDER, SHIFT = {}, false
table.insert(package.searchers, 1, function(n)
  for i = #roots, 1, -1 do local p = roots[i].."/"..n..".lua" local f = io.open(p)
    if f then f:close() local c, e = loadfile(p) if not c then error(e) end return c end end
  return "\n\tno "..n
end)
local realprint = print
LOG = {} function print(...) LOG[#LOG+1] = table.concat({ ... }, " ") end
-- As on the device: reading a global that nobody defined is an error, and Lua 5.1's unpack is not there
rawset(_G, "package", nil)
-- (Maschine's own scripts are let through: the stand-ins lead them into places that the device never reaches)
setmetatable(_G, { __index = function(_, k)
  if debug.getinfo(2, "S").source:sub(2, #roots[1] + 1) == roots[1] then return nil end
  if ({ SHOWN = 1, BROKEN = 1, HALF = 1, FOCUS = 1, MaschineMods = 1 })[k] then return nil end -- the tests' own
  error("Trying to use undefined global variable "..tostring(k), 2)
end })
require "Scripts/Main"
loadControllerScripts("Maschine")
print = realprint
