-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)


local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = {
    { "Illusion", "il", 374, true }, { "Cinematic Rooms", "cr", 374, false },
    { "ValhallaSupermassive", "sm", 340, false }, { "Little Plate", "lp", 236, false },
    { "ReaVerbate", "rvb", 374, false },
  }
  function M.kind(name) for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[4] end end end

  local PP = {}
  local function params(track, d)
    if PP[d.st] then return PP[d.st] end
    local t = {}
    for p = 0, r.TrackFX_GetNumParams(track, d.fx) - 1 do
      local _, pn = r.TrackFX_GetParamName(track, d.fx, p, "")
      if not t[pn] then t[pn] = p end
    end
    PP[d.st] = t
    return t
  end
  local function shown(track, d, p) return p and select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")) or "" end
  local function gv(track, d, p) return p and r.TrackFX_GetParamNormalized(track, d.fx, p) or 0 end
  local function knob(track, d, p, label, cx, cy, kr, face, unit, near)
    if not p then return end
    H.text(cx, label:upper(), 3, H.INK, cy - (kr > 8 and 22 or near and 17 or 19) - (kr > 12 and (kr - 11) or 0), "c")
    local v = H.knob_control(track, { fx = d.fx, name = d.name }, { p = p, name = label }, cx, cy)
    H.knob(cx, cy, v, face or H.WHITE, nil, nil, kr)

    local sv = shown(track, d, p)
    if unit and sv:match("^[-+%d%.]+$") then sv = sv .. " " .. unit end
    H.text(cx, sv, 3, H.INK, cy + (kr > 8 and 18.5 or near and 13 or 15) + (kr > 12 and (kr - 11) or 0), "c")
  end

  local function knob6(track, d, P, x0, list)




    H.cell(x0 + 254, H.M + 22, 112, 126)
    for i, it in ipairs(list) do
      local cx, cy = x0 + 284 + ((i - 1) % 2) * 52, H.M + 46.5 + ((i - 1) // 2) * 40.5
      knob(track, d, P[it[1]], it[2], cx, cy, 7.5, nil, it[3], true)
    end
  end
  local LSB = 0x3f8fe0
  local LSP = 0x9a6fe0
  local VAL = 0x5a5ad8











  local SP, ILV, ILD = {}, {}, {}
  local function mix(a, b, f)
    local o = 0
    for _, sh in ipairs({ 16, 8, 0 }) do
      local p, q = (a >> sh) & 255, (b >> sh) & 255
      o = o | (math.floor(p + (q - p) * f + 0.5) << sh)
    end
    return o
  end
  local function draw_il(track, d, x0)
    local P = params(track, d)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local gx, gy, GW, GH = x0 + 8, H.M + 22, 240, 126
    local Zs = u(1000) / 1000
    H.cell(gx, gy, GW, GH)
    local view = ILV[d.guid] or "decay"
    for i, v in ipairs({ { "decay", "Decay" }, { "spec", "Spectrum" } }) do
      local bx = gx + 4 + (i - 1) * 46
      H.box(bx, gy + 3, 44, 11, view == v[1] and H.ONC or H.WHITE)
      H.label_box(bx, gy + 3, 44, 11, v[2], 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, gy + 3, 44, 11) then ILV[d.guid] = v[1]; view = v[1]; H.mouse.pressed = false end
    end
    local base = (function()
      if not d.st_fx or not S.is_st(track, d.st_fx) then return nil end
      local id = math.floor((r.TrackFX_GetParam(track, d.st_fx, 0)) + 0.5)
      return id >= 1 and 20000000 + id * 10000 or nil
    end)()
    if view == "decay" then









      local function num(p) return tonumber((shown(track, d, p) or ""):match("[-%d%.]+")) end
      local rt = num(P["Env Rev Time"]) or 1.5
      local lm = num(P["Low Decay Mult"]) or 1
      local hm = num(P["High Decay Mult"]) or 1
      local lf = num(P["Low-Mid Freq"]) or 400
      local hf = num(P["High-Mid Freq"]) or 4000
      local tmax = math.max(rt * lm, rt * hm, rt)
      local L, R, T, B = ox + u(gx + 26) + 1, ox + u(gx + GW - 30), oy + u(gy + 18) + 1, oy + u(gy + GH - 12) - 1
      local FLOOR, TOP = 0xdbe5ef, 0x2f7fd6
      local key = ("%.4f|%.3f|%.3f|%.1f|%.1f|%d|%d|%d|%d"):format(rt, lm, hm, lf, hf, L, R, T, B)
      local cache = ILD[d.guid]
      if not cache or cache.key ~= key then
        local function smooth(x) x = math.max(0, math.min(1, x)); return x * x * (3 - 2 * x) end
        local function mult(f)
          local m = lm + (1 - lm) * smooth(math.log(f / lf, 2) + 0.5)
          return m + (hm - 1) * smooth(math.log(f / hf, 2) + 0.5)
        end
        local function hash(a, b)
          local h = (a * 73856093 ~ b * 19349663 ~ 0x5bd1e995) & 0x7fffffff
          h = (h * 1103515245 + 12345) & 0x7fffffff
          h = (h ~ (h >> 13)) * 1274126177 & 0x7fffffff
          return (h % 1000000 + 0.5) / 1000000
        end
        local function speck(i, bin) return math.max(-14, math.min(5, 10 * math.log(-math.log(hash(i, bin)), 10) + 2.5)) end
        local nx, ny = 110, 64
        local runs = {}
        for j = 0, ny - 1 do
          local f = 100 * 200 ^ ((j + 0.5) / ny)
          local bin = math.floor(f / 25)
          local streak = (hash(9973, bin) - 0.5) * 3
          local tr = rt * mult(f)
          local y1, y0 = B - (B - T) * j / ny, B - (B - T) * (j + 1) / ny
          local cur, cx0
          for i = 0, nx do
            local q = -1
            if i < nx then
              local t = (i + 0.5) / nx * tmax
              local g = 0.5 * speck(i, bin) + 0.5 * speck(i + 1, bin) + streak
              local k = math.max(0, math.min(1, (-60 * t / tr + g + 60) / 60))
              q = math.floor(k * 16 + 0.5)
            end
            if q ~= cur then
              if cur and cur > 0 then
                runs[#runs + 1] = { L + (R - L) * cx0 / nx, math.floor(y0), L + (R - L) * i / nx, math.floor(y1) + 1, mix(FLOOR, TOP, cur / 16) }
              end
              cur, cx0 = q, i
            end
          end
        end
        cache = { key = key, runs = runs }
        ILD[d.guid] = cache
      end
      r.ImGui_DrawList_AddRectFilled(dl, L, T, R, B, col(FLOOR))
      for _, q in ipairs(cache.runs) do r.ImGui_DrawList_AddRectFilled(dl, math.floor(q[1]), q[2], math.floor(q[3]) + 1, q[4], col(q[5])) end
      r.ImGui_DrawList_AddRect(dl, L - 1, T - 1, R + 1, B + 1, col(0xc3cfda), 0, 0, 1)

      local bx = R + u(4)
      for k = 0, 15 do
        local ya, yb = T + (B - T) * k / 16, T + (B - T) * (k + 1) / 16
        r.ImGui_DrawList_AddRectFilled(dl, bx, math.floor(ya), bx + u(3), math.floor(yb) + 1, col(mix(FLOOR, TOP, 1 - (k + 0.5) / 16)))
      end
      for _, t in ipairs({ 0, -24, -48, -60 }) do
        H.text(gx + GW - 3, tostring(t), 3, 0x8a9bab, ((T + (B - T) * (-t) / 60) - oy) / Zs, "r")
      end
      local function y_of(f) return (B - (B - T) * math.log(f / 100) / math.log(200) - oy) / Zs end
      for _, t in ipairs({ { 100, "100" }, { 500, "500" }, { 3000, "3k" }, { 20000, "20k" } }) do H.text(gx + 24, t[2], 3, 0x8a9bab, y_of(t[1]), "r") end
      local Lu, Ru = (L - ox) / Zs, (R - ox) / Zs
      H.text(Lu, "0 s", 3, 0x8a9bab, gy + GH - 6)
      H.text((Lu + Ru) / 2, ("%.2f"):format(tmax / 2), 3, 0x8a9bab, gy + GH - 6, "c")
      H.text(Ru, ("%.2f s"):format(tmax), 3, 0x8a9bab, gy + GH - 6, "r")
      d.il_tmax = tmax
    else
      local L, R, T, B = ox + u(gx + 22) + 1, ox + u(gx + GW - 22) - 1, oy + u(gy + 18) + 1, oy + u(gy + GH - 12) - 1
      local function fx_of(f) return gx + 22 + (GW - 44) * math.log(f / 20) / math.log(1000) end
      for _, db in ipairs({ 0, -12, -24, -36, -48, -60, -72, -84 }) do
        local Y = math.floor(B - (B - T) * (db + 84) / 84) + 0.5
        r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(0xe6ecf1), 1)
        local yu = (Y - oy) / Zs
        H.text(gx + 20, tostring(db), 3, 0x8a9bab, yu, "r"); H.text(gx + GW - 20, tostring(db), 3, 0x8a9bab, yu)
      end
      for _, t in ipairs({ { 20, "20" }, { 100, "100" }, { 500, "500" }, { 3000, "3k" }, { 20000, "20k" } }) do
        H.text(fx_of(t[1]), t[2], 3, 0x8a9bab, gy + GH - 6, "c")
      end
      if base then
        local sr = r.gmem_read(base); if sr < 8000 then sr = 48000 end
        local sp = SP[d.guid] or {}; SP[d.guid] = sp
        local n = math.floor(R) - math.floor(L)
        local prev
        r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
        for x = 0, n do
          local f0 = 20 * 1000 ^ (x / n); local f1 = 20 * 1000 ^ ((x + 1) / n)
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
          sp[x] = (sp[x] or v) + (v - (sp[x] or v)) * 0.15
          local X = math.floor(L) + x
          local Y = B - (B - T) * (sp[x] + 84) / 84
          r.ImGui_DrawList_AddRectFilled(dl, X, Y, X + 1, B, (col(LSB) & 0xffffff00) | 0x40)
          if prev then r.ImGui_DrawList_AddLine(dl, X - 0.5, prev, X + 0.5, Y, col(LSB), H.LNp()) end
          prev = Y
        end
        r.ImGui_DrawList_PopClipRect(dl)
      else
        H.text(gx + GW / 2, "Scope: off", 3, 0x5f7585, gy + GH / 2, "c")
      end
    end
    knob6(track, d, P, x0, { { "Env Rev Time", "Rev Time", "s" }, { "Dry/Wet Mix", "Dry / Wet" }, { "Reverb Pre-delay", "Pre-delay", "ms" },
      { "Master Gain", "Level", "dB" }, { "Low Decay Mult", "Low Decay" }, { "High Decay Mult", "High Decay" } })
    d.st_view = { base = base, gy = gy, view = view }
  end



  local function draw_cr(track, d, x0)
    local P = params(track, d)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local gx, gy, GW, GH = x0 + 12, H.M + 26, 232, 118
    H.cell(x0 + 8, H.M + 22, 240, 126); H.wc(true); H.cell(gx, gy, GW, GH); H.wc(nil)
    local L, R, T, B = ox + u(gx) + 1, ox + u(gx + GW) - 1, oy + u(gy) + 1, oy + u(gy + GH - 12) - 1
    local function fx_of(f) return gx + 1 + (GW - 2) * math.log(f / 200) / math.log(100) end
    local function y_of(db) return B - (B - T) * (db + 24) / 48 end
    for _, db in ipairs({ 24, 12, 0, -12, -24 }) do
      local Y = math.floor(y_of(db)) + 0.5
      r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(db == 0 and 0xc8d2dc or 0xe6ecf1), 1)
    end
    for _, t in ipairs({ { 1000, "1 kHz" }, { 3000, "3 kHz" }, { 10000, "10 kHz" } }) do
      local X = math.floor(ox + u(fx_of(t[1]))) + 0.5
      r.ImGui_DrawList_AddLine(dl, X, T, X, B, col(0xe6ecf1), 1)
      H.text(fx_of(t[1]), t[2], 3, 0x8a9bab, gy + GH - 6, "c")
    end
    local function num(s) return tonumber((s or ""):match("[-%d%.]+")) end
    local curves = {
      { "Refl. Roll-off Freq", "Refl. Roll-off Slope", 0xb9a3e8, "Refl." },
      { "Reverb Rolloff Freq", "Reverb Roll-off Slope", LSP, "Reverb" },
    }
    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
    for ci, c in ipairs(curves) do
      local fs = shown(track, d, P[c[1]]); local fc = (num(fs) or 8) * (fs:find("k") and 1000 or 1)
      local sl = num(shown(track, d, P[c[2]])) or 6
      local n = sl / 6
      local prev
      for X = math.floor(L), math.floor(R), 2 do
        local f = 200 * 100 ^ ((X - L) / (R - L))
        local db = -10 * math.log(1 + (f / fc) ^ (2 * n), 10)
        local Y = y_of(math.max(-24, db))
        if prev then r.ImGui_DrawList_AddLine(dl, X - 2, prev, X, Y, col(c[3]), 1.5 * H.LNp()) end
        prev = Y
      end

      local Xh, Yh = ox + u(fx_of(fc)), y_of(-10 * math.log(2, 10))
      r.ImGui_DrawList_AddCircleFilled(dl, Xh, Yh, u(3.5), col(c[3]), 0)
      H.text(gx + 6, ("%s %s, %s dB/oct"):format(c[4], fs, tostring(sl)), 3, c[3], gy + 8 + (ci - 1) * 11)
    end
    r.ImGui_DrawList_PopClipRect(dl)
    knob6(track, d, P, x0, { { "Reverb Time", "Rev Time" }, { "Reverb Pre-delay", "Pre-delay" }, { "Reverb Bass Contour", "Bass" },
      { "Reverb Roll-off Contour", "Treble" }, { "Refl. / Reverb Mix", "Refl / Rev" }, { "Dry / Wet Mix", "Dry / Wet" } })
    d.st_view = { gy = gy }
  end



  local function group(x, y, w, h, title)
    H.cell(x, y, w, h)
    if title then H.text(x + w / 2, title, 3, VAL, y + 7, "c") end
  end
  local function draw_sm(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22

    local x = x0 + 8

    group(x, gy, 48, 102); knob(track, d, P["Mix"], "MIX", x + 24, gy + 29, 8, VAL); knob(track, d, P["Width"], "WIDTH", x + 24, gy + 77, 8, VAL)
    x = x + 54
    group(x, gy, 108, 102); knob(track, d, P["Delay_Ms"], "DELAY", x + 27, gy + 52, 16, VAL); knob(track, d, P["DelayWarp"], "WARP", x + 81, gy + 52, 16, VAL)
    x = x + 114
    group(x, gy, 48, 102); knob(track, d, P["Feedback"], "FEEDBACK", x + 24, gy + 29, 8, VAL); knob(track, d, P["Density"], "DENSITY", x + 24, gy + 77, 8, VAL)
    x = x + 54
    group(x, gy, 48, 102, "MOD"); knob(track, d, P["ModRate"], "Rate", x + 24, gy + 37, 7.5, VAL, nil, true); knob(track, d, P["ModDepth"], "Depth", x + 24, gy + 78, 7.5, VAL, nil, true)
    x = x + 54
    group(x, gy, 48, 102, "EQ"); knob(track, d, P["HighCut"], "High", x + 24, gy + 37, 7.5, VAL, nil, true); knob(track, d, P["LowCut"], "Low", x + 24, gy + 78, 7.5, VAL, nil, true)



    local MODES = { "Gemini", "Hydra", "Centaurus", "Sagittarius", "Great Annihilator", "Andromeda", "Lyra", "Capricorn",
      "Triangulum", "Large Magellanic Cloud", "Cirrus Major", "Cirrus Minor", "Cassiopeia", "Orion", "Aquarius", "Pisces",
      "Scorpio", "Libra", "Leo", "Virgo", "Pleiades", "Sirius" }
    local UNITS = { "Msec", "Note", "Dotted", "Triplet" }
    local function cycle(p, names, steps, label, bx, bw)
      if not p then return end
      local i = math.max(1, math.min(#names, math.floor(gv(track, d, p) * steps + 0.5)))
      H.box(bx, gy + 111, bw, 12, H.WHITE)
      H.label_box(bx, gy + 111, bw, 12, label .. names[i], 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, gy + 111, bw, 12) then
        local ni = i % #names + 1
        r.Undo_BeginBlock2(0); H.set(track, d.fx, p, ni / steps)
        r.Undo_EndBlock2(0, "Tobo FX Rack: Supermassive " .. names[ni], -1)
        H.mouse.pressed = false
      end
    end
    H.cell(x0 + 8, gy + 108, 324, 18)
    cycle(P["DelaySync"], UNITS, 4, "", x0 + 14, 90)
    cycle(P["Mode"], MODES, 24, "MODE: ", x0 + 110, 216)
    d.st_view = { gy = gy }
  end



  local LPT = {}
  local function draw_lp(track, d, x0)
    local P = params(track, d)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local gy = H.M + 25
    H.cell(x0 + 8, H.M + 22, 142, 126); H.cell(x0 + 156, H.M + 22, 72, 126)
    local cx, cy = x0 + 79, gy + 66
    local p = P["Decay"]
    if p then

      if not LPT.ticks then
        LPT.ticks = {}
        local function secs(v) local _, s = r.TrackFX_FormatParamValueNormalized(track, d.fx, p, v, ""); return tonumber((s or ""):match("[%d%.]+")) or math.huge end
        for _, t in ipairs({ 0.5, 1, 2, 4, 8, 16, 32 }) do
          local lo, hi = 0, 1
          for _ = 1, 30 do local mid = (lo + hi) / 2; if secs(mid) < t then lo = mid else hi = mid end end
          LPT.ticks[#LPT.ticks + 1] = { (lo + hi) / 2, t == 0.5 and ".5" or tostring(t) }
        end
        LPT.ticks[#LPT.ticks + 1] = { 1, "inf" }
      end
      local R1 = 28
      for _, t in ipairs(LPT.ticks) do
        local a = math.rad(-135 + 270 * t[1])
        local x1, y1 = cx + math.sin(a) * (R1 - 3), cy - math.cos(a) * (R1 - 3)
        local x2, y2 = cx + math.sin(a) * (R1 + 1), cy - math.cos(a) * (R1 + 1)
        r.ImGui_DrawList_AddLine(dl, ox + u(x1), oy + u(y1), ox + u(x2), oy + u(y2), col(H.INK), H.LNp())
        local tx, ty = cx + math.sin(a) * (R1 + 9), cy - math.cos(a) * (R1 + 9)
        H.text(tx, t[2] == "inf" and "INF" or t[2], 3, t[2] == "inf" and 0xc0392b or H.INK, ty, "C")
      end
      H.text(cx, "DECAY", 3, H.INK, gy + 6, "c")
      local v = H.knob_control(track, { fx = d.fx, name = d.name }, { p = p, name = "Decay" }, cx, cy)
      H.knob(cx, cy, v, H.WHITE, nil, nil, 20)
      H.text(cx, shown(track, d, p) .. " s", 3, H.INK, gy + 112, "c")
    end
    knob(track, d, P["Mix"], "MIX", x0 + 192, gy + 35, 9, nil, "%")
    knob(track, d, P["Low Cut"], "LOW CUT", x0 + 192, gy + 92, 9, nil, "Hz")
    local mp = P["Mod Enable"]
    if mp then
      local on = gv(track, d, mp) > 0.5
      H.box(x0 + 14, gy + 105, 34, 12, on and H.ONC or H.WHITE); H.label_box(x0 + 14, gy + 105, 34, 12, "Mod", 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(x0 + 14, gy + 105, 34, 12) then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, mp, on and 0 or 1); r.Undo_EndBlock2(0, "Tobo FX Rack: Little Plate mod " .. (on and "off" or "on"), -1); H.mouse.pressed = false
      end
    end
    d.st_view = { gy = gy, cx = cx, cy = cy }
  end




  local RVB = {}
  local RVC = 0x2f7fd6
  local function draw_rvb(track, d, x0)
    local P = params(track, d)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local gx, gy, GW, GH = x0 + 8, H.M + 22, 240, 126
    H.cell(gx, gy, GW, GH)
    local st = RVB[d.guid] or {}; RVB[d.guid] = st
    local L, R = gx + 10, gx + GW - 10
    local T, B = gy + 17, gy + GH - 28
    local LO, HI = math.log(20), math.log(20000)
    local function X_of(f) return L + (R - L) * (math.log(math.max(20, math.min(20000, f))) - LO) / (HI - LO) end
    local function f_of(X) return math.exp(LO + (HI - LO) * (X - L) / (R - L)) end
    r.ImGui_DrawList_AddRectFilled(dl, ox + u(L), oy + u(T), ox + u(R), oy + u(B), col(H.WHITE), 0)

    for _, g in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do
      local X = X_of(g[1])
      r.ImGui_DrawList_AddLine(dl, ox + u(X), oy + u(T), ox + u(X), oy + u(B), col(0xd0d6de), H.LNp())
      H.text(X, g[2], 3, H.INK, B + 7, "c")
    end
    local hp, lp = P["Hipass"], P["Lowpass"]
    local hz_hp = hp and gv(track, d, hp) * 20000 or 0
    local hz_lp = lp and gv(track, d, lp) * 20000 or 20000
    local xa, xb = hz_hp <= 20 and L or X_of(hz_hp), hz_lp >= 20000 and R or X_of(hz_lp)

    if xb > xa then
      r.ImGui_DrawList_AddRectFilled(dl, ox + u(xa), oy + u(T), ox + u(xb), oy + u(B), col(0xcfe0f4), 0)
    end
    for _, e in ipairs({ { xa, hz_hp > 20 }, { xb, hz_lp < 20000 } }) do
      r.ImGui_DrawList_AddLine(dl, ox + u(e[1]), oy + u(T), ox + u(e[1]), oy + u(B), col(e[2] and RVC or 0x9fb2c8), 2 * H.LNp())
    end
    H.text(gx + 10, "HP " .. (hz_hp > 20 and ("%d Hz"):format(math.floor(hz_hp + 0.5)) or "off"), 3, H.INK, gy + 9)
    H.text(gx + GW - 10, "LP " .. (hz_lp < 20000 and ("%d Hz"):format(math.floor(hz_lp + 0.5)) or "off"), 3, H.INK, gy + 9, "r")

    H.text(gx + 10, "Pre-delay " .. shown(track, d, P["Delay"]) .. " ms", 3, H.INK, gy + GH - 9)
    H.text(gx + GW - 10, "Room " .. shown(track, d, P["Room size"]), 3, H.INK, gy + GH - 9, "r")

    if (hp or lp) and H.mouse.pressed and not H.busy() and H.hit_rect(gx, T, GW, B - T) then
      local mx = H.mouse.x / (u(10000) / 10000)
      local which = (math.abs(mx - xa) <= math.abs(mx - xb) and hp) and hp or (lp or hp)
      st.drag = { p = which, x = H.mouse.x, f = math.max(20, math.min(20000, which == hp and hz_hp or hz_lp)) }
      H.mouse.pressed = false
    end
    if st.drag then
      if H.mouse.down then
        local f1 = st.drag.f * math.exp((HI - LO) * (H.mouse.x - st.drag.x) / ((R - L) * u(1000) / 1000))
        H.set(track, d.fx, st.drag.p, math.max(0, math.min(1, f1 / 20000)))
      else
        r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name, 2); st.drag = nil
      end
    end
    knob6(track, d, P, x0, { { "Wet", "WET", "dB" }, { "Dry", "DRY", "dB" }, { "Room size", "ROOM" },
      { "Dampening", "DAMP" }, { "Width", "WIDTH" }, { "Delay", "DELAY", "ms" } })
    d.st_view = { gy = gy, gx = gx, GW = GW, GH = GH, X_of = X_of, f_of = f_of, T = T, B = B }
  end
  local DRAW = { il = draw_il, cr = draw_cr, sm = draw_sm, lp = draw_lp, rvb = draw_rvb }
  function M.draw(track, d, x0) return DRAW[d.st](track, d, x0) end
  return M
end
