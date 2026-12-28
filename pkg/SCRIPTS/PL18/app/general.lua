-- General (PL18 manual 14.1): radio information
return function(L, U, M, A)
  local function f(label, fn) return { t = "info", label = label, value = fn } end
  local gs = getGeneralSettings() or {}
  return U.form({ title = "General", boxX = 240, boxW = 200, fields = {
    f("Stick mode", function() return getStickMode and ("Mode " .. getStickMode()) or "see SYS > Hardware" end),
    f("TX battery", function() return string.format("%.1fV", getValue("tx-voltage") or 0) end),
    f("Battery range", function() return string.format("%.1f - %.1fV", gs.battMin or 0, gs.battMax or 0) end),
    f("Battery warning", function() return string.format("%.1fV", gs.battWarn or 0) end),
    f("Units", function() return (gs.imperial and gs.imperial ~= 0) and "Imperial" or "Metric" end),
    f("Theme", function() return "SYS > Themes > PL18 Ultra" end),
  } })
end
