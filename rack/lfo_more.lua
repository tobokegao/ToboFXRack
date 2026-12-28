-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)









return function(H)
  local r = reaper
  local u = H.u
  local L = { page = {} }
  r.gmem_attach("tobo_rack")

  local function xp(k, j) return 220 + 7 * k + j end
  L.xp = xp

  local function bend(x, c) x = math.max(0, math.min(1, x)); return c >= 0 and 1 - (1 - x) ^ (1 + 4 * c) or x ^ (1 - 4 * c) end
  local RND = { 0.3, 0.9, 0.1, 0.7, 0.45, 0.8 }



  function L.value(w, t, b, steps, offset, t2)
    local wd = t2 and t2.wd / 100 or 0.5
    local t0 = t
    if steps and steps >= 2 then t = math.floor(t * steps) / steps end
    local v
    if w == 0 then v = 0.5 - 0.5 * math.cos(2 * math.pi * t)
    elseif w == 1 then v = t < wd and t / wd or (1 - t) / (1 - wd)
    elseif w == 2 then v = t
    elseif w == 3 then v = t < wd and 1 or 0
    elseif w == 5 then v = 1 - t
    else
      local n = #RND
      local f = t * n
      local i = math.min(n - 1, math.floor(f))
      if w == 6 then
        local a, c = RND[(i - 1) % n + 1], RND[i + 1]
        f = f - i
        v = a + (c - a) * f * f * (3 - 2 * f)
      else v = RND[i + 1] end
    end
    if b and b ~= 0 then v = bend(v, math.max(-1, math.min(1, b))) end
    if t2 then v = H.more().mix2(t2, v, t0) end
    return math.max(0, math.min(1, v + (offset or 0)))
  end


  function L.read(track, fx, k)
    local function P(p) return (r.TrackFX_GetParam(track, fx, p)) end
    local w2 = math.floor(P(xp(k, 6)) + 0.5)
    local shape = math.floor(P(H.mp(k, 1)) + 0.5)
    return { w = w2 == 1 and 5 or w2 == 2 and 6 or shape, bend = P(xp(k, 0)), steps = math.floor(P(xp(k, 1)) + 0.5),
      jitter = P(xp(k, 2)), offset = P(xp(k, 3)), hold = P(xp(k, 4)) >= 0.5, src = math.floor(P(xp(k, 5)) + 0.5),
      t2 = H.more().w2_get(track, fx, k) }
  end



  function L.curve(s, x, y, w, h, th, now, rad)
    local dl, ox, oy, LNp = H.dl(), H.ox(), H.oy(), H.LNp()
    local px = math.floor(u(3) + 0.5)
    local X0, X1 = ox + u(x) + px + 0.5, ox + u(x + w) - 1 - px + 0.5
    local Y0, Y1 = oy + u(y + h) - 1 - px + 0.5, oy + u(y) + px + 0.5
    local n = math.max(8, math.floor(X1 - X0))
    local a = {}
    for i = 0, n do
      local t = i / n
      a[#a + 1] = X0 + t * (X1 - X0); a[#a + 1] = Y0 + L.value(s.w, t, s.bend, s.steps, s.offset, s.t2) * (Y1 - Y0)
    end
    H.curve(dl, a, H.col(H.INK), th or LNp)
    if now and now[2] then
      r.ImGui_DrawList_AddCircleFilled(dl, X0 + now[2] * (X1 - X0), Y0 + L.dot_y(s, now) * (Y1 - Y0), rad * H.Z(), H.col(H.ORANGE), 0)
    end
  end



  function L.dot_y(s, now)
    if (s.w == 4 or s.w == 6) and not s.hold then return L.value(s.w, now[2] or 0, s.bend, s.steps, s.offset, s.t2) end
    return now[1] or 0
  end

  local function icon_px(dl, w, X0, Y0, X1, Y1, c)
    local a = {}
    local n = 24
    for j = 0, n do
      local t = j / n
      local v = w == 4 and ({ 0.35, 1, 0, 0.65 })[math.min(4, math.floor(t * 4) + 1)] or L.value(w, t)
      a[#a + 1] = X0 + t * (X1 - X0); a[#a + 1] = Y0 + v * (Y1 - Y0)
    end
    H.curve(dl, a, H.col(c), H.LNp())
  end
  local function icon(w, x, y, bw, bh, c)
    local ox, oy = H.ox(), H.oy()
    icon_px(H.dl(), w, ox + u(x + 2.5), oy + u(y + bh - 3.5), ox + u(x + bw - 2.5), oy + u(y + 3.5), c)
  end
  local NAMES = { [0] = "sine", "triangle", "saw", "square", "random", "down", "glider" }
  local ORDER = { 0, 1, 2, 5, 3, 4, 6 }

  local function set(track, fx, k, list, label)
    r.Undo_BeginBlock2(0)
    for p, v in pairs(list) do r.TrackFX_SetParam(track, fx, p, v) end
    r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d %s"):format(k + 1, label), -1)
  end
  local flash = {}
  function L.retrigger(track, fx, k)
    local id = math.floor((r.TrackFX_GetParam(track, fx, 248)))
    if id < 1 then return false end
    local i = 5000000 + (id % 100000) * 4 + k
    r.gmem_write(i, r.gmem_read(i) + 1)
    flash[k] = r.time_precise()
    return true
  end



  local tdrag
  FXRACK_LET[#FXRACK_LET + 1] = function(moved) if moved then tdrag = nil end end
  function L.thresh_bar(track, fx, k, x, y, w)
    local p = H.mp(k, 15)
    local db = (r.TrackFX_GetParam(track, fx, p))
    local v = (db + 60) / 60
    local bx, bw = x + 30, w - 72
    H.text(x + 5, "Thresh", 3, H.INK, y + 5.5)
    H.box(bx, y + 2, bw, 7, H.PALE, H.PALE)
    local dl, ox, oy, LNp = H.dl(), H.ox(), H.oy(), H.LNp()
    local L0, R0 = u(bx) + LNp, u(bx + bw) - LNp
    local X = math.floor(L0 + (R0 - L0) * math.max(0, math.min(1, v)) + 0.5)
    if X > L0 then r.ImGui_DrawList_AddRectFilled(dl, ox + L0, oy + u(y + 2) + LNp, ox + X, oy + u(y + 9) - LNp, H.col(H.BLUE)) end
    H.text(x + w - 5, ("%.1f dB"):format(db), 3, H.INK, y + 5.5, "r")
    if H.mouse.pressed and not H.busy() and not tdrag and H.hit_rect(bx - 2, y, bw + 4, 11) then
      tdrag = { k = k }; H.mouse.pressed = false
    end
    if tdrag and tdrag.k == k then
      if H.mouse.down then
        local nv = math.max(0, math.min(1, (H.mouse.x - L0) / (R0 - L0)))
        r.TrackFX_SetParam(track, fx, p, math.floor((nv * 60 - 60) * 10 + 0.5) / 10)
        tdrag.moved = true
      else
        if tdrag.moved then
          r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, fx, p, (r.TrackFX_GetParam(track, fx, p)))
          r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d threshold"):format(k + 1), -1)
        end
        tdrag = nil
      end
    end
  end


  function L.editor(track, fx, k, ex, ew, cy, name, sync)
    H.upgrade(track, fx)
    local s = L.read(track, fx, k)
    local more = L.page[k] == "more"
    local two = L.page[k] == "2nd"
    local time = L.page[k] == "time"
    local hp = H.choice_row(ex + 51, H.M + H.mY[1], ew - 51, 13, { "Main", "More", "2nd", "Time" }, more and 2 or two and 3 or time and 4 or 1, { true, true, true, true })
    if hp then L.page[k] = hp == 2 and "more" or hp == 3 and "2nd" or hp == 4 and "time" or nil; more = hp == 2; two = hp == 3; time = hp == 4 end

    local thr = more and s.src == 2
    L.curve(s, ex, H.M + H.mY[2], ew, thr and 61 - H.mY[2] or H.mY[3], 1.5 * H.LNp(), H.now(k), thr and 2.7 or 3.3)
    if thr then L.thresh_bar(track, fx, k, ex, H.M + 61, ew) end
    if two then H.more().wave2_page(track, fx, k, ex, ew, cy, name); return end
    local function head(x, t) H.text(x, t, 1, H.INK, cy - 22 - 1.25, "c") end
    local function under(x, t) H.text(x, t, 3, H.INK, cy + 18.5 - 0.5, "c") end
    local function kn(x, p, label, txt)
      head(x, label)
      H.knob_linked(x, cy, H.knob_control(track, { fx = fx, name = name }, { p = p, name = label }, x, cy))
      under(x, txt)
    end
    local function trigger(x, w)
      local sel = s.src >= 3 and 4 or s.src + 1
      local mac = s.src >= 3 and "M" .. (s.src - 2) or "Mac"
      local ht = H.choice_row(x, H.M + 79, w, 14, { "Off", "Note", "Ons", mac }, sel, { true, true, true, true })
      if ht then
        local v = ht - 1
        if ht == 4 then v = s.src >= 3 and (s.src - 2) % 8 + 3 or 3 end
        if v ~= s.src then
          set(track, fx, k, { [xp(k, 5)] = v }, "retrigger " .. (({ "off", "note", "onset" })[v + 1] or ("macro " .. (v - 2))))


        end
      end
    end
    if time then

      H.text(ex + 2, "Start at", 3, H.INK, H.M + 86)
      trigger(ex + 40, ew - 40)
      for i, e in ipairs({ { "sw", "Swing" }, { "dl", "Delay" }, { "fd", "Fade-in" } }) do
        local x = ex + 24 + (i - 1) * 48
        head(x, e[2]); under(x, H.tknob(track, fx, k, e[1], x, cy, name))
      end
      return
    end
    if not more then



      local y = H.M + 79
      H.box(ex, y, 98, 14, H.WHITE)
      icon(s.w, ex + 2, y, 18, 14, H.INK)
      H.text(ex + 24, NAMES[s.w]:sub(1, 1):upper() .. NAMES[s.w]:sub(2), 3, H.INK, y + 7, nil)
      do
        local dl, ox, oy, h = H.dl(), H.ox(), H.oy(), u(3)
        local cx, cy2 = ox + u(ex + 98 - 8), math.floor(oy + u(y + 7)) + 0.5
        local tl, tt = math.floor(cx - u(2.5) + 0.5), math.floor(cy2 - u(1.5) + 0.5); r.ImGui_DrawList_AddTriangleFilled(dl, tl, tt, tl + u(5), tt, tl + u(2.5), tt + u(3), H.col(H.INK))
        if H.mouse.pressed and not H.busy() and H.hit_rect(ex, y, 98, 14) then
          L.wopen = { k = k, track = track, fx = fx, X = ox + u(ex), top = oy + u(y), bottom = oy + u(y + 14), W = u(ex + 98) - u(ex), shown = false }
          H.mouse.pressed = false
        end
      end
      local h2 = H.choice_row(ex + 102, y, 42, 14, { "Hz", "Beat" }, sync and 2 or 1, { true, true })
      if h2 and (h2 == 2) ~= sync then H.mod_set(track, k, 2, h2 == 2 and 1 or 0, h2 == 2 and "beat" or "Hz"); sync = h2 == 2 end

      head(ex + 18, "Rate")
      H.rate_knob(track, fx, k, ex + 18, cy, sync, name)
      local hz = r.TrackFX_GetParam(track, fx, H.mp(k, 3))
      under(ex + 18, sync and H.beats_label(r.TrackFX_GetParam(track, fx, H.mp(k, 4)))
        or (hz < 0.1 and ("%.3f Hz"):format(hz) or hz < 10 and ("%.2f Hz"):format(hz) or ("%.1f Hz"):format(hz)))
      head(ex + 54, "Depth")
      under(ex + 54, ("%d %%"):format(H.xknob(track, fx, k, "depth", ex + 54, cy, name)))
      kn(ex + 90, H.mp(k, 5), "Phase", ("%d deg"):format(math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 5)) * 360 + 0.5)))
      kn(ex + 126, H.mp(k, 6), "Smooth", ("%d %%"):format(math.floor(r.TrackFX_GetParam(track, fx, H.mp(k, 6)) * 100 + 0.5)))
      return
    end

    local y = H.M + 79
    H.box(ex, y, 28, 14, s.hold and H.ONC or H.WHITE)
    H.label_box(ex, y, 28, 14, "Hold", 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(ex, y, 28, 14) then
      set(track, fx, k, { [xp(k, 4)] = s.hold and 0 or 1 }, s.hold and "hold off" or "hold on")
      H.mouse.pressed = false
    end
    local lit = flash[k] and r.time_precise() - flash[k] < 0.15
    H.box(ex + 31, y, 14, 14, lit and H.ONC or H.WHITE)
    H.label_box(ex + 31, y, 14, 14, "R", 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(ex + 31, y, 14, 14) then
      L.retrigger(track, fx, k)
      H.mouse.pressed = false
    end
    trigger(ex + 48, ew - 48)
    kn(ex + 18, xp(k, 0), "Shape", ("%+d %%"):format(math.floor(s.bend * 100 + 0.5)))
    kn(ex + 54, xp(k, 1), "Steps", s.steps >= 2 and tostring(s.steps) or "Off")
    kn(ex + 90, xp(k, 2), "Jitter", ("%d %%"):format(math.floor(s.jitter * 100 + 0.5)))
    kn(ex + 126, xp(k, 3), "Offset", ("%+d %%"):format(math.floor(s.offset * 100 + 0.5)))
  end


  L.pick = function(track, fx, k, w)
    local list = { [xp(k, 6)] = w == 5 and 1 or w == 6 and 2 or 0 }
    if w <= 4 then list[H.mp(k, 1)] = w end
    set(track, fx, k, list, "shape " .. NAMES[w])
  end
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) L.wopen = nil end
  function L.wave_popup(track)
    local o = L.wopen
    if not o then return end
    local ctx = H.ctx()
    if not o.shown then r.ImGui_OpenPopup(ctx, "lfowave"); o.shown = true end
    local _, st, _, sb = r.my_getViewport(0, 0, 0, 0, o.X, o.top, o.X, o.top, true)
    if o.top > (st + sb) / 2 then r.ImGui_SetNextWindowPos(ctx, o.X, o.top, r.ImGui_Cond_Appearing(), 0, 1)
    else r.ImGui_SetNextWindowPos(ctx, o.X, o.bottom, r.ImGui_Cond_Appearing()) end
    r.ImGui_SetNextWindowSize(ctx, o.W, 0, r.ImGui_Cond_Always())
    H.popup_style(true)
    if r.ImGui_BeginPopup(ctx, "lfowave") then
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      local cur = L.read(o.track, o.fx, o.k).w
      local lw = (r.ImGui_GetContentRegionAvail(ctx))
      local lh = u(16)
      for _, w in ipairs(ORDER) do
        local x, y = r.ImGui_GetCursorScreenPos(ctx)
        if r.ImGui_InvisibleButton(ctx, "w" .. w, lw, lh) then
          if w ~= cur then L.pick(o.track, o.fx, o.k, w) end
          r.ImGui_CloseCurrentPopup(ctx)
        end
        local hov = r.ImGui_IsItemHovered(ctx)
        local on = w == cur
        if on or hov then r.ImGui_DrawList_AddRectFilled(pdl, x, y, x + lw, y + lh, H.col(on and H.BLUE or H.PALE), u(3)) end
        local c = on and H.WHITE or H.INK
        icon_px(pdl, w, x + u(4), y + lh - u(4), x + u(18), y + u(4), c)
        local nm = NAMES[w]:sub(1, 1):upper() .. NAMES[w]:sub(2)
        local _, th = r.ImGui_CalcTextSize(ctx, nm)
        r.ImGui_DrawList_AddText(pdl, x + u(24), y + (lh - th) / 2, H.col(c), nm)
      end
      r.ImGui_EndPopup(ctx)
    else
      L.wopen = nil
    end
    H.popup_style(false)
  end

  function L.tile(track, fx, k, x, y, w, h)
    L.curve(L.read(track, fx, k), x, y, w, h, nil, H.now(k), 2.7)
  end
  return L
end
