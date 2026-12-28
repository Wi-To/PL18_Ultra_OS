-- In-memory EdgeTX model API for the desktop mock (mirrors firmware semantics
-- closely enough to exercise the editors: indices are 0 based, insert/delete
-- shift lines, setCurve validates point counts / ranges, etc.)
local D = { mixes = {}, inputs = {}, curves = {}, ls = {}, fm = {}, out = {}, cf = {}, info = {}, gv = {} }
MOCKDB = D

local SRC = { [0] = "---" }
local SRCIDX = {}
local function addSrc(i, name, field)
  SRC[i] = name
  if field then SRCIDX[field] = i end
end
for i = 1, 32 do addSrc(i, "I" .. i, "input" .. i) end
addSrc(33, "Rud", "rud"); addSrc(34, "Ele", "ele"); addSrc(35, "Thr", "thr"); addSrc(36, "Ail", "ail")
addSrc(37, "S1", "s1"); addSrc(38, "6POS", "6pos"); addSrc(39, "S2", "s2"); addSrc(40, "LS", "ls"); addSrc(41, "RS", "rs")
addSrc(50, "MAX", "max")
local sw = { "SA", "SB", "SC", "SD", "SE", "SF", "SG", "SH" }
for k, n in ipairs(sw) do addSrc(60 + k, n, string.lower(n)) end
for i = 1, 32 do addSrc(100 + i, "CH" .. i, "ch" .. i) end
for i = 1, 4 do addSrc(150 + i, "TR" .. i) end
MOCK_SRCIDX = SRCIDX

-- switches: positive = position, negative = inverted
local SW = {}
local swi = 0
for k, n in ipairs(sw) do
  for _, p in ipairs({ "\226\134\145", "-", "\226\134\147" }) do swi = swi + 1; SW[swi] = n .. p end
end
for i = 1, 64 do swi = swi + 1; SW[swi] = "L" .. i end
local SWMAX = swi

function sources()
  local i = -1
  return function()
    repeat i = i + 1 until i > 200 or SRC[i]
    if i > 200 then return nil end
    return i, SRC[i]
  end
end
function switches()
  local i = -SWMAX - 1
  return function()
    i = i + 1
    if i == 0 then i = 1 end
    if i > SWMAX then return nil end
    if i < 0 then return i, "!" .. SW[-i] end
    return i, SW[i]
  end
end
function getSourceName(i) return SRC[i] end
function getSwitchName(i)
  if i == 0 then return "---" end
  if i < 0 then return SW[-i] and ("!" .. SW[-i]) end
  return SW[i]
end
function getSwitchIndex(n) for i = 1, SWMAX do if SW[i] == n then return i end end end
function getStickMode() return 2 end
function dir(p)
  local l = { "plane.png", "glider.png", "splash.png" }
  if p and string.find(p, "^/SCRIPTS/PL18/cfg") then
    l = {}
    local t = MOCK_LISTDIR(MOCK_CFGDIR)
    for i = 1, #t do l[i] = t[i] end
  elseif p and string.find(p, "^/LOGS") then
    l = {}
    local t = MOCK_LISTDIR(MOCK_CFGDIR .. "/LOGS")
    for i = 1, #t do l[i] = t[i] end
  end
  local i = 0
  return function() i = i + 1; return l[i] end
end

local function clone(t) local r = {}; for k, v in pairs(t) do r[k] = v end; return r end

local function chlist(store, ch) store[ch] = store[ch] or {}; return store[ch] end

model.getMixesCount = function(ch) return #chlist(D.mixes, ch) end
model.getMix = function(ch, i) local l = chlist(D.mixes, ch); return l[i + 1] and clone(l[i + 1]) or nil end
model.insertMix = function(ch, i, t)
  local l = chlist(D.mixes, ch)
  local m = { name = "", source = 0, weight = 100, offset = 0, switch = 0, curveType = 0, curveValue = 0, multiplex = 0,
              flightModes = 0, carryTrim = true, mixWarn = 0, delayPrec = 0, delayUp = 0, delayDown = 0, speedPrec = 0,
              speedUp = 0, speedDown = 0 }
  for k, v in pairs(t) do
    if k ~= "carryTrim" and type(v) ~= "string" and math.type(v) ~= "integer" then error("insertMix: non-integer " .. k) end
    m[k] = v
  end
  if #m.name > 6 then m.name = string.sub(m.name, 1, 6) end
  table.insert(l, i + 1, m)
end
model.deleteMix = function(ch, i) table.remove(chlist(D.mixes, ch), i + 1) end

model.getInputsCount = function(i) return #chlist(D.inputs, i) end
model.getInput = function(i, l) local t = chlist(D.inputs, i); return t[l + 1] and clone(t[l + 1]) or nil end
model.insertInput = function(i, l, t)
  local e = { name = "", inputName = "", source = 0, weight = 100, offset = 0, switch = 0, curveType = 1, curveValue = 0,
              side = 3, trimSource = 0, flightModes = 0, scale = 0 }
  for k, v in pairs(t) do e[k] = v end
  table.insert(chlist(D.inputs, i), l + 1, e)
  -- inputName is per input
  for _, x in ipairs(D.inputs[i]) do x.inputName = e.inputName end
end
model.deleteInput = function(i, l) table.remove(chlist(D.inputs, i), l + 1) end

