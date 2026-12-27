-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)













return function(H)
  local r = reaper
  local X = {}
  local RECV, SEND = "tobo_rack_recv.jsfx", "tobo_rack_send.jsfx"
  local RECV_NAME, SEND_NAME = "JS:fx_rack_dock/" .. RECV, "JS:fx_rack_dock/" .. SEND
  local function ident(track, fx)
    local ok, id = FXRACK_ident(track, fx)
    return ok and id:lower() or ""
  end
  function X.is_recv(track, fx) return ident(track, fx):match("tobo_rack_recv%.jsfx$") ~= nil end
  function X.is_send(track, fx) return ident(track, fx):match("tobo_rack_send%.jsfx$") ~= nil end
  local function find(track, test)
    for i = 0, r.TrackFX_GetCount(track) - 1 do if test(track, i) then return i end end
  end
  local function mod_fx(track) return find(track, H.is_mod_fx) end



  local function own(id, track) r.SetProjExtState(0, "tobo_fx_rack", "xid" .. id, r.GetTrackGUID(track)) end
  local function owner(id) local _, g = r.GetProjExtState(0, "tobo_fx_rack", "xid" .. id); return g ~= "" and g or nil end
  local function link_id(track, mfx)
    local id = math.floor(r.TrackFX_GetParam(track, mfx, 146) + 0.5)
    if id >= 1 then if not owner(id) then own(id, track) end; return id end
    local used = {}
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      local m = mod_fx(tr)
      if m then used[math.floor(r.TrackFX_GetParam(tr, m, 146) + 0.5)] = true end
    end
    for i = 1, 63 do
      if not used[i] then
        r.TrackFX_SetParam(track, mfx, 146, i)
        if math.floor(r.TrackFX_GetParam(track, mfx, 146) + 0.5) == i then own(i, track); return i end
        return nil
      end
    end
  end
  function X.track_of_id(id)
    local g = owner(id)
    if g then
      for t = 0, r.CountTracks(0) - 1 do
        local tr = r.GetTrack(0, t)
        if r.GetTrackGUID(tr) == g then local m = mod_fx(tr); if m then return tr, m end end
      end
    end
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      local m = mod_fx(tr)
      if m and math.floor(r.TrackFX_GetParam(tr, m, 146) + 0.5) == id then return tr, m end
    end
  end







  local function slot_of(proj) local _, v = r.GetProjExtState(proj, "tobo_fx_rack", "xproj"); return tonumber(v) end
  local function others_slots()
    local used, cur = {}, r.EnumProjects(-1)
    for i = 0, 63 do
      local pr = r.EnumProjects(i)
      if not pr then break end
      if pr ~= cur then local v = slot_of(pr); if v then used[v] = true end end
    end
    return used
  end
  local function free_pslot() local used = others_slots(); for i = 0, 15 do if not used[i] then return i end end; return 0 end
  local function pslot()
    local v = slot_of(0)
    if not v then v = free_pslot(); r.SetProjExtState(0, "tobo_fx_rack", "xproj", tostring(v)) end
    return v
  end

  local function set_pslot(v)
    r.SetProjExtState(0, "tobo_fx_rack", "xproj", tostring(v))
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      for fx = 0, r.TrackFX_GetCount(tr) - 1 do
        if H.is_mod_fx(tr, fx) then r.TrackFX_SetParam(tr, fx, 147, v)
        elseif X.is_send(tr, fx) then r.TrackFX_SetParam(tr, fx, 17, v)
        elseif X.is_recv(tr, fx) then r.TrackFX_SetParam(tr, fx, 40, v) end
      end
    end
  end
  local SLOT = "Tobo FX Rack: link project slot changed"
  local LAST = "Tobo FX Rack: link sender kept at the end of the chain"
  local chan_grow
  local CLEAR = "Tobo FX Rack: link id of a copied track cleared"
  local GONE = "Tobo FX Rack: links from a deleted track removed"
  local last_count = -1



  local function mute_marks()
    local ps = slot_of(0)
    if not ps then return end
    local solo = r.AnyTrackSolo(0)
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      local m = mod_fx(tr)
      local id = m and math.floor(r.TrackFX_GetParam(tr, m, 146) + 0.5) or 0
      if id >= 1 then
        local muted = r.GetMediaTrackInfo_Value(tr, "B_MUTE") > 0.5 or (solo and r.GetMediaTrackInfo_Value(tr, "I_SOLO") == 0)
        r.gmem_write(100000 + (ps * 64 + id) * 4096 + 20, muted and 1 or 0)
      end
    end
  end
  X.mute_marks = mute_marks



  local function orphans()
    local list = {}
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      local rfx = find(tr, X.is_recv)
      if rfx then
        for k = 0, 7 do
          local id = math.floor(r.TrackFX_GetParam(tr, rfx, 16 + k) + 0.5)
          if r.TrackFX_GetParam(tr, rfx, 8 + k) > 0.5 and id >= 1 and not X.track_of_id(id) then
            for fx = 0, r.TrackFX_GetCount(tr) - 1 do
              for p = 0, r.TrackFX_GetNumParams(tr, fx) - 1 do
                local pre = "param." .. p .. "."
                if H.cfg(tr, fx, pre .. "plink.active") == "1" and tonumber(H.cfg(tr, fx, pre .. "plink.effect")) == rfx
                    and tonumber(H.cfg(tr, fx, pre .. "plink.param")) == k then
                  list[#list + 1] = { tr = tr, s = { hf = fx, hp = p, fx = rfx } }
                end
              end
            end
          end
        end
      end
    end
    return list
  end
  local t_marks = 0
  function X.tick()

    local now = r.time_precise()
    if now - t_marks > 0.25 then t_marks = now; mute_marks() end
    local cnt = r.GetProjectStateChangeCount(0)
    if cnt == last_count then return end
    last_count = cnt
    local redo = tostring(r.Undo_CanRedo2(0))
    if redo == CLEAR or redo == SLOT or redo == LAST or redo == GONE then return end
    local gone = orphans()
    if #gone > 0 then
      r.Undo_BeginBlock2(0)
      for _, e in ipairs(gone) do H.unlink(e.tr, e.s, "a link from a deleted track") end
      r.Undo_EndBlock2(0, GONE, -1)
      last_count = r.GetProjectStateChangeCount(0)
    end

    local v = slot_of(0)
    if v and others_slots()[v] and not FXRACK_NO_SLOT_MOVE then
      r.Undo_BeginBlock2(0); set_pslot(free_pslot()); r.Undo_EndBlock2(0, SLOT, -1)
      last_count = r.GetProjectStateChangeCount(0)
    end
    local seen, late = {}, {}
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)

      local sf = find(tr, X.is_send)
      if sf and sf < r.TrackFX_GetCount(tr) - 1 then late[#late + 1] = { tr = tr, sf = sf } end
      local m = mod_fx(tr)
      local id = m and math.floor(r.TrackFX_GetParam(tr, m, 146) + 0.5) or 0
      if id >= 1 then seen[id] = seen[id] or {}; seen[id][#seen[id] + 1] = { tr = tr, m = m } end
    end
    if #late > 0 then
      r.Undo_BeginBlock2(0)
      for _, e in ipairs(late) do r.TrackFX_CopyToTrack(e.tr, e.sf, e.tr, r.TrackFX_GetCount(e.tr) - 1, true) end
      r.Undo_EndBlock2(0, LAST, -1)
      last_count = r.GetProjectStateChangeCount(0)
    end
    for id, list in pairs(seen) do
      if #list > 1 then
        local g = owner(id)
        local keep = list[1]
        for _, e in ipairs(list) do if r.GetTrackGUID(e.tr) == g then keep = e end end
        r.Undo_BeginBlock2(0)
        for _, e in ipairs(list) do
          if e ~= keep then
            r.TrackFX_SetParam(e.tr, e.m, 146, 0)
            local sf = find(e.tr, X.is_send)
            if sf then r.TrackFX_SetParam(e.tr, sf, 0, 0) end
          end
        end
        own(id, keep.tr)
        r.Undo_EndBlock2(0, CLEAR, -1)
        last_count = r.GetProjectStateChangeCount(0)
      end
    end
  end



  local function same(a, b) return tostring(a) == tostring(b) end
  local function order_send(src_track, dst_track)
    for sd = 0, r.GetTrackNumSends(src_track, 0) - 1 do
      if same(r.GetTrackSendInfo_Value(src_track, 0, sd, "P_DESTTRACK"), dst_track)
        and r.GetTrackSendInfo_Value(src_track, 0, sd, "I_SRCCHAN") == -1 and r.GetTrackSendInfo_Value(src_track, 0, sd, "I_MIDIFLAGS") == 31 then
        return sd
      end
    end
  end




  local function ext(track, k, v)
    if v == nil then local ok, s = r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_x" .. k, "", false); return ok and s ~= "" and s or nil end
    r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_x" .. k, v, true)
  end
  function chan_grow(track, n)
    local cur = r.GetMediaTrackInfo_Value(track, "I_NCHAN")
    if not ext(track, "ch") then
      ext(track, "ch", tostring(math.floor(cur)))
      ext(track, "main", tostring(math.floor(r.GetMediaTrackInfo_Value(track, "C_MAINSEND_NCH"))))
      if r.GetMediaTrackInfo_Value(track, "C_MAINSEND_NCH") == 0 then r.SetMediaTrackInfo_Value(track, "C_MAINSEND_NCH", cur) end
    end
    if n > cur then r.SetMediaTrackInfo_Value(track, "I_NCHAN", n) end
    ext(track, "set", tostring(math.floor(math.max(n, cur))))
  end

  local function chan_shrink(track, need)
    local orig, set = tonumber(ext(track, "ch")), tonumber(ext(track, "set"))
    if not orig then return end
    local cur = r.GetMediaTrackInfo_Value(track, "I_NCHAN")
    if set and cur == set then
      local n = math.max(orig, need)
      if n % 2 == 1 then n = n + 1 end
      r.SetMediaTrackInfo_Value(track, "I_NCHAN", n)
      ext(track, "set", tostring(n))
    end
    if need == 0 then
      r.SetMediaTrackInfo_Value(track, "C_MAINSEND_NCH", tonumber(ext(track, "main")) or 0)
      ext(track, "ch", ""); ext(track, "main", ""); ext(track, "set", "")
    end
  end

  local function free_slot(track, rfx)
    for k = 0, 7 do if r.TrackFX_GetParam(track, rfx, 8 + k) < 0.5 then return k end end
  end
  local function free_send_slot(track, sfx)
    for k = 0, 7 do if r.TrackFX_GetParam(track, sfx, 1 + k) < 0.5 then return k end end
  end





  local function feeds(a, b)
    local seen, todo = {}, { a }
    while #todo > 0 do
      local t = table.remove(todo)
      local k = tostring(t)
      if not seen[k] then
        seen[k] = true
        if k == tostring(b) and t ~= a then return true end
        local par = r.GetParentTrack(t)
        if par and r.GetMediaTrackInfo_Value(t, "B_MAINSEND") == 1 then todo[#todo + 1] = par end
        for sd = 0, r.GetTrackNumSends(t, 0) - 1 do
          local d = r.GetTrackSendInfo_Value(t, 0, sd, "P_DESTTRACK")
          if d then todo[#todo + 1] = d end
        end
      end
    end
    return false
  end
  function X.link(src_track, src, tgt_track, tfx, p, carrier, label)
    if src_track == tgt_track then return false end
    if feeds(tgt_track, src_track) then
      local _, tn = r.GetTrackName(tgt_track)
      if #tn > 12 then tn = tn:sub(1, 11) .. "~" end
      X.msg = { t = r.time_precise(), text = "no link: " .. tn .. " feeds here" }
      return false
    end
    local ok, err = H.install_fx("tobo_rack_mod.jsfx")
    if ok then ok, err = H.install_fx(RECV) end
    if ok and carrier == "send" then ok, err = H.install_fx(SEND) end
    if not ok then r.ShowConsoleMsg("Tobo FX Rack: " .. tostring(err) .. "\n"); return false end
    r.Undo_BeginBlock2(0); r.PreventUIRefresh(1)
    local note
    local function fail(why)
      r.PreventUIRefresh(-1); r.Undo_EndBlock2(0, "Tobo FX Rack: link to another track (failed)", -1)
      if why then r.ShowConsoleMsg("Tobo FX Rack: " .. why .. "\n") end
      return false
    end

    local mfx = mod_fx(src_track)
    if not mfx then
      mfx = r.TrackFX_AddByName(src_track, H.MOD_NAME, false, -1000)
      if mfx < 0 then return fail("could not add the modulator") end
      r.TrackFX_Show(src_track, mfx, 2)
    end


    if r.TrackFX_GetNumParams(src_track, mfx) < 151 then
      r.TrackFX_SetOffline(src_track, mfx, true); r.TrackFX_SetOffline(src_track, mfx, false)
      if r.TrackFX_GetNumParams(src_track, mfx) < 151 then return fail("the modulator JSFX is an old version (reload the project)") end
    end
    local id = link_id(src_track, mfx)
    if not id then return fail("no free link id (63 tracks with links)") end
    local ps = pslot()
    r.TrackFX_SetParam(src_track, mfx, 147, ps)

    local tf, tp = H.map_to_top(tgt_track, tfx, p)
    if not tf then return fail("could not reach the parameter") end
    local rfx = find(tgt_track, X.is_recv)
    if not rfx then
      rfx = r.TrackFX_AddByName(tgt_track, RECV_NAME, false, -1000)
      if rfx < 0 then return fail("could not add the receiver") end
      r.TrackFX_Show(tgt_track, rfx, 2)
      tf = tf + 1
    end
    local k = free_slot(tgt_track, rfx)
    if not k then return fail("the receiver's 8 slots are used") end
    r.TrackFX_SetParam(tgt_track, rfx, 40, ps)
    r.TrackFX_SetParam(tgt_track, rfx, 16 + k, id)
    r.TrackFX_SetParam(tgt_track, rfx, 24 + k, src + 1)


    local function inside(a, b) local p = r.GetParentTrack(a); while p do if p == b then return true end; p = r.GetParentTrack(p) end end
    if carrier == "send" and (inside(src_track, tgt_track) or inside(tgt_track, src_track)) then carrier, note = "memory", "folder" end
    if carrier == "send" then

      local ns = r.GetMediaTrackInfo_Value(src_track, "I_NCHAN")
      local nt = r.GetMediaTrackInfo_Value(tgt_track, "I_NCHAN")
      local ch = math.max(ns, nt)
      if ch + 2 > 64 then return fail("no spare channel (64 used)") end
      chan_grow(src_track, ch + 2); chan_grow(tgt_track, ch + 2)
      local sfx = find(src_track, X.is_send)
      if not sfx then


        sfx = r.TrackFX_AddByName(src_track, SEND_NAME, false, -1)
        if sfx < 0 then return fail("could not add the sender") end
        r.TrackFX_Show(src_track, sfx, 2)
        r.TrackFX_SetParam(src_track, sfx, 0, id)
        r.TrackFX_SetParam(src_track, sfx, 17, ps)
      end
      local sk = free_send_slot(src_track, sfx)
      if not sk then return fail("the sender's 8 slots are used") end
      r.TrackFX_SetParam(src_track, sfx, 1 + sk, src + 1)
      r.TrackFX_SetParam(src_track, sfx, 9 + sk, ch)
      local sd = r.CreateTrackSend(src_track, tgt_track)
      if sd < 0 then return fail("could not make the send") end
      r.SetTrackSendInfo_Value(src_track, 0, sd, "I_SENDMODE", 3)
      r.SetTrackSendInfo_Value(src_track, 0, sd, "I_SRCCHAN", 1024 + ch)
      r.SetTrackSendInfo_Value(src_track, 0, sd, "I_DSTCHAN", 1024 + ch)
      r.SetTrackSendInfo_Value(src_track, 0, sd, "I_MIDIFLAGS", 31)
      r.SetTrackSendInfo_Value(src_track, 0, sd, "D_VOL", 1)
      r.TrackFX_SetParam(tgt_track, rfx, 32 + k, ch)
      r.TrackFX_SetParam(tgt_track, rfx, 8 + k, 2)
    else
      r.TrackFX_SetParam(tgt_track, rfx, 8 + k, 1)
      if not note and not order_send(src_track, tgt_track) then
        local sd = r.CreateTrackSend(src_track, tgt_track)
        if sd >= 0 then
          r.SetTrackSendInfo_Value(src_track, 0, sd, "I_SRCCHAN", -1)
          r.SetTrackSendInfo_Value(src_track, 0, sd, "I_MIDIFLAGS", 31)
        end
      end
    end

    local pre = "param." .. tp .. "."
    local was = H.cfg(tgt_track, tf, pre .. "mod.active") == "1" and H.base_get(tgt_track, tf, tp) or nil
    local base = was or r.TrackFX_GetParamNormalized(tgt_track, tf, tp)
    if not was then H.state.base_raw(tgt_track, tf, tp, base) end
    for key, v in pairs({ ["plink.active"] = 1, ["plink.effect"] = rfx, ["plink.param"] = k, ["plink.scale"] = 1 - base,
        ["plink.offset"] = 0, ["mod.active"] = 1 }) do
      r.TrackFX_SetNamedConfigParm(tgt_track, tf, pre .. key, tostring(v))
    end
    if was then H.base_set(tgt_track, tf, tp, base) end
    r.PreventUIRefresh(-1)
    local _, sn = r.GetTrackName(src_track)
    r.Undo_EndBlock2(0, ("Tobo FX Rack: %s %s -> %s (%s)"):format(sn, src < 8 and ("Macro " .. (src + 1)) or ("Mod " .. (src - 7)),
      label or "?", carrier == "send" and "send" or (note and "shared memory: a send in a folder would double or feed back" or "shared memory")), -1)
    H.state.sig = ""
    return true, tf, tp
  end

  function X.list(src_track)
    local out = {}
    local mfx = mod_fx(src_track)
    if not mfx then return out end
    local id = math.floor(r.TrackFX_GetParam(src_track, mfx, 146) + 0.5)
    if id < 1 then return out end
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      local rfx = tr ~= src_track and find(tr, X.is_recv)
      if rfx then
        local slots = {}
        for k = 0, 7 do
          local c = r.TrackFX_GetParam(tr, rfx, 8 + k)
          if c > 0.5 and math.floor(r.TrackFX_GetParam(tr, rfx, 16 + k) + 0.5) == id then slots[k] = c end
        end
        if next(slots) then
          local _, tn = r.GetTrackName(tr)
          for fx = 0, r.TrackFX_GetCount(tr) - 1 do
            if fx ~= rfx then
              for p = 0, r.TrackFX_GetNumParams(tr, fx) - 1 do
                local pre = "param." .. p .. "."
                if H.cfg(tr, fx, pre .. "plink.active") == "1" and tonumber(H.cfg(tr, fx, pre .. "plink.effect")) == rfx then
                  local k = tonumber(H.cfg(tr, fx, pre .. "plink.param"))
                  if k and slots[k] then
                    local o = math.floor(r.TrackFX_GetParam(tr, rfx, 24 + k) + 0.5) - 1
                    local _, fn = r.TrackFX_GetFXName(tr, fx, ""); local _, pn = r.TrackFX_GetParamName(tr, fx, p, "")
                    local lab = ("%s -> %s: %s: %s (%s)"):format(o < 8 and ("Macro " .. (o + 1)) or ("Mod " .. (o - 7)), tn,
                      fn:gsub("^%w+: ", ""):gsub(" %(.-%)$", ""), pn, slots[k] > 1.5 and "send" or "shared memory")
                    out[#out + 1] = { label = lab, remove = function()
                      H.unlink(tr, { fx = find(tr, X.is_recv), p = k, hf = fx, hp = p }, lab)
                    end }
                  end
                end
              end
            end
          end
        end
      end
    end
    return out
  end

  function X.src_name(track, rfx, k)
    local id = math.floor(r.TrackFX_GetParam(track, rfx, 16 + k) + 0.5)
    local o = math.floor(r.TrackFX_GetParam(track, rfx, 24 + k) + 0.5) - 1
    local st = X.track_of_id(id)
    local tn = "?"
    if st then local _, n = r.GetTrackName(st); tn = n end
    local via = r.TrackFX_GetParam(track, rfx, 8 + k) > 1.5 and " (send)" or ""
    return tn .. ": " .. (o < 8 and ("Macro " .. (o + 1)) or ("Mod " .. (o - 7))) .. via
  end


  function X.cleanup(track)
    local rfx = find(track, X.is_recv)
    if not rfx then return end
    local used = {}
    for fx = 0, r.TrackFX_GetCount(track) - 1 do
      for p = 0, r.TrackFX_GetNumParams(track, fx) - 1 do
        local pre = "param." .. p .. "."
        if H.cfg(track, fx, pre .. "plink.active") == "1" and tonumber(H.cfg(track, fx, pre .. "plink.effect")) == rfx then
          used[tonumber(H.cfg(track, fx, pre .. "plink.param")) or -1] = true
        end
      end
    end
    local any = false
    local touched_src = {}
    for k = 0, 7 do
      local c = r.TrackFX_GetParam(track, rfx, 8 + k)
      if c > 0.5 and not used[k] then
        if c > 1.5 then

          local ch = math.floor(r.TrackFX_GetParam(track, rfx, 32 + k) + 0.5)
          local st = X.track_of_id(math.floor(r.TrackFX_GetParam(track, rfx, 16 + k) + 0.5))
          if st then
            touched_src[#touched_src + 1] = st
            for sd = r.GetTrackNumSends(st, 0) - 1, 0, -1 do

              local g = function(k) return r.GetTrackSendInfo_Value(st, 0, sd, k) end
              if same(g("P_DESTTRACK"), track) and g("I_SRCCHAN") == 1024 + ch and g("I_DSTCHAN") == 1024 + ch then
                r.RemoveTrackSend(st, 0, sd)
              end
            end
            local sfx = find(st, X.is_send)
            if sfx then
              local left = false
              for sk = 0, 7 do
                if math.floor(r.TrackFX_GetParam(st, sfx, 9 + sk) + 0.5) == ch and r.TrackFX_GetParam(st, sfx, 1 + sk) > 0.5 then
                  r.TrackFX_SetParam(st, sfx, 1 + sk, 0)
                elseif r.TrackFX_GetParam(st, sfx, 1 + sk) > 0.5 then left = true end
              end
              if not left then r.TrackFX_Delete(st, sfx) end
            end
          end
        end
        if c < 1.5 then

          local id = math.floor(r.TrackFX_GetParam(track, rfx, 16 + k) + 0.5)
          local still = false
          for j = 0, 7 do
            if j ~= k and r.TrackFX_GetParam(track, rfx, 8 + j) > 0.5 and r.TrackFX_GetParam(track, rfx, 8 + j) < 1.5
              and used[j] and math.floor(r.TrackFX_GetParam(track, rfx, 16 + j) + 0.5) == id then still = true end
          end
          local st = X.track_of_id(id)
          local sd = st and not still and order_send(st, track)
          if sd then r.RemoveTrackSend(st, 0, sd) end
        end
        r.TrackFX_SetParam(track, rfx, 8 + k, 0)
      elseif c > 0.5 then any = true end
    end

    local need = 0
    for k = 0, 7 do
      if r.TrackFX_GetParam(track, rfx, 8 + k) > 1.5 then need = math.max(need, math.floor(r.TrackFX_GetParam(track, rfx, 32 + k) + 0.5) + 2) end
    end
    chan_shrink(track, need)
    for _, st in ipairs(touched_src) do
      local sfx = find(st, X.is_send)
      local sn = 0
      if sfx then
        for sk = 0, 7 do
          if r.TrackFX_GetParam(st, sfx, 1 + sk) > 0.5 then sn = math.max(sn, math.floor(r.TrackFX_GetParam(st, sfx, 9 + sk) + 0.5) + 2) end
        end
      end
      chan_shrink(st, sn)
    end
    if not any then r.TrackFX_Delete(track, rfx) end
  end
  return X
end
