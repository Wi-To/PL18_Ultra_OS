-- Idle up (PL18 8.10): throttle track (green = offset), Idle switch, Offset,
-- Reach (Low THRO = only near idle via |x| curve | Full) + - / +
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local ch = M.chOf("THRO") or M.thrChannel()
  local NAME = "IdleUp"
  local function find() local i, m = M.mixFind(ch, NAME); return i, m end
  local function on() return find() ~= nil end
  local P = {}
  local function bump(d)
    local i, m = find(); if not i then return end
    local sg = (m.weight < 0) and -1 or 1
    M.mixUpdate(ch, i, { weight = sg * math.max(0, math.min(100, math.abs(m.weight) + d)) })
  end
  function P.draw(st, s)
    U.header(s, "Idle up", { toggle = { get = on, set = function() end } })
    L.ctext(0, 40, 446, 24, "Throttle", C.WHITE)
    local i, m = find()
    U.track(20, 76, 410, (getOutputValue(ch) or 0) * 100 / 1024, 100, m and { -100 + 2 * math.abs(m.weight) } or nil, true)
    L.text(6, 128, "Idle switch:", C.WHITE)
    U.box(200, 122, 120, 28, m and U.swName(m.switch) or "(Off)", false)
    L.text(6, 166, "Offset:", C.WHITE)
    U.box(200, 160, 120, 28, m and (math.abs(m.weight) .. "%") or "--", true)
    L.text(6, 204, "Reach:", C.WHITE)
    U.box(200, 198, 120, 28, m and ((m.curveType == 2) and "Low THRO" or "Full") or "--", false)
    U.minusPlus()
  end
  function P.touch(st, ts)
    if U.toggleHit(ts) then
      local i = find()
      if i then return U.confirm("Disable Idle up?", function() M.mixDel(ch, find()); return true end) end
      M.mixAdd(ch, { name = NAME, source = M.src("max"), weight = 10, switch = M.sw("SE", 1), carryTrim = false })
      L.toast("Idle up on - pick the switch")
      return true
    end
    local i, m = find()
    if not i then
      if L.hit(ts, 0, 60, 446, 190) then L.toast("Turn it on first: toggle on the right"); A.sfx("error"); return true end
      return nil
    end
    if L.hit(ts, 196, 118, 128, 36) then
      return U.picker("Idle switch", U.switchList(), m.switch, function(v) local j = find(); M.mixUpdate(ch, j, { switch = v }) end)
    end
    if L.hit(ts, 196, 194, 128, 36) then
      -- Low THRO: offset fades out as throttle opens (source = -Thr via curve x<0 not available for MAX;
      -- use the throttle stick with func f<0 so the offset applies only below half throttle)
      if m.curveType == 2 then M.mixUpdate(ch, i, { source = M.src("max"), curveType = 0, curveValue = 0, weight = math.abs(m.weight) })
      else M.mixUpdate(ch, i, { source = M.fnSrc("Thr"), curveType = 2, curveValue = 2, weight = -math.abs(m.weight) }) end
      return true
    end
    local d = U.mpHit(ts); if d then bump(d); return true end
  end
  function P.press(st, ts) local d = U.mpHit(ts); if d then U.holdStart(st, d) end end
  function P.release(st) U.holdStop(st) end
  function P.tick(st) U.holdTick(st, bump) end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_NEXT then bump(1) elseif ev == EVT_VIRTUAL_PREV then bump(-1) else return nil end
    return true
  end
  return P
end
