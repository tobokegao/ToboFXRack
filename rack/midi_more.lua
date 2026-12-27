-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)




local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = { { "MIDI Velocity Control", "vlc", 372 }, { "MIDI CC Mapper", "ccm", 332 }, { "MIDI Note Repeater", "nrp", 270 }, { "MIDI Snap To Key", "ksn", 398 },
    { "MIDI Tool v2", "mt2", 566 }, { "Euclidean Sequencer Live", "euc", 400 } }
  function M.kind(name) for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end
  function M.refuse() return false end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope() return false end
  local GREY, BLUE, ORANGE, PALE, GRID = 0x56636f, 0x2f7fd6, 0xe0892f, 0xcfe0f3, 0xdfe5ea
  local fl = math.floor
  local function rd(v) return fl(v + 0.5) end
  local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
  local P_, U_
  local function parts() if not P_ then for _, m in ipairs(S.mods) do if m.PARTS then P_ = m.PARTS end end end return P_ end
  local function u2() if not U_ then for _, m in ipairs(S.mods) do if m.svf_db and m.pick then U_ = m end end end return U_ end
  local function z() return H.u(10000) / 10000 end
  local NOTE = { [0] = "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
  local function nname(n) n = rd(n); return NOTE[n % 12] .. (n // 12 - 1) end
  M.nname = nname

  local ST = {}
  M.ST = ST

  local function box(track, d)
    local s = ST[d.guid]; if not s then s = { t = 0 }; ST[d.guid] = s end
    if not parts().is_copy(d) then s.b = nil; return s end
    local now, ti = r.time_precise(), rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
    local function mine(b) local hb = r.gmem_read(b); return hb > 0 and now - hb < 1.5 and rd(r.gmem_read(b + 1)) == ti and rd(r.gmem_read(b + 2)) == d.fx end
    if s.b and not mine(s.b) then s.b = nil end
    if not s.b and now - s.t > 0.1 then s.t = now; for i = 0, 63 do local b = 31926000 + i * 1024; if mine(b) then s.b = b; break end end end
    return s
  end


  local G
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if G and (moved or not has[G.guid]) then G = nil end end
  local function press(x, y, w, h) if H.mouse.pressed and not G and not H.busy() and H.hit_rect(x, y, w, h) then H.mouse.pressed = false; return true end end
  local function btn(x, y, w, s, on) H.box(x, y, w, 12, on and H.ONC or H.WHITE); H.label_box(x, y, w, 12, s, 3, H.INK); return press(x, y, w, 12) end
  local function get(track, d, p) return (r.TrackFX_GetParam(track, d.fx, p)) end
  local function set(track, d, p, v, what) r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, p, v); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what, -1) end
  local function sw(track, d, p, label, x, y, w, what)
    local on = get(track, d, p) > 0.5
    if btn(x, y, w, label, on) then set(track, d, p, on and 0 or 1, (what or label:lower()) .. (on and " off" or " on")) end
  end
  local function choose(d, x, y, w, id, text, items, v, pick, lw)
    H.box(x, y, w, 12, H.WHITE); H.label_box(x, y, w - 8, 12, text, 3, H.INK)
    local ax, ay = parts().px(x + w - 8, y + 4.5)
    r.ImGui_DrawList_AddTriangleFilled(H.dl(), ax, ay, ax + H.u(5), ay, ax + H.u(2.5), ay + H.u(3), H.col(H.INK))
    if press(x, y, w, 12) then H.open_list(d.st .. id, x, y, w, 12, lw or w, items, v, pick) end
  end
  local function kn(track, d, p, label, cx, cy, s, kr) parts().knob(track, d, p, label, cx, cy, s, kr) end
  local function int(track, d, p) return tostring(rd(get(track, d, p))) end
  local function channels(first) local t = { { 0, first } }; for i = 1, 16 do t[#t + 1] = { i, "Ch " .. i } end return t end
  local ANY, KEEP = channels("Any channel"), channels("Same channel")


  local BLACK = { [1] = true, [3] = true, [6] = true, [8] = true, [10] = true }
  local WX, nw = {}, 0
  for n = 0, 127 do if not BLACK[n % 12] then WX[n] = nw; nw = nw + 1 end end
  local function strip(s, x, y, w, h, lo, hi)
    local A, kw, bw, bl = parts()
    x, kw, bw, bl = A.keys_at(x, w, nw); w = kw * nw
    s.keys = { x, y, kw, bw, bl, h }
    A.rect(x, y, x + w, y + h, H.WHITE)
    local function edge(n) return WX[n] and WX[n] * kw or (WX[n - 1] + 1) * kw - bl end
    if lo > 0 then A.rect(x, y, x + edge(lo), y + h, 0xd3dae0) end
    if hi < 127 then A.rect(x + edge(hi + 1), y, x + w, y + h, 0xd3dae0) end
    local i_, o_ = {}, {}
    if s.b then for n = 0, 127 do if r.gmem_read(s.b + 16 + n) > 0 then i_[n] = true end; if r.gmem_read(s.b + 144 + n) > 0 then o_[n] = true end end end
    s.held, s.out = i_, o_
    for n, i in pairs(WX) do
      if i_[n] then A.rect(x + i * kw, y, x + (i + 1) * kw, y + h, 0x9cc3ec) end
      if o_[n] then A.rect(x + i * kw, y + h * 0.5, x + (i + 1) * kw, y + h, ORANGE) end
      if n % 12 == 0 then A.line(x + i * kw, y, x + i * kw, y + h, 0x8a97a3) end
    end
    for n = 1, 126 do if BLACK[n % 12] then
      local bx = x + (WX[n - 1] + 1) * kw - bl
      A.rect(bx, y, bx + bw, y + h * 0.6, o_[n] and ORANGE or i_[n] and BLUE or 0x7a8794)
    end end
  end


  local function plot(s, x, y, w, f, live)
    local A = parts()
    A.rect(x, y, x + w, y + w, H.WHITE)
    for i = 1, 3 do A.line(x + w * i / 4, y, x + w * i / 4, y + w, GRID); A.line(x, y + w * i / 4, x + w, y + w * i / 4, GRID) end
    local seg = {}
    for i = 0, 127 do
      local v = f(i)
      if v then seg[#seg + 1] = x + w * i / 127; seg[#seg + 1] = y + w * (1 - clamp(v, 0, 127) / 127)
      else if #seg > 3 then A.curve(seg, BLUE, 1.6 * H.LNp()) end; seg = {} end
    end
    if #seg > 3 then A.curve(seg, BLUE, 1.6 * H.LNp()) end
    if not s.b then return end
    if live then
      local a, b = r.gmem_read(s.b + 8), r.gmem_read(s.b + 9)
      if a >= 0 then
        A.line(x + w * a / 127, y, x + w * a / 127, y + w, ORANGE); A.line(x, y + w * (1 - b / 127), x + w, y + w * (1 - b / 127), ORANGE)
        H.text(x + w - 3, ("%.0f to %.0f"):format(a, b), 3, H.INK, y + w - 6, "r")
      end
      return
    end
    local at, c = rd(r.gmem_read(s.b + 272)), 0
    for k = 24, 1, -1 do
      local e = s.b + 273 + ((at - k) % 64) * 4
      local v, o = r.gmem_read(e + 1), r.gmem_read(e + 3)
      if v > 0 then
        c = c + 1
        local a, b = A.px(x + w * v / 127, y + w * (1 - o / 127))
        r.ImGui_DrawList_AddCircleFilled(H.dl(), a, b, H.u(k == 1 and 3 or 2), H.col(k == 1 and ORANGE or k < 9 and 0xeeb980 or 0xf5dcc0), 0)
      end
    end
    s.dots = c
  end
  local function hint(d, x, y, t) if not parts().is_copy(d) then H.text(x, t, 3, GREY, y, "c") end end


  function M.vel_curve(mul, add, lo, hi) return function(v) if v == 0 then v = 1 end; local o = v * mul + add; o = o < lo and lo or o > hi and hi or o; return o < 0 and math.ceil(o) or fl(o) end end
  local function draw_vlc(track, d, x0, y)
    local s = box(track, d)
    local g = function(p) return get(track, d, p) end
    H.cell(x0 + 8, y, 118, 126)
    plot(s, x0 + 14, y + 10, 106, M.vel_curve(g(0), g(1), math.max(0, g(2)), math.min(127, g(3))))
    hint(d, x0 + 80, y + 108, "live in the fixed copy")
    local x = x0 + 132; H.cell(x, y, 232, 126)
    local L = { { "MULTIPLY", ("x %.1f"):format(g(0)) }, { "ADD", ("%+.0f"):format(g(1)) }, { "MIN", int(track, d, 2) }, { "MAX", int(track, d, 3) } }
    for i, e in ipairs(L) do kn(track, d, i - 1, e[1], x + 29 + (i - 1) * 58, y + 29, e[2]) end
    kn(track, d, 4, "LOWEST KEY", x + 58, y + 76.5, nname(g(4))); kn(track, d, 5, "HIGHEST KEY", x + 174, y + 76.5, nname(g(5)))
    strip(s, x + 6, y + 103, 220, 15, rd(g(4)), rd(g(5)))
  end


  local CN = { [0] = "Bank", "Mod wheel", "Breath", [4] = "Foot", [5] = "Porta time", [6] = "Data", [7] = "Volume", [8] = "Balance", [10] = "Pan", [11] = "Expression", [64] = "Sustain", [65] = "Portamento",
    [66] = "Sostenuto", [67] = "Soft pedal", [68] = "Legato", [71] = "Resonance", [72] = "Release", [73] = "Attack", [74] = "Brightness", [75] = "Decay", [91] = "Reverb", [92] = "Tremolo", [93] = "Chorus", [94] = "Detune", [95] = "Phaser" }
  local function cname(i) return CN[i] and i .. " " .. CN[i] or "CC " .. i end
  local CCL = {}
  for g = 0, 7 do CCL[g + 1] = { ("CC %d - %d"):format(g * 16, g * 16 + 15) }; for i = g * 16, g * 16 + 15 do table.insert(CCL[g + 1], { i, cname(i) }) end end
  local function draw_ccm(track, d, x0, y)
    local s, copy = box(track, d), parts().is_copy(d)
    local lo, hi, scale = get(track, d, 2), get(track, d, 3), copy and get(track, d, 5) > 0.5
    H.cell(x0 + 8, y, 118, 126)
    plot(s, x0 + 14, y + 10, 106, function(v) return scale and lo + (hi - lo) * v / 127 or math.min(math.max(v, lo), hi) end, true)
    hint(d, x0 + 80, y + 108, "live in the fixed copy")
    local x = x0 + 132; H.cell(x, y, 192, 126)
    H.text(x + 28, "FROM", 3, H.INK, y + 14.5, "r"); H.text(x + 28, "TO", 3, H.INK, y + 35, "r")
    u2().pick(track, d, 0, x + 34, y + 8.5, copy and 92 or 150, cname(rd(get(track, d, 0))), CCL, "from")
    u2().pick(track, d, 1, x + 34, y + 29, copy and 92 or 150, cname(rd(get(track, d, 1))), CCL, "to")
    kn(track, d, 2, "LOW", x + (copy and 40 or 48), y + 74.5, int(track, d, 2), 11); kn(track, d, 3, "HIGH", x + (copy and 100 or 144), y + 74.5, int(track, d, 3), 11)
    if copy then
      if btn(x + 134, y + 60, 52, "Clamp", not scale) then set(track, d, 5, 0, "clamp") end
      if btn(x + 134, y + 76, 52, "Scale", scale) then set(track, d, 5, 1, "scale") end
      local c = rd(get(track, d, 6)); choose(d, x + 134, y + 8.5, 52, "ch", c == 0 and "Any ch" or "Ch " .. c, ANY, c, function(k) set(track, d, 6, k, "channel") end, 62)
    end
    sw(track, d, 4, "Keep the original CC", x + (copy and 34 or 8), y + 105.5, copy and 104 or 176, "source too")
  end


  local SZ = { { 2, "1/2" }, { 1, "1/4" }, { 0.5, "1/8" }, { 1 / 3, "1/8 T" }, { 0.25, "1/16" }, { 1 / 6, "1/16 T" }, { 0.125, "1/32" } }
  local function draw_nrp(track, d, x0, y)
    local s, copy = box(track, d), parts().is_copy(d)
    local x, v = x0 + 8, get(track, d, 0)
    H.cell(x, y, 254, 126)
    local nm; for _, e in ipairs(SZ) do if math.abs(e[1] - v) < 0.002 then nm = e[2] end end
    kn(track, d, 0, "SIZE", x + 34, y + 49, nm or ("%.2f beats"):format(v), 11)
    if copy then kn(track, d, 1, "GATE", x + 88, y + 49, ("%.0f %%"):format(get(track, d, 1)), 11) else H.text(x + 88, "gate 50 %", 3, GREY, y + 49, "c") end
    for i, e in ipairs(SZ) do if btn(x + 128 + ((i - 1) % 3) * 40, y + 13 + ((i - 1) // 3) * 16, 37, e[2], math.abs(e[1] - v) < 0.002) then set(track, d, 0, e[1], "size " .. e[2]) end end
    if copy then
      local g = get(track, d, 2) > 0.5
      if btn(x + 128, y + 69, 57, "From the key", not g) then set(track, d, 2, 0, "from the key") end
      if btn(x + 188, y + 69, 57, "On the grid", g) then set(track, d, 2, 1, "on the grid") end
    else H.text(x + 187, "hold a key: it repeats", 3, GREY, y + 77, "c") end
    strip(s, x + 6, y + 95, 242, 18, 0, 127)
  end


  local SC = { { "Chromatic", 4095 }, { "Major", { 0, 2, 4, 5, 7, 9, 11 } }, { "Natural minor", { 0, 2, 3, 5, 7, 8, 10 } }, { "Harmonic minor", { 0, 2, 3, 5, 7, 8, 11 } }, { "Melodic minor", { 0, 2, 3, 5, 7, 9, 11 } },
    { "Dorian", { 0, 2, 3, 5, 7, 9, 10 } }, { "Phrygian", { 0, 1, 3, 5, 7, 8, 10 } }, { "Lydian", { 0, 2, 4, 6, 7, 9, 11 } }, { "Mixolydian", { 0, 2, 4, 5, 7, 9, 10 } }, { "Locrian", { 0, 1, 3, 5, 6, 8, 10 } },
    { "Pentatonic major", { 0, 2, 4, 7, 9 } }, { "Pentatonic minor", { 0, 3, 5, 7, 10 } }, { "Whole tone", { 0, 2, 4, 6, 8, 10 } }, { "Major chord", { 0, 4, 7 } }, { "Minor chord", { 0, 3, 7 } } }
  local SITEMS = { { 0, "Scale file" } }
  for i, e in ipairs(SC) do if type(e[2]) == "table" then local m = 0; for _, k in ipairs(e[2]) do m = m | 1 << k end; e[2] = m end; SITEMS[i + 1] = { e[2], e[1] } end
  M.SC = SC
  local ROOTS = {}; for i = 0, 11 do ROOTS[i + 1] = { i, NOTE[i] } end
  local function draw_ksn(track, d, x0, y)
    local s, copy = box(track, d), parts().is_copy(d)
    local A = parts()
    local root, own = rd(get(track, d, 3)), copy and rd(get(track, d, 8)) or 0
    local mask = own > 0 and own or copy and s.b and rd(r.gmem_read(s.b + 10)) or nil
    local x = x0 + 8; H.cell(x, y, 226, 126)
    choose(d, x + 6, y + 6, 40, "root", NOTE[root], ROOTS, root, function(k) set(track, d, 3, k, "root " .. NOTE[k]) end)
    local _, file = r.TrackFX_GetFormattedParamValue(track, d.fx, 4, ""); file = (file or ""):gsub("%.txt$", ""):gsub("^.*/", "")
    local nm; for _, e in ipairs(SC) do if e[2] == own then nm = e[1] end end
    if copy then choose(d, x + 50, y + 6, 92, "scale", own == 0 and "File: " .. file or nm or "Own scale", SITEMS, own, function(k, t) set(track, d, 8, k, "scale " .. t) end, 82)
    else H.text(x + 54, "scale file: " .. file, 3, H.INK, y + 12) end
    sw(track, d, 6, "On", x + 192, y + 6, 28)

    local kx, ky, kw, kh = x + 6, y + 24, 214 / 7, 58
    local WK, hit = { 0, 2, 4, 5, 7, 9, 11 }, nil
    local function lit(k) return mask and mask & (1 << ((k - root) % 12)) ~= 0 end
    local function on_now(k) for n = k, 127, 12 do if s.out and s.out[n] then return true end end end
    local mx, my = H.mouse.x / z(), H.mouse.y / z()
    for i, k in ipairs(WK) do
      local a = kx + (i - 1) * kw
      A.rect(a + 0.6, ky, a + kw - 0.6, ky + kh, on_now(k) and ORANGE or lit(k) and (k == root and 0x6fa8e4 or PALE) or H.WHITE)
      H.text(a + kw / 2, NOTE[k], 3, H.INK, ky + kh - 7, "c")
      if mx >= a and mx < a + kw then hit = k end
    end
    for i, k in ipairs({ 1, 3, false, 6, 8, 10 }) do if k then
      local a = kx + i * kw - kw * 0.3
      A.rect(a, ky, a + kw * 0.6, ky + kh * 0.6, on_now(k) and ORANGE or lit(k) and BLUE or 0x56636f)
      if mx >= a and mx < a + kw * 0.6 and my < ky + kh * 0.6 then hit = k end
    end end
    s.oct = { kx, ky, kw, kh }
    if copy and mask and hit and press(kx, ky, 214, kh) then
      local m = mask ~ (1 << ((hit - root) % 12))
      if m > 0 then set(track, d, 8, m, "scale " .. NOTE[hit] .. (m > mask and " in" or " out")) end
    end
    strip(s, x + 6, y + 90, 214, 15, rd(get(track, d, 1)), rd(get(track, d, 2)))
    H.text(x + 113, copy and "press a key above: in or out of the scale" or "the fixed copy shows the scale and the notes", 3, copy and H.INK or GREY, y + 116, "c")
    x = x0 + 240; H.cell(x, y, 150, 126)
    local m = get(track, d, 5) > 0.5
    if btn(x + 8, y + 13.5, 65, "Move", m) then set(track, d, 5, 1, "moves") end
    if btn(x + 77, y + 13.5, 65, "Leave out", not m) then set(track, d, 5, 0, "leaves out") end
    kn(track, d, 1, "LOWEST KEY", x + 40, y + 64, nname(get(track, d, 1)), 11); kn(track, d, 2, "HIGHEST KEY", x + 110, y + 64, nname(get(track, d, 2)), 11)
    local any, c = copy and get(track, d, 7) > 0.5, rd(get(track, d, 0))
    local items = {}; if copy then items[1] = { -1, "Any channel" } end; for i = 0, 15 do items[#items + 1] = { i, "Ch " .. i + 1 } end
    choose(d, x + 38, y + 100, 74, "ch", any and "Any channel" or "Channel " .. c + 1, items, any and -1 or c, function(k)
      r.Undo_BeginBlock2(0); if copy then r.TrackFX_SetParam(track, d.fx, 7, k < 0 and 1 or 0) end; if k >= 0 then r.TrackFX_SetParam(track, d.fx, 0, k) end
      r.Undo_EndBlock2(0, "Tobo FX Rack: Snap To Key channel", -1) end)
  end


  local ROUTE = { { 0, "Same channel" }, { 1, "To the output" }, { 2, "Both" } }
  local function draw_mt2(track, d, x0, y)
    local s = box(track, d)
    local g = function(p) return get(track, d, p) end
    H.cell(x0 + 8, y, 118, 126)
    local a, b, ig, sc, o1, o2 = g(3), g(4), g(5) > 0.5, g(6) / 100, g(8), g(9)
    plot(s, x0 + 14, y + 10, 106, function(v) if ig and (v < a or v > b) then return nil end; return clamp(fl(clamp(v, a, b) * sc), o1, o2) end)
    hint(d, x0 + 80, y + 108, "live in the fixed copy")
    local x = x0 + 132; H.cell(x, y, 176, 126); H.text(x + 8, "VELOCITY", 3, H.INK, y + 9)
    kn(track, d, 3, "IN MIN", x + 30, y + 38, int(track, d, 3)); kn(track, d, 4, "IN MAX", x + 88, y + 38, int(track, d, 4)); kn(track, d, 6, "SCALE", x + 146, y + 38, ("%.0f %%"):format(g(6)))
    kn(track, d, 8, "OUT MIN", x + 30, y + 82, int(track, d, 8)); kn(track, d, 9, "OUT MAX", x + 88, y + 82, int(track, d, 9)); kn(track, d, 7, "RANDOM", x + 146, y + 82, ("%.0f %%"):format(g(7)))
    if btn(x + 8, y + 107, 78, "Clamp to input", not ig) then set(track, d, 5, 0, "input velocity pulled in") end
    if btn(x + 90, y + 107, 78, "Skip outside", ig) then set(track, d, 5, 1, "input velocity as a filter") end
    x = x0 + 314; H.cell(x, y, 244, 126); H.text(x + 8, "KEYS", 3, H.INK, y + 9)
    kn(track, d, 1, "LOWEST KEY", x + 32, y + 38, nname(g(1))); kn(track, d, 2, "HIGHEST KEY", x + 92, y + 38, nname(g(2)))
    kn(track, d, 10, "TRANSPOSE", x + 152, y + 38, ("%+.0f st"):format(g(10))); kn(track, d, 11, "RANDOM BEND", x + 212, y + 38, ("%.0f %%"):format(g(11)))
    local function ch(p, x1, w, first, items, what) local c = rd(g(p)); choose(d, x1, y + 66, w, "c" .. p, c == 0 and first or "Channel " .. c, items, c, function(k) set(track, d, p, k, what) end) end
    H.text(x + 6, "IN", 3, H.INK, y + 72); ch(0, x + 18, 66, "Any channel", ANY, "input channel")
    H.text(x + 92, "OUT", 3, H.INK, y + 72); ch(13, x + 110, 66, "Same channel", KEEP, "output channel")
    sw(track, d, 12, "Bend reset", x + 184, y + 66, 54, "bend reset")
    H.text(x + 6, "CONTROLLERS", 3, H.INK, y + 89)
    local c = rd(g(14)); choose(d, x + 62, y + 83, 74, "ctl", ROUTE[c + 1][2], ROUTE, c, function(k) set(track, d, 14, k, "controllers") end)
    strip(s, x + 6, y + 104, 232, 15, rd(g(1)), rd(g(2)))
  end


  local RATE = { [0.25] = "1/16", [0.5] = "1/8", [1] = "1/4", [2] = "1/2", [4] = "1/1", [8] = "2 bars" }

  function M.euclid(n, p, rot)
    n = clamp(n, 2, 32); p = clamp(p, 1, n)
    local L, R_ = {}, {}
    for i = 1, p do L[i] = { 1 } end; for i = 1, n - p do R_[i] = { 0 } end
    while #R_ > 1 or #R_ == 1 and #L > 0 and #L[1] == 1 and n > p do
      local k, a, b = math.min(#L, #R_), {}, {}
      for i = 1, k do local q = { table.unpack(L[i]) }; for _, v in ipairs(R_[i]) do q[#q + 1] = v end; a[i] = q end
      for i = k + 1, #L do b[#b + 1] = L[i] end; for i = k + 1, #R_ do b[#b + 1] = R_[i] end
      L, R_ = a, b
      if #R_ <= 1 then break end
    end
    local t = {}; for _, q in ipairs(L) do for _, v in ipairs(q) do t[#t + 1] = v end end; for _, q in ipairs(R_) do for _, v in ipairs(q) do t[#t + 1] = v end end
    local o = {}; for i = 1, n do o[i] = t[(i - 1 + rot) % n + 1] end
    return o
  end
  local function draw_euc(track, d, x0, y)
    local s, copy = box(track, d), parts().is_copy(d)
    local A = parts()
    local g = function(p) return get(track, d, p) end

    local n, now, st = clamp(rd(g(9)), 2, 32), -1, nil
    if s.b then
      now, n = rd(r.gmem_read(s.b + 540)), clamp(rd(r.gmem_read(s.b + 541)), 2, 32); st = {}
      for i = 1, n do st[i] = r.gmem_read(s.b + 543 + i) end
    else st = M.euclid(n, rd(g(10)), rd(g(11))) end
    local x = x0 + 8; H.cell(x, y, 126, 126)
    local cx, cy, R1 = x + 63, y + 63, 51
    s.steps = {}
    local mx, my = H.mouse.x / z(), H.mouse.y / z()
    local rr = clamp(math.pi * R1 / n * 0.8, 3, 7)
    for i = 1, n do
      local a = 2 * math.pi * (i - 1) / n
      local px, py = cx + R1 * math.sin(a), cy - R1 * math.cos(a)
      s.steps[i] = { px, py, st[i] }
      local qx, qy = A.px(px, py)
      r.ImGui_DrawList_AddCircleFilled(H.dl(), qx, qy, H.u(rr), H.col(now == i - 1 and ORANGE or st[i] > 0.5 and BLUE or H.WHITE), 0)
      r.ImGui_DrawList_AddCircle(H.dl(), qx, qy, H.u(rr), H.col(now == i - 1 and st[i] > 0.5 and H.INK or 0x9aa7b3), 0, H.LNp())
      if copy and (mx - px) ^ 2 + (my - py) ^ 2 < (rr + 1) ^ 2 and press(px - rr - 1, py - rr - 1, 2 * rr + 2, 2 * rr + 2) then
        local p, bit = i <= 16 and 14 or 15, 1 << ((i - 1) % 16)
        set(track, d, p, rd(g(p)) ~ bit, "step " .. i)
      end
    end
    H.text(cx, rd(g(10)) .. " of " .. n, 3, H.INK, cy - 6, "c"); H.text(cx, copy and "press a step" or "", 3, H.INK, cy + 6, "c")
    x = x0 + 140; H.cell(x, y, 252, 126)
    local rt = g(6)
    local L = { { 9, "STEPS", int(track, d, 9) }, { 10, "EVENTS", int(track, d, 10) }, { 11, "TURN", int(track, d, 11) }, { 6, "RATE", RATE[rt] or ("%.2f beats"):format(rt) }, { 7, "RATE x", ("x %.1f"):format(g(7)) },
      { 1, "NOTE", nname(g(1)) }, { 2, "PITCH", ("%+.0f st"):format(g(2)) }, { 3, "VELOCITY", int(track, d, 3) }, { 4, "CHANCE", ("%.0f %%"):format(g(4)) }, copy and { 13, "GATE", ("%.0f %%"):format(g(13)) } or nil }
    for i, e in ipairs(L) do local m = (i - 1) // 5 == (#L - 1) // 5 and (#L - 1) % 5 + 1 or 5; kn(track, d, e[1], e[2], x + 252 * ((i - 1) % 5 + 0.5) / m, y + 30 + ((i - 1) // 5) * 50, e[3]) end
    local run = g(8) < 0.5
    if btn(x + 8, y + 107, 40, run and "Play" or "Stopped", run) then set(track, d, 8, run and 1 or 0, run and "stop" or "play") end
    if copy then
      local p = g(12) > 0.5
      if btn(x + 54, y + 107, 68, "With the project", p) then set(track, d, 12, 1, "with the project") end
      if btn(x + 125, y + 107, 34, "Free", not p) then set(track, d, 12, 0, "free") end
    else H.text(x + 54, "its Pitch leaves notes on: Fixed copy", 3, ORANGE, y + 113) end
    local c, items = rd(g(0)), {}; for i = 0, 15 do items[i + 1] = { i, "Ch " .. i + 1 } end
    choose(d, x + 194, y + 107, 50, "ch", "Ch " .. c + 1, items, c, function(k) set(track, d, 0, k, "channel " .. k + 1) end)
  end

  local DRAW = { vlc = draw_vlc, ccm = draw_ccm, nrp = draw_nrp, ksn = draw_ksn, mt2 = draw_mt2, euc = draw_euc }
  function M.draw(track, d, x0)
    if H.list_open() then H.mouse.pressed = false; H.mouse.rpressed = false end
    box(track, d).x0 = x0
    DRAW[d.st](track, d, x0, H.M + 22)
    if d.st == "ccm" then u2().draw_menu(track, d) end
  end
  return M
end
