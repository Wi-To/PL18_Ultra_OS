-- Battery pack: chemistry profile, cells (auto), sag filter, remaining %,
-- average current and ETA; settings form.
return function(L, U, M, A)
  local C = L.C
  local CF = A.CF
  local O = A.OPS
  local floor = math.floor
  local function setupForm()
    local CH = {}
    for i, c in ipairs(O.CHEM) do CH[i] = string.format("%s (%.2f / %.2f V)", c[1], c[3], c[4]) end
    local SRC = { { "", "Auto (battery / RxBt)" } }
    for _, n in ipairs({ "VFAS", "RxBt", "A1", "A2", "Bat", "Cels" }) do SRC[#SRC + 1] = { n, n } end
    local srcNames = {}
    for i, e in ipairs(SRC) do srcNames[i] = e[2] end
    return U.form({ title = "Pack settings", fields = {
      { t = "choice", label = "Chemistry", list = CH, get = function() return CF.get("pk_chem", 1) end, set = function(v) CF.set("pk_chem", v); O.packReset() end },
      { t = "num", label = "Cells", min = 0, max = 12, default = 0, fmt = function(v) return v == 0 and "Auto" or (v .. "S") end,
        get = function() return CF.get("pk_cells", 0) end, set = function(v) CF.set("pk_cells", v); O.packReset() end },
      { t = "choice", label = "Voltage sensor", list = srcNames, get = function() local s = CF.get("pk_src", ""); for i, e in ipairs(SRC) do if e[1] == s then return i end end; return 1 end,
        set = function(v) CF.set("pk_src", SRC[v][1]); O.packReset() end },
      { t = "num", label = "Capacity", min = 0, max = 30000, step = 100, default = 0, fmt = function(v) return v == 0 and "off" or (v .. " mAh") end,
        get = function() return CF.get("pk_mah", 0) end, set = function(v) CF.set("pk_mah", v) end },
      { t = "num", label = "Warn at used", min = 50, max = 95, default = 80, fmt = function(v) return v .. "%" end,
        get = function() return CF.get("pk_warnpct", 80) end, set = function(v) CF.set("pk_warnpct", v) end },
      { t = "num", label = "Sag filter", min = 0, max = 10, default = 3, fmt = function(v) return v .. " s" end,
        get = function() return CF.get("pk_sag", 3) end, set = function(v) CF.set("pk_sag", v) end },
      { t = "bool", label = "Voice alarm (Polish)", get = function() return CF.get("pk_alarm", 1) == 1 end, set = function(b) CF.set("pk_alarm", b and 1 or 0) end },
    }, hint = "Sag filter: alarm only when the voltage stays low for N seconds" })
  end
  local P = {}
  function P.draw(st, s)
    U.header(s, "Battery pack")
    local p = O.pack
    local ch = O.CHEM[CF.get("pk_chem", 1)]
    -- big battery gauge
    L.rrect(10, 34, 200, 100, 10, C.TILE)
    L.frame(24, 52, 150, 64, C.WHITE); L.rect(174, 70, 10, 28, C.WHITE)
    local pctv = p.pct or 0
    local col = (p.state == "CRITICAL") and C.RED or ((p.state == "LOW") and C.YELLOW or C.GREEN)
    if p.v then L.rect(27, 55, floor(144 * pctv / 100), 58, col) end
    L.ctext(24, 52, 150, 64, p.v and (pctv .. "%") or "--", MIDSIZE + C.WHITE)
    L.ctext(10, 116, 200, 18, ch[1] .. "  " .. (p.cells and (p.cells .. "S" .. (CF.get("pk_cells", 0) == 0 and " auto" or "")) or ""), SMLSIZE + C.GREY)
    local rows = {
      { "Pack voltage", p.v and string.format("%.2f V", p.v) or "--" },
      { "Per cell", p.vc and string.format("%.2f V", p.vc) or "--" },
      { "Used", p.used and (floor(p.used) .. (CF.get("pk_mah", 0) > 0 and (" / " .. CF.get("pk_mah", 0)) or "") .. " mAh") or "--" },
      { "Avg current", p.avg and string.format("%.1f A", p.avg) or "--" },
      { "Time left (ETA)", p.eta and string.format("~%d min", floor(p.eta)) or "--" },
      { "State", p.state or "--" },
    }
    for i, r in ipairs(rows) do
      local y = 30 + (i - 1) * 26
      L.text(224, y + 4, r[1], SMLSIZE + C.GREY)
      L.text(444, y, r[2], C.WHITE + RIGHT + ((i == 6 and p.state ~= "OK") and 0 or 0))
    end
    if p.state == "LOW" or p.state == "CRITICAL" then L.rect(224, 184, 220, 4, col) end
    L.text(10, 192, string.format("Warn %.2f V/cell, critical %.2f V/cell, sag filter %d s", ch[3], ch[4], CF.get("pk_sag", 3)), SMLSIZE + C.DGREY)
    L.text(10, 208, "Used mAh: Capa sensor, current: Curr sensor", SMLSIZE + C.DGREY)
    U.button(6, 230, 130, 30, "Reset (new pack)")
    U.button(334, 230, 110, 30, "Settings")
  end
  function P.touch(st, ts)
    if L.hit(ts, 6, 226, 130, 38) then
      O.packReset()
      if A.T and A.T.src.capa then pcall(model.resetSensor, (function() for i = 0, 59 do local sn = model.getSensor(i); if sn and sn.name == A.T.src.capa then return i end end; return 0 end)()) end
      L.toast("Pack reset"); A.sfx("yes"); return true
    end
    if L.hit(ts, 334, 226, 110, 38) then return setupForm() end
  end
  return P
end
