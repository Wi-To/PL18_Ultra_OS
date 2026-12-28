-- Feature engine (PL18 mixing pages such as "Aile. to elev.", "Butterfly",
-- "Airbrake"): enable toggle in the right column, live master / slave tracks,
-- Start switch, rates (optionally separate Down side / Up side), sources,
-- speeds; big - / + on the right (hold to repeat), rotary to edit.
-- A feature = named EdgeTX mix lines on the channels with the given function
-- tags (output names). Up/down rates use two lines with x>0 / x<0 curves.
--  spec.title, spec.hint, spec.master = "Ail" (live track), spec.slave = "ELEV"
--  spec.lines = { { name, tags, signs, src = "Ail" | field = "max" | param = key,
--                   w = key, ud = true, ctype, cval, mlt } }
--  spec.params = { { key, label, min, max, def, field = "weight"|"speed"|"delay"|"src" } }
--  spec.switch = false to hide the Start switch
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local floor, max, min, abs = math.floor, math.max, math.min, math.abs
  return function(spec)
    local P = {}
    local V = {}          -- param values

    local function chans(l)
      local r = {}
      for k, tag in ipairs(l.tags) do
        local list = M.chList(tag)
        if #list == 0 and M.DEFAULT_CH[tag] and (model.getOutput(M.DEFAULT_CH[tag]).name or "") == "" then list = { M.DEFAULT_CH[tag] } end
        for _, ch in ipairs(list) do r[#r + 1] = { ch = ch, sign = (l.signs and l.signs[k]) or 1 } end
      end
      return r
    end
    -- expanded EdgeTX lines: { name, w = key, ctype, cval }
    local function parts(l)
      if l.ud then
        return { { name = l.name .. "+", w = l.w .. "U", ctype = 2, cval = 1 }, { name = l.name .. "-", w = l.w .. "D", ctype = 2, cval = 2 } }
      end
      return { { name = l.name, w = l.w, ctype = l.ctype or 0, cval = l.cval or 0 } }
    end
    local function pdef(key)
      for _, p in ipairs(spec.params or {}) do
        if p.key == key or p.key .. "U" == key or p.key .. "D" == key then return p end
      end
    end
    local function srcOf(l)
      if l.param then return V[l.param] or M.src(pdef(l.param).def) end
      if l.src then return M.fnSrc(l.src) end
      return M.src(l.field or "max")
    end
    local function enabled()
      for _, l in ipairs(spec.lines) do
        for _, c in ipairs(chans(l)) do
          for _, p in ipairs(parts(l)) do if M.mixFind(c.ch, p.name) then return true end end
        end
      end
      return false
    end
    local function readBack()
      for _, l in ipairs(spec.lines) do
        for _, c in ipairs(chans(l)) do
          for _, p in ipairs(parts(l)) do
            local i, m = M.mixFind(c.ch, p.name)
            if m then
              if p.w and V[p.w] == nil then V[p.w] = m.weight * c.sign end
              if l.param and V[l.param] == nil then V[l.param] = m.source end
              if V.switch == nil then V.switch = m.switch end
              if V.speed == nil then V.speed = m.speedUp end
              if V.delay == nil then V.delay = m.delayUp end
            end
          end
        end
      end
      for _, p in ipairs(spec.params or {}) do
        if p.field == "src" then
          if V[p.key] == nil then V[p.key] = M.src(p.def) end
        elseif p.ud then
          if V[p.key .. "U"] == nil then V[p.key .. "U"] = p.def end
          if V[p.key .. "D"] == nil then V[p.key .. "D"] = p.def end
        elseif V[p.key] == nil then V[p.key] = p.def end
      end
      V.switch = V.switch or 0
      for _, p in ipairs(spec.params or {}) do
        if p.field == "speed" then V.speed = V.speed or V[p.key]; V[p.key] = V.speed end
        if p.field == "delay" then V.delay = V.delay or V[p.key]; V[p.key] = V.delay end
      end
    end
    local function lineTable(l, p, c)
      local w = p.w and V[p.w] or l.weight or 100
      return { name = p.name, source = srcOf(l), weight = floor(w * c.sign), switch = V.switch or 0,
        multiplex = l.mlt or 0, curveType = p.ctype, curveValue = p.cval, carryTrim = false,
        speedUp = V.speed or 0, speedDown = V.speed or 0, delayUp = V.delay or 0, delayDown = V.delay or 0, flightModes = 0 }
    end
    local function enable(b)
      local missing = 0
      for _, l in ipairs(spec.lines) do
        local cs = chans(l)
        if #cs == 0 then missing = missing + 1 end
        for _, c in ipairs(cs) do
          for _, p in ipairs(parts(l)) do
            local i = M.mixFind(c.ch, p.name)
            if b and not i then M.mixAdd(c.ch, lineTable(l, p, c))
            elseif (not b) and i then M.mixDel(c.ch, i) end
          end
        end
      end
      if b and missing > 0 then L.toast("Some functions are not in this model") end
    end
    local function push()
      for _, l in ipairs(spec.lines) do
        for _, c in ipairs(chans(l)) do
          for _, p in ipairs(parts(l)) do
            local i = M.mixFind(c.ch, p.name)
            if i then
              local t = lineTable(l, p, c)
              M.mixUpdate(c.ch, i, { weight = t.weight, source = t.source, switch = t.switch, speedUp = t.speedUp,
                speedDown = t.speedDown, delayUp = t.delayUp, delayDown = t.delayDown })
            end
          end
        end
      end
    end
    readBack()

    -- rows shown on the page
    local function rows()
      local r = {}
      for _, f in ipairs(spec.info or {}) do r[#r + 1] = { kind = "field", f = f } end
      for _, p in ipairs(spec.params or {}) do
        if p.field == "src" then r[#r + 1] = { kind = "src", p = p, label = p.label }
        elseif p.ud then
          r[#r + 1] = { kind = "num", key = p.key .. "D", p = p, label = (p.label and (p.label .. " down") or "Down side rate") }
          r[#r + 1] = { kind = "num", key = p.key .. "U", p = p, label = (p.label and (p.label .. " up") or "Up side rate") }
        else r[#r + 1] = { kind = "num", key = p.key, p = p, label = p.label } end
      end
      if spec.switch ~= false then table.insert(r, 1, { kind = "sw", label = "Start switch" }) end
      return r
    end
    local function fmtOf(p, v)
      if p.field == "speed" or p.field == "delay" then return U.secFmt(v) end
      return v .. "%"
    end
    local function bump(st, d)
      local r = rows()[st.sel or 1]
      if not r or r.kind ~= "num" or not enabled() then return end
      local p = r.p
      V[r.key] = max(p.min or -100, min(p.max or 100, (V[r.key] or 0) + d))
      if p.field == "speed" then V.speed = V[r.key] elseif p.field == "delay" then V.delay = V[r.key] end
      push()
    end

    local function topH() return (spec.master or spec.slave) and 88 or 30 end
    function P.draw(st, s)
      local on = enabled()
      U.header(s, spec.title, { toggle = { get = enabled, set = function() end } })
      U.condLine(s, 24)
      local y = 44
      if spec.master then
        local src = M.fnSrc(spec.master)
        L.ctext(0, y - 2, 340, 18, spec.masterLabel or string.upper(spec.master), SMLSIZE + C.WHITE)
        U.track(20, y + 16, 300, (getValue(src) or 0) * 100 / 1024, 100, nil, false)
        y = y + 34
      end
      if spec.slave then
        local ch = M.chOf(spec.slave)
        L.ctext(0, y - 2, 340, 18, spec.slave, SMLSIZE + C.WHITE)
        U.track(20, y + 16, 300, ch and ((getOutputValue(ch) or 0) * 100 / 1024) or 0, 100, nil, false)
        y = y + 34
      end
      local rs = rows()
      st.sel = st.sel or 1
      if rs[st.sel] and rs[st.sel].kind ~= "num" then
        for k, r in ipairs(rs) do if r.kind == "num" then st.sel = k; break end end
      end
      local rh = 30
      local avail = math.floor((248 - y) / rh)
      st.top = st.top or 1
      if st.sel < st.top then st.top = st.sel end
      if st.sel > st.top + avail - 1 then st.top = st.sel - avail + 1 end
      for k = st.top, math.min(#rs, st.top + avail - 1) do
        local r = rs[k]
        local yy = y + (k - st.top) * rh
        L.vtext(6, yy + rh / 2, r.label or (r.f and r.f.label) or "", on and C.WHITE or C.DGREY)
        local txt
        if r.kind == "sw" then txt = U.swName(V.switch)
        elseif r.kind == "src" then txt = U.srcName(V[r.p.key])
        elseif r.kind == "num" then txt = fmtOf(r.p, V[r.key] or 0)
        else txt = U.valueText(r.f) end
        U.box(220, yy + 3, 120, rh - 6, txt, on and k == st.sel and r.kind == "num")
      end
      if #rs > avail then U.scrollbar(st.top, avail, #rs, y, avail * rh) end
      if on then U.minusPlus() end
      if not on then L.ctext(0, 248, 446, 22, spec.hint or "Tap the toggle on the right to enable", SMLSIZE + C.GREY) end
    end
    function P.touch(st, ts)
      if U.toggleHit(ts) then
        if enabled() then return U.confirm("Disable " .. spec.title .. "?", function() enable(false); return true end) end
        enable(true); return true
      end
      local d = U.mpHit(ts)
      if d then bump(st, d); return true end
      local y = 44 + (spec.master and 34 or 0) + (spec.slave and 34 or 0)
      local rs = rows()
      for k = st.top or 1, #rs do
        local yy = y + (k - (st.top or 1)) * 30
        if yy < 248 and L.hit(ts, 0, yy, 350, 30) then
          local r = rs[k]
          if r.kind == "field" then return U.openField(r.f, st) end
          if not enabled() then L.toast("Enable the function first"); return true end
          if r.kind == "sw" then return U.picker("Start switch", U.switchList(), V.switch, function(v) V.switch = v; push() end) end
          if r.kind == "src" then return U.picker(r.label, U.sourceList(), V[r.p.key], function(v) V[r.p.key] = v; push() end) end
          st.sel = k
          return true
        end
      end
    end
    function P.press(st, ts) local d = U.mpHit(ts); if d then U.holdStart(st, d) end end
    function P.release(st) U.holdStop(st) end
    function P.tick(st) U.holdTick(st, function(d) bump(st, d) end) end
    function P.key(st, ev)
      local rs = rows()
      if st.edit then
        if ev == EVT_VIRTUAL_NEXT then bump(st, 1) elseif ev == EVT_VIRTUAL_PREV then bump(st, -1)
        elseif ev == EVT_VIRTUAL_ENTER or ev == EVT_VIRTUAL_EXIT then st.edit = false else return nil end
        return true
      end
      if ev == EVT_VIRTUAL_NEXT then
        repeat st.sel = math.min(#rs, st.sel + 1) until st.sel == #rs or rs[st.sel].kind == "num"
      elseif ev == EVT_VIRTUAL_PREV then
        repeat st.sel = math.max(1, st.sel - 1) until st.sel == 1 or rs[st.sel].kind == "num"
      elseif ev == EVT_VIRTUAL_ENTER then
        if not enabled() then enable(true) else st.edit = true end
      else return nil end
      return true
    end
    return P
  end
end
