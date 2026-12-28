-- PIN lock: 4-digit code that protects the PL18 menus (asked once per
-- power-on).  mode "entry" = unlock pad in front of the requested page.
return function(L, U, M, A, mode, nextPage)
  local C = L.C
  local CF = A.CF
  local KEYS = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "<", "0", "OK" }
  local function keyRect(k) local col, row = (k - 1) % 3, math.floor((k - 1) / 3); return 150 + col * 74, 62 + row * 46, 68, 40 end
  local function pad(title, onDone)
    local P = {}
    function P.draw(st, s)
      st.code = st.code or ""
      U.header(s, title)
      L.text(16, 40, title, C.WHITE)
      L.rrect(16, 70, 120, 44, 6, st.bad and C.RED or C.TILE)
      L.ctext(16, 70, 120, 44, string.rep("*", #st.code) .. string.rep("-", 4 - #st.code), DBLSIZE + C.WHITE)
      if st.bad and getTime() - st.bad > 80 then st.bad = nil end
      for k, t in ipairs(KEYS) do
        local x, y, w, h = keyRect(k)
        L.rrect(x, y, w, h, 6, (t == "OK") and C.MINT or C.PANEL2)
        L.ctext(x, y, w, h, t, (t == "OK") and C.BLACK or C.WHITE)
      end
    end
    function P.touch(st, ts)
      for k, t in ipairs(KEYS) do
        local x, y, w, h = keyRect(k)
        if L.hit(ts, x, y, w, h) then
          st.code = st.code or ""
          if t == "<" then st.code = string.sub(st.code, 1, -2)
          elseif t == "OK" then
            if #st.code == 4 then
              local r = onDone(st.code)
              if r then return r end
              st.bad, st.code = getTime(), ""; A.sfx("error")
            end
          elseif #st.code < 4 then st.code = st.code .. t end
          return true
        end
      end
    end
    return P
  end
  if mode == "entry" then
    return pad("Enter PIN", function(code)
      if code == CF.gget("pin", "0000") then
        PL18_UNLOCKED = true; A.sfx("yes")
        return nextPage and { replace = nextPage } or "back"
      end
      return nil
    end)
  end
  return U.form({ title = "PIN lock", fields = {
    { t = "bool", label = "Ask PIN for the menus", get = function() return CF.gget("pin_on", "0") == "1" end,
      set = function(b)
        if b and CF.gget("pin", "") == "" then L.toast("Set a PIN first"); return end
        CF.gset("pin_on", b and "1" or "0")
      end },
    { t = "link", label = "Set PIN", value = function() return CF.gget("pin", "") ~= "" and "****" or "--" end, open = function()
        return pad("New PIN", function(code) CF.gset("pin", code); PL18_UNLOCKED = true; A.say("saved"); return "back" end) end },
    { t = "act", label = "Lock now", btn = "Lock", run = function() PL18_UNLOCKED = false; L.toast("Locked"); return "home" end },
  }, hint = "Protects the PL18 menus; EdgeTX's own menus are not locked" })
end
