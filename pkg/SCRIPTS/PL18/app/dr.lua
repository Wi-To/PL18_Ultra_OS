-- DR setup (PL18 8.4): table DR1..DRn  Function | Switch | Rate
-- each DR = an EdgeTX input line with a switch (higher priority than AFR)
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local RE = A.load("rateedit")
  local function drs()
    local r = {}
    for i = 0, 15 do
      local seen = {}
      for l = 0, M.inCount(i) - 1 do
        local e = model.getInput(i, l)
        if (e.switch or 0) ~= 0 and not seen[e.switch] then seen[e.switch] = true; r[#r + 1] = { i = i, sw = e.switch, w = e.weight } end
      end
    end
    return r
  end
  local P = {}
  function P.draw(st, s)
    U.header(s, "DR setting")
    st.top = st.top or 1
    local cols = { { "Function", 60, 130 }, { "Switch", 196, 130 }, { "Rate", 332, 110 } }
    for _, c in ipairs(cols) do L.dtext(X(c[2] + c[3] / 2), Y(30), c[1], SMLSIZE + C.GREY + CENTER) end
    local list = drs()
    for r = 0, 4 do
      local d = list[st.top + r]
      local y = 46 + r * 34
      if d then
        L.text(6, y + 6, "DR" .. (st.top + r) .. ":", C.WHITE)
        U.box(60, y, 130, 30, string.gsub(U.inName(d.i + 1), "^I%d+ ", ""), false)
        U.box(196, y, 130, 30, U.swName(d.sw), false)
        U.box(332, y, 110, 30, d.w .. "%", false)
      end
    end
    if #list == 0 then L.ctext(0, 100, 446, 30, "No dual rates yet", C.GREY) end
    U.bar({ { "+ Add DR", nil, "on" }, { "Order / conditions", nil } })
  end
  function P.touch(st, ts)
    local list = drs()
    for r = 0, 4 do
      local d = list[st.top + r]
      if d and L.hit(ts, 0, 46 + r * 34, 446, 34) then
        if L.hit(ts, 196, 46 + r * 34, 130, 34) then
          return U.picker("DR switch", U.switchList(), d.sw, function(v)
            if v == 0 then return end
            for l = 0, M.inCount(d.i) - 1 do local e = model.getInput(d.i, l); if e.switch == d.sw then M.inUpdate(d.i, l, { switch = v }) end end
          end)
        end
        return RE(d.i, d.sw, "DR" .. (st.top + r) .. "-" .. string.gsub(U.inName(d.i + 1), "^I%d+ ", ""))
      end
    end
    if L.hit(ts, 223, U.BAR_Y, 223, 30) then
      -- line order (first active line wins) and condition filter per line
      return U.form({ title = "DR order", fields = function()
        local f = {}
        for i = 0, 15 do
          local n = M.inCount(i)
          if n > 1 then
            f[#f + 1] = { t = "head", label = U.inName(i + 1) }
            for l = 0, n - 1 do
              local e = model.getInput(i, l)
              local lab = string.format("L%d  %s  %d%%", l + 1, (e.switch or 0) ~= 0 and U.swName(e.switch) or "base", e.weight or 0)
              if l > 0 then
                f[#f + 1] = { t = "act", label = lab, btn = "Up", run = function()
                  local a, b = model.getInput(i, l - 1), model.getInput(i, l)
                  model.deleteInput(i, l); model.deleteInput(i, l - 1)
                  model.insertInput(i, l - 1, b); model.insertInput(i, l, a)
                  return true end }
              else
                f[#f + 1] = { t = "info", label = lab, value = function() return "first" end }
              end
              f[#f + 1] = { t = "choice", label = "   active in", list = { "All conditions", "C1", "C2", "C3", "C4", "C5" },
                get = function() local fm = (model.getInput(i, l) or {}).flightModes or 0
                  if fm == 0 then return 1 end
                  for k = 0, 4 do if fm == (511 ~ (1 << k)) then return k + 2 end end
                  return 1 end,
                set = function(v) M.inUpdate(i, l, { flightModes = (v == 1) and 0 or (511 ~ (1 << (v - 2))) }) end }
            end
          end
        end
        if #f == 0 then f[1] = { t = "info", label = "Add a DR first", value = function() return "" end } end
        return f
      end, hint = "The first active line of a function is used" })
    end
    if L.hit(ts, 0, U.BAR_Y, 223, 30) then
      local list2 = {}
      for i = 0, 15 do if M.inCount(i) > 0 then list2[#list2 + 1] = { i, U.inName(i + 1) } end end
      return U.picker("DR function", list2, -1, function(i)
        local base = model.getInput(i, M.inCount(i) - 1)
        local sw = M.sw("SC", -1)
        model.insertInput(i, 0, { name = "", inputName = base.inputName, source = base.source, weight = 70, offset = 0,
          switch = (sw ~= 0) and sw or 1, curveType = 1, curveValue = 20, side = 3, trimSource = base.trimSource or 0, flightModes = 0 })
        L.toast("DR added - set its switch")
      end)
    end
  end
  function P.slide(st, ts) U.slideScroll(st, ts, #drs(), 5, 34) end
  return P
end
