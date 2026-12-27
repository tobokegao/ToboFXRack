-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)




local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = {
    { "QuickFilter", "qkf", 372 }, { "SKFilter", "skf", 414 }, { "Saike Morphing Filter", "smf", 566 }, { "QuickDelay", "qkd", 536 },
    { "Avocado Ducking Glitch", "avo", 330 }, { "Tonifier v2", "ton", 336 }, { "Auto-Wideness", "awd", 518 },
    { "Transient-Driven Auto-Pan", "apt", 512 }, { "Auto-Pan (Receiver)", "apr", 402 },
  }
  function M.kind(name) for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end

  function M.refuse(d) if d.st == "apt" and (d.full or ""):find("(Receiver)", 1, true) then d.st = "apr" end; return false end
  local function is_copy(d) return (d.full or ""):find("(rack)", 1, true) ~= nil end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope() return false end
  local GREY, BLUE, ORANGE = 0x8a97a3, 0x2f7fd6, 0xe0892f
  local fl = math.floor
  local function u2() for _, m in ipairs(S.mods) do if m.svf_db and m.pick then return m end end end

  local PP = {}
  local function params(track, d)
    local np = r.TrackFX_GetNumParams(track, d.fx)
    local key = tostring(d.st) .. "|" .. np
    if PP[key] then return PP[key] end
    local t = {}
    for p = 0, np - 1 do local _, pn = r.TrackFX_GetParamName(track, d.fx, p, ""); pn = pn:gsub("%s+$", ""); if not t[pn] then t[pn] = p end end
    PP[key] = t
    return t
  end
  local function nat(track, d, p) return p and (r.TrackFX_GetParam(track, d.fx, p)) or 0 end
  local function shown(track, d, p) return p and select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")) or "" end
  local function set(track, d, p, v, what)
    r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, p, v)
    r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what, -1)
  end
  local function knob(track, d, p, label, cx, cy, sv, kr)
    if not p then return end
    local e = (kr or 7.5) - 7.5
    H.text(cx, label:upper(), 3, H.INK, cy - 19 - e, "c")

    local v, now = H.knob_control(track, { fx = d.fx, name = d.name }, { p = p, name = label, hr = kr and kr + 6 }, cx, cy)
    H.knob(cx, cy, v, H.WHITE, now, nil, kr or 7.5)
    H.text(cx, sv or shown(track, d, p), 3, H.INK, cy + 15 + e, "c")
  end

  local function grid(track, d, x, y, w, h, n, list)
    H.cell(x, y, w, h)
    local rows = math.ceil(#list / n)

    local nl = 1; for i = n * (rows - 1) + 1, #list do if list[i][1] then nl = i - n * (rows - 1) end end
    local room = (h - rows * 39.3) / (rows + 1)
    for i, e in ipairs(list) do local m = (i - 1) // n == rows - 1 and nl or n; knob(track, d, e[1], e[2], x + ((i - 1) // n == rows - 1 and list.w or w) * ((i - 1) % n + 0.5) / m, y + room + 20.7 + (i - 1) // n * (39.3 + room), e[3]) end
  end
  local function button(x, y, w, label, on)
    H.box(x, y, w, 12, on and H.ONC or H.WHITE); H.label_box(x, y, w, 12, label, 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then H.mouse.pressed = false; return true end
  end
  local function switch(track, d, p, label, x, y, w)
    local on = nat(track, d, p) > 0.5
    if p and button(x, y, w, label, on) then set(track, d, p, on and 0 or 1, label:lower() .. (on and " off" or " on")) end
  end
  local function list(names, from) local t = {}; for i, s in ipairs(names) do t[i] = { i - 1 + (from or 0), s } end; return t end
  local function pick(track, d, p, x, y, w, names, items, what)
    local v = fl(nat(track, d, p) + 0.5)
    u2().pick(track, d, p, x, y, w, names[v + 1] or tostring(v), items, what)
  end
  local function px(x, y) return H.ox() + H.u(x), H.oy() + H.u(y) end
  local function rect(x0, y0, x1, y1, c) local a, b = px(x0, y0); local e, f = px(x1, y1); r.ImGui_DrawList_AddRectFilled(H.dl(), a, b, math.max(e, a + 1), math.max(f, b + 1), H.col(c)) end
  local function line(x0, y0, x1, y1, c, w) local a, b = px(x0, y0); local e, f = px(x1, y1); r.ImGui_DrawList_AddLine(H.dl(), a, b, e, f, H.col(c), w or H.LNp()) end
  local function dot(x, y, rr, c) local a, b = px(x, y); r.ImGui_DrawList_AddCircleFilled(H.dl(), a, b, H.u(rr), H.col(c), 0) end

  local function curve(pts, c, w)
    local z, t = H.u(10000) / 10000, {}
    for i = 1, #pts, 2 do t[i] = H.ox() + pts[i] * z; t[i + 1] = H.oy() + pts[i + 1] * z end
    if #t >= 4 then r.ImGui_DrawList_AddPolyline(H.dl(), r.new_array(t), H.col(c), 0, H.lwidth(w or 2 * H.LNp())) end
  end
  local function hz(f) return f >= 1000 and ("%.1f kHz"):format(f / 1000) or ("%.0f Hz"):format(fl(f + 0.5)) end
  local function pct(track, d, p) return ("%.0f %%"):format(fl(nat(track, d, p) * 100 + 0.5)) end
  local function srate() local s = tonumber(select(2, r.GetAudioDeviceInfo("SRATE", ""))) or 0; return s > 0 and s or 48000 end
  local ST = {}
  local function state(d) local s = ST[d.guid] or {}; ST[d.guid] = s; return s end
  M.ST = ST



  local function keys_at(x, w, nw)
    local zz = H.u(10000) / 10000
    local ww = math.max(2, math.floor(w * zz / nw + 0.001)); local bw = math.max(1, math.floor(ww * 0.6 + 0.5))
    local x0 = math.floor(x * zz + 0.5) + math.floor((w * zz - ww * nw) / 2)
    return (x0 + 0.01) / zz, ww / zz, bw / zz, (bw // 2) / zz
  end
  M.PARTS = { keys_at = keys_at, params = params, nat = nat, knob = knob, grid = grid, button = button, switch = switch, px = px, rect = rect, line = line,
    curve = curve, hz = hz, pct = pct, srate = srate, is_copy = is_copy }


  local LO, HI = math.log(20), math.log(20000)

  local function plot(track, d, o)
    local s = state(d)
    local gx, gy, GW = o.x, o.y, o.w
    H.cell(gx, gy, GW, 126)
    local L, R, T, B = gx + 10, gx + GW - 10, gy + 25, gy + 110
    local function X_of(f) return L + (R - L) * (math.log(f) - LO) / (HI - LO) end
    local function Y_of(v) return T + (B - T) * (24 - math.max(-36, math.min(24, v))) / 60 end
    for _, g in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do
      line(X_of(g[1]), T, X_of(g[1]), B, 0xdfe5ea); H.text(X_of(g[1]), g[2], 3, GREY, B + 6, "c")
    end
    line(L, Y_of(0), R, Y_of(0), 0xc3cbd4)
    local z0 = H.u(10000) / 10000
    local yp = H.oy() + Y_of(0) * z0
    local up = (fl(yp) + 0.5 - yp) / z0
    local NP = math.max(60, fl(H.u(R - L) / 1.3))

    if o.band then
      for i = 0, NP do
        local f = math.exp(LO + (HI - LO) * i / NP)
        local lo_, hi_ = o.band(f)
        local xa, xb = X_of(f), X_of(math.exp(LO + (HI - LO) * math.min(NP, i + 1) / NP))
        if hi_ > -36 then rect(xa, Y_of(hi_), xb, Y_of(lo_), 0xdbe7f4) end
      end
    end
    local function trace(db, color)
    local pts, seg = {}, {}
    for i = 0, NP do
      local f = math.exp(LO + (HI - LO) * i / NP)
      local v = db(f)
      if v > -36 then
        if #pts == 0 and i > 0 then pts[1], pts[2] = X_of(math.exp(LO + (HI - LO) * (i - 1) / NP)), Y_of(-36) + up end
        pts[#pts + 1] = X_of(f); pts[#pts + 1] = Y_of(v) + up
      elseif #pts > 0 then pts[#pts + 1] = X_of(f); pts[#pts + 1] = Y_of(-36) + up; seg[#seg + 1] = pts; pts = {} end
    end
    seg[#seg + 1] = pts
    for _, q in ipairs(seg) do curve(q, color) end
    end
    trace(o.db, o.live and u2().LIGHT or BLUE)
    for _, e in ipairs(o.live or {}) do trace(function(f) return o.at(f, e[1], e[2]) end, e[3]) end
    if o.live and o.live[2] then H.text(L, "L", 3, BLUE, B + 6, "c"); H.text(L + 7, "R", 3, ORANGE, B + 6, "c") end
    s.live, s.band = o.live, o.band ~= nil
    local hx, hy = math.max(L, math.min(R, X_of(math.max(20, math.min(20000, o.hf))))), B - (B - T) * math.max(0, math.min(1, o.hy))
    local a, b = px(hx, hy)
    r.ImGui_DrawList_AddCircleFilled(H.dl(), a, b, H.u(3.5), H.col(H.WHITE), 0)
    r.ImGui_DrawList_AddCircle(H.dl(), a, b, H.u(3.5), H.col(H.INK), 0, H.LNp())
    s.view = { L = L, R = R, T = T, B = B, hx = hx, hy = hy }
    if H.mouse.pressed and not H.busy() and H.hit_rect(gx, T - 3, GW, B - T + 6) then
      H.mouse.pressed = false; s.drag = { x = H.mouse.x, y = H.mouse.y, v = o.start() }
    end
    if s.drag then
      if H.mouse.down then o.move(s.drag.v, (H.mouse.x - s.drag.x) / ((R - L) * z0), (s.drag.y - H.mouse.y) / ((B - T) * z0))
      else r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. o.what, 2); s.drag = nil end
    end
  end


  local QM = { "Low-Pass", "Low-Pass24", "High-Pass", "High-Pass24", "Band-Pass", "Band-Pass2", "EQ Bell", "Notch", "All-Pass", "Low-Shelf", "High-Shelf" }
  local QL = list(QM)

  function M.qf_db(f, m, fc, q, gain, copy, sr)
    local t, g0 = math.tan(math.pi * math.min(f, sr * 0.499) / sr), math.tan(math.pi * math.min(fc, sr * 0.499) / sr)
    if not copy then m = math.min(m, 9) end
    local A = 10 ^ (gain / (copy and 40 or 20))
    local g, k, m0, m1, m2 = g0, 1 / q, 0, 0, 1
    if m == 2 or m == 3 then m0, m1, m2 = 1, -k, -1 elseif m == 4 then m1, m2 = 1, 0 elseif m == 5 then m1, m2 = k, 0
    elseif m == 6 then k = 1 / (q * A); m0, m1, m2 = 1, k * (A * A - 1), 0
    elseif m == 7 then m0, m1, m2 = 1, -k, 0 elseif m == 8 then m0, m1, m2 = 1, -2 * k, 0
    elseif m == 9 then g = g0 / math.sqrt(A); m0, m1, m2 = 1, k * (A - 1), A * A - 1
    elseif m == 10 then g = g0 * math.sqrt(A); m0, m1, m2 = A * A, k * (1 - A) * A, 1 - A * A end
    local w = t / g
    local dr, di = 1 - w * w, k * w
    local den = dr * dr + di * di
    local re, im = m0 + (m2 * dr + m1 * w * di) / den, (m1 * w * dr - m2 * di) / den
    local p = re * re + im * im
    if m == 1 or m == 3 then
      if copy then p = p * p
      else p = p * (m == 1 and 1 / (1 + w * w) or w * w / (1 + w * w)) * (m == 3 and q * q or 1) end
    end
    return 10 * math.log(math.max(1e-12, p), 10)
  end
  local function draw_qkf(track, d, x0)
    local P, y = params(track, d), H.M + 22
    local copy = is_copy(d)
    local m = fl(nat(track, d, P["Mode"]) + 0.5)
    local pf, pq, pg = P["Freq (Hz)"], P["Q"], P["Gain (dB)"]
    local fc, q, g = math.exp(nat(track, d, pf)), math.exp(nat(track, d, pq)), nat(track, d, pg)
    local gains = m == 6 or m >= 9
    local sr = srate()
    plot(track, d, { x = x0 + 8, y = y, w = 204, hf = fc, what = gains and "freq / gain" or "freq / Q",
      hy = gains and (g + 36) / 60 or r.TrackFX_GetParamNormalized(track, d.fx, pq), db = function(f) return M.qf_db(f, m, fc, q, g, copy, sr) end,
      start = function() return { fc, r.TrackFX_GetParamNormalized(track, d.fx, pq), g } end,
      move = function(v, dx, dy)

        r.TrackFX_SetParam(track, d.fx, pf, math.log(math.max(10, math.min(22000, v[1] * math.exp(dx * (HI - LO))))))
        if gains then r.TrackFX_SetParam(track, d.fx, pg, math.max(-36, math.min(36, v[3] + dy * 60)))
        else r.TrackFX_SetParamNormalized(track, d.fx, pq, math.max(0, math.min(1, v[2] + dy))) end
      end })
    pick(track, d, P["Mode"], x0 + 16, y + 6, 84, QM, QL, "mode")
    H.text(x0 + 204, hz(fc), 3, H.INK, y + 12, "r")
    local function db(p) local v = nat(track, d, p); return v <= -119.9 and "off" or ("%+.1f dB"):format(v) end
    grid(track, d, x0 + 218, y, 146, 126, 3, { { pf, "FREQ", hz(fc) }, { pq, "Q", ("%.2f"):format(q) }, { pg, "GAIN", gains and db(pg) or "(no)" },
      { P["Dry (dB)"], "DRY", db(P["Dry (dB)"]) }, { P["Wet (dB)"], "WET", db(P["Wet (dB)"]) } })
  end


  local LK = math.log(20 / 22050)
  local OS = { "Off", "2x", "3x", "4x", "5x", "6x", "7x", "8x" }
  local function morph_name(mo) for i, n in ipairs({ "LP", "BP", "HP", "Notch", "LP" }) do if math.abs(mo - (i - 1) / 4) < 0.03 then return n end end end

  local function saike(track, d, x0, y, P, tname, four, linear, top, lfo)
    local pc, pr, pm = P["Cutoff"], P["Resonance"], P["Morph"]
    local c, q, mo = nat(track, d, pc), nat(track, d, pr), nat(track, d, pm)
    local fc = top * math.exp((1 - c) * LK)
    local U = u2()
    local function at(f, c1, m1) return U.svf_db(f, top * math.exp((1 - c1) * LK), q, m1) * (four and 2 or 1) end
    local band
    if lfo and not is_copy(d) and (lfo[1] > 0 or lfo[2] > 0) then
      local set = {}
      for i = -4, 4 do for j = -1, 1 do
        if (lfo[1] > 0 or i == 0) and (lfo[2] > 0 or j == 0) then set[#set + 1] = { math.max(0, math.min(1, c + lfo[1] * i / 4)), math.max(0, math.min(1, mo + lfo[2] * j)) } end
      end end
      band = function(f)
        local a, b = 99, -99
        for _, e in ipairs(set) do local v = at(f, e[1], e[2]); a, b = math.min(a, v), math.max(b, v) end
        return a, b
      end
    end
    plot(track, d, { x = x0 + 8, y = y, w = 204, hf = fc, hy = q, what = "cutoff / resonance", at = at, band = band, live = U.fview_lines(lfo and U.fview(track, d), c, mo),
      db = function(f) return U.svf_db(f, fc, q, mo) * (four and 2 or 1) end, start = function() return { c, q } end,
      move = function(v, dx, dy)
        r.TrackFX_SetParam(track, d.fx, pc, math.max(0, math.min(1, v[1] + dx * (HI - LO) / -LK)))
        r.TrackFX_SetParam(track, d.fx, pr, math.max(0, math.min(1, v[2] + dy)))
      end })
    if not linear then H.text(x0 + 202, "drawn as Linear", 3, GREY, y + 28, "r") end
    H.text(x0 + 204, hz(fc), 3, H.INK, y + 12, "r")
    return fc, mo, pc, pr, pm
  end
  local SKN
  local function draw_skf(track, d, x0)
    local P, y = params(track, d), H.M + 22
    local U = u2()
    if not SKN then SKN = {}; for _, g in ipairs(U.FLIST) do for i = 2, #g do SKN[g[i][1] + 1] = g[i][2] end end end
    local ty = fl(nat(track, d, P["Filter type"]) + 0.5)
    local fc, mo, pc, pr, pm = saike(track, d, x0, y, P, SKN, ty == 2, ty == 0 or ty == 2, 22050)
    pick(track, d, P["Filter type"], x0 + 16, y + 6, 104, SKN, U.FLIST, "filter")
    local pd, pb, po = P["Filter Drive (dB)"], P["Post Boost (dB)"], P["Oversampling"]
    grid(track, d, x0 + 218, y, 188, 126, 4, { { pc, "CUTOFF", hz(fc) }, { pr, "RESO", pct(track, d, pr) }, { pm, "MORPH", morph_name(mo) or pct(track, d, pm) },
      { nil }, { pd, "DRIVE", ("%.0f dB"):format(nat(track, d, pd)) }, { pb, "BOOST", ("%+.0f dB"):format(nat(track, d, pb)) } , w = 141 })

    for i, n in ipairs({ "LP", "BP", "HP", "BR" }) do
      if button(x0 + 218 + 146, y + 8 + (i - 1) * 14, 34, n, math.abs(mo - (i - 1) / 4) < 0.01) then set(track, d, pm, (i - 1) / 4, "morph " .. n) end
    end
    H.text(x0 + 218 + 163, "OVERSMP", 3, H.INK, y + 78, "c")
    pick(track, d, po, x0 + 218 + 146, y + 85, 34, OS, list(OS), "oversampling")
  end
  local MT = { "Linear", "MS-20", "Linear x2", "Moog", "Ladder" }
  local function draw_smf(track, d, x0)
    local P, y = params(track, d), H.M + 22
    local ty = fl(nat(track, d, P["Filter type"]) + 0.5)
    local fc, mo, pc, pr, pm = saike(track, d, x0, y, P, MT, ty == 2, ty == 0 or ty == 2, srate() / 2,
      { nat(track, d, P["Cutoff LFO amount"]), nat(track, d, P["Morph LFO amount"]) })
    pick(track, d, P["Filter type"], x0 + 16, y + 6, 84, MT, list(MT), "filter")
    local pd, pb = P["Drive (dB)"], P["Post Boost (dB)"]
    grid(track, d, x0 + 218, y, 146, 126, 3, { { pc, "CUTOFF", hz(fc) }, { pr, "RESO", pct(track, d, pr) }, { pm, "MORPH", morph_name(mo) or pct(track, d, pm) },
      { pd, "DRIVE", ("%.0f dB"):format(nat(track, d, pd)) }, { pb, "BOOST", ("%+.0f dB"):format(nat(track, d, pb)) }, { P["Inertia [ms]"], "INERTIA", ("%.0f ms"):format(nat(track, d, P["Inertia [ms]"])) } })

    local x = x0 + 370
    H.cell(x, y, 188, 126)
    local copy = is_copy(d)
    for i, n in ipairs({ "Cutoff", "Morph" }) do
      local yy = y + 34 + (i - 1) * 57
      H.text(x + 8, n:upper(), 3, H.INK, yy - 5); H.text(x + 8, "LFO", 3, GREY, yy + 5)
      local pa, ps, pp = P[n .. " LFO amount"], P[n .. " LFO speed [Hz]"], P[n .. " LFO phase [radian]"]
      knob(track, d, pa, "AMOUNT", x + 66, yy, pct(track, d, pa))
      knob(track, d, ps, "RATE", x + 104, yy, ("%.2f Hz"):format(nat(track, d, ps) / (copy and 1 or 2 * math.pi)))
      knob(track, d, pp, "L PHASE", x + 142, yy, ("%.0f deg"):format(math.deg(nat(track, d, pp)) % 360))
    end
    local po = P["Oversampling"]
    H.text(x + 171, "OS", 3, H.INK, y + 60, "c")
    local v = fl(nat(track, d, po) + 0.5)
    u2().pick(track, d, po, x + 160, y + 66, 22, v < 2 and "Off" or v .. "x", list(OS, 1), "oversampling")
  end


  local SY = { "Free", "1/16", "1/8", "1/4", "1/2", "1/1", "1/16 T", "1/8 T", "1/4 T", "1/2 T", "1/1 T", "1/16 .", "1/8 .", "1/4 .", "1/2 .", "1/1 ." }
  local SL = { { 0, "Free (ms)" }, { "Straight" }, { "Triplet" }, { "Dotted" } }
  for g = 0, 2 do for i = 1, 5 do SL[g + 2][i + 1] = { g * 5 + i, SY[g * 5 + i + 1] } end end
  local BEAT = { 0.25, 0.5, 1, 2, 4 }
  function M.qd_ms(sync, ms, bpm)
    if sync < 1 then return ms end
    return math.min(10000, 60000 / bpm * BEAT[(sync - 1) % 5 + 1] * (({ 1, 2 / 3, 1.5 })[(sync - 1) // 5 + 1]))
  end
  local function draw_qkd(track, d, x0)
    local P, y = params(track, d), H.M + 22
    local pd, ps, pf, pm, pw = P["Delay Time (ms)"], P["Tempo sync"], P["Feedback"], P["Mode"], P["Spread"]
    local sync = fl(nat(track, d, ps) + 0.5)
    local bpm = r.TimeMap_GetDividedBpmAtTime(r.GetPlayState() & 1 == 1 and r.GetPlayPosition() or r.GetCursorPosition())
    local ms = M.qd_ms(sync, nat(track, d, pd), bpm)
    local fb, spread, pong = nat(track, d, pf) / 100, nat(track, d, pw), nat(track, d, pm) > 0.5
    H.cell(x0 + 8, y, 204, 126)
    pick(track, d, ps, x0 + 16, y + 6, 60, SY, SL, "sync")
    if button(x0 + 80, y + 6, 60, pong and "Ping-Pong" or "Normal", pong) then set(track, d, pm, pong and 0 or 1, pong and "normal" or "ping-pong") end
    H.text(x0 + 204, ms >= 1000 and ("%.2f s"):format(ms / 1000) or ("%.0f ms"):format(fl(ms + 0.5)), 3, H.INK, y + 12, "r")
    local L, R, Y = x0 + 18, x0 + 202, y + 68
    line(L, Y, R, Y, 0xc3cbd4)
    H.text(L - 4, "L", 3, GREY, Y - 34, "c"); H.text(L - 4, "R", 3, GREY, Y + 34, "c")

    local n = math.max(5, math.min(24, fb > 0.01 and fb < 0.999 and math.ceil(math.log(0.01) / math.log(fb)) or fb >= 0.999 and 24 or 5))
    local span = ms * (n + 0.5)
    local wet, dry = nat(track, d, P["Wet"]) / 100, nat(track, d, P["Dry"]) / 100
    local function bar(t, l, rr, c)
      local xx = L + (R - L) * t / span
      if l > 0.004 then rect(xx, Y - 36 * l, xx + 2, Y, c) end
      if rr > 0.004 then rect(xx, Y, xx + 2, Y + 36 * rr, c) end
    end
    bar(0, dry, dry, GREY)
    local l, rr = pong and (spread > 0 and 1 - spread / 100 or 1) or 1, pong and (spread < 0 and 1 + spread / 100 or 1) or 1
    local hl, hr = not pong and spread > 0 and spread / 10 or 0, not pong and spread < 0 and -spread / 10 or 0
    local shown_n = 0
    for i = 1, n do
      local t = ms * i
      local a, b = l * wet, rr * wet
      if hl > 0 or hr > 0 then bar(t + hl * i, a, 0, BLUE); bar(t + hr * i, 0, b, BLUE) else bar(t, a, b, BLUE) end
      if math.max(a, b) > 0.01 then shown_n = i end
      l, rr = pong and rr * fb or l * fb, pong and l * fb or rr * fb
    end
    state(d).echo = shown_n

    state(d).hint = pong and math.abs(spread) < 1
    if state(d).hint then H.text(x0 + 14, "same on both sides: no bounce - turn SPREAD", 3, ORANGE, y + 118) end
    H.text(R, span >= 1000 and ("%.1f s"):format(span / 1000) or ("%.0f ms"):format(fl(span)), 3, GREY, y + 118, "r")
    local plp, php, pst = P["Low Pass"], P["High Pass"], P["Transpose"]
    local flp, fhp = math.exp(nat(track, d, plp)), math.exp(nat(track, d, php))
    local function n1(p, f) return (f or "%.0f %%"):format(nat(track, d, p)) end
    grid(track, d, x0 + 218, y, 310, 126, 6, {
      { pd, "TIME", sync > 0 and "(sync)" or ("%.0f ms"):format(fl(ms + 0.5)) }, { pf, "FEEDBACK", n1(pf) }, { pw, "SPREAD", ("%+.0f"):format(spread) }, { pst, "PITCH", ("%+.0f st"):format(nat(track, d, pst)) },
      { P["Dry"], "DRY", n1(P["Dry"]) }, { P["Wet"], "WET", n1(P["Wet"]) },
      { plp, "LOW PASS", flp >= 19990 and "off" or hz(flp) }, { P["Low Pass Q"], "LP Q", ("%.2f"):format(math.exp(nat(track, d, P["Low Pass Q"]))) },
      { php, "HIGH PASS", fhp <= 20.5 and "off" or hz(fhp) }, { P["High Pass Q"], "HP Q", ("%.2f"):format(math.exp(nat(track, d, P["High Pass Q"]))) },
      { P["Modulation amp"], "MOD", n1(P["Modulation amp"], "%.0f smp") }, { P["Modulation freq (Hz)"], "MOD RATE", n1(P["Modulation freq (Hz)"], "%.1f Hz") } })
  end


  local AR = { "Off", "Major", "Minor", "Fifths", "Octaves" }
  local function draw_avo(track, d, x0)
    local P, y = params(track, d), H.M + 22
    local pl, py = P["Buffer Length (ms)"], P["Tempo Sync (64th notes, 0 to disable)"]
    local sy = nat(track, d, py)
    local function e(n, l, f) return { P[n], l, (f or "%.0f %%"):format(nat(track, d, P[n])) } end
    grid(track, d, x0 + 8, y, 314, 104, 6, { { pl, "LENGTH", sy > 0 and "(sync)" or ("%.0f ms"):format(nat(track, d, pl)) }, { py, "SYNC", sy > 0 and ("%.0f/64"):format(sy) or "off" },
      e("Buffers", "BUFFERS", "%.0f"), e("Mix (%)", "MIX"), e("Threshold (%)", "THRESH"), e("Glitch Attack (%)", "ATTACK"),
      e("Repeat Probability (%)", "REPEAT"), e("Pitch Modulation Probability (%)", "OCT UP"), e("Reverse Probability (%)", "REVERSE"), e("Fadeout Probability (%)", "FADE"),
      e("Smooth Joins (ms)", "SMOOTH", "%.1f ms") })
    H.text(x0 + 8, "ARPEGGIO", 3, H.INK, y + 117)
    pick(track, d, P["Arpeggiator Mode"], x0 + 54, y + 111, 60, AR, list(AR), "arpeggio")
    H.text(x0 + 322, "the glitches fill what is quieter than THRESH", 3, GREY, y + 117, "r")
  end


  local NN = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
  local function draw_ton(track, d, x0)
    local P, y = params(track, d), H.M + 22
    local f = nat(track, d, P["Output frequency (Hz)"])
    H.cell(x0 + 8, y, 112, 126)
    H.text(x0 + 64, "THE TONE", 3, GREY, y + 10, "c")
    if f > 8 then
      local n = 69 + 12 * math.log(f / 440, 2)
      local k = fl(n + 0.5)
      H.big_text(x0 + 64, NN[k % 12 + 1] .. (k // 12 - 1), 30, H.INK, y + 52)
      H.text(x0 + 64, ("%.1f Hz"):format(f), 3, H.INK, y + 86, "c"); H.text(x0 + 64, ("%+.0f cents"):format(fl((n - k) * 100 + 0.5)), 3, GREY, y + 99, "c")
    else H.text(x0 + 64, "no pitch yet", 3, GREY, y + 58, "c") end
    local function db(p) local v = nat(track, d, p); return v <= -99.9 and "off" or ("%+.0f dB"):format(v) end
    local pf, pw, py, ps, po, p0, p1 = P["Amplitude Falloff (factor)"], P["Wet Mix (dB)"], P["Dry Mix (dB)"], P["Frequency Shift (st)"], P["max auto shift (octaves)"], P["auto shift min frequency (Hz)"], P["auto shift max frequency (Hz)"]
    grid(track, d, x0 + 126, y, 202, 126, 4, { { pw, "WET", db(pw) }, { py, "DRY", db(py) }, { pf, "FALLOFF", ("%.4f"):format(nat(track, d, pf)) }, { ps, "SHIFT", ("%+.0f st"):format(nat(track, d, ps)) },
      { po, "OCTAVES", ("%.0f"):format(nat(track, d, po)) }, { p0, "LOWEST", hz(nat(track, d, p0)) }, { p1, "HIGHEST", hz(nat(track, d, p1)) } })
  end


  local DIR = { "L+R", "Left", "Right", "Side L+R", "Side L", "Side R" }
  local function draw_awd(track, d, x0)
    local P, y = params(track, d), H.M + 22
    local lo, hi = nat(track, d, P["0% Wideness @ (dB)"]), nat(track, d, P["100% Wideness @ (dB)"])
    local mn, mx, rev = nat(track, d, P["Min Width (%)"]), nat(track, d, P["Max Width (%)"]), nat(track, d, P["Reverse Mode"]) > 0.5
    local now = nat(track, d, P["Current Wideness (%)"])
    H.cell(x0 + 8, y, 204, 126)
    local L, R, T, B = x0 + 34, x0 + 202, y + 12, y + 102
    local top = math.max(100, mx)
    local function X(db) return L + (R - L) * (math.max(-60, math.min(24, db)) + 60) / 84 end
    local function Y(w) return B - (B - T) * math.max(0, math.min(top, w)) / top end
    for _, db in ipairs({ -48, -24, 0, 24 }) do line(X(db), T, X(db), B, 0xdfe5ea); H.text(X(db), tostring(db), 3, GREY, B + 7, db == 24 and "r" or "c") end
    for _, w in ipairs({ 0, top == 100 and 50 or 100, top }) do line(L, Y(w), R, Y(w), 0xdfe5ea); H.text(L - 4, tostring(fl(w)), 3, GREY, Y(w), "r") end
    H.text(L, "width % over level dB", 3, GREY, y + 119)
    local pts = {}
    for i = 0, 84 do
      local v = hi == lo and (i - 60 >= hi and 1 or 0) or (i - 60 - lo) / (hi - lo)
      v = math.max(rev and 1 - mx / 100 or mn / 100, math.min(rev and 1 - mn / 100 or mx / 100, v))
      pts[#pts + 1] = X(i - 60); pts[#pts + 1] = Y((rev and 1 - v or v) * 100)
    end
    curve(pts, BLUE)
    line(L, Y(now), R, Y(now), ORANGE); H.text(R, ("now %.0f %%"):format(fl(now + 0.5)), 3, ORANGE, Y(now) + (Y(now) < T + 12 and 7 or -6), "r")
    grid(track, d, x0 + 218, y, 192, 126, 4, {
      { P["0% Wideness @ (dB)"], "FROM", ("%.0f dB"):format(lo) }, { P["100% Wideness @ (dB)"], "TO", ("%.0f dB"):format(hi) }, { P["Min Width (%)"], "MIN", ("%.0f %%"):format(mn) }, { P["Max Width (%)"], "MAX", ("%.0f %%"):format(mx) },
      { P["Attack (ms)"], "ATTACK", ("%.0f ms"):format(nat(track, d, P["Attack (ms)"])) }, { P["Release (ms)"], "RELEASE", ("%.0f ms"):format(nat(track, d, P["Release (ms)"])) },
      { P["Director HP (Hz)"], "SC HP", hz(nat(track, d, P["Director HP (Hz)"])) }, { P["Director LP (Hz)"], "SC LP", hz(nat(track, d, P["Director LP (Hz)"])) } })
    local x = x0 + 422; H.cell(x0 + 416, y, 94, 126)
    H.text(x, "LISTENS TO", 3, H.INK, y + 14.5); pick(track, d, P["Director"], x, y + 20.5, 82, DIR, list(DIR), "director")
    H.text(x, "MONO FROM", 3, H.INK, y + 47); pick(track, d, P["0% Signal"], x, y + 53, 82, DIR, list({ "L+R", "Left", "Right" }), "0 % signal")
    switch(track, d, P["Reverse Mode"], "Loud = narrow", x, y + 77.5, 82)
    switch(track, d, P["Preview Director"], "Preview SC", x, y + 101.5, 82)
  end


  local function pan_view(d, x, y, now, t_now)
    local s = state(d)
    s.h = s.h or {}
    if not s.last or t_now - s.last >= 0.03 then s.last = t_now; table.insert(s.h, 1, now); s.h[101] = nil end
    H.cell(x, y, 140, 126)
    local X, T, B = x + 70, y + 20, y + 118
    H.text(x + 10, "L", 3, GREY, y + 10, "c"); H.text(x + 130, "R", 3, GREY, y + 10, "c")
    H.text(X, math.abs(now) < 0.5 and "C" or now < 0 and ("L %.0f"):format(fl(-now + 0.5)) or ("R %.0f"):format(fl(now + 0.5)), 3, H.INK, y + 10, "c")
    line(X, T, X, B, 0xc3cbd4)
    local pts = {}
    for i, v in ipairs(s.h) do pts[#pts + 1] = X + v * 0.6; pts[#pts + 1] = B - (B - T) * (i - 1) / 100 end
    curve(pts, BLUE)
    dot(X + now * 0.6, B, 3, ORANGE)
  end
  local INP, MODE = { "Stereo", "Left", "Right" }, { "L to R", "R to L", "Bounce", "Random" }
  local REG = {}; for i = 0, 9 do REG[i + 1] = ("reg%02d"):format(i) end
  local SEND = { "Off", table.unpack(REG) }
  local function draw_apt(track, d, x0)
    local P, y = params(track, d), H.M + 22
    pan_view(d, x0 + 8, y, nat(track, d, P["Current Pan"]), r.time_precise())
    local m = fl(nat(track, d, P["Pan Mode"]) + 0.5)
    local function e(n, l, f) return { P[n], l, (f or "%.0f %%"):format(nat(track, d, P[n])) } end
    local no = m == 3 and "(no)"
    grid(track, d, x0 + 154, y, 238, 126, 5, { { P["Pan Step Size (%)"], "STEP", no or ("%.0f %%"):format(nat(track, d, P["Pan Step Size (%)"])) },
      { P["Random Step Size (%)"], "RANDOM", no or ("%.0f %%"):format(nat(track, d, P["Random Step Size (%)"])) }, e("Max Pan", "MAX"), e("Fade Time (ms)", "FADE", "%.0f ms"), e("Sloppiness (Transmitter Only)", "SLOPPY", "%.0f"),
      e("Sensitivity", "SENSE", "%.1f"), e("Min Pause Between Pans (ms)", "PAUSE", "%.0f ms"), e("Max Delay (ms)", "DELAY", "%.0f ms"), e("Look Ahead (ms)", "AHEAD", "%.0f ms") })
    local x = x0 + 404; H.cell(x0 + 398, y, 106, 126)
    for i, q in ipairs({ { "PAN", "Pan Mode", MODE }, { "INPUT", "Input", INP }, { "LISTENS TO", "Director", DIR }, { "SEND TO", "Send Pan Data To", SEND } }) do
      H.text(x, q[1], 3, H.INK, y + 8.5 + (i - 1) * 25.5); pick(track, d, P[q[2]], x, y + 13.5 + (i - 1) * 25.5, 94, q[3], list(q[3]), q[1]:lower())
    end
    switch(track, d, P["Preview Director"], "Preview SC", x, y + 108, 94)
  end
  local function draw_apr(track, d, x0)
    local P, y = params(track, d), H.M + 22
    pan_view(d, x0 + 8, y, nat(track, d, P["Current Pan"]), r.time_precise())
    local function e(n, l, f) return { P[n], l, (f or "%.0f %%"):format(nat(track, d, P[n])) } end
    grid(track, d, x0 + 154, y, 146, 126, 3, { e("Multiply Received Pan", "MULTIPLY", "x%.1f"), e("Max Pan", "MAX"), e("Sloppiness", "SLOPPY", "%.0f"), e("Max Delay (ms)", "DELAY", "%.0f ms"), e("Look Ahead (ms)", "AHEAD", "%.0f ms") })
    local x = x0 + 312; H.cell(x0 + 306, y, 88, 126)
    H.text(x, "FROM", 3, H.INK, y + 16.5); pick(track, d, P["Receive Pan Data From"], x, y + 21.5, 76, REG, list(REG), "from")
    H.text(x, "INPUT", 3, H.INK, y + 50); pick(track, d, P["Input"], x, y + 55, 76, INP, list(INP), "input")
    switch(track, d, P["Invert Received Pan"], "Invert", x, y + 81, 76)
    H.text(x, ("received %+.0f"):format(fl(nat(track, d, P["Received Pan"]) + 0.5)), 3, GREY, y + 109.5)
  end

  local DRAW = { qkf = draw_qkf, skf = draw_skf, smf = draw_smf, qkd = draw_qkd, avo = draw_avo, ton = draw_ton, awd = draw_awd, apt = draw_apt, apr = draw_apr }
  function M.draw(track, d, x0)
    local U = u2()
    if U.menu.guid and U.menu.shown then H.mouse.pressed = false end
    DRAW[d.st](track, d, x0)
    U.draw_menu(track, d)
  end
  return M
end
