-- Data record (PL18 manual 7.11.3): telemetry logging to SD (/LOGS)
return function(L, U, M, A)
  local S = A.load("sfcore")
  return U.form({ title = "Data record", fields = function()
    local list = { { t = "bool", label = "Record to SD card", get = function() return S.idx("log") ~= nil end,
      set = function(b) if b then S.ensure("log", { switch = S.on(), func = 18, param = 10, active = 1, repetition = 0, value = 0, mode = 0 }) else S.clear("log") end end } }
    if S.idx("log") then
      list[#list + 1] = { t = "sw", label = "Record while", get = function() return S.field("log", "switch") end, set = function(v) if v ~= 0 then S.patch("log", { switch = v }) end end }
      list[#list + 1] = { t = "num", label = "Interval", min = 1, max = 250, fmt = U.secFmt, get = function() return S.field("log", "param") end, set = function(v) S.patch("log", { param = v }) end }
    end
    list[#list + 1] = { t = "info", label = "Files", value = function() return "SD: /LOGS (CSV)" end }
    return list
  end })
end
