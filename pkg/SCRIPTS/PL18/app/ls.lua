-- Logic switches (PL18 manual 8.20): EdgeTX logical switches L1..L64
return function(L, U, M, A)
  local FN = { "---", "a=x", "a~x", "a>x", "a<x", "|a|>x", "|a|<x", "AND", "OR", "XOR", "Edge",
               "a=b", "a>b", "a<b", "|d|>x", "|d|>=x", "Timer", "Sticky" }
  -- operand kinds per function: v1, v2
  local KIND = {
    [1] = { "src", "num" }, [2] = { "src", "num" }, [3] = { "src", "num" }, [4] = { "src", "num" },
    [5] = { "src", "num" }, [6] = { "src", "num" }, [7] = { "sw", "sw" }, [8] = { "sw", "sw" }, [9] = { "sw", "sw" },
    [10] = { "sw", "num" }, [11] = { "src", "src" }, [12] = { "src", "src" }, [13] = { "src", "src" },
    [14] = { "src", "num" }, [15] = { "src", "num" }, [16] = { "num", "num" }, [17] = { "sw", "sw" },
  }
  local function g(i) return model.getLogicalSwitch(i) or {} end
  local function set(i, p)
    local s = g(i)
    for k, v in pairs(p) do s[k] = v end
    model.setLogicalSwitch(i, { func = s.func, v1 = s.v1, v2 = s.v2, v3 = s.v3, ["and"] = s["and"],
      delay = s.delay, duration = s.duration })
  end
  local function opField(i, which, kind, label)
    local key = (which == 1) and "v1" or "v2"
    if kind == "src" then
      return { t = "src", label = label, get = function() return g(i)[key] or 0 end, set = function(v) set(i, { [key] = v }) end }
    elseif kind == "sw" then
      return { t = "sw", label = label, get = function() return g(i)[key] or 0 end, set = function(v) set(i, { [key] = v }) end }
    end
    return { t = "num", label = label, min = -1024, max = 1024, get = function() return g(i)[key] or 0 end,
      set = function(v) set(i, { [key] = v }) end }
  end
  local function summary(i)
    local s = g(i)
    local f = s.func or 0
    if f == 0 then return "---" end
    local k = KIND[f] or { "num", "num" }
    local function op(kind, v)
      if kind == "src" then return U.srcName(v) elseif kind == "sw" then return U.swName(v) end
      return tostring(v)
    end
    return FN[f + 1] .. " " .. op(k[1], s.v1) .. " " .. op(k[2], s.v2)
  end
  local function lsPage(i)
    return U.form({ title = "L" .. (i + 1), fields = function()
      local s = g(i)
      local f = s.func or 0
      local list = {
        { t = "info", label = "State", value = function() return getLogicalSwitchValue(i) and "ON" or "off" end },
        { t = "choice", label = "Function", list = FN, get = function() return (g(i).func or 0) + 1 end,
          set = function(v) model.setLogicalSwitch(i, { func = v - 1, v1 = 0, v2 = 0, v3 = 0, ["and"] = 0, delay = 0, duration = 0 }) end },
      }
      if f > 0 then
        local k = KIND[f] or { "num", "num" }
        list[#list + 1] = opField(i, 1, k[1], "V1")
        list[#list + 1] = opField(i, 2, k[2], "V2")
        list[#list + 1] = { t = "sw", label = "AND switch", get = function() return g(i)["and"] or 0 end, set = function(v) set(i, { ["and"] = v }) end }
        list[#list + 1] = { t = "num", label = "Duration", min = 0, max = 250, fmt = U.secFmt, get = function() return g(i).duration or 0 end, set = function(v) set(i, { duration = v }) end }
        list[#list + 1] = { t = "num", label = "Delay", min = 0, max = 250, fmt = U.secFmt, get = function() return g(i).delay or 0 end, set = function(v) set(i, { delay = v }) end }
        list[#list + 1] = { t = "act", label = "Clear", btn = "Clear", style = "danger", confirm = true,
          run = function() model.setLogicalSwitch(i, { func = 0, v1 = 0, v2 = 0, v3 = 0, ["and"] = 0, delay = 0, duration = 0 }); return true end }
      end
      return list
    end, boxX = 250, boxW = 210 })
  end
  local function fields()
    local list = {}
    for i = 0, 63 do
      list[#list + 1] = { t = "link", label = "L" .. (i + 1), color = getLogicalSwitchValue(i) and L.C.MINT or nil,
        value = function() return summary(i) end, open = function() return lsPage(i) end }
    end
    return list
  end
  return U.form({ title = "Logic switches", fields = fields, boxX = 120, boxW = 340, hint = "Active switches are shown in mint" })
end
