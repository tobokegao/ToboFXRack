-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)




local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = { { "Loudness Meter Peak/RMS/LUFS", "lud", 452 }, { "General Dynamics", "gdy", 440 }, { "Spectral Hold", "shl", 548 }, { "Phase Rotator", "phr", 326 }, { "FFT Peak-Following Filter", "pkf", 426 } }
  function M.kind(name) name = name:gsub("^JS: ", ""):gsub(" %(rack%)$", ""):gsub(" %(Cockos%)$", ""); for _, k in ipairs(M.KINDS) do if name == k[1] then return k[2] end end end
  function M.refuse() return false end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope() return false end
  M.tools5 = true
  local GREY, GRID, BLUE, PALE, ORANGE, GREEN = 0x56636f, 0xdfe5ea, 0x2f7fd6, 0xcfe0f3, 0xe0892f, 0x1fa07a
  local exp, ln = math.exp, math.log
  local function rd(v) return math.floor(v + 0.5) end
  local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
  local function dB(v) return 20 * math.log(math.max(v, 1e-9), 10) end
  local P_
  local function parts() if not P_ then for _, m in ipairs(S.mods) do if m.PARTS then P_ = m.PARTS end end end return P_ end
  local function z() return H.u(10000) / 10000 end

  local ST, G = {}, nil
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if G and (moved or not has[G.guid]) then G = nil end end
  M.ST = ST
  local function box(track, d)
    local s = ST[d.guid]; if not s then s = { t = 0 }; ST[d.guid] = s end
    if not parts().is_copy(d) then s.b = nil; return s end
    local now, ti = r.time_precise(), rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
    local function mine(b) local hb = r.gmem_read(b); return hb > 0 and now - hb < 1.5 and rd(r.gmem_read(b + 1)) == ti and rd(r.gmem_read(b + 2)) == d.fx end
    if s.b and not mine(s.b) then s.b = nil end
    if not s.b and now - s.t > 0.1 then s.t = now; for i = 0, 31 do local b = 33075200 + i * 768; if mine(b) then s.b = b; break end end end
    return s
  end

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
  local function gain(v) return v <= -149.5 and "-inf" or ("%+.0f dB"):format(v) end
  local function hz(f) return f < 1000 and ("%.0f Hz"):format(f) or ("%.2f kHz"):format(f / 1000) end
  local function ms(v) return v < 10 and v ~= math.floor(v) and ("%.1f ms"):format(v) or ("%.0f ms"):format(v) end
  local function hint(d, x, y, t) if not parts().is_copy(d) then H.text(x, t, 3, GREY, y, "c") end end


  local function frame(x, y, w, h)
    local A = parts(); A.rect(x, y, x + w, y + h, H.WHITE)
    for _, f in ipairs({ 100, 1000, 10000 }) do local gx = x + w * ln(f / 20) / ln(1000); A.line(gx, y, gx, y + h, GRID) end
  end
  local function marks(x, y, w, h) for _, f in ipairs({ 100, 1000, 10000 }) do H.text(x + w * ln(f / 20) / ln(1000) + 2, f < 1000 and "100" or ("%.0fk"):format(f / 1000), 3, GREY, y + h - 5) end end
  local function bands(b, at, x, y, w, h, lo, hi, c, filled, g)
    local A, pts, top = parts(), {}, 0
    for i = 0, 95 do
      local f = clamp((dB(r.gmem_read(b + at + i) * (g or 1)) - lo) / (hi - lo), 0, 1); top = math.max(top, f)
      if filled then if f > 0 then A.rect(x + w * i / 96, y + h * (1 - f), x + w * (i + 1) / 96, y + h, c) end
      else pts[#pts + 1] = x + w * (i + 0.5) / 96; pts[#pts + 1] = y + h * (1 - f) end
    end
    if not filled and top > 0 then A.curve(pts, c, 1.5 * H.LNp()) end
    return top
  end


  local PEAK = { { 0, "Off" }, { 1, "True peak" }, { 2, "True peak clips" }, { 3, "Peak" }, { 4, "Peak clips" } }
  local function draw_lud(track, d, x0, y)
    local s, A = box(track, d), parts()
    local g = function(p) return get(track, d, p) end

    local v = { pk = g(16), rm = g(17), ri = g(18), m = g(19), s = g(20), i = g(21), lra = g(22) }
    s.v = v; s.H = s.H or {}
    local now, L = r.time_precise(), s.H
    if r.GetPlayState() & 1 == 1 then
      if s.pos and r.GetPlayPosition() < s.pos - 0.5 and g(10) > 0.5 then L = {}; s.H = L end
      s.pos = r.GetPlayPosition()
      s.now = (s.now or 0) + math.min(0.5, now - (s.last or now))
      if #L == 0 or s.now - L[#L][1] >= 0.1 then L[#L + 1] = { s.now, v.m, v.s }; while L[1][1] < s.now - 31 do table.remove(L, 1) end end
    end
    s.last = now

    local span = tonumber(r.GetExtState("tobo_fx_rack", "lud_span")) or 8; if span ~= 4 and span ~= 15 and span ~= 30 then span = 8 end
    s.span = span
    local function lu(q) return q <= -99.5 and "-inf" or ("%.1f"):format(q) end
    H.cell(x0 + 8, y, 136, 126)
    local x = x0 + 14
    H.text(x, "INTEGRATED", 3, H.INK, y + 11.5); H.text(x + 124, lu(v.i) .. " LUFS", 1, H.INK, y + 26, "r")
    for k, e in ipairs({ { "SHORT TERM", lu(v.s), "LUFS", BLUE }, { "MOMENTARY", lu(v.m), "LUFS", 0x8fb4de }, { "RANGE", ("%.1f"):format(v.lra), "LU" }, { rd(g(0)) == 1 or rd(g(0)) == 2, v.pk <= -149 and "-inf" or ("%.1f"):format(v.pk), "dB" }, { "RMS", lu(v.ri), "dB" } }) do
      local yy = y + 28.5 + k * 17
      if k == 4 then e[1] = (rd(g(0)) == 0) and "PEAK (OFF)" or e[1] and "TRUE PEAK" or "PEAK" end
      if e[4] then A.rect(x, yy - 3, x + 5, yy + 3, e[4]) end
      H.text(x + (e[4] and 9 or 0), e[1], 3, H.INK, yy); H.text(x + 100, e[2], 3, k == 4 and v.pk > -1 and 0xc8372d or H.INK, yy, "r"); H.text(x + 104, e[3], 3, GREY, yy)
    end
    x = x0 + 150; H.cell(x, y, 206, 126)
    local gx, gy, gw, gh = x + 6, y + 7, 178, 112
    A.rect(gx, gy, gx + gw, gy + gh, H.WHITE)
    local function yof(q) return gy + gh * clamp(-q / 48, 0, 1) end
    for q = -6, -42, -6 do A.line(gx, yof(q), gx + gw, yof(q), GRID); if q % 12 == 0 then H.text(gx + gw + 3, tostring(-q), 3, GREY, yof(q)) end end
    local seg = {}
    for i, e in ipairs(L) do

      local px = gx + gw * (1 - (s.now - e[1]) / span); local pe = L[i + 1] and gx + gw * (1 - (s.now - L[i + 1][1]) / span) or gx + gw
      if pe > gx then
        if e[2] > -48 then A.rect(math.max(gx, px), yof(e[2]), pe, gy + gh, PALE) end
        if e[3] > -48 then seg[#seg + 1] = math.max(gx, px); seg[#seg + 1] = yof(e[3]) end
      end
    end
    if #seg > 3 then A.curve(seg, BLUE, 1.7 * H.LNp()) end
    if v.i > -48 then A.line(gx, yof(v.i), gx + gw, yof(v.i), ORANGE, 1.5 * H.LNp()) end
    H.text(gx + 4, ("the last %d s"):format(span), 3, GREY, gy + gh - 6)
    x = x0 + 362; H.cell(x, y, 82, 126)
    H.text(x + 41, "PEAK", 3, H.INK, y + 11, "c")
    choose(d, x + 5, y + 18, 72, "pk", PEAK[rd(g(0)) + 1][2], PEAK, rd(g(0)), function(k) set(track, d, 0, k, "peak") end)
    sw(track, d, 11, "Measure mono", x + 5, y + 42, 72); sw(track, d, 10, "Reset on play", x + 5, y + 60, 72)
    choose(d, x + 5, y + 80, 72, "span", ("%d seconds"):format(span), { { 4, "4 seconds" }, { 8, "8 seconds" }, { 15, "15 seconds" }, { 30, "30 seconds" } }, span, function(k) r.SetExtState("tobo_fx_rack", "lud_span", tostring(k), true) end)
    if btn(x + 5, y + 104, 72, "Reset", false) then r.TrackFX_SetParam(track, d.fx, 15, 1); s.H = {} end
  end


  local DET = { { 0, "Main input" }, { 1, "Aux (3+4)" }, { 2, "Feedback" } }
  local N, LO = 250, -108
  local function lev(i) return LO - LO * i / (N - 1) end

  M.SHAPES = {
    { 1, "Flat", function(x) return x end },
    { 2, "Compress 2:1 over -24", function(x) return x < -24 and x or -24 + (x + 24) / 2 end },
    { 3, "Compress 4:1 over -18", function(x) return x < -18 and x or -18 + (x + 18) / 4 end },
    { 4, "Limit at -12", function(x) return math.min(x, -12) end },
    { 5, "Expand 1:2 under -40", function(x) return x > -40 and x or -40 + (x + 40) * 2 end },
    { 6, "Gate under -50", function(x) return x > -50 and x or -108 end },
    { 7, "Lift the quiet 2:1", function(x) return x > -24 and x or x < -72 and x + 24 or -24 + (x + 24) / 2 end } }
  local function draw_gdn(track, d, x0, y)
    local s, A, copy = box(track, d), parts(), parts().is_copy(d)
    H.cell(x0 + 8, y, 126, 126)
    local x, w = x0 + 14, 114; local yy = y + 6
    A.rect(x, yy, x + w, yy + w, H.WHITE)
    for q = -84, -12, 12 do local f = (q - LO) / -LO; A.line(x + w * f, yy, x + w * f, yy + w, GRID); A.line(x, yy + w * (1 - f), x + w, yy + w * (1 - f), GRID) end
    A.line(x, yy + w, x + w, yy, 0xb8c2ca)
    s.plot = { x, yy, w }
    local function send(what)
      for i = 0, N - 1 do r.gmem_write(s.b + 480 + i, s.T[i]) end
      r.gmem_write(s.b + 5, r.gmem_read(s.b + 5) + 1); s.sent = r.time_precise(); if what then s.pend = what end
    end
    if s.b and rd(r.gmem_read(s.b + 10)) == N then
      local taken = r.gmem_read(s.b + 5) == r.gmem_read(s.b + 6)
      if not G and taken and r.time_precise() - (s.sent or 0) > 0.15 then s.T = s.T or {}; for i = 0, N - 1 do s.T[i] = r.gmem_read(s.b + 32 + i) end end

      if s.pend and taken and not G then
        r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, 10, (get(track, d, 10) + 1) % 16777216); r.Undo_EndBlock2(0, "Tobo FX Rack: General Dynamics " .. s.pend, 2); s.pend = nil
      end
      if s.T then
        local pts = {}
        for i = 0, N - 1, 3 do pts[#pts + 1] = x + w * i / (N - 1); pts[#pts + 1] = yy + w * (1 - clamp((lev(i) + s.T[i] - LO) / -LO, 0, 1)) end
        A.curve(pts, BLUE, 1.8 * H.LNp())
        local e, gr = r.gmem_read(s.b + 8), r.gmem_read(s.b + 9); s.gr = gr
        if e > LO then
          local ex, a, b = x + w * clamp((e - LO) / -LO, 0, 1), clamp((e - LO) / -LO, 0, 1), clamp((e + gr - LO) / -LO, 0, 1)
          if math.abs(a - b) > 0.002 then A.rect(ex - 1.5, yy + w * (1 - math.max(a, b)), ex + 1.5, yy + w * (1 - math.min(a, b)), gr < 0 and ORANGE or GREEN) end
          local px, py = A.px(ex, yy + w * (1 - b)); r.ImGui_DrawList_AddCircleFilled(H.dl(), px, py, H.u(2.6), H.col(ORANGE), 0)
        end
        H.text(x + 4, gr > -100 and ("%+.1f dB"):format(gr) or "shut", 3, H.INK, yy + 7)

        local mx, my = H.mouse.x / z(), H.mouse.y / z()
        if press(x, yy, w, w) then G = { guid = d.guid } end
        if G and G.guid == d.guid then
          if H.mouse.down then
            local i, v = clamp(rd((mx - x) / w * (N - 1)), 0, N - 1), LO * clamp((my - yy) / w, 0, 1)
            if v < LO + 0.5 then v = -150 end
            if i ~= G.i or v ~= G.v then
              local i0, v0 = G.i or i, G.v or v
              for k = math.min(i, i0), math.max(i, i0) do local f = i == i0 and 1 or (k - i0) / (i - i0); s.T[k] = math.max(-150, v0 + (v - v0) * f - lev(k)) end
              G.i, G.v = i, v; send()
            end
          else G = nil; s.pend = "curve" end
        end
      end
    else H.text(x + w / 2, "the fixed copy shows", 3, GREY, yy + w / 2 - 6, "c"); H.text(x + w / 2, "the curve, to draw on", 3, GREY, yy + w / 2 + 6, "c") end
    x = x0 + 140; H.cell(x, y, 292, 126)
    local g = function(p) return get(track, d, p) end
    local L = { { 1, "INPUT", gain(g(1)) }, { 4, "ATTACK", ms(g(4)) }, { 5, "RELEASE", ms(g(5)) }, { 2, "RMS", g(2) < 0.5 and "peak" or ms(g(2)) }, { 3, "LOOK AHEAD", ms(g(3)) },
      { 8, "WET", gain(g(8)) }, { 9, "DRY", gain(g(9)) }, { 6, "GAIN UP", ms(g(6)) }, { 7, "GAIN DOWN", ms(g(7)) } }
    for i, e in ipairs(L) do local m = (i - 1) // 5 == (#L - 1) // 5 and (#L - 1) % 5 + 1 or 5; kn(track, d, e[1], e[2], x + 292 * ((i - 1) % 5 + 0.5) / m, y + 29.5 + (i - 1) // 5 * 48, e[3]) end
    H.text(x + 8, "LISTENS TO", 3, H.INK, y + 111)
    choose(d, x + 58, y + 105, 70, "det", DET[rd(g(0)) + 1][2], DET, rd(g(0)), function(k) set(track, d, 0, k, "detector") end)
    if copy then choose(d, x + 176, y + 105, 108, "shape", "Shapes", M.SHAPES, nil, function(k) if not s.b or not s.T then return end; for i = 0, N - 1 do s.T[i] = clamp(M.SHAPES[k][3](lev(i)) - lev(i), -150, 60) end; if k == 6 then for i = 0, N - 1 do if lev(i) <= -50 then s.T[i] = -150 end end end; send("curve: " .. M.SHAPES[k][2]) end) end
  end


  local FFT_S = {}; for i = 0, 6 do FFT_S[i + 1] = { i, tostring(512 << i) } end
  local function draw_shl(track, d, x0, y)
    local s, copy = box(track, d), parts().is_copy(d)
    local g = function(p) return get(track, d, p) end
    local held = rd(g(7)) > 0
    H.cell(x0 + 8, y, 200, 126); local x, w, h = x0 + 14, 188, 112; frame(x, y + 7, w, h)
    if s.b then
      s.held = held and r.gmem_read(s.b + 10) > 0 and bands(s.b, 384, x, y + 7, w, h, -84, 0, 0xf3c998, true, 10 ^ (g(3) / 20)) or 0
      s.live = bands(s.b, 288, x, y + 7, w, h, -84, 0, BLUE)
      H.text(x + 4, held and "HELD" or "LIVE", 3, held and ORANGE or BLUE, y + 14)
    end
    marks(x, y + 7, w, h); hint(d, x + w / 2, y + 62, "the fixed copy shows the spectrum")
    x = x0 + 214; H.cell(x, y, 216, 126)
    local L = { { 3, "HELD LEVEL", gain(g(3)) }, { 4, "DRY IN HOLD", gain(g(4)) }, { 5, "DRY", gain(g(5)) }, { 10, "NEW / OLD", ("%.0f %%"):format(g(10) * 100) },
      { 11, "UPDATE", g(11) < 0.01 and "off" or ("%.2f s"):format(g(11)) }, { 6, "PHASE", ("%.1f"):format(g(6)) }, { 1, "OVERLAP IN", ("%.0f %%"):format(g(1) * 100) }, { 2, "OVERLAP OUT", ("%.0f %%"):format(g(2) * 100) } }
    for i, e in ipairs(L) do local m = (i - 1) // 4 == (#L - 1) // 4 and (#L - 1) % 4 + 1 or 4; kn(track, d, e[1], e[2], x + 216 * ((i - 1) % 4 + 0.5) / m, y + 36.5 + (i - 1) // 4 * 55, e[3]) end
    x = x0 + 436; H.cell(x, y, 104, 126)
    if btn(x + 6, y + 8, 92, "Hold", held) then set(track, d, 7, held and 0 or 1, held and "released" or "held") end
    if btn(x + 6, y + 24, 92, "Take it again", false) and held then r.TrackFX_SetParam(track, d.fx, 8, 0); s.again = r.time_precise() end
    if s.again and r.time_precise() - s.again > 0.1 then r.TrackFX_SetParam(track, d.fx, 8, 1); s.again = nil end
    if copy then sw(track, d, 12, "Steady", x + 6, y + 48, 92) end
    sw(track, d, 9, "Keep over play", x + 6, y + 64, 92)
    H.text(x + 6, "FFT", 3, H.INK, y + 95); choose(d, x + 28, y + 89, 70, "fft", tostring(512 << rd(g(0))), FFT_S, rd(g(0)), function(k) set(track, d, 0, k, "FFT size") end)
    H.text(x + 52, "delays the sound", 3, GREY, y + 111, "c")
  end


  local function draw_phr(track, d, x0, y)
    local s, A, copy = box(track, d), parts(), parts().is_copy(d)
    H.cell(x0 + 8, y, 180, 126)
    local x, w = x0 + 14, 168
    for k = 0, 1 do
      local y1, h = y + 7 + k * 60, 52; local mid = y1 + h / 2
      A.rect(x, y1, x + w, y1 + h, H.WHITE)
      if s.b then
        if k == 0 then s.top = 0.02; for i = 0, 63 do for j = 0, 3 do s.top = math.max(s.top, math.abs(r.gmem_read(s.b + 32 + i * 4 + j))) end end end
        local at = rd(r.gmem_read(s.b + 31))
        for i = 0, 63 do
          local b = s.b + 32 + ((at + i) % 64) * 4 + k * 2; local a, c = r.gmem_read(b) / s.top, r.gmem_read(b + 1) / s.top
          if a - c > 0.004 then A.rect(x + w * i / 64, mid - a * h / 2, x + w * (i + 1) / 64 - 0.4, mid - c * h / 2, k == 0 and 0x9fb4c8 or BLUE) end
        end
      end
      A.line(x, mid, x + w, mid, GRID); H.text(x + 4, k == 0 and "IN" or "OUT", 3, H.INK, y1 + 6)
    end
    hint(d, x + w / 2, y + 33, "the fixed copy shows the wave")
    x = x0 + 194; H.cell(x, y, 124, 126)
    kn(track, d, 0, "PHASE", x + (copy and 34 or 62), y + 41, ("%+.0f°"):format(get(track, d, 0)), 13)
    if copy then
      local a, b = -150, -150
      if s.b then a, b = dB(r.gmem_read(s.b + 8)), dB(r.gmem_read(s.b + 9)) end
      s.pi, s.po = a, b
      H.text(x + 92, "PEAK", 3, H.INK, y + 22, "c"); H.text(x + 92, a > -100 and ("in %.1f dB"):format(a) or "in -inf", 3, H.INK, y + 35, "c"); H.text(x + 92, b > -100 and ("out %.1f dB"):format(b) or "out -inf", 3, H.INK, y + 47, "c")
      if a > -60 and b > -60 then H.text(x + 92, ("%+.1f dB"):format(b - a), 3, b < a - 0.05 and GREEN or b > a + 0.05 and ORANGE or GREY, y + 59, "c") end
    end
    local v = clamp(rd(get(track, d, 1)), 0, 4)

    local big = copy or select(2, r.TrackFX_FormatParamValue(track, d.fx, 1, 4, "")) == "16384"; s.big = big
    local T = {}; for i = 0, big and 4 or 3 do T[i + 1] = { i, tostring(1024 << i) } end
    H.text(x + 8, "FFT", 3, H.INK, y + 85); choose(d, x + 32, y + 79, 84, "fft", (v == 4 and not big) and "broken!" or tostring(1024 << v), T, v, function(k) set(track, d, 1, k, "FFT size") end)
    H.text(x + 62, "delays the sound", 3, GREY, y + 107, "c")
  end


  local FFT_P = {}; for i = 0, 6 do FFT_P[i + 1] = { i, tostring(64 << i) } end

  function M.follow(c, width, peak, rest, f)
    local l, u, dist = c * width * 0.25, c * width * 0.5, f - c
    local q = dist < 0 and (l > 0 and -dist / l or 9) or (u > 0 and dist / u or 9)
    local a, b = 2 ^ (peak / 6), 2 ^ (rest / 6)
    return dB(q <= 1 and a * (1 - q * q) + b * q * q or b)
  end
  local function draw_pkf(track, d, x0, y)
    local s, A = box(track, d), parts()
    local g = function(p) return get(track, d, p) end
    H.cell(x0 + 8, y, 200, 126); local x, w, h = x0 + 14, 188, 112; frame(x, y + 7, w, h)
    local function xof(f) return x + w * clamp(ln(math.max(f, 20) / 20) / ln(1000), 0, 1) end
    local lo, hi = math.min(g(1), g(2)), math.max(g(1), g(2))
    A.rect(xof(lo), y + 7 + h - 1.5, xof(hi), y + 7 + h, 0x8a97a3)
    if s.b then
      s.live = bands(s.b, 288, x, y + 7, w, h, -84, 0, 0xdbe3ea, true); bands(s.b, 384, x, y + 7, w, h, -84, 0, BLUE)
      local c = r.gmem_read(s.b + 8); s.c = c
      if c > 20 then
        local pts = {}
        for i = 0, 94 do local f = 20 * 1000 ^ (i / 94); pts[#pts + 1] = x + w * i / 94; pts[#pts + 1] = y + 7 + h * clamp((24 - M.follow(c, g(3), g(4), g(5), f)) / 84, 0, 1) end
        A.curve(pts, ORANGE, 1.6 * H.LNp()); A.line(xof(c), y + 7, xof(c), y + 7 + h, ORANGE)
        H.text(x + 4, hz(c), 3, H.INK, y + 14)
      end
    end
    marks(x, y + 7, w, h); hint(d, x + w / 2, y + 62, "the fixed copy shows the spectrum")
    x = x0 + 214; H.cell(x, y, 204, 126)
    local L = { { 1, "FROM", hz(g(1)) }, { 2, "TO", hz(g(2)) }, { 3, "WIDTH", ("%.2f oct"):format(g(3)) }, { 6, "GLIDE", ms(g(6)) }, { 4, "PEAK", ("%+.0f dB"):format(g(4)) }, { 5, "THE REST", g(5) <= -119.5 and "-inf" or ("%+.0f dB"):format(g(5)) }, { 7, "HIGHS FIRST", ("%.2f"):format(g(7)) } }
    for i, e in ipairs(L) do local m = (i - 1) // 4 == (#L - 1) // 4 and (#L - 1) % 4 + 1 or 4; kn(track, d, e[1], e[2], x + 204 * ((i - 1) % 4 + 0.5) / m, y + 29.5 + (i - 1) // 4 * 48, e[3]) end
    H.text(x + 8, "FFT", 3, H.INK, y + 111); choose(d, x + 30, y + 105, 60, "fft", tostring(64 << rd(g(0))), FFT_P, rd(g(0)), function(k) set(track, d, 0, k, "FFT size") end)
  end

  local DRAW = { lud = draw_lud, gdy = draw_gdn, shl = draw_shl, phr = draw_phr, pkf = draw_pkf }
  function M.draw(track, d, x0)
    if H.list_open() then H.mouse.pressed = false; H.mouse.rpressed = false end
    if G and not H.mouse.down and not ST[G.guid] then G = nil end
    box(track, d).x0 = x0
    DRAW[d.st](track, d, x0, H.M + 22)
  end
  return M
end
