-- Single special function owned by a PL18 page (stored in cfg).
-- Returns helpers: get(key) -> index | nil, ensure(key, tbl), clear(key)
return function(L, U, M, A)
  local CF = A.CF
  local S = {}
  function S.idx(key)
    local i = CF.get(key .. "_sf", -1)
    if i < 0 then return nil end
    local f = model.getCustomFunction(i)
    if not f or (f.switch or 0) == 0 then return nil end
    return i
  end
  function S.ensure(key, t)
    local i = S.idx(key) or M.cfFree()
    if not i then L.toast("No free special function"); return nil end
    model.setCustomFunction(i, t)
    CF.set(key .. "_sf", i)
    return i
  end
  function S.clear(key)
    local i = S.idx(key); if i then M.cfClear(i) end
    CF.set(key .. "_sf", -1)
  end
  function S.patch(key, p)
    local i = S.idx(key); if not i then return end
    local f = model.getCustomFunction(i); for k, v in pairs(p) do f[k] = v end
    model.setCustomFunction(i, f)
  end
  function S.field(key, k) local i = S.idx(key); return i and model.getCustomFunction(i)[k] end
  -- always-on switch ("ON") when available
  function S.on() return (getSwitchIndex and getSwitchIndex("ON")) or M.sw("SA", -1) end
  return S
end
