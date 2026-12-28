-- System > Language: English / Polski / Deutsch for the whole PL18 interface.
-- Stored radio-wide (cfg "lang") and applied immediately.
return function(L, U, M, A)
  local CODES = { "en", "pl", "de" }
  return U.form({ title = "Language", fields = function()
    return {
      { t = "choice", label = "Language", list = { "English", "Polski", "Deutsch" },
        get = function() local c = L.lang(); for i = 1, 3 do if CODES[i] == c then return i end end; return 1 end,
        set = function(i) A.CF.gset("lang", CODES[i] or "en"); L.setLang(CODES[i] or "en") end },
      { t = "bool", label = "Plain letters (no diacritics)", get = function() return L.plain() end,
        set = function(b) A.CF.gset("plain", b and "1" or "0"); L.setLang(L.lang(), b) end },
      { t = "info", label = "Menus and messages", value = function() return "switch at once" end },
      { t = "info", label = "Squares instead of letters?", value = function() return "turn Plain letters on" end },
      { t = "info", label = "Voice prompts", value = function() return "Polish (Piper)" end },
    }
  end })
end
