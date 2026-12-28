-- Alarm engine: logical switch (sensor compared to a threshold) driving a
-- special function (sound / vibration / voice value). Used by Fuel alarm,
-- Model alarm, Telemetry control. Returns constructor(spec):
--   key (cfg prefix), title, hint, sensors = {"RxBt","A1"}, op = 1 (>) | 2 (<),
--   thr (display units), sound (1..17), rep (s)
return function(L, U, M, A)
  local CF = A.CF
  local SOUNDS = { "Beep 1", "Beep 2", "Beep 3", "Warning 1", "Warning 2", "Cheep", "Ratata", "Tick", "Siren",
                   "Ring", "Sci-fi", "Robot", "Chirp", "Tada", "Cricket", "Alarm clock", "Vibrate", "Say value", "Voice (PL)" }
  local VOICES = loadScript("/SCRIPTS/PL18/voices.lua")()

  -- telemetry precision of a source (0 for non-telemetry)
  local function precOf(src)
    local n = U.srcName(src)
    for i = 0, 59 do
      local s = model.getSensor(i)
      if s and s.name ~= "" and string.find(n, s.name, 1, true) then return s.prec or 0, s end
    end
    return 0
  end
  A.precOf = precOf

  return function(spec)
    local K = spec.key
    local function ls() local v = CF.get(K .. "_ls", -1); return (v >= 0) and v or nil end
    local function sf() local v = CF.get(K .. "_sf", -1); return (v >= 0) and v or nil end
    local function on()
      local l = ls()
      return l ~= nil and (model.getLogicalSwitch(l).func or 0) ~= 0
    end
    local function defSrc()
      for _, n in ipairs(spec.sensors or {}) do local id = M.src(n); if id ~= 0 then return id end end
      return 0
    end
    local function scale(src) return math.floor(10 ^ precOf(src) + 0.5) end
    local function writeSF(l, snd, rep)
      local s = sf()
      if not s then s = M.cfFree(); if not s then L.toast("No free special function"); return end; CF.set(K .. "_sf", s) end
      local t = { switch = M.lsSw(l), active = 1, repetition = rep, value = 0, mode = 0 }
      if snd == 19 then
        local v = VOICES[spec.voice or "alarm"] or VOICES.alarm
        t.func = 11; t.name = v[1]; t.param = 0
      elseif snd == 17 then t.func = 17; t.param = 3
      elseif snd == 18 then t.func = 12; t.param = model.getLogicalSwitch(l).v1
      else t.func = 10; t.param = snd - 1 end
      model.setCustomFunction(s, t)
    end
    local function enable(b)
      if b and not on() then
        local l = ls() or M.lsFree()
        if not l then L.toast("No free logical switch"); return end
        CF.set(K .. "_ls", l)
        local src = defSrc()
        model.setLogicalSwitch(l, { func = (spec.op == 2) and 4 or 3, v1 = src, v2 = math.floor((spec.thr or 0) * scale(src)),
          v3 = 0, ["and"] = 0, delay = spec.delay or 10, duration = 0 })
        writeSF(l, spec.sound or 4, spec.rep or 10)
        CF.set(K .. "_snd", spec.sound or 4); CF.set(K .. "_rep", spec.rep or 10)
        if src == 0 then L.toast("Pick the sensor") else L.toast("Alarm on (L" .. (l + 1) .. ")") end
      elseif (not b) and on() then
        M.lsClear(ls()); if sf() then M.cfClear(sf()) end
        CF.set(K .. "_ls", -1); CF.set(K .. "_sf", -1)
      end
    end
    local function g() return model.getLogicalSwitch(ls()) end
    local function setLS(p)
      local s = g()
      for k, v in pairs(p) do s[k] = v end
      model.setLogicalSwitch(ls(), { func = s.func, v1 = s.v1, v2 = s.v2, v3 = s.v3, ["and"] = s["and"], delay = s.delay, duration = s.duration })
    end
    local function fields()
      local list = {}
      for _, f in ipairs(spec.info or {}) do list[#list + 1] = f end
      list[#list + 1] = { t = "bool", label = spec.activeLabel or "Alarm active", get = on,
        set = function(b) enable(b); if spec.onChange then spec.onChange() end end }
      if on() then
        list[#list + 1] = { t = "src", label = "Sensor", get = function() return g().v1 end,
          set = function(v) local old = g(); local val = old.v2 / scale(old.v1); setLS({ v1 = v, v2 = math.floor(val * scale(v)) }) end }
        list[#list + 1] = { t = "choice", label = "Condition", list = { "Above (>)", "Below (<)" },
          get = function() return (g().func == 4) and 2 or 1 end, set = function(v) setLS({ func = (v == 2) and 4 or 3 }) end }
        list[#list + 1] = { t = "num", label = "Threshold", min = -32000, max = 32000, step = 1,
          fmt = function(v) local p = precOf(g().v1); return (p > 0) and string.format("%." .. p .. "f", v / 10 ^ p) or tostring(v) end,
          get = function() return g().v2 end, set = function(v) setLS({ v2 = v }) end }
        list[#list + 1] = { t = "num", label = "Delay", min = 0, max = 250, fmt = U.secFmt, get = function() return g().delay end, set = function(v) setLS({ delay = v }) end }
        list[#list + 1] = { t = "choice", label = "Alert", list = SOUNDS, get = function() return CF.get(K .. "_snd", 4) end,
          set = function(v) CF.set(K .. "_snd", v); writeSF(ls(), v, CF.get(K .. "_rep", 10)) end }
        list[#list + 1] = { t = "num", label = "Repeat every", min = 0, max = 60, fmt = function(v) return v == 0 and "once" or (v .. "s") end,
          get = function() return CF.get(K .. "_rep", 10) end, set = function(v) CF.set(K .. "_rep", v); writeSF(ls(), CF.get(K .. "_snd", 4), v) end }
        list[#list + 1] = { t = "info", label = "State", value = function() return getLogicalSwitchValue(ls()) and "ALARM" or "ok" end }
      end
      return list
    end
    return U.form({ title = spec.title, fields = fields, hint = spec.hint })
  end
end
