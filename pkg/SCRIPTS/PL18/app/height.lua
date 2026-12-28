-- Prompt height Cg. (PL18 manual 7.13): spoken altitude every N seconds +
-- vario tone (special functions Play value / Vario)
return function(L, U, M, A)
  local S = A.load("sfcore")
  local function altSrc() for _, n in ipairs({ "Alt", "GAlt", "Baro" }) do local id = M.src(n); if id ~= 0 then return id end end; return 0 end
  local function fields()
    local list = {
      { t = "bool", label = "Altitude call-out", get = function() return S.idx("alt") ~= nil end,
        set = function(b) if b then S.ensure("alt", { switch = M.sw("SE", 1), func = 12, param = altSrc(), active = 1, repetition = 10, value = 0, mode = 0 }) else S.clear("alt") end end },
    }
    if S.idx("alt") then
      list[#list + 1] = { t = "src", label = "Altitude sensor", get = function() return S.field("alt", "param") end, set = function(v) S.patch("alt", { param = v }) end }
      list[#list + 1] = { t = "sw", label = "Switch", get = function() return S.field("alt", "switch") end, set = function(v) if v ~= 0 then S.patch("alt", { switch = v }) end end }
      list[#list + 1] = { t = "num", label = "Every", min = 0, max = 60, fmt = function(v) return v == 0 and "once" or (v .. "s") end,
        get = function() return S.field("alt", "repetition") end, set = function(v) S.patch("alt", { repetition = v }) end }
    end
    list[#list + 1] = { t = "bool", label = "Vario tone", get = function() return S.idx("vario") ~= nil end,
      set = function(b) if b then S.ensure("vario", { switch = M.sw("SE", 1), func = 16, param = 0, active = 1, repetition = 0, value = 0, mode = 0 }) else S.clear("vario") end end }
    if S.idx("vario") then
      list[#list + 1] = { t = "sw", label = "Vario switch", get = function() return S.field("vario", "switch") end, set = function(v) if v ~= 0 then S.patch("vario", { switch = v }) end end }
    end
    return list
  end
  return U.form({ title = "Prompt height", fields = fields, hint = "Vario source: MDL > Telemetry > Variometer" })
end
