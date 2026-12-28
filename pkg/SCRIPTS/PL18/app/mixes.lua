-- Program mixes (PL18 8.6): list "Mix1: J1 to CH1(AILE)  (Off)" and the
-- "Curve mix" page: Master (control or function), Slave (function),
-- Master link OFF / NOR / REV, Master trim, Mix delay, Mix rate curve, switch.
-- Each program mix = one EdgeTX mix line named "MixN" on the slave channel.
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local PICK = A.load("ctrlpick")
  local CE = A.load("curveedit")
  local MAXMIX = 10
  local function find(n) return M.mixFindAny("Mix" .. n) end           -- ch, idx, mix
  local function master(n)
    local cfg = A.CF.get("pm" .. n, "")                                  -- "c:<src>" or "f:<ch>"
    return cfg
  end
  local function chFnName(ch) return "CH" .. (ch + 1) .. "(" .. U.chFn(ch + 1) .. ")" end
  local function masterText(n, m)
    local cf = master(n)
    local fch = tonumber(string.match(cf, "^f:(%d+)"))
    if fch then return U.chFn(fch + 1) end
    return m and U.srcName(m.source) or "--"
  end
  local function linkOf(n) return A.CF.get("pm" .. n .. "_lk", "OFF") end
  -- source for a function master with a link mode
  local function fnSource(fch, link)
    if link == "OFF" then
      local m0 = model.getMix(fch, 0)
      return m0 and m0.source or M.chSrc(fch), 1
    end
    return M.chSrc(fch), (link == "REV") and -1 or 1
  end

  local function detail(n)
    local P = {}
    local function get() local ch, i, m = find(n); return ch, i, m end
    function P.draw(st, s)
      U.header(s, "Curve mix " .. n)
      local ch, i, m = get()
      if not ch then L.ctext(0, 100, 446, 30, "Mix removed", C.GREY); return end
      local isFn = string.match(master(n), "^f:") ~= nil
      L.dtext(X(170), Y(30), "Operation", C.WHITE + CENTER)
      if isFn then L.dtext(X(318), Y(30), "Link", C.WHITE + CENTER); L.dtext(X(392), Y(30), "Trim", C.WHITE + CENTER) end
      L.text(4, 52, "Master:", C.WHITE)
      U.box(80, 48, 190, 28, masterText(n, m), false)
      if isFn then
        U.box(282, 48, 72, 28, linkOf(n), linkOf(n) ~= "OFF")
        U.box(360, 48, 72, 28, m.carryTrim and "On" or "Off", m.carryTrim)
      end
      L.text(4, 90, "Slave:", C.WHITE)
      U.box(80, 86, 190, 28, chFnName(ch), false)
      L.dtext(X(80), Y(134), "Mix delay", C.WHITE)
      U.box(40, 146, 150, 28, string.format("%.1fs, %.1fs", m.delayUp / 10, m.delayDown / 10), false)
      L.dtext(X(250), Y(134), "Curve", C.WHITE)
      U.box(250, 146, 150, 28, (m.curveType == 3) and "Point" or ((m.curveType == 1) and ("EXP " .. m.curveValue .. "%") or "Linear"), false)
      L.text(4, 190, "Switch:", C.WHITE)
      U.box(80, 186, 130, 28, U.swName(m.switch), false)
      L.text(222, 190, "Rate:", C.WHITE)
      U.box(280, 186, 80, 28, m.weight .. "%", false)
      U.bar({ { "Delete", nil, "danger" } })
    end
    function P.touch(st, ts)
      local ch, i, m = get()
      if not ch then return "back" end
      local isFn = string.match(master(n), "^f:") ~= nil
      if L.hit(ts, 80, 44, 190, 34) then
        local list = { { "c", "Stick, Knob, TEL ..." }, { "f", "Func. (channel function)" } }
        return U.picker("Master", list, isFn and "f" or "c", function(v)
          if v == "c" then
            A.pending = PICK("control", "Master", m.source, function(src, rev)
              A.CF.set("pm" .. n, "c:" .. src)
              local c2, i2 = find(n); M.mixUpdate(c2, i2, { source = src, weight = (rev and -1 or 1) * math.abs(m.weight) })
            end)
          else
            local fl = {}
            for k = 0, 15 do fl[#fl + 1] = { k, chFnName(k) } end
            A.pending = U.picker("Master function", fl, -1, function(fch)
              A.CF.set("pm" .. n, "f:" .. fch)
              local src, sg = fnSource(fch, linkOf(n))
              local c2, i2 = find(n); M.mixUpdate(c2, i2, { source = src, weight = sg * math.abs(m.weight) })
            end)
          end
        end)
      end
      if isFn and L.hit(ts, 282, 44, 72, 34) then
        local nxt = ({ OFF = "NOR", NOR = "REV", REV = "OFF" })[linkOf(n)]
        A.CF.set("pm" .. n .. "_lk", nxt)
        local fch = tonumber(string.match(master(n), "^f:(%d+)"))
        local src, sg = fnSource(fch, nxt)
        M.mixUpdate(ch, i, { source = src, weight = sg * math.abs(m.weight) })
        return true
      end
      if isFn and L.hit(ts, 360, 44, 72, 34) then M.mixUpdate(ch, i, { carryTrim = not m.carryTrim }); return true end
      if L.hit(ts, 80, 82, 190, 34) then
        local fl = {}
        for k = 0, 15 do fl[#fl + 1] = { k, chFnName(k) } end
        return U.picker("Slave", fl, ch, function(nch)
          if nch == ch then return end
          local mm = model.getMix(ch, i); M.mixDel(ch, i); M.mixAdd(nch, mm)
        end)
      end
      if L.hit(ts, 40, 142, 150, 34) then
        local f = { label = "Open delay", min = 0, max = 250, fmt = U.secFmt, get = function() local c2, i2, m2 = find(n); return m2.delayUp end,
          set = function(v) local c2, i2 = find(n); M.mixUpdate(c2, i2, { delayUp = v, delayDown = v }) end }
        return U.numEditor(f, "Mix " .. n .. " delay")
      end
      if L.hit(ts, 250, 142, 150, 34) then
        local idx
        if m.curveType == 3 and m.curveValue > 0 then idx = m.curveValue - 1 else
          idx = M.curveFree()
          if not idx then L.toast("No free curve"); return true end
          model.setCurve(idx, { type = 1, smooth = false, x = { -100, 0, 100 }, y = { -100, 0, 100 }, name = "M" .. n })
          M.mixUpdate(ch, i, { curveType = 3, curveValue = idx + 1 })
        end
        return CE(idx, "Mix " .. n .. " Curve", nil)
      end
      if L.hit(ts, 80, 182, 130, 34) then
        return U.picker("Mix " .. n .. " switch", U.switchList(), m.switch, function(v) local c2, i2 = find(n); M.mixUpdate(c2, i2, { switch = v }) end)
      end
      if L.hit(ts, 280, 182, 80, 34) then
        local f = { label = "Mix rate", min = -100, max = 100, fmt = U.pctFmt, get = function() local c2, i2, m2 = find(n); return m2.weight end,
          set = function(v) local c2, i2 = find(n); M.mixUpdate(c2, i2, { weight = v }) end }
        return U.numEditor(f)
      end
      if L.hit(ts, 0, U.BAR_Y, 446, 30) then
        return U.confirm("Delete Mix " .. n .. "?", function()
          local c2, i2 = find(n); if c2 then M.mixDel(c2, i2) end
          A.CF.set("pm" .. n, ""); A.CF.set("pm" .. n .. "_lk", "OFF")
          return "back"
        end)
      end
    end
    return P
  end

  local P = {}
  function P.draw(st, s)
    U.header(s, "Pro. Mixes")
    st.top = st.top or 1
    L.dtext(X(190), Y(30), "Function", C.WHITE + CENTER)
    L.dtext(X(390), Y(30), "Switch", C.WHITE + CENTER)
    local rowsShown = 0
    for r = 0, 5 do
      local n = st.top + r
      if n > MAXMIX then break end
      local y = 46 + r * 33
      L.text(4, y + 6, "Mix" .. n .. ":", C.WHITE)
      local ch, i, m = find(n)
      if ch then
        U.box(70, y, 240, 29, masterText(n, m) .. " to " .. chFnName(ch), false)
        U.box(320, y, 124, 29, U.swName(m.switch), false)
      else
        U.box(70, y, 240, 29, "-- add --", false)
        U.box(320, y, 124, 29, "(Off)", false)
      end
    end
    U.scrollbar(st.top, 6, MAXMIX, 46, 198)
    U.bar({ { "Mixer (all channels)" } })
  end
  function P.touch(st, ts)
    if L.hit(ts, 0, U.BAR_Y, 446, 30) then return A.load("mixadv") end
    for r = 0, 5 do
      local n = st.top + r
      if n <= MAXMIX and L.hit(ts, 0, 46 + r * 33, 446, 33) then
        local ch, i, m = find(n)
        if not ch then
          local src = M.fnSrc("Ail")
          M.mixAdd(0, { name = "Mix" .. n, source = src, weight = 100, switch = 0, carryTrim = false })
          A.CF.set("pm" .. n, "c:" .. src); A.CF.set("pm" .. n .. "_lk", "OFF")
          return detail(n)
        end
        if L.hit(ts, 320, 46 + r * 33, 124, 33) then
          return U.picker("Mix" .. n .. " switch", U.switchList(), m.switch, function(v) M.mixUpdate(ch, i, { switch = v }) end)
        end
        return detail(n)
      end
    end
  end
  function P.slide(st, ts) U.slideScroll(st, ts, MAXMIX, 6, 33) end
  return P
end
