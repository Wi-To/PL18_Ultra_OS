-- Per-condition channel value (gyro gain, governor, channel offset).
-- Lines "<prefix><n>" source MAX, active only in condition n.
-- Returns constructor(title, tag | ch, prefix, label, def, hint)
return function(L, U, M, A)
  return function(title, target, prefix, label, def, hint)
    local function ch() return type(target) == "number" and target or M.chOf(target) end
    local function mask(n) return 511 - math.floor(2 ^ (n - 1)) end   -- active only in FM n-1
    local function get(n)
      local c = ch(); if not c then return nil end
      local i, m = M.mixFind(c, prefix .. n)
      return m and m.weight or nil
    end
    local function set(n, v)
      local c = ch(); if not c then return end
      local i = M.mixFind(c, prefix .. n)
      if i then M.mixUpdate(c, i, { weight = v })
      else M.mixAdd(c, { name = prefix .. n, source = M.src("max"), weight = v, flightModes = mask(n), carryTrim = false }) end
    end
    local function clear(n)
      local c = ch(); if not c then return end
      local i = M.mixFind(c, prefix .. n); if i then M.mixDel(c, i) end
    end
    local function fields()
      local c = ch()
      if not c then return { { t = "info", label = "No " .. tostring(target) .. " channel", value = function() return "Model type" end } } end
      local list = { { t = "info", label = "Channel", value = function() return U.chName(c + 1) end } }
      local cur = getFlightMode()
      for n = 1, 9 do
        local fm = model.getFlightMode(n - 1) or {}
        if n == 1 or (fm.switch or 0) ~= 0 or get(n) then
          list[#list + 1] = { t = "num", label = "C" .. n .. " " .. (fm.name or ""), min = -100, max = 100, color = (cur == n - 1) and L.C.MINT or nil,
            fmt = function(v) return v and (v .. "%") or "---" end,
            get = function() return get(n) or def end, set = function(v) set(n, v) end }
        end
      end
      list[#list + 1] = { t = "act", label = "Remove " .. label .. " values", btn = "Clear", style = "danger", confirm = true,
        run = function() for n = 1, 9 do clear(n) end; return true end }
      return list
    end
    return U.form({ title = title, fields = fields, hint = hint or (label .. " per condition (C1 = default)") })
  end
end
