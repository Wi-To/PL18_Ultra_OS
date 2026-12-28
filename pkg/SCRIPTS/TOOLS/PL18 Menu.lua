-- TNS|PL18 Menu|TNE
---------------------------------------------------------------------------
-- PL18 Ultra UI  -  PL18-style menu as an EdgeTX Tool
-- (SYS > Tools > PL18 Menu). Same screens as the Menu tile on the main page.
---------------------------------------------------------------------------
local R

local function init()
  if not PL18LIB then PL18LIB = loadScript("/SCRIPTS/PL18/lib.lua")() end
  if not PL18APPS then PL18APPS = loadScript("/SCRIPTS/PL18/apps.lua")()(PL18LIB) end
  R = PL18APPS.start("menu", "model")
end

local function run(event, touchState)
  if not R then init() end
  if R.run(event or 0, touchState) == "exit" then return 1 end
  return 0
end

return { init = init, run = run }
