-- Flight log viewer for EdgeTX SD logs (/LOGS/*.csv): pick a log, pick a
-- column, see the whole flight as a graph with min / avg / max, read any
-- moment with the finger and replay the flight with a moving cursor.
-- Files are streamed in small chunks over several frames (no CPU-limit
-- kills on big logs); long logs are decimated to ~1000 points.
return function(L, U, M, A)
  local C = L.C
  local floor, max, min = math.floor, math.max, math.min
  local MAXPTS = 1000
  local CHUNK, PERFRAME = 1024, 6
  local GX, GY, GW, GH = 6, 46, 440, 158

  local function files()
    local list, mine = {}, {}
    local name = string.gsub(((model.getInfo() or {}).name or ""), "%s", "")
    local ok, it = pcall(dir, "/LOGS")
    if ok and it then
      for f in it do
        if string.sub(f, -4) == ".csv" then
          if name ~= "" and string.find(string.gsub(f, "%s", ""), name, 1, true) == 1 then mine[#mine + 1] = f else list[#list + 1] = f end
        end
      end
    end
    table.sort(mine, function(a, b) return a > b end)
    table.sort(list, function(a, b) return a > b end)
    for _, f in ipairs(list) do mine[#mine + 1] = f end
    return mine
  end
  local function split(line)
    local t = {}
    for v in string.gmatch(line .. ",", "([^,]*),") do t[#t + 1] = v end
    return t
  end
  local function secs(tm)
    local h, m, sec = string.match(tm or "", "(%d+):(%d+):([%d%.]+)")
    if not h then return nil end
    return tonumber(h) * 3600 + tonumber(m) * 60 + tonumber(sec)
  end

  -- loader state machine
  local function startLoad(st, col)
    st.f = io.open("/LOGS/" .. st.file, "r")
    st.rest, st.vals, st.times, st.lines, st.step, st.skip = "", {}, {}, 0, 1, 0
    st.col, st.loading, st.bytes, st.hdrDone = col, st.f ~= nil, 0, false
    st.cur, st.play = nil, false
    if not st.f then L.toast("Cannot open log") end
  end
  local function addPoint(st, v, t)
    st.skip = st.skip + 1
    if st.skip < st.step then return end
    st.skip = 0
    st.vals[#st.vals + 1] = v
    st.times[#st.times + 1] = t
    if #st.vals > MAXPTS then         -- halve resolution, keep going
      local nv, nt = {}, {}
      for i = 1, #st.vals, 2 do nv[#nv + 1] = st.vals[i]; nt[#nt + 1] = st.times[i] end
      st.vals, st.times, st.step = nv, nt, st.step * 2
    end
  end
  local function loadStep(st)
    for _ = 1, PERFRAME do
      local data = io.read(st.f, CHUNK)
      if not data or #data == 0 then
        if #st.rest > 0 then st.rest = st.rest .. "\n" else
          io.close(st.f); st.f = nil; st.loading = false
          return
        end
      end
      st.bytes = st.bytes + #(data or "")
      local buf = st.rest .. (data or "")
      local last = 1
      for line, pos in string.gmatch(buf, "([^\r\n]*)\r?\n()") do
        last = pos
        if line ~= "" then
          if not st.hdrDone then
            st.hdrDone = true
            st.header = split(line)
            for i, h in ipairs(st.header) do if h == "Time" then st.tcol = i end end
          elseif st.col then
            st.lines = st.lines + 1
            local f = split(line)
            local v = tonumber(f[st.col])
            if v == nil and f[st.col] and f[st.col] ~= "" then
              -- GPS "lat lon" or other text columns: use the first number
              v = tonumber(string.match(f[st.col], "[-%d%.]+"))
            end
            addPoint(st, v or false, secs(f[st.tcol or 2]))
          end
        end
      end
      st.rest = string.sub(buf, last)
      if not data then st.rest = "" end
      if not st.col then            -- only the header was needed
        io.close(st.f); st.f = nil; st.loading = false
        return
      end
    end
  end

  local function colList(st)
    local list = {}
    for i, h in ipairs(st.header or {}) do
      if h ~= "Date" and h ~= "Time" then list[#list + 1] = { i, h } end
    end
    return list
  end
  local function defaultCol(st)
    for _, pref in ipairs({ "Alt(m)", "Alt", "RxBt(V)", "RQly(%)", "1RSS(dB)" }) do
      for i, h in ipairs(st.header or {}) do if h == pref or string.find(h, pref, 1, true) == 1 then return i end end
    end
    return (st.header and #st.header >= 3) and 3 or nil
  end

  local P = {}
  function P.tick(st)
    if not st.file then
      local fl = files()
      if #fl == 0 then st.none = true; return end
      st.file = fl[1]
    end
    if st.loading and st.f then loadStep(st)
    elseif not st.header and not st.loading then startLoad(st, nil)
    elseif st.header and not st.col and not st.loading then startLoad(st, defaultCol(st)) end
    if st.play and #st.vals > 1 then
      st.cur = (st.cur or 1) + max(1, floor(#st.vals / 400)) * (st.spd or 1)
      if st.cur >= #st.vals then st.cur, st.play = #st.vals, false end
    end
  end
  function P.close(st) if st.f then io.close(st.f); st.f = nil end end

  function P.draw(st, s)
    U.header(s, "Flight log")
    if st.none then
      L.ctext(0, 70, 450, 30, "No logs on the SD card", C.WHITE)
      L.ctext(0, 100, 450, 20, "Enable logging: Basic > Data record (or SF Logs)", SMLSIZE + C.GREY)
      return
    end
    L.text(6, 25, st.file or "", SMLSIZE + C.GREY)
    local cname = st.header and st.col and st.header[st.col] or "--"
    L.text(444, 25, cname, SMLSIZE + C.MINT + RIGHT)
    if st.loading then
      L.ctext(GX, GY, GW, GH, "Loading... " .. floor((st.bytes or 0) / 1024) .. " kB, " .. (st.lines or 0) .. " lines", C.YELLOW)
      L.frame(GX, GY, GW, GH, C.EDGE)
    else
      U.graph(GX, GY, GW, GH, st.vals or {}, { cursor = st.cur, fill = true, empty = "No values in this column" })
    end
    -- stats
    local lo, hi, sum, n = nil, nil, 0, 0
    for _, v in ipairs(st.vals or {}) do
      if v then lo = (lo == nil or v < lo) and v or lo; hi = (hi == nil or v > hi) and v or hi; sum = sum + v; n = n + 1 end
    end
    local t0, t1 = st.times and st.times[1], st.times and st.times[#st.times]
    local dur = (t0 and t1) and (t1 - t0) or nil
    if dur and dur < 0 then dur = dur + 86400 end
    local y = GY + GH + 4
    L.text(6, y, "min " .. U.fmtv(lo), SMLSIZE + C.GREY)
    L.text(110, y, "avg " .. U.fmtv(n > 0 and sum / n or nil), SMLSIZE + C.GREY)
    L.text(214, y, "max " .. U.fmtv(hi), SMLSIZE + C.GREY)
    L.text(444, y, dur and string.format("%d:%02d", floor(dur / 60), floor(dur % 60)) or "", SMLSIZE + C.GREY + RIGHT)
    if st.cur and st.vals and st.vals[st.cur] ~= nil then
      local tt = (st.times[st.cur] and t0) and (st.times[st.cur] - t0) or nil
      L.text(6, y + 16, string.format("t %s   %s = %s", tt and string.format("%d:%04.1f", floor(tt / 60), tt % 60) or "--",
        cname, U.fmtv(st.vals[st.cur])), SMLSIZE + C.YELLOW)
    end
    U.button(6, 244, 104, 26, "File"); U.button(116, 244, 104, 26, "Column")
    U.button(226, 244, 104, 26, st.play and "Pause" or "Replay", st.play and "on" or nil)
    U.button(336, 244, 108, 26, "Speed x" .. (st.spd or 1))
  end

  local function cursorAt(st, ts)
    local n = st.vals and #st.vals or 0
    if n < 2 then return end
    local i = floor((ts.x / L.sx - GX) / GW * (n - 1) + 1.5)
    st.cur = max(1, min(n, i)); st.play = false
  end
  function P.touch(st, ts)
    if st.none then return end
    if L.hit(ts, GX, GY, GW, GH) then cursorAt(st, ts); return true end
    if L.hit(ts, 6, 240, 104, 32) then
      local list = {}
      for _, f in ipairs(files()) do list[#list + 1] = { f, f } end
      return U.picker("Log file", list, st.file, function(f)
        if f ~= st.file then P.close(st); st.file, st.header, st.col, st.vals = f, nil, nil, {} end
      end)
    end
    if L.hit(ts, 116, 240, 104, 32) and st.header then
      return U.picker("Column", colList(st), st.col, function(c) P.close(st); startLoad(st, c) end)
    end
    if L.hit(ts, 226, 240, 104, 32) then
      st.play = not st.play
      if st.play and (not st.cur or st.cur >= #(st.vals or {})) then st.cur = 1 end
      return true
    end
    if L.hit(ts, 336, 240, 108, 32) then st.spd = ((st.spd or 1) >= 8) and 1 or (st.spd or 1) * 2; return true end
  end
  function P.slide(st, ts) if ts and ts.x and L.hit(ts, GX, GY - 10, GW, GH + 20) then cursorAt(st, ts) end end
  function P.key(st, ev)
    local n = st.vals and #st.vals or 0
    if ev == EVT_VIRTUAL_NEXT then st.cur = min(n, (st.cur or 0) + 1); return true end
    if ev == EVT_VIRTUAL_PREV then st.cur = max(1, (st.cur or 2) - 1); return true end
    if ev == EVT_VIRTUAL_ENTER then st.play = not st.play; return true end
  end
  return P
end
