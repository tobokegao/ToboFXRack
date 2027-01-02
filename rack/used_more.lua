-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)




local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = {
    { "Abyss Reverb", "aby", 374, false }, { "Saike Pitch Shifter", "sps", 300, false },
    { "Channel Router w/Polarity", "prt", 300, false }, { "Time Adjustment Delay", "tadj", 280, false },
  }
  function M.kind(name) for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[4] end end end

  local PP = {}


  local function params(track, d)
    local np = r.TrackFX_GetNumParams(track, d.fx)
    local key = tostring(d.st) .. "|" .. np
    if PP[key] then return PP[key] end
    local t = {}
    for p = 0, np - 1 do
      local _, pn = r.TrackFX_GetParamName(track, d.fx, p, "")
      if not t[pn] then t[pn] = p end
    end
    PP[key] = t
    return t
  end
  M.snap_back = {}
  local function shown(track, d, p) return p and select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")) or "" end
  local function nat(track, d, p) return p and (r.TrackFX_GetParam(track, d.fx, p)) or 0 end
  local function knob(track, d, p, label, cx, cy, kr, sv)
    if not p then return end
    H.text(cx, label:upper(), 3, H.INK, cy - (kr > 8 and 22 or 19) - (kr > 12 and (kr - 11) or 0), "c")
    local v = H.knob_control(track, { fx = d.fx, name = d.name }, { p = p, name = label }, cx, cy)
    H.knob(cx, cy, v, H.WHITE, nil, nil, kr)
    H.text(cx, sv or shown(track, d, p), 3, H.INK, cy + (kr > 8 and 18.5 or 15) + (kr > 12 and (kr - 11) or 0), "c")
  end

  local function vbox(track, d, p, val, x, y, w, label, what)
    if not p then return end
    local on = math.abs(nat(track, d, p) - val) < 0.001
    H.box(x, y, w, 12, on and H.ONC or H.WHITE); H.label_box(x, y, w, 12, label, 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then
      H.mouse.pressed = false
      r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, p, val); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what, -1)
    end
  end




  local AB = {}
  local ABC = 0x2f7fd6





  local function rgba(rr, gg, bb, a)
    local function c(v) return math.max(0, math.min(255, math.floor(v * 255 + 0.5))) end
    return (c(rr) << 24) | (c(gg) << 16) | (c(bb) << 8) | c(a)
  end
  function M.abyss_vortex(st, track, d, P, X0, Y0, X1, Y1)
    local dl = H.dl()
    local function pv(nm) return P[nm] and (r.TrackFX_GetParam(track, d.fx, P[nm])) or 0 end
    local decay, shimmer, nl = pv("verb_decay"), pv("shimmer"), pv("non-linearity")
    local md, mr = pv("mod_depth"), pv("mod_rate")
    local N = 600
    if not st.pt then
      st.pt = {}
      for i = 1, N do
        local mag, ph = 0.4 * math.random(), 2 * math.pi * math.random()
        st.pt[i] = { x = math.sin(ph) * mag, z = math.cos(ph) * mag, tr = {} }
      end
      st.t = r.time_precise(); st.acc = 0
    end
    local now = r.time_precise()
    st.acc = math.min(0.2, st.acc + (now - st.t)); st.t = now
    local steps = 0
    while st.acc >= 1 / 30 do st.acc = st.acc - 1 / 30; steps = steps + 1 end
    local w, h = X1 - X0, Y1 - Y0
    r.ImGui_DrawList_AddRectFilled(dl, X0, Y0, X1, Y1, rgba(0.035, 0.02, 0.09, 1), H.u(4), r.ImGui_DrawFlags_RoundCornersTop())
    r.ImGui_DrawList_PushClipRect(dl, X0, Y0, X1, Y1, true)
    local znear = 0.47
    local zin = 0.3 * znear
    local keep = 2 + math.floor(8 * decay)
    local pink = N * (shimmer * (1 - 5 * nl))
    for i, p in ipairs(st.pt) do
      for _ = 1, steps do
        local sx, sy
        if p.z > -zin then
          local dd = p.x * p.x + p.z * p.z
          local zp = p.z + zin
          local cs = math.sqrt(1 / math.max(dd, 1e-9))
          local dlim
          if i - 1 > pink then
            p.c = rgba(0.07 * math.random() * cs, 0.01 * math.random() * cs, 0.029 * math.random() * cs + cs * cs, 0.3)
            dlim = 0.0003
          else
            p.c = rgba(1, 0.5, 1, 0.3)
            zp = zp - 0.01; dd = dd + 0.001; dlim = 0.001001
          end
          if nl > 0 then dd = dd + 0.001 * nl * math.random() end
          local zs = znear / zp
          sx = p.x * zs
          sy = (-0.08 - (1 - 0.2 * md * math.abs(math.sin(mr * cs))) * 0.0002 / dd) * zs
          if dd < dlim then
            local mag, ph = 0.1 + math.random(), 2 * math.pi * math.random()
            p.x, p.z = math.sin(ph) * mag, math.cos(ph) * mag
            p.tr = {}
          end
        end
        p.x, p.z = 0.983 * p.x, 0.983 * p.z
        if sx then
          local tr = p.tr
          tr[#tr + 1] = { X0 + w * sx + 0.5 * w, Y0 - h * sy - 0.05 * h }
          while #tr > keep do table.remove(tr, 1) end
        end
      end
      local tr = p.tr
      if p.c and #tr > 0 then
        local n = #tr
        for k = 2, n do
          local a = tr[k - 1]; local b = tr[k]
          if math.abs(a[2] - b[2]) < h * 0.5 then

            local al = math.floor(190 * k / n)
            r.ImGui_DrawList_AddLine(dl, a[1], a[2], b[1], b[2], (p.c & 0xffffff00) | al, 1)
          end
        end
        local q = tr[n]
        r.ImGui_DrawList_AddRectFilled(dl, q[1] - 0.6, q[2] - 0.6, q[1] + 0.6, q[2] + 0.6, (p.c & 0xffffff00) | 0xe8, 0)
      end
    end
    r.ImGui_DrawList_PopClipRect(dl)
  end
  local function draw_aby(track, d, x0)
    local P = params(track, d)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local gx, gy, GW, GH = x0 + 8, H.M + 22, 240, 126
    H.cell(gx, gy, GW, GH)
    local st = AB[d.guid] or {}; AB[d.guid] = st
    local L, R = gx + 10, gx + GW - 10
    local T, B = gy + 16, gy + GH - 58
    local LO, HI = math.log(20), math.log(20000)
    local sr = tonumber(select(2, r.GetAudioDeviceInfo("SRATE", ""))) or 0
    if sr <= 0 then sr = 48000 end
    local K = math.log(20 / 22050)
    local function f_of_v(v) return sr * 0.5 * math.exp(K * (1 - v)) end
    local function v_of_f(f) return 1 - math.log(math.max(1, f) / (sr * 0.5)) / K end
    local function X_of(f) return L + (R - L) * (math.log(math.max(20, math.min(20000, f))) - LO) / (HI - LO) end

    local VB = B + 11
    FXRACK_RAW(true)
    M.abyss_vortex(st, track, d, P, ox + u(gx + 1), oy + u(gy + 1), ox + u(gx + GW - 1), oy + u(VB))
    for _, g in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do
      local X = X_of(g[1])
      r.ImGui_DrawList_AddLine(dl, ox + u(X), oy + u(T), ox + u(X), oy + u(B), (0x8090b0 << 8) | 0x50, H.LNp())
      H.text(X, g[2], 3, 0xc8d0e8, B + 3, "c")
    end
    local hp, lp = P["highpass"], P["lowpass"]
    local vh, vl = nat(track, d, hp), nat(track, d, lp)
    local fh, fl = f_of_v(vh), f_of_v(vl)
    local xa, xb = X_of(fh), vl >= 0.9999 and R or X_of(fl)
    if xb > xa then r.ImGui_DrawList_AddRectFilled(dl, ox + u(xa), oy + u(T), ox + u(xb), oy + u(B), (0x6fa8ff << 8) | 0x2c, 0) end
    for _, e in ipairs({ xa, xb }) do
      r.ImGui_DrawList_AddLine(dl, ox + u(e), oy + u(T), ox + u(e), oy + u(B), col(0x8fc0ff), 2 * H.LNp())
    end
    H.text(gx + 6, ("HP %d Hz"):format(math.floor(fh + 0.5)), 3, 0xffffff, gy + 6)
    H.text(gx + GW - 6, vl >= 0.9999 and "LP open" or ("LP %d Hz"):format(math.floor(fl + 0.5)), 3, 0xffffff, gy + 6, "r")
    FXRACK_RAW(false)
    if (hp or lp) and H.mouse.pressed and not H.busy() and H.hit_rect(gx, T, GW, B - T) then
      local mx = H.mouse.x / (u(10000) / 10000)
      local which = (math.abs(mx - xa) <= math.abs(mx - xb) and hp) and hp or (lp or hp)
      st.drag = { p = which, x = H.mouse.x, f = math.max(20, math.min(sr * 0.5, which == hp and fh or fl)) }
      H.mouse.pressed = false
    end
    if st.drag then
      if H.mouse.down then
        local f1 = st.drag.f * math.exp((HI - LO) * (H.mouse.x - st.drag.x) / ((R - L) * u(1000) / 1000))
        r.TrackFX_SetParam(track, d.fx, st.drag.p, math.max(0, math.min(1, v_of_f(f1))))
      else
        r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name, 2); st.drag = nil
      end
    end

    local by = gy + GH - 22
    H.text(gx + 6, "DROPS", 3, H.INK, by - 13)
    for i, nm in ipairs({ "Off", "Water", "Ice" }) do vbox(track, d, P["drop mode"], i - 1, gx + 6 + (i - 1) * 40, by, 38, nm, "drop mode " .. nm) end
    knob(track, d, P["drop frequency"], "DROP F", gx + 158, by + 2, 7.5)
    knob(track, d, P["mod_rate"], "MOD RATE", gx + 208, by + 2, 7.5)
    local list = { { "dry/wet", "WET" }, { "verb_decay", "DECAY" }, { "diffusion", "DIFF" },
      { "shimmer", "SHIMMER" }, { "non-linearity", "DRIVE" }, { "mod_depth", "MOD" } }
    for i, it in ipairs(list) do
      local cx, cy = x0 + 285 + ((i - 1) % 2) * 52, H.M + 42.5 + ((i - 1) // 2) * 44
      knob(track, d, P[it[1]], it[2], cx, cy, 7.5)
    end
    d.st_view = { gy = gy, gx = gx, GW = GW, GH = GH, X_of = X_of, T = T, B = B }
  end


  local TR = { "32", "64", "128", "256", "512", "1k", "2k", "4k", "8k", "16k", "32k" }
  local function draw_sps(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    H.cell(x0 + 8, gy, 284, 126)
    local st = nat(track, d, P["semitones"])
    knob(track, d, P["semitones"], "SEMITONES", x0 + 56, gy + 38, 16, ("%+.2f st"):format(st))
    knob(track, d, P["playspeed"], "PLAYSPEED", x0 + 136, gy + 38, 11, ("x%.3f"):format(nat(track, d, P["playspeed"])))
    local bx = x0 + 184
    local pm, sn = P["Phase matching"], P["Snap semitones"]
    if pm then
      local on = nat(track, d, pm) > 0.5
      vbox(track, d, pm, on and 0 or 1, bx, gy + 14, 100, "", "phase matching")
      H.box(bx, gy + 14, 100, 12, on and H.ONC or H.WHITE); H.label_box(bx, gy + 14, 100, 12, "Phase match", 3, H.INK)
    end
    if sn then
      local on = nat(track, d, sn) > 0.5
      vbox(track, d, sn, on and 0 or 1, bx, gy + 32, 100, "", "snap semitones")
      H.box(bx, gy + 32, 100, 12, on and H.ONC or H.WHITE); H.label_box(bx, gy + 32, 100, 12, "Snap semitones", 3, H.INK)
    end


    local sp = P["snap to now"]
    if sp then
      local sb = M.snap_back[d.st]
      if sb and r.time_precise() > sb then
        M.snap_back[d.st] = nil; r.TrackFX_SetParam(track, d.fx, sp, 0)
      end
      H.box(bx, gy + 50, 100, 12, sb and H.ONC or H.WHITE); H.label_box(bx, gy + 50, 100, 12, "Snap to now", 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, gy + 50, 100, 12) then
        H.mouse.pressed = false
        r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, sp, 1)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " snap to now", -1)
        M.snap_back[d.st] = r.time_precise() + 0.15
      end
    end


    local lp = P["Incurred lag (ms)"]
    local MAXLAG = 120 * 65536 * 1000 / 2 / (tonumber(select(2, r.GetAudioDeviceInfo("SRATE", ""))) or 48000)
    local bx0, by0, bw = x0 + 14, gy + 79, 160
    H.box(bx0, by0, bw, 9, H.WHITE)
    M.lag_drawn = lp and nat(track, d, lp) or false
    if lp then
      local lag = nat(track, d, lp)
      local w = math.min(1, lag / MAXLAG) * (bw - 2)
      if w > 0.3 then
        r.ImGui_DrawList_AddRectFilled(H.dl(), H.ox() + H.u(bx0 + 1), H.oy() + H.u(by0 + 1), H.ox() + H.u(bx0 + 1 + w),
          H.oy() + H.u(by0 + 8), H.col(0x3f6fb5), 0)
      end
      H.text(bx0, ("LAG %d ms / %d ms"):format(math.floor(lag + 0.5), math.floor(MAXLAG + 0.5)), 3, H.INK, by0 - 7)
    else
      H.text(bx0, "LAG: shown by the fixed copy", 3, 0x8a97a3, by0 - 7)
    end

    local sn2 = P["Snap semitones"]
    local used = (sn2 and nat(track, d, sn2) > 0.5) and math.floor(st + 0.5) or st
    H.text(x0 + 184, ("Snapped to %+g st"):format(used), 3, 0x8a97a3, gy + 72)
    H.text(x0 + 14, "TRANSITION REGION (samples)", 3, H.INK, gy + 97)
    local tp = P["Transition region"]
    for i, nm in ipairs(TR) do vbox(track, d, tp, i - 1, x0 + 12 + (i - 1) * 25.2, gy + 106, 24, nm, "transition " .. nm) end
  end



  local function stepper(track, d, p, x, y, label, maxv)
    if not p then return end
    local v = math.floor(nat(track, d, p) + 0.5)
    H.text(x + 50, label:upper(), 3, H.INK, y - 14, "c")
    for k, s in ipairs({ { -1, "<", x }, { 1, ">", x + 84 } }) do
      H.box(s[3], y, 16, 12, H.WHITE); H.label_box(s[3], y, 16, 12, s[2], 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(s[3], y, 16, 12) then
        H.mouse.pressed = false
        local nv = math.max(0, math.min(maxv, v + s[1]))
        r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, p, nv); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. label, -1)
      end
    end
    H.box(x + 18, y, 64, 12, H.WHITE); H.label_box(x + 18, y, 64, 12, ("%d+%d"):format(v * 2 + 1, v * 2 + 2), 3, H.INK)
  end
  local function draw_prt(track, d, x0)
    local P = params(track, d)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local gy = H.M + 22
    H.cell(x0 + 8, gy, 284, 126)
    stepper(track, d, P["Input Channels"], x0 + 16, gy + 39, "IN", 31)
    stepper(track, d, P["Output Channels"], x0 + 184, gy + 39, "OUT", 31)
    r.ImGui_DrawList_AddLine(dl, ox + u(x0 + 120), oy + u(gy + 45), ox + u(x0 + 180), oy + u(gy + 45), col(H.INK), 2 * H.LNp())
    r.ImGui_DrawList_AddTriangleFilled(dl, ox + u(x0 + 182), oy + u(gy + 45), ox + u(x0 + 174), oy + u(gy + 40),
      ox + u(x0 + 174), oy + u(gy + 50), col(H.INK))
    local pp = P["Polarity Mode"]
    if pp then
      local m = math.floor(nat(track, d, pp) + 0.5)
      H.text(x0 + 16, "POLARITY", 3, H.INK, gy + 77)
      for i, s in ipairs({ { 1, "Invert L" }, { 2, "Invert R" } }) do
        local on = (m & s[1]) ~= 0
        local x = x0 + 16 + (i - 1) * 68
        vbox(track, d, pp, on and (m & ~s[1]) or (m | s[1]), x, gy + 91, 64, "", s[2])
        H.box(x, gy + 91, 64, 12, on and H.ONC or H.WHITE); H.label_box(x, gy + 91, 64, 12, s[2], 3, H.INK)
      end
    end
    local mp = P["Output Mode"]
    if mp then
      H.text(x0 + 184, "OUTPUT", 3, H.INK, gy + 77)
      vbox(track, d, mp, 0, x0 + 184, gy + 91, 48, "Replace", "replace")
      vbox(track, d, mp, 1, x0 + 236, gy + 91, 48, "Merge", "merge")
    end
  end



  local function draw_tadj(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    H.cell(x0 + 8, gy, 264, 126)
    local ms, spl = nat(track, d, P["Delay Amount (ms)"]), nat(track, d, P["Additional Delay Amount (spls)"])
    knob(track, d, P["Delay Amount (ms)"], "DELAY", x0 + 56, gy + 52, 16, ("%.0f ms"):format(ms))
    knob(track, d, P["Additional Delay Amount (spls)"], "SAMPLES", x0 + 142, gy + 52, 11, ("%.0f spls"):format(spl))
    knob(track, d, P["Wet Mix (dB)"], "WET", x0 + 224, gy + 28, 7.5, shown(track, d, P["Wet Mix (dB)"]) .. " dB")
    knob(track, d, P["Dry Mix (dB)"], "DRY", x0 + 224, gy + 77, 7.5, shown(track, d, P["Dry Mix (dB)"]) .. " dB")
    local sr = tonumber(select(2, r.GetAudioDeviceInfo("SRATE", ""))) or 0
    if sr <= 0 then sr = 48000 end
    local tot = math.floor(ms * sr * 0.001 + spl)
    H.text(x0 + 16, ("Total %+d samples = %+.2f ms%s"):format(tot, tot * 1000 / sr, tot < 0 and " (earlier, as latency)" or ""), 3, H.INK, gy + 112)
  end

  local DRAW = { aby = draw_aby, sps = draw_sps, prt = draw_prt, tadj = draw_tadj }
  function M.draw(track, d, x0) return DRAW[d.st](track, d, x0) end
  return M
end
