-- Servo setup per channel: PPM centre (us), symmetric limits, output curve,
-- name; plus the servo-monitor unit (% or us).
return function(L, U, M, A)
  local CF = A.CF
  local function chForm(i)
    local function o() return model.getOutput(i) or {} end
    local CV = { "--" }
    for k = 1, 32 do CV[#CV + 1] = "CV" .. k end
    return U.form({ title = U.chName(i + 1), fields = {
      { t = "text", label = "Name", max = 6, get = function() return o().name or "" end, set = function(v) M.outSet(i, { name = v }) end },
      { t = "num", label = "PPM centre", min = -500, max = 500, default = 0, fmt = function(v) return (1500 + v) .. " us" end,
        get = function() return o().ppmCenter or 0 end, set = function(v) M.outSet(i, { ppmCenter = v }) end },
      { t = "bool", label = "Symmetric limits", get = function() return (o().symetrical or 0) ~= 0 end, set = function(b) M.outSet(i, { symetrical = b and 1 or 0 }) end },
      { t = "choice", label = "Output curve", list = CV, get = function() local c = o().curve; return (c and c >= 0) and (c + 2) or 1 end,
        set = function(v) M.outSet(i, { curve = v - 2 }) end },
      { t = "bool", label = "Reverse", get = function() return (o().revert or 0) == 1 end, set = function(b) M.outSet(i, { revert = b and 1 or 0 }) end },
    }, hint = "PPM centre moves the neutral pulse (e.g. 1520 us servos)" })
  end
  return U.form({ title = "Servo setup", fields = function()
    local f = {
      { t = "choice", label = "Servo monitor unit", list = { "%", "us (PWM)" }, get = function() return CF.gget("us", "0") == "1" and 2 or 1 end,
        set = function(v) CF.gset("us", v == 2 and "1" or "0") end },
    }
    for i = 0, 15 do
      f[#f + 1] = { t = "link", label = U.chName(i + 1), value = function()
        local oo = model.getOutput(i) or {}
        return (1500 + (oo.ppmCenter or 0)) .. "us" .. ((oo.curve and oo.curve >= 0) and (" CV" .. (oo.curve + 1)) or "")
      end, open = function() return chForm(i) end }
    end
    return f
  end })
end
