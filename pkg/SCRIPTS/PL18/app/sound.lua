-- Sound (PL18 manual 14.1.3): volume on a knob (special function Volume)
return function(L, U, M, A)
  local S = A.load("sfcore")
  return U.form({ title = "Sound", fields = function()
    local list = { { t = "bool", label = "Volume on knob", get = function() return S.idx("vol") ~= nil end,
      set = function(b) if b then S.ensure("vol", { switch = S.on(), func = 6, param = M.src("s2"), active = 1, repetition = 0, value = 0, mode = 0 }) else S.clear("vol") end end } }
    if S.idx("vol") then
      list[#list + 1] = { t = "src", label = "Volume control", get = function() return S.field("vol", "param") end, set = function(v) S.patch("vol", { param = v }) end }
    end
    list[#list + 1] = { t = "bool", label = "Touch vibration", get = function() return A.CF.gget("tapvib", "1") == "1" end, set = function(b) A.CF.gset("tapvib", b and "1" or "0") end }
    list[#list + 1] = { t = "bool", label = "Touch sound", get = function() return A.CF.gget("tapsnd", "1") == "1" end, set = function(b) A.CF.gset("tapsnd", b and "1" or "0") end }
    list[#list + 1] = { t = "bool", label = "Interface sounds", get = function() return A.CF.gget("sfx", "1") == "1" end, set = function(b) A.CF.gset("sfx", b and "1" or "0"); if b then A.sfx("on") end end }
    list[#list + 1] = { t = "bool", label = "Polish voice prompts", get = function() return A.CF.gget("voice", "1") == "1" end, set = function(b) A.CF.gset("voice", b and "1" or "0"); if b then A.say("saved") end end }
    list[#list + 1] = { t = "choice", label = "Voice", list = { "Female (Gosia)", "Male (Darkman)" },
      get = function() return A.male() and 2 or 1 end,
      set = function(i) A.CF.gset("vgender", (i == 2) and "m" or "f"); A.voiceFix(); A.say("saved") end }
    list[#list + 1] = { t = "bool", label = "Auto voice for new functions", get = function() return A.CF.gget("vauto", "1") == "1" end, set = function(b) A.CF.gset("vauto", b and "1" or "0") end }
    list[#list + 1] = { t = "link", label = "Voice alerts", value = function() return #A.voiceList() .. " active" end, open = function() return "voice" end }
    list[#list + 1] = { t = "act", label = "Voice test", btn = "Play", run = function() playFile(A.vdir() .. "welcome.wav"); return true end }
    list[#list + 1] = { t = "act", label = "Test sound", btn = "Play", run = function() playTone(1200, 200, 0); return true end }
    list[#list + 1] = { t = "act", label = "Test vibration", btn = "Vibrate", run = function() playHaptic(60, 0); return true end }
    list[#list + 1] = { t = "info", label = "Master volume / voice", value = function() return "SYS > Radio > Sound" end }
    return list
  end })
end
