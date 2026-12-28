-- Throttle cut / Throttle hold / Engine lock (PL18 8.9 / 9.10 / 11.13):
-- live throttle track (orange marker = cut position), Cut switch, Cut
-- position, Cut threshold (cut only engages below the threshold) + - / +.
-- Built from a logical switch (switch AND throttle < threshold) driving an
-- EdgeTX special function "Override channel".
return function(L, U, M, A, title, defVal)
  local C, X, Y = L.C, L.X, L.Y
  title = title or "Throttle cut"
  local key = (title == "Throttle cut") and "cut" or ((title == "Engine lock") and "lock" or "hold")
  local WORD = ({ cut = "Cut", hold = "Hold", lock = "Lock" })[key]
  local ch = M.chOf("THRO") or M.thrChannel()
  local CF = A.CF
  local function ls() local v = CF.get(key .. "_ls", -1); return v >= 0 and v or nil end
  local function sf() local v = CF.get(key .. "_sf", -1); return v >= 0 and v or nil end
  local function on() return sf() ~= nil and (model.getCustomFunction(sf()).switch or 0) ~= 0 end
  local function lsGet() return model.getLogicalSwitch(ls()) end
  local function lsSet(p)
    local s = lsGet(); for k, v in pairs(p) do s[k] = v end
    model.setLogicalSwitch(ls(), { func = s.func, v1 = s.v1, v2 = s.v2, v3 = s.v3, ["and"] = s["and"], delay = s.delay, duration = s.duration })
  end
  local function enable(b)
    if b and not on() then
      local l = M.lsFree(); if not l then L.toast("No free logic switch"); return end
      local f = M.cfFree(); if not f then L.toast("No free special function"); return end
      local sw = M.sw("SF", 1)
      -- throttle (raw stick) below threshold 100% = always
      model.setLogicalSwitch(l, { func = 4, v1 = M.fnSrc("Thr"), v2 = 101, v3 = 0, ["and"] = (sw ~= 0) and sw or 1, delay = 0, duration = 0 })
      model.setCustomFunction(f, { switch = M.lsSw(l), func = 0, param = ch, value = defVal or -100, active = 1, repetition = 0, mode = 0 })
      CF.set(key .. "_ls", l); CF.set(key .. "_sf", f)
      -- spoken confirmation in flight ("Gaz odciety" / "Blokada gazu wlaczona" ...)
      if CF.gget("vauto", "1") == "1" then A.voiceLink(M.lsSw(l), key .. "_on") end
      A.sfx("on")
      L.toast(title .. " on - pick the switch")
    elseif (not b) and on() then
      M.cfClear(sf()); if ls() then A.voiceUnlink(M.lsSw(ls())); M.lsClear(ls()) end
      A.sfx("off")
      CF.set(key .. "_ls", -1); CF.set(key .. "_sf", -1)
    end
  end
  local P = {}
  local function bump(st, d)
    if not on() then return end
    if st.f == "pos" then
      local g = model.getCustomFunction(sf()); g.value = math.max(-100, math.min(100, g.value + d)); model.setCustomFunction(sf(), g)
    else
      lsSet({ v2 = math.max(-100, math.min(101, lsGet().v2 + d)) })
    end
  end
  function P.draw(st, s)
    st.f = st.f or "pos"
    U.header(s, title, { toggle = { get = on, set = enable } })
    L.ctext(0, 40, 446, 24, "Throttle", C.WHITE)
    local v = (getOutputValue(ch) or 0) * 100 / 1024
    local cut = on() and model.getCustomFunction(sf()).value or nil
    U.track(20, 76, 410, v, 100, cut and { cut } or nil, true)
    local active = on() and getLogicalSwitchValue(ls())
    if active then L.ctext(0, 96, 446, 18, title .. " ACTIVE", BOLD + C.RED) end
    L.text(6, 128, WORD .. " switch:", C.WHITE)
    U.box(200, 122, 120, 28, on() and U.swName(lsGet()["and"]) or "(Off)", false)
    L.text(6, 166, WORD .. " position:", C.WHITE)
    U.box(200, 160, 120, 28, cut and (cut .. "%") or "--", st.f == "pos")
    L.text(6, 204, WORD .. " threshold:", C.WHITE)
    local th = on() and lsGet().v2 or nil
    U.box(200, 198, 120, 28, th and ((th > 100) and "Off" or (th .. "%")) or "--", st.f == "thr")
    U.minusPlus()
    if not on() then L.ctext(0, 236, 446, 20, "Tap the toggle on the right to enable", SMLSIZE + C.GREY) end
  end
  function P.touch(st, ts)
    if U.toggleHit(ts) then
      local b = not on()
      if b then enable(true) return true end
      return U.confirm("Disable " .. title .. "?", function() enable(false); return true end)
    end
    if not on() then
      if L.hit(ts, 0, 60, 446, 190) then L.toast("Turn it on first: toggle on the right"); A.sfx("error"); return true end
      return nil
    end
    if L.hit(ts, 196, 118, 128, 36) then
      return U.picker(WORD .. " switch", U.switchList(), lsGet()["and"], function(v) if v ~= 0 then lsSet({ ["and"] = v }) end end)
    end
    if L.hit(ts, 196, 156, 128, 36) then st.f = "pos"; return true end
    if L.hit(ts, 196, 194, 128, 36) then st.f = "thr"; return true end
    local d = U.mpHit(ts); if d then bump(st, d); return true end
  end
  function P.press(st, ts) local d = U.mpHit(ts); if d then U.holdStart(st, d) end end
  function P.release(st) U.holdStop(st) end
  function P.tick(st) U.holdTick(st, function(d) bump(st, d) end) end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_NEXT then bump(st, 1) elseif ev == EVT_VIRTUAL_PREV then bump(st, -1)
    elseif ev == EVT_VIRTUAL_ENTER then st.f = (st.f == "pos") and "thr" or "pos" else return nil end
    return true
  end
  return P
end
