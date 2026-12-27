-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)










return function(H)
  local r = reaper
  local P = { dlg = nil }
  local function dir() return r.GetResourcePath() .. "/TrackTemplates/Tobo FX Rack" end
  local function path(name) return dir() .. "/" .. name .. ".RTrackTemplate" end


  local function no_items(ch)
    local out, depth, skip = {}, 0, false
    for line in ch:gmatch("[^\n]+") do
      local t = line:match("^%s*(.-)%s*$")
      if not skip and t:match("^<ITEM") then skip = true; depth = 0 end
      if skip then
        if t:sub(1, 1) == "<" then depth = depth + 1 elseif t == ">" then depth = depth - 1 end
        if depth == 0 then skip = false end
      else out[#out + 1] = line end
    end
    return table.concat(out, "\n") .. "\n"
  end

  local function family(track)
    local t = { track }
    if r.GetMediaTrackInfo_Value(track, "I_FOLDERDEPTH") == 1 then
      local i, depth = r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"), 1
      while depth > 0 and i < r.CountTracks(0) do
        local tr = r.GetTrack(0, i)
        t[#t + 1] = tr
        depth = depth + r.GetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH")
        i = i + 1
      end
    end
    return t
  end
  function P.safe(name) return (name or ""):gsub("[\\/:*?\"<>|]", "_"):gsub("^%s+", ""):gsub("%s+$", "") end
  function P.save(track, name, items)
    name = P.safe(name)
    if name == "" then return nil, "no name" end
    r.RecursiveCreateDirectory(dir(), 0)
    local parts = {}
    for _, tr in ipairs(family(track)) do
      local _, ch = r.GetTrackStateChunk(tr, "", false)
      parts[#parts + 1] = items and ch or no_items(ch)
    end
    local f = io.open(path(name), "wb")
    if not f then return nil, "cannot write " .. path(name) end
    f:write(table.concat(parts, "\n")); f:close()
    return path(name)
  end
  function P.list()
    local t, i = {}, 0
    while true do
      local f = r.EnumerateFiles(dir(), i)
      if not f then break end
      local n = f:match("^(.*)%.RTrackTemplate$")
      if n then t[#t + 1] = n end
      i = i + 1
    end
    table.sort(t, function(a, b) return a:lower() < b:lower() end)
    return t
  end
  local function read(name) local f = io.open(path(name), "rb"); if not f then return nil end; local s = f:read("a"); f:close(); return s end

  local function ids(ch) local t = {}; for g in ch:gmatch("FXID%s+({[%x%-]+})") do t[#t + 1] = g end; return t end
  local function strip(g) return (g:gsub("[^%w]", "")) end

  local function ext_keys(ch)
    local t, inx = {}, false
    for line in ch:gmatch("[^\n]+") do
      local s = line:match("^%s*(.-)%s*$")
      if s == "<EXT" then inx = true
      elseif inx and s == ">" then inx = false
      elseif inx then local k = s:match("^(%S+)"); if k and k:match("^tobo_") then t[#t + 1] = k end end
    end
    return t
  end

  local function remap(track, old_ch)
    local _, ch = r.GetTrackStateChunk(track, "", false)
    local o, n = ids(old_ch), ids(ch)
    if #o == 0 or #o ~= #n then return 0 end
    local moved = 0
    for _, k in ipairs(ext_keys(ch)) do
      local _, v = r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. k, "", false)
      local nk, nv = k, v
      for i = 1, #o do
        if o[i] ~= n[i] then
          nk = nk:gsub(strip(o[i]), strip(n[i]))
          nv = nv:gsub(o[i]:gsub("%p", "%%%0"), n[i]):gsub(strip(o[i]), strip(n[i]))
        end
      end
      if nk ~= k or nv ~= v then
        if nk ~= k then r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. k, "", true) end
        r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. nk, nv, true)
        moved = moved + 1
      end
    end
    return moved
  end


  local function tracks_of(s)
    local t, cur, depth = {}, nil, 0
    for line in s:gmatch("[^\n]+") do
      local x = line:match("^%s*(.-)%s*$")
      if not cur and x:match("^<TRACK") then cur, depth = {}, 0 end
      if cur then
        cur[#cur + 1] = line
        if x:sub(1, 1) == "<" then depth = depth + 1 elseif x == ">" then depth = depth - 1 end
        if depth == 0 then t[#t + 1] = table.concat(cur, "\n") .. "\n"; cur = nil end
      end
    end
    return t
  end
  P.tracks_of = tracks_of

  function P.insert(track, name)
    local s = read(name)
    if not s then return nil, "no file" end
    local olds = tracks_of(s)
    r.Undo_BeginBlock2(0)
    r.PreventUIRefresh(1)
    if track then r.SetOnlyTrackSelected(track) end
    local had = {}
    for i = 0, r.CountTracks(0) - 1 do had[r.GetTrack(0, i)] = true end
    local n0 = r.CountTracks(0)
    r.Main_openProject(path(name))
    local n1 = r.CountTracks(0)

    local moved, k = 0, 0
    for i = 0, n1 - 1 do
      local tr = r.GetTrack(0, i)
      if not had[tr] then k = k + 1; if olds[k] then moved = moved + remap(tr, olds[k]) end end
    end
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock2(0, "Tobo FX Rack: insert rack preset " .. name, -1)
    return n1 - n0, moved
  end

  function P.replace(track, name)
    local s = read(name)
    if not s then return nil, "no file" end
    local src = tracks_of(s)[1]
    if not src then return nil, "no track in it" end
    local fc

    local lines, a, b, depth = {}, nil, nil, 0
    for line in src:gmatch("[^\n]+") do lines[#lines + 1] = line end
    for i, line in ipairs(lines) do
      local t = line:match("^%s*(.-)%s*$")
      if not a and t == "<FXCHAIN" then a, depth = i, 0 end
      if a and not b then
        if t:sub(1, 1) == "<" then depth = depth + 1 elseif t == ">" then depth = depth - 1 end
        if depth == 0 then b = i end
      end
    end
    if not (a and b) then return nil, "no FX chain in it" end
    fc = table.concat(lines, "\n", a, b)


    local map = {}
    fc = fc:gsub("FXID%s+({[%x%-]+})", function(g) local ng = r.genGuid(""); map[#map + 1] = { g, ng }; return "FXID " .. ng end)
    local function follow(x)
      for _, e in ipairs(map) do
        x = x:gsub((e[1]:gsub("%p", "%%%0")), e[2]):gsub(strip(e[1]), strip(e[2]))
      end
      return x
    end
    local _, ch = r.GetTrackStateChunk(track, "", false)
    local tl, ta, tb = {}, nil, nil
    for line in ch:gmatch("[^\n]+") do tl[#tl + 1] = line end
    depth = 0
    for i, line in ipairs(tl) do
      local t = line:match("^%s*(.-)%s*$")
      if not ta and t == "<FXCHAIN" then ta, depth = i, 0 end
      if ta and not tb then
        if t:sub(1, 1) == "<" then depth = depth + 1 elseif t == ">" then depth = depth - 1 end
        if depth == 0 then tb = i end
      end
    end
    local out = {}
    if ta and tb then
      for i = 1, ta - 1 do out[#out + 1] = tl[i] end
      out[#out + 1] = fc
      for i = tb + 1, #tl do out[#out + 1] = tl[i] end
    else

      for i = 1, #tl - 1 do out[#out + 1] = tl[i] end
      out[#out + 1] = fc; out[#out + 1] = tl[#tl]
    end
    r.Undo_BeginBlock2(0)
    r.PreventUIRefresh(1)

    for _, k in ipairs(ext_keys(ch)) do r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. k, "", true) end
    r.SetTrackStateChunk(track, table.concat(out, "\n") .. "\n", false)
    local _, ch2 = r.GetTrackStateChunk(track, "", false)

    local inx, moved = false, 0
    for line in src:gmatch("[^\n]+") do
      local t = line:match("^%s*(.-)%s*$")
      if t == "<EXT" then inx = true
      elseif inx and t == ">" then inx = false
      elseif inx then
        local k, v = t:match("^(tobo_%S+)%s+(.*)$")
        if k then
          if v:sub(1, 1) == '"' and v:sub(-1) == '"' then v = v:sub(2, -2) end
          r.GetSetMediaTrackInfo_String(track, "P_EXT:" .. follow(k), follow(v), true)
          moved = moved + ((follow(k) ~= k or follow(v) ~= v) and 1 or 0)
        end
      end
    end
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock2(0, "Tobo FX Rack: load rack preset " .. name .. " onto the track", -1)
    return true, moved, ch2
  end


  function P.open_save(track)
    local _, tn = r.GetTrackName(track)
    P.dlg = { track = track, name = tn ~= "" and tn or "Rack", items = false, shown = false }
  end
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if P.dlg and not r.ValidatePtr(P.dlg.track, "MediaTrack*") then P.dlg = nil end end
  function P.popup()
    local g = P.dlg
    if not g then return end
    local ctx = H.ctx()
    if not g.shown then r.ImGui_OpenPopup(ctx, "rackpreset"); g.shown = true end
    H.popup_style(true)
    if not r.ImGui_BeginPopup(ctx, "rackpreset") then H.popup_style(false); P.dlg = nil; return end
    local pdl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_Text(ctx, "Save rack preset")
    r.ImGui_SetNextItemWidth(ctx, H.u(200))
    local ch, v = r.ImGui_InputText(ctx, "##rpname", g.name)
    if ch then g.name = v end
    if H.pill(pdl, "rpitems", g.items and "With the items" or "Without the items", H.u(200), g.items, H.BLUE) then g.items = not g.items end
    if r.GetMediaTrackInfo_Value(g.track, "I_FOLDERDEPTH") == 1 then r.ImGui_Text(ctx, "(a folder: the tracks inside it too)") end
    local exists = P.safe(g.name) ~= "" and read(P.safe(g.name)) ~= nil
    if H.pill(pdl, "rpsave", exists and "Save (replace)" or "Save", H.u(200), false, H.BLUE) then
      local ok, err = P.save(g.track, g.name, g.items)
      P.msg = ok and ("Saved: " .. P.safe(g.name)) or ("Not saved: " .. tostring(err))
      r.ImGui_CloseCurrentPopup(ctx)
    end
    r.ImGui_EndPopup(ctx)
    H.popup_style(false)
  end
  return P
end
