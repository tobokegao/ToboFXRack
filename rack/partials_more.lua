-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)






local r = reaper
return function(H, S)
  local M = {}
  local W_ = 956
  M.KINDS = { { "Partials (Saike)", "par", W_ } }
  function M.kind(name) if name:find("Partials (Saike)", 1, true) or name:gsub("^JS: ", "") == "Partials" then return "par" end end
  function M.refuse() return false end
  function M.width(kind) if kind == "par" then return W_ end end
  function M.scope() return false end
  local GREY, BLUE, ORANGE, PALE = 0x56636f, 0x2f7fd6, 0xe0892f, 0xcfe0f3
  local fl = math.floor
  local function rd(v) return fl(v + 0.5) end
  local P_
  local function parts() if not P_ then for _, m in ipairs(S.mods) do if m.PARTS then P_ = m.PARTS end end end return P_ end
  local function z() return H.u(10000) / 10000 end
  local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

  local MODEL = { [0] = "Metal string", "Tube", "Beating", "Beam, open", "Beam, clamped", "Membrane", "Marimba", "Pan", "Vowels, male", "Vowels, female", "Developer", "Custom A - B", "Custom" }
  local MODE = { [0] = "Audio, notes set below", "Audio, MIDI notes", "MIDI: spike", "MIDI: noise burst", "MIDI: steady noise", "MIDI: samples" }
  local MITEMS, PITEMS = {}, {}
  for _, i in ipairs({ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12 }) do MITEMS[#MITEMS + 1] = { i, MODEL[i] } end
  for i = 0, 5 do PITEMS[#PITEMS + 1] = { i, MODE[i] } end
  local NOTE = { [0] = "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
  local function nname(n) n = rd(n); return NOTE[n % 12] .. (n // 12 - 1) end
  M.nname = nname
  local function secs(t) return t >= 9.95 and ("%.0f s"):format(t) or t >= 0.9995 and ("%.1f s"):format(t) or t >= 0.00995 and ("%.0f ms"):format(t * 1000) or ("%.1f ms"):format(t * 1000) end
  local function env_s(v) return 0.003 * 10 ^ v end
  local pc = function(v) return ("%.0f %%"):format(100 * v) end
  local pm = function(v) return ("%+.2f"):format(v) end

  function M.t60(d) return 3 * math.log(10) / 10 ^ d end
  local function cut_hz(v) return 22050 * math.exp(-7.00533560732 * (1 - v)) end
  M.cut_hz = cut_hz


  local ST = {}
  M.ST = ST
  local function store(track, d, P)
    local s = ST[d.guid]
    if not s then s = { A = {}, q = {}, t = 0, pg = 0, arr = 3, ab = 0 }; ST[d.guid] = s end
    local pe = P["Edits"]
    if not pe then return s end
    local now = r.time_precise()
    local ti = rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
    local function mine(b) local hb = r.gmem_read(b); return hb > 0 and now - hb < 1.5 and rd(r.gmem_read(b + 1)) == ti and rd(r.gmem_read(b + 2)) == d.fx end
    if s.b and not mine(s.b) then s.b = nil end
    if not s.b and now - s.t > 0.1 then
      s.t = now; s.rev = nil
      local ed, best = rd((r.TrackFX_GetParam(track, d.fx, pe))), nil
      for i = 0, 63 do local b = 31400000 + i * 8192; if mine(b) then if rd(r.gmem_read(b + 4)) == ed then best = b; break end; best = best or b end end
      s.b = best
    end
    local b = s.b
    if not b then return s end
    if r.gmem_read(b + 6) == r.gmem_read(b + 7) then
      if #s.q > 0 then
        local n = math.min(500, #s.q)
        for i = 1, n do r.gmem_write(b + 14 + i * 2, s.q[i][1]); r.gmem_write(b + 15 + i * 2, s.q[i][2]) end
        r.gmem_write(b + 8, n); r.gmem_write(b + 6, r.gmem_read(b + 6) + 1)
        if n == #s.q then s.q = {} else table.move(s.q, n + 1, #s.q + n, 1) end
        s.hold = now + 0.12
      else
        if s.pend then
          r.Undo_BeginBlock2(0)
          r.TrackFX_SetParam(track, d.fx, pe, ((r.TrackFX_GetParam(track, d.fx, pe)) + 1) % 16777216)
          r.Undo_EndBlock2(0, "Tobo FX Rack: Partials " .. s.pend, 2)
          s.pend = nil
        end
        local rev = r.gmem_read(b + 5)
        if rev ~= s.rev and now > (s.hold or 0) then
          s.rev = rev
          s.pic = {}
          for i = 1, 511 do local a = r.gmem_read(b + 1200 + i); if a > 0 then s.pic[#s.pic + 1] = { i, a, r.gmem_read(b + 1712 + i) } end end
          s.dhz = r.gmem_read(b + 13)
          for i = 0, 511 do s.A[i] = r.gmem_read(b + 2224 + i) end
        end
      end
    end
    s.pk = math.max(r.gmem_read(b + 10), (s.pk or 0) * 0.97)
    s.tun = r.gmem_read(b + 12) > 0.5
    return s
  end


  local G
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if G and (moved or not has[G.guid]) then G = nil end end
  local function press(x, y, w, h) if H.mouse.pressed and not G and not H.busy() and H.hit_rect(x, y, w, h) then H.mouse.pressed = false; return true end end
  local function beside(x, y, h, s, c) H.label_box(x, y, H.measure(s, 3) / z() + 1, h, s, 3, c) end
  local function btn(x, y, w, s, on, h)
    h = h or 12
    H.box(x, y, w, h, on and H.ONC or H.WHITE); H.label_box(x, y, w, h, s, 3, H.INK)
    return press(x, y, w, h)
  end
  local function set(track, d, p, v, what) r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, p, v); r.Undo_EndBlock2(0, "Tobo FX Rack: Partials " .. what, -1) end
  local function switch(track, d, P, nm, label, x, y, w)
    local p = P[nm]; if not p then return end
    local on = parts().nat(track, d, p) > 0.5
    if btn(x, y, w, label, on) then set(track, d, p, on and 0 or 1, label:lower() .. (on and " off" or " on")) end
  end
  local function choose(track, d, p, x, y, w, id, text, items, v, what, lw)
    H.box(x, y, w, 12, H.WHITE); H.label_box(x, y, w - 8, 12, text, 3, H.INK)
    local ax, ay = parts().px(x + w - 8, y + 4.5)
    r.ImGui_DrawList_AddTriangleFilled(H.dl(), ax, ay, ax + H.u(5), ay, ax + H.u(2.5), ay + H.u(3), H.col(H.INK))
    if press(x, y, w, 12) then H.open_list("par" .. id, x, y, w, 12, lw or w, items, v, function(k) set(track, d, p, k, what) end) end
  end


  local LO, HI = math.log(40), math.log(20000)
  local FR = 171
  local function picture(track, d, s, x, y, w, h)
    local A = parts()
    local L, R, T, B = x, x + w, y, y + h - 9
    local function X_of(f) return L + (R - L) * (math.log(f) - LO) / (HI - LO) end
    for _, g in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do A.line(X_of(g[1]), T, X_of(g[1]), B, 0xdfe5ea); H.text(X_of(g[1]), g[2], 3, GREY, B + 5, "c") end
    A.line(L, B, R, B, 0xc3cbd4)
    if not s.pic then
      H.text((L + R) / 2, A.is_copy(d) and "waiting for Partials ..." or "the fixed copy shows its partials", 3, H.INK, (T + B) / 2, "c"); return
    end
    local top = 1e-12
    for _, q in ipairs(s.pic) do top = math.max(top, q[2]) end
    local n = 0.5 * A.srate() / FR
    local px1, lastx = 1 / z(), -1
    local col, order = {}, {}
    for _, q in ipairs(s.pic) do
      local f = q[1] * s.dhz
      if f >= 40 and f <= 20000 then
        local c = fl(X_of(f) / (2 * px1))
        local db = 20 * math.log(q[2] / top, 10)
        local e = col[c]; if not e then e = { -99, -99 }; col[c] = e; order[#order + 1] = c end
        e[1] = math.max(e[1], db); e[2] = math.max(e[2], db + 20 * n * math.log(math.max(1e-9, q[3]), 10))
      end
    end
    s.bars = #order
    s.left = nil
    for _, c in ipairs(order) do
      local e, bx = col[c], c * 2 * px1
      local function Y(v) return T + 2 + (B - T - 2) * clamp(-v / 60, 0, 1) end
      A.rect(bx, Y(e[1]), bx + 2 * px1, B, PALE); if e[2] > -60 then A.rect(bx, Y(e[2]), bx + 2 * px1, B, BLUE) end
      s.left = math.max(s.left or -99, e[2])
    end
    H.text(L, "now", 3, 0x7ea6d0, T + 4); H.text(L, "0.5 s on", 3, BLUE, T + 13)
  end


  local ARR = { { "RATIO", -1, 1 }, { "SHIFT", -50, 50 }, { "DECAY", -256, 0 }, { "LEVEL", -72, 0 } }
  M.ARR = ARR
  local function arrays(track, d, s, x, y, w, h, two)
    local A = parts()
    for i, a in ipairs(ARR) do if btn(x + (i - 1) * 37, y, 35, a[1], s.arr == i - 1, 11) then s.arr = i - 1 end end
    if two then for k = 0, 1 do if btn(x + w - 34 + k * 18, y, 16, k == 0 and "A" or "B", s.ab == k, 11) then s.ab = k end end else s.ab = 0 end
    local a = ARR[s.arr + 1]
    local T, B, cw = y + 15, y + h, w / 64
    s.ag = { x = x, T = T, B = B, cw = cw }
    if not s.A[0] then return end
    local base = (s.arr * 2 + s.ab) * 64
    local function Y(v) return B - (B - T) * clamp((v - a[2]) / (a[3] - a[2]), 0, 1) end
    A.rect(x, T, x + w, B, H.WHITE)
    local zero = a[2] == -a[3] and Y(0) or B
    if zero ~= B then A.line(x, zero, x + w, zero, 0xc3cbd4) end
    for k = 0, 63 do
      if two then local o = Y(s.A[(s.arr * 2 + 1 - s.ab) * 64 + k]); A.rect(x + k * cw, o, x + (k + 1) * cw - 0.6, o + 0.7, ORANGE) end
      local v = Y(s.A[base + k])
      A.rect(x + k * cw, math.min(v, zero), x + (k + 1) * cw - 0.6, math.max(v, zero, math.min(v, zero) + 0.7), BLUE)
    end
    local mk = fl((H.mouse.x / z() - x) / cw)
    if mk >= 0 and mk < 64 and H.hit_rect(x, T, w, B - T) or G and G.arr then
      mk = clamp(mk, 0, 63)
      local v = s.A[base + mk]
      local t = s.arr == 0 and ("%+.2f x"):format((v < 0 and -1 or 1) * (3 * v * v - 2 * v * v * math.abs(v))) or s.arr == 1 and ("%+.1f Hz"):format(v) or s.arr == 2 and secs(3 * math.log(10) / (1 - v)) or (v < -71.99 and "off" or ("%.1f dB"):format(v))
      H.text(x + 2, ("%d: %s"):format(mk + 1, t), 3, H.INK, T + 5)
    end
    if press(x, T, w, B - T) then
      local lk, lv
      G = { guid = d.guid, arr = true, step = function()
        local k = clamp(fl((H.mouse.x / z() - x) / cw), 0, 63)
        local v = a[2] + (a[3] - a[2]) * clamp((B - H.mouse.y / z()) / (B - T), 0, 1)
        if a[2] == -a[3] and math.abs(v) < 0.03 * a[3] then v = 0 end
        local function put(i, n) if s.A[base + i] ~= n then s.A[base + i] = n; s.q[#s.q + 1] = { base + i, n } end end
        if lk and math.abs(k - lk) > 1 then for i = math.min(k, lk) + 1, math.max(k, lk) - 1 do put(i, lv + (v - lv) * (i - lk) / (k - lk)) end end
        put(k, v); lk, lv = k, v
      end, done = function() s.pend = a[1]:lower() .. " of the partials" end }
      G.step()
    end
  end


  local FIX = {}
  for i, w in ipairs({ "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12" }) do FIX[i] = "Midi note " .. w end
  local K0, K1 = 24, 108
  local BLACK = { [1] = true, [3] = true, [6] = true, [8] = true, [10] = true }
  local WX, nw = {}, 0
  for n = K0, K1 do if not BLACK[n % 12] then WX[n] = nw; nw = nw + 1 end end
  local function keys(track, d, s, P, x, y, w, h)
    local A = parts()
    local on, kw, bw, bl = {}
    x, kw, bw, bl = A.keys_at(x, w, nw); w = kw * nw
    local fixed = rd(A.nat(track, d, P["Impulse mode"]) - 0.5) < 0.5 and A.nat(track, d, P["Impulse mode"]) < 1
    local many = A.nat(track, d, P["12 Voices"]) > 0.5
    if s.b then for i = 0, 11 do local n = rd(r.gmem_read(s.b + 1024 + i)); if n > 0 and (i < 5 or many) then on[n] = true end end
    elseif fixed then for i = 1, 5 do on[rd(A.nat(track, d, P[FIX[i]]))] = true end end
    s.on = on
    A.rect(x, y, x + w, y + h, H.WHITE)
    for n, i in pairs(WX) do
      if on[n] then A.rect(x + i * kw, y, x + (i + 1) * kw, y + h, ORANGE) end
      A.line(x + i * kw, y, x + i * kw, y + h, n % 12 == 0 and 0x8a97a3 or 0xd3dae0)
    end
    A.line(x, y + h, x + w, y + h, 0xc3cbd4)
    local function bx(n) return x + (WX[n - 1] + 1) * kw - bl end
    for n = K0, K1 do if BLACK[n % 12] then A.rect(bx(n), y, bx(n) + bw, y + h * 0.6, on[n] and ORANGE or H.INK) end end
    s.kg = { x = x, y = y, kw = kw, h = h, bx = bx }
    if not H.hit_rect(x, y, w, h) then return fixed end
    local mx, my, hit = H.mouse.x / z(), H.mouse.y / z(), nil
    if my < y + h * 0.6 then for n = K0, K1 do if BLACK[n % 12] and mx >= bx(n) and mx < bx(n) + bw then hit = n end end end
    if not hit then for n, i in pairs(WX) do if mx >= x + i * kw and mx < x + (i + 1) * kw then hit = n end end end
    if hit then s.over = { hit, r.time_precise() } end
    if hit and fixed and press(x, y, w, h) then
      local free
      for i = 1, many and 12 or 5 do
        local v = rd(A.nat(track, d, P[FIX[i]]))
        if v == hit then set(track, d, P[FIX[i]], 0, "note " .. nname(hit) .. " off"); return fixed end
        if v == 0 and not free then free = i end
      end
      if free then set(track, d, P[FIX[free]], hit, "note " .. nname(hit) .. " on") else M.msg = { r.time_precise(), many and "all 12 notes are used" or "all 5 notes are used (12 VOICES)" } end
    end
    return fixed
  end


  local function envelope(track, d, s, P, nm, id, x, y, w, h, on)
    local A = parts()
    local pa, pd, ps, pr = P[nm .. "Attack"], P[nm .. "Decay"], P[nm .. "Sustain"], P[nm .. "Release"]
    local a, dc, su, re = A.nat(track, d, pa), A.nat(track, d, pd), A.nat(track, d, ps), A.nat(track, d, pr)
    local c = on and BLUE or 0xb4bfc9
    local T, B, k = y + 3, y + h, (w - 14) / 8
    local xa = x + k * a; local xd = xa + k * dc; local xs = xd + 14; local xr = xs + k * re
    local ys = B - (B - T) * su
    A.line(x, B, x + w, B, 0xc3cbd4)
    local pts = {}
    local function seg(x0, y0, x1, y1) for i = 0, 12 do local t = i / 12; pts[#pts + 1] = x0 + (x1 - x0) * t; pts[#pts + 1] = y1 + (y0 - y1) * (math.exp(-3 * t) - math.exp(-3) * t) end end
    seg(x, B, xa, T); seg(xa, T, xd, ys); pts[#pts + 1] = xs; pts[#pts + 1] = ys; seg(xs, ys, xr, B)
    for i = 1, #pts - 3, 2 do A.curve({ pts[i], pts[i + 1], pts[i + 2], pts[i + 3] }, c, 1.6 * H.LNp()) end
    local pt = { { xa, T, pa }, { xd, ys, pd, ps }, { xr, B, pr } }
    for _, q in ipairs(pt) do
      local px, py = A.px(q[1], q[2])
      r.ImGui_DrawList_AddCircleFilled(H.dl(), px, py, H.u(3), H.col(H.WHITE), 0); r.ImGui_DrawList_AddCircle(H.dl(), px, py, H.u(3), H.col(on and H.INK or 0xb4bfc9), 0, H.LNp())
    end
    s["env" .. id] = pt
    local mx, my = H.mouse.x / z(), H.mouse.y / z()
    if H.hit_rect(x - 4, y - 2, w + 8, h + 6) and H.mouse.pressed and not G and not H.busy() then
      local best, bd
      for i, q in ipairs(pt) do local e = (q[1] - mx) ^ 2 + (q[2] - my) ^ 2; if not bd or e < bd then best, bd = i, e end end
      H.mouse.pressed = false
      local q, x0, y0, v0, s0 = pt[best], mx, my, A.nat(track, d, pt[best][3]), su
      G = { guid = d.guid, step = function()
        local f = H.mouse.shift and 0.25 or 1
        r.TrackFX_SetParam(track, d.fx, q[3], clamp(v0 + (H.mouse.x / z() - x0) / k * f, 0, best == 1 and 2 or 3))
        if q[4] then r.TrackFX_SetParam(track, d.fx, q[4], clamp(s0 - (H.mouse.y / z() - y0) / (B - T) * f, 0, 1)) end
      end, done = function() r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: Partials " .. (nm == "" and "envelope" or "filter envelope"), 2) end }
    end
    H.text(x, "A " .. secs(env_s(a)), 3, on and H.INK or GREY, B + 8); H.text(x + w * 0.36, "D " .. secs(env_s(dc)), 3, on and H.INK or GREY, B + 8)
    H.text(x, "S " .. pc(su), 3, on and H.INK or GREY, B + 18); H.text(x + w * 0.36, "R " .. secs(env_s(re)), 3, on and H.INK or GREY, B + 18)
  end



  local KN = {
    dark = { "DARK", "Inverse Brightness", pc, "Brightness vel" },
    pos = { "POSITION", "Relative position", pc, "Position velocity sensitivity" },
    damp = { "DAMP", "Damping", function(v) return secs(M.t60(v)) end, "Damping velocity sensitivity", "Damping release mod" },
    hi = { "HI DAMP", "Frequency Dependent Damping", function(v) return pc((v + 6) / 5) end, "Frequency dependent damping velocity sensitivity", "Frequency dependent damping release mod" },
    inh = { "INHARM", "Inharmonic", function(v) return pc((v + 4) / 4) end, "Inharmonicity velocity sensitivity", "Inharmonicity release mod" },
    exp = { "CURVE", "Stiffness Exponent", function(v) return ("%.2f"):format(v) end },
    uni = { "UNISON", "Modulation 2", function(v) return ("%.2f"):format(v) end, "Modulation 2 velocity sensitivity" },
    flu = { "CHORUS", "Modulation", function(v) return ("%.2f"):format(v) end, "Modulation velocity sensitivity" },
    fb = { "FEEDBACK", "Forced feedback (TD only)", function(v) return ("%.1f"):format(v) end, "Forced feedback Velocity Sensitivity (USE AT YOUR OWN RISK)" },
    stiff = { "STIFF", "Stiffness", function(v) return ("%.2f"):format(v) end },
    pitch = { "PITCH", "Large pitch bend", function(v) return ("%+.1f st"):format(v) end },
    glide = { "GLIDE", "Glide [10-1000ms]", function(v) return secs(10 ^ (2 * v - 2.5)) end },
    cut = { "CUTOFF", "Filter Cutoff", function(v) return parts().hz(cut_hz(v)) end, "Filter Cutoff Velocity Sensitivity" },
    fenv = { "ENV", "Filter Envelope", function(v) return ("%+.0f %%"):format(100 * v) end, "Filter Envelope Velocity Sensitivity" },
  }
  M.KN = KN
  local function kn(track, d, s, P, id, cx, cy)
    local A, e = parts(), KN[id]
    local nm = s.pg == 0 and e[2] or e[3 + s.pg]
    if not nm or not P[nm] then

      H.text(cx, e[1], 3, 0xb4bfc9, cy - 19, "c"); H.text(cx, "-", 3, 0xb4bfc9, cy, "c"); return
    end
    A.knob(track, d, P[nm], e[1], cx, cy, (s.pg == 0 and e[3] or pm)(A.nat(track, d, P[nm])))
  end

  function M.draw(track, d, x0)
    local A = parts()
    if H.list_open() then H.mouse.pressed = false; H.mouse.rpressed = false end
    local P = A.params(track, d)
    local nat = A.nat
    local s = store(track, d, P)
    s.P, s.x0 = P, x0
    local y = H.M + 22
    local mode, model = clamp(fl(nat(track, d, P["Impulse mode"])), 0, 5), rd(nat(track, d, P["model"]))
    local stft = nat(track, d, P["STFT"]) > 0.5
    local copy = P["Edits"] ~= nil


    local x, w = x0 + 8, 262
    H.cell(x, y, w, 126)
    choose(track, d, P["model"], x + 6, y + 5, 92, "model", MODEL[model] or "?", MITEMS, model, "model", 92)
    if s.over and r.time_precise() - s.over[2] < 0.1 then H.text(x + w - 8, nname(s.over[1]), 3, H.INK, y + 11, "r")
    elseif s.tun then if btn(x + w - 78, y + 5, 70, "Clear tuning", false) then s.q[#s.q + 1] = { 1400, 1 }; s.pend = "tuning cleared" end
    elseif M.msg and r.time_precise() - M.msg[1] < 2.5 then H.text(x + w - 8, M.msg[2], 3, ORANGE, y + 11, "r")
    else H.text(x + w - 8, mode == 0 and "press the notes below" or "notes by MIDI", 3, H.INK, y + 11, "r") end
    if (model == 11 or model == 12) and s.b then arrays(track, d, s, x + 8, y + 21, w - 16, 80, model == 11)
    else picture(track, d, s, x + 8, y + 21, w - 16, 80) end
    keys(track, d, s, P, x + 8, y + 106, w - 16, 14)


    x, w = x0 + 276, 262
    H.cell(x, y, w, 126)
    choose(track, d, P["Impulse mode"], x + 6, y + 5, 112, "mode", MODE[mode], PITEMS, mode, "mode", 112)
    for i, t in ipairs({ "Value", "Velocity", "Release" }) do local bx = x + 124 + ({ 0, 40, 86 })[i]; if btn(bx, y + 5, ({ 38, 44, 44 })[i], t, s.pg == i - 1) then s.pg = i - 1 end end
    local row1 = { "dark", "pos", "damp", "hi", "inh", "pitch" }
    local row2 = { "exp", stft and "uni" or "fb", stft and "flu" or "stiff" }
    for i, k in ipairs(row1) do kn(track, d, s, P, k, x + 24 + (i - 1) * 43, y + 44) end
    for i, k in ipairs(row2) do kn(track, d, s, P, k, x + 24 + (i - 1) * 43, y + 99) end
    if nat(track, d, P["Mono Glide"]) > 0.5 then kn(track, d, s, P, "glide", x + 24 + 3 * 43, y + 99) end
    local bx = x + 176
    if btn(bx, y + 80, 43, "Spectral", stft) and not stft then set(track, d, P["STFT"], 1, "spectral") end
    if btn(bx + 46, y + 80, 32, "Time", not stft) and stft then set(track, d, P["STFT"], 0, "time domain") end
    if stft then
      local v = rd(nat(track, d, P["fft size"]))
      local it = {}; for i = 0, 4 do it[i + 1] = { i, ("FFT %d"):format(128 << i) } end
      choose(track, d, P["fft size"], bx, y + 95, 78, "fft", ("FFT %d"):format(128 << v), it, v, "FFT size")
    else
      local v = rd(nat(track, d, P["Partials"]) / 16) * 16
      choose(track, d, P["Partials"], bx, y + 95, 78, "np", v .. " partials", { { 16, "16 partials" }, { 32, "32 partials" }, { 48, "48 partials" }, { 64, "64 partials" } }, v, "partials")
    end
    if mode == 5 then switch(track, d, P, "Follow note", "Follow note", bx, y + 110, 78)
    else switch(track, d, P, "Bandpass Resonators", "Thin", bx, y + 110, 78) end


    x, w = x0 + 544, 162
    H.cell(x, y, w, 126)
    local fon, feon = nat(track, d, P["Filter On"]) > 0.5, nat(track, d, P["Filter Envelope On"]) > 0.5
    switch(track, d, P, "Filter On", "Filter", x + 6, y + 5, 42)
    switch(track, d, P, "Filter Envelope On", "Envelope", x + 52, y + 5, 52)
    kn(track, d, s, P, "cut", x + 24, y + 44); kn(track, d, s, P, "fenv", x + 24, y + 99)
    envelope(track, d, s, P, "Filter ", 2, x + 54, y + 26, 98, 68, not copy or fon and feon)
    x, w = x0 + 712, 112
    H.cell(x, y, w, 126)
    local eon = nat(track, d, P["Use Envelopes"]) > 0.5
    switch(track, d, P, "Use Envelopes", "Loudness", x + 6, y + 5, 52)
    local ey = 26
    if mode == 5 then

      ey = 52
      for i = 0, 3 do
        local bx2, by2 = x + 8 + i * 25, y + 21
        local sec = s.b and r.gmem_read(s.b + 1060 + i * 33) or 0
        A.rect(bx2, by2, bx2 + 22, by2 + 14, H.WHITE)
        if sec > 0 then for k = 0, 31 do local v = math.min(1, r.gmem_read(s.b + 1061 + i * 33 + k)); A.rect(bx2 + k * 0.6875, by2 + 7 - 6 * v, bx2 + (k + 1) * 0.6875, by2 + 7.6 + 6 * v, BLUE) end
        else H.text(bx2 + 11, tostring(i + 1), 3, GREY, by2 + 7, "c") end
      end
      H.text(x + w / 2, "drop files in its own window", 3, H.INK, y + 42, "c")
    end
    envelope(track, d, s, P, "", 1, x + 8, y + ey, 96, 94 - ey, not copy or eon and mode > 0)


    x, w = x0 + 830, 118
    H.cell(x, y, w, 126)
    local up = P["Input"] and 0 or 12
    A.knob(track, d, P["Spin depth"], "SPIN", x + 22, y + 31 + up, ("%.2f m"):format(nat(track, d, P["Spin depth"])))
    A.knob(track, d, P["Spin freq"], "TURNS", x + 60, y + 31 + up, ("%.1f Hz"):format(nat(track, d, P["Spin freq"])))
    if s.pk then
      local db = 20 * math.log(math.max(1e-6, s.pk), 10)
      H.text(x + 96, "PEAK", 3, H.INK, y + 12, "c"); H.text(x + 96, db > -99 and ("%.0f dB"):format(db) or "-", 3, db > 0 and ORANGE or H.INK, y + 24, "c")
    end
    local L = { { "Stereo-ize", "Stereo" }, { "Legacy mode", "Loud lows" }, { "12 Voices", "12 voices" }, { "Mono Glide", "Mono" }, { "MIDI Through", "MIDI thru" } }
    for i, e in ipairs(L) do switch(track, d, P, e[1], e[2], x + 6 + ((i - 1) % 2) * 54, y + 58 + 2.5 * up + ((i - 1) // 2) * 16, 52) end
    if copy then
      local v = rd(nat(track, d, P["Input"]))
      if btn(x + 60, y + 90, 52, v == 1 and "In: L + R" or "In: left", v == 1) then set(track, d, P["Input"], 1 - v, v == 1 and "input: left" or "input: left + right") end
      local bn = rd(nat(track, d, P["Bend Range"]))
      local it = {}; for i = 0, 12 do it[i + 1] = { i, ("Bend %d st"):format(i) } end
      choose(track, d, P["Bend Range"], x + 6, y + 106, 106, "bend", ("Pitch bend: %d st"):format(bn), it, bn, "bend range")
    end

    if G and G.guid == d.guid then G.step(); if not H.mouse.down then local g = G; G = nil; g.done() end end
  end

  return M
end
