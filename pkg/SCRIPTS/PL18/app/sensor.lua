-- Sensor (PL18 manual 7.11): telemetry sensor list, reset / delete
return function(L, U, M, A)
  local C = L.C
  local function valueOf(sn)
    local v = getValue(sn.name)
    if type(v) == "string" then return v end
    if type(v) ~= "number" then return "--" end
    local t = (sn.prec and sn.prec > 0) and L.num(v, sn.prec) or L.num(v, 0)
    local u = L.UNITS[sn.unit or 0]
    return u and (t .. " " .. u) or t
  end
  local function sensorPage(i)
    return U.form({ title = "Sensor", fields = function()
      local sn = model.getSensor(i) or {}
      return {
        { t = "info", label = "Name", value = function() return sn.name or "" end },
        { t = "info", label = "Value", value = function() return valueOf(sn) end },
        { t = "info", label = "Id / instance", value = function() return (sn.id or "-") .. " / " .. (sn.instance or "-") end },
        { t = "act", label = "Reset value / min / max", btn = "Reset", run = function() model.resetSensor(i); L.toast("Sensor reset") end },
        { t = "act", label = "Delete sensor", btn = "Delete", style = "danger", confirm = true,
          run = function() model.deleteSensor(i); L.toast("Sensor deleted"); return "back" end },
      }
    end })
  end
  local function fields()
    local list = {}
    for i = 0, 59 do
      local sn = model.getSensor(i)
      if sn and sn.name and sn.name ~= "" then
        list[#list + 1] = { t = "link", label = sn.name, value = function() return valueOf(sn) end,
          open = function() return sensorPage(i) end }
      end
    end
    return list
  end
  return U.form({ title = "Sensor", fields = fields, boxX = 260, boxW = 200,
    empty = "No sensors - EdgeTX: MDL > Telemetry > Discover",
    buttons = { { "Reset all", function()
      for i = 0, 59 do local sn = model.getSensor(i); if sn and sn.name ~= "" then model.resetSensor(i) end end
      L.toast("All sensors reset"); return true end } } })
end
