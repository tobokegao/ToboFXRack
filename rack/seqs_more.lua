-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)






local r = reaper
return function(H, S)
  local M = {}
  local W_ = 836
  M.KINDS = { { "Saike SEQS", "sqs", W_ } }
  function M.kind(name) if name:find("Saike SEQS", 1, true) then return "sqs" end end
  function M.refuse() return false end
  function M.width(kind) if kind == "sqs" then return W_ end end
  function M.scope() return false end
  local GREY, BLUE, ORANGE, PALE = 0x56636f, 0x2f7fd6, 0xe0892f, 0xcfe0f3
  local AC, BC = 0xe0892f, 0x2a9d6f
  local fl = math.floor
  local function rd(v) return fl(v + 0.5) end
  local P_, U_
  local function parts() if not P_ then for _, m in ipairs(S.mods) do if m.PARTS then P_ = m.PARTS end end end return P_ end
  local function u2() if not U_ then for _, m in ipairs(S.mods) do if m.svf_db and m.pick then U_ = m end end end return U_ end


  local db = function(v) return ("%.1f dB"):format(v) end
  local pc = function(v) return ("%.0f %%"):format(v * 100) end
  local bi = function(v) return ("%+.0f %%"):format(200 * v - 100) end
  local hzf = function(v) return parts().hz(u2().cut_hz(v)) end
  local EN = { "1/128", "1/64", "1/32", "1/16", "1/12", "1/8", "1/6", "1/4", "1/3", "1/2", "2/3", "1", "2", "3", "4", "6", "7", "8", "12", "16", "24", "32", "64", "128", "256", "512" }
  local function ms(t) return t < 10 and ("%.1f ms"):format(t) or t < 1000 and ("%.0f ms"):format(t) or ("%.2f s"):format(t / 1000) end
  local function tm(base) return function(v, s) if s.D[673] == 1 then return EN[math.min(26, fl(v * 26) + 1)] end return ms(base * 10 ^ (2 * v)) end end
  local atk, dec = tm(3), tm(30)
  local NOTE = { [0] = "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
  local function note(base, span, sw) return function(v, s)
    local n = base + span * v; if s.D[sw + 672] == 1 then n = fl(n) end
    local k = fl(n + 0.05); local c = rd((n - k) * 100)
    return NOTE[k % 12] .. (k // 12 - 1) .. (math.abs(c) >= 5 and (" %+d"):format(c) or "")
  end end


  local DT = { { 1, 16 }, { 1, 12 }, { 1, 8 }, { 1, 7 }, { 1, 6 }, { 1, 5 }, { 1, 4 }, { 1, 3 }, { 1, 2 }, { 3, 5 }, { 2, 3 }, { 3, 4 }, { 1, 1 }, { 4, 3 }, { 5, 4 }, { 5, 3 }, { 3, 2 }, { 2, 1 }, { 3, 1 },
    { 4, 1 }, { 5, 1 }, { 6, 1 }, { 7, 1 }, { 8, 1 }, { 12, 1 }, { 1, 1 } }
  local function gcd(a, b) while b > 0 do a, b = b, a % b end return a end
  local function dfrac(v, sp)
    local e = DT[math.min(26, fl(v * 26) + 1)]
    local p, q = e[1], e[2]
    if sp > 0 then q = q * sp else p = p * (math.abs(sp) + 2) end
    local g = gcd(p, q)
    return p // g, q // g
  end
  local dtime = function(v, s) local p, q = dfrac(v, s.speed); return q == 1 and tostring(p) or p .. "/" .. q end
  local ENV = function(n) return { n .. " Env Attack", "ATTACK", atk }, { n .. " Env Decay", "DECAY", dec }, { n .. " Env Sustain", "SUSTAIN", pc } end
  local a1, a2, a3 = ENV("Reverb")
  local m1, m2, m3 = ENV("Mod FX")
  local HEAD = { { "Playhead Dry", "DRY", db }, { "Playhead Wet", "WET", db } }
  local E = {
    { row = 16, n = "Record", on = "Record enabled", max = 8, def = 1, k = {}, sw = { { 13, "Not saved" }, { 21, "Auto stop" } }, g = "smp", val = "sample", h = "records the steps into sample 1 - 8" },
    { row = 17, n = "Play sample", on = "Playback enabled", max = 8, def = 1, k = { { "Sample playback offset", "OFFSET", pc } }, sw = {}, g = "smp", val = "sample", h = "plays sample 1 - 8" },
    { row = 0, n = "Reset", on = "Reset enabled", max = 1, k = {}, sw = {}, h = { "Back to the sound of now: after a", "slowdown or a reverse, which leave", "it behind. Retrigger repeats from", "the last Reset (the first step is", "always one)." } },
    { row = 1, n = "Slowdown", on = "Slowdown enabled", max = 24, def = 12, k = HEAD, sw = { { 14, "Semitones", inv = true } }, val = "speed", h = { "Slower for the block's length: the", "value in semitones down (12 is", "half speed). The sound stays", "behind until a Reset." }, rs = 1 },
    { row = 9, n = "Tape stop", on = "Tapestop enabled", max = 1, k = { { "Tape Stop Time", "TIME", dec }, { "Tape Stop Shape", "SHAPE", function(v) return tostring(fl(v) + 1) end }, { "Tape Stop Strength", "STRENGTH", pc }, HEAD[1], HEAD[2] },
      sw = { { 15, "Curve" }, { 18, "Shape a block" } }, g = "tape", val = "shape" },
    { row = 3, n = "Retrigger", on = "Retrigger enabled", max = 6, def = 4, k = HEAD, sw = {}, val = "times", h = { "Repeats that many times what", "came at the last Reset, or at the", "first step. Reset here: the", "block's own start." }, rs = 0 },
    { row = 5, n = "Reverse", on = "Reverse enabled", max = 1, k = HEAD, sw = {}, h = { "Plays backwards over the block.", "The sound stays behind until a", "Reset." }, rs = 1 },
    { row = 11, f = 1, n = "Pitch", on = "Pitch shifter enabled", max = 1, k = { { "Pitch Shift", "PITCH", function(v, s) return ("%+.1f st"):format(s.D[676] == 1 and fl(v) or v) end }, { "Pitch Dry", "DRY", db }, { "Pitch Wet", "WET", db } },
      sw = { { 4, "Semitones" }, { 5, "Melody" } }, h = { "Melody: longer pieces, smoother", "on held notes, softer attacks." } },
    { row = 8, f = 2, n = "Degrade", on = "Degrade enabled", max = 1, k = { { "Degrade Bits", "BITS", function(v) return ("%.1f"):format(v) end }, { "Degrade Rate", "RATE", function(v) return parts().hz(parts().srate() * math.exp((1 - v) * math.log(1000 / 44100))) end },
      { "Degrade Saturation", "DRIVE", function(v) return v <= -6 and "off" or db(v) end }, { "Degrade Mix", "MIX", pc } }, sw = {}, g = "deg" },
    { row = 4, f = 3, n = "Filter", on = "Filter enabled", max = 1, k = { { "Filter Drive (dB)", "DRIVE", db }, { "Cutoff Start", "START", hzf }, { "Cutoff Finish", "FINISH", hzf }, { "Resonance", "RESO", pc }, { "Morph", "MORPH", pc },
      { "Envelope Rise", "ATTACK", atk }, { "Envelope Decay", "DECAY", dec }, { "Envelope Sustain", "SUSTAIN", pc } }, sw = { { 7, "Only in blocks" }, { 20, "Old range" } }, g = "filt", env = true },
    { row = 6, f = 4, n = "Gate", on = "Gate enabled", max = 1, k = { { "Gate Closed", "CLOSED", db }, { "Gate Open", "OPEN", db }, { "Gate Attack", "ATTACK", atk }, { "Gate Decay", "DECAY", dec }, { "Gate Sustain", "SUSTAIN", pc } }, sw = {}, g = "env", ek = 3, env = true },
    { row = 7, f = 5, n = "Reverb", on = "Reverb enabled", max = 1, k = { { "Reverb Diffusion", "DIFFUSE", pc }, { "Reverb Decay", "LENGTH", pc }, { "Reverb Mod Depth", "DEPTH", pc }, { "Reverb Mod Rate", "RATE", pc }, { "Reverb Dry", "DRY", db }, { "Reverb Wet", "WET", db },
      { "Reverb Damping", "DAMP", hzf }, { "Reverb Highpass", "HIGHPASS", hzf }, a1, a2, a3 }, sw = { { 6, "Gate after too" } }, g = "env", ek = 9, env = true },
    { row = 10, f = 6, n = "Pitched delay", on = "Karplus enabled", max = 1, k = { { "Pitched Delay Pitch", "PITCH", note(33, 48, 3) }, { "Pitched Delay Feedback", "FEEDBACK", bi }, { "Pitched Delay Damping", "DAMP", hzf },
      { "Pitched Delay Voices", "VOICES", function(v) return tostring(fl(1 + 4 * v + 0.0001)) end }, { "Pitched Delay Detune", "DETUNE", pc }, { "Pitched Delay Mod Depth", "DEPTH", function(v) return pc(v / 0.8) end },
      { "Pitched Delay Mod Rate", "RATE", function(v) return pc(v / 2) end }, { "Pitched Delay Dry", "DRY", db }, { "Pitched Delay Wet", "WET", db } }, sw = { { 3, "Semitones" } }, h = { "A delay as short as a note: the", "sound rings at that pitch. Below", "0 % of feedback like a pipe, above", "like a string." } },
    { row = 12, f = 7, n = "Mod FX", on = "Modulation enabled", max = 1, k = { { "Mod FX Pitch", "PITCH", note(45, 36, 10) }, { "Mod FX RM/AM", "RM / AM", pc }, { "Mod FX Phase", "L/R PHASE", function(v) return ("%.0f deg"):format(v * 180) end }, { "Mod FX Mix", "MIX", pc }, m1, m2, m3 },
      sw = { { 10, "Semitones" }, { 12, "Phase reset" } }, g = "env", ek = 5, env = true },
    { row = 13, f = 8, n = "Filter 2", on = "Filter 2 enabled", max = 1, k = { { "Filter 2 Drive", "DRIVE", db }, { "Filter 2 Cutoff Start", "START", hzf }, { "Filter 2 Cutoff Finish", "FINISH", hzf }, { "Filter 2 Resonance", "RESO", pc }, { "Filter 2 Morph", "MORPH", pc },
      { "Filter 2 Env Attack", "ATTACK", atk }, { "Filter 2 Env Decay", "DECAY", dec }, { "Filter 2 Env Sustain", "SUSTAIN", pc } }, sw = { { 9, "Only in blocks" }, { 20, "Old range" } }, g = "filt", env = true },
    { row = 14, f = 9, n = "Delay", on = "Delay enabled", max = 1, k = { { "Delay Time", "TIME", dtime }, { "Delay Feedback", "FEEDBACK", bi }, { "Delay Lowpass", "LOWPASS", hzf }, { "Delay Highpass", "HIGHPASS", hzf },
      { "Delay Saturation", "DRIVE", function(v) return v <= -6 and "off" or db(v) end }, { "Delay Dry", "DRY", db }, { "Delay Wet", "WET", db } }, sw = { { 11, "Tail rings on" } }, g = "echo" },
    { row = 15, f = 10, n = "Chorus", on = "Chorus enabled", max = 1, k = { { "Chorus Depth", "DEPTH", function(v) return ms(50 * math.exp((1 - v) * math.log(1 / 50))) end }, { "Chorus Speed", "SPEED", function(v) return ("%.2f Hz"):format(v) end },
      { "Chorus Voices", "VOICES", function(v) return tostring(fl(1 + 3 * v)) end }, { "Chorus Feedback", "FEEDBACK", bi }, { "Chorus Dry", "DRY", db }, { "Chorus Wet", "WET", db } }, sw = {}, h = { "Chorus, phaser or flanger: a short", "DEPTH with feedback is a flanger." } },
    { row = 18, f = 11, n = "Freq shift", on = "Frequency Shifter Enabled", max = 1, k = { { "Frequency shift", "SHIFT", function(v)
        local x = 0.25 * 22050 * math.exp((v > 0.5 and 2 - 2 * v or 2 * v) * math.log(1 / parts().srate())); return ("%+.0f Hz"):format(v > 0.5 and x or -x) end }, { "Frequency Dry", "DRY", db }, { "Frequency Wet", "WET", db } }, sw = {},
      h = { "Every frequency moves by the same", "number of Hz: bells and metal." } },
    { row = -1, n = "Master", max = 0, k = { { "Master Gain", "GAIN", db }, { "First Pattern", "FIRST NOTE", function(v) return NOTE[rd(v) % 12] .. (rd(v) // 12 - 1) end } }, sw = { { 19, "Hide latency" } }, h = { "FIRST NOTE: this key chooses", "pattern 0, the next one 1, and so", "on (MIDI to the track)." } },
  }
  local BYROW, BYF = {}, {}
  for _, e in ipairs(E) do BYROW[e.row] = e; if e.f then BYF[e.f] = e end end
  M.E = E

  local AM = {}
  do
    local o = { "Filter Drive (dB)", "Cutoff Start", "Cutoff Finish", "Resonance", "Morph", "Envelope Rise", "Envelope Decay", "Envelope Sustain", "Pitch Shift", "Frequency shift", "Sample playback offset",
      "Gate Closed", "Gate Open", "Gate Attack", "Gate Decay", "Gate Sustain", "Reverb Diffusion", "Reverb Decay", "Reverb Mod Depth", "Reverb Mod Rate", "Reverb Damping", "Reverb Highpass", "Reverb Dry", "Reverb Wet",
      "Playhead Dry", "Playhead Wet", "Reverb Env Attack", "Reverb Env Decay", "Reverb Env Sustain", "Degrade Bits", "Degrade Rate", "Degrade Saturation", "Degrade Mix", "Tape Stop Time", "Tape Stop Strength", "Tape Stop Shape",
      "Pitched Delay Pitch", "Pitched Delay Feedback", "Pitched Delay Damping", "Pitched Delay Dry", "Pitched Delay Wet", "Pitched Delay Voices", "Pitched Delay Detune", "Pitch Dry", "Pitch Wet", "Filter 2 Drive",
      "Filter 2 Cutoff Start", "Filter 2 Cutoff Finish", "Filter 2 Resonance", "Filter 2 Morph", "Filter 2 Env Attack", "Filter 2 Env Decay", "Filter 2 Env Sustain", "Mod FX Mix", "Mod FX Phase", "Mod FX RM/AM", "Mod FX Pitch",
      "Mod FX Env Attack", "Mod FX Env Decay", "Mod FX Env Sustain", "Delay Time", "Delay Feedback", "Delay Lowpass", "Delay Highpass", "Delay Saturation", "Delay Dry", "Delay Wet", "Chorus Depth", "Chorus Feedback",
      "Chorus Voices", "Chorus Dry", "Chorus Wet", "Chorus Speed", "Pitched Delay Mod Depth", "Pitched Delay Mod Rate", "Frequency Dry", "Frequency Wet", "Master Gain" }
    for i, nm in ipairs(o) do AM[nm] = i - 1 end
    M.AMN = #o
  end


  local ST = {}
  M.ST = ST

  local function box_of(i) return i < 672 and i or i < 720 and 1000 + i - 672 or 1200 + i - 720 end
  local function find_slot(track, d, pe)
    local ti, now, best = rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1, r.time_precise(), nil
    for s = 0, 63 do
      local b = 31100000 + s * 4096
      local hb = r.gmem_read(b)
      if hb > 0 and now - hb < 1.5 and rd(r.gmem_read(b + 1)) == ti and rd(r.gmem_read(b + 2)) == d.fx then
        if rd(r.gmem_read(b + 4)) == rd((r.TrackFX_GetParam(track, d.fx, pe))) then return b end
        best = best or b
      end
    end
    return best
  end
  local function store(track, d, P)
    local s = ST[d.guid]
    if not s then s = { D = {}, q = {}, t = 0, sel = nil, ed = 0, top = 0, lastv = {} }; ST[d.guid] = s end
    s.speed = rd((r.TrackFX_GetParam(track, d.fx, P["Current speed"])))
    local pe = P["Edits"]
    if not pe then return s end
    local now = r.time_precise()
    local ti = rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
    if s.b and (now - r.gmem_read(s.b) > 1.5 or rd(r.gmem_read(s.b + 1)) ~= ti or rd(r.gmem_read(s.b + 2)) ~= d.fx) then s.b = nil end
    if not s.b and now - s.t > 0.1 then s.t = now; s.b = find_slot(track, d, pe); s.rev = nil end
    if not s.b then return s end
    local b = s.b
    local free = r.gmem_read(b + 6) == r.gmem_read(b + 7)
    if free and #s.q > 0 then
      local n = math.min(500, #s.q)
      for i = 1, n do r.gmem_write(b + 14 + i * 2, s.q[i][1]); r.gmem_write(b + 15 + i * 2, s.q[i][2]) end
      r.gmem_write(b + 8, n); r.gmem_write(b + 6, r.gmem_read(b + 6) + 1)
      if n == #s.q then s.q = {} else table.move(s.q, n + 1, #s.q + n, 1) end
      s.hold = now + 0.12
    elseif free then
      if s.pend then
        r.Undo_BeginBlock2(0)
        r.TrackFX_SetParam(track, d.fx, pe, ((r.TrackFX_GetParam(track, d.fx, pe)) + 1) % 16777216)
        r.Undo_EndBlock2(0, "Tobo FX Rack: SEQS " .. s.pend, 2)
        s.pend = nil
      end
      local rev = r.gmem_read(b + 5)
      if rev ~= s.rev and now > (s.hold or 0) then
        s.rev = rev
        for i = 0, 671 do s.D[i] = r.gmem_read(b + 1024 + i) end
        for i = 0, 47 do s.D[672 + i] = r.gmem_read(b + 1700 + i) end
        for i = 0, 155 do s.D[720 + i] = r.gmem_read(b + 1760 + i) end
        for i = 0, 63 do s.D[880 + i] = r.gmem_read(b + 1940 + i) end
      end
    end
    return s
  end
  local function edit(s, cells, label)
    for i, v in pairs(cells) do if s.D[i] ~= v then s.D[i] = v; s.q[#s.q + 1] = { box_of(i), v } end end
    if label then s.pend = label end
  end
  local function command(s, c, label) s.q[#s.q + 1] = { 1400, c }; s.pend = label end
  M.edit = edit


  local G
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if G and (moved or not has[G.guid]) then G = nil end end
  local function grab(d, v0, per, lo, hi, put, done, whole) G = { guid = d.guid, y0 = H.mouse.y, v0 = v0, per = per, lo = lo, hi = hi, put = put, done = done, whole = whole } end
  local function drag_step(d)
    if not G or G.guid ~= d.guid then return end
    if G.step then G.step() else
      local v = G.v0 + (G.y0 - H.mouse.y) / (H.u(1000) / 1000) / (G.per * (H.mouse.shift and 4 or 1))
      if G.whole then v = rd(v) end
      v = math.max(G.lo, math.min(G.hi, v))
      if v ~= (G.v or G.v0) then G.v = v; G.put(v) end
    end
    if not H.mouse.down then local g = G; G = nil; if g.done and (g.v or g.step) then g.done() end end
  end
  local function press(x, y, w, h) if H.mouse.pressed and not G and not H.busy() and H.hit_rect(x, y, w, h) then H.mouse.pressed = false; return true end end
  local function rpress(x, y, w, h) if H.mouse.rpressed and not G and not H.busy() and H.hit_rect(x, y, w, h) then H.mouse.rpressed = false; return true end end

  local function beside(x, y, h, s, c) H.label_box(x, y, H.measure(s, 3) / (H.u(1000) / 1000) + 1, h, s, 3, c) end
  local function btn(x, y, w, s, on, h)
    h = h or 11
    H.box(x, y, w, h, on and H.ONC or H.WHITE); H.label_box(x, y, w, h, s, 3, H.INK)
    return press(x, y, w, h)
  end
  local function numbox(d, x, y, w, s, v, per, lo, hi, put, done)
    H.box(x, y, w, 11, H.WHITE); H.label_box(x, y, w, 11, s, 3, H.INK)
    if press(x, y, w, 11) then grab(d, v, per, lo, hi, put, done, true) end
  end


  local CW, RH, LW = 10.5, 10, 68
  M.geo = { CW = CW, RH = RH, LW = LW }
  local function start_of(D, a, i) while i > 0 and D[a + i] < 0 and math.abs(D[a + i]) == math.abs(D[a + i - 1]) do i = i - 1 end return i end
  local function end_of(D, a, i) while i < 31 and D[a + i + 1] < 0 and math.abs(D[a + i + 1]) == math.abs(D[a + i]) do i = i + 1 end return i end
  local function max_of(e, s) if e.row == 1 then return s.D[686] == 1 and 4 or 24 end if e.row == 9 then return s.D[690] == 1 and 10 or 1 end return e.max end
  local function vtext(e, s, v)
    v = rd(v)
    if e.row == 1 and s.D[686] == 1 then return ({ "3/4", "2/3", "1/2", "1/4" })[v] or tostring(v) end
    return tostring(v)
  end
  local function setblock(s, a, i, j, v, ch, label)
    local x = v == 0 and 0 or v + ch * 32
    local t = {}
    for k = i, j do t[a + k] = k == i and x or -x end
    edit(s, t, label)
  end
  local function visible(track, d, s, P)
    local A, t = parts(), {}
    for i = 1, 7 do local e = E[i]; if A.nat(track, d, P[e.on]) > 0.5 then t[#t + 1] = e end end
    for i = 0, 10 do local e = BYF[rd(s.D[694 + i] or 0)]; if e and A.nat(track, d, P[e.on]) > 0.5 then t[#t + 1] = e end end
    return t
  end
  local function row_menu(track, d, s, e, x, y)
    local a = e.row * 32
    local items = { { 1, "Randomize" }, { 2, "Random chances" }, { 3, "One step earlier" }, { 4, "One step later" }, { 5, "Clear the row" } }
    if e.f then items[6] = { 6, "Up in the order" }; items[7] = { 7, "Down in the order" } end
    H.open_list("sqs" .. e.row, x, y, LW, RH, 104, items, -1, function(k)
      local t, D, n, lab = {}, s.D, math.max(1, rd(s.D[674] or 32)), e.n
      if k == 1 then
        local long, last, mx = math.random(), 0, max_of(e, s)
        for i = 0, 31 do local v = math.random(0, mx); if v == last and v > 0 and math.random() < long then t[a + i] = -v else t[a + i] = v end; last = v end
        lab = lab .. " randomized"
      elseif k == 2 then
        local c = 0
        for i = 0, 31 do local v = D[a + i]; local b = math.abs(v) % 32; if v > 0 then c = math.random(0, 14) end; t[a + i] = v == 0 and 0 or (v > 0 and 1 or -1) * (b + c * 32) end
        lab = lab .. " chances"
      elseif k == 3 or k == 4 then
        for i = 0, n - 1 do t[a + i] = D[a + (i + (k == 3 and 1 or -1)) % n] end
        if t[a] < 0 then t[a] = -t[a] end
        lab = lab .. " moved"
      elseif k == 5 then for i = 0, 31 do t[a + i] = 0 end; lab = lab .. " cleared"
      else
        local at; for i = 0, 10 do if rd(D[694 + i]) == e.f then at = i end end
        local to = at + (k == 6 and -1 or 1)
        if to < 0 or to > 10 then return end
        t[694 + at] = D[694 + to]; t[694 + to] = e.f; lab = lab .. " in the order"
      end
      edit(s, t, lab)
    end)
  end

  local function draw_row(track, d, s, P, e, x, y, step)
    local A, D, a = parts(), s.D, e.row * 32
    local mx, z0 = max_of(e, s), H.u(10000) / 10000
    local on = s.fx == e.row
    H.box(x, y, LW - 12, RH - 1, on and H.INK or H.WHITE); H.label_box(x, y, LW - 12, RH - 1, e.n, 3, on and H.WHITE or H.INK)
    if press(x, y, LW - 12, RH - 1) then s.fx = e.row end
    if rpress(x, y, LW - 12, RH - 1) then s.fx = e.row; row_menu(track, d, s, e, x, y) end

    H.text(x + LW - 6, "x", 3, GREY, y + RH / 2 - 1.5, "c")
    if press(x + LW - 11, y, 10, RH - 1) then
      r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, P[e.on], 0); r.Undo_EndBlock2(0, "Tobo FX Rack: SEQS " .. e.n .. " off", -1)
    end
    local gx = x + LW
    for i = 0, 31 do A.rect(gx + i * CW + 0.5, y, gx + (i + 1) * CW - 0.5, y + RH - 1, i == step and 0xffe3cf or i % 8 < 4 and 0xdfe5ea or 0xe9edf1) end
    local i = 0
    while i < 32 do
      local v = D[a + i] or 0
      if v == 0 then i = i + 1 else
        local j = end_of(D, a, i)
        local av = math.abs(v)
        local c = 1 - (av // 32) / 16
        local x0, x1 = gx + i * CW + 0.5, gx + (j + 1) * CW - 0.5
        A.rect(x0, y, x1, y + RH - 1, PALE); A.rect(x0, y + (RH - 1) * (1 - c), x1, y + RH - 1, BLUE)
        if s.sel and s.sel.row == e.row and s.sel.i == i then A.line(x0, y - 0.4, x1, y - 0.4, H.INK); A.line(x0, y + RH - 0.8, x1, y + RH - 0.8, H.INK) end
        if mx > 1 then H.text(x0 + 5, vtext(e, s, av % 32), 3, c > 0.5 and H.WHITE or H.INK, y + RH / 2 - 0.5, (e.row == 1 and s.D[686] == 1) and nil or "c") end
        i = j + 1
      end
    end
    local k = fl((H.mouse.x / z0 - gx) / CW)
    if k < 0 or k > 31 then return end
    if rpress(gx, y, 32 * CW, RH) then
      if (D[a + k] or 0) ~= 0 then local q, w = start_of(D, a, k), end_of(D, a, k); setblock(s, a, q, w, 0, 0, e.n .. " block gone"); s.sel = nil end
    elseif press(gx, y, 32 * CW, RH) then
      s.fx = e.row
      if (D[a + k] or 0) ~= 0 then
        local q, w = start_of(D, a, k), end_of(D, a, k)
        local v = math.abs(D[a + q])
        s.sel = { row = e.row, i = q }
        if mx > 1 then grab(d, v % 32, 7, 1, mx, function(n) s.lastv[e.row] = n; setblock(s, a, q, w, n, v // 32) end, function() s.pend = e.n .. " value" end, true) end
      else
        local v = math.min(mx, s.lastv[e.row] or (e.row == 1 and s.D[686] == 1 and 3) or e.def or 1)
        local old = {}; for n = 0, 31 do old[n] = D[a + n] end
        G = { guid = d.guid, step = function()
          local n = math.max(0, math.min(31, fl((H.mouse.x / z0 - gx) / CW)))
          if G.n == n then return end
          G.n = n
          local p, q, t = math.min(k, n), math.max(k, n), {}
          for m = 0, 31 do t[a + m] = old[m] end
          for m = p, q do t[a + m] = (m == p or s.retrig) and v or -v end
          if q < 31 and t[a + q + 1] < 0 then t[a + q + 1] = -t[a + q + 1] end
          edit(s, t); s.sel = { row = e.row, i = p }
        end, done = function() s.pend = e.n .. " block" end }
        G.step()
      end
    end
  end

  local function draw_mod(d, s, m, x, y, h, step)
    local A, D, a, c, z0 = parts(), s.D, (19 + m) * 32, m == 0 and AC or BC, H.u(10000) / 10000
    beside(x + 2, y, h - 1, "MOD " .. (m == 0 and "A" or "B"), c)
    local rn = 672 + 16 + m

    H.box(x + 30, y, LW - 42, h - 1, D[rn] == 1 and H.ONC or H.WHITE); H.label_box(x + 30, y, LW - 42, h - 1, "Rand", 3, H.INK)
    if press(x + 30, y, LW - 42, h - 1) then edit(s, { [rn] = D[rn] == 1 and 0 or 1 }, "MOD " .. (m == 0 and "A" or "B") .. " random each turn") end
    if rpress(x, y, 30, h) then local t = {}; for i = 0, 31 do t[a + i] = 0 end; edit(s, t, "MOD row cleared") end
    local gx = x + LW
    for i = 0, 31 do
      A.rect(gx + i * CW + 0.5, y, gx + (i + 1) * CW - 0.5, y + h - 1, i == step and 0xffe3cf or i % 8 < 4 and 0xdfe5ea or 0xe9edf1)
      local v = D[a + i] or 0
      if v > 0 then A.rect(gx + i * CW + 0.5, y + (h - 1) * (1 - v), gx + (i + 1) * CW - 0.5, y + h - 1, c) end
    end
    if press(gx, y, 32 * CW, h) then
      local lk, lv
      G = { guid = d.guid, step = function()
        local k = math.max(0, math.min(31, fl((H.mouse.x / z0 - gx) / CW)))
        local v = math.max(0, math.min(1, 1 - (H.mouse.y / z0 - y) / (h - 1)))
        if H.mouse.shift then v = rd(v * 12) / 12 end
        local t = { [a + k] = v }
        if lk and math.abs(k - lk) > 1 then for q = math.min(k, lk) + 1, math.max(k, lk) - 1 do t[a + q] = lv + (v - lv) * (q - lk) / (k - lk) end end
        lk, lv = k, v; edit(s, t)
      end, done = function() s.pend = "MOD " .. (m == 0 and "A" or "B") end }
      G.step()
    end
  end


  local LO, HI = math.log(20), math.log(20000)
  local function tape_f(f, t, dp)
    local e, cos, pi = math.exp, math.cos, math.pi
    if f < 1 then return t * (1 - e(-5 * t ^ (0.5 + 5 * dp))) elseif f < 2 then return (1 + 2 * dp * e(-4 * t)) * t * (1 - e(-15 * t))
    elseif f < 3 then return t - t * (0.5 + 0.5 * cos(8 * dp * pi * t)) * e(-3 * t) elseif f < 4 then return t * (1 - e(-4 * t) * cos(8 * dp * pi * t))
    elseif f < 5 then return 4 * dp * e(-4 * t) * t * (1 - e(-13 * t)) elseif f < 6 then return 4 * dp * e(-8 * t) * t * (1 - e(-13 * t)) * (0.5 + 0.5 * cos(8 * dp * pi * t))
    elseif f < 7 then return 8 * dp * e(-8 * t) * t * (1 - e(-13 * t)) * (0.5 + 0.5 * cos(8 * dp * pi * t)) elseif f < 8 then return 45 * dp * e(-8 * t) * t * (1 - e(-t)) * (0.5 + 0.5 * cos(16 * dp * pi * t))
    elseif f < 9 then return t * (8 * dp * t % 1) / (0.4 + 3 * dp * t) elseif f < 10 then return 1.5 * e(-2 * t) * (t - t * (0.5 + 0.5 * cos(pi * (e(4 * dp * t) - 1)))) end
    local cc = 2 * t - 0.5
    return 2 * t * math.abs(cc - fl(cc) - 0.5) * e(-(1 - dp) * t)
  end
  local PIC = {}
  function PIC.filt(track, d, s, P, e, x, y, w, h)
    local A, U = parts(), u2()
    local two = e.row == 13
    local function n(i) return A.nat(track, d, P[e.k[i][1]]) end
    local ty = two and rd(s.D[680] or 0) or rd(A.nat(track, d, P["Filter type"] or P["Filter Type"]))
    local L, R, T, B = x + 5, x + w - 5, y + 5, y + h - 10
    local function X(f) return L + (R - L) * (math.log(f) - LO) / (HI - LO) end
    local function Y(q) return T + (B - T) * (24 - math.max(-36, math.min(24, q))) / 60 end
    for _, g in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do A.line(X(g[1]), T, X(g[1]), B, 0xdfe5ea); H.text(X(g[1]), g[2], 3, GREY, B + 5, "c") end
    A.line(L, Y(0), R, Y(0), 0xc3cbd4)
    if ty == 27 then H.text((L + R) / 2, "vowels", 3, GREY, Y(8), "c"); return end
    local four = (ty == 2 or ty == 3 or ty == 11 or ty == 17 or ty == 19 or ty == 23) and 2 or 1
    local function trace(c, col, lw)
      local pts, f1, NP = {}, U.cut_hz(c), math.max(50, fl(H.u(R - L) / 1.5))
      for i = 0, NP do
        local f = math.exp(LO + (HI - LO) * i / NP)
        local q = U.svf_db(f, f1, n(4), n(5)) * four
        if q > -36 then pts[#pts + 1] = X(f); pts[#pts + 1] = Y(q) elseif #pts > 0 and f > f1 then break end
      end
      A.curve(pts, col, lw * H.LNp())
    end
    trace(n(2), 0xb5cfe9, 1.5); if math.abs(n(3) - n(2)) > 0.004 then trace(n(3), 0xf0c9a0, 1.5) end
    local now = s.b and r.gmem_read(s.b + (two and 14 or 13)) or n(2)
    s.now = now
    trace(math.max(0, math.min(1, now)), BLUE, 2)
  end
  function PIC.tape(track, d, s, P, e, x, y, w, h)
    local A = parts()
    local f, dp = A.nat(track, d, P["Tape Stop Shape"]), A.nat(track, d, P["Tape Stop Strength"])
    if s.D[690] == 1 and s.sel and s.sel.row == 9 then f = math.abs(s.D[9 * 32 + s.sel.i] or 1) % 32 end
    local function Y(v) return y + h / 2 - (h / 2 - 4) * math.max(-1, math.min(1, v)) end
    A.line(x + 4, Y(0), x + w - 14, Y(0), 0xc3cbd4)
    H.text(x + w - 3, "1x", 3, GREY, Y(1) + 3, "r"); H.text(x + w - 3, "0", 3, GREY, Y(0), "r"); H.text(x + w - 3, "-1x", 3, GREY, Y(-1) - 3, "r")
    local pts = {}
    for i = 0, 90 do
      local t = i / 90
      local v = s.D[687] == 1 and 1 - tape_f(f, math.max(t, 1e-6), dp) / math.max(t, 1e-6) or math.exp(-7 * t)
      pts[#pts + 1] = x + 4 + (w - 20) * t; pts[#pts + 1] = Y(v)
    end
    A.curve(pts, BLUE, 2 * H.LNp())
    H.text(x + 4, "speed", 3, GREY, y + h - 5)
  end
  function PIC.env(track, d, s, P, e, x, y, w, h)
    local A = parts()
    local function n(i) return A.nat(track, d, P[e.k[e.ek + i][1]]) end
    local bpm = r.Master_GetTempo()
    local stp = 60 / bpm / (s.speed > 0 and s.speed or 1 / (math.abs(s.speed) + 2))
    local NTE = { 1 / 128, 1 / 64, 1 / 32, 1 / 16, 1 / 12, 1 / 8, 1 / 6, 1 / 4, 1 / 3, 1 / 2, 2 / 3, 1, 2, 3, 4, 6, 7, 8, 12, 16, 24, 32, 64, 128, 256, 512 }
    local sync = s.D[673] == 1
    local function sec(v, base) return sync and NTE[math.min(26, fl(v * 26) + 1)] * 240 / bpm or base * 10 ^ (2 * v) / 1000 end
    local ta, td, su = sec(n(0), 3), sec(n(1), 30), n(2)
    local T, v, pts = 8 * stp, 0, {}
    local B, Tp = y + h - 10, y + 6
    A.rect(x + 4, Tp, x + 4 + (w - 8) / 2, B, 0xe3edf7); A.line(x + 4, B, x + w - 4, B, 0xc3cbd4)
    local NP = 160
    for i = 0, NP do
      local t = T * i / NP
      pts[#pts + 1] = x + 4 + (w - 8) * i / NP; pts[#pts + 1] = B - (B - Tp) * v
      for _ = 1, 8 do
        local dt = T / NP / 8
        if t < ta then v = v + (1 - v) * (1 - math.exp(-2.3026 * dt / ta)) else v = v + ((t < T / 2 and su or 0) - v) * (1 - math.exp(-2.3026 * dt / td)) end
        t = t + dt
      end
    end
    A.curve(pts, BLUE, 2 * H.LNp())
    H.text(x + 6, "a block of 4 steps", 3, GREY, B + 5); H.text(x + w - 4, "after", 3, GREY, B + 5, "r")
  end
  function PIC.echo(track, d, s, P, e, x, y, w, h)
    local A = parts()
    local function n(i) return A.nat(track, d, P[e.k[i][1]]) end
    local p, q = dfrac(n(1), s.speed)
    local f = 1.96 * n(2) - 0.98; f = (f < 0 and -1 or 1) * math.sqrt(math.abs(f))
    local bar, mid = 2, y + h / 2 - 3
    local function X(t) return x + 6 + (w - 12) * t / bar end
    for i = 0, 8 do A.line(X(i / 4), y + 4, X(i / 4), y + h - 11, i % 4 == 0 and 0xc3cbd4 or 0xdfe5ea) end
    A.line(x + 6, mid, x + w - 6, mid, 0xc3cbd4)
    A.rect(X(0) - 1, mid - (h / 2 - 9), X(0) + 1, mid, H.INK)
    local g = 1
    for i = 1, 64 do
      local t = i * p / q; if t > bar then break end
      A.rect(X(t) - 1, g > 0 and mid - (h / 2 - 9) * g or mid, X(t) + 1, g > 0 and mid or mid - (h / 2 - 9) * g, BLUE); g = g * f
    end
    H.text(X(0), "1", 3, GREY, y + h - 5, "c"); H.text(X(1), "2", 3, GREY, y + h - 5, "c"); H.text(X(2), "bars", 3, GREY, y + h - 5, "r")
  end
  function PIC.deg(track, d, s, P, e, x, y, w, h)
    local A = parts()
    local b, sr = 2 ^ (A.nat(track, d, P["Degrade Bits"]) - 1), A.srate() * math.exp((1 - A.nat(track, d, P["Degrade Rate"])) * math.log(1000 / 44100))
    local mid, amp = y + h / 2, h / 2 - 8
    local a, z = {}, {}
    A.line(x + 4, mid, x + w - 4, mid, 0xdfe5ea)
    for i = 0, 200 do
      local t = i / 200 * 0.01
      local X = x + 4 + (w - 8) * i / 200
      local v = fl(math.sin(2 * math.pi * 200 * fl(t * sr) / sr) * b) / b
      if z[#z] and i > 0 and z[#z] ~= mid - amp * v then z[#z + 1] = X; z[#z + 1] = z[#z - 1] end
      a[#a + 1] = X; a[#a + 1] = mid - amp * math.sin(2 * math.pi * 200 * t); z[#z + 1] = X; z[#z + 1] = mid - amp * v
    end
    A.curve(a, 0xb5cfe9, 1.5 * H.LNp()); A.curve(z, BLUE, 1.6 * H.LNp())
  end
  function PIC.smp(track, d, s, P, e, x, y, w, h)
    local A, now = parts(), s.sel and s.sel.row >= 16 and math.abs(s.D[s.sel.row * 32 + s.sel.i] or 0) % 32
    local bw, bh = (w - 6) / 2, (h - 9) / 4
    for i = 0, 7 do
      local X, Y = x + (i % 2) * (bw + 6), y + (i // 2) * (bh + 3)
      H.box(X, Y, bw, bh, now == i + 1 and 0xe3edf7 or H.WHITE)
      local len = s.b and r.gmem_read(s.b + 2304 + i * 33) or 0
      H.text(X + 3, tostring(i + 1), 3, len > 0 and H.INK or GREY, Y + 5)
      if len > 0 then
        local m = Y + bh / 2
        for k = 0, 31 do local v = math.min(1, r.gmem_read(s.b + 2305 + i * 33 + k)); local q = X + 11 + (bw - 14) * k / 32; A.rect(q, m - (bh / 2 - 2) * v, q + (bw - 14) / 32, m + (bh / 2 - 2) * v, BLUE) end
        H.text(X + bw - 3, ("%.1f s"):format(len), 3, GREY, Y + bh - 5, "r")
      end
    end
  end


  local MODE = { [0] = "Host", "MIDI", "Free" }
  local function amount_knob(d, s, nm, label, cx, cy)
    local m = s.ed - 1
    local i = 720 + AM[nm] * 2 + m
    local v = s.D[i] or 0
    H.text(cx, label:upper(), 3, H.INK, cy - 19, "c")
    H.knob(cx, cy, (v + 1) / 2, H.WHITE, nil, nil, 7.5, m == 0 and AC or BC)
    H.text(cx, ("%+.0f %%"):format(v * 100), 3, v == 0 and GREY or H.INK, cy + 15, "c")
    if press(cx - 14, cy - 13, 28, 26) then
      local t = r.time_precise()
      local lab = label:lower() .. " by MOD " .. (m == 0 and "A" or "B")
      if s.kc and s.kc.i == i and t - s.kc.t < 0.4 then edit(s, { [i] = 0 }, lab); s.kc = nil
      else s.kc = { i = i, t = t }; grab(d, v, 75, -1, 1, function(n) edit(s, { [i] = n }) end, function() s.pend = lab end) end
    end
  end
  local function right(track, d, s, P, x, y)
    local A, U, e = parts(), u2(), BYROW[s.fx or -1]
    local W = W_ - 8 - (x - s.x0)
    H.cell(x, y, W, 126)
    beside(x + 8, y + 4, 11, e.n:upper(), H.INK)
    if s.b then
      for i, n in ipairs({ "VALUE", "A", "B" }) do
        local bx, bw = x + ({ 74, 108, 124 })[i], i == 1 and 32 or 14
        H.box(bx, y + 4, bw, 11, s.ed == i - 1 and (i == 1 and H.INK or i == 2 and AC or BC) or H.WHITE); H.label_box(bx, y + 4, bw, 11, n, 3, s.ed == i - 1 and H.WHITE or H.INK)
        if press(bx, y + 4, bw, 11) then s.ed = i - 1 end
      end
    end
    local bx = x + 150
    for _, w in ipairs(e.sw) do
      local i = 672 + w[1]
      local on = (s.D[i] or 0) > 0.5; if w.inv then on = not on end
      local bw = 12 + #w[2] * 4.6
      if s.b and btn(bx, y + 4, bw, w[2], on) then edit(s, { [i] = (s.D[i] or 0) > 0.5 and 0 or 1 }, w[2]:lower()) end
      bx = bx + bw + 3
    end
    if e.env and s.b then if btn(x + W - 42, y + 4, 34, s.D[673] == 1 and "Beats" or "Time", false) then edit(s, { [673] = s.D[673] == 1 and 0 or 1 }, "envelopes in time / beats") end end
    local n = #e.k
    local per = n <= 5 and n or math.max(5, math.ceil(n / 2))
    local KW, gx = 258, x + 268
    for i, k in ipairs(e.k) do
      local row = (i - 1) // per
      local cnt = row == 0 and math.min(n, per) or n - per
      local cx = x + 4 + 43 * ((i - 1) % per + 0.5)
      local cy = n > per and y + 40 + row * 57 or y + 54
      if P[k[1]] then
        if s.ed > 0 and AM[k[1]] and s.b then amount_knob(d, s, k[1], k[2], cx, cy)
        else
          A.knob(track, d, P[k[1]], k[2], cx, cy, k[3](A.nat(track, d, P[k[1]]), s))
          local i0 = AM[k[1]] and 720 + AM[k[1]] * 2
          if i0 then
            if (s.D[i0] or 0) ~= 0 then H.text(cx + 15, "A", 3, AC, cy - 8, "c") end
            if (s.D[i0 + 1] or 0) ~= 0 then H.text(cx + 15, "B", 3, BC, cy + 1, "c") end
          end
        end
      end
    end
    if e.g == "filt" then
      if e.row == 4 then
        local pt = P["Filter type"] or P["Filter Type"]
        local v = rd(A.nat(track, d, pt))
        U.pick(track, d, pt, x + 142, y + 92, 112, s.FT[v] or tostring(v), s.FL, "filter")
      elseif s.b then
        local v = rd(s.D[680] or 0)
        H.box(x + 142, y + 92, 112, 12, H.WHITE); H.label_box(x + 142, y + 92, 112, 12, s.FT[v] or tostring(v), 3, H.INK)
        M.f2 = { x + 142, y + 92 }
        if press(x + 142, y + 92, 112, 12) then H.open_list("sqsf2", x + 142, y + 92, 112, 12, 112, s.FI, v, function(k) edit(s, { [680] = k }, "filter 2: " .. (s.FT[k] or k)) end) end
      end
    end
    local gw = W - 268 - 8
    if e.g and (s.b or e.g ~= "smp") then PIC[e.g](track, d, s, P, e, gx, y + 20, gw, 98)
    elseif type(e.h) == "table" then
      for i, t in ipairs(e.h) do H.text(gx - 8, t, 3, GREY, y + 24 + i * 11) end

      if e.rs and s.b and s.sel and s.sel.row == e.row and (s.D[e.row * 32 + s.sel.i] or 0) ~= 0 then
        local at = e.rs == 0 and s.sel.i or end_of(s.D, e.row * 32, s.sel.i) + 1
        if at < 32 then
          local on = s.D[at] ~= 0
          if btn(gx - 8, y + 92, 66, e.rs == 0 and "Reset here" or "Reset after", on) then
            edit(s, { [at] = on and 0 or 1 }, "Reset at step " .. at + 1)
            if not on and A.nat(track, d, P["Reset enabled"]) < 0.5 then r.TrackFX_SetParam(track, d.fx, P["Reset enabled"], 1) end
          end
        end
      end
    end
    if type(e.h) == "string" then beside(x + 8, y + 111, 11, e.h, GREY) end
  end


  local FT = { [0] = "Linear 2p", [2] = "Linear 4p", [8] = "Dual peak", [9] = "Triple peak", [14] = "Rectified", [1] = "MS-20", [6] = "MS-20 asym", [3] = "Moog", [4] = "Ladder", [5] = "303", [10] = "SVF nl 2p", [11] = "SVF nl 4p",
    [15] = "Steiner", [16] = "Steiner asym", [17] = "Bent 4p", [18] = "Pillow 2p", [19] = "Pillow 4p", [22] = "Pillow 2p stacc", [23] = "Pillow 4p stacc", [27] = "Vowel" }
  local FI = {}; for _, i in ipairs({ 0, 2, 8, 9, 14, 1, 6, 3, 4, 5, 10, 11, 15, 16, 17, 18, 19, 22, 23, 27 }) do FI[#FI + 1] = { i, FT[i] } end
  local FL = {}; for i, f in ipairs(FI) do local g = (i - 1) // 5 + 1; FL[g] = FL[g] or { ({ "Linear", "MS-20 / Ladder / 303", "Nonlinear", "Pillow / Vowel" })[g] }; FL[g][#FL[g] + 1] = f end

  function M.draw(track, d, x0)
    local A, U = parts(), u2()
    if U.menu.guid and U.menu.shown or H.list_open() then H.mouse.pressed = false; H.mouse.rpressed = false end
    local P = A.params(track, d)
    local s = store(track, d, P)
    s.x0, s.FT, s.FL, s.FI, s.P = x0, FT, FL, FI, P
    local x, y = x0 + 8, H.M + 22
    local lw = LW + 32 * CW + 12
    H.cell(x, y, lw, 126)
    local X = x + 6
    M.geo.x, M.geo.y = X, y
    local set = function(p, v, what) r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, p, v); r.Undo_EndBlock2(0, "Tobo FX Rack: SEQS " .. what, -1) end
    local vis = visible(track, d, s, P)
    if not s.fx then s.fx = (vis[1] and vis[1].row == 0 and vis[2] or vis[1] or E[10]).row end
    if not s.D[0] then

      H.text(X, A.is_copy(d) and "waiting for SEQS ..." or "The pattern shows and is drawn here with the fixed copy. The original's parameters:", 3, GREY, y + 12)
      local i = 0
      for _, e in ipairs(E) do if e.on then
        local bx, by = X + (i % 6) * 67, y + 26 + (i // 6) * 16
        local p = P[e.on] or (e.row == 13 and 22)
        local on = A.nat(track, d, p) > 0.5
        if btn(bx, by, 64, e.n, on, 12) then set(p, on and 0 or 1, e.n .. (on and " off" or " on")); s.fx = e.row end
        i = i + 1
      end end
      s.fx = 4; s.ed = 0
      right(track, d, s, P, x + lw + 6, y)
      drag_step(d); U.draw_menu(track, d)
      return
    end
    local D, b = s.D, s.b
    local step = b and r.gmem_read(b + 15) == 1 and rd(r.gmem_read(b + 10)) or -1

    local ty, tx = y + 4, X
    local mode = rd(D[672])
    if btn(tx, ty, 32, MODE[mode] or "?", false) then edit(s, { [672] = mode == 0 and 2 or mode == 2 and 1 or 0 }, "runs with " .. (mode == 0 and "nothing (free)" or mode == 2 and "MIDI" or "the project")) end
    local pt = rd(A.nat(track, d, P["Current pattern"]))
    tx = tx + 37
    if btn(tx, ty, 11, "<", false) then set(P["Current pattern"], (pt - 1) % 64, "pattern " .. (pt - 1) % 64) end
    numbox(d, tx + 12, ty, 42, "PATT " .. pt, pt, 6, 0, 63, function(v) r.TrackFX_SetParam(track, d.fx, P["Current pattern"], v) end, function() r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: SEQS pattern", 2) end)
    if (D[880 + pt] or 0) ~= 0 then A.rect(tx + 14, ty + 9.4, tx + 52, ty + 10.4, ORANGE) end
    if btn(tx + 55, ty, 11, ">", false) then set(P["Current pattern"], (pt + 1) % 64, "pattern " .. (pt + 1) % 64) end
    tx = tx + 70
    if btn(tx, ty, 26, "Copy", false) then command(s, 1, "pattern copied"); M.msg = { r.time_precise(), "pattern " .. pt .. " copied" } end
    if btn(tx + 28, ty, 28, "Paste", false) then command(s, 2, "pattern pasted") end
    if btn(tx + 58, ty, 30, "Clear", false) then command(s, 3, "pattern cleared"); s.sel = nil end
    tx = tx + 93
    local lp = rd(D[674])
    numbox(d, tx, ty, 40, "STEPS " .. lp, lp, 6, 2, 32, function(v) edit(s, { [674] = v }) end, function() s.pend = "steps in the loop" end)
    local sp = s.speed
    local st = sp > 0 and "1/" .. sp * 4 or (math.abs(sp) + 2) % 4 == 0 and (math.abs(sp) + 2) // 4 .. "/1" or (math.abs(sp) + 2) .. "/4"
    numbox(d, tx + 43, ty, 44, "STEP " .. st, sp, 8, -6, 16, function(v) r.TrackFX_SetParam(track, d.fx, P["Current speed"], v) end, function() r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: SEQS speed", 2) end)
    local sw = rd(A.nat(track, d, P["Shuffle amount"]))
    numbox(d, tx + 90, ty, 44, "SWING " .. sw, sw, 3, -50, 50, function(v) r.TrackFX_SetParam(track, d.fx, P["Shuffle amount"], v) end, function() r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: SEQS swing", 2) end)
    tx = tx + 138
    if btn(tx, ty, X + LW + 32 * CW - tx, "+ Effect", false) then
      local it = {}
      for i, e in ipairs(E) do it[i] = { i, e.n } end
      H.open_list("sqse", tx, ty, 62, 11, 74, it, -1, function(k)
        local e = E[k]
        if e.on and A.nat(track, d, P[e.on]) < 0.5 then set(P[e.on], 1, e.n .. " on") end
        s.fx = e.row; s.show = e.row
      end)
    end

    local gx, sy, sh = X + LW, y + 17, 6
    A.rect(gx, sy, gx + 32 * CW, sy + sh, H.WHITE)
    if b then
      for i = 0, 255 do


        local v = r.gmem_read(b + 2048 + i)
        v = v > 0.0159 and math.min(1, 1 + math.log(v, 10) / 1.8) or 0
        if v > 0 then local q = gx + i * CW / 8; A.rect(q, sy + sh * (1 - v), q + CW / 8, sy + sh, i // 8 == step and ORANGE or 0xa9b8c6) end
      end
    end
    beside(X + 2, sy, 9, "IN", GREY)

    for i = 0, 31, 4 do H.text(gx + i * CW + 1.5, tostring(i + 1), 3, step >= i and step < i + 4 and H.INK or GREY, y + 26.5) end
    if step >= 0 then A.rect(gx + step * CW, sy + sh, gx + (step + 1) * CW, sy + sh + 1, ORANGE) end


    local ry, N = y + 31, 5
    local my, iy = ry + N * RH + 3, y + 111
    if s.show then for i, e in ipairs(vis) do if e.row == s.show then s.show = nil; if i <= s.top then s.top = i - 1 elseif i > s.top + N then s.top = i - N end end end end
    s.top = math.max(0, math.min(s.top, #vis - N))
    if #vis > N then
      if btn(X + 14, sy, 20, "up", false, 9) then s.top = math.max(0, s.top - 1) end
      if btn(X + 36, sy, 28, "down", false, 9) then s.top = math.min(#vis - N, s.top + 1) end
    end
    M.geo.ry, M.geo.vis, M.geo.top, M.geo.my, M.geo.iy = ry, vis, s.top, my, iy
    for i = 1, N do local e = vis[s.top + i]; if e then draw_row(track, d, s, P, e, X, ry + (i - 1) * RH, step) end end
    if #vis == 0 then H.text(gx + 6, "+ Effect adds a row; then draw over the steps", 3, GREY, ry + 20) end
    draw_mod(d, s, 0, X, my, 10, step); draw_mod(d, s, 1, X, my + 12, 10, step)
    if lp < 32 then local q, w = A.px(gx + lp * CW, sy); local v, z = A.px(gx + 32 * CW, my + 21); r.ImGui_DrawList_AddRectFilled(H.dl(), q, w, v, z, 0xf0f2f4b0) end

    local e = s.sel and BYROW[s.sel.row]
    local v = e and D[e.row * 32 + s.sel.i] or 0
    if v ~= 0 then
      local a, i = e.row * 32, s.sel.i
      local j, av = end_of(D, a, i), math.abs(v)
      beside(X + 2, iy, 11, i == j and ("%s, step %d"):format(e.n, i + 1) or ("%s, step %d - %d"):format(e.n, i + 1, j + 1), H.INK)
      local q = X + 128
      local mx = max_of(e, s)
      if mx > 1 then
        numbox(d, q, iy, 60, (e.val or "value"):upper() .. " " .. vtext(e, s, av % 32), av % 32, 7, 1, mx, function(n) s.lastv[e.row] = n; setblock(s, a, i, j, n, av // 32) end, function() s.pend = e.n .. " value" end)
        q = q + 64
      end
      local c = 16 - av // 32
      numbox(d, q, iy, 64, ("CHANCE %d %%"):format(rd(c * 6.25)), c, 5, 1, 16, function(n) setblock(s, a, i, j, av % 32, 16 - n) end, function() s.pend = e.n .. " chance" end)
      if btn(q + 68, iy, 34, "Delete", false) then setblock(s, a, i, j, 0, 0, e.n .. " block gone"); s.sel = nil end
    else
      local msg = M.msg and r.time_precise() - M.msg[1] < 2 and M.msg[2]
      beside(X + 2, iy, 11, msg or "Drag over steps: a block. Right click: gone. Right click a name: more.", GREY)
    end
    if btn(X + LW + 32 * CW - 40, iy, 40, s.retrig and "Retrig" or "Legato", s.retrig) then s.retrig = not s.retrig end
    right(track, d, s, P, x + lw + 6, y)
    drag_step(d)
    U.draw_menu(track, d)
  end
  return M
end
