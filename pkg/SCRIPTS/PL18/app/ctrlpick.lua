-- Control / trim picker on the TX16S drawing (PL18 7.7.2 / 7.7.3):
-- labelled buttons at every control, "--" none, LSW, More; moving a
-- control on the radio selects it automatically.
-- constructor(kind = "control" | "trim", title, cur, onPick(value, reversed), reversed)
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local G = L.geom()
  local function stickSrc(fn, hw)
    local i = M.inputFor(fn)
    if i then return M.inputSrc(i) end
    return M.src(hw)
  end
  local function controls()
    local list = {}
    for _, sw in ipairs(G.switches) do
      local n = sw[1]
      local left = sw[2] < 240
      list[#list + 1] = { n, M.src(string.lower(n)), left and (sw[2] - 26) or (sw[2] + 4), sw[3] - 8 }
    end
    list[#list + 1] = { "S1", M.src("s1"), G.pots[1][2] - 14, G.pots[1][3] + 10 }
    list[#list + 1] = { "S2", M.src("s2"), G.pots[2][2] - 14, G.pots[2][3] + 10 }
    list[#list + 1] = { "LS", M.src("ls"), G.sliders[1][1] - 20, G.sliders[1][2] + 18 }
    list[#list + 1] = { "RS", M.src("rs"), G.sliders[2][1] - 6, G.sliders[2][2] + 18 }
    if M.src("6pos") ~= 0 then list[#list + 1] = { "6P", M.src("6pos"), 225, 70 } end
    local g1, g2 = G.gimbals[1], G.gimbals[2]
    list[#list + 1] = { "J4", stickSrc("Rud", "rud"), g1[1] - 14, g1[2] + 4 }
    list[#list + 1] = { "J3", stickSrc("Ele", "ele"), g1[1] - 14, g1[2] - 18 }
    list[#list + 1] = { "J2", stickSrc("Thr", "thr"), g2[1] - 14, g2[2] - 18 }
    list[#list + 1] = { "J1", stickSrc("Ail", "ail"), g2[1] - 14, g2[2] + 4 }
    return list
  end
  local function trims()
    return { { "T4", 1, G.trims[1][1] - 14, G.trims[1][2] + 4 }, { "T3", 2, G.trims[2][1] - 34, G.trims[2][2] - 8 },
             { "T1", 4, G.trims[3][1] - 14, G.trims[3][2] + 4 }, { "T2", 3, G.trims[4][1] + 6, G.trims[4][2] - 8 },
             { "T5", 5, G.trims[5][1] - 34, G.trims[5][2] - 8 }, { "T6", 6, G.trims[6][1] + 6, G.trims[6][2] - 8 } }
  end

  return function(kind, title, cur, onPick, reversed)
    local P = {}
    local items = (kind == "trim") and trims() or controls()
    local function snapshot()
      local t = {}
      for k, it in ipairs(items) do t[k] = (kind ~= "trim" and it[2] ~= 0) and (getValue(it[2]) or 0) or 0 end
      return t
    end
    function P.draw(st, s)
      U.header(s, title)
      st.rev = (st.rev == nil) and (reversed or false) or st.rev
      if not st.base then st.base = snapshot(); st.t0 = getTime() end
      L.uniform(G.origin[1], G.origin[2])
      L.img("radio", G.origin[1], G.origin[2])
      for _, it in ipairs(items) do
        local sel = (it[2] == cur)
        L.rect(it[3], it[4], 30, 16, sel and C.MINT or lcd.RGB(36, 50, 55))
        L.frame(it[3], it[4], 30, 16, sel and C.MINT or C.GREEN)
        L.ctext(it[3], it[4], 30, 16, it[1], SMLSIZE + (sel and C.BLACK or C.WHITE))
      end
      L.uniform(nil, nil)
      -- centre options
      U.button(206, 120, 68, 24, "--", (cur == 0 or cur == -1) and "on" or nil)
      if kind ~= "trim" then
        U.button(170, 150, 66, 24, "Normal", (not st.rev) and "on" or nil)
        U.button(244, 150, 66, 24, "Reverse", st.rev and "on" or nil)
        U.button(4, 226, 60, 24, "LSW"); U.button(386, 226, 60, 24, "More")
        L.ctext(70, 226, 310, 24, "Move a control to select it", SMLSIZE + C.GREY)
        -- auto-detect: a control moved by more than 40% since the page opened
        if getTime() - st.t0 > 30 then
          for k, it in ipairs(items) do
            if it[2] ~= 0 then
              local v = getValue(it[2]) or 0
              if math.abs(v - st.base[k]) > 400 then
                cur = it[2]; st.base = snapshot(); playHaptic(10, 0)
                onPick(cur, st.rev)
              end
            end
          end
        end
      else
        U.button(206, 150, 68, 24, "Own", (cur == 0) and "on" or nil)
      end
    end
    function P.touch(st, ts)
      L.uniform(G.origin[1], G.origin[2])
      for _, it in ipairs(items) do
        if L.hit(ts, it[3] - 2, it[4] - 3, 34, 22) then
          L.uniform(nil, nil)
          cur = it[2]; onPick(cur, st.rev); return true
        end
      end
      L.uniform(nil, nil)
      if L.hit(ts, 206, 116, 68, 30) then cur = (kind == "trim") and -1 or 0; onPick(cur, st.rev); return true end
      if kind == "trim" then
        if L.hit(ts, 206, 146, 68, 30) then cur = 0; onPick(0); return true end
        return nil
      end
      if L.hit(ts, 166, 146, 72, 30) then st.rev = false; onPick(cur, false); return true end
      if L.hit(ts, 240, 146, 72, 30) then st.rev = true; onPick(cur, true); return true end
      if L.hit(ts, 0, 222, 66, 30) then
        local list = {}
        for n = 1, 64 do local id = M.src("ls" .. n); if id ~= 0 then list[#list + 1] = { id, "L" .. n } end end
        return U.picker("Logic switch", list, cur, function(v) cur = v; onPick(v, st.rev) end)
      end
      if L.hit(ts, 382, 222, 66, 30) then
        return U.picker(title, U.sourceList(), cur, function(v) cur = v; onPick(v, st.rev) end)
      end
    end
    return P
  end
end
