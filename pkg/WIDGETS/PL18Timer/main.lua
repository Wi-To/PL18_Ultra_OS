---------------------------------------------------------------------------
-- PL18 Ultra UI  -  Right main interface 2 (page 4 of 4)
-- Two large seven-segment timers. Full screen: tap a display to start /
-- pause, hold it for one second to reset (PL18 behaviour).
---------------------------------------------------------------------------
local function lib()
  if not PL18LIB then PL18LIB = loadScript("/SCRIPTS/PL18/lib.lua")() end
  return PL18LIB
end

local function create(zone, opts) return { zone = zone, opts = opts, press = {} } end
local function update(w, opts) w.opts = opts end

local function sevenSeg(...) return PL18LIB.sevenSeg(...) end

local function refresh(w, event, ts)
  local L = lib()
  local C = L.C
  local X, Y = L.X, L.Y
  local s = L.poll()
  lcd.drawFilledRectangle(0, 0, LCD_W, LCD_H, C.BG)
  if w.zone.w < LCD_W - 8 then
    L.dtext(4, 4, "PL18Timer: use a full screen layout", SMLSIZE + C.GREY)
    return
  end
  L.statusBar(s, false)
  for i = 0, 1 do
    local y = 32 + i * 110
    local tm = L.timer(i)
    L.text(14, y + 6, "Timer display" .. (i + 1), C.WHITE)
    L.rrect(14, y + 32, 100, 30, 4, C.PANEL)
    local nm = (tm and tm.name ~= "") and tm.name or ("Timer " .. (i + 1))
    L.ctext(14, y + 32, 100, 30, nm, C.WHITE)
    local bx, by, bw, bh = 140, y, 326, 94
    L.rframe(bx, by, bw, bh, 5, tm and tm.run and C.MINT or C.BOXLN)
    sevenSeg(L.timeStr(tm), X(bx), Y(by), X(bx + bw) - X(bx), Y(by + bh) - Y(by), C.WHITE)
  end
  L.dots(240, 262, 4, 4)

  if event ~= nil then
    if event == EVT_VIRTUAL_EXIT then lcd.exitFullScreen() end
    local kind, pt = L.press(w.press, event, ts)
    if kind then
      for i = 0, 1 do
        local y = 32 + i * 110
        if L.hit(pt, 140, y, 326, 94) or L.hit(pt, 14, y + 32, 100, 30) then
          if kind == "tap" then
            L.toast(L.timerToggle(i))
          else
            L.timerReset(i)
            playHaptic(20, 0)
            L.toast("Timer " .. (i + 1) .. " reset")
          end
        end
      end
    end
    L.drawToast()
  end
end

return { name = "PL18Timer", options = {}, create = create, update = update, refresh = refresh }
