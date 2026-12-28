-- RF setting / RX setting (PL18 manual 7.9-7.10): module + receiver state
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local P = {}
  function P.draw(st, s)
    U.header(s, "RF setting")
    local y = 30
    for m = 0, 1 do
      local md = model.getModule(m) or {}
      local t = md.Type or 0
      L.rrect(6, y, 440, 52, 6, C.PANEL)
      L.text(20, y + 6, m == 0 and "Internal RF" or "External RF", BOLD + C.WHITE)
      local desc = L.MODULES[t] or ("Type " .. t)
      if t == 6 and md.protocol then desc = desc .. "  (protocol " .. md.protocol .. ")" end
      if t ~= 0 and md.channelsCount then desc = desc .. "   CH" .. ((md.firstChannel or 0) + 1) .. "-" .. ((md.firstChannel or 0) + md.channelsCount) end
      L.text(20, y + 28, desc, SMLSIZE + (t ~= 0 and C.MINT or C.GREY))
      if t ~= 0 and md.modelId then
        L.dtext(X(436), Y(y + 26), "RX No. " .. md.modelId, C.WHITE + RIGHT + VCENTER)
      end
      y = y + 58
    end
    L.rrect(6, y, 440, 52, 6, C.PANEL)
    L.text(20, y + 6, "Receiver", BOLD + C.WHITE)
    if s.linked then
      L.text(20, y + 28, "Connected", SMLSIZE + C.MINT)
      L.dtext(X(436), Y(y + 16), "RSSI " .. s.rssi, C.WHITE + RIGHT + VCENTER)
      L.dtext(X(436), Y(y + 38), "RX " .. (s.rxv and (L.num(s.rxv, 1) .. "V") or "--"), C.WHITE + RIGHT + VCENTER)
    else
      L.text(20, y + 28, "Not connected", SMLSIZE + C.YELLOW)
    end
    L.text(14, y + 62, "Bind / protocol / failsafe: MDL > Setup > Internal or External RF", SMLSIZE + C.GREY)
  end
  return P
end
