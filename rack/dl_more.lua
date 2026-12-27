-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)




local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = {
    { "ValhallaFreqEcho", "fe", 360, false }, { "ValhallaSpaceModulator", "vm", 300, false },
    { "Little PrimalTap", "pt", 352, false }, { "Megaverb", "mv", 358, false },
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
  local function knob(track, d, p, label, cx, cy, kr, face, unit)
    if not p then return end
    H.text(cx, label:upper(), 3, H.INK, cy - (kr > 8 and 22 or 19) - (kr > 12 and (kr - 11) or 0), "c")
    local v = H.knob_control(track, { fx = d.fx, name = d.name }, { p = p, name = label }, cx, cy)
    H.knob(cx, cy, v, face or H.WHITE, nil, nil, kr)
    local sv = shown(track, d, p)
    if unit and sv:match("^[-%d%.]+$") then sv = sv .. unit end
    H.text(cx, sv, 3, H.INK, cy + (kr > 8 and 18.5 or 15) + (kr > 12 and (kr - 11) or 0), "c")
  end

  local function button(track, d, x, y, w, h, label, on, onclick, what)
    H.box(x, y, w, h, on and H.ONC or H.WHITE)
    H.label_box(x, y, w, h, label, 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, h) then
      r.Undo_BeginBlock2(0); onclick(); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what, -1)
      H.mouse.pressed = false
    end
  end
  local function group(x, y, w, h, title, c)
    H.cell(x, y, w, h)
    if title then H.text(x + w / 2, title, 3, c, y + 7, "c") end
  end

  local ST = {}
  local function stt(d) ST[d.guid] = ST[d.guid] or {}; return ST[d.guid] end
  local function drag_end(track, d, st, key)
    r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name, 2); st[key] = nil
  end
  local function vslider(track, d, p, x, y0, y1, col_, dim)
    if not p then return end
    local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
    local v = gv(track, d, p)
    local X = math.floor(ox + u(x)) + 0.5
    r.ImGui_DrawList_AddRectFilled(dl, X - u(2), oy + u(y0), X + u(2), oy + u(y1), H.col(0xdde6ed), u(2))
    local ty = y1 - v * (y1 - y0)
    r.ImGui_DrawList_AddRectFilled(dl, X - u(1), oy + u(ty), X + u(1), oy + u(y1), H.col(dim and 0xc3cbd4 or col_))
    local pw = 26
    H.box(x - pw / 2, ty - 6, pw, 12, dim and 0xc3cbd4 or col_)
    H.label_box(x - pw / 2, ty - 6, pw, 12, (shown(track, d, p):gsub(" ", "")), 3, H.WHITE)
    local st = stt(d)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x - 13, y0 - 6, 26, y1 - y0 + 12) then
      st.drag = { p = p, y = H.mouse.y, v = v, y0 = y0, y1 = y1 }; H.mouse.pressed = false
    end
    if st.drag and st.drag.p == p then
      if H.mouse.down then
        local Zs = u(10000) / 10000
        H.set(track, d.fx, p, math.max(0, math.min(1, st.drag.v - (H.mouse.y - st.drag.y) / Zs / (st.drag.y1 - st.drag.y0))))
      else drag_end(track, d, st, "drag") end
    end
  end
  local function hslider(track, d, p, x0, x1, y, col_, pw, ph)
    if not p then return end
    local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
    local v = gv(track, d, p)
    local Y = math.floor(oy + u(y)) + 0.5
    r.ImGui_DrawList_AddLine(dl, ox + u(x0), Y, ox + u(x1), Y, H.col(0xc3cbd4), H.LNp())
    local tx = x0 + v * (x1 - x0)
    pw, ph = pw or 30, ph or 12
    H.box(tx - pw / 2, y - ph / 2, pw, ph, col_)
    H.label_box(tx - pw / 2, y - ph / 2, pw, ph, (shown(track, d, p):gsub(" ", "")), 3, H.WHITE)
    local st = stt(d)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x0 - pw / 2, y - ph / 2 - 1, x1 - x0 + pw, ph + 2) then
      st.hdrag = { p = p, x = H.mouse.x, v = v, w = x1 - x0 }; H.mouse.pressed = false
    end
    if st.hdrag and st.hdrag.p == p then
      if H.mouse.down then
        local Zs = u(10000) / 10000
        H.set(track, d.fx, p, math.max(0, math.min(1, st.hdrag.v + (H.mouse.x - st.hdrag.x) / Zs / st.hdrag.w)))
      else drag_end(track, d, st, "hdrag") end
    end
  end





  local FEB = 0x4a70b8
  local SYNC = { "Free", "Free", "1/64", "1/32", "1/16", "1/8", "1/4", "2/4", "4/4", "8/4", "1/64.", "1/32.", "1/16.",
    "1/8.", "1/4.", "2/4.", "4/4.", "1/64T", "1/32T", "1/16T", "1/8T", "1/4T", "2/4T", "4/4T" }

  local function sync_step(v) return math.max(0, math.min(23, math.floor(v * 23))) end
  local function draw_fe(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    local x = x0 + 8
    group(x, gy, 344, 102); H.cell(x, gy + 108, 344, 18)

    local cy = gy + 53
    knob(track, d, P["wetDry"], "Mix", x + 26, cy, 9, FEB)
    knob(track, d, P["delay"], "Delay", x + 78, cy, 9, FEB)
    knob(track, d, P["shift"], "Shift", x + 146, cy, 18, H.WHITE)
    knob(track, d, P["feedback"], "Feedback", x + 214, cy, 9, FEB)
    knob(track, d, P["lowCut"], "Low Cut", x + 266, cy, 9, FEB)
    knob(track, d, P["highCut"], "High Cut", x + 318, cy, 9, FEB)
    local sp = P["sync"]
    if sp then
      local i = sync_step(gv(track, d, sp))
      button(track, d, x + 6, gy + 111, 163, 12, "Delay Sync: " .. SYNC[i + 1], i > 1, function()
        local j = i + 1
        while j <= 23 and SYNC[j + 1] == SYNC[i + 1] do j = j + 1 end
        if j > 23 then j = 0 end
        H.set(track, d.fx, sp, j == 23 and 1 or (j + 0.5) / 23)
      end, "delay sync")
    end
    local op = P["stereo"]
    if op then
      local st = shown(track, d, op)
      button(track, d, x + 175, gy + 111, 163, 12, "Output Mode: " .. (st == "mono" and "Mono" or "Stereo"), false, function()
        H.set(track, d.fx, op, st == "mono" and 1 or 0)
      end, "output mode")
    end
    d.st_view = { gy = gy, sync = sp and SYNC[sync_step(gv(track, d, sp)) + 1] }
  end


  local VMC = { 0xe8197d, 0xf26a3d, 0xf2c230, 0x3d7fe8, 0x4cbf3c }
  local VMODES = {
    { "Up", "Up", "unidirectional barberpole flanging / pitch shift" },
    { "Up/Down", "Up/Down", "barberpole flanging / pitch shift, with", "different shift direction in each output channel" },
    { "TZFlange+", "TZF+", "random through zero flanging,", "with delay signals added together" },
    { "TZFlange-", "TZF-", "random through zero flanging, with", "delay signals subtracted from each other" },
    { "TriFlange", "Tri", "antiphase triangle wave modulation" },
    { "Ocho", "Ocho", "8-phase unidirectional barberpole flanging / pitch shift" },
    { "Doubler", "Doubler", "2 detuned voices with wide stereo spread" },
    { "VariUp", "VariUp", "unidirectional barberpole flanging / glitch shifting" },
    { "VariUpDown", "VariUpDown", "glitch shifting, with different", "shift direction in each output channel" },
    { "Ensemble360", "Ensemble360", "diffuse ensemble modulation", "manual delay is 10X displayed value" },
    { "Symphonic", "Symphonic", "complex modulation with diffuse feedback", "manual delay is 10X displayed value" },
  }
  local function draw_vm(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    local x = x0 + 8
    group(x, gy, 284, 102); H.cell(x, gy + 108, 284, 18)
    local names = { { "wetDry", "Mix" }, { "rate", "Rate" }, { "depth", "Depth" }, { "feedback", "Feedback" }, { "manual", "Manual" } }
    for i, k in ipairs(names) do knob(track, d, P[k[1]], k[2], x + 28.4 + (i - 1) * 56.8, gy + 36.5, 12, VMC[i]) end
    local mp = P["Mode"]
    if mp then
      local s = shown(track, d, mp)
      local i
      for j, m in ipairs(VMODES) do if m[1] == s then i = j end end
      i = i or math.max(1, math.min(11, math.floor(gv(track, d, mp) * 11 + 0.01)))
      local m = VMODES[i]
      H.text(x + 13, m[2] .. ": " .. m[3], 3, H.INK, gy + 76)
      if m[4] then H.text(x + 13, m[4], 3, H.INK, gy + 88) end
      button(track, d, x + 6, gy + 111, 272, 12, "Mode: " .. m[2], false, function()
        local ni = i % 11 + 1
        H.set(track, d.fx, mp, ni == 11 and 1 or (ni + 0.5) / 11)
      end, "mode")
      d.st_view = { gy = gy, mode = m[2] }
    else
      d.st_view = { gy = gy }
    end
  end



  local PTR, PTB = 0xd8342c, 0x2f6fd0
  local function draw_pt(track, d, x0)
    local P = params(track, d)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local gy = H.M + 22
    local x = x0 + 8



    group(x, gy, 336, 126)
    local CY = gy + 63

    H.text(x + 31, "PRIME", 3, H.INK, CY - 18, "c")
    local lx, ly = x + 10, CY - 10
    r.ImGui_DrawList_AddRectFilled(dl, ox + u(lx), oy + u(ly), ox + u(lx + 42), oy + u(ly + 20), col(0x2a0c0c), u(2))
    local tv = (shown(track, d, P["Time"]):match("[%d%.]+")) or ""
    H.text(lx + 21, tv, 3, 0xff4a3a, CY, "c")
    H.text(x + 31, "ms", 3, 0x8a9bab, CY + 18, "c")
    knob(track, d, P["Time"], "TIME", x + 90, CY + 1, 13, PTR, " ms")
    knob(track, d, P["Adjust"], "ADJUST", x + 142, CY + 1, 10, PTB, "x")

    local mp = P["Multiply"]
    if mp then
      H.text(x + 200, "MULTIPLY", 3, H.INK, CY - 22, "c")
      local cur = math.floor(gv(track, d, mp) * 3 + 0.5)
      for i, nm in ipairs({ "1X", "2X", "4X", "8X" }) do
        local bx, by = x + 176 + ((i - 1) % 2) * 25, CY - 15 + ((i - 1) // 2) * 17
        button(track, d, bx, by, 23, 13, nm, cur == i - 1, function() H.set(track, d.fx, mp, (i - 1) / 3) end, "multiply " .. nm)
      end
    end


    local fy0, fy1 = gy + 24, gy + 84
    for i, k in ipairs({ { "InputGain", "IN", 0x3aa64a }, { "Feedback", "FB", PTR }, { "Mix", "MIX", PTB } }) do
      local fx_ = x + 255 + (i - 1) * 30
      vslider(track, d, P[k[1]], fx_, fy0, fy1, k[3])
      H.text(fx_, k[2], 3, H.INK, gy + 99, "c")
    end
    d.st_view = { gy = gy }
  end



  local GT, GP = 0x2c8a9c, 0x8a6cc8
  local function mixc(a, b, f)
    local o = 0
    for _, sh in ipairs({ 16, 8, 0 }) do
      local p, q = (a >> sh) & 255, (b >> sh) & 255
      o = o | (math.floor(p + (q - p) * f + 0.5) << sh)
    end
    return o
  end
  local SYNCN = { "Time", "Note", "Dotted", "Triplet" }
  local function sync_i(track, d, p) return math.max(0, math.min(3, math.floor(gv(track, d, p) * 3 + 0.5))) end



  local function decay_pic(track, d, P, x, y, w, h)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local L, T, R, B = ox + u(x), oy + u(y), ox + u(x + w), oy + u(y + h)
    for k = 1, 6 do
      local X = math.floor(L + (R - L) * k / 7) + 0.5
      r.ImGui_DrawList_AddLine(dl, X, T, X, B, col(0xe6ecf1), 1)
    end
    local ds = shown(track, d, P["Verb Decay"])
    local dsec = tonumber(ds:match("[%d%.]+")) or 4
    if ds:find("ms") then dsec = dsec / 1000 end
    local inf = ds:find("Inf") ~= nil
    local pd = 0
    if sync_i(track, d, P["Verb Predelay Sync"]) == 0 then pd = tonumber(shown(track, d, P["Verb Predelay"]):match("[%d%.]+")) or 0 end
    local s = (R - L) / 230
    local x0 = L + s * (3 + 0.13 * pd)
    local xp = x0 + s * 15
    local xe = inf and math.huge or xp + s * (36 + 82.7 * math.log(math.max(0.05, dsec) / 0.5))
    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
    local step = math.max(1, math.floor(u(1)))
    for X = math.floor(x0), math.floor(R), step do
      local hgt
      if X < xp then

        local f = (X - x0) / (xp - x0)
        hgt = f * (((X // step) % 3 == 0) and 1 or 0.55)
      else
        hgt = inf and 1 or math.max(0, 1 - (X - xp) / (xe - xp))
      end
      if hgt > 0 then
        r.ImGui_DrawList_AddRectFilled(dl, X, B - (B - T) * hgt, X + step, B, col(mixc(GT, GP, (X - L) / (R - L))))
      end
    end
    r.ImGui_DrawList_PopClipRect(dl)
    r.ImGui_DrawList_AddLine(dl, L, math.floor(B) + 0.5, R, math.floor(B) + 0.5, col(0xc3cfda), 1)
    return dsec, inf
  end
  local function draw_mv(track, d, x0)
    local P = params(track, d)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    local gy = H.M + 22
    local x = x0 + 8

    group(x, gy, 176, 107, "REVERB", GT)
    local dsec, inf = decay_pic(track, d, P, x + 6, gy + 13, 130, 19)

    hslider(track, d, P["Verb Decay"], x + 18, x + 124, gy + 43, GT, nil, 10)
    H.text(x + 71, "DECAY", 3, H.INK, gy + 53.5, "c")
    local psync = P["Verb Predelay Sync"]
    local pi_ = psync and sync_i(track, d, psync) or 0
    hslider(track, d, pi_ == 0 and P["Verb Predelay"] or P["Verb Predelay Note"], x + 18, x + 124, gy + 66, GT, nil, 10)

    if psync then
      local lab = ("Predelay (" .. SYNCN[pi_ + 1] .. ")"):upper()
      H.text(x + 71, lab, 3, H.INK, gy + 76.5, "c")
      if H.mouse.pressed and not H.busy() and H.hit_rect(x + 30, gy + 72.5, 82, 9) then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, psync, ((pi_ + 1) % 4) / 3)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " predelay sync", -1); H.mouse.pressed = false
      end
    end
    hslider(track, d, P["Verb Damping"], x + 18, x + 124, gy + 89, GT, nil, 10)
    H.text(x + 71, "DAMPING", 3, H.INK, gy + 99.5, "c")
    local mp = P["Verb Mode"]
    if mp then
      local cur = math.floor(gv(track, d, mp) * 3 + 0.5)
      for i, nm in ipairs({ "A", "B", "C", "D" }) do
        button(track, d, x + 146, gy + 14 + (i - 1) * 19, 24, 15, nm, cur == i - 1, function() H.set(track, d.fx, mp, (i - 1) / 3) end, "mode " .. nm)
      end
      H.text(x + 158, "MODE", 3, H.INK, gy + 99.5, "c")
    end


    local fx_ = x + 182

    group(fx_, gy, 160, 44, "FILTER", GT)
    local lo, hi = P["Filter Range Low"], P["Filter Range High"]
    if lo and hi then
      local tx0, tx1, ty = fx_ + 22, fx_ + 138, gy + 25
      local vl, vh = gv(track, d, lo), gv(track, d, hi)
      local Y = math.floor(oy + u(ty)) + 0.5
      r.ImGui_DrawList_AddLine(dl, ox + u(tx0), Y, ox + u(tx1), Y, col(0xc3cbd4), H.LNp())
      local a, b = tx0 + vl * (tx1 - tx0), tx0 + vh * (tx1 - tx0)



      local C = u(ty)
      local g = H.LNp()
      local Zs = u(10000) / 10000
      local hp = u(10)
      if b > a then r.ImGui_DrawList_AddRectFilled(dl, ox + u(a), oy + C - 2, ox + u(b), oy + C + 3, col(0x7fc2cf)) end


      for _, e in ipairs({ { lo, a, C - 2 - g - hp, C - 2 - g, C + 3, 0 }, { hi, b, C + 3 + g, C - 2, C + 3 + g, -1 } }) do
        local pw = 36

        local X = ox + u(e[2]) + e[6] * g
        r.ImGui_DrawList_AddRectFilled(dl, X, oy + e[4], X + g, oy + e[5], col(GT))
        local yu = e[3] / Zs
        H.box(e[2] - pw / 2, yu, pw, 10, GT)
        H.label_box(e[2] - pw / 2, yu, pw, 10, (shown(track, d, e[1]):gsub(" ", "")), 3, H.WHITE)
      end
      local st = stt(d)
      if H.mouse.pressed and not H.busy() and H.hit_rect(tx0 - 18, ty - 12, tx1 - tx0 + 36, 24) then
        local p = H.mouse.y / (u(10000) / 10000) < ty and lo or hi
        st.fdrag = { p = p, x = H.mouse.x, v = p == lo and vl or vh, w = tx1 - tx0 }; H.mouse.pressed = false
      end
      if st.fdrag then
        if H.mouse.down then
          local Zs = u(10000) / 10000
          H.set(track, d.fx, st.fdrag.p, math.max(0, math.min(1, st.fdrag.v + (H.mouse.x - st.fdrag.x) / Zs / st.fdrag.w)))
        else drag_end(track, d, st, "fdrag") end
      end
    end

    local function onoff(p, bx, by, what)
      if not p then return false end
      local on = gv(track, d, p) > 0.5


      H.pbox(bx, by, on)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, 12, 12) then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, p, on and 0 or 1)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what .. (on and " off" or " on"), -1); H.mouse.pressed = false
      end
      return on
    end
    local ly = gy + 50
    group(fx_, ly, 96, 57)


    local lon = onoff(P["Lofi On/Off"], fx_ + 4, ly + 4, "lofi")
    H.text(fx_ + 20, "LOFI", 3, lon and GT or 0xa9b6c2, ly + 9.5)
    vslider(track, d, P["Lofi Amount Analog"], fx_ + 28, ly + 18, ly + 37, GT, not lon)
    vslider(track, d, P["Lofi Amount Digital"], fx_ + 68, ly + 18, ly + 37, GT, not lon)
    H.text(fx_ + 28, "ANALOG", 3, H.INK, ly + 49.5, "c"); H.text(fx_ + 68, "DIGITAL", 3, H.INK, ly + 49.5, "c")
    local gx = fx_ + 102
    group(gx, ly, 58, 57)
    local gon = onoff(P["Gate On/Off"], gx + 4, ly + 4, "gate")
    H.text(gx + 20, "GATE", 3, gon and GT or 0xa9b6c2, ly + 9.5)
    local gsync = P["Gate Time Sync"]
    local gi = gsync and sync_i(track, d, gsync) or 0
    vslider(track, d, gi == 0 and P["Gate Time"] or P["Gate Time Note"], gx + 29, ly + 18, ly + 37, GP, not gon)
    if gsync then
      H.text(gx + 29, SYNCN[gi + 1]:upper(), 3, gon and H.INK or 0x9fb3c2, ly + 49.5, "c")
      if H.mouse.pressed and not H.busy() and H.hit_rect(gx + 4, ly + 44, 50, 9) then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, gsync, ((gi + 1) % 4) / 3)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " gate sync", -1); H.mouse.pressed = false
      end
    end

    H.text(x + 4, "DRY", 3, H.INK, gy + 120)
    hslider(track, d, P["Master Mix"], x + 40, x + 300, gy + 120, GT)
    H.text(x + 338, "WET", 3, H.INK, gy + 120, "r")
    d.st_view = { gy = gy, mv_decay = dsec, mv_inf = inf }
  end

  local DRAW = { fe = draw_fe, vm = draw_vm, pt = draw_pt, mv = draw_mv }
  function M.draw(track, d, x0) return DRAW[d.st](track, d, x0) end
  return M
end
