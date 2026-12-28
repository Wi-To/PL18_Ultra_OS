-- Custom menu setting (PL18 manual 15): choose the shortcuts shown when
-- the Menu tile is tapped on the main screen (stored for the radio)
return function(L, U, M, A)
  local all = A.allItems()
  local function fields()
    local fav = A.favourites()
    local set = {}
    for _, k in ipairs(fav) do set[k] = true end
    local list = { { t = "info", label = "Selected", value = function() return #A.favourites() .. " / 15" end } }
    for _, it in ipairs(all) do
      list[#list + 1] = { t = "bool", label = it[3], get = function() local f = A.favourites(); for _, k in ipairs(f) do if k == it[1] then return true end end; return false end,
        set = function(b)
          local f = A.favourites()
          local out = {}
          for _, k in ipairs(f) do if k ~= it[1] then out[#out + 1] = k end end
          if b then if #out >= 15 then L.toast("Max 15 shortcuts"); return end; out[#out + 1] = it[1] end
          A.setFavourites(out)
        end }
    end
    return list
  end
  return U.form({ title = "Custom menu", fields = fields, hint = "Ticked functions appear under the star" })
end
