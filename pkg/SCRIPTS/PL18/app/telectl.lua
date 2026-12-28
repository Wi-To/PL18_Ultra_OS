-- Telemetry control (PL18 manual 8.22): when a sensor crosses a threshold,
-- drive a channel to a set value (e.g. lights, beeper, safety)
return function(L, U, M, A)
  local CF = A.CF
  local AC = A.load("alarmcore")
  local function rule(k)
    local key = "tc" .. k
    local function chn() return CF.get(key .. "_ch", 5) end
    local function lsIdx() local v = CF.get(key .. "_ls", -1); return v >= 0 and v or nil end
    local function mixSync()
      -- remove old line, add replace-mix "TCk" on the channel driven by the LS
      M.mixPurge({ ["TC" .. k] = true })
      local l = lsIdx()
      if l and (model.getLogicalSwitch(l).func or 0) ~= 0 then
        M.mixAdd(chn(), { name = "TC" .. k, source = M.src("max"), weight = CF.get(key .. "_val", 100), multiplex = 2, switch = M.lsSw(l), carryTrim = false })
      end
    end
    local spec = { key = key, title = "Telemetry ctrl " .. k, sensors = { "RxBt", "Alt" }, op = 1, thr = 0, sound = 1, rep = 0,
      hint = "Sensor condition sets the channel", activeLabel = "Rule active" }
    spec.onChange = mixSync
    spec.info = {
      { t = "choice", label = "Output channel", list = { "CH1", "CH2", "CH3", "CH4", "CH5", "CH6", "CH7", "CH8", "CH9", "CH10", "CH11", "CH12" },
        get = function() return chn() + 1 end, set = function(v) M.mixPurge({ ["TC" .. k] = true }); CF.set(key .. "_ch", v - 1); mixSync() end },
      { t = "num", label = "Output value", min = -100, max = 100, fmt = U.pctFmt, get = function() return CF.get(key .. "_val", 100) end,
        set = function(v) CF.set(key .. "_val", v); mixSync() end },
    }
    return AC(spec)
  end
  local fields = {}
  for k = 1, 4 do
    fields[k] = { t = "link", label = "Rule " .. k, value = function()
      local l = CF.get("tc" .. k .. "_ls", -1)
      return l >= 0 and ("CH" .. (CF.get("tc" .. k .. "_ch", 5) + 1) .. " via L" .. (l + 1)) or "OFF" end,
      open = function() return rule(k) end }
  end
  return U.form({ title = "Telemetry control", fields = fields })
end
