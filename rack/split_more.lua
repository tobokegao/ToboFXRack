-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)




local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = { { "Amplitude Splitter - Transient", "tsp", 434 }, { "Frequency Splitter (", "fsp", 624 }, { "3-Band Splitter", "b3s", 418 }, { "Mid/Side Decoder", "msd", 286 }, { "Mid/Side Encoder", "mse", 176 } }
  function M.kind(name) if name:find("FXD", 1, true) then return end; if name:gsub("^JS: ", "") == "Frequency Splitter" then return "fsp" end; for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end
  function M.refuse() return false end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope() return false end
  M.splitter = true
  local GREY, GRID, COL = 0x56636f, 0xdfe5ea, { 0x2f7fd6, 0x1fa07a, 0xe0892f, 0xc2508a }
  local ln, exp, pi = math.log, math.exp, math.pi
  local function rd(v) return math.floor(v + 0.5) end
  local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
  local P_
  local function parts() if not P_ then for _, m in ipairs(S.mods) do if m.PARTS then P_ = m.PARTS end end end return P_ end

  local ST, G = {}, nil
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if G and (moved or not has[G.guid]) then G = nil end end
  M.ST = ST
  local function box(track, d)
    local s = ST[d.guid]; if not s then s = { t = 0 }; ST[d.guid] = s end
    if not parts().is_copy(d) then s.b = nil; return s end
    local now, ti = r.time_precise(), rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
    local function mine(b) local hb = r.gmem_read(b); return hb > 0 and now - hb < 1.5 and rd(r.gmem_read(b + 1)) == ti and rd(r.gmem_read(b + 2)) == d.fx end
    if s.b and not mine(s.b) then s.b = nil end
    if not s.b and now - s.t > 0.1 then s.t = now; for i = 0, 31 do local b = 31991600 + i * 256; if mine(b) then s.b = b; break end end end
    return s
  end

  local function press(x, y, w, h) if H.mouse.pressed and not G and not H.busy() and H.hit_rect(x, y, w, h) then H.mouse.pressed = false; return true end end
  local function btn(x, y, w, s, on) H.box(x, y, w, 12, on and H.ONC or H.WHITE); H.label_box(x, y, w, 12, s, 3, H.INK); return press(x, y, w, 12) end
  local function get(track, d, p) return (r.TrackFX_GetParam(track, d.fx, p)) end
  local function set(track, d, p, v, what) r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, p, v); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what, -1) end
  local function kn(track, d, p, label, cx, cy, s, kr) parts().knob(track, d, p, label, cx, cy, s, kr) end
  local function hz(f) return f < 1000 and ("%.0f Hz"):format(f) or ("%.2f kHz"):format(f / 1000) end
  local function dB(v) return v <= -60 and "-inf" or ("%+.1f dB"):format(v) end


  local function c_(a, b) return { a, b or 0 } end
  local function mul(a, b) return { a[1] * b[1] - a[2] * b[2], a[1] * b[2] + a[2] * b[1] } end
  local function sub(a, b) return { a[1] - b[1], a[2] - b[2] } end
  local function div(a, b) local n = b[1] * b[1] + b[2] * b[2]; return { (a[1] * b[1] + a[2] * b[2]) / n, (a[2] * b[1] - a[1] * b[2]) / n } end
  local function mag(a) return math.sqrt(a[1] * a[1] + a[2] * a[2]) end
  local ONE = c_(1)
  local function warp(f, fc, sr) f = math.min(f, sr * 0.4999); return math.tan(pi * f / sr) / math.tan(pi * math.min(fc, sr * 0.49) / sr) end
  local function lp2(w, q) return div(ONE, c_(1 - w * w, w / q)) end
  local function ap2(w, q) return div(c_(1 - w * w, -w / q), c_(1 - w * w, w / q)) end

  function M.slope(mode, v)
    if mode == 0 then return v < 18 and 12 or v < 30 and 24 or v < 42 and 36 or 48 elseif mode == 2 then return v < 12 and 6 or v < 24 and 18 or v < 36 and 30 or 42 end
    return v
  end
  function M.slope_hz(t) return 0.1 + 119.9 * (82.366 ^ t - 1) / 81.366 end

  function M.bands(mode, F, SL, sr, f)
    local n = #F
    if mode == 5 then
      local a, b = warp(f, F[1], sr), warp(f, F[2], sr); local l, h = div(ONE, c_(1, a)), div(c_(0, b), c_(1, b))
      return { mag(l), mag(sub(sub(ONE, l), h)), mag(h) }
    elseif mode == 4 then
      local o, rest = {}, ONE
      for i = 1, n do local x = mul(lp2(warp(f, F[i], sr), 1), rest); o[i] = mag(x); rest = sub(rest, x) end
      o[n + 1] = mag(rest); return o
    elseif mode == 6 then
      local o, all, tail = {}, ONE, {}
      local L, A = {}, {}
      for i = 1, n do local w = warp(f, math.min(math.min(F[i], 18000) * 1.1837, sr * 0.49), sr); local l = lp2(w, 0.61); L[i] = mul(l, l); A[i] = ap2(w, 0.61) end
      for i = 1, n do
        local x = i == 1 and L[1] or sub(all, mul(L[i - 1], tail[i - 1]))
        if i == 1 then x = L[1] end
        o[i] = x; tail[i] = all; all = mul(all, A[i])
        if i > 1 then o[i] = mul(x, L[i]) end
        for j = i + 1, n do o[i] = mul(o[i], L[j]) end
      end
      o[n + 1] = sub(all, mul(L[n], tail[n]))
      for i = 1, n + 1 do o[i] = mag(o[i]) end
      return o
    end
    local lo, hi = {}, {}
    for i = 1, n do
      local e = mode == 3 and 1e6 / 6 or M.slope(mode, SL[i]) / 6
      local w = (mode == 0 or mode == 2) and warp(f, F[i], sr) or f / F[i]
      if mode == 2 then lo[i], hi[i] = 1 / math.sqrt(1 + w ^ (2 * e)), 1 / math.sqrt(1 + w ^ (-2 * e)) else lo[i], hi[i] = 1 / (1 + w ^ e), 1 / (1 + w ^ -e) end
    end
    local o = {}
    for k = 1, n + 1 do local v = k > 1 and hi[k - 1] or 1; for i = k, n do v = v * lo[i] end; o[k] = v end
    return o
  end

  function M.band3(f1, f2, sr, f)
    local z = c_(math.cos(2 * pi * f / sr), -math.sin(2 * pi * f / sr))
    local function lp(fc) local b = exp(-2 * pi * math.min(fc, sr) / sr); return div(c_(1 - b), c_(1 - b * z[1], -b * z[2])) end
    local l, h = lp(f1), sub(ONE, lp(f2)); return { mag(l), mag(sub(sub(ONE, l), h)), mag(h) }
  end


  local function xof(f, w) return w * ln(f / 20) / ln(1000) end
  local function graph(track, d, s, x, y, w, h, fn, F, topar, dim)
    local A = parts()
    A.rect(x, y, x + w, y + h, H.WHITE)
    for _, f in ipairs({ 100, 1000, 10000 }) do local gx = x + xof(f, w); A.line(gx, y, gx, y + h, GRID); H.text(gx + 2, f < 1000 and "100" or ("%.0fk"):format(f / 1000), 3, GREY, y + h - 5) end
    local function yof(v) return y + h * clamp((6 - 20 * math.log(math.max(v, 1e-6), 10)) / 42, 0, 1) end
    A.line(x, yof(1), x + w, yof(1), GRID)
    local C = {}
    for i = 0, 112 do
      local f = 20 * 1000 ^ (i / 112)
      for k, v in ipairs(fn(f)) do C[k] = C[k] or {}; local c = C[k]; c[#c + 1] = x + w * i / 112; c[#c + 1] = yof(v * (dim and dim[k] or 1)) end
    end
    for k, c in ipairs(C) do
      local seg = {}
      for i = 1, #c, 2 do
        if c[i + 1] < y + h - 0.01 or (c[i - 1] or 1e9) < y + h - 0.01 or (c[i + 3] or 1e9) < y + h - 0.01 then seg[#seg + 1] = c[i]; seg[#seg + 1] = c[i + 1]
        else if #seg > 3 then A.curve(seg, COL[k], 1.7 * H.LNp()) end; seg = {} end
      end
      if #seg > 3 then A.curve(seg, COL[k], 1.7 * H.LNp()) end
    end
    s.curves, s.xo = #C, {}
    local z = H.u(10000) / 10000; local mx, my, near, nd = H.mouse.x / z, H.mouse.y / z, nil, 5
    for i, e in ipairs(F) do
      local cx = x + xof(clamp(e[2], 20, 20000), w); s.xo[i] = { cx, y + h * 0.5 }
      local on = G and G.guid == d.guid and G.i == i
      A.line(cx, y, cx, y + h, on and H.INK or 0x9aa7b2)
      local a, b = A.px(cx, y + 4); r.ImGui_DrawList_AddCircleFilled(H.dl(), a, b, H.u(3), H.col(on and H.ONC or H.WHITE), 0); r.ImGui_DrawList_AddCircle(H.dl(), a, b, H.u(3), H.col(H.INK), 0, H.LNp())
      if my >= y and my <= y + h and math.abs(mx - cx) < nd then near, nd = i, math.abs(mx - cx) end
    end
    if near and press(x, y, w, h) then G = { guid = d.guid, i = near, p = F[near][1], dx = mx - s.xo[near][1] } end
    if G and G.guid == d.guid then
      local f = 20 * 1000 ^ clamp((mx - G.dx - x) / w, 0, 1)
      if H.mouse.down then if not G.last or math.abs(G.last / f - 1) > 1e-6 then G.last = f; r.TrackFX_SetParam(track, d.fx, G.p, topar(f)) end
      else G = nil; r.Undo_OnStateChangeEx2(0, "Tobo FX Rack: " .. d.name .. " crossover", 2, -1) end
    end
  end


  local function strip(track, d, s, x, y, names, p0, cw)
    local k = #names
    H.cell(x, y, k * cw + 8, 126)
    if not parts().is_copy(d) then
      H.text(x + (k * cw + 8) / 2, "Fixed copy:", 3, GREY, y + 50, "c"); H.text(x + (k * cw + 8) / 2, "LEVEL, MUTE, SOLO", 3, GREY, y + 62, "c"); H.text(x + (k * cw + 8) / 2, "for each part", 3, GREY, y + 74, "c")
      return
    end
    local pk = names.of or k
    local so = rd(get(track, d, p0 + 2 * pk))
    for i, nm in ipairs(names) do
      local cx = x + 4 + (i - 0.5) * cw; local bw = cw - 6
      kn(track, d, p0 + i - 1, nm, cx, y + 28, dB(get(track, d, p0 + i - 1)))
      local mu = get(track, d, p0 + pk + i - 1) > 0.5
      if btn(cx - bw / 2, y + 52, bw, "Mute", mu) then set(track, d, p0 + pk + i - 1, mu and 0 or 1, nm:lower() .. (mu and " heard" or " muted")) end
      if btn(cx - bw / 2, y + 67, bw, "Solo", so == i) then set(track, d, p0 + 2 * pk, so == i and 0 or i, so == i and "solo off" or nm:lower() .. " solo") end
      local A, v = parts(), s.b and r.gmem_read(s.b + 7 + i) or 0
      local f = clamp((20 * math.log(math.max(v, 1e-6), 10) + 48) / 48, 0, 1)
      A.rect(cx - bw / 2, y + 85, cx + bw / 2, y + 90, H.WHITE); if f > 0 then A.rect(cx - bw / 2, y + 85, cx - bw / 2 + bw * f, y + 90, (names.col or COL)[i]) end
      s["lv" .. i] = f
      H.text(cx, ("ch %d+%d"):format(i * 2 - 1, i * 2), 3, get(track, d, p0 + 2 * pk + 1) > 0.5 and 0xb8c2ca or H.INK, y + 98, "c")
    end
    local to, tw = get(track, d, p0 + 2 * pk + 1) > 0.5, k * cw / 2 - 3
    if btn(x + 5, y + 108, tw, "Apart", not to) then set(track, d, p0 + 2 * pk + 1, 0, "the parts apart") end
    if btn(x + 9 + tw, y + 108, tw, "Together", to) then set(track, d, p0 + 2 * pk + 1, 1, "the parts together") end
  end

  local function heard(track, d, n, p0, pk)
    if not parts().is_copy(d) then return end
    local t, so = {}, rd(get(track, d, p0 + 2 * pk))
    for i = 1, n do local g = get(track, d, p0 + i - 1); t[i] = (so > 0 and so ~= i or so == 0 and get(track, d, p0 + pk + i - 1) > 0.5) and 0 or 10 ^ (g / 20) end
    return t
  end


  local MODE = { { 0, "Linkwitz-Riley" }, { 1, "Linkwitz-Riley, linear phase" }, { 2, "Butterworth" }, { 3, "Sinc, linear phase" }, { 4, "ReaX" }, { 5, "Inflator" }, { 6, "StudioRack" } }
  local SLOPES = { [0] = { 12, 24, 36, 48 }, [2] = { 6, 18, 30, 42 } }
  local function draw_fsp(track, d, x0, y)
    local s = box(track, d)
    local mode = rd(get(track, d, 0)); local n = mode == 5 and 2 or rd(get(track, d, 1)) + 1
    local F, SL, H_ = {}, {}, {}
    for i = 1, n do local f = exp(get(track, d, i * 2)); H_[i] = { i * 2, f }; F[i] = f; SL[i] = M.slope_hz(get(track, d, i * 2 + 1)) end
    if parts().is_copy(d) then for a = 1, n - 1 do for b = 1, n - a do if F[b] > F[b + 1] then F[b], F[b + 1] = F[b + 1], F[b]; SL[b], SL[b + 1] = SL[b + 1], SL[b] end end end end
    local sr = r.GetSetProjectInfo(0, "PROJECT_SRATE_USE", 0, false) > 0 and r.GetSetProjectInfo(0, "PROJECT_SRATE", 0, false) or tonumber((select(2, r.GetAudioDeviceInfo("SRATE", "")))) or 48000
    H.cell(x0 + 8, y, 236, 126)
    graph(track, d, s, x0 + 14, y + 7, 224, 112, function(f) return M.bands(mode, F, SL, sr, f) end, H_, ln, heard(track, d, n + 1, 9, 4))
    local x = x0 + 250; H.cell(x, y, 176, 126)
    H.box(x + 8, y + 6, 160, 12, H.WHITE); H.label_box(x + 8, y + 6, 152, 12, MODE[mode + 1][2], 3, H.INK)
    local ax, ay = parts().px(x + 160, y + 10.5); r.ImGui_DrawList_AddTriangleFilled(H.dl(), ax, ay, ax + H.u(5), ay, ax + H.u(2.5), ay + H.u(3), H.col(H.INK))
    if press(x + 8, y + 6, 160, 12) then H.open_list("fspm", x + 8, y + 6, 160, 12, 160, MODE, mode, function(k) set(track, d, 0, k, "mode") end) end
    H.text(x + 8, "BANDS", 3, H.INK, y + 27)
    if mode == 5 then H.text(x + 44, "3", 3, H.INK, y + 27) else for i = 2, 4 do if btn(x + 40 + (i - 2) * 26, y + 21, 22, tostring(i), n + 1 == i) then set(track, d, 1, i - 2, i .. " bands") end end end
    local sloped = mode <= 2
    for i = 1, n do
      local cx = x + ((mode == 1 or mode == 3) and 130 or 176) * (i - 0.5) / n
      kn(track, d, i * 2, n == 1 and "SPLIT" or "SPLIT " .. i, cx, y + 59, hz(H_[i][2]))
      if sloped then kn(track, d, i * 2 + 1, "SLOPE", cx, y + 104, ("%.0f dB"):format(M.slope(mode, M.slope_hz(get(track, d, i * 2 + 1))))) end
    end
    if mode == 1 or mode == 3 then kn(track, d, 8, "LENGTH", x + 151, y + 59, ("%.0f ms"):format(get(track, d, 8))); H.text(x + 151, "delays", 3, GREY, y + 92, "c"); H.text(x + 151, "the sound", 3, GREY, y + 101, "c") end
    local nm = { of = 4 }; for i = 1, n + 1 do nm[i] = "BAND " .. i end
    strip(track, d, s, x0 + 432, y, nm, 9, n == 3 and 44 or 176 / (n + 1))
  end


  local function draw_b3s(track, d, x0, y)
    local s = box(track, d)
    local a, b = get(track, d, 0), get(track, d, 1)
    local sr = r.GetSetProjectInfo(0, "PROJECT_SRATE_USE", 0, false) > 0 and r.GetSetProjectInfo(0, "PROJECT_SRATE", 0, false) or tonumber((select(2, r.GetAudioDeviceInfo("SRATE", "")))) or 48000
    local lo, hi = math.min(a, b), parts().is_copy(d) and math.max(a, b) or b
    H.cell(x0 + 8, y, 180, 126)
    graph(track, d, s, x0 + 14, y + 7, 168, 112, function(f) return M.band3(lo, hi, sr, f) end, { { 0, a }, { 1, b } }, rd, heard(track, d, 3, 2, 3))
    H.cell(x0 + 194, y, 70, 126)
    kn(track, d, 0, "SPLIT 1", x0 + 229, y + 36.5, hz(a)); kn(track, d, 1, "SPLIT 2", x0 + 229, y + 91.5, hz(b))
    strip(track, d, s, x0 + 270, y, { "LOW", "MID", "HIGH" }, 2, 44)
  end


  local function draw_tsp(track, d, x0, y)
    local s = box(track, d)
    local A = parts()
    H.cell(x0 + 8, y, 180, 126)
    local x, w, h = x0 + 14, 168, 52
    for k = 0, 1 do
      local y1 = y + 7 + k * 60
      A.rect(x, y1, x + w, y1 + h, H.WHITE)
      if s.b then
        local at, bw, top = rd(r.gmem_read(s.b + 31)), w / 64, 0
        for i = 0, 63 do
          local v = r.gmem_read(s.b + 32 + ((at + i) % 64) * 2 + k); local f = clamp((20 * math.log(math.max(v, 1e-6), 10) + 48) / 48, 0, 1); top = math.max(top, f)
          if f > 0 then A.rect(x + i * bw, y1 + h - (h - 12) * f, x + (i + 1) * bw - 0.4, y1 + h, k == 0 and COL[3] or COL[1]) end
        end
        s["top" .. k] = top
      elseif k == 0 then H.text(x + w / 2, "the fixed copy shows the two parts", 3, GREY, y1 + h / 2, "c") end
      H.text(x + 4, k == 0 and "ATTACK" or "REST", 3, H.INK, y1 + 6)
    end
    x = x0 + 194; H.cell(x, y, 130, 126)
    local g = function(p) return get(track, d, p) end
    kn(track, d, 5, "THRESHOLD", x + 35, y + 36.5, ("%.1f dB"):format(g(5))); kn(track, d, 6, "TIME", x + 95, y + 36.5, ("%.0f ms"):format(g(6)))
    kn(track, d, 4, "SPEED", x + 35, y + 91.5, ("x %.2f"):format(g(4))); kn(track, d, 7, "AMOUNT", x + 95, y + 91.5, ("%.0f %%"):format(g(7)))
    strip(track, d, s, x0 + 330, y, { "ATTACK", "REST", col = { COL[3], COL[1] } }, 8, 44)
  end


  local function draw_msd(track, d, x0, y)
    local s = box(track, d)
    local A, copy = parts(), parts().is_copy(d)
    H.cell(x0 + 8, y, 126, 126)
    local x, w = x0 + 15, 112
    local cx, cy = x + w / 2, y + 7 + w / 2
    A.rect(x, y + 7, x + w, y + 7 + w, H.WHITE); A.line(x, y + 7, x + w, y + 7 + w, GRID); A.line(x, y + 7 + w, x + w, y + 7, GRID); A.line(cx, y + 7, cx, y + 7 + w, GRID)
    H.text(x + 4, "L", 3, GREY, y + 14); H.text(x + w - 4, "R", 3, GREY, y + 14, "r")
    if s.b then
      local top, P = 0.05, {}
      for i = 0, 63 do local a, b = r.gmem_read(s.b + 32 + i * 2), r.gmem_read(s.b + 33 + i * 2); P[i] = { a, b }; top = math.max(top, math.abs(a), math.abs(b)) end

      local now, at = r.time_precise(), rd(r.gmem_read(s.b + 31))
      s.top = math.max(top, (s.top or 0) * exp(-math.min(1, now - (s.topt or now)) / 0.3)); s.topt = now
      for k = 0, 63 do
        local i = (at + k) % 64
        local a, b = P[i][1] / s.top, P[i][2] / s.top
        local px, py = A.px(cx + (b - a) * w * 0.24, cy - (a + b) * w * 0.24); r.ImGui_DrawList_AddCircleFilled(H.dl(), px, py, H.u(1.3), H.col(k < 16 and 0xd5e5f7 or k < 32 and 0xabcbef or k < 48 and 0x6da5e3 or COL[1]), 0)
      end
    else H.text(cx, "the fixed copy shows", 3, GREY, cy - 6, "c"); H.text(cx, "left and right", 3, GREY, cy + 6, "c") end
    x = x0 + 140; H.cell(x, y, 138, 126)
    local g = function(p) return get(track, d, p) end
    kn(track, d, 0, "MID LEVEL", x + (copy and 38 or 69), y + 36.5, ("%+.0f dB"):format(g(0)))
    if copy then kn(track, d, 3, "SIDE LEVEL", x + 100, y + 36.5, ("%+.0f dB"):format(g(3))) end
    local p = g(2); kn(track, d, 2, "POSITION", x + 38, y + 91.5, math.abs(p) < 0.005 and "C" or ("%.0f %s"):format(math.abs(p) * 100, p < 0 and "L" or "R"))
    local on = g(1) > 0.5; if btn(x + 74, y + 85.5, 56, "Swap L / R", on) then set(track, d, 1, on and 0 or 1, on and "not swapped" or "swapped") end
  end


  local function draw_mse(track, d, x0, y)
    box(track, d)
    H.cell(x0 + 8, y, 160, 126)
    local x = x0 + 88
    H.text(x, "1  MID = (LEFT + RIGHT) / 2", 3, H.INK, y + 24, "c"); H.text(x, "2  SIDE = (LEFT - RIGHT) / 2", 3, H.INK, y + 38, "c")
    if d.fx >= 0x1000000 then H.text(x, "a decoder turns it back", 3, GREY, y + 80, "c"); return end
    local at; for i = d.fx + 1, r.TrackFX_GetCount(track) - 1 do if select(2, r.TrackFX_GetFXName(track, i, "")):find("Mid/Side Decoder", 1, true) then at = i; break end end
    ST[d.guid].dec = at
    if at then H.text(x, "the decoder follows:", 3, GREY, y + 72, "c"); H.text(x, "effects between work on mid and side", 3, GREY, y + 84, "c")
    else
      H.text(x, "after it all is mid and side, until", 3, GREY, y + 66, "c"); H.text(x, "a decoder turns it back", 3, GREY, y + 78, "c")
      if btn(x - 60, y + 96, 120, "Add the decoder", false) and FXRACK_alone(track, d) then
        r.Undo_BeginBlock2(0); r.TrackFX_AddByName(track, "JS:utility/KanakaMS5", false, -1000 - (d.fx + 1)); r.Undo_EndBlock2(0, "Tobo FX Rack: Mid/Side Decoder after the encoder", -1)
      end
    end
  end

  local DRAW = { tsp = draw_tsp, fsp = draw_fsp, b3s = draw_b3s, msd = draw_msd, mse = draw_mse }
  function M.draw(track, d, x0)
    if H.list_open() then H.mouse.pressed = false; H.mouse.rpressed = false end
    if G and not H.mouse.down and not ST[G.guid] then G = nil end
    box(track, d).x0 = x0
    DRAW[d.st](track, d, x0, H.M + 22)
  end
  return M
end
