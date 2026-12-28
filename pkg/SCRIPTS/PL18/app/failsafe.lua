-- Failsafe guide: EdgeTX does not let Lua scripts write the failsafe
-- table, so this page shows the module state (when readable) and the
-- exact steps, plus a quick check of what the receiver will do.
return function(L, U, M, A)
  local function modState(m)
    local ok, md = pcall(model.getModule, m)
    if not ok or not md or (md.Type or 0) == 0 then return "off" end
    if md.failsafeMode == nil then return "on (failsafe: see MDL)" end
    return ({ [0] = "NOT SET", "hold", "custom", "no pulses", "receiver" })[md.failsafeMode] or tostring(md.failsafeMode)
  end
  return U.form({ title = "Failsafe", fields = {
    { t = "info", label = "Internal module", value = function() return modState(0) end },
    { t = "info", label = "External module", value = function() return modState(1) end },
    { t = "head", label = "How to set it (EdgeTX)" },
    { t = "info", label = "1  MDL > Setup > Internal RF > Failsafe", value = function() return "" end },
    { t = "info", label = "2  Custom: move sticks to the safe position", value = function() return "" end },
    { t = "info", label = "3  Throttle: motor OFF (boats: neutral)", value = function() return "" end },
    { t = "info", label = "4  Set > save, then test: switch the radio off", value = function() return "" end },
    { t = "info", label = "ELRS: failsafe is set in the receiver", value = function() return "" end },
  } })
end
