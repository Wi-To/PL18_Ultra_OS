-- SAFETY start check: throttle position and up to 4 switches must be in
-- their safe positions before the model is armed (shown after power-on by
-- the main widget).  mode "check" = the check screen, otherwise settings.
return function(L, U, M, A, mode)
  local C = L.C
  local CF = A.CF
  local function items()
    local l = {}
    local tm = CF.get("safe_thr", 1)        -- 1 low, 2 centre, 3 ignore
    if tm ~= 3 then
      local v = getValue("thr") or 0
      l[#l + 1] = { tm == 1 and "Throttle LOW" or "Throttle CENTRE", (tm == 1) and v < -980 or math.abs(v) < 60 }
    end
    for k = 1, 4 do
      local sw = CF.get("safe_sw" .. k, 0)
      if sw ~= 0 then l[#l + 1] = { U.swName(sw), getSwitchValue(sw) and true or false } end
    end
    return l
  end
  local function allOk() for _, e in ipairs(items()) do if not e[2] then return false end end; return true end
  if mode == "check" then
    local P = {}
    function P.draw(st, s)
      U.header(s, "SAFETY check")
      local l = items()
      for k, e in ipairs(l) do
        local y = 34 + (k - 1) * 34
        L.rrect(10, y, 430, 30, 6, e[2] and C.MINTD or C.RED)
        L.text(24, y + 5, e[1], C.WHITE)
        L.text(426, y + 5, e[2] and "OK" or "MOVE IT", C.WHITE + RIGHT)
      end
      local ok = allOk()
      if not ok and (not st.beep or getTime() - st.beep > 300) then st.beep = getTime(); A.sfx("warn") end
      U.button(10, 226, 200, 34, ok and "OK - ARM" or "Waiting...", ok and "on" or "dim")
      U.button(330, 226, 110, 34, "Skip", "danger")
    end
    function P.touch(st, ts)
      if L.hit(ts, 10, 222, 200, 42) and allOk() then PL18_SAFE_DONE = true; A.sfx("yes"); return "home" end
      if L.hit(ts, 330, 222, 110, 42) then
        return U.confirm("Skip the SAFETY check?", function() PL18_SAFE_DONE = true; return "home" end)
      end
    end
    function P.key(st, ev)
      if ev == EVT_VIRTUAL_ENTER and allOk() then PL18_SAFE_DONE = true; return "home" end
      if ev == EVT_VIRTUAL_EXIT then return true end   -- cannot leave without a decision
    end
    return P
  end
  local f = {
    { t = "bool", label = "Check after power-on", get = function() return CF.get("safe_on", 0) == 1 end, set = function(b) CF.set("safe_on", b and 1 or 0) end },
    { t = "choice", label = "Throttle must be", list = { "Low", "Centre (boats)", "Not checked" }, get = function() return CF.get("safe_thr", 1) end, set = function(v) CF.set("safe_thr", v) end },
  }
  for k = 1, 4 do
    f[#f + 1] = { t = "sw", label = "Switch " .. k .. " position", get = function() return CF.get("safe_sw" .. k, 0) end, set = function(v) CF.set("safe_sw" .. k, v) end }
  end
  f[#f + 1] = { t = "link", label = "Test the check now", open = function() return A.load("safety", "check") end }
  return U.form({ title = "SAFETY check", fields = f, hint = "Pick the switch positions that must be active, e.g. SA up" })
end
