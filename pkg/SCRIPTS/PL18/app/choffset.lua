-- Channel offset (PL18 manual 8.5): per-condition offset of any channel
return function(L, U, M, A)
  local FV = A.load("fmvalues")
  local fields = {}
  for ch = 0, 15 do
    fields[#fields + 1] = { t = "link", label = U.chName(ch + 1), value = function()
        local n = 0
        for k = 1, 9 do if M.mixFind(ch, "CO" .. k) then n = n + 1 end end
        return n > 0 and (n .. " cond.") or "---" end,
      open = function() return FV("Offset CH" .. (ch + 1), ch, "CO", "offset", 0, "Offset in each condition") end }
  end
  return U.form({ title = "Channel offset", fields = fields })
end
