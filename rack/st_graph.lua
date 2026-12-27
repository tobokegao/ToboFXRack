-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)










local r = reaper
return function(H)
  local S = { mode = {}, sel = {} }
  local GX, GW, GH = 8, 240, 126

  local BX, BW = GX + GW + 8, 90
  local SX, SW = BX + BW + 8, 80
  S.W = SX + SW + 8
  S.STFILE = "tobo_rack_stereo.jsfx"

  local BLUE, AZURE, YEL, ORANGE = 0x006599, 0x58a6ff, 0xffcc00, 0xff7a14
  local BC = { { AZURE }, { BLUE, ORANGE }, { BLUE, YEL, ORANGE }, { BLUE, AZURE, YEL, ORANGE } }
  local BN = { { "FULL" }, { "LOW", "HIGH" }, { "LOW", "MID", "HIGH" }, { "LOW", "LO MID", "HI MID", "HIGH" } }
  local XGAP = math.sqrt(2)

  function S.kind(name)
    if name:find("Tobo Imager", 1, true) then return "ti" end
    if name:find("Ozone 11 Imager", 1, true) then return "oz" end
    for _, m in ipairs(S.mods or {}) do local k = m.kind(name); if k then return k end end
  end
  local function mod_of(kind) for _, m in ipairs(S.mods or {}) do if m.width(kind) then return m end end end

  function S.wants_an(name)
    for _, m in ipairs(S.mods or {}) do if m.an_kind and m.an_kind(name) then return true end end
    return false
  end
  function S.width(d)
    if d.st == "oz" then return S.WOZ elseif d.st == "ti" then return S.W end
    local m = mod_of(d.st)

    if m and m.dev_width then return m.dev_width(d) end
    return m and m.width(d.st) or S.W
  end
  function S.has_scope(d)
    if d.st == "ti" or d.st == "oz" then return true end
    local m = mod_of(d.st); return m and m.scope(d.st) or false
  end

  function S.fix_box(track, d, xr, y, enabled)
    local m = d.st and mod_of(d.st)
    if m and m.fix_box then m.fix_box(track, d, xr, y, enabled)

    elseif d.st and S.has_fix(d.st) then S.fix_box_for(track, d, d.st, xr, y, enabled) end
  end

  function S.has_fix(kind)
    for _, m in ipairs(S.mods or {}) do if m.FIX and m.FIX[kind] then return m end end
  end
  function S.fix_box_for(track, d, kind, xr, y, enabled)
    local m = S.has_fix(kind)
    if m and m.fix_box then m.fix_box(track, d, xr, y, enabled, kind) end
  end
  function S.on(d)
    if d.st == nil then
      d.st = S.kind(d.name or "") or (d.orig and S.kind(d.orig)) or false


      local m = d.st and mod_of(d.st)
      if m and m.refuse and m.refuse(d) then d.st = false end
    end
    return d.st and S.mode[d.guid] ~= "knobs"
  end
  function S.is_st(track, fx)
    local ok, id = FXRACK_ident(track, fx)
    return ok and id:lower():match("tobo_rack_stereo%.jsfx$") ~= nil
  end

  local PP = {}
  local function params(track, fx)
    if PP.ti then return PP.ti end
    local t = {}
    for p = 0, r.TrackFX_GetNumParams(track, fx) - 1 do
      local _, pn = r.TrackFX_GetParamName(track, fx, p, "")
      if not t[pn] then t[pn] = p end
    end
    PP.ti = t
    return t
  end
  local function mix(a, b, f)
    local o = 0
    for _, s in ipairs({ 16, 8, 0 }) do
      local p, q = (a >> s) & 255, (b >> s) & 255
      o = o | (math.floor(p + (q - p) * f + 0.5) << s)
    end
    return o
  end
  local function hz_of_text(s)
    local v = tonumber((s or ""):match("[-%d%.]+")) or 0
    if (s or ""):find("k") then v = v * 1000 end
    return v
  end

  local SKEW = math.log(0.5) / math.log((632.4555 - 20) / (20000 - 20))
  local function xo_norm(f) return ((math.max(20, math.min(20000, f)) - 20) / 19980) ^ SKEW end
  local function xo_hz(v) return 20 + 19980 * math.max(0, v) ^ (1 / SKEW) end


  function S.add(track, d)
    if d.st_fx or not FXRACK_alone(track, d) then return end
    r.Undo_BeginBlock2(0)
    if not H.install(S.STFILE) then r.Undo_EndBlock2(0, "Tobo FX Rack: scope (not installed)", -1); return end
    local used = {}
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      for f = 0, r.TrackFX_GetCount(tr) - 1 do if S.is_st(tr, f) then used[math.floor((r.TrackFX_GetParam(tr, f, 0)) + 0.5)] = true end end
    end
    local id = 1
    while used[id] and id < 256 do id = id + 1 end

    local a = r.TrackFX_AddByName(track, "JS:fx_rack_dock/" .. S.STFILE, false, -1000 - ((d.an_post or d.fx) + 1))
    if a >= 0 then r.TrackFX_SetParam(track, a, 0, id); r.TrackFX_Show(track, a, 2) end
    r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " scope on", -1)
  end
  function S.remove(track, d)
    if not d.st_fx then return end
    r.Undo_BeginBlock2(0); r.TrackFX_Delete(track, d.st_fx); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " scope off", -1)
  end
  local function base_of(track, d)
    if not d.st_fx or not S.is_st(track, d.st_fx) then return nil end
    local id = math.floor((r.TrackFX_GetParam(track, d.st_fx, 0)) + 0.5)
    if id < 1 then return nil end
    return 20000000 + id * 10000
  end

  local ST = {}








  local Z = H.inflate
  local OZC = { 0x09b2de, 0xb45ca8, 0xef5c5c, 0x7fb9c2 }
  local OZ = {}
  local function oz_state(track, d)
    local st = OZ[d.guid] or {}
    OZ[d.guid] = st
    local now = r.time_precise()
    if st.t and now - st.t < 1 then return st end
    st.t = now
    local ok, ch = r.TrackFX_GetNamedConfigParm(track, d.fx, "vst_chunk")
    if not ok or not ch or ch == "" then st.err = "no state"; return st end
    if ch == st.ch then return st end
    st.ch = ch
    local js = Z.zlib(Z.b64(ch))
    if not js then st.err = "state not read"; return st end
    local si = js:find('"Stereo Imager"', 1, true)
    if not si then st.err = "no imager in state"; return st end
    local function val(key)
      local i = js:find('"' .. key .. '"', si, true)
      if not i then return nil end
      return js:match('"Value"%s*:%s*([^,%s}]+)', i)
    end
    st.active, st.solo, st.bypass = {}, {}, {}
    for k = 0, 3 do
      st.active[k + 1] = val("Band " .. k .. " Active") == "true"
      st.solo[k + 1] = val("Band " .. k .. " Solo") == "true"
      st.bypass[k + 1] = val("Band " .. k .. " Bypass") == "true"
    end
    st.xo = {}
    for k = 1, 3 do st.xo[k] = tonumber(val("Crossover Cutoff " .. k) or "") end
    st.mode2 = val("Stereoizer Mode") == "1"
    st.err = nil
    return st
  end
  S.oz_state = oz_state
  local OX = { GX = 8, GW = 240 }
  OX.SL = OX.GX + OX.GW + 8
  OX.KN = OX.SL + 96 + 8
  OX.SC = OX.KN + 52 + 8
  S.WOZ = OX.SC + 80 + 8
  local OZSP = {}
  local function draw_oz(track, d, x0)
    local u, ox, oy, dl, col, mouse = H.u, H.ox(), H.oy(), H.dl(), H.col, H.mouse
    local P = PP.oz
    if not P then
      P = {}
      for p = 0, r.TrackFX_GetNumParams(track, d.fx) - 1 do local _, pn = r.TrackFX_GetParamName(track, d.fx, p, ""); if not P[pn] then P[pn] = p end end
      PP.oz = P
    end
    local function g(nm) return P[nm] and r.TrackFX_GetParamNormalized(track, d.fx, P[nm]) or 0 end
    local function shown(nm) return P[nm] and select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, P[nm], "")) or "" end
    local st = oz_state(track, d)
    local sp = OZSP[d.guid] or { m = {}, s = {}, gs = 0 }
    OZSP[d.guid] = sp
    local gx, gy, GW, GH = x0 + OX.GX, H.M + 22, OX.GW, 126

    local LA, LB = math.log(40), math.log(20020)
    local function fx_of(f) return gx + 1 + (GW - 2) * (math.log(math.max(20, f) + 20) - LA) / (LB - LA) end
    local function f_of(ux) return math.exp(LA + (ux - gx - 1) / (GW - 2) * (LB - LA)) - 20 end

    local slots = {}
    for k = 1, 4 do if st.active and st.active[k] then slots[#slots + 1] = k end end
    if #slots == 0 then slots = { 1 } end
    local xo = {}
    for i = 1, #slots - 1 do xo[i] = st.xo and st.xo[i] or 1000 end
    table.sort(xo)
    H.cell(gx, gy, GW, GH)
    local L, R, T, B = ox + u(gx) + 1, ox + u(gx + GW) - 1, oy + u(gy) + 1, oy + u(gy + GH) - 1
    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
    local anysolo = false
    for i = 1, #slots do if st.solo and st.solo[slots[i]] then anysolo = true end end
    for i, k in ipairs(slots) do
      local a = i == 1 and gx + 1 or fx_of(xo[i - 1])
      local b = i == #slots and gx + GW - 1 or fx_of(xo[i])
      local off = (st.bypass and st.bypass[k]) or (anysolo and not st.solo[k])
      local c = mix(OZC[k], 0xffffff, off and 0.92 or 0.8)
      r.ImGui_DrawList_AddRectFilled(dl, ox + u(a), T, ox + u(b), B, col(c))
      sp.lab = sp.lab or {}
      sp.lab[i] = { (a + b) / 2, tostring(k), off and 0x9fb3c2 or OZC[k] }
    end

    for _, f in ipairs({ 60, 100, 300, 600, 1000, 3000, 6000, 10000 }) do
      local X = math.floor(ox + u(fx_of(f))) + 0.5
      r.ImGui_DrawList_AddLine(dl, X, T, X, B, col(0xdde6ed), 1)
    end




    local base = (function()
      if not d.st_fx or not S.is_st(track, d.st_fx) then return nil end
      local id = math.floor((r.TrackFX_GetParam(track, d.st_fx, 0)) + 0.5)
      return id >= 1 and 20000000 + id * 10000 or nil
    end)()
    if base then
      local sr = r.gmem_read(base); if sr < 8000 then sr = 48000 end
      local Zs = u(10000) / 10000
      local n = math.floor(R) - math.floor(L)
      if sp.n ~= n then sp.m, sp.n = {}, n end
      local prev
      for x = 0, n do
        local f0 = f_of((math.floor(L) + x - ox) / Zs)
        local f1 = f_of((math.floor(L) + x + 1 - ox) / Zs)
        local q0, q1 = f0 * 4096 / sr, f1 * 4096 / sr
        local db
        if q1 - q0 < 1 then
          local k = math.max(1, math.min(2047, math.floor(q0))); local t = q0 - k
          db = r.gmem_read(base + 100 + k) * (1 - t) + r.gmem_read(base + 101 + k) * t
        else
          db = -200
          for bb = math.max(1, math.floor(q0 + 0.5)), math.min(2048, math.floor(q1 + 0.5)) do db = math.max(db, r.gmem_read(base + 100 + bb)) end
        end
        local v = (db - 60.2 + 100 + 3.3 * math.log(math.max(20, f0) / 1000, 2)) / 73
        v = math.max(0, math.min(1, v))


        sp.m[x] = (sp.m[x] or v) + (v - (sp.m[x] or v)) * 0.1
        local X = math.floor(L) + x
        local Y = B - (B - T) * sp.m[x]
        if sp.m[x] > 0.004 then r.ImGui_DrawList_AddRectFilled(dl, X, Y, X + 1, B, (col(H.INK) & 0xffffff00) | 0x26) end
        if prev then r.ImGui_DrawList_AddLine(dl, X - 0.5, prev, X + 0.5, Y, col(H.INK), H.LNp()) end
        prev = Y
      end
    end
    for i = 1, #xo do
      local X = math.floor(ox + u(fx_of(xo[i]))) + 0.5
      r.ImGui_DrawList_AddLine(dl, X, T, X, B, col(H.INK), H.LNp())
    end
    r.ImGui_DrawList_PopClipRect(dl)
    for i = 1, #xo do
      local lb = xo[i] >= 1000 and ("%.1fk"):format(xo[i] / 1000) or tostring(math.floor(xo[i] + 0.5))
      local lx = math.max(gx + 2, math.min(gx + GW - 24, fx_of(xo[i]) - 11))

      H.box(lx, gy + 4, 22, 12, H.WHITE); H.text(lx + 11, lb, 3, H.INK, gy + 10, "c")
    end

    for i = 1, #slots do local l = sp.lab and sp.lab[i]; if l then H.text(l[1], l[2], 3, l[3], gy + 30, "c") end end
    for _, t in ipairs({ { 60, "60" }, { 100, "100" }, { 300, "300" }, { 600, "600" }, { 1000, "1k" }, { 3000, "3k" }, { 6000, "6k" }, { 10000, "10k" } }) do
      H.text(fx_of(t[1]) + 2, t[2], 3, 0x8a9bab, gy + GH - 6)
    end
    if st.err then H.text(gx + 6, st.err, 3, 0x5f7585, gy + 46) elseif not base then H.text(gx + 6, "Scope: off", 3, 0x5f7585, gy + 46) end


    local sy0, sy1 = gy + 18, gy + GH - 22
    H.cell(x0 + 254, gy, OX.SC - 260, GH)
    for k = 1, 4 do
      local nm = "IMG: Stereo/Main Band " .. k .. " Width Percent"
      local sx = x0 + OX.SL + 12 + (k - 1) * 24
      local use = st.active and st.active[k]
      local c = use and OZC[k] or 0xc3cbd4
      H.text(sx, tostring(k), 3, use and H.INK or 0x9fb3c2, gy + 8, "c")
      local X = math.floor(ox + u(sx)) + 0.5
      r.ImGui_DrawList_AddLine(dl, X, oy + u(sy0), X, oy + u(sy1), col(0xc3cbd4), u(2))
      local v = g(nm)
      local ty = sy1 - v * (sy1 - sy0)
      local my = (sy0 + sy1) / 2
      r.ImGui_DrawList_AddLine(dl, X, oy + u(my), X, oy + u(ty), col(c), u(2))
      r.ImGui_DrawList_AddCircleFilled(dl, X, oy + u(ty), u(5), col(H.INK), 0)
      r.ImGui_DrawList_AddCircleFilled(dl, X, oy + u(ty), u(5) - H.LNp(), col(use and c or H.WHITE), 0)
      H.text(sx, tostring(math.floor((tonumber(shown(nm)) or 0) + 0.5)), 3, use and H.INK or 0x9fb3c2, gy + GH - 10, "c")
      if mouse.pressed and not H.busy() and P[nm] and H.hit_rect(sx - 10, sy0 - 6, 20, sy1 - sy0 + 12) then
        sp.drag = { nm = nm, y = mouse.y, v = v }; mouse.pressed = false
      end
    end
    if sp.drag then
      if mouse.down then
        local Zs = u(10000) / 10000
        local nv = math.max(0, math.min(1, sp.drag.v - (mouse.y - sp.drag.y) / Zs / (sy1 - sy0)))
        H.set(track, d.fx, P[sp.drag.nm], nv)
      else
        r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: Ozone Imager width", 2); sp.drag = nil
      end
    end

    local kx = x0 + OX.KN + 26
    local dd = { fx = d.fx, name = d.name }
    local function knob(nm, label, cy, unit)
      local p = P[nm]; if not p then return end
      H.text(kx, label:upper(), 3, H.INK, cy - 19, "c")
      local v = H.knob_control(track, dd, { p = p, name = nm }, kx, cy)
      H.knob(kx, cy, v, H.WHITE, nil, nil, 7.5)

      local n = tonumber(shown(nm)) or 0
      H.text(kx, ("%.1f %s"):format(n, unit), 3, H.INK, cy + 15, "c")
    end
    local son = g("IMG: Stereo/Main Enable Stereoizer") > 0.5
    knob("IMG: Stereo/Main Stereoizer Delay", "Stereoize", gy + 26, "ms")
    H.box(kx - 20, gy + 48, 40, 12, son and H.ONC or H.WHITE); H.label_box(kx - 20, gy + 48, 40, 12, son and "On" or "Off", 3, H.INK)
    if mouse.pressed and not H.busy() and H.hit_rect(kx - 20, gy + 48, 40, 12) then
      r.Undo_BeginBlock2(0); H.set(track, d.fx, P["IMG: Stereo/Main Enable Stereoizer"], son and 0 or 1)
      r.Undo_EndBlock2(0, "Tobo FX Rack: Ozone Imager stereoize " .. (son and "off" or "on"), -1); mouse.pressed = false
    end
    knob("IMG: Stereo/Main Recover Sides Gain", "Recover", gy + 94, "dB")


    local qx, qy, qw, qh = x0 + OX.SC, gy, 80, GH
    H.cell(qx, qy, qw, qh)
    local cxp, cyp = ox + u(qx + qw / 2), oy + u(qy + 84)
    local rad = u(qw / 2 - 4)
    local pc = col(0xc3cbd4)
    r.ImGui_DrawList_PathArcTo(dl, cxp, cyp, rad, math.pi, 2 * math.pi, 32); r.ImGui_DrawList_PathStroke(dl, pc, 0, 1)
    r.ImGui_DrawList_AddLine(dl, cxp - rad, cyp, cxp + rad, cyp, pc, 1)
    r.ImGui_DrawList_AddLine(dl, cxp, cyp, cxp - rad * 0.707, cyp - rad * 0.707, pc, 1)
    r.ImGui_DrawList_AddLine(dl, cxp, cyp, cxp + rad * 0.707, cyp - rad * 0.707, pc, 1)
    local corr
    if base then
      local pk = 0.0001
      local pts = {}
      for i = 0, 1023 do
        local l, rr = r.gmem_read(base + 4400 + 2 * i), r.gmem_read(base + 4401 + 2 * i)
        pts[i] = { l, rr }; pk = math.max(pk, math.abs(l), math.abs(rr))
      end
      if pk > 0.0002 then
        local tg = 1 / pk
        sp.gs = (tg < sp.gs or sp.gs <= 0) and tg or sp.gs + (tg - sp.gs) * 0.1
        local ps = math.max(1, math.floor(u(1) * 0.5 + 0.5))
        local ic = col(H.INK)
        for i = 0, 1023 do
          local x, y = (pts[i][2] - pts[i][1]) * 0.5 * sp.gs, (pts[i][1] + pts[i][2]) * 0.5 * sp.gs
          if y < 0 then x, y = -x, -y end
          local m = math.sqrt(x * x + y * y); if m > 1 then x, y = x / m, y / m end
          local X, Y = cxp + x * rad, cyp - y * rad
          r.ImGui_DrawList_AddRectFilled(dl, math.floor(X), math.floor(Y), math.floor(X) + ps, math.floor(Y) + ps, ic)
        end
      end
      local ll, rr2, lr = r.gmem_read(base + 2), r.gmem_read(base + 3), r.gmem_read(base + 4)
      corr = ll + rr2 < 1e-10 and 1 or math.max(-1, math.min(1, lr / math.sqrt(ll * rr2 + 1e-13)))
    end
    d.st_corr = corr
    H.text(qx + qw / 2, corr and ("CORR %s%.2f"):format(corr >= 0 and "+" or "-", math.abs(corr)) or "CORR", 3, corr and H.INK or 0x9fb3c2, qy + 100, "c")
    local bx, by, bw = qx + 4, qy + 108, qw - 8
    H.box(bx, by, bw, 12, H.WHITE)
    if corr then
      local mid = bx + bw / 2
      local a, b = mid, mid + corr * (bw / 2 - 3)
      if b < a then a, b = b, a end
      r.ImGui_DrawList_AddRectFilled(dl, ox + u(math.min(a, mid - 1.5)), oy + u(by + 3), ox + u(math.max(b, mid + 1.5)), oy + u(by + 9), col(H.INK), u(2))
    end
    d.st_view = { slots = slots, xo = xo, base = base, gy = gy, sl = x0 + OX.SL, kn = x0 + OX.KN, state = st }
  end
  local draw_ti
  function S.draw(track, d, x0)
    if d.st == "oz" then return draw_oz(track, d, x0) end
    if d.st ~= "ti" then return mod_of(d.st).draw(track, d, x0) end
    return draw_ti(track, d, x0)
  end
  function draw_ti(track, d, x0)
    local u, ox, oy, dl, col, mouse = H.u, H.ox(), H.oy(), H.dl(), H.col, H.mouse
    local P = params(track, d.fx)
    local function g(nm) return P[nm] and r.TrackFX_GetParamNormalized(track, d.fx, P[nm]) or 0 end
    local function shown(nm) return P[nm] and select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, P[nm], "")) or "" end
    local st = ST[d.guid] or { m = {}, s = {}, gs = 0 }
    ST[d.guid] = st
    local NB = math.max(1, math.min(4, math.floor(g("Bands") * 3 + 0.5) + 1))
    local solo = math.floor(g("Solo Band") * 4 + 0.5)
    local xo = {}
    for k = 1, 3 do xo[k] = hz_of_text(shown("Crossover " .. k)) end
    local sel = math.min(NB, S.sel[d.guid] or 1)
    local gx, gy = x0 + GX, H.M + 22
    local function fx_of(f) return gx + 1 + (GW - 2) * math.log(math.max(20, f) / 20) / math.log(1000) end
    local function f_of(ux) return 20 * 1000 ^ ((ux - gx - 1) / (GW - 2)) end
    local Zs = u(10000) / 10000
    local mux = (mouse.x) / Zs
    local muy = (mouse.y) / Zs
    H.cell(gx, gy, GW, GH)
    local L, R, T, B = ox + u(gx) + 1, ox + u(gx + GW) - 1, oy + u(gy) + 1, oy + u(gy + GH) - 1
    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)

    local HH = GH - 4
    local function band_x(k)
      local a = k == 1 and gx + 1 or fx_of(xo[k - 1])
      local b = k == NB and gx + GW - 1 or fx_of(xo[k])
      return a, b
    end
    for k = 1, NB do
      local a, b = band_x(k)
      local on = g("Band " .. k .. " On") > 0.5
      local pale = not on or (solo > 0 and solo ~= k) or (solo == 0 and g("Band " .. k .. " Mute") > 0.5)
      local c = pale and mix(BC[NB][k], 0xffffff, 0.75) or BC[NB][k]
      local h = math.max(2, g("Band " .. k .. " Width") * HH)
      if b > a then
        r.ImGui_DrawList_AddRectFilled(dl, ox + u(a), oy + u(gy + GH) - u(h), ox + u(b), B, col(c))
        local sv = g("Band " .. k .. " Stereoize")
        if on and sv > 0 then
          local y = math.floor(oy + u(gy + GH) - u(math.max(2, sv * HH))) + 0.5
          r.ImGui_DrawList_AddLine(dl, ox + u(a), y, ox + u(b), y, (col(H.INK) & 0xffffff00) | 0xa6, H.LNp())
        end
      end
    end

    local base = base_of(track, d)
    if base then
      local sr = r.gmem_read(base); if sr < 8000 then sr = 48000 end


      local n = math.floor(R) - math.floor(L)
      local np = math.max(8, math.floor(n / 3))
      local function pt_db(off, k)
        local f0, f1 = 20 * 1000 ^ (k / np), 20 * 1000 ^ ((k + 1) / np)
        local b0 = math.max(1, math.floor(f0 * 4096 / sr + 0.5))
        local b1 = math.min(2048, math.max(b0 + 1, math.floor(f1 * 4096 / sr + 0.5)))
        local m = -200
        for bb = b0, b1 - 1 do m = math.max(m, r.gmem_read(base + off + bb)) end
        local tilt = 3 * math.log(f0 / 1000, 2) - 20 * math.log(4096 / 4, 10)
        return math.max(0, math.min(1, (m + tilt + 96) / 84))
      end
      if st.np ~= np then st.m, st.s, st.np = {}, {}, np end
      for k = 0, np do
        local vm, vs = pt_db(100, k), pt_db(2200, k)
        st.m[k] = (st.m[k] or vm) + (vm - (st.m[k] or vm)) * (vm > (st.m[k] or vm) and 0.6 or 0.15)
        st.s[k] = (st.s[k] or vs) + (vs - (st.s[k] or vs)) * (vs > (st.s[k] or vs) and 0.6 or 0.15)
      end
      local function px(k) return math.floor(L) + k * n / np end
      local function py(v) return B - (B - T) * 0.94 * v end
      local tint = (col(H.INK) & 0xffffff00) | 0x5c
      for x = 0, n - 1 do
        local t = x * np / n; local k = math.min(np - 1, math.floor(t))
        local v = st.s[k] + (st.s[k + 1] - st.s[k]) * (t - k)
        if v > 0.005 then local X = math.floor(L) + x; r.ImGui_DrawList_AddRectFilled(dl, X, py(v), X + 1, B, tint) end
      end
      for k = 0, np - 1 do
        if st.m[k] > 0.004 or st.m[k + 1] > 0.004 then
          r.ImGui_DrawList_AddLine(dl, px(k), py(st.m[k]), px(k + 1), py(st.m[k + 1]), col(H.INK), H.LNp())
        end
      end
    end



    local PL0, PL1 = gx + 34, gx + 34 + 52
    for k = 1, NB - 1 do
      local fxk = fx_of(xo[k])
      local X = math.floor(ox + u(fxk)) + 0.5
      local top = (fxk >= PL0 - 1 and fxk <= PL1 + 1) and oy + u(gy + 2 + 12) or T
      r.ImGui_DrawList_AddLine(dl, X, top, X, B, col(H.INK), H.LNp())
    end
    r.ImGui_DrawList_PopClipRect(dl)
    for k = 1, NB - 1 do
      local lb = xo[k] >= 1000 and ("%.1fk"):format(xo[k] / 1000) or tostring(math.floor(xo[k] + 0.5))
      local lw = 22
      local lx = math.max(gx + 2, math.min(gx + GW - 2 - lw, fx_of(xo[k]) - lw / 2))
      local act = st.drag == k
      H.box(lx, gy + GH - 16, lw, 12, act and H.ONC or H.WHITE)
      H.text(lx + lw / 2, lb, 3, H.INK, gy + GH - 10, "c")
    end
    if not base then H.text(gx + 6, "Scope: off", 3, 0x5f7585, gy + 30) end



    H.text(gx + 6, "BANDS", 3, H.INK, gy + 8)
    local px0, py0 = gx + 34, gy + 2

    local cw = { 14, 12, 12, 14 }



    local dxn = { 1.17, 0.6, 0.6, -0.33 }
    H.box(px0, py0, 52, 12, H.WHITE)
    local cxs = px0
    for i = 1, 4 do
      local bx = cxs
      if i == NB then
        local fl = i == 1 and r.ImGui_DrawFlags_RoundCornersLeft() or i == 4 and r.ImGui_DrawFlags_RoundCornersRight() or r.ImGui_DrawFlags_RoundCornersNone()
        r.ImGui_DrawList_AddRectFilled(dl, ox + u(bx) + (i == 1 and H.LNp() or 0), oy + u(py0) + H.LNp(), ox + u(bx + cw[i]) - (i == 4 and H.LNp() or 0),
          oy + u(py0 + 12) - H.LNp(), col(H.ONC), u(4) - H.LNp(), fl)
      end


      if i > 1 then
        local X = math.floor(ox + u(bx))
        r.ImGui_DrawList_AddRectFilled(dl, X, oy + u(py0) + H.LNp(), X + H.LNp(), oy + u(py0 + 12) - H.LNp(), col(H.INK))
      end
      H.label_box(bx + dxn[i], py0, cw[i], 12, tostring(i), 3, H.INK)
      cxs = cxs + cw[i]
      if mouse.pressed and not H.busy() and H.hit_rect(bx, py0, cw[i], 12) and i ~= NB then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, P["Bands"], (i - 1) / 3)
        if solo > i then H.set(track, d.fx, P["Solo Band"], 0) end
        r.Undo_EndBlock2(0, ("Tobo FX Rack: Tobo Imager %d bands"):format(i), -1); mouse.pressed = false
      end
    end

    if mouse.pressed and not H.busy() and H.hit_rect(gx, gy + 16, GW, GH - 16) then
      local best, bd = nil, 6
      for k = 1, NB - 1 do local dd = math.abs(mux - fx_of(xo[k])); if dd <= bd then best, bd = k, dd end end
      if best then st.drag, st.grab = best, mux - fx_of(xo[best])
      else
        for k = 1, NB do local a, b = band_x(k); if mux >= a and mux < b then S.sel[d.guid] = k; sel = k end end
      end
      mouse.pressed = false
    end
    if st.drag then
      if mouse.down then
        local k = st.drag
        local nf = math.floor(f_of(mux - st.grab) + 0.5)
        local lo = k > 1 and xo[k - 1] * XGAP or 20 * XGAP
        local hi = k < NB - 1 and xo[k + 1] / XGAP or 20000 / XGAP
        nf = math.max(math.ceil(lo), math.min(math.floor(hi), nf))
        if math.abs(nf - xo[k]) >= 1 then H.set(track, d.fx, P["Crossover " .. k], xo_norm(nf)); xo[k] = nf end
      else
        r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: Tobo Imager crossover", 2)
        st.drag = nil
      end
    end
    d.st_view = { sel = sel, NB = NB, xo = xo, base = base, fx_of = fx_of, gx = gx, gy = gy }

    local k = sel
    local on = g("Band " .. k .. " On") > 0.5
    local bc = on and BC[NB][k] or mix(BC[NB][k], 0xffffff, 0.75)
    local cx = x0 + BX + BW / 2
    H.box(x0 + BX, gy, BW, 14, bc)
    local dark = bc == BLUE
    H.text(cx, BN[NB][k], 3, dark and H.WHITE or H.INK, gy + 7, "c")
    if mouse.pressed and not H.busy() and H.hit_rect(x0 + BX, gy, BW, 14) then
      r.Undo_BeginBlock2(0); H.set(track, d.fx, P["Band " .. k .. " On"], on and 0 or 1)
      r.Undo_EndBlock2(0, "Tobo FX Rack: Tobo Imager band " .. k .. (on and " off" or " on"), -1); mouse.pressed = false
    end
    local dd = { fx = d.fx, name = d.name }
    local function knob(nm, label, cx, cy, kr, face)
      local p = P[nm]
      if not p then return end
      H.text(cx, label, 3, H.INK, cy - (kr > 8 and 22 or 19), "c")
      local v = H.knob_control(track, dd, { p = p, name = nm }, cx, cy)
      H.knob(cx, cy, v, face, nil, nil, kr)

      local sv = shown(nm)
      if sv ~= "" and not sv:find("%%") then sv = sv .. "%" end
      H.text(cx, sv, 3, H.INK, cy + (kr > 8 and 18.5 or 15), "c")
    end




    knob("Band " .. k .. " Width", "WIDTH", x0 + BX + BW - 26, gy + 45, 11, bc)
    knob("Band " .. k .. " Stereoize", "STEREOIZE", x0 + BX + 24, gy + 86, 7.5, H.WHITE)

    local by = gy + GH - 14
    local safe = g("Band " .. k .. " Safe") > 0.5
    local mute = g("Band " .. k .. " Mute") > 0.5
    local items = { { "SAFE", 40, safe }, { "M", 20, mute }, { "S", 20, solo == k } }
    local bx = x0 + BX + 2
    for i, it in ipairs(items) do
      H.box(bx, by, it[2], 12, it[3] and (i == 2 and H.INK or H.ONC) or H.WHITE)
      H.text(bx + it[2] / 2, it[1], 3, (it[3] and i == 2) and H.WHITE or H.INK, by + 6, "c")
      if mouse.pressed and not H.busy() and H.hit_rect(bx, by, it[2], 12) then
        r.Undo_BeginBlock2(0)
        if i == 1 then H.set(track, d.fx, P["Band " .. k .. " Safe"], safe and 0 or 1)
        elseif i == 2 then H.set(track, d.fx, P["Band " .. k .. " Mute"], mute and 0 or 1)
        else H.set(track, d.fx, P["Solo Band"], solo == k and 0 or k / 4) end
        r.Undo_EndBlock2(0, "Tobo FX Rack: Tobo Imager band " .. k .. " " .. it[1], -1); mouse.pressed = false
      end
      bx = bx + it[2] + 4
    end

    local qx, qy, qs = x0 + SX, gy, SW
    H.cell(qx, qy, qs, qs)
    local cxp, cyp = ox + u(qx + qs / 2), oy + u(qy + qs / 2)
    local rad = u(qs / 2 - 4)
    local pc = col(0xc3cbd4)
    r.ImGui_DrawList_AddLine(dl, cxp, cyp - rad, cxp + rad, cyp, pc, 1); r.ImGui_DrawList_AddLine(dl, cxp + rad, cyp, cxp, cyp + rad, pc, 1)
    r.ImGui_DrawList_AddLine(dl, cxp, cyp + rad, cxp - rad, cyp, pc, 1); r.ImGui_DrawList_AddLine(dl, cxp - rad, cyp, cxp, cyp - rad, pc, 1)
    H.text(qx + 5, "L", 3, 0x8a9bab, qy + 8); H.text(qx + qs - 5, "R", 3, 0x8a9bab, qy + 8, "r")
    local corr
    if base then
      local pk = 0.0001
      local pts = {}
      for i = 0, 1023 do
        local l, rr = r.gmem_read(base + 4400 + 2 * i), r.gmem_read(base + 4401 + 2 * i)
        pts[i] = { l, rr }
        pk = math.max(pk, math.abs(l), math.abs(rr))
      end
      if pk > 0.0002 then
        local tg = 1 / pk
        st.gs = (tg < st.gs or st.gs <= 0) and tg or st.gs + (tg - st.gs) * 0.1
        local ps = math.max(1, math.floor(u(1) * 0.5 + 0.5))
        local ic = col(H.INK)
        for i = 0, 1023 do
          local l = math.max(-1, math.min(1, pts[i][1] * st.gs)); local rr = math.max(-1, math.min(1, pts[i][2] * st.gs))
          local X, Y = cxp + (rr - l) * 0.5 * rad, cyp - (l + rr) * 0.5 * rad
          r.ImGui_DrawList_AddRectFilled(dl, math.floor(X), math.floor(Y), math.floor(X) + ps, math.floor(Y) + ps, ic)
        end
      end
      local ll, rr2, lr = r.gmem_read(base + 2), r.gmem_read(base + 3), r.gmem_read(base + 4)
      corr = math.max(-1, math.min(1, lr / math.sqrt(ll * rr2 + 1e-13)))
      if ll + rr2 < 1e-10 then corr = 1 end
    end
    d.st_corr = corr
    local cyt = qy + qs + 8
    H.text(qx + 2, corr and ("CORR %s%.2f"):format(corr >= 0 and "+" or "-", math.abs(corr)) or "CORR", 3, corr and H.INK or 0x9fb3c2, cyt)

    local bxq, byq, bwq = qx, cyt + 7, qs
    H.box(bxq, byq, bwq, 12, H.WHITE)
    if corr then
      local mid = bxq + bwq / 2
      local half = bwq / 2 - 3
      local a, b = mid, mid + corr * half
      if b < a then a, b = b, a end
      r.ImGui_DrawList_AddRectFilled(dl, ox + u(math.min(a, mid - 1.5)), oy + u(byq + 3), ox + u(math.max(b, mid + 1.5)), oy + u(byq + 9), col(H.INK), u(2))
    end
  end


  S.mods = {}
  for _, f in ipairs(H.more or {}) do S.mods[#S.mods + 1] = dofile(f)(H, S) end
  return S
end
