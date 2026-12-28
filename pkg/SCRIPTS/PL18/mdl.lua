---------------------------------------------------------------------------
-- PL18 Ultra UI  -  model data helpers on top of the EdgeTX model.* API
---------------------------------------------------------------------------
local M = {}
local max, min = math.max, math.min

local function copy(t)
  local r = {}
  for k, v in pairs(t) do r[k] = v end
  return r
end
M.copy = copy

-- ------------------------------------------------------------------ mixes
function M.mixCount(ch) return model.getMixesCount(ch) or 0 end

function M.mixes(ch)
  local list = {}
  for i = 0, M.mixCount(ch) - 1 do list[#list + 1] = model.getMix(ch, i) end
  return list
end

-- rewrite one mix line with changed fields
function M.mixUpdate(ch, i, patch)
  local m = model.getMix(ch, i)
  if not m then return end
  for k, v in pairs(patch) do m[k] = v end
  model.deleteMix(ch, i)
  model.insertMix(ch, i, m)
end

function M.mixAdd(ch, tbl, pos)
  local n = M.mixCount(ch)
  local m = { name = "", source = 0, weight = 100, offset = 0, switch = 0, curveType = 0, curveValue = 0,
              multiplex = 0, flightModes = 0, carryTrim = true, mixWarn = 0, delayUp = 0, delayDown = 0,
              speedUp = 0, speedDown = 0 }
  for k, v in pairs(tbl or {}) do m[k] = v end
  model.insertMix(ch, pos or n, m)
  return pos or n
end

function M.mixDel(ch, i) model.deleteMix(ch, i) end

function M.mixMove(ch, i, d)
  local j = i + d
  if j < 0 or j >= M.mixCount(ch) then return i end
  local m = model.getMix(ch, i)
  model.deleteMix(ch, i)
  model.insertMix(ch, j, m)
  return j
end

function M.mixFind(ch, name)
  for i = 0, M.mixCount(ch) - 1 do
    local m = model.getMix(ch, i)
    if m and m.name == name then return i, m end
  end
  return nil
end

-- find mix by name in any channel
function M.mixFindAny(name)
  for ch = 0, 31 do
    local i, m = M.mixFind(ch, name)
    if i then return ch, i, m end
  end
  return nil
end

-- ------------------------------------------------------------------ inputs
function M.inCount(i) return model.getInputsCount(i) or 0 end

function M.inUpdate(inp, line, patch)
  local e = model.getInput(inp, line)
  if not e then return end
  for k, v in pairs(patch) do e[k] = v end
  model.deleteInput(inp, line)
  model.insertInput(inp, line, e)
end

function M.inAdd(inp, tbl)
  local n = M.inCount(inp)
  local base = (n > 0) and model.getInput(inp, n - 1) or {}
  local e = { name = "", inputName = base.inputName or "", source = base.source or 0, weight = 100, offset = 0,
              switch = 0, curveType = 1, curveValue = 0, side = 3, trimSource = 0, flightModes = 0, scale = 0 }
  for k, v in pairs(tbl or {}) do e[k] = v end
  model.insertInput(inp, n, e)
  return n
end

-- ------------------------------------------------------------------ curves
function M.curve(i) return model.getCurve(i) end

function M.curveUsed(i)
  local c = model.getCurve(i)
  if not c then return false end
  if c.name and c.name ~= "" then return true end
  if c.points ~= 5 or c.type ~= 0 then return true end
  for k = 1, #(c.y or {}) do if c.y[k] ~= 0 then return true end end
  return false
end

function M.curveFree()
  for i = 0, 31 do if not M.curveUsed(i) then return i end end
  return nil
end

-- write a standard (equally spaced) curve; y = {...} values -100..100
function M.curveSetY(i, y, name, smooth)
  local t = { type = 0, smooth = smooth and true or false, y = y, name = name or "" }
  return model.setCurve(i, t)
end

function M.linearY(n)
  local y = {}
  for k = 1, n do y[k] = math.floor(-100 + 200 * (k - 1) / (n - 1) + 0.5) end
  return y
end

-- ------------------------------------------------------------------ outputs
function M.outSet(i, patch)
  local o = model.getOutput(i)
  if not o then return end
  for k, v in pairs(patch) do o[k] = v end
  model.setOutput(i, o)
end

-- --------------------------------------------------------- special funcs
function M.cfFind(pred)
  for i = 0, 63 do
    local f = model.getCustomFunction(i)
    if f and pred(f, i) then return i, f end
  end
  return nil
end

function M.cfFree()
  return M.cfFind(function(f) return (f.switch or 0) == 0 end)
end

-- ------------------------------------------------------------- utilities
-- source indices via the Lua field names (stable across firmware versions)
function M.src(name)
  local fi = getFieldInfo(name)
  return fi and fi.id or 0
end
function M.inputSrc(i) return M.src("input" .. (i + 1)) end   -- i 0 based
function M.chSrc(i) return M.src("ch" .. (i + 1)) end

-- throttle channel: first channel whose first mix uses the Thr input or
-- the throttle stick; defaults to CH3 (index 2)
function M.thrChannel()
  local thrStick = M.src("thr")
  for ch = 0, 15 do
    local m = model.getMix(ch, 0)
    if m then
      local n = getSourceName(m.source) or ""
      if string.find(n, "Thr") or m.source == thrStick then return ch end
    end
  end
  return 2
end

-- input index (0 based) whose name matches ("Ail", "Ele", "Thr", "Rud")
function M.inputFor(stick)
  for i = 0, 31 do
    local e = model.getInput(i, 0)
    if e and e.inputName == stick then return i end
  end
  return nil
end

-- --------------------------------------------- channel function registry
-- PL18 assigns a function to every channel. Here the channel's EdgeTX
-- output name is the registry (AILE, AIL2, FLAP, FLP2, ELEV, ELE2, RUDD,
-- RUD2, THRO, THR2-4, NEED, ATTI, SPLR, GEAR, PITC, GYRO, GOVR, STER, TRKL,
-- TRKR ...), visible in EdgeTX too.
M.DEFAULT_CH = { AILE = 0, ELEV = 1, THRO = 2, RUDD = 3 }
function M.chOf(tag)
  for i = 0, 17 do
    local o = model.getOutput(i)
    if o and o.name == tag then return i end
  end
  return M.DEFAULT_CH[tag]
end
function M.chList(prefix)
  local r = {}
  for i = 0, 17 do
    local o = model.getOutput(i)
    if o and o.name and string.sub(o.name, 1, #prefix) == prefix then r[#r + 1] = i end
  end
  return r
end
function M.setChName(i, name) M.outSet(i, { name = name }) end

-- source of a primary stick function: its input if present, else stick
local STICK = { Ail = "ail", Ele = "ele", Thr = "thr", Rud = "rud", Pit = "thr" }
function M.fnSrc(fn)
  local i = M.inputFor(fn)
  if i then return M.inputSrc(i) end
  return M.src(STICK[fn] or string.lower(fn))
end

-- switch index by name, e.g. M.sw("SA", -1|0|1)  (up / mid / down)
function M.sw(name, pos)
  if not getSwitchIndex then return 0 end
  local suffix = (pos == -1) and "\226\134\145" or ((pos == 1) and "\226\134\147" or "-")
  return getSwitchIndex(name .. suffix) or getSwitchIndex(name) or 0
end
function M.lsSw(i) return getSwitchIndex and getSwitchIndex("L" .. (i + 1)) or 0 end

-- logical switches / special functions owned by PL18 features
function M.lsFree(from)
  for i = from or 61, 0, -1 do
    local s = model.getLogicalSwitch(i)
    if s and (s.func or 0) == 0 then return i end
  end
  return nil
end
function M.lsClear(i)
  model.setLogicalSwitch(i, { func = 0, v1 = 0, v2 = 0, v3 = 0, ["and"] = 0, delay = 0, duration = 0 })
end
function M.cfClear(i)
  model.setCustomFunction(i, { switch = 0, func = 0, value = 0, mode = 0, param = 0, active = 0, repetition = 0 })
end

-- remove every mix line with one of the given names (all channels)
function M.mixPurge(names)
  for ch = 0, 31 do
    for i = M.mixCount(ch) - 1, 0, -1 do
      local m = model.getMix(ch, i)
      if m and names[m.name] then model.deleteMix(ch, i) end
    end
  end
end

-- ------------------------------------------------------------------ channel test
-- PL18 7.1.2: every channel slowly sweeps its full travel.  EdgeTX Lua cannot
-- write outputs directly, so a last mix line "CHT" (REPLACE, source GV9, no
-- trim) is put on each channel and the script drives GV9.  GV9 values of all
-- flight modes are saved and restored; leftovers after a power cut are
-- removed by M.chtCleanup() (called by the menu and the main widget).
M.CHT_GV = 8
local function cfgMod()
  if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
  return PL18CFG
end
function M.chtSet(v)
  v = math.floor(v + 0.5)
  if v > 1024 then v = 1024 elseif v < -1024 then v = -1024 end
  for fm = 0, 8 do model.setGlobalVariable(M.CHT_GV, fm, v) end
end
function M.chtStart(nch)
  local src = M.src("gv9")
  if src == 0 then return false, "GV9 source not found" end
  local saved = {}
  for fm = 0, 8 do saved[#saved + 1] = tostring(model.getGlobalVariable(M.CHT_GV, fm) or 0) end
  cfgMod().set("cht_gv", table.concat(saved, ","))
  cfgMod().set("cht", 1)
  M.chtSet(0)
  local n = 0
  for ch = 0, (nch or 16) - 1 do
    if not M.mixFind(ch, "CHT") then
      M.mixAdd(ch, { name = "CHT", source = src, weight = 100, multiplex = 2, carryTrim = false })
      if M.mixFind(ch, "CHT") then n = n + 1 end
    else n = n + 1 end
  end
  PL18_CHT_ALIVE = getTime()
  return n > 0, n
end
function M.chtStop()
  M.mixPurge({ CHT = true })
  local saved = tostring(cfgMod().get("cht_gv", "") or "")
  local fm = 0
  for v in string.gmatch(saved, "[-%d]+") do
    if fm <= 8 then model.setGlobalVariable(M.CHT_GV, fm, math.tointeger(tonumber(v)) or 0) end
    fm = fm + 1
  end
  if fm == 0 then M.chtSet(0) end
  cfgMod().set("cht", 0)
  PL18_CHT_ALIVE = nil
end
-- remove a test that is no longer driven (script closed, power cut)
function M.chtCleanup()
  if PL18_CHT_ALIVE and getTime() - PL18_CHT_ALIVE < 100 then return false end
  if tonumber(cfgMod().get("cht", 0)) == 1 or M.mixFindAny("CHT") then M.chtStop(); return true end
  return false
end

return M
