---------------------------------------------------------------------------
-- PL18 Ultra UI  -  Right main interface 1 (page 3 of 4)
-- Four "record objects" with an arc scale, needle, live value and
-- min / max statistics. Any source can be chosen; empty = PL18 defaults
-- (CH3, TX voltage, RX voltage, knob S1). Long press resets statistics.
---------------------------------------------------------------------------
local function lib()
  if not PL18LIB then PL18LIB = loadScript("/SCRIPTS/PL18/lib.lua")() end
  return PL18LIB
end

local options = {
  { "Source1", SOURCE, 0 },
  { "Source2", SOURCE, 0 },
  { "Source3", SOURCE, 0 },
  { "Source4", SOURCE, 0 },
}

-- defaults when an option is left empty: { field names, label, kind }
-- kind "pct" = -1024..1024 shown as %, "raw" = engineering value
local DEFAULTS = {
  { { "ch3" }, "CH3  (THRO)", "pct" },
  { { "tx-voltage" }, "TX voltage[0]/V", "txv" },
  { { "RxBt", "A1", "VFAS" }, "RX voltage[1]/V", "raw" },
  { { "s1" }, "Knob  S1", "pct" },
}

local function create(zone, opts)
  local w = { zone = zone, opts = opts, stats = {}, press = {} }
  return w
end

local function update(w, opts)
  w.opts = opts
  w.stats = {}
end

local function resolve(L, w, i)
  local src = w.opts["Source" .. i]
  local d = DEFAULTS[i]
  if src and src ~= 0 then
    local name = L.sourceName(src)
    return src, name, L.isPercentSource(name) and "pct" or "raw"
  end
  return L.field(d[1]), d[2], d[3]
end

local function drawCell(L, w, i, x0, y0)
  local C = L.C
  local X, Y = L.X, L.Y
  local id, label, kind = resolve(L, w, i)
  local v = id and getValue(id) or nil
  if type(v) ~= "number" then v = nil end
  local st = w.stats[i]
  if not st then st = {}; w.stats[i] = st end

  local shown, needle -- display string, needle position -1..1
  if v ~= nil then
    if kind == "pct" then
      local p = L.pct(v)
      shown = p .. "%"
      needle = v / 1024
      st.min = st.min and math.min(st.min, p) or p
      st.max = st.max and math.max(st.max, p) or p
    else
      shown = L.num(v)
      if kind == "txv" then
        local gs = getGeneralSettings() or {}
        local lo, hi = gs.battMin or 6.6, gs.battMax or 8.4
        needle = ((v - lo) / math.max(0.1, hi - lo)) * 2 - 1
      end
      st.min = st.min and math.min(st.min, v) or v
      st.max = st.max and math.max(st.max, v) or v
      if needle == nil then
        local lo, hi = st.min, st.max
        needle = (hi > lo) and (((v - lo) / (hi - lo)) * 2 - 1) or 0
      end
    end
  end

  -- arc scale + needle
  L.img("gauge", x0 + 15, y0)
  if needle then
    needle = math.max(-1, math.min(1, needle))
    local a = math.rad(needle * 34)
    local cx, cy, r = x0 + 15 + 98, y0 + 156, 150
    local x1, y1 = cx + (r - 15) * math.sin(a), cy - (r - 15) * math.cos(a)
    local x2, y2 = cx + (r + 1) * math.sin(a), cy - (r + 1) * math.cos(a)
    L.thick(x1, y1, x2, y2, math.max(3, L.S(3)), C.RED)
  end
  -- value box
  local bx, by, bw, bh = x0 + 4, y0 + 26, 218, 52
  L.rframe(bx, by, bw, bh, 5, C.WHITE)
  lcd.drawText(X(bx + bw - 6), Y(by + 3), "- -", TINSIZE + C.GREY + RIGHT)
  L.ctext(bx, by, bw, bh - 12, shown or "- -", DBLSIZE + C.WHITE)
  local function mm(t) if t == nil then return "- -" end return (kind == "pct") and (t .. "%") or L.num(t) end
  L.dtext(X(bx + 6), Y(by + bh - 9), "Min: " .. mm(st.min), TINSIZE + C.GREY + VCENTER)
  L.dtext(X(bx + bw - 6), Y(by + bh - 9), "Max: " .. mm(st.max), TINSIZE + C.GREY + RIGHT + VCENTER)
  -- label
  L.dtext(X(x0 + 113), Y(y0 + 81), label, C.WHITE + CENTER)
end

local function refresh(w, event, ts)
  local L = lib()
  local s = L.poll()
  lcd.drawFilledRectangle(0, 0, LCD_W, LCD_H, L.C.BG)
  if w.zone.w < LCD_W - 8 then
    L.dtext(4, 4, "PL18Gauge: use a full screen layout", SMLSIZE + L.C.GREY)
    return
  end
  L.statusBar(s, false)
  drawCell(L, w, 1, 13, 26)
  drawCell(L, w, 2, 245, 26)
  drawCell(L, w, 3, 13, 140)
  drawCell(L, w, 4, 245, 140)
  L.dots(240, 262, 4, 3)
  if event ~= nil then
    if event == EVT_VIRTUAL_EXIT then lcd.exitFullScreen() end
    local kind = L.press(w.press, event, ts)
    if kind == "long" or event == EVT_VIRTUAL_ENTER then
      w.stats = {}
      L.toast("Statistics reset")
    end
    L.drawToast()
  end
end

return { name = "PL18Gauge", options = options, create = create, update = update, refresh = refresh }
