-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)




local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = {
    { "Saike FM Filter 2", "fmf", 858, false }, { "Major General MIDI", "mgm", 640, false },
    { "Dynamic Range Meter", "drm", 236, false }, { "Audio Statistics", "aus", 470, false },
  }
  function M.kind(name) for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[4] end end end
  local GREY = 0x8a97a3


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
  local function nat(track, d, p) return p and (r.TrackFX_GetParam(track, d.fx, p)) or 0 end
  local function shown(track, d, p) return p and select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")) or "" end
  local function set(track, d, p, v, what)
    r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, p, v)
    r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what, -1)
  end
  local function knob(track, d, p, label, cx, cy, sv, bare)
    if not p then return end
    if not bare then H.text(cx, label:upper(), 3, H.INK, cy - 19, "c") end
    local v = H.knob_control(track, { fx = d.fx, name = d.name }, { p = p, name = label }, cx, cy)
    H.knob(cx, cy, v, H.WHITE, nil, nil, 7.5)
    H.text(cx, sv or shown(track, d, p), 3, H.INK, cy + 15, "c")
  end
  local function clicked(x, y, w, h)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, h) then H.mouse.pressed = false; return true end
  end
  local function button(x, y, w, label, on)
    H.box(x, y, w, 12, on and H.ONC or H.WHITE); H.label_box(x, y, w, 12, label, 3, H.INK)
    return clicked(x, y, w, 12)
  end
  local function switch(track, d, p, label, x, y, w)
    if not p then return end
    local on = nat(track, d, p) > 0.5
    if button(x, y, w, label, on) then set(track, d, p, on and 0 or 1, label .. (on and " off" or " on")) end
    return on
  end
  local function px(x, y) return H.ox() + H.u(x), H.oy() + H.u(y) end
  local function rect(x0, y0, x1, y1, rgba) local a, b = px(x0, y0); local c, e = px(x1, y1); r.ImGui_DrawList_AddRectFilled(H.dl(), a, b, c, e, rgba, 0) end
  local function line(x0, y0, x1, y1, c, w) local a, b = px(x0, y0); local e, f = px(x1, y1); r.ImGui_DrawList_AddLine(H.dl(), a, b, e, f, c, w or H.LNp()) end



  local function curve(pts, c, w, free)
    local z, t = H.u(10000) / 10000, {}
    for i = 1, #pts, 2 do t[i] = H.ox() + pts[i] * z; t[i + 1] = H.oy() + pts[i + 1] * z end
    if #t < 4 then return end
    if free then r.ImGui_DrawList_AddPolyline(H.dl(), r.new_array(t), c, 0, H.lwidth(w)) else H.curve(H.dl(), t, c, w) end
  end
  local function srate()
    local sr = tonumber(select(2, r.GetAudioDeviceInfo("SRATE", ""))) or 0
    return sr > 0 and sr or 48000
  end



  local MENU = {}
  M.menu = MENU
  local function pick(track, d, p, x, y, w, text, list, what)
    if not p then return end
    H.box(x, y, w, 12, H.WHITE); H.label_box(x, y, w, 12, text, 3, H.INK)
    if clicked(x, y, w, 12) then MENU.guid, MENU.p, MENU.list, MENU.what, MENU.shown = d.guid, p, list, what, false end
  end
  local function menu(track, d)
    if MENU.guid ~= d.guid or not MENU.p then return end
    local ctx = H.ctx()
    if not MENU.shown then
      if H.mouse.down then return end
      r.ImGui_OpenPopup(ctx, "used2menu"); MENU.shown = true
    end
    H.popup_style(true)
    if not r.ImGui_BeginPopup(ctx, "used2menu") then H.popup_style(false); MENU.guid = nil; return end
    local cur = math.floor(nat(track, d, MENU.p) + 0.5)
    local function item(v, s)
      if r.ImGui_MenuItem(ctx, s .. "##" .. v, nil, v == cur) then set(track, d, MENU.p, v, MENU.what .. " " .. s); MENU.guid = nil end
    end
    for _, e in ipairs(MENU.list) do
      if type(e[2]) == "table" then
        if r.ImGui_BeginMenu(ctx, e[1]) then
          for i = 2, #e do item(e[i][1], e[i][2]) end
          r.ImGui_EndMenu(ctx)
        end
      else item(e[1], e[2]) end
    end
    r.ImGui_EndPopup(ctx)
    H.popup_style(false)
  end

  M.pick, M.draw_menu = pick, menu



  local FT = { [0] = "Linear 2p", "MS-20", "Linear 4p", "Moog", "Ladder", "303", "MS-20 asym", "Double reso", "Dual peak",
    "Triple peak", "SVF nl 2p", "SVF nl 4p", "SVF nl 2p inc", "SVF nl 4p inc", "Rectified", "Steiner", "Steiner asym", "Bent 4p",
    "Pillow 2p", "Pillow 4p", "Pillow 2p aggro", "Pillow 4p aggro", "Pillow 2p stacc", "Pillow 4p stacc", "Ladder 3", "Ladder 6",
    "Ladder AP", "Shriek 2p", "Shriek 4p" }
  local function group(name, ids) local g = { name }; for _, i in ipairs(ids) do g[#g + 1] = { i, FT[i] } end; return g end
  local FLIST = {
    group("Linear", { 0, 2, 7, 8, 9 }), group("MS-20 / 303", { 1, 6, 5 }), group("Ladder", { 3, 4, 24, 25, 26 }),
    group("Nonlinear SVF", { 10, 11, 12, 13, 17, 27, 28 }), group("Steiner / Pillow", { 15, 16, 18, 19, 20, 21, 22, 23 }),
    group("Other", { 14 }),
  }
  M.FLIST = FLIST
  local FMN = { [0] = "MIDI sine", "MIDI |sine|", "Self", "Self abs", "MIDI triangle", "MIDI square" }
  local FMLIST = { { 0, FMN[0] }, { 5, FMN[5] }, { 4, FMN[4] }, { 1, FMN[1] }, { 2, FMN[2] }, { 3, FMN[3] } }
  local ENV = { [0] = "Off", "MIDI legato", "Threshold", "MIDI trigger", "Level (RMS)" }
  local ELIST = { { 0, ENV[0] }, { 1, ENV[1] }, { 3, ENV[3] }, { 2, ENV[2] }, { 4, ENV[4] } }
  local LSN = { [0] = "Sine", "|Cos|", "|Sin|", "Saw up", "Saw down", "Exp", "Exp soft", "Exp inverse", "Decay once", "Soft decay once",
    "Triangle", "Double sine", "Triple sine", "Pulse 1/16", "Pulse 1/8", "Pulse 1/4", "Square", "Sample & hold", "Noise" }
  local LLIST = {}
  for i = 0, 18 do LLIST[#LLIST + 1] = { i, LSN[i] } end

  function M.lfo(s, t)
    local f, tp = t - math.floor(t), 2 * math.pi
    if s == 0 then return 0.5 + 0.5 * math.sin(tp * t) elseif s == 1 then return math.abs(math.cos(math.pi * t))
    elseif s == 2 then return math.abs(math.sin(math.pi * t)) elseif s == 3 then return f elseif s == 4 then return 1 - f
    elseif s == 5 then return math.exp(-4 * f) elseif s == 6 then return math.min(15 * f, 1) * math.exp(-4 * f)
    elseif s == 7 then return 1 - math.exp(-4 * f) elseif s == 8 then return math.exp(-t)
    elseif s == 9 then return math.min(15 * t, 1) * math.exp(-t) elseif s == 10 then return 1 - 2 * math.abs(f - 0.5)
    elseif s == 11 then return math.sin(tp * t) * 0.3 + 0.5 + math.sin(2 * tp * t) * 0.2
    elseif s == 12 then return math.sin(tp * t) * 0.2 + 0.5 + math.sin(2 * tp * t) * 0.2 + math.sin(4 * tp * t) * 0.1
    elseif s == 13 then return f < 0.0625 and 1 or 0 elseif s == 14 then return f < 0.125 and 1 or 0
    elseif s == 15 then return f < 0.25 and 1 or 0 elseif s == 16 then return f < 0.5 and 1 or 0 end
  end

  function M.svf_db(f, fc, reso, morph)
    local k = math.max(0.03, 2 - 2 * reso)
    local m = morph * 4
    local q = m - math.floor(m)
    local m0, m1, m2
    if m < 1 then m0, m1, m2 = 0, q, 1 - q elseif m < 2 then m0, m1, m2 = q, (1 - q) - k * q, -q
    elseif m < 3 then m0, m1, m2 = 1, -k * (1 - q) - q, -(1 - q) else m0, m1, m2 = 1 - q, -(1 - q), q end
    local w = f / fc

    local dr, di = 1 - w * w, k * w
    local den = dr * dr + di * di
    local re = m0 + (m2 * dr + m1 * w * di) / den
    local im = (m1 * w * dr - m2 * di) / den
    return 10 * math.log(math.max(1e-12, re * re + im * im)) / math.log(10)
  end
  local LK = math.log(20 / 22050)
  function M.cut_hz(c) return 22050 * math.exp((1 - c) * LK) end
  local function hz(f) return f >= 1000 and ("%.1f kHz"):format(f / 1000) or ("%.0f Hz"):format(math.floor(f + 0.5)) end


  function M.fview(track, d)
    local ti = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") + 0.5)
    ti = ti > 0 and ti - 1 or -1
    local b = 33400000 + (math.abs(ti * 11 + d.fx) % 256) * 512
    if r.time_precise() - r.gmem_read(b) > 0.5 or math.floor(r.gmem_read(b + 1) + 0.5) ~= ti or math.floor(r.gmem_read(b + 2) + 0.5) ~= d.fx then return end
    local n = math.floor(r.gmem_read(b + 4) + 0.5)
    if n < 1 then return end
    local best = (n - 1) % 64
    if r.GetPlayState() & 1 == 1 then
      local now, dd = r.GetPlayPosition(), 0.25
      for i = math.max(0, n - 64), n - 1 do
        local x = math.abs(r.gmem_read(b + 8 + (i % 64) * 5) - now)
        if x < dd then dd, best = x, i % 64 end
      end
    end
    local e = b + 8 + best * 5
    return { r.gmem_read(e + 1), r.gmem_read(e + 2), r.gmem_read(e + 3), r.gmem_read(e + 4) }
  end

  function M.fview_lines(v, c, mo)
    if not v then return end
    local function off(a, m) return math.abs(a - c) > 0.004 or math.abs(m - mo) > 0.006 end
    if not (off(v[1], v[3]) or off(v[2], v[4])) then return end
    if math.abs(v[1] - v[2]) < 0.004 and math.abs(v[3] - v[4]) < 0.006 then return { { v[1], v[3], 0x2f7fd6 } } end
    return { { v[2], v[4], 0xe0892f }, { v[1], v[3], 0x2f7fd6 } }
  end
  M.LIGHT = 0xb5cfe9

  local FS = {}
  local function draw_fmf(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    local st = FS[d.guid] or {}; FS[d.guid] = st
    local copy = P["Cutoff LFO On"] ~= nil
    local pc, pr, pm = P["Cutoff"], P["Resonance"], P["Morph"]
    local ft = math.floor(nat(track, d, P["Filter type"]) + 0.5)
    local c, q, mo = nat(track, d, pc), nat(track, d, pr), nat(track, d, pm)

    local gx, GW = x0 + 8, 204
    H.cell(gx, gy, GW, 126)
    pick(track, d, P["Filter type"], gx + 8, gy + 6, 104, FT[ft] or tostring(ft), FLIST, "filter")
    H.text(gx + GW - 8, hz(M.cut_hz(c)), 3, H.INK, gy + 12, "r")
    local L, R, T, B = gx + 10, gx + GW - 10, gy + 25, gy + 110
    local LO, HI = math.log(20), math.log(20000)
    local function X_of(f) return L + (R - L) * (math.log(f) - LO) / (HI - LO) end
    local function Y_of(db) return T + (B - T) * (24 - math.max(-36, math.min(24, db))) / 60 end
    for _, g in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do
      line(X_of(g[1]), T, X_of(g[1]), B, H.col(0xdfe5ea)); H.text(X_of(g[1]), g[2], 3, GREY, B + 6, "c")
    end
    line(L, Y_of(0), R, Y_of(0), H.col(0xc3cbd4))
    local fc = M.cut_hz(c)
    local four = ft == 2

    local z0 = H.u(10000) / 10000
    local yp = H.oy() + Y_of(0) * z0
    local up = (math.floor(yp) + 0.5 - yp) / z0
    local NP = math.max(60, math.floor(H.u(R - L) / 1.3))
    local function trace(c1, m1, color)
      local pts, f1 = {}, M.cut_hz(c1)
      for i = 0, NP do
        local f = math.exp(LO + (HI - LO) * i / NP)
        local db = M.svf_db(f, f1, q, m1) * (four and 2 or 1)
        pts[#pts + 1] = X_of(f); pts[#pts + 1] = Y_of(db) + up
        if db < -36 and f > f1 then break end
      end
      curve(pts, H.col(color), 2 * H.LNp(), true)
    end
    local live = M.fview_lines(M.fview(track, d), c, mo)
    st.live = live
    trace(c, mo, live and M.LIGHT or 0x2f7fd6)
    for _, e in ipairs(live or {}) do trace(e[1], e[2], e[3]) end
    if live and live[2] then H.text(L, "L", 3, 0x2f7fd6, B + 6, "c"); H.text(L + 7, "R", 3, 0xe0892f, B + 6, "c") end
    if ft ~= 0 and ft ~= 2 then H.text(R, "drawn as Linear 2p", 3, GREY, T + 3, "r") end
    local hx = math.max(L, math.min(R, X_of(math.max(20, math.min(20000, fc)))))
    local hy = B - (B - T) * q
    local a, b = px(hx, hy)
    r.ImGui_DrawList_AddCircleFilled(H.dl(), a, b, H.u(3.5), H.col(H.WHITE), 0)
    r.ImGui_DrawList_AddCircle(H.dl(), a, b, H.u(3.5), H.col(H.INK), 0, H.LNp())
    if pc and pr and H.mouse.pressed and not H.busy() and H.hit_rect(gx, T - 3, GW, B - T + 6) then
      H.mouse.pressed = false; st.drag = { x = H.mouse.x, y = H.mouse.y, c = c, q = q }
    end
    if st.drag then
      if H.mouse.down then
        local s = H.u(1000) / 1000

        local nc = st.drag.c + (H.mouse.x - st.drag.x) / ((R - L) * s) * (HI - LO) / -LK
        r.TrackFX_SetParam(track, d.fx, pc, math.max(0, math.min(1, nc)))
        r.TrackFX_SetParam(track, d.fx, pr, math.max(0, math.min(1, st.drag.q - (H.mouse.y - st.drag.y) / ((B - T) * s))))
      else
        r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " cutoff / resonance", 2); st.drag = nil
      end
    end

    local x = gx + GW + 6
    H.cell(x, gy, 146, 126)
    local function pct(p) return ("%.0f %%"):format(math.floor(nat(track, d, p) * 100 + 0.5)) end
    local MN = mo < 0.03 and "LP" or mo > 0.97 and "LP" or math.abs(mo - 0.25) < 0.03 and "BP" or math.abs(mo - 0.5) < 0.03 and "HP" or math.abs(mo - 0.75) < 0.03 and "Notch"
    knob(track, d, pc, "CUTOFF", x + 26, gy + 34, hz(fc)); knob(track, d, pr, "RESO", x + 73, gy + 34, pct(pr))
    knob(track, d, pm, "MORPH", x + 120, gy + 34, MN or pct(pm))
    knob(track, d, P["Filter Drive (dB)"], "DRIVE", x + 26, gy + 91, ("%.0f dB"):format(math.max(-6, nat(track, d, P["Filter Drive (dB)"]))))
    knob(track, d, P["Post Boost (dB)"], "OUTPUT", x + 73, gy + 91, ("%+.0f dB"):format(nat(track, d, P["Post Boost (dB)"])))
    knob(track, d, P["Feedback"], "FEEDBACK", x + 120, gy + 91, (ft == 0 or ft == 2) and "(no)" or pct(P["Feedback"]))

    x = x + 152
    H.cell(x, gy, 146, 126)
    local function ms(v, base) local t = base * 10 ^ (2 * v); return t < 10 and ("%.1f ms"):format(t) or ("%.0f ms"):format(math.floor(t + 0.5)) end
    local function env(y, title, mp, amt, atk, dec, sus)
      local m = math.floor(nat(track, d, mp) + 0.5)
      H.text(x + 6, title, 3, H.INK, y + 6)
      pick(track, d, mp, x + 66, y, 74, ENV[m] or tostring(m), ELIST, title:lower())
      local cy, k = y + 37.5, {}
      if amt then k[1] = { amt, "AMT", ("%+.0f %%"):format(math.floor(nat(track, d, amt) * 100 + 0.5)) } end
      k[#k + 1] = { atk, m == 4 and "WINDOW" or "ATTACK", ms(nat(track, d, atk), 3) }
      k[#k + 1] = { dec, m == 4 and "SHAPE" or "DECAY", m == 4 and pct(dec) or ms(nat(track, d, dec), 30) }
      k[#k + 1] = { sus, (m == 2 or m == 4) and "THRESH" or "SUSTAIN", (m == 2 or m == 4) and ("%.1f dB"):format(20 * math.log(math.max(1e-5, nat(track, d, sus))) / math.log(10)) or pct(sus) }
      local n = #k
      for i, e in ipairs(k) do knob(track, d, e[1], e[2], x + 146 * (i - 0.5) / n + (n == 4 and 0 or 0), cy, e[3]) end
    end
    env(gy + 5, "FILTER ENV", P["Filter Envelope Mode"], P["Envelope Amount"], P["Cutoff Attack"], P["Cutoff Decay"], P["Cutoff Sustain"])
    env(gy + 65, "AMP ENV", P["Amplitude Envelope Mode"], nil, P["Amplitude Envelope Attack"], P["Amplitude Envelopep Decay"], P["Amplitude Envelope Sustain"])

    x = x + 152
    H.cell(x, gy, 176, 126)
    H.text(x + 6, "LFO", 3, H.INK, gy + 7); H.text(x + 118, "AMOUNT", 3, H.INK, gy + 7, "c"); H.text(x + 155, "RATE", 3, H.INK, gy + 7, "c")
    for i, e in ipairs({ { "Cutoff", "CUTOFF" }, { "Morph", "MORPH" }, { "Free", "FREE" } }) do
      local y = gy + 13 + (i - 1) * 38
      local n = e[1] .. " LFO"
      local pa, ps = P[n .. " amount"], P[n .. " speed [-]"]
      local on = true
      if copy then
        on = switch(track, d, P[n .. " On"], e[1], x + 6, y + 2, 42)
        local sy = switch(track, d, P[n .. " Sync"], "Sync", x + 6, y + 18, 42)
        local sh = math.floor(nat(track, d, P[n .. " Shape"]) + 0.5)
        local lx, ly, lw, lh = x + 53, y + 2, 44, 28
        H.box(lx, ly, lw, lh, H.WHITE)
        local cc = H.col(on and 0x2f7fd6 or 0xc3cbd4)
        if sh >= 17 then H.text(lx + lw / 2, sh == 17 and "S&H" or "Noise", 3, on and H.INK or GREY, ly + lh / 2, "c")
        else
          local lp = {}
          for k = 0, 80 do
            local v = M.lfo(sh, k / 80)

            if k > 0 and math.abs(v - st.lv) > 0.3 then lp[#lp + 1] = lx + 3 + (lw - 6) * k / 80; lp[#lp + 1] = ly + lh - 4 - (lh - 8) * st.lv end
            st.lv = v
            lp[#lp + 1] = lx + 3 + (lw - 6) * k / 80; lp[#lp + 1] = ly + lh - 4 - (lh - 8) * v
          end
          curve(lp, cc, 1.5 * H.LNp())
        end
        if clicked(lx, ly, lw, lh) then MENU.guid, MENU.p, MENU.list, MENU.what, MENU.shown = d.guid, P[n .. " Shape"], LLIST, n .. " shape", false end
        st.sync = st.sync or {}; st.sync[i] = sy
      else
        H.text(x + 6, e[2], 3, H.INK, y + 12)
      end
      local sp = nat(track, d, ps)
      knob(track, d, pa, "AMOUNT", x + 118, y + 12, pct(pa), true)
      knob(track, d, ps, "RATE", x + 155, y + 12, (copy and st.sync[i]) and M.sync_label(sp / 20) or ("%.1f Hz"):format(10 ^ (sp / 15) - 1), true)
    end
    if not copy then
      H.text(x + 50, "on / shape:", 3, GREY, gy + 58, "l"); H.text(x + 50, "Fixed copy", 3, GREY, gy + 68, "l")
    end

    x = x + 182
    H.cell(x, gy, 146, 126)
    local fm = math.floor(nat(track, d, P["FM mode"]) + 0.5)
    H.text(x + 6, "FM", 3, H.INK, gy + 11)
    pick(track, d, P["FM mode"], x + 30, gy + 5, 110, FMN[fm] or tostring(fm), FMLIST, "FM")
    local k1, k2 = gy + (copy and 42.5 or 47), gy + (copy and 86 or 97)
    local self = fm == 2 or fm == 3
    knob(track, d, P["FM level"], "LEVEL", x + 26, k1, pct(P["FM level"]))
    if self then knob(track, d, P["FM Cutoff"], "CUTOFF", x + 73, k1, hz(M.cut_hz(nat(track, d, P["FM Cutoff"]))))
    else knob(track, d, P["FM rate factor"], "RATIO", x + 73, k1, ("x%g"):format(2 ^ math.floor(nat(track, d, P["FM rate factor"])))) end
    knob(track, d, P["FM spread"], "SPREAD", x + 120, k1, pct(P["FM spread"]))
    knob(track, d, P["Key Follow"], "KEY", x + 26, k2, pct(P["Key Follow"]))
    knob(track, d, P["Distortion level [dB]"], "DIST", x + 73, k2, ("%.0f dB"):format(nat(track, d, P["Distortion level [dB]"])))
    if copy then
      knob(track, d, P["Space"], "SPACE", x + 120, k2, pct(P["Space"]))
      switch(track, d, P["Distortion On"], nat(track, d, P["Distortion On"]) > 0.5 and "Dist on" or "Dist off", x + 49, gy + 108.5, 48)
    else H.text(x + 120, "(copy)", 3, GREY, k2, "c") end
    d.st_view = { gy = gy, L = L, R = R, T = T, B = B, hx = hx, hy = hy, px = { H.ox(), H.oy(), H.u(10000) / 10000 } }
    menu(track, d)
  end

  local SL = { "1/16", "1/12", "1/8", "1/6", "1/5", "1/4", "1/3", "1/2", "1", "2", "3", "4", "6", "7", "8", "12", "16", "24", "32",
    "64", "128", "256", "512", "1024" }
  function M.sync_label(v) return SL[math.max(1, math.min(24, math.floor(v * 24 + 0.0001) + 1))] end


  local FAM = { "Piano", "Chromatic percussion", "Organ", "Guitar", "Bass", "Strings", "Ensemble", "Brass", "Reed", "Pipe",
    "Synth lead", "Synth pad", "Synth effects", "Ethnic", "Percussive", "Sound effects" }
  local GS = {}


  local function prog_names(track, d, p)
    if M.pn and M.pn[128] then return M.pn end
    local t = {}
    for v = 0, 128 do
      local ok, s = r.TrackFX_FormatParamValueNormalized(track, d.fx, p, v / 128, "")
      t[v] = ok and s ~= "" and s or tostring(v)
    end
    M.pn = t
    local l = {}
    for f = 0, 15 do
      local g = { FAM[f + 1] }
      for i = 0, 7 do g[#g + 1] = { f * 8 + i, t[f * 8 + i] } end
      l[#l + 1] = g
    end
    l[#l + 1] = { 128, t[128] }
    M.plist = l
    return t
  end
  local function list_of(track, d, p, n)
    local l = {}
    for v = 0, n do local _, s = r.TrackFX_FormatParamValueNormalized(track, d.fx, p, v / n, ""); l[#l + 1] = { v, s } end
    return l
  end
  local function draw_mgm(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    local st = GS[d.guid] or { ch = 1 }; GS[d.guid] = st
    local p1 = P["Channel 1"]
    if not p1 then return end
    local names = prog_names(track, d, p1)

    local gx, GW = x0 + 8, 278
    H.cell(gx, gy, GW, 126)
    H.text(gx + 8, "CHANNELS (level, pan)", 3, H.INK, gy + 9)
    local T, B, bw = gy + 28, gy + 108, 16.5
    for i = 1, 16 do
      local x = gx + 7 + (i - 1) * bw
      local lv, pn = nat(track, d, P["Channel " .. i .. " Level"]), nat(track, d, P["Channel " .. i .. " Pan"])
      local sel = i == st.ch
      rect(x + 1, T, x + bw - 1, B, H.col(sel and 0xdfeaf5 or 0xf0f3f6))
      rect(x + 1, B - (B - T) * lv / 127, x + bw - 1, B, H.col(i == 10 and 0xe0892f or 0x2f7fd6))
      line(x + 2, T - 5, x + bw - 2, T - 5, H.col(0xc3cbd4))
      local X = x + 2 + (bw - 4) * pn / 127
      rect(X - 1, T - 8, X + 1, T - 2, H.col(H.INK))
      H.text(x + bw / 2, tostring(i), 3, sel and H.INK or GREY, B + 8, "c")
      if sel then line(x + 2, B + 14, x + bw - 2, B + 14, H.col(H.INK), 2 * H.LNp()) end
      if H.mouse.pressed and not H.busy() and H.hit_rect(x, T - 9, bw, B - T + 26) then
        H.mouse.pressed = false; st.ch = i
        st.drag = { p = P["Channel " .. i .. " Level"], y = H.mouse.y, v = lv, n = i }
      end
    end
    if st.drag then
      if H.mouse.down then
        local dv = (st.drag.y - H.mouse.y) / ((B - T) * H.u(1000) / 1000) * 127
        if st.drag.moved or math.abs(dv) > 3 then
          st.drag.moved = true
          r.TrackFX_SetParam(track, d.fx, st.drag.p, math.max(0, math.min(127, math.floor(st.drag.v + dv + 0.5))))
        end
      else
        if st.drag.moved then
          r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " channel " .. st.drag.n .. " level", 2)
        end
        st.drag = nil
      end
    end

    local x = gx + GW + 6
    H.cell(x, gy, 146, 126)
    local ch = st.ch
    local pp = P["Channel " .. ch]
    H.text(x + 8, "CHANNEL " .. ch, 3, H.INK, gy + 11)
    pick(track, d, pp, x + 8, gy + 20, 130, names[math.floor(nat(track, d, pp) + 0.5)] or "", M.plist, "channel " .. ch)
    local pl, pn = P["Channel " .. ch .. " Level"], P["Channel " .. ch .. " Pan"]

    local ps = P["Channel " .. ch .. " Reverb Send"]
    knob(track, d, pl, "LEVEL", x + (ps and 28 or 40), gy + 67, ("%.0f"):format(nat(track, d, pl)))
    if ps then
      knob(track, d, ps, "REVERB", x + 118, gy + 67, nat(track, d, P["Reverb Mode"]) > 0.5 and "(mix)" or ("%.0f"):format(nat(track, d, ps)))
    end
    local pv = math.floor(nat(track, d, pn) + 0.5) - 64
    knob(track, d, pn, "PAN", x + (ps and 73 or 104), gy + 67, pv == 0 and "C" or pv < 0 and ("L%.0f"):format(-pv) or ("R%.0f"):format(pv))
    local pf = P["Channel " .. ch .. " Follows"]
    H.text(x + 8, "FOLLOWS", 3, H.INK, gy + 105.5)
    if pf and not M.flist then
      M.flist = { { 0, "Off" } }
      for i = 1, 16 do M.flist[i + 1] = { i, "Channel " .. i } end
    end
    local fv = math.floor(nat(track, d, pf) + 0.5)
    pick(track, d, pf, x + 60, gy + 99.5, 78, fv == 0 and "Off" or "Channel " .. fv, M.flist or {}, "follows")

    x = x + 152
    H.cell(x, gy, 188, 126)
    local rp, cp, tp = P["Reverb Preset"], P["Chorus Preset"], P["Temperament"]
    if rp and not M.rlist then M.rlist, M.clist, M.tlist = list_of(track, d, rp, 4), list_of(track, d, cp, 4), list_of(track, d, tp, 79) end
    H.text(x + 8, "REVERB", 3, H.INK, gy + 14); pick(track, d, rp, x + 50, gy + 8, 66, shown(track, d, rp), M.rlist or {}, "reverb")
    H.text(x + 8, "CHORUS", 3, H.INK, gy + 30); pick(track, d, cp, x + 50, gy + 24, 66, shown(track, d, cp), M.clist or {}, "chorus")
    H.text(x + 8, "TUNING", 3, H.INK, gy + 46); pick(track, d, tp, x + 50, gy + 40, 130, shown(track, d, tp), M.tlist or {}, "temperament")
    for i, e in ipairs({ { "Reverb Mode", 8 }, { "Chorus Mode", 24 } }) do
      local on = nat(track, d, P[e[1]]) > 0.5
      if button(x + 120, gy + e[2], 60, on and "Whole mix" or "Sends", on) then set(track, d, P[e[1]], on and 0 or 1, e[1]) end
    end
    knob(track, d, P["Reverb Wet (%)"], "REVERB", x + 21, gy + 82.5, ("%.0f %%"):format(math.floor(nat(track, d, P["Reverb Wet (%)"]) + 0.5)))
    knob(track, d, P["Chorus Level (%)"], "CHORUS", x + 60, gy + 82.5, ("%.0f %%"):format(math.floor(nat(track, d, P["Chorus Level (%)"]) + 0.5)))
    knob(track, d, P["Tuning (Hz, A4)"], "A4", x + 97, gy + 82.5, ("%.1f"):format(nat(track, d, P["Tuning (Hz, A4)"])))
    knob(track, d, P["Polyphony (voices)"], "VOICES", x + 132, gy + 82.5, ("%.0f"):format(nat(track, d, P["Polyphony (voices)"])))
    knob(track, d, P["Master Volume (dB)"], "MASTER", x + 168, gy + 82.5, ("%+.0f dB"):format(nat(track, d, P["Master Volume (dB)"])))
    H.text(x + 8, "MIDI ends here: nothing is passed on", 3, GREY, gy + 113.5)
    d.st_view = { gy = gy, T = T, B = B, bw = bw, gx = gx }
    menu(track, d)
  end





  local function drcol(db)
    local q = math.max(0, math.min(1, (db - 6) / 6))
    return (math.floor((1 - q) * 215 + 25) << 24) | (math.floor(q * 165 + 45) << 16) | (60 << 8) | 0xff
  end
  local function draw_drm(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    H.cell(x0 + 8, gy, 220, 126)
    local L, R = x0 + 24, x0 + 218
    local function X(db) return L + (R - L) * (math.max(-60, math.min(0, db)) + 60) / 60 end
    for i = 0, 4 do
      local db = -60 + i * 15
      line(X(db), gy + 10, X(db), gy + 50, H.col(0xdfe5ea)); H.text(X(db), tostring(db), 3, GREY, gy + 57, i == 0 and "l" or i == 4 and "r" or "c")
    end
    for i, c in ipairs({ "L", "R" }) do
      local y = gy + 12 + (i - 1) * 19
      local pk, rm = nat(track, d, P["Peak " .. c]), nat(track, d, P["RMS " .. c])
      H.text(L - 7, c, 3, H.INK, y + 7, "c")
      rect(L, y, R, y + 14, H.col(0xf0f3f6))
      rect(L, y, X(rm), y + 14, H.col(0x33cc4d))
      if pk > rm and pk > -60 then rect(X(rm), y, X(pk), y + 14, drcol(pk - math.max(-60, rm))) end
    end
    local dr, av = nat(track, d, P["Dynamic Range"]), nat(track, d, P["cumulative"])
    H.text(x0 + 60, "PEAK - RMS", 3, H.INK, gy + 74, "c"); H.text(x0 + 140, "AVERAGE", 3, H.INK, gy + 74, "c")
    H.big_text(x0 + 60, ("%.1f"):format(dr), 20, H.INK, gy + 92)
    H.big_text(x0 + 140, ("%.1f"):format(av), 20, H.INK, gy + 92)
    H.text(x0 + 60, "dB now", 3, GREY, gy + 111, "c"); H.text(x0 + 140, "dB in this play", 3, GREY, gy + 111, "c")

    local ok, id = r.TrackFX_GetNamedConfigParm(track, d.fx, "fx_ident")
    if ok and id:find("tobo_rack_drmeter", 1, true) and P["Reset"] and button(x0 + 182, gy + 86, 38, "Reset") then
      r.TrackFX_SetParam(track, d.fx, P["Reset"], 1)
    end
    M.drm_view = { dr = dr, av = av }
  end





  local AU, NB = {}, 160
  local function draw_aus(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    local st = AU[d.guid] or { c = { {}, {} }, mx = { 0, 0 } }; AU[d.guid] = st
    M.aus_state = st
    local pw, pn = P["RMS Window (ms) (user input)"], P["RMS Meter Min (dB) (user input)"]
    local lo = nat(track, d, pn)
    local play = (r.GetPlayState() & 1) == 1
    local pos = r.GetPlayPosition()
    local key = nat(track, d, pw) .. "|" .. lo
    if (play and not st.play) or key ~= st.key or (play and st.pos and pos < st.pos - 0.05) then st.c = { {}, {} }; st.mx = { 0, 0 } end
    st.play, st.key, st.pos = play, key, pos
    local gx, GW = x0 + 8, 262
    H.cell(gx, gy, GW, 126)
    local L, R = gx + 18, gx + GW - 10
    local function X(db) return L + (R - L) * math.max(0, math.min(1, (db - lo) / -lo)) end
    for i, c in ipairs({ "L", "R" }) do
      local y = i == 1 and gy + 18 or gy + 76
      local cur = nat(track, d, P["RMS Window Current " .. c .. " (dB)"])
      local pk = nat(track, d, P["Peak " .. c .. " (dB)"])
      local tot = nat(track, d, P["RMS Total Loudness " .. c .. " (dB)"])
      local bins = st.c[i]
      if play and cur == cur and cur ~= st["last" .. i] then
        local k = math.floor(math.max(0, math.min(1, (cur - lo) / -lo)) * (NB - 1))
        bins[k] = (bins[k] or 0) + 1; st.mx[i] = math.max(st.mx[i], bins[k])
      end
      st["last" .. i] = cur
      H.text(gx + 9, c, 3, H.INK, y + 14, "c")
      rect(L, y, R, y + 28, H.col(0x101418))
      if st.mx[i] > 0 then
        local w = (R - L) / NB
        for k, v in pairs(bins) do
          local q = math.sqrt(v / st.mx[i])
          rect(L + k * w, y, L + (k + 1) * w, y + 28, (math.floor(math.max(0, 2 * (q - 0.5)) * 255) << 24) | (math.floor((1 - math.abs(2 * q - 1)) * 255) << 16) | 0xff)
        end
      end
      line(X(cur), y - 3, X(cur), y + 31, H.col(0xffffff), 3 * H.LNp()); line(X(cur), y - 3, X(cur), y + 31, H.col(H.INK), H.LNp())
      local function mark(db, yy, up, cc)
        local a, b = px(X(db), yy); local s = H.u(3.5)
        r.ImGui_DrawList_AddTriangleFilled(H.dl(), a - s, b + (up and s or -s), a + s, b + (up and s or -s), a, b, H.col(cc))
      end
      if pk > -150 then mark(pk, y - 1, false, 0xe0892f) end
      if tot > -150 then mark(tot, y + 29, true, 0x2f7fd6) end
    end
    for db = 0, math.ceil(lo), -6 do
      line(X(db), gy + 52, X(db), gy + 56, H.col(GREY)); H.text(X(db), tostring(db), 3, GREY, gy + 62, db == 0 and "r" or "c")
    end
    H.text(L, "peak", 3, 0xe0892f, gy + 116); H.text(L + 28, "RMS of the play", 3, 0x2f7fd6, gy + 116); H.text(R, "line: RMS now", 3, GREY, gy + 116, "r")

    local x = gx + GW + 6
    H.cell(x, gy, 186, 126)
    H.text(x + 104, "L", 3, GREY, gy + 9, "r"); H.text(x + 142, "R", 3, GREY, gy + 9, "r")
    local function db(v) return (v ~= v or v <= -149 or v == -math.huge or v == math.huge) and "-" or ("%.1f"):format(v) end
    for i, e in ipairs({ { "RMS now", "RMS Window Current %s (dB)" }, { "RMS min", "RMS Window Min %s (dB)" }, { "RMS max", "RMS Window Max %s (dB)" },
      { "max - min", "RMS Dynamic Range %s (dB)" }, { "Peak", "Peak %s (dB)" }, { "RMS of the play", "RMS Total Loudness %s (dB)" },
      { "DC offset", "DC Offset %s" } }) do
      local y = gy + 21 + (i - 1) * 13.5
      H.text(x + 8, e[1], 3, H.INK, y)
      for k, c in ipairs({ "L", "R" }) do
        local v = nat(track, d, P[e[2]:format(c)])
        H.text(x + 66 + k * 38, i == 7 and ("%.3f"):format(v) or db(v), 3, H.INK, y, "r")
      end
    end
    knob(track, d, pw, "WINDOW", x + 165, gy + 32, ("%.0f ms"):format(nat(track, d, pw)))
    knob(track, d, pn, "RANGE", x + 165, gy + 77, ("%.0f dB"):format(lo))
    if P["Reset"] and button(x + 148, gy + 106, 34, "Reset") then
      r.TrackFX_SetParam(track, d.fx, P["Reset"], 1); st.c = { {}, {} }; st.mx = { 0, 0 }
    end
  end

  local DRAW = { fmf = draw_fmf, mgm = draw_mgm, drm = draw_drm, aus = draw_aus }
  function M.draw(track, d, x0)


    if MENU.guid and MENU.shown then H.mouse.pressed = false end
    return DRAW[d.st](track, d, x0)
  end
  return M
end
