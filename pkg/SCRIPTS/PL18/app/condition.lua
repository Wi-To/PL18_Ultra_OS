-- Condition (PL18 8.2): list of conditions + Rename / Set switch /
-- New/Copy / Delete / << >> (order). Conditions = EdgeTX flight modes.
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local function g(i) return model.getFlightMode(i) or {} end
  local function set(i, p)
    local f = g(i); for k, v in pairs(p) do f[k] = v end
    model.setFlightMode(i, { name = f.name or "", switch = f.switch or 0, fadeIn = f.fadeIn or 0, fadeOut = f.fadeOut or 0 })
  end
  local function defined(i) local f = g(i); return i == 0 or (f.switch or 0) ~= 0 or (f.name or "") ~= "" end
  local function list() local r = {}; for i = 0, 8 do if defined(i) then r[#r + 1] = i end end; return r end
  local P = {}
  function P.draw(st, s)
    U.header(s, "Condition")
    local l = list()
    st.sel = st.sel or 1
    if st.sel > #l then st.sel = #l end
    local cur = getFlightMode()
    for k, i in ipairs(l) do
      local y = 24 + (k - 1) * 36
      local f = g(i)
      if k == st.sel then L.rect(0, y, 270, 36, lcd.RGB(10, 72, 56)) end
      if cur == i then L.circle(8, y + 18, 3, C.GREEN) end
      L.vtext(16, y + 18, (k) .. ":  " .. ((f.name ~= "" and f.name) or "Normal"), C.WHITE)
      if i > 0 then L.dtext(X(266), Y(y + 18), U.swName(f.switch), SMLSIZE + C.GREY + RIGHT + VCENTER) end
      L.line(0, y + 35, 270, y + 35, C.PANEL)
    end
    local selI = l[st.sel]
    U.button(284, 30, 156, 34, "Rename")
    U.button(284, 72, 156, 34, "Set switch", (selI == 0) and "dim" or nil)
    U.button(284, 114, 156, 34, "New/Copy", (#l >= 9) and "dim" or nil)
    U.button(284, 156, 156, 34, "Delete", (selI == 0) and "dim" or "danger")
    U.button(284, 206, 74, 34, "<<"); U.button(366, 206, 74, 34, ">>")
  end
  local function swap(a, b)
    local fa, fb = g(a), g(b)
    set(a, { name = fb.name, switch = fb.switch, fadeIn = fb.fadeIn, fadeOut = fb.fadeOut })
    set(b, { name = fa.name, switch = fa.switch, fadeIn = fa.fadeIn, fadeOut = fa.fadeOut })
  end
  function P.touch(st, ts)
    local l = list()
    for k = 1, #l do if L.hit(ts, 0, 24 + (k - 1) * 36, 270, 36) then st.sel = k; return true end end
    local i = l[st.sel]
    if L.hit(ts, 284, 26, 156, 42) then
      return U.keyboard("Rename", g(i).name or "", 10, function(v) set(i, { name = v }) end)
    end
    if i > 0 and L.hit(ts, 284, 68, 156, 42) then
      return U.picker("Condition switch", U.switchList(), g(i).switch, function(v) set(i, { switch = v }) end)
    end
    if L.hit(ts, 284, 110, 156, 42) then
      for j = 1, 8 do
        if not defined(j) then
          local f = g(i)
          local sw = M.sw("SE", -1 + (j - 1) % 3)
          set(j, { name = ((f.name ~= "" and f.name) or "Normal") .. (j + 1), switch = (sw ~= 0) and sw or 1, fadeIn = f.fadeIn, fadeOut = f.fadeOut })
          st.sel = #list()
          L.toast("Condition " .. (j + 1) .. " created - set its switch")
          return true
        end
      end
      L.toast("All 9 conditions used"); return true
    end
    if i > 0 and L.hit(ts, 284, 152, 156, 42) then
      return U.confirm("Delete condition\n" .. ((g(i).name ~= "" and g(i).name) or ("C" .. (i + 1))) .. "?", function()
        set(i, { name = "", switch = 0, fadeIn = 0, fadeOut = 0 }); st.sel = math.max(1, st.sel - 1); return true end)
    end
    if L.hit(ts, 284, 202, 74, 42) and st.sel > 2 then swap(l[st.sel], l[st.sel - 1]); st.sel = st.sel - 1; return true end
    if L.hit(ts, 366, 202, 74, 42) and st.sel > 1 and st.sel < #l then swap(l[st.sel], l[st.sel + 1]); st.sel = st.sel + 1; return true end
    return true
  end
  function P.key(st, ev)
    local l = list()
    if ev == EVT_VIRTUAL_NEXT then st.sel = math.min(#l, st.sel + 1) elseif ev == EVT_VIRTUAL_PREV then st.sel = math.max(1, st.sel - 1)
    elseif ev == EVT_VIRTUAL_ENTER then return U.keyboard("Rename", g(l[st.sel]).name or "", 10, function(v) set(l[st.sel], { name = v }) end)
    else return nil end
    return true
  end
  return P
end
