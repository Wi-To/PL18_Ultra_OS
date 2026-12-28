-- ABS (PL18 manual 11.9): pulsing brake for cars. When throttle is below
-- the brake point, the brake output is pulsed (logical switch timer).
return function(L, U, M, A)
  local CF = A.CF
  local function idx(k) local v = CF.get("abs_" .. k, -1); return v >= 0 and v or nil end
  local ch = M.chOf("THRO") or 1
  local function on() return M.mixFind(ch, "ABS") ~= nil end
  local function enable(b)
    if b and not on() then
      local l1 = M.lsFree(); if not l1 then L.toast("No free logical switch"); return end
      model.setLogicalSwitch(l1, { func = 4, v1 = M.fnSrc("Ele"), v2 = -50, v3 = 0, ["and"] = 0, delay = 0, duration = 0 })
      local l2 = M.lsFree(l1 - 1); if not l2 then M.lsClear(l1); L.toast("No free logical switch"); return end
      model.setLogicalSwitch(l2, { func = 16, v1 = -119, v2 = -119, v3 = 0, ["and"] = M.lsSw(l1), delay = 0, duration = 0 })
      CF.set("abs_l1", l1); CF.set("abs_l2", l2)
      M.mixAdd(ch, { name = "ABS", source = M.src("max"), weight = 0, multiplex = 2, switch = M.lsSw(l2), carryTrim = false })
      L.toast("ABS on")
    elseif (not b) and on() then
      M.mixDel(ch, M.mixFind(ch, "ABS"))
      if idx("l1") then M.lsClear(idx("l1")) end
      if idx("l2") then M.lsClear(idx("l2")) end
      CF.set("abs_l1", -1); CF.set("abs_l2", -1)
    end
  end
  local function ls1() return model.getLogicalSwitch(idx("l1")) end
  local function setLS(i, p)
    local s = model.getLogicalSwitch(i); for k, v in pairs(p) do s[k] = v end
    model.setLogicalSwitch(i, { func = s.func, v1 = s.v1, v2 = s.v2, v3 = s.v3, ["and"] = s["and"], delay = s.delay, duration = s.duration })
  end
  local function fields()
    local list = { { t = "info", label = "Throttle channel", value = function() return U.chName(ch + 1) end },
      { t = "bool", label = "Active", get = on, set = enable } }
    if on() and idx("l1") then
      list[#list + 1] = { t = "num", label = "Brake point", min = -100, max = 0, fmt = U.pctFmt, get = function() return ls1().v2 end, set = function(v) setLS(idx("l1"), { v2 = v }) end }
      list[#list + 1] = { t = "num", label = "Release to", min = -100, max = 100, fmt = U.pctFmt,
        get = function() return model.getMix(ch, M.mixFind(ch, "ABS")).weight end, set = function(v) M.mixUpdate(ch, M.mixFind(ch, "ABS"), { weight = v }) end }
      list[#list + 1] = { t = "choice", label = "Pulse", list = { "Fast", "Medium", "Slow" },
        get = function() local v = model.getLogicalSwitch(idx("l2")).v1; return (v <= -119) and 1 or ((v <= -114) and 2 or 3) end,
        set = function(v) local c = ({ -119, -114, -109 })[v]; setLS(idx("l2"), { v1 = c, v2 = c }) end }
      list[#list + 1] = { t = "sw", label = "Enable switch", get = function() return ls1()["and"] end, set = function(v) setLS(idx("l1"), { ["and"] = v }) end }
    end
    return list
  end
  return U.form({ title = "ABS", fields = fields, hint = "Pulses the brake below the brake point" })
end
