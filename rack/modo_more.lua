-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)


















local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = { { "MODO BASS 2", "modo", 452, false } }
  function M.kind(name) for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope() return false end

  local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local INV = {}
  for i = 1, 64 do INV[B64:byte(i)] = i - 1 end
  local function unb64(c)
    local out, buf, bits = {}, 0, 0
    for i = 1, #c do
      local v = INV[c:byte(i)]
      if v then
        buf = ((buf << 6) | v) & 0xffffff; bits = bits + 6
        if bits >= 8 then bits = bits - 8; out[#out + 1] = string.char((buf >> bits) & 255) end
      end
    end
    return table.concat(out)
  end
  local function b64(s)
    local out = {}
    for i = 1, #s, 3 do
      local a1, a2, a3 = s:byte(i, i + 2)
      local v = (a1 << 16) | ((a2 or 0) << 8) | (a3 or 0)
      out[#out + 1] = B64:sub((v >> 18) + 1, (v >> 18) + 1) .. B64:sub(((v >> 12) & 63) + 1, ((v >> 12) & 63) + 1)
        .. (a2 and B64:sub(((v >> 6) & 63) + 1, ((v >> 6) & 63) + 1) or "=") .. (a3 and B64:sub((v & 63) + 1, (v & 63) + 1) or "=")
    end
    return table.concat(out)
  end
  M.b64, M.unb64 = b64, unb64

  local JA = ".ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+"
  local JI = {}
  for i = 1, #JA do JI[JA:byte(i)] = i - 1 end
  local function jdec(s)
    local n, t = s:match("^(%d+)%.(.*)$")
    n = tonumber(n)
    if not n then return "" end
    local out, acc, nb = {}, 0, 0
    for i = 1, #t do
      local v = JI[t:byte(i)] or 0
      acc = acc | (v << nb); nb = nb + 6
      while nb >= 8 and #out < n do out[#out + 1] = string.char(acc & 255); acc = acc >> 8; nb = nb - 8 end
    end
    return table.concat(out)
  end
  M.jdec = jdec



  function M.parse(bin)
    local P = { v = {}, at = {}, kind = {} }
    local a = bin:find("AppState\0", 1, true)
    if not a then return P end
    local e = bin:find("JUCEPrivateData", a, true) or #bin
    local part = bin:sub(a, e)
    local off = a - 1
    for nm, pos in part:gmatch("([%w_]+)%z\1\t\4()") do
      P.v[nm] = (string.unpack("<d", part, pos)); P.at[nm] = off + pos; P.kind[nm] = "d"
    end
    for nm, pos, b in part:gmatch("([%w_]+)%z\1\1()([\2\3])") do

      P.v[nm] = b == "\2"; P.at[nm] = off + pos; P.kind[nm] = "b"
    end
    for nm, s in part:gmatch("([%w_]+)%z\1.\5([^%z]*)%z") do P.v[nm] = s; P.kind[nm] = "s" end

    for nm, s in part:gmatch("([%w_]+)%z\2..\5([^%z]*)%z") do P.v[nm] = s; P.kind[nm] = "s" end

    P.node = {}
    for _, k in ipairs({ "Stomp0", "Stomp1", "Stomp2", "Stomp3", "AmpNode" }) do
      local s = type(P.v[k]) == "string" and P.v[k] or ""
      local t = jdec(s):match("(%u%w-)State")
      P.node[k] = t
    end
    return P
  end
  local NODE_NAME = { Comp = "Comp", Distortion = "Distortion", Octaver = "Octaver", GraphicEQ = "Graphic EQ",
    AmpTube = "Tube amp", AmpSolid = "Solid amp", Chorus = "Chorus", Delay = "Delay", Envelope = "Envelope",
    Fuzz = "Fuzz", Overdrive = "Overdrive", Reverb = "Reverb", Wah = "Wah", Phaser = "Phaser", Flanger = "Flanger" }
  local function node_name(t)
    if not t then return "empty" end
    return NODE_NAME[t] or t:gsub("(%l)(%u)", "%1 %2")
  end

  local ST = {}
  local function stt(d) local s = ST[d.guid] or { page = 1, t = -1 }; ST[d.guid] = s; return s end
  M.st = stt

  function M.state(track, d)
    local s = stt(d)
    local now = r.time_precise()
    if (now - s.t >= 1.0 or not s.P) and not s.drag then
      s.t = now
      local ok, c = r.TrackFX_GetNamedConfigParm(track, d.fx, "vst_chunk")
      if ok and c ~= s.raw then
        s.raw = c
        s.bin = unb64(c)
        s.P = M.parse(s.bin)
      end
    end
    return s.P or { v = {}, at = {}, kind = {}, node = {} }
  end

  function M.write(track, d, vals)
    local s = stt(d)
    if not s.bin then M.state(track, d) end
    local P, bin = s.P, s.bin
    if not (P and bin) then return false end
    for nm, v in pairs(vals) do
      local at = P.at[nm]
      if at and P.kind[nm] == "d" and type(v) == "number" then
        bin = bin:sub(1, at - 1) .. string.pack("<d", v) .. bin:sub(at + 8)
      elseif at and P.kind[nm] == "b" and type(v) == "boolean" then
        bin = bin:sub(1, at - 1) .. (v and "\2" or "\3") .. bin:sub(at + 1)
      end
    end
    local c = b64(bin)
    local ok = r.TrackFX_SetNamedConfigParm(track, d.fx, "vst_chunk", c)
    M.writes = (M.writes or 0) + 1
    if ok then
      s.bin = bin
      for nm, v in pairs(vals) do if P.at[nm] then P.v[nm] = v end end
      s.raw = nil; s.t = r.time_precise()
    end
    return ok
  end
  local function point(track, d) r.Undo_OnStateChangeEx2(0, "Tobo FX Rack: MODO BASS 2 state", 2, d.fx) end

  local GUARD = "tobo_rack_guard.jsfx"
  local function guard_id(track, d) return d.guard_post and math.floor((r.TrackFX_GetParam(track, d.guard_post, 1)) + 0.5) end
  local function guard_base(id) return 31000000 + id * 16 end
  local function new_guard_id()
    local mx = 0
    for t = -1, r.CountTracks(0) - 1 do
      local tr = t < 0 and r.GetMasterTrack(0) or r.GetTrack(0, t)
      for f = 0, r.TrackFX_GetCount(tr) - 1 do
        local ok, id = FXRACK_ident(tr, f)
        if ok and id:lower():match("tobo_rack_guard%.jsfx$") then mx = math.max(mx, math.floor((r.TrackFX_GetParam(tr, f, 1)) + 0.5)) end
      end
    end
    return mx % 4095 + 1
  end
  local function guard_off(track) local _, v = r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_modo_guard", "", false); return v == "off" end
  function M.guard_add(track, d)
    if d.guard_post or not FXRACK_alone(track, d, true) or not H.install(GUARD) then return false end
    local id = new_guard_id()
    local pre = r.TrackFX_AddByName(track, "JS:fx_rack_dock/" .. GUARD, false, -1000 - d.fx)
    if pre < 0 then return false end
    d.fx = d.fx + 1
    local post = r.TrackFX_AddByName(track, "JS:fx_rack_dock/" .. GUARD, false, -1000 - (d.fx + 1))
    for _, f in ipairs({ pre, post }) do
      if f >= 0 then
        r.TrackFX_SetParam(track, f, 0, f == pre and 0 or 1); r.TrackFX_SetParam(track, f, 1, id)
        r.TrackFX_Show(track, f, 2)
      end
    end
    d.guard_pre, d.guard_post = pre, post >= 0 and post or nil
    r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_modo_guard", "", true)
    return true
  end
  function M.guard_remove(track, d)
    for _, f in ipairs({ d.guard_post or -1, d.guard_pre or -1 }) do
      if f >= 0 then r.TrackFX_Delete(track, f) end
    end
    if d.guard_pre then d.fx = d.fx - 1 end
    d.guard_pre, d.guard_post = nil, nil
    r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_modo_guard", "off", true)
  end


  local function guard_arm(track, d)
    local id = guard_id(track, d)
    if id then r.gmem_attach("tobo_rack"); r.gmem_write(guard_base(id) + 2, 1) end
  end
  local NOTE = {}
  local function playing(track, d)
    if r.GetPlayState() & 5 ~= 0 then return true end
    local id = guard_id(track, d)
    if not id then return false end
    r.gmem_attach("tobo_rack")
    local b = guard_base(id)
    local n, held, now = r.gmem_read(b + 5), r.gmem_read(b + 1), r.time_precise()
    local s = NOTE[d.guid] or {}; NOTE[d.guid] = s
    if s.n ~= n then s.n, s.t = n, now end
    return held > 0 or (s.t and now - s.t < 2)
  end
  local function commit(track, d, vals, what)
    r.Undo_BeginBlock2(0)
    M.write(track, d, vals)
    if not d.guard_post and not guard_off(track) then M.guard_add(track, d) end
    guard_arm(track, d)
    r.Undo_EndBlock2(0, "Tobo FX Rack: MODO BASS 2 " .. what, -1)
  end


  local function db(v) return v > 0 and ("%.1f dB"):format(20 * math.log(v, 10)) or "-inf" end
  local PAGES = {
    { "Bass", {
      { "ElecBridgeVolume", "Bridge" }, { "ElecBridgePosition", "Br. pos" }, { "ElecNeckVolume", "Neck" },
      { "ElecNeckPosition", "Nk. pos" }, { "ElecPiezo", "Piezo" }, { "ElecTone", "Tone" }, { "ElecBass", "Bass" },
      { "ElecMiddle", "Mid" }, { "ElecTreble", "Treble" }, { "PluckPosition", "Pluck" } } },
    { "Play / mix", {
      { "Muting", "Muting", 0, 100, "%.0f" }, { "DetachNoise", "Detach" }, { "SlideNoise", "Slide" },
      { "MicsVolume", "Mics" }, { "MicRoomVolume", "Room" }, { "AmpGain", "Amp gain" }, { "DIGain", "DI" },
      { "MasterGain", "Master", 0, 1, db } } },
  }
  M.PAGES = PAGES
  local function knob_fmt(k, v)
    local f = k[5]
    if type(f) == "function" then return f(v) end
    return (f or "%.1f"):format(v)
  end

  local function pill(x, y, w, label, on, pale)
    H.box(x, y, w, 13, on and H.ONC or H.WHITE)
    H.label_box(x, y, w, 13, label, 3, not on and pale and H.PALE or H.INK)
  end
  local function fit(s, w)
    local px = H.u(w)
    if H.measure(s, 3) <= px then return s end
    while #s > 1 and H.measure(s .. "..", 3) > px do s = s:sub(1, -2) end
    return s .. ".."
  end
  local function toggle(track, d, P, nm, x, y, w, label)
    local on = P.v[nm] == true
    pill(x, y, w, fit(label, w - 6), on, P.v[nm] == nil)
    if P.v[nm] ~= nil and H.mouse.pressed and not H.busy() and H.hit_rect(x, y - 1, w, 15) then
      H.mouse.pressed = false
      point(track, d)
      commit(track, d, { [nm] = not on }, nm .. (on and " off" or " on"))
    end
  end

  function M.draw(track, d, x0)
    local s = stt(d)
    local P = M.state(track, d)
    local V = P.v
    local W = M.width("modo")
    local y = H.M + 22

    local pre = (V._preset_name or ""):gsub("^.*[/\\]", ""):gsub("%.mb2?$", "")
    H.text(x0 + 8, "PRESET", 3, H.INK, y + 6.5)
    H.box(x0 + 44, y, 196, 13, H.WHITE)
    H.label_box(x0 + 44, y, 196, 13, fit(pre ~= "" and pre or "(no name)", 186), 3, H.INK)
    pill(x0 + 244, y, 112, fit(V.BassModel or "?", 104), false)
    pill(x0 + 360, y, W - 8 - 360, fit(V.PlayStyle or "?", W - 16 - 360), false)

    local y2 = y + 17
    H.text(x0 + 8, "PICKUPS", 3, H.INK, y2 + 6.5)
    toggle(track, d, P, "ElecBridgeIsOn", x0 + 52, y2, 120, "Bridge " .. (V.ElecBridgeType or ""))
    toggle(track, d, P, "ElecNeckIsOn", x0 + 176, y2, 120, "Neck " .. (V.ElecNeckType or ""))
    pill(x0 + 300, y2, W - 8 - 300, fit((V.ElecCircuit or "?") .. " circuit", W - 16 - 300), false)

    local y3 = y2 + 16.5
    local str = {}
    for _, k in ipairs({ "StringType", "StringGauge", "StringAge", "StringAction" }) do
      if V[k] then str[#str + 1] = (V[k]:gsub("%s+", " ")) end
    end
    H.text(x0 + 8, "STRINGS", 3, H.INK, y3 + 6.5)
    H.text(x0 + 52, fit(table.concat(str, ", "), W - 60), 3, H.INK, y3 + 6.5)

    local y4 = y3 + 16.5
    local slots = { { "Stomp0", "Stomp0IsOn" }, { "Stomp1", "Stomp1IsOn" }, { "Stomp2", "Stomp2IsOn" }, { "Stomp3", "Stomp3IsOn" },
      { "AmpNode", "AmpOn" } }
    H.text(x0 + 8, "FX", 3, H.INK, y4 + 6.5)
    local sw = (W - 52 - 8 - 4 * 4) / 5
    for i, sl in ipairs(slots) do
      toggle(track, d, P, sl[2], x0 + 52 + (i - 1) * (sw + 4), y4, sw, node_name(P.node[sl[1]]))
    end

    local y5 = y4 + 18.5
    for i, pg in ipairs(PAGES) do
      local px = x0 + 8 + (i - 1) * 64
      pill(px, y5, 60, pg[1], s.page == i)
      if H.mouse.pressed and not H.busy() and H.hit_rect(px, y5 - 1, 60, 15) then s.page = i; H.mouse.pressed = false end
    end

    local gx, gw = x0 + W - 8 - 72, 72
    pill(gx, y5, gw, "Re-pluck", d.guard_post ~= nil)
    if H.mouse.pressed and not H.busy() and H.hit_rect(gx, y5 - 1, gw, 15) then
      H.mouse.pressed = false
      r.Undo_BeginBlock2(0)
      local on = d.guard_post ~= nil
      if on then M.guard_remove(track, d) else M.guard_add(track, d) end
      r.Undo_EndBlock2(0, "Tobo FX Rack: MODO BASS 2 re-pluck " .. (on and "off" or "on"), -1)
    end
    local ky = y5 + 17.5
    local cw = 43
    local kx = x0 + 8
    local n = 0
    for _, k in ipairs(PAGES[s.page][2]) do
      local nm, lo, hi = k[1], k[3] or 0, k[4] or 10
      local v = V[nm]
      local cx, cy = kx + cw / 2, ky + 21
      H.text(cx, fit(k[2]:upper(), cw - 2), 3, type(v) == "number" and H.INK or H.PALE, cy - 19, "c")
      if type(v) == "number" then
        local dr = s.drag
        if dr and dr.nm == nm then v = dr.v end
        if not dr and H.mouse.pressed and not H.busy() and H.hit_rect(cx - 13, cy - 13, 26, 26) then
          H.mouse.pressed = false
          point(track, d)
          s.drag = { nm = nm, v0 = v, v = v, y0 = H.mouse.y, lo = lo, hi = hi, t = 0, label = k[2] }
        end
        H.knob(cx, cy, math.max(0, math.min(1, (v - lo) / (hi - lo))), H.WHITE, nil, nil, 7)
        H.text(cx, knob_fmt(k, v), 3, H.INK, cy + 15, "c")
      else
        H.knob(cx, cy, 0, H.WHITE, nil, nil, 7)
        H.text(cx, "-", 3, H.PALE, cy + 15, "c")
      end
      kx = kx + cw; n = n + 1
    end


    local dr = s.drag
    if dr then

      local nv = dr.v0 + (dr.y0 - H.mouse.y) / (H.u(100) / 100) / 150 * (dr.hi - dr.lo)
      nv = math.max(dr.lo, math.min(dr.hi, nv))
      dr.v = nv
      local now = r.time_precise()
      if not H.mouse.down then
        s.drag = nil
        commit(track, d, { [dr.nm] = nv }, dr.label)
      elseif now - dr.t >= 0.1 and nv ~= dr.sent and not playing(track, d) then
        dr.t, dr.sent = now, nv
        M.write(track, d, { [dr.nm] = nv })
        guard_arm(track, d)
      end
    end
    d.modo, d.modo_knobs = P, n
  end

  local WET = {}
  function M.knob_names(track, d)
    local np = r.TrackFX_GetNumParams(track, d.fx)
    if WET[np] == nil then
      WET[np] = false
      for p = np - 1, math.max(0, np - 8), -1 do
        local _, pn = r.TrackFX_GetParamName(track, d.fx, p, "")
        if pn == "Wet" then WET[np] = p end
      end
    end
    return WET[np] and { [WET[np]] = "Wet" } or {}
  end
  return M
end
