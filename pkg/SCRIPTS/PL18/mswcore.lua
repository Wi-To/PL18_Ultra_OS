---------------------------------------------------------------------------
-- PL18 Ultra OS  -  MultiSwitch 8..16 core (global PL18MSW)
-- Functions F01..F16 drive channels through a last mix line "MSW"
-- (REPLACE, source MAX, weight +-100, slow up/down) or one coded channel
-- "MSWC" (each function = its own window of the stick range).
-- * latch / momentary, hardware switch per function, interlock groups G1..G4
-- * scenes S1..S6 with start-up cascade (one function every N x 0.1 s)
-- * COLREG / Morse signal generator keying one function (+ radio tone)
-- The state of every function is read back from its mix line, so it
-- survives a power cycle.  Driven from the main widget and the menu.
---------------------------------------------------------------------------
local S = { MAX = 16 }
local floor, max, min = math.floor, math.max, math.min

local function CF()
  if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
  return PL18CFG
end
local function MD()
  if not PL18MDL then PL18MDL = loadScript("/SCRIPTS/PL18/mdl.lua")() end
  return PL18MDL
end

local SCENE_NAMES = { "Day", "Night", "Harbour", "Action", "Alarm", "All off" }
-- COLREG / Morse: "." short blast, "-" prolonged blast (4 dots), gaps 1 dot
S.SIGNALS = {
  { "1 short", ".", "Turning to starboard" },
  { "2 short", "..", "Turning to port" },
  { "3 short", "...", "Engines astern" },
  { "1 long", "-", "Warning / fog / bend" },
  { "SOS", "...---...", "Distress (Morse)" },
}

