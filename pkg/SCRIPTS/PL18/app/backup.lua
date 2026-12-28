-- Backup: all PL18 settings (every model file + radio settings) packed into
-- one file /SCRIPTS/PL18/backup.txt; restore unpacks it.  Copy that file
-- to move your setup between radios (e.g. TX16S MK2 <-> MK3).
return function(L, U, M, A)
  local CF = A.CF
  local DIR = "/SCRIPTS/PL18/cfg/"
  local FILE = "/SCRIPTS/PL18/backup.txt"
  local function files()
    local l = {}
    local ok, it = pcall(dir, DIR)
    if ok and it then for f in it do if string.sub(f, -4) == ".txt" and f ~= "README.txt" then l[#l + 1] = f end end end
    table.sort(l)
    return l
  end
  local function export()
    local out = io.open(FILE, "w")
    if not out then L.toast("Cannot write the SD card"); return 0 end
    local n = 0
    for _, f in ipairs(files()) do
      local h = io.open(DIR .. f, "r")
      if h then
        local d = CF.readAll(h); io.close(h)
        io.write(out, "##FILE " .. f .. "\n", d, (string.sub(d, -1) == "\n") and "" or "\n")
        n = n + 1
      end
    end
    io.write(out, "##END\n")
    io.close(out)
    return n
  end
  local function import()
    local h = io.open(FILE, "r")
    if not h then L.toast("No backup.txt on the SD card"); return 0 end
    local d = CF.readAll(h); io.close(h)
    local n, name, buf = 0, nil, {}
    local function flush()
      if name and string.match(name, "^[%w_%-%.]+$") then
        local o = io.open(DIR .. name, "w")
        if o then io.write(o, table.concat(buf, "\n"), "\n"); io.close(o); n = n + 1 end
      end
      name, buf = nil, {}
    end
    for line in string.gmatch(d, "([^\n]*)\n") do
      local f = string.match(line, "^##FILE (.+)$")
      if f then flush(); name = f
      elseif line == "##END" then flush()
      elseif name then buf[#buf + 1] = line end
    end
    flush()
    CF.cache, CF.path = nil, nil
    return n
  end
  return U.form({ title = "Backup", fields = {
    { t = "info", label = "Settings files", value = function() return #files() .. " files" end },
    { t = "act", label = "Export -> SD (backup.txt)", btn = "Export", run = function()
        local n = export(); if n > 0 then L.toast("Saved " .. n .. " / " .. #files() .. " files"); A.say("saved") end; return true end },
    { t = "act", label = "Import <- SD (backup.txt)", btn = "Import", confirm = true, confirmText = "Overwrite the PL18 settings\nwith backup.txt?",
      run = function() local n = import(); if n > 0 then L.toast("Restored " .. n .. " files"); A.say("saved") end; return true end },
    { t = "info", label = "File", value = function() return "/SCRIPTS/PL18/backup.txt" end },
  }, hint = "Models themselves are backed up by EdgeTX (MODELS folder)" })
end
