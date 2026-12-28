-- Curve page exactly like the PL18 "Throttle curve / Mix curve" screen:
-- graph with Pos/Rate read-out, Point / Polyline, Add / Delete, << n >>,
-- Pos / Rate selection and big - / + (hold to repeat).
-- Returns constructor: edit(curveIndex, title, liveSourceName)
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local floor, max, min, abs = math.floor, math.max, math.min, math.abs
  local GX, GY, GW, GH = 26, 58, 238, 184
  local RED = lcd.RGB(230, 30, 30)
  local ORANGE = lcd.RGB(230, 140, 20)

  return function(idx, title, live)
    local P = { title = title }
    local function cur() return model.getCurve(idx) or { points = 5, y = { -100, -50, 0, 50, 100 }, type = 0, smooth = false } end
    local function xs(c)
      if c.type == 1 and c.x and #c.x == c.points then return c.x end
      local r = {}
      for k = 1, c.points do r[k] = floor(-100 + 200 * (k - 1) / (c.points - 1) + 0.5) end
      return r
    end
    local function write(x, y, smooth, name)
      local t = { type = 1, smooth = smooth, y = y, x = x, name = name or "" }
      local r = model.setCurve(idx, t)
      if r ~= 0 then L.toast("Curve error " .. tostring(r)) end
    end
    local function copy(t) local r = {}; for k = 1, #t do r[k] = t[k] end; return r end
    local function px(x) return GX + GW * (x + 100) / 200 end
    local function py(y) return GY + GH * (100 - y) / 200 end
    local function evalCurve(c, xin)
      local x, y = xs(c), c.y
      if xin <= x[1] then return y[1] end
      for k = 1, c.points - 1 do
        if xin <= x[k + 1] then
          local f = (xin - x[k]) / max(1, x[k + 1] - x[k])
          return y[k] + (y[k + 1] - y[k]) * f
        end
      end
      return y[c.points]
    end

    local function bump(st, d)
      local c = cur()
      local x, y = copy(xs(c)), copy(c.y)
      local k = st.pt
      if st.field == "pos" then
        if k == 1 or k == c.points then L.toast("End points are fixed"); return end
        x[k] = max(x[k - 1] + 1, min(x[k + 1] - 1, x[k] + d))
      else
        y[k] = max(-100, min(100, y[k] + d))
      end
      write(x, y, c.smooth, c.name)
    end

    function P.draw(st, s)
      U.header(s, title)
      local c = cur()
      st.pt = st.pt or math.ceil(c.points / 2)
      if st.pt > c.points then st.pt = c.points end
      st.field = st.field or "rate"
      local x, y = xs(c), c.y
      U.condLine(s, 24)
      -- graph frame + grid + labels
      L.rect(GX, GY, GW, GH, C.BLACK)
      L.frame(GX, GY, GW, GH, C.DGREY)
      for k = 1, 9 do
        L.line(GX + GW * k / 10, GY, GX + GW * k / 10, GY + GH, C.PANEL)
        L.line(GX, GY + GH * k / 10, GX + GW, GY + GH * k / 10, C.PANEL)
      end
      for k = 0, 10 do
        local v = 100 - k * 20
        L.dtext(X(GX - 3), Y(GY + GH * k / 10), tostring(v), TINSIZE + C.GREY + RIGHT + VCENTER)
      end
      L.line(px(0), GY, px(0), GY + GH, RED)
      L.line(GX, py(0), GX + GW, py(0), ORANGE)
      -- curve: polyline or smoothed (sampled) when "Point" mode
      if c.smooth then
        local lx, ly = px(-100), py(evalCurve(c, -100))
        for k = 1, 40 do
          local xv = -100 + k * 5
          -- Catmull-Rom like smoothing by averaging neighbouring segments
          local yv = evalCurve(c, xv)
          local yv2 = (evalCurve(c, xv - 4) + yv + evalCurve(c, xv + 4)) / 3
          L.line(lx, ly, px(xv), py(yv2), RED)
          lx, ly = px(xv), py(yv2)
        end
      else
        for k = 1, c.points - 1 do L.thick(px(x[k]), py(y[k]), px(x[k + 1]), py(y[k + 1]), 2, RED) end
      end
      for k = 1, c.points do
        L.circle(px(x[k]), py(y[k]), (k == st.pt) and 4 or 2.5, (k == st.pt) and C.WHITE or RED)
      end
      -- live position (green dot), Pos / Rate read-out
      local pos, rate = 0, evalCurve(c, 0)
      if live then
        local v = L.val(live)
        if v then pos = max(-100, min(100, floor(v * 100 / 1024))); rate = evalCurve(c, pos) end
      end
      L.circle(px(pos), py(rate), 3, C.GREEN)
      L.text(GX + 10, 41, "Pos: " .. pos, SMLSIZE + C.GREY)
      L.text(GX + 130, 41, "Rate: " .. floor(rate + 0.5), SMLSIZE + C.GREY)
      -- right panel
      local rx = 272
      U.button(rx, 58, 80, 30, "Point", c.smooth and "on" or nil)
      U.button(rx + 86, 58, 80, 30, "Polyline", (not c.smooth) and "on" or nil)
      U.button(rx, 94, 80, 30, "Add", (c.points >= 17) and "dim" or nil)
      U.button(rx + 86, 94, 80, 30, "Delete", (st.pt == 1 or st.pt == c.points or c.points <= 2) and "dim" or nil)
      U.button(rx, 130, 52, 30, "<<")
      L.ctext(rx + 52, 130, 62, 30, tostring(st.pt), MIDSIZE + C.WHITE)
      U.button(rx + 114, 130, 52, 30, ">>")
      L.rect(rx, 166, 80, 46, st.field == "pos" and C.MINT or lcd.RGB(36, 50, 55))
      L.ctext(rx, 166, 80, 22, "Pos", st.field == "pos" and C.BLACK or C.WHITE)
      L.ctext(rx, 188, 80, 22, x[st.pt] .. "%", st.field == "pos" and C.BLACK or C.WHITE)
      L.rect(rx + 86, 166, 80, 46, st.field == "rate" and C.MINT or lcd.RGB(36, 50, 55))
      L.ctext(rx + 86, 166, 80, 22, "Rate", st.field == "rate" and C.BLACK or C.WHITE)
      L.ctext(rx + 86, 188, 80, 22, y[st.pt] .. "%", st.field == "rate" and C.BLACK or C.WHITE)
      U.pill(rx, 218, 80, 30, "-"); U.pill(rx + 86, 218, 80, 30, "+")
    end

    local function addPoint(st)
      local c = cur()
      if c.points >= 17 then return end
      local x, y = copy(xs(c)), copy(c.y)
      local k = (st.pt < c.points) and st.pt or (st.pt - 1)
      local nx = floor((x[k] + x[k + 1]) / 2)
      if nx <= x[k] or nx >= x[k + 1] then L.toast("No room for a point here"); return end
      table.insert(x, k + 1, nx)
      table.insert(y, k + 1, floor((y[k] + y[k + 1]) / 2))
      write(x, y, c.smooth, c.name)
      st.pt = k + 1
    end
    local function delPoint(st)
      local c = cur()
      if st.pt == 1 or st.pt == c.points or c.points <= 2 then return end
      local x, y = copy(xs(c)), copy(c.y)
      table.remove(x, st.pt); table.remove(y, st.pt)
      write(x, y, c.smooth, c.name)
      st.pt = st.pt - 1
    end

    local function hitPlus(ts) return L.hit(ts, 358, 214, 90, 40) end
    local function hitMinus(ts) return L.hit(ts, 268, 214, 88, 40) end
    function P.press(st, ts)
      if hitPlus(ts) then U.holdStart(st, 1) elseif hitMinus(ts) then U.holdStart(st, -1) end
    end
    function P.release(st) U.holdStop(st) end
    function P.tick(st) U.holdTick(st, function(d) bump(st, d) end) end

    function P.touch(st, ts)
      local c = cur()
      local rx = 272
      if L.hit(ts, rx, 54, 84, 36) then local cc = cur(); write(copy(xs(cc)), copy(cc.y), true, cc.name); return true end
      if L.hit(ts, rx + 86, 54, 84, 36) then local cc = cur(); write(copy(xs(cc)), copy(cc.y), false, cc.name); return true end
      if L.hit(ts, rx, 90, 84, 36) then addPoint(st); return true end
      if L.hit(ts, rx + 86, 90, 84, 36) then
        if not (st.pt == 1 or st.pt == c.points) then
          return U.confirm("Delete point " .. st.pt .. "?", function() delPoint(st); return true end)
        end
        return true
      end
      if L.hit(ts, rx, 126, 56, 36) then st.pt = max(1, st.pt - 1); return true end
      if L.hit(ts, rx + 114, 126, 56, 36) then st.pt = min(c.points, st.pt + 1); return true end
      if L.hit(ts, rx, 162, 84, 50) then st.field = "pos"; return true end
      if L.hit(ts, rx + 86, 162, 84, 50) then st.field = "rate"; return true end
      if hitMinus(ts) then bump(st, -1); return true end
      if hitPlus(ts) then bump(st, 1); return true end
      if L.hit(ts, GX - 6, GY - 6, GW + 12, GH + 12) then
        -- tap selects nearest point; tapping the selected point's column sets Rate
        local x = xs(c)
        local best, bd = 1, 9999
        for k = 1, c.points do
          local dd = abs(X(px(x[k])) - ts.x)
          if dd < bd then best, bd = k, dd end
        end
        if best == st.pt then
          local ny = floor(100 - 200 * (ts.y - Y(GY)) / (Y(GY + GH) - Y(GY)) + 0.5)
          local y = copy(c.y)
          y[best] = max(-100, min(100, ny))
          write(copy(x), y, c.smooth, c.name)
        end
        st.pt = best
        return true
      end
    end

    function P.key(st, ev)
      local c = cur()
      if st.edit then
        if ev == EVT_VIRTUAL_NEXT then bump(st, 1) elseif ev == EVT_VIRTUAL_PREV then bump(st, -1)
        elseif ev == EVT_VIRTUAL_ENTER then
          if st.field == "rate" and st.pt > 1 and st.pt < c.points then st.field = "pos" else st.edit = false; st.field = "rate" end
        elseif ev == EVT_VIRTUAL_EXIT then st.edit = false
        else return nil end
        return true
      end
      if ev == EVT_VIRTUAL_NEXT then st.pt = min(c.points, st.pt + 1)
      elseif ev == EVT_VIRTUAL_PREV then st.pt = max(1, st.pt - 1)
      elseif ev == EVT_VIRTUAL_ENTER then st.edit = true; st.field = "rate"
      else return nil end
      return true
    end
    return P
  end
end
