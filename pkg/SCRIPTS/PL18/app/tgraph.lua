-- Full-screen live graph of one telemetry role (last 2 minutes), with
-- now / min / max, a time axis and a finger cursor to read past values
return function(L, U, M, A, id)
  local C = L.C
  local T = A.T
  local r = T.role(id) or { label = id }
  local GX, GY, GW, GH = 8, 50, 434, 168
  local P = {}
  function P.draw(st, s)
    U.header(s, r.label)
    local data = T.series(id)
    local now = T.last[id]
    local lo, hi
    for i = 1, #data do
      local v = data[i]
      if v then lo = (lo == nil or v < lo) and v or lo; hi = (hi == nil or v > hi) and v or hi end
    end
    local p = T.prec(id)
    L.text(8, 25, U.fmtv(now, p) .. " " .. T.unit(id), MIDSIZE + C.WHITE)
    L.text(200, 30, "min " .. U.fmtv(lo, p), SMLSIZE + C.GREY)
    L.text(300, 30, "max " .. U.fmtv(hi, p), SMLSIZE + C.GREY)
    U.graph(GX, GY, GW, GH, data, { cursor = st.cur, prec = p, fill = true, n = T.N })
    for k = 0, 4 do
      local x = GX + GW * k / 4
      L.dtext(L.X(x), L.Y(GY + GH + 2), (k == 4) and "now" or ("-" .. (120 - k * 30) .. "s"), TINSIZE + C.GREY + (k == 4 and RIGHT or (k == 0 and 0 or CENTER)))
    end
    if st.cur and data[st.cur] then
      local ago = (#data - st.cur) * T.PERIOD / 100
      L.text(8, 236, string.format("-%ds: %s %s", math.floor(ago), U.fmtv(data[st.cur], p), T.unit(id)), SMLSIZE + C.YELLOW)
    else
      L.text(8, 236, "Touch the graph to read values", SMLSIZE + C.DGREY)
    end
  end
  local function cursorAt(st, ts)
    local n = T.N
    if T.count < 2 then return end
    local vx = ts.x / L.sx
    local i = math.floor((vx - GX) / GW * (T.N - 1) + 1.5)
    st.cur = math.max(1, math.min(n, i))
  end
  function P.touch(st, ts)
    if L.hit(ts, GX, GY, GW, GH) then cursorAt(st, ts); return true end
  end
  function P.slide(st, ts) if ts and ts.x and L.hit(ts, GX, GY - 10, GW, GH + 20) then cursorAt(st, ts) end end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_NEXT then st.cur = math.min(T.N, (st.cur or T.N) + 1); return true end
    if ev == EVT_VIRTUAL_PREV then st.cur = math.max(T.N - T.count + 1, (st.cur or T.N) - 1); return true end
  end
  return P
end
