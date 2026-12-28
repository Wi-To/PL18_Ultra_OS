-- Voice alerts: Polish voice prompts on switches / logical switches through
-- EdgeTX special functions "Play track" (they work without any script).
-- Each alert = one SF: switch -> track (/SOUNDS/<language>/p18xxx.wav).
-- Quick presets wire the PL18 functions (throttle cut, hold, rates, ...).
return function(L, U, M, A)
  local CF = A.CF
  local V = loadScript("/SCRIPTS/PL18/voices.lua")()
  local KEYS = {}
  for k in pairs(V) do KEYS[#KEYS + 1] = k end
  table.sort(KEYS, function(a, b) return V[a][2] < V[b][2] end)
  local LABELS = {}
  for i, k in ipairs(KEYS) do LABELS[i] = V[k][2] end
  local function keyOfTrack(t) t = t and string.gsub(t, "^m18", "p18") or t; for _, k in ipairs(KEYS) do if V[k][1] == t then return k end end end

  local list, save = A.voiceList, A.voiceSave
  local function add(sw, key, rep)
    local i = M.cfFree()
    if not i then L.toast("No free special function"); A.sfx("error"); return nil end
    model.setCustomFunction(i, { switch = sw or 0, func = 11, name = A.track(V[key][1]), value = 0, mode = 0, param = 0,
      active = 1, repetition = rep or 0 })
    local l = list(); l[#l + 1] = i; save(l)
    return i
  end

  -- presets: PL18 functions that already own a logical switch
  local function presets()
    local out = {}
    local function lsOf(key) local v = CF.get(key, -1); return (v and v >= 0) and v or nil end
    local P = { { "cut_ls", "cut_on", "Throttle cut" }, { "hold_ls", "hold_on", "Throttle hold" }, { "lock_ls", "lock_on", "Engine lock" },
                { "rxlow_ls", "rx_low", "RX battery alarm" }, { "siglow_ls", "sig_low", "Weak signal alarm" }, { "tlost_ls", "tel_lost", "Telemetry loss" }, { "fuel_ls", "fuel_low", "Fuel alarm" } }
    for _, p in ipairs(P) do
      local l = lsOf(p[1])
      if l then out[#out + 1] = { label = p[3], sw = M.lsSw(l), key = p[2] } end
    end
    return out
  end

  local function editor(i)
    return U.form({ title = "Voice alert", fields = function()
      local cf = model.getCustomFunction(i) or {}
      local function patch(p)
        local c = model.getCustomFunction(i)
        for k, v in pairs(p) do c[k] = v end
        model.setCustomFunction(i, { switch = c.switch, func = 11, name = c.name, value = 0, mode = 0, param = 0,
          active = c.active or 1, repetition = c.repetition or 0 })
      end
      local cur = 1
      for n, k in ipairs(KEYS) do if V[k][1] == cf.name then cur = n end end
      return {
        { t = "sw", label = "Switch", get = function() return (model.getCustomFunction(i) or {}).switch end, set = function(v) patch({ switch = v }) end },
        { t = "choice", label = "Phrase", list = LABELS, get = function() return cur end, set = function(v) patch({ name = A.track(V[KEYS[v]][1]) }) end },
        { t = "choice", label = "Repeat", list = { "Once", "Every 5 s", "Every 10 s", "Every 30 s", "Every 60 s" },
          get = function() local r = (model.getCustomFunction(i) or {}).repetition or 0
            return ({ [0] = 1, [5] = 2, [10] = 3, [30] = 4, [60] = 5 })[r] or 1 end,
          set = function(v) patch({ repetition = ({ 0, 5, 10, 30, 60 })[v] }) end },
        { t = "act", label = "Listen", btn = "Play", run = function()
            local k = keyOfTrack((model.getCustomFunction(i) or {}).name); if k then playFile(A.vdir() .. k .. ".wav") end; return true end },
        { t = "act", label = "Delete alert", btn = "Delete", confirm = true, confirmText = "Delete this voice alert?", run = function()
            M.cfClear(i)
            local l = {}; for _, j in ipairs(list()) do if j ~= i then l[#l + 1] = j end end; save(l)
            A.say("deleted"); return "back" end },
      }
    end })
  end

  return U.form({ title = "Voice alerts", fields = function()
    local f = {}
    for _, i in ipairs(list()) do
      local cf = model.getCustomFunction(i)
      local k = keyOfTrack(cf.name)
      f[#f + 1] = { t = "link", label = U.swName(cf.switch), value = function() return k and V[k][2] or cf.name end,
        open = function() return editor(i) end }
    end
    if #f == 0 then
      f[#f + 1] = { t = "info", label = "No voice alerts yet", value = function() return "" end }
      f[#f + 1] = { t = "info", label = "Tap  + Add alert  below, then pick", value = function() return "" end }
      f[#f + 1] = { t = "info", label = "a switch and a Polish phrase.", value = function() return "" end }
    end
    local pr = presets()
    if #pr > 0 then
      f[#f + 1] = { t = "head", label = "Quick add" }
      for _, p in ipairs(pr) do
        f[#f + 1] = { t = "act", label = p.label, btn = "+ Voice", run = function()
          for _, i in ipairs(list()) do if model.getCustomFunction(i).switch == p.sw then L.toast("Already announced"); return true end end
          if add(p.sw, p.key, 0) then A.say(p.key) end
          return true end }
      end
    end
    return f
  end, buttons = { { "+ Add alert", function()
      local i = add(0, KEYS[1], 0)
      if i then return editor(i) end
      return true
    end } } })
end
