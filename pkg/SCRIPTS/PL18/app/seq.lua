-- Sequencer: two channels moved one after the other by one switch,
-- e.g. landing gear + doors (doors open first, gear follows; on retract
-- the gear goes first, the doors close after it), slow flaps, engine start.
-- Built from mix delay / slow, so it works without any script running.
return function(L, U, M, A)
  local CF = A.CF
  local CHL = { "--" }
  for c = 1, 16 do CHL[#CHL + 1] = "CH" .. c .. "  " .. U.chFn(c) end
  local TYPES = { "Gear + doors", "Two-step (A then B)", "Slow single channel" }
  local function apply()
    M.mixPurge({ SQA = true, SQB = true })
    if CF.get("sq_on", 0) ~= 1 then return end
    local a, b, sw = CF.get("sq_a", 0), CF.get("sq_b", 0), CF.get("sq_sw", 0)
    local t, d, sl = CF.get("sq_type", 1), CF.get("sq_delay", 20), CF.get("sq_slow", 10)
    local src = CF.get("sq_src", M.src("sd"))
    if a > 0 then
      -- A (doors): open at once, close after the delay
      M.mixAdd(a - 1, { name = "SQA", source = src, weight = 100, multiplex = 2, switch = sw, carryTrim = false, speedUp = sl, speedDown = sl,
        delayUp = 0, delayDown = (t == 1) and d or 0 })
    end
    if b > 0 and t ~= 3 then
      -- B (gear): extends after the delay, retracts at once (gear type) or follows A
      M.mixAdd(b - 1, { name = "SQB", source = src, weight = 100, multiplex = 2, switch = sw, carryTrim = false, speedUp = sl, speedDown = sl,
        delayUp = d, delayDown = (t == 1) and 0 or d })
    end
  end
  local function n(label, key, def, lo, hi, f) return { t = "num", label = label, min = lo, max = hi, default = def, fmt = f or function(v) return string.format("%.1f s", v / 10) end,
    get = function() return CF.get(key, def) end, set = function(v) CF.set(key, v); apply() end } end
  return U.form({ title = "Sequencer", toggle = {
      get = function() return CF.get("sq_on", 0) == 1 end, set = function(b) CF.set("sq_on", b and 1 or 0); apply(); A.sfx(b and "on" or "off") end },
    fields = {
      { t = "choice", label = "Type", list = TYPES, get = function() return CF.get("sq_type", 1) end, set = function(v) CF.set("sq_type", v); apply() end },
      { t = "src", label = "Control switch", get = function() return CF.get("sq_src", M.src("sd")) end, set = function(v) CF.set("sq_src", v); apply() end },
      { t = "choice", label = "Channel A (doors / first)", list = CHL, get = function() return CF.get("sq_a", 0) + 1 end, set = function(v) CF.set("sq_a", v - 1); apply() end },
      { t = "choice", label = "Channel B (gear / second)", list = CHL, get = function() return CF.get("sq_b", 0) + 1 end, set = function(v) CF.set("sq_b", v - 1); apply() end },
      n("Delay between A and B", "sq_delay", 20, 0, 100),
      n("Servo slow", "sq_slow", 10, 0, 100),
      { t = "sw", label = "Enable switch", get = function() return CF.get("sq_sw", 0) end, set = function(v) CF.set("sq_sw", v); apply() end },
    }, hint = "Gear: doors open, gear out after the delay; in: gear first" })
end
