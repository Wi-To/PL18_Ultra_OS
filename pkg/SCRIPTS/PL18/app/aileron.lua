-- Aileron (PL18 8.12): differential, aileron elevator, camber flap, brake
-- flap, aileron to elevator, aileron to rudder
return function(L, U, M, A)
  local F = A.load("feature")
  local function st(n) return function() return (M.mixFindAny(n .. "+") or M.mixFindAny(n)) and "ON" or "OFF" end end
  local function ud(title, name, tags, signs, src, slave, def)
    return function() return F({ title = title, master = src, slave = slave,
      lines = { { name = name, tags = tags, signs = signs, src = src, w = "rate", ud = true } },
      params = { { key = "rate", def = def, ud = true } } }) end
  end
  local function diff()
    local fields = { { t = "head", label = "Function             Low / High" } }
    for _, tag in ipairs({ "AILE", "AIL2" }) do
      for _, ch in ipairs(M.chList(tag)) do
        fields[#fields + 1] = { t = "pair", label = tag,
          a = { t = "num", label = tag .. " low", min = 0, max = 150, fmt = U.pctFmt, get = function() return math.floor(-model.getOutput(ch).min / 10) end, set = function(v) M.outSet(ch, { min = -v * 10 }) end },
          b = { t = "num", label = tag .. " high", min = 0, max = 150, fmt = U.pctFmt, get = function() return math.floor(model.getOutput(ch).max / 10) end, set = function(v) M.outSet(ch, { max = v * 10 }) end } }
      end
    end
    if #fields == 1 then fields[2] = { t = "info", label = "Needs 2 aileron servos", value = function() return "Model type > Wing" end } end
    return U.form({ title = "Aileron differential", fields = fields, boxX = 230, boxW = 210, hint = "Lower the down-going travel for differential" })
  end
  return U.form({ title = "Aileron", fields = {
    { t = "link", label = "Aileron differential", open = diff },
    { t = "link", label = "Aileron to elevator", value = st("A>E"), open = ud("Aile. to elev.", "A>E", { "ELEV", "ELE2" }, nil, "Ail", "ELEV", 10) },
    { t = "link", label = "Aileron to rudder", value = st("A>R"), open = ud("Aile. to rudd.", "A>R", { "RUDD", "RUD2" }, nil, "Ail", "RUDD", 25) },
    { t = "link", label = "Aileron camber flap", value = st("A>F"), open = ud("Aileron camber flap", "A>F", { "FLAP", "FLP2" }, { 1, -1 }, "Ail", "FLAP", 50) },
    { t = "link", label = "Aileron brake flap", value = function() return M.mixFindAny("A>B") and "ON" or "OFF" end, open = function()
        return F({ title = "Aileron brake flap", slave = "AILE", hint = "Ailerons droop with the flap control",
          lines = { { name = "A>B", tags = { "AILE", "AIL2" }, signs = { 1, -1 }, param = "src", w = "rate" } },
          params = { { key = "src", label = "Flap control", field = "src", def = "s1" }, { key = "rate", label = "Rate", def = 30 } } }) end },
  }, boxX = 340, boxW = 100 })
end
