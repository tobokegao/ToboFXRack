-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)







local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = { { "Tobo Step Seq", "seq", 344, false } }
  function M.kind(name) for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope() return false end
  local BLUE, ORANGE, CELL, CELL2, LINE = 0x006599, 0xff7a14, 0xffffff, 0xdde2e8, 0xa9b0b8
  local RATES = { "1/8", "1/16", "1/32", "1/8T", "1/16T" }
  local RATE_BEATS = { 0.5, 0.25, 0.125, 1 / 3, 1 / 6 }
  local GM = { [35] = "Kick 2", [36] = "Kick", [37] = "Rim", [38] = "Snare", [39] = "Clap", [40] = "Snare 2", [41] = "Tom L2",
    [42] = "Hat", [43] = "Tom L", [44] = "Pedal", [45] = "Tom M", [46] = "O.hat", [47] = "Tom M2", [48] = "Tom H",
    [49] = "Crash", [50] = "Tom H2", [51] = "Ride", [53] = "Bell", [54] = "Tamb", [56] = "Cowbell", [57] = "Crash 2",
    [59] = "Ride 2", [60] = "Bongo H", [61] = "Bongo L", [69] = "Cabasa", [70] = "Maracas", [75] = "Claves" }
  local NN = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
  local function note_name(n) return NN[n % 12 + 1] .. tostring(n // 12 - 1) end
  M.note_name = note_name
  local ST = {}
  local function stt(d) local s = ST[d.guid] or { row = 0 }; ST[d.guid] = s; return s end
  M.st = stt

  local function P(track, d, p) return (r.TrackFX_GetParam(track, d.fx, p)) end
  local function slot(pat, row, step) return 16 + pat * 16 + row * 2 + (step >= 8 and 1 or 0), 8 ^ (step % 8) end
  function M.level(track, d, pat, row, step)
    local p, w = slot(pat, row, step)
    return math.floor(math.floor(P(track, d, p) + 0.5) / w) % 8
  end
  function M.set_level(track, d, pat, row, step, lv)
    local p, w = slot(pat, row, step)
    local v = math.floor(P(track, d, p) + 0.5)
    local old = math.floor(v / w) % 8
    r.TrackFX_SetParam(track, d.fx, p, v + (lv - old) * w)
  end
  local function undo_point(track, d, what, fn)
    r.Undo_BeginBlock2(0); fn(); r.Undo_EndBlock2(0, "Tobo FX Rack: Step Seq " .. what, -1)
  end


  local function rect(x, y, w, h, c, edge)
    local dl, ox, oy, u = H.dl(), H.ox(), H.oy(), H.u
    if edge then r.ImGui_DrawList_AddRectFilled(dl, ox + u(x), oy + u(y), ox + u(x + w), oy + u(y + h), H.col(edge), u(2)) end
    local e = edge and H.LNp() or 0
    r.ImGui_DrawList_AddRectFilled(dl, ox + u(x) + e, oy + u(y) + e, ox + u(x + w) - e, oy + u(y + h) - e, H.col(c), u(2) - e)
  end
  local function btn(x, y, w, label, on, fill)
    H.box(x, y, w, 13, on and (fill or H.ONC) or H.WHITE)
    H.label_box(x, y, w, 13, label, 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 13) then H.mouse.pressed = false; return true end
  end

  local function drag_box(track, d, x, y, w, label, p, lo, hi, per)
    local s = stt(d)
    H.box(x, y, w, 13, H.WHITE); H.label_box(x, y, w, 13, label, 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 13) then
      s.drag = { kind = "box", p = p, y0 = H.mouse.y, v0 = P(track, d, p), lo = lo, hi = hi, per = per }
      H.mouse.pressed = false
    end
  end




  local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local B64I = {}
  for i = 1, 64 do B64I[B64:byte(i)] = i - 1 end
  local function unb64(t)
    local out, acc, bits = {}, 0, 0
    for i = 1, #t do
      local v = B64I[t:byte(i)]
      if v then
        acc = (acc << 6) | v; bits = bits + 6
        if bits >= 8 then bits = bits - 8; out[#out + 1] = string.char((acc >> bits) & 0xFF) end
      end
    end
    return table.concat(out)
  end
  function M.playtime_tracks()
    local found, list = {}, {}
    local function add(tr) if tr and not found[tr] then found[tr] = true; list[#list + 1] = tr end end
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      for f = 0, r.TrackFX_GetCount(tr) - 1 do
        local _, nm = r.TrackFX_GetFXName(tr, f)
        if nm:find("Helgobox", 1, true) then
          local ok, ch = r.TrackFX_GetNamedConfigParm(tr, f, "vst_chunk")
          local js = ok and unb64(ch) or ""
          local cols = 0
          for cps in js:gmatch('"clip_play_settings":(%b{})') do
            local g = cps:match('"track":"([%x%-]+)"')
            if g then
              for k = 0, r.CountTracks(0) - 1 do
                local x = r.GetTrack(0, k)
                if r.GetTrackGUID(x) == "{" .. g .. "}" then add(x); cols = cols + 1 end
              end
            end
          end
          if cols == 0 then add(tr) end
        end
      end
    end
    return list
  end



  local CUE_MIDI = 16 << 22
  local function our_send(src, i, track)
    local f = r.GetTrackSendInfo_Value(src, 0, i, "I_MIDIFLAGS")
    return r.GetTrackSendInfo_Value(src, 0, i, "P_DESTTRACK") == track and r.GetTrackSendInfo_Value(src, 0, i, "I_DSTCHAN") == 2
      and (f == 31 or f == CUE_MIDI)
  end
  local function cue_send(src, i)
    r.SetTrackSendInfo_Value(src, 0, i, "I_SRCCHAN", 0); r.SetTrackSendInfo_Value(src, 0, i, "I_DSTCHAN", 2)
    r.SetTrackSendInfo_Value(src, 0, i, "I_SENDMODE", 1); r.SetTrackSendInfo_Value(src, 0, i, "I_MIDIFLAGS", CUE_MIDI)
  end
  function M.set_follow(track, d, on)
    local n = 0
    r.Undo_BeginBlock2(0)
    if on then
      if r.GetMediaTrackInfo_Value(track, "I_NCHAN") < 4 then r.SetMediaTrackInfo_Value(track, "I_NCHAN", 4) end
      r.SetMediaTrackInfo_Value(track, "C_MAINSEND_NCH", 2)
      for _, src in ipairs(M.playtime_tracks()) do
        if src ~= track then
          local have = false
          for i = 0, r.GetTrackNumSends(src, 0) - 1 do if our_send(src, i, track) then have = true; cue_send(src, i) end end
          if not have then cue_send(src, r.CreateTrackSend(src, track)) end
          n = n + 1
        end
      end
    else
      for t = 0, r.CountTracks(0) - 1 do
        local src = r.GetTrack(0, t)
        for i = r.GetTrackNumSends(src, 0) - 1, 0, -1 do if our_send(src, i, track) then r.RemoveTrackSend(src, 0, i) end end
      end
    end
    r.TrackFX_SetParam(track, d.fx, 1, on and 1 or 0)
    r.Undo_EndBlock2(0, "Tobo FX Rack: Step Seq follow clips " .. (on and "on" or "off"), -1)
    return n
  end


  local GX, CP, GY, RH = 54, 16.5, 46, 10
  local function cell_x(st) return GX + st * CP + (st // 4) * 2 end
  M.geom = { GX = GX, CP = CP, GY = GY, RH = RH, cell_x = function(st) return 6 + cell_x(st) end }



  function M.to_item(track, d)
    local pat = math.floor(P(track, d, 0) + 0.5)
    local nst = math.max(1, math.min(16, math.floor(P(track, d, 3) + 0.5)))
    local len = RATE_BEATS[math.floor(P(track, d, 4) + 0.5) + 1] or 0.25
    local sw = math.max(0, math.min(50, P(track, d, 5))) / 100 * len
    local gt = math.max(0.05, math.min(1, P(track, d, 6) / 100)) * len
    local ch = math.max(0, math.min(15, math.floor(P(track, d, 7) + 0.5) - 1))
    local t0, t1 = r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
    if t1 <= t0 then
      t0 = r.GetCursorPosition()
      local _, bar = r.TimeMap2_timeToBeats(0, t0)
      t1 = r.TimeMap2_beatsToTime(0, 0, bar + 4)
      t0 = r.TimeMap2_beatsToTime(0, 0, bar)
    end
    local n = 0
    undo_point(track, d, "pattern written as an item", function()
      local item = r.CreateNewMIDIItemInProj(track, t0, t1, false)
      local take = r.GetActiveTake(item)
      local q0 = r.TimeMap2_timeToQN(0, t0)
      local q1 = r.TimeMap2_timeToQN(0, t1)
      local s = math.ceil(q0 / len - 1e-9)
      while s * len < q1 - 1e-9 do
        local q = s * len + (s % 2 == 1 and sw or 0)
        local st = s % nst
        for row = 0, 7 do
          local lv = M.level(track, d, pat, row, st)
          if lv > 0 and q < q1 then
            local a = r.MIDI_GetPPQPosFromProjQN(take, q)
            local b = r.MIDI_GetPPQPosFromProjQN(take, math.min(q1, q + gt))
            local nn = math.floor(P(track, d, 8 + row) + 0.5)
            r.MIDI_InsertNote(take, false, false, a, b, ch, nn, math.max(1, math.floor(127 * lv / 7 + 0.5)), true); n = n + 1
          end
        end
        s = s + 1
      end
      r.MIDI_Sort(take)
      r.GetSetMediaItemTakeInfo_String(take, "P_NAME", "Step Seq " .. string.char(65 + pat), true)
      r.TrackFX_SetParam(track, d.fx, 80, 0)
    end)
    return n
  end




  function M.clock_item(track, d)
    local num = r.TimeMap_GetTimeSigAtTime(0, r.GetCursorPosition())
    local n = 0
    undo_point(track, d, "clock clip", function()
      local idx = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER"))
      r.InsertTrackAtIndex(idx, false)
      local ct = r.GetTrack(0, idx)
      r.GetSetMediaTrackInfo_String(ct, "P_NAME", "Clock clip (Step Seq)", true)
      r.SetMediaTrackInfo_Value(ct, "B_MAINSEND", 0)
      local t = r.GetCursorPosition()
      local _, bar = r.TimeMap2_timeToBeats(0, t)
      local t0 = r.TimeMap2_beatsToTime(0, 0, bar)
      local t1 = r.TimeMap2_beatsToTime(0, 0, bar + 1)
      local item = r.CreateNewMIDIItemInProj(ct, t0, t1, false)
      local take = r.GetActiveTake(item)
      local q0 = r.TimeMap2_timeToQN(0, t0)
      local q1 = r.TimeMap2_timeToQN(0, t1)
      local nb = math.max(1, math.floor(num + 0.5))
      local step = (q1 - q0) / nb
      for k = 0, nb - 1 do
        local a = r.MIDI_GetPPQPosFromProjQN(take, q0 + k * step)
        local b = r.MIDI_GetPPQPosFromProjQN(take, q0 + k * step + step / 4)
        r.MIDI_InsertNote(take, false, false, a, b, 0, k == 0 and 0 or 1, 100, true); n = n + 1
      end
      r.MIDI_Sort(take)
      r.GetSetMediaItemTakeInfo_String(take, "P_NAME", "Clock clip", true)
    end)
    return n
  end

  function M.draw(track, d, x0)
    local s = stt(d)
    local mouse = H.mouse
    local u = H.u
    H.cell(x0 + 8, H.M + 22, 328, 126)
    x0 = x0 + 6
    local y = H.M + 28
    local pat = math.floor(P(track, d, 0) + 0.5)
    local playing_pat = math.floor(P(track, d, 82) + 0.5)
    local play_on = P(track, d, 80) >= 0.5
    local is_playing = r.GetPlayState() & 1 == 1
    local follow = P(track, d, 1) >= 0.5
    local following = follow and not is_playing and P(track, d, 81) >= 0

    for i = 0, 3 do
      local x = x0 + 8 + i * 16
      if btn(x, y, 14, string.char(65 + i), pat == i) and pat ~= i then
        undo_point(track, d, "pattern " .. string.char(65 + i), function() r.TrackFX_SetParam(track, d.fx, 0, i) end)
        pat = i
      end
      if (is_playing or following) and play_on and playing_pat == i and pat ~= i then rect(x + 2, y + 14.5, 10, 1.5, ORANGE) end
    end
    if btn(x0 + 74, y, 30, "Play", play_on) then
      undo_point(track, d, play_on and "play off" or "play on", function() r.TrackFX_SetParam(track, d.fx, 80, play_on and 0 or 1) end)
      play_on = not play_on
    end
    local nst = math.max(1, math.min(16, math.floor(P(track, d, 3) + 0.5)))
    drag_box(track, d, x0 + 108, y, 30, ("%d st"):format(nst), 3, 1, 16, 6)
    local ri = math.floor(P(track, d, 4) + 0.5)
    if btn(x0 + 142, y, 30, RATES[ri + 1] or "?", false) then
      undo_point(track, d, "rate", function() r.TrackFX_SetParam(track, d.fx, 4, (ri + 1) % 5) end)
    end

    if btn(x0 + 176, y, 22, "PT", follow) then s.msg = { t = r.time_precise(), n = M.set_follow(track, d, not follow), pt = true }; follow = not follow end

    if H.mouse.rpressed and not H.busy() and H.hit_rect(x0 + 176, y, 22, 13) then
      H.mouse.rpressed = false; s.msg = { t = r.time_precise(), n = M.clock_item(track, d), clock = true }
    end
    drag_box(track, d, x0 + 202, y, 38, ("Sw %d%%"):format(math.floor(P(track, d, 5) + 0.5)), 5, 0, 50, 2)
    drag_box(track, d, x0 + 244, y, 38, ("Gt %d%%"):format(math.floor(P(track, d, 6) + 0.5)), 6, 5, 100, 1)
    local recent = s.msg and r.time_precise() - s.msg.t < 2.5
    local label = recent and (s.msg.clock and "Clock" or s.msg.pt and (follow and ("%d trk"):format(s.msg.n) or "PT off") or ("%d notes"):format(s.msg.n)) or "To item"
    if btn(x0 + 286, y, 42, label, false) then s.msg = { t = r.time_precise(), n = M.to_item(track, d) } end

    local head = -1
    if is_playing and play_on and playing_pat == pat then
      local len = RATE_BEATS[ri + 1] or 0.25
      local q = r.TimeMap2_timeToQN(0, r.GetPlayPosition())
      head = math.floor(q / len) % nst
    elseif following and play_on and playing_pat == pat then
      head = math.floor(P(track, d, 81) + 0.5)
    end
    M.head = head

    local Zs = u(1000) / 1000
    local mx, my = mouse.x / Zs, mouse.y / Zs
    for row = 0, 7 do
      local yy = H.M + GY + row * RH
      local nn = math.floor(P(track, d, 8 + row) + 0.5)
      local sel = s.row == row
      if sel then rect(x0 + 6, yy - 0.5, 46, RH - 0.5, 0xd3e2ee) end
      H.text(x0 + 9, GM[nn] or note_name(nn), 3, H.INK, yy + 5)
      H.text(x0 + 50, note_name(nn), 3, 0x8a97a3, yy + 5, "r")
      if mouse.pressed and not H.busy() and H.hit_rect(x0 + 6, yy, 46, RH) then
        s.row = row; s.drag = { kind = "note", row = row, y0 = mouse.y, v0 = nn }; mouse.pressed = false
      end
      for st = 0, 15 do
        local cx = x0 + cell_x(st)
        local lv = M.level(track, d, pat, row, st)
        local live = st < nst
        local fill = lv > 0 and (st == head and ORANGE or BLUE) or ((st // 4) % 2 == 0 and CELL or CELL2)
        if not live then fill = lv > 0 and 0x9fb8c8 or 0xeff1f3 end
        rect(cx, yy, CP - 2.5, RH - 1.5, fill, lv == 0 and LINE or nil)
        if lv > 0 then rect(cx + 1.5, yy + 1.5 + (RH - 4.5) * (1 - lv / 7), 1.5, (RH - 4.5) * lv / 7, H.WHITE) end
        if mouse.pressed and not H.busy() and H.hit_rect(cx, yy, CP - 1, RH) then
          local mode = lv > 0 and 0 or (s.last or 6)
          s.drag = { kind = "paint", mode = mode, row = row, done = {} }
          s.row = row; mouse.pressed = false
        end
      end
    end

    if head >= 0 then
      local X = H.ox() + u(x0 + cell_x(head) + (CP - 2.5) / 2)
      r.ImGui_DrawList_AddLine(H.dl(), X, H.oy() + u(H.M + GY - 3), X, H.oy() + u(H.M + GY + 8 * RH), H.col(ORANGE), 1.5 * H.LNp())
    end

    local vy, vh = H.M + GY + 8 * RH + 1.5, 14
    H.text(x0 + 9, "VEL", 3, H.INK, vy + vh / 2)
    for st = 0, 15 do
      local cx = x0 + cell_x(st)
      local lv = M.level(track, d, pat, s.row, st)
      rect(cx, vy, CP - 2.5, vh, CELL, LINE)
      if lv > 0 then rect(cx + 1.5, vy + vh - 1 - (vh - 2.5) * lv / 7, CP - 5.5, (vh - 2.5) * lv / 7, BLUE) end
    end
    if mouse.pressed and not H.busy() and H.hit_rect(x0 + GX, vy, 16 * CP + 6, vh) then
      s.drag = { kind = "vel", row = s.row, done = {} }; mouse.pressed = false
    end

    local g = s.drag
    if g then
      if g.kind == "box" then
        local v = math.max(g.lo, math.min(g.hi, math.floor(g.v0 + (g.y0 - mouse.y) / u(g.per) + 0.5)))
        if v ~= math.floor(P(track, d, g.p) + 0.5) then r.TrackFX_SetParam(track, d.fx, g.p, v) end
      elseif g.kind == "note" then
        local v = math.max(0, math.min(127, math.floor(g.v0 + (g.y0 - mouse.y) / u(6) + 0.5)))
        if v ~= math.floor(P(track, d, 8 + g.row) + 0.5) then r.TrackFX_SetParam(track, d.fx, 8 + g.row, v) end
      elseif g.kind == "paint" then
        for st = 0, 15 do
          local cx = x0 + cell_x(st)
          if mx >= cx and mx < cx + CP then
            if M.level(track, d, pat, g.row, st) ~= g.mode then M.set_level(track, d, pat, g.row, st, g.mode) end
          end
        end
      elseif g.kind == "vel" then
        local lv = math.max(1, math.min(7, math.floor((vy + vh - my) / vh * 7 + 0.5)))
        for st = 0, 15 do
          local cx = x0 + cell_x(st)
          if mx >= cx and mx < cx + CP and M.level(track, d, pat, g.row, st) ~= lv then
            M.set_level(track, d, pat, g.row, st, lv); s.last = lv
          end
        end
      end
      if not mouse.down then

        local what = ({ box = "setting", note = "row note", paint = "steps", vel = "velocity" })[g.kind]
        local vals = {}
        for p = 3, 79 do vals[p] = P(track, d, p) end
        undo_point(track, d, what, function() for p, v in pairs(vals) do r.TrackFX_SetParam(track, d.fx, p, v) end end)
        s.drag = nil
      end
    end
  end
  return M
end
