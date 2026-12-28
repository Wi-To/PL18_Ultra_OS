---------------------------------------------------------------------------
-- PL18 Ultra UI  -  PL18-style toolkit
-- Chrome (status bar, mint title, right column with < and home), PL18 list
-- rows with check boxes, value detail pages with big mint - / + pills
-- (hold to repeat), radio-button lists, "Are you sure?" popups, PL18
-- keyboard, range tracks with markers.
--
-- App protocol (runner in apps.lua):
--   draw(st, s)  key(st, ev)  touch(st, ts)  slide(st, ts)
--   press(st, ts) on finger down, release(st) on finger up, tick(st) each frame
-- key/touch return: nil | true | "back" | "home" | app table | module name |
-- U.confirm(...) modal
---------------------------------------------------------------------------
return function(L)
  local U = {}
  local C = L.C
  local X, Y = L.X, L.Y
  local floor, max, min, abs = math.floor, math.max, math.min, math.abs
  local fmt = string.format

  U.CW = 450               -- content width (right column 450..480)
  U.ROW_Y, U.ROW_H = 24, 36
  U.BAR_Y = 246
  local SEL = lcd.RGB(10, 72, 56)       -- PL18 selected row teal
  local BOX = lcd.RGB(36, 50, 55)       -- value box
  local BOXLN = lcd.RGB(70, 90, 96)

  -- ------------------------------------------------------------- chrome
  -- o.toggle = { get = fn, set = fn } draws the PL18 enable toggle
  function U.header(s, title, o)
    L.rect(0, 0, 480, 272, C.BG)
    L.statusBar(s, false, true)
    L.rect(300, 0, 152, 22, C.MINT)
    L.ctext(300, 0, 152, 22, title, BOLD + C.BLACK)
    -- right column
    L.rect(452, 0, 28, 272, C.BG)
    L.line(451, 24, 451, 272, C.PANEL)
    L.thick(470, 5, 462, 11, 2, C.WHITE)
    L.thick(462, 11, 470, 17, 2, C.WHITE)
    -- home (circular arrow) at the bottom
    lcd.drawCircle(X(466), Y(255), math.max(6, L.S(8)), C.WHITE)
    lcd.drawCircle(X(466), Y(255), math.max(5, L.S(7)), C.WHITE)
    L.circle(466, 255, 2, C.WHITE)
    if o and o.toggle then
      local on = o.toggle.get()
      L.rrect(454, 125, 24, 14, 7, on and C.WHITE or C.DGREY)
      L.circle(on and 471 or 461, 132, 5, on and C.MINT or C.PANEL)
      if on then L.thick(468, 132, 470, 134, 1, C.WHITE); L.thick(470, 134, 474, 129, 1, C.WHITE) end
    end
  end

  function U.backHit(ts) return L.hit(ts, 446, 0, 34, 40) end
  function U.homeHit(ts) return L.hit(ts, 446, 232, 34, 40) end
  function U.toggleHit(ts) return L.hit(ts, 450, 110, 30, 44) end

  -- ------------------------------------------------------------ graphs
  -- line graph of an array (false/nil = gap). o: color, min, max, grid,
  -- cursor (index), fill (bool), labels (bool), prec
  function U.range(data, o)
    local lo, hi
    for i = 1, #data do
      local v = data[i]
      if v then lo = (lo == nil or v < lo) and v or lo; hi = (hi == nil or v > hi) and v or hi end
    end
    if lo == nil then return nil end
    if o and o.min then lo = math.min(lo, o.min) end
    if o and o.max then hi = math.max(hi, o.max) end
    if hi - lo < 1e-6 then lo, hi = lo - 1, hi + 1 end
    local pad = (hi - lo) * 0.08
    return lo - pad, hi + pad
  end
  function U.fmtv(v, prec)
    if v == nil or v == false then return "--" end
    prec = prec or ((math.abs(v) < 10 and v ~= math.floor(v)) and 1 or 0)
    return string.format("%." .. prec .. "f", v)
  end
  function U.graph(x, y, w, h, data, o)
    o = o or {}
    L.rect(x, y, w, h, o.bg or lcd.RGB(10, 26, 20))
    local lo, hi = U.range(data, o)
    if o.grid ~= false then
      for k = 1, 3 do L.line(x, y + h * k / 4, x + w, y + h * k / 4, C.PANEL) end
      for k = 1, 5 do L.line(x + w * k / 6, y, x + w * k / 6, y + h, C.PANEL) end
    end
    L.frame(x, y, w, h, C.EDGE)
    if not lo then
      L.ctext(x, y, w, h, o.empty or "No data", C.GREY)
      return
    end
    local n = #data
    local function px(i) return x + 1 + (w - 2) * (i - 1) / math.max(1, (o.n or n) - 1) end
    local function py(v) return y + h - 1 - (h - 2) * (v - lo) / (hi - lo) end
    if lo < 0 and hi > 0 then L.line(x, py(0), x + w, py(0), C.DGREY) end
    local col = o.color or C.MINT
    local pxl, pyl
    -- thin data to about one point per pixel column
    local step = math.max(1, math.floor(n / (w * L.sx)))
    for i = 1, n, step do
      local v = data[i]
      if v then
        local cx, cy = px(i), py(v)
        if o.fill then L.line(cx, cy, cx, y + h - 1, o.fillc or C.MINTD) end
        if pxl then L.line(pxl, pyl, cx, cy, col) end
        pxl, pyl = cx, cy
      else pxl = nil end
    end
    if pxl and o.dot ~= false then L.circle(pxl, pyl, 3, col) end
    if o.labels ~= false then
      L.dtext(X(x + 3), Y(y + 1), U.fmtv(hi, o.prec), TINSIZE + C.GREY)
      L.dtext(X(x + 3), Y(y + h - 12), U.fmtv(lo, o.prec), TINSIZE + C.GREY)
    end
    if o.cursor and data[o.cursor] ~= nil then
      local cx = px(o.cursor)
      L.line(cx, y, cx, y + h, C.YELLOW)
      if data[o.cursor] then L.circle(cx, py(data[o.cursor]), 3, C.YELLOW) end
    end
    return lo, hi
  end
  -- tiny sparkline without decorations
  function U.spark(x, y, w, h, data, col)
    return U.graph(x, y, w, h, data, { grid = false, labels = false, color = col, bg = C.TILE, dot = false })
  end

  -- ------------------------------------------------------------ widgets
  function U.pill(x, y, w, h, label, on)
    L.rrect(x, y, w, h, h / 2, on == false and C.PANEL2 or C.MINT)
    if label == "+" or label == "-" then
      local cx, cy = x + w / 2, y + h / 2
      local c = (on == false) and C.GREY or C.BLACK
      L.thick(cx - 9, cy, cx + 9, cy, max(3, L.S(3)), c)
      if label == "+" then L.thick(cx, cy - 9, cx, cy + 9, max(3, L.S(3)), c) end
    else
      L.ctext(x, y, w, h, label, (on == false) and C.GREY or (BOLD + C.BLACK))
    end
  end

  -- value box (PL18 slate box, mint when selected / editing)
  function U.box(x, y, w, h, text, sel, outline)
    if sel then L.card(x, y, w, h, 5, C.MINT, nil, false)
    else L.card(x, y, w, h, 5, BOX, outline and C.MINT or C.EDGE) end
    L.ctext(x, y, w, h, text, sel and C.BLACK or C.WHITE)
  end

  function U.button(x, y, w, h, label, style)
    local bg, fg = BOX, C.WHITE
    local edge, hi = C.EDGE, nil
    if style == "on" then bg, fg, edge, hi = C.MINT, C.BLACK, nil, false
    elseif style == "danger" then bg, fg, edge, hi = C.REDBG, C.WHITE, C.RED, false
    elseif style == "dim" then bg, fg, edge = C.PANEL, C.DGREY, nil end
    L.card(x, y, w, h, 6, bg, edge, hi)
    L.ctext(x, y, w, h, label, fg)
  end

  function U.checkbox(x, y, on, round)
    if round then
      if on then
        L.circle(x, y, 10, C.MINT)
        L.thick(x - 5, y, x - 1, y + 4, 2, C.WHITE); L.thick(x - 1, y + 4, x + 6, y - 4, 2, C.WHITE)
      else
        L.ring(x, y, 10, C.GREY)
      end
    else
      L.frame(x - 10, y - 10, 20, 20, on and C.MINT or C.MINT)
      if on then
        L.rect(x - 10, y - 10, 20, 20, C.MINT)
        L.thick(x - 5, y, x - 1, y + 4, 2, C.WHITE); L.thick(x - 1, y + 4, x + 6, y - 4, 2, C.WHITE)
      end
    end
  end

  -- PL18 range track: value v (-lo..hi) as green fill from 0, optional
  -- orange markers {values}; scale labels at the ends
  function U.track(x, y, w, v, range, markers, labels)
    range = range or 100
    L.rrect(x, y, w, 9, 4, C.PANEL2)
    L.rframe(x, y, w, 9, 4, C.GREEN)
    local cx = x + w / 2
    L.line(cx, y + 1, cx, y + 8, C.GREEN)
    if v then
      local px = x + w / 2 + (w / 2 - 3) * max(-1, min(1, v / range))
      if px > cx then L.rect(cx, y + 2, px - cx, 5, C.GREEN) elseif px < cx then L.rect(px, y + 2, cx - px, 5, C.GREEN) end
    end
    for _, m in ipairs(markers or {}) do
      local px = x + w / 2 + (w / 2 - 3) * max(-1, min(1, m / range))
      L.tri(px - 4, y - 7, px + 4, y - 7, px, y - 1, lcd.RGB(255, 150, 20))
    end
    if labels ~= false then
      L.dtext(X(x + 2), Y(y + 15), "-" .. tostring(range), TINSIZE + C.GREY + VCENTER)
      L.dtext(X(cx), Y(y + 15), "0", TINSIZE + C.GREY + CENTER + VCENTER)
      L.dtext(X(x + w - 2), Y(y + 15), tostring(range), TINSIZE + C.GREY + RIGHT + VCENTER)
    end
  end

  -- big - / + pills, vertical at the right of the content (PL18 layout)
  U.MP = { x = 362, w = 80, h = 36, yPlus = 142, yMinus = 194 }
  function U.minusPlus(vertical)
    local m = U.MP
    if vertical == false then
      U.pill(40, 214, 90, 34, "-"); U.pill(170, 214, 90, 34, "+")
    else
      U.pill(m.x, m.yPlus, m.w, m.h, "+"); U.pill(m.x, m.yMinus, m.w, m.h, "-")
    end
  end
  function U.mpHit(ts, vertical)
    local m = U.MP
    if vertical == false then
      if L.hit(ts, 30, 206, 110, 50) then return -1 end
      if L.hit(ts, 160, 206, 110, 50) then return 1 end
      return nil
    end
    if L.hit(ts, m.x - 6, m.yPlus - 6, m.w + 12, m.h + 10) then return 1 end
    if L.hit(ts, m.x - 6, m.yMinus - 4, m.w + 12, m.h + 10) then return -1 end
    return nil
  end

  -- hold-to-repeat helper for +/- : call in press / release / tick
  function U.holdStart(st, dir) st.hold = { dir = dir, t0 = getTime(), last = getTime() } end
  function U.holdStop(st) st.hold = nil end
  function U.holdTick(st, apply)
    local h = st.hold
    if not h then return end
    local now = getTime()
    local held = now - h.t0
    if held > 45 and now - h.last >= 8 then
      h.last = now
      apply(h.dir * ((held > 250) and 10 or ((held > 140) and 5 or 1)))
    end
  end

  -- bottom bar of buttons (kept for curve editor etc.)
  function U.bar(list)
    L.rect(0, U.BAR_Y, U.CW, 272 - U.BAR_Y, C.BG)
    local n = #list
    if n == 0 then return end
    local w = U.CW / n
    for i = 1, n do
      local b = list[i]
      U.button((i - 1) * w + 3, U.BAR_Y + 3, w - 6, 272 - U.BAR_Y - 6, b[1], b[3])
    end
  end
  function U.barHit(list, ts)
    local n = #list
    if n == 0 or not L.hit(ts, 0, U.BAR_Y, U.CW, 272 - U.BAR_Y) then return nil end
    local w = U.CW / n
    for i = 1, n do
      if L.hit(ts, (i - 1) * w, U.BAR_Y, w, 272 - U.BAR_Y) then return list[i] end
    end
  end

  -- "Condition 1: Normal" line under the status bar
  function U.condLine(s, y)
    L.text(6, y or 26, "Condition " .. (s.fm + 1) .. ":  " .. ((s.fmName ~= "") and s.fmName or "Normal"), C.WHITE)
  end

  -- ------------------------------------------------------------ modal
  -- returns a modal descriptor the runner shows over the current page
  function U.confirm(text, onYes)
    return { modal = true, text = text or "Are you sure?", yes = onYes }
  end
  function U.drawModal(m)
    L.rrect(103, 74, 260, 120, 10, C.BLACK)              -- soft drop shadow
    L.card(100, 70, 260, 120, 10, C.PANEL2, C.MINT)
    L.rect(112, 71, 236, 3, C.MINT)
    local lines = {}
    for part in string.gmatch(m.text, "[^\n]+") do lines[#lines + 1] = part end
    for i, t in ipairs(lines) do L.ctext(100, 78 + (i - 1) * 22, 260, 22, t, C.WHITE) end
    U.button(130, 146, 80, 32, "Yes", "on"); U.button(250, 146, 80, 32, "No")
  end
  function U.modalHit(m, ts)
    if L.hit(ts, 125, 140, 90, 44) then return "yes" end
    if L.hit(ts, 245, 140, 90, 44) then return "no" end
    return nil
  end

  -- ------------------------------------------------------- name helpers
  function U.srcName(v)
    if not v or v == 0 then return "--" end
    local ok, n = pcall(getSourceName, v)
    if ok and n then return n end
    return "Src" .. v
  end
  function U.swName(v)
    if not v or v == 0 then return "(Off)" end
    local ok, n = pcall(getSwitchName, v)
    if ok and n then return n end
    return "Sw" .. v
  end

  function U.sourceList()
    if not U._src then
      local list = { { 0, "--" } }
      for i, name in sources() do if i ~= 0 then list[#list + 1] = { i, name } end end
      U._src = list
    end
    return U._src
  end
  function U.switchList()
    if not U._sw then
      local pos, neg = { { 0, "(Off)" } }, {}
      for i, name in switches() do
        if i > 0 then pos[#pos + 1] = { i, name } elseif i < 0 then neg[#neg + 1] = { i, name } end
      end
      for k = #neg, 1, -1 do pos[#pos + 1] = neg[k] end
      U._sw = pos
    end
    return U._sw
  end
  function U.invalidateLists() U._src, U._sw = nil, nil end

  local function indexOf(list, v)
    for i = 1, #list do if list[i][1] == v then return i end end
    return 1
  end
  U.indexOf = indexOf

  function U.scrollbar(top, rows, n, y0, h)
    if n <= rows then return end
    y0, h = y0 or 24, h or 220
    L.rect(446, y0, 4, h, C.PANEL)
    local th = max(16, h * rows / n)
    local ty = y0 + (h - th) * ((top - 1) / max(1, n - rows))
    L.rect(446, ty, 4, th, C.GREY)
  end
  function U.slideScroll(st, ts, n, rows, rh)
    if ts and ts.slideY and ts.slideY ~= 0 then
      st.acc = (st.acc or 0) - ts.slideY
      local step = Y(rh)
      while st.acc > step do st.top = min(max(1, n - rows + 1), st.top + 1); st.acc = st.acc - step end
      while st.acc < -step do st.top = max(1, st.top - 1); st.acc = st.acc + step end
    end
  end

  -- ------------------------------------------------- radio-button list
  -- PL18 selection list: rows with a round check on the right
  function U.picker(title, list, cur, onPick)
    local P = { title = title }
    local rows, rh = 6, 37
    function P.draw(st, s)
      U.header(s, title)
      if not st.init then
        st.sel = indexOf(list, cur); st.top = max(1, st.sel - 2); st.init = true
      end
      if st.top > max(1, #list - rows + 1) then st.top = max(1, #list - rows + 1) end
      for r = 0, rows - 1 do
        local i = st.top + r
        local it = list[i]
        if not it then break end
        local y = 24 + r * rh
        if i == st.sel and st.keys then L.rect(0, y, 446, rh, SEL) end
        L.vtext(6, y + rh / 2, it[2], C.WHITE)
        U.checkbox(426, y + rh / 2, it[1] == cur, true)
        L.line(0, y + rh - 1, 446, y + rh - 1, C.PANEL)
      end
      U.scrollbar(st.top, rows, #list)
    end
    function P.key(st, ev)
      st.keys = true
      if ev == EVT_VIRTUAL_NEXT then st.sel = min(#list, st.sel + 1)
      elseif ev == EVT_VIRTUAL_PREV then st.sel = max(1, st.sel - 1)
      elseif ev == EVT_VIRTUAL_NEXT_PAGE then st.sel = min(#list, st.sel + rows)
      elseif ev == EVT_VIRTUAL_PREV_PAGE then st.sel = max(1, st.sel - rows)
      elseif ev == EVT_VIRTUAL_ENTER then onPick(list[st.sel][1]); return "back"
      else return nil end
      if st.sel < st.top then st.top = st.sel end
      if st.sel > st.top + rows - 1 then st.top = st.sel - rows + 1 end
      return true
    end
    function P.touch(st, ts)
      for r = 0, rows - 1 do
        if L.hit(ts, 0, 24 + r * rh, 446, rh) and list[st.top + r] then
          onPick(list[st.top + r][1]); return "back"
        end
      end
    end
    function P.slide(st, ts) U.slideScroll(st, ts, #list, rows, rh) end
    return P
  end

  -- --------------------------------------------------- number detail page
  -- PL18 value page: label, value box, track, big - / + (hold to repeat)
  -- f = { label, get, set, min, max, step, fmt, track = range|nil, unit }
  function U.numEditor(f, title)
    local P = { title = title or f.label }
    local function bump(d)
      local v = (f.get() or 0) + d * (f.step or 1)
      v = max(f.min or -1000000, min(f.max or 1000000, v))
      f.set(v)
    end
    function P.draw(st, s)
      U.header(s, P.title)
      local v = f.get()
      L.text(8, 34, f.label, C.WHITE)
      U.box(300, 30, 110, 30, v and (f.fmt and f.fmt(v) or tostring(v)) or "--", true)
      local lo, hi = f.min or -100, f.max or 100
      local range = max(abs(lo), abs(hi))
      if f.track ~= false and range > 0 then
        U.track(20, 92, 410, v and (v * 100 / range) or 0, 100, nil, false)
        L.dtext(X(20), Y(116), f.fmt and f.fmt(lo) or tostring(lo), SMLSIZE + C.GREY + VCENTER)
        L.dtext(X(430), Y(116), f.fmt and f.fmt(hi) or tostring(hi), SMLSIZE + C.GREY + RIGHT + VCENTER)
      end
      if f.note then L.text(8, 140, f.note, SMLSIZE + C.GREY) end
      U.minusPlus(false)
      U.pill(300, 214, 110, 34, "Default", f.default ~= nil and f.get() ~= f.default)
    end
    function P.key(st, ev)
      if ev == EVT_VIRTUAL_NEXT then bump(1) elseif ev == EVT_VIRTUAL_PREV then bump(-1)
      elseif ev == EVT_VIRTUAL_NEXT_PAGE then bump(10) elseif ev == EVT_VIRTUAL_PREV_PAGE then bump(-10)
      elseif ev == EVT_VIRTUAL_ENTER then return "back"
      else return nil end
      return true
    end
    function P.press(st, ts)
      local d = U.mpHit(ts, false)
      if d then U.holdStart(st, d) end
    end
    function P.release(st) U.holdStop(st) end
    function P.tick(st) U.holdTick(st, bump) end
    function P.touch(st, ts)
      local d = U.mpHit(ts, false)
      if d then bump(d); return true end
      if f.default ~= nil and L.hit(ts, 300, 210, 110, 42) then
        if f.get() == f.default then L.toast("Already at default") else f.set(f.default) end
        return true
      end
    end
    return P
  end

  -- ----------------------------------------------------------- keyboard
  local ROWS = { "1234567890", "qwertyuiop", "asdfghjkl", "zxcvbnm" }
  function U.keyboard(title, init, maxlen, onDone)
    local K = { title = title }
    local function keyRect(r, c)
      local n = #ROWS[r]
      local w = 44
      local x0 = 4 + (10 - n) * w / 2 + ((r == 4) and w / 2 or 0)
      return x0 + (c - 1) * w, 64 + (r - 1) * 36, w - 4, 32
    end
    function K.draw(st, s)
      U.header(s, title)
      st.text = st.text or (init or "")
      L.rect(4, 26, 442, 32, BOX)
      L.vtext(12, 42, st.text .. "_", MIDSIZE + C.WHITE)
      L.dtext(X(440), Y(42), #st.text .. "/" .. maxlen, SMLSIZE + C.GREY + RIGHT + VCENTER)
      for r = 1, 4 do
        for c = 1, #ROWS[r] do
          local x, y, w, h = keyRect(r, c)
          local ch = string.sub(ROWS[r], c, c)
          if st.shift then ch = string.upper(ch) end
          L.rect(x, y, w, h, C.WHITE)
          L.ctext(x, y, w, h, ch, C.BLACK)
        end
      end
      -- shift, backspace, row 5
      L.rect(4, 172, 40, 32, st.shift and C.MINT or C.WHITE); L.ctext(4, 172, 40, 32, "^", BOLD + C.BLACK)
      L.rect(400, 172, 44, 32, C.WHITE); L.ctext(400, 172, 44, 32, "<x", BOLD + C.BLACK)
      L.rect(4, 208, 44, 32, C.WHITE); L.ctext(4, 208, 44, 32, ".", C.BLACK)
      L.rect(52, 208, 250, 32, C.WHITE); L.ctext(52, 208, 250, 32, "space", C.BLACK)
      L.rect(306, 208, 40, 32, C.WHITE); L.ctext(306, 208, 40, 32, "-", C.BLACK)
      L.rect(350, 208, 94, 32, C.MINT); L.ctext(350, 208, 94, 32, "Enter", BOLD + C.BLACK)
    end
    local function add(st, ch) if #st.text < maxlen then st.text = st.text .. ch end end
    function K.touch(st, ts)
      for r = 1, 4 do
        for c = 1, #ROWS[r] do
          local x, y, w, h = keyRect(r, c)
          if L.hit(ts, x, y, w + 4, h + 4) then
            local ch = string.sub(ROWS[r], c, c)
            if st.shift then ch = string.upper(ch); st.shift = false end
            add(st, ch); return true
          end
        end
      end
      if L.hit(ts, 4, 172, 40, 32) then st.shift = not st.shift; return true end
      if L.hit(ts, 400, 172, 44, 32) then st.text = string.sub(st.text, 1, -2); return true end
      if L.hit(ts, 4, 208, 44, 32) then add(st, "."); return true end
      if L.hit(ts, 52, 208, 250, 32) then add(st, " "); return true end
      if L.hit(ts, 306, 208, 40, 32) then add(st, "-"); return true end
      if L.hit(ts, 350, 208, 94, 32) then onDone(st.text); return "back" end
    end
    function K.key(st, ev) if ev == EVT_VIRTUAL_ENTER then onDone(st.text); return "back" end end
    return K
  end

  -- -------------------------------------------------------------- forms
  -- field kinds: num, choice, src, sw, bool, text, link, act, info, pair, head
  local function valueText(f)
    local t = f.t
    if t == "num" then
      local v = f.get(); if v == nil then return "--" end
      return f.fmt and f.fmt(v) or tostring(v)
    elseif t == "choice" then return f.list[f.get()] or "?"
    elseif t == "src" then return U.srcName(f.get())
    elseif t == "sw" then return U.swName(f.get())
    elseif t == "text" then local v = f.get() or ""; return v ~= "" and v or "--"
    elseif t == "link" then
      local v = f.value and f.value() or ""
      return (v == "") and ">" or v
    elseif t == "info" then return f.value and f.value() or ""
    end
    return ""
  end
  U.valueText = valueText

  local function stepField(f, d)
    if f.t == "num" then
      f.set(max(f.min or -1000000, min(f.max or 1000000, (f.get() or 0) + d * (f.step or 1))))
    elseif f.t == "choice" then
      f.set(max(1, min(#f.list, f.get() + d)))
    end
  end

  local function openField(f, st)
    local t = f.t
    if t == "bool" then f.set(not f.get()); return true end
    if t == "link" then return f.open() end
    if t == "act" then
      if f.confirm then return U.confirm(f.confirmText or "Are you sure?", function() return f.run() end) end
      return f.run() or true
    end
    if t == "src" then return U.picker(f.label, f.list or U.sourceList(), f.get(), function(v) f.set(v) end) end
    if t == "sw" then return U.picker(f.label, U.switchList(), f.get(), function(v) f.set(v) end) end
    if t == "text" then return U.keyboard(f.label, f.get() or "", f.max or 10, function(v) f.set(v) end) end
    if t == "choice" then
      local list = {}
      for i, n in ipairs(f.list) do list[i] = { i, n } end
      return U.picker(f.label, list, f.get(), function(v) f.set(v) end)
    end
    if t == "num" then return U.numEditor(f) end
    return true
  end
  U.openField = openField

  -- spec: title, fields (list | fn(st)), buttons (bottom), hint, boxX, boxW,
  -- rowH, toggle = { get, set }, onDraw, top, empty
  function U.form(spec)
    local F = { title = spec.title, spec = spec }
    local rowH = spec.rowH or U.ROW_H
    local function fields(st)
      if type(spec.fields) == "function" then return spec.fields(st) end
      return spec.fields
    end
    F.fields = fields
    local function buttons(st)
      if type(spec.buttons) == "function" then return spec.buttons(st) end
      return spec.buttons or {}
    end
    local function rows(st)
      local bottom = (#buttons(st) > 0 or spec.hint) and U.BAR_Y or 272
      return floor((bottom - (spec.top or U.ROW_Y)) / rowH)
    end

    function F.draw(st, s)
      U.header(s, spec.title, { toggle = spec.toggle })
      local list = fields(st)
      st.sel = st.sel or 1
      st.top = st.top or 1
      if st.sel > #list then st.sel = max(1, #list) end
      if spec.onDraw then spec.onDraw(st, s) end
      local y0 = spec.top or U.ROW_Y
      local nr = rows(st)
      local bx, bw = spec.boxX or 290, spec.boxW or 150
      if bx + bw > 442 then bw = 442 - bx end
      for r = 0, nr - 1 do
        local i = st.top + r
        local f = list[i]
        if not f then break end
        local y = y0 + r * rowH
        local cy = y + rowH / 2
        local selected = (i == st.sel) and st.keys
        if selected then L.rect(0, y, 446, rowH, SEL) end
        if f.t == "head" then
          L.vtext(6, cy, f.label, BOLD + C.MINT)
        else
          L.vtext(6, cy, f.label, f.color or C.WHITE)
          if f.sub then L.dtext(X(6 + (f.subx or 120)), Y(cy), f.sub, SMLSIZE + C.GREY + VCENTER) end
        end
        if f.t == "bool" then
          if f.valueText then L.dtext(X(bx), Y(cy), ": " .. f.valueText(f.get()), C.WHITE + VCENTER) end
          U.checkbox(bx + bw - 12, cy, f.get(), f.round)
        elseif f.t == "act" then
          U.button(bx, y + 5, bw, rowH - 10, f.value and f.value() or f.btn or "Run", f.style)
        elseif f.t == "info" then
          L.dtext(X(bx + bw), Y(cy), valueText(f), C.GREY + RIGHT + VCENTER)
        elseif f.t == "pair" then
          local hw = bw / 2 - 2
          U.box(bx, y + 5, hw, rowH - 10, valueText(f.a), false)
          U.box(bx + hw + 4, y + 5, hw, rowH - 10, valueText(f.b), false)
        elseif f.t ~= "head" then
          U.box(bx, y + 5, bw, rowH - 10, valueText(f), false)
        end
        L.line(0, y + rowH - 1, 446, y + rowH - 1, C.PANEL)
      end
      U.scrollbar(st.top, nr, #list, y0, nr * rowH)
      if #list == 0 and spec.empty then L.ctext(0, 100, 446, 30, spec.empty, C.GREY) end
      local b = buttons(st)
      if #b > 0 then U.bar(b)
      elseif spec.hint then
        local hint = spec.hint
        if type(hint) == "function" then hint = hint() end
        L.ctext(0, U.BAR_Y, 446, 272 - U.BAR_Y, hint, SMLSIZE + C.GREY)
      end
    end

    local function skip(f) return f.t == "head" or f.t == "info" end
    function F.key(st, ev)
      local list = fields(st)
      local f = list[st.sel]
      st.keys = true
      local nr = rows(st)
      if ev == EVT_VIRTUAL_NEXT then
        repeat st.sel = min(#list, st.sel + 1) until st.sel == #list or not skip(list[st.sel])
      elseif ev == EVT_VIRTUAL_PREV then
        repeat st.sel = max(1, st.sel - 1) until st.sel == 1 or not skip(list[st.sel])
      elseif ev == EVT_VIRTUAL_ENTER and f then
        if f.t == "pair" then return U.numEditor(f.a, f.label) end
        return openField(f, st)
      else
        return nil
      end
      if st.sel < st.top then st.top = st.sel end
      if st.sel > st.top + nr - 1 then st.top = st.sel - nr + 1 end
      return true
    end

    function F.touch(st, ts)
      local list = fields(st)
      if spec.toggle and U.toggleHit(ts) then spec.toggle.set(not spec.toggle.get()); return true end
      local b = U.barHit(buttons(st), ts)
      if b then return b[2] and b[2](st) or true end
      local y0 = spec.top or U.ROW_Y
      local bx, bw = spec.boxX or 290, spec.boxW or 150
      if bx + bw > 442 then bw = 442 - bx end
      for r = 0, rows(st) - 1 do
        local i = st.top + r
        local f = list[i]
        if f and L.hit(ts, 0, y0 + r * rowH, 446, rowH) then
          if skip(f) then return true end
          st.sel = i
          if f.t == "pair" then
            local right = L.hit(ts, bx + bw / 2, 0, 480, 272)
            return U.numEditor(right and f.b or f.a, f.label .. (right and " (up)" or " (down)"))
          end
          return openField(f, st)
        end
      end
      return nil
    end

    function F.slide(st, ts) U.slideScroll(st, ts, #fields(st), rows(st), rowH) end
    F.spec = spec
    return F
  end

  -- ------------------------------------------------------------ formats
  function U.pctFmt(v) return v .. "%" end
  function U.tenthFmt(v) return fmt("%.1f%%", v / 10) end
  function U.secFmt(v) return fmt("%.1fs", v / 10) end
  function U.timeFmt(v)
    local a = abs(v)
    return fmt("%s%02d:%02d", v < 0 and "-" or "", floor(a / 60), a % 60)
  end

  -- channel label "CH1 (AILE)" (PL18 style)
  local DEF = { "AILE", "ELEV", "THRO", "RUDD" }
  function U.chFn(i)
    local o = model.getOutput(i - 1)
    local n = (o and o.name and o.name ~= "") and o.name or (DEF[i] or ("AUX." .. i))
    return n
  end
  function U.chName(i) return "CH" .. i .. "  (" .. U.chFn(i) .. ")" end
  function U.inName(i)
    local cnt = model.getInputsCount(i - 1)
    if cnt and cnt > 0 then
      local l = model.getInput(i - 1, 0)
      if l and l.inputName and l.inputName ~= "" then return "I" .. i .. " " .. l.inputName end
    end
    return "I" .. i
  end

  return U
end
