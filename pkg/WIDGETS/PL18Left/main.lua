---------------------------------------------------------------------------
-- PL18 Ultra UI  -  Left main interface (page 1 of 4)
-- Live view of switches, knobs, sticks, trims and sliders on a radio
-- silhouette, like the PL18 "Left MN I/F". Full screen layout required.
---------------------------------------------------------------------------
local function lib()
  if not PL18LIB then PL18LIB = loadScript("/SCRIPTS/PL18/lib.lua")() end
  return PL18LIB
end

local function create(zone, opts) return { zone = zone, opts = opts } end
local function update(w, opts) w.opts = opts end

local function refresh(w, event, ts)
  local L = lib()
  local s = L.poll()
  lcd.drawFilledRectangle(0, 0, LCD_W, LCD_H, L.C.BG)
  if w.zone.w < LCD_W - 8 then
    L.dtext(4, 4, "PL18Left: use a full screen layout", SMLSIZE + L.C.GREY)
    return
  end
  L.statusBar(s, false)
  L.drawControls()
  L.dots(240, 262, 4, 1)
  if event == EVT_VIRTUAL_EXIT then lcd.exitFullScreen() end
end

return { name = "PL18Left", options = {}, create = create, update = update, refresh = refresh }
