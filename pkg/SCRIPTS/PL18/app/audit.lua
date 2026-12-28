-- Model safety auditor: live checks with OK / WARN / ERROR and a jump to
-- the page that fixes the problem.
return function(L, U, M, A)
  local C = L.C
  local CF = A.CF
  local function run()
    local R = {}
    local function add(st, title, info, fix) R[#R + 1] = { st, title, info, fix } end
    local thr = M.chOf("THRO") or M.thrChannel()
    -- 1 throttle cut
    local cut = false
    for i = 0, 63 do
      local f = model.getCustomFunction(i)
      if f and f.func == 0 and (f.switch or 0) ~= 0 and f.param == thr then cut = true end
    end
    add(cut and "OK" or "ERR", "Throttle cut", cut and ("override on CH" .. (thr + 1)) or "no cut switch on the throttle", "thrcut")
    -- 2 failsafe (cannot be read reliably from Lua on all builds)
    local fsOk, fsInfo = nil, "check MDL > Setup > failsafe"
    for m = 0, 1 do
      local ok, md = pcall(model.getModule, m)
      if ok and md and md.Type and md.Type ~= 0 and md.failsafeMode ~= nil then
        fsOk = (fsOk ~= false) and (md.failsafeMode ~= 0)
        fsInfo = (md.failsafeMode ~= 0) and "set" or ("module " .. (m == 0 and "INT" or "EXT") .. ": not set")
      end
    end
    add(fsOk == true and "OK" or (fsOk == false and "ERR" or "WARN"), "Failsafe", fsInfo, "failsafe")
    -- 3 mix line budget
    local n = 0
    for ch = 0, 31 do n = n + M.mixCount(ch) end
    add(n >= 60 and "ERR" or (n >= 52 and "WARN" or "OK"), "Mix lines", n .. " of 64 used", "mixadv")
    -- 4 leftovers of tests
    local left = M.mixFindAny("CHT")
    add(left and "ERR" or "OK", "Test leftovers", left and "channel test lines still in the model" or "none", "servos")
    -- 5 several PL18 features replacing the same channel
    local own = { MSW = "MultiSwitch", BT = "Bow thruster", CR_P = "Crane", CR_T = "Crane", SW_CR = "Sail winch", SW_ST = "Sail winch",
                  CLN = "Clone", ZTg = "Zero-turn", DR_CRU = "Cruise", DR_P = "Fwd limit", CHT = "Channel test" }
    local clash = nil
    for ch = 0, 15 do
      local seen = {}
      for i = 0, M.mixCount(ch) - 1 do
        local m = model.getMix(ch, i)
        local f = m and own[m.name]
        if f then seen[f] = true end
      end
      local c = 0
      local names = {}
      for f in pairs(seen) do c = c + 1; names[#names + 1] = f end
      if c > 1 and not (seen["Cruise"] and seen["Fwd limit"]) then clash = "CH" .. (ch + 1) .. ": " .. table.concat(names, " + ") end
    end
    add(clash and "WARN" or "OK", "Channel conflicts", clash or "none", "map")
    -- 6 logical switches owned by PL18 pages still present
    local dang = nil
    for _, k in ipairs({ "cut_ls", "hold_ls", "lock_ls", "rxlow_ls", "siglow_ls", "tlost_ls", "drv_cls", "drv_rls", "drv_btls" }) do
      local l = CF.get(k, -1)
      if l >= 0 then
        local s = model.getLogicalSwitch(l)
        if not s or (s.func or 0) == 0 then dang = k .. " (L" .. (l + 1) .. ")" end
      end
    end
    add(dang and "ERR" or "OK", "Feature switches", dang and ("missing " .. dang) or "all present", "ls")
    -- 7 SAFETY start check
    local sc = CF.get("safe_on", 0) == 1
    add(sc and "OK" or "WARN", "SAFETY start check", sc and "active" or "off", "safety")
    -- 8 battery alarm
    local bat = CF.get("pk_mah", 0) > 0 or CF.get("rxlow_ls", -1) >= 0
    add(bat and "OK" or "WARN", "Battery alarm", bat and "configured" or "no pack / RX battery alarm", "pack")
    return R
  end
  local P = {}
  function P.draw(st, s)
    U.header(s, "Model auditor")
    if not st.r or getTime() - (st.t or 0) > 200 then st.r, st.t = run(), getTime() end
    local errs, warns = 0, 0
    for k, r in ipairs(st.r) do
      local y = 26 + (k - 1) * 26
      local col = (r[1] == "OK") and C.GREEN or ((r[1] == "WARN") and C.YELLOW or C.RED)
      if r[1] == "ERR" then errs = errs + 1 elseif r[1] == "WARN" then warns = warns + 1 end
      local bg = (r[1] == "OK") and C.GRNBG or ((r[1] == "WARN") and C.YELBG or C.REDBG)
      L.card(6, y + 3, 50, 20, 10, bg, col, false)
      L.ctext(6, y + 3, 50, 20, r[1], SMLSIZE + ((r[1] == "ERR") and lcd.RGB(255, 140, 140) or col))
      if k < #st.r then L.line(60, y + 25, 444, y + 25, C.PANEL) end
      L.text(64, y + 4, r[2], C.WHITE)
      L.text(440, y + 7, r[3], SMLSIZE + C.GREY + RIGHT)
    end
    L.text(8, 240, errs .. " errors, " .. warns .. " warnings - tap a line to fix it", SMLSIZE + (errs > 0 and C.RED or C.GREY))
  end
  function P.touch(st, ts)
    for k, r in ipairs(st.r or {}) do
      if L.hit(ts, 0, 26 + (k - 1) * 26, 446, 26) then return r[4] end
    end
  end
  return P
end