local function split(s)
  local t = {}
  for v in string.gmatch((s or "") .. "|", "([^|]*)|") do t[#t + 1] = v end
  return t
end

-- ---------------------------------------------------------------- config
function S.load(force)
  local cf = CF()
  local p = cf.load() and cf.path
  if S.path == p and not force then return end
  S.path = p
  S.on = cf.get("msw_on", 0) == 1
  S.n = cf.get("msw_n", 8)
  S.out = cf.get("msw_out", 1)            -- 1 direct, 2 coded, 3 both
  S.cch = cf.get("msw_cch", 16)           -- coded channel (1..16)
  S.dot = cf.get("msw_dot", 6)            -- signal dot length, 0.1 s
  S.sigf = cf.get("msw_sigf", 4)          -- function keyed by signals
  S.tone = cf.get("msw_tone", 1) == 1
  S.items, S.state, S.last = {}, {}, {}
  for i = 1, S.MAX do
    local t = split(cf.get("msw" .. i, ""))
    S.items[i] = {
      name = (t[1] and t[1] ~= "") and t[1] or string.format("F%02d", i),
      ch = tonumber(t[2]) or 0,            -- 1..16, 0 = none
      mode = tonumber(t[3]) or 0,          -- 0 latch, 1 momentary
      sw = tonumber(t[4]) or 0,            -- switch index, 0 = none
      grp = tonumber(t[5]) or 0,           -- 0 none, 1..4
      slow = tonumber(t[6]) or 0,          -- 0.1 s
    }
  end
  S.scenes = {}
  for k = 1, 6 do
    local t = split(cf.get("msws" .. k, ""))
    S.scenes[k] = {
      name = (t[1] and t[1] ~= "") and t[1] or SCENE_NAMES[k],
      mask = tonumber(t[2]) or 0,
      casc = tonumber(t[3]) or 0,          -- 0.1 s between functions
      sw = tonumber(t[4]) or 0,
    }
  end
  -- current states from the mix lines
  for i = 1, S.MAX do
    local it = S.items[i]
    S.state[i] = false
    if it.ch > 0 then
      local j = MD().mixFind(it.ch - 1, "MSW")
      if j then
        local m = model.getMix(it.ch - 1, j)
        S.state[i] = m and (m.weight or 0) > 0 or false
      end
    end
  end
  S.q, S.sig = nil, nil
end

function S.saveItem(i)
  local it = S.items[i]
  CF().set("msw" .. i, table.concat({ it.name, it.ch, it.mode, it.sw, it.grp, it.slow }, "|"))
end
function S.saveScene(k)
  local sc = S.scenes[k]
  CF().set("msws" .. k, table.concat({ sc.name, sc.mask, sc.casc, sc.sw }, "|"))
end
function S.setOpt(key, v)
  CF().set(key, v)
  S.load(true)
end

-- ---------------------------------------------------------------- outputs
local function writeLine(ch0, w, name, slow)
  local M = MD()
  local j = M.mixFind(ch0, name)
  if j then
    M.mixUpdate(ch0, j, { weight = w, speedUp = slow, speedDown = slow })
    -- keep it the last line so REPLACE wins over the normal mixes
    local n = M.mixCount(ch0)
    if j < n - 1 then
      local m = model.getMix(ch0, j)
      model.deleteMix(ch0, j)
      model.insertMix(ch0, M.mixCount(ch0), m)
    end
  else
    M.mixAdd(ch0, { name = name, source = M.src("max"), weight = w, multiplex = 2, carryTrim = false,
      speedUp = slow, speedDown = slow })
  end
end

function S.codedPct()
  local pick = 0
  for i = 1, S.n do if S.state[i] and S.items[i].mode == 1 then pick = i; break end end
  if pick == 0 and S.lastOn and S.state[S.lastOn] then pick = S.lastOn end
  if pick == 0 then for i = 1, S.n do if S.state[i] then pick = i; break end end end
  if pick == 0 then return -100, 0 end
  local step = 188 / max(1, S.n)
  return max(-95, min(100, floor(-88 + (pick - 0.5) * step + 0.5))), pick
end

local function output(i, slowOverride)
  local it = S.items[i]
  local slow = slowOverride or it.slow
  if (S.out == 1 or S.out == 3) and it.ch > 0 then
    writeLine(it.ch - 1, S.state[i] and 100 or -100, "MSW", slow)
  end
  if S.out >= 2 and S.cch > 0 then
    writeLine(S.cch - 1, (S.codedPct()), "MSWC", 0)
  end
end

-- switch one function; groups switch the others of the same group off
function S.set(i, on, slowOverride)
  S.load()
  if i < 1 or i > S.n then return end
  on = on and true or false
  if S.state[i] == on then return end
  if on then
    local g = S.items[i].grp
    if g > 0 then
      for j = 1, S.n do
        if j ~= i and S.items[j].grp == g and S.state[j] then S.state[j] = false; output(j) end
      end
    end
    S.lastOn = i
  end
  S.state[i] = on
  output(i, slowOverride)
  if not S.on then S.on = true; CF().set("msw_on", 1) end
end
function S.toggle(i) S.set(i, not S.state[i]) end
function S.allOff()
  S.q, S.sig = nil, nil
  for i = 1, S.n do if S.state[i] then S.state[i] = false; output(i) end end
end
function S.mask()
  local m = 0
  for i = 1, S.n do if S.state[i] then m = m + (1 << (i - 1)) end end
  return m
end
function S.bits(m)
  local c = 0
  for i = 1, S.n do if (m >> (i - 1)) & 1 == 1 then c = c + 1 end end
  return c
end

-- remove every MultiSwitch mix line (setup "remove outputs")
function S.removeOutputs()
  local M = MD()
  M.mixPurge({ MSW = true, MSWC = true })
  for i = 1, S.MAX do S.state[i] = false end
end

-- ---------------------------------------------------------------- scenes
function S.storeScene(k)
  S.scenes[k].mask = S.mask()
  S.saveScene(k)
end
function S.runScene(k)
  local sc = S.scenes[k]
  S.sig = nil
  local changes = {}
  -- switch-offs first, then switch-ons (in function order)
  for i = 1, S.n do
    local want = (sc.mask >> (i - 1)) & 1 == 1
    if S.state[i] and not want then changes[#changes + 1] = { i, false } end
  end
  for i = 1, S.n do
    local want = (sc.mask >> (i - 1)) & 1 == 1
    if want and not S.state[i] then changes[#changes + 1] = { i, true } end
  end
  if sc.casc <= 0 then
    for _, c in ipairs(changes) do S.set(c[1], c[2]) end
    S.q = nil
  else
    S.q = { list = changes, pos = 1, next = getTime(), step = sc.casc * 10, scene = k }
  end
  S.activeScene = k
end

-- ---------------------------------------------------------------- signals
function S.playSignal(k)
  local pat = S.SIGNALS[k][2]
  local seq, d = {}, S.dot * 10
  for c in string.gmatch(pat, ".") do
    seq[#seq + 1] = { true, (c == "-") and d * 4 or d }
    seq[#seq + 1] = { false, d }
  end
  seq[#seq] = { false, d * 2 }
  local f = S.sigf
  S.sig = { seq = seq, pos = 0, t = 0, f = f, prev = S.state[f], k = k }
end
function S.stopSignal()
  local sg = S.sig
  if not sg then return end
  S.sig = nil
  S.state[sg.f] = sg.prev
  output(sg.f, 0)
end

-- ---------------------------------------------------------------- update
function S.update()
  S.load()
  local now = getTime()
  -- hardware switches of functions and scenes
  if S.on then
    for i = 1, S.n do
      local it = S.items[i]
      if it.sw ~= 0 then
        local v = getSwitchValue(it.sw) and true or false
        if it.mode == 1 then
          if v ~= S.state[i] then S.set(i, v, 0) end
        elseif v and not S.last[i] then S.toggle(i) end
        S.last[i] = v
      end
    end
    for k = 1, 6 do
      local sc = S.scenes[k]
      if sc.sw ~= 0 then
        local v = getSwitchValue(sc.sw) and true or false
        if v and not S.last["s" .. k] then S.runScene(k) end
        S.last["s" .. k] = v
      end
    end
  end
  -- scene cascade
  local q = S.q
  if q and now >= q.next then
    local c = q.list[q.pos]
    if c then S.set(c[1], c[2]); q.pos = q.pos + 1; q.next = now + q.step
    else S.q = nil end
  end
  -- signal generator: instant edges (slow 0), tone while sounding
  local sg = S.sig
  if sg and now >= sg.t then
    sg.pos = sg.pos + 1
    local step = sg.seq[sg.pos]
    if not step then
      S.sig = nil
      S.set(sg.f, sg.prev, 0)
    else
      S.set(sg.f, step[1], 0)
      if step[1] and S.tone then playTone(880, step[2] * 10, 0, PLAY_NOW or 0) end
      sg.t = now + step[2]
    end
  end
end

return S
