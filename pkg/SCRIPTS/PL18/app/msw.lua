-- MultiSwitch 8..16: touch panel (latch / momentary), scenes S1..S6 with
-- cascade, COLREG / Morse signals and the setup of every function.
return function(L, U, M, A)
  local C = L.C
  local S = A.MSW
  local floor = math.floor
  local TABS = { "Panel", "Scenes", "Signals", "Setup" }

  -- ------------------------------------------------------------ setup pages
  local function itemForm(i)
    local it = S.items[i]
    local CH = { "--" }
    for c = 1, 16 do CH[#CH + 1] = "CH" .. c .. "  " .. U.chFn(c) end
    return U.form({ title = string.format("F%02d %s", i, it.name), fields = {
      { t = "text", label = "Name", max = 10, get = function() return it.name end, set = function(v) it.name = v; S.saveItem(i) end },
      { t = "choice", label = "Output channel", list = CH, get = function() return it.ch + 1 end,
        set = function(v) it.ch = v - 1; S.saveItem(i); S.load(true) end },
      { t = "choice", label = "Mode", list = { "Latch (on/off)", "Momentary" }, get = function() return it.mode + 1 end,
        set = function(v) it.mode = v - 1; S.saveItem(i) end },
      { t = "sw", label = "Hardware switch", get = function() return it.sw end, set = function(v) it.sw = v; S.saveItem(i) end },
      { t = "choice", label = "Group (interlock)", list = { "None", "G1", "G2", "G3", "G4" }, get = function() return it.grp + 1 end,
        set = function(v) it.grp = v - 1; S.saveItem(i) end },
      { t = "num", label = "Slow (soft on/off)", min = 0, max = 60, default = 0, fmt = function(v) return string.format("%.1f s", v / 10) end,
        get = function() return it.slow end, set = function(v) it.slow = v; S.saveItem(i) end },
    }, hint = "Group: only one function of a group is on at a time" })
  end
  local function setupForm()
    return U.form({ title = "MultiSwitch setup", fields = function()
      local f = {
        { t = "choice", label = "Functions", list = { "8", "16" }, get = function() return S.n == 16 and 2 or 1 end,
          set = function(v) S.setOpt("msw_n", v == 2 and 16 or 8) end },
        { t = "choice", label = "Output", list = { "Direct (1 CH per function)", "Coded (1 channel)", "Both" },
          get = function() return S.out end, set = function(v) S.setOpt("msw_out", v) end },
        { t = "num", label = "Coded channel", min = 1, max = 16, default = 16, fmt = function(v) return "CH" .. v end,
          get = function() return S.cch end, set = function(v) S.setOpt("msw_cch", v) end },
      }
      for i = 1, S.n do
        local it = S.items[i]
        f[#f + 1] = { t = "link", label = string.format("F%02d  %s", i, it.name), value = function()
          return (it.ch > 0 and ("CH" .. it.ch) or "--") .. (it.mode == 1 and " M" or "") .. (it.sw ~= 0 and " *" or "")
        end, open = function() return itemForm(i) end }
      end
      f[#f + 1] = { t = "act", label = "Remove all outputs", btn = "Remove", confirm = true,
        confirmText = "Remove all MultiSwitch\nmix lines from the model?", run = function() S.removeOutputs(); A.say("deleted"); return true end }
      return f
    end })
  end
  local function sceneForm(k)
    local sc = S.scenes[k]
    return U.form({ title = "Scene S" .. k, fields = function()
      local f = {
        { t = "text", label = "Name", max = 10, get = function() return sc.name end, set = function(v) sc.name = v; S.saveScene(k) end },
        { t = "num", label = "Cascade step", min = 0, max = 20, default = 0, fmt = function(v) return string.format("%.1f s", v / 10) end,
          get = function() return sc.casc end, set = function(v) sc.casc = v; S.saveScene(k) end },
        { t = "sw", label = "Hardware switch", get = function() return sc.sw end, set = function(v) sc.sw = v; S.saveScene(k) end },
      }
      for i = 1, S.n do
        f[#f + 1] = { t = "bool", label = string.format("F%02d  %s", i, S.items[i].name),
          get = function() return (sc.mask >> (i - 1)) & 1 == 1 end,
          set = function(b) if b then sc.mask = sc.mask | (1 << (i - 1)) else sc.mask = sc.mask & ~(1 << (i - 1)) end; S.saveScene(k) end }
      end
      return f
    end })
  end
  local function signalForm()
    local NAMES = {}
    for i = 1, S.n do NAMES[i] = string.format("F%02d %s", i, S.items[i].name) end
    return U.form({ title = "Signal settings", fields = {
      { t = "choice", label = "Keyed function", list = NAMES, get = function() return math.min(S.sigf, S.n) end, set = function(v) S.setOpt("msw_sigf", v) end },
      { t = "num", label = "Short blast (dot)", min = 1, max = 20, default = 6, fmt = function(v) return string.format("%.1f s", v / 10) end,
        get = function() return S.dot end, set = function(v) S.setOpt("msw_dot", v) end },
      { t = "bool", label = "Tone in the radio", get = function() return S.tone end, set = function(b) S.setOpt("msw_tone", b and 1 or 0) end },
    }, hint = "Long blast = 4 dots. Pause between blasts = 1 dot." })
  end

  -- ------------------------------------------------------------ main page
  local P = {}
  local function tileRect(k) local col, row = (k - 1) % 4, floor((k - 1) / 4); return 6 + col * 111, 58 + row * 82, 105, 76 end
  local function sceneRect(k) local col, row = (k - 1) % 3, floor((k - 1) / 3); return 6 + col * 148, 60 + row * 80, 142, 72 end

  local function drawTabs(st)
    for i = 1, 4 do
      local x = 6 + (i - 1) * 111
      local on = st.tab == i
      L.card(x, 26, 105, 26, 6, on and C.MINT or C.CARD, (not on) and C.EDGE or nil, (not on) and nil or false)
      L.ctext(x, 26, 105, 26, TABS[i], on and C.BLACK or C.WHITE)
    end
  end

  function P.draw(st, s)
    st.tab = st.tab or 1
    st.bank = st.bank or 0
    S.load()
    U.header(s, "MultiSwitch")
    drawTabs(st)
    if st.tab == 1 then
      for k = 1, 8 do
        local i = st.bank * 8 + k
        if i <= S.n then
          local it, on = S.items[i], S.state[i]
          local x, y, w, h = tileRect(k)
          L.card(x, y, w, h, 8, on and C.MINTBG or C.CARD, on and C.MINT or C.EDGE)
          if on then L.rrect(x + 8, y + h - 7, w - 16, 3, 1, C.MINT); L.circle(x + w - 12, y + 11, 4, C.MINT) end
          local tc = C.WHITE
          L.text(x + 6, y + 3, string.format("F%02d", i), SMLSIZE + (on and C.MINT or C.GREY))
          if it.sw ~= 0 then L.text(x + w - (on and 20 or 6), y + 3, "*", SMLSIZE + C.GREY + RIGHT) end
          L.ctext(x, y + 22, w, 26, it.name, tc)
          local sub = (it.ch > 0 and ("CH" .. it.ch) or "no CH") .. (it.mode == 1 and "  MOM" or "") .. (it.grp > 0 and ("  G" .. it.grp) or "")
          L.ctext(x, y + 48, w, 18, sub, SMLSIZE + (on and C.MINT or C.DGREY))
        end
      end
      if S.n > 8 then
        U.button(6, 226, 100, 30, "F1-8", st.bank == 0 and "on" or nil)
        U.button(112, 226, 100, 30, "F9-16", st.bank == 1 and "on" or nil)
      end
      L.text(220, 232, S.mask() > 0 and (S.bits(S.mask()) .. " on") or "all off", SMLSIZE + C.GREY)
      U.button(334, 226, 110, 30, "ALL OFF", "danger")
    elseif st.tab == 2 then
      for k = 1, 6 do
        local sc = S.scenes[k]
        local x, y, w, h = sceneRect(k)
        local act = S.activeScene == k
        L.card(x, y, w, h, 8, act and C.MINTBG or C.CARD, act and C.MINT or C.EDGE)
        if st.sel == k then L.rframe(x, y, w, h, 8, C.YELLOW, 2) end
        local tc = C.WHITE
        L.text(x + 6, y + 3, "S" .. k .. (sc.sw ~= 0 and "*" or ""), SMLSIZE + tc)
        L.text(x + w - 6, y + 3, string.format("%.1fs", sc.casc / 10), SMLSIZE + tc + RIGHT)
        L.ctext(x, y + 20, w, 26, sc.name, tc)
        L.ctext(x, y + 48, w, 18, S.bits(sc.mask) .. " functions", SMLSIZE + (act and C.MINT or C.DGREY))
      end
      if S.q then L.text(8, 228, "Cascade running...", SMLSIZE + C.YELLOW) end
      U.button(170, 226, 130, 30, "Save here")
      U.button(306, 226, 138, 30, "Edit scene")
    elseif st.tab == 3 then
      for k, sg in ipairs(S.SIGNALS) do
        local col, row = (k - 1) % 3, floor((k - 1) / 3)
        local x, y = 6 + col * 148, 60 + row * 70
        local playing = S.sig and S.sig.k == k
        L.card(x, y, 142, 62, 8, playing and C.MINTBG or C.CARD, playing and C.MINT or C.EDGE)
        L.ctext(x, y + 4, 142, 24, sg[1], C.WHITE)
        L.ctext(x, y + 30, 142, 16, sg[2], SMLSIZE + C.MINT)
        L.ctext(x, y + 44, 142, 16, sg[3], SMLSIZE + (playing and C.WHITE or C.DGREY))
      end
      L.card(302, 130, 142, 62, 8, C.REDBG, C.RED, false)
      L.ctext(302, 130, 142, 62, "STOP", C.WHITE)
      local it = S.items[math.min(S.sigf, S.n)]
      L.text(8, 206, string.format("Keys F%02d %s  -  dot %.1f s  -  tone %s", S.sigf, it and it.name or "?", S.dot / 10, S.tone and "on" or "off"), SMLSIZE + C.GREY)
      U.button(306, 226, 138, 30, "Settings")
    end
  end

  function P.press(st, ts)
    if st.tab ~= 1 then return end
    for k = 1, 8 do
      local i = st.bank * 8 + k
      local x, y, w, h = tileRect(k)
      if i <= S.n and S.items[i].mode == 1 and L.hit(ts, x, y, w, h) then st.mom = i; S.set(i, true, 0) end
    end
  end
  function P.release(st)
    if st.mom then S.set(st.mom, false, 0); st.mom = nil; st.momDone = getTime() end
  end

  function P.touch(st, ts)
    for i = 1, 4 do
      if L.hit(ts, 6 + (i - 1) * 111, 24, 105, 30) then
        if i == 4 then return setupForm() end
        st.tab = i; return true
      end
    end
    if st.tab == 1 then
      for k = 1, 8 do
        local i = st.bank * 8 + k
        local x, y, w, h = tileRect(k)
        if i <= S.n and L.hit(ts, x, y, w, h) then
          if S.items[i].mode == 0 then S.toggle(i); A.sfx(S.state[i] and "on" or "off") end
          if S.items[i].ch == 0 and S.out == 1 then L.toast("F" .. i .. " has no output channel - Setup") end
          return true
        end
      end
      if S.n > 8 and L.hit(ts, 6, 222, 100, 38) then st.bank = 0; return true end
      if S.n > 8 and L.hit(ts, 112, 222, 100, 38) then st.bank = 1; return true end
      if L.hit(ts, 334, 222, 110, 38) then S.allOff(); A.sfx("off"); return true end
    elseif st.tab == 2 then
      for k = 1, 6 do
        local x, y, w, h = sceneRect(k)
        if L.hit(ts, x, y, w, h) then st.sel = k; S.runScene(k); A.sfx("yes"); return true end
      end
      if L.hit(ts, 170, 222, 130, 38) then
        local k = st.sel or S.activeScene
        if not k then L.toast("Tap a scene first"); return true end
        return U.confirm("Store the current\nfunctions in scene S" .. k .. "?", function() S.storeScene(k); A.say("saved"); return true end)
      end
      if L.hit(ts, 306, 222, 138, 38) then
        local k = st.sel or S.activeScene or 1
        return sceneForm(k)
      end
    elseif st.tab == 3 then
      for k = 1, #S.SIGNALS do
        local col, row = (k - 1) % 3, floor((k - 1) / 3)
        if L.hit(ts, 6 + col * 148, 60 + row * 70, 142, 62) then
          if S.sig and S.sig.k == k then S.stopSignal() else S.stopSignal(); S.playSignal(k) end
          return true
        end
      end
      if L.hit(ts, 302, 130, 142, 62) then S.stopSignal(); return true end
      if L.hit(ts, 306, 222, 138, 38) then return signalForm() end
    end
  end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_NEXT_PAGE then st.tab = st.tab % 3 + 1; return true end
    if ev == EVT_VIRTUAL_PREV_PAGE then st.tab = (st.tab + 1) % 3 + 1; return true end
  end
  return P
end