model.getCurve = function(i)
  if i < 0 or i > 31 then return nil end
  local c = D.curves[i] or { name = "", type = 0, smooth = false, points = 5, y = { 0, 0, 0, 0, 0 } }
  local r = clone(c); r.y = clone(c.y); if c.x then r.x = clone(c.x) end
  return r
end
model.setCurve = function(i, t)
  local n = #t.y
  if n < 2 or n > 17 then return 1 end
  for k = 1, n do
    if math.type(t.y[k]) ~= "integer" then error("setCurve: y not integer") end
    if t.y[k] < -100 or t.y[k] > 100 then return 6 end
  end
  D.curves[i] = { name = t.name or "", type = t.type or 0, smooth = t.smooth and true or false, points = n, y = clone(t.y),
                  x = t.x and clone(t.x) or nil }
  return 0
end

model.getLogicalSwitch = function(i)
  local s = D.ls[i] or { func = 0, v1 = 0, v2 = 0, v3 = 0, ["and"] = 0, delay = 0, duration = 0, state = false, persistent = false }
  return clone(s)
end
model.setLogicalSwitch = function(i, t)
  local s = { func = 0, v1 = 0, v2 = 0, v3 = 0, ["and"] = 0, delay = 0, duration = 0 }
  for k, v in pairs(t) do s[k] = v end
  D.ls[i] = s
end

model.getFlightMode = function(i)
  local f = D.fm[i] or { name = (i == 0) and "Normal" or "", switch = 0, fadeIn = 0, fadeOut = 0 }
  return clone(f)
end
model.setFlightMode = function(i, t)
  local f = model.getFlightMode(i)
  for k, v in pairs(t) do f[k] = v end
  D.fm[i] = f
  return 0
end

local DEFNAMES = { "AILE", "ELEV", "THRO", "RUDD" }
model.getOutput = function(i)
  local o = D.out[i] or { name = DEFNAMES[i + 1] or "", min = -1000, max = 1000, offset = 0, ppmCenter = 0, symetrical = 0, revert = 0 }
  return clone(o)
end
model.setOutput = function(i, t)
  for k, v in pairs(t) do if type(v) == "number" and math.type(v) ~= "integer" then error("setOutput non-int " .. k) end end
  D.out[i] = clone(t)
end

model.getCustomFunction = function(i)
  return clone(D.cf[i] or { switch = 0, func = 0, value = 0, mode = 0, param = 0, active = 0, repetition = 0 })
end
model.setCustomFunction = function(i, t) D.cf[i] = clone(t) end

local info = model.getInfo
model.setInfo = function(t) for k, v in pairs(t) do D.info[k] = v end end
model.getInfo = function()
  local r = info()
  for k, v in pairs(D.info) do r[k] = v end
  return r
end
model.resetSensor = function(i) D.resetSensor = i end
model.deleteSensor = function(i) D.deleteSensor = i end

-- default AETR model like the bundled template
local names = { "Ail", "Ele", "Thr", "Rud" }
local stick = { 36, 34, 35, 33 }
for i = 0, 3 do
  model.insertInput(i, 0, { inputName = names[i + 1], source = stick[i + 1], weight = 100 })
  model.insertMix(i, 0, { source = i + 1, weight = 100 })
end

local gfi = getFieldInfo
function getFieldInfo(n)
  local r = gfi(n)
  if r then return r end
  local i = SRCIDX[n]
  if i then return { id = i, name = n, desc = n } end
  return nil
end

-- EdgeTX-style io (io.read(file, n), io.write(file, ...)) rooted in MOCK_CFGDIR
local rio = io
io_popen = rio.popen
io = {
  open = function(p, mode)
    local fp = MOCK_CFGDIR .. string.gsub(p, "^/SCRIPTS/PL18/cfg", "")
    return rio.open(fp, string.gsub((mode or "r"), "b", ""))
  end,
  read = function(f, n) return f:read(n) end,
  write = function(f, ...) return f:write(...) end,
  close = function(f) return f:close() end,
}

-- swash ring
D.swash = { type = 0, value = 0, collectiveSource = 0, aileronSource = 0, elevatorSource = 0,
            collectiveWeight = 0, aileronWeight = 0, elevatorWeight = 0 }
model.getSwashRing = function() return clone(D.swash) end
model.setSwashRing = function(t) for k, v in pairs(t) do D.swash[k] = v end end
addSrc(160, "CYC1", "cyc1"); addSrc(161, "CYC2", "cyc2"); addSrc(162, "CYC3", "cyc3")
addSrc(170, "RxBt", "RxBt"); addSrc(171, "Capa", "Capa"); addSrc(172, "Alt", "Alt"); addSrc(173, "RQly", "RQly")
swi = SWMAX + 1; SW[swi] = "ON"; SWMAX = swi

function model.getGlobalVariable(i, fm) return (D.gv[i] or {})[fm] or 0 end
function model.setGlobalVariable(i, fm, v)
  assert(math.type(i) == "integer" and math.type(fm) == "integer" and math.type(v) == "integer", "setGlobalVariable needs integers")
  assert(v >= -1024 and v <= 1025 + 8, "GV out of range")
  D.gv[i] = D.gv[i] or {}; D.gv[i][fm] = v
end

