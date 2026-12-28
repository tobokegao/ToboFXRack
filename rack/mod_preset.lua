-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)





return function(H)
  local r = reaper
  local u = H.u
  local state = H.state
  local P = {}
  local function dir() return r.GetResourcePath() .. "/Data/Tobo FX Rack" end
  local function path() return P.file or dir() .. "/mod_presets.txt" end
  local function params(k)
    local t = {}
    for f = 0, 31 do t[#t + 1] = 17 + 32 * k + f end
    for i = 0, 17 do t[#t + 1] = 148 + 18 * k + i end
    for i = 0, 6 do t[#t + 1] = 220 + 7 * k + i end
    t[#t + 1] = 250 + k
    return t
  end
  function P.list()
    local out = {}
    local f = io.open(path(), "r")
    if not f then return out end
    for l in f:lines() do
      local n, kind, slot, v = l:match("^([^\t]+)\t(%d+)\t(%d+)\t(.+)$")
      if n then
        local vals = {}
        for x in v:gmatch("%S+") do vals[#vals + 1] = tonumber(x) or 0 end
        kind = tonumber(kind)
        if #vals == 59 and kind >= 1 and kind <= 8 then out[#out + 1] = { name = n, kind = kind, slot = tonumber(slot), vals = vals } end
      end
    end
    f:close()
    table.sort(out, function(a, b) if a.kind ~= b.kind then return a.kind < b.kind end return a.name:lower() < b.name:lower() end)
    return out
  end

  local function store(list)
    r.RecursiveCreateDirectory(dir(), 0)
    local f, err = io.open(path() .. ".tmp", "w")
    if not f then r.ShowConsoleMsg("Tobo FX Rack: " .. tostring(err) .. "\n"); return false end
    for _, e in ipairs(list) do
      local v = {}
      for i, x in ipairs(e.vals) do v[i] = ("%.14g"):format(x) end
      f:write(e.name, "\t", e.kind, "\t", e.slot, "\t", table.concat(v, " "), "\n")
    end
    local ok = f:close()
    if not ok then return false end
    os.remove(path())
    return os.rename(path() .. ".tmp", path())
  end
  local function clean(s) return ((s or ""):gsub("[%c]", " "):gsub("^%s+", ""):gsub("%s+$", "")) end
  function P.save(track, k, name)
    name = clean(name)
    local fx = state.mod
    if name == "" or not fx or not H.upgrade(track, fx) then return false end
    local kind = math.floor(r.TrackFX_GetParam(track, fx, 17 + 32 * k) + 0.5)
    if kind < 1 then return false end
    local vals = {}
    for i, p in ipairs(params(k)) do vals[i] = H.user_value(track, fx, p) end
    vals[#vals + 1] = math.floor(r.TrackFX_GetParam(track, fx, 249) + 0.5) >> k & 1
    local list = P.list()
    for i = #list, 1, -1 do if list[i].name == name and list[i].kind == kind then table.remove(list, i) end end
    list[#list + 1] = { name = name, kind = kind, slot = k, vals = vals }
    return store(list)
  end
  function P.delete(e)
    local list = P.list()
    for i = #list, 1, -1 do if list[i].name == e.name and list[i].kind == e.kind then table.remove(list, i) end end
    return store(list)
  end
  function P.load(track, k, e)
    r.Undo_BeginBlock2(0)
    H.set_type(track, k, e.kind)
    local fx = state.mod
    if fx then
      local t = state.LK.tget(track, fx, k)
      for i, p in ipairs(params(k)) do
        local v = e.vals[i]
        if p == 250 + k then

          local keep = t.marks
          r.TrackFX_SetParam(track, fx, p, v)
          local n = state.LK.tget(track, fx, k)
          local own = n.marks % 2 == 1 and H.user_value(track, fx, 17 + 32 * k + 13) or (n.lo % 101) / 100
          n.marks = keep
          if keep % 2 == 1 then H.user_set(track, fx, 17 + 32 * k + 13, own) else n.lo = n.lo - n.lo % 101 + math.floor(own * 100 + 0.5) end
          state.LK.tset(track, fx, k, n)
        else H.user_set(track, fx, p, v) end
      end
      if e.kind == 8 then
        for f = 16, 17 do
          local p = 17 + 32 * k + f
          if math.floor(r.TrackFX_GetParam(track, fx, p) * 12 + 0.5) == k + 1 then r.TrackFX_SetParam(track, fx, p, (e.slot + 1) / 12) end
        end
      end
      local d = math.floor(r.TrackFX_GetParam(track, fx, 249) + 0.5)
      r.TrackFX_SetParam(track, fx, 249, d & ~(1 << k) | (e.vals[59] > 0.5 and 1 << k or 0))
    end
    r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d preset %s"):format(k + 1, e.name), -1)
    H.fresh()
  end

  local pop
  FXRACK_LET[#FXRACK_LET + 1] = function(moved) if moved then pop = nil end end
  function P.open(X, Y) pop = { X = X, Y = Y, name = "" } end
  P.shown = function() return pop end
  function P.popup(track)
    if not pop then return end
    local ctx, L = H.ctx(), state.LK
    if not pop.shown then r.ImGui_OpenPopup(ctx, "modpreset"); pop.shown = true; pop.list = P.list() end
    if pop.X then r.ImGui_SetNextWindowPos(ctx, pop.X, pop.Y, r.ImGui_Cond_Appearing()) end
    H.popup_style(true); L.testpos()
    if r.ImGui_BeginPopup(ctx, "modpreset") then
      r.ImGui_PushFont(ctx, H.font(), H.size())
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      local k = H.selected()
      local kind = state.mod and math.floor(r.TrackFX_GetParam(track, state.mod, 17 + 32 * k) + 0.5) or 0
      L.title(pdl, "Presets for Mod " .. (k + 1))
      local W, wn = u(200), u(154)
      if kind >= 1 then
        r.ImGui_SetNextItemWidth(ctx, wn)
        r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), u(4), math.max(0, (u(14) - r.ImGui_GetTextLineHeight(ctx)) / 2))
        local enter
        enter, pop.name = r.ImGui_InputTextWithHint(ctx, "##mpname", "Name for this " .. H.kind_name(kind), pop.name, r.ImGui_InputTextFlags_EnterReturnsTrue())
        r.ImGui_PopStyleVar(ctx)
        r.ImGui_SameLine(ctx, 0, u(4))
        if (L.pill(pdl, "mpsave", "Save", u(42), false, H.BLUE) or enter) and clean(pop.name) ~= "" then
          if P.save(track, k, pop.name) then pop.name = ""; pop.list = P.list() end
        end
      end
      if #pop.list == 0 then H.row_text(pdl, "No presets yet", H.INK) end
      local scroll = #pop.list > 14
      if scroll then r.ImGui_BeginChild(ctx, "mprows", W + u(8), 14 * u(18)); pdl = r.ImGui_GetWindowDrawList(ctx) end
      local last, load, del
      for i, e in ipairs(pop.list) do
        if e.kind ~= last then H.row_text(pdl, H.kind_name(e.kind), 0x5f7585); last = e.kind end
        if L.pill(pdl, "mp" .. i, L.fit(e.name, W - u(26)), W - u(18), false, H.BLUE) then load = e end
        r.ImGui_SameLine(ctx, 0, u(4))
        if L.pill(pdl, "mpx" .. i, "x", u(14), false, H.INK) then del = e end
      end
      if scroll then r.ImGui_EndChild(ctx) end
      r.ImGui_PopFont(ctx)
      if load then P.load(track, k, load); r.ImGui_CloseCurrentPopup(ctx) end
      if del then

        if pop.sure == del.kind .. del.name then P.delete(del); pop.list, pop.sure = P.list(), nil
        else pop.sure = del.kind .. del.name; r.TrackCtl_SetToolTip("Press x again to delete " .. del.name, select(1, r.GetMousePosition()) + 12, select(2, r.GetMousePosition()) + 16, true) end
      end
      r.ImGui_EndPopup(ctx)
    else pop = nil end
    H.popup_style(false)
  end
  return P
end
