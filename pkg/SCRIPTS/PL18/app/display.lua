-- Display (PL18 manual 14.2): backlight brightness on a knob
return function(L, U, M, A)
  local S = A.load("sfcore")
  return U.form({ title = "Display", fields = function()
    local list = { { t = "bool", label = "Brightness on knob", get = function() return S.idx("bl") ~= nil end,
      set = function(b) if b then S.ensure("bl", { switch = S.on(), func = 19, param = M.src("s1"), active = 1, repetition = 0, value = 0, mode = 0 }) else S.clear("bl") end end } }
    if S.idx("bl") then
      list[#list + 1] = { t = "src", label = "Brightness control", get = function() return S.field("bl", "param") end, set = function(v) S.patch("bl", { param = v }) end }
    end
    list[#list + 1] = { t = "bool", label = "Animations", get = function() return A.CF.gget("anim", "1") == "1" end,
      set = function(b) A.CF.gset("anim", b and "1" or "0"); L._anim = nil end }
    list[#list + 1] = { t = "info", label = "Backlight / dim / timeout", value = function() return "SYS > Radio > Backlight" end }
    list[#list + 1] = { t = "info", label = "Theme", value = function() return "SYS > Themes > PL18 Ultra" end }
    return list
  end })
end
