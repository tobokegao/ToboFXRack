-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)










return function(H)
  local r = reaper
  local K = {}
  local u = H.u
  K.NAMES = { "Off", "LFO", "Follow", "Step", "ADSR", "Random", "MIDI", "Shape", "Math" }
  K.READY = { true, true, true, true, true, true, true, true, true }
  local TRIG = { "Note", "Onset", "Beat", "Macro" }
  local open = nil
  local adrag = nil
  FXRACK_LET[#FXRACK_LET + 1] = function(moved) if moved then adrag = nil end end
  local hover = nil


  function K.type_button(track, k, typ, x, y, w, h)
    H.box(x, y, w, h, H.WHITE)
    H.label_box(x, y, w - 10, h, K.NAMES[typ + 1] or "?", 3, H.INK)
    local ox, oy, dl = H.ox(), H.oy(), H.dl()
    local cx, cy = ox + math.floor(u(x + w - 8)) + 0.5, oy + math.floor(u(y + h / 2)) + 0.5
    local s = math.max(2, math.floor(u(2.5)))
    local tl, tt = math.floor(cx - u(2.5) + 0.5), math.floor(cy - u(1.5) + 0.5); r.ImGui_DrawList_AddTriangleFilled(dl, tl, tt, tl + u(5), tt, tl + u(2.5), tt + u(3), H.col(H.INK))
    local mouse = H.mouse
    if mouse.pressed and not H.busy() and H.hit_rect(x, y, w, h) then
      open = { k = k, X = ox + u(x), top = oy + u(y), bottom = oy + u(y + h), W = u(x + w) - u(x), shown = false }
      mouse.pressed = false
    end
  end
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if moved then open = nil end end
  function K.popup(track)
    if not open then return end
    local ctx = H.ctx()
    if not open.shown then r.ImGui_OpenPopup(ctx, "modkind"); open.shown = true end
    local _, st, _, sb = r.my_getViewport(0, 0, 0, 0, open.X, open.top, open.X, open.top, true)
    if open.top > (st + sb) / 2 then r.ImGui_SetNextWindowPos(ctx, open.X, open.top, r.ImGui_Cond_Appearing(), 0, 1)
    else r.ImGui_SetNextWindowPos(ctx, open.X, open.bottom, r.ImGui_Cond_Appearing()) end

    r.ImGui_SetNextWindowSize(ctx, open.W, 0, r.ImGui_Cond_Always())
    H.popup_style(true)
    if r.ImGui_BeginPopup(ctx, "modkind") then
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      local cur = H.mod_type(track, open.k)
      local pw = math.max(H.u(40), (r.ImGui_GetContentRegionAvail(ctx)))
      for i, nm in ipairs(K.NAMES) do
        if K.READY[i] and H.pill(pdl, "kind" .. i, nm, pw, i - 1 == cur, H.BLUE) then
          if i - 1 ~= cur then K.set_type(track, open.k, i - 1) end
          r.ImGui_CloseCurrentPopup(ctx)
        end
      end
      r.ImGui_EndPopup(ctx)
    else
      open = nil
    end
    H.popup_style(false)
  end
  K.is_open = function() return open ~= nil end


  function K.set_type(track, k, typ)
    r.Undo_BeginBlock2(0)
    local fx = H.ensure_mod(track)
    if fx then


      if K.upgrade(track, fx, true) or typ < 1 or typ == 2 then
        local was = math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 0)) + 0.5)
        local fresh = r.TrackFX_GetParam(track, fx, H.mp(k, 12)) <= 1.5




        if was == 3 and typ ~= 3 then
          for f = 16, 31 do r.TrackFX_SetParam(track, fx, H.mp(k, f), 0.5) end
          fresh = r.TrackFX_GetParam(track, fx, H.mp(k, 12)) <= 1.5
        end



        local xs = 220 + 7 * k + 1
        if was == 3 and typ ~= 3 then
          H.more().clear_steps(track, fx, k)
          r.TrackFX_SetParam(track, fx, xs, 0)
          if r.TrackFX_GetParam(track, fx, H.mp(k, 11)) > 16 then r.TrackFX_SetParam(track, fx, H.mp(k, 11), 16) end
        elseif typ == 3 and was ~= 3 then
          r.TrackFX_SetParam(track, fx, xs, 0)
        end
        if was == 8 and typ ~= 8 then
          for f = 16, 21 do r.TrackFX_SetParam(track, fx, H.mp(k, f), 0.5) end
        elseif typ == 8 and was ~= 8 then
          H.more().math_start(track, fx, k)
        end
        if typ == 7 and was ~= 7 and r.TrackFX_GetParam(track, fx, H.more().pp(k, 14)) < 1 and r.TrackFX_GetParam(track, fx, H.more().pp(k, 15)) >= 1 then
          r.TrackFX_SetParam(track, fx, H.more().pp(k, 15), 0)
        end
        if was ~= typ and K.current(track, fx) then H.LK().kind_changed(track, fx, k, was, typ) end
        r.TrackFX_SetParam(track, fx, H.mp(k, 0), typ)

        if (was == 1 and typ == 7) or (was == 7 and typ == 1) then
          for j = 1, 3 do r.TrackFX_SetParam(track, fx, 220 + 7 * k + j, 0) end
        end
        if typ == 6 then

          local fresh6 = true
          for f = 16, 20 do if math.abs(r.TrackFX_GetParam(track, fx, H.mp(k, f)) - 0.5) > 1e-6 then fresh6 = false end end
          if fresh6 then
            for f, v in pairs({ [16] = 0, [17] = 2 / 128, [18] = 36 / 127, [19] = 96 / 127, [20] = 0.5 }) do r.TrackFX_SetParam(track, fx, H.mp(k, f), v) end
          end
        end
        if typ == 4 and fresh then

          for f, v in pairs({ [12] = 300, [13] = 0.7, [14] = 0, [15] = -24 }) do
            r.TrackFX_SetParam(track, fx, H.mp(k, f), v)
          end
        end
        if typ == 5 then



          local fresh5 = true
          for f = 21, 25 do if math.abs(r.TrackFX_GetParam(track, fx, H.mp(k, f)) - 0.5) > 1e-6 then fresh5 = false end end
          if fresh5 then
            for f, v in pairs({ [21] = 0, [22] = 0, [23] = 0, [24] = 0, [25] = 1 }) do r.TrackFX_SetParam(track, fx, H.mp(k, f), v) end
          end
        end
        if typ == 4 and was == 3 then

          for f, v in pairs({ [26] = 0.5, [27] = 0.5, [28] = 0.5, [29] = 0.5, [30] = 0.5, [31] = 0.5 }) do
            r.TrackFX_SetParam(track, fx, H.mp(k, f), v)
          end
        end
      end
    end
    r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d %s"):format(k + 1, K.NAMES[typ + 1]), -1)
    H.on_type_changed(k)
  end





















  local VER = 1000014
  local tried = {}
  local function current(track, fx) return select(3, r.TrackFX_GetParamEx(track, fx, 16)) >= VER end
  K.current = current
  function K.upgrade(track, fx, force)
    if current(track, fx) then return true end
    local g = r.TrackFX_GetFXGUID(track, fx) or ""
    if tried[g] and not force then return false end
    tried[g] = true
    H.install("tobo_rack_mod.jsfx")


    local old = {}
    local first = select(3, r.TrackFX_GetParamEx(track, fx, 16)) < 1000001
    for k = 0, first and 3 or -1 do
      if math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 0)) + 0.5) == 4 then
        old[k] = 0.5 + math.max(0, math.min(1, (r.TrackFX_GetParam(track, fx, H.mp(k, 6))))) / 2
      end
    end
    local st12 = {}
    if select(3, r.TrackFX_GetParamEx(track, fx, 16)) < 1000012 and r.TrackFX_GetNumParams(track, fx) >= 252 then
      for k = 0, 3 do st12[k] = math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 0)) + 0.5) == 3 or nil end
    end
    r.Undo_BeginBlock2(0)
    r.TrackFX_SetOffline(track, fx, true); r.TrackFX_SetOffline(track, fx, false)
    local ok = current(track, fx)
    if ok then
      for k in pairs(st12) do r.TrackFX_SetParam(track, fx, 220 + 7 * k + 1, 0); r.TrackFX_SetParam(track, fx, 220 + 7 * k + 5, 0) end
      for k, c in pairs(old) do
        for f, v in pairs({ [28] = 0.5, [29] = c, [30] = c, [31] = c }) do r.TrackFX_SetParam(track, fx, H.mp(k, f), v) end
      end
    else
      r.ShowConsoleMsg("Tobo FX Rack: the modulator JSFX is an old version (reload the project)\n")
    end
    r.Undo_EndBlock2(0, "Tobo FX Rack: modulator JSFX updated", -1)
    return ok
  end

  local function bend(x, c) x = math.max(0, math.min(1, x)); return c >= 0 and 1 - (1 - x) ^ (1 + 4 * c) or x ^ (1 - 4 * c) end





  local SEG, SUS, LO, HI = 0.2, 0.2, 0.1, 5000
  local function wid(ms) return SEG * math.log(math.max(LO, ms) / LO) / math.log(HI / LO) end
  local function ms_of(w) return LO * (HI / LO) ^ (math.max(0, math.min(SEG, w)) / SEG) end
  local function settings(track, fx, k)
    local P = function(f) return r.TrackFX_GetParam(track, fx, H.mp(k, f)) end
    local hv = P(27)
    return P(7), P(12), P(13), P(8), math.min(1, 2 * P(28)), 2 * P(29) - 1, 2 * P(30) - 1, 2 * P(31) - 1,
      hv > 0.5 and LO * (HI / LO) ^ (2 * hv - 1) or 0
  end

  local function draw_env(track, fx, k, x, y, w, h, th, pad)
    local a, d, s, rr, pk, ca, cd, cr, hd = settings(track, fx, k)
    local xa = wid(a); local xh = xa + (hd > 0 and wid(hd) or 0); local xd = xh + wid(d); local xs = xd + SUS; local xe = xs + wid(rr)
    local ox, oy = H.ox(), H.oy()
    local px = math.floor(u(pad) + 0.5)
    local X0, X1 = ox + u(x) + px + 0.5, ox + u(x + w) - 1 - px + 0.5
    local Y0, Y1 = oy + u(y + h) - 1 - px + 0.5, oy + u(y) + px + 0.5
    local function P(t, v) return X0 + t * (X1 - X0), Y0 + v * (Y1 - Y0) end
    local pts = {}
    local function add(t, v) local X, Y = P(t, v); pts[#pts + 1] = X; pts[#pts + 1] = Y end
    local n = 24
    for i = 0, n do add(xa * i / n, pk * bend(i / n, ca)) end
    if xh > xa then add(xh, pk) end
    for i = 1, n do add(xh + (xd - xh) * i / n, pk + (s - pk) * bend(i / n, cd)) end
    add(xs, s)
    for i = 1, n do add(xs + (xe - xs) * i / n, s * (1 - bend(i / n, cr))) end
    if xe < 1 then add(1, 0) end
    H.curve(H.dl(), pts, H.col(H.INK), th or H.LNp())
    return { X0 = X0, X1 = X1, Y0 = Y0, Y1 = Y1, xa = xa, xh = xh, hd = hd, xd = xd, xs = xs, xe = xe, a = a, d = d, s = s, rr = rr, pk = pk,
      P = P, mids = {
        { f = 29, t0 = 0, t1 = xa, t = xa / 2, v = pk * bend(0.5, ca), L0 = 0, L1 = pk, c = ca, name = "Attack" },
        { f = 30, t0 = xh, t1 = xd, t = (xh + xd) / 2, v = pk + (s - pk) * bend(0.5, cd), L0 = pk, L1 = s, c = cd, name = "Decay" },
        { f = 31, t0 = xs, t1 = xe, t = (xs + xe) / 2, v = s * (1 - bend(0.5, cr)), L0 = s, L1 = 0, c = cr, name = "Release" } } }
  end

  local function draw_dot(g, ph, level, rad)
    if ph >= 0.999 then return end
    local st = math.min(3, math.floor(ph * 4)); local f = ph * 4 - st
    local t = st == 0 and g.xa * f or st == 1 and g.xh + (g.xd - g.xh) * f or st == 2 and (g.xd + g.xs) / 2
      or g.xs + (g.xe - g.xs) * f
    local X, Y = g.P(t, math.max(0, math.min(1, level)))
    r.ImGui_DrawList_AddCircleFilled(H.dl(), X, Y, rad * H.Z(), H.col(H.ORANGE), 0)
  end
  local function trig_short(track, fx, k)
    local tr = math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 14)) + 0.5)
    if tr == 2 then return "Beat " .. H.beats_label(r.TrackFX_GetParam(track, fx, H.mp(k, 4))) end
    if tr == 3 then return ("Macro %d"):format(math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 3)) + 0.5)) end
    return TRIG[tr + 1] or "?"
  end
  function K.tile(track, fx, k, tx, ty)
    K.upgrade(track, fx)
    local g = draw_env(track, fx, k, tx + 3, ty + 13, 42, 32, nil, 3)
    draw_dot(g, H.now(k)[2], H.now(k)[1], 2.7)
    H.text(tx + 5, trig_short(track, fx, k), 3, H.INK, ty + 54)
  end
  local function ms_text(ms) return ms < 10 and ("%.1f ms"):format(ms) or ms < 1000 and ("%d ms"):format(math.floor(ms + 0.5))
    or ("%.2f s"):format(ms / 1000) end
  local function pct(v) return math.floor(v * 100 + 0.5) end

  local function c_of(f)
    f = math.max(0.5 ^ 5, math.min(1 - 0.5 ^ 5, f))
    local c = f >= 0.5 and (math.log(1 - f) / math.log(0.5) - 1) / 4 or -(math.log(f) / math.log(0.5) - 1) / 4
    return math.max(-1, math.min(1, c))
  end




  function K.adsr(track, fx, k, ex, ew, cy, name)
    K.upgrade(track, fx)
    local mouse = H.mouse
    local gy, gh = H.M + H.mY[2], H.mY[3]
    local g = draw_env(track, fx, k, ex, gy, ew, gh, 1.5 * H.LNp(), 4)
    draw_dot(g, H.now(k)[2], H.now(k)[1], 3.3)
    local hs = {
      { f = 7, vf = 28, t0 = 0, t = g.xa, v = g.pk, lo = 0.1, hi = 5000, label = ("Attack %s  Peak %d %%"):format(ms_text(g.a), pct(g.pk)) },



      { f = 27, hold = true, t0 = g.xa, t = g.xh, v = g.pk, label = g.hd > 0 and "Hold " .. ms_text(g.hd) or "Hold off" },
      { f = 12, t0 = g.xh, t = g.xd, v = g.s, lo = 1, hi = 5000, label = "Decay " .. ms_text(g.d) },
      { f = 8, t0 = g.xs, t = g.xe, v = 0, lo = 1, hi = 5000, label = "Release " .. ms_text(g.rr) },


      { f = 13, sus = true, t = (g.xd + g.xs) / 2, v = g.s, label = ("Sustain %d %%"):format(pct(g.s)) },
    }
    for _, m in ipairs(g.mids) do


      if ((m.t1 - m.t0) * (g.X1 - g.X0) >= u(10) and math.abs(m.L1 - m.L0) >= 0.05) or (adrag and adrag.k == k and adrag.f == m.f) then
        hs[#hs + 1] = { curve = m, f = m.f, t = m.t, v = m.v, label = ("%s curve %+d %%"):format(m.name, math.floor(m.c * 100 + 0.5)) }
      end
    end
    local ox, oy = H.ox(), H.oy()
    hover = nil
    local mx, my = mouse.x + ox, mouse.y + oy
    for i, hd in ipairs(hs) do
      local X, Y = g.P(hd.t, hd.v)
      hd.X, hd.Y = X, Y


      local d2 = (mx - X) ^ 2 + (my - Y) ^ 2
      if d2 <= u(6) ^ 2 then
        local h0 = hover and hs[hover]
        if not hover then hover, hd.d2 = i, d2
        elseif not hd.curve and math.abs(h0.X - X) < 1 and math.abs(h0.Y - Y) < 1 then
          if hd.hold and mx > X + 1 then hover, hd.d2 = i, d2 end
        elseif not hd.curve and d2 < h0.d2 then hover, hd.d2 = i, d2 end
      end
    end
    for i, hd in ipairs(hs) do
      local hot = (adrag and adrag.k == k and adrag.f == hd.f) or (not adrag and hover == i)
      local rad = (hd.curve and 2.4 or 3.3) * H.Z()
      r.ImGui_DrawList_AddCircleFilled(H.dl(), hd.X, hd.Y, rad, H.col(H.INK), 0)
      r.ImGui_DrawList_AddCircleFilled(H.dl(), hd.X, hd.Y, rad - H.LNp(), H.col(hot and H.ORANGE or H.WHITE), 0)
    end
    if mouse.pressed and not H.busy() and hover then
      local hd = hs[hover]
      adrag = { k = k, f = hd.f, offx = hd.X - mx, offy = hd.Y - my, set = {} }
      mouse.pressed = false
    end
    if adrag and adrag.k == k then
      local hd
      for _, x in ipairs(hs) do if x.f == adrag.f then hd = x end end
      if hd then
        local t = (mx + adrag.offx - g.X0) / (g.X1 - g.X0)
        local v = (g.Y0 - (my + adrag.offy)) / (g.Y0 - g.Y1)
        local function put(f, val) r.TrackFX_SetParam(track, fx, H.mp(k, f), val); adrag.set[f] = val end
        if hd.hold then
          local w = t - hd.t0
          local hv = 0.5
          if w > 0.01 then
            local ms = math.max(LO, math.min(HI, ms_of(w)))
            ms = ms < 10 and math.floor(ms * 10 + 0.5) / 10 or math.floor(ms + 0.5)
            hv = (1 + math.log(ms / LO) / math.log(HI / LO)) / 2
          end
          put(27, hv)
        elseif hd.sus then
          put(13, math.floor(math.max(0, math.min(1, v)) * 1000 + 0.5) / 1000)
        elseif hd.curve then
          local m = hd.curve
          if math.abs(m.L1 - m.L0) >= 0.05 then
            put(m.f, math.floor((0.5 + c_of((v - m.L0) / (m.L1 - m.L0)) / 2) * 1000 + 0.5) / 1000)
          end
        else
          local ms = math.max(hd.lo, math.min(hd.hi, ms_of(t - hd.t0)))
          put(hd.f, ms < 10 and math.floor(ms * 10 + 0.5) / 10 or math.floor(ms + 0.5))
          local lv = math.floor(math.max(0, math.min(1, v)) * 1000 + 0.5) / 1000
          if hd.vf then put(hd.vf, hd.vf == 28 and lv / 2 or lv) end
        end
      end
      if not mouse.down then
        r.Undo_BeginBlock2(0)
        for f, val in pairs(adrag.set) do r.TrackFX_SetParam(track, fx, H.mp(k, f), val) end
        r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d envelope"):format(k + 1), -1)
        adrag = nil
      end
    end
    local show
    for i, hd in ipairs(hs) do if (adrag and adrag.k == k and adrag.f == hd.f) or (not adrag and hover == i) then show = hd end end
    if show then H.text(ex + ew - 4, show.label, 3, H.INK, gy + 6, "r") end
    K.handles = hs

    local tr = math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 14)) + 0.5)
    local hit = H.choice_row(ex, H.M + 79, ew, 14, TRIG, tr + 1, { true, true, true, true })
    if hit and hit - 1 ~= tr then H.mod_set(track, k, 14, hit - 1, "trigger " .. TRIG[hit]); tr = hit - 1 end



    local KX, CX = ex + 36, ex + 108
    local c2 = ({ "Velocity", "Thresh", "Rate", "Macro" })[tr + 1]
    H.text(KX, c2, 1, H.INK, cy - 22 - 1.25, "c")
    if tr == 0 then
      local kv = { p = H.mp(k, 5), name = "Velocity" }
      H.knob_linked(KX, cy, H.knob_control(track, { fx = fx, name = name }, kv, KX, cy))
      H.text(KX, ("%d %%"):format(pct(r.TrackFX_GetParam(track, fx, H.mp(k, 5)))), 3, H.INK, cy + 18.5 - 0.5, "c")
    elseif tr == 1 then
      local kt = { p = H.mp(k, 15), name = "Threshold" }
      H.knob_linked(KX, cy, H.knob_control(track, { fx = fx, name = name }, kt, KX, cy))
      H.text(KX, ("%.1f dB"):format(r.TrackFX_GetParam(track, fx, H.mp(k, 15))), 3, H.INK, cy + 18.5 - 0.5, "c")
    elseif tr == 2 then
      H.rate_knob(track, fx, k, KX, cy, true, name)
      H.text(KX, H.beats_label(r.TrackFX_GetParam(track, fx, H.mp(k, 4))), 3, H.INK, cy + 18.5 - 0.5, "c")
    else
      local m = math.max(1, math.min(8, math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 3)) + 0.5)))
      H.mod_knob(track, fx, H.mp(k, 3), KX, cy, (m - 1) / 7, function(pos)
        local j = math.floor(pos * 7 + 0.5) + 1
        return (j - 0.01) / (20 - 0.01), (j - 1) / 7
      end, name .. ": Macro")
      H.text(KX, ("Macro %d"):format(m), 3, H.INK, cy + 18.5 - 0.5, "c")
    end
    if tr == 1 then
      H.text(CX, "Input", 1, H.INK, cy - 22 - 1.25, "c")
      local sc = r.TrackFX_GetParam(track, fx, H.mp(k, 10)) >= 0.5
      local h2 = H.choice_row(CX - 20, cy - 10, 40, 14, { "1/2", "3/4" }, sc and 2 or 1, { true, true })
      if h2 and (h2 == 2) ~= sc then H.mod_set(track, k, 10, h2 == 2 and 1 or 0, h2 == 2 and "onset 3/4" or "onset 1/2") end
    elseif tr == 2 then

      H.text(CX, "Length", 1, H.INK, cy - 22 - 1.25, "c")
      local kl = { p = H.mp(k, 26), name = "Gate length" }
      H.knob_linked(CX, cy, H.knob_control(track, { fx = fx, name = name }, kl, CX, cy))
      H.text(CX, ("%d %%"):format(pct(math.max(0.01, math.min(0.99, (r.TrackFX_GetParam(track, fx, H.mp(k, 26))))))), 3, H.INK, cy + 18.5 - 0.5, "c")
    elseif tr == 3 then

      local m = math.max(1, math.min(8, math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 3)) + 0.5)))
      local held = K.gate and K.gate.k == k
      H.box(CX - 20, cy - 10, 40, 20, held and H.ORANGE or H.WHITE)
      H.label_box(CX - 20, cy - 10, 40, 20, "Gate", 3, H.INK)
      if mouse.pressed and not H.busy() and H.hit_rect(CX - 20, cy - 10, 40, 20) then
        K.gate = { k = k, m = m, was = r.TrackFX_GetParam(track, fx, m - 1) }
        r.TrackFX_SetParam(track, fx, m - 1, 1); mouse.pressed = false
      end
      if held and not mouse.down then r.TrackFX_SetParam(track, fx, K.gate.m - 1, K.gate.was); K.gate = nil end
    else
      local on = H.now(k)[2] < 0.749
      local ox2, oy2 = H.ox(), H.oy()
      local X, Y = ox2 + u(CX), oy2 + u(cy - 3)
      r.ImGui_DrawList_AddCircleFilled(H.dl(), X, Y, u(3.5), H.col(H.INK), 0)
      r.ImGui_DrawList_AddCircleFilled(H.dl(), X, Y, u(3.5) - H.LNp(), H.col(on and H.ORANGE or H.WHITE), 0)
      H.text(CX, "Gate", 3, H.INK, cy + 8, "c")
    end
  end


  local function rate_text(track, fx, k)
    if r.TrackFX_GetParam(track, fx, H.mp(k, 2)) >= 0.5 then return H.beats_label(r.TrackFX_GetParam(track, fx, H.mp(k, 4))) end
    local hz = r.TrackFX_GetParam(track, fx, H.mp(k, 3))
    return hz < 0.1 and ("%.3f Hz"):format(hz) or hz < 10 and ("%.2f Hz"):format(hz) or ("%.1f Hz"):format(hz)
  end

  local function rtrig(track, fx, k) return math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 23)) * 2 + 0.5) + 1 end
  function K.random_tile(track, fx, k, tx, ty)
    K.upgrade(track, fx)
    H.hist_line(k, tx + 3, ty + 13, 42, 32, H.INK, nil, 2.7)
    local t = rtrig(track, fx, k)
    H.text(tx + 5, t == 1 and rate_text(track, fx, k) or t == 2 and "Note" or "Onset", 3, H.INK, ty + 54)
  end



  function K.random(track, fx, k, ex, ew, cy, name)
    K.upgrade(track, fx)
    local P = function(f) return (r.TrackFX_GetParam(track, fx, H.mp(k, f))) end
    local wd = P(21) >= 0.5
    local hm = H.choice_row(ex + 60, H.M + H.mY[1], ew - 60, 13, { "S&H", "Wander" }, wd and 2 or 1, { true, true })
    if hm and (hm == 2) ~= wd then H.mod_set(track, k, 21, hm == 2 and 1 or 0, hm == 2 and "wander" or "sample & hold"); wd = hm == 2 end
    H.hist_line(k, ex, H.M + H.mY[2], ew, H.mY[3], H.INK, 1.5 * H.LNp(), 3.3)
    local t = rtrig(track, fx, k)
    local ht = H.choice_row(ex, H.M + 79, 94, 14, { "Rate", "Note", "Onset" }, t, { true, true, true })
    if ht and ht ~= t then
      H.mod_set(track, k, 23, (ht - 1) / 2, "trigger " .. ({ "rate", "note", "onset" })[ht]); t = ht
    end
    local KX, GX, SX = ex + 24, ex + 72, ex + 120
    if t == 1 then
      local sync = P(2) >= 0.5
      local h2 = H.choice_row(ex + 98, H.M + 79, 46, 14, { "Hz", "Beat" }, sync and 2 or 1, { true, true })
      if h2 and (h2 == 2) ~= sync then H.mod_set(track, k, 2, h2 == 2 and 1 or 0, h2 == 2 and "beat" or "Hz"); sync = h2 == 2 end
      H.text(KX, "Rate", 1, H.INK, cy - 22 - 1.25, "c")
      H.rate_knob(track, fx, k, KX, cy, sync, name)
      H.text(KX, rate_text(track, fx, k), 3, H.INK, cy + 18.5 - 0.5, "c")
    elseif t == 3 then
      local sc = P(10) >= 0.5
      local h2 = H.choice_row(ex + 98, H.M + 79, 46, 14, { "1/2", "3/4" }, sc and 2 or 1, { true, true })
      if h2 and (h2 == 2) ~= sc then H.mod_set(track, k, 10, h2 == 2 and 1 or 0, h2 == 2 and "onset 3/4" or "onset 1/2") end
      H.text(KX, "Thresh", 1, H.INK, cy - 22 - 1.25, "c")
      local kt = { p = H.mp(k, 15), name = "Threshold" }
      H.knob_linked(KX, cy, H.knob_control(track, { fx = fx, name = name }, kt, KX, cy))
      H.text(KX, ("%.1f dB"):format(P(15)), 3, H.INK, cy + 18.5 - 0.5, "c")
    else
      H.text(KX, "Note", 1, 0x8fa2b0, cy - 22 - 1.25, "c")
      H.text(KX, "each note", 3, 0x5f7585, cy - 1, "c")
    end

    if wd and t == 1 then
      H.text(GX, "Glide", 1, 0x8fa2b0, cy - 22 - 1.25, "c")
      H.text(GX, "whole", 3, 0x5f7585, cy - 1, "c")
    else
      H.text(GX, "Glide", 1, H.INK, cy - 22 - 1.25, "c")

      local gv = P(22)
      H.mod_knob(track, fx, H.mp(k, 22), GX, cy, gv, function(pos)
        local v = pos < 0.0005 and 0 or math.floor(pos * 1000 + 0.5) / 1000
        return v, v
      end, name .. ": Glide", function(v) return v end)
      H.text(GX, gv <= 0.0005 and "Off" or ms_text(0.1 * 50000 ^ gv), 3, H.INK, cy + 18.5 - 0.5, "c")
    end

    local rep_ = P(25) >= 0.5
    local sd = math.floor(P(24) * 99 + 0.5)
    H.text(SX, rep_ and ("Seed %d"):format(sd) or "Seed", 1, rep_ and H.INK or 0x8fa2b0, cy - 22 - 1.25, "c")
    if rep_ then
      H.mod_knob(track, fx, H.mp(k, 24), SX, cy, sd / 99, function(pos)
        local j = math.floor(pos * 99 + 0.5)
        return j / 99, j / 99
      end, name .. ": Seed")
    else
      H.text(SX, "rand", 3, 0x8fa2b0, cy - 1, "c")
    end
    local hr = H.choice_row(SX - 22, cy + 15, 44, 11, { "Rep", "Free" }, rep_ and 1 or 2, { true, true })
    if hr and (hr == 1) ~= rep_ then H.mod_set(track, k, 25, hr == 1 and 1 or 0, hr == 1 and "repeat" or "free") end
  end


  local SRC = { "Vel", "Key", "CC", "PB", "AT", "Rnd", "Inc" }
  local SRCN = { "Velocity", "Key", "CC", "Bend", "Pressure", "Random", "Inc" }
  local NOTE = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
  local function note_name(n) return NOTE[n % 12 + 1] .. (n // 12 - 1) end
  local function msrc(track, fx, k) return math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 16)) * 6 + 0.5) end
  local function mcc(track, fx, k) return math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 17)) * 128 + 0.5) - 1 end
  local mdrag = nil
  FXRACK_LET[#FXRACK_LET + 1] = function(moved) if moved then mdrag = nil end end
  function K.midi_tile(track, fx, k, tx, ty)
    K.upgrade(track, fx)
    H.hist_line(k, tx + 3, ty + 13, 42, 32, H.INK, nil, 2.7)
    local s = msrc(track, fx, k)

    local lab = ({ [0] = "Vel", [3] = "Bend", [4] = "AT", [5] = "Rnd" })[s] or SRCN[s + 1] or "?"
    if s == 2 then lab = mcc(track, fx, k) < 0 and "CC ?" or ("CC %d"):format(mcc(track, fx, k)) end
    if s == 6 then lab = ("Inc %d"):format(math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 11)) + 0.5)) end
    H.text(tx + 5, lab, 3, H.INK, ty + 54)
  end


  function K.midi(track, fx, k, ex, ew, cy, name)
    K.upgrade(track, fx)
    local mouse = H.mouse
    local P = function(f) return (r.TrackFX_GetParam(track, fx, H.mp(k, f))) end
    local s = msrc(track, fx, k)
    local c = math.max(-1, math.min(1, 2 * P(20) - 1))
    local function curve(x)
      if s == 3 then local d = x - 0.5; return 0.5 + (d < 0 and -1 or 1) * bend(math.abs(d) * 2, c) / 2 end
      return bend(x, c)
    end

    local gy, gh, cw = H.M + H.mY[2], H.mY[3], 36
    local ox, oy = H.ox(), H.oy()
    local px = math.floor(u(4) + 0.5)
    local X0, X1 = ox + u(ex) + px + 0.5, ox + u(ex + cw) - 1 - px + 0.5
    local Y0, Y1 = oy + u(gy + gh) - 1 - px + 0.5, oy + u(gy) + px + 0.5
    local pts = {}
    for i = 0, 32 do local x = i / 32; pts[#pts + 1] = X0 + x * (X1 - X0); pts[#pts + 1] = Y0 + curve(x) * (Y1 - Y0) end
    H.curve(H.dl(), pts, H.col(H.INK), 1.5 * H.LNp())
    local sep = ox + math.floor(u(ex + cw)) + 0.5
    r.ImGui_DrawList_AddLine(H.dl(), sep, oy + u(gy), sep, oy + u(gy + gh), H.col(H.PALE), H.LNp())

    local inp = math.max(0, math.min(1, (r.TrackFX_GetParam(track, fx, 12 + k))))
    if not (s == 2 and mcc(track, fx, k) < 0) then
      r.ImGui_DrawList_AddCircleFilled(H.dl(), X0 + inp * (X1 - X0), Y0 + curve(inp) * (Y1 - Y0), 2.7 * H.Z(), H.col(H.ORANGE), 0)
    end
    H.hist_line(k, ex + cw, gy, ew - cw, gh, H.INK, 1.5 * H.LNp(), 3.3)

    local hx = s == 3 and 0.75 or 0.5
    local HX, HY = X0 + hx * (X1 - X0), Y0 + curve(hx) * (Y1 - Y0)
    local mx, my = mouse.x + ox, mouse.y + oy
    local near = (mx - HX) ^ 2 + (my - HY) ^ 2 <= u(6) ^ 2
    if mouse.pressed and not H.busy() and near then mdrag = { k = k, offy = HY - my, set = nil }; mouse.pressed = false end
    local hot = (mdrag and mdrag.k == k) or (not mdrag and near)
    local rad = 3 * H.Z()
    r.ImGui_DrawList_AddCircleFilled(H.dl(), HX, HY, rad, H.col(H.INK), 0)
    r.ImGui_DrawList_AddCircleFilled(H.dl(), HX, HY, rad - H.LNp(), H.col(hot and H.ORANGE or H.WHITE), 0)
    if mdrag and mdrag.k == k then
      local v = (Y0 - (my + mdrag.offy)) / (Y0 - Y1)
      if s == 3 then v = (v - 0.5) * 2 end
      local nv = math.floor((0.5 + c_of(v) / 2) * 1000 + 0.5) / 1000
      r.TrackFX_SetParam(track, fx, H.mp(k, 20), nv); mdrag.set = nv
      if not mouse.down then
        r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, fx, H.mp(k, 20), nv)
        r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d curve"):format(k + 1), -1)
        mdrag = nil
      end
    end
    if hot then H.text(ex + ew - 4, ("Curve %+d %%"):format(math.floor(c * 100 + 0.5)), 3, H.INK, gy + 6, "r") end
    K.curve_handle = { X = HX, Y = HY, rx = HX - ox, ry = HY - oy, inp = inp }

    local hs = H.choice_row(ex, H.M + 79, ew, 14, SRC, s + 1, { true, true, true, true, true, true, true })
    if hs and hs - 1 ~= s then
      H.mod_set(track, k, 16, (hs - 1) / 6, "source " .. SRCN[hs]); s = hs - 1
      if K.learn and K.learn.k == k then K.learn = nil end
    end

    local KX, LX, SX = ex + 24, ex + 72, ex + 120
    local function head(x, t, pale) H.text(x, t, 1, pale and 0x8fa2b0 or H.INK, cy - 22 - 1.25, "c") end
    local function under(x, t) H.text(x, t, 3, H.INK, cy + 18.5 - 0.5, "c") end
    local function note_knob(x, f, label)
      local n = math.floor(P(f) * 127 + 0.5)
      head(x, label)
      H.mod_knob(track, fx, H.mp(k, f), x, cy, n / 127, function(pos) local j = math.floor(pos * 127 + 0.5); return j / 127, j / 127 end,
        name .. ": " .. label)
      under(x, note_name(n))
    end
    if s == 1 then
      note_knob(KX, 18, "Low"); note_knob(LX, 19, "High")
    elseif s == 2 then
      local n = mcc(track, fx, k)
      local learning = K.learn and K.learn.k == k
      head(KX, "CC")
      if n >= 0 then
        H.mod_knob(track, fx, H.mp(k, 17), KX, cy, n / 127, function(pos) local j = math.floor(pos * 127 + 0.5); return (j + 1) / 128, j / 127 end,
          name .. ": CC")
        under(KX, tostring(n))
      else
        H.text(KX, "?", 3, 0x8fa2b0, cy - 1, "c"); under(KX, "waiting")
      end


      head(LX, "Learn")
      H.box(LX - 20, cy - 10, 40, 20, learning and H.ORANGE or H.WHITE)
      H.label_box(LX - 20, cy - 10, 40, 20, learning and "move a CC" or "Learn", 3, H.INK)
      if mouse.pressed and not H.busy() and H.hit_rect(LX - 20, cy - 10, 40, 20) then
        mouse.pressed = false
        if learning then r.TrackFX_SetParam(track, fx, H.mp(k, 17), K.learn.was); K.learn = nil
        else K.learn = { k = k, was = P(17), b0 = r.TrackFX_GetParam(track, fx, 16) }; r.TrackFX_SetParam(track, fx, H.mp(k, 17), 0) end
      end
      if K.learn and K.learn.k == k then
        local ph = r.TrackFX_GetParam(track, fx, 12 + k)


        local nb = (r.TrackFX_GetParam(track, fx, 16) - K.learn.b0) % 1000000
        if nb >= 2 and ph > 0.001 then
          local j = math.floor(ph * 128 + 0.5) - 1
          r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, fx, H.mp(k, 17), (j + 1) / 128)
          r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d CC %d"):format(k + 1, j), -1)
          K.learn = nil
        end
      end
    elseif s == 6 then
      local n = math.max(1, math.min(16, math.floor(P(11) + 0.5)))
      head(KX, "Steps")
      H.mod_knob(track, fx, H.mp(k, 11), KX, cy, (n - 1) / 15, function(pos)
        local j = math.floor(pos * 15 + 0.5) + 1
        return (j - 1) / 15, (j - 1) / 15
      end, name .. ": Steps")
      under(KX, tostring(n))
      head(LX, "Step", true); H.text(LX, "each note", 3, 0x5f7585, cy - 1, "c")
    else
      H.text((KX + LX) / 2, ({ [0] = "the last note's velocity", [3] = "the pitch bend", [4] = "aftertouch", [5] = "new at each note" })[s] or "",
        3, 0x5f7585, cy - 1, "c")
    end

    head(SX, "Smooth")
    local ks = { p = H.mp(k, 6), name = "Smooth" }
    H.knob_linked(SX, cy, H.knob_control(track, { fx = fx, name = name }, ks, SX, cy))
    local sv = P(6)
    under(SX, sv < 0.0005 and "Off" or ms_text(0.1 * 50000 ^ sv))
  end




  local function sbase(k) return 148 + 18 * k end

  local function sx(k, j) return 220 + 7 * k + j end
  K.sx = sx
  K.spage = {}
  local function spack(x, y, c)
    return 1 + math.floor(math.max(0, math.min(1, x)) * 3840 + 0.5) + 3841 * (math.floor(math.max(0, math.min(1, y)) * 1000 + 0.5)
      + 1001 * (math.floor(math.max(-1, math.min(1, c)) * 100 + 0.5) + 100))
  end
  local function sdec(v)
    local w = math.floor(v + 0.5) - 1
    local x = (w % 3841) / 3840; w = w // 3841
    return x, (w % 1001) / 1000, (w // 1001 - 100) / 100
  end
  local function spoints(track, fx, k)
    local t = {}
    for i = 0, 15 do
      local v = (r.TrackFX_GetParam(track, fx, sbase(k) + 2 + i))
      if v >= 1 then local x, y, c = sdec(v); t[#t + 1] = { x = x, y = y, c = c } end
    end
    return t
  end
  local function swrite(track, fx, k, pts)
    for i = 0, 15 do
      local p = pts[i + 1]
      r.TrackFX_SetParam(track, fx, sbase(k) + 2 + i, p and spack(p.x, p.y, p.c) or 0)
    end
  end

  local function sval(pts, p)
    local out
    for i, q in ipairs(pts) do
      if i == 1 then out = q.y; if p <= q.x then return out end
      else
        local a = pts[i - 1]
        if p <= q.x then local f = q.x > a.x and (p - a.x) / (q.x - a.x) or 1; return a.y + (q.y - a.y) * bend(f, q.c) end
        out = q.y
      end
    end
    return out or 0
  end
  K.sval = sval





  function K.to_cc(track, fx, k)
    local take
    local me = r.MIDIEditor_GetActive()
    if me then take = r.MIDIEditor_GetTake(me) end
    if not (take and r.ValidatePtr(take, "MediaItem_Take*") and r.GetMediaItemTake_Track(take) == track) then
      take = nil
      for i = 0, r.CountTrackMediaItems(track) - 1 do
        local it = r.GetTrackMediaItem(track, i)
        local tk = r.GetActiveTake(it)
        if tk and r.TakeIsMIDI(tk) and (r.IsMediaItemSelected(it) or not take) then take = tk; if r.IsMediaItemSelected(it) then break end end
      end
    end
    if not take then return 0, 0 end
    local cc = 20 + k
    local pts = spoints(track, fx, k)
    local _, nn = r.MIDI_CountEvts(take)
    local sel = false
    for i = 0, nn - 1 do local _, s_ = r.MIDI_GetNote(take, i); if s_ then sel = true; break end end
    local notes = {}
    for i = 0, nn - 1 do
      local _, s_, _, a, b, ch = r.MIDI_GetNote(take, i)
      if s_ or not sel then notes[#notes + 1] = { a, b, ch } end
    end
    if #notes == 0 then return 0, 0 end
    r.Undo_BeginBlock2(0)
    r.MIDI_DisableSort(take)
    local _, _, nc = r.MIDI_CountEvts(take)
    for i = nc - 1, 0, -1 do
      local _, _, _, pos, chm, ch, c1 = r.MIDI_GetCC(take, i)
      if chm == 0xB0 and c1 == cc then
        for _, q in ipairs(notes) do if pos >= q[1] and pos < q[2] then r.MIDI_DeleteCC(take, i); break end end
      end
    end
    local ev = 0
    local N = 24
    for _, q in ipairs(notes) do
      for j = 0, N do
        local pos = q[1] + (q[2] - q[1] - 1) * j / N
        local v = math.floor(sval(pts, j / N) * 127 + 0.5)
        r.MIDI_InsertCC(take, false, false, pos, 0xB0, q[3], cc, v); ev = ev + 1
      end
    end
    r.MIDI_Sort(take)

    local _, _, nc2 = r.MIDI_CountEvts(take)
    for i = 0, nc2 - 1 do
      local _, _, _, _, chm, _, c1 = r.MIDI_GetCC(take, i)
      if chm == 0xB0 and c1 == cc then r.MIDI_SetCCShape(take, i, 1, 0, true) end
    end
    r.MIDI_Sort(take)
    r.UpdateItemInProject(r.GetMediaItemTake_Item(take))
    r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d shape written as CC %d under %d notes"):format(k + 1, cc, #notes), -1)
    return #notes, ev
  end
  local SHAPES = {
    { "Triangle", { { 0, 0, 0 }, { 0.5, 1, 0 }, { 1, 0, 0 } } },
    { "Saw up", { { 0, 0, 0 }, { 1, 1, 0 } } },
    { "Saw down", { { 0, 1, 0 }, { 1, 0, 0 } } },
    { "Square", { { 0, 1, 0 }, { 0.5, 1, 0 }, { 0.5, 0, 0 }, { 1, 0, 0 } } },
    { "Sine", { { 0, 0.5, 0 }, { 0.25, 1, 0.5 }, { 0.5, 0.5, -0.5 }, { 0.75, 0, 0.5 }, { 1, 0.5, -0.5 } } },
    { "Decay", { { 0, 1, 0 }, { 1, 0, 0.6 } } },
    { "Steps", { { 0, 0, 0 }, { 0.25, 0, 0 }, { 0.25, 0.33, 0 }, { 0.5, 0.33, 0 }, { 0.5, 0.67, 0 }, { 0.75, 0.67, 0 }, { 0.75, 1, 0 }, { 1, 1, 0 } } },
    { "Flat", { { 0, 0.5, 0 }, { 1, 0.5, 0 } } },
  }
  local sopen = nil
  local sdrag = nil
  FXRACK_LET[#FXRACK_LET + 1] = function(moved) if moved then sdrag = nil end end
  K.SHAPES = SHAPES

  local function sdraw(pts, x, y, w, h, th, pad)
    local ox, oy = H.ox(), H.oy()
    local px = math.floor(u(pad) + 0.5)
    local X0, X1 = ox + u(x) + px + 0.5, ox + u(x + w) - 1 - px + 0.5
    local Y0, Y1 = oy + u(y + h) - 1 - px + 0.5, oy + u(y) + px + 0.5
    local a = {}
    for i, q in ipairs(pts) do
      if i == 1 then a[#a + 1] = X0 + q.x * (X1 - X0); a[#a + 1] = Y0 + q.y * (Y1 - Y0)
      else
        local b = pts[i - 1]
        local n = (q.x > b.x and q.c ~= 0) and 16 or 1
        for j = 1, n do
          local f = j / n
          a[#a + 1] = X0 + (b.x + (q.x - b.x) * f) * (X1 - X0); a[#a + 1] = Y0 + (b.y + (q.y - b.y) * bend(f, q.c)) * (Y1 - Y0)
        end
      end
    end
    if #a >= 4 then H.curve(H.dl(), a, H.col(H.INK), th or H.LNp()) end
    return { X0 = X0, X1 = X1, Y0 = Y0, Y1 = Y1 }
  end
  local function sdot(g, pts, track, fx, k, rad)
    local ph = math.max(0, math.min(1, H.now(k)[2] or 0))
    r.ImGui_DrawList_AddCircleFilled(H.dl(), g.X0 + ph * (g.X1 - g.X0), g.Y0 + math.max(0, math.min(1, H.now(k)[1] or 0)) * (g.Y1 - g.Y0),
      rad * H.Z(), H.col(H.ORANGE), 0)
  end
  local function smode(track, fx, k) return math.floor(r.TrackFX_GetParam(track, fx, sbase(k)) + 0.5) end
  function K.shape_tile(track, fx, k, tx, ty)
    K.upgrade(track, fx)
    local pts = spoints(track, fx, k)
    local g = sdraw(pts, tx + 3, ty + 13, 42, 32, nil, 3)
    sdot(g, pts, track, fx, k, 2.7)
    local md = smode(track, fx, k)
    local lab = md == 2 and "Manual" or md == 1 and "1-shot" or (r.TrackFX_GetParam(track, fx, H.mp(k, 2)) >= 0.5 and H.beats_label(r.TrackFX_GetParam(track, fx, H.mp(k, 4))) or "Hz")
    H.text(tx + 5, lab, 3, H.INK, ty + 54)
  end

  function K.shapes_button(track, k, x, y, w, h)
    H.box(x, y, w, h, H.WHITE)
    H.label_box(x, y, w - 10, h, "Shapes", 3, H.INK)
    local ox, oy = H.ox(), H.oy()
    local cx, cy = ox + math.floor(u(x + w - 8)) + 0.5, oy + math.floor(u(y + h / 2)) + 0.5
    local s = math.max(2, math.floor(u(2.5)))
    local tl, tt = math.floor(cx - u(2.5) + 0.5), math.floor(cy - u(1.5) + 0.5); r.ImGui_DrawList_AddTriangleFilled(H.dl(), tl, tt, tl + u(5), tt, tl + u(2.5), tt + u(3), H.col(H.INK))
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, h) then
      sopen = { k = k, X = ox + u(x), top = oy + u(y), bottom = oy + u(y + h), shown = false }; H.mouse.pressed = false
    end
  end
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if moved then sopen = nil end end
  function K.shapes_popup(track)
    if not sopen then return end
    local ctx = H.ctx()
    if not sopen.shown then r.ImGui_OpenPopup(ctx, "shapes"); sopen.shown = true end
    r.ImGui_SetNextWindowPos(ctx, sopen.X, sopen.bottom, r.ImGui_Cond_Appearing())
    H.popup_style(true)
    if r.ImGui_BeginPopup(ctx, "shapes") then
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      for i, sh in ipairs(SHAPES) do
        if H.pill(pdl, "shape" .. i, sh[1], H.u(80), false, H.BLUE) then K.set_shape(track, sopen.k, i); r.ImGui_CloseCurrentPopup(ctx) end
      end
      if K.shapes_close_req then K.shapes_close_req = nil; r.ImGui_CloseCurrentPopup(ctx) end
      r.ImGui_EndPopup(ctx)
    else sopen = nil end
    H.popup_style(false)
  end
  function K.set_shape(track, k, i)
    local fx = H.ensure_mod(track)
    if not fx then return end
    local pts = {}
    for _, q in ipairs(SHAPES[i][2]) do pts[#pts + 1] = { x = q[1], y = q[2], c = q[3] } end
    r.Undo_BeginBlock2(0); swrite(track, fx, k, pts)
    r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d shape %s"):format(k + 1, SHAPES[i][1]), -1)
  end
  K.shapes_open = function() return sopen ~= nil end



  function K.shape(track, fx, k, ex, ew, cy, name)
    K.upgrade(track, fx)
    local mouse = H.mouse
    local pts = (sdrag and sdrag.k == k) and sdrag.pts or spoints(track, fx, k)
    local gy, gh = H.M + H.mY[2], H.mY[3]
    local ox, oy = H.ox(), H.oy()

    do
      local px = math.floor(u(4) + 0.5)
      local X0, X1 = ox + u(ex) + px + 0.5, ox + u(ex + ew) - 1 - px + 0.5
      for j = 1, 3 do
        local X = math.floor(X0 + j / 4 * (X1 - X0)) + 0.5
        r.ImGui_DrawList_AddLine(H.dl(), X, oy + u(gy) + 1, X, oy + u(gy + gh) - 1, H.col(H.PALE), H.LNp())
      end
    end
    local g = sdraw(pts, ex, gy, ew, gh, 1.5 * H.LNp(), 4)
    sdot(g, pts, track, fx, k, 3.3)
    local function PX(x) return g.X0 + x * (g.X1 - g.X0) end
    local function PY(y) return g.Y0 + y * (g.Y1 - g.Y0) end
    local hs = {}
    for i, q in ipairs(pts) do hs[#hs + 1] = { i = i, X = PX(q.x), Y = PY(q.y) } end
    for i = 2, #pts do
      local a, q = pts[i - 1], pts[i]
      if (PX(q.x) - PX(a.x) >= u(10) and math.abs(q.y - a.y) >= 0.05) or (sdrag and sdrag.k == k and sdrag.curve and sdrag.i == i) then
        local m = (a.x + q.x) / 2
        hs[#hs + 1] = { i = i, curve = true, X = PX(m), Y = PY(a.y + (q.y - a.y) * bend(0.5, q.c)) }
      end
    end
    local mx, my = mouse.x + ox, mouse.y + oy
    local hover, hd2
    for j, h in ipairs(hs) do
      local d2 = (mx - h.X) ^ 2 + (my - h.Y) ^ 2
      if d2 <= u(6) ^ 2 and (not hover or (not h.curve and hs[hover].curve) or (h.curve == hs[hover].curve and d2 < hd2)) then hover, hd2 = j, d2 end
    end
    local inside = mx >= ox + u(ex) and mx <= ox + u(ex + ew) and my >= oy + u(gy) and my <= oy + u(gy + gh)
    local function snapx(x) if mouse.shift then return x end; return math.floor(x * 16 + 0.5) / 16 end
    local function at(mxx, myy)
      return math.max(0, math.min(1, (mxx - g.X0) / (g.X1 - g.X0))), math.max(0, math.min(1, (g.Y0 - myy) / (g.Y0 - g.Y1)))
    end

    if mouse.rpressed and hover and not hs[hover].curve then
      local i = hs[hover].i
      if i > 1 and i < #pts then
        table.remove(pts, i)
        r.Undo_BeginBlock2(0); swrite(track, fx, k, pts); r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d shape point removed"):format(k + 1), -1)
      end
      mouse.rpressed = false
    end
    if mouse.pressed and not H.busy() and (hover or inside) then
      if hover then
        local h = hs[hover]
        sdrag = { k = k, i = h.i, curve = h.curve, offx = h.X - mx, offy = h.Y - my, pts = pts }
      elseif #pts < 16 then
        local x, y = at(mx, my); x = snapx(x)
        local j = #pts
        for i = 1, #pts - 1 do if pts[i].x <= x and x < pts[i + 1].x then j = i end end
        if x >= 1 then j = #pts - 1 end
        table.insert(pts, j + 1, { x = x, y = y, c = 0 })
        sdrag = { k = k, i = j + 1, offx = 0, offy = 0, pts = pts, added = true }
      end
      mouse.pressed = false
    end
    if sdrag and sdrag.k == k then
      local q, i = pts[sdrag.i], sdrag.i
      if q then
        if sdrag.curve then
          local a = pts[i - 1]
          local _, v = at(mx, my + sdrag.offy)
          if math.abs(q.y - a.y) >= 0.05 then q.c = c_of((v - a.y) / (q.y - a.y)) end
        else
          local x, y = at(mx + sdrag.offx, my + sdrag.offy)
          if i == 1 then x = 0 elseif i == #pts then x = 1 else
            x = math.max(pts[i - 1].x, math.min(pts[i + 1].x, snapx(x)))
          end
          q.x, q.y = x, y
        end
        swrite(track, fx, k, pts)
      end
      if not mouse.down then
        r.Undo_BeginBlock2(0); swrite(track, fx, k, pts)
        r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d shape%s"):format(k + 1, sdrag.added and " point added" or sdrag.curve and " curve" or ""), -1)
        sdrag = nil
      end
    end
    for j, h in ipairs(hs) do
      local hot = (sdrag and sdrag.k == k and sdrag.i == h.i and (sdrag.curve or false) == (h.curve or false)) or (not sdrag and hover == j)
      local rad = (h.curve and 2.4 or 3.3) * H.Z()
      r.ImGui_DrawList_AddCircleFilled(H.dl(), h.X, h.Y, rad, H.col(H.INK), 0)
      r.ImGui_DrawList_AddCircleFilled(H.dl(), h.X, h.Y, rad - H.LNp(), H.col(hot and H.ORANGE or H.WHITE), 0)
    end
    local show = sdrag and sdrag.k == k and pts[sdrag.i] or (hover and pts[hs[hover].i])
    if show then
      local cur = (sdrag and sdrag.curve) or (not sdrag and hover and hs[hover].curve)
      H.text(ex + ew - 4, cur and ("Curve %+d %%"):format(math.floor(show.c * 100 + 0.5)) or ("%.3f  %d %%"):format(show.x, math.floor(show.y * 100 + 0.5)), 3, H.INK, gy + 6, "r")
    end
    for _, h in ipairs(hs) do h.rx, h.ry = h.X - ox, h.Y - oy end
    K.shape_handles = hs
    K.shape_box = { X0 = g.X0 - ox, X1 = g.X1 - ox, Y0 = g.Y0 - oy, Y1 = g.Y1 - oy }

    local md = smode(track, fx, k)
    local hm = H.choice_row(ex, H.M + 79, 94, 14, { "Loop", "1-shot", "Manual" }, md + 1, { true, true, true })
    if hm and hm - 1 ~= md then
      r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, fx, sbase(k), hm - 1)
      r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d shape %s"):format(k + 1, ({ "loop", "one-shot", "manual" })[hm]), -1); md = hm - 1
    end
    local KX, LX, SX = ex + 24, ex + 72, ex + 120
    local function head(x, t, pale) H.text(x, t, 1, pale and 0x8fa2b0 or H.INK, cy - 22 - 1.25, "c") end
    local function under(x, t) H.text(x, t, 3, H.INK, cy + 18.5 - 0.5, "c") end

    local more = K.spage[k] == "more"
    local hp = H.choice_row(ex + 96, H.M + H.mY[1], ew - 96, 13, { "Main", "More" }, more and 2 or 1, { true, true })
    if hp then K.spage[k] = hp == 2 and "more" or nil; more = hp == 2 end

    local hn = math.floor(r.TrackFX_GetParam(track, fx, sx(k, 1)) + 0.5)
    if hn >= 2 and hn < #pts and md == 1 then
      local X = math.floor(PX(pts[hn].x)) + 0.5
      local Y = oy + u(gy) + 2
      while Y < oy + u(gy + gh) - 2 do
        r.ImGui_DrawList_AddLine(H.dl(), X, Y, X, math.min(Y + u(3), oy + u(gy + gh) - 2), H.col(H.ORANGE), H.LNp())
        Y = Y + u(5)
      end
    end
    if more then
      local function kn(x, j, label, txt)
        head(x, label)
        H.knob_linked(x, cy, H.knob_control(track, { fx = fx, name = name }, { p = sx(k, j), name = label }, x, cy))
        under(x, txt)
      end
      local sp = r.TrackFX_GetParam(track, fx, sx(k, 2))
      local vd = r.TrackFX_GetParam(track, fx, sx(k, 3))
      kn(KX, 2, "Spread", ("%d %%"):format(math.floor(sp * 100 + 0.5)))
      kn(LX, 1, "Hold", (hn >= 2 and hn < #pts) and ("point %d"):format(hn) or "Off")
      kn(SX, 3, "Vel", ("%+d %%"):format(math.floor(vd * 100 + 0.5)))

      local bx, by = ex + 98, H.M + 79
      H.box(bx, by, 46, 14, H.WHITE)
      H.label_box(bx, by, 46, 14, ("To CC%d"):format(20 + k), 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, 46, 14) then
        local nn, ev = K.to_cc(track, fx, k)
        K.cc_msg = { t = r.time_precise(), k = k, s = nn > 0 and ("%d notes"):format(nn) or "no notes" }
        H.mouse.pressed = false
      end
      if K.cc_msg and K.cc_msg.k == k and r.time_precise() - K.cc_msg.t < 2 then
        H.text(ex + ew - 4, K.cc_msg.s, 3, H.INK, gy + 6, "r")
      end
      return
    end

    if md == 0 or md == 1 and math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 14)) + 0.5) ~= 1 then KX, LX = ex + 36, ex + 108 end
    if md ~= 2 then
      local sync = r.TrackFX_GetParam(track, fx, H.mp(k, 2)) >= 0.5
      local h2 = H.choice_row(ex + 98, H.M + 79, 46, 14, { "Hz", "Beat" }, sync and 2 or 1, { true, true })
      if h2 and (h2 == 2) ~= sync then H.mod_set(track, k, 2, h2 == 2 and 1 or 0, h2 == 2 and "beat" or "Hz"); sync = h2 == 2 end
      head(KX, "Rate")
      H.rate_knob(track, fx, k, KX, cy, sync, name)
      local hz = r.TrackFX_GetParam(track, fx, H.mp(k, 3))
      under(KX, sync and H.beats_label(r.TrackFX_GetParam(track, fx, H.mp(k, 4))) or (hz < 10 and ("%.2f Hz"):format(hz) or ("%.1f Hz"):format(hz)))
    else
      head(KX, "Position")
      local kp = { p = sbase(k) + 1, name = "Position" }
      H.knob_linked(KX, cy, H.knob_control(track, { fx = fx, name = name }, kp, KX, cy))
      under(KX, ("%d %%"):format(math.floor(r.TrackFX_GetParam(track, fx, sbase(k) + 1) * 100 + 0.5)))
      H.text((LX + SX) / 2, "drag a + onto Position", 3, 0x5f7585, cy - 1, "c")
    end
    if md == 0 then
      head(LX, "Phase")
      local kph = { p = H.mp(k, 5), name = "Phase" }
      H.knob_linked(LX, cy, H.knob_control(track, { fx = fx, name = name }, kph, LX, cy))
      under(LX, ("%d deg"):format(math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 5)) * 360 + 0.5)))
    elseif md == 1 then
      local tr = math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 14)) + 0.5) == 1 and 2 or 1
      head(LX, "Trigger")
      local ht = H.choice_row(LX - 22, cy - 7, 44, 14, { "Note", "Onset" }, tr, { true, true })
      if ht and ht ~= tr then H.mod_set(track, k, 14, ht - 1, ht == 2 and "trigger onset" or "trigger note"); tr = ht end
      if tr == 2 then
        head(SX, "Thresh")
        local kt = { p = H.mp(k, 15), name = "Threshold" }
        H.knob_linked(SX, cy, H.knob_control(track, { fx = fx, name = name }, kt, SX, cy))
        under(SX, ("%.1f dB"):format(r.TrackFX_GetParam(track, fx, H.mp(k, 15))))
      end
    end
  end




  local CCP = 254
  function K.cc_get(track, fx, k)
    if not fx or not current(track, fx) then return 0, 0 end
    local p = math.floor(r.TrackFX_GetParam(track, fx, CCP + (k >> 1)) + 0.5)
    local c = (k & 1 == 1) and p // 2176 or p % 2176
    return c // 128, c % 128
  end
  function K.cc_set(track, fx, k, ch, cc, what)
    local p = math.floor(r.TrackFX_GetParam(track, fx, CCP + (k >> 1)) + 0.5)
    local a, b = p % 2176, p // 2176
    local c = ch * 128 + cc
    if k & 1 == 1 then b = c else a = c end
    if what then r.Undo_BeginBlock2(0) end
    r.TrackFX_SetParam(track, fx, CCP + (k >> 1), a + 2176 * b)
    if what then r.Undo_EndBlock2(0, "Tobo FX Rack: Mod " .. (k + 1) .. " " .. what, -1) end
  end
  function K.cc_name(cc, short) return cc == 120 and (short and "PB" or "Pitch bend") or cc == 121 and (short and "AT" or "Channel pressure") or (short and "CC" or "CC ") .. cc end
  local ccm = nil

  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if moved then ccm = nil end end
  function K.cc_menu_open(k, X, Y) ccm = { k = k, X = X, Y = Y, shown = false } end
  K.cc_menu_k = function() return ccm and ccm.k end
  function K.cc_popup(track)
    if not ccm then return end
    local fx = H.mod_fx()

    if not fx or not K.upgrade(track, fx) then ccm = nil; return end
    local ctx = H.ctx()
    if not ccm.shown then r.ImGui_OpenPopup(ctx, "modcc"); ccm.shown = true end
    if ccm.X then r.ImGui_SetNextWindowPos(ctx, ccm.X, ccm.Y, r.ImGui_Cond_Appearing()) end
    H.popup_style(true)
    if r.ImGui_BeginPopup(ctx, "modcc") then
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      local ch, cc = K.cc_get(track, fx, ccm.k)
      if not ccm.ch then ccm.ch, ccm.cc = ch >= 1 and ch or 1, cc end
      local w = u(150)
      if H.pill(pdl, "ccon", "Send as MIDI", w, ch >= 1, H.BLUE) then
        if ch >= 1 then K.cc_set(track, fx, ccm.k, 0, cc, "MIDI CC out off")
        else K.cc_set(track, fx, ccm.k, ccm.ch, ccm.cc, "MIDI CC out on") end
      end

      local c1, n1, e1 = H.bar(pdl, "modccch", (ccm.ch - 1) / 15, w, "Channel " .. ccm.ch)

      local c2, n2, e2 = H.bar(pdl, "modcccc", ccm.cc / 121, w, K.cc_name(ccm.cc))
      if c1 then ccm.ch = math.floor(n1 * 15 + 0.5) + 1 end
      if c2 then ccm.cc = math.floor(n2 * 121 + 0.5) end

      if ch >= 1 and (c1 or c2) then K.cc_set(track, fx, ccm.k, ccm.ch, ccm.cc); ccm.dirty = true end
      if ch >= 1 and (e1 or e2) and ccm.dirty then K.cc_set(track, fx, ccm.k, ccm.ch, ccm.cc, "MIDI CC out"); ccm.dirty = nil end
      r.ImGui_EndPopup(ctx)
    else
      ccm = nil
    end
    H.popup_style(false)
  end
  K.dragging = function() return adrag ~= nil or K.gate ~= nil or mdrag ~= nil or sdrag ~= nil end
  return K
end
