require "Scripts/Shared/Pages/PageMaschine"
local class = require 'Scripts/Shared/Helpers/classy'
DemoPage = class('DemoPage', PageMaschine)
function DemoPage:__init(Controller) PageMaschine.__init(self, "DemoPage", Controller) end
