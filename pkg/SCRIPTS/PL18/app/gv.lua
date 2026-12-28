-- Global variables GV1..GV9: value per condition (flight mode) and the
-- knobs (DIGI S1 / S2) that adjust them in flight via special functions.
return function(L, U, M, A)
  local CF = A.CF
  local function curFm() local ok, fm = pcall(getFlightMode); return ok and fm or 0 end
  local function digiForm()
    local SF = A.load("sfcore")
    local KN = { { "s1", "Knob S1" }, { "s2", "Knob S2" }, { "ls", "Slider LS" }, { "rs", "Slider RS" } }
    local f = {}
    for _, k in ipairs(KN) do
      local key = "digi_" .. k[1]
      f[#f + 1] = { t = "choice", label = k[2] .. " adjusts", list = { "--", "GV1", "GV2", "GV3", "GV4", "GV5", "GV6", "GV7", "GV8", "GV9" },
        get = function() return CF.get(key, 0) + 1 end,
        set = function(v)
          CF.set(key, v - 1)
          if v == 1 then SF.clear(key) else
            -- special function "Adjust GV" from the knob source
            SF.ensure(key, { switch = SF.on(), func = 5, param = v - 2, mode = 1, value = M.src(k[1]), active = 1, repetition = 0 })
          end
        end }
    end
    return U.form({ title = "DIGI knobs", fields = f, hint = "The knob sets the GV live (special function Adjust GV)" })
  end
  return U.form({ title = "Global variables", fields = function()
    local fm = curFm()
    local f = { { t = "info", label = "Condition", value = function() return tostring(fm) end } }
    for i = 0, 8 do
      f[#f + 1] = { t = "num", label = "GV" .. (i + 1), min = -1024, max = 1024, default = 0,
        get = function() return model.getGlobalVariable(i, fm) or 0 end,
        set = function(v) model.setGlobalVariable(i, fm, math.floor(v)) end }
    end
    f[#f + 1] = { t = "link", label = "DIGI knobs (S1 / S2 / LS / RS)", open = digiForm }
    return f
  end })
end
