-- AFR / DR rate page like the PL18 (8.3 / 8.4): response graph, SYMM/ASYM,
-- RateA / RateB, EXP(A/B), Offset, big - / +. One "rate" = one switch
-- position of an EdgeTX input: SYMM = one line (both sides), ASYM = two lines
-- (side up / side down, EdgeTX 2.11+).
-- constructor(inp, sw, title)  - edits the lines of input `inp` that use switch `sw`
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local floor, max, min, abs = math.floor, math.max, math.min, math.abs
  local GX, GY, GW, GH = 26, 58, 210, 184
  local RED = lcd.RGB(230, 30, 30)
  local ORANGE = lcd.RGB(230, 140, 20)
  return function(inp, sw, title)
    local P = {}
    local function lines()
      local r = {}
      for l = 0, M.inCount(inp) - 1 do
        local e = model.getInput(inp, l)
        if (e.switch or 0) == sw then r[#r + 1] = { l = l, e = e } end
      end
      return r
    end
    local function sideLine(side)
      for _, x in ipairs(lines()) do if (x.e.side or 3) == side then return x end end
      return nil
    end
    local function asym() return sideLine(2) ~= nil end
    local function ensure()
      if #lines() == 0 then
        local base = model.getInput(inp, M.inCount(inp) - 1) or {}
        model.insertInput(inp, 0, { name = "", inputName = base.inputName or "", source = base.source or 0, weight = 100,
          offset = 0, switch = sw, curveType = 1, curveValue = 0, side = 3, trimSource = base.trimSource or 0, flightModes = 0 })
      end
    end
    local function setAsym(on)
      ensure()
      local ls = lines()
      if on and not asym() then
        local x = ls[1]
        M.inUpdate(inp, x.l, { side = 2 })
        local e = model.getInput(inp, x.l); e.side = 1
        model.insertInput(inp, x.l + 1, e)
      elseif (not on) and asym() then
        local up = sideLine(2)
        local dn = sideLine(1)
        if dn then model.deleteInput(inp, dn.l) end
        up = sideLine(2)
        M.inUpdate(inp, up.l, { side = 3 })
      end
    end
    local function expoOf(e) return (e.curveType == 1) and e.curveValue or 0 end
    local function f(x, e)          -- EdgeTX expo: k*x^3 + (1-k)*x, then weight / offset
      local k = expoOf(e) / 100
      local y = k * x * x * x + (1 - k) * x
      return max(-1.25, min(1.25, y * e.weight / 100 + (e.offset or 0) / 100))
    end
    local FIELDS = { "rateA", "rateB", "expA", "expB", "offset" }
    local function lineFor(field)
      if asym() then
        if field == "rateB" or field == "expB" then return sideLine(1) end
        return sideLine(2)
      end
      return lines()[1]
    end
    local function get(field)
      local x = lineFor(field)
      if not x then return 0 end
      if field == "rateA" or field == "rateB" then return x.e.weight end
      if field == "expA" or field == "expB" then return expoOf(x.e) end
      return x.e.offset or 0
    end
    local function bump(st, d)
      ensure()
      local fld = st.f
      local x = lineFor(fld)
      if not x then return end
      if fld == "rateA" or fld == "rateB" then M.inUpdate(inp, x.l, { weight = max(0, min(100, x.e.weight + d)) })
      elseif fld == "expA" or fld == "expB" then M.inUpdate(inp, x.l, { curveType = 1, curveValue = max(-100, min(100, expoOf(x.e) + d)) })
      else
        for _, y in ipairs(lines()) do M.inUpdate(inp, y.l, { offset = max(-100, min(100, (y.e.offset or 0) + d)) }) end
      end
    end
    local function px(x) return GX + GW * (x + 1) / 2 end
    local function py(y) return GY + GH * (1 - y) / 2 end
    function P.draw(st, s)
      st.f = st.f or "rateA"
      U.header(s, title or ("AFR-" .. U.inName(inp + 1)))
      U.condLine(s, 24)
      L.rect(GX, GY, GW, GH, C.BLACK); L.frame(GX, GY, GW, GH, C.DGREY)
      for k = 1, 9 do
        L.line(GX + GW * k / 10, GY, GX + GW * k / 10, GY + GH, C.PANEL)
        L.line(GX, GY + GH * k / 10, GX + GW, GY + GH * k / 10, C.PANEL)
      end
      for k = 0, 10 do L.dtext(X(GX - 3), Y(GY + GH * k / 10), tostring(abs(100 - k * 20)), TINSIZE + C.GREY + RIGHT + VCENTER) end
      L.line(px(0), GY, px(0), GY + GH, RED); L.line(GX, py(0), GX + GW, py(0), ORANGE)
      local ls = lines()
      local up, dn = (asym() and sideLine(2) or ls[1]), (asym() and sideLine(1) or ls[1])
      if up then
        local lx, ly
        for k = 0, 40 do
          local x = -1 + k / 20
          local e = (x >= 0) and up.e or dn.e
          local y = f(x, e)
          if lx then L.thick(lx, ly, px(x), py(y), 2, RED) end
          lx, ly = px(x), py(y)
        end
        local v = getValue(up.e.source) or 0
        local x = max(-1, min(1, v / 1024))
        local y = f(x, (x >= 0) and up.e or dn.e)
        L.circle(px(x), py(y), 3, C.GREEN)
        L.text(GX + 10, 41, "Pos: " .. floor(x * 100), SMLSIZE + C.GREY)
        L.text(GX + 120, 41, "Rate: " .. floor(y * 100), SMLSIZE + C.GREY)
      end
      -- right panel
      local rx = 248
      local A_ = asym()
      -- curve type label (EdgeTX inputs use the exponential curve "EXP1")
      L.frame(rx, 46, 94, 30, C.MINT)
      L.ctext(rx, 46, 94, 30, "Curve: EXP", SMLSIZE + C.MINT)
      U.button(rx + 100, 46, 94, 30, A_ and "ASYM" or "SYMM", "on")
      local function cell(x, y, w, label, val, key)
        local sel = st.f == key
        L.rect(x, y, w, 40, sel and C.MINT or lcd.RGB(36, 50, 55))
        L.ctext(x, y + 1, w, 20, label, SMLSIZE + (sel and C.BLACK or C.WHITE))
        L.ctext(x, y + 19, w, 20, val .. "%", sel and C.BLACK or C.WHITE)
      end
      if A_ then
        cell(rx, 82, 94, "RateA", get("rateA"), "rateA"); cell(rx + 100, 82, 94, "RateB", get("rateB"), "rateB")
        cell(rx, 126, 94, "EXPA", get("expA"), "expA"); cell(rx + 100, 126, 94, "EXPB", get("expB"), "expB")
      else
        cell(rx, 82, 194, "Rate", get("rateA"), "rateA")
        cell(rx, 126, 194, "EXP", get("expA"), "expA")
      end
      cell(rx, 170, 94, "Offset", get("offset"), "offset")
      U.pill(rx, 216, 94, 30, "-"); U.pill(rx + 100, 216, 94, 30, "+")
    end
    function P.touch(st, ts)
      local rx = 248
      if L.hit(ts, rx + 100, 42, 94, 36) then
        local on = not asym()
        return U.confirm(on and "Separate rates for\nboth stick sides?" or "Use one rate for\nboth stick sides?", function()
          setAsym(on); if not on and (st.f == "rateB" or st.f == "expB") then st.f = "rateA" end; return true end)
      end
      if asym() then
        if L.hit(ts, rx, 82, 94, 40) then st.f = "rateA"; return true end
        if L.hit(ts, rx + 100, 82, 94, 40) then st.f = "rateB"; return true end
        if L.hit(ts, rx, 126, 94, 40) then st.f = "expA"; return true end
        if L.hit(ts, rx + 100, 126, 94, 40) then st.f = "expB"; return true end
      else
        if L.hit(ts, rx, 82, 194, 40) then st.f = "rateA"; return true end
        if L.hit(ts, rx, 126, 194, 40) then st.f = "expA"; return true end
      end
      if L.hit(ts, rx, 170, 94, 40) then st.f = "offset"; return true end
      if L.hit(ts, rx - 4, 212, 100, 38) then bump(st, -1); return true end
      if L.hit(ts, rx + 98, 212, 100, 38) then bump(st, 1); return true end
    end
    function P.press(st, ts)
      if L.hit(ts, 244, 212, 100, 38) then U.holdStart(st, -1) elseif L.hit(ts, 346, 212, 100, 38) then U.holdStart(st, 1) end
    end
    function P.release(st) U.holdStop(st) end
    function P.tick(st) U.holdTick(st, function(d) bump(st, d) end) end
    function P.key(st, ev)
      if ev == EVT_VIRTUAL_NEXT then bump(st, 1) elseif ev == EVT_VIRTUAL_PREV then bump(st, -1)
      elseif ev == EVT_VIRTUAL_ENTER then
        local order = asym() and { "rateA", "rateB", "expA", "expB", "offset" } or { "rateA", "expA", "offset" }
        local k = 1
        for i, n in ipairs(order) do if n == st.f then k = i end end
        st.f = order[k % #order + 1]
      else return nil end
      return true
    end
    return P
  end
end
