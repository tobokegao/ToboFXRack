-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)



local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = { { "Satan verb", "svb", 714 }, { "Swellotron", "swl", 700 } }
  function M.kind(name) for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end
  function M.refuse() return false end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope() return false end
  local GREY, BLUE, ORANGE, PALE = 0x8a97a3, 0x2f7fd6, 0xe0892f, 0xcfe0f3
  local fl = math.floor
  local P_, U_
  local function parts() if not P_ then for _, m in ipairs(S.mods) do if m.PARTS then P_ = m.PARTS end end end return P_ end
  local function u2() if not U_ then for _, m in ipairs(S.mods) do if m.svf_db and m.pick then U_ = m end end end return U_ end
  local ST = {}
  M.ST = ST
  local function state(d) local s = ST[d.guid] or {}; ST[d.guid] = s; return s end
  local LO, HI = math.log(20), math.log(20000)
  local function db(x) return 20 * math.log(math.max(1e-9, x), 10) end
  local function secs(t) return t >= 10 and ("%.0f s"):format(t) or t >= 0.9995 and ("%.1f s"):format(t) or ("%.0f ms"):format(t * 1000) end


  function M.sview(track, d)
    local ti = fl(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") + 0.5)
    ti = ti > 0 and ti - 1 or -1
    local b = 33533000 + (math.abs(ti * 11 + d.fx) % 64) * 320
    if r.time_precise() - r.gmem_read(b) > 0.5 or fl(r.gmem_read(b + 1) + 0.5) ~= ti or fl(r.gmem_read(b + 2) + 0.5) ~= d.fx then return end
    local t = { bands = {}, n = fl(r.gmem_read(b + 3) + 0.5), at = b, out = r.gmem_read(b + 4) }
    for i = 1, 96 do t.bands[i] = r.gmem_read(b + 7 + i) end
    return t
  end


  local function plot(d, v, gx, gy, GW, top, bot, weigh)
    local A, s = parts(), state(d)
    H.cell(gx, gy, GW, 126)
    local L, R, T, B = gx + 10, gx + GW - 10, gy + 14, gy + 110
    local function X_of(f) return L + (R - L) * (math.log(f) - LO) / (HI - LO) end
    local function Y_of(x) return T + (B - T) * (top - math.max(bot, math.min(top, x))) / (top - bot) end
    for _, g in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do
      A.line(X_of(g[1]), T, X_of(g[1]), B, 0xdfe5ea); H.text(X_of(g[1]), g[2], 3, GREY, B + 6, "c")
    end
    s.loud = nil
    if v then
      local pts, was = {}, s.show or {}
      for i = 1, 96 do
        local f = math.exp(LO + (HI - LO) * (i - 0.5) / 96)
        local x = math.max(bot, db(v.bands[i]) + (weigh and weigh(f) or 0))
        x = math.max(x, (was[i] or bot) - 2.5)
        was[i] = x
        s.loud = math.max(s.loud or -999, x)
        if x > bot then A.rect(L + (R - L) * (i - 1) / 96, Y_of(x), L + (R - L) * i / 96, B, PALE) end
        pts[#pts + 1] = X_of(f); pts[#pts + 1] = Y_of(x)
      end
      s.show = was

      for i = 1, #pts - 3, 2 do
        if pts[i + 1] < B or pts[i + 3] < B then A.curve({ pts[i], pts[i + 1], pts[i + 2], pts[i + 3] }, BLUE, 1.4 * H.LNp()) end
      end
    else s.show = nil end
    A.line(L, B, R, B, 0xc3cbd4)
    return L, R, T, B, X_of, Y_of
  end


  local RATIO = math.log(20 / 22050)
  function M.sv_hz(v, sr) return 0.99 * math.exp((1 - v) * RATIO) * sr / 2 end

  function M.sv_semis(s) return 12 * math.log((2 + s) / 2, 2) end
  function M.sv_t60(bleed, sr) return bleed <= 0.001 and 0 or 3 / -math.log(0.99 * bleed, 10) * 2048 / sr end
  local function env_ms(v, a, b) return math.exp((math.log(b) - math.log(a)) * v + math.log(a)) end
  local function draw_svb(track, d, x0)
    local A, s = parts(), state(d)
    local P, y, sr = A.params(track, d), H.M + 22, A.srate()
    local nat = A.nat
    local pl, ph = P["Lowpass"], P["Highpass"]
    local vl, vh = nat(track, d, pl), nat(track, d, ph)
    local fl_, fh = M.sv_hz(vl, sr), M.sv_hz(vh, sr)
    local function filt(f)
      return (vl < 1 and -10 * math.log(1 + (f / fl_) ^ 12, 10) or 0) + (vh > 0 and -10 * math.log(1 + (fh / f) ^ 12, 10) or 0)
    end
    local v = M.sview(track, d)
    s.v = v
    local gx, GW = x0 + 8, 204
    local L, R, T, B, X_of, Y_of = plot(d, v, gx, y, GW, 6, -66, filt)
    H.text(L, ("HP %s"):format(vh > 0 and A.hz(fh) or "off"), 3, H.INK, y + 8)
    H.text(R, ("LP %s"):format(vl < 1 and A.hz(fl_) or "off"), 3, H.INK, y + 8, "r")
    if not v then H.text((L + R) / 2, A.is_copy(d) and "no sound yet" or "the fixed copy shows its spectrum", 3, GREY, B - 10, "c") end
    local pts, NP = {}, math.max(60, fl(H.u(R - L) / 1.3))
    for i = 0, NP do local f = math.exp(LO + (HI - LO) * i / NP); local x = filt(f); if x > -66 then pts[#pts + 1] = X_of(f); pts[#pts + 1] = Y_of(x) end end
    A.curve(pts, ORANGE, 1.6 * H.LNp())

    local z0 = H.u(10000) / 10000
    local pt = { { p = ph, v = vh, x = X_of(math.max(20, math.min(20000, fh))), what = "highpass" }, { p = pl, v = vl, x = X_of(math.max(20, math.min(20000, fl_))), what = "lowpass" } }
    for _, q in ipairs(pt) do
      local a, b = A.px(q.x, Y_of(-3))
      r.ImGui_DrawList_AddCircleFilled(H.dl(), a, b, H.u(3.5), H.col(H.WHITE), 0)
      r.ImGui_DrawList_AddCircle(H.dl(), a, b, H.u(3.5), H.col(H.INK), 0, H.LNp())
    end
    s.view = { hx = pt[1].x, lx = pt[2].x, y = Y_of(-3), L = L, R = R }
    if H.mouse.pressed and not H.busy() and H.hit_rect(gx, T - 3, GW, B - T + 6) then
      H.mouse.pressed = false
      local mx = H.mouse.x / z0
      local q = math.abs(mx - pt[1].x) < math.abs(mx - pt[2].x) and pt[1] or pt[2]
      s.drag = { x = H.mouse.x, v = q.v, p = q.p, what = q.what }
    end
    if s.drag then
      local g = s.drag
      if H.mouse.down then r.TrackFX_SetParam(track, d.fx, g.p, math.max(0, math.min(1, g.v + (H.mouse.x - g.x) / ((R - L) * z0) * (HI - LO) / -RATIO)))
      else r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. g.what, 2); s.drag = nil end
    end

    local function e(nm, l, txt) return { P[nm], l, txt or A.pct(track, d, P[nm]) } end
    local di, sh = nat(track, d, P["Input Distortion"]), nat(track, d, P["Spectral Shift"])
    local x = x0 + 218

    H.cell(x, y, 292, 126)
    A.knob(track, d, P["Dry/Wet"], "MIX", x + 30, y + 42, A.pct(track, d, P["Dry/Wet"]), 16)
    A.knob(track, d, P["Spectral Bleed"], "BLEED", x + 82, y + 42, secs(M.sv_t60(nat(track, d, P["Spectral Bleed"]), sr)), 16)
    A.knob(track, d, P["Width"], "WIDTH", x + 134, y + 42, A.pct(track, d, P["Width"]), 16)
    A.switch(track, d, P["Compensate delay"], "PDC", x + 9, y + 90, 42)
    A.switch(track, d, P["Mode"], "Growth", x + 61, y + 90, 42)
    local small = {
      e("Pitch drop", "BEND"),
      e("Spectral ceiling", "CEILING", ("%+.0f dB"):format(20 * nat(track, d, P["Spectral ceiling"]) - 66)),
      e("Input Distortion", "DIST", di > -2.9 and ("%+.0f dB"):format(20 * di) or "off"),
      e("Unshifted Amount", "PLAIN"), e("Spectral Shift", "SHIFT", ("%+.1f st"):format(M.sv_semis(sh))), e("Spectral Shift Amount", "SHIFTED") }

    for i, q in ipairs({ small[1], small[2], small[5], small[3], small[4], small[6] }) do
      A.knob(track, d, q[1], q[2], x + 184 + 42 * ((i - 1) % 3), y + 33 + 63 * ((i - 1) // 3), q[3])
    end


    x = x0 + 516
    H.cell(x, y, 190, 126)
    A.switch(track, d, P["Use Envelope"], "Envelope", x + 8, y + 6, 58)
    A.switch(track, d, P["Relative Envelope?"], "Relative", x + 70, y + 6, 54)
    local on = nat(track, d, P["Use Envelope"]) > 0.5
    local l, w, t, b = x + 8, 116, y + 26, y + 118
    local function Y(q) return t + (b - t) * (24 - math.max(-60, math.min(24, q))) / 84 end
    A.line(l, Y(0), l + w, Y(0), 0xdfe5ea); A.line(l, b, l + w, b, 0xc3cbd4)
    if v and v.n > 96 then
      local g = {}
      for i = 0, 95 do
        local k = (v.n + i) % 96
        local q = db(r.gmem_read(v.at + 104 + k))
        if q > -60 then A.rect(l + w * i / 96, Y(q), l + w * (i + 1) / 96, b, PALE) end
        g[#g + 1] = l + w * (i + 0.5) / 96; g[#g + 1] = Y(db(r.gmem_read(v.at + 200 + k)))
      end
      if on then A.curve(g, BLUE, 1.6 * H.LNp()) end
    end
    H.text(l + 2, "INPUT", 3, GREY, b - 6)
    if on then H.text(l + w - 2, "GAIN", 3, BLUE, b - 6, "r") end
    A.knob(track, d, P["Attack"], "ATTACK", x + 158, y + 33, ("%.0f ms"):format(env_ms(nat(track, d, P["Attack"]), 2, 300) - 1))
    A.knob(track, d, P["Decay"], "DECAY", x + 158, y + 92, secs(env_ms(nat(track, d, P["Decay"]), 200, 5000) / 1000))
  end


  local FFT = { "256", "512", "1024", "2048", "4096", "8192", "16384", "32768" }

  function M.sw_t60(adapt, fft, nonlin, sr)
    local k = 10 ^ adapt
    return k >= 0.999 and 0 or 3 / -math.log(1 - k, 10) * fft / 6 / sr / (nonlin and 1.4 or 1)
  end
  function M.sw_semis(p) return p >= 0.999 and 99 or 0 - 12 * math.log(1 - p, 2) end
  function M.own(track, d) return r.TrackFX_GetPinMappings(track, d.fx, 0, 2) & 1 == 1 end
  local function draw_swl(track, d, x0)
    local A, s = parts(), state(d)
    local P, y, sr = A.params(track, d), H.M + 22, A.srate()
    local nat, copy = A.nat, A.is_copy(d)
    local v = M.sview(track, d)
    s.v = v
    local fi = fl(nat(track, d, P["FFT size"]) + 0.5)
    local L, R, T, B = plot(d, v, x0 + 8, y, 204, 24, -60)
    local own = copy and M.own(track, d)
    local a1, a2 = -180, -180
    if v and v.n > 96 then for i = 1, 96 do local k = (v.n - i) % 96; a1 = math.max(a1, db(r.gmem_read(v.at + 104 + k))); a2 = math.max(a2, db(r.gmem_read(v.at + 200 + k))) end end
    s.quiet = copy and v ~= nil and a1 > -60 and a2 < -90
    if s.quiet then H.text((L + R) / 2, "the second input is silent: try OWN SOUND", 3, ORANGE, y + 8, "c")
    elseif not copy then H.text((L + R) / 2, "needs a second sound on channels 3/4", 3, GREY, y + 8, "c"); H.text((L + R) / 2, "the fixed copy shows its spectrum", 3, GREY, (T + B) / 2, "c") end

    local function e(nm, l, txt) return { P[nm], l, txt or A.pct(track, d, P[nm]) } end
    local function g(nm) return ("%+.1f dB"):format(nat(track, d, P[nm])) end
    A.grid(track, d, x0 + 218, y, 336, 126, 7, {
      e("Adapt", "ADAPT", secs(M.sw_t60(nat(track, d, P["Adapt"]), 256 << fi, nat(track, d, P["NonLinear"]) > 0.5, sr))), e("Shine", "SHINE"), e("Aether", "AETHER"), e("Ice", "ICE"),
      e("Pitch", "PITCH", ("%+.1f st"):format(M.sw_semis(nat(track, d, P["Pitch"])))), e("Noise mode", "CHIRP", ("%.1f"):format(nat(track, d, P["Noise mode"]))), e("Input Gain", "IN", g("Input Gain")),
      e("Scorch", "SCORCH"), e("Ruin", "RUIN"), e("Diffusion", "DIFFUSE", ("%.0f %%"):format(nat(track, d, P["Diffusion"]) * 200)), e("Width", "WIDTH"),
      e("Theta", "ANGLE", ("%+.0f deg"):format(math.deg(nat(track, d, P["Theta"])))), { nil }, e("Output Gain", "OUT", g("Output Gain")) })


    local out = v and db(v.out) or -180
    s.out = out
    local cx = x0 + 218 + 48 * 5.5
    H.text(cx, "PEAK", 3, H.INK, y + 72.5, "c")
    H.text(cx, out > -90 and ("%+.0f dB"):format(out) or "-", 3, out > 0 and ORANGE or H.INK, y + 91.5, "c")

    local x = x0 + 560
    H.cell(x, y, 132, 126)
    H.text(x + 8, "SIZE", 3, H.INK, y + 12)
    local items = {}
    for i, n in ipairs(FFT) do items[i] = { i - 1, n } end
    u2().pick(track, d, P["FFT size"], x + 36, y + 6, 58, FFT[fi + 1] or "?", items, "FFT size")
    A.switch(track, d, P["Buffer mode"], "Swell", x + 8, y + 24, 56)
    A.switch(track, d, P["IcePanned"], "Ice pan", x + 68, y + 24, 56)
    A.switch(track, d, P["Diffusion Mode"], "Waves", x + 8, y + 40, 56)
    H.text(x + 68, "(diffusion)", 3, GREY, y + 46)

    H.text(x + 8, "SECOND INPUT", 3, H.INK, y + 66)
    if copy then
      local a, b = A.button(x + 8, y + 73, 56, "Ch 3/4", not own), A.button(x + 68, y + 73, 56, "Own sound", own)
      if (a and own) or (b and not own) then
        r.Undo_BeginBlock2(0)
        r.TrackFX_SetPinMappings(track, d.fx, 0, 2, b and 1 or 4, 0); r.TrackFX_SetPinMappings(track, d.fx, 0, 3, b and 2 or 8, 0)

        local q = P["Width"]; local z = nat(track, d, q)
        r.TrackFX_SetParam(track, d.fx, q, z > 0.5 and z - 0.01 or z + 0.01); r.TrackFX_SetParam(track, d.fx, q, z)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " second input", -1)
      end
    else H.text(x + 8, "channels 3/4 of the track", 3, GREY, y + 79) end
    for i, q in ipairs({ a1, a2 }) do
      local yy = y + 90 + i * 9
      H.text(x + 8, tostring(i), 3, H.INK, yy + 2)
      A.rect(x + 18, yy, x + 124, yy + 4, 0xdfe5ea)
      if q > -60 then A.rect(x + 18, yy, x + 18 + 106 * math.min(1, (q + 60) / 60), yy + 4, BLUE) end
    end
  end

  local DRAW = { svb = draw_svb, swl = draw_swl }
  function M.draw(track, d, x0)
    local U = u2()
    if U.menu.guid and U.menu.shown then H.mouse.pressed = false end
    DRAW[d.st](track, d, x0)
    U.draw_menu(track, d)
  end
  return M
end
