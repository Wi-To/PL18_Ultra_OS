-- Function assignment (PL18 7.7): table CH | Function | Control | Trim.
-- Function = channel function name, Control = first mix source (picked on
-- the radio drawing, Normal / Reverse), Trim = trim of the channel's input.
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local PICK = A.load("ctrlpick")
  local FUNCS = { "AILE", "AIL2", "ELEV", "ELE2", "THRO", "THR2", "THR3", "THR4", "RUDD", "RUD2", "FLAP", "FLP2",
    "SPLR", "SPL2", "GEAR", "NEED", "ATTI", "GYRO", "PITC", "GOVR", "STER", "TRKL", "TRKR" }
  local TRIMN = { [-1] = "--", [0] = "Own", "T4", "T3", "T2", "T1", "T5", "T6" }
  local ROWH, TOP = 32, 46
  local function inputOf(ch)
    local m = model.getMix(ch, 0)
    if not m then return nil end
    for i = 0, 31 do if M.inCount(i) > 0 and M.inputSrc(i) == m.source then return i end end
    return nil
  end
  local function ctrlName(src)
    if not src or src == 0 then return "--" end
    for _, p in ipairs({ { "ail", "J1" }, { "thr", "J2" }, { "ele", "J3" }, { "rud", "J4" } }) do
      if src == M.src(p[1]) then return p[2] end
      local i = M.inputFor(({ ail = "Ail", thr = "Thr", ele = "Ele", rud = "Rud" })[p[1]])
      if i and src == M.inputSrc(i) then return p[2] end
    end
    return U.srcName(src)
  end
  local P = {}
  function P.draw(st, s)
    U.header(s, "Func assign")
    st.top = st.top or 1
    U.condLine(s, 24)
    local cols = { { "CH", 0, 40 }, { "Function", 42, 130 }, { "Control", 174, 136 }, { "Trim", 312, 132 } }
    for _, c in ipairs(cols) do L.dtext(X(c[2] + c[3] / 2), Y(TOP - 2), c[1], SMLSIZE + C.GREY + CENTER) end
    for r = 0, 5 do
      local ch = st.top - 1 + r
      if ch > 17 then break end
      local y = TOP + 16 + r * ROWH
      local m = model.getMix(ch, 0)
      L.rect(0, y, 40, ROWH - 3, lcd.RGB(20, 34, 36)); L.ctext(0, y, 40, ROWH - 3, tostring(ch + 1), C.GREY)
      U.box(42, y, 130, ROWH - 3, U.chFn(ch + 1), false)
      local ctrl = m and ctrlName(m.source) or "--"
      if m and m.weight < 0 then ctrl = ctrl .. " (R)" end
      U.box(174, y, 136, ROWH - 3, ctrl, false)
      L.tri(174 + 130, y + ROWH - 9, 174 + 135, y + ROWH - 9, 174 + 135, y + ROWH - 14, C.MINT)
      local inp = inputOf(ch)
      local tr = inp and TRIMN[model.getInput(inp, 0).trimSource or 0] or "--"
      U.box(312, y, 132, ROWH - 3, tr, false)
    end
    U.scrollbar(st.top, 6, 18, TOP + 16, 6 * ROWH)
  end
  function P.touch(st, ts)
    for r = 0, 5 do
      local ch = st.top - 1 + r
      local y = TOP + 16 + r * ROWH
      if ch <= 17 and L.hit(ts, 0, y, 446, ROWH) then
        if L.hit(ts, 42, y, 130, ROWH) then
          local list = {}
          for k, n in ipairs(FUNCS) do list[k] = { n, n } end
          list[#list + 1] = { "AUX." .. (ch + 1), "AUX." .. (ch + 1) }
          list[#list + 1] = { "_custom", "Custom ..." }
          return U.picker("CH" .. (ch + 1) .. " Func assign", list, U.chFn(ch + 1), function(v)
            if v == "_custom" then return end
            M.outSet(ch, { name = (string.sub(v, 1, 4) == "AUX.") and "" or v })
          end)
        elseif L.hit(ts, 174, y, 136, ROWH) then
          local m = model.getMix(ch, 0)
          return PICK("control", "CH" .. (ch + 1) .. " Ctrl", m and m.source or 0, function(v, rev)
            local w = rev and -100 or 100
            if M.mixCount(ch) > 0 then
              local cur = model.getMix(ch, 0)
              M.mixUpdate(ch, 0, { source = v, weight = rev and -math.abs(cur.weight) or math.abs(cur.weight) })
            elseif v ~= 0 then M.mixAdd(ch, { source = v, weight = w }) end
          end, m and m.weight < 0)
        else
          local inp = inputOf(ch)
          if not inp then L.toast("Channel has no stick input - trim n/a"); return true end
          return PICK("trim", "CH" .. (ch + 1) .. " Trim", model.getInput(inp, 0).trimSource or 0, function(v)
            for l = 0, M.inCount(inp) - 1 do M.inUpdate(inp, l, { trimSource = v }) end
          end)
        end
      end
    end
  end
  function P.slide(st, ts) U.slideScroll(st, ts, 18, 6, ROWH) end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_NEXT then st.top = math.min(13, st.top + 1) elseif ev == EVT_VIRTUAL_PREV then st.top = math.max(1, st.top - 1) else return nil end
    return true
  end
  return P
end
