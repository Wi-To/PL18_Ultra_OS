-- Swashplate (PL18 manual 9.14) + Swash ring (9.16): EdgeTX heli mixer
return function(L, U, M, A)
  local TYPES = { "H-1 (none)", "HR3 120", "HE3 120X", "H-4 140", "H-3 90" }
  local function g() return model.getSwashRing and model.getSwashRing() or {} end
  local function set(p)
    local s = g()
    for k, v in pairs(p) do s[k] = v end
    model.setSwashRing(s)
  end
  if not model.getSwashRing then
    return U.form({ title = "Swashplate", fields = { { t = "info", label = "Not supported by firmware", value = function() return "" end } } })
  end
  return U.form({ title = "Swashplate", fields = {
    { t = "choice", label = "Swash type", list = TYPES, get = function() return (g().type or 0) + 1 end, set = function(v) set({ type = v - 1 }) end },
    { t = "num", label = "Aileron rate", min = -100, max = 100, fmt = U.pctFmt, get = function() return g().aileronWeight or 0 end, set = function(v) set({ aileronWeight = v }) end },
    { t = "num", label = "Elevator rate", min = -100, max = 100, fmt = U.pctFmt, get = function() return g().elevatorWeight or 0 end, set = function(v) set({ elevatorWeight = v }) end },
    { t = "num", label = "Pitch rate", min = -100, max = 100, fmt = U.pctFmt, get = function() return g().collectiveWeight or 0 end, set = function(v) set({ collectiveWeight = v }) end },
    { t = "num", label = "Swash ring", min = 0, max = 100, fmt = function(v) return v == 0 and "OFF" or (v .. "%") end,
      get = function() return g().value or 0 end, set = function(v) set({ value = v }) end },
    { t = "src", label = "Pitch source", get = function() return g().collectiveSource or 0 end, set = function(v) set({ collectiveSource = v }) end },
  } })
end
