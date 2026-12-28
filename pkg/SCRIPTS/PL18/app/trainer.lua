-- Trainer mode (PL18 manual 7.17): teacher switch hands control to the
-- student (special function Trainer). Link type: MDL > Setup > Trainer.
return function(L, U, M, A)
  local S = A.load("sfcore")
  return U.form({ title = "Trainer", fields = function()
    local list = { { t = "bool", label = "Teacher switch", get = function() return S.idx("trn") ~= nil end,
      set = function(b) if b then S.ensure("trn", { switch = M.sw("SH", 1), func = 1, param = 0, active = 1, repetition = 0, value = 0, mode = 0 }) else S.clear("trn") end end } }
    if S.idx("trn") then
      list[#list + 1] = { t = "sw", label = "Switch", get = function() return S.field("trn", "switch") end, set = function(v) if v ~= 0 then S.patch("trn", { switch = v }) end end }
    end
    list[#list + 1] = { t = "info", label = "Link (wire / BT / module)", value = function() return "MDL > Setup > Trainer" end }
    list[#list + 1] = { t = "info", label = "Student radio", value = function() return "set its trainer to Slave" end }
    return list
  end })
end
