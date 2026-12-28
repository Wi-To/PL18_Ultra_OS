-- Assignment map: every switch / knob used by the model and what uses it
-- (mixes, inputs, logical switches, special functions, conditions, timers).
return function(L, U, M, A)
  local function scan()
    local use, order = {}, {}
    local function add(sw, what, isSrc)
      if not sw or sw == 0 then return end
      local name = isSrc and U.srcName(sw) or U.swName(sw)
      if not name or name == "--" then return end
      name = string.gsub(name, "^!", "")
      if not use[name] then use[name] = {}; order[#order + 1] = name end
      local l = use[name]
      if #l < 6 then l[#l + 1] = what end
    end
    local function isCtl(src)
      local n = U.srcName(src) or ""
      return string.match(n, "^S[A-H]") or string.match(n, "^S%d") or n == "6POS" or n == "LS" or n == "RS"
    end
    for ch = 0, 15 do
      for i = 0, M.mixCount(ch) - 1 do
        local m = model.getMix(ch, i)
        if m then
          add(m.switch, "CH" .. (ch + 1) .. " " .. (m.name ~= "" and m.name or "mix"))
          if isCtl(m.source) then add(m.source, "CH" .. (ch + 1) .. " source", true) end
        end
      end
    end
    for i = 0, 31 do
      for j = 0, M.inCount(i) - 1 do
        local e = model.getInput(i, j)
        if e then add(e.switch, "Input " .. (e.inputName or i + 1) .. " rate") end
      end
    end
    for i = 0, 63 do
      local s = model.getLogicalSwitch(i)
      if s and (s.func or 0) ~= 0 then add(s["and"], "L" .. (i + 1) .. " AND") end
      local f = model.getCustomFunction(i)
      if f and (f.switch or 0) ~= 0 then add(f.switch, "SF" .. (i + 1)) end
    end
    for k = 1, 8 do
      local fm = model.getFlightMode(k)
      if fm and (fm.switch or 0) ~= 0 then add(fm.switch, "Condition " .. (fm.name ~= "" and fm.name or (k + 1))) end
    end
    local S = A.MSW
    if S then
      S.load()
      for i = 1, S.n do if S.items[i].sw ~= 0 then add(S.items[i].sw, "MultiSwitch F" .. i) end end
      for k = 1, 6 do if S.scenes[k].sw ~= 0 then add(S.scenes[k].sw, "Scene S" .. k) end end
    end
    table.sort(order)
    return use, order
  end
  return U.form({ title = "Assignment map", fields = function(st)
    if not st.use or getTime() - (st.t or 0) > 300 then st.use, st.order = scan(); st.t = getTime() end
    local f = {}
    for _, n in ipairs(st.order) do
      local l = st.use[n]
      f[#f + 1] = { t = "head", label = n .. "  (" .. #l .. ")" }
      for _, w in ipairs(l) do f[#f + 1] = { t = "info", label = "   " .. w, value = function() return "" end } end
    end
    if #f == 0 then f[1] = { t = "info", label = "No switches used yet", value = function() return "" end } end
    return f
  end })
end
