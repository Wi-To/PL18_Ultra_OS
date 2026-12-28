-- Curves: all 32 model curves (used by mixes / throttle curve)
return function(L, U, M, A)
  local edit = A.load("curveedit")
  local function fields()
    local list = {}
    for i = 0, 31 do
      local used = M.curveUsed(i)
      local c = used and model.getCurve(i) or nil
      list[#list + 1] = { t = "link", label = "CV" .. (i + 1) .. ((c and c.name ~= "") and ("  " .. c.name) or ""),
        value = function() return used and (c.points .. " points") or "empty" end,
        open = function()
          if not M.curveUsed(i) then M.curveSetY(i, M.linearY(5), "") end
          return edit(i, "Curve " .. (i + 1))
        end }
    end
    return list
  end
  return U.form({ title = "Curves", fields = fields })
end
