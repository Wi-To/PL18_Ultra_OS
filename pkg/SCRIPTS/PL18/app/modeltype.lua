-- Model setup / Model type (PL18 manual 7.3): 7 model categories with
-- sub-structure and optional functions. "Apply" rebuilds inputs, mixes and
-- channel functions the way the PL18 does (destructive, confirmed).
return function(L, U, M, A, mode)
  local CF = A.CF
  local TYPES = { "Airplane", "Glider", "Helicopter", "Multicopter", "Car", "Boat", "Robot" }
  local WING = { "1 Aile", "2 Aile", "2 Aile + 1 Flap", "2 Aile + 2 Flap" }
  local TAIL = { "Normal", "Ailvator", "V-Tail", "Tailless" }
  local SWASH = { "H-1", "HR3 (120)", "H-3 (90)", "HE3 (120X)", "H-4 (140)" }
  local MOVE = { "Humvees", "Tracked" }
  local DRIVE = { "Normal", "2 THRO", "2 THRO + 1 RUDD", "2 THRO + 2 RUDD" }
  local SWASH_EDGETX = { 0, 1, 4, 2, 3 }   -- H-1 none, 120, 90, 120X, 140

  -- pending (not yet applied) selection, initialised from the stored config
  local P = {
    type = CF.get("type", 1), wing = CF.get("wing", 1), tail = CF.get("tail", 1),
    swash = CF.get("swash", 2), move = CF.get("move", 1), drive = CF.get("drive", 1),
    thr = CF.get("opt_thr", 1), needle = CF.get("opt_need", 0), att = CF.get("opt_att", 0),
    spl = CF.get("opt_spl", 0), gear = CF.get("opt_gear", 0), gov = CF.get("opt_gov", 0),
  }

  -- ----------------------------------------------------------- plan
  local function plan()
    local t = P.type
    local ch = {}
    local function add(tag, lines) ch[#ch + 1] = { tag = tag, lines = lines } end
    local function I(fn, w, name) return { fn = fn, weight = w or 100, name = name or "" } end
    local function S(field, w, name) return { field = field, weight = w or 100, name = name or "" } end
    if t == 1 or t == 2 then
      local wing, tail = P.wing, P.tail
      if tail == 4 and wing == 1 then wing = 2 end
      local tailless = (tail == 4)
      if tailless then
        add("AILE", { I("Ail"), I("Ele", 100, "ELe") })
      else
        add("AILE", { I("Ail") })
      end
      if not tailless then
        if tail == 3 then add("ELEV", { I("Ele"), I("Rud", 100, "VTr") }) else add("ELEV", { I("Ele") }) end
      end
      local thr = P.thr
      if thr >= 1 then add("THRO", { I("Thr") }) end
      if not tailless then
        if tail == 3 then add("RUDD", { I("Rud"), I("Ele", -100, "VTe") }) else add("RUDD", { I("Rud") }) end
      end
      if wing >= 2 then
        if tailless then add("AIL2", { I("Ail", -100), I("Ele", 100, "ELe") }) else add("AIL2", { I("Ail", -100) }) end
      end
      if wing >= 3 then add("FLAP", { S("s1", 100, "FLP") }) end
      if wing == 4 then add("FLP2", { S("s1", 100, "FLP") }) end
      if tail == 2 then add("ELE2", { I("Ele", 100, "E2") }) end
      for k = 2, thr do add("THR" .. k, { I("Thr") }) end
      if P.needle > 0 then add("NEED", { I("Thr") }) end
      if P.att > 0 then add("ATTI", { S("sc") }) end
      if P.spl >= 1 then add("SPLR", { S("ls") }) end
      if P.spl >= 2 then add("SPL2", { S("ls") }) end
      if P.gear > 0 then add("GEAR", { S("sf") }) end
    elseif t == 3 then
      local ccpm = SWASH_EDGETX[P.swash] ~= 0
      add("AILE", { ccpm and S("cyc1") or I("Ail") })
      add("ELEV", { ccpm and S("cyc2") or I("Ele") })
      add("THRO", { I("Thr") })
      add("RUDD", { I("Rud") })
      add("GYRO", { S("max", 50, "GY") })
      add("PITC", { ccpm and S("cyc3") or I("Pit") })
      if P.needle > 0 then add("NEED", { I("Thr") }) end
      if P.gov > 0 then add("GOVR", { S("max", 0, "GV") }) end
      if P.gear > 0 then add("GEAR", { S("sf") }) end
    elseif t == 4 then
      add("AILE", { I("Ail") }); add("ELEV", { I("Ele") }); add("THRO", { I("Thr") }); add("RUDD", { I("Rud") })
      add("ATTI", { S("sc") })
      if P.gear > 0 then add("GEAR", { S("sf") }) end
    elseif t == 5 or t == 7 then
      if P.move == 1 then
        add("STER", { I("Ail") }); add("THRO", { I("Ele") })
      else
        add("TRKL", { I("Ele"), I("Ail", 100, "TRK") }); add("TRKR", { I("Ele"), I("Ail", -100, "TRK") })
      end
    elseif t == 6 then
      local d = P.drive
      if d == 1 then add("RUDD", { I("Ail") }); add("THRO", { I("Thr") })
      elseif d == 2 then
        add("THRO", { I("Thr"), I("Ail", 50, "DE") }); add("THR2", { I("Thr"), I("Ail", -50, "DE") })
      else
        add("RUDD", { I("Ail") }); add("THRO", { I("Thr") }); add("THR2", { I("Thr") })
        if d == 4 then add("RUD2", { I("Ail", 100, "R2") }) end
      end
    end
    return ch
  end

  local function apply()
    local t = P.type
    -- 1. inputs
    for i = 7, 0, -1 do while M.inCount(i) > 0 do model.deleteInput(i, 0) end end
    local IN = { { "Ail", "ail" }, { "Ele", "ele" }, { "Thr", "thr" }, { "Rud", "rud" } }
    if t == 3 then IN[5] = { "Pit", "thr" } end
    for i = 1, #IN do
      model.insertInput(i - 1, 0, { name = "", inputName = IN[i][1], source = M.src(IN[i][2]), weight = 100,
        offset = 0, switch = 0, curveType = 1, curveValue = 0, side = 3, trimSource = 0, flightModes = 0 })
    end
    -- 2. clear mixes + channel names
    for ch = 0, 17 do
      while M.mixCount(ch) > 0 do model.deleteMix(ch, 0) end
      local o = model.getOutput(ch)
      if o and o.name ~= "" then M.outSet(ch, { name = "" }) end
    end
    -- 3. channels
    local pl = plan()
    for k = 1, #pl do
      local c = pl[k]
      local chn = k - 1
      for _, l in ipairs(c.lines) do
        local src = l.fn and M.fnSrc(l.fn) or M.src(l.field)
        M.mixAdd(chn, { source = src, weight = l.weight, name = l.name })
      end
      M.outSet(chn, { name = c.tag })
    end
    -- 4. helicopter swash
    if t == 3 and model.setSwashRing then
      local st = SWASH_EDGETX[P.swash]
      model.setSwashRing({ type = st, value = 0, collectiveSource = M.fnSrc("Pit"), aileronSource = M.fnSrc("Ail"),
        elevatorSource = M.fnSrc("Ele"), collectiveWeight = 60, aileronWeight = 60, elevatorWeight = 60 })
    end
    -- 5. remember
    CF.set("type", t); CF.set("wing", P.wing); CF.set("tail", P.tail); CF.set("swash", P.swash)
    CF.set("move", P.move); CF.set("drive", P.drive); CF.set("opt_thr", P.thr); CF.set("opt_need", P.needle)
    CF.set("opt_att", P.att); CF.set("opt_spl", P.spl); CF.set("opt_gear", P.gear); CF.set("opt_gov", P.gov)
    U.invalidateLists()
    L.toast(TYPES[t] .. " applied - " .. #pl .. " channels")
  end

  -- ---------------------------------------------------- PL18 pages
  local C, X, Y = L.C, L.X, L.Y
  local TYPEPIC = { "tpl_trainer", "tpl_glider", "tpl_heli", "tpl_multi", "tpl_car", "tpl_boat", "tpl_robot" }
  local WINGPIC = { "wing_1", "wing_2", "wing_2f1", "wing_2f2" }
  local TAILPIC = { "tail_normal", "tail_ailvator", "tail_vtail", "tail_tailless" }

  -- grid of picture tiles; onPick(index)
  local function grid(title, names, pics, cur, onPick)
    local G = {}
    local function pos(k) local col, row = (k - 1) % 4, math.floor((k - 1) / 4); return 8 + col * 110, 30 + row * 92 end
    function G.draw(st, s)
      U.header(s, title)
      for k, n in ipairs(names) do
        local x, y = pos(k)
        local on = k == cur
        L.card(x - 2, y - 2, 104, 84, 8, on and C.MINTBG or C.CARD, on and C.MINT or C.EDGE)
        if pics and pics[k] then L.cimg(pics[k], x + 50, y + 28) end
        L.ctext(x, y + 56, 100, 22, n, SMLSIZE + (on and C.MINT or C.WHITE))
      end
    end
    function G.touch(st, ts)
      for k = 1, #names do
        local x, y = pos(k)
        if L.hit(ts, x - 2, y - 2, 104, 84) then
          if k == cur then return "back" end
          return U.confirm("The model type will change.\nModel data will be reset.\nAre you sure?", function()
            onPick(k); apply(); return "back" end)
        end
      end
    end
    return G
  end

  local function optional()
    return U.form({ title = "Optional", fields = function()
      local l = {}
      local t = P.type
      local function n(label, key, mx) l[#l + 1] = { t = "num", label = label, min = 0, max = mx, track = false, get = function() return P[key] end, set = function(v) P[key] = v end } end
      if t == 1 or t == 2 then n("Throttle", "thr", 4); n("Needle", "needle", 1); n("Attitude", "att", 1); n("Spoiler", "spl", 2); n("Gear", "gear", 1)
      elseif t == 3 then n("Needle", "needle", 1); n("Governor", "gov", 1); n("Gear", "gear", 1)
      elseif t == 4 then n("Gear", "gear", 1) end
      l[#l + 1] = { t = "act", label = "Apply (model data reset)", btn = "Apply", style = "on", confirm = true,
        confirmText = "Model data will be reset.\nAre you sure?", run = function() apply(); return "back" end }
      return l
    end })
  end

  local function race() return CF.get("race", 0) == 1 end
  local function setRace(on)
    CF.set("race", on and 1 or 0)
    for _, k in ipairs({ "rxlow", "siglow", "tlost" }) do
      local sfi = CF.get(k .. "_sf", -1)
      if sfi >= 0 then local f = model.getCustomFunction(sfi); f.active = on and 0 or 1; model.setCustomFunction(sfi, f) end
    end
    L.toast(on and "Race mode: signal alarms off" or "Race mode off")
  end

  local function struct1()
    local t = P.type
    if t == 1 or t == 2 then return WING[P.wing], function() return grid("Wing", WING, WINGPIC, P.wing, function(k) P.wing = k end) end end
    if t == 3 then return SWASH[P.swash], function() return grid("Swash plate", SWASH, nil, P.swash, function(k) P.swash = k end) end end
    if t == 5 or t == 7 then return MOVE[P.move], function() return grid("Move setup", MOVE, nil, P.move, function(k) P.move = k end) end end
    if t == 6 then return DRIVE[P.drive], function() return grid("Drive struct", DRIVE, nil, P.drive, function(k) P.drive = k end) end end
    return nil
  end
  local function struct2()
    if P.type == 1 or P.type == 2 then return TAIL[P.tail], function() return grid("Tail", TAIL, TAILPIC, P.tail, function(k) P.tail = k end) end end
    return nil
  end

  local S = {}
  function S.draw(st, s)
    U.header(s, "Model setup")
    local info = model.getInfo() or {}
    local rows = {
      { "Name:", info.name or "" },
      { "Stick:", getStickMode and ("Mode" .. getStickMode()) or "Mode2" },
      { "Type:", TYPES[P.type] },
    }
    for k, r in ipairs(rows) do
      L.text(6, 32 + (k - 1) * 40, r[1], C.WHITE)
      U.box(80, 26 + (k - 1) * 40, 140, 30, r[2], false)
    end
    local t1 = struct1()
    local t2 = struct2()
    local l1 = ({ "Wing:", "Wing:", "Swash:", nil, "Move:", "Drive:", "Move:" })[P.type]
    if t1 then L.text(6, 152, l1 or "", C.WHITE); U.box(80, 146, 140, 30, t1, false) end
    if t2 then L.text(6, 192, "Tail:", C.WHITE); U.box(80, 186, 140, 30, t2, false) end
    L.text(6, 228, "Extras:", C.WHITE)
    U.box(80, 226, 140, 24, "Optional", false)
    -- model picture tile
    L.rect(240, 26, 200, 120, lcd.RGB(36, 50, 55))
    local px, py = X(244), Y(30)
    if not L.modelImage(px, py, X(436) - px, Y(120) - py) then L.cimg(TYPEPIC[P.type], 340, 76) end
    L.ctext(240, 120, 200, 24, "Model picture", C.WHITE)
    U.button(250, 160, 180, 32, "Data reset")
    U.button(250, 204, 180, 32, "Set as race mode", race() and "on" or nil)
  end
  function S.touch(st, ts)
    local info = model.getInfo() or {}
    if L.hit(ts, 76, 22, 148, 38) then return U.keyboard("Model name", info.name or "", 15, function(v) model.setInfo({ name = v }) end) end
    if L.hit(ts, 76, 62, 148, 38) then L.toast("Stick mode: SYS > Radio setup"); return true end
    if L.hit(ts, 76, 102, 148, 38) then return grid("Model type", TYPES, TYPEPIC, P.type, function(k) P.type = k; P.thr = (k == 2) and 0 or 1 end) end
    local _, o1 = struct1(); local _, o2 = struct2()
    if o1 and L.hit(ts, 76, 142, 148, 38) then return o1() end
    if o2 and L.hit(ts, 76, 182, 148, 38) then return o2() end
    if L.hit(ts, 76, 222, 148, 30) then return optional() end
    if L.hit(ts, 240, 26, 200, 120) then return A.load("models") end
    if L.hit(ts, 246, 156, 188, 40) then
      return U.confirm("Reset all model data\nfor " .. TYPES[P.type] .. "?", function() apply(); return true end)
    end
    if L.hit(ts, 246, 200, 188, 40) then setRace(not race()); return true end
  end
  if mode == "api" then
    return { P = P, plan = plan, apply = apply, TYPES = TYPES, TYPEPIC = TYPEPIC, WING = WING, TAIL = TAIL }
  end
  return S
end
