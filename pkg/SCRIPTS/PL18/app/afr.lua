-- Func. Rate (AFR) (PL18 8.3): function table, then the rate page of the
-- default (no switch) rate of each function
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local RE = A.load("rateedit")
  local P = {}
  local function inputs() local r = {}; for i = 0, 15 do if M.inCount(i) > 0 then r[#r + 1] = i end end; return r end
  function P.draw(st, s)
    U.header(s, "Func. Rate(AFR)")
    local list = inputs()
    L.dtext(X(10), Y(30), "CH", SMLSIZE + C.GREY)
    for col = 0, math.max(0, math.ceil(#list / 6) - 1) do L.dtext(X(40 + col * 140 + 65), Y(30), "Function", SMLSIZE + C.GREY + CENTER) end
    if #list > 0 then L.text(446, 236, "Tap a function to edit its rate and expo", SMLSIZE + C.DGREY + RIGHT) end
    for k, i in ipairs(list) do
      local col, row = math.floor((k - 1) / 6), (k - 1) % 6
      local x, y = 40 + col * 140, 46 + row * 34
      L.rect(x - 30, y, 26, 30, lcd.RGB(20, 34, 36)); L.ctext(x - 30, y, 26, 30, tostring(i + 1), SMLSIZE + C.GREY)
      U.box(x, y, 130, 30, string.gsub(U.inName(i + 1), "^I%d+ ", ""), false)
    end
    if #list == 0 then L.ctext(0, 100, 446, 30, "No functions yet - run Basic > Model wizard", C.GREY) end
  end
  function P.touch(st, ts)
    for k, i in ipairs(inputs()) do
      local col, row = math.floor((k - 1) / 6), (k - 1) % 6
      if L.hit(ts, 10 + col * 140, 46 + row * 34, 160, 32) then return RE(i, 0, "AFR-" .. string.gsub(U.inName(i + 1), "^I%d+ ", "")) end
    end
  end
  return P
end
