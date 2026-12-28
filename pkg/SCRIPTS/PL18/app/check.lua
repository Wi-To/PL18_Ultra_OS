-- Pre-start checklist (4 templates, 6 touch items), model logbook (pack,
-- ballast, prop, notes) and engine hours with service interval.
return function(L, U, M, A)
  local C = L.C
  local CF = A.CF
  local O = A.OPS
  local floor = math.floor
  local TPL = {
    { "Ship NS", { "Shaft grease", "Bilge plug in", "Deck seal closed", "Water pump test", "Horn / MultiSwitch", "Failsafe checked" } },
    { "Sailboat NSS", { "Sails and sheets", "Winch range", "Rudder free", "Ballast keel fixed", "Hull dry", "Failsafe checked" } },
    { "RC plane", { "CG checked", "Control directions", "Prop tight", "Battery charged", "Range test", "Failsafe checked" } },
    { "Control line", { "Lines and handle", "Bellcrank free", "Fuel / battery", "Prop tight", "Timer set", "Safety thong" } },
  }
  local function tpl() return TPL[CF.get("ck_tpl", 1)] end
  local function done(i) return (CF.get("ck_mask", 0) >> (i - 1)) & 1 == 1 end
  local function hhmm(s) return string.format("%d:%02d h", floor(s / 3600), floor(s / 60) % 60) end
  local function logbook()
    local function txt(label, key) return { t = "text", label = label, max = 16, get = function() return CF.get(key, "") end, set = function(v) CF.set(key, v) end } end
    return U.form({ title = "Model logbook", fields = {
      txt("Pack", "lb_pack"), txt("Ballast", "lb_ball"), txt("Prop / propeller", "lb_prop"), txt("Notes", "lb_note"),
      { t = "info", label = "Engine hours", value = function() return hhmm(O.engSeconds()) end },
      { t = "choice", label = "Engine counts when", list = { "Throttle off centre (boat)", "Throttle above idle (plane)" },
        get = function() return CF.get("eng_mode", 1) end, set = function(v) CF.set("eng_mode", v) end },
      { t = "num", label = "Service every", min = 0, max = 200, default = 10, fmt = function(v) return v == 0 and "off" or (v .. " h") end,
        get = function() return CF.get("eng_svc", 10) end, set = function(v) CF.set("eng_svc", v) end },
      { t = "info", label = "Since last service", value = function() return hhmm(O.engSeconds() - CF.get("eng_last", 0)) end },
      { t = "act", label = "Service done", btn = "Reset", confirm = true, confirmText = "Mark the service\nas done now?", run = function() CF.set("eng_last", O.engSeconds()); A.say("saved"); return true end },
    } })
  end
  local P = {}
  function P.draw(st, s)
    U.header(s, "Checklist")
    local t = tpl()
    L.text(8, 26, t[1], C.MINT)
    local n = 0
    for i = 1, 6 do
      local col, row = (i - 1) % 2, floor((i - 1) / 2)
      local x, y = 6 + col * 222, 48 + row * 50
      local d = done(i)
      if d then n = n + 1 end
      L.rrect(x, y, 216, 44, 6, d and C.MINTD or C.TILE)
      U.checkbox(x + 22, y + 22, d, false)
      L.text(x + 42, y + 12, t[2][i], C.WHITE)
    end
    L.text(8, 202, string.format("Done %d / 6", n), (n == 6) and C.GREEN or C.GREY)
    local svc = O.engService()
    L.text(444, 202, "Engine " .. hhmm(O.engSeconds()) .. (svc and "  SERVICE!" or ""), SMLSIZE + (svc and C.RED or C.GREY) + RIGHT)
    U.button(6, 228, 100, 32, "Clear")
    U.button(112, 228, 110, 32, "Template")
    U.button(228, 228, 110, 32, "Logbook")
    if n == 6 then L.rrect(344, 228, 100, 32, 6, C.GREEN); L.ctext(344, 228, 100, 32, "READY", C.BLACK) end
  end
  function P.touch(st, ts)
    for i = 1, 6 do
      local col, row = (i - 1) % 2, floor((i - 1) / 2)
      if L.hit(ts, 6 + col * 222, 48 + row * 50, 216, 44) then
        local m = CF.get("ck_mask", 0) ~ (1 << (i - 1))
        CF.set("ck_mask", m)
        A.sfx(done(i) and "on" or "off")
        if m == 63 then A.sfx("done"); A.say("saved") end
        return true
      end
    end
    if L.hit(ts, 6, 224, 100, 40) then CF.set("ck_mask", 0); return true end
    if L.hit(ts, 112, 224, 110, 40) then
      local list = {}
      for i, tp in ipairs(TPL) do list[i] = { i, tp[1] } end
      return U.picker("Checklist template", list, CF.get("ck_tpl", 1), function(v) CF.set("ck_tpl", v); CF.set("ck_mask", 0) end)
    end
    if L.hit(ts, 228, 224, 110, 40) then return logbook() end
  end
  return P
end
