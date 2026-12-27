-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)









return function(H)
  local r = reaper
  local D = {}
  local function ext(track, k, v)
    if v == nil then
      local ok, s = r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_" .. k, "", false)
      return ok and s ~= "" and s or nil
    end
    r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_" .. k, v, true)
  end
  local function by_guid(g)
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      if r.GetTrackGUID(tr) == g then return tr end
    end
  end
  function D.source(track, k)
    local g = ext(track, "duck" .. k)
    return g and by_guid(g) or nil
  end

  local function find_send(src, track)
    for i = 0, r.GetTrackNumSends(src, 0) - 1 do
      if r.GetTrackSendInfo_Value(src, 0, i, "P_DESTTRACK") == track and r.GetTrackSendInfo_Value(src, 0, i, "I_SRCCHAN") == 0
          and r.GetTrackSendInfo_Value(src, 0, i, "I_DSTCHAN") == 2 then
        return i
      end
    end
  end
  local function others_on(track, k, g)
    for j = 0, 3 do if j ~= k and ext(track, "duck" .. j) == g then return true end end
  end
  local function any_on(track) for j = 0, 3 do if ext(track, "duck" .. j) then return true end end end
  local function grow(track)
    local cur = r.GetMediaTrackInfo_Value(track, "I_NCHAN")
    if not ext(track, "duckch") then
      ext(track, "duckch", tostring(math.floor(cur)))
      ext(track, "duckmain", tostring(math.floor(r.GetMediaTrackInfo_Value(track, "C_MAINSEND_NCH"))))
      if r.GetMediaTrackInfo_Value(track, "C_MAINSEND_NCH") == 0 then r.SetMediaTrackInfo_Value(track, "C_MAINSEND_NCH", cur) end
    end
    if cur < 4 then r.SetMediaTrackInfo_Value(track, "I_NCHAN", 4) end
  end
  local function shrink(track)
    local orig = tonumber(ext(track, "duckch"))
    if not orig then return end
    if r.GetMediaTrackInfo_Value(track, "I_NCHAN") == math.max(orig, 4) then r.SetMediaTrackInfo_Value(track, "I_NCHAN", orig) end
    r.SetMediaTrackInfo_Value(track, "C_MAINSEND_NCH", tonumber(ext(track, "duckmain")) or 0)
    ext(track, "duckch", ""); ext(track, "duckmain", "")
  end
  local function clear(track, k)
    local g = ext(track, "duck" .. k)
    if not g then return end
    local src = by_guid(g)
    if src and ext(track, "duckmade" .. k) and not others_on(track, k, g) then
      local i = find_send(src, track)
      if i then r.RemoveTrackSend(src, 0, i) end
    end
    ext(track, "duck" .. k, ""); ext(track, "duckmade" .. k, "")
    if not any_on(track) then shrink(track) end
  end

  function D.set(track, k, src, input)
    local mfx = H.mod_fx(track)
    if not mfx then return false end
    r.Undo_BeginBlock2(0); r.PreventUIRefresh(1)
    clear(track, k)
    local label
    if src and src ~= track then
      grow(track)
      local made = false
      if not find_send(src, track) then
        local i = r.CreateTrackSend(src, track)
        r.SetTrackSendInfo_Value(src, 0, i, "I_SRCCHAN", 0)
        r.SetTrackSendInfo_Value(src, 0, i, "I_DSTCHAN", 2)
        r.SetTrackSendInfo_Value(src, 0, i, "I_SENDMODE", 0)
        r.SetTrackSendInfo_Value(src, 0, i, "I_MIDIFLAGS", 31)
        made = true
      end
      local g = r.GetTrackGUID(src)
      ext(track, "duck" .. k, g)


      local theirs = false
      for j = 0, 3 do if j ~= k and ext(track, "duck" .. j) == g and ext(track, "duckmade" .. j) then theirs = true end end
      if made or theirs then ext(track, "duckmade" .. k, "1") end
      r.TrackFX_SetParam(track, mfx, H.mp(k, 10), 1)
      local _, nm = r.GetTrackName(src)
      label = "from " .. nm
    else
      r.TrackFX_SetParam(track, mfx, H.mp(k, 10), input or 0)
      label = (input or 0) >= 0.5 and "sidechain 3/4" or "input 1/2"
    end
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d %s"):format(k + 1, label), -1)
    return true
  end

  function D.ducked(track, mfx, k) return math.floor((r.TrackFX_GetParam(track, mfx, 249)) + 0.5) // (2 ^ k) % 2 == 1 end
  function D.duck(track, mfx, k, on)
    local v = math.floor((r.TrackFX_GetParam(track, mfx, 249)) + 0.5)
    local bit = math.floor(2 ^ k)
    local was = v // bit % 2 == 1
    if was == on then return end
    r.Undo_BeginBlock2(0)
    r.TrackFX_SetParam(track, mfx, 249, on and v + bit or v - bit)
    r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d Duck %s"):format(k + 1, on and "on" or "off"), -1)
  end


  local pick
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if moved then pick = nil end end
  function D.open_pick(k) pick = { k = k, open = true } end
  function D.popup(track)
    if not pick then return end
    local ctx = H.ctx()
    if pick and pick.open then r.ImGui_OpenPopup(ctx, "duckfrom"); pick.open = false end
    H.popup_style(true)
    if not r.ImGui_BeginPopup(ctx, "duckfrom") then H.popup_style(false); return end
    r.ImGui_PushFont(ctx, H.font(), H.size())
    r.ImGui_Text(ctx, "Listen to")
    r.ImGui_Separator(ctx)
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      if tr ~= track then
        local _, nm = r.GetTrackName(tr)
        if r.ImGui_Selectable(ctx, ("%d  %s##t%d"):format(t + 1, nm, t), D.source(track, pick and pick.k or 0) == tr) and pick then
          D.set(track, pick.k, tr); pick = nil
        end
      end
    end
    r.ImGui_PopFont(ctx)
    r.ImGui_EndPopup(ctx)
    H.popup_style(false)
  end
  return D
end
