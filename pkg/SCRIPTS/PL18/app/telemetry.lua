-- Telemetry centre: a tile per detected sensor role (value + 2 min sparkline),
-- tap a tile for the full graph; shortcuts to radar, vario, flight log, report
return function(L, U, M, A)
  local C = L.C
  local T = A.T
  local PER = 6
  local BAR = { { "Radar", "radar" }, { "Vario", "vario" }, { "Log", "logview" }, { "Report", "report" } }
  local P = {}
  local function roles()
    local list = {}
    for _, r in ipairs(T.ROLES) do if T.src[r.id] then list[#list + 1] = r end end
    return list
  end
  local function tile(i)
    local col, row = (i - 1) % 3, math.floor((i - 1) / 3) % 2
    return 6 + col * 148, 28 + row * 108
  end
  function P.draw(st, s)
    U.header(s, "Telemetry")
    local list = roles()
    st.page = st.page or 1
    local pages = math.max(1, math.ceil(#list / PER))
    if st.page > pages then st.page = pages end
    if #list == 0 then
      L.ctext(0, 60, 450, 30, "No telemetry sensors", C.WHITE)
      L.ctext(0, 90, 450, 24, "Switch the receiver on, then MDL > Telemetry > Discover", SMLSIZE + C.GREY)
    end
    for k = 1, PER do
      local r = list[(st.page - 1) * PER + k]
      if r then
        local x, y = tile(k)
        L.rrect(x, y, 142, 102, 8, C.TILE)
        L.text(x + 8, y + 4, r.label, SMLSIZE + C.GREY)
        L.text(x + 134 - 0, y + 4, T.src[r.id], SMLSIZE + C.DGREY + RIGHT)
        local v = T.last[r.id]
        L.text(x + 8, y + 20, U.fmtv(v, T.prec(r.id)), MIDSIZE + (v and C.WHITE or C.DGREY))
        L.text(x + 134, y + 30, T.unit(r.id), SMLSIZE + C.MINT + RIGHT)
        U.spark(x + 6, y + 58, 130, 38, T.series(r.id), C.MINT)
      end
    end
    if pages > 1 then L.dots(225, 240, pages, st.page) end
    local f = T.flight
    if f then L.text(8, 232, string.format("Flight %d:%02d", math.floor(f.dur / 60), math.floor(f.dur % 60)), SMLSIZE + C.GREEN) end
    U.bar(BAR)
  end
  function P.touch(st, ts)
    local b = U.barHit(BAR, ts)
    if b then return b[2] end
    local list = roles()
    for k = 1, PER do
      local r = list[(st.page - 1) * PER + k]
      local x, y = tile(k)
      if r and L.hit(ts, x, y, 142, 102) then return A.load("tgraph", r.id) end
    end
  end
  function P.slide(st, ts)
    if ts and ts.swipeLeft then st.page = st.page + 1
    elseif ts and ts.swipeRight then st.page = math.max(1, st.page - 1) end
  end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_NEXT_PAGE then st.page = st.page + 1; return true end
    if ev == EVT_VIRTUAL_PREV_PAGE then st.page = math.max(1, st.page - 1); return true end
  end
  return P
end
