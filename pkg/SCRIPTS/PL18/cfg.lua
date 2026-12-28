---------------------------------------------------------------------------
-- PL18 Ultra UI  -  per-model settings stored on the SD card
-- (/SCRIPTS/PL18/cfg/<model file>.txt, simple key=value lines)
---------------------------------------------------------------------------
local CF = { cache = nil, path = nil }

-- read a whole file (io.read returns at most the requested size per call)
local function readAll(f)
  local parts = {}
  for _ = 1, 64 do
    local s = io.read(f, 1024)
    if not s or #s == 0 then break end
    parts[#parts + 1] = s
  end
  return table.concat(parts)
end
CF.readAll = readAll

local function path()
  local info = model.getInfo() or {}
  local f = info.filename or info.name or "model"
  f = string.gsub(f, "%.yml$", "")
  f = string.gsub(f, "[^%w_%-]", "_")
  return "/SCRIPTS/PL18/cfg/" .. f .. ".txt"
end

function CF.load()
  local p = path()
  if CF.path == p and CF.cache then return CF.cache end
  local t = {}
  local f = io.open(p, "r")
  if f then
    local data = readAll(f)
    io.close(f)
    for k, v in string.gmatch(data, "([%w_]+)=([^\n]*)") do t[k] = v end
  end
  CF.cache, CF.path = t, p
  return t
end

function CF.get(k, def)
  local v = CF.load()[k]
  if v == nil or v == "" then return def end
  if type(def) == "number" then return tonumber(v) or def end
  return v
end

function CF.set(k, v)
  local t = CF.load()
  t[k] = (v ~= nil) and tostring(v) or nil
  local f = io.open(CF.path, "w")
  if not f then return false end
  local keys = {}
  for kk in pairs(t) do keys[#keys + 1] = kk end
  table.sort(keys)
  for i = 1, #keys do io.write(f, keys[i] .. "=" .. t[keys[i]] .. "\n") end
  io.close(f)
  return true
end

-- radio-wide settings (custom menu etc.)
local G = nil
local GP = "/SCRIPTS/PL18/cfg/_radio.txt"
function CF.gget(k, def)
  if not G then
    G = {}
    local f = io.open(GP, "r")
    if f then
      local data = readAll(f)
      io.close(f)
      for kk, v in string.gmatch(data, "([%w_]+)=([^\n]*)") do G[kk] = v end
    end
  end
  local v = G[k]
  if v == nil or v == "" then return def end
  return v
end
function CF.gset(k, v)
  CF.gget(k)
  G[k] = v
  local f = io.open(GP, "w")
  if not f then return false end
  for kk, vv in pairs(G) do io.write(f, kk .. "=" .. vv .. "\n") end
  io.close(f)
  return true
end

return CF
