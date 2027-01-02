-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)




























local r = reaper
return function(H0, S)
  local M = {}








  local WK = 1





  local FL = { seen = {} }
  M.FL = FL
  if FXRACK_TEST then FXRACK_TEST.FL = FL end
  function FL.WS(y)
    local g = H0.M + 22 + 27
    return (WK == 1 or y <= g) and y or g + (y - g) * WK
  end
  function FL.WF(y)
    local m = FL.map
    if not m or y < FL.top then return y end
    local best, bd = 0, 1e9
    for _, c in ipairs(m) do
      local d = y < c[1] and c[1] - y or y > c[2] and y - c[2] or 0
      if d < bd then best, bd = c[3], d end
    end
    return y + best
  end
  function FL.WQ(y) return FL.WF(FL.WS(y)) end
  local function WY(y)
    if FL.it then FL.raw[#FL.raw + 1] = FL.WS(y) end
    return FL.WF(FL.WS(y))
  end
  function FL.note(x0, x1, y0, y1, k) if FL.it then FL.it[#FL.it + 1] = { x0, x1, y0, y1, k } end end
  function FL.pin(x0, x1, y0, y1) FL.note(x0, x1, y0, y1, "p") end
  function M.block(x0, x1, y0, y1) FL.note(x0, x1, FL.WS(y0), FL.WS(y1), "d") end
  local function WR(y, h, x, w)
    if h > 14 then
      if x then FL.note(x, x + w, FL.WS(y), FL.WS(y + h), "b") end
      local a = FL.WQ(y); return a, FL.WQ(y + h) - a
    end
    if x then FL.note(x, x + w, FL.WS(y + h / 2) - h / 2, FL.WS(y + h / 2) + h / 2, "b") end
    return FL.WQ(y + h / 2) - h / 2, h
  end


  local function WI(y0, y1, f)
    local y = FL.WS(y0) + (FL.WS(y1) - FL.WS(y0)) * f
    local g = H0.M + 22 + 27
    return (WK == 1 or y <= g) and y or g + (y - g) / WK
  end


  local KD, KDC = false, 0xa9b6c2

  local function pale(c)
    local function mx(sh) return math.floor(((c >> sh) & 255) * 0.3 + 255 * 0.7 + 0.5) << sh end
    return mx(16) | mx(8) | mx(0)
  end
  local H = setmetatable({}, { __index = H0, __newindex = H0 })
  rawset(H, "text", function(x, s_, f, c, cy, al)
    if FL.it and s_ ~= "" then
      local w = H0.measure(s_, f) / (H0.u(1000) / 1000)
      local a = al == "c" and x - w / 2 or al == "C" and x - w / 2 or al == "r" and x - w or x
      FL.note(a, a + w, FL.WS(cy) - 4, FL.WS(cy) + 4, "t")
    end
    return H0.text(x, s_, f, c, FL.WQ(cy), al)
  end)
  rawset(H, "big_text", function(x, s_, f, c, cy, ...) FL.note(x - 20, x + 20, FL.WS(cy) - 9, FL.WS(cy) + 9, "d"); return H0.big_text(x, s_, f, c, FL.WQ(cy), ...) end)


  rawset(H, "box", function(x, y, w, h, fill, edge)
    local a, b = WR(y, h, x, w)
    if KD then return H0.box(x, a, w, b, fill and pale(fill), KDC) end
    return H0.box(x, a, w, b, fill, edge)
  end)
  rawset(H, "label_box", function(x, y, w, h, s_, f, c)
    local a, b = WR(y, h)
    return H0.label_box(x, a, w, b, s_, f, KD and KDC or c)
  end)
  rawset(H, "hit_rect", function(x, y, w, h) local a, b = WR(y, h); return H0.hit_rect(x, a, w, b) end)
  rawset(H, "cell", function(x, y, w, h, ...) M.loose_end(); local a, b = WR(y, h); FL.note(x, x + w, FL.WS(y), FL.WS(y + h), "b"); return H0.cell(x, a, w, b, ...) end)
  M.KINDS = { { "TDR Infrasonic", "is", 412, false }, { "SSL Native Drumstrip", "ds", 706, false },
    { "Gateway", "gw", 358, false }, { "SSL Native Vocalstrip 2", "vs", 830, true },
    { "MixWave Benson Germanium Boost", "mwb", 390, false }, { "MixWave Benson Germanium Fuzz", "mwf", 390, false },
    { "MixWave 1981 DRV", "mwd", 390, false }, { "Serum 2", "sr", 780, false },
    { "Lindell 80 Channel", "l8", 838, false }, { "bx_console Focusrite SC", "fsc", 880, false },
    { "RX 11 De-click", "dc", 192, false }, { "EchoBoy", "eb", 414, false },
    { "Lindell PEX-500", "pex", 374, false }, { "Lindell 7X-500", "x7", 374, false },
    { "bx_console SSL 4000 G", "g4", 776, false }, { "SSL LMC+", "lmc", 492, false },
    { "chipcrusher", "cc", 820, false }, { "UADx 1176", "u76", 384, false },
    { "RX 11 De-ess", "des", 250, false }, { "RX 11 Spectral De-noise", "sdn", 388, false },
    { "Acoustic Feedback", "afb", 176, false }, { "RX 11 Voice De-noise", "vdn", 458, false },
    { "RX 11 De-plosive", "dpl", 152, false },
    { "Neutron 5 Gate", "ng5", 634, false },
    { "MixWave EHX Small Clone", "mwc", 390, false }, { "MixWave EHX Big Muff", "mwm", 430, false },
    { "ReaTune", "rtn", 250, false }, { "DynOne3", "d13", 992, false },
    { "Melodyne", "mel", 144, false }, { "RX 11 Mouth De-click", "mdc", 180, false },
    { "RX 11 Breath Control", "brc", 180, false }, { "RX 11 De-reverb", "drv", 338, false },
    { "RX 11 De-hum", "dhum", 278, false }, { "RX 11 De-clip", "dclp", 314, false },
    { "RX 11 De-crackle", "dcr", 180, false }, { "RX 11 Guitar De-noise", "gdn", 398, false },
    { "RX 11 Dialogue Isolate", "dis", 312, false },
    { "Little Radiator", "lrad", 180, false },
    { "RC-20 Retro Color", "rc20", 388, false },
    { "Ghz Lossy", "lossy", 484, false },
    { "NF Obliterate", "nfo", 1190, false },
    { "Disperser", "disp", 346, false },
    { "Ghz Loudness", "gld", 482, false }, { "Ghz Good Dither", "gdt", 240, false },
    { "Triple Fader", "tfd", 254, false }, { "Snap Heap", "shp", 546, false },
    { "XO", "xo", 792, false }, { "DS-10 Drum Shaper", "ds10", 254, false },
    { "Mic Room", "mr", 330, false }, { "Inner Pitch", "ip", 618, false },
    { "MIDI Performer", "mpf", 434, false }, { "PORTA ONE", "po", 456, false }, { "TIME-1", "t1", 610, false },
    { "Poly Splitter", "ps", 458, false }, { "Tobo Note Gate", "ng", 478, false }, { "Space Delay", "sd", 640, false },
    { "AC Trem", "act", 480, false }, { "Tape Machine", "tm", 496, false },
    { "ReaDelay", "rd", 598, false }, { "ReaSamplOmatic5000", "rs", 816, false },
    { "ReaDrum Machine", "rdm", 1025, false }, { "Graillon 3", "gr", 996, false }, { "ReaSynth", "rsy", 456, false },
    { "Triad Chorus", "tch", 386, false }, { "MIDI Arpeggiator", "arp", 608, false },
    { "Channel Mapper-Downmixer", "cmap", 338, false },

    { "NULL Half Speed", "nhs", 382, false }, { "NULL Slicer", "nsl", 514, false }, { "NULL Step FX", "nsf", 584, false },
    { "NULL Spectral Freeze", "nfz", 220, false }, { "NULL Null Test", "nnt", 340, false },
    { "NULL Test Signal", "nts", 390, false }, { "NULL Scale", "nsc", 360, false }, { "NULL Chords", "nch", 616, false },
    { "NULL Strum", "nst", 380, false }, { "NULL Humanize", "nhu", 380, false }, { "NULL Note Echo", "nne", 390, false },
    { "NULL Pitch to MIDI", "npm", 400, false },
    { "JSDrumsynth", "jds", 720, false }, { "Btw Curve", "btc", 520, false },
    { "Btw Pitch_12 Modulator", "bp12", 310, false }, { "Btw Toggle Select 4 Modulator", "bts", 280, false },
    { "MI7Dynameter", "dym", 648, false }, { "MIDI CC Compressor", "ccc", 374, false },
    { "MIDI Keytracked Velocity", "ktv", 516, false }, { "MIDI Keytracked CC", "ktc", 692, false },
    { "Tobo Dynameter", "tdy", 854, false } }

  function M.kind(name)
    for _, k in ipairs(M.KINDS) do





      if k[2] == "gw" or k[2] == "sr" or k[2] == "eb" or k[2] == "xo" or k[2] == "arp" then if name == k[1] then return k[2] end


      elseif k[2] == "tm" then
        if name:find("^Tape Machine %d") or name:find("^TR5 Tape Machine %d") then return k[2] end

      elseif k[2] == "disp" then if name:gsub("^%w+: ", "") == k[1] then return "disp" end
      elseif name:find(k[1], 1, true) then return k[2] end
    end
  end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end

  function M.refuse(d)
    return d.st == "arp" and (d.full or ""):find("Tukan", 1, true) ~= nil
  end
  function M.scope(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[4] end end end

  function M.an_kind(name) return name:find("TDR Infrasonic", 1, true) ~= nil or name:find("SSL Native Vocalstrip 2", 1, true) ~= nil end



  local PP = {}
  local function params(track, d)
    local key = d.st .. ":" .. tostring(d.name) .. ":" .. r.TrackFX_GetNumParams(track, d.fx)
    if PP[key] then return PP[key] end
    local t = {}
    for p = 0, r.TrackFX_GetNumParams(track, d.fx) - 1 do
      local _, pn = r.TrackFX_GetParamName(track, d.fx, p, "")
      if not t[pn] then t[pn] = p end
    end
    PP[key] = t
    return t
  end
  local function shown(track, d, p) return p and select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")) or "" end
  local function gv(track, d, p) return p and r.TrackFX_GetParamNormalized(track, d.fx, p) or 0 end


  M.SHORT = { THRESHOLD = "THRESH", REDUCTION = "REDUCE", SMOOTHING = "SMOOTH", SATURATION = "SATUR.", HARMONICS = "HARMON.", ["VEL SPREAD"] = "SPREAD",
    VARIATION = "VARY", DIFFUSION = "DIFFUSE", REFERENCE = "REF", SENSITIVITY = "SENS", TRANSPOSE = "TRANSP." }
  local function knob(track, d, p, label, cx, cy, kr, face, unit, warp)
    if not p then return end
    local ink = KD and KDC or H.INK
    FL.note(cx - 20, cx + 20, FL.WS(cy) - (kr > 8 and 24.7 or 21) - math.max(0, kr - 11), FL.WS(cy) + (kr > 8 and 22 or 18.6) + math.max(0, kr - 11), "k")
    cy = FL.WQ(cy)
    local H = H0

    local cap = label:upper()

    if M.room and M.SHORT[cap] and H.measure(cap, 3) > H.u(M.room) then cap = M.SHORT[cap] end
    H.text(cx, cap, 3, M.pale_name and M.pale_name[label] and KDC or ink, cy - (kr > 8 and 22 or 19) - (kr > 12 and (kr - 11) or 0), "c")
    local v = H.knob_control(track, { fx = d.fx, name = d.name }, { p = p, name = label, warp = warp }, cx, cy)

    local fc = face or H.WHITE
    if KD and fc ~= H.WHITE then
      fc = pale(fc)
    end
    H.knob(cx, cy, v, fc, nil, nil, kr, KD and KDC or nil)
    local sv = shown(track, d, p)

    if type(unit) == "function" then sv = unit(sv, v)
    elseif unit and sv:match("^[-%d%.]+$") then sv = sv .. unit end
    H.text(cx, sv, 3, ink, cy + (kr > 8 and 18.5 or 15) + (kr > 12 and (kr - 11) or 0), "c")
  end



  local function chev(x, cy, dir)
    local u, ox, oy = H.u, H.ox(), H.oy()
    local X, Y, w2, h2 = ox + u(x), oy + u(FL.WQ(cy)), u(1.25), u(2.5)
    H.curve(H.dl(), { X - dir * w2, Y - h2, X + dir * w2, Y, X - dir * w2, Y + h2 }, H.col(KD and 0xd2dae2 or 0x6a7a8a), H.LNp())
  end
  local function chevs(bx, by, bw) chev(bx + 5, by + 6, -1); chev(bx + bw - 5, by + 6, 1) end









  local LATE = {}
  function H.late_click(track, d, p, v, what)
    H.set(track, d.fx, p, v); H.mouse.pressed = false
    LATE[#LATE + 1] = { t = r.time_precise() + 0.15, name = "Tobo FX Rack: " .. d.name .. " " .. what }
  end
  function H.late_flush()
    local now = r.time_precise()
    for i = #LATE, 1, -1 do
      if now >= LATE[i].t then r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, LATE[i].name, 2); table.remove(LATE, i) end
    end
  end

  local function toggle(track, d, p, x, y, w, l_on, l_off, what)
    if not p then return end
    local on = gv(track, d, p) > 0.5
    H.box(x, y, w, 12, on and H.ONC or H.WHITE)
    H.label_box(x, y, w, 12, on and l_on or (l_off or l_on), 3, H.INK)
    if d.late_undo and H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then
      H.late_click(track, d, p, on and 0 or 1, what .. (on and " off" or " on"))
    end
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then
      r.Undo_BeginBlock2(0); H.set(track, d.fx, p, on and 0 or 1)
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what .. (on and " off" or " on"), -1); H.mouse.pressed = false
    end
  end










  local ISR, ISB = 0xd8566e, 0x8fb8e0
  local NK = { { 0, 1.485 }, { 25, 2.405 }, { 50, 4.174 }, { 75, 8.198 }, { 100, 14.883 } }
  local function n_of(s)
    for i = 1, #NK - 1 do
      local a, b = NK[i], NK[i + 1]
      if s <= b[1] then local t = (s - a[1]) / (b[1] - a[1]); return 2 ^ (math.log(a[2], 2) + t * (math.log(b[2], 2) - math.log(a[2], 2))) end
    end
    return NK[#NK][2]
  end
  function M.is_db(f, fc, slope, lpf)
    local x = lpf and (f / fc) or (fc / f)
    local db = -10 * math.log(1 + x ^ n_of(slope), 10)
    if slope >= 99.9 then db = math.max(db, -47) end
    return db
  end



  local function red_of(f, fc)
    local x = math.max(0, math.min(1, (math.log(f / fc, 2) + 0.6) / 1.2))
    return 1 - x * x * (3 - 2 * x)
  end
  local function mixc(a, b, t)
    local o = 0
    for _, sh in ipairs({ 16, 8, 0 }) do
      local p, q = (a >> sh) & 255, (b >> sh) & 255
      o = o | (math.floor(p + (q - p) * t + 0.5) << sh)
    end
    return o
  end
  local IS = {}


  local LS_FILE = "tobo_rack_lowspec.jsfx"
  local function is_ls(track, fx)
    if not fx then return false end
    local ok, id = FXRACK_ident(track, fx)
    return ok and id:lower():match("tobo_rack_lowspec%.jsfx$") ~= nil
  end
  local function ls_pair(track, d)
    if is_ls(track, d.an_pre) and is_ls(track, d.an_post) then
      local id = math.floor((r.TrackFX_GetParam(track, d.an_post, 0)) + 0.5)
      if id >= 1 then return 30000000 + id * 1000 end
    end
  end
  local function ls_toggle(track, d)
    if not (d.an_pre or d.an_post) and not FXRACK_alone(track, d) then return end
    r.Undo_BeginBlock2(0)
    if is_ls(track, d.an_pre) and is_ls(track, d.an_post) then
      r.TrackFX_Delete(track, d.an_post); r.TrackFX_Delete(track, d.an_pre)
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " analyzer off", -1)
      return
    end
    if not H.install(LS_FILE) then r.Undo_EndBlock2(0, "Tobo FX Rack: analyzer (not installed)", -1); return end
    local used = {}
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      for f = 0, r.TrackFX_GetCount(tr) - 1 do if is_ls(tr, f) then used[math.floor((r.TrackFX_GetParam(tr, f, 0)) + 0.5)] = true end end
    end
    local id = 1
    while used[id] and id < 512 do id = id + 1 end
    local name = "JS:fx_rack_dock/" .. LS_FILE
    local a = r.TrackFX_AddByName(track, name, false, -1000 - d.fx)
    local b = r.TrackFX_AddByName(track, name, false, -1000 - (d.fx + 2))
    for _, f in ipairs({ a, b }) do
      if f >= 0 then r.TrackFX_SetParam(track, f, 0, id); r.TrackFX_SetParam(track, f, 1, f == a and 0 or 1); r.TrackFX_Show(track, f, 2) end
    end
    r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " analyzer on", -1)
  end
  M.ls_toggle = ls_toggle
  local function draw_is(track, d, x0)
    local P = params(track, d)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local gy = H.M + 22
    local x = x0 + 8
    local gx, GW, GH = x, 236, 126
    H.cell(gx, gy, GW, GH)

    local L, R, T, B = ox + u(gx + 22) + 1, ox + u(gx + GW - 6), oy + u(WY(gy + 18)), oy + u(WY(gy + GH - 14))
    local function X_of(f) return L + (R - L) * math.log(f / 2) / math.log(125) end
    local function Y_of(db) return T + (B - T) * (-db / 100) end
    r.ImGui_DrawList_AddRectFilled(dl, L, T, R, B, col(H.WHITE), 0)
    H.cell(x0 + 250, gy, 154, 126)
    local Zs = u(10000) / 10000
    for _, db in ipairs({ 0, -20, -40, -60, -80, -100 }) do
      local Y = math.floor(Y_of(db)) + 0.5
      r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(db == 0 and 0xc8d2dc or 0xe6ecf1), 1)
      H0.text(gx + 19, tostring(db), 3, 0x8a9bab, (Y - oy) / Zs, "r")
    end
    for _, t in ipairs({ { 5, "5" }, { 10, "10" }, { 20, "20" }, { 50, "50" }, { 100, "100" }, { 200, "200" } }) do
      local X = math.floor(X_of(t[1])) + 0.5
      r.ImGui_DrawList_AddLine(dl, X, T, X, B, col(0xe6ecf1), 1)
      H.text((X - ox) / Zs, t[2], 3, 0x8a9bab, gy + GH - 7, "c")
    end
    local fp, sp, lp = P["Frequency"], P["Slope"], P["LPF Mode"]
    local fc = 5 * 20 ^ gv(track, d, fp)
    local slope = gv(track, d, sp) * 100
    local lpf = gv(track, d, lp) > 0.5
    local st = IS[d.guid] or {}
    IS[d.guid] = st


    local base = ls_pair(track, d)
    if base then
      local hz = r.gmem_read(base + 800)
      if hz > 0 then
        st.sp = st.sp or { {}, {} }
        r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
        for role = 0, 1 do
          local sp_ = st.sp[role + 1]
          local n = math.floor(R) - math.floor(L)


          local pw = st.pw or {}; st.pw = pw
          for k = 0, 255 do pw[k] = 10 ^ (r.gmem_read(base + role * 400 + k) / 10) end
          for i = 0, n do
            local f = 2 * 125 ^ (i / n)
            local k = f / hz
            local ka, kb = f * 2 ^ (-1 / 24) / hz, f * 2 ^ (1 / 24) / hz
            local p
            if kb - ka < 1 then
              local k0 = math.max(0, math.min(254, math.floor(k)))
              local t = math.max(0, math.min(1, k - k0))
              p = pw[k0] * (1 - t) + pw[k0 + 1] * t
            else


              p = 0
              for kk = math.max(0, math.floor(ka)), math.min(255, math.ceil(kb)) do
                local w = math.min(kk + 0.5, kb) - math.max(kk - 0.5, ka)
                if w > 0 then p = p + pw[kk] * w end
              end
            end
            local db = math.max(-100, math.min(0, 10 * math.log(p + 1e-20, 10)))
            sp_[i] = sp_[i] and sp_[i] + (db - sp_[i]) * 0.35 or db
            local X = math.floor(L) + i
            local Y = math.floor(Y_of(sp_[i]))
            local c
            if role == 0 then c = (col(mixc(0x9aa9b8, ISR, red_of(f, fc))) & 0xffffff00) | 0x28
            else

              local tr = red_of(f, fc)
              c = (col(mixc(0x9aa9b8, ISR, tr)) & 0xffffff00) | math.floor(0x60 + 0x10 * tr + 0.5)
            end
            r.ImGui_DrawList_AddRectFilled(dl, X, Y, X + 1, B, c)
          end
        end
        r.ImGui_DrawList_PopClipRect(dl)
      end
    end

    local on = base ~= nil
    H.box(gx + 24, gy + 4, 46, 11, on and H.ONC or H.WHITE)
    H.label_box(gx + 24, gy + 4, 46, 11, "Analyzer", 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(gx + 24, gy + 4, 46, 11) then ls_toggle(track, d); H.mouse.pressed = false end

    r.ImGui_DrawList_PushClipRect(dl, L, T - 2, R, B, true)
    local prev, pdb
    for X = math.floor(L), math.floor(R), 2 do
      local f = 2 * 125 ^ ((X - L) / (R - L))
      local db = M.is_db(f, fc, slope, lpf)
      local Y = Y_of(math.max(-100, db))
      if prev then
        local t = red_of(2 * 125 ^ ((X - 1 - L) / (R - L)), fc)
        r.ImGui_DrawList_AddLine(dl, X - 2, prev, X, Y, col(mixc(ISB, ISR, t)), 2 * H.LNp())
      end
      prev, pdb = Y, db
    end
    r.ImGui_DrawList_PopClipRect(dl)

    local Xc, Yc = X_of(fc), Y_of(M.is_db(fc, fc, slope, lpf))
    r.ImGui_DrawList_AddCircleFilled(dl, Xc, Yc, u(3.5), col(ISR), 0)
    if fp and H.mouse.pressed and not H.busy() and H.hit_rect(gx, gy, GW, GH) then
      st.drag = { x = H.mouse.x, v = gv(track, d, fp) }; H.mouse.pressed = false
    end
    if st.drag then
      if H.mouse.down then

        local dxp = (H.mouse.x - st.drag.x)
        local f0 = 5 * 20 ^ st.drag.v
        local f1 = f0 * 125 ^ (dxp / (R - L))
        H.set(track, d.fx, fp, math.max(0, math.min(1, math.log(f1 / 5) / math.log(20))))
      else
        r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name, 2); st.drag = nil
      end
    end

    local rx = x0 + 256
    local KY = gy + 35
    knob(track, d, fp, "Freq", rx + 17.75, KY, 8, nil, " Hz")
    knob(track, d, sp, "Slope", rx + 53.25, KY, 8, nil, " %")
    knob(track, d, P["Mix"], "Mix", rx + 88.75, KY, 8, nil, " %")
    knob(track, d, P["Output Gain"], "Out", rx + 124.25, KY, 8, nil, " dB")


    local BW = (142 - 6) / 3
    local W2 = (3 * BW + 6 - 3) / 2
    local function bx(c) return rx + c * (BW + 3) end
    local function bx2(c) return rx + c * (W2 + 3) end
    local ph = P["Phase"]
    if ph then
      local mx = gv(track, d, ph) > 0.5
      H.box(bx2(0), gy + 71, W2, 12, H.WHITE); H.label_box(bx2(0), gy + 71, W2, 12, mx and "Mxd" or "Min", 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx2(0), gy + 71, W2, 12) then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, ph, mx and 0 or 1)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " phase " .. (mx and "min" or "mixed"), -1); H.mouse.pressed = false
      end
    end
    toggle(track, d, lp, bx2(1), gy + 71, W2, "Inv", nil, "LPF mode")
    toggle(track, d, P["Even"], bx2(0), gy + 86, W2, "x2", nil, "x2")
    toggle(track, d, P["Odd"], bx2(1), gy + 86, W2, "x3", nil, "x3")
    toggle(track, d, P["Sub"], bx(0), gy + 101, BW, "Sub Harm.", nil, "sub harmonics")
    toggle(track, d, P["Dynamic"], bx(1), gy + 101, BW, "Dyn Bump", nil, "dynamic bump")
    toggle(track, d, P["LF Limiter"], bx(2), gy + 101, BW, "Low Clamp", nil, "low clamp")
    d.st_view = { gy = gy, is_fc = fc, is_slope = slope, is_lpf = lpf, is_an = base }
  end








  local DSG, DSR, DSB = 0x1f8a5a, 0xc03a30, 0x2f5fc0
  local DSO = {}


  local function small_power(x0, y0, c, dxp)
    local u, ox, oy, dl, col, LNp = H.u, H.ox(), H.oy(), H.dl(), H.col, H.LNp()
    local Z = u(10000) / 10000
    local sx = u(x0) - LNp // 2 + (dxp or 0)
    local rcx, rcy = sx + LNp / 2, u(FL.WQ(y0)) + 0.5
    r.ImGui_DrawList_PathArcTo(dl, ox + rcx, oy + rcy, 2.6 * Z, math.rad(35 - 90), math.rad(325 - 90), 0)
    r.ImGui_DrawList_PathStroke(dl, col(c), 0, LNp)
    r.ImGui_DrawList_AddRectFilled(dl, ox + sx, oy + math.floor(rcy - 3.9 * Z + 0.5), ox + sx + LNp, oy + math.floor(rcy - 1.3 * Z + 0.5), col(c))
  end




  local function pbox(x, y, on)

    local kd = KD
    KD = false
    local Zb = H.u(10000) / 10000
    local inner = H.u(x + 12) - H.u(x) - 2 * H.LNp()
    local bw = 12 + ((inner % 2 == 0) and 1 / Zb or 0)
    H.box(x, y, bw, 12, on and H.ONC or H.WHITE)

    small_power(x + 6, y + 5.9, on and H.INK or 0x8a9bab, (inner % 2 == 0) and 0 or -1)
    KD = kd
  end
  H.pbox = pbox
  local function power_box(track, d, P, onp, gx, gy, title)
    local on = gv(track, d, P[onp]) > 0.5
    pbox(gx + 4, gy + 4, on)
    if d.late_undo and H.mouse.pressed and not H.busy() and H.hit_rect(gx + 4, gy + 4, 12, 12) then
      H.late_click(track, d, P[onp], on and 0 or 1, title:lower() .. (on and " off" or " on"))
    end
    if H.mouse.pressed and not H.busy() and H.hit_rect(gx + 4, gy + 4, 12, 12) then
      r.Undo_BeginBlock2(0); H.set(track, d.fx, P[onp], on and 0 or 1)
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. title:lower() .. (on and " off" or " on"), -1); H.mouse.pressed = false
    end
    return on
  end


  function FL.flow_map(s)
    local t = {}
    for _, e in ipairs(s.it) do
      if e[5] == "p" then return nil, "pinned" end
      if (e[3] + e[4]) / 2 >= s.top then t[#t + 1] = { e[3], e[4], e[5] } end
    end
    if #t == 0 then return end
    table.sort(t, function(a, b) return a[1] < b[1] end)
    local c = {}
    for _, e in ipairs(t) do
      local l = c[#c]

      if l and (e[1] < l[2] - 0.2 or ((e[3] == "d" or l[3] == "d") and e[1] - l[2] < 2) or (l[3] == "t" and e[3] == "b" and e[1] - l[2] < 8.5)) then
        if e[3] ~= l[3] then l[3] = e[3] == "t" and l[3] or e[3] end
        l[2] = math.max(l[2], e[2])
      else c[#c + 1] = { e[1], e[2], e[3] } end
    end
    for _, y in ipairs(s.raw) do
      local inside = y < s.top
      for _, e in ipairs(c) do if y >= e[1] - 2 and y <= e[2] + 2 then inside = true end end
      if not inside then return nil, "raw" end
    end
    local h = 0
    for _, e in ipairs(c) do h = h + e[2] - e[1] end
    local gap = (s.bot - s.top - h) / (#c + 1)
    if gap < 1 then return nil, "full" end
    local y, most = s.top + gap, 0
    for _, e in ipairs(c) do e[3] = y - e[1]; most = math.max(most, math.abs(e[3])); y = y + e[2] - e[1] + gap end
    if most < 1 then return end
    return c
  end

  function FL.flow_rows(s, gx, w, knobs, P, kx)
    local rows, out = {}, {}
    s.old = {}
    for i, k in ipairs(knobs) do if P[k[3]] then
      local o = rows[k[2]] or {}; rows[k[2]] = o; o[#o + 1] = i
    end end
    for v, o in pairs(rows) do
      local yc = FL.WS(s.gy + 40 + v * 44)
      local L, R = 0, w
      local mid = 0
      local old = {}
      for j, i in ipairs(o) do local k = knobs[i][1]; old[j] = kx and kx + k * 42 or (w > 100 and 22 + k * 42 or 24 + k * 40); mid = mid + old[j] / #o end
      for q = s.nk + 1, #s.it do
        local e = s.it[q]
        if e[3] < yc + 17 and e[4] > yc - 21 then
          if (e[1] + e[2]) / 2 - s.gx > mid then R = math.min(R, e[1] - s.gx) else L = math.max(L, e[2] - s.gx) end
        end
      end
      table.sort(old)
      table.sort(o, function(a, b) return knobs[a][1] < knobs[b][1] end)
      local p, most = (R - L) / #o, 0
      for j = 1, #o do most = math.max(most, math.abs(L + p * (j - 0.5) - old[j])) end
      if p >= 38 and most >= 4 then for j, i in ipairs(o) do out[i] = L + p * (j - 0.5); s.old[#s.old + 1] = { old[j], yc, out[i] } end end
    end
    return out
  end
  function M.flow_begin(key, gx, gy, w, knobs, P, kx)
    local s = FL.seen[key]
    local t0 = FXRACK_TEST and r.time_precise()
    FL.gx, FL.gy, FL.w = gx, gy, w
    FL.top, FL.bot = gy + 13.3, FL.WS(gy + 107)
    local kxs
    FL.map = nil
    if s and not (FXRACK_TEST and FXRACK_TEST.no_flow) then
      local why
      FL.map, why = FL.flow_map(s)
      s.why = why

      local known = true
      for _, y in ipairs(s.raw) do if y >= s.top then known = false end end
      for _, e in ipairs(s.it) do if e[5] == "d" then known = true end end
      if why ~= "raw" and known then kxs = FL.flow_rows(s, gx, w, knobs, P, kx) end
      s.map, s.kxs = FL.map, kxs
      if FXRACK_TEST and FXRACK_TEST.texts and FXRACK_TEST.texts.on then local t = FXRACK_TEST.texts; t.why = t.why or {}; if why then t.why[key:match("}(.*)") or key] = why end end
    end
    FL.it, FL.raw = {}, {}
    if t0 then FL.cost, FL.calls = (FL.cost or 0) + r.time_precise() - t0, (FL.calls or 0) + 1 end
    return kxs
  end
  function M.flow_end(key)
    local o = FL.seen[key] or {}
    FL.seen[key] = { it = FL.it, raw = FL.raw, nk = FL.nk, gx = FL.gx, gy = FL.gy, w = FL.w, top = FL.top, bot = FL.bot, map = o.map, old = o.old, kxs = o.kxs, why = o.why, t = r.time_precise() }
    FL.it, FL.raw, FL.map = nil, nil, nil
  end

  function M.loose(d, gx, gy, w)
    FL.loose = tostring(d.guid or d.fx) .. d.st .. "loose" .. gx - (d.x or 0)
    M.flow_begin(FL.loose, gx, gy, w, {}, {})
  end
  function M.loose_end()
    if not FL.loose then return end
    local k, it, gx, w = FL.loose, {}, FL.gx, FL.w
    FL.loose = nil
    for _, e in ipairs(FL.it) do local m = (e[1] + e[2]) / 2; if m > gx and m < gx + w then it[#it + 1] = e end end
    FL.it, FL.nk = it, 0
    M.flow_end(k)
  end
  local function ds_group(track, d, P, gx, gy, w, title, onp, knobs, extra, kx)
    H.cell(gx, gy, w, 107)
    local tx = gx + 9
    local tcol = 0x3a4a5a
    if onp and P[onp] then

      local on = power_box(track, d, P, onp, gx, gy, title)
      if not on then tcol = 0xa9b6c2 end
      tx = gx + 20
    end
    if KD then tcol = 0xa9b6c2 end
    H.text(tx, title, 3, tcol, gy + 9)
    local kd0 = KD
    if tcol ~= 0x3a4a5a then KD = true end
    local fk = tostring(d.guid or d.fx) .. d.st .. title .. gx - (d.x or 0)
    local kxs = M.flow_begin(fk, gx, gy, w, knobs, P, kx)
    for i, k in ipairs(knobs) do




      local cx = kxs and kxs[i] and gx + kxs[i] or kx and gx + kx + k[1] * 42 or (w > 100 and gx + 22 + k[1] * 42 or gx + 24 + k[1] * 40)
      local cy = gy + 40 + k[2] * 44
      M.room = 2 * (math.min(cx - gx, gx + w - cx) - 3)
      knob(track, d, P[k[3]], k[4], cx, cy, 7.5, k[6], k[5], k[7])
    end
    M.room = nil
    KD = kd0
    FL.nk = #FL.it
    if extra then extra(gx, gy) end
    M.flow_end(fk)
  end



  local DSM = {}
  local function fall(key, v)
    local now = r.time_precise()
    local o = DSM[key]
    if not o or v >= o.v - 20 * (now - o.t) then DSM[key] = { v = v, t = now }; return v end
    return o.v - 20 * (now - o.t)
  end
  local function bar(x, y0, y1, frac, c)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    r.ImGui_DrawList_AddRectFilled(dl, ox + u(x), oy + u(WY(y0)), ox + u(x + 4), oy + u(WY(y1)), col(0x2b3440), u(1))
    frac = math.max(0, math.min(1, frac))
    if frac > 0 then r.ImGui_DrawList_AddRectFilled(dl, ox + u(x), oy + u(WY(WI(y1, y0, frac))), ox + u(x + 4), oy + u(WY(y1)), col(c), u(1)) end
  end
  local function dsmeter(x, y0, y1, l, rr, label, key, lx)
    local fl, fr = fall(key .. "l", l), fall(key .. "r", rr)
    bar(x + 3, y0, y1, (fl + 30) / 30, 0x3fb36a); bar(x + 9, y0, y1, (fr + 30) / 30, 0x3fb36a)
    for _, t in ipairs({ 0, 6, 12, 18, 24, 30 }) do H.text(x + 15, tostring(t), 3, 0x8a9bab, WI(y0, y1, t / 30)) end
    H.text(lx or x + 8, label, 3, 0x6a7a8a, y1 + 8, "c")
  end



  local SF, sf_t, sf_p = {}, -1, nil
  local function sf_load()
    local pr, now = r.EnumProjects(-1), r.time_precise()
    if pr == sf_p and now - sf_t < 0.5 then return end
    sf_p, sf_t, SF = pr, now, {}
    local i = 0
    while true do
      local ok, k, v = r.EnumProjExtState(0, "tobo_fx_rack_sect", i)
      if not ok then break end
      if v == "1" then SF[k:upper()] = true end
      i = i + 1
    end
  end
  local function sf_is(d, key) sf_load(); return SF[(tostring(d.guid) .. ":" .. key):upper()] or false end
  local function sf_set(d, key, on)
    sf_load()
    local k = (tostring(d.guid) .. ":" .. key):upper()
    SF[k] = on or nil
    r.SetProjExtState(0, "tobo_fx_rack_sect", k, on and "1" or "")
    r.MarkProjectDirty(0)
  end
  M.sf_set = sf_set


  local KG = {
    ds = { { "gate", 168 }, { "ts", 88 }, { "lf", 88 }, { "hf", 88 }, { "lmc", 88 }, { "io", 88 } },
    vs = { { "comp", 262 }, { "dess", 98 }, { "dplo", 98 }, { "eq", 236 }, { "io", 88 } },
    nfo = { { "obl", 170 }, { "curve", 100 }, { "f1", 100 }, { "f2", 100 }, { "div", 100 }, { "morph", 116 }, { "lfo", 150 },
      { "env", 190 }, { "io", 100 } },
  }
  local function ds_groups_w(d)
    local w = 0
    for i, g in ipairs(KG[d.st] or {}) do w = w + (sf_is(d, g[1]) and 20 or g[2]) + (i > 1 and 6 or 0) end
    return w
  end
  local function kg_w(d, key) for _, g in ipairs(KG[d.st] or {}) do if g[1] == key then return g[2] end end end
  function M.dev_width(d)
    if KG[d.st] then return ds_groups_w(d) + (d.st == "nfo" and 16 or d.st == "ds" and 84 or 68) end

    if d.st == "tdy" and sf_is(d, "tdywide") then return M.width(d.st) + 300 end
    return M.width(d.st)
  end


  local function ds_strip(track, d, P, gx, gy, title, onp, key)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    H.cell(gx, gy, 20, 107)
    local on = true
    if onp and P[onp] then on = gv(track, d, P[onp]) > 0.5 end





    if onp and P[onp] then




      power_box(track, d, P, onp, gx, gy, title)
    end
    local yy = gy + 25
    for ch in title:gsub(" / ", "/"):gmatch(".") do
      if ch ~= " " then H.text(gx + 10, ch, 3, on and 0x3a4a5a or 0xa9b6c2, yy, "C") end
      yy = yy + 8
    end

    local ax, ay = ox + u(gx + 10), oy + u(WY(gy + 98))
    r.ImGui_DrawList_AddTriangleFilled(dl, ax - u(2), ay - u(3), ax - u(2), ay + u(3), ax + u(2.5), ay, col(0x8a9bab))
    if H.mouse.pressed and not H.busy() and H.hit_rect(gx, gy, 20, 107) then sf_set(d, key, false); H.mouse.pressed = false end
  end

  local function ds_fold_mark(d, gx, gy, w, key)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local ax, ay = ox + u(gx + w - 8), oy + u(WY(gy + 9))
    r.ImGui_DrawList_AddTriangleFilled(dl, ax + u(2), ay - u(3), ax + u(2), ay + u(3), ax - u(2.5), ay, col(0x8a9bab))
    if H.mouse.pressed and not H.busy() and H.hit_rect(gx + w - 14, gy + 2, 12, 14) then sf_set(d, key, true); H.mouse.pressed = false end
  end
  local function meters_read(track, d)

    local b4 = (d.an_pre and d.an_pre == d.fx - 1) and d.fx - 2 or d.fx - 1
    local pre = (b4 >= 0 and H.is_level(track, b4)) and b4 or nil
    local post = d.lvl
    local function lv(fx, key)
      if not fx then return -150, -150 end
      return H.level_of(track, { lvl = fx, guid = d.guid .. key })
    end
    local il, ir = lv(pre, ":min")
    local ol, orr = lv(post, ":mout")
    return { il = il, ir = ir, ol = ol, orr = orr, pre = pre, post = post }
  end


  function M.meters_flip(track, d)
    local b4 = (d.an_pre and d.an_pre == d.fx - 1) and d.fx - 2 or d.fx - 1
    local pre, post = (b4 >= 0 and H.is_level(track, b4)) and b4 or nil, d.lvl
    local on, IN = pre ~= nil and post ~= nil, "Tobo Rack Meter In"
    if not on and not FXRACK_alone(track, d) then H.mouse.pressed = false; return end
    r.Undo_BeginBlock2(0)
    if on then
      local _, nm = r.TrackFX_GetNamedConfigParm(track, pre, "renamed_name")
      local other = false
      for _, e in ipairs(FXRACK.state.devs) do if e.lvl == pre then other = true end end
      r.TrackFX_Delete(track, post); if nm == IN or not other then r.TrackFX_Delete(track, pre) end
    else

      if not post then H.add_meter(track, (d.an_post or d.fx) + 1) end
      if not pre then local f = H.add_meter(track, d.an_pre or d.fx); if f >= 0 then r.TrackFX_SetNamedConfigParm(track, f, "renamed_name", IN) end end
    end
    r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " meters " .. (on and "off" or "on"), -1); H.mouse.pressed = false
  end
  local function meters_switch(track, d, mt, x, y, w)
    local on = mt.pre ~= nil and mt.post ~= nil
    H.box(x, y, w, 12, on and H.ONC or H.WHITE); H.label_box(x, y, w, 12, "Meters", 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then
      M.meters_flip(track, d)
    end
  end
  local function draw_ds(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    local x0_ = x0 + 8
    local x = x0_ + 34

    local pre = (d.fx >= 1 and H.is_level(track, d.fx - 1)) and d.fx - 1 or nil
    local post = d.lvl
    local function lv(fx, key)
      if not fx then return -150, -150 end
      return H.level_of(track, { lvl = fx, guid = d.guid .. key })
    end
    local il, ir = lv(pre, ":dsin")
    local ol, orr = lv(post, ":dsout")
    local TWg = ds_groups_w(d)
    H.cell(x0_, gy, 28, 126); H.cell(x + TWg + 6, gy, 28, 126)
    dsmeter(x0_ + 1, gy + 8, gy + 106, il, ir, "IN", d.guid .. "in", x0_ + 14)
    dsmeter(x + TWg + 7, gy + 8, gy + 106, ol, orr, "OUT", d.guid .. "out", x + TWg + 20)
    d.ds_meters = { il = il, ir = ir, ol = ol, orr = orr, pre = pre, post = post }

    local function gate_meter(gx, gy_)
      local yt, yb = gy_ + 20, gy_ + 96
      local g = fall(d.guid .. "gin", math.max(il, ir))
      bar(gx + 8, yt, yb, (g + 30) / 30, 0x3fb36a)
      local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
      local function mark(p, c)
        if not p then return end
        local db = tonumber((shown(track, d, p):match("[-%d%.]+"))) or -30
        local Y = oy + u(WY(yb - (yb - yt) * (db + 30) / 30))
        r.ImGui_DrawList_AddRectFilled(dl, ox + u(gx + 6), Y - u(0.75), ox + u(gx + 14), Y + u(0.75), col(c))
      end
      mark(P["Gate Open"], 0x2fbf6a); mark(P["Gate Close"], 0xe05a3a)
      local okg, grs = r.TrackFX_GetNamedConfigParm(track, d.fx, "GainReduction_dB")
      local gr = fall(d.guid .. "ggr", math.abs(tonumber(okg and grs) or 0))

      local function hang(xb, v, c)
        r.ImGui_DrawList_AddRectFilled(dl, ox + u(xb), oy + u(WY(yt)), ox + u(xb + 4), oy + u(WY(yb)), col(0x2b3440), u(1))
        local f = math.max(0, math.min(1, v / 80))
        if f > 0 then r.ImGui_DrawList_AddRectFilled(dl, ox + u(xb), oy + u(WY(yt)), ox + u(xb + 4), oy + u(WY(yt + (yb - yt) * f)), col(c), u(1)) end
      end
      hang(gx + 18, gr, 0xe0a030)
      hang(gx + 28, tonumber((shown(track, d, P["Gate Range"]):match("[%d%.]+"))) or 0, 0x8a9bab)
      H.text(gx + 10, "IN", 3, 0x8a9bab, gy_ + 102, "c"); H.text(gx + 25, "GR", 3, 0x8a9bab, gy_ + 102, "c")
      d.ds_gr = gr
    end
    local GS = {}
    GS[1] = { "gate", 168, "GATE", "Gate On", {
      { 0, 0, "Gate Open", "Open", " dB" }, { 1, 0, "Gate Range", "Range", " dB" }, { 2, 0, "Gate Attack", "Attack", " s", DSG },
      { 0, 1, "Gate Close", "Close", " dB" }, { 1, 1, "Gate Hold", "Hold", " ms", DSG }, { 2, 1, "Gate Release", "Release", " s", DSG } },
      gate_meter, 62 }
    GS[2] = { "ts", 88, "TRANSIENT", "Transient Shaper On", {
      { 0, 0, "Transient Shaper Speed", "Speed", nil, DSG }, { 1, 0, "Transient Shaper Gain", "Gain", " dB" },
      { 0, 1, "Transient Shaper Amount", "Amount", " %" } }, function(gx, gy_)
        local p = P["Transient Shaper Invert"]
        if p then
          local on = gv(track, d, p) > 0.5
          H.box(gx + 45, gy_ + 78, 34, 12, on and H.ONC or H.WHITE); H.label_box(gx + 45, gy_ + 78, 34, 12, "Invert", 3, H.INK)
          if H.mouse.pressed and not H.busy() and H.hit_rect(gx + 45, gy_ + 78, 34, 12) then
            r.Undo_BeginBlock2(0); H.set(track, d.fx, p, on and 0 or 1); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " invert", -1); H.mouse.pressed = false
          end
        end
      end }
    GS[3] = { "lf", 88, "LOW FREQ", "LF On", {
      { 0, 0, "LF Amount", "Amount", " %" }, { 1, 0, "LF Frequency", "Hz", " Hz", DSB }, { 0, 1, "LF Drive", "Drive" } } }
    GS[4] = { "hf", 88, "HIGH FREQ", "HF On", {
      { 0, 0, "HF Drive", "Drive" }, { 1, 0, "HF Frequency", "kHz", " Hz", DSR }, { 0, 1, "HF Amount", "Amount", " %" } } }
    GS[5] = { "lmc", 88, "LMC", "LMC On", {
      { 0, 0, "LMC Comp", "Comp", " %", DSG }, { 1, 0, "LMC Makeup Gain", "Makeup", " dB" }, { 0, 1, "LMC Dry/Wet Mix", "Mix", " %" } },
      function(gx, gy_)
        local p = P["LMC Narrow Band"]
        if p then
          local on = gv(track, d, p) > 0.5
          H.box(gx + 45, gy_ + 78, 34, 12, on and H.ONC or H.WHITE); H.label_box(gx + 45, gy_ + 78, 34, 12, "Narrow", 3, H.INK)
          if H.mouse.pressed and not H.busy() and H.hit_rect(gx + 45, gy_ + 78, 34, 12) then
            r.Undo_BeginBlock2(0); H.set(track, d.fx, p, on and 0 or 1); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " narrow band", -1); H.mouse.pressed = false
          end
        end
      end }
    GS[6] = { "io", 88, "IN / OUT", nil, {
      { 0, 0, "Input Gain", "In", " dB" }, { 1, 0, "Output Gain", "Out", " dB" }, { 0, 1, "Output Dry/Wet Mix", "Mix", " %" } },
      function(gx, gy_)

        local on = pre ~= nil and post ~= nil
        H.box(gx + 45, gy_ + 78, 34, 12, on and H.ONC or H.WHITE); H.label_box(gx + 45, gy_ + 78, 34, 12, "Meters", 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(gx + 45, gy_ + 78, 34, 12) then
          M.meters_flip(track, d)
        end
      end }
    local gxs = {}
    local gx = x
    for _, g in ipairs(GS) do
      gxs[g[1]] = gx
      if sf_is(d, g[1]) then
        ds_strip(track, d, P, gx, gy, g[3], g[4], g[1])
        gx = gx + 20 + 6
      else
        ds_group(track, d, P, gx, gy, g[2], g[3], g[4], g[5], g[6], g[7])
        ds_fold_mark(d, gx, gy, g[2], g[1])
        gx = gx + g[2] + 6
      end
    end
    d.ds_gx = gxs



    local op = P["Process Order"]
    if op then
      if not DSO.ds then
        DSO.ds = {}
        local last
        for k = 0, 1200 do
          local _, t = r.TrackFX_FormatParamValueNormalized(track, d.fx, op, k / 1200, "")
          if t ~= last then DSO.ds[#DSO.ds + 1] = { k / 1200, t }; last = t end
        end
      end
      local cur = shown(track, d, op)
      local names = {}
      for nm in (cur .. ","):gmatch("%s*([^,]+),") do names[#names + 1] = nm end
      local SH = { ["GATE"] = "Gate", ["TRANSIENT SHAPER"] = "Transient", ["LF ENHANCER"] = "Low freq", ["HF ENHANCER"] = "High freq", ["LMC"] = "LMC" }
      local TW = TWg
      local bw = (TW - 4 * 8) / 5
      if bw < 60 then SH = { ["GATE"] = "G", ["TRANSIENT SHAPER"] = "TS", ["LF ENHANCER"] = "LF", ["HF ENHANCER"] = "HF", ["LMC"] = "LMC" } end
      local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
      for i, nm in ipairs(names) do
        local bx = x + (i - 1) * (bw + 8)
        H.box(bx, gy + 114, bw, 12, H.WHITE); H.label_box(bx, gy + 114, bw, 12, SH[nm] or nm, 3, H.INK)
        if i < #names then
          local ax, ay = ox + u(bx + bw + 4), oy + u(WY(gy + 120))
          r.ImGui_DrawList_AddTriangleFilled(dl, ax - u(2), ay - u(3), ax - u(2), ay + u(3), ax + u(2), ay, col(0x8a9bab))
        end
        if H.mouse.pressed and not H.busy() and H.hit_rect(bx, gy + 114, bw, 12) and #names == 5 then
          local nn = {}
          for j = 1, 5 do nn[j] = names[j] end
          if i < 5 then nn[i], nn[i + 1] = nn[i + 1], nn[i] else table.insert(nn, 1, table.remove(nn, 5)) end
          local want = table.concat(nn, ", ")
          for j, e in ipairs(DSO.ds) do
            if e[2] == want then
              local e2 = DSO.ds[j + 1]
              r.Undo_BeginBlock2(0); H.set(track, d.fx, op, ((e[1] + (e2 and e2[1] or 1)) / 2))
              r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " process order", -1)
              break
            end
          end
          H.mouse.pressed = false
        end
      end
      d.st_view = { gy = gy, ds_order = cur, ds_orders = #DSO.ds }
    else
      d.st_view = { gy = gy }
    end
  end







  local GWS = {}
  local function gw_files(track, d)
    local st = GWS[d.guid] or {}
    GWS[d.guid] = st
    local now = r.time_precise()
    if st.t and now - st.t < 0.5 then return st end
    st.t = now
    local ok, ch = r.TrackFX_GetNamedConfigParm(track, d.fx, "vst_chunk")
    if ok and ch ~= st.ch then
      st.ch = ch
      local raw = H.inflate.b64(ch) or ""
      local function base(pth) return pth and (pth:match("([^/\\]+)%.[%w]+$") or pth) or nil end
      st.model = base(raw:match("([A-Za-z]:[/\\][^%z]-%.[nN][aA][mM])"))
      st.ir = base(raw:match("([A-Za-z]:[/\\][^%z]-%.[wW][aA][vV])"))
    end
    return st
  end
  local function draw_gw(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    local x0_ = x0 + 8
    local x = x0_ + 26
    local CW = 290
    local pre = (d.fx >= 1 and H.is_level(track, d.fx - 1)) and d.fx - 1 or nil
    local post = d.lvl
    local function lv(fx, key)
      if not fx then return -150, -150 end
      return H.level_of(track, { lvl = fx, guid = d.guid .. key })
    end
    local il, ir_ = lv(pre, ":gwin")
    local ol, orr = lv(post, ":gwout")
    dsmeter(x0_, gy + 4, gy + 96, il, ir_, "IN", d.guid .. "gin")
    dsmeter(x + CW + 6, gy + 4, gy + 96, ol, orr, "OUT", d.guid .. "gout")
    H.cell(x, gy, CW, 107)
    local names = { { "Input", "Input", " dB" }, { "Threshold", "Threshold", " dB" }, { "Bass", "Bass" }, { "Middle", "Middle" },
      { "Treble", "Treble" }, { "Output", "Output", " dB" } }
    for i, k in ipairs(names) do knob(track, d, P[k[1]], k[2], x + 22 + (i - 1) * 49.2, gy + 30, 9, nil, k[3]) end
    toggle(track, d, P["NoiseGateActive"], x + 22 + 49.2 - 26, gy + 58, 52, "Noise Gate", nil, "noise gate")
    toggle(track, d, P["ToneStack"], x + 22 + 3 * 49.2 - 26, gy + 58, 52, "EQ", nil, "EQ")

    local f = gw_files(track, d)
    H.box(x + 6, gy + 76, CW - 12, 12, H.WHITE); H.label_box(x + 6, gy + 76, CW - 12, 12, "Amp   " .. (f.model or "no model"), 3, f.model and H.INK or 0x8a9bab)
    toggle(track, d, P["IRToggle"], x + 6, gy + 91, 24, "IR", nil, "IR")
    H.box(x + 34, gy + 91, CW - 40, 12, H.WHITE); H.label_box(x + 34, gy + 91, CW - 40, 12, f.ir or "no IR", 3, f.ir and H.INK or 0x8a9bab)

    if H.mouse.pressed and not H.busy() and (H.hit_rect(x + 6, gy + 76, CW - 12, 12) or H.hit_rect(x + 34, gy + 91, CW - 40, 12)) then
      r.TrackFX_Show(track, d.fx, 3); H.mouse.pressed = false
    end

    local on = pre ~= nil and post ~= nil
    H.box(x + CW - 50, gy + 114, 50, 12, on and H.ONC or H.WHITE); H.label_box(x + CW - 50, gy + 114, 50, 12, "Meters", 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x + CW - 50, gy + 114, 50, 12) then
      M.meters_flip(track, d)
    end
    d.st_view = { gy = gy, gw_model = f.model, gw_ir = f.ir }
    d.gw_meters = { il = il, ir = ir_, ol = ol, orr = orr, pre = pre, post = post }
  end









  local MWK = {}
  local function mw_pedal(track, d)
    if MWK[d.st] then return MWK[d.st] end
    local k = { knobs = {} }
    local after = false
    for p = 0, r.TrackFX_GetNumParams(track, d.fx) - 1 do
      local _, pn = r.TrackFX_GetParamName(track, d.fx, p, "")
      if pn == "Bypass" and after then break end
      if after then
        local pre, rest = pn:match("^(%S+) (.+)$")
        if rest == "On/Off" then k.on = pn; k.title = pre:upper()
        elseif rest then k.knobs[#k.knobs + 1] = { pn, rest } end
      end
      if pn == "Output Level" then after = true end
    end
    MWK[d.st] = k
    return k
  end
  local function hz(sv)
    local v = tonumber(sv:match("^[%d%.]+"))
    if not v then return sv end
    return v >= 1000 and ("%.1f kHz"):format(v / 1000) or ("%d Hz"):format(math.floor(v + 0.5))
  end

  local function mw_trim(sv) return (sv:gsub("^%s+", ""):gsub("%s+$", "")) end
  local function mw_f(fmt, unit) return function(sv) local v = tonumber(mw_trim(sv)); return v and (fmt:format(v) .. (unit or "")) or mw_trim(sv) end end
  local function draw_mw(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    local x0_ = x0 + 8
    local x = x0_ + 26

    local WP, WF, WI = d.st == "mwm" and 128 or 88, 134, 88
    local TWg = WP + WF + WI + 12
    local mt = meters_read(track, d)
    dsmeter(x0_, gy + 4, gy + 96, mt.il, mt.ir, "IN", d.guid .. "mwin")
    dsmeter(x + TWg + 6, gy + 4, gy + 96, mt.ol, mt.orr, "OUT", d.guid .. "mwout")
    if d.st == "mwc" then




      local sy = P["Chorus Sync On/Off"] and gv(track, d, P["Chorus Sync On/Off"]) > 0.5
      ds_group(track, d, P, x, gy, WP, "CHORUS", "Chorus On/Off",
        { { 0, 0, sy and "Chorus Rate Sync" or "Chorus Rate", "Rate", sy and mw_trim or mw_f("%.2f", " Hz") },
          { 1, 0, "Chorus Mix", "Dry/Wet", mw_f("%.1f") } },
        function(g, gy_)
          local dp = P["Chorus Depth Mode"]
          if dp then
            local on = gv(track, d, dp) < 0.5
            H.box(g + 5, gy_ + 68, 78, 12, on and H.ONC or H.WHITE); H.label_box(g + 5, gy_ + 68, 78, 12, "Depth", 3, H.INK)
            if H.mouse.pressed and not H.busy() and H.hit_rect(g + 5, gy_ + 68, 78, 12) then
              r.Undo_BeginBlock2(0); H.set(track, d.fx, dp, on and 1 or 0)
              r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " depth " .. (on and "off" or "on"), -1); H.mouse.pressed = false
            end
          end
          toggle(track, d, P["Chorus Sync On/Off"], g + 5, gy_ + 86, 78, "Sync", nil, "sync")
        end)
    elseif d.st == "mwm" then



      local tp = P["Big Muff Type"]
      local ti = tp and math.floor(gv(track, d, tp) * 2 + 0.5) or 0
      local tn = ({ "Pi", "Rams Head", "Black Russian" })[ti + 1]
      local pre = "BigMuff " .. tn .. " "
      ds_group(track, d, P, x, gy, WP, "BIG MUFF", pre .. "On/Off",
        { { 0, 0, pre .. "Volume", "Volume", mw_f("%.1f") }, { 1, 0, pre .. "Tone", "Tone", mw_f("%.1f") },
          { 2, 0, pre .. "Sustain", "Sustain", mw_f("%.1f") }, { 0, 1, pre .. "Dry Wet", "Dry/Wet", mw_f("%.1f") } },
        function(g, gy_)
          if tp then


            H.box(g + 46, gy_ + 78, 76, 12, H.WHITE)
            H.label_box(g + 56, gy_ + 78, 56, 12, ({ "Pi", "Ram's Head", "Black Russian" })[ti + 1], 3, H.INK)
            chev(g + 51, gy_ + 84, -1); chev(g + 117, gy_ + 84, 1)
            if H.mouse.pressed and not H.busy() and H.hit_rect(g + 46, gy_ + 78, 76, 12) then
              local mx = H.mouse.x / (H.u(10000) / 10000)
              local nk = (mx < g + 84) and (ti - 1) % 3 or (ti + 1) % 3

              H.late_click(track, d, tp, nk / 2, "type")
            end
          end
        end)
    else

    local pk = mw_pedal(track, d)
    local kn = {}
    for i, kk in ipairs(pk.knobs) do
      if #pk.knobs <= 2 then kn[i] = { 0.5, i - 1, kk[1], kk[2] }
      else kn[i] = { (i - 1) % 2, (i - 1) // 2, kk[1], kk[2] } end
    end
    ds_group(track, d, P, x, gy, WP, pk.title or "PEDAL", pk.on, kn)
    end

    local fx_ = x + WP + 6
    H.cell(fx_, gy, WF, 107); M.loose(d, fx_, gy, WF)
    H.text(fx_ + 9, "FILTERS", 3, 0x3a4a5a, gy + 9)
    for row, k in ipairs({ { "Input", "IN" }, { "Output", "OUT" } }) do
      local cy = gy + 40 + (row - 1) * 44
      local onp = k[1] .. " Filter On/Off"


      local on = P[onp] and power_box(track, d, P, onp, fx_ + 5, cy - 10, k[2] .. " filter") or false
      H.text(fx_ + 25, k[2], 3, on and 0x3a4a5a or 0xa9b6c2, cy - 1)
      knob(track, d, P[k[1] .. " Highpass Frequency"], "HP", fx_ + 71, cy, 7.5, nil, hz)
      knob(track, d, P[k[1] .. " Lowpass Frequency"], "LP", fx_ + 113, cy, 7.5, nil, hz)
    end

    local ix = fx_ + WF + 6
    ds_group(track, d, P, ix, gy, WI, "IN / OUT", nil, { { 0, 0, "Input Level", "Input" }, { 1, 0, "Output Level", "Output" } },
      function(gx, gy_)
        local op = P["Oversampling"]
        if op then
          local st = math.floor(gv(track, d, op) * 3 + 0.5)
          H.box(gx + 5, gy_ + 74, 78, 12, st > 0 and H.ONC or H.WHITE)
          H.label_box(gx + 5, gy_ + 74, 78, 12, "Oversamp " .. ({ "Off", "2x", "4x", "8x" })[st + 1], 3, H.INK)
          if H.mouse.pressed and not H.busy() and H.hit_rect(gx + 5, gy_ + 74, 78, 12) then
            r.Undo_BeginBlock2(0); H.set(track, d.fx, op, ((st + 1) % 4) / 3)
            r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " oversampling", -1); H.mouse.pressed = false
          end
        end
        meters_switch(track, d, mt, gx + 5, gy_ + 90, 78)
      end)
    H.late_flush()
    d.st_view = { gy = gy, mw_x = { pedal = x, filters = fx_, io = ix } }
    d.mw_meters = mt
  end












  local VSN = { Ds = "De-esser", Dp = "De-ploser", Eq = "Equaliser", Co = "Compander" }
  local function db_of(track, d, p) return tonumber((shown(track, d, p):match("[-%d%.]+"))) or 0 end






  local function comp_out(x, thr, ratio, et, makeup, knee, drive)
    local y = x
    local W = knee and 10.7 or 0
    if W > 0 and math.abs(x - thr) <= W / 2 then
      y = x + (1 / ratio - 1) * (x - thr + W / 2) ^ 2 / (2 * W)
    elseif x > thr then y = thr + (x - thr) / ratio end
    if x <= et then y = x - 5.8 - 5 * (et - x) end
    return y + makeup + (drive and 3.5 or 0)
  end
  M.comp_out = comp_out







  local function qtab(t, a)
    if a <= t[1][1] then return t[1][2] end
    for i = 1, #t - 1 do
      if a <= t[i + 1][1] then local k = (a - t[i][1]) / (t[i + 1][1] - t[i][1]); return t[i][2] + k * (t[i + 1][2] - t[i][2]) end
    end
    return t[#t][2]
  end
  local function abell(f, f0, q, g)
    local A = 10 ^ (g / 40)
    local x = f / f0
    local re_n, im_n = 1 - x * x, x * A / q
    local re_d, im_d = 1 - x * x, x / (A * q)
    return 10 * math.log((re_n * re_n + im_n * im_n) / (re_d * re_d + im_d * im_d), 10)
  end
  function M.vs_eq_db(f, b)
    local db = 0
    if b.hp then
      local x = f / b.hpf
      db = db + 20 * math.log(x * x / math.sqrt((1 - x * x) ^ 2 + x * x), 10)
    end
    if b.nt and b.ntg ~= 0 then
      local q = b.ntg < 0 and qtab({ { 6, 8.0 }, { 12, 11.3 }, { 24, 11.3 }, { 36, 8.5 } }, -b.ntg) or 9.4
      db = db + abell(f, b.ntf, q, b.ntg)
    end
    if b.sh and b.shg ~= 0 then
      db = db + abell(f, b.shf, qtab({ { 6, 0.6 }, { 12, 0.43 } }, math.abs(b.shg)), b.shg) - (b.shg > 6 and 0.14 * (b.shg - 6) or 0)
    end
    return db
  end
  local function is_rd(track, fx)
    if not fx then return false end
    local ok, id = FXRACK_ident(track, fx)
    return ok and id:lower():match("tobo_rack_reduction%.jsfx$") ~= nil
  end
  local function draw_vs(track, d, x0)
    local P = params(track, d)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col

    local eqon = gv(track, d, P["Equalisation On"]) > 0.5
    local EB = eqon and {
      hp = gv(track, d, P["Highpass Filter On"]) > 0.5, hpf = db_of(track, d, P["Highpass Filter Frequency"]),
      nt = gv(track, d, P["Notch Filter On"]) > 0.5, ntf = db_of(track, d, P["Notch Filter Frequency"]), ntg = db_of(track, d, P["Notch Filter Gain"]),
      sh = gv(track, d, P["High Shelf On"]) > 0.5, shf = db_of(track, d, P["High Shelf Frequency"]), shg = db_of(track, d, P["High Shelf Gain"]),
    } or nil











    local pair = is_rd(track, d.an_pre) and is_rd(track, d.an_post)
    local dess, dplo
    if pair then
      local red = H.rd_read(track, d)
      if red then
        local okg0, grs0 = r.TrackFX_GetNamedConfigParm(track, d.fx, "GainReduction_dB")
        local con = gv(track, d, P["Compander On"]) > 0.5
        local known = math.abs(tonumber(okg0 and grs0) or 0) - db_of(track, d, P["Input Gain"]) - db_of(track, d, P["Output Gain"])
          - (con and (db_of(track, d, P["Compander Makeup Gain"]) + (gv(track, d, P["Compander Drive"]) > 0.5 and 3.5 or 0)) or 0)
        local ds_on, dp_on = gv(track, d, P["De-esser On"]) > 0.5, gv(track, d, P["De-ploser On"]) > 0.5
        local ds_sp, dp_sp = gv(track, d, P["De-esser Split"]) > 0.5, gv(track, d, P["De-ploser Split"]) > 0.5
        local dsf, dpf = db_of(track, d, P["De-esser Frequency"]), db_of(track, d, P["De-ploser Frequency"])
        local function pick(lo, hi, q)
          local t = {}
          for bnd = 1, 192 do
            local f = 20 * 1000 ^ ((bnd - 0.5) / 192)
            if f >= lo and f <= hi and red[bnd] then t[#t + 1] = red[bnd] + (EB and M.vs_eq_db(f, EB) or 0) end
          end
          if #t < 3 then return nil end
          table.sort(t)
          return t[math.max(1, math.min(#t, math.floor(q * (#t - 1) + 1.5)))]
        end
        local mlo, mhi = (dp_on and dp_sp) and 2 * dpf or 20, (ds_on and ds_sp) and dsf / 2 or 20000

        local mid = pick(mlo, mhi, 0.5) or known
        local vds, vdp = 0, 0
        if ds_on then vds = ds_sp and (pick(dsf, 20000, 0.95) or mid) - mid or mid - known end
        if dp_on then
          if dp_sp then vdp = (pick(20, dpf, 0.95) or mid) - mid
          elseif ds_on and not ds_sp then vdp = nil
          else vdp = mid - known end
        end
        dess = fall(d.guid .. "vds", math.max(0, vds))
        dplo = vdp and fall(d.guid .. "vdp", math.max(0, vdp)) or nil
      end
    end
    d.vs_dess, d.vs_dplo, d.vs_pair = dess, dplo, pair
    local gy = H.M + 22
    local x0_ = x0 + 8
    local x = x0_ + 26
    local TWg = ds_groups_w(d)
    local mt = meters_read(track, d)
    dsmeter(x0_, gy + 4, gy + 96, mt.il, mt.ir, "IN", d.guid .. "vin")
    dsmeter(x + TWg + 6, gy + 4, gy + 96, mt.ol, mt.orr, "OUT", d.guid .. "vout")
    local function box_toggle(p, bx, by, bw, label_on, label_off, what)
      if not p then return end
      local on = gv(track, d, p) > 0.5
      H.box(bx, by, bw, 12, on and H.ONC or H.WHITE); H.label_box(bx, by, bw, 12, on and label_on or (label_off or label_on), 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, bw, 12) then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, p, on and 0 or 1); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what, -1); H.mouse.pressed = false
      end
    end

    local function comp_extra(gx, gy_)
      local gx0, gy0, gs = gx + 6, gy_ + 18, 72
      H.cell(gx0, gy0, gs, gs)
      local L, T, R, B = ox + u(gx0) + 1, oy + u(WY(gy0)) + 1, ox + u(gx0 + gs) - 1, oy + u(WY(gy0 + gs)) - 1
      local function X_of(db) return L + (R - L) * (db + 48) / 60 end
      local function Y_of(db) return B - (B - T) * (db + 48) / 60 end
      for _, t in ipairs({ -36, -24, -12, 0 }) do
        local X, Y = math.floor(X_of(t)) + 0.5, math.floor(Y_of(t)) + 0.5
        r.ImGui_DrawList_AddLine(dl, X, T, X, B, col(0xe6ecf1), 1); r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(0xe6ecf1), 1)
      end
      local thr, ratio = db_of(track, d, P["Compander Threshold"]), math.max(1, db_of(track, d, P["Compander Ratio"]))
      local et, mk = db_of(track, d, P["Compander Ex Threshold"]), db_of(track, d, P["Compander Makeup Gain"])
      local on = gv(track, d, P["Compander On"]) > 0.5
      r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
      local prev
      for i = 0, 60 do
        local xi = -48 + i
        local yo = on and comp_out(xi, thr, ratio, et, mk, gv(track, d, P["Compander Knee"]) > 0.5, gv(track, d, P["Compander Drive"]) > 0.5) or xi
        local X, Y = X_of(xi), Y_of(math.max(-60, yo))
        if prev then r.ImGui_DrawList_AddLine(dl, prev[1], prev[2], X, Y, col(on and 0xd0603a or 0xa9b6c2), 1.5 * H.LNp()) end
        prev = { X, Y }
      end
      r.ImGui_DrawList_PopClipRect(dl)
      H.text(gx0 + gs / 2, "IN dB", 3, 0x8a9bab, gy0 + gs + 6, "c")

      local okg, grs = r.TrackFX_GetNamedConfigParm(track, d.fx, "GainReduction_dB")
      local gr = fall(d.guid .. "vgr", math.abs(tonumber(okg and grs) or 0))
      local bx = gx0 + gs + 5
      r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx), oy + u(WY(gy0)), ox + u(bx + 4), oy + u(WY(gy0 + gs)), col(0x2b3440), u(1))
      local f = math.max(0, math.min(1, gr / 24))
      if f > 0 then r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx), oy + u(WY(gy0)), ox + u(bx + 4), oy + u(WY(gy0 + gs * f)), col(0xe0a030), u(1)) end
      H.text(bx + 2, "GR", 3, 0x8a9bab, gy0 + gs + 6, "c")
      d.vs_gr = gr
      box_toggle(P["Compander Knee"], gx + 216, gy_ + 34, 40, "Soft Knee", nil, "soft knee")
      box_toggle(P["Compander Drive"], gx + 216, gy_ + 78, 40, "Drive", nil, "drive")
    end
    local function dx_extra(pre)
      return function(gx, gy_)


        local v = pre == "De-esser" and dess or dplo
        local bx, y0b, y1b = gx + 89, gy_ + 20, gy_ + 86
        r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx), oy + u(WY(y0b)), ox + u(bx + 4), oy + u(WY(y1b)), col(0x2b3440), u(1))
        if v then
          local fv = math.max(0, math.min(1, v / 24))
          if fv > 0 then r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx), oy + u(WY(y0b)), ox + u(bx + 4), oy + u(WY(WI(y0b, y1b, fv))), col(0xe0a030), u(1)) end
        end
        H.text(bx + 2, "GR", 3, v and 0x8a9bab or 0xc3cbd4, gy_ + 98, "c")
        box_toggle(P[pre .. " Look-Ahead"], gx + 5, gy_ + 74, 38, "Look Ahd", nil, pre:lower() .. " look-ahead")
        box_toggle(P[pre .. " Audition"], gx + 45, gy_ + 74, 38, "Listen", nil, pre:lower() .. " listen")
        box_toggle(P[pre .. " Split"], gx + 5, gy_ + 90, 78, "Split", "Broadband", pre:lower() .. " split / broadband")
      end
    end

    local function eq_extra(gx, gy_)
      local gx0, gy0, gw_, gh = gx + 6, gy_ + 18, 98, 82
      H.cell(gx0, gy0, gw_, gh)
      local L, T, R, B = ox + u(gx0) + 1, oy + u(WY(gy0)) + 1, ox + u(gx0 + gw_) - 1, oy + u(WY(gy0 + gh - 10)) - 1
      local Zs = u(10000) / 10000
      for _, db in ipairs({ 12, 0, -12 }) do
        local Y = math.floor(B - (B - T) * (db + 20) / 40) + 0.5
        r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(db == 0 and 0xc8d2dc or 0xe6ecf1), 1)
      end
      for _, t in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do
        local X = math.floor(L + (R - L) * math.log(t[1] / 20) / math.log(1000)) + 0.5
        r.ImGui_DrawList_AddLine(dl, X, T, X, B, col(0xe6ecf1), 1)
        H.text((X - ox) / Zs, t[2], 3, 0x8a9bab, gy0 + gh - 5, "c")
      end
      d.vs_eq_rect = { L, T, R, B }
      local function X_of(fq) return L + (R - L) * math.log(fq / 20) / math.log(1000) end
      local function Y_of(db) return B - (B - T) * (db + 20) / 40 end


      if d.st_fx and S.is_st(track, d.st_fx) then
        local id = math.floor((r.TrackFX_GetParam(track, d.st_fx, 0)) + 0.5)
        if id >= 1 then
          local base = 20000000 + id * 10000
          local sr = r.gmem_read(base); if sr < 8000 then sr = 48000 end
          local st = DSM[d.guid .. "vspec"] or {}; DSM[d.guid .. "vspec"] = st
          local n = math.floor(R) - math.floor(L)
          r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
          local prev
          for xi = 0, n, 1 do
            local f0 = 20 * 1000 ^ (xi / n); local f1 = 20 * 1000 ^ ((xi + 1) / n)
            local q0, q1 = f0 * 4096 / sr, f1 * 4096 / sr
            local db
            if q1 - q0 < 1 then
              local k = math.max(1, math.min(2047, math.floor(q0))); local t = q0 - k
              db = r.gmem_read(base + 100 + k) * (1 - t) + r.gmem_read(base + 101 + k) * t
            else
              db = -200
              for bb = math.max(1, math.floor(q0 + 0.5)), math.min(2048, math.floor(q1 + 0.5)) do db = math.max(db, r.gmem_read(base + 100 + bb)) end
            end
            local v = math.max(-84, math.min(0, db - 60.2 + 3 * math.log(math.max(20, f0) / 1000, 2)))
            st[xi] = (st[xi] or v) + (v - (st[xi] or v)) * 0.15
            local X = math.floor(L) + xi
            local Y = B - (B - T) * (st[xi] + 84) / 84
            r.ImGui_DrawList_AddRectFilled(dl, X, Y, X + 1, B, (col(0x3fb36a) & 0xffffff00) | 0x30)
            if prev then r.ImGui_DrawList_AddLine(dl, X - 0.5, prev, X + 0.5, Y, (col(0x3fb36a) & 0xffffff00) | 0xb0, 1) end
            prev = Y
          end
          r.ImGui_DrawList_PopClipRect(dl)
          d.vs_spec = true
        end
      end

      if gv(track, d, P["Equalisation On"]) > 0.5 then
        local b = {
          hp = gv(track, d, P["Highpass Filter On"]) > 0.5, hpf = db_of(track, d, P["Highpass Filter Frequency"]),
          nt = gv(track, d, P["Notch Filter On"]) > 0.5, ntf = db_of(track, d, P["Notch Filter Frequency"]), ntg = db_of(track, d, P["Notch Filter Gain"]),
          sh = gv(track, d, P["High Shelf On"]) > 0.5, shf = db_of(track, d, P["High Shelf Frequency"]), shg = db_of(track, d, P["High Shelf Gain"]),
        }
        r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
        local prev
        for X = math.floor(L), math.floor(R) do
          local fq = 20 * 1000 ^ ((X - L) / (R - L))
          local Y = Y_of(math.max(-21, math.min(21, M.vs_eq_db(fq, b))))
          if prev then r.ImGui_DrawList_AddLine(dl, X - 1, prev, X, Y, col(0x1f6f8f), 1.5 * H.LNp()) end
          prev = Y
        end
        r.ImGui_DrawList_PopClipRect(dl)
        d.vs_eq_b = b
      end
      local cols = { { "Highpass Filter On", "HPF" }, { "Notch Filter On", "Notch" }, { "High Shelf On", "Shelf" } }


      for i, c in ipairs(cols) do box_toggle(P[c[1]], gx + 109 + (i - 1) * 42, gy_ + 4, 30, c[2], nil, c[2]:lower()) end
    end
    local GS = {
      { "comp", "COMPANDER", "Compander On", {
        { 0, 0, "Compander Attack", "Attack", " ms", DSG }, { 1, 0, "Compander Ratio", "Ratio", ":1", DSG }, { 2, 0, "Compander Ex Threshold", "Exp Thr", " dB" },
        { 0, 1, "Compander Release", "Release", " ms", DSG }, { 1, 1, "Compander Threshold", "Threshold", " dB" }, { 2, 1, "Compander Makeup Gain", "Makeup", " dB" } },
        comp_extra, 111 },
      { "dess", "DE-ESSER", "De-esser On", { { 0, 0, "De-esser Threshold", "Thresh", " dB" }, { 1, 0, "De-esser Frequency", "Freq", " Hz" } }, dx_extra("De-esser") },
      { "dplo", "DE-PLOSER", "De-ploser On", { { 0, 0, "De-ploser Threshold", "Thresh", " dB" }, { 1, 0, "De-ploser Frequency", "Freq", " Hz" } }, dx_extra("De-ploser") },
      { "eq", "EQUALISER", "Equalisation On", {
        { 1, 0, "Notch Filter Gain", "dB", " dB", DSB }, { 2, 0, "High Shelf Gain", "dB", " dB", DSR },
        { 0, 1, "Highpass Filter Frequency", "Hz", " Hz" }, { 1, 1, "Notch Filter Frequency", "kHz", " Hz", DSB }, { 2, 1, "High Shelf Frequency", "kHz", " Hz", DSR } },
        eq_extra, 124 },
      { "io", "IN / OUT", nil, { { 0, 0, "Input Gain", "In", " dB" }, { 1, 0, "Output Gain", "Out", " dB" } },
        function(gx, gy_)
          meters_switch(track, d, mt, gx + 5, gy_ + 74, 78)

          H.box(gx + 5, gy_ + 90, 78, 12, pair and H.ONC or H.WHITE); H.label_box(gx + 5, gy_ + 90, 78, 12, "Measure GR", 3, H.INK)
          if H.mouse.pressed and not H.busy() and H.hit_rect(gx + 5, gy_ + 90, 78, 12) then
            if pair then
              r.Undo_BeginBlock2(0); r.TrackFX_Delete(track, d.an_post); r.TrackFX_Delete(track, d.an_pre)
              r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " measuring pair off", -1)
            else H.rd_add(track, d) end
            H.mouse.pressed = false
          end
        end },
    }
    local gxs = {}
    local gx = x
    for _, g in ipairs(GS) do
      gxs[g[1]] = gx
      local w = kg_w(d, g[1])
      if sf_is(d, g[1]) then
        ds_strip(track, d, P, gx, gy, g[2], g[3], g[1])
        gx = gx + 20 + 6
      else
        ds_group(track, d, P, gx, gy, w, g[2], g[3], g[4], g[5], g[6])
        ds_fold_mark(d, gx, gy, w, g[1])
        gx = gx + w + 6
      end
    end
    d.ds_gx = gxs

    local op = P["Process Order"]
    if op then
      if not DSO.vs then
        DSO.vs = {}
        local last
        for k = 0, 1200 do
          local _, t = r.TrackFX_FormatParamValueNormalized(track, d.fx, op, k / 1200, "")
          if t ~= last then DSO.vs[#DSO.vs + 1] = { k / 1200, t }; last = t end
        end
      end
      local cur = shown(track, d, op)
      local codes = {}
      for c in cur:gmatch("%u%l") do codes[#codes + 1] = c end
      local bw = (TWg - 3 * 8) / 4
      for i, c in ipairs(codes) do
        local bx = x + (i - 1) * (bw + 8)
        H.box(bx, gy + 114, bw, 12, H.WHITE); H.label_box(bx, gy + 114, bw, 12, bw < 70 and c or (VSN[c] or c), 3, H.INK)
        if i < #codes then
          local ax, ay = ox + u(bx + bw + 4), oy + u(WY(gy + 120))
          r.ImGui_DrawList_AddTriangleFilled(dl, ax - u(2), ay - u(3), ax - u(2), ay + u(3), ax + u(2), ay, col(0x8a9bab))
        end
        if H.mouse.pressed and not H.busy() and H.hit_rect(bx, gy + 114, bw, 12) and #codes == 4 then
          local nn = {}
          for j = 1, 4 do nn[j] = codes[j] end
          if i < 4 then nn[i], nn[i + 1] = nn[i + 1], nn[i] else table.insert(nn, 1, table.remove(nn, 4)) end
          local want = table.concat(nn)
          for j, e in ipairs(DSO.vs) do
            if e[2] == want then
              local e2 = DSO.vs[j + 1]
              r.Undo_BeginBlock2(0); H.set(track, d.fx, op, (e[1] + (e2 and e2[1] or 1)) / 2)
              r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " process order", -1)
              break
            end
          end
          H.mouse.pressed = false
        end
      end
      d.st_view = { gy = gy, vs_order = cur, vs_orders = #DSO.vs }
    else
      d.st_view = { gy = gy }
    end
    d.vs_meters = mt
  end








  local SR_NT = 107
  local function trim(sv) return (sv:gsub("^%s+", ""):gsub("%s+$", "")) end
  local function sr_db(sv) return (trim(sv:match("%[(.-)%]") or sv):gsub("%-∞", "-inf")) end
  local function sr_pct(sv) sv = trim(sv); return sv:match("^[-%d%.]+$") and sv .. " %" or sv end
  local function sr_oct(sv) sv = trim(sv); return sv:match("^[-+%d]+$") and sv .. " oct" or sv end
  local function sr_hz(sv) return hz(trim(sv)) end
  local sr_click, sr_undo_flush = H.late_click, H.late_flush
  local function sr_power(track, d, P, onp, gx, gy, title)
    local on = gv(track, d, P[onp]) > 0.5
    pbox(gx + 4, gy + 4, on)
    if H.mouse.pressed and not H.busy() and H.hit_rect(gx + 4, gy + 4, 12, 12) then
      sr_click(track, d, P[onp], on and 0 or 1, title:lower() .. (on and " off" or " on"))
    end
    return on
  end





  local SR_TW = 3.2
  local function sr_bend(x, c)
    local b = 2 * c - 1
    if math.abs(b) < 1e-3 then return x end
    local k = math.exp(3.03 * math.abs(b))
    if b > 0 then return 1 - (1 - x) ^ k end
    return x ^ k
  end
  local function sr_env_curve(track, d, P, x, y, w, h)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local function tm(nm) return 32 * gv(track, d, P[nm]) ^ 5 end
    local a, ho, de, re = tm("Env 1 Attack"), tm("Env 1 Hold"), tm("Env 1 Decay"), tm("Env 1 Release")
    local su = gv(track, d, P["Env 1 Sustain"])
    local ca, cd, cr = gv(track, d, P["Env 1 Atk Curve"]), gv(track, d, P["Env 1 Dec Curve"]), gv(track, d, P["Env 1 Rel Curve"])
    local L, T, R, B = ox + u(x), oy + u(WY(y)), ox + u(x + w), oy + u(WY(y + h))
    local function X(t) return L + (R - L) * t / SR_TW end
    local function Y(v) return B - (B - T) * v end
    r.ImGui_DrawList_PushClipRect(dl, L, T - u(3), R, B + u(3), true)

    local SEG = { { 0, a, 0, 1, ca }, { a, ho, 1, 1, 0.5 }, { a + ho, de, 1, su, cd }, { a + ho + de, re, su, 0, cr } }
    local pts, mids, corners = {}, {}, { { 0, 0 } }
    for si, sg in ipairs(SEG) do
      local t0, len, v0, v1, c = sg[1], sg[2], sg[3], sg[4], sg[5]
      local n = (len > 0 and si ~= 2) and 32 or 1
      for k = (#pts == 0 and 0 or 1), n do
        local xx = k / n
        pts[#pts + 1] = { X(t0 + len * xx), Y(v0 + (v1 - v0) * sr_bend(xx, c)) }
      end
      if si ~= 2 then mids[#mids + 1] = { t0 + len / 2, v0 + (v1 - v0) * sr_bend(0.5, c) } end
      corners[#corners + 1] = { t0 + len, v1 }
    end
    if #pts == 1 then pts[2] = pts[1] end


    local function lvl(t)
      for _, sg in ipairs(SEG) do
        if t < sg[1] + sg[2] then
          if sg[2] <= 0 then return sg[4] end
          return sg[3] + (sg[4] - sg[3]) * sr_bend((t - sg[1]) / sg[2], sg[5])
        end
      end
      return nil
    end
    local gcol = {}
    for g = 1, 3 do gcol[math.floor(X(g))] = true end
    local Bf = math.floor(B)
    for px = math.floor(L), math.floor(R) - 1 do
      local v = lvl((px + 0.5 - L) / (R - L) * SR_TW)
      local yv = v and math.floor(Y(v) + 0.5) or Bf
      if gcol[px] then
        r.ImGui_DrawList_AddRectFilled(dl, px, T, px + 1, yv, col(0xe6ecf1))
        if yv < Bf then r.ImGui_DrawList_AddRectFilled(dl, px, yv, px + 1, Bf, col(0xc4d8ea)) end
      elseif yv < Bf then
        r.ImGui_DrawList_AddRectFilled(dl, px, yv, px + 1, Bf, col(0xdcebf7))
      end
    end
    r.ImGui_DrawList_AddLine(dl, L, Bf + 0.5, R, Bf + 0.5, col(0xc8d2dc), 1)
    for i = 1, #pts - 1 do
      local p1, p2 = pts[i], pts[i + 1]
      r.ImGui_DrawList_AddLine(dl, p1[1], p1[2], p2[1], p2[2], col(0x3a8fd0), u(1.2))
    end
    for _, m in ipairs(mids) do r.ImGui_DrawList_AddCircle(dl, X(m[1]), Y(m[2]), u(1.6), col(0x3a8fd0), 0, u(0.9)) end
    for _, c in ipairs(corners) do r.ImGui_DrawList_AddCircleFilled(dl, X(c[1]), Y(c[2]), u(1.7), col(0x3a8fd0)) end
    r.ImGui_DrawList_PopClipRect(dl)
  end
  local function draw_sr(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    local x = x0 + 8

    local kn = {}
    for i = 1, 8 do kn[i] = { (i - 1) % 4, (i - 1) // 4, "Macro " .. i, tostring(i), trim } end
    ds_group(track, d, P, x, gy, 170, "MACROS", nil, kn)

    local oxg = x + 170 + 6
    H.cell(oxg, gy, 224, 107); M.loose(d, oxg, gy, 224)
    local OSC = { { "Sub", "SUB", "Sub Octave", "Oct", sr_oct }, { "A", "A", "A WT Pos", "WT Pos", trim },
      { "B", "B", "B WT Pos", "WT Pos", trim }, { "C", "C", "C WT Pos", "WT Pos", trim },
      { "Noise", "NOISE", "Noise Pitch", "Pitch", trim } }
    for i, o in ipairs(OSC) do
      local cx = oxg + 22 + (i - 1) * 44
      local onp = o[1] .. " Enable"
      local on = P[onp] and sr_power(track, d, P, onp, cx - 21, gy, o[2]) or false
      H.text(cx - 1, o[2], 3, on and 0x3a4a5a or 0xa9b6c2, gy + 9)
      knob(track, d, P[o[1] .. " Level"], "Level", cx, gy + 40, 7.5, nil, sr_db)
      knob(track, d, P[o[3]], o[4], cx, gy + 84, 7.5, nil, o[5])
    end

    local fxg = oxg + 224 + 6

    ds_group(track, d, P, fxg, gy, 128, "", nil,
      { { 0, 0, "Filter 1 Freq", "Cutoff", sr_hz }, { 1, 0, "Filter 1 Res", "Res", sr_pct },
        { 2, 0, "Filter 1 Drive", "Drive", sr_pct }, { 2, 1, "Filter 1 Wet", "Mix", sr_pct } },
      function(gx, gy_)
        local fon = P["Filter 1 On"] and sr_power(track, d, P, "Filter 1 On", gx, gy_, "filter 1") or false
        H.text(gx + 20, "FILTER 1", 3, fon and 0x3a4a5a or 0xa9b6c2, gy_ + 9)
        local tp = P["Filter 1 Type"]
        if not tp then return end
        local k = math.floor(gv(track, d, tp) * SR_NT + 0.1)
        local bx, by, bw = gx + 5, gy_ + 78, 80
        H.box(bx, by, bw, 12, H.WHITE)
        H.label_box(bx + 10, by, bw - 20, 12, trim(shown(track, d, tp)), 3, H.INK)
        chevs(bx, by, bw)
        if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, bw, 12) then
          local mx = H.mouse.x / (H.u(10000) / 10000)
          local nk = (mx < bx + bw / 2) and (k - 1) % (SR_NT + 1) or (k + 1) % (SR_NT + 1)
          sr_click(track, d, tp, (nk + 0.5) / (SR_NT + 1), "filter type")
        end
      end)

    local exg = fxg + 128 + 6
    ds_group(track, d, P, exg, gy, 170, "ENV 1", nil,
      { { 0, 0, "Env 1 Attack", "Attack" }, { 1, 0, "Env 1 Decay", "Decay" }, { 2, 0, "Env 1 Sustain", "Sustain", sr_db },
        { 3, 0, "Env 1 Release", "Release" } },
      function(gx, gy_) sr_env_curve(track, d, P, gx + 10, gy_ + 64, 150, 36) end)

    local mxg = exg + 170 + 6
    H.cell(mxg, gy, 48, 107)
    H.text(mxg + 9, "MAIN", 3, 0x3a4a5a, gy + 9)
    knob(track, d, P["Main Vol"], "Volume", mxg + 24, gy + 40, 7.5, nil, sr_db)
    local mp = P["Mono Toggle"]
    if mp then
      local on = gv(track, d, mp) > 0.5
      H.box(mxg + 5, gy + 78, 38, 12, on and H.ONC or H.WHITE)
      H.label_box(mxg + 5, gy + 78, 38, 12, "Mono", 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(mxg + 5, gy + 78, 38, 12) then sr_click(track, d, mp, on and 0 or 1, on and "mono off" or "mono on") end
    end
    sr_undo_flush()
    d.st_view = { gy = gy, sr_x = { macros = x, osc = oxg, filter = fxg, env = exg, main = mxg } }
  end







  local function draw_l8(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local x0_ = x0 + 8
    local x = x0_ + 26
    local mt = meters_read(track, d)
    local W = { 88, 128, 56, 170, 170, 128 }
    local gx = { x }
    for i = 2, #W do gx[i] = gx[i - 1] + W[i - 1] + 6 end
    local xe = gx[#W] + W[#W]
    dsmeter(x0_, gy + 4, gy + 96, mt.il, mt.ir, "IN", d.guid .. "l8in")
    dsmeter(xe + 6, gy + 4, gy + 96, mt.ol, mt.orr, "OUT", d.guid .. "l8out")
    local function boxes(list, y)
      for _, b in ipairs(list) do toggle(track, d, P[b[1]], b[2], y, b[3], b[4], nil, b[5]) end
    end

    ds_group(track, d, P, gx[1], gy, W[1], "PRE", nil, { { 0, 0, "Gain", "Gain", " dB" }, { 1, 0, "THD", "THD", " dB" } },
      function(g, gy_) boxes({ { "Pad", g + 5, 38, "-20dB", "pad" }, { "Unity", g + 45, 38, "Unity", "unity" } }, gy_ + 78) end)

    ds_group(track, d, P, gx[2], gy, W[2], "EQ", "Equalizer",
      { { 0, 0, "High Frequency", "High" }, { 1, 0, "Mid Frequency", "Mid" }, { 2, 0, "Low Frequency", "Low" },
        { 0, 1, "High Gain", "Gain", " dB" }, { 1, 1, "Mid Gain", "Gain", " dB" }, { 2, 1, "Low Gain", "Gain", " dB" } },
      function(g, gy_) boxes({ { "84 Mode", g + 64, 26, "84", "84" }, { "Mid High Q", g + 94, 30, "Hi-Q", "hi-q" } }, gy_ + 4) end)

    ds_group(track, d, P, gx[3], gy, W[3], "FILTER", "Filter",
      { { 0, 0, "High Pass", "HP" }, { 0, 1, "Low Pass", "LP" } }, nil, 28)

    ds_group(track, d, P, gx[4], gy, W[4], "COMP", "Comp In",
      { { 0, 0, "Comp Threshold", "Thresh", " dB" }, { 1, 0, "Comp Ratio", "Ratio" }, { 2, 0, "Comp Gain", "Gain", " dB" },
        { 3, 0, "Comp Recovery", "Recovery" }, { 0, 1, "Comp Mix", "Mix" }, { 1, 1, "Comp High Pass Filter", "SC HPF" } },
      function(g, gy_)
        boxes({ { "Comp Fast", g + 88, 36, "Fast", "comp fast" }, { "Comp Smash", g + 128, 36, "Smash", "smash" } }, gy_ + 70)
        boxes({ { "Comp Niveau", g + 88, 76, "Niveau", "niveau" } }, gy_ + 86)
      end)

    ds_group(track, d, P, gx[5], gy, W[5], "GATE", "Gate In",
      { { 0, 0, "Gate Hysteresis", "Hyst", " dB" }, { 1, 0, "Gate Threshold", "Thresh", " dB" }, { 2, 0, "Gate Range", "Range", " dB" },
        { 3, 0, "Gate Recovery", "Recovery", " s" } },
      function(g, gy_)
        boxes({ { "Gate Fast", g + 5, 50, "Fast", "gate fast" }, { "Gate Expander", g + 60, 50, "Exp", "expander" },
          { "Gate Inverted", g + 115, 50, "Inv", "inverted" } }, gy_ + 78)
      end)

    ds_group(track, d, P, gx[6], gy, W[6], "OUT", nil,
      { { 0, 0, "Input Level", "In", " dB" }, { 1, 0, "Output Level", "Out", " dB" }, { 2, 0, "Level", "Level", " dB" } },
      function(g, gy_)
        boxes({ { "Mute", g + 5, 38, "Cut", "cut" }, { "Phase", g + 47, 34, "Phase", "phase" } }, gy_ + 78)
        meters_switch(track, d, mt, g + 85, gy_ + 78, 38)
      end)
    H.late_flush()
    d.st_view = { gy = gy, l8_x = { pre = gx[1], eq = gx[2], filter = gx[3], comp = gx[4], gate = gx[5], out = gx[6] } }
    d.l8_meters = mt
  end







  local function fsc_db(sv) sv = trim(sv); return sv:match("^[-+]?[%d%.]+$") and sv .. " dB" or sv end
  local function fsc_hz(sv) sv = trim(sv); return sv:match("^[%d%.]+k?$") and sv .. " Hz" or sv end
  local function fsc_ms(sv) sv = trim(sv); return sv:match("^[%d%.]+$") and sv .. " ms" or sv end
  local function fsc_s(sv) sv = trim(sv); return sv:match("^[%d%.]+$") and sv .. " s" or sv end
  local function draw_fsc(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local x0_ = x0 + 8
    local x = x0_ + 26
    local mt = meters_read(track, d)
    local W = { 170, 56, 170, 88, 170, 128 }
    local gx = { x }
    for i = 2, #W do gx[i] = gx[i - 1] + W[i - 1] + 6 end
    local xe = gx[#W] + W[#W]
    dsmeter(x0_, gy + 4, gy + 96, mt.il, mt.ir, "IN", d.guid .. "fscin")
    dsmeter(xe + 6, gy + 4, gy + 96, mt.ol, mt.orr, "OUT", d.guid .. "fscout")
    local function boxes(list, y)
      for _, b in ipairs(list) do toggle(track, d, P[b[1]], b[2], y, b[3], b[4], nil, b[5]) end
    end

    ds_group(track, d, P, gx[1], gy, W[1], "COMP", "Comp On",
      { { 0, 0, "Comp Threshold", "Thresh", fsc_db }, { 1, 0, "Comp Ratio", "Ratio" }, { 2, 0, "Comp Attack", "Attack", fsc_ms },
        { 3, 0, "Comp Release", "Release" }, { 0, 1, "Comp Makeupgain", "Gain", fsc_db }, { 1, 1, "Comp Mix", "Mix", " %" } },
      function(g, gy_)
        boxes({ { "Comp Link", g + 88, 76, "Link", "comp link" } }, gy_ + 78)


      end)

    ds_group(track, d, P, gx[2], gy, W[2], "DE-ESS", "DeEsser On",
      { { 0, 0, "DeEsser Sensitivity", "Sens" }, { 0, 1, "DeEsser Bandpass Freq", "Freq", fsc_hz } }, nil, 28)

    ds_group(track, d, P, gx[3], gy, W[3], "GATE", "Gate On",
      { { 0, 0, "Gate Threshold", "Thresh", fsc_db }, { 1, 0, "Gate Range", "Range", fsc_db }, { 2, 0, "Gate Hold", "Hold" },
        { 3, 0, "Gate Release", "Release", fsc_s } },
      function(g, gy_)
        boxes({ { "Gate Attack", g + 5, 78, "Fast Attack", "gate fast attack" }, { "Gate Expander", g + 88, 77, "Expand", "expander" } }, gy_ + 78)
      end)

    ds_group(track, d, P, gx[4], gy, W[4], "FILTER", nil,
      { { 0, 0, "HPF Frequency", "HPF", fsc_hz }, { 1, 0, "LPF Frequency", "LPF", fsc_hz } },
      function(g, gy_) boxes({ { "HPF On", g + 5, 38, "HPF", "hpf" }, { "LPF On", g + 45, 38, "LPF", "lpf" } }, gy_ + 78) end)

    ds_group(track, d, P, gx[5], gy, W[5], "EQ", "All EQ On",
      { { 0, 0, "EQ HF Gain", "HF", fsc_db }, { 1, 0, "EQ HMF Gain", "HMF", fsc_db }, { 2, 0, "EQ LMF Gain", "LMF", fsc_db },
        { 3, 0, "EQ LF Gain", "LF", fsc_db }, { 0, 1, "EQ HF Freq", "Freq", fsc_hz }, { 1, 1, "EQ HMF Freq", "Freq", fsc_hz },
        { 2, 1, "EQ LMF Freq", "Freq", fsc_hz }, { 3, 1, "EQ LF Freq", "Freq", fsc_hz } })

    ds_group(track, d, P, gx[6], gy, W[6], "OUT", nil,
      { { 0, 0, "In Gain", "In", fsc_db }, { 1, 0, "THD", "THD" }, { 2, 0, "Out Gain", "Out", fsc_db } },
      function(g, gy_)
        boxes({ { "Phase", g + 5, 38, "Phase", "phase" }, { "Mute", g + 47, 34, "Mute", "mute" } }, gy_ + 78)
        meters_switch(track, d, mt, g + 85, gy_ + 78, 38)
      end)
    H.late_flush()
    d.st_view = { gy = gy, fsc_x = { comp = gx[1], dess = gx[2], gate = gx[3], filter = gx[4], eq = gx[5], out = gx[6] } }
    d.fsc_meters = mt
  end





  local DC_ALG = 3
  local function draw_dc(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local ap = P["Algorithm"]
    local k = ap and math.floor(gv(track, d, ap) * DC_ALG + 0.5) or 0
    H.cell(gx, gy, 176, 107); M.loose(d, gx, gy, 176)
    H.text(gx + 9, "DE-CLICK", 3, 0x3a4a5a, gy + 9)
    knob(track, d, P["Sensitivity"], "Sensitivity", gx + 30, gy + 40, 7.5, nil, trim)


    M.pale_name = { Skew = k == 0 }
    knob(track, d, P["Frequency skew"], "Skew", gx + 88, gy + 40, 7.5, nil, trim)
    M.pale_name = nil
    knob(track, d, P["Click widening"], "Widening", gx + 146, gy + 40, 7.5, nil, function(sv) return trim(sv) .. " ms" end)
    if ap then
      local bx, by, bw = gx + 5, gy + 70, 166
      H.box(bx, by, bw, 12, H.WHITE)
      H.label_box(bx + 10, by, bw - 20, 12, trim(shown(track, d, ap)), 3, H.INK)
      chevs(bx, by, bw)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, bw, 12) then
        local mx = H.mouse.x / (H.u(10000) / 10000)
        local nk = (mx < bx + bw / 2) and (k - 1) % (DC_ALG + 1) or (k + 1) % (DC_ALG + 1)
        H.late_click(track, d, ap, nk / DC_ALG, "algorithm")
      end
    end
    toggle(track, d, P["Output clicks only"], gx + 5, gy + 88, 166, "Output clicks only", nil, "output clicks only")
    H.late_flush()
    d.st_view = { gy = gy, dc_x = gx }
  end








  local function step_box(track, d, p, bx, by, bw, what, pre, fmt, n)
    if not p then return end
    local ok, st = r.TrackFX_GetParameterStepSizes(track, d.fx, p)
    local N = n and n - 1 or ((ok and st and st > 0) and math.floor(1 / st + 0.5) or 1)
    local k = math.floor(gv(track, d, p) * N + 0.5)
    H.box(bx, by, bw, 12, H.WHITE)
    H.label_box(bx + 10, by, bw - 20, 12, (pre and pre .. " " or "") .. (fmt and fmt(k) or trim(shown(track, d, p))), 3, H.INK)
    chevs(bx, by, bw)
    if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, bw, 12) then
      local mx = H.mouse.x / (H.u(10000) / 10000)
      local nk = (mx < bx + bw / 2) and (k - 1) % (N + 1) or (k + 1) % (N + 1)
      H.late_click(track, d, p, nk / N, what)
    end
  end
  local function eb_ms(sv) sv = trim(sv); return sv:match("^[%d%.]+$") and sv .. " ms" or sv end
  local function draw_eb(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx1 = x0 + 8
    local gx2, gx3 = gx1 + 170 + 6, gx1 + 170 + 6 + 88 + 6

    local mp = P["Echo1Mode"]
    local em = mp and math.floor(gv(track, d, mp) * 4 + 0.5) or 1
    ds_group(track, d, P, gx1, gy, 170, "ECHO", nil,
      { { 0, 0, "Mix", "Mix", " %" }, { 1, 0, em == 0 and "Echo1Time" or "Echo1Note", "Echo", em == 0 and eb_ms or trim },
        { 2, 0, "Feedback", "Feedback" }, { 0, 1, "LowCut", "Low Cut" }, { 1, 1, "HighCut", "High Cut" } },
      function(g, gy_)
        for i, nm in ipairs({ "Time", "Note", "Dot", "Trip" }) do

          local H = H0
          local by = gy_ + 8 + (i - 1) * (WK == 1 and 16 or 19.5)
          FL.pin(g + 130, g + 164, by, by + 12)
          H.box(g + 130, by, 34, 12, em == i - 1 and H.ONC or H.WHITE)
          H.label_box(g + 130, by, 34, 12, nm, 3, H.INK)
          if mp and H.mouse.pressed and not H.busy() and H.hit_rect(g + 130, by, 34, 12) then
            H.late_click(track, d, mp, (i - 1) / 4, "echo " .. nm:lower())
          end
        end
        toggle(track, d, P["PrimeNumbers"], g + 130, gy_ + 88, 34, "Prime", nil, "prime numbers")
      end)

    ds_group(track, d, P, gx2, gy, 88, "GROOVE", nil, { { 0, 0, "Groove", "Groove", trim }, { 1, 0, "Feel", "Feel", trim } },
      function(g, gy_)
        H.text(g + 44, "MODE", 3, H.INK, gy_ + 66, "c")
        step_box(track, d, P["Mode"], g + 5, gy_ + 78, 78, "mode")
      end)

    ds_group(track, d, P, gx3, gy, 128, "OUT", nil,
      { { 0, 0, "Saturation", "Saturation", " dB" }, { 1, 0, "InputGain", "Input", " dB" }, { 2, 0, "OutputGain", "Output", " dB" } },
      function(g, gy_)
        H.text(g + 64, "STYLE", 3, H.INK, gy_ + 66, "c")
        step_box(track, d, P["Style"], g + 5, gy_ + 78, 118, "style")
      end)
    H.late_flush()
    d.st_view = { gy = gy, eb_x = { echo = gx1, groove = gx2, out = gx3 } }
  end





  local function draw_pex(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx1 = x0 + 8
    local gx2, gx3 = gx1 + 170 + 6, gx1 + 170 + 6 + 88 + 6
    local msp = P["Mid / Side"]
    local ms = msp and math.floor(gv(track, d, msp) * 2 + 0.5) or 0
    local sfx = ({ "", " mid", " side" })[ms + 1]
    local function n(nm) return nm .. sfx end
    ds_group(track, d, P, gx1, gy, 170, "HIGH" .. ({ "", " (MID)", " (SIDE)" })[ms + 1], nil,
      { { 0, 0, n("Hi boost"), "Boost", trim }, { 1, 0, n("Hi bandwidth"), "BW", trim }, { 2, 0, n("Hi frequency"), "Freq", trim },
        { 3, 0, n("Hi attenuation"), "Atten", trim }, { 3, 1, n("Hi atten. freq."), "Atten Sel", trim } })
    ds_group(track, d, P, gx2, gy, 88, "LOW", nil,
      { { 0, 0, n("Low boost"), "Boost", trim }, { 1, 0, n("Low attenuation"), "Atten", trim }, { 0, 1, n("Low frequency"), "Freq", trim } })
    ds_group(track, d, P, gx3, gy, 88, "OUT", nil, { { 0, 0, n("Pad"), "Pad", trim } },
      function(g, gy_)
        toggle(track, d, P["EQ In"], g + 46, gy_ + 26, 38, "EQ In", nil, "eq in")
        toggle(track, d, P["Analog"], g + 46, gy_ + 42, 38, "Analog", nil, "analog")
        H.text(g + 44, "M/S", 3, H.INK, gy_ + 66, "c")
        step_box(track, d, msp, g + 5, gy_ + 78, 78, "mid / side")
      end)
    H.late_flush()
    d.st_view = { gy = gy, pex_x = { high = gx1, low = gx2, out = gx3 } }
  end





  local function draw_x7(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx1 = x0 + 8
    local gx2, gx3 = gx1 + 170 + 6, gx1 + 170 + 6 + 88 + 6
    ds_group(track, d, P, gx1, gy, 170, "", nil,
      { { 0, 0, "Input", "Input", trim }, { 1, 0, "Output", "Output", trim }, { 2, 0, "Mix", "Mix", trim } },
      function(g, gy_)

        local bp = P["Bypass"]
        local on = bp and gv(track, d, bp) < 0.5
        pbox(g + 4, gy_ + 4, on)
        if bp and H.mouse.pressed and not H.busy() and H.hit_rect(g + 4, gy_ + 4, 12, 12) then
          H.late_click(track, d, bp, on and 1 or 0, on and "comp off" or "comp on")
        end
        H.text(g + 20, "COMP", 3, on and 0x3a4a5a or 0xa9b6c2, gy_ + 9)
        step_box(track, d, P["Attack"], g + 5, gy_ + 66, 78, "attack", "Atk")
        step_box(track, d, P["Release"], g + 87, gy_ + 66, 78, "release", "Rel")
        step_box(track, d, P["Ratio"], g + 5, gy_ + 86, 78, "ratio", "Ratio")
        step_box(track, d, P["SC High Pass Filter"], g + 87, gy_ + 86, 78, "sc hpf", "SC HPF")
      end)
    ds_group(track, d, P, gx2, gy, 88, "CONT", "Continuous ON",
      { { 0, 0, "Continuous Attack", "Attack", trim }, { 1, 0, "Continuous Release", "Release", trim } })
    ds_group(track, d, P, gx3, gy, 88, "LINK", "Link ON", { { 0, 0, "Stereo Link", "Link", trim } },
      function(g, gy_) toggle(track, d, P["Analog ON"], g + 5, gy_ + 78, 78, "Analog", nil, "analog") end)
    H.late_flush()
    d.st_view = { gy = gy, x7_x = { comp = gx1, cont = gx2, link = gx3 } }
  end






  local function draw_g4(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local x0_ = x0 + 8
    local x = x0_ + 26
    local mt = meters_read(track, d)
    local W = { 88, 170, 128, 170, 128 }
    local gx = { x }
    for i = 2, #W do gx[i] = gx[i - 1] + W[i - 1] + 6 end
    local xe = gx[#W] + W[#W]
    dsmeter(x0_, gy + 4, gy + 96, mt.il, mt.ir, "IN", d.guid .. "g4in")
    dsmeter(xe + 6, gy + 4, gy + 96, mt.ol, mt.orr, "OUT", d.guid .. "g4out")
    local function boxes(list, y)
      for _, b in ipairs(list) do toggle(track, d, P[b[1]], b[2], y, b[3], b[4], b[6], b[5]) end
    end
    ds_group(track, d, P, gx[1], gy, W[1], "FILTER", nil,
      { { 0, 0, "HPF Frequency", "HPF", fsc_hz }, { 1, 0, "LPF Frequency", "LPF", fsc_hz } },
      function(g, gy_) boxes({ { "HPF On/Off", g + 5, 38, "HPF", "hpf" }, { "LPF On/Off", g + 45, 38, "LPF", "lpf" } }, gy_ + 78) end)
    ds_group(track, d, P, gx[2], gy, W[2], "COMP", "Dyn On/Off",
      { { 0, 0, "LC Ratio", "Ratio" }, { 1, 0, "LC Threshold", "Thresh", fsc_db }, { 2, 0, "LC Release", "Release", fsc_s },
        { 3, 0, "LC Mix", "Mix", " %" } },
      function(g, gy_) boxes({ { "LC Attack", g + 5, 78, "Fast Attack", "comp fast attack" }, { "LC Link", g + 88, 77, "Link", "comp link" } }, gy_ + 78) end)
    ds_group(track, d, P, gx[3], gy, W[3], "EXPAND", nil,
      { { 0, 0, "GE Range", "Range", fsc_db }, { 1, 0, "GE Threshold", "Thresh", fsc_db }, { 2, 0, "GE Release", "Release", fsc_s } },
      function(g, gy_) boxes({ { "GE Mode", g + 5, 57, "Gate", "gate", "Expander" }, { "GE Attack", g + 66, 57, "Fast", "expander fast attack" } }, gy_ + 78) end)
    ds_group(track, d, P, gx[4], gy, W[4], "EQ", "EQ On/Off",
      { { 0, 0, "EQ High Gain", "HF", fsc_db }, { 1, 0, "EQ High Mid Gain", "HMF", fsc_db }, { 2, 0, "EQ Low Mid Gain", "LMF", fsc_db },
        { 3, 0, "EQ Low Gain", "LF", fsc_db }, { 0, 1, "EQ High Frequency", "Freq", fsc_hz }, { 1, 1, "EQ High Mid Frequency", "Freq", fsc_hz },
        { 2, 1, "EQ Low Mid Frequency", "Freq", fsc_hz }, { 3, 1, "EQ Low Frequency", "Freq", fsc_hz } },

      function(g, gy_) boxes({ { "EQ Type", g + 118, 46, "G Type", "eq type", "E Type" } }, gy_ + 4) end)
    ds_group(track, d, P, gx[5], gy, W[5], "OUT", nil,
      { { 0, 0, "In Gain", "In", fsc_db }, { 1, 0, "THD", "THD", fsc_db }, { 2, 0, "Out Gain", "Out", fsc_db } },
      function(g, gy_)
        boxes({ { "Phase", g + 5, 38, "Phase", "phase" }, { "Mute", g + 47, 34, "Mute", "mute" } }, gy_ + 78)
        meters_switch(track, d, mt, g + 85, gy_ + 78, 38)
      end)
    H.late_flush()
    d.st_view = { gy = gy, g4_x = { filter = gx[1], comp = gx[2], exp = gx[3], eq = gx[4], out = gx[5] } }
    d.g4_meters = mt
  end





  local function draw_lmc(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local x0_ = x0 + 8
    local x = x0_ + 26
    local mt = meters_read(track, d)
    local W = { 48, 88, 88, 88, 88 }
    local gx = { x }
    for i = 2, #W do gx[i] = gx[i - 1] + W[i - 1] + 6 end
    local xe = gx[#W] + W[#W]
    dsmeter(x0_, gy + 4, gy + 96, mt.il, mt.ir, "IN", d.guid .. "lmcin")
    dsmeter(xe + 6, gy + 4, gy + 96, mt.ol, mt.orr, "OUT", d.guid .. "lmcout")
    local function boxes(list, y)
      for _, b in ipairs(list) do toggle(track, d, P[b[1]], b[2], y, b[3], b[4], b[6], b[5]) end
    end

    ds_group(track, d, P, gx[1], gy, W[1], "INPUT", nil, { { 0, 0, "Input Gain", "Gain", " dB" } },
      function(g, gy_)
        local bp = P["Bypass"]
        if not bp then return end
        local on = gv(track, d, bp) < 0.5
        H.box(g + 5, gy_ + 78, 38, 12, on and H.ONC or H.WHITE); H.label_box(g + 5, gy_ + 78, 38, 12, "In", 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(g + 5, gy_ + 78, 38, 12) then
          H.late_click(track, d, bp, on and 1 or 0, on and "out" or "in")
        end
      end, 24)
    ds_group(track, d, P, gx[2], gy, W[2], "FILTERS", "EQ In",
      { { 0, 0, "High-pass Filter", "HPF", " Hz" }, { 1, 0, "Low-pass Filter", "LPF", " kHz" } })
    ds_group(track, d, P, gx[3], gy, W[3], "AMOUNT", nil, { { 0.5, 0, "Amount", "Amount", " %" } },
      function(g, gy_)
        boxes({ { "EXT Sidechain", g + 5, 38, "S/C Ext", "sidechain ext" }, { "Sidechain Listen", g + 45, 38, "Listen", "sidechain listen" } }, gy_ + 78)


        local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
        local okg, grs = r.TrackFX_GetNamedConfigParm(track, d.fx, "GainReduction_dB")
        local gr = fall(d.guid .. "lmcgr", math.abs(tonumber(okg and grs) or 0))
        local bx, y0b, y1b = g + 79, gy_ + 20, gy_ + 66
        M.block(bx, bx + 4, y0b, y1b + 9)
        r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx), oy + u(WY(y0b)), ox + u(bx + 4), oy + u(WY(y1b)), col(0x2b3440), u(1))
        local f = math.max(0, math.min(1, gr / 24))
        if f > 0 then r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx), oy + u(WY(y0b)), ox + u(bx + 4), oy + u(WY(WI(y0b, y1b, f))), col(0xe0a030), u(1)) end
        H.text(bx + 2, "GR", 3, 0x8a9bab, y1b + 5, "c")
        d.lmc_gr = gr
      end)
    ds_group(track, d, P, gx[4], gy, W[4], "ROUTING", nil, { { 0.5, 0, "Dry/Wet Mix", "Mix", " %" } },
      function(g, gy_) boxes({ { "Scoop", g + 5, 38, "Scoop", "scoop" }, { "Split", g + 45, 38, "Split", "split" } }, gy_ + 78) end)
    ds_group(track, d, P, gx[5], gy, W[5], "OUTPUT", nil, { { 0.5, 0, "Output Gain", "Gain", " dB" } },
      function(g, gy_)
        boxes({ { "Auto Make-up Gain", g + 5, 38, "Auto", "auto make-up" } }, gy_ + 78)
        meters_switch(track, d, mt, g + 45, gy_ + 78, 38)
      end)
    H.late_flush()
    d.st_view = { gy = gy, lmc_x = { input = gx[1], filters = gx[2], amount = gx[3], routing = gx[4], output = gx[5] } }
    d.lmc_meters = mt
  end








  local function cc_v(sv) return tonumber(trim(sv)) end
  local function cc_r(x) return math.floor(x + 0.5) end
  local function cc_gain(sv)
    local v = cc_v(sv); if not v then return trim(sv) end
    if v <= 0 then return "-inf dB" end
    local db = cc_r(20 * math.log(v, 10))
    return (db > 0 and "+" or "") .. db .. " dB"
  end


  local function cc_lin(a, b, fmt)
    return function(sv, v) v = v or cc_v(sv); if not v then return trim(sv) end; return (fmt or "%d"):format(fmt and a * v + b or cc_r(a * v + b)) .. " dB" end
  end
  local cc_thr, cc_vol, cc_bal = cc_lin(96, -96), cc_lin(48, -36), cc_lin(36, -18, "%.1f")
  local function cc_pct(sv, v) v = v or cc_v(sv); if not v then return trim(sv) end; return cc_r(v * 100) .. " %" end
  local function cc_int(unit) return function(sv) local v = cc_v(sv); if not v then return trim(sv) end; return cc_r(v) .. (unit or "") end end
  local function cc_hz1(sv) local v = cc_v(sv); if not v then return trim(sv) end; return ("%.1f Hz"):format(v) end
  local function draw_cc(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local W = { 212, 170, 88, 128, 88, 88 }
    local gx = { x0 + 8 }
    for i = 2, #W do gx[i] = gx[i - 1] + W[i - 1] + 6 end
    local function k(c, rw, nm, lb, f) return { c, rw, nm, lb, f } end
    ds_group(track, d, P, gx[1], gy, W[1], "DAC", "DAC : Active",
      { k(0, 0, "DAC : Pre Gain", "Pre", cc_gain), k(1, 0, "DAC : Post Gain", "Post", cc_gain), k(2, 0, "DAC : Bits", "Bits", cc_int()),
        k(3, 0, "DAC : Extra", "D.Bits", cc_int()), k(4, 0, "DAC : Resample", "Resample", cc_int(" Hz")),
        k(0, 1, "DAC : RC Filter", "RC Filter", cc_int(" Hz")), k(1, 1, "DAC : Monotonicity", "Mono", cc_pct), k(2, 1, "DAC : A/C Coupling", "AC", cc_hz1) },
      function(g, gy_)
        step_box(track, d, P["DAC : Encoding"], g + 128, gy_ + 66, 78, "encoding")
        toggle(track, d, P["DAC : RC Bypass"], g + 128, gy_ + 84, 78, "RC Bypass", nil, "rc bypass")
      end)
    ds_group(track, d, P, gx[2], gy, W[2], "COMP", "Compressor : Active",
      { k(0, 0, "Compressor : Threshold", "Thresh", cc_thr), k(1, 0, "Compressor : Ratio", "Ratio", cc_pct), k(2, 0, "Compressor : Attack", "Attack", cc_pct),
        k(3, 0, "Compressor : Release", "Release", cc_pct), k(0, 1, "Compressor : Volume", "Volume", cc_vol), k(1, 1, "Compressor : RMS", "RMS", cc_pct),
        k(2, 1, "Compressor : Parallel", "Parallel", cc_pct), k(3, 1, "Compressor : Band Balance", "Balance", cc_bal) })
    ds_group(track, d, P, gx[3], gy, W[3], "GATE", nil,
      { k(0, 0, "Gate In : Threshold", "In", cc_thr), k(1, 0, "Gate Out : Threshold", "Out", cc_thr), k(0, 1, "Gate In : Ratio", "In Ratio", cc_pct),
        k(1, 1, "Gate Out : Ratio", "Out Ratio", cc_pct) },
      function(g, gy_)
        toggle(track, d, P["Gate In : Active"], g + 40, gy_ + 4, 20, "In", nil, "gate in")
        toggle(track, d, P["Gate Out : Active"], g + 62, gy_ + 4, 22, "Out", nil, "gate out")
      end)
    ds_group(track, d, P, gx[4], gy, W[4], "SPC DELAY", "SPC Delay : Active",
      { k(0, 0, "SPC Delay : Wet", "Wet", cc_pct), k(1, 0, "SPC Delay : Feedback", "Feedback", cc_pct), k(2, 0, "SPC Delay : Time", "Time", cc_int()),
        k(0, 1, "SPC Delay : Dry", "Dry", cc_pct) })
    ds_group(track, d, P, gx[5], gy, W[5], "NOISE", "BG Noise : Active",
      { k(0, 0, "BG Noise : Pitch", "Pitch", cc_int(" ct")), k(1, 0, "BG Noise : Level", "Level", cc_gain) })
    ds_group(track, d, P, gx[6], gy, W[6], "CABINET", "Cabinet : Active",
      { k(0, 0, "Cabinet : Dry", "Dry", cc_gain), k(1, 0, "Cabinet : Wet", "Wet", cc_gain) })
    H.late_flush()
    d.st_view = { gy = gy, cc_x = gx }
  end





  local function draw_u76(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local x0_ = x0 + 8
    local x = x0_ + 26
    local mt = meters_read(track, d)
    local W = { 128, 88, 88 }
    local gx = { x }
    for i = 2, #W do gx[i] = gx[i - 1] + W[i - 1] + 6 end
    local xe = gx[#W] + W[#W]
    dsmeter(x0_, gy + 4, gy + 96, mt.il, mt.ir, "IN", d.guid .. "u76in")
    dsmeter(xe + 6, gy + 4, gy + 96, mt.ol, mt.orr, "OUT", d.guid .. "u76out")
    ds_group(track, d, P, gx[1], gy, W[1], "1176", "Power",
      { { 0, 0, "Input", "Input", trim }, { 1, 0, "Output", "Output", trim } },
      function(g, gy_) meters_switch(track, d, mt, g + 85, gy_ + 78, 38) end)
    ds_group(track, d, P, gx[2], gy, W[2], "TIME", nil,
      { { 0, 0, "Attack", "Attack", trim }, { 1, 0, "Release", "Release", trim } })
    ds_group(track, d, P, gx[3], gy, W[3], "RATIO", nil, {},
      function(g, gy_)
        step_box(track, d, P["Ratio"], g + 5, gy_ + 30, 78, "ratio")
        step_box(track, d, P["Meter"], g + 5, gy_ + 78, 78, "meter", "VU")

      end)
    H.late_flush()
    d.st_view = { gy = gy, u76_x = gx }
    d.u76_meters = mt
  end





  local function des_f(fmt, unit) return function(sv) local v = tonumber(trim(sv)); return v and (fmt:format(v) .. (unit or "")) or trim(sv) end end
  local function draw_des(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local spec = P["Algorithm"] and gv(track, d, P["Algorithm"]) > 0.5
    H.cell(gx, gy, 234, 107)
    H.text(gx + 9, "DE-ESS", 3, 0x3a4a5a, gy + 9)
    knob(track, d, P["Threshold"], "Threshold", gx + 30, gy + 40, 7.5, nil, des_f("%.1f", " dB"))
    knob(track, d, P["Cutoff freq"], "Cutoff", gx + 88, gy + 40, 7.5, nil, des_f("%.0f", " Hz"))

    M.pale_name = { Shaping = not spec, Tilt = not spec }
    knob(track, d, P["Spectral shaping"], "Shaping", gx + 146, gy + 40, 7.5, nil, des_f("%.0f", " %"))
    knob(track, d, P["Spectral tilt"], "Tilt", gx + 204, gy + 40, 7.5, nil, des_f("%.0f"))
    M.pale_name = nil
    toggle(track, d, P["Algorithm"], gx + 5, gy + 70, 110, "Spectral", "Classic", "spectral")
    toggle(track, d, P["Speed"], gx + 119, gy + 70, 110, "Slow", "Fast", "slow")
    toggle(track, d, P["Absolute Mode"], gx + 5, gy + 88, 110, "Absolute", nil, "absolute")
    toggle(track, d, P["Output ess only"], gx + 119, gy + 88, 110, "Output ess only", nil, "output ess only")
    H.late_flush()
    d.st_view = { gy = gy, des_x = gx }
  end





  local function draw_sdn(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local W = { 48, 88, 170, 48 }
    local gx = { x0 + 8 }
    for i = 2, #W do gx[i] = gx[i - 1] + W[i - 1] + 6 end
    ds_group(track, d, P, gx[1], gy, W[1], "IN", nil, { { 0, 0, "Input Gain", "Gain", des_f("%.1f", " dB") } }, nil, 24)
    ds_group(track, d, P, gx[2], gy, W[2], "ADAPTIVE", "Adaptive learning", { { 0.5, 0, "Adaptive learning time", "Learn Time", des_f("%.1f", " s") } })

    local ok_, st = r.TrackFX_GetParameterStepSizes(track, d.fx, P["Quality"] or 0)
    M.pale_name = { Smoothing = P["Quality"] and math.floor(gv(track, d, P["Quality"]) * ((ok_ and st and st > 0) and math.floor(1 / st + 0.5) or 3) + 0.5) == 0 }
    ds_group(track, d, P, gx[3], gy, W[3], "DE-NOISE", nil,
      { { 0, 0, "Linked threshold (dB)", "Threshold", des_f("%.1f") }, { 1, 0, "Linked reduction (dB)", "Reduction", des_f("%.1f") },
        { 2, 0, "Artifact control", "Artifact", des_f("%.1f") }, { 3, 0, "Smoothing", "Smoothing", des_f("%.1f") } },
      function(g, gy_)
        M.pale_name = nil

        step_box(track, d, P["Quality"], g + 5, gy_ + 66, 78, "quality", "Quality", function(k) return ({ "A", "B", "C", "D" })[k + 1] or "?" end)
        toggle(track, d, P["Enable reduction curve"], g + 87, gy_ + 66, 78, "Curve", nil, "reduction curve")
        toggle(track, d, P["Output noise only"], g + 5, gy_ + 86, 160, "Output noise only", nil, "output noise only")
      end)
    ds_group(track, d, P, gx[4], gy, W[4], "OUT", nil, { { 0, 0, "Output Gain", "Gain", des_f("%.1f", " dB") } }, nil, 24)
    H.late_flush()
    d.st_view = { gy = gy, sdn_x = gx }
  end




  local function draw_afb(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8

    ds_group(track, d, P, gx, gy, 160, "", nil,
      { { 0.5, 0, "Mix", "Mix", " %" }, { 1.5, 0, "Feedback", "Feedback", " %" } },
      function(g, gy_)
        local bp = P["Bypass"]
        local on = bp and gv(track, d, bp) < 0.5
        pbox(g + 4, gy_ + 4, on)
        if bp and H.mouse.pressed and not H.busy() and H.hit_rect(g + 4, gy_ + 4, 12, 12) then
          H.late_click(track, d, bp, on and 1 or 0, on and "off" or "on")
        end
        H.text(g + 20, "FEEDBACK", 3, on and 0x3a4a5a or 0xa9b6c2, gy_ + 9)
        step_box(track, d, P["Tolerance"], g + 5, gy_ + 78, 150, "tolerance", "Tolerance")
      end, 38)
    H.late_flush()
    d.st_view = { gy = gy, afb_x = gx }
  end








  local VDN_F = { 78, 210, 560, 1500, 3500, 10000 }
  local VDS = {}
  local function vdn_graph(track, d, P, gx, gy, gw, gh)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local Zs = u(10000) / 10000
    H.cell(gx, gy, gw, gh)
    H.text(gx + 9, "THRESHOLD", 3, 0x3a4a5a, gy + 9)
    local L, R, T, B = ox + u(gx + 30) + 1, ox + u(gx + gw - 8), oy + u(WY(gy + 20)), oy + u(WY(gy + gh - 14))
    local function X_of(f) return L + (R - L) * math.log(f / 50) / math.log(400) end
    local function Y_of(db) return T + (B - T) * (-30 - db) / 90 end
    for _, db in ipairs({ -40, -60, -80, -100, -120 }) do
      local Y = math.floor(Y_of(db)) + 0.5
      r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(0xe6ecf1), 1)
      H0.text(gx + 27, tostring(db), 3, 0x8a9bab, (Y - oy) / Zs, "r")
    end
    for _, t in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do
      local X = math.floor(X_of(t[1])) + 0.5
      r.ImGui_DrawList_AddLine(dl, X, T, X, B, col(0xe6ecf1), 1)
      H.text((X - ox) / Zs, t[2], 3, 0x8a9bab, gy + gh - 7, "c")
    end
    local pts = {}
    for i = 1, 6 do
      local p = P["Threshold " .. i]
      local v = p and gv(track, d, p) or 0.5556
      pts[i] = { X_of(VDN_F[i]), Y_of(-120 + 90 * v), p, v }
    end

    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
    r.ImGui_DrawList_AddLine(dl, L, pts[1][2], pts[1][1], pts[1][2], col(0x1f6f8f), 1.5 * H.LNp())
    for i = 1, 5 do r.ImGui_DrawList_AddLine(dl, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2], col(0x1f6f8f), 1.5 * H.LNp()) end
    r.ImGui_DrawList_AddLine(dl, pts[6][1], pts[6][2], R, pts[6][2], col(0x1f6f8f), 1.5 * H.LNp())
    r.ImGui_DrawList_PopClipRect(dl)
    local st = VDS[d.guid] or {}
    VDS[d.guid] = st
    for i = 1, 6 do

      local X, Y = math.floor(pts[i][1] + 0.5), math.floor(pts[i][2] + 0.5)
      local hot = st.drag and st.drag.i == i
      r.ImGui_DrawList_AddCircleFilled(dl, X, Y, u(5), col(hot and 0xd8e8f2 or 0xffffff), 0)
      r.ImGui_DrawList_AddCircle(dl, X, Y, u(5), col(0x1f6f8f), 0, 1.2 * H.LNp())


      H.text((X - ox) / Zs + 0.5, tostring(i), 3, 0x1f6f8f, (Y - oy - 1) / Zs, "c")
    end

    if H.mouse.pressed and not H.busy() and not st.drag then
      local mx, my = ox + H.mouse.x, oy + H.mouse.y
      for i = 1, 6 do
        if pts[i][3] and math.abs(mx - pts[i][1]) <= u(6) and math.abs(my - pts[i][2]) <= u(6) then
          st.drag = { i = i, y = H.mouse.y, v = pts[i][4] }; H.mouse.pressed = false; break
        end
      end
    end
    if st.drag then
      local p = pts[st.drag.i][3]
      if H.mouse.down then

        local dv = -(H.mouse.y - st.drag.y) / (B - T)
        H.set(track, d.fx, p, math.max(0, math.min(1, st.drag.v + dv)))
      else
        r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " threshold " .. st.drag.i, 2); st.drag = nil
      end
    end
    d.vdn_pts = pts
    d.vdn_at = {}
    for i = 1, 6 do d.vdn_at[i] = { pts[i][1] - ox, pts[i][2] - oy } end
  end
  local function draw_vdn(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    vdn_graph(track, d, P, x0 + 8, gy, 200, 107)




    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local W = { 48, 128, 48 }
    local gx = { x0 + 8 + 206 }
    for i = 2, #W do gx[i] = gx[i - 1] + W[i - 1] + 6 end
    ds_group(track, d, P, gx[1], gy, W[1], "IN", nil, { { 0, (21 - up) / 44, "Input Gain", "Gain", des_f("%.1f", " dB") } }, nil, 24)
    ds_group(track, d, P, gx[2], gy, W[2], "DE-NOISE", nil,
      { { 0, (-1 - up) / 44, "Master threshold", "Threshold", des_f("%.1f") }, { 0, (43 - up) / 44, "Reduction", "Reduction", des_f("%.1f") } },
      function(g, gy_)
        toggle(track, d, P["Adaptive Mode"], g + 45, gy_ + 34, 78, "Adaptive", nil, "adaptive")
        toggle(track, d, P["Optimize for"], g + 45, gy_ + 54, 78, "Music", "Dialogue", "music")
        toggle(track, d, P["Filter type"], g + 45, gy_ + 74, 78, "Gentle", "Surgical", "gentle")
      end)
    ds_group(track, d, P, gx[3], gy, W[3], "OUT", nil, { { 0, (21 - up) / 44, "Output Gain", "Gain", des_f("%.1f", " dB") } }, nil, 24)
    H.late_flush()
    d.st_view = { gy = gy, vdn_x = gx }
  end




  local function draw_dpl(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    ds_group(track, d, P, gx, gy, 136, "", nil,
      { { 0, -1 / 44 - up / 44, "Sensitivity", "Sensitivity", des_f("%.1f") },
        { 0, (43 - up) / 44, "Strength", "Strength", des_f("%.1f") },
        { 64 / 42, (43 - up) / 44, "Frequency limit [Hz]", "Frequency", des_f("%.0f", " Hz") } },
      function(g, gy_)
        local bp = P["Bypass"]
        local on = bp and gv(track, d, bp) < 0.5
        pbox(g + 4, gy_ + 4, on)
        if bp and H.mouse.pressed and not H.busy() and H.hit_rect(g + 4, gy_ + 4, 12, 12) then
          H.late_click(track, d, bp, on and 1 or 0, on and "off" or "on")
        end
        H.text(g + 20, "DE-PLOSIVE", 3, on and 0x3a4a5a or 0xa9b6c2, gy_ + 9)
      end, 36)
    H.late_flush()
    d.st_view = { gy = gy, dpl_x = gx }
  end









  local RTN = {}
  RTN.B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  function RTN.dec(s)
    local t, n, bits = {}, 0, 0
    for ch in s:gmatch("[%w%+/]") do
      n = n * 64 + (RTN.B64:find(ch, 1, true) - 1); bits = bits + 6
      if bits >= 8 then bits = bits - 8; t[#t + 1] = string.char((n >> bits) & 255); n = n & ((1 << bits) - 1) end
    end
    return table.concat(t)
  end
  function RTN.enc(b)
    local t = {}
    for k = 1, #b, 3 do
      local a, c, e = b:byte(k, k + 2)
      local n = (a << 16) | ((c or 0) << 8) | (e or 0)
      for q = 0, 3 do
        if q <= 1 or (q == 2 and c) or (q == 3 and e) then
          local v = (n >> (18 - 6 * q)) & 63; t[#t + 1] = RTN.B64:sub(v + 1, v + 1)
        else t[#t + 1] = "=" end
      end
    end
    return table.concat(t)
  end
  function RTN.midi_on(track, fx)
    local ok, c = r.TrackFX_GetNamedConfigParm(track, fx, "vst_chunk")
    if not ok or #c < 12 then return false end
    local b = RTN.dec(c:sub(1, 12))
    return #b >= 8 and b:byte(5) ~= 0
  end
  function RTN.set_midi(track, fx, on)
    local ok, c = r.TrackFX_GetNamedConfigParm(track, fx, "vst_chunk")
    if not ok then return end
    local b = RTN.dec(c)
    if #b < 8 then return end
    b = b:sub(1, 4) .. string.char(on and 1 or 0) .. b:sub(6)
    r.TrackFX_SetNamedConfigParm(track, fx, "vst_chunk", RTN.enc(b))
  end
  RTN.NAMES = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
  local function draw_rtn(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    ds_group(track, d, P, gx, gy, 136, "", nil,
      { { 0, (23 - up) / 44, "Wet", "Wet", des_f("%.0f", "%") } },
      function(g, gy_)
        local bp = P["Bypass"]
        local on = bp and gv(track, d, bp) < 0.5
        pbox(g + 4, gy_ + 4, on)
        if bp and H.mouse.pressed and not H.busy() and H.hit_rect(g + 4, gy_ + 4, 12, 12) then
          H.late_click(track, d, bp, on and 1 or 0, on and "off" or "on")
        end
        H.text(g + 20, "REATUNE", 3, on and 0x3a4a5a or 0xa9b6c2, gy_ + 9)
        toggle(track, d, P["Delta"], g + 62, gy_ + 45, 58, "Delta", nil, "delta")
        H.box(g + 62, gy_ + 65, 58, 12, H.WHITE); H.label_box(g + 62, gy_ + 65, 58, 12, "Window", 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(g + 62, gy_ + 65, 58, 12) then
          r.TrackFX_Show(track, d.fx, 3); H.mouse.pressed = false
        end
      end, 28)

    local nx, NW = gx + 142, 92
    H.cell(nx, gy, NW, 107)
    H.text(nx + 9, "NOTE", 3, 0x3a4a5a, gy + 9)

    RTN.cache = RTN.cache or {}
    local ch = RTN.cache[d.guid]
    if not ch or r.time_precise() - ch.t > 0.5 then ch = { t = r.time_precise(), v = RTN.midi_on(track, d.fx) }; RTN.cache[d.guid] = ch end
    local mon = ch.v
    local non = mon and d.note_fx ~= nil
    local note, held = -1, false
    if non then note = math.floor(r.TrackFX_GetParam(track, d.note_fx, 0) + 0.5); held = r.TrackFX_GetParam(track, d.note_fx, 1) > 0.5 end
    local s_ = note >= 0 and (RTN.NAMES[note % 12 + 1] .. (note // 12 - 1)) or "-"
    H.big_text(nx + NW / 2, s_, 26, (non and held) and 0x3a4a5a or 0xa9b6c2, gy + 47.5)
    H.box(nx + 8, gy + 85, NW - 16, 12, non and H.ONC or H.WHITE); H.label_box(nx + 8, gy + 85, NW - 16, 12, "Detect", 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(nx + 8, gy + 85, NW - 16, 12) and (non or d.note_fx or FXRACK_alone(track, d)) then
      r.Undo_BeginBlock2(0)
      if non then
        if d.note_fx then r.TrackFX_Delete(track, d.note_fx) end
        RTN.set_midi(track, d.fx, false)
      else
        RTN.set_midi(track, d.fx, true)
        if not d.note_fx then H.add_note(track, d.fx + 1) end
      end
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " note " .. (non and "off" or "on"), -1); H.mouse.pressed = false
      RTN.cache[d.guid] = nil
    end
    H.late_flush()
    d.st_view = { gy = gy, rtn_x = gx, rtn_note = { on = non, note = note, held = held, midi = mon } }
  end








  local D13 = { view = {}, PATHS = { "LR", "C", "S" }, VNAMES = { LR = "View L-R", C = "View Mid", S = "View Side" },
    BANDS = { "LF", "LMF", "MF", "HMF", "HF" } }
  local function draw_d13(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0, r1 = (-1 - up) / 44, (43 - up) / 44
    local S36 = 36 / 42
    local gx = x0 + 8
    local pv = D13.view[d.guid] or "LR"

    ds_group(track, d, P, gx, gy, 186, "", nil,
      { { 0, r0, "In Gain", "In", des_f("%.1f", " dB") }, { S36, r0, "Out Gain", "Out", des_f("%.1f", " dB") },
        { 2 * S36, r0, "Global Band Trim", "Trim", des_f("%.1f", " dB") },
        { 0, r1, "Detection", "Detect", des_f("%.0f", "%") }, { S36, r1, "Channel Link", "Link", des_f("%.0f", "%") },
        { 2 * S36, r1, "Weighting", "Weight", des_f("%.0f", "%") } },
      function(g, gy_)
        local bp = P["Bypass"]
        local on = bp and gv(track, d, bp) < 0.5
        pbox(g + 4, gy_ + 4, on)
        if bp and H.mouse.pressed and not H.busy() and H.hit_rect(g + 4, gy_ + 4, 12, 12) then
          H.late_click(track, d, bp, on and 1 or 0, on and "off" or "on")
        end
        H.text(g + 20, "DYNONE", 3, on and 0x3a4a5a or 0xa9b6c2, gy_ + 9)
        toggle(track, d, P["Parallel Mode"], g + 112, gy_ + 34, 64, "Parallel", nil, "parallel")
        toggle(track, d, P["Auto Gain"], g + 112, gy_ + 54, 64, "Auto Gain", nil, "auto gain")
        H.box(g + 112, gy_ + 74, 64, 12, H.WHITE); H.label_box(g + 112, gy_ + 74, 64, 12, D13.VNAMES[pv], 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(g + 112, gy_ + 74, 64, 12) then
          local i = 1; for k, v in ipairs(D13.PATHS) do if v == pv then i = k end end
          D13.view[d.guid] = D13.PATHS[i % 3 + 1]; H.mouse.pressed = false
        end
      end, 22)

    for b, bn in ipairs(D13.BANDS) do
      local bx = gx + 192 + (b - 1) * 158
      local pre = pv .. " " .. bn .. " "
      ds_group(track, d, P, bx, gy, 152, bn, nil,
        { { 0.5 * S36, r0, pre .. "Volume", "Volume", des_f("%.1f", " dB") },
          { 1.5 * S36, r0, pre .. "Threshold", "Thresh", des_f("%.1f", " dB") },
          { 2.5 * S36, r0, pre .. "Ratio", "Ratio", des_f("%.2f", ":1") },
          { 0, r1, pre .. "Attack Min", "Atk Min", des_f("%.0f", " ms") }, { S36, r1, pre .. "Attack Max", "Atk Max", des_f("%.0f", " ms") },
          { 2 * S36, r1, pre .. "Release Min", "Rel Min", des_f("%.0f", " ms") }, { 3 * S36, r1, pre .. "Release Max", "Rel Max", des_f("%.0f", " ms") } },
        nil, 22)
    end
    H.late_flush()
    d.st_view = { gy = gy, d13_x = gx, d13_view = pv }
  end




  local function mel_st(sv)
    local v = tonumber(trim(sv))
    if not v then return trim(sv) end

    local t = ("%.2f"):format(v):gsub("%.?0+$", "")
    return (v > 0 and "+" or "") .. t .. " st"
  end
  local function draw_mel(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0 = (11 - up) / 44
    ds_group(track, d, P, gx, gy, 128, "", nil,
      { { 0, r0, "Pitch", "Pitch", mel_st }, { 1, r0, "Formant", "Formant", mel_st }, { 2, r0, "Volume", "Volume" } },
      function(g, gy_)
        local bp = P["Bypass"]
        local on = bp and gv(track, d, bp) < 0.5
        pbox(g + 4, gy_ + 4, on)
        if bp and H.mouse.pressed and not H.busy() and H.hit_rect(g + 4, gy_ + 4, 12, 12) then
          H.late_click(track, d, bp, on and 1 or 0, on and "off" or "on")
        end
        H.text(g + 20, "MELODYNE", 3, on and 0x3a4a5a or 0xa9b6c2, gy_ + 9)
        H.box(g + 30, gy_ + 80 - up, 68, 12, H.WHITE); H.label_box(g + 30, gy_ + 80 - up, 68, 12, "Window", 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(g + 30, gy_ + 80 - up, 68, 12) then
          r.TrackFX_Show(track, d.fx, 3); H.mouse.pressed = false
        end
      end)
    H.late_flush()
    d.st_view = { gy = gy, mel_x = gx }
  end





  local function rx_dim(track, d, P, pname)
    local bp = pname and P[pname] or (not pname and (P["Global bypass"] or P["Bypass"]))
    return bp and gv(track, d, bp) > 0.5 or false
  end

  local function rx_power(track, d, P, g, gy_, title, pname, what, on1)
    local bp = pname and P[pname] or (not pname and (P["Global bypass"] or P["Bypass"]))
    local on = bp and ((gv(track, d, bp) < 0.5) ~= (on1 and true or false))
    pbox(g + 4, gy_ + 4, on)
    if bp and H.mouse.pressed and not H.busy() and H.hit_rect(g + 4, gy_ + 4, 12, 12) then
      local nv = on and 1 or 0
      if on1 then nv = 1 - nv end
      H.late_click(track, d, bp, nv, (what and what .. " " or "") .. (on and "off" or "on"))
    end
    H.text(g + 20, title, 3, on and 0x3a4a5a or 0xa9b6c2, gy_ + 9)
  end


  local function draw_mdc(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0 = (11 - up) / 44
    ds_group(track, d, P, gx, gy, 164, "", nil,
      { { 0, r0, "Sensitivity", "Sensitivity", des_f("%.1f") }, { 72 / 42, r0, "Frequency skew", "Skew", des_f("%.1f") } },
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "MOUTH DE-CLICK")
        toggle(track, d, P["Output clicks only"], g + 22, gy_ + 80 - up, 120, "Output clicks only", nil, "output clicks only")
      end, 46)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, mdc_x = gx }
  end


  local function rx_pair(track, d, p, x, y, w, l0, l1, what0, what1)
    if not p then return end
    local one = gv(track, d, p) > 0.5
    local hw = (w - 4) / 2
    H.box(x, y, hw, 12, one and H.WHITE or H.ONC); H.label_box(x, y, hw, 12, l0, 3, H.INK)
    H.box(x + hw + 4, y, hw, 12, one and H.ONC or H.WHITE); H.label_box(x + hw + 4, y, hw, 12, l1, 3, H.INK)
    if H.mouse.pressed and not H.busy() then
      if one and H.hit_rect(x, y, hw, 12) then H.late_click(track, d, p, 0, what0)
      elseif not one and H.hit_rect(x + hw + 4, y, hw, 12) then H.late_click(track, d, p, 1, what1) end
    end
  end


  local function draw_brc(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0 = (11 - up) / 44
    local tgt = P["Algorithm"] and gv(track, d, P["Algorithm"]) > 0.5
    ds_group(track, d, P, gx, gy, 164, "", nil,
      { { 0, r0, "Gain", tgt and "Target" or "Gain", des_f("%.1f", " dB") }, { 72 / 42, r0, "Sensitivity", "Sensitivity", des_f("%.0f") } },
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "BREATH CONTROL")
        rx_pair(track, d, P["Algorithm"], g + 22, gy_ + 80 - up, 120, "Gain", "Target", "gain", "target")
      end, 46)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, brc_x = gx }
  end



  local function draw_drv(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0, r1 = (-1 - up) / 44, (43 - up) / 44


    local rk = (11 - up) / 44
    ds_group(track, d, P, gx, gy, 146, "", nil,
      { { 0, rk, "Reduction", "Reduction", des_f("%.1f") }, { 50 / 42, rk, "Artifact smoothing", "Smoothing", des_f("%.1f") } },
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "DE-REVERB")
        toggle(track, d, P["Enhance dry signal"], g + 6, gy_ + 80 - up, 64, "Enhance dry", nil, "enhance dry signal")
        toggle(track, d, P["Output reverb only"], g + 76, gy_ + 80 - up, 64, "Reverb only", nil, "output reverb only")
      end, 48)
    ds_group(track, d, P, gx + 152, gy, 170, "REVERB PROFILE", nil,
      { { 0, r0, "Band strength low", "Low", des_f("%.1f") }, { 1, r0, "Band strength low-mid", "Low-mid", des_f("%.1f") },
        { 2, r0, "Band strength high-mid", "High-mid", des_f("%.1f") }, { 3, r0, "Band strength high", "High", des_f("%.1f") },
        { 1.5, r1, "Tail length", "Tail", des_f("%.2f", " s") } })
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, drv_x = gx }
  end






  local DHUM_HZ = { function(v) return math.log((14 + 22036 * v) / 14) / math.log(22050 / 14) end,
    function(t) return (14 * (22050 / 14) ^ t - 14) / 22036 end }
  local function draw_dhum(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    ds_group(track, d, P, gx, gy, 128, "", nil, {},
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "DE-HUM")


        toggle(track, d, P["Enable learning"], g + 6, gy_ + 35, 56, "Learn", nil, "learning")
        toggle(track, d, P["Enable adaptive learning"], g + 66, gy_ + 35, 56, "Adaptive", nil, "adaptive learning")
        rx_pair(track, d, P["Hum mode"], g + 6, gy_ + 55, 116, "Static", "Dynamic", "static", "dynamic")
        toggle(track, d, P["Output hum only"], g + 6, gy_ + 75, 116, "Output hum only", nil, "output hum only")
      end)
    local dyn = P["Hum mode"] and gv(track, d, P["Hum mode"]) > 0.5
    local hz = function(sv) local v = tonumber(trim(sv)); return v and (v >= 1000 and ("%.1f kHz"):format(v / 1000) or ("%.0f Hz"):format(v)) or trim(sv) end
    if dyn then
      ds_group(track, d, P, gx + 134, gy, 128, "DYNAMIC", nil,
        { { 0, (21 - up) / 44, "Dynamic sensitivity", "Sensitivity", des_f("%.1f") }, { 1, (21 - up) / 44, "Dynamic bands", "Bands", des_f("%.0f") },
          { 2, (21 - up) / 44, "Dynamic Q", "Q", des_f("%.0f") } }, nil, 27)
    else
      ds_group(track, d, P, gx + 134, gy, 128, "STATIC", nil,
        { { 0, (10 - up) / 44, "Notch frequency", "Freq", hz, nil, DHUM_HZ }, { 1, (10 - up) / 44, "Filter Q", "Q", des_f("%.0f") },
          { 2, (10 - up) / 44, "Number of harmonics", "Harm.", des_f("%.0f") } },
        function(g, gy_) step_box(track, d, P["Base frequency"], g + 14, gy_ + 79 - up, 100, "base frequency", "Base") end, 23)
    end
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, dhum_x = gx, dhum_dyn = dyn }
  end




  local function draw_dclp(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0, r1, rm = (-1 - up) / 44, (43 - up) / 44, (21 - up) / 44
    local asym = P["Enable Asymmetric"] and gv(track, d, P["Enable Asymmetric"]) > 0.5
    ds_group(track, d, P, gx, gy, 48, "IN", nil, { { 0, rm, "Input Gain", "Gain", des_f("%.1f", " dB") } }, nil, 24)


    local rk = (11 - up) / 44
    local kn = asym and { { 0, rk, "Positive threshold", "+Thresh", des_f("%.1f", " dB") }, { 45 / 42, rk, "Negative threshold", "-Thresh", des_f("%.1f", " dB") },
        { 90 / 42, rk, "Makeup gain", "Makeup", des_f("%.1f", " dB") } }
      or { { 0, rk, "Clipping threshold", "Threshold", des_f("%.1f", " dB") }, { 50 / 42, rk, "Makeup gain", "Makeup", des_f("%.1f", " dB") } }
    ds_group(track, d, P, gx + 54, gy, 190, "", nil, kn,
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "DE-CLIP")
        step_box(track, d, P["Quality"], g + 7, gy_ + 80 - up, 56, "quality")
        toggle(track, d, P["Post-limiter"], g + 67, gy_ + 80 - up, 56, "Post-limiter", nil, "post-limiter")
        toggle(track, d, P["Enable Asymmetric"], g + 127, gy_ + 80 - up, 56, "Asymmetric", nil, "asymmetric")
      end, asym and 50 or 70)
    ds_group(track, d, P, gx + 250, gy, 48, "OUT", nil, { { 0, rm, "Output Gain", "Gain", des_f("%.1f", " dB") } }, nil, 24)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, dclp_x = gx, dclp_asym = asym }
  end


  local function draw_dcr(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0 = (11 - up) / 44
    ds_group(track, d, P, gx, gy, 164, "", nil,
      { { 0, r0, "Strength", "Strength", des_f("%.1f") }, { 72 / 42, r0, "Amplitude skew", "Skew", des_f("%.1f") } },
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "DE-CRACKLE")
        step_box(track, d, P["Quality"], g + 7, gy_ + 80 - up, 60, "quality")
        toggle(track, d, P["Output crackle only"], g + 71, gy_ + 80 - up, 86, "Crackle only", nil, "output crackle only")
      end, 46)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, dcr_x = gx }
  end






  local function draw_gdn(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0, rm = (11 - up) / 44, (23 - up) / 44
    KD = rx_dim(track, d, P, "AMP: Bypass")
    ds_group(track, d, P, gx, gy, 104, "", nil,
      { { 0, rm, P["AMP: Sensitivity"] and "AMP: Sensitivity" or "AMP: Sensitivity ", "Sensitivity", des_f("%.1f") }, { 50 / 42, rm, "AMP: Resolution", "Resolution", des_f("%.0f") } },
      function(g, gy_) rx_power(track, d, P, g, gy_, "AMP", "AMP: Bypass", "amp") end, 27)
    KD = rx_dim(track, d, P, "SQUEAK: Bypass")
    ds_group(track, d, P, gx + 110, gy, 116, "", nil,
      { { 0, r0, "SQUEAK: Sensitivity", "Sensitivity", des_f("%.1f") }, { 50 / 42, r0, "SQUEAK: Reduction", "Reduction", des_f("%.1f") } },
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "SQUEAK", "SQUEAK: Bypass", "squeak")
        toggle(track, d, P["SQUEAK: Output squeaks only"], g + 8, gy_ + 80 - up, 100, "Squeaks only", nil, "output squeaks only")
      end, 33)
    KD = rx_dim(track, d, P, "PICK: Bypass")
    ds_group(track, d, P, gx + 232, gy, 150, "", nil,
      { { 0, r0, "PICK: Sensitivity", "Sensitivity", des_f("%.1f") }, { 48 / 42, r0, "PICK: Reduction", "Reduction", des_f("%.1f") },
        { 96 / 42, r0, "PICK: Attack", "Attack", des_f("%.1f", " ms") } },
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "PICK", "PICK: Bypass", "pick")
        toggle(track, d, P["PICK: Output picks only"], g + 25, gy_ + 80 - up, 100, "Picks only", nil, "output picks only")
      end, 30)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, gdn_x = gx }
  end




  local function draw_dis(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0, r1, rm = (-1 - up) / 44, (43 - up) / 44, (23 - up) / 44
    local db = des_f("%.1f", " dB")
    ds_group(track, d, P, gx, gy, 190, "", nil,
      { { 0, rm, "Dialogue Gain", "Voice", db }, { 44 / 42, rm, "Reverb Gain", "Reverb", db }, { 88 / 42, rm, "Noise Gain", "Noise", db },
        { 132 / 42, rm, "Sensitivity", "Sensitivity", des_f("%.1f") } },
      function(g, gy_) rx_power(track, d, P, g, gy_, "DIALOGUE ISOLATE") end, 27.5)
    ds_group(track, d, P, gx + 196, gy, 100, "BANDS", nil,
      { { 0, r0, "Band 1 Amount", "Band 1", des_f("%.0f", " %") }, { 44 / 42, r0, "Band 2 Amount", "Band 2", des_f("%.0f", " %") },
        { 0, r1, "Band 3 Amount", "Band 3", des_f("%.0f", " %") }, { 44 / 42, r1, "Band 4 Amount", "Band 4", des_f("%.0f", " %") } }, nil, 28)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, dis_x = gx }
  end



  local function draw_lrad(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0 = (11 - up) / 44
    ds_group(track, d, P, gx, gy, 164, "", nil,
      { { 0, r0, "Heat", "Heat", des_f("%.1f", " dB") }, { 72 / 42, r0, "Mix", "Mix", des_f("%.0f", " %") } },
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "LITTLE RADIATOR")
        toggle(track, d, P["Noise"], g + 7, gy_ + 80 - up, 73, "Noise", nil, "noise")
        toggle(track, d, P["Bias"], g + 84, gy_ + 80 - up, 73, "Bias", nil, "bias")
      end, 46)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, lrad_x = gx }
  end





  local function draw_rc20(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0, r1, rm = (-1 - up) / 44, (43 - up) / 44, (23 - up) / 44
    local t = function(sv) return trim(sv) end
    ds_group(track, d, P, gx, gy, 190, "", nil,
      { { 0, rm, "Magnitude", "Magnitude", t }, { 44 / 42, rm, "MASTER In Gain", "Input", t }, { 88 / 42, rm, "MASTER Compress", "Compress", t },
        { 132 / 42, rm, "MASTER Out Gain", "Output", t } },
      function(g, gy_) rx_power(track, d, P, g, gy_, "RC-20") end, 31.5)
    local c = 44 / 42
    ds_group(track, d, P, gx + 196, gy, 176, "AMOUNT", nil,
      { { 0, r0, "NOISE Amount", "Noise", t }, { c, r0, "WOBBLE Amount", "Wobble", t }, { 2 * c, r0, "DISTORT Amount", "Distort", t },
        { 3 * c, r0, "DIGITAL Amount", "Digital", t }, { 0.5 * c, r1, "SPACE Amount", "Space", t }, { 1.5 * c, r1, "LOSS Amount", "Loss", t },
        { 2.5 * c, r1, "ECHO Amount", "Echo", t } }, nil, 24)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, rc20_x = gx }
  end




  local function draw_lossy(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0 = (11 - up) / 44
    local t = function(sv) return trim(sv) end
    local off = P["Master On/Off"] and gv(track, d, P["Master On/Off"]) < 0.5
    KD = off
    ds_group(track, d, P, gx, gy, 190, "", nil,
      { { 0, r0, "Loss Amount", "Amount", t }, { 44 / 42, r0, "Loss Speed", "Speed", t }, { 88 / 42, r0, "Loss Gain", "Gain", t },
        { 132 / 42, r0, "Master Mix", "Mix", t } },
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "LOSS", "Master On/Off", nil, true)
        step_box(track, d, P["Loss Mode"], g + 20, gy_ + 80 - up, 150, "loss mode")
      end, 29)
    ds_group(track, d, P, gx + 196, gy, 150, "FILTER", nil,
      { { 0, r0, "Low Cut Freq", "Low cut", t }, { 44 / 42, r0, "High Cut Freq", "High cut", t }, { 88 / 42, r0, "Filter Slope", "Slope", t } },
      function(g, gy_) rx_pair(track, d, P["Filter Mode"], g + 25, gy_ + 80 - up, 100, "Norm.", "Invert", "filter normal", "filter invert") end, 27.5)
    ds_group(track, d, P, gx + 352, gy, 116, "VERB", nil,
      { { 0, r0, "Verb Amount", "Amount", t }, { 50 / 42, r0, "Verb Decay", "Decay", t } },
      function(g, gy_) rx_pair(track, d, P["Verb Position"], g + 8, gy_ + 80 - up, 100, "Pre", "Post", "verb pre", "verb post") end, 33)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, lossy_x = gx }
  end






  local function draw_nfo(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0, r1, rk = (-1 - up) / 44, (43 - up) / 44, (11 - up) / 44
    local pct = function(sv) local v = tonumber(trim(sv)); return v and ("%.0f %%"):format(v) or trim(sv) end
    local db = function(sv) local v = tonumber(trim(sv)); return v and ("%.1f dB"):format(v) or trim(sv) end
    local hz = function(sv) local v = tonumber(trim(sv)); return v and (v >= 1000 and ("%.1f kHz"):format(v / 1000) or ("%.0f Hz"):format(v)) or trim(sv) end
    local ms = function(sv) local v = tonumber(trim(sv)); return v and (v >= 100 and ("%.0f ms"):format(v) or ("%.1f ms"):format(v)) or trim(sv) end
    local edb = P["Morph Edit"] and gv(track, d, P["Morph Edit"]) > 0.5

    local function ab(nm) return (edb and P[nm .. " B"]) and (nm .. " B") or nm end
    local sync = P["Morph LFO Sync"] and gv(track, d, P["Morph LFO Sync"]) > 0.5
    KD = P["Active"] and gv(track, d, P["Active"]) < 0.5 or false



    local GS = {
      { "obl", 170, "", { { 0, rk, "Obliterate", "Obliterate", pct }, { 46 / 42, rk, "Desecration", "Desecrate", pct }, { 92 / 42, rk, "Divination", "Divination", pct } },
        function(g, gy_)
          rx_power(track, d, P, g, gy_, "OBLITERATION", "Active", nil, true)
          step_box(track, d, P["Algorithm"], g + 6, gy_ + 80 - up, 78, "algorithm")
          step_box(track, d, P["Desecration Type"], g + 86, gy_ + 80 - up, 78, "desecration type")
        end, 39, nil },
      { "curve", 100, "CURVE", { { 0, r0, ab("Frequency"), "Freq", hz }, { 44 / 42, r0, ab("Resonance"), "Reso", pct }, { 22 / 42, r1, "Norm", "Norm", des_f("%.1f") } },
        nil, 30, "CURVE" },
      { "f1", 100, "FILTER 1", { { 0, r0, ab("Frequency 1"), "Freq", hz }, { 44 / 42, r0, ab("Resonance 1"), "Reso", des_f("%.2f") },
        { 0, r1, "Filter Amount 1", "Amount", pct }, { 44 / 42, r1, "Filter Shape 1", "Shape", pct } }, nil, 30, "FILT 1" },
      { "f2", 100, "FILTER 2", { { 0, r0, ab("Frequency 2"), "Freq", hz }, { 44 / 42, r0, ab("Resonance 2"), "Reso", des_f("%.2f") },
        { 0, r1, "Filter Amount 2", "Amount", pct }, { 44 / 42, r1, "Filter Shape 2", "Shape", pct } }, nil, 30, "FILT 2" },
      { "div", 100, "DIVINATION", { { 0, r0, ab("Divination Frequency"), "Freq", hz }, { 44 / 42, r0, ab("Divination Resonance"), "Reso", pct },
        { 22 / 42, r1, "Divination Decay", "Decay", pct } }, nil, 28, "DIVINE" },
      { "morph", 116, "MORPH", { { 0, rk, "Morph", "Morph", pct } },
        function(g, gy_) rx_pair(track, d, P["Morph Edit"], g + 8, gy_ + 80 - up, 100, "Edit A", "Edit B", "edit a", "edit b") end, 58, "MORPH" },
      { "lfo", 150, "LFO", { { 0, rk, "Morph LFO Depth", "Depth", pct },
        { 44 / 42, rk, sync and "Morph LFO Rate" or "Morph LFO Frequency", "Rate", sync and trim or des_f("%.2f", " Hz") },
        { 88 / 42, rk, "Morph LFO Phase", "Phase", des_f("%.0f") } },
        function(g, gy_)
          step_box(track, d, P["Morph LFO Shape"], g + 7, gy_ + 80 - up, 86, "lfo shape")
          toggle(track, d, P["Morph LFO Sync"], g + 97, gy_ + 80 - up, 46, "Sync", nil, "lfo sync")
        end, 31, "LFO" },
      { "env", 190, "ENV", { { 0, rk, "Morph Env Depth", "Depth", pct }, { 44 / 42, rk, "Morph Env Sensitivity", "Sens", db },
        { 88 / 42, rk, "Morph Env Attack", "Attack", ms }, { 132 / 42, rk, "Morph Env Release", "Release", ms } },
        function(g, gy_) toggle(track, d, P["Morph Env Sidechain"], g + 70, gy_ + 80 - up, 50, "SC", nil, "env sidechain") end, 29, "ENV" },
      { "io", 100, "I/O", { { 0, r0, "Input Level", "Input", db }, { 44 / 42, r0, "Output Level", "Output", db }, { 22 / 42, r1, "Mix", "Mix", pct } },
        nil, 29, "I/O" },
    }
    local gxs = {}
    local gx = x0 + 8
    for _, g in ipairs(GS) do
      gxs[g[1]] = gx
      if g[7] and sf_is(d, g[1]) then
        ds_strip(track, d, P, gx, gy, g[7], nil, g[1])
        gx = gx + 20 + 6
      else
        ds_group(track, d, P, gx, gy, g[2], g[3], nil, g[4], g[5], g[6])
        if g[7] then ds_fold_mark(d, gx, gy, g[2], g[1]) end
        gx = gx + g[2] + 6
      end
    end
    KD = false
    H.late_flush()
    d.nfo_gx = gxs
    d.st_view = { gy = gy, nfo_x = x0 + 8, nfo_edb = edb }
  end











  local DSP = {}
  local NOTE = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
  local function draw_disp(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local rm = (25 - up) / 44
    local pf = P["Frequency"]
    ds_group(track, d, P, gx, gy, 330, "DISPERSER", nil,
      { { 0, rm, "Amount", "Amount", function(sv) return trim(sv) end }, { 283 / 42, rm, "Pinch", "Pinch", des_f("%.2f") } },
      function(g, gy_)
        local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
        local Zs = u(10000) / 10000
        local Lu, Ru, Tu, Bu = g + 56, g + 278, gy_ + 20, gy_ + 100
        local L, R, T, B = ox + u(Lu), ox + u(Ru), oy + u(WY(Tu)), oy + u(WY(Bu))
        r.ImGui_DrawList_AddRectFilled(dl, L, T, R, B, col(0xffffff))
        r.ImGui_DrawList_AddRect(dl, L, T, R, B, col(0xcfd8e0), 0, 0, H.LNp())

        for k = 1, 9 do
          local X = math.floor(L + (R - L) * k * math.log(2) / math.log(1000)) + 0.5
          r.ImGui_DrawList_AddLine(dl, X, T + 1, X, B - 1, col(0xe6ecf1), 1)
        end
        local v = pf and gv(track, d, pf) or 0.271
        local f0 = 20 * 1000 ^ v
        local q = tonumber(trim(shown(track, d, P["Pinch"]))) or 0.5
        local nst = tonumber(trim(shown(track, d, P["Amount"]))) or 16

        local function gd(w) local w2 = w * w; return (2 / q) * (1 + w2) / ((1 - w2) ^ 2 + w2 / (q * q)) end
        local top = 0
        for k = 0, 400 do top = math.max(top, gd(10 ^ (-2 + 4 * k / 400))) end
        top = math.max(top, gd(1))
        local base, full = B - (B - T) * 5 / 65, (B - T) * 59 / 65
        local ht = nst > 0 and full * math.min(1, 0.1695 * nst ^ 0.481) or 0
        local pts = {}
        for i = 0, 120 do
          local x = L + (R - L) * i / 120
          local f = 20 * 1000 ^ (i / 120)
          pts[#pts + 1] = x; pts[#pts + 1] = base - ht * gd(f / f0) / top
        end
        H.curve(dl, pts, col(KD and 0xa9b6c2 or 0xd8566e), 1.5 * H.LNp())
        local X = math.floor(L + (R - L) * v) + 0.5
        r.ImGui_DrawList_AddLine(dl, X, T + 1, X, B - 1, col(0x3a4a5a), H.LNp())
        local hz = f0 >= 1000 and ("%.2f kHz"):format(f0 / 1000) or ("%.0f Hz"):format(f0)
        local n = math.floor(69 + 12 * math.log(f0 / 440, 2) + 0.5)
        local xu = (X - ox) / Zs

        local right = xu < Ru - 44
        local al = (not right) and "r" or nil
        H.text(xu + (right and 4 or -4), hz, 3, 0x3a4a5a, Tu + 7, al)
        H.text(xu + (right and 4 or -4), NOTE[n % 12 + 1] .. tostring(n // 12 - 1), 3, 0x3a4a5a, Bu - 7, al)

        local st = DSP[d.guid] or {}
        DSP[d.guid] = st
        if pf and H.mouse.pressed and not H.busy() and not st.drag and H.hit_rect(Lu, Tu, Ru - Lu, Bu - Tu) then
          st.drag = { x = H.mouse.x, v = v }; H.mouse.pressed = false
        end
        if st.drag then
          if H.mouse.down then
            local nv = st.drag.v + (H.mouse.x - st.drag.x) / (R - L)
            H.set(track, d.fx, pf, math.max(0, math.min(1, nv)))
          else
            r.Undo_BeginBlock2(0); H.set(track, d.fx, pf, gv(track, d, pf)); r.TrackFX_EndParamEdit(track, d.fx, pf)
            r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " frequency", 2); st.drag = nil
          end
        end
        d.disp_graph = { L = Lu, R = Ru, line = xu }
      end, 26)
    H.late_flush()
    d.st_view = { gy = gy, disp_x = gx }
  end







  local NG5_HZ = { function(v) return math.log((20 + 19980 * v) / 20) / math.log(1000) end,
    function(t) return (20 * 1000 ^ t - 20) / 19980 end }










  local NGH = {}
  local NG5_LB = { 1, 1 }
  local NG5_S = { { 0, 0 }, { -3, .073 }, { -6, .146 }, { -9, .220 }, { -12, .285 }, { -18, .393 }, { -24, .488 },
    { -30, .569 }, { -36, .642 }, { -48, .751 }, { -60, .835 }, { -80, .932 }, { -100, 1 } }
  local function ng5_frac(db)
    if db >= 0 then return 0 end
    for i = 2, #NG5_S do
      local a, b = NG5_S[i - 1], NG5_S[i]
      if db >= b[1] then return a[2] + (b[2] - a[2]) * (a[1] - db) / (a[1] - b[1]) end
    end
    return 1
  end
  local function ng5_db(fr)
    if fr <= 0 then return 0 end
    for i = 2, #NG5_S do
      local a, b = NG5_S[i - 1], NG5_S[i]
      if fr <= b[2] then return a[1] + (b[1] - a[1]) * (fr - a[2]) / (b[2] - a[2]) end
    end
    return -100
  end
  local function ng5_graph(track, d, P, gx, gy, gw, gh)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local Zs = u(10000) / 10000
    H.cell(gx, gy, gw, gh)
    H.text(gx + 9, "LEVEL", 3, 0x3a4a5a, gy + 9)
    local mt = meters_read(track, d)
    meters_switch(track, d, mt, gx + gw - 46, gy + 4, 40)
    local L, R, T, B = ox + u(gx + 30) + 1, ox + u(gx + gw - 16), oy + u(WY(gy + 20)), oy + u(WY(gy + gh - 8))
    local function Y_of(db) return T + (B - T) * ng5_frac(db) end
    local function db_at(Y) return ng5_db((Y - T) / (B - T)) end
    for _, db in ipairs({ 0, -6, -12, -18, -24, -36, -60 }) do
      local Y = math.floor(Y_of(db)) + 0.5
      r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(0xe6ecf1), 1)
      H0.text(gx + 27, tostring(db), 3, 0x8a9bab, (Y - oy) / Zs, "r")
    end
    local h = NGH[d.guid] or { n = 0, seen = {}, inmap = {} }
    NGH[d.guid] = h
    local on_m = mt.pre and mt.post and r.TrackFX_GetNumParams(track, mt.post) >= 17
    local function new_slices(m, f)
      local c = math.floor((r.TrackFX_GetParam(track, m, 13)) + 0.5)
      local last = h.seen[m] or c
      h.seen[m] = c
      local n = math.min(8, (c - last) % 1000000)
      for j = n - 1, 0, -1 do f(c - 1 - j, (r.TrackFX_GetParam(track, m, 5 + (c - 1 - j) % 8))) end
    end
    if on_m then
      new_slices(mt.pre, function(k, v) h.inmap[k] = v end)
      new_slices(mt.post, function(k, v)


        if h.n > 0 and (k <= h[h.n][1] or k > h[h.n][1] + 400) then for i = h.n, 1, -1 do h[i] = nil end; h.n = 0 end
        local vi = h.inmap[k] or v
        h.n = h.n + 1; h[h.n] = { k, vi, math.max(0, vi - v) }; h.inmap[k] = nil
        if h.n > 600 then table.remove(h, 1); h.n = h.n - 1 end
      end)
      for k in pairs(h.inmap) do if h.n > 0 and k < h[h.n][1] - 50 then h.inmap[k] = nil end end
    end
    local bp = P["G1 B1 Bypass"]
    local off = bp and gv(track, d, bp) > 0.5
    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
    if on_m and h.n > 0 then
      local top, dx = h[h.n][1], (R - L) / 600

      local pxx
      for k = 1, h.n do
        local x1 = R - (top - h[k][1]) * dx
        local x0_ = (pxx and x1 > pxx and x1 - pxx <= 5 * dx) and pxx or x1 - dx
        if x1 >= L then r.ImGui_DrawList_AddRectFilled(dl, x0_, Y_of(h[k][2]), x1 + 0.5, B, col(0xc4ced7)) end
        pxx = x1
      end

      local px, py
      for k = 1, h.n do
        local x1 = R - (top - h[k][1]) * dx
        local y1 = Y_of(-h[k][3])
        if px and x1 >= L then r.ImGui_DrawList_AddLine(dl, px, py, x1, y1, col(off and 0xa9b6c2 or 0xe0602a), 1.5 * H.LNp()) end
        px, py = x1, y1
      end
    elseif not on_m then
      h.n, h.seen, h.inmap = 0, {}, {}
      H.text((L + R) / 2 / Zs - ox / Zs, "Meters off", 3, 0xa9b6c2, (T + B) / 2 / Zs - oy / Zs, "c")
    end

    local po, pc = P["G1 B1 Open"], P["G1 B1 Close"]
    local open = po and (-130 + 130 * gv(track, d, po)) or -80
    local close = pc and (30 * gv(track, d, pc)) or 0
    local lc = off and 0xa9b6c2 or 0x3a4a5a
    local Yo, Yc = math.floor(Y_of(open)) + 0.5, math.floor(Y_of(open - close)) + 0.5
    r.ImGui_DrawList_AddLine(dl, L, Yo, R, Yo, col(lc), 1.5 * H.LNp())
    r.ImGui_DrawList_AddLine(dl, L, Yc, R, Yc, col(lc), 1.5 * H.LNp())
    r.ImGui_DrawList_PopClipRect(dl)



    NG5_LB = Zs < 1.25 and { 0, 2 } or { 1, 1 }
    local function pill(cxu, Y, name, wu)
      local cyu = (Y - oy) / Zs
      local x0p, x1p = ox + u(cxu - wu / 2), ox + u(cxu + wu / 2)

      r.ImGui_DrawList_AddRectFilled(dl, x0p, oy + u(cyu - 5), x1p, oy + u(cyu + 5) + NG5_LB[1], col(0xffffff), u(5))
      r.ImGui_DrawList_AddRect(dl, x0p, oy + u(cyu - 5), x1p, oy + u(cyu + 5) + NG5_LB[1], col(lc), u(5), 0, H.LNp())

      H.text(cxu, name, 3, lc, cyu - NG5_LB[2] / Zs, "c")
    end
    local function tagv(Y, s_, right)
      local cyu = (Y - oy) / Zs
      local wu = 34
      local x0t = right and (R - ox) / Zs - wu or (L - ox) / Zs
      r.ImGui_DrawList_AddRectFilled(dl, ox + u(x0t), oy + u(cyu - 4.5), ox + u(x0t + wu), oy + u(cyu + 4.5) + NG5_LB[1], col(lc), u(1.5))
      H.text(x0t + wu / 2, s_, 3, 0xffffff, cyu - NG5_LB[2] / Zs, "c")
    end
    local Lu, Ru = (L - ox) / Zs, (R - ox) / Zs
    if close < 0.05 then
      pill(Lu + (Ru - Lu) * 0.5, Yo, "Open / close", 56); tagv(Yo, ("%.1f dB"):format(open), false)
    else
      pill(Lu + (Ru - Lu) * 0.43, Yo, "Open", 28); pill(Lu + (Ru - Lu) * 0.62, Yc, "Close", 32)
      tagv(Yo, ("%.1f dB"):format(open), false); tagv(Yc, ("%.1f dB"):format(open - close), true)
    end

    local gr = 0
    for k = math.max(1, h.n - 3), h.n do gr = math.max(gr, h[k] and h[k][3] or 0) end
    gr = fall(d.guid .. "ng5gr", gr)
    local bx0, bx1 = ox + u(gx + gw - 12), ox + u(gx + gw - 7)
    r.ImGui_DrawList_AddRectFilled(dl, bx0, T, bx1, B, col(0xe6ecf1))
    if on_m and gr > 0 then r.ImGui_DrawList_AddRectFilled(dl, bx0, T, bx1, Y_of(-gr), col(off and 0xa9b6c2 or 0xe0602a)) end
    local st = VDS[d.guid] or {}
    VDS[d.guid] = st
    if H.mouse.pressed and not H.busy() and not st.drag then
      local mx, my = ox + H.mouse.x, oy + H.mouse.y
      if mx >= L and mx <= R then


        local dc = (pc and close > 0.05) and math.abs(my - Yc) or 1e9
        local do_ = po and math.abs(my - Yo) or 1e9
        if dc <= u(4) and dc < do_ then st.drag = { k = "close", y = H.mouse.y, Y = Yc }
        elseif do_ <= u(4) then st.drag = { k = "open", y = H.mouse.y, Y = Yo } end
        if st.drag then H.mouse.pressed = false end
      end
    end
    if st.drag then
      if H.mouse.down then

        local db = db_at(st.drag.Y + (H.mouse.y - st.drag.y))
        if st.drag.k == "open" then H.set(track, d.fx, po, math.max(0, math.min(1, (db + 130) / 130)))
        else H.set(track, d.fx, pc, math.max(0, math.min(1, (open - db) / 30))) end
      else


        local p = st.drag.k == "open" and po or pc
        r.Undo_BeginBlock2(0); H.set(track, d.fx, p, gv(track, d, p)); r.TrackFX_EndParamEdit(track, d.fx, p)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. st.drag.k, 2); st.drag = nil
      end
    end
    d.ng5_lines = { open = Yo - oy, close = Yc - oy, L = L - ox, R = R - ox, n = h.n, meters = on_m and true or false,
      gr = gr, hist = h }
  end
  local function draw_ng5(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    ng5_graph(track, d, P, x0 + 8, gy, 200, 107)
    local W = { 48, 170, 88, 88 }
    local gx = { x0 + 8 + 206 }
    for i = 2, 4 do gx[i] = gx[i - 1] + W[i - 1] + 6 end
    local r0, r1, rm = (-1 - up) / 44, (43 - up) / 44, (21 - up) / 44
    ds_group(track, d, P, gx[1], gy, W[1], "IN", nil, { { 0, rm, "Global Input Gain", "Gain", des_f("%.1f", " dB") } }, nil, 24)
    ds_group(track, d, P, gx[2], gy, W[2], "", nil,
      { { 0, r0, "G1 B1 Ratio", "Ratio", des_f("%.1f", ":1") }, { 1, r0, "G1 B1 Attack", "Attack", des_f("%.1f", " ms") },
        { 2, r0, "G1 B1 Hold", "Hold", des_f("%.2f", " s") }, { 3, r0, "G1 B1 Release", "Release", des_f("%.0f", " ms") },
        { 1, r1, "G1 B1 Open", "Open", des_f("%.1f", " dB") }, { 2, r1, "G1 B1 Close", "Close", des_f("%.1f", " dB") } },
      function(g, gy_)
        local bp = P["G1 B1 Bypass"]
        local on = bp and gv(track, d, bp) < 0.5
        pbox(g + 4, gy_ + 4, on)
        if bp and H.mouse.pressed and not H.busy() and H.hit_rect(g + 4, gy_ + 4, 12, 12) then
          H.late_click(track, d, bp, on and 1 or 0, on and "gate off" or "gate on")
        end
        H.text(g + 20, "GATE", 3, on and 0x3a4a5a or 0xa9b6c2, gy_ + 9)
      end)
    ds_group(track, d, P, gx[3], gy, W[3], "SIDECHAIN", nil,
      { { 0, r0, "G1 SC Filter HP Freq", "HP", hz, nil, NG5_HZ }, { 1, r0, "G1 SC Filter HP Q", "Q", des_f("%.2f") },
        { 0, r1, "G1 SC Filter LP Freq", "LP", hz, nil, NG5_HZ }, { 1, r1, "G1 SC Filter LP Q", "Q", des_f("%.2f") } })
    ds_group(track, d, P, gx[4], gy, W[4], "OUT", nil,
      { { 0, rm, "Global Output Gain", "Gain", des_f("%.1f", " dB") }, { 1, rm, "G1 Global Mix", "Mix", des_f("%.0f", " %") } })
    H.late_flush()
    d.st_view = { gy = gy, ng5_x = gx }
  end







  local function row_step(track, d, P, pname, label, g, y, what)
    H.text(g + 9, label:upper(), 3, KD and KDC or H.INK, y + 6)
    step_box(track, d, P[pname], g + 76, y, 81, what)
  end

  local function aux_toggle(track, d, what, add)
    if not d.aux_fx and not FXRACK_alone(track, d) then H.mouse.pressed = false; return end
    r.Undo_BeginBlock2(0)
    if d.aux_fx then
      r.TrackFX_Delete(track, d.aux_fx)
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what .. " off", -1)
    else
      local f = add(-1000 - (d.fx + 1))
      if f and f >= 0 then r.TrackFX_Show(track, f, 2) end
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what .. " on", -1)
    end
    H.mouse.pressed = false
  end

  local function aux_box(track, d, x, y, w, label, what, add)
    H.box(x, y, w, 12, d.aux_fx and H.ONC or H.WHITE); H.label_box(x, y, w, 12, label, 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then aux_toggle(track, d, what, add) end
  end

  local AUXS = {}
  local function aux_live(track, d, bp)
    local b = r.TrackFX_GetParam(track, d.aux_fx, bp)
    local now, s = r.time_precise(), AUXS[d.guid]
    if not s or s.b ~= b then AUXS[d.guid] = { b = b, t = now }; return true end
    return now - s.t < 0.25
  end










  local GLD_T = { "Target LUFS", "Target RMS", "Target Peak", "Target True Peak" }
  local GLD_A = { "Apply Momentary", "Apply Short Term", "Apply Long Term" }
  local LM_NAMES = { pk = "Peak/True peak dB (output)", rm = "RMS-M (output)", ri = "RMS-I (output)", lm = "LUFS-M (output)",
    ls = "LUFS-S (output)", li = "LUFS-I (output)" }
  local LMP
  local function lm_add(track) return function(at)
    local f = r.TrackFX_AddByName(track, "JS:analysis/loudness_meter", false, at)
    if f >= 0 then
      r.TrackFX_SetNamedConfigParm(track, f, "renamed_name", "Tobo Rack Loudness")
      r.TrackFX_SetParam(track, f, 0, 1)
    end
    return f
  end end
  local LH = {}
  local function draw_gld(track, d, x0)
    local P = params(track, d)
    KD = P["Master On/Off"] ~= nil and gv(track, d, P["Master On/Off"]) < 0.5
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0 = (11 - up) / 44
    local mt = P["Meter Type"] and math.floor(gv(track, d, P["Meter Type"]) * 3 + 0.5) or 0
    local wn = P["Measurement Window"] and math.floor(gv(track, d, P["Measurement Window"]) * 2 + 0.5) or 1
    ds_group(track, d, P, gx, gy, 240, "", nil,
      { { 0, r0, GLD_T[mt + 1], "Target", trim }, { 80 / 42, r0, "Trim Gain", "Trim", trim } },
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "LOUDNESS", "Master On/Off", nil, true)
        step_box(track, d, P["Meter Type"], g + 7, gy_ + 80 - up, 73, "meter type")
        step_box(track, d, P["Measurement Window"], g + 84, gy_ + 80 - up, 92, "window")
        local ap = P[GLD_A[wn + 1]]
        H.box(g + 180, gy_ + 80 - up, 53, 12, H.WHITE)
        H.label_box(g + 180, gy_ + 80 - up, 53, 12, "Apply", 3, KD and KDC or H.INK)



        if ap and H.mouse.pressed and not H.busy() and H.hit_rect(g + 180, gy_ + 80 - up, 53, 12) then
          H.late_click(track, d, ap, 1, "apply"); d.gld_off = { r.time_precise() + 0.1, ap }
        end
        if d.gld_off and r.time_precise() >= d.gld_off[1] then H.set(track, d.fx, d.gld_off[2], 0); d.gld_off = nil end
      end, 80)

    local g = gx + 246
    H.cell(g, gy, 220, 107)
    H.text(g + 9, "METER", 3, 0x3a4a5a, gy + 9)
    aux_box(track, d, g + 168, gy + 4, 44, "Meter", "meter", lm_add(track))
    local V = {}

    local live = d.aux_fx ~= nil
    if d.aux_fx then
      if not LMP then
        LMP = {}
        for p = 0, r.TrackFX_GetNumParams(track, d.aux_fx) - 1 do
          local _, pn = r.TrackFX_GetParamName(track, d.aux_fx, p, "")
          for k, nm in pairs(LM_NAMES) do if pn == nm then LMP[k] = p end end
        end
      end
      for k, p in pairs(LMP) do V[k] = (r.TrackFX_GetParam(track, d.aux_fx, p)) end
    end
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local Zs = u(10000) / 10000
    local rng = tonumber((shown(track, d, P["Gain Range"]):match("%-?(%d+)"))) or 48
    local span = tonumber((shown(track, d, P["Time Range"]):match("[%d%.]+"))) or 5


    local Lu, Ru, Tu, Bu = g + 26, g + 208, gy + 23, gy + 85
    local L, R, T, B = ox + u(Lu), ox + u(Ru), oy + u(WY(Tu)), oy + u(WY(Bu))
    r.ImGui_DrawList_AddRectFilled(dl, L, T, R, B, col(0xffffff))
    r.ImGui_DrawList_AddRect(dl, L, T, R, B, col(0xcfd8e0), 0, 0, H.LNp())
    local function Y_of(db) return T + (B - T) * math.max(0, math.min(1, -db / rng)) end
    local step = rng > 60 and 20 or 10
    for db = 0, -rng, -step do
      local Y = math.floor(Y_of(db)) + 0.5
      if db < 0 and db > -rng then r.ImGui_DrawList_AddLine(dl, L + 1, Y, R - 1, Y, col(0xe6ecf1), 1) end
      H0.text(Lu - 3, tostring(db), 3, 0x8a9bab, (Y - oy) / Zs, "r")
    end

    local key = ({ { "lm", "ls", "li" }, { "rm", "rm", "ri" }, { "pk", "pk", "pk" }, { "pk", "pk", "pk" } })[mt + 1][wn + 1]
    local h = LH[d.guid] or {}; LH[d.guid] = h
    local now = r.time_precise()
    if live and (r.GetPlayState() & 1) == 1 and V[key] and V[key] > -99 then h[#h + 1] = { now, V[key] } end
    while h[1] and h[1][1] < now - span - 1 do table.remove(h, 1) end
    if #h > 1 then
      local pts = {}
      for _, e in ipairs(h) do
        local X = R - (R - L) * (now - e[1]) / span
        if X >= L then pts[#pts + 1] = X; pts[#pts + 1] = Y_of(e[2]) end
      end
      if #pts >= 4 then H.curve(dl, pts, col(0x006599), H.LNp()) end
    end
    local tv = tonumber((shown(track, d, P[GLD_T[mt + 1]]):match("[-%d%.]+")))
    if tv then
      local Y, x = math.floor(Y_of(tv)) + 0.5, L
      while x < R do r.ImGui_DrawList_AddLine(dl, x, Y, math.min(x + u(3), R), Y, col(0xe0a030), H.LNp()); x = x + u(6) end
    end
    if not d.aux_fx then H.text((Lu + Ru) / 2, "Meter off", 3, 0xa9b6c2, (Tu + Bu) / 2, "c") end

    local function rd(i, label, k, unit)
      local cx = g + 26 + (i - 0.5) * 45.5
      local v = V[k]
      local s = (live and v and v > -99) and ("%.1f"):format(v) or "-"
      H.text(cx, label .. " " .. s .. (s ~= "-" and unit or ""), 3, d.aux_fx and H.INK or 0xa9b6c2, gy + 97 - up, "c")
    end
    rd(1, "M", "lm", ""); rd(2, "S", "ls", ""); rd(3, "I", "li", ""); rd(4, "TP", "pk", "")
    d.gld_v = V
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, gld_x = gx }
  end




  local function bits_add(track) return function(at)
    if not H.install("tobo_rack_bits.jsfx") then return -1 end
    return r.TrackFX_AddByName(track, "JS:fx_rack_dock/tobo_rack_bits.jsfx", false, at)
  end end
  local function draw_gdt(track, d, x0)
    local P = params(track, d)
    KD = P["Master On/Off"] ~= nil and gv(track, d, P["Master On/Off"]) < 0.5
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    ds_group(track, d, P, gx, gy, 166, "", nil, {},
      function(g, gy_)
        rx_power(track, d, P, g, gy_, "GOOD DITHER", "Master On/Off", nil, true)

        row_step(track, d, P, "Bit Depth", "Bit depth", g, gy_ + 25, "bit depth")
        row_step(track, d, P, "Dither Amount", "Dither", g, gy_ + 45, "dither amount")
        row_step(track, d, P, "Noise Shaping", "Shaping", g, gy_ + 65, "noise shaping")
        H.text(g + 9, "BLANKING", 3, KD and KDC or H.INK, gy_ + 91)
        toggle(track, d, P["Auto Blanking"], g + 76, gy_ + 85, 81, "Auto", nil, "auto blanking")
      end)
    KD = false

    local g = gx + 172
    H.cell(g, gy, 52, 107)
    H.text(g + 9, "BITS", 3, 0x3a4a5a, gy + 9)
    local bits = d.aux_fx and aux_live(track, d, 1) and math.floor((r.TrackFX_GetParam(track, d.aux_fx, 0)) + 0.5) or nil
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col

    local yt, yb = gy + 19, gy + 81
    local function Y_of(b) return WI(yt, yb, (b - 1) / 31) end
    local bx = g + 12
    r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx), oy + u(WY(yt)), ox + u(bx + 5), oy + u(WY(yb)), col(0x2b3440), u(1))
    if bits and bits > 0 then
      r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx), oy + u(WY(yt)), ox + u(bx + 5), oy + u(WY(Y_of(math.min(bits, 32)))), col(0x3fb36a), u(1))
    end
    for b = 4, 32, 4 do
      local Y = Y_of(b)
      r.ImGui_DrawList_AddLine(dl, ox + u(bx + 6), oy + u(WY(Y)), ox + u(bx + 8), oy + u(WY(Y)), col(0x8a9bab), 1)
      if b % 8 == 0 or b == 4 then H.text(bx + 10, tostring(b), 3, 0x8a9bab, Y) end
    end
    H.text(g + 44, bits and (bits > 32 and "32+" or tostring(bits)) or "", 3, H.INK, gy + 9, "r")
    aux_box(track, d, g + 8, gy + 88, 36, "Meter", "bits", bits_add(track))
    d.gdt_bits = bits
    H.late_flush()
    d.st_view = { gy = gy, gdt_x = gx }
  end





  local function tf_db(sv) local v = tonumber(trim(sv)); return v and ("%+.2f dB"):format(v) or trim(sv) end
  local function tf_rng(sv) local v = tonumber(trim(sv)); return v and ("%g dB"):format(tonumber(("%.2f"):format(v))) or trim(sv) end
  local function draw_tfd(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local x0_ = x0 + 8
    local gx = x0_ + 26
    local mt = meters_read(track, d)
    dsmeter(x0_, gy + 4, gy + 96, mt.il, mt.ir, "IN", d.guid .. "tfin")
    dsmeter(gx + 128 + 6 + 52 + 6, gy + 4, gy + 96, mt.ol, mt.orr, "OUT", d.guid .. "tfout")
    ds_group(track, d, P, gx, gy, 128, "", nil,
      { { 0, 0, "1: Fader", "Fader 1", tf_db }, { 1, 0, "2: Fader", "Fader 2", tf_db }, { 2, 0, "3: Fader", "Fader 3", tf_db },
        { 0, 1, "1: Range", "Range", tf_rng }, { 1, 1, "2: Range", "Range", tf_rng }, { 2, 1, "3: Range", "Range", tf_rng } },
      function(g, gy_) rx_power(track, d, P, g, gy_, "TRIPLE FADER") end)
    local sum = 0
    for i = 1, 3 do
      if P[i .. ": In"] and gv(track, d, P[i .. ": In"]) > 0.5 then sum = sum + (tonumber(trim(shown(track, d, P[i .. ": Fader"]))) or 0) end
    end
    ds_group(track, d, P, gx + 134, gy, 52, "IN", nil, {},
      function(g, gy_)

        for i = 1, 3 do toggle(track, d, P[i .. ": In"], g + 8, gy_ + 3 + i * 16, 36, tostring(i), nil, "in " .. i) end
        H.text(g + 26, "SUM", 3, KD and KDC or H.INK, gy_ + 70, "c")
        H.text(g + 26, ("%+.2f"):format(sum), 3, KD and KDC or H.INK, gy_ + 79, "c")
        meters_switch(track, d, mt, g + 6, gy_ + 88, 40)
      end)
    d.tfd_sum = sum
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, tfd_x = gx }
  end




  local function draw_shp(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8


    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0, r1 = (-1 - up) / 44, (43 - up) / 44
    local K = {}
    for i = 1, 8 do K[i] = { (i - 1) % 4, i > 4 and r1 or r0, "Macro " .. i, "Macro " .. i, trim } end
    ds_group(track, d, P, gx, gy, 170, "MACROS", nil, K, nil, 23)
    ds_group(track, d, P, gx + 176, gy, 52, "MAIN", nil,
      { { 0, r0, "Main Gain", "Gain", trim }, { 0, r1, "Main Mix", "Mix", trim } }, nil, 26)
    local LK = {}
    for i = 1, 7 do
      LK[#LK + 1] = { i - 1, r0, "Lane " .. i .. " > Gain", "Gain " .. i, trim }
      LK[#LK + 1] = { i - 1, r1, "Lane " .. i .. " > Mix", "Mix " .. i, trim }
    end
    ds_group(track, d, P, gx + 234, gy, 296, "", nil, LK,
      function(g, gy_)
        for i = 1, 7 do
          local cx = g + 22 + (i - 1) * 42
          local function ms(nm, x, l)
            local p = P["Lane " .. i .. " > " .. nm]
            if not p then return end
            local on = gv(track, d, p) > 0.5
            H.box(x, gy_ + 4, 12, 12, on and (nm == "Mute" and 0xe0a030 or H.ONC) or H.WHITE)
            H.label_box(x, gy_ + 4, 12, 12, l, 3, H.INK)
            if H.mouse.pressed and not H.busy() and H.hit_rect(x, gy_ + 4, 12, 12) then
              H.late_click(track, d, p, on and 0 or 1, "lane " .. i .. " " .. nm:lower() .. (on and " off" or " on"))
            end
          end
          ms("Mute", cx - 13, "M"); ms("Solo", cx + 1, "S")
        end
      end, 22)
    H.late_flush()
    d.st_view = { gy = gy, shp_x = gx }
  end






  local XO_FACE = { 0xe8b4b0, 0xe8b4b0, 0xb4c8e8, 0xb4c8e8, 0xf0d0a0, 0xf0d0a0, 0xb4c8e8, 0xf0d0a0 }
  local function xo_st(sv) local v = tonumber(trim(sv):match("^(%-?[%d%.]+)")); return v and ("%+.1f st"):format(v) or trim(sv) end
  local function xo_pct(sv) return (trim(sv):gsub("^%a+[%a ]*: ", "")) end
  local function draw_xo(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local r0, r1 = (-1 - up) / 44, (43 - up) / 44
    local SL = {}
    for nm in pairs(P) do local i, sn = nm:match("^S(%d) (.-) Volume$"); if i then SL[tonumber(i)] = sn end end
    local K1, K2 = {}, {}
    for i = 1, 8 do
      local sn = SL[i]
      if sn then
        local pre = "S" .. i .. " " .. sn .. " "
        K1[#K1 + 1] = { i - 1, r0, pre .. "Volume", sn, trim, XO_FACE[i] }
        K1[#K1 + 1] = { i - 1, r1, pre .. "Pitch", "Pitch", xo_st }
        K2[#K2 + 1] = { i - 1, r0, pre .. "Env Decay", "Decay", xo_pct, XO_FACE[i] }
        K2[#K2 + 1] = { i - 1, r1, pre .. "Tone Amt", "Tone", trim }
      end
    end
    local mx = gx
    gx = gx + 94
    ds_group(track, d, P, gx, gy, 338, "", nil, K1,
      function(g, gy_)
        for i = 1, 8 do
          local sn = SL[i]
          local cx = g + 22 + (i - 1) * 42
          local function ms(nm, x, l)
            local p = sn and P["S" .. i .. " " .. sn .. " " .. nm]
            if not p then return end
            local on = gv(track, d, p) > 0.5
            H.box(x, gy_ + 4, 12, 12, on and (nm == "Mute" and 0xe0a030 or H.ONC) or H.WHITE)
            H.label_box(x, gy_ + 4, 12, 12, l, 3, H.INK)
            if H.mouse.pressed and not H.busy() and H.hit_rect(x, gy_ + 4, 12, 12) then
              H.late_click(track, d, p, on and 0 or 1, sn:lower() .. " " .. nm:lower() .. (on and " off" or " on"))
            end
          end
          ms("Mute", cx - 13, "M"); ms("Solo", cx + 1, "S")
        end
      end, 22)
    ds_group(track, d, P, gx + 344, gy, 338, "SHAPE", nil, K2, nil, 22)
    ds_group(track, d, P, mx, gy, 88, "", nil,
      { { 0, r0, "Main Out Volume", "Out", trim }, { 0, r1, "KIT Level Trim", "Kit Trim", trim },
        { 1, r0, "KIT Pitch", "Kit Pitch", xo_st }, { 1, r1, "MFX Crunch Amount", "Crunch", trim } },
      function(g, gy_) rx_power(track, d, P, g, gy_, "XO") end)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, xo_x = mx }
  end




  local function draw_ds10(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local x0_ = x0 + 8
    local gx = x0_ + 26
    local mt = meters_read(track, d)
    d.ds10_mt = mt
    dsmeter(x0_, gy + 4, gy + 96, mt.il, mt.ir, "IN", d.guid .. "d10in")
    dsmeter(gx + 128 + 6 + 52 + 6, gy + 4, gy + 96, mt.ol, mt.orr, "OUT", d.guid .. "d10out")
    ds_group(track, d, P, gx, gy, 128, "", nil,
      { { 0, 0, "Attack", "Attack", trim }, { 1, 0, "Sustain", "Sustain", trim }, { 2, 0, "Wet", "Wet", trim },
        { 0, 1, "Kick Tightness", "Kick", trim }, { 1, 1, "Snare Body", "Snare", trim }, { 2, 1, "Bus Presence", "Bus", trim } },
      function(g, gy_) rx_power(track, d, P, g, gy_, "DS-10") end)
    ds_group(track, d, P, gx + 134, gy, 52, "", nil, {},
      function(g, gy_)
        toggle(track, d, P["Delta"], g + 8, gy_ + 19, 36, "Delta", nil, "delta")
        meters_switch(track, d, mt, g + 6, gy_ + 88, 40)
      end)
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, ds10_x = gx }
  end






  local MR_NAMES = { "DYNAMIC 57", "DYNAMIC 58", "DYNAMIC 20", "DYNAMIC 421", "DYNAMIC 441", "DYNAMIC 609", "BOTTLE 563",
    "CONDENSER 12", "CONDENSER 87", "CONDENSER 67", "CONDENSER 84", "CONDENSER 170", "CONDENSER C414", "CONDENSER MD1-B",
    "TUBE VM-1", "RIBBON 121", "RIBBON 160", "VELO-8", "VINTAGE DYNAMIC 20", "TELEPHONE", "VINTAGE" }
  local MR = { src = { n = 32, order = {}, name = { [2] = "iRIG MIC STUDIO", [3] = "iRIG MIC HD", [4] = "iRIG MIC",
      [5] = "iRIG MIC VOICE", [6] = "iRIG MIC FIELD", [7] = "iRIG MIC CAST", [8] = "OTHER INPUT", [30] = "iRIG MIC LAV",
      [31] = "iRIG MIC HD2", [32] = "ARC MEMS MIC" } },
    tgt = { n = 20, order = {}, name = {} } }
  for i, nm in ipairs(MR_NAMES) do
    MR.src.name[i + 8] = nm; MR.src.order[i] = i + 8
    MR.tgt.name[i - 1] = nm; MR.tgt.order[i] = i - 1
  end
  for _, v in ipairs({ 2, 3, 31, 4, 5, 7, 30, 32 }) do MR.src.order[#MR.src.order + 1] = v end
  M.MR = MR
  local function draw_mr(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx1, gx2 = x0 + 8, x0 + 8 + 180 + 6
    local function mic(t, p, label, bx, by, what)
      H.text(bx, label:upper(), 3, H.INK, by - 7)
      if not p then return end
      local v = math.floor(gv(track, d, p) * t.n + 0.5)
      H.box(bx, by, 164, 12, H.WHITE)
      H.label_box(bx + 10, by, 144, 12, t.name[v] or tostring(v), 3, H.INK)
      chevs(bx, by, 164)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, 164, 12) then
        local k = 1
        for i, o in ipairs(t.order) do if o == v then k = i end end
        local mx = H.mouse.x / (H.u(10000) / 10000)
        k = (mx < bx + 82) and (k - 2) % #t.order + 1 or k % #t.order + 1
        H.late_click(track, d, p, t.order[k] / t.n, what)
      end
    end
    H.cell(gx1, gy, 180, 107)
    H.text(gx1 + 9, "MICS", 3, 0x3a4a5a, gy + 9)
    local fk = tostring(d.guid or d.fx) .. "mrMICS"
    M.flow_begin(fk, gx1, gy, 180, {}, P)
    mic(MR.src, P["Source"], "Source", gx1 + 8, gy + 34, "source mic")
    mic(MR.tgt, P["Target"], "Target", gx1 + 8, gy + 74, "target mic")
    FL.nk = 0; M.flow_end(fk)
    ds_group(track, d, P, gx2, gy, 128, "TONE", nil,
      { { 0, 0, "Input Gain", "Input", des_f("%.1f", " dB") }, { 1, 0, "Proximity", "Proximity", des_f("%.1f") },
        { 2, 0, "Harmonics", "Harmonics", des_f("%.1f") } })
    H.late_flush()
    d.st_view = { gy = gy, mr_x = { mics = gx1, tone = gx2 } }
  end

  local DRAW = { is = draw_is, ds = draw_ds, gw = draw_gw, vs = draw_vs, mwb = draw_mw, mwf = draw_mw, mwd = draw_mw, mwc = draw_mw, mwm = draw_mw, sr = draw_sr, l8 = draw_l8, fsc = draw_fsc, dc = draw_dc, eb = draw_eb, pex = draw_pex, x7 = draw_x7, g4 = draw_g4, lmc = draw_lmc, cc = draw_cc, u76 = draw_u76, des = draw_des, sdn = draw_sdn, afb = draw_afb, vdn = draw_vdn, dpl = draw_dpl, ng5 = draw_ng5, rtn = draw_rtn, d13 = draw_d13, mel = draw_mel, mdc = draw_mdc, brc = draw_brc, drv = draw_drv, dhum = draw_dhum, dclp = draw_dclp, dcr = draw_dcr, gdn = draw_gdn, dis = draw_dis, lrad = draw_lrad, rc20 = draw_rc20, lossy = draw_lossy, nfo = draw_nfo, disp = draw_disp, gld = draw_gld, gdt = draw_gdt, tfd = draw_tfd, shp = draw_shp, xo = draw_xo, ds10 = draw_ds10, mr = draw_mr }








  local IPR = { "II", "III", "IV", "V", "VI" }
  DRAW.ip = function(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx1 = x0 + 8
    local gx2 = gx1 + 128 + 6
    local gx3 = gx2 + 104 + 6
    local gx4 = gx3 + 128 + 6
    local gx5 = gx4 + 128 + 6
    local function sgn(fmt, unit) return function(sv) local v = tonumber(trim(sv)); return v and (fmt:format(v) .. unit) or trim(sv) end end
    local function fdbk(sv) sv = trim(sv); return (tonumber(sv) or sv == "-inf") and sv .. " dB" or sv end
    ds_group(track, d, P, gx1, gy, 128, "PITCH", nil,
      { { 0, 0, "Pitch", "Pitch", sgn("%+.2f", " st") }, { 1, 0, "Formant", "Formant", sgn("%+.2f", " st") },
        { 2, 0, "L/R Shift", "L/R Shift", sgn("%+.1f", " ct") }, { 0, 1, "Tonal Boost", "Tonal", sgn("%+d", "") },
        { 1, 1, "Stereo Link", "Link", des_f("%d", " %") } })
    ds_group(track, d, P, gx2, gy, 104, "MODE", nil, {},
      function(g, gy_)
        step_box(track, d, P["Quality"], g + 6, gy_ + 21, 92, "quality", "Quality", nil, 3)
        step_box(track, d, P["Time Div"], g + 6, gy_ + 37, 92, "time div", "Div", function(k) return IPR[k + 1] or "?" end, 5)
        step_box(track, d, P["Engine"], g + 6, gy_ + 53, 92, "engine", "Engine", nil, 2)
        toggle(track, d, P["Rate"], g + 6, gy_ + 71, 29, "Rate", nil, "rate")
        toggle(track, d, P["Game"], g + 37.5, gy_ + 71, 29, "Game", nil, "game")
        toggle(track, d, P["Tube"], g + 69, gy_ + 71, 29, "Tube", nil, "tube")
        toggle(track, d, P["Robot"], g + 6, gy_ + 87, 92, "Robot", nil, "robot")
      end)
    ds_group(track, d, P, gx3, gy, 128, "DELAY", "Delay",
      { { 0, 0, "Time", "Time", des_f("%d", " ms") }, { 1, 0, "Fdbk", "Feedback", fdbk },
        { 2, 0, "Delay Pan", "Pan", des_f("%d", "°") }, { 0, 1, "Diffusion", "Diffusion", des_f("%d", " %") } },
      function(g, gy_) toggle(track, d, P["Ping-Pong"], g + 52, gy_ + 78, 68, "Ping-Pong", nil, "ping-pong") end)
    ds_group(track, d, P, gx4, gy, 128, "SPECTRUM", "Spectrum",
      { { 0, 0, "EQ Low", "Low", des_f("%.1f", " dB") }, { 1, 0, "EQ Mid", "Mid", des_f("%.1f", " dB") },
        { 2, 0, "EQ High", "High", des_f("%.1f", " dB") }, { 0, 1, "EQ Cross1", "Cross 1", function(sv) return hz(trim(sv)) end },
        { 1, 1, "EQ Cross2", "Cross 2", function(sv) return hz(trim(sv)) end } })
    ds_group(track, d, P, gx5, gy, 88, "OUTPUT", nil,
      { { 0, 0, "Wet", "Wet", des_f("%d", " %") }, { 1, 0, "Out Gain", "Gain", des_f("%.1f", " dB") } },
      function(g, gy_) toggle(track, d, P["Enabled"], g + 8, gy_ + 78, 72, "Enabled", "Disabled", "enabled") end)
    H.late_flush()
    d.st_view = { gy = gy, ip_x = { pitch = gx1, mode = gx2, delay = gx3, spectrum = gx4, output = gx5 } }
  end











  do
    local GRE = { "I1", "G3", "G2" }
    local GRN = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }

    local GRW = { 1, 3, 5, 6, 8, 10, 12 }
    local GRB = { { 2, 1 }, { 4, 2 }, { 7, 4 }, { 9, 5 }, { 11, 6 } }
    local function f0(fmt, unit) return function(sv) local v = tonumber(trim(sv)); return v and (fmt:format(v) .. unit) or trim(sv) end end

    local function db(sv) sv = trim(sv); if sv == "-0.0" then sv = "0.0" end return (tonumber(sv) or sv == "-inf") and sv .. " dB" or sv end
    local function lowcut(sv) local v = tonumber(trim(sv)); if v and v <= 20.005 then return "Off" end return hz(trim(sv)) end



    local GRS = { { "Chrom", { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 } }, { "Major", { 0, 2, 4, 5, 7, 9, 11 } },
      { "Minor", { 0, 2, 3, 5, 7, 8, 10 } } }
    local GRROOT = {}
    FXRACK_LET[#FXRACK_LET + 1] = function() M.GR.drag, M.BTS_drag, M.RDMDRAG = nil, nil, nil end
    M.GR = { scales = GRS, root = GRROOT, keys = function(g, gy_)
      local kx, ky, kw, kh = g + 72, gy_ + 71, 176 / 7, 33
      local t = {}
      for i, n in ipairs(GRW) do t[n] = { x = kx + (i - 1) * kw, y = ky, w = kw, h = kh } end
      for _, b in ipairs(GRB) do t[b[1]] = { x = kx + b[2] * kw - 7, y = ky, w = 14, h = 19, black = true } end
      return t
    end }

    local function gr_scale(on, root0)
      for _, s in ipairs(GRS) do
        for k = 0, 11 do
          local root = (root0 + k) % 12
          local set = {}
          for _, iv in ipairs(s[2]) do set[(root + iv) % 12] = true end
          local same = true
          for n = 0, 11 do if (set[n] == true) ~= on[n] then same = false; break end end
          if same then return s, root end
        end
      end
    end
    M.GR.scale_of = gr_scale
    DRAW.gr = function(track, d, x0)
      local P = params(track, d)
      d.late_undo = true
      local gy = H.M + 22
      local gx1 = x0 + 8
      local gx2 = gx1 + 104 + 6
      local gx3 = gx2 + 128 + 6
      local gx4 = gx3 + 170 + 6
      local gx5 = gx4 + 170 + 6
      local gx6 = gx5 + 254 + 6
      ds_group(track, d, P, gx1, gy, 104, "OPTIONS", nil, {},
        function(g, gy_)
          toggle(track, d, P["Pitch LR Link"], g + 6, gy_ + 21, 92, "L/R Link", nil, "l/r link")
          toggle(track, d, P["Preamp"], g + 6, gy_ + 37, 44, "Preamp", nil, "preamp")
          toggle(track, d, P["Chorus"], g + 54, gy_ + 37, 44, "Chorus", nil, "chorus")
          toggle(track, d, P["MIDI In Enabled"], g + 6, gy_ + 53, 92, "MIDI In", nil, "midi in")
          step_box(track, d, P["Pitch Engine"], g + 6, gy_ + 71, 92, "pitch engine", "Engine", function(k) return GRE[k + 1] or "?" end, 3)
        end)
      ds_group(track, d, P, gx2, gy, 128, "PITCH-SHIFT", nil,
        { { 0, 0, "Pitch Shift", "Pitch", f0("%+.2f", " st") }, { 1, 0, "Formant Shift", "Formant", f0("%+.2f", " st") },
          { 2, 0, "Formant Amount", "F. Amount", f0("%.0f", " %") } },
        function(g, gy_) toggle(track, d, P["Formant"], g + 52, gy_ + 78, 68, "Formants", nil, "formants") end)
      ds_group(track, d, P, gx3, gy, 170, "FX", "FX Enabled",
        { { 0, 0, "Compressor", "Comp", f0("%.0f", " %") }, { 1, 0, "Gate", "Gate", f0("%.1f", " dB") },
          { 2, 0, "Quantize", "Quantize", f0("%.0f", "") }, { 3, 0, "Reduce", "Reduce", f0("%.0f", "") },
          { 0, 1, "Doubler", "Doubler", f0("%+.0f", " %") } })

      ds_group(track, d, P, gx4, gy, 170, "PTM", "PTM Enabled",
        { { 0, 1, "2nd Sub Oct Mix", "Oct -2", db }, { 1, 1, "2nd Sub 5th Mix", "Fifth -2", db },
          { 2, 1, "1st Sub Oct Mix", "Oct -1", db }, { 3, 1, "1st Sub 5th Mix", "Fifth -1", db } },
        function(g, gy_)
          local kd = KD
          if not (gv(track, d, P["PTM Enabled"]) > 0.5) then KD = true end
          step_box(track, d, P["PTM"], g + 6, gy_ + 21, 158, "ptm mode", "Mode", function(k) return ({ "Bode-shift", "Freq-shift" })[k + 1] or "?" end, 2)
          step_box(track, d, P["Mod Octave"], g + 6, gy_ + 37, 158, "mod octave", "Octave", function(k) return ({ "-1 oct", "0 oct", "+1 oct" })[k + 1] or "?" end, 3)
          KD = kd
        end)
      ds_group(track, d, P, gx5, gy, 254, "CORRECTION", "Correction",
        { { 0, 0, "Corr. Amount", "Amount", f0("%.0f", " %") }, { 1, 0, "Smooth", "Smooth", f0("%.1f", " ms") },
          { 2, 0, "Inertia", "Inertia", f0("%.0f", " %") }, { 3, 0, "Snap Min", "Snap Min", f0("%.2f", " st") },
          { 4, 0, "Snap Max", "Snap Max", f0("%.2f", " st") }, { 5, 0, "Reference", "Reference", f0("%.0f", " Hz") } },
        function(g, gy_)
          local kd = KD
          if not (gv(track, d, P["Correction"]) > 0.5) then KD = true end


          toggle(track, d, P["Tune Keyboard"], g + 6, gy_ + 59, 60, "Tune", nil, "tune keyboard")
          local on = {}
          for n = 1, 12 do on[n - 1] = gv(track, d, P["Allow " .. GRN[n]]) > 0.5 end
          local key = tostring(d.guid or d.fx)
          local s, root = gr_scale(on, GRROOT[key] or 0)
          root = root or GRROOT[key] or 0
          local function pick(nroot, sc)
            GRROOT[key] = nroot
            local set = {}
            for _, iv in ipairs(sc[2]) do set[(nroot + iv) % 12] = true end
            for n = 0, 10 do H.set(track, d.fx, P["Allow " .. GRN[n + 1]], set[n] and 1 or 0) end
            H.late_click(track, d, P["Allow B"], set[11] and 1 or 0, "scale " .. GRN[nroot + 1] .. " " .. sc[1]:lower())
          end
          for row, item in ipairs({ { GRN[root + 1], 12 }, { s and s[1] or "Custom", #GRS } }) do
            local bx, by, bw = g + 6, gy_ + 59 + row * 14, 60
            H.box(bx, by, bw, 12, H.WHITE)
            H.label_box(bx + 10, by, bw - 20, 12, item[1], 3, H.INK)
            chevs(bx, by, bw)
            if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, bw, 12) then
              local dir = (H.mouse.x / (H.u(10000) / 10000) < bx + bw / 2) and -1 or 1
              if row == 1 then pick((root + dir) % 12, s or GRS[2])
              else
                local si = 1
                for i, sc in ipairs(GRS) do if sc == s then si = i end end
                if not s then si = dir > 0 and 0 or #GRS + 1 end
                pick(root, GRS[(si - 1 + dir) % #GRS + 1])
              end
            end
          end


          if gv(track, d, P["Tune Keyboard"]) > 0.5 then
            local Z = H.u(10000) / 10000
            local cw = 176 / 12
            for n = 1, 12 do
              local p = P["Bend " .. GRN[n]]
              local cx = g + 72 + (n - 1) * cw
              local bv = gv(track, d, p) * 2 - 1
              H.box(cx + 1, gy_ + 59, cw - 2, 9, H.WHITE)
              local mid = cx + cw / 2
              if math.abs(bv) > 0.004 then
                local x1, x2 = mid, mid + bv * (cw / 2 - 2)
                H.box(math.min(x1, x2), gy_ + 61, math.max(1, math.abs(x2 - x1)), 5, 0x5cc8d6, 0x2a8a96)
              end
              if p and H.mouse.pressed and not H.busy() and not M.GR.drag and H.hit_rect(cx + 1, gy_ + 59, cw - 2, 9) then
                local t = r.time_precise()
                if M.GR.last and M.GR.last.p == p and t - M.GR.last.t < 0.4 then
                  M.GR.last = nil
                  H.late_click(track, d, p, 0.5, "bend " .. GRN[n] .. " to 0")
                else
                  M.GR.last = { p = p, t = t }
                  M.GR.drag = { p = p, n = n, fx = d.fx, y0 = H.mouse.y, v0 = gv(track, d, p), shift = H.mouse.shift }
                  H.mouse.pressed = false
                end
              end
            end
            local dg = M.GR.drag
            if dg and dg.fx == d.fx then
              if H.mouse.shift ~= dg.shift then dg.v0, dg.y0, dg.shift = gv(track, d, dg.p), H.mouse.y, H.mouse.shift end
              local nv = math.max(0, math.min(1, dg.v0 + (dg.y0 - H.mouse.y) / Z / (dg.shift and 1000 or 100)))
              if math.abs(nv - gv(track, d, dg.p)) > 1e-6 then H.set(track, d.fx, dg.p, nv); dg.moved = true end
              H.text(g + 250, ("Bend %s %+.0f ct"):format(GRN[dg.n], (nv * 2 - 1) * 100), 3, H.INK, gy_ + 9, "r")
              if not H.mouse.down then
                M.GR.drag = nil
                if dg.moved then H.late_click(track, d, dg.p, nv, "bend " .. GRN[dg.n]) end
              end
            end
          end
          local keys = M.GR.keys(g, gy_)
          local hit

          for pass = 1, 2 do
            for n = 1, 12 do
              local k = keys[n]
              if (pass == 2) == (k.black == true) then
                local p = P["Allow " .. GRN[n]]
                local on = gv(track, d, p) > 0.5
                H.box(k.x, k.y, k.w, k.h, k.black and 0x2b3440 or H.WHITE)
                local lw = k.black and 7 or 10
                H.box(k.x + (k.w - lw) / 2, k.y + k.h - 7, lw, 4, on and 0x5cc8d6 or (k.black and 0x4a5562 or 0xd5dde4), on and 0x2a8a96 or 0x8a9bab)
                if p and H.hit_rect(k.x, k.y, k.w, k.h) then hit = n end
              end
            end
          end
          if hit and H.mouse.pressed and not H.busy() then
            local p = P["Allow " .. GRN[hit]]
            local on = gv(track, d, p) > 0.5
            H.late_click(track, d, p, on and 0 or 1, "allow " .. GRN[hit] .. (on and " off" or " on"))
          end
          KD = kd
        end)
      ds_group(track, d, P, gx6, gy, 128, "OUTPUT", nil,
        { { 0, 0, "Wet Mix", "Wet", db }, { 1, 0, "Dry Mix", "Dry", db }, { 2, 0, "Output Gain", "Gain", db },
          { 0, 1, "Low Cut", "Low Cut", lowcut }, { 1, 1, "Global Amount", "Amount", f0("%.0f", " %") } })
      H.late_flush()
      d.st_view = { gy = gy, gr_x = { options = gx1, pitch = gx2, fx = gx3, ptm = gx4, corr = gx5, output = gx6 } }
    end
  end









  do
    local JN = { "Mix", "Volume", "Pan", "Drive", "Freq", "Wave", "Attack", "Decay", "Shape", "P.Amount", "P.Attack",
      "P.Decay", "P.Shape", "Stereo", "N.Color", "N.Attack", "N.Decay", "N.Shape", "F.Shape", "F.Freq", "F.Q", "F.Target",
      "EQ Freq", "EQ Gain", "EQ Q", "Vel Vol" }
    local JNOTE = { "C", "D", "E", "F", "G", "A", "B" }
    local NN = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
    local SEL = {}
    M.JDS = { sel = SEL, names = JN }
    local function f0(fmt, unit) return function(sv) local v = tonumber(trim(sv)); return v and (fmt:format(v) .. unit) or trim(sv) end end
    local function ms(sv) local v = tonumber(trim(sv)); if not v then return trim(sv) end return (v < 10 and ("%.1f ms"):format(v) or ("%.0f ms"):format(v)) end
    local function jhz(sv) local v = tonumber(trim(sv)); if not v then return trim(sv) end return v >= 1000 and ("%.1f kHz"):format(v / 1000) or ("%.0f Hz"):format(v) end
    DRAW.jds = function(track, d, x0)
      local key = tostring(d.guid or d.fx)
      local k = SEL[key] or 1
      local base = (k - 1) * 26
      local P = {}
      for i, nm in ipairs(JN) do P[nm] = base + i - 1 end
      P["Multi out"] = 182
      d.late_undo = true
      local gy = H.M + 22
      local gx1 = x0 + 8
      local gx2 = gx1 + 104 + 6
      local gx3 = gx2 + 128 + 6
      local gx4 = gx3 + 88 + 6
      local gx5 = gx4 + 88 + 6
      local gx6 = gx5 + 88 + 6
      local gx7 = gx6 + 88 + 6

      ds_group(track, d, P, gx1, gy, 104, "PADS", nil, {},
        function(g, gy_)
          for i = 1, 7 do
            local bx, by = g + 6 + ((i - 1) // 4) * 48, gy_ + 21 + ((i - 1) % 4) * 16
            H.box(bx, by, 44, 12, i == k and H.ONC or H.WHITE)
            H.label_box(bx, by, 44, 12, ("Pad %d%s"):format(i, JNOTE[i]), 3, H.INK)
            if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, 44, 12) then SEL[key] = i; H.mouse.pressed = false end
          end
          toggle(track, d, P["Multi out"], g + 6, gy_ + 87, 92, "Multi out", "1 out", "multi out")
        end)
      ds_group(track, d, P, gx2, gy, 128, "MIX", nil,
        { { 0, 0, "Mix", "Mix", f0("%.2f", "") }, { 1, 0, "Volume", "Vol", f0("%.1f", " dB") },
          { 2, 0, "Vel Vol", "Vel Vol", f0("%.2f", "") }, { 0, 1, "Pan", "Pan", f0("%.2f", "") },
          { 1, 1, "Drive", "Drive", f0("%.1f", " dB") } })

      local fr = tonumber(trim(shown(track, d, P["Freq"])))
      local nt = fr and fr > 0 and math.floor(12 * math.log(fr / 440, 2) + 69 + 0.5)
      ds_group(track, d, P, gx3, gy, 88, nt and ("OSC %s%d"):format(NN[nt % 12 + 1], nt // 12 - 1) or "OSC", nil,
        { { 0, 0, "Freq", "Freq", jhz }, { 1, 0, "Attack", "Att", ms }, { 0, 1, "Decay", "Dec", ms },
          { 1, 1, "Shape", "Shape", f0("%.2f", "") } },
        function(g, gy_) step_box(track, d, P["Wave"], g + 50, gy_ + 3, 34, "wave", nil, function(i) return ({ "Sin", "Tri", "Saw", "Sqr" })[i + 1] or "?" end, 4) end)
      ds_group(track, d, P, gx4, gy, 88, "PITCH", nil,
        { { 0, 0, "P.Amount", "Amt", f0("%.2f", "") }, { 1, 0, "P.Attack", "Att", ms }, { 0, 1, "P.Decay", "Dec", ms },
          { 1, 1, "P.Shape", "Shape", f0("%.2f", "") } })
      ds_group(track, d, P, gx5, gy, 88, "NOISE", nil,
        { { 0, 0, "N.Color", "Color", jhz }, { 1, 0, "N.Attack", "Att", ms }, { 0, 1, "N.Decay", "Dec", ms },
          { 1, 1, "N.Shape", "Shape", f0("%.2f", "") } },
        function(g, gy_) toggle(track, d, P["Stereo"], g + 46, gy_ + 3, 38, "Stereo", "Mono", "stereo noise") end)
      ds_group(track, d, P, gx6, gy, 88, "FILTER", nil,
        { { 0, 0, "F.Freq", "Freq", jhz }, { 1, 0, "F.Q", "Q", f0("%.2f", "") } },
        function(g, gy_)
          step_box(track, d, P["F.Shape"], g + 50, gy_ + 3, 34, "filter shape", nil, function(i) return ({ "LP", "BP", "HP" })[i + 1] or "?" end, 3)
          step_box(track, d, P["F.Target"], g + 6, gy_ + 78, 76, "filter target", nil, function(i) return ({ "Noise", "Osc", "Both" })[i + 1] or "?" end, 3)
        end)
      ds_group(track, d, P, gx7, gy, 88, "EQ", nil,
        { { 0, 0, "EQ Freq", "Freq", jhz }, { 0, 1, "EQ Q", "Q", f0("%.2f", "") } },




        function(g, gy_)
          local cx, cy = g + 64, gy_ + 40
          local gv_, lo, hi = r.TrackFX_GetParam(track, d.fx, P["EQ Gain"])
          if lo < hi then
            knob(track, d, P["EQ Gain"], "Gain", cx, cy, 7.5, nil, f0("%.1f", " dB"))
            return
          end

          local wy = WY(cy)
          H0.text(cx, "Gain", 3, H.INK, wy - 19, "c")
          H0.knob(cx, wy, math.max(0, math.min(1, (gv_ + 18) / 36)), H.WHITE, nil, nil, 7.5, KDC)
          H0.text(cx, ("%.1f dB"):format(gv_), 3, H.INK, wy + 15, "c")
          H0.text(cx, "(its window)", 3, 0x8a9bab, wy + 26, "c")
        end)
      H.late_flush()
      d.st_view = { gy = gy, jds_x = { pads = gx1, mix = gx2, osc = gx3, pitch = gx4, noise = gx5, filter = gx6, eq = gx7 } }
    end
  end












  local MPF = { notes = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" } }
  function MPF.note(v) return MPF.notes[v % 12 + 1] .. (v // 12 - 2) end
  function MPF.raw(track, d, p) return math.floor((r.TrackFX_GetParam(track, d.fx, p)) + 0.5) end


  function MPF.nbox(track, d, p, x, y, w, lo, hi, fmt, what, arrows)
    local v = MPF.raw(track, d, p)
    H.box(x, y, w, 12, H.WHITE)
    if arrows then H.label_box(x + 10, y, w - 20, 12, fmt(v), 3, H.INK); chevs(x, y, w)
    else H.label_box(x, y, w, 12, fmt(v), 3, H.INK) end
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then
      local mx = H.mouse.x / (H.u(10000) / 10000)
      d.mpf_drag = { p = p, y0 = H.mouse.y, v0 = math.max(lo, math.min(hi, v)), lo = lo, hi = hi, what = what, dir = (mx < x + w / 2) and -1 or 1 }
      H.mouse.pressed = false
    end
  end
  function MPF.drag(track, d)
    local g = d.mpf_drag
    if not g then return end
    local nv = math.max(g.lo, math.min(g.hi, g.v0 + math.floor((g.y0 - H.mouse.y) / (H.u(300) / 100) + 0.5)))
    if nv ~= g.v0 then g.moved = true end
    if not H.mouse.down then
      if not g.moved then nv = math.max(g.lo, math.min(g.hi, g.v0 + g.dir)) end
      d.mpf_drag = nil
      if nv == g.v0 and not g.moved then return end
      r.TrackFX_SetParam(track, d.fx, g.p, nv)
      LATE[#LATE + 1] = { t = r.time_precise() + 0.15, name = "Tobo FX Rack: " .. d.name .. " " .. g.what }
    elseif g.moved and nv ~= MPF.raw(track, d, g.p) then
      r.TrackFX_SetParam(track, d.fx, g.p, nv)
    end
  end






  local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  function MPF.unb64(t)
    local out, acc, bits = {}, 0, 0
    for i = 1, #t do
      local v = B64:find(t:sub(i, i), 1, true)
      if v then
        acc = ((acc << 6) | (v - 1)) & 0xFFFFFF; bits = bits + 6
        if bits >= 8 then bits = bits - 8; out[#out + 1] = string.char((acc >> bits) & 0xFF) end
      end
    end
    return table.concat(out)
  end
  function MPF.b64(b)
    local out = {}
    for i = 1, #b, 3 do
      local a, c, e = b:byte(i, i + 2)
      local n = (a << 16) | ((c or 0) << 8) | (e or 0)
      local function ch(sh) local k = ((n >> sh) & 63) + 1; return B64:sub(k, k) end
      out[#out + 1] = ch(18) .. ch(12) .. (c and ch(6) or "=") .. (e and ch(0) or "=")
    end
    return table.concat(out)
  end


  function MPF.filter_chunk(track, d, t, nv)
    local guid = r.TrackFX_GetFXGUID(track, d.fx)
    local ok, ch = r.GetTrackStateChunk(track, "", false)
    if not (ok and guid) then return false end
    local gp = ch:find("FXID " .. guid, 1, true)
    if not gp then return false end
    local js, from = nil, 1
    while true do
      local a = ch:find('<JS ', from, true)
      if not a or a > gp then break end
      js = a; from = a + 1
    end
    if not js then return false end
    local l1 = ch:find("\n", js, true)
    local l2 = l1 and ch:find("\n", l1 + 1, true)
    if not l2 then return false end
    local tok = {}
    for w in ch:sub(l1 + 1, l2 - 1):gmatch("%S+") do tok[#tok + 1] = w end
    local rows, group = math.min(32, tonumber(tok[1]) or 0), tonumber(tok[4]) or 1
    if rows < 1 or not tonumber(tok[48 + t]) then return false end
    local k = 0
    local line = ch:sub(l1 + 1, l2 - 1):gsub("%S+", function(w) k = k + 1; if k == 48 + t then return tostring(nv) end end)
    local ser, s1, e1 = nil, ch:find("<JS_SER", l2, true), nil
    if s1 and s1 < gp then
      local b1 = ch:find("\n", s1, true)
      e1 = ch:find("\n%s*>", b1)
      if not e1 then return false end
      local indent = ch:sub(b1 + 1, e1):match("^(%s*)")
      local bytes = {}
      for ln in ch:sub(b1 + 1, e1):gmatch("%S+") do bytes[#bytes + 1] = MPF.unb64(ln) end
      local b = table.concat(bytes)
      if #b ~= 13 * rows * 4 then return false end

      local idx, seen = nil, -1
      for i = 0, rows - 1 do
        local g = string.unpack("<f", b, i * 4 + 1)
        if group == 1 or group - 1 == g or g == 0 then
          seen = seen + 1
          if seen == t then idx = i; break end
        end
      end
      if not idx then return false end
      local at = (3 * rows + idx) * 4
      b = b:sub(1, at) .. string.pack("<f", nv) .. b:sub(at + 5)
      local lines = {}
      for i = 1, #b, 96 do lines[#lines + 1] = indent .. MPF.b64(b:sub(i, i + 95)) end
      ser = { b1 + 1, e1 - 1, table.concat(lines, "\n") }
    end
    local new
    if ser then new = ch:sub(1, l1) .. line .. ch:sub(l2, ser[1] - 1) .. ser[3] .. ch:sub(ser[2] + 1)
    else new = ch:sub(1, l1) .. line .. ch:sub(l2) end
    return r.SetTrackStateChunk(track, new, false)
  end
  function MPF.bit(track, d, p, bit, x, y, w, label, what, t)
    local v = MPF.raw(track, d, p) & 15
    local on = v & bit ~= 0
    H.box(x, y, w, 12, on and H.ONC or H.WHITE)
    H.label_box(x, y, w, 12, label, 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then
      local nv = v ~ bit
      local name = "Tobo FX Rack: " .. d.name .. " " .. what .. (on and " off" or " on")
      H.mouse.pressed = false
      if nv <= 7 then
        r.TrackFX_SetParam(track, d.fx, p, nv)
        LATE[#LATE + 1] = { t = r.time_precise() + 0.15, name = name }
      else
        r.Undo_BeginBlock2(0)
        local t0 = r.time_precise()
        d.mpf_chunk = { ok = MPF.filter_chunk(track, d, t, nv), ms = (r.time_precise() - t0) * 1000 }
        r.Undo_EndBlock2(0, name, -1)
      end
    end
  end
  MPF.X = { n = 8, ib = 18, ic = 43, f = { 73, 91, 111, 133 }, fw = { 16, 18, 20, 18 }, lo = 159, hi = 190, tr = 221, ob = 253, oc = 280 }
  DRAW.mpf = function(track, d, x0)
    d.late_undo = true
    local gy = H.M + 22
    local gx1 = x0 + 8
    local gx2 = gx1 + 104 + 6
    local X = MPF.X
    local function all(v) return v == 0 and "All" or tostring(v) end
    local function glob(v) return v == 0 and "^" or tostring(v) end
    local function tr(v) return ("%+d"):format(v - 48) end

    H.cell(gx1, gy, 104, 107)
    H.text(gx1 + 9, "INPUT", 3, 0x3a4a5a, gy + 9)
    local last = MPF.raw(track, d, 63)
    if last < 128 then H.text(gx1 + 104 - 8, MPF.note(last), 3, H.INK, gy + 9, "r") end
    MPF.nbox(track, d, 1, gx1 + 6, gy + 21, 92, 0, 16, function(v) return "Bus " .. all(v) end, "bus in", true)
    MPF.nbox(track, d, 2, gx1 + 6, gy + 37, 92, 0, 16, function(v) return "Channel " .. all(v) end, "channel in", true)
    MPF.nbox(track, d, 3, gx1 + 6, gy + 53, 92, 0, 33,
      function(v) return "Group " .. (v == 0 and "None" or v == 1 and "All" or tostring(v - 1)) end, "group", true)
    MPF.nbox(track, d, 5, gx1 + 6, gy + 69, 92, 24, 72, function(v) return "Transpose " .. tr(v) end, "transpose", true)
    toggle(track, d, 4, gx1 + 6, gy + 87, 92, "Thru", nil, "thru")

    local rows = MPF.raw(track, d, 0)
    H.cell(gx2, gy, 308, 107)
    for _, t in ipairs({ { X.ib, "IN" }, { X.f[1], "FILTER" }, { X.lo, "NOTES" }, { X.ob, "OUT" } }) do
      H.text(gx2 + t[1], t[2], 3, 0x3a4a5a, gy + 9)
    end
    for t = 0, math.min(4, rows) - 1 do
      local y = gy + 21 + t * 16
      local b = 7 + t * 10
      local off = MPF.raw(track, d, b + 2) == 0
      H.text(gx2 + X.n + 1, tostring(t + 1), 3, off and KDC or H.INK, y + 6)
      local nm = "row " .. (t + 1) .. " "
      MPF.nbox(track, d, b, gx2 + X.ib, y, 22, 0, 16, glob, nm .. "bus in")
      MPF.nbox(track, d, b + 1, gx2 + X.ic, y, 22, 0, 16, glob, nm .. "channel in")
      for i, f in ipairs({ { 4, "N", "notes" }, { 2, "CC", "CC" }, { 8, "Sus", "sustain" }, { 1, "PW", "pitch wheel" } }) do
        MPF.bit(track, d, 47 + t, f[1], gx2 + X.f[i], y, X.fw[i], f[2], nm .. f[3], t)
      end
      MPF.nbox(track, d, b + 4, gx2 + X.lo, y, 28, 0, 127, MPF.note, nm .. "lowest note")
      MPF.nbox(track, d, b + 5, gx2 + X.hi, y, 28, 0, 127, MPF.note, nm .. "highest note")
      MPF.nbox(track, d, b + 6, gx2 + X.tr, y, 24, 0, 96, tr, nm .. "transpose")
      MPF.nbox(track, d, b + 2, gx2 + X.ob, y, 24, 0, 16, function(v) return v == 0 and "Off" or tostring(v) end, nm .. "bus out")
      MPF.nbox(track, d, b + 3, gx2 + X.oc, y, 20, 1, 16, tostring, nm .. "channel out")
    end
    MPF.nbox(track, d, 0, gx2 + X.ib, gy + 87, 68, 1, 32, function(v) return "Rows " .. v end, "rows", true)
    if rows > 4 then H.text(gx2 + X.f[2], ("rows 5 - %d in its window"):format(rows), 3, KDC, gy + 93) end
    MPF.drag(track, d)
    H.late_flush()
    d.st_view = { gy = gy, mpf_x = { input = gx1, rows = gx2 } }
  end







  DRAW.po = function(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local rm = (23 - up) / 44
    local t = function(sv) return trim(sv) end
    ds_group(track, d, P, gx, gy, 88, "", nil, { { 0, rm, "Input", "Input", t }, { 1, rm, "Output", "Output", t } },
      function(g, gy_) rx_power(track, d, P, g, gy_, "PORTA ONE") end)
    ds_group(track, d, P, gx + 94, gy, 128, "RECORD", nil,
      { { 0, rm, "Bias Level", "Bias", t }, { 1, rm, "Rec Level", "Level", t }, { 2, rm, "HF Rec Adjust", "HF EQ", t } })
    ds_group(track, d, P, gx + 228, gy, 88, "PLAY EQ", nil, { { 0, rm, "LF Play Adjust", "LF EQ", t }, { 1, rm, "HF Play Adjust", "HF EQ", t } })
    local g4 = gx + 322
    H.cell(g4, gy, 118, 107); M.loose(d, g4, gy, 118)
    H.text(g4 + 9, "TAPE", 3, KD and 0xa9b6c2 or 0x3a4a5a, gy + 9)

    local tp = P["Tape Type"]
    if tp then
      local one = gv(track, d, tp) > 0.5
      H.box(g4 + 8, gy + 22, 49, 12, one and H.ONC or H.WHITE); H.label_box(g4 + 8, gy + 22, 49, 12, "Type I", 3, H.INK)
      H.box(g4 + 61, gy + 22, 49, 12, one and H.WHITE or H.ONC); H.label_box(g4 + 61, gy + 22, 49, 12, "Type II", 3, H.INK)
      if H.mouse.pressed and not H.busy() then
        if not one and H.hit_rect(g4 + 8, gy + 22, 49, 12) then H.late_click(track, d, tp, 1, "tape type I")
        elseif one and H.hit_rect(g4 + 61, gy + 22, 49, 12) then H.late_click(track, d, tp, 0, "tape type II") end
      end
    end
    rx_pair(track, d, P["Input Repro"], g4 + 8, gy + 42, 102, "Input", "Repro", "input", "repro")
    toggle(track, d, P["TrueStereo"], g4 + 8, gy + 62, 102, "True Stereo", nil, "true stereo")
    toggle(track, d, P["Transport Modeling"], g4 + 8, gy + 82, 102, "Transport", nil, "transport modeling")
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, po_x = { level = gx, record = gx + 94, eq = gx + 228, tape = g4 } }
  end








  local ACT_NOTE = { "1/1", "1/2", "1/4", "1/8", "1/16" }
  function M.act_hz(ts, tsp, bpm)
    if ts < 1 or ts > 5 then return nil end
    local hz = 60 * 2 ^ (ts - 1) / bpm
    if tsp == 1 then hz = hz * 1.5 elseif tsp == 2 then hz = hz / 1.5 end
    return math.min(10, hz)
  end

  function M.act_bpm(ts, tsp, hz)
    if hz <= 0 or hz >= 10 then return nil end
    local f = tsp == 1 and 1.5 or (tsp == 2 and 1 / 1.5 or 1)
    return 60 * 2 ^ (ts - 1) * f / hz
  end




  function M.act_note(track, d, ts, tsp, hz, what)
    local guid = r.TrackFX_GetFXGUID(track, d.fx)
    local ok, ch = r.GetTrackStateChunk(track, "", false)
    if not (ok and guid) then return false end
    local gp = ch:find("FXID " .. guid, 1, true)
    if not gp then return false end
    local js, from = nil, 1
    while true do
      local a = ch:find('<JS ', from, true)
      if not a or a > gp then break end
      js = a; from = a + 1
    end
    if not js then return false end
    local l1 = ch:find("\n", js, true)
    local l2 = l1 and ch:find("\n", l1 + 1, true)
    if not l2 then return false end
    local line = ch:sub(l1 + 1, l2 - 1)
    local k, num = 0, 0
    for w in line:gmatch("%S+") do k = k + 1; if k <= 19 and tonumber(w) then num = num + 1 end end
    if num < 19 then return false end
    local set = { [11] = ("%.6f"):format(hz), [18] = tostring(ts), [19] = tostring(tsp) }
    k = 0
    line = line:gsub("%S+", function(w) k = k + 1; return set[k] end)
    r.Undo_BeginBlock2(0)
    local t0 = r.time_precise()
    local done = r.SetTrackStateChunk(track, ch:sub(1, l1) .. line .. ch:sub(l2), false)
    d.act_chunk = { ok = done, ms = (r.time_precise() - t0) * 1000 }
    r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what, -1)
    return done
  end
  local ACT = {}
  DRAW.act = function(track, d, x0)
    local P = params(track, d)
    KD = false
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local t = function(sv) return trim(sv) end
    local sp, dp, stp = P["Trem Speed"], P["Trem Depth"], P["Trem Stereo"]
    local tsP, tpP = P["DONT timeSig"], P["DONT timespec"]
    local hz = sp and gv(track, d, sp) * 10 or 0
    local depth = dp and gv(track, d, dp) * 12 - 12 or -6
    local ster = stp and gv(track, d, stp) or 0
    local ts = tsP and math.floor(gv(track, d, tsP) * 5 + 0.5) or 0
    local tsp = tpP and math.floor(gv(track, d, tpP) * 2 + 0.5) or 0
    local bpm, tb = r.Master_GetTempo(), nil

    ds_group(track, d, P, gx, gy, 236, "TREMOLO", nil,
      { { 0, 0, "Trem Speed", "Speed", function(sv) return ("%.2f Hz"):format(hz) end },
        { 1, 0, "Trem Depth", "Depth", function(sv) return t(sv) .. " dB" end },
        { 2, 0, "Trem Stereo", "Stereo", function(sv) return ("%d%%"):format(math.floor(ster * 100 + 0.5)) end } },
      function(g, gy_)

        local a = ACT[d.st]
        if H.mouse.pressed and H.hit_rect(g + 22 - 15, gy_ + 40 - 15, 30, 30) then ACT[d.st] = { v0 = hz } end
        if a and not H.mouse.down then ACT[d.st] = nil
        elseif a and math.abs(hz - a.v0) > 1e-6 and ts > 0 then
          H.set(track, d.fx, tsP, 0); if tpP then H.set(track, d.fx, tpP, 0) end
          ts, tsp = 0, 0
        end
        for i = 1, 5 do
          local k = 6 - i
          local bx = g + 5 + (i - 1) * 24
          H.box(bx, gy_ + 68, 22, 12, ts == k and H.ONC or H.WHITE)
          H.label_box(bx, gy_ + 68, 22, 12, ACT_NOTE[k], 3, H.INK)
          if tsP and sp and H.mouse.pressed and not H.busy() and H.hit_rect(bx, gy_ + 68, 22, 12) then
            H.mouse.pressed = false
            M.act_note(track, d, k, tsp, M.act_hz(k, tsp, bpm), "speed " .. ACT_NOTE[k])
          end
        end
        for i, nm in ipairs({ "T", "D" }) do
          local bx = g + 5 + (i - 1) * 24
          H.box(bx, gy_ + 86, 22, 12, tsp == i and H.ONC or H.WHITE)
          H.label_box(bx, gy_ + 86, 22, 12, nm, 3, H.INK)
          if tpP and sp and ts > 0 and H.mouse.pressed and not H.busy() and H.hit_rect(bx, gy_ + 86, 22, 12) then
            local ns = tsp == i and 0 or i
            H.mouse.pressed = false
            M.act_note(track, d, ts, ns, M.act_hz(ts, ns, bpm), "speed " .. ACT_NOTE[ts] .. (ns == 1 and " triplet" or (ns == 2 and " dotted" or "")))
          end
        end

        tb = ts > 0 and M.act_bpm(ts, tsp, hz) or nil
        if tb then
          local off = math.abs(tb - bpm) > 0.05
          H.text(g + 55, ("at %.0f BPM"):format(tb), 3, off and 0xd2691e or 0x6a7a8a, gy_ + 92)
        end

        local x1, x2, y1, y2 = g + 132, g + 228, gy_ + 20, gy_ + 98
        H.box(x1, y1, x2 - x1, y2 - y1, H.WHITE)
        local aa = 2 ^ (depth / 6)
        local on = 1 - aa < 0.748




        local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
        local X1, X2 = ox + u(x1 + 6), ox + u(x2 - 6)
        local Yb, Yt = oy + u(WY(y2 - 6)), oy + u(WY(y1 + 6))
        local np = math.max(32, math.floor(X2 - X1 + 0.5))
        r.ImGui_DrawList_PushClipRect(dl, X1, oy + u(WY(y1 + 1)), X2, oy + u(WY(y2 - 1)), true)
        for ch = 2, 1, -1 do
          local pts = {}
          for s = -4, np + 4 do
            local ph = s / np * 3 * math.pi + (ch == 2 and ster * math.pi or 0)
            local gn = on and ((math.cos(ph) + 1) * aa / 2 + 1 - aa) or 1
            pts[#pts + 1] = X1 + (X2 - X1) * s / np
            pts[#pts + 1] = Yb - (Yb - Yt) * gn
          end
          H.curve(dl, pts, col(ch == 1 and 0x3a4a5a or 0xa9c4dc), (ch == 1 and 1.3 or 2) * (H.u(10000) / 10000))
        end
        r.ImGui_DrawList_PopClipRect(dl)
        H.text(x2 - 14, "L", 3, 0x3a4a5a, gy_ + 9, "c"); H.text(x2 - 5, "R", 3, 0x8fb0cc, gy_ + 9, "c")
      end)

    local g2 = gx + 242
    H.cell(g2, gy, 88, 107)
    H.text(g2 + 9, "ORDER", 3, 0x3a4a5a, gy + 9)
    local pre = P["Pre Switch"]
    if pre then
      local tp = gv(track, d, pre) > 0.5
      for i, nm in ipairs({ "Trem Pre", "Spring Pre" }) do
        local by = gy + 35 + (i - 1) * 18
        local lit = (i == 1) == tp
        H.box(g2 + 8, by, 72, 12, lit and H.ONC or H.WHITE)
        H.label_box(g2 + 8, by, 72, 12, nm, 3, H.INK)
        if not lit and H.mouse.pressed and not H.busy() and H.hit_rect(g2 + 8, by, 72, 12) then
          H.late_click(track, d, pre, i == 1 and 1 or 0, i == 1 and "trem pre" or "spring pre")
        end
      end
      H.text(g2 + 44, tp and "trem, spring" or "spring, trem", 3, 0x8a9bab, gy + 81, "c")
    end

    local g3 = g2 + 94
    ds_group(track, d, P, g3, gy, 128, "REVERB", nil, { { 0, 29 / 44, "Spring Reverb", "Reverb", " %" } },
      function(g, gy_)
        step_box(track, d, P["Spring Type"], g + 5, gy_ + 20, 118, "spring type", nil, function(k) return "Spring " .. (k + 1) end, 3)
        toggle(track, d, P["Spring Stereo"], g + 46, gy_ + 56, 76, "Stereo", nil, "spring stereo")
        toggle(track, d, P["DONT WetSolo"], g + 46, gy_ + 74, 76, "Wet Solo", nil, "wet solo")
      end)
    H.late_flush()
    d.st_view = { gy = gy, act_x = { trem = gx, order = g2, reverb = g3 }, act = { hz = hz, ts = ts, tsp = tsp, bpm = bpm, tb = tb } }
  end






  DRAW.tm = function(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local rm = (23 - up) / 44
    local t = function(sv) return trim(sv) end
    local num = d.name:match("Tape Machine (%d+)") or ""
    ds_group(track, d, P, gx, gy, 88, "", nil, { { 0, rm, "Input", "Input", t }, { 1, rm, "Output", "Output", t } },
      function(g, gy_) rx_power(track, d, P, g, gy_, "TAPE " .. num) end)
    ds_group(track, d, P, gx + 94, gy, 128, "RECORD", nil,
      { { 0, rm, "Bias Level", "Bias", t }, { 1, rm, "Rec Level", "Level", t }, { 2, rm, "HF Rec Adjust", "HF EQ", t } })
    local pk = { { 0, rm, "Play Level", "Level", t } }
    if P["LF Play Adjust"] then pk[#pk + 1] = { #pk, rm, "LF Play Adjust", "LF EQ", t } end
    pk[#pk + 1] = { #pk, rm, "HF Play Adjust", "HF EQ", t }

    ds_group(track, d, P, gx + 228, gy, 128, "PLAY", nil, pk, nil, #pk == 2 and 43 or nil)
    local g4 = gx + 362
    H.cell(g4, gy, 118, 107); M.loose(d, g4, gy, 118)
    H.text(g4 + 9, "TAPE", 3, KD and 0xa9b6c2 or 0x3a4a5a, gy + 9)
    local sp = P["Speed"]
    if sp then
      local s0 = select(2, r.TrackFX_FormatParamValueNormalized(track, d.fx, sp, 0, ""))
      local s1 = select(2, r.TrackFX_FormatParamValueNormalized(track, d.fx, sp, 1, ""))
      rx_pair(track, d, sp, g4 + 8, gy + 21, 102, trim(s0) .. " ips", trim(s1) .. " ips", "speed " .. trim(s0), "speed " .. trim(s1))
    end
    local tt = P["Tape Type"]
    if tt then
      local k = math.floor(gv(track, d, tt) * 3 + 0.5)
      for i = 0, 3 do
        local bx = g4 + 8 + i * 26
        local nm = trim(select(2, r.TrackFX_FormatParamValueNormalized(track, d.fx, tt, i / 3, "")))
        H.box(bx, gy + 38, 24, 12, k == i and H.ONC or H.WHITE)
        H.label_box(bx, gy + 38, 24, 12, nm, 3, H.INK)
        if k ~= i and H.mouse.pressed and not H.busy() and H.hit_rect(bx, gy + 38, 24, 12) then
          H.late_click(track, d, tt, i / 3, "tape type " .. nm)
        end
      end
    end
    rx_pair(track, d, P["Input Repro"], g4 + 8, gy + 55, 102, "Input", "Repro", "input", "repro")
    toggle(track, d, P["TrueStereo"], g4 + 8, gy + 72, 102, "True Stereo", nil, "true stereo")
    toggle(track, d, P["Transport Modeling"], g4 + 8, gy + 89, 102, "Transport", nil, "transport modeling")
    KD = false
    H.late_flush()
    d.st_view = { gy = gy, tm_x = { level = gx, record = gx + 94, play = gx + 228, tape = g4 }, tm_bias = P["Bias Level"], tm_lf = P["LF Play Adjust"] }
  end








  do
  M.RDSEL = M.RDSEL or {}
  local RD_CUBE = { function(v) return math.max(v, 0) ^ (1 / 3) end, function(t) return t ^ 3 end }
  local function rd_db(v) return v > 0 and 20 * math.log(2 * v, 10) or -math.huge end

  function M.rd_mix(track, d) return r.TrackFX_GetParamNormalized(track, d.fx, r.TrackFX_GetNumParams(track, d.fx) - 2) end

  function M.rd_echoes(track, d, P, n, bpm)
    local mix = M.rd_mix(track, d)
    local wet = rd_db(gv(track, d, P["Wet"])) + (mix > 0 and 20 * math.log(mix, 10) or -math.huge)
    local taps = {}
    for k = 1, n do
      local pre = k .. ": "
      local on = gv(track, d, P[pre .. "Enabled"]) > 0.5
      local L = gv(track, d, P[pre .. "Length (time)"]) * 10000 + gv(track, d, P[pre .. "Length (musical)"]) * 256 * 30000 / bpm
      local lv, fb = wet + rd_db(gv(track, d, P[pre .. "Volume"])), rd_db(gv(track, d, P[pre .. "Feedback"]))
      local e = {}
      if on then
        for j = 1, 32 do
          local db = lv + (j > 1 and (j - 1) * fb or 0)
          if db < -48 or (j > 1 and L <= 0) then break end
          e[#e + 1] = { L * j, db }
          if L * j > 20000 then break end
        end
      end
      taps[k] = { on = on, len = L, echoes = e }
    end
    return taps
  end
  DRAW.rd = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local rm = (23 - up) / 44
    local n = math.max(1, (r.TrackFX_GetNumParams(track, d.fx) - 5) // 10)
    local key = tostring(d.guid)
    local sel = math.min(M.RDSEL[key] or 1, n)
    local pre = sel .. ": "
    local bpm = r.Master_GetTempo()
    local t = function(sv) return trim(sv) end
    local dbf = function(sv) sv = trim(sv); return sv == "-inf" and "-inf" or (sv .. " dB") end
    local hzf = function(sv)
      local v = tonumber(trim(sv)) or 0
      if v <= 0 then return "Off" end
      return v >= 1000 and ("%.1fk"):format(v / 1000) or ("%d Hz"):format(math.floor(v + 0.5))
    end
    ds_group(track, d, P, gx, gy, 88, "MIX", nil, { { 0, rm, "Wet", "Wet", dbf }, { 1, rm, "Dry", "Dry", dbf } })

    local g2 = gx + 94
    local W2 = 220
    H.cell(g2, gy, W2, 107)
    H.text(g2 + 9, "ECHOES", 3, 0x3a4a5a, gy + 9)
    local mix = M.rd_mix(track, d)
    if mix < 0.995 then H.text(g2 + W2 - 9, ("FX mix %d%%"):format(math.floor(mix * 100 + 0.5)), 3, 0xc0702a, gy + 9, "r") end
    local taps = M.rd_echoes(track, d, P, n, bpm)
    local tend, lmax = 0, 0
    for _, tp in ipairs(taps) do
      if tp.on then lmax = math.max(lmax, tp.len) end
      for _, e in ipairs(tp.echoes) do tend = math.max(tend, e[1]) end
    end
    local tmax = math.max(tend * 1.08, lmax * 1.5, 100)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local px0, px1, py0, py1 = g2 + 10, g2 + W2 - 10, gy + 20, gy + 74
    r.ImGui_DrawList_AddRectFilled(dl, ox + u(px0), oy + u(WY(py0)), ox + u(px1), oy + u(WY(py1)), col(H.WHITE), 0)
    local function X(ms) return px0 + (px1 - px0) * ms / tmax end
    local function Y(db) return py1 - (py1 - py0) * math.max(0, math.min(1, (db + 48) / 54)) end
    local q = 60000 / bpm
    if tmax / q <= 32 then
      for j = 1, math.floor(tmax / q) do
        local x = X(j * q)
        r.ImGui_DrawList_AddLine(dl, ox + u(x), oy + u(WY(py0)), ox + u(x), oy + u(WY(py1)), col(0xe3e8ed), u(1))
      end
    end
    r.ImGui_DrawList_AddLine(dl, ox + u(px0), oy + u(WY(py1)), ox + u(px1), oy + u(WY(py1)), col(0xa9b6c2), u(1))
    local dry = (1 - mix) + mix * 2 * gv(track, d, P["Dry"])
    dry = dry > 0 and 20 * math.log(dry, 10) or -math.huge
    if dry > -48 then
      r.ImGui_DrawList_AddLine(dl, ox + u(px0), oy + u(WY(py1)), ox + u(px0), oy + u(WY(Y(dry))), col(0xc8d2dc), u(2))
    end
    for pass = 1, 2 do
      for k, tp in ipairs(taps) do
        if (k == sel) == (pass == 2) then
          local c = KD and KDC or (k == sel and 0x3fb36a or 0x8a9bab)
          for _, e in ipairs(tp.echoes) do
            if e[1] <= tmax then
              local x = X(e[1])
              r.ImGui_DrawList_AddLine(dl, ox + u(x), oy + u(WY(py1)), ox + u(x), oy + u(WY(Y(e[2]))), col(c), u(2))
            end
          end
        end
      end
    end
    local function tl(ms) return ms >= 1000 and ("%.2f s"):format(ms / 1000) or ("%d ms"):format(math.floor(ms + 0.5)) end
    H.text(px0, "0", 3, 0x8a9bab, gy + 82)
    H.text(px1, tl(tmax), 3, 0x8a9bab, gy + 82, "r")

    if n > 1 then
      for k = 1, math.min(n, 8) do
        local x = g2 + 8 + (k - 1) * 18
        H.box(x, gy + 89, 16, 12, k == sel and H.ONC or H.WHITE)
        H.label_box(x, gy + 89, 16, 12, tostring(k), 3, taps[k].on and H.INK or KDC)
        if H.mouse.pressed and not H.busy() and H.hit_rect(x, gy + 89, 16, 12) then M.RDSEL[key] = k; H.mouse.pressed = false end
      end
    end
    H.text(g2 + W2 - 9, (n > 1 and "" or "tap 1  ") .. tl(taps[sel].len), 3, taps[sel].on and 0x3a4a5a or KDC, gy + 95, "r")

    local g3 = g2 + W2 + 6
    ds_group(track, d, P, g3, gy, 128, "TAP " .. sel, pre .. "Enabled",
      { { 0, 0, pre .. "Length (time)", "Time", function(sv) return ("%d ms"):format(math.floor((tonumber(trim(sv)) or 0) + 0.5)) end, nil, RD_CUBE },
        { 1, 0, pre .. "Length (musical)", "x 1/8", t, nil, RD_CUBE }, { 2, 0, pre .. "Feedback", "Feedback", dbf },
        { 0, 1, pre .. "Volume", "Volume", dbf }, { 1, 1, pre .. "Pan", "Pan",
          function(sv) local v = tonumber(trim(sv)) or 0; return math.abs(v) < 0.005 and "C" or ((v < 0 and "L" or "R") .. math.floor(math.abs(v) * 100 + 0.5)) end }, { 2, 1, pre .. "Stereo width", "Width", t } })

    local g4 = g3 + 134
    local kd0 = KD
    KD = kd0 or gv(track, d, P[pre .. "Enabled"]) < 0.5
    ds_group(track, d, P, g4, gy, 128, "TONE", nil,
      { { 0, rm, pre .. "Lowpass", "Lowpass", hzf, nil, NG5_HZ }, { 1, rm, pre .. "Hipass", "Hipass", hzf, nil, NG5_HZ },
        { 2, rm, pre .. "Resolution", "Bits", t } })
    KD = false
    d.rd_view = { n = n, sel = sel, taps = taps, tmax = tmax, mix = mix }
    d.st_view = { gy = gy, rd_x = { mix = gx, echoes = g2, tap = g3, tone = g4 } }
  end
  end









  do
  M.RSP = M.RSP or {}
  M.RSDRAG = M.RSDRAG or {}
  local RS_N = 240
  function M.rs_peaks(file)
    local c = M.RSP[file]


    local now = r.time_precise()
    if c and (#c.pk > 0 or c.len == 0 or (c.tries or 0) >= 10 or now - (c.t or 0) < 1) then return c end
    c = { len = 0, pk = {}, t = now, tries = (c and c.tries or 0) + 1 }
    M.RSP[file] = c
    if not file or file == "" then return c end
    local src = r.PCM_Source_CreateFromFile(file)
    if not src then return c end
    c.len = r.GetMediaSourceLength(src)
    local nch = math.max(1, r.GetMediaSourceNumChannels(src))
    if c.len > 0 then
      local buf = r.new_array(RS_N * 2 * nch)
      local ret = r.PCM_Source_GetPeaks(src, RS_N / c.len, 0, nch, RS_N, 0, buf) & 0xfffff
      if ret == 0 and r.PCM_Source_BuildPeaks(src, 0) ~= 0 then
        local k = 0
        while r.PCM_Source_BuildPeaks(src, 1) ~= 0 and k < 400 do k = k + 1 end
        r.PCM_Source_BuildPeaks(src, 2)
        buf.clear()
        ret = r.PCM_Source_GetPeaks(src, RS_N / c.len, 0, nch, RS_N, 0, buf) & 0xfffff
      end
      local mx = 0
      for i = 0, ret - 1 do
        local v = 0
        for ch = 1, nch do v = math.max(v, math.abs(buf[i * nch + ch]), math.abs(buf[RS_N * nch + i * nch + ch])) end
        c.pk[i + 1] = v; mx = math.max(mx, v)
      end
      c.max = mx
    end
    r.PCM_Source_Destroy(src)
    return c
  end
  local RS_NOTE = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
  local function rs_note(sv) return M.note_name(tonumber(trim(sv)) or 0) end
  local RS_MODE = { [0] = "Free", "Sample", "Note" }


  function M.note_name(n)
    local ok, v = r.get_config_var_string("midioctoffs")
    n = math.floor(n + 0.5)
    return RS_NOTE[n % 12 + 1] .. (n // 12 - 1 + ((ok and tonumber(v) or 1) - 1))
  end

  M.RSDIR = M.RSDIR or {}
  function M.rs_folder(dir)
    local c = M.RSDIR[dir]
    if c and r.time_precise() - c.t < 2 then return c.files end
    local files, i = {}, 0
    while true do
      local f = r.EnumerateFiles(dir, i)
      if not f then break end
      local ext = f:match("%.([^%.]+)$")
      if ext and #ext <= 4 and ext:lower() ~= "mid" and r.IsMediaExtension(ext, false) then files[#files + 1] = f end
      i = i + 1
    end
    table.sort(files, function(a, b) return a:lower() < b:lower() end)
    M.RSDIR[dir] = { t = r.time_precise(), files = files }
    return files
  end


  function M.rs_set_file(track, rs, file, what)
    r.Undo_BeginBlock2(0)
    r.TrackFX_SetNamedConfigParm(track, rs, "FILE0", file)
    r.TrackFX_SetNamedConfigParm(track, rs, "DONE", "")
    r.TrackFX_SetParam(track, rs, 13, 0); r.TrackFX_SetParam(track, rs, 14, 1)
    local nm = file:match("([^\\/]+)%.[^%.\\/]*$") or file:match("[^\\/]*$")
    local okp, par = r.TrackFX_GetNamedConfigParm(track, rs, "parent_container")
    par = okp and tonumber(par)
    if par then
      local _, pn = r.TrackFX_GetNamedConfigParm(track, par, "renamed_name")
      local note = pn:match("^([A-G]#?%-?%d+): ")
      if note then
        r.TrackFX_SetNamedConfigParm(track, par, "renamed_name", note .. ": " .. nm)
        local filt = M.rdm_filter(track, par)
        if filt then r.SetTrackMIDINoteNameEx(0, track, math.floor(r.TrackFX_GetParam(track, filt, 0) + 0.5), -1, nm) end
      end
    end
    r.Undo_EndBlock2(0, "Tobo FX Rack: " .. (what or "sample") .. " " .. nm, -1)
  end

  function M.rs_step(track, rs, dir_)
    local _, file = r.TrackFX_GetNamedConfigParm(track, rs, "FILE0")
    local dir, base = (file or ""):match("^(.*)[\\/]([^\\/]+)$")
    if not dir then return end
    local files = M.rs_folder(dir)
    if #files == 0 then return end
    local k = 0
    for i, f in ipairs(files) do if f:lower() == base:lower() then k = i end end
    k = (k - 1 + dir_) % #files + 1
    if k < 1 then k = 1 end
    M.rs_set_file(track, rs, dir .. "/" .. files[k], dir_ < 0 and "previous sample" or "next sample")
    return files[k]
  end

  function M.drop_files(id, x, y, w, h)
    local ctx = H.ctx()
    local u = H.u

    local cx0, cy0 = r.ImGui_GetCursorPos(ctx)
    r.ImGui_SetCursorScreenPos(ctx, H.ox() + u(x), H.oy() + u(WY(y)))
    r.ImGui_InvisibleButton(ctx, id, math.max(1, u(w)), math.max(1, u(WY(y + h) - WY(y))))
    local got = nil
    if r.ImGui_BeginDragDropTarget(ctx) then
      local ok, n = r.ImGui_AcceptDragDropPayloadFiles(ctx)
      if ok then
        got = {}
        for i = 0, n - 1 do local _, f = r.ImGui_GetDragDropPayloadFile(ctx, i); got[#got + 1] = f end
      end
      r.ImGui_EndDragDropTarget(ctx)
    end
    r.ImGui_SetCursorPos(ctx, cx0, cy0)
    return got
  end






  DRAW.rsy = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    local num = function(p) return tonumber(trim(shown(track, d, P[p])):match("^[-+]?[%d%.]+")) end
    local ms = function(sv) sv = trim(sv); return sv:match("^[-%d%.]+$") and (sv .. " ms") or sv end
    local dbf = function(sv) sv = trim(sv); return sv:match("inf") and "-inf" or (sv .. " dB") end
    local ct = function(sv) sv = trim(sv); return sv:match("^[-%d%.]+$") and (sv .. " ct") or sv end
    local W1 = 170
    ds_group(track, d, P, gx, gy, W1, "ENVELOPE", nil, {
      { 0, 1, "Attack", "Att", ms }, { 1, 1, "Decay", "Dec", ms }, { 2, 1, "Sustain", "Sus", dbf }, { 3, 1, "Release", "Rel", ms },
    }, function(x, y)
      local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
      local L, R, T, B = x + 10, x + W1 - 10, y + 18, y + 58
      local a, dc, rl = math.max(0, num("Attack") or 0), math.max(0, num("Decay") or 0), math.max(0, num("Release") or 0)
      local sv = trim(shown(track, d, P["Sustain"]))
      local sdb = sv:match("inf") and -math.huge or (tonumber(sv:match("^[-+]?[%d%.]+")) or 0)
      local function Yd(db) return B - (B - T) * math.max(0, math.min(1, (db + 48) / 54)) end
      local hold = 0.22 * (R - L)
      local sa, sd, sr = math.sqrt(a), math.sqrt(dc), math.sqrt(rl)
      local tot = math.max(1e-6, sa + sd + sr)
      local span = (R - L) - hold
      local xa = L + span * sa / tot
      local xd = xa + span * sd / tot
      local xh = xd + hold
      local pts = { { L, B }, { xa, Yd(0) } }

      for j = 1, 12 do pts[#pts + 1] = { xa + (xd - xa) * j / 12, Yd(0 + (math.max(-48, sdb) - 0) * j / 12) } end
      pts[#pts + 1] = { xh, Yd(math.max(-48, sdb)) }
      pts[#pts + 1] = { R, B }
      r.ImGui_DrawList_AddLine(dl, ox + u(L), oy + u(WY(B)), ox + u(R), oy + u(WY(B)), col(0xa9b6c2), u(1))
      r.ImGui_DrawList_AddLine(dl, ox + u(L), oy + u(WY(Yd(0))), ox + u(R), oy + u(WY(Yd(0))), col(0xe3e8ed), u(1))
      local flat = {}
      for _, p in ipairs(pts) do flat[#flat + 1] = ox + u(p[1]); flat[#flat + 1] = oy + u(WY(p[2])) end
      H.curve(dl, flat, col(0x2f7fd6), 2 * H.LNp())
    end, 22)
    local g2 = gx + W1 + 6
    ds_group(track, d, P, g2, gy, W1, "OSC", nil, {
      { 0, 0, "Square mix", "Square" }, { 1, 0, "Saw mix", "Saw" }, { 2, 0, "Triangle mix", "Tri" }, { 3, 0, "Extra sine mix", "Sine" },
      { 0, 1, "Pulse Width", "PW" }, { 3, 1, "Extra sine tuning", "Sine tune", ct },
    }, nil, 22)
    local g3 = g2 + W1 + 6
    ds_group(track, d, P, g3, gy, 88, "OUT", nil, {
      { 0, 0, "Global detune", "Detune", ct }, { 1, 0, "Portamento", "Porta", ms }, { 0, 1, "Volume", "Volume", dbf },
    })
  end



  DRAW.tch = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    for v = 1, 3 do
      local pre = "Voice " .. v .. " "
      local g = gx + (v - 1) * 94
      local sp = P[pre .. "BPM Sync"]
      local sync = sp and gv(track, d, sp) > 0.5
      ds_group(track, d, P, g, gy, 88, "VOICE " .. v, pre .. "On", {
        { 0, 0, pre .. "Amount", "Amount" }, { 1, 0, sync and (pre .. "Rate Sync") or (pre .. "Rate"), "Rate" },
        { 0, 1, pre .. "Pan", "Pan" }, { 1, 1, pre .. "Phase", "Phase" },
      }, function(x, y)
        if not sp then return end
        H.box(x + 88 - 34, y + 3, 30, 12, sync and H.ONC or H.WHITE); H.label_box(x + 88 - 34, y + 3, 30, 12, "Sync", 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(x + 88 - 34, y + 3, 30, 12) then
          r.Undo_BeginBlock2(0); H.set(track, d.fx, sp, sync and 0 or 1)
          r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " voice " .. v .. " sync " .. (sync and "off" or "on"), -1); H.mouse.pressed = false
        end
      end)
    end
    local g4 = gx + 3 * 94
    local stp = P["Stereo"]
    ds_group(track, d, P, g4, gy, 88, "MAIN", nil, {
      { 0, 0, "In", "In" }, { 1, 0, "Out", "Out" }, { 0, 1, "Feedback", "Feedback" },
    }, function(x, y)
      if not stp then return end
      local st = gv(track, d, stp) > 0.5
      local bx, by = x + 64 - 16, y + 84 - 6
      H.box(bx, by, 32, 12, H.WHITE); H.label_box(bx, by, 32, 12, st and "Stereo" or "Mono", 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, 32, 12) then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, stp, st and 0 or 1)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. (st and "mono" or "stereo"), -1); H.mouse.pressed = false
      end
    end)
  end





  function M.arp_steps(mode, nvar, vars, held, n)
    local dir = (mode & 1) == 1 and 1 or -1
    local alt = (mode & 2) == 2
    local on = {}
    for _, h in ipairs(held) do on[h] = true end
    local pos, vp, out = 0, 1000, {}
    local function var(v)
      local x = v == 1 and vars[1] or v == 2 and vars[2] or v == 3 and vars[3] or 0
      return math.floor(x + 0.5)
    end
    for _ = 1, n do
      local note
      if not alt then
        vp = vp + 1
        if vp > nvar or not on[pos] then
          vp = 0
          for _ = 1, 128 do
            pos = pos + dir
            if pos > 127 then pos = 0 elseif pos < 0 then pos = 127 end
            if on[pos] then note = pos; break end
          end
        else
          note = pos + var(vp)
          if note < 0 or note > 127 then note = nil end
        end
      else
        for _ = 1, 128 do
          pos = pos + dir
          local wrapped = false
          if pos > 127 then pos, wrapped = 0, true elseif pos < 0 then pos, wrapped = 127, true end
          if wrapped then vp = vp + 1; if vp > nvar then vp = 0 end end
          if on[pos] then note = pos + var(vp); break end
        end
      end
      out[#out + 1] = note or false
    end
    return out
  end
  DRAW.arp = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    local function num(name) return tonumber(trim(shown(track, d, P[name])):match("^[-+]?[%d%.]+")) or 0 end
    local mode = math.floor(num("Mode") + 0.5)
    local sm = trim(shown(track, d, P["Mode"]))
    for i, nm in ipairs({ "Down", "Up", "Down Alt", "Up Alt" }) do if sm == nm then mode = i - 1 end end
    local nvar = math.floor(num("Number Of Variants") + 0.5)
    local vars = { num("Variant 1"), num("Variant 2"), num("Variant 3") }
    local len = math.max(0.05, math.min(1, num("Note Length")))
    local rate = num("Rate (x BPM)")

    local W1 = 240
    ds_group(track, d, P, gx, gy, W1, "PATTERN", nil, {}, function(x, y)
      local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
      H.text(x + W1 - 9, "example: C E G held", 3, 0x8a9bab, y + 9, "r")
      local steps = M.arp_steps(mode, nvar, vars, { 60, 64, 67 }, 16)
      local lo, hi = 127, 0
      for _, s in ipairs(steps) do if s then lo = math.min(lo, s); hi = math.max(hi, s) end end
      if hi < lo then lo, hi = 60, 67 end
      lo, hi = lo - 1, hi + 1
      local L, R, T, B = x + 10, x + W1 - 10, y + 20, y + 92
      local rows = hi - lo + 1
      local rh = (B - T) / rows
      for k = 0, rows - 1 do
        local p = hi - k
        local black = ({ [1] = true, [3] = true, [6] = true, [8] = true, [10] = true })[p % 12]
        if black then r.ImGui_DrawList_AddRectFilled(dl, ox + u(L), oy + u(WY(T + k * rh)), ox + u(R), oy + u(WY(T + (k + 1) * rh)), col(0xe9edf1), 0) end
      end
      local sw = (R - L) / 16
      for j = 0, 16 do
        local X = L + j * sw
        r.ImGui_DrawList_AddLine(dl, ox + u(X), oy + u(WY(T)), ox + u(X), oy + u(WY(B)), col(j % 4 == 0 and 0xb9c4cf or 0xdde3e9), u(1))
      end
      for j, s in ipairs(steps) do
        if s then
          local k = hi - s
          local X0 = L + (j - 1) * sw + 1
          r.ImGui_DrawList_AddRectFilled(dl, ox + u(X0), oy + u(WY(T + k * rh) + 0.5), ox + u(X0 + math.max(1, sw * len - 1.5)), oy + u(WY(T + (k + 1) * rh) - 0.5), col(0x2f7fd6), u(1))
        end
      end
      local per = rate > 0 and (1 / rate) or 0
      H.text(x + 10, rate > 0 and ("a step = %s beat"):format((("%.3f"):format(per):gsub("0+$", ""):gsub("%.$", ""))) or "Rate 0: stopped", 3, 0x6a7a8a, y + 100)
    end)

    local g2 = gx + W1 + 6
    local W2 = 170
    ds_group(track, d, P, g2, gy, W2, "ARP", nil, {
      { 0, 0, "Rate (x BPM)", "Rate", function(sv) return trim(sv) .. "x" end },
      { 1, 0, "Note Length", "Length" },
      { 2, 0, "Velocity (0=use played velocity)", "Velocity", function(sv) sv = trim(sv); return sv == "0" and "played" or sv end },
    }, function(x, y)
      local mp = P["Mode"]
      if not mp then return end
      for i, nm in ipairs({ "Down", "Up", "Dn Alt", "Up Alt" }) do
        local bx, by = x + 6 + (i - 1) * 40, y + 84 - 6
        local sel = mode == i - 1
        H.box(bx, by, 37, 12, sel and H.ONC or H.WHITE); H.label_box(bx, by, 37, 12, nm, 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, 37, 12) then
          r.Undo_BeginBlock2(0); H.set(track, d.fx, mp, (i - 1) / 3)
          r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " mode " .. nm, -1); H.mouse.pressed = false
        end
      end
      H.text(x + 9, "MODE", 3, 0x3a4a5a, y + 66)
    end, 22)

    local g3 = g2 + W2 + 6
    ds_group(track, d, P, g3, gy, W2, "VARIANTS", nil, {
      { 0, 1, "Variant 1", "Var 1", " st" }, { 1, 1, "Variant 2", "Var 2", " st" }, { 2, 1, "Variant 3", "Var 3", " st" },
    }, function(x, y)
      local np = P["Number Of Variants"]
      if not np then return end
      H.text(x + 9, "COUNT", 3, 0x3a4a5a, y + 30)
      for i = 0, 3 do
        local bx, by = x + 52 + i * 26, y + 24
        local sel = nvar == i
        H.box(bx, by, 23, 12, sel and H.ONC or H.WHITE); H.label_box(bx, by, 23, 12, tostring(i), 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, 23, 12) then
          r.Undo_BeginBlock2(0); H.set(track, d.fx, np, i / 3)
          r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " variants " .. i, -1); H.mouse.pressed = false
        end
      end
    end, 22)
  end



  function M.nchoice(track, d, P, name, labels, x, y, bw, i0, what, gap)
    local p = P[name]
    if not p then return end
    local v, lo, hi = r.TrackFX_GetParam(track, d.fx, p)
    local idx = math.floor(v - lo + 0.5)
    i0 = i0 or 0
    for i, lab in ipairs(labels) do
      local bx = x + (i - 1) * (bw + (gap or 3))
      local k = i0 + i - 1
      H.box(bx, y, bw, 12, idx == k and H.ONC or H.WHITE); H.label_box(bx, y, bw, 12, lab, 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, y, bw, 12) then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, p, k / math.max(1, hi - lo))
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. (what or name) .. " " .. lab, -1); H.mouse.pressed = false
      end
    end
  end
  function M.nswitch(track, d, P, name, label, x, y, w)
    local p = P[name]
    if not p then return end
    local on = gv(track, d, p) > 0.5
    H.box(x, y, w, 12, on and H.ONC or H.WHITE); H.label_box(x, y, w, 12, label, 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then
      r.Undo_BeginBlock2(0); H.set(track, d.fx, p, on and 0 or 1)
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. label .. (on and " off" or " on"), -1); H.mouse.pressed = false
    end
    return on
  end
  function M.nstep(track, d, P, name, x, y, w, what)
    local p = P[name]
    if not p then return end
    local v, lo, hi = r.TrackFX_GetParam(track, d.fx, p)
    H.box(x, y, w, 12, H.WHITE); H.label_box(x, y, w, 12, trim(shown(track, d, p)), 3, H.INK)
    chevs(x, y, w)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then
      local mx = H.mouse.x / (H.u(10000) / 10000)
      local nv = v + ((mx < x + w / 2) and -1 or 1)
      if nv > hi then nv = lo elseif nv < lo then nv = hi end
      r.Undo_BeginBlock2(0); H.set(track, d.fx, p, (nv - lo) / math.max(1, hi - lo))
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. (what or name), -1); H.mouse.pressed = false
    end
  end
  function M.nval(track, d, P, name) local p = P[name]; return p and (r.TrackFX_GetParam(track, d.fx, p)) or 0 end
  M.NCOL = { blue = 0x2f7fd6, orange = 0xe0892f, purple = 0x8a5fd0, green = 0x3fb36a, grey = 0xc3cbd4 }
  function M.nrect(x0, y0, x1, y1, c)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    M.block(x0, x1, y0, y1)
    r.ImGui_DrawList_AddRectFilled(dl, ox + u(x0), oy + u(FL.WQ(y0)), ox + u(x1), oy + u(FL.WQ(y1)), col(c), u(1))
  end
  function M.nframe(x0, y0, x1, y1, c)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    M.block(x0, x1, y0, y1)
    r.ImGui_DrawList_AddRect(dl, ox + u(x0), oy + u(FL.WQ(y0)), ox + u(x1), oy + u(FL.WQ(y1)), col(c), u(1), 0, u(1))
  end


  function M.nkeys(x, y, w, h, fill, click)
    local WK = { 0, 2, 4, 5, 7, 9, 11 }
    local kw = w / 7
    for i, pc in ipairs(WK) do
      local kx = x + (i - 1) * kw
      M.nrect(kx + 0.5, y, kx + kw - 0.5, y + h, fill(pc) or 0xffffff)
      M.nframe(kx + 0.5, y, kx + kw - 0.5, y + h, 0x8a9bab)
    end
    local BK = { { 1, 1 }, { 3, 2 }, { 6, 4 }, { 8, 5 }, { 10, 6 } }
    for _, b in ipairs(BK) do
      local kx = x + b[2] * kw - kw * 0.3
      M.nrect(kx, y, kx + kw * 0.6, y + h * 0.6, fill(b[1]) or 0x2b3440)
    end
    if click and H.mouse.pressed and not H.busy() then
      for _, b in ipairs(BK) do
        local kx = x + b[2] * kw - kw * 0.3
        if H0.hit_rect(kx, WY(y), kw * 0.6, WY(y + h * 0.6) - WY(y)) then click(b[1]); H.mouse.pressed = false; return end
      end
      for i, pc in ipairs(WK) do
        if H0.hit_rect(x + (i - 1) * kw, WY(y), kw, WY(y + h) - WY(y)) then click(pc); H.mouse.pressed = false; return end
      end
    end
  end
  function M.nset_idx(track, d, P, name, k, what)
    local p = P[name]
    if not p then return end
    local _, lo, hi = r.TrackFX_GetParam(track, d.fx, p)
    r.Undo_BeginBlock2(0); H.set(track, d.fx, p, k / math.max(1, hi - lo))
    r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what, -1)
  end
  M.NOTE = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }




  DRAW.nhs = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    local W1 = 230
    ds_group(track, d, P, gx, gy, W1, "CYCLE", nil, {}, function(x, y)
      H.text(x + 9, "LENGTH", 3, 0x6a7a8a, y + 27)
      M.nchoice(track, d, P, "Length", { "1/4", "1/2", "1 Bar", "2 Bars" }, x + 52, y + 21, 40, 0, "length")
      H.text(x + 9, "SPEED", 3, 0x6a7a8a, y + 44)
      M.nchoice(track, d, P, "Speed", { "1/2", "1/4", "2/3" }, x + 52, y + 38, 40, 0, "speed")
      M.nswitch(track, d, P, "Pitch Keep", "Pitch Keep", x + 52 + 3 * 43, y + 38, 40)
      if P["Sync"] then
        H.text(x + 9, "SYNC", 3, 0x6a7a8a, y + 61)
        M.nchoice(track, d, P, "Sync", { "Song position", "Play start / loop" }, x + 52, y + 55, 80, 0, "sync")
      end

      local sp = ({ 0.5, 0.25, 2 / 3 })[math.floor(M.nval(track, d, P, "Speed") + 0.5) + 1] or 0.5
      local L, R = x + 52, x + W1 - 10
      local wrec = (R - L) * sp
      H.text(x + 9, "IN", 3, 0x6a7a8a, y + 77); H.text(x + 9, "OUT", 3, 0x6a7a8a, y + 92)
      M.nrect(L, y + 72, R, y + 82, 0xe3e8ed); M.nrect(L, y + 72, L + wrec, y + 82, M.NCOL.blue)
      H.text(L + wrec / 2, "rec", 3, 0xffffff, y + 77, "c")
      M.nrect(L, y + 87, R, y + 97, 0x9ec3ea)
      H.text((L + R) / 2, ("plays the rec at %s"):format(trim(shown(track, d, P["Speed"]))), 3, H.INK, y + 92, "c")
    end)
    ds_group(track, d, P, gx + W1 + 6, gy, 130, "TONE", nil, {
      { 0, 0, "Tone (Hz)", "Tone", " Hz" }, { 1, 0, "Mix (%)", "Mix", "%" }, { 0, 1, "Sync Offset (beats)", "Offset" },
    })
  end





  function M.slicer_pattern(seedv, pat, var, ns, revc, repc, spdc)
    local seed = seedv * 7919 + 13
    local function prand(x)
      seed = seed * 16807; seed = seed - math.floor(seed / 2147483647) * 2147483647
      return seed / 2147483648 * x
    end
    for _ = 1, 4 do prand(1) end
    local ua, up, ur, uq, us, uh = {}, {}, {}, {}, {}, {}
    local src, rv, rp, bs, spd = {}, {}, {}, {}, {}
    for j = 0, ns - 1 do
      ua[j] = prand(100); up[j] = prand(1); ur[j] = prand(100); uq[j] = prand(100)
      src[j] = j; rv[j] = 0; rp[j] = 0; bs[j] = 0
    end
    for j = 0, ns - 1 do us[j] = prand(100); uh[j] = prand(1) end
    if pat == 1 then
      local lst, prm, m = {}, {}, 0
      for j = 0, ns - 1 do if ua[j] < var then lst[m] = j; prm[m] = j; m = m + 1 end end
      local i = m - 1
      while i >= 1 do
        local k = math.floor(up[lst[i]] * (i + 1))
        prm[i], prm[k] = prm[k], prm[i]
        i = i - 1
      end
      for i2 = 0, m - 1 do src[lst[i2]] = prm[i2] end
    elseif pat == 2 then
      for j = 0, ns - 1, 2 do if ua[j] < var then src[j] = j + 1; src[j + 1] = j; rv[j] = 1; rv[j + 1] = 1 end end
    elseif pat == 3 then
      for j = 1, ns - 1 do if ua[j] < var then src[j] = src[j - 1] end end
    elseif pat == 4 then
      for j = 1, ns - 1 do if ua[j] < var then bs[j] = 1 end end
    elseif pat == 5 then
      for j = 0, ns - 1 do if ua[j] < var then src[j] = math.floor(up[j] * ns) end end
    end
    for j = 0, ns - 1 do
      if bs[j] == 1 then rv[j] = 0 else
        if ur[j] < revc then rv[j] = 1 end
        rp[j] = uq[j] < repc and 1 or 0
      end
      spd[j] = (bs[j] == 0 and rp[j] == 0 and us[j] < spdc) and (uh[j] < 0.5 and 1 or 2) or 0
    end
    return { src = src, rv = rv, rp = rp, bs = bs, spd = spd }
  end
  DRAW.nsl = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    local W1 = 270
    local pat = math.floor(M.nval(track, d, P, "Pattern") + 0.5)
    local ns = ({ 8, 16, 32 })[math.floor(M.nval(track, d, P, "Slices") + 0.5) + 1] or 16
    local T = M.slicer_pattern(math.floor(M.nval(track, d, P, "Seed") + 0.5), pat, M.nval(track, d, P, "Variation (%)"), ns,
      M.nval(track, d, P, "Reverse Chance (%)"), M.nval(track, d, P, "Repeat Chance (%)"), M.nval(track, d, P, "Speed Chance (%)"))
    ds_group(track, d, P, gx, gy, W1, "PATTERN", nil, {}, function(x, y)
      local L, R = x + 10, x + W1 - 10
      local cw = (R - L) / ns
      for j = 0, ns - 1 do
        local cx = L + j * cw
        local c = 0xffffff
        if T.bs[j] == 1 then c = 0xd9ccf2 elseif T.src[j] ~= j or T.rv[j] == 1 then c = 0xcfe0f4 end
        if T.spd[j] > 0 then c = 0xd8efe0 end
        M.nrect(cx + 0.5, y + 18, cx + cw - 0.5, y + 46, c)
        M.nframe(cx + 0.5, y + 18, cx + cw - 0.5, y + 46, 0xa9b6c2)
        if ns <= 16 then H.text(cx + cw / 2, tostring(T.src[j] + 1), 3, H.INK, y + 25, "c") end
        local tag = T.bs[j] == 1 and "@" or T.rp[j] == 1 and "R" or T.spd[j] == 1 and "/2" or T.spd[j] == 2 and "x2" or nil
        if tag and ns <= 16 then H.text(cx + cw / 2, tag, 3, T.bs[j] == 1 and M.NCOL.purple or 0x3a4a5a, y + 39, "c") end
        if T.rv[j] == 1 then M.nrect(cx + 1.5, y + 44, cx + cw - 1.5, y + 45.5, M.NCOL.orange) end
      end
      H.text(x + 9, "PATTERN", 3, 0x6a7a8a, y + 58)
      M.nchoice(track, d, P, "Pattern", { "Straight", "Shuffle", "Rev Pairs" }, x + 52, y + 52, 62, 0, "pattern")
      M.nchoice(track, d, P, "Pattern", { "Stutter", "Backspin", "Random" }, x + 52, y + 67, 62, 3, "pattern")
      H.text(x + 9, "SLICES", 3, 0x6a7a8a, y + 88)
      M.nchoice(track, d, P, "Slices", { "8", "16", "32" }, x + 52, y + 82, 26, 0, "slices")
      H.text(x + 146, "REROLL", 3, 0x6a7a8a, y + 88)
      M.nstep(track, d, P, "Reroll", x + 180, y + 82, 80, "reroll")
    end)
    ds_group(track, d, P, gx + W1 + 6, gy, 128, "AMOUNTS", nil, {
      { 0, 0, "Variation (%)", "Variation", "%" }, { 1, 0, "Reverse Chance (%)", "Reverse", "%" }, { 2, 0, "Repeat Chance (%)", "Repeat", "%" },
      { 0, 1, "Speed Chance (%)", "Speed", "%" }, { 1, 1, "Gate (%)", "Gate", "%" }, { 2, 1, "Mix (%)", "Mix", "%" },
    })
    ds_group(track, d, P, gx + W1 + 6 + 128 + 6, gy, 88, "SEED", nil, { { 0, 0, "Seed", "Seed" }, P["Cut Early (ms)"] and { 0, 1, "Cut Early (ms)", "Cut early", " ms" } })
  end




  M.SFX = { "-", "Rep", "Rev", "Flt", "Gate", "Stop", "P-", "P+", "Crsh" }
  DRAW.nsf = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    local W1 = 300
    local nst = math.floor(M.nval(track, d, P, "Steps") + 0.5)
    ds_group(track, d, P, gx, gy, W1, "STEPS", nil, {}, function(x, y)
      local L = x + 10
      local cw, ch = (W1 - 20) / 8, 22
      for k = 1, 16 do
        local p = P["Step " .. k]
        if p then
          local v = math.floor((r.TrackFX_GetParam(track, d.fx, p)) + 0.5)
          local cx, cy = L + ((k - 1) % 8) * cw, y + 18 + ((k - 1) // 8) * (ch + 4)
          local on = k <= nst
          M.nrect(cx + 1, cy, cx + cw - 1, cy + ch, v > 0 and (on and 0xcfe0f4 or 0xe9edf1) or (on and 0xffffff or 0xf4f6f8))
          M.nframe(cx + 1, cy, cx + cw - 1, cy + ch, on and 0x8a9bab or 0xc9d2db)
          H.text(cx + 4, tostring(k), 3, 0xa9b6c2, cy + 5)
          H.text(cx + cw / 2, M.SFX[v + 1] or "?", 3, on and H.INK or 0xa9b6c2, cy + 14, "c")
          if H.mouse.pressed and not H.busy() and H0.hit_rect(cx + 1, WY(cy), cw - 2, WY(cy + ch) - WY(cy)) then
            local mx = H.mouse.x / (H.u(10000) / 10000)
            local nv = (v + ((mx < cx + cw * 0.7) and 1 or -1)) % 9
            M.nset_idx(track, d, P, "Step " .. k, nv, "step " .. k .. " " .. M.SFX[nv + 1])
            H.mouse.pressed = false
          end
        end
      end
      H.text(x + 9, "STEP", 3, 0x6a7a8a, y + 78)
      M.nchoice(track, d, P, "Step Length", { "1/8", "1/16", "1/32", "1/8T", "1/16T" }, x + 52, y + 72, 36, 0, "step length")
      H.text(x + 9, "REPEAT", 3, 0x6a7a8a, y + 94)
      M.nchoice(track, d, P, "Repeat Size", { "1/16", "1/32", "1/64" }, x + 52, y + 88, 36, 0, "repeat size")
      M.nswitch(track, d, P, "MIDI Trigger", "MIDI Trigger", x + 52 + 3 * 39 + 8, y + 88, 70)
    end)
    ds_group(track, d, P, gx + W1 + 6, gy, 128, "FX", nil, {
      { 0, 0, "Steps", "Steps" }, { 1, 0, "Swing (%)", "Swing", "%" }, { 2, 0, "Filter (Hz)", "Filter", " Hz" },
      { 0, 1, "Crush (%)", "Crush", "%" }, { 1, 1, "Pitch (semitones)", "Pitch", " st" }, { 2, 1, "Mix (%)", "Mix", "%" },
    })
    ds_group(track, d, P, gx + W1 + 6 + 128 + 6, gy, 128, "GENERATE", nil, {
      { 0, 1, "Density (%)", "Density", "%" }, { 1, 1, "Seed", "Seed" },
    }, function(x, y)
      M.nswitch(track, d, P, "Generate", "Generate", x + 64, y + 3, 56)
      M.nstep(track, d, P, "Style", x + 9, y + 26, 110, "style")
    end)
  end


  DRAW.nfz = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    ds_group(track, d, P, gx, gy, 110, "FREEZE", nil, {}, function(x, y)
      local p = P["Freeze"]
      if not p then return end
      local on = gv(track, d, p) > 0.5
      H.box(x + 10, y + 30, 90, 46, on and 0x9ec3ea or H.WHITE)
      H.label_box(x + 10, y + 30, 90, 46, on and "Frozen" or "Freeze", 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(x + 10, y + 30, 90, 46) then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, p, on and 0 or 1)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. (on and " off" or " frozen"), -1); H.mouse.pressed = false
      end
    end)
    ds_group(track, d, P, gx + 116, gy, 88, "SOUND", nil, {
      { 0, 0, "Fade (ms)", "Fade", " ms" }, { 1, 0, "Smear (%)", "Smear", "%" },
      { 0, 1, "Level (dB)", "Level", " dB" }, { 1, 1, "Mix (%)", "Mix", "%" },
    })
  end


  DRAW.nnt = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    ds_group(track, d, P, gx, gy, 190, "LISTEN", nil, {}, function(x, y)
      M.nchoice(track, d, P, "Listen", { "Main", "Sidechain", "Difference" }, x + 9, y + 21, 55, 0, "listen")
      H.text(x + 9, "ALIGN", 3, 0x6a7a8a, y + 44)
      M.nchoice(track, d, P, "Align", { "Manual", "Auto" }, x + 60, y + 38, 55, 0, "align")
      H.text(x + 9, "POLARITY", 3, 0x6a7a8a, y + 61)
      M.nchoice(track, d, P, "Polarity", { "Normal", "Inverted" }, x + 60, y + 55, 55, 0, "polarity")
      H.text(x + 9, "main: 1/2   sidechain: 3/4", 3, 0x8a9bab, y + 84)
    end)
    ds_group(track, d, P, gx + 196, gy, 128, "TRIM", nil, {
      { 0, 0, "Range (ms)", "Range", " ms" }, { 1, 0, "Offset (samples)", "Offset", " smp" }, { 2, 0, "Trim (dB)", "Trim", " dB" },
    })
  end


  DRAW.nts = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    ds_group(track, d, P, gx, gy, 240, "SIGNAL", nil, {}, function(x, y)
      M.nchoice(track, d, P, "Signal", { "Sine", "Sweep", "Pink", "White", "Polarity" }, x + 9, y + 21, 42, 0, "signal")
      H.text(x + 9, "CHANNELS", 3, 0x6a7a8a, y + 44)
      M.nchoice(track, d, P, "Channels", { "Both", "Left", "Right" }, x + 64, y + 38, 42, 0, "channels")
      M.nswitch(track, d, P, "Invert Right", "Invert Right", x + 9, y + 60, 80)
      M.nswitch(track, d, P, "Pass Input", "Pass Input", x + 95, y + 60, 80)
    end)
    ds_group(track, d, P, gx + 246, gy, 128, "LEVEL", nil, {
      { 0, 0, "Frequency (Hz)", "Freq", " Hz" }, { 1, 0, "Level (dBFS)", "Level", " dB" }, { 2, 0, "Sweep Time (s)", "Sweep", " s" },
    })
  end



  M.NULL_SCALES = { { 0, 2, 4, 5, 7, 9, 11 }, { 0, 2, 3, 5, 7, 8, 10 }, { 0, 2, 3, 5, 7, 8, 11 }, { 0, 2, 3, 5, 7, 9, 11 },
    { 0, 2, 3, 5, 7, 9, 10 }, { 0, 1, 3, 5, 7, 8, 10 }, { 0, 2, 4, 6, 7, 9, 11 }, { 0, 2, 4, 5, 7, 9, 10 },
    { 0, 1, 3, 5, 6, 8, 10 }, { 0, 2, 4, 7, 9 }, { 0, 3, 5, 7, 10 }, { 0, 3, 5, 6, 7, 10 } }
  DRAW.nsc = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    local key = math.floor(M.nval(track, d, P, "Key") + 0.5)
    local sc = M.NULL_SCALES[math.floor(M.nval(track, d, P, "Scale") + 0.5) + 1] or M.NULL_SCALES[1]
    local inset = {}
    for _, iv in ipairs(sc) do inset[(key + iv) % 12] = true end
    ds_group(track, d, P, gx, gy, 250, "SCALE", nil, {}, function(x, y)
      M.nkeys(x + 10, y + 18, 150, 44, function(pc)
        if pc == key then return 0x2f7fd6 end
        if inset[pc] then return 0x9ec3ea end
      end, function(pc) M.nset_idx(track, d, P, "Key", pc, "key " .. M.NOTE[pc + 1]) end)
      H.text(x + 168, "KEY " .. M.NOTE[key + 1], 3, H.INK, y + 24)
      M.nstep(track, d, P, "Scale", x + 168, y + 34, 74, "scale")
      H.text(x + 9, "MODE", 3, 0x6a7a8a, y + 76)
      M.nchoice(track, d, P, "Mode", { "Nearest", "Up", "Down", "White", "Filter" }, x + 40, y + 70, 39, 0, "mode", 2)
    end)
    ds_group(track, d, P, gx + 256, gy, 88, "SHIFT", nil, {
      { 0, 0, "Transpose (st)", "Transpose", " st" }, { 1, 0, "Octave", "Octave" },
    })
  end




  DRAW.nch = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    local key = math.floor(M.nval(track, d, P, "Key") + 0.5)
    local sc = M.NULL_SCALES[math.floor(M.nval(track, d, P, "Scale") + 0.5) + 1] or M.NULL_SCALES[1]
    local inset = {}
    for _, iv in ipairs(sc) do inset[(key + iv) % 12] = true end
    local W1 = 230
    ds_group(track, d, P, gx, gy, W1, "KEY", nil, {}, function(x, y)
      M.nkeys(x + 10, y + 18, 120, 34, function(pc)
        if pc == key then return 0x2f7fd6 end
        if inset[pc] then return 0x9ec3ea end
      end, function(pc) M.nset_idx(track, d, P, "Key", pc, "key " .. M.NOTE[pc + 1]) end)
      H.text(x + 138, "KEY " .. M.NOTE[key + 1], 3, H.INK, y + 22)
      M.nstep(track, d, P, "Scale", x + 138, y + 30, 84, "scale")
      M.nchoice(track, d, P, "Mode", { "Chord", "Progression" }, x + 9, y + 60, 60, 0, "mode")
      H.text(x + 9, "PROG", 3, 0x6a7a8a, y + 84)
      M.nstep(track, d, P, "Progression", x + 40, y + 78, 100, "progression")
      M.nstep(track, d, P, "Auto Advance", x + 146, y + 78, 78, "auto advance")
    end)
    local g2 = gx + W1 + 6
    ds_group(track, d, P, g2, gy, W1, "CHORD", nil, {}, function(x, y)
      M.nchoice(track, d, P, "Chord Type", { "Triad", "7th", "9th" }, x + 9, y + 20, 33, 0, "chord")
      M.nchoice(track, d, P, "Chord Type", { "Sus2", "Sus4", "Power" }, x + 9 + 3 * 36, y + 20, 33, 3, "chord")
      H.text(x + 9, "INVERSION", 3, 0x6a7a8a, y + 44)
      M.nchoice(track, d, P, "Inversion", { "Root", "1st", "2nd", "3rd" }, x + 64, y + 38, 38, 0, "inversion")
      H.text(x + 9, "VOICING", 3, 0x6a7a8a, y + 61)
      M.nchoice(track, d, P, "Voicing", { "Close", "Drop 2", "Open", "Wide" }, x + 64, y + 55, 38, 0, "voicing")
      H.text(x + 9, "STRUM", 3, 0x6a7a8a, y + 78)
      M.nchoice(track, d, P, "Strum Direction", { "Up", "Down", "Alt" }, x + 64, y + 72, 38, 0, "strum direction")
    end)
    local g3 = g2 + W1 + 6
    ds_group(track, d, P, g3, gy, 128, "PLAY", nil, {
      { 0, 0, "Octave", "Octave" }, { 1, 0, "Strum (ms)", "Strum", " ms" }, { 2, 0, "Velocity Curve (%)", "Vel curve", "%" },
      { 2, 1, "Generate Seed", "Seed" },
    }, function(x, y)
      M.nswitch(track, d, P, "Generate", "Generate", x + 9, y + 62, 64)
      M.nchoice(track, d, P, "Generate Length", { "4", "8" }, x + 9, y + 77, 30, 0, "generate length")
      M.nchoice(track, d, P, "Generate Mood", { "Maj", "Min" }, x + 9, y + 92, 30, 0, "generate mood")
    end)
  end


  DRAW.nst = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    ds_group(track, d, P, gx, gy, 230, "STRUM", nil, {}, function(x, y)
      M.nchoice(track, d, P, "Direction", { "Down", "Up", "Alt", "Random" }, x + 9, y + 21, 50, 0, "direction")
      H.text(x + 9, "RHYTHM", 3, 0x6a7a8a, y + 44)
      M.nchoice(track, d, P, "Rhythm", { "Once", "1/4", "1/8", "1/16" }, x + 9, y + 50, 50, 0, "rhythm")
      M.nchoice(track, d, P, "Rhythm", { "D-U 1/8", "Folk", "Offbeat" }, x + 9, y + 66, 50, 4, "rhythm")
    end)
    ds_group(track, d, P, gx + 236, gy, 128, "FEEL", nil, {
      { 0, 0, "Speed (ms)", "Speed", " ms" }, { 1, 0, "Gate (%)", "Gate", "%" }, { 2, 0, "Velocity Spread (%)", "Vel spread", "%" },
      { 0, 1, "Upstroke Velocity (%)", "Upstroke", "%" }, { 1, 1, "Humanize (ms)", "Humanize", " ms" }, { 2, 1, "Collect (ms)", "Collect", " ms" },
    })
  end


  DRAW.nhu = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    ds_group(track, d, P, gx, gy, 230, "GROOVE", nil, {}, function(x, y)
      M.nchoice(track, d, P, "Groove", { "Straight", "Swing 8", "Swing 16" }, x + 9, y + 21, 66, 0, "groove")
      M.nchoice(track, d, P, "Groove", { "Laid Back", "Push" }, x + 9, y + 37, 66, 3, "groove")
      H.text(x + 9, "delays the sound by the largest timing", 3, 0x8a9bab, y + 64)
    end)
    ds_group(track, d, P, gx + 236, gy, 128, "AMOUNT", nil, {
      { 0, 0, "Timing (ms)", "Timing", " ms" }, { 1, 0, "Velocity (%)", "Velocity", "%" }, { 2, 0, "Groove Amount (%)", "Groove", "%" },
      { 0, 1, "Seed", "Seed" },
    })
  end



  DRAW.nne = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    local W1 = 240
    ds_group(track, d, P, gx, gy, W1, "ECHOES", nil, {}, function(x, y)
      local nrep = math.floor(M.nval(track, d, P, "Repeats") + 0.5)
      local dec = M.nval(track, d, P, "Velocity Decay (%)") / 100
      local stp = math.floor(M.nval(track, d, P, "Pitch Step (semitones)") + 0.5)
      local dry = gv(track, d, P["Dry"]) > 0.5
      local L, R, T, B = x + 10, x + W1 - 10, y + 18, y + 62
      local n = nrep + 1
      local bw = math.min(18, (R - L) / n)
      M.nrect(L, B, R, B + 0.6, 0xa9b6c2)
      local v = 1
      for k = 0, nrep do
        if k > 0 then v = v * (1 - dec) end
        local bx = L + k * (R - L) / n
        local h = (B - T) * math.max(0, v)
        if k > 0 or dry then M.nrect(bx + 1, B - h, bx + bw - 1, B, k == 0 and 0x8a9bab or M.NCOL.blue) end
        if k > 0 and stp ~= 0 and bw >= 12 then H.text(bx + bw / 2, (stp * k > 0 and "+" or "") .. (stp * k), 3, 0x6a7a8a, T - 2, "c") end
      end
      M.nswitch(track, d, P, "Tempo Sync", "Sync", x + 9, y + 72, 38)
      M.nstep(track, d, P, "Subdivision", x + 52, y + 72, 60, "subdivision")
      M.nswitch(track, d, P, "Dry", "Dry", x + 118, y + 72, 38)
    end)
    ds_group(track, d, P, gx + W1 + 6, gy, 128, "ECHO", nil, {
      { 0, 0, "Repeats", "Repeats" }, { 1, 0, "Time (ms)", "Time", " ms" }, { 2, 0, "Velocity Decay (%)", "Decay", "%" },
      { 0, 1, "Pitch Step (semitones)", "Pitch", " st" }, { 1, 1, "Gate (%)", "Gate", "%" },
    })
  end



  DRAW.npm = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    local W1 = 250
    ds_group(track, d, P, gx, gy, W1, "RANGE", nil, {}, function(x, y)
      local lo, hi = M.nval(track, d, P, "Low Note"), M.nval(track, d, P, "High Note")
      local L, R, T, B = x + 10, x + W1 - 10, y + 20, y + 44
      M.block(L, R, T, B + 10)
      local n0, n1 = 24, 108



      local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
      local PL, PR = math.floor(ox + u(L)), math.floor(ox + u(R))
      local PT, PB = math.floor(oy + u(WY(T))), math.floor(oy + u(WY(B)))
      local nw = 0
      for nt = n0, n1 do local pc = nt % 12; if not (pc == 1 or pc == 3 or pc == 6 or pc == 8 or pc == 10) then nw = nw + 1 end end
      local ww = math.max(2, (PR - PL) // nw)
      local bw = math.max(1, math.floor(ww * 0.6 + 0.5))
      local x0 = PL + ((PR - PL) - ww * nw) // 2
      local wx, k = {}, 0
      for nt = n0, n1 do
        local pc = nt % 12
        if not (pc == 1 or pc == 3 or pc == 6 or pc == 8 or pc == 10) then wx[nt] = x0 + k * ww; k = k + 1 end
      end
      local PH = math.floor(PT + (PB - PT) * 0.6)
      for nt = n0, n1 do
        if wx[nt] then
          local inr = nt >= lo and nt <= hi
          r.ImGui_DrawList_AddRectFilled(dl, wx[nt], PT, wx[nt] + ww, PB, col(inr and 0x9ec3ea or 0xffffff), 0)
          r.ImGui_DrawList_AddLine(dl, wx[nt] + 0.5, PT, wx[nt] + 0.5, PB, col(0xc9d2db), 1)
          if nt % 12 == 0 then H0.text((wx[nt] - ox) / (u(10000) / 10000) + 1, "C" .. (nt // 12 - 1), 3, 0x8a9bab, WY(B) + 6) end
        end
      end
      for nt = n0 + 1, n1 do
        if not wx[nt] and wx[nt - 1] then
          local cx = wx[nt - 1] + ww
          local inr = nt >= lo and nt <= hi
          r.ImGui_DrawList_AddRectFilled(dl, cx - bw // 2, PT, cx - bw // 2 + bw, PH, col(inr and 0x2f5f9a or 0x2b3440), 0)
        end
      end
      r.ImGui_DrawList_AddRect(dl, x0, PT, x0 + ww * nw + 1, PB + 1, col(0x8a9bab), 0, 0, 1)
      H.text(x + 9, "VELOCITY", 3, 0x6a7a8a, y + 64)
      M.nchoice(track, d, P, "Velocity", { "Fixed", "Level" }, x + 60, y + 58, 44, 0, "velocity")
      M.nswitch(track, d, P, "Pitch Bend", "Pitch Bend", x + 160, y + 58, 70)
      H.text(x + 9, "CHANNEL", 3, 0x6a7a8a, y + 81)
      M.nstep(track, d, P, "Channel", x + 60, y + 75, 50, "channel")
    end)
    ds_group(track, d, P, gx + W1 + 6, gy, 128, "DETECT", nil, {
      { 0, 0, "Threshold (dB)", "Threshold", " dB" }, { 1, 0, "Low Note", "Low" }, { 2, 0, "High Note", "High" },
      { 0, 1, "Stability (ms)", "Stability", " ms" }, { 1, 1, "Fixed Velocity", "Velocity" }, { 2, 1, "Transpose (semitones)", "Transpose", " st" },
    })
  end







  local CMV = {}






  function M.cmap_dirty(track, d)
    local p = r.TrackFX_GetNumParams(track, d.fx) - 4
    if p < 0 then return end
    local v = r.TrackFX_GetParamNormalized(track, d.fx, p)
    r.TrackFX_SetParamNormalized(track, d.fx, p, v > 0.5 and v - 0.01 or v + 0.01)
    r.TrackFX_SetParamNormalized(track, d.fx, p, v)
  end
  DRAW.cmap = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy, gx = H.M + 22, x0 + 8
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local nch = math.floor(r.GetMediaTrackInfo_Value(track, "I_NCHAN"))
    local _, _, nout = r.TrackFX_GetIOSize(track, d.fx)
    local n = math.max(2, math.min(16, nch, (nout and nout > 0) and nout or nch))
    local W1 = 158
    ds_group(track, d, P, gx, gy, W1, "ROUTING", nil, {}, function(x, y)

      local L, T = x + 40, y + 28
      local cs, ch = (W1 - 50) / n, 69 / n
      M.block(L, L + W1 - 50, T - 12, T + 69)
      d.cmap_geo = { L = L - x0, T = T - gy, cw = cs, ch = ch, n = n }
      for i = 0, n - 1 do
        if ch >= 7 or i % 4 == 0 then
          H.text(L + (i + 0.5) * cs, tostring(i + 1), 3, 0x8a9bab, y + 20, "c")
          H.text(L - 4, tostring(i + 1), 3, 0x8a9bab, T + (i + 0.5) * ch, "r")
        end
      end
      H.text(x + 9, "OUT", 3, 0x8a9bab, T + math.max(ch / 2, 4))
      H.text(x + 9, "IN", 3, 0x8a9bab, y + 20)
      for i = 0, n - 1 do
        local lo, hi = r.TrackFX_GetPinMappings(track, d.fx, 1, i)
        for j = 0, n - 1 do
          local bit = j < 32 and ((lo >> j) & 1) or ((hi >> (j - 32)) & 1)
          local cx0, cy0 = L + i * cs, T + j * ch
          local X0, Y0, X1, Y1 = ox + u(cx0) + 1, oy + u(WY(cy0)) + 1, ox + u(cx0 + cs) - 1, oy + u(WY(cy0 + ch)) - 1
          r.ImGui_DrawList_AddRectFilled(dl, X0, Y0, X1, Y1, col(bit == 1 and 0x2f7fd6 or (i == j and 0xe3e8ed or 0xf4f6f8)), 0)
          r.ImGui_DrawList_AddRect(dl, X0, Y0, X1, Y1, col(0xc9d2db), 0, 0, u(0.5))
          if H.mouse.pressed and not H.busy() and H0.hit_rect(cx0, WY(cy0), cs, WY(cy0 + ch) - WY(cy0)) then
            local nlo, nhi = lo, hi
            if j < 32 then nlo = lo ~ (1 << j) else nhi = hi ~ (1 << (j - 32)) end
            r.Undo_BeginBlock2(0)
            r.TrackFX_SetPinMappings(track, d.fx, 1, i, nlo, nhi)
            M.cmap_dirty(track, d)
            r.Undo_EndBlock2(0, ("Tobo FX Rack: %s in %d -> out %d %s"):format(d.name, i + 1, j + 1, bit == 1 and "off" or "on"), -1)
            H.mouse.pressed = false
          end
        end
      end

      local bx, by = x + W1 - 34, y + 3
      H.box(bx, by, 30, 12, H.WHITE); H.label_box(bx, by, 30, 12, "1:1", 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, 30, 12) then
        r.Undo_BeginBlock2(0)
        for i = 0, n - 1 do
          r.TrackFX_SetPinMappings(track, d.fx, 1, i, i < 32 and (1 << i) or 0, i >= 32 and (1 << (i - 32)) or 0)
        end
        M.cmap_dirty(track, d)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " 1:1", -1); H.mouse.pressed = false
      end
    end)
    local g2 = gx + W1 + 6
    local W2 = 158
    ds_group(track, d, P, g2, gy, W2, "VOLUME", nil, {}, function(x, y)
      local cw = (W2 - 20) / n
      local bw = math.min(28, cw)
      local L, T, B = x + 10, y + 24, y + 92
      d.cmap_vol = { L = L - x0, cw = cw }
      M.block(L, L + W2 - 20, T, B + 11)
      for i = 0, n - 1 do
        local p = P["Volume " .. (i + 1)]
        if p then
          local v = gv(track, d, p)
          local bx = L + (i + 0.5) * cw - bw / 2
          r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx + 1), oy + u(WY(T)), ox + u(bx + bw - 1), oy + u(WY(B)), col(0xe3e8ed), u(1))
          r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx + 1), oy + u(WY(B - (B - T) * v)), ox + u(bx + bw - 1), oy + u(WY(B)), col(0x2f7fd6), u(1))
          if cw >= 11 or i % 4 == 0 then H.text(bx + bw / 2, tostring(i + 1), 3, 0x8a9bab, B + 7, "c") end
          if H.mouse.pressed and not H.busy() and H0.hit_rect(bx, WY(T), bw, WY(B) - WY(T)) then
            CMV[d.guid] = { p = p, y = H.mouse.y, v = v, h = WY(B) - WY(T) }; H.mouse.pressed = false
          end
        end
      end
      local st = CMV[d.guid]
      if st then
        if H.mouse.down then
          local Zs = u(10000) / 10000
          H.set(track, d.fx, st.p, math.max(0, math.min(1, st.v - (H.mouse.y - st.y) / Zs / st.h)))
          local _, s = r.TrackFX_GetParamName(track, d.fx, st.p, "")
          H.text(x + W2 - 9, ("%s %.2f"):format(s, gv(track, d, st.p)), 3, H.INK, y + 9, "r")
        else
          r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name, 2); CMV[d.guid] = nil
        end
      end
    end)
  end

  function M.rdm_filter(track, pad)
    local okc, cc = r.TrackFX_GetNamedConfigParm(track, pad, "container_count")
    for k = 0, (okc and tonumber(cc) or 0) - 1 do
      local _, a = r.TrackFX_GetNamedConfigParm(track, pad, "container_item." .. k)
      a = tonumber(a)
      local _, id = r.TrackFX_GetNamedConfigParm(track, a, "fx_ident")
      if (id or ""):find("RDM_midi_utility", 1, true) then return a end
    end
  end
  DRAW.rs = function(track, d, x0)
    local P = params(track, d)
    KD = false
    local gy = H.M + 22
    local gx = x0 + 8
    local t = function(sv) return trim(sv) end
    local dbf = function(sv) sv = trim(sv); return sv == "-inf" and "-inf" or (sv .. " dB") end
    local _, file = r.TrackFX_GetNamedConfigParm(track, d.fx, "FILE0")
    local _, mode = r.TrackFX_GetNamedConfigParm(track, d.fx, "MODE")
    mode = tonumber(mode)

    local W1 = 264
    H.cell(gx, gy, W1, 107)
    H.text(gx + 9, "SAMPLE", 3, 0x3a4a5a, gy + 9)
    if mode and RS_MODE[mode] then H.text(gx + W1 - 42, RS_MODE[mode], 3, 0x6a7a8a, gy + 9, "r") end

    for k, dir_ in ipairs({ -1, 1 }) do
      local bx = gx + W1 - 37 + (k - 1) * 15
      H.box(bx, gy + 3, 13, 12, H.WHITE)
      chev(bx + 6.5, gy + 9, dir_)
      if file and file ~= "" and H.mouse.pressed and not H.busy() and H.hit_rect(bx, gy + 3, 13, 12) then
        M.rs_step(track, d.fx, dir_); H.mouse.pressed = false
      end
    end
    local c = M.rs_peaks(file)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local px0, px1, py0, py1 = gx + 10, gx + W1 - 10, gy + 20, gy + 72
    local mid, half = (py0 + py1) / 2, (py1 - py0) / 2
    local ps, pe = P["Sample start offset"], P["Sample end offset"]
    local s0, s1 = gv(track, d, ps), gv(track, d, pe)
    local n = #c.pk
    local sc = (c.max and c.max > 0) and 1 / c.max or 1
    r.ImGui_DrawList_AddLine(dl, ox + u(px0), oy + u(WY(mid)), ox + u(px1), oy + u(WY(mid)), col(0xd2dae2), u(1))
    for i = 1, n do
      local f = (i - 0.5) / n
      local x = px0 + (px1 - px0) * f
      local h = math.max(0.5, c.pk[i] * sc * half)
      local inside = f >= s0 and f <= s1
      r.ImGui_DrawList_AddLine(dl, ox + u(x), oy + u(WY(mid - h)), ox + u(x), oy + u(WY(mid + h)),
        col(KD and KDC or (inside and 0x3a4a5a or 0xc8d2dc)), u(1))
    end
    if n == 0 then
      H.text((px0 + px1) / 2, (file == nil or file == "") and "no sample" or (c.len > 0 and "no peaks" or "file not found"), 3, 0x8a9bab, mid, "c")
    end



    local env = nil
    if c.len > 0 and s1 > s0 then
      local function num(p) return tonumber((trim(shown(track, d, P[p])):match("^[-+%d%.]+"))) end
      local A, D, R = (num("Attack") or 0) / 1000, (num("Decay") or 0) / 1000, (num("Release") or 0) / 1000
      local S = num("Sustain")
      local sl = S and math.min(1, 10 ^ (S / 20)) or 0
      local Lp = c.len * (s1 - s0)
      local function EX(tm) return px0 + (px1 - px0) * (s0 + math.max(0, math.min(Lp, tm)) / c.len) end
      local function EY(a) return py1 - (py1 - py0) * a end
      local tA, tD = math.min(A, Lp), math.min(A + D, Lp)
      local tR = math.max(tD, Lp - R)
      env = { { EX(0), EY(0) }, { EX(tA), EY(1) }, { EX(tD), EY(sl) }, { EX(tR), EY(sl) }, { EX(Lp), EY(0) } }
      local ec = KD and KDC or 0xd08a2a
      for i = 1, #env - 1 do
        r.ImGui_DrawList_AddLine(dl, ox + u(env[i][1]), oy + u(WY(env[i][2])), ox + u(env[i + 1][1]), oy + u(WY(env[i + 1][2])), col(ec), u(1.5))
      end
      for _, i in ipairs({ 2, 3, 4 }) do
        r.ImGui_DrawList_AddCircleFilled(dl, ox + u(env[i][1]), oy + u(WY(env[i][2])), u(2.5), col(ec), 0)
      end
    end
    for k, v in ipairs({ s0, s1 }) do
      local x = px0 + (px1 - px0) * v
      r.ImGui_DrawList_AddLine(dl, ox + u(x), oy + u(WY(py0 - 2)), ox + u(x), oy + u(WY(py1 + 2)), col(0x3fb36a), u(2))
    end
    local key = tostring(d.guid)
    local Z = H.u(10000) / 10000
    if ps and pe and H.mouse.pressed and not H.busy() and H.hit_rect(px0 - 4, py0 - 4, px1 - px0 + 8, py1 - py0 + 8) then
      local mx = H.mouse.x / Z
      local v = (mx - px0) / (px1 - px0)
      local p = math.abs(v - s0) <= math.abs(v - s1) and ps or pe
      M.RSDRAG[key] = { p = p, x0 = mx, v0 = p == ps and s0 or s1 }
      H.mouse.pressed = false
    end
    local dg = M.RSDRAG[key]
    if dg then
      if H.mouse.down then

        local mx = H.mouse.x / Z
        local v = H.mouse.shift and (dg.v0 + (mx - dg.x0) / (px1 - px0) * 0.1) or ((mx - px0) / (px1 - px0))
        v = math.max(0, math.min(1, v))
        if dg.p == ps then v = math.min(v, s1) else v = math.max(v, s0) end
        H.set(track, d.fx, dg.p, v)
      else
        r.Undo_BeginBlock2(0)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. (dg.p == ps and " sample start" or " sample end"), 2)
        M.RSDRAG[key] = nil
      end
    end

    local dropped = M.drop_files("rswave" .. key, px0, py0, px1 - px0, py1 - py0)
    if dropped and dropped[1] then M.rs_set_file(track, d.fx, dropped[1], "drop sample"); file = dropped[1] end
    local nm = tostring(file or ""):match("[^/\\]*$") or ""
    if #nm > 34 then nm = nm:sub(1, 33) .. "~" end

    local more = 0
    for i = 1, 63 do
      local okf, f = r.TrackFX_GetNamedConfigParm(track, d.fx, "FILE" .. i)
      if not okf or f == "" then break end
      more = i
    end
    H.text(px0, nm .. (more > 0 and ("  +" .. more) or ""), 3, 0x3a4a5a, gy + 85)
    if c.len > 0 then
      local played = c.len * (s1 - s0)
      H.text(px1, played >= 1 and ("%.2f s"):format(played) or ("%d ms"):format(math.floor(played * 1000 + 0.5)), 3, 0x6a7a8a, gy + 85, "r")

      H.text(px0, ("%.3f s - %.3f s  of %.3f s"):format(s0 * c.len, s1 * c.len, c.len), 3, 0x8a9bab, gy + 98)
    else
      H.text(px0, ("%.3f - %.3f"):format(s0, s1), 3, 0x8a9bab, gy + 98)
    end

    local g2 = gx + W1 + 6
    ds_group(track, d, P, g2, gy, 128, "PLAY", nil,
      { { 0, 0, "Volume", "Volume", dbf },
        { 1, 0, "Pan", "Pan", function(sv) local v = ((tonumber(trim(sv)) or 0.5) - 0.5) * 200; return math.abs(v) < 0.5 and "C" or ((v < 0 and "L" or "R") .. math.floor(math.abs(v) + 0.5)) end },
        { 2, 0, "Pitch adjust", "Pitch", t },
        { 0, 1, "Max voices", "Voices", t }, { 1, 1, "Probability of hitting", "Chance", function(sv) return trim(sv) .. "%" end },
        { 2, 1, "Portamento", "Glide", function(sv) return trim(sv) .. " ms" end } })

    local g3 = g2 + 134
    ds_group(track, d, P, g3, gy, 128, "ENV", nil,
      { { 0, 0, "Attack", "Attack", function(sv) return trim(sv) .. " ms" end }, { 1, 0, "Decay", "Decay", function(sv) return trim(sv) .. " ms" end },
        { 2, 0, "Sustain", "Sustain", dbf }, { 0, 1, "Release", "Release", function(sv) return trim(sv) .. " ms" end } },
      function(g, gy_)
        toggle(track, d, P["Obey note-offs"], g + 46, gy_ + 66, 76, "Note-offs", nil, "obey note-offs")
        toggle(track, d, P["Loop (requires note-offs)"], g + 46, gy_ + 84, 76, "Loop", nil, "loop")
      end)

    local g4 = g3 + 134
    ds_group(track, d, P, g4, gy, 128, "NOTES", nil,
      { { 0, 0, "Note range start", "Low", rs_note }, { 1, 0, "Note range end", "High", rs_note },
        { 2, 0, "MIDI channel", "Channel", function(sv) sv = trim(sv); return sv == "0" and "All" or sv end },
        { 0, 1, "Pitch for start note", "Pitch lo", t }, { 1, 1, "Pitch for end note", "Pitch hi", t },
        { 2, 1, "Pitchbend range", "Bend", t } })


    local g5 = g4 + 134
    ds_group(track, d, P, g5, gy, 128, "VELOCITY", nil,
      { { 0, 0, "Gain for minimum velocity", "Min vol", dbf }, { 1, 0, "Minimum velocity", "Vel lo", t },
        { 2, 0, "Maximum velocity", "Vel hi", t }, { 0, 1, "Release (note-off)", "Off rel", function(sv) return trim(sv) .. " ms" end } },
      function(g, gy_)
        toggle(track, d, P["Use note-off release override"], g + 46, gy_ + 75, 76, "Off override", nil, "note-off release override")
      end)
    d.rs_view = { file = file, mode = mode, len = c.len, peaks = n, s0 = s0, s1 = s1, env = env, more = more }
    d.st_view = { gy = gy, rs_x = { sample = gx, play = g2, env = g3, notes = g4, vel = g5 }, rs_wave = { px0, px1, py0, py1 } }
  end
  end








  M.RDMSEL = M.RDMSEL or {}
  M.RDMPAGE = M.RDMPAGE or {}
  M.RDMTRIG = M.RDMTRIG or nil
  do
  local function cfg(track, fx, k) local ok, v = r.TrackFX_GetNamedConfigParm(track, fx, k); return ok and v or nil end

  local function path_of(track, fx)
    if fx < 0x2000000 then return { fx + 1 } end
    local n = r.TrackFX_GetCount(track)
    local cur, rem = (fx - 0x2000000) % (n + 1), (fx - 0x2000000) // (n + 1)
    local ret, addr, sc = {}, nil, n + 1
    addr = cur + 0x2000000
    while true do
      ret[#ret + 1] = cur
      local cc = tonumber(cfg(track, addr, "container_count") or "")
      if not cc then return nil end
      if rem <= cc then if rem > 0 then ret[#ret + 1] = rem end; return ret end
      cur, rem = rem % (cc + 1), rem // (cc + 1)
      addr = addr + sc * cur; sc = sc * (cc + 1)
    end
  end
  function M.child_addr(track, ca, pos)
    local p = path_of(track, ca)
    if not p then return nil end
    p[#p + 1] = pos
    local sc, rv = r.TrackFX_GetCount(track) + 1, 0x2000000 + p[1]
    for i = 2, #p do
      local cc = tonumber(cfg(track, rv, "container_count") or "0") or 0
      rv = rv + sc * p[i]; sc = sc * (1 + cc)
    end
    return rv
  end

  function M.rdm_pads(track, ca)
    local pads = {}
    for k = 0, (tonumber(cfg(track, ca, "container_count") or "0") or 0) - 1 do
      local a = tonumber(cfg(track, ca, "container_item." .. k) or "")
      if a then
        local p = { fx = a, name = cfg(track, a, "renamed_name") or "", on = r.TrackFX_GetEnabled(track, a) }
        for j = 0, (tonumber(cfg(track, a, "container_count") or "0") or 0) - 1 do
          local b = tonumber(cfg(track, a, "container_item." .. j) or "")
          local id = b and cfg(track, b, "fx_ident") or ""
          if id:find("RDM_midi_utility", 1, true) then p.filt = b
          elseif id:find("1920167789", 1, true) or id:lower():find("reasamplomatic", 1, true) then p.rs = p.rs or b end
        end
        if p.filt then
          p.note = math.floor(r.TrackFX_GetParam(track, p.filt, 0) + 0.5)
          p.led = r.TrackFX_GetParam(track, p.filt, 1) > 0.5
          p.choke = math.floor(r.TrackFX_GetParam(track, p.filt, 3) + 0.5)
        end
        p.sample = p.name:match("^[A-G]#?%-?%d+: (.*)$") or p.name
        pads[#pads + 1] = p
      end
    end
    return pads
  end

  function M.rdm_add_pad(track, ca, n, file)
    local nm = file:match("([^\\/]+)%.[^%.\\/]*$") or file:match("[^\\/]*$")
    local cc = tonumber(cfg(track, ca, "container_count") or "0") or 0
    local pad = M.child_addr(track, ca, cc + 1)
    r.TrackFX_AddByName(track, "Container", false, pad)
    r.TrackFX_Show(track, pad, 2)
    r.TrackFX_SetNamedConfigParm(track, pad, "renamed_name", M.note_name(n) .. ": " .. nm)
    r.TrackFX_SetNamedConfigParm(track, pad, "parallel", "1")
    local filt = M.child_addr(track, pad, 1)
    r.TrackFX_AddByName(track, "JS: RDM MIDI Utility", false, filt)
    r.TrackFX_Show(track, filt, 2)
    r.TrackFX_SetParam(track, filt, 0, n)
    local rs = M.child_addr(track, pad, 2)
    r.TrackFX_AddByName(track, "VSTi: ReaSamplOmatic5000 (Cockos)", false, rs)
    r.TrackFX_Show(track, rs, 2)
    r.TrackFX_SetNamedConfigParm(track, rs, "MODE", "1")
    r.TrackFX_SetNamedConfigParm(track, rs, "FILE0", file)
    r.TrackFX_SetNamedConfigParm(track, rs, "DONE", "")
    r.SetTrackMIDINoteNameEx(0, track, n, -1, nm)
    return pad
  end


  function M.rdm_drop(track, ca, n, files)
    r.Undo_BeginBlock2(0)
    r.PreventUIRefresh(1)
    for i, f in ipairs(files) do
      local note = n + i - 1
      if note > 127 then break end
      local hit
      for _, p in ipairs(M.rdm_pads(track, ca)) do if p.note == note then hit = p end end
      if hit and hit.rs then M.rs_set_file(track, hit.rs, f, "drop sample")
      elseif not hit then M.rdm_add_pad(track, ca, note, f) end
    end
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock2(0, "Tobo FX Rack: ReaDrum Machine: drop " .. #files .. " sample" .. (#files > 1 and "s" or "") .. " on " .. M.note_name(n), -1)
  end

  function M.rdm_action(track, ca, p, what, v)
    r.Undo_BeginBlock2(0)
    if what == "clear" then
      if p.note then r.SetTrackMIDINoteNameEx(0, track, p.note, -1, "") end
      r.TrackFX_Delete(track, p.fx)
    elseif what == "rename" then


      r.TrackFX_SetNamedConfigParm(track, p.fx, "renamed_name", (p.note and (M.note_name(p.note) .. ": ") or "") .. v)
      if p.note then
        r.SetTrackMIDINoteNameEx(0, track, p.note, -1, v)
        r.SetProjExtState(0, "ReaDrum Machine", "Rename" .. (p.note + 1), v)
      end
    elseif what == "move" then


      local q
      for _, x in ipairs(M.rdm_pads(track, ca)) do if x.note == v then q = x end end
      local function retag(x, n)
        if x.filt then r.TrackFX_SetParam(track, x.filt, 0, n) end
        r.TrackFX_SetNamedConfigParm(track, x.fx, "renamed_name", M.note_name(n) .. ": " .. (x.sample or ""))
        r.SetTrackMIDINoteNameEx(0, track, n, -1, x.sample or "")
      end
      local _, rp = r.GetProjExtState(0, "ReaDrum Machine", "Rename" .. (p.note + 1))
      local _, rq = r.GetProjExtState(0, "ReaDrum Machine", "Rename" .. (v + 1))
      if not q then r.SetTrackMIDINoteNameEx(0, track, p.note, -1, "") end
      retag(p, v)
      if q then retag(q, p.note) end
      r.SetProjExtState(0, "ReaDrum Machine", "Rename" .. (v + 1), rp or "")
      r.SetProjExtState(0, "ReaDrum Machine", "Rename" .. (p.note + 1), q and rq or "")
    elseif what == "items" then



      r.PreventUIRefresh(1)
      local n = v
      for c = 0, r.CountSelectedMediaItems(0) - 1 do
        local it = r.GetSelectedMediaItem(0, c)
        local tk = it and r.GetActiveTake(it)
        if tk and not r.TakeIsMIDI(tk) and n <= 127 then
          local src = r.GetMediaItemTake_Source(tk)
          local par_ = r.GetMediaSourceParent(src)
          if par_ then src = par_ end
          local file = r.GetMediaSourceFileName(src)
          local slen = r.GetMediaSourceLength(src)
          local so = r.GetMediaItemTakeInfo_Value(tk, "D_STARTOFFS")
          local len = r.GetMediaItemInfo_Value(it, "D_LENGTH") * r.GetMediaItemTakeInfo_Value(tk, "D_PLAYRATE")
          local pitch = math.max(-80, math.min(80, r.GetMediaItemTakeInfo_Value(tk, "D_PITCH")))
          local pan = r.GetMediaItemTakeInfo_Value(tk, "D_PAN")
          local hit
          for _, x in ipairs(M.rdm_pads(track, ca)) do if x.note == n then hit = x end end
          local rs
          if hit and hit.rs then
            r.TrackFX_SetNamedConfigParm(track, hit.rs, "FILE0", file); r.TrackFX_SetNamedConfigParm(track, hit.rs, "DONE", "")
            local nm = file:match("([^\\/]+)%.[^%.\\/]*$") or file
            r.TrackFX_SetNamedConfigParm(track, hit.fx, "renamed_name", M.note_name(n) .. ": " .. nm)
            r.SetTrackMIDINoteNameEx(0, track, n, -1, nm)
            rs = hit.rs
          elseif not hit then
            local pad = M.rdm_add_pad(track, ca, n, file)
            rs = M.child_addr(track, pad, 2)
          end
          if rs and slen > 0 then
            r.TrackFX_SetParam(track, rs, 13, math.max(0, math.min(1, so / slen)))
            r.TrackFX_SetParam(track, rs, 14, math.max(0, math.min(1, (so + len) / slen)))
            r.TrackFX_SetParam(track, rs, 15, (pitch + 80) / 160)
            r.TrackFX_SetParam(track, rs, 1, 0.5 + pan / 2)
          end
          n = n + 1
        end
      end
      r.PreventUIRefresh(-1)
    elseif what == "choke" and p.filt then
      r.TrackFX_SetParam(track, p.filt, 3, v)

      if v > 0 and p.rs then r.TrackFX_SetParam(track, p.rs, 11, 1) end
    elseif what == "mute" then
      r.TrackFX_SetEnabled(track, p.fx, not p.on)
    elseif what == "solo" then
      local pads = M.rdm_pads(track, ca)
      local solo = p.on
      for _, q in ipairs(pads) do if q.fx ~= p.fx and q.on then solo = false end end

      for _, q in ipairs(pads) do r.TrackFX_SetEnabled(track, q.fx, solo or q.fx == p.fx) end
    end
    r.Undo_EndBlock2(0, "Tobo FX Rack: ReaDrum Machine: " .. what .. " " .. (p.note and M.note_name(p.note) or ""), -1)
  end
  local MENU = {}
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) MENU.guid = nil end
  local function menu(track, d, ca)
    local ctx = H.ctx()
    if MENU.guid ~= d.guid then return end
    if not MENU.shown then r.ImGui_OpenPopup(ctx, "rdmmenu"); MENU.shown = true end
    H.popup_style(true)
    if not r.ImGui_BeginPopup(ctx, "rdmmenu") then H.popup_style(false); MENU.guid = nil; return end
    local p = MENU.pad
    r.ImGui_TextDisabled(ctx, p.name ~= "" and p.name or M.note_name(MENU.note))
    if r.ImGui_MenuItem(ctx, "Rename pad...", nil, false, p.fx ~= nil) then
      local ok, s = r.GetUserInputs("Rename pad", 1, "Name:,extrawidth=160", p.sample or "")
      if ok and s ~= "" then M.rdm_action(track, ca, p, "rename", s) end
      MENU.guid = nil
    end
    if r.ImGui_BeginMenu(ctx, "Choke group", p.filt ~= nil) then
      for g = 0, 16 do
        if r.ImGui_MenuItem(ctx, g == 0 and "Off" or tostring(g), nil, p.choke == g) then M.rdm_action(track, ca, p, "choke", g); MENU.guid = nil end
      end
      r.ImGui_EndMenu(ctx)
    end
    local nsel = r.CountSelectedMediaItems(0)
    if r.ImGui_MenuItem(ctx, "Load selected items" .. (nsel > 1 and (" (" .. nsel .. ")") or ""), nil, false, nsel > 0) then
      M.rdm_action(track, ca, p, "items", MENU.note); MENU.guid = nil
    end
    if r.ImGui_MenuItem(ctx, "Mute", nil, p.fx ~= nil and not p.on, p.fx ~= nil) then M.rdm_action(track, ca, p, "mute"); MENU.guid = nil end
    if r.ImGui_MenuItem(ctx, "Solo", nil, false, p.fx ~= nil) then M.rdm_action(track, ca, p, "solo"); MENU.guid = nil end
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, "Clear pad", nil, false, p.fx ~= nil) then M.rdm_action(track, ca, p, "clear"); MENU.guid = nil end
    r.ImGui_EndPopup(ctx)
    H.popup_style(false)
  end
  local PW, PH_, PG = 44, 18, 3
  DRAW.rdm = function(track, d, x0)
    local gy = H.M + 22
    local gx = x0 + 8
    local key = tostring(d.guid)
    local pads = M.rdm_pads(track, d.fx)
    local by = {}
    local low
    for _, p in ipairs(pads) do if p.note then by[p.note] = p; low = math.min(low or 999, p.note) end end


    local page = M.RDMPAGE[key] or (((low or 36) - 36) // 16)
    local base = 36 + 16 * page
    local W1 = 4 * PW + 3 * PG + 18
    H.cell(gx, gy, W1, 107)
    H.text(gx + 9, "PADS", 3, 0x3a4a5a, gy + 9)

    H.text(gx + W1 - 37, ("%s-%s"):format(M.note_name(math.max(0, base)), M.note_name(math.min(127, base + 15))), 3, 0x6a7a8a, gy + 9, "r")
    for k, dir_ in ipairs({ -1, 1 }) do
      local bx = gx + W1 - 33 + (k - 1) * 15
      H.box(bx, gy + 3, 13, 12, H.WHITE)
      chev(bx + 6.5, gy + 9, dir_)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, gy + 3, 13, 12) then
        M.RDMPAGE[key] = math.max(-3, math.min(5, page + dir_)); H.mouse.pressed = false
      end
    end
    local sel = M.RDMSEL[key] or low
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local Z = H.u(10000) / 10000

    local non = 0
    for _, p in ipairs(pads) do if p.on then non = non + 1 end end
    local hover
    for i = 0, 15 do
      local n = base + i
      if n < 0 or n > 127 then goto rdm_next end
      local cx, ry = i % 4, 3 - i // 4
      local x, y = gx + 9 + cx * (PW + PG), gy + 18 + ry * (PH_ + PG) + 1
      local p = by[n]
      local dg = M.RDMDRAG
      local over = H.hit_rect(x, y, PW, PH_)
      if dg and dg.moved and over then hover = n end
      local fill = (p and p.led) and 0xf2c230 or (n == sel and H.ONC or (p and H.WHITE or 0xf4f6f8))
      if dg and dg.moved and over and n ~= dg.from then fill = 0xcfe3f5 end
      H.box(x, y, PW, PH_, fill)
      local ink = p and (p.on and H.INK or KDC) or 0xa9b6c2
      H.text(x + 3, M.note_name(n), 3, ink, y + 5)
      if p then
        local s = p.sample or ""
        if #s > 9 then s = s:sub(1, 8) .. "~" end

        local vd = M.RDMVOL and M.RDMVOL.fx == p.fx
        H.text(x + 3, vd and select(2, r.TrackFX_GetFormattedParamValue(track, p.fx, M.RDMVOL.p, "")) .. " %" or s, 3, ink, y + 13)


        local tx = x + PW - 3
        if not p.on then
          H.box(x + PW - 11, y + 1, 10, 9, 0xe06060); H.label_box(x + PW - 11, y + 1, 10, 9, "M", 3, H.WHITE); tx = x + PW - 14
        elseif non == 1 and #pads > 1 then
          H.box(x + PW - 11, y + 1, 10, 9, 0xf2c230); H.label_box(x + PW - 11, y + 1, 10, 9, "S", 3, H.INK); tx = x + PW - 14
        end
        if p.choke and p.choke > 0 then H.text(tx, tostring(p.choke), 3, 0xc0702a, y + 5, "r") end
        local wp = r.TrackFX_GetParamFromIdent(track, p.fx, ":wet")
        local wv = wp >= 0 and r.TrackFX_GetParamNormalized(track, p.fx, wp) or 1
        if wv < 0.995 then
          r.ImGui_DrawList_AddLine(dl, ox + u(x + 2), oy + u(WY(y + PH_ - 1.5)), ox + u(x + 2 + (PW - 4) * wv), oy + u(WY(y + PH_ - 1.5)), col(0x2f7fc0), u(1.5))
        end
        p.wet, p.wetp = wv, wp
      end
      if H.mouse.pressed and not H.busy() and over then
        H.mouse.pressed = false
        if H.mouse.shift and p and p.wetp and p.wetp >= 0 then

          M.RDMVOL = { fx = p.fx, p = p.wetp, y0 = H.mouse.y, v0 = p.wet, track = track, name = M.note_name(n) }
        else
          M.RDMSEL[key] = n; sel = n
          if p and p.filt then r.TrackFX_SetParam(track, p.filt, 2, 1); M.RDMTRIG = { track = track, filt = p.filt } end

          if p then M.RDMDRAG = { from = n, pad = p, x0 = H.mouse.x, y0 = H.mouse.y, key = key } end
        end
      end
      if H.mouse.rpressed and H.hit_rect(x, y, PW, PH_) then
        MENU.guid, MENU.shown, MENU.pad, MENU.note = d.guid, false, p or { name = "" }, n; H.mouse.rpressed = false
      end
      local dropped = M.drop_files("rdmpad" .. key .. "_" .. n, x, y, PW, PH_)
      if dropped and #dropped > 0 then M.rdm_drop(track, d.fx, n, dropped); M.RDMSEL[key] = n end
      ::rdm_next::
    end

    local vd = M.RDMVOL
    if vd and vd.track == track then
      if H.mouse.down then
        r.TrackFX_SetParamNormalized(track, vd.fx, vd.p, math.max(0, math.min(1, vd.v0 + (vd.y0 - H.mouse.y) / Z / 200)))
      else
        r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: ReaDrum Machine: pad volume " .. vd.name, 2)
        M.RDMVOL = nil
      end
    end

    local dg = M.RDMDRAG
    if dg and dg.key == key then
      if H.mouse.down then
        if not dg.moved and math.abs(H.mouse.x - dg.x0) + math.abs(H.mouse.y - dg.y0) > 6 * Z then
          dg.moved = true
          if M.RDMTRIG then r.TrackFX_SetParam(M.RDMTRIG.track, M.RDMTRIG.filt, 2, 0); M.RDMTRIG = nil end
        end
      else
        if dg.moved and hover and hover ~= dg.from then
          M.rdm_action(track, d.fx, dg.pad, "move", hover)
          M.RDMSEL[key] = hover
        end
        M.RDMDRAG = nil
      end
    end

    if M.RDMTRIG and not H.mouse.down then
      if r.ValidatePtr(M.RDMTRIG.track, "MediaTrack*") then r.TrackFX_SetParam(M.RDMTRIG.track, M.RDMTRIG.filt, 2, 0) end
      M.RDMTRIG = nil
    end
    menu(track, d, d.fx)

    local p = sel and by[sel]
    local g2 = gx + W1 + 6
    if p and p.rs then
      local pd = M.RDMPD and M.RDMPD[key]
      local guid = r.TrackFX_GetFXGUID(track, p.rs)
      if not pd or pd.guid ~= guid or pd.fx ~= p.rs then
        pd = { fx = p.rs, guid = guid, name = p.name, st = "rs" }
        M.RDMPD = M.RDMPD or {}; M.RDMPD[key] = pd
      end
      pd.name = p.name
      DRAW.rs(track, pd, g2 - 8)
    else
      H.cell(g2, gy, 264, 107)
      H.text(g2 + 9, "SAMPLE", 3, 0x3a4a5a, gy + 9)
      H.text(g2 + 132, sel and ("drop a sound file on " .. M.note_name(sel)) or "drop a sound file on a pad", 3, 0x8a9bab, gy + 50, "c")
      local dropped = sel and M.drop_files("rdmempty" .. key, g2, gy, 264, 107)
      if dropped and #dropped > 0 then M.rdm_drop(track, d.fx, sel, dropped) end
    end
    d.rdm_view = { pads = pads, page = page, sel = sel, rs = p and p.rs }
    d.st_view = { gy = gy, rdm_x = { pads = gx, rs = g2 }, rdm_pad = { PW, PH_, PG } }
  end
  end








  local SD_HEADS = { [0] = {}, { 1 }, { 2 }, { 3 }, { 2, 3 }, { 1 }, { 2 }, { 3 }, { 1, 2 }, { 2, 3 }, { 1, 3 }, { 1, 2, 3 } }
  local SD_NOTE = {}
  for i, den in ipairs({ 1, 2, 4, 8, 16, 32, 64 }) do
    local nm, q = den == 1 and "1" or ("1/" .. den), 4 / den
    SD_NOTE[#SD_NOTE + 1] = { nm .. "D", q * 1.5 }
    SD_NOTE[#SD_NOTE + 1] = { nm, q }
    SD_NOTE[#SD_NOTE + 1] = { nm .. "T", q * 2 / 3 }
  end
  M.SD_NOTE = SD_NOTE

  function M.sd_heads(mode, rate, sync, note, bpm)
    local h, nm = {}, {}
    if sync then
      for k, o in pairs({ [1] = 10, [2] = 5, [3] = 0 }) do
        local n = SD_NOTE[note + o + 1]
        if n then h[k] = n[2] * 60000 / bpm; nm[k] = n[1] end
      end
    else
      h[1] = 177 - 108 * rate; h[2] = 337 - 200 * rate; h[3] = 489 - 300 * rate
    end
    local on = {}
    for _, k in ipairs(SD_HEADS[mode] or {}) do on[k] = true end
    return h, on, nm
  end
  DRAW.sd = function(track, d, x0)
    local P = params(track, d)
    KD = rx_dim(track, d, P)
    local kd0 = KD
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local up = (H.u(10000) / 10000 < 1.25) and 1 or 0
    local rm = (23 - up) / 44
    local t = function(sv) return trim(sv) end
    local mp = P["Mode"]
    local mode = mp and math.floor(gv(track, d, mp) * 11 + 0.5) or 1
    local sync = P["Sync"] and gv(track, d, P["Sync"]) > 0.5
    local note = P["Rate Sync"] and math.floor(gv(track, d, P["Rate Sync"]) * 10 + 0.5) or 0
    local hm, hon, hnm = M.sd_heads(mode, gv(track, d, P["Rate"]), sync, note, r.Master_GetTempo())
    ds_group(track, d, P, gx, gy, 88, "", nil, { { 0, rm, "Input", "Input", t }, { 1, rm, "Dry/Wet", "Dry/Wet", t } },
      function(g, gy_) rx_power(track, d, P, g, gy_, "SPACE DELAY") end)

    local g2 = gx + 94
    ds_group(track, d, P, g2, gy, 128, "MODE", nil,
      { { 0, 1, "Head Pan 1", "Pan 1", t }, { 1, 1, "Head Pan 2", "Pan 2", t }, { 2, 1, "Head Pan 3", "Pan 3", t } },
      function(g, gy_)
        step_box(track, d, mp, g + 5, gy_ + 20, 118, "mode", nil,
          function(k) return k == 0 and "Reverb only" or ("Mode " .. k .. (k >= 5 and " + Rev" or "")) end, 12)
        for k = 1, 3 do
          local bx = g + 4 + (k - 1) * 42
          local lit = hon[k] and not KD
          H.box(bx, gy_ + 38, 36, 12, lit and H.ONC or H.WHITE)
          local s = sync and (hnm[k] or "") or ("%d ms"):format(math.floor(hm[k] + 0.5))
          H.label_box(bx, gy_ + 38, 36, 12, s, 3, (hon[k] and not KD) and H.INK or KDC)
        end
      end)

    local g3 = g2 + 134
    KD = kd0 or mode == 0
    ds_group(track, d, P, g3, gy, 128, "ECHO", nil,
      { { 0, 0, sync and "Rate Sync" or "Rate", sync and "Note" or "Rate",
          sync and function(sv) local n = SD_NOTE[(tonumber(trim(sv)) or 0) + 1]; return n and n[1] or trim(sv) end or t },
        { 1, 0, "Feedback", "Feedback", t }, { 2, 0, "Delay Vol", "Volume", t }, { 0, 1, "Delay Pan", "Pan", t } },
      function(g, gy_) toggle(track, d, P["Sync"], g + 46, gy_ + 78, 76, "Sync", nil, "sync") end)

    local g4 = g3 + 134
    KD = kd0 or (mode >= 1 and mode <= 4)
    ds_group(track, d, P, g4, gy, 128, "REVERB", nil,
      { { 0, 0, "Bass", "Bass", t }, { 1, 0, "Treble", "Treble", t }, { 2, 0, "Rev Vol", "Volume", t }, { 0, 1, "Rev Pan", "Pan", t } },
      function(g, gy_) toggle(track, d, P["Stereo Rev"], g + 46, gy_ + 78, 76, "Stereo", nil, "stereo reverb") end)

    local g5 = g4 + 134
    KD = kd0
    ds_group(track, d, P, g5, gy, 128, "TAPE", nil,
      { { 0, 0, "HPF", "HPF", t }, { 1, 0, "LPF", "LPF", t }, { 2, 0, "Ducking", "Ducking", t },
        { 0, 1, "Noise", "Noise", t }, { 1, 1, "Tape Age", "Tape Age", t } },
      function(g, gy_) toggle(track, d, P["FX Feed"], g + 88, gy_ + 78, 36, "Feed", nil, "fx feed") end)
    KD = false
    H.late_flush()
    d.sd_view = { mode = mode, sync = sync, note = note, heads = hm, on = hon, names = hnm }
    d.st_view = { gy = gy, sd_x = { level = gx, mode = g2, echo = g3, reverb = g4, tape = g5 } }
  end








  M.T1C = M.T1C or {}
  local B64 = {}
  for i, c in ipairs({ ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):byte(1, -1) }) do B64[c] = i - 1 end

  function M.t1_bytes(s, b0, b1)
    local g0, g1 = b0 // 3, b1 // 3
    local out = {}
    for g = g0, g1 do
      local a, b, c, e = s:byte(g * 4 + 1, g * 4 + 4)
      local n = ((B64[a] or 0) << 18) | ((B64[b] or 0) << 12) | ((B64[c] or 0) << 6) | (B64[e] or 0)
      out[#out + 1] = string.char((n >> 16) & 255, (n >> 8) & 255, n & 255)
    end
    local all = table.concat(out)
    return all:sub(b0 - g0 * 3 + 1, b1 - g0 * 3 + 1)
  end


  function M.t1_read(track, d)
    local ok, ch = r.GetTrackStateChunk(track, "", false)
    if not ok then return nil end
    local guid = r.TrackFX_GetFXGUID(track, d.fx)
    local fi = guid and ch:find("FXID " .. guid, 1, true)
    if not fi then return nil end
    local js, k = nil, 1
    while true do
      local a = ch:find("<JS ", k, true)
      if not a or a > fi then break end
      js, k = a, a + 4
    end
    local s0 = js and ch:find("<JS_SER", js, true)
    if not s0 or s0 > fi then return nil end
    local s1 = ch:find(">", s0 + 7, true)
    local s = ch:sub(s0 + 7, s1 - 1):gsub("%s+", "")
    local function f32(i) local b = M.t1_bytes(s, i * 4, i * 4 + 3); return #b == 4 and string.unpack("<f", b) or nil end
    local grid = f32(2)
    local pats = {}
    for pat = 1, 16 do
      local base = 8 + (pat - 1) * 4001
      local n = f32(base)
      if n and n >= 1 and n <= 1000 then
        n = math.floor(n + 0.5)
        local raw = M.t1_bytes(s, (base + 1) * 4, (base + 1 + 4 * n) * 4 - 1)
        if #raw >= 16 * n then
          local pts = {}
          for j = 0, n - 1 do
            local x, y, ten, ty = string.unpack("<ffff", raw, j * 16 + 1)
            pts[#pts + 1] = { x, y, ten, math.floor(ty + 0.5) }
          end
          pats[pat] = pts
        end
      end
    end
    return { pats = pats, grid = (grid and grid >= 2) and math.floor(grid + 0.5) or 16 }
  end

  function M.t1_y(pts, x)
    local val = 0
    for i = #pts - 1, 1, -1 do
      local p1, p2 = pts[i], pts[i + 1]
      local x1, x2, y1, y2, ten, ty = p1[1], p2[1], p1[2], p2[2], p1[3], p1[4]
      if x1 <= x and x2 >= x then
        local pwr = 1.1 ^ math.abs(ten * 50)
        if ty == 0 then val = y1
        elseif x1 == x2 then val = y2
        elseif ty == 1 then
          local f = (x - x1) / (x2 - x1)
          val = ten >= 0 and (f ^ pwr * (y2 - y1) + y1) or (-((1 - f) ^ pwr - 1) * (y2 - y1) + y1)
        elseif ty == 2 then
          local xx, yy = (x2 + x1) / 2, (y2 + y1) / 2
          if x < xx and ten >= 0 then val = ((x - x1) / (xx - x1)) ^ pwr * (yy - y1) + y1
          elseif x < xx then val = -((1 - (x - x1) / (xx - x1)) ^ pwr - 1) * (yy - y1) + y1
          elseif ten >= 0 then val = -((1 - (x - xx) / (x2 - xx)) ^ pwr - 1) * (y2 - yy) + yy
          else val = ((x - xx) / (x2 - xx)) ^ pwr * (y2 - yy) + yy end
        elseif ty == 3 then
          local t = math.max(math.floor(ten ^ 2 * 100), 1)
          if x == x2 then val = y2 else
            local cw = (x2 - x1) / t
            local xc = (x - x1) % cw
            val = xc < cw / 2 and (ten >= 0 and y1 or y2) or (ten >= 0 and y2 or y1)
          end
        elseif ty == 4 then
          local t = 2 * math.floor(math.abs(ten ^ 2 * 100) + 1) - 1
          local amp = (y2 - y1) / 2
          val = -amp * math.cos(t * 2 * math.pi / (2 * (x2 - x1)) * (x - x1)) + y1 + amp
        elseif ty == 5 then
          local tt = 2 * math.floor(math.abs(ten ^ 2 * 100) + 1) - 1
          local t = (x2 - x1) * 2 / tt
          local q = (x - x1) / t
          val = (y2 - y1) * (2 * math.abs(q - math.floor(0.5 + q))) + y1
        elseif ty == 6 then
          local t = math.max(math.floor(ten ^ 2 * 150), 2)
          local ss, si, ys
          if ten >= 0 then ss = (x2 - x1) / t; si = math.floor((x - x1) / ss); ys = (y2 - y1) / (t - 1)
          else ss = (x2 - x1) / (t - 1); si = math.ceil((x - x1) / ss); ys = (y2 - y1) / t end
          val = x == x2 and y2 or (y1 + si * ys)
        elseif ty == 7 then
          local t = math.max(math.floor(ten ^ 2 * 150), 1)
          local gx_, gy_ = (x2 - x1) / t, (y2 - y1) / t
          local si = math.floor((x - x1) / gx_)
          local xx1, xx2 = x1 + gx_ * si, x1 + gx_ * (si + 1)
          local yy1, yy2 = y1 + gy_ * si, y1 + gy_ * (si + 1)
          local xx, yy = (xx1 + xx2) / 2, (yy1 + yy2) / 2
          if x < xx and ten >= 0 then val = ((x - xx1) / (xx - xx1)) ^ 4 * (yy - yy1) + yy1
          elseif x < xx then val = -((1 - (x - xx1) / (xx - xx1)) ^ 4 - 1) * (yy - yy1) + yy1
          elseif ten >= 0 then val = -((1 - (x - xx) / (xx2 - xx)) ^ 4 - 1) * (yy2 - yy) + yy
          else val = ((x - xx) / (xx2 - xx)) ^ 4 * (yy2 - yy) + yy end
        end
        return val
      end
    end
    return val
  end
  local function t1_graph(track, d, P, x, y, w, h)
    local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
    local pat = math.floor(gv(track, d, P["Pattern"]) * 15 + 0.5) + 1
    local pc = P["Rack curve edits"]
    local cnt = pc and r.TrackFX_GetParam(track, d.fx, pc) or nil
    local c = M.T1C[d.guid]
    local now = r.time_precise()


    local stale = not c or (cnt and c.cnt ~= cnt and now - c.t > 0.3)
      or (not cnt and now - c.t > 1.0 and r.TrackFX_GetOpen(track, d.fx))
    if stale then
      local t0 = r.time_precise()
      local got = M.t1_read(track, d)
      c = { cnt = cnt, t = now, pats = got and got.pats or {}, grid = got and got.grid or 16, ms = (r.time_precise() - t0) * 1000,
        reads = (c and c.reads or 0) + 1 }
      M.T1C[d.guid] = c
    end
    c.pts = c.pats[pat]


    local L0, T0, R0, B0 = ox + u(x), oy + u(WY(y)), ox + u(x + w), oy + u(WY(y + h))
    local L, T, R, B = L0 + u(4), T0 + u(4), R0 - u(4), B0 - u(4)
    local function A(rgb, a) return (rgb << 8) | math.floor(a * 255 + 0.5) end
    FXRACK_RAW(true)
    r.ImGui_DrawList_AddRectFilled(dl, L0, T0, R0, B0, A(0x141618, 1))
    r.ImGui_DrawList_PushClipRect(dl, L0, T0, R0, B0, true)

    r.ImGui_DrawList_AddTriangleFilled(dl, L, T, L, B, R, B, A(0x000000, 0.5))
    local g = c.grid
    for i = 0, g do
      local gx_, gy_ = L + (R - L) * i / g, T + (B - T) * i / g
      local a = (g % 4 == 0 and i > 0 and i % 4 == 0 and i < g) and 0.15 or 0.075
      r.ImGui_DrawList_AddLine(dl, L, gy_, R, gy_, A(0xffffff, a), 1)
      r.ImGui_DrawList_AddLine(dl, gx_, T, gx_, B, A(0xffffff, a), 1)
      r.ImGui_DrawList_AddLine(dl, gx_, T, R, B - (B - T) * i / g, A(0xffffff, 0.04), 1)
      r.ImGui_DrawList_AddLine(dl, L, gy_, R - (R - L) * i / g, B, A(0xffffff, 0.04), 1)
    end

    local pp = P["Rack seek position"]
    local sp = pp and r.TrackFX_GetParam(track, d.fx, pp) or -1
    if sp >= 0 then
      local sx = L + (R - L) * sp
      local sv = r.TrackFX_GetParam(track, d.fx, P["Rack seek value"])
      r.ImGui_DrawList_AddLine(dl, sx, T, sx, B, A(0x00ff00, 0.5), 1)
      r.ImGui_DrawList_AddCircle(dl, sx, T + (B - T) * sv, u(2.6), A(0x00ff00, 1), 0, math.max(1, u(0.6)))
    end

    local pts = c.pts
    if pts and #pts >= 2 then
      local W = math.max(1, math.floor(R - L))
      local prev
      for px = 0, W do
        local v = M.t1_y(pts, px / W)
        local yy = T + (B - T) * v
        r.ImGui_DrawList_AddRectFilled(dl, L + px, T, L + px + 1, yy, A(0xffffff, 0.0625))
        if prev then r.ImGui_DrawList_AddLine(dl, L + px - 1, prev, L + px, yy, A(0xffffff, 1), math.max(1, u(0.5))) end
        prev = yy
      end
      for i = 1, #pts - 1 do
        local p1, p2 = pts[i], pts[i + 1]
        local col_ = math.abs(p1[1] - p2[1]) < 0.01 or math.abs(p1[2] - p2[2]) < 0.01
        if not col_ and p1[4] ~= 0 then
          local mx = (p1[1] + p2[1]) / 2
          local my = p1[4] > 1 and (p1[2] + p2[2]) / 2 or M.t1_y(pts, mx)
          r.ImGui_DrawList_AddCircle(dl, L + (R - L) * mx, T + (B - T) * my, u(1.3), A(0x00ff80, 1), 0, 1)
        end
      end
      for _, p in ipairs(pts) do r.ImGui_DrawList_AddCircleFilled(dl, L + (R - L) * p[1], T + (B - T) * p[2], u(1.7), A(0xffffff, 1)) end
    end
    r.ImGui_DrawList_PopClipRect(dl)
    FXRACK_RAW(false)
    d.t1_view = { pat = pat, pts = pts and #pts or 0, grid = c.grid, read_ms = c.ms, reads = c.reads, seek = sp }
  end
  DRAW.t1 = function(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8

    H.cell(gx, gy, 260, 107)
    t1_graph(track, d, P, gx + 6, gy + 6, 248, 95)

    local g2 = gx + 266
    H.cell(g2, gy, 100, 107); M.loose(d, g2, gy, 100)
    H.text(g2 + 9, "PATTERN", 3, 0x3a4a5a, gy + 9)
    local pp = P["Pattern"]
    if pp then
      local cur = math.floor(gv(track, d, pp) * 15 + 0.5) + 1
      for n = 1, 16 do
        local bx, by = g2 + 8 + ((n - 1) % 4) * 22, gy + 22 + ((n - 1) // 4) * 20
        H.box(bx, by, 20, 12, n == cur and H.ONC or H.WHITE)
        H.label_box(bx, by, 20, 12, tostring(n), 3, H.INK)
        if n ~= cur and H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, 20, 12) then
          H.late_click(track, d, pp, (n - 1) / 15, "pattern " .. n)
        end
      end
    end

    local g3 = g2 + 106
    H.cell(g3, gy, 128, 107); M.loose(d, g3, gy, 128)
    H.text(g3 + 9, "TIME", 3, 0x3a4a5a, gy + 9)
    step_box(track, d, P["Tempo sync"], g3 + 8, gy + 22, 112, "tempo sync", "Sync", nil, 18)
    step_box(track, d, P["Resync Quantize"], g3 + 8, gy + 42, 112, "resync quantize", "Resync", nil, 18)
    local off = gv(track, d, P["Tempo sync"]) < 0.5 / 17
    KD = not off
    knob(track, d, P["Rate (Hz)"], "Rate", g3 + 64, gy + 84, 7.5, nil, " Hz")
    KD = false

    local g4 = g3 + 134
    H.cell(g4, gy, 88, 107); M.loose(d, g4, gy, 88)
    H.text(g4 + 9, "MIDI OUT", 3, 0x3a4a5a, gy + 9)
    toggle(track, d, P["Send MIDI PitchBend (for VJ Sync)"], g4 + 8, gy + 22, 72, "PitchBend", nil, "PitchBend out")
    step_box(track, d, P["MIDI Out Channel"], g4 + 8, gy + 42, 72, "MIDI out channel", "Ch", function(k) return tostring(k + 1) end, 16)


    local pv = P["Rack seek value"]
    if pv then
      local pb_on = gv(track, d, P["Send MIDI PitchBend (for VJ Sync)"]) > 0.5
      local val = math.max(0, math.min(16383, math.floor(r.TrackFX_GetParam(track, d.fx, pv) * 16383)))
      local ink = pb_on and 0x3a4a5a or 0xa9b6c2
      H.text(g4 + 44, "SENT", 3, ink, gy + 66, "c")
      H.box(g4 + 8, gy + 74, 72, 10, H.WHITE)




      local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
      local a, b = WR(gy + 74, 10)
      local LN = H.LNp()
      local x0, x1, y0, y1 = u(g4 + 8) + LN, u(g4 + 80) - LN, u(a) + LN, u(a + b) - LN
      local fx = x0 + math.floor((x1 - x0) * val / 16383 + 0.5)
      if fx > x0 then
        r.ImGui_DrawList_PushClipRect(dl, ox + x0, oy + y0, ox + fx, oy + y1, true)
        r.ImGui_DrawList_AddRectFilled(dl, ox + x0, oy + y0, ox + x1, oy + y1, H.col(pb_on and H.ONC or 0xd2dae2), u(4) - LN)
        r.ImGui_DrawList_PopClipRect(dl)
      end
      H.text(g4 + 44, tostring(val), 3, ink, gy + 94, "c")
      d.t1_sent = val
    end
    H.late_flush()
    d.st_view = { gy = gy, t1_x = { curve = gx, pattern = g2, time = g3, midi = g4 } }
  end







  DRAW.ps = function(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8
    local ch1 = function(k) return tostring(k + 1) end

    H.cell(gx, gy, 118, 107); M.loose(d, gx, gy, 118)
    H.text(gx + 9, "CHANNELS", 3, 0x3a4a5a, gy + 9)
    step_box(track, d, P["Lowest MIDI Output Channel"], gx + 8, gy + 22, 102, "lowest channel", "Lowest", ch1, 16)
    step_box(track, d, P["Number of Voices"], gx + 8, gy + 42, 102, "voices", "Voices", ch1, 16)

    do
      local lo_ = P["Lowest MIDI Output Channel"] and math.floor(gv(track, d, P["Lowest MIDI Output Channel"]) * 15 + 0.5) or 0
      local nv_ = P["Number of Voices"] and math.floor(gv(track, d, P["Number of Voices"]) * 15 + 0.5) or 15
      local hi_ = math.min(15, lo_ + nv_)
      H.text(gx + 59, "Notes out on", 3, 0x3a4a5a, gy + 68, "c")
      H.text(gx + 59, lo_ == hi_ and ("ch %d"):format(lo_ + 1) or ("ch %d - %d"):format(lo_ + 1, hi_ + 1), 3, H.INK, gy + 84, "c")
    end

    local g2 = gx + 124
    H.cell(g2, gy, 118, 107); M.loose(d, g2, gy, 118)
    H.text(g2 + 9, "RELEASE", 3, 0x3a4a5a, gy + 9)
    local cp = P["Get Release Time from Master EG (Class)"]
    local slave = cp and gv(track, d, cp) > 0.25
    if cp then

      H.box(g2 + 8, gy + 22, 49, 12, slave and H.WHITE or H.ONC); H.label_box(g2 + 8, gy + 22, 49, 12, "Own", 3, H.INK)
      H.box(g2 + 61, gy + 22, 49, 12, slave and H.ONC or H.WHITE); H.label_box(g2 + 61, gy + 22, 49, 12, "Master EG", 3, H.INK)
      if H.mouse.pressed and not H.busy() then
        if slave and H.hit_rect(g2 + 8, gy + 22, 49, 12) then H.late_click(track, d, cp, 0, "release own")
        elseif not slave and H.hit_rect(g2 + 61, gy + 22, 49, 12) then H.late_click(track, d, cp, 0.5, "release from master EG") end
      end
    end
    step_box(track, d, P["Group"], g2 + 8, gy + 42, 102, "group", "Group", ch1, 16)
    KD = slave
    knob(track, d, P["Release Time (seconds)"], "Time", g2 + 59, gy + 84, 7.5, nil, " s")
    KD = false


    local g3 = g2 + 124
    H.cell(g3, gy, 194, 107)
    H.text(g3 + 9, "VOICES", 3, 0x3a4a5a, gy + 9)
    local lo = P["Lowest MIDI Output Channel"] and math.floor(gv(track, d, P["Lowest MIDI Output Channel"]) * 15 + 0.5) or 0
    local nv = P["Number of Voices"] and math.floor(gv(track, d, P["Number of Voices"]) * 15 + 0.5) or 15
    local hi = math.min(15, lo + nv)


    local bp, op
    if r.TrackFX_GetNumParams(track, d.fx) >= 10 then
      local _, n5 = r.TrackFX_GetParamName(track, d.fx, 5, "")
      local _, n6 = r.TrackFX_GetParamName(track, d.fx, 6, "")
      if n5 == "Rack channels in use" and n6 == "Rack overflow" then bp, op = 5, 6 end
    end
    local busy = bp and math.floor(r.TrackFX_GetParam(track, d.fx, bp) + 0.5) or 0
    local over = op and r.TrackFX_GetParam(track, d.fx, op) > 0.5


    local np
    if bp and r.TrackFX_GetNumParams(track, d.fx) >= 16 then
      local _, n7 = r.TrackFX_GetParamName(track, d.fx, 7, "")
      if n7 == "Rack notes 1" then np = 7 end
    end
    local notes = {}
    if np then
      for s = 0, 5 do
        local v = math.floor(r.TrackFX_GetParam(track, d.fx, np + s) + 0.5)

        for k = 0, 2 do notes[s * 3 + k] = (v // ({ 1, 128, 16384 })[k + 1]) % 128 - 1 end
      end
    end
    local used = 0

    for c = 0, 15 do
      local bx, by = g3 + 6 + (c % 8) * 23, gy + 22 + (c // 8) * 30
      local inr = c >= lo and c <= hi
      local on = inr and (busy >> c) & 1 == 1
      if on then used = used + 1 end
      local fill = not inr and 0xeef1f4 or (c == hi and over) and 0xff7a14 or on and H.ONC or H.WHITE
      H.box(bx, by, 22, 26, fill)
      H.label_box(bx, by + 1, 22, 12, tostring(c + 1), 3, inr and 0x3a4a5a or KDC)
      local nt = notes[c]
      if on and nt and nt >= 0 then H.label_box(bx, by + 13, 22, 12, MPF.note(nt), 3, H.INK) end
    end

    if bp then
      H.text(g3 + 97, ("%d of %d in use"):format(used, hi - lo + 1), 3, H.INK, gy + 92, "c")
      if over then H.text(g3 + 186, ("overflow on ch %d"):format(hi + 1), 3, 0xc25400, gy + 9, "r") end
    else
      H.text(g3 + 97, "in use: shown by the rack's copy", 3, KDC, gy + 92, "c")
    end
    local nn = {}
    for c = lo, hi do nn[#nn + 1] = notes[c] or -1 end
    d.ps_view = { lo = lo, hi = hi, busy = busy, over = over, used = used, notes = nn }
    H.late_flush()
    d.st_view = { gy = gy, ps_x = { channels = gx, release = g2, voices = g3 } }
  end



  DRAW.ng = function(track, d, x0)
    local P = params(track, d)
    d.late_undo = true
    local gy = H.M + 22
    local gx = x0 + 8

    H.cell(gx, gy, 130, 107); M.loose(d, gx, gy, 130)
    H.text(gx + 9, "GATE", 3, 0x3a4a5a, gy + 9)
    step_box(track, d, P["One in N"], gx + 8, gy + 22, 114, "one in N", "1 in", function(k) return tostring(k + 1) end, 16)
    step_box(track, d, P["Channel"], gx + 8, gy + 42, 114, "channel", "Ch", function(k) return k == 0 and "All" or tostring(k) end, 17)
    knob(track, d, P["Probability (%)"], "Probability", gx + 65, gy + 84, 7.5, nil, " %")

    local g2 = gx + 136
    H.cell(g2, gy, 200, 107); M.loose(d, g2, gy, 200)
    H.text(g2 + 9, "BEAT WINDOW", 3, 0x3a4a5a, gy + 9)
    local wp = P["Beat window"]
    local won = wp and gv(track, d, wp) > 0.5
    toggle(track, d, wp, g2 + 8, gy + 22, 50, "On", nil, "beat window")
    step_box(track, d, P["Cycle (beats)"], g2 + 64, gy + 22, 128, "cycle", "Cycle",
      function(k) return ({ "1/4", "1/2", "1", "2", "4", "8", "16" })[k + 1] .. (k == 2 and " beat" or " beats") end, 7)

    local st = P["Window start"] and (r.TrackFX_GetParam(track, d.fx, P["Window start"])) or 0
    local sz = P["Window size"] and (r.TrackFX_GetParam(track, d.fx, P["Window size"])) or 0.5
    local bx, bw = g2 + 8, 184
    H.box(bx, gy + 42, bw, 12, H.WHITE)
    do
      local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
      local a, b = WR(gy + 42, 12)
      local LN = H.LNp()
      local x0_, x1_, y0, y1 = u(bx) + LN, u(bx + bw) - LN, u(a) + LN, u(a + b) - LN
      local fill = H.col(won and H.ONC or 0xd2dae2)
      local function seg(f0, f1)
        local s0, s1 = x0_ + (x1_ - x0_) * f0, x0_ + (x1_ - x0_) * f1
        if s1 <= s0 then return end
        r.ImGui_DrawList_PushClipRect(dl, ox + s0, oy + y0, ox + s1, oy + y1, true)
        r.ImGui_DrawList_AddRectFilled(dl, ox + x0_, oy + y0, ox + x1_, oy + y1, fill, u(4) - LN)
        r.ImGui_DrawList_PopClipRect(dl)
      end
      local e = st + sz
      if e <= 1 then seg(st, e) else seg(st, 1); seg(0, e - 1) end
      local pp = P["Rack cycle position"]
      local pos = pp and (r.TrackFX_GetParam(track, d.fx, pp)) or -1
      if pos >= 0 then
        local px = math.floor(x0_ + (x1_ - x0_) * pos) + 0.5
        r.ImGui_DrawList_AddLine(dl, ox + px, oy + y0 - LN, ox + px, oy + y1 + LN, H.col(H.INK), math.max(1, u(1.5)))
      end
      d.ng_pos = pos
    end
    KD = not won
    knob(track, d, P["Window start"], "Start", g2 + 60, gy + 84, 7.5)
    knob(track, d, P["Window size"], "Size", g2 + 140, gy + 84, 7.5)
    KD = false

    local g3 = g2 + 206
    H.cell(g3, gy, 120, 107); M.loose(d, g3, gy, 120)
    H.text(g3 + 9, "NOTES", 3, 0x3a4a5a, gy + 9)
    local function cnt(nm) return P[nm] and math.floor((r.TrackFX_GetParam(track, d.fx, P[nm])) + 0.5) or 0 end
    local np, nd = cnt("Rack notes passed"), cnt("Rack notes dropped")
    local last = cnt("Rack last note (0 none, 1 passed, 2 dropped)")
    H.text(g3 + 9, "PASSED", 3, 0x3a4a5a, gy + 30)
    H.text(g3 + 111, tostring(np), 3, H.INK, gy + 30, "r")
    H.text(g3 + 9, "DROPPED", 3, 0x3a4a5a, gy + 48)
    H.text(g3 + 111, tostring(nd), 3, H.INK, gy + 48, "r")
    H.box(g3 + 8, gy + 66, 104, 12, last == 1 and H.ONC or H.WHITE)
    H.label_box(g3 + 8, gy + 66, 104, 12, last == 1 and "last: passed" or last == 2 and "last: dropped" or "last: -", 3, H.INK)
    if np + nd > 0 then H.text(g3 + 60, ("%d %% passed"):format(math.floor(100 * np / (np + nd) + 0.5)), 3, H.INK, gy + 92, "c") end
    d.ng_view = { passed = np, dropped = nd, last = last, start = st, size = sz, on = won }
    H.late_flush()
    d.st_view = { gy = gy, ng_x = { gate = gx, window = g2, notes = g3 } }
  end



  do
    local B = {}
    B.NN = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
    function B.f0(fmt, unit) return function(sv) local v = tonumber(trim(sv)); return v and (fmt:format(v) .. unit) or trim(sv) end end
    function B.raw(track, d, p) return p and (r.TrackFX_GetParam(track, d.fx, p)) or 0 end
    function B.px(x, y) return H.ox() + H.u(x), H.oy() + H.u(WY(y)) end








    M.BTC = {}
    function M.BTC.read(track, d)
      local guid = r.TrackFX_GetFXGUID(track, d.fx)
      local ok, ch = r.GetTrackStateChunk(track, "", false)
      if not (ok and guid) then return nil end
      local gp = ch:find("FXID " .. guid, 1, true)
      if not gp then return nil end
      local js, from = nil, 1
      while true do
        local a = ch:find('<JS ', from, true)
        if not a or a > gp then break end
        js = a; from = a + 1
      end
      local s1 = js and ch:find("<JS_SER", js, true)
      if not s1 or s1 > gp then return nil end
      local b1 = ch:find("\n", s1, true)
      local e1 = b1 and ch:find("\n%s*>", b1)
      if not e1 then return nil end
      local parts = {}
      for ln in ch:sub(b1 + 1, e1):gmatch("%S+") do parts[#parts + 1] = MPF.unb64(ln) end
      local b = table.concat(parts)
      local per = 3 + 256
      if #b < 4 * per * 4 then return nil end
      local pats = {}
      for k = 0, 3 do
        local o = k * per * 4
        local function fl(i) return (string.unpack("<f", b, o + i * 4 + 1)) end
        local n = math.max(0, math.min(128, math.floor(fl(2) + 0.5)))
        local pts = {}
        for i = 0, n - 1 do pts[#pts + 1] = { fl(3 + i), fl(3 + 128 + i) } end
        pats[k + 1] = { loop = fl(0), pts = pts }
      end
      return pats
    end




    M.BTC.FILES = { "tobo_btw_mouse3full.jsfx-inc", "tobo_btw_grid.jsfx-inc", "tobo_btw_curve.jsfx-inc",
      "tobo_btw_gfxlib.jsfx-inc", "tobo_rack_btwcurve.jsfx" }



    M.FIX = {
      btc = { copy = "tobo_rack_btwcurve.jsfx", files = M.BTC.FILES, orig = "Btw Curve%.jsfx$", what = "Btw Curve" },
      bp12 = { copy = "tobo_rack_btwpitch12.jsfx", files = { "tobo_rack_btwpitch12.jsfx" },
        orig = "Btw Pitch_12 Modulator$", what = "Btw Pitch_12" },
      bts = { copy = "tobo_rack_btwtoggle4.jsfx", files = { "tobo_rack_btwtoggle4.jsfx" },
        orig = "Btw Toggle Select 4  Modulator%.jsfx$", what = "Btw Toggle Select 4" },
      ccc = { copy = "tobo_rack_cccomp.jsfx", files = { "tobo_rack_cccomp.jsfx" },
        orig = "sjrb%-MIDI%-CC%-Compressor%.jsfx$", what = "MIDI CC Compressor" },
      ktv = { copy = "tobo_rack_ktvel.jsfx", files = { "tobo_rack_ktvel.jsfx" },
        orig = "nait_MIDI Keytracked Velocity_v1%.1%.jsfx$", what = "Keytracked Velocity" },
      ktc = { copy = "tobo_rack_ktcc.jsfx", files = { "tobo_rack_ktcc.jsfx" },
        orig = "nait_MIDI Keytracked CC%.jsfx$", what = "Keytracked CC" },
      jds = { copy = "tobo_rack_jdsynth.jsfx", files = { "tobo_jds_envlib.jsfx-inc", "tobo_jds_gfxlib.jsfx-inc",
        "tobo_jds_mouselib.jsfx-inc", "tobo_jds_pad.jsfx-inc", "tobo_jds_svf_filter.jsfx-inc", "tobo_rack_jdsynth.jsfx" },
        orig = "jsdrumsynth%.jsfx$", what = "JSDrumsynth" },

      nhs = { copy = "tobo_rack_null_half_speed.jsfx", files = { "tobo_rack_null_half_speed.jsfx" },
        orig = "null_jsfx[/\\]half_speed%.jsfx$", what = "NULL Half Speed" },
      nsl = { copy = "tobo_rack_null_slicer.jsfx", files = { "tobo_rack_null_slicer.jsfx" },
        orig = "null_jsfx[/\\]slicer%.jsfx$", what = "NULL Slicer" },
      nch = { copy = "tobo_rack_null_chords.jsfx", files = { "tobo_rack_null_chords.jsfx" },
        orig = "null_jsfx[/\\]chords%.jsfx$", what = "NULL Chords" },
      nne = { copy = "tobo_rack_null_note_echo.jsfx", files = { "tobo_rack_null_note_echo.jsfx" },
        orig = "null_jsfx[/\\]note_echo%.jsfx$", what = "NULL Note Echo" },
      nst = { copy = "tobo_rack_null_strum.jsfx", files = { "tobo_rack_null_strum.jsfx" },
        orig = "null_jsfx[/\\]strum%.jsfx$", what = "NULL Strum" },
      npm = { copy = "tobo_rack_null_pitch_to_midi.jsfx", files = { "tobo_rack_null_pitch_to_midi.jsfx" },
        orig = "null_jsfx[/\\]pitch_to_midi%.jsfx$", what = "NULL Pitch to MIDI" },


      eh1 = { copy = "tobo_rack_eventhorizon.jsfx", files = { "tobo_rack_eventhorizon.jsfx" },
        orig = "sstillwell[/\\]eventhorizon$", what = "Event Horizon Clipper" },
      eh2 = { copy = "tobo_rack_eventhorizon2.jsfx", files = { "tobo_rack_eventhorizon2.jsfx" },
        orig = "sstillwell[/\\]eventhorizon2$", what = "Event Horizon Limiter/Clipper" },


      stc = { copy = "tobo_rack_saike_tight.jsfx", files = { "tobo_saike_upsamplers.jsfx-inc", "tobo_rack_saike_tight.jsfx" },
        orig = "Tight_Compressor%.jsfx$", what = "Saike Tight Compressor" },
      aby = { copy = "tobo_rack_saike_abyss.jsfx", files = { "tobo_saike_abyss_pitchlib.jsfx-inc", "tobo_saike_abyss_delays.jsfx-inc",
        "tobo_saike_abyss_verb.jsfx-inc", "tobo_rack_saike_abyss.jsfx" }, orig = "saike_abyss%.jsfx$", what = "Abyss Reverb" },
      sps = { copy = "tobo_rack_saike_pitch.jsfx", files = { "tobo_saike_pitchlib.jsfx-inc", "tobo_rack_saike_pitch.jsfx" },
        orig = "Saike_Pitch_Shift%.jsfx$", what = "Saike Pitch Shifter" },

      fmf = { copy = "tobo_rack_saike_fmfilter2.jsfx", files = { "tobo_fview.jsfx-inc", "tobo_Saike_Yutani_midilib.jsfx-inc",
        "tobo_Saike_Yutani_distortion.jsfx-inc", "tobo_Saike_Yutani_Envelope.jsfx-inc", "tobo_Saike_Yutani_interpolators.jsfx-inc",
        "tobo_Saike_Yutani_Filters.jsfx-inc", "tobo_Saike_Yutani_oversampling.jsfx-inc", "tobo_Saike_Yutani_upsamplers.jsfx-inc",
        "tobo_Saike_Yutani_widgetdata.jsfx-inc", "tobo_Saike_Yutani_widgets.jsfx-inc", "tobo_Saike_Yutani_sample_delay_buffer.jsfx-inc",
        "tobo_Saike_Yutani_LFOs.jsfx-inc", "tobo_Saike_Yutani_Delays.jsfx-inc", "tobo_rack_saike_fmfilter2.jsfx" },
        orig = "Saike_FMFilter2%.jsfx$", what = "Saike FM Filter 2" },
      mgm = { copy = "tobo_rack_mgm.jsfx", files = { "tobo_rack_mgm.jsfx" }, orig = "MajorGeneralMIDI%.jsfx$", what = "Major General MIDI" },
      drm = { copy = "tobo_rack_drmeter.jsfx", files = { "tobo_rack_drmeter.jsfx" },
        orig = "Dynamic Range Meter LBX %(ZenoMOD%)$", what = "Dynamic Range Meter" },
      aus = { copy = "tobo_rack_audiostats.jsfx", files = { "tobo_rack_audiostats.jsfx" }, orig = "schwa[/\\]audio_statistics$", what = "Audio Statistics" },

      qkf = { copy = "tobo_rack_quickfilter.jsfx", files = { "tobo_qf.svf_filter.jsfx-inc", "tobo_rack_quickfilter.jsfx" }, orig = "QuickFilter%.jsfx$", what = "QuickFilter" },
      skf = { copy = "tobo_rack_skfilter.jsfx", files = { "tobo_skf.Saike_Yutani_Filters.jsfx-inc", "tobo_skf.Saike_Yutani_oversampling.jsfx-inc", "tobo_skf.Saike_Yutani_upsamplers.jsfx-inc", "tobo_rack_skfilter.jsfx" }, orig = "skfilter%.jsfx$", what = "SKFilter" },
      smf = { copy = "tobo_rack_saike_morph.jsfx", files = { "tobo_fview.jsfx-inc", "tobo_rack_saike_morph.jsfx" }, orig = "Saike_Morph%.jsfx$", what = "Saike Morphing Filter" },
      qkd = { copy = "tobo_rack_quickdelay.jsfx", files = { "tobo_qd.delay.jsfx-inc", "tobo_qd.rbj_filter.jsfx-inc", "tobo_qd.saike_pitchlib.jsfx-inc", "tobo_rack_quickdelay.jsfx" }, orig = "QuickDelay%.jsfx$", what = "QuickDelay" },
      avo = { copy = "tobo_rack_avocado.jsfx", files = { "tobo_rack_avocado.jsfx" }, orig = "avocado_glitch$", what = "Avocado" },
      ton = { copy = "tobo_rack_tonifier.jsfx", files = { "tobo_rack_tonifier.jsfx" }, orig = "tonifier2$", what = "Tonifier" },
      awd = { copy = "tobo_rack_autowidth.jsfx", files = { "tobo_rack_autowidth.jsfx" }, orig = "Auto%-Wideness v1%.0$", what = "Auto-Wideness" },
      apt = { copy = "tobo_rack_autopan_tx.jsfx", files = { "tobo_rack_autopan_tx.jsfx" }, orig = "Auto%-Pan v1%.1 %(Transmitter%)$", what = "Auto-Pan Transmitter" },

      svb = { copy = "tobo_rack_satanverb.jsfx", files = { "tobo_sview.jsfx-inc", "tobo_satan_widgetdata.jsfx-inc", "tobo_satan_widgets.jsfx-inc", "tobo_rack_satanverb.jsfx" }, orig = "SatanVerb%.jsfx$", what = "SatanVerb" },
      swl = { copy = "tobo_rack_swellotron.jsfx", files = { "tobo_sview.jsfx-inc", "tobo_rack_swellotron.jsfx" }, orig = "Swellotron%.jsfx$", what = "Swellotron" },

      sqs = { copy = "tobo_rack_seqs.jsfx", files = { "tobo_seqs_delays.jsfx-inc", "tobo_seqs_envelope.jsfx-inc", "tobo_seqs_filters.jsfx-inc", "tobo_seqs_interpolators.jsfx-inc", "tobo_seqs_midilib.jsfx-inc", "tobo_seqs_pitchlib.jsfx-inc", "tobo_seqs_widgetdata.jsfx-inc", "tobo_seqs_widgets.jsfx-inc", "tobo_rack_seqs.jsfx" }, orig = "SequencedFX%.jsfx$", what = "SEQS" },

      par = { copy = "tobo_rack_partials.jsfx", files = { "tobo_partials_saike_modal_custom.jsfx-inc", "tobo_partials_saike_partials_playback.jsfx-inc", "tobo_partials_saike_modal.jsfx-inc", "tobo_partials_saike_modal_kp_midi.jsfx-inc", "tobo_partials_saike_modal_stft.jsfx-inc", "tobo_partials_saike_modal_gfx.jsfx-inc", "tobo_partials_saike_partial_array.jsfx-inc", "tobo_partials_saike_vowel_data.jsfx-inc", "tobo_partials_saike_modal_buffer.jsfx-inc", "tobo_partials_saike_partials_sample_editor.jsfx-inc", "tobo_partials_saike_modal_impulses.jsfx-inc", "tobo_partials_saike_partials_fx.jsfx-inc", "tobo_partials_saike_vowel_data.dat", "tobo_partials_saike_female_vowel_data.dat", "tobo_partials_logo.dat", "tobo_rack_partials.jsfx" }, orig = "saike_partials%.jsfx$", what = "Partials" },

      fth = { copy = "tobo_rack_filther.jsfx", files = { "tobo_rack_filther.jsfx" }, orig = "Filther%.jsfx$", what = "Filther" },

      vlc = { copy = "tobo_rack_velocity.jsfx", files = { "tobo_mview.jsfx-inc", "tobo_rack_velocity.jsfx" }, orig = "midi_velocitycontrol$", what = "Velocity Control" },
      ccm = { copy = "tobo_rack_ccmap.jsfx", files = { "tobo_mview.jsfx-inc", "tobo_rack_ccmap.jsfx" }, orig = "midi_CC_mapper$", what = "CC Mapper" },
      nrp = { copy = "tobo_rack_repeater.jsfx", files = { "tobo_mview.jsfx-inc", "tobo_rack_repeater.jsfx" }, orig = "midi_note_repeater$", what = "Note Repeater" },
      ksn = { copy = "tobo_rack_keysnap.jsfx", files = { "tobo_mview.jsfx-inc", "tobo_rack_keysnap.jsfx" }, orig = "MIDI_KeySnap$", what = "Snap To Key" },
      mt2 = { copy = "tobo_rack_miditool.jsfx", files = { "tobo_mview.jsfx-inc", "tobo_rack_miditool.jsfx" }, orig = "MIDI_Tool II$", what = "MIDI Tool v2" },
      euc = { copy = "tobo_rack_euclid.jsfx", files = { "tobo_mview.jsfx-inc", "tobo_rack_euclid.jsfx" }, orig = "Euclidean SequencerLive%.jsfx$", what = "Euclidean Sequencer" },

      tsp = { copy = "tobo_rack_transplit.jsfx", files = { "tobo_splitout.jsfx-inc", "tobo_lewl_math.jsfx-inc", "tobo_rack_transplit.jsfx" }, orig = "lewloiwc_amplitude_splitter_transient%.jsfx$", what = "Transient Splitter" },
      fsp = { copy = "tobo_rack_freqsplit.jsfx", files = { "tobo_splitout.jsfx-inc", "tobo_lewl_math.jsfx-inc", "tobo_rack_freqsplit.jsfx" }, orig = "lewloiwc_frequency_splitter%.jsfx$", what = "Frequency Splitter" },
      b3s = { copy = "tobo_rack_band3.jsfx", files = { "tobo_splitout.jsfx-inc", "tobo_rack_band3.jsfx" }, orig = "3BandSplitter$", what = "3-Band Splitter" },
      msd = { copy = "tobo_rack_msdec.jsfx", files = { "tobo_splitout.jsfx-inc", "tobo_rack_msdec.jsfx" }, orig = "KanakaMS5$", what = "Mid/Side Decoder" },

      lud = { copy = "tobo_rack_loudness.jsfx", files = { "tobo_rack_loudness.jsfx" }, orig = "analysis[/\\]loudness_meter$", what = "Loudness Meter" },
      gdy = { copy = "tobo_rack_gendyn.jsfx", files = { "tobo_toolview.jsfx-inc", "tobo_rack_gendyn.jsfx" }, orig = "general_dynamics$", what = "General Dynamics" },
      shl = { copy = "tobo_rack_spechold.jsfx", files = { "tobo_toolview.jsfx-inc", "tobo_rack_spechold.jsfx" }, orig = "spectral_hold$", what = "Spectral Hold" },
      phr = { copy = "tobo_rack_phaserot.jsfx", files = { "tobo_toolview.jsfx-inc", "tobo_rack_phaserot.jsfx" }, orig = "utility[/\\]phase_adjust$", what = "Phase Rotator" },
      pkf = { copy = "tobo_rack_peakfollow.jsfx", files = { "tobo_toolview.jsfx-inc", "tobo_rack_peakfollow.jsfx" }, orig = "autopeakfilter$", what = "Peak-Following Filter" },
      apr = { copy = "tobo_rack_autopan_rx.jsfx", files = { "tobo_rack_autopan_rx.jsfx" }, orig = "Auto%-Pan v1%.1 %(Receiver%)$", what = "Auto-Pan Receiver" },
    }

    function M.is_copy(track, d, F)
      local ok, id = r.TrackFX_GetNamedConfigParm(track, d.fx, "fx_ident")
      return ok and id and id:find(F.copy, 1, true) ~= nil or false
    end




    function M.swap_copy(track, d, F, hush)
      for _, f in ipairs(F.files) do
        if not H.install(f) then return false, "install " .. f end
      end
      local guid = r.TrackFX_GetFXGUID(track, d.fx)
      local ok, ch = r.GetTrackStateChunk(track, "", false)
      if not (ok and guid) then return false, "chunk" end
      local gp = ch:find("FXID " .. guid, 1, true)
      if not gp then return false, "fxid" end
      local js, from = nil, 1
      while true do
        local a = ch:find('<JS ', from, true)
        if not a or a > gp then break end
        js = a; from = a + 1
      end
      if not js then return false, "js line" end

      local p0, p1, rest
      if ch:sub(js + 4, js + 4) == '"' then
        local q2 = ch:find('"', js + 5, true)
        if not q2 then return false, "js path" end
        p0, p1, rest = js + 5, q2 - 1, q2 + 1
      else
        local sp = ch:find("[%s]", js + 4)
        if not sp then return false, "js path" end
        p0, p1, rest = js + 4, sp - 1, sp
      end
      local path = ch:sub(p0, p1)
      if not path:find(F.orig) then return false, "not " .. F.what .. ": " .. path end
      local new = ch:sub(1, js + 3) .. '"fx_rack_dock/' .. F.copy .. '"' .. ch:sub(rest)
      if hush then
        new = new:gsub("(\nVOLPAN )%S+", "%10.0001", 1)
        local done = r.SetTrackStateChunk(track, new, false)
        return done, done and "ok" or "set chunk"
      end
      r.Undo_BeginBlock2(0)
      local done = r.SetTrackStateChunk(track, new, false)
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. F.what .. " to the rack's fixed copy", -1)
      return done, done and "ok" or "set chunk"
    end



    local soft
    local function soft_end(track, vol) if r.ValidatePtr2(0, track, "MediaTrack*") then r.SetMediaTrackInfo_Value(track, "D_VOL", vol) end end
    r.atexit(function() if soft then soft_end(soft.track, soft.vol) end end)
    function M.swap_soft(track, d, F, after)
      if soft then return false, "busy" end
      soft = { track = track, vol = r.GetMediaTrackInfo_Value(track, "D_VOL"), t = r.time_precise() }
      local guid, done, why = r.TrackFX_GetFXGUID(track, d.fx), nil, nil
      local function tick()
        local s, now = soft, r.time_precise()
        if not s then return end
        if not r.ValidatePtr2(0, track, "MediaTrack*") then soft = nil; return end
        local x = now - s.t
        if not s.t2 then
          r.SetMediaTrackInfo_Value(track, "D_VOL", math.max(0.0001, s.vol * (1 - x / 0.1)))
          if x > 0.16 then

            local fx
            for i = 0, r.TrackFX_GetCount(track) - 1 do if r.TrackFX_GetFXGUID(track, i) == guid then fx = i end end
            if fx or r.TrackFX_GetFXGUID(track, d.fx) == guid then done, why = M.swap_copy(track, { fx = fx or d.fx }, F, true) else done, why = false, "gone" end
            s.t2 = now
            if not done then soft_end(track, s.vol); soft = nil; if after then after(done, why) end; return end
          end
        else
          local y = now - s.t2 - 0.5
          if y > 0 then r.SetMediaTrackInfo_Value(track, "D_VOL", math.max(0.0001, s.vol * math.min(1, y / 0.15) ^ 2)) end
          if y >= 0.15 then
            soft = nil
            r.Undo_BeginBlock2(0); soft_end(track, s.vol)
            r.Undo_EndBlock2(0, "Tobo FX Rack: " .. F.what .. " to the rack's fixed copy", -1)
            if after then after(done, why) end
            return
          end
        end
        r.defer(tick)
      end
      tick()
      return true, "soft"
    end
    function M.BTC.swap(track, d)
      local done, why = M.swap_copy(track, d, M.FIX.btc)
      M.BTC.cache[tostring(d.guid or d.fx)] = nil
      return done, why
    end



    function M.fix_box(track, d, xr, y, enabled, kind)
      kind = kind or d.st
      local F = M.FIX[kind]
      if not F or kind == "btc" then return end
      local key = tostring(d.guid or d.fx)
      M.FIX_SEEN = M.FIX_SEEN or {}
      local seen = M.FIX_SEEN[key]
      if seen == nil or (seen.t or 0) + 1 < r.time_precise() then
        seen = { copy = M.is_copy(track, d, F), t = r.time_precise() }
        M.FIX_SEEN[key] = seen
      end
      if seen.copy then return end
      local bw = 62
      H.box(xr - bw, y, bw, 12, H.WHITE)
      H.label_box(xr - bw, y, bw, 12, "Fixed copy", 3, H.INK)
      if enabled and H.mouse.pressed and not H.busy() and H.hit_rect(xr - bw, y, bw, 12) then
        H.mouse.pressed = false
        local function after() M.FIX_SEEN[key] = nil; if H.rescan then H.rescan() end end
        if r.GetPlayState() & 1 == 1 then d.fix_swap = M.swap_soft(track, d, F, after) else d.fix_swap = M.swap_copy(track, d, F) end
        M.FIX_SEEN[key] = nil
        if H.rescan then H.rescan() end
      end
    end

    function M.BTC.at(pts, x)
      local n = #pts
      if n == 0 then return 0 end
      for i = 1, n - 1 do
        local a, b = pts[i], pts[i + 1]
        if x >= a[1] and x < b[1] then return a[2] + (x - a[1]) * (b[2] - a[2]) / (b[1] - a[1]) end
      end
      if x >= pts[n][1] then return pts[n][2] end
      return 0
    end
    B.LOOPS = { "1/16", "1/8", "1/4", "1/2", "3/4", "4/4", "8/4", "16/4", "32/4" }
    B.LOOPQ = { 0.25, 0.5, 1, 2, 3, 4, 8, 16, 32 }
    M.BTC.cache = {}
    DRAW.btc = function(track, d, x0)
      d.late_undo = true
      local P = { Pattern = 0, Loop = 1, Reset = 2, Output = 3, Amount = 4, Hold = 5, Trigger = 6, NoteMin = 7,
        NoteMax = 8, Mod = 9, CC = 10, Ch = 11 }
      local key = tostring(d.guid or d.fx)
      local pat = math.floor(B.raw(track, d, P.Pattern) + 0.5)
      local c = M.BTC.cache[key]
      local now, sc = r.time_precise(), r.GetProjectStateChangeCount(0)
      local open = r.TrackFX_GetOpen(track, d.fx)
      if not c or c.pat ~= pat or c.sc ~= sc or (open and now - c.t > 1) then
        c = { pat = pat, sc = sc, t = now, pats = M.BTC.read(track, d) }
        M.BTC.cache[key] = c
      end
      local pts = c.pats and c.pats[pat + 1] and c.pats[pat + 1].pts or {}
      local trig = math.floor(B.raw(track, d, P.Trigger) + 0.5)
      local li = math.floor(B.raw(track, d, P.Loop) + 0.5)
      local gy = H.M + 22
      local gx1 = x0 + 8
      local gx2 = gx1 + 260 + 6
      local gx3 = gx2 + 104 + 6


      H.cell(gx1, gy, 260, 107)
      H.text(gx1 + 9, ("CURVE %d"):format(pat + 1), 3, 0x3a4a5a, gy + 9)
      H.text(gx1 + 251, B.LOOPS[li + 1] or "", 3, 0x8a9bab, gy + 9, "r")


      local _, p12 = r.TrackFX_GetParamName(track, d.fx, 12, "")
      local copy = p12 == "Phase (rack)"
      d.btc_copy = copy
      if copy then
        step_box(track, d, 13, gx1 + 64, gy + 3, 110, "sync", nil, function(k) return ({ "Sync: play start", "Sync: project beats" })[k + 1] or "?" end, 2)
      else
        H.box(gx1 + 64, gy + 3, 110, 12, H.WHITE)
        H.label_box(gx1 + 64, gy + 3, 110, 12, "Use the fixed copy", 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(gx1 + 64, gy + 3, 110, 12) then
          H.mouse.pressed = false
          d.btc_swap = M.BTC.swap(track, d)
        end
      end
      local gl, gt, gr_, gb = gx1 + 8, gy + 20, gx1 + 244, gy + 100
      H.box(gl, gt, gr_ - gl, gb - gt, 0x2b3440)
      local dl, col, u = H.dl(), H.col, H.u
      local X0, Y0 = B.px(gl, gt)
      local X1, Y1 = B.px(gr_, gb)
      local inset = u(3)
      X0, Y0, X1, Y1 = X0 + inset, Y0 + inset, X1 - inset, Y1 - inset
      for i = 1, 3 do
        local gxl = X0 + (X1 - X0) * i / 4
        r.ImGui_DrawList_AddLine(dl, gxl, Y0, gxl, Y1, col(0x3a4654), 1)
        local gyl = Y0 + (Y1 - Y0) * i / 4
        r.ImGui_DrawList_AddLine(dl, X0, gyl, X1, gyl, col(0x3a4654), 1)
      end
      local amt = B.raw(track, d, P.Amount)
      local function yv(v) return Y1 - (Y1 - Y0) * math.max(0, math.min(1, v)) end
      if #pts > 0 then
        local arr = {}
        local function add(x, y) arr[#arr + 1] = X0 + (X1 - X0) * x; arr[#arr + 1] = yv(y) end
        if pts[1][1] > 0 then add(0, 0); add(pts[1][1], 0) end
        for _, p in ipairs(pts) do add(math.max(0, math.min(1, p[1])), p[2]) end
        if pts[#pts][1] < 1 then add(1, pts[#pts][2]) end
        if #arr >= 4 then H.curve(dl, arr, col(0x5cd67a), 1.85 * (H.u(10000) / 10000)) end
        for _, p in ipairs(pts) do r.ImGui_DrawList_AddCircleFilled(dl, X0 + (X1 - X0) * p[1], yv(p[2]), math.max(1.5, u(2)), col(0x5cd67a)) end
      else
        H.text((gl + gr_) / 2, c.pats and "no points" or "(its window)", 3, 0x8a9bab, (gt + gb) / 2, "c")
      end



      local ph
      local playing = r.GetPlayState() & 1 == 1
      M.BTC.rq = M.BTC.rq or {}
      if not playing then M.BTC.rq[key] = nil end
      if trig == 1 then ph = B.raw(track, d, P.Hold)
      elseif copy and (trig == 2 or playing) then

        ph = B.raw(track, d, 12)
        if trig == 2 and ph <= 0 then ph = nil end
      elseif trig == 0 and playing then
        local L = B.LOOPQ[li + 1] or 4





        local ahead = 0
        local okw, wr = r.get_config_var_string("workrender")
        local oka, ra = r.get_config_var_string("renderaheadlen")
        local armed = r.GetMediaTrackInfo_Value(track, "I_RECARM") > 0 and r.GetMediaTrackInfo_Value(track, "I_RECMON") > 0
        local _, sr = r.GetAudioDeviceInfo("SRATE", "")
        sr = tonumber(sr) or r.GetSetProjectInfo(0, "PROJECT_SRATE", 0, false)

        local _, bs = r.GetAudioDeviceInfo("BSIZE", "")
        local blk = (tonumber(bs) or 512) / (sr or 44100)
        if okw and oka and (tonumber(wr) or 0) & 1 == 1 and not armed and blk > 0 then
          ahead = math.max(0, math.floor((tonumber(ra) or 200) / 1000 / blk) - 1) * blk
        end
        local now = r.GetPlayPosition2() + ahead
        local bpm = r.TimeMap_GetDividedBpmAtTime(now)
        local rate = 1
        if sr and sr > 0 and bpm > 0 then
          local ex = bpm / (60 * sr)
          rate = math.floor(ex * 1e6) / 1e6 / ex
        end
        local q = (r.TimeMap2_timeToQN(0, now) - (M.BTC.rq[key] or r.TimeMap2_timeToQN(0, r.GetCursorPosition()))) * rate
        ph = (q / L) % 1
        d.btc_lag = { ahead = ahead, rate = rate }
      end
      if ph then
        local lx = X0 + (X1 - X0) * ph
        r.ImGui_DrawList_AddLine(dl, lx, Y0, lx, Y1, col(0xffcc00), math.max(1, u(1)))
      end
      local mv = B.raw(track, d, P.Mod)
      r.ImGui_DrawList_AddCircleFilled(dl, X1 + inset * 0.5, yv(mv / 127), math.max(2, u(3)), col(0xf08a3c))
      d.btc_view = { pat = pat, pts = #pts, ph = ph, mod = mv, read = c.pats ~= nil }

      ds_group(track, d, P, gx2, gy, 104, "PATTERN", nil, {},
        function(g, gy_)
          step_box(track, d, P.Pattern, g + 6, gy_ + 21, 92, "pattern", "Pattern", function(k) return tostring(k + 1) end, 4)
          step_box(track, d, P.Loop, g + 6, gy_ + 37, 92, "loop length", "Loop", function(k) return B.LOOPS[k + 1] or "?" end, 9)
          step_box(track, d, P.Trigger, g + 6, gy_ + 53, 92, "trigger", nil, function(k) return ({ "Play", "Hold", "Note" })[k + 1] or "?" end, 3)
          H.box(g + 6, gy_ + 71, 92, 12, H.WHITE)
          H.label_box(g + 6, gy_ + 71, 92, 12, "Reset X", 3, H.INK)

          if H.mouse.pressed and not H.busy() and H.hit_rect(g + 6, gy_ + 71, 92, 12) then
            H.set(track, d.fx, P.Reset, 1); H.mouse.pressed = false

            M.BTC.rq[key] = r.TimeMap2_timeToQN(0, r.GetPlayPosition2() + (d.btc_lag and d.btc_lag.ahead or 0))
            d.btc_reset = r.time_precise()
          end
          local kd = KD
          if trig ~= 2 then KD = true end
          local lo, hi = math.floor(B.raw(track, d, P.NoteMin) + 0.5), math.floor(B.raw(track, d, P.NoteMax) + 0.5)
          step_box(track, d, P.NoteMin, g + 6, gy_ + 87, 45, "note min", nil, function() return tostring(lo) end, 128)
          step_box(track, d, P.NoteMax, g + 53, gy_ + 87, 45, "note max", nil, function() return tostring(hi) end, 128)
          KD = kd
        end)

      ds_group(track, d, P, gx3, gy, 128, "OUTPUT", nil, {},
        function(g, gy_)
          knob(track, d, P.Output, "Offset", g + 22, gy_ + 40, 7.5, nil, B.f0("%.0f", ""))
          knob(track, d, P.Amount, "Amount", g + 64, gy_ + 40, 7.5, nil, B.f0("%.0f", " %"))
          local kd = KD
          if trig ~= 1 then KD = true end
          knob(track, d, P.Hold, "Hold X", g + 106, gy_ + 40, 7.5, nil, B.f0("%.2f", ""))
          KD = kd
          knob(track, d, P.CC, "CC Out", g + 22, gy_ + 84, 7.5, nil, function(sv) local v = tonumber(trim(sv)); return v == 0 and "Off" or trim(sv) end)
          local kd2 = KD
          if math.floor(B.raw(track, d, P.CC) + 0.5) == 0 then KD = true end
          step_box(track, d, P.Ch, g + 46, gy_ + 78, 76, "out channel", "Ch", function(k) return tostring(k + 1) end, 16)
          KD = kd2
          H.text(g + 119, ("Out %d"):format(math.floor(mv + 0.5)), 3, H.INK, gy_ + 9, "r")
        end)
      H.late_flush()
      d.st_view = { gy = gy, btc_x = { curve = gx1, pattern = gx2, output = gx3 } }
    end





    B.BPW = { 1, 3, 5, 6, 8, 10, 12 }
    B.BPB = { { 2, 1 }, { 4, 2 }, { 7, 4 }, { 9, 5 }, { 11, 6 } }
    function M.bp12_keys(g, gy_)
      local kx, ky, kw, kh = g + 8, gy_ + 40, 184 / 7, 44
      local t = {}
      for i, n in ipairs(B.BPW) do t[n] = { x = kx + (i - 1) * kw, y = ky, w = kw, h = kh } end
      for _, b in ipairs(B.BPB) do t[b[1]] = { x = kx + b[2] * kw - 8, y = ky, w = 16, h = 26, black = true } end
      return t
    end
    DRAW.bp12 = function(track, d, x0)
      d.late_undo = true
      local P = {}
      local gy = H.M + 22
      local gx1 = x0 + 8
      local gx2 = gx1 + 200 + 6
      H.cell(gx1, gy, 200, 107)
      H.text(gx1 + 9, "NOTES", 3, 0x3a4a5a, gy + 9)


      local keys = M.bp12_keys(gx1, gy)
      local outs = {}
      local cw = 13
      for n = 1, 12 do
        local v = B.raw(track, d, 11 + n)
        outs[n] = v
        local bx = keys[n].x + keys[n].w / 2 - cw / 2
        H.box(bx + 1, gy + 20, cw - 2, 14, 0x2b3440)
        if v > 0.004 then
          local dl, col = H.dl(), H.col
          local X0, Ya = B.px(bx + 2, gy + 21)
          local X1, Yb = B.px(bx + cw - 2, gy + 33)
          r.ImGui_DrawList_AddRectFilled(dl, X0, Yb - (Yb - Ya) * math.min(1, v), X1, Yb, col(0xffcc00))
        end
      end
      local hit
      local ins = {}
      for pass = 1, 2 do
        for n = 1, 12 do
          local k = keys[n]
          if (pass == 2) == (k.black == true) then
            local on = B.raw(track, d, n - 1) > 0.5
            ins[n] = on
            H.box(k.x, k.y, k.w, k.h, k.black and 0x2b3440 or H.WHITE)
            local lw = k.black and 8 or 12
            H.box(k.x + (k.w - lw) / 2, k.y + k.h - 8, lw, 5, on and 0x5cc8d6 or (k.black and 0x4a5562 or 0xd5dde4), on and 0x2a8a96 or 0x8a9bab)
            if not k.black then H.text(k.x + k.w / 2, B.NN[n], 3, 0x8a9bab, k.y + 32, "c") end
            if H.hit_rect(k.x, k.y, k.w, k.h) then hit = n end
          end
        end
      end
      if hit and H.mouse.pressed and not H.busy() then
        local on = ins[hit]
        H.late_click(track, d, hit - 1, on and 0 or 1, "note " .. B.NN[hit] .. (on and " off" or " on"))
      end
      P.Smooth, P.Amount = 24, 25
      ds_group(track, d, P, gx2, gy, 88, "OUTPUT", nil,
        { { 0, 0, "Smooth", "Smooth", B.f0("%.0f", " ms") },
          { 0, 1, "Amount", "Amount", function(sv) local v = tonumber(trim(sv)); return v and ("%.0f %%"):format(v * 100) or trim(sv) end } })
      d.bp12_view = { ins = ins, outs = outs }
      H.late_flush()
      d.st_view = { gy = gy, bp12_x = { notes = gx1, output = gx2 } }
    end





    function M.bts_out(tog, sel, fill, S, cur)
      local A, B, C, D = cur[1], cur[2], cur[3], cur[4]
      if sel ~= 1 then return nil end
      if tog == 1 and fill == 0 then
        if S >= 1 and S <= 100 then A = 100; B, C, D = 0, 0, 0 end
        if S >= 101 and S <= 200 then B = 100; A, C, D = 0, 0, 0 end
        if S >= 201 and S <= 300 then C = 100; A, B, D = 0, 0, 0 end
        if S >= 301 and S <= 400 then D = 100; A, B, C = 0, 0, 0 end
      elseif tog == 1 and fill == 1 then
        if S == 0 then A, B, C, D = 0, 0, 0, 0 end
        if S >= 1 and S <= 100 then A = 100; B, C, D = 0, 0, 0 end
        if S >= 101 and S <= 200 then A, B = 100, 100; C, D = 0, 0 end
        if S >= 201 and S <= 300 then A, B, C = 100, 100, 100; D = 0 end
        if S >= 301 and S <= 400 then A, B, C, D = 100, 100, 100, 100 end
      elseif tog == 0 and fill == 0 then
        if S == 0 then A, B, C, D = 0, 0, 0, 0 end
        if S >= 1 and S <= 100 then A = S; B, C, D = 0, 0, 0 end
        if S >= 101 and S <= 200 then B = S - 100; A = 200 - S; C, D = 0, 0 end
        if S >= 201 and S <= 300 then C = S - 200; A = 0; B = 300 - S; D = 0 end
        if S >= 301 and S <= 400 then D = S - 300; A, B = 0, 0; C = 400 - S end
      else
        if S == 0 then A, B, C, D = 0, 0, 0, 0 end
        if S >= 1 and S <= 100 then A = S; B, C, D = 0, 0, 0 end
        if S >= 101 and S <= 200 then B = S - 100; A = 100; C, D = 0, 0 end
        if S >= 201 and S <= 300 then C = S - 200; A, B = 100, 100; D = 0 end
        if S >= 301 and S <= 400 then D = S - 300; A, B, C = 100, 100, 100 end
      end
      return { A, B, C, D }
    end
    M.BTS = M.BTS or {}
    DRAW.bts = function(track, d, x0)
      d.late_undo = true
      local P = { Toggle = 4, Select = 5, Fill = 6, Selection = 7 }
      local key = tostring(d.guid or d.fx)
      local function ri(p) return math.floor(B.raw(track, d, p) + 0.5) end
      local tog, sel, fill, S = ri(4), ri(5), ri(6), ri(7)
      local cur = { B.raw(track, d, 0), B.raw(track, d, 1), B.raw(track, d, 2), B.raw(track, d, 3) }


      local sig = ("%d %d %d %d"):format(tog, sel, fill, S)

      local fs = M.FIX_SEEN and M.FIX_SEEN[key]
      if fs and fs.copy then sig = M.BTS[key] end
      if M.BTS[key] ~= sig then
        M.BTS[key] = sig
        local o = M.bts_out(tog, sel, fill, S, cur)
        if o then
          for i = 1, 4 do if math.abs(o[i] - cur[i]) > 0.001 then H.set(track, d.fx, i - 1, o[i] / 100); cur[i] = o[i] end end
        end
      end
      local gy = H.M + 22
      local gx1 = x0 + 8
      local gx2 = gx1 + 170 + 6
      H.cell(gx1, gy, 170, 107)
      H.text(gx1 + 9, "OUTPUTS", 3, 0x3a4a5a, gy + 9)
      local fk = tostring(d.guid or d.fx) .. "btsOUT"
      M.flow_begin(fk, gx1, gy, 170, {}, P)
      local dl, col = H.dl(), H.col
      for i, nm in ipairs({ "A", "B", "C", "D" }) do
        local bx, by, bw, bh = gx1 + 8 + (i - 1) * 39, gy + 20, 36, 44
        H.box(bx, by, bw, bh, 0x2b3440)
        local v = math.max(0, math.min(100, cur[i])) / 100
        if v > 0.004 then
          local X0, Ya = B.px(bx + 2, by + 2)
          local X1, Yb = B.px(bx + bw - 2, by + bh - 2)
          r.ImGui_DrawList_AddRectFilled(dl, X0, Yb - (Yb - Ya) * v, X1, Yb, col(0xffcc00))
        end

        H.text(bx + bw / 2, nm, 3, v > 0.75 and 0x2b3440 or 0xd5dde4, by + 12, "c")
        H.text(bx + bw / 2, ("%.0f"):format(cur[i]), 3, v > 0.25 and 0x2b3440 or 0xd5dde4, by + 32, "c")
        if tog == 1 and H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, bw, bh) then
          H.late_click(track, d, i - 1, cur[i] == 0 and 1 or 0, nm .. (cur[i] == 0 and " on" or " off"))
        end
      end

      local kd = KD
      if sel ~= 1 then KD = true end
      local sx, sy, sw = gx1 + 8, gy + 78, 154
      H.box(sx, sy, sw, 12, H.WHITE)
      do
        local X0, Ya = B.px(sx, sy)
        local X1, Yb = B.px(sx + sw, sy + 12)
        local f = S / 400
        if f > 0 then r.ImGui_DrawList_AddRectFilled(dl, X0 + 1, Ya + 1, X0 + 1 + (X1 - X0 - 2) * f, Yb - 1, col(KD and 0xd2dae2 or H.ONC)) end
        for q = 1, 3 do local lx = X0 + (X1 - X0) * q / 4; r.ImGui_DrawList_AddLine(dl, lx, Ya, lx, Yb, col(0x8a9bab), 1) end
      end
      H.label_box(sx, sy, sw, 12, ("Selection %d"):format(S), 3, H.INK)
      local Z = H.u(10000) / 10000
      if H.mouse.pressed and not H.busy() and H.hit_rect(sx, sy, sw, 12) and not M.BTS_drag then
        M.BTS_drag = { fx = d.fx, x0 = H.mouse.x, v0 = S, shift = H.mouse.shift }
        H.mouse.pressed = false
      end
      local dg = M.BTS_drag
      if dg and dg.fx == d.fx then
        if H.mouse.shift ~= dg.shift then dg.v0, dg.x0, dg.shift = S, H.mouse.x, H.mouse.shift end
        local nv = math.max(0, math.min(400, math.floor(dg.v0 + (H.mouse.x - dg.x0) / Z * (dg.shift and 0.5 or 400 / sw) + 0.5)))
        if nv ~= S then H.set(track, d.fx, P.Selection, nv / 400); dg.moved = true end
        if not H.mouse.down then
          M.BTS_drag = nil
          if dg.moved then H.late_click(track, d, P.Selection, nv / 400, "selection") end
        end
      end
      KD = kd
      FL.nk = 0; M.flow_end(fk)
      ds_group(track, d, P, gx2, gy, 88, "MODE", nil, {},
        function(g, gy_)
          toggle(track, d, P.Toggle, g + 6, gy_ + 21, 76, "Toggle", nil, "toggle")
          toggle(track, d, P.Select, g + 6, gy_ + 37, 76, "Select", nil, "select")
          toggle(track, d, P.Fill, g + 6, gy_ + 53, 76, "Fill", nil, "fill")
        end)
      d.bts_view = { out = cur, tog = tog, sel = sel, fill = fill, S = S }
      H.late_flush()
      d.st_view = { gy = gy, bts_x = { outputs = gx1, mode = gx2 } }
    end
  end



  do
    local T = {}
    T.NN = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
    function T.note(n) n = math.floor(n + 0.5); return T.NN[n % 12 + 1] .. (n // 12 - 1) end
    function T.raw(track, d, p) return p and (r.TrackFX_GetParam(track, d.fx, p)) or 0 end
    function T.ri(track, d, p) return math.floor(T.raw(track, d, p) + 0.5) end
    function T.px(x, y) return H.ox() + H.u(x), H.oy() + H.u(WY(y)) end
    function T.f0(fmt, unit) return function(sv) local v = tonumber(trim(sv)); return v and (fmt:format(v) .. unit) or trim(sv) end end

    function T.graph(x, y, w, h)
      H.box(x, y, w, h, 0x2b3440)
      local X0, Y0 = T.px(x, y)
      local X1, Y1 = T.px(x + w, y + h)
      local i = H.u(3)
      return X0 + i, Y0 + i, X1 - i, Y1 - i
    end


    function T.keymap(gx, gy, w, f, nlo, nhi, title)
      H.cell(gx, gy, w, 107)
      H.text(gx + 9, title, 3, 0x3a4a5a, gy + 9)
      local X0, Y0, X1, Y1 = T.graph(gx + 8, gy + 20, w - 16, 80)
      local dl, col = H.dl(), H.col
      local function xn(n) return X0 + (X1 - X0) * n / 127 end
      local function yv(v) return Y1 - (Y1 - Y0) * math.max(0, math.min(127, v)) / 127 end
      r.ImGui_DrawList_AddRectFilled(dl, xn(nlo), Y0, xn(nhi), Y1, col(0x34404e))
      for c = 0, 127, 12 do r.ImGui_DrawList_AddLine(dl, xn(c), Y1 - H.u(3), xn(c), Y1, col(0x6a7a8a), 1) end
      local run = {}
      local function flush() if #run >= 4 then H.curve(dl, run, col(0x5cc8d6), 1.85 * (H.u(10000) / 10000)) end; run = {} end
      for n = 0, 127 do
        local v = f(n)
        if v then run[#run + 1] = xn(n); run[#run + 1] = yv(v) else flush() end
      end
      flush()
    end






    T.DYH = {}

    function T.dym_col(v, tr, ty, tg, tb)
      local R, G, Bc
      R = 1 - (v - tb) / (20 - tb); Bc = R; G = 0
      if v <= tb then R = 0; Bc = (v - tg) / (tb - tg); G = 1 - (v - tg) / (tb - tg) end
      if v <= tg then R = 0.1; G = 1 - (v - ty) / (tg - ty) / 2; Bc = (v - ty) / (tg - ty) end
      if v <= ty then R = 1; G = (v - tr) / (ty - tr); Bc = 0 end
      if v <= tr then R = v / tr; Bc = 0; G = 0 end
      local function c8(x) return math.floor(math.max(0, math.min(1, x)) * 255 + 0.5) end
      return (c8(R) << 16) | (c8(G) << 8) | c8(Bc)
    end
    DRAW.dym = function(track, d, x0)
      d.late_undo = true
      local P = { Win = 0, Red = 19, Yellow = 20, Green = 21, Blue = 22 }
      local key = tostring(d.guid or d.fx)
      local h = T.DYH[key] or {}
      T.DYH[key] = h
      local psr = T.raw(track, d, 18)
      if r.GetPlayState() & 1 == 1 then
        h[#h + 1] = psr
        if #h > 240 then table.remove(h, 1) end
      end
      local tr, ty, tg, tb = T.raw(track, d, 19), T.raw(track, d, 20), T.raw(track, d, 21), T.raw(track, d, 22)
      local gy = H.M + 22
      local gx1 = x0 + 8
      local gx2 = gx1 + 300 + 6
      local gx3 = gx2 + 150 + 6
      H.cell(gx1, gy, 300, 107)
      H.text(gx1 + 9, "PSR", 3, 0x3a4a5a, gy + 9)
      H.text(gx1 + 291, ("%.2f dB"):format(psr), 3, H.INK, gy + 9, "r")
      local X0, Y0, X1, Y1 = T.graph(gx1 + 8, gy + 20, 284, 80)
      local dl, col = H.dl(), H.col
      local mid = (Y0 + Y1) / 2
      local sc = (Y1 - Y0) / 2 / 20
      for _, t in ipairs({ { tr, 0xb03a2e }, { ty, 0xb07a1e }, { tg, 0x2e8a3e }, { tb, 0x2e4ab0 } }) do
        r.ImGui_DrawList_AddLine(dl, X0, mid - t[1] * sc, X1, mid - t[1] * sc, col(t[2]), 1)
        r.ImGui_DrawList_AddLine(dl, X0, mid + t[1] * sc, X1, mid + t[1] * sc, col(t[2]), 1)
      end
      local bw = (X1 - X0) / 240
      for i = 1, #h do
        local v = math.min(20, h[i])
        local x = X1 - (#h - i + 1) * bw
        if v > 0 then r.ImGui_DrawList_AddRectFilled(dl, x, mid - v * sc, x + math.max(1, bw), mid + v * sc, col(T.dym_col(v, tr, ty, tg, tb))) end
      end
      if #h == 0 then H.text(gx1 + 150, "(measures while playing)", 3, 0x8a9bab, gy + 60, "c") end

      H.cell(gx2, gy, 150, 107)
      H.text(gx2 + 9, "READINGS", 3, 0x3a4a5a, gy + 9)
      H.text(gx2 + 96, "L", 3, 0x8a9bab, gy + 9, "r"); H.text(gx2 + 140, "R", 3, 0x8a9bab, gy + 9, "r")
      for i, row in ipairs({ { "PSR", 16, 17 }, { "DYN. RANGE", 5, 9 }, { "PEAK", 10, 11 }, { "RMS", 2, 6 }, { "TOTAL RMS", 12, 13 } }) do
        local y = gy + 12 + i * 16
        H.text(gx2 + 9, row[1], 3, 0x3a4a5a, y)

        local function db(v) return v < -150 and "-inf" or ("%.1f"):format(v) end
        H.text(gx2 + 96, db(T.raw(track, d, row[2])), 3, H.INK, y, "r")
        H.text(gx2 + 140, db(T.raw(track, d, row[3])), 3, H.INK, y, "r")
      end
      ds_group(track, d, P, gx3, gy, 170, "TARGETS", nil,
        { { 0, 0, "Red", "Red", T.f0("%.1f", "") }, { 1, 0, "Yellow", "Yellow", T.f0("%.1f", "") },
          { 2, 0, "Green", "Green", T.f0("%.1f", "") }, { 3, 0, "Blue", "Blue", T.f0("%.1f", "") },
          { 0, 1, "Win", "Window", T.f0("%.0f", " ms") } })
      d.dym_view = { n = #h, psr = psr }
      H.late_flush()
      d.st_view = { gy = gy, dym_x = { psr = gx1, read = gx2, targets = gx3 } }
    end




    function T.ccc_out(v, maxv, boost, smooth)
      local b2 = (6 - boost) / 6
      local o
      if v >= math.floor(b2 * maxv) then o = maxv else o = 2 * maxv * ((v / b2 / maxv) ^ 0.5) - v / b2; if not smooth then o = math.floor(o) end end
      return math.max(0, math.min(maxv, o))
    end
    DRAW.ccc = function(track, d, x0)
      d.late_undo = true
      local P = { CC = 0, Ch = 1, Max = 2, Boost = 3, Zero = 4 }
      local maxv, boost = T.raw(track, d, P.Max), T.ri(track, d, P.Boost)
      local gy = H.M + 22
      local gx1 = x0 + 8
      local gx2 = gx1 + 130 + 6
      local gx3 = gx2 + 128 + 6
      H.cell(gx1, gy, 130, 107)
      H.text(gx1 + 9, "CURVE", 3, 0x3a4a5a, gy + 9)
      local X0, Y0, X1, Y1 = T.graph(gx1 + 8, gy + 20, 114, 80)
      local dl, col = H.dl(), H.col
      local function xv(v) return X0 + (X1 - X0) * v / 127 end
      local function yv(v) return Y1 - (Y1 - Y0) * v / 127 end
      r.ImGui_DrawList_AddLine(dl, xv(0), yv(0), xv(127), yv(127), col(0x4a78b0), H.lwidth(1))
      local arr = {}

      for v = 0, 127, 0.5 do arr[#arr + 1] = xv(v); arr[#arr + 1] = yv(T.ccc_out(v, maxv, boost, true)) end
      H.curve(dl, arr, col(0xf08a3c), 1.85 * (H.u(10000) / 10000))
      ds_group(track, d, P, gx2, gy, 128, "MIDI", nil, {},
        function(g, gy_)
          step_box(track, d, P.CC, g + 6, gy_ + 21, 116, "controller", "CC", function(k) return trim(shown(track, d, P.CC)) end, 128)
          step_box(track, d, P.Ch, g + 6, gy_ + 37, 116, "channel", "Ch", function(k) return k == 16 and "all" or tostring(k + 1) end, 17)
          toggle(track, d, P.Zero, g + 6, gy_ + 53, 116, "Zero at note off", "No zero at note off", "zero on note off")
        end)
      ds_group(track, d, P, gx3, gy, 88, "SHAPE", nil,
        { { 0, 0, "Max", "Max", T.f0("%.0f", "") }, { 1, 0, "Boost", "Boost", function(sv) return trim(sv) end } })
      d.ccc_view = { at64 = T.ccc_out(64, maxv, boost) }
      H.late_flush()
      d.st_view = { gy = gy, ccc_x = { curve = gx1, midi = gx2, shape = gx3 } }
    end






    function T.kt_val(n, nlo, nhi, vlo, vhi, inv, clamp_lo, clamp_hi)
      if n >= nlo and n <= nhi then
        local pos = (n - nlo) / math.max(1, nhi - nlo)
        if inv then pos = 1 - pos end
        return math.floor(pos * (vhi - vlo)) + vlo
      elseif n < nlo and clamp_lo then return inv and vhi or vlo
      elseif n > nhi and clamp_hi then return inv and vlo or vhi end
      return nil
    end
    function T.range_group(track, d, P, g, gy, lo_on, hi_on, lo_off, hi_off, vname)
      ds_group(track, d, P, g, gy, 190, "RANGE", nil,
        { { 0, 0, "VLo", vname .. " Min", T.f0("%.0f", "") }, { 1, 0, "VHi", vname .. " Max", T.f0("%.0f", "") },
          { 0, 1, "NLo", "Note Min", function(sv) local v = tonumber(trim(sv)); return v and T.note(v) or trim(sv) end },
          { 1, 1, "NHi", "Note Max", function(sv) local v = tonumber(trim(sv)); return v and T.note(v) or trim(sv) end } },
        function(g_, gy_)
          if P.Target then knob(track, d, P.Target, "Target", g_ + 148, gy_ + 40, 7.5, nil, T.f0("CC %.0f", "")) end
          toggle(track, d, P.Below, g_ + 128, gy_ + 71, 56, lo_on, lo_off, "below the range")
          toggle(track, d, P.Above, g_ + 128, gy_ + 87, 56, hi_on, hi_off, "above the range")
        end)
    end
    DRAW.ktv = function(track, d, x0)
      d.late_undo = true
      local P = { VLo = 0, VHi = 1, NLo = 2, NHi = 3, Below = 4, Above = 5, Inv = 6, Mode = 7 }
      local function ri(p) return T.ri(track, d, p) end
      local vlo, vhi = math.min(ri(0), ri(1)), math.max(ri(0), ri(1))
      local nlo, nhi = math.min(ri(2), ri(3)), math.max(ri(2), ri(3))
      local inv, clo, chi = ri(6) == 1, ri(4) == 0, ri(5) == 0
      local gy = H.M + 22
      local gx1 = x0 + 8
      local gx2 = gx1 + 170 + 6
      local gx3 = gx2 + 190 + 6
      T.keymap(gx1, gy, 170, function(n) return T.kt_val(n, nlo, nhi, vlo, vhi, inv, clo, chi) end, nlo, nhi, "VELOCITY BY NOTE")

      T.range_group(track, d, P, gx2, gy, "Low: keep", "High: keep", "Low: clamp", "High: clamp", "Vel")
      ds_group(track, d, P, gx3, gy, 128, "MODE", nil, {},
        function(g, gy_)
          step_box(track, d, P.Mode, g + 6, gy_ + 21, 116, "keytrack mode", nil, function(k) return ({ "Never", "Always", "If stronger", "If softer" })[k + 1] or "?" end, 4)
          toggle(track, d, P.Inv, g + 6, gy_ + 37, 116, "Inverted", "Normal", "inversion")
        end)
      d.ktv_view = { v60 = T.kt_val(60, nlo, nhi, vlo, vhi, inv, clo, chi) }
      H.late_flush()
      d.st_view = { gy = gy, ktv_x = { map = gx1, range = gx2, mode = gx3 } }
    end
    DRAW.ktc = function(track, d, x0)
      d.late_undo = true
      local P = { Target = 0, VLo = 1, VHi = 2, NLo = 3, NHi = 4, Below = 5, Above = 6, Inv = 7, On = 8, Trig = 9,
        Prio = 10, Bias = 11, Slew = 12, Rnd = 13, Prob = 14, RType = 15, RLim = 16 }
      local function ri(p) return T.ri(track, d, p) end
      local vlo, vhi = math.min(ri(1), ri(2)), math.max(ri(1), ri(2))
      local nlo, nhi = math.min(ri(3), ri(4)), math.max(ri(3), ri(4))
      local inv, clo, chi = ri(7) == 1, ri(5) == 1, ri(6) == 1
      local gy = H.M + 22
      local gx1 = x0 + 8
      local gx2 = gx1 + 170 + 6
      local gx3 = gx2 + 190 + 6
      local gx4 = gx3 + 128 + 6
      T.keymap(gx1, gy, 170, function(n) return T.kt_val(n, nlo, nhi, vlo, vhi, inv, clo, chi) end, nlo, nhi, ("CC %d BY NOTE"):format(ri(0)))
      T.range_group(track, d, P, gx2, gy, "Low: clamp", "High: clamp", "Low: none", "High: none", "CC")
      ds_group(track, d, P, gx3, gy, 128, "MODE", nil, {},
        function(g, gy_)
          toggle(track, d, P.On, g + 6, gy_ + 21, 116, "Keytrack on", "Keytrack off", "keytrack")
          step_box(track, d, P.Trig, g + 6, gy_ + 37, 116, "trigger mode", nil, function(k) return ({ "Every note on", "Retrigger only" })[k + 1] or "?" end, 2)
          local kd = KD
          if ri(9) ~= 0 then KD = true end
          step_box(track, d, P.Prio, g + 6, gy_ + 53, 116, "mono priority", nil, function(k) return ({ "Last note", "Weighted center" })[k + 1] or "?" end, 2)
          KD = kd
          toggle(track, d, P.Inv, g + 6, gy_ + 71, 116, "Inverted", "Normal", "inversion")
        end)
      ds_group(track, d, P, gx4, gy, 170, "MOTION", nil, {},
        function(g, gy_)
          knob(track, d, P.Slew, "Slew", g + 42.5, gy_ + 40, 7.5, nil, T.f0("%.0f", " ms"))
          local kd = KD
          if not (ri(9) == 0 and ri(10) == 1) then KD = true end
          knob(track, d, P.Bias, "Bias", g + 127.5, gy_ + 40, 7.5, nil, T.f0("%+.0f", " %"))
          KD = kd
          knob(track, d, P.Rnd, "Random", g + 22, gy_ + 84, 7.5, nil, T.f0("±%.0f", ""))
          if ri(13) == 0 then KD = true end
          knob(track, d, P.Prob, "Prob.", g + 64, gy_ + 84, 7.5, nil, T.f0("%.0f", " %"))
          step_box(track, d, P.RType, g + 90, gy_ + 71, 74, "random type", nil, function(k) return ({ "+/-", "+ only", "- only" })[k + 1] or "?" end, 3)
          toggle(track, d, P.RLim, g + 90, gy_ + 87, 74, "Free 0-127", "In min/max", "random limit")
          KD = kd
        end)
      d.ktc_view = { v60 = T.kt_val(60, nlo, nhi, vlo, vhi, inv, clo, chi) }
      H.late_flush()
      d.st_view = { gy = gy, ktc_x = { map = gx1, range = gx2, mode = gx3, motion = gx4 } }
    end










    T.TDB = { { 5, 0x8a8f96 }, { 7, 0x9a6a2e }, { 9, 0xe8402e }, { 11, 0xe8e82e }, { 13, 0x3fdc3f }, { 19, 0x2f6fe8 },
      { 999, 0x9a3ae8 } }
    function T.tdy_col(v)
      for _, b in ipairs(T.TDB) do if v < b[1] then return b[2] end end
      return 0x9a3ae8
    end

    T.TDA = { { 3, 0x8a8f96 }, { 6, 0x9a6a2e }, { 8, 0xe8402e }, { 10, 0xe8e82e }, { 12, 0x3fdc3f }, { 16, 0x2f6fe8 },
      { 21, 0x9a3ae8 } }
    function T.tdy_blend(v)
      local A = T.TDA
      local c
      if v <= A[1][1] then c = A[1][2]
      elseif v >= A[#A][1] then c = A[#A][2]
      else
        for i = 1, #A - 1 do
          if v < A[i + 1][1] then
            local t = (v - A[i][1]) / (A[i + 1][1] - A[i][1])
            local a, b = A[i][2], A[i + 1][2]
            c = 0
            for _, sh in ipairs({ 16, 8, 0 }) do
              c = c | (math.floor(((a >> sh) & 255) * (1 - t) + ((b >> sh) & 255) * t + 0.5) << sh)
            end
            break
          end
        end
      end
      if v < 8 then

        local g = math.floor((((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)) / 3)
        local o = 0
        for _, sh in ipairs({ 16, 8, 0 }) do o = o | (math.floor((((c >> sh) & 255) * 0.45 + g * 0.2) + 0.5) << sh) end
        c = o
      end
      return c
    end
    T.TDYH = {}
    T.TGT = { 8, 10, 12, 14 }
    T.PLAT = { { "Broadcast", 22 }, { "AES", 15 }, { "Apple", 15 }, { "Tidal", 13 }, { "Spotify", 13 }, { "YouTube", 13 } }











    T.TDP = { Tgt = 0, Plat = 1, Rst = 2, Rop = 3, Tro = 4, Sil = 5, PSR = 6, ST = 7, PK = 8, MIN = 9, PLR = 10, INT = 11,
      MAX = 12, CNT = 13, QUIET = 14, POS = 15, F1 = 16, F2 = 17, M0 = 18, P0 = 26, BT = 34, MODE = 35, PA = 36, SPAN = 37,
      SCALE = 38 }
    T.MODES = { "Classic", "Stereo", "Mid/Side", "Multiband" }


    T.LANES = { { { m = 0, k = "sym", a = 0, b = 1 } },
      { { m = 1, k = "up" }, { m = 2, k = "down" } },
      { { m = 3, k = "up" }, { m = 4, k = "down" } },
      { { m = 7, k = "sym", a = 0, b = 1 / 3 }, { m = 6, k = "sym", a = 1 / 3, b = 2 / 3 }, { m = 5, k = "sym", a = 2 / 3, b = 1 } } }
    function T.hms(t)
      t = math.max(0, t or 0)
      return ("%d:%02d:%02d"):format(math.floor(t / 3600), math.floor(t / 60) % 60, math.floor(t) % 60)
    end
    DRAW.tdy = function(track, d, x0)
      d.late_undo = true
      local P = T.TDP
      local key = tostring(d.guid or d.fx)
      local h = T.TDYH[key] or { v = {}, last = 0 }
      T.TDYH[key] = h
      local function rv(p) return T.raw(track, d, p) end
      local cnt = T.ri(track, d, P.CNT)
      if cnt < h.last then h.v = {} end
      if cnt > h.last then
        local paused = T.ri(track, d, P.POS) == 1 and T.ri(track, d, P.QUIET) == 1
        if not paused then
          local e = { t = rv(P.BT), s = {}, p = {} }
          for m = 0, 7 do e.s[m] = rv(P.M0 + m); e.p[m] = rv(P.P0 + m) end

          for _ = 1, math.min(cnt - h.last, 30) do h.v[#h.v + 1] = e end
          while #h.v > 3000 do table.remove(h.v, 1) end
        end
      end
      h.last = cnt
      local mode = T.ri(track, d, P.MODE)
      local pa = T.ri(track, d, P.PA) == 1 and mode ~= 0
      local span = math.max(30, T.ri(track, d, P.SPAN))
      local S = math.max(8, rv(P.SCALE))
      local tgt = T.TGT[T.ri(track, d, P.Tgt) + 1] or 10
      local plat = T.PLAT[T.ri(track, d, P.Plat) + 1] or T.PLAT[5]
      local wide = sf_is(d, "tdywide")
      local gw = wide and 600 or 300
      local gy = H.M + 22
      local gx1 = x0 + 8
      local gx2 = gx1 + gw + 6
      local gx3 = gx2 + 150 + 6
      local gx4 = gx3 + 128 + 6
      local gx5 = gx4 + 104 + 6
      H.cell(gx1, gy, gw, 107)
      H.text(gx1 + 9, "PSR " .. (T.MODES[mode + 1] or ""):upper() .. (pa and "  PEAK AWARE" or ""), 3, 0x3a4a5a, gy + 9)

      local hx0, hx1 = gx1 + 8, gx1 + gw - 40
      local X0, Y0, X1, Y1 = T.graph(hx0, gy + 20, hx1 - hx0, 68)
      local BX0, BY0, BX1, BY1 = T.graph(gx1 + gw - 38, gy + 20, 30, 68)
      local dl, col = H.dl(), H.col
      local mid = (Y0 + Y1) / 2

      local function lane_y(L, ya, yb)
        if L.k == "sym" then return ya + (yb - ya) * L.a, ya + (yb - ya) * L.b end
        if L.k == "up" then return ya, (ya + yb) / 2 end
        return (ya + yb) / 2, yb
      end

      local function bar_y(L, la, lb, v, pk)
        if pa then
          local function pos(db) return math.max(0, math.min(1, (db + S) / S)) end
          if L.k == "up" then return la + (lb - la) * (1 - pos(pk)), la + (lb - la) * (1 - pos(pk - v)) end
          if L.k == "down" then return la + (lb - la) * pos(pk - v), la + (lb - la) * pos(pk) end
          return lb - (lb - la) * pos(pk), lb - (lb - la) * pos(pk - v)
        end
        local f = math.max(0, math.min(1, v / S))
        if L.k == "up" then return lb - (lb - la) * f, lb end
        if L.k == "down" then return la, la + (lb - la) * f end
        local c, hh = (la + lb) / 2, (lb - la) / 2
        return c - hh * f, c + hh * f
      end
      local lanes = T.LANES[mode + 1] or T.LANES[1]

      for _, L in ipairs(lanes) do
        local la, lb = lane_y(L, Y0, Y1)
        if L.k == "sym" and mode == 3 and la > Y0 + 1 then r.ImGui_DrawList_AddLine(dl, X0, math.floor(la) + 0.5, X1, math.floor(la) + 0.5, col(0x3a4654), 1) end
      end
      if mode ~= 0 then r.ImGui_DrawList_AddLine(dl, X0, math.floor(mid) + 0.5, X1, math.floor(mid) + 0.5, col(0x3a4654), 1) end
      if mode == 0 then
        for _, s in ipairs({ -1, 1 }) do
          local y = math.floor(mid + s * math.min(1, tgt / S) * (Y1 - Y0) / 2) + 0.5
          for xx = X0, X1 - 4, 6 do r.ImGui_DrawList_AddLine(dl, xx, y, xx + 3, y, col(0xd5dde4), 1) end
        end
      end

      local N = span
      local bw = (X1 - X0) / N
      local first = math.max(1, #h.v - N + 1)
      for i = first, #h.v do
        local e = h.v[i]
        local x = X1 - (#h.v - i + 1) * bw
        for _, L in ipairs(lanes) do
          local v, pk = e.s[L.m], e.p[L.m]
          if v and v > 0 and (not pa or pk > -149) then
            local la, lb = lane_y(L, Y0, Y1)
            local ya, yb = bar_y(L, la, lb, v, pk)
            r.ImGui_DrawList_AddRectFilled(dl, x, ya, x + bw + 0.3, yb, col(T.tdy_blend(v)))
          end
        end
      end
      if #h.v == 0 then H.text(hx0 + (hx1 - hx0) / 2, "(measures while playing)", 3, 0x8a9bab, gy + 54, "c") end
      if mode == 0 and T.ri(track, d, P.PA) == 1 then H.text(hx0 + 6, "Peak Aware: not in Classic", 3, 0x8a9bab, gy + 28) end

      local last = h.v[#h.v]
      if last then
        for _, L in ipairs(lanes) do
          local v, pk = last.s[L.m], last.p[L.m]
          if v and v > 0 then
            local la, lb = lane_y(L, BY0, BY1)
            local ya, yb = bar_y(L, la, lb, v, pk)
            r.ImGui_DrawList_AddRectFilled(dl, BX0 + (BX1 - BX0) * 0.55, ya, BX1 - 2, yb, col(T.tdy_blend(v)))
          end
        end
      end


      if mode ~= 3 or pa then
        local Zs = H.u(10000) / 10000
        local function lab(y, s) H0.text((BX0 - H.ox()) / Zs + 14, s, 3, 0xa9b6c2, (y - H.oy()) / Zs, "r") end
        local step_ = S >= 24 and 8 or 4
        if not pa then
          for v = step_, S - 0.01, step_ do
            local f = v / S * (Y1 - Y0) / 2
            lab(mid - f, tostring(v)); lab(mid + f, tostring(v))
          end
        elseif mode ~= 3 then
          for v = 0, -(S - 0.01), -step_ do
            local f = (1 - (v + S) / S) * (Y1 - Y0) / 2
            lab(Y0 + f + 5, tostring(v)); lab(Y1 - f - 5, tostring(v))
          end
        end
      end
      local plr = rv(P.PLR)

      if not pa and mode ~= 3 then
        local bmid = (BY0 + BY1) / 2
        local half = (BY1 - BY0) / 2
        local tz = H.u(3)
        local function tri(y, left, c)
          local bl = BX0 + (BX1 - BX0) * 0.55
          if left then r.ImGui_DrawList_AddTriangleFilled(dl, bl - tz * 1.6, y - tz, bl - tz * 1.6, y + tz, bl, y, col(c))
          else r.ImGui_DrawList_AddTriangleFilled(dl, BX1 + tz, y - tz, BX1 + tz, y + tz, BX1 - tz * 0.6, y, col(c)) end
        end
        for _, s in ipairs({ -1, 1 }) do
          local f = math.min(1, plat[2] / S)
          tri(bmid + s * half * f, true, 0xf2cc3a)
          if plr > -149 then tri(bmid + s * half * math.min(1, plr / S), false, 0xffffff) end
        end
      end

      local mx = H.mouse.x / (H.u(10000) / 10000)
      if H.hit_rect(hx0, gy + 20, hx1 - hx0, 68) and #h.v > 0 then
        local Xm = H.mouse.x + 0
        local idx = #h.v - math.floor((X1 - (H.ox() + H.mouse.x)) / bw)
        if idx >= first and idx <= #h.v then
          local lx = math.floor(H.ox() + H.mouse.x) + 0.5
          r.ImGui_DrawList_AddLine(dl, lx, Y0, lx, Y1, col(0xd5dde4), 1)
          H.text(gx1 + gw - 9, "+" .. T.hms(h.v[idx].t), 3, H.INK, gy + 9, "r")
          d.tdy_hover = h.v[idx].t
        end
      else
        H.text(gx1 + gw - 9, ("%.0f s"):format(span / 10), 3, 0x8a9bab, gy + 9, "r")
      end

      local Z = H.u(10000) / 10000
      if H.mouse.pressed and not H.busy() and H.hit_rect(hx0, gy + 20, hx1 - hx0, 68) and not T.ZD then
        T.ZD = { fx = d.fx, x0 = H.mouse.x, y0 = H.mouse.y, span = span, S = S, shift = H.mouse.shift }
        H.mouse.pressed = false
      end
      local zd = T.ZD
      if zd and zd.fx == d.fx then
        if zd.shift then
          local ns = math.max(8, math.min(40, zd.S * math.exp((H.mouse.x - zd.x0) / Z * 0.01)))
          H.set(track, d.fx, P.SCALE, (ns - 8) / 32)
        else
          local nsp = math.max(30, math.min(3000, zd.span * math.exp((zd.y0 - H.mouse.y) / Z * 0.02)))
          H.set(track, d.fx, P.SPAN, (nsp - 30) / 2970)
        end
        if not H.mouse.down then
          T.ZD = nil
          H.late_click(track, d, zd.shift and P.SCALE or P.SPAN, r.TrackFX_GetParamNormalized(track, d.fx, zd.shift and P.SCALE or P.SPAN), "zoom")
        end
      end

      do
        local cntb, tot = {}, 0
        for _, e in ipairs(h.v) do
          local v = e.s[0]
          if v and v > 0 then
            local c = T.tdy_col(v)
            cntb[c] = (cntb[c] or 0) + 1; tot = tot + 1
          end
        end
        local bx0, by0 = T.px(gx1 + 8, gy + 92)
        local bx1, by1 = T.px(gx1 + gw - 8, gy + 99)
        r.ImGui_DrawList_AddRectFilled(dl, bx0, by0, bx1, by1, col(0xd5dde4))
        local xx = bx0
        if tot > 0 then
          for _, b in ipairs(T.TDB) do
            local k = cntb[b[2]]
            if k then
              local w = (bx1 - bx0) * k / tot
              r.ImGui_DrawList_AddRectFilled(dl, xx, by0, xx + w, by1, col(b[2]))
              xx = xx + w
            end
          end
        end
      end

      H.cell(gx2, gy, 150, 107)
      H.text(gx2 + 9, "READINGS", 3, 0x3a4a5a, gy + 9)
      local function db(v, unit) return v <= -149 and "-" or ("%.1f%s"):format(v, unit or "") end
      local psr = rv(P.PSR)
      local rows = { { "PSR", db(psr, " dB"), psr > -149 and T.tdy_col(psr) or nil }, { "Min PSR", db(rv(P.MIN), " dB"), nil, 2 },
        { "PLR", db(plr, " dB"), plr > -149 and plr > plat[2] and 0xd8483e or nil, 3 }, { "Short-term", db(rv(P.ST), " LUFS") },
        { "Integrated", db(rv(P.INT), " LUFS") }, { "Peak", db(rv(P.MAX), " dB") } }
      for i, row in ipairs(rows) do
        local y = gy + 10 + i * 14
        H.text(gx2 + 9, row[1], 3, 0x3a4a5a, y)
        H.text(gx2 + 141, row[2], 3, H.INK, y, "r")
        if row[3] then H.box(gx2 + 64, y - 4, 8, 8, row[3]) end
        if row[4] and H.mouse.pressed and not H.busy() and H.hit_rect(gx2 + 4, y - 6, 142, 12) then

          H.set(track, d.fx, P.Rst, row[4] / 3); H.mouse.pressed = false
          d.tdy_reset = row[4]
        end
      end
      ds_group(track, d, P, gx3, gy, 128, "TARGETS", nil, {},
        function(g, gy_)
          step_box(track, d, P.Tgt, g + 6, gy_ + 21, 116, "min PSR target", "Min PSR", function(k) return tostring(T.TGT[k + 1] or "?") end, 4)
          step_box(track, d, P.Plat, g + 6, gy_ + 37, 116, "platform", nil, function(k) local p = T.PLAT[k + 1]; return p and (p[1] .. " " .. p[2]) or "?" end, 6)
          H.box(g + 6, gy_ + 53, 116, 12, H.WHITE)
          H.label_box(g + 6, gy_ + 53, 116, 12, "Reset", 3, H.INK)

          if H.mouse.pressed and not H.busy() and H.hit_rect(g + 6, gy_ + 53, 116, 12) then
            H.set(track, d.fx, P.Rst, 1 / 3); H.mouse.pressed = false
            T.TDYH[key] = { v = {}, last = 0 }
            d.tdy_reset = 1
          end
          toggle(track, d, P.Rop, g + 6, gy_ + 71, 116, "Reset on play", "No reset on play", "reset on play")
          toggle(track, d, P.Tro, g + 6, gy_ + 87, 116, "While playing", "Always", "transport only")
        end)
      ds_group(track, d, P, gx4, gy, 104, "VIEW", nil, {},
        function(g, gy_)
          step_box(track, d, P.MODE, g + 6, gy_ + 21, 92, "display mode", nil, function(k) return T.MODES[k + 1] or "?" end, 4)
          local kd = KD
          if mode == 0 then KD = true end
          toggle(track, d, P.PA, g + 6, gy_ + 37, 92, "Peak aware", nil, "peak aware")
          KD = kd
          H.box(g + 6, gy_ + 53, 92, 12, wide and H.ONC or H.WHITE)
          H.label_box(g + 6, gy_ + 53, 92, 12, "Wide", 3, H.INK)
          if H.mouse.pressed and not H.busy() and H.hit_rect(g + 6, gy_ + 53, 92, 12) then
            sf_set(d, "tdywide", not wide); H.mouse.pressed = false
          end
          H.box(g + 6, gy_ + 71, 92, 12, H.WHITE)
          H.label_box(g + 6, gy_ + 71, 92, 12, "Zoom 1:1", 3, H.INK)
          if H.mouse.pressed and not H.busy() and H.hit_rect(g + 6, gy_ + 71, 92, 12) then
            H.set(track, d.fx, P.SPAN, (280 - 30) / 2970)
            H.late_click(track, d, P.SCALE, (24 - 8) / 32, "zoom 1:1")
          end
          toggle(track, d, P.POS, g + 6, gy_ + 87, 92, "Pause on silence", "No pause", "pause on silence")
        end)
      P.SilN, P.F1N, P.F2N = P.Sil, P.F1, P.F2
      ds_group(track, d, P, gx5, gy, 128, "OPTIONS", nil,
        { { 0, 0, "SilN", "Silence", T.f0("%.0f", " LUFS") }, { 1, 0, "F1N", "Cut 1", T.f0("%.0f", " Hz") },
          { 2, 0, "F2N", "Cut 2", function(sv) local v = tonumber(trim(sv)); return v and (v >= 1000 and ("%.1fk"):format(v / 1000) or ("%.0f"):format(v)) .. " Hz" or trim(sv) end } })
      d.tdy_view = { n = #h.v, psr = psr, plr = plr, tgt = tgt, plat = plat[2], mode = mode, pa = pa, span = span, S = S, wide = wide }
      H.late_flush()
      d.st_view = { gy = gy, tdy_x = { psr = gx1, read = gx2, targets = gx3, view = gx4, options = gx5 } }
    end
  end

  local FULL = { is = true, ds = true, gw = true, vs = true }
  function M.draw(track, d, x0)
    WK = FULL[d.st] and 1 or 99 / 80
    local a, b, c = DRAW[d.st](track, d, x0); M.loose_end()
    WK = 1
    return a, b, c
  end
  return M
end
