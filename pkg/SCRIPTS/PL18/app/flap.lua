-- Flap (PL18 manual 8.13): flap setting, brake to airfoil, airfoil to
-- elevator, brake flap to elevator
return function(L, U, M, A)
  local F = A.load("feature")
  local function sub(spec) return function() return F(spec) end end
  local function flapRate()
    return { t = "num", label = "Flap travel", min = -100, max = 100, fmt = U.pctFmt,
      get = function() local ch = M.chOf("FLAP"); local i, m = ch and M.mixFind(ch, "FLP"); return m and m.weight or 0 end,
      set = function(v)
        for _, tag in ipairs({ "FLAP", "FLP2" }) do
          for _, ch in ipairs(M.chList(tag)) do local i = M.mixFind(ch, "FLP"); if i then M.mixUpdate(ch, i, { weight = v }) end end
        end
      end }
  end
  local function flapSrc()
    return { t = "src", label = "Flap control",
      get = function() local ch = M.chOf("FLAP"); local i, m = ch and M.mixFind(ch, "FLP"); return m and m.source or 0 end,
      set = function(v)
        for _, tag in ipairs({ "FLAP", "FLP2" }) do
          for _, ch in ipairs(M.chList(tag)) do local i = M.mixFind(ch, "FLP"); if i then M.mixUpdate(ch, i, { source = v }) end end
        end
      end }
  end
  return U.form({ title = "Flap", fields = function()
    local has = #M.chList("FLAP") > 0
    local list = {}
    if has then
      list[#list + 1] = flapSrc(); list[#list + 1] = flapRate()
    else
      list[#list + 1] = { t = "info", label = "No flap channel", value = function() return "Model type > Wing" end }
    end
    list[#list + 1] = { t = "link", label = "Brake to airfoil", value = function() return M.mixFindAny("B>F") and "ON" or "OFF" end,
      open = sub({ title = "Brake to airfoil", slave = "AILE", hint = "Ailerons rise with the brake control",
        lines = { { name = "B>F", tags = { "AILE", "AIL2" }, signs = { 1, -1 }, param = "src", w = "rate" } },
        params = { { key = "src", label = "Brake control", field = "src", def = "ls" }, { key = "rate", label = "Rate", def = 20 } } }) }
    list[#list + 1] = { t = "link", label = "Airfoil to elevator", value = function() return M.mixFindAny("F>E") and "ON" or "OFF" end,
      open = sub({ title = "Airfoil flap to ELE", slave = "ELEV", hint = "Elevator compensation for flaps",
        lines = { { name = "F>E", tags = { "ELEV", "ELE2" }, param = "src", w = "rate" } },
        params = { { key = "src", label = "Flap control", field = "src", def = "s1" }, { key = "rate", label = "Rate", def = 5 } } }) }
    list[#list + 1] = { t = "link", label = "Brake flap to elevator", value = function() return M.mixFindAny("B>E") and "ON" or "OFF" end,
      open = sub({ title = "Brake flap to ELE", slave = "ELEV", hint = "Elevator compensation for brakes",
        lines = { { name = "B>E", tags = { "ELEV", "ELE2" }, param = "src", w = "rate" } },
        params = { { key = "src", label = "Brake control", field = "src", def = "ls" }, { key = "rate", label = "Rate", def = 8 } } }) }
    return list
  end })
end
