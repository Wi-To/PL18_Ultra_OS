-- Models (PL18 manual 7.3): model name, picture, limits
return function(L, U, M, A)
  local function images()
    local list = { { "", "---" } }
    if dir then
      local ok = pcall(function()
        for f in dir("/IMAGES") do
          local low = string.lower(f)
          if (string.sub(low, -4) == ".png" or string.sub(low, -4) == ".bmp" or string.sub(low, -4) == ".jpg")
             and low ~= "splash.png" and low ~= "shutdown.png" then
            list[#list + 1] = { f, f }
          end
        end
      end)
    end
    return list
  end
  local fields = {
    { t = "text", label = "Model name", max = 15, get = function() return model.getInfo().name end,
      set = function(v) model.setInfo({ name = v }) end },
    { t = "link", label = "Model picture", value = function() local b = model.getInfo().bitmap; return (b and b ~= "") and b or "---" end,
      open = function()
        return U.picker("Model picture", images(), model.getInfo().bitmap or "", function(v) model.setInfo({ bitmap = v }) end)
      end },
    { t = "bool", label = "Extended limits (150%)", get = function() return model.getInfo().extendedLimits end,
      set = function(v) model.setInfo({ extendedLimits = v }) end },
    { t = "info", label = "File", value = function() return model.getInfo().filename or "" end },
    { t = "info", label = "Model select / copy / new", value = function() return "EdgeTX MDL key" end },
  }
  return U.form({ title = "Models", fields = fields, boxX = 250, boxW = 210 })
end
