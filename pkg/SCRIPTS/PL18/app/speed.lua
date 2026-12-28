-- Servo speed (PL18 8.7): set by function / by channel / condition change.
-- Channel page: live track, In speed, Out speed, Type Sym./Asym., - / +
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local function chPage(ch)
    local P = {}
    local function g() local m = model.getMix(ch, 0); return m end
    local function setAll(p) for i = 0, M.mixCount(ch) - 1 do M.mixUpdate(ch, i, p) end end
    local function bump(st, d)
      local m = g(); if not m then L.toast("Channel has no mix"); return end
      local function c(v) return math.max(0, math.min(250, v + d)) end
      if st.f == "in" then
        if A.CF.get("spd_asym" .. ch, 0) == 1 then setAll({ speedUp = c(m.speedUp) }) else setAll({ speedUp = c(m.speedUp), speedDown = c(m.speedUp) }) end
      else setAll({ speedDown = c(m.speedDown) }) end
    end
    function P.draw(st, s)
      st.f = st.f or "in"
      U.header(s, U.chFn(ch + 1) .. " speed")
      U.condLine(s, 24)
      L.ctext(0, 44, 446, 22, U.chName(ch + 1), C.WHITE)
      U.track(30, 70, 300, (getOutputValue(ch) or 0) * 100 / 1024, 100, nil, true)
      local m = g()
      local asym = A.CF.get("spd_asym" .. ch, 0) == 1
      L.text(6, 128, "In speed:", C.WHITE)
      U.box(200, 122, 110, 28, m and U.secFmt(m.speedUp) or "--", st.f == "in", true)
      L.text(6, 166, "Out speed:", C.WHITE)
      U.box(200, 160, 110, 28, m and U.secFmt(asym and m.speedDown or m.speedUp) or "--", st.f == "out", true)
      L.text(6, 204, "Type:", C.WHITE)
      U.box(200, 198, 110, 28, asym and "Asym." or "Sym.", true)
      U.minusPlus()
    end
    function P.touch(st, ts)
      if L.hit(ts, 196, 118, 118, 36) then st.f = "in"; return true end
      if L.hit(ts, 196, 156, 118, 36) then
        if A.CF.get("spd_asym" .. ch, 0) == 1 then st.f = "out" else L.toast("Set Type to Asym. first") end
        return true
      end
      if L.hit(ts, 196, 194, 118, 36) then
        local v = 1 - A.CF.get("spd_asym" .. ch, 0); A.CF.set("spd_asym" .. ch, v)
        if v == 0 then local m = g(); if m then for i = 0, M.mixCount(ch) - 1 do M.mixUpdate(ch, i, { speedDown = m.speedUp }) end end; st.f = "in" end
        return true
      end
      local d = U.mpHit(ts); if d then bump(st, d); return true end
    end
    function P.press(st, ts) local d = U.mpHit(ts); if d then U.holdStart(st, d) end end
    function P.release(st) U.holdStop(st) end
    function P.tick(st) U.holdTick(st, function(d) bump(st, d) end) end
    function P.key(st, ev)
      if ev == EVT_VIRTUAL_NEXT then bump(st, 1) elseif ev == EVT_VIRTUAL_PREV then bump(st, -1) else return nil end
      return true
    end
    return P
  end
  local function byFunction()
    local fields = {}
    for ch = 0, 17 do
      if M.mixCount(ch) > 0 then
        fields[#fields + 1] = { t = "link", label = U.chFn(ch + 1), value = function() local m = model.getMix(ch, 0); return U.secFmt(m.speedUp) end, open = function() return chPage(ch) end }
      end
    end
    return U.form({ title = "Speed by function", fields = fields, empty = "No functions assigned" })
  end
  local function byChannel()
    local fields = {}
    for ch = 0, 17 do
      fields[#fields + 1] = { t = "link", label = U.chName(ch + 1), value = function() local m = model.getMix(ch, 0); return m and U.secFmt(m.speedUp) or "--" end, open = function() return chPage(ch) end }
    end
    return U.form({ title = "Speed by channel", fields = fields })
  end
  local function byCondition()
    local fields = {}
    for i = 0, 8 do
      local fm = model.getFlightMode(i) or {}
      if i == 0 or (fm.switch or 0) ~= 0 or (fm.name or "") ~= "" then
        local function set(p) local f = model.getFlightMode(i); for k, v in pairs(p) do f[k] = v end; model.setFlightMode(i, { name = f.name, switch = f.switch, fadeIn = f.fadeIn, fadeOut = f.fadeOut }) end
        fields[#fields + 1] = { t = "pair", label = (i + 1) .. ": " .. ((fm.name ~= "" and fm.name) or "Normal"),
          a = { t = "num", label = "Fade in", min = 0, max = 250, fmt = U.secFmt, get = function() return model.getFlightMode(i).fadeIn end, set = function(v) set({ fadeIn = v }) end },
          b = { t = "num", label = "Fade out", min = 0, max = 250, fmt = U.secFmt, get = function() return model.getFlightMode(i).fadeOut end, set = function(v) set({ fadeOut = v }) end } }
      end
    end
    return U.form({ title = "Condition speed", fields = fields, boxX = 250, boxW = 190, hint = "Smooth change when switching condition (in / out)" })
  end
  return U.form({ title = "Servo speed", fields = {
    { t = "link", label = "Set by function", open = byFunction },
    { t = "link", label = "Set by channel", open = byChannel },
    { t = "link", label = "Set the speed for condition change", open = byCondition },
  }, boxX = 380, boxW = 60 })
end
