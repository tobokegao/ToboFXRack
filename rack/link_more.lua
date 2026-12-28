-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)








return function(H)
  local r = reaper
  local u = H.u
  local L = { tap = nil, tapbar = nil }
  local state = H.state
  local CV_NAME = "JS:fx_rack_dock/tobo_rack_curves.jsfx"
  local TOP_LEVEL = 0x1000000
  local function cfg(track, fx, k) return H.cfg(track, fx, k) end
  local function setc(track, fx, k, v) r.TrackFX_SetNamedConfigParm(track, fx, k, tostring(v)) end
  local function tip(s) L.said = s; if H.TEST then return end local x, y = r.GetMousePosition(); r.TrackCtl_SetToolTip(s, x + 12, y + 16, true) end

  function L.is_cv(track, fx)
    local ok, id = FXRACK_ident(track, fx)
    return ok and id:lower():match("tobo_rack_curves%.jsfx$") ~= nil
  end
  function L.find_cv(track)
    for i = 0, r.TrackFX_GetCount(track) - 1 do if L.is_cv(track, i) then return i end end
  end

  function L.fx_of(track, guid)
    local function look(fx, depth)
      if r.TrackFX_GetFXGUID(track, fx) == guid then return fx end
      local n = depth < 8 and tonumber(cfg(track, fx, "container_count") or "") or 0
      for i = 0, n - 1 do
        local a = tonumber(cfg(track, fx, "container_item." .. i) or "")
        local f = a and look(a, depth + 1)
        if f then return f end
      end
    end
    for i = 0, r.TrackFX_GetCount(track) - 1 do local f = look(i, 0); if f then return f end end
  end



  function L.raw(track, fx, p)
    local pre = "param." .. p .. "."
    if cfg(track, fx, pre .. "plink.active") ~= "1" then return nil end
    local ef, ep = tonumber(cfg(track, fx, pre .. "plink.effect")), tonumber(cfg(track, fx, pre .. "plink.param"))
    if ef and ep and ef >= 0 and ep < 16 and ef < r.TrackFX_GetCount(track) and L.is_cv(track, ef) then
      local q = "param." .. (16 + ep) .. "."
      if cfg(track, ef, q .. "plink.active") ~= "1" then return nil, nil, { fx = ef, slot = ep } end
      return tonumber(cfg(track, ef, q .. "plink.effect")), tonumber(cfg(track, ef, q .. "plink.param")), { fx = ef, slot = ep }
    end
    return ef, ep
  end

  function L.plink(track, fx, p)
    if cfg(track, fx, "param." .. p .. ".plink.active") ~= "1" or (fx < TOP_LEVEL and L.is_cv(track, fx)) then return nil end
    return L.raw(track, fx, p)
  end

  function L.get(track, hf, hp)
    local pre = "param." .. hp .. "."
    local sc, of = tonumber(cfg(track, hf, pre .. "plink.scale")) or 1, tonumber(cfg(track, hf, pre .. "plink.offset")) or 0
    if sc == 0 and of >= 9 then
      if of >= 15 then return of - 20, true, true end
      return of - 10, false, true
    end
    return sc, of < -0.25, false
  end
  function L.put(track, hf, hp, sc, bi, off)
    local pre = "param." .. hp .. "."
    setc(track, hf, pre .. "plink.scale", off and 0 or sc)
    setc(track, hf, pre .. "plink.offset", off and ("%.6f"):format((bi and 20 or 10) + sc) or bi and "-0.5" or "0")
  end
  function L.set_on(track, s, on, name)
    local sc, bi = L.get(track, s.hf, s.hp)
    r.Undo_BeginBlock2(0)
    L.put(track, s.hf, s.hp, sc, bi, not on)
    r.Undo_EndBlock2(0, "Tobo FX Rack: link " .. (on and "on: " or "off: ") .. (name or ""), -1)
    H.fresh()
  end


  local function mp(k, f) return 17 + 32 * k + f end

  local function owner(p)
    if p >= 17 and p < 145 then return (p - 17) // 32, (p - 17) % 32 end
    if p >= 148 and p < 220 then return (p - 148) // 18, "s" .. (p - 148) % 18 end
    if p >= 220 and p < 248 then return (p - 220) // 7, "x" .. (p - 220) % 7 end
    if p >= 250 and p < 254 then return p - 250, "pack" end
  end
  L.owner = owner

  function L.takes(fx, p)
    if fx == state.mod2 then return p < 8 end
    if p < 8 then return true end
    local k, f = owner(p)
    if not k then return false end
    if f == "pack" then return true end
    if type(f) == "string" then return f == "s1" or f == "x0" or f == "x1" or f == "x2" or f == "x3" end
    return (f >= 3 and f <= 9) or f == 11 or f == 12 or f == 13 or f == 15 or (f >= 16 and f <= 31)
  end
  local FNAME = { [3] = "Rate", [4] = "Rate (beats)", [5] = "Phase", [6] = "Smooth", [7] = "Attack", [8] = "Release", [9] = "Gain", [11] = "Steps",
    [15] = "Threshold", s1 = "Position", x0 = "Shape", x1 = "Steps", x2 = "Jitter", x3 = "Offset" }
  function L.own_name(track, fx, p)
    if fx == state.mod2 then return "Macro " .. (p + 9) end
    if p < 8 then return "Macro " .. (p + 1) end
    local k, f = owner(p)
    if not k then return "?" end
    local typ = math.floor(r.TrackFX_GetParam(track, fx, mp(k, 0)) + 0.5)
    local n = (f == 13 or f == "pack") and typ == 1 and "Depth" or typ == 8 and (f == 19 and "A" or f == 20 and "B") or typ == 5 and f == 22 and "Glide"
      or typ == 7 and (f == "x1" and "Hold" or f == "x2" and "Spread" or f == "x3" and "Vel") or FNAME[f]
    if not n then n = select(2, r.TrackFX_GetParamName(track, fx, p, "")):gsub("^%-?Mod %d ", "") end
    return "Mod " .. (k + 1) .. ": " .. n
  end

  function L.warp(track, fx, p)
    if fx ~= state.mod then return nil end
    local _, f = owner(p)
    if f == 3 then
      return { fwd = function(n) return math.max(0, math.min(1, H.pos_of_hz(0.01 + n * 19.99))) end,
        inv = function(x) return (math.max(0.01, math.min(20, H.hz_of(x))) - 0.01) / 19.99 end,
        txt = function(n) local hz = 0.01 + n * 19.99; return (hz < 1 and "%.3f Hz" or hz < 10 and "%.2f Hz" or "%.1f Hz"):format(hz) end }
    elseif f == 4 then
      local B = H.BEATS
      local function near(n)
        local b, bi, bd = 0.0625 + n * 15.9375, 1, 1e9
        for i, v in ipairs(B) do local d = b > v and b / v or v / b; if d < bd then bi, bd = i, d end end
        return bi
      end
      return { fwd = function(n) return (near(n) - 1) / (#B - 1) end, inv = function(x) return (B[math.floor(x * (#B - 1) + 0.5) + 1] - 0.0625) / 15.9375 end,
        txt = function(n) return H.beats_label(B[near(n)]) end }
    end
  end

  function L.top(track, fx, p)
    local _, f = owner(p)
    if fx == state.mod and f == 3 then return function(b) return math.min(1, ((0.01 + b * 19.99) * 4 - 0.01) / 19.99) end end
    if fx == state.mod and f == 4 then return function(b) return (math.max(0.125, (0.0625 + b * 15.9375) / 4) - 0.0625) / 15.9375 end end
    return function(b) return b > 0.99 and 0 or 1 end
  end



  local U = 1030301
  L.PTOP = U * 101 * 4 * 48 * 48 - 1
  function L.tget(track, fx, k)
    local v = math.floor(r.TrackFX_GetParam(track, fx, 250 + k) + 0.5)
    local t = { lo = v % U }
    local h = v // U
    local s = h % 101; h = h // 101
    t.sw = s > 50 and 50 - s or s
    t.marks = math.floor(h % 4); h = h // 4
    t.dl, t.fd = h % 48, h // 48
    return t
  end
  function L.tpack(t) return t.lo + U * ((t.sw < 0 and 50 - t.sw or t.sw) + 101 * (t.marks + 4 * (t.dl + 48 * t.fd))) end
  function L.tset(track, fx, k, t) r.TrackFX_SetParam(track, fx, 250 + k, L.tpack(t)) end
  function L.ms(n) return n < 1 and 0 or 10 * 500 ^ ((n - 1) / 46) end
  function L.ms_text(n) local m = L.ms(n); return m == 0 and "Off" or m < 995 and ("%d ms"):format(math.floor(m + 0.5)) or ("%.2f s"):format(m / 1000) end

  function L.depth_out(track, fx, k)
    local t = L.tget(track, fx, k)
    if t.marks % 2 == 0 then
      r.TrackFX_SetParam(track, fx, mp(k, 13), (t.lo % 101) / 100)
      t.marks = t.marks + 1; L.tset(track, fx, k, t)
    end
    return mp(k, 13)
  end


  function L.kind_changed(track, fx, k, was, typ)
    for p = 17, 253 do
      if owner(p) == k and cfg(track, fx, "param." .. p .. ".plink.active") == "1" then
        local ef, ep, cv = L.raw(track, fx, p)
        H.unlink(track, { fx = ef, p = ep, hf = fx, hp = p, cv = cv }, L.own_name(track, fx, p))
      end
    end
    local t = L.tget(track, fx, k)
    if t.marks % 2 == 1 then
      local d = math.floor(math.max(0, math.min(1, (r.TrackFX_GetParam(track, fx, mp(k, 13))))) * 100 + 0.5)
      t.lo = t.lo - t.lo % 101 + d
      r.TrackFX_SetParam(track, fx, mp(k, 13), 0.7)
    end
    t.marks = 0
    if typ ~= 1 then t.dl, t.fd = 0, 0 end
    if not ((was == 1 or was == 3) and (typ == 1 or typ == 3)) then t.sw = 0 end
    L.tset(track, fx, k, t)
  end



  local function node(track, fx, p)
    if fx == state.mod2 then return p < 8 and "m" .. (p + 9) or nil end
    if fx ~= state.mod then return nil end
    if p < 8 then return "m" .. (p + 1) end
    if p < 12 then return "k" .. (p - 8) end
    local k = owner(p)
    return k and "k" .. k
  end
  function L.circle(track, sfx, sp, fx, p)
    local from, to = node(track, sfx, sp), node(track, fx, p)
    if not from or not to then return false end
    if from == to then return true end
    local out = {}
    local function edge(a, b) if a and b then out[a] = out[a] or {}; out[a][#out[a] + 1] = b end end
    for _, f in ipairs({ state.mod or -1, state.mod2 or -1 }) do
      if f >= 0 then
        for q = 0, f == state.mod2 and 7 or 253 do
          if cfg(track, f, "param." .. q .. ".plink.active") == "1" then
            local ef, ep = L.raw(track, f, q)
            if ef and ep then edge(node(track, ef, ep), node(track, f, q)) end
          end
        end
      end
    end
    for k = 0, 3 do
      if state.mod and math.floor(r.TrackFX_GetParam(track, state.mod, mp(k, 0)) + 0.5) == 8 then
        for f = 16, 17 do
          local n = math.floor(r.TrackFX_GetParam(track, state.mod, mp(k, f)) * 12 + 0.5)
          if n >= 1 then edge(n <= 4 and "k" .. (n - 1) or "m" .. (n - 4), "k" .. k) end
        end
      end
    end
    local seen, todo = {}, { to }
    while #todo > 0 do
      local a = table.remove(todo)
      if a == from then return true end
      if not seen[a] then seen[a] = true; for _, b in ipairs(out[a] or {}) do todo[#todo + 1] = b end end
    end
    return false
  end
  function L.refuse() tip("Not linked: it would go round in a circle") end


  local function bend(x, c) x = math.max(0, math.min(1, x)); return c >= 0 and 1 - (1 - x) ^ (1 + 4 * c) or x ^ (1 - 4 * c) end
  local function pack(q)
    return 1 + math.floor(math.max(0, math.min(1, q.x)) * 3840 + 0.5) + 3841 * (math.floor(math.max(0, math.min(1, q.y)) * 1000 + 0.5)
      + 1001 * (math.floor(math.max(-1, math.min(1, q.c or 0)) * 100 + 0.5) + 100))
  end
  function L.points(track, cv)
    local t = {}
    for i = 0, 7 do
      local v = math.floor(r.TrackFX_GetParam(track, cv.fx, 32 + 8 * cv.slot + i) + 0.5)
      if v >= 1 then
        local w = v - 1
        t[#t + 1] = { x = (w % 3841) / 3840, y = (w // 3841 % 1001) / 1000, c = (w // 3841 // 1001 - 100) / 100 }
      end
    end
    return t
  end
  function L.write(track, cv, pts)
    for i = 0, 7 do r.TrackFX_SetParam(track, cv.fx, 32 + 8 * cv.slot + i, pts[i + 1] and pack(pts[i + 1]) or 0) end
  end
  function L.value(pts, p)
    local out = p
    for i, q in ipairs(pts) do
      if i == 1 then out = q.y; if p <= q.x then return out end
      else
        local a = pts[i - 1]
        if p <= q.x then return a.y + (q.y - a.y) * bend(q.x > a.x and (p - a.x) / (q.x - a.x) or 1, q.c) end
        out = q.y
      end
    end
    return out
  end
  L.SHAPES = {
    { "Line", { { x = 0, y = 0, c = 0 }, { x = 1, y = 1, c = 0 } } },
    { "Late", { { x = 0, y = 0, c = 0 }, { x = 1, y = 1, c = -0.5 } } },
    { "Early", { { x = 0, y = 0, c = 0 }, { x = 1, y = 1, c = 0.5 } } },
    { "S", { { x = 0, y = 0, c = 0 }, { x = 0.5, y = 0.5, c = -0.4 }, { x = 1, y = 1, c = 0.4 } } },
    { "Hill", { { x = 0, y = 0, c = 0 }, { x = 0.5, y = 1, c = 0 }, { x = 1, y = 0, c = 0 } } },
    { "2nd half", { { x = 0, y = 0, c = 0 }, { x = 0.5, y = 0, c = 0 }, { x = 1, y = 1, c = 0 } } },
    { "4 steps", { { x = 0, y = 0, c = 0 }, { x = 0.25, y = 0, c = 0 }, { x = 0.25, y = 0.333, c = 0 }, { x = 0.5, y = 0.333, c = 0 },
      { x = 0.5, y = 0.667, c = 0 }, { x = 0.75, y = 0.667, c = 0 }, { x = 0.75, y = 1, c = 0 }, { x = 1, y = 1, c = 0 } } },
  }
  local function copy(pts) local t = {} for i, q in ipairs(pts) do t[i] = { x = q.x, y = q.y, c = q.c } end return t end
  function L.curve_can(s) return s.hf < TOP_LEVEL and s.fx ~= nil end

  function L.curve_add(track, hf, hp, pts)
    local ef, ep, cv = L.raw(track, hf, hp)
    if not ef or cv or hf >= TOP_LEVEL then return cv end
    local ok, err = H.install("tobo_rack_curves.jsfx")
    if not ok then r.ShowConsoleMsg("Tobo FX Rack: " .. err .. "\n"); return end
    local hg, eg = r.TrackFX_GetFXGUID(track, hf), r.TrackFX_GetFXGUID(track, ef)
    r.Undo_BeginBlock2(0); r.PreventUIRefresh(1)
    local cf = L.find_cv(track)
    if not cf then

      local pos = 0
      for i = 0, r.TrackFX_GetCount(track) - 1 do
        if H.is_mod_fx(track, i) or state.is_m2(track, i) or state.xl.is_recv(track, i) then pos = i + 1 end
      end
      cf = r.TrackFX_AddByName(track, CV_NAME, false, -1000 - pos)
      if cf >= 0 then r.TrackFX_Show(track, cf, 2) end
      hf, ef = L.fx_of(track, hg), L.fx_of(track, eg)
    end
    local slot
    if cf >= 0 then
      for i = 0, 15 do if cfg(track, cf, "param." .. (16 + i) .. ".plink.active") ~= "1" then slot = i; break end end
    end
    if slot and hf and ef then
      cv = { fx = cf, slot = slot }
      L.write(track, cv, pts or L.SHAPES[2][2])
      local pre = "param." .. (16 + slot) .. "."
      setc(track, cf, pre .. "mod.baseline", 0)
      for _, kv in ipairs({ { "mod.active", 1 }, { "plink.active", 1 }, { "plink.effect", ef }, { "plink.param", ep }, { "plink.scale", 1 }, { "plink.offset", 0 } }) do
        setc(track, cf, pre .. kv[1], kv[2])
      end
      setc(track, hf, "param." .. hp .. ".plink.effect", cf); setc(track, hf, "param." .. hp .. ".plink.param", slot)
    else tip(cf >= 0 and "All 16 curves of this track are in use" or "The curves' JSFX could not be added") end
    r.PreventUIRefresh(-1)
    r.Undo_EndBlock2(0, "Tobo FX Rack: curve on a link", -1)
    H.fresh()
    return cv
  end

  function L.forget(track, hf, hp, back)
    local ef, ep, cv = L.raw(track, hf, hp)
    if not cv then return end
    if back and ef then setc(track, hf, "param." .. hp .. ".plink.effect", ef); setc(track, hf, "param." .. hp .. ".plink.param", ep) end
    for fx = 0, r.TrackFX_GetCount(track) - 1 do
      for p = 0, r.TrackFX_GetNumParams(track, fx) - 1 do
        local pre = "param." .. p .. "."
        if (fx ~= hf or p ~= hp) and cfg(track, fx, pre .. "plink.active") == "1" and tonumber(cfg(track, fx, pre .. "plink.effect")) == cv.fx
          and tonumber(cfg(track, fx, pre .. "plink.param")) == cv.slot then return end
      end
    end
    local pre = "param." .. (16 + cv.slot) .. "."
    setc(track, cv.fx, pre .. "plink.active", 0); setc(track, cv.fx, pre .. "mod.active", 0)
    r.TrackFX_SetParam(track, cv.fx, 16 + cv.slot, 0)
    L.write(track, cv, {})
  end
  function L.curve_remove(track, hf, hp)
    r.Undo_BeginBlock2(0)
    L.forget(track, hf, hp, true)
    r.Undo_EndBlock2(0, "Tobo FX Rack: curve taken off a link", -1)
    H.fresh()
  end



  local cd
  FXRACK_LET[#FXRACK_LET + 1] = function() cd = nil end
  function L.edit(track, cv, X0, Y0, X1, Y1, m)
    local key = cv.fx .. ":" .. cv.slot
    if cd and cd.key ~= key then cd = nil end
    local pts = cd and cd.pts or L.points(track, cv)
    if #pts < 2 then pts = copy(L.SHAPES[1][2]) end
    local function PX(x) return X0 + x * (X1 - X0) end
    local function PY(y) return Y0 + y * (Y1 - Y0) end
    local hs = {}
    for i, q in ipairs(pts) do hs[#hs + 1] = { i = i, X = PX(q.x), Y = PY(q.y) } end
    for i = 2, #pts do
      local a, q = pts[i - 1], pts[i]
      if (PX(q.x) - PX(a.x) >= u(10) and math.abs(q.y - a.y) >= 0.05) or (cd and cd.curve and cd.i == i) then
        hs[#hs + 1] = { i = i, curve = true, X = PX((a.x + q.x) / 2), Y = PY(a.y + (q.y - a.y) * bend(0.5, q.c)) }
      end
    end
    local hover, hd
    for j, h in ipairs(hs) do
      local d2 = (m.x - h.X) ^ 2 + (m.y - h.Y) ^ 2
      if d2 <= u(6) ^ 2 and (not hover or (not h.curve and hs[hover].curve) or (h.curve == hs[hover].curve and d2 < hd)) then hover, hd = j, d2 end
    end
    local inside = m.x >= X0 - u(4) and m.x <= X1 + u(4) and m.y >= Y1 - u(4) and m.y <= Y0 + u(4)
    local function at(x, y) return math.max(0, math.min(1, (x - X0) / (X1 - X0))), math.max(0, math.min(1, (Y0 - y) / (Y0 - Y1))) end
    local function save(what) r.Undo_BeginBlock2(0); L.write(track, cv, pts); r.Undo_EndBlock2(0, "Tobo FX Rack: link curve" .. what, -1) end
    if m.rpressed and hover and not hs[hover].curve and hs[hover].i > 1 and hs[hover].i < #pts then
      table.remove(pts, hs[hover].i); save(" point removed"); hover = nil
      return L.edit(track, cv, X0, Y0, X1, Y1, { x = m.x, y = m.y })
    end
    if m.pressed and not cd and (hover or inside) then
      if hover then local h = hs[hover]; cd = { key = key, i = h.i, curve = h.curve, pts = pts, offx = h.X - m.x, offy = h.Y - m.y }
      elseif #pts < 8 then
        local x, y = at(m.x, m.y); x = math.max(0.001, math.min(0.999, x))
        local j = 1
        for i = 1, #pts - 1 do if pts[i].x <= x then j = i end end
        table.insert(pts, j + 1, { x = x, y = y, c = 0 })
        cd = { key = key, i = j + 1, pts = pts, offx = 0, offy = 0, moved = true }
      end
    end
    if cd then
      local q, i = pts[cd.i], cd.i
      if m.down then
        local x, y = at(m.x + cd.offx, m.y + cd.offy)
        if cd.curve then
          local a = pts[i - 1]
          if math.abs(q.y - a.y) >= 0.05 then
            local v = math.max(0.03125, math.min(0.96875, (y - a.y) / (q.y - a.y)))
            local c = v >= 0.5 and (math.log(1 - v) / math.log(0.5) - 1) / 4 or (1 - math.log(v) / math.log(0.5)) / 4
            c = math.floor(math.max(-1, math.min(1, c)) * 100 + 0.5) / 100
            if c ~= q.c then q.c = c; cd.moved = true end
          end
        else
          if i == 1 then x = 0 elseif i == #pts then x = 1 else x = math.max(pts[i - 1].x, math.min(pts[i + 1].x, x)) end
          if x ~= q.x or y ~= q.y then q.x, q.y = x, y; cd.moved = true end
        end
        if cd.moved then L.write(track, cv, pts) end
      else
        if cd.moved then save(cd.curve and " bent" or "") end
        cd = nil
      end
    end
    L.handles = hs
    return pts, hs, hover
  end
  L.editing = function() return cd ~= nil end
  function L.curve_box(pdl, track, cv, w, h, src)
    local ctx = H.ctx()
    local x, y = r.ImGui_GetCursorScreenPos(ctx)
    r.ImGui_InvisibleButton(ctx, "curve", w, h, r.ImGui_ButtonFlags_MouseButtonLeft() | r.ImGui_ButtonFlags_MouseButtonRight())
    local hov = r.ImGui_IsItemHovered(ctx)
    local ln, pad = H.LNp(), u(5)
    r.ImGui_DrawList_AddRectFilled(pdl, x, y, x + w, y + h, H.col(H.INK), u(4))
    r.ImGui_DrawList_AddRectFilled(pdl, x + ln, y + ln, x + w - ln, y + h - ln, H.col(H.WHITE), u(4) - ln)
    local X0, X1, Y0, Y1 = x + pad, x + w - pad, y + h - pad, y + pad
    for j = 1, 3 do
      local X = math.floor(X0 + j / 4 * (X1 - X0)) + 0.5
      r.ImGui_DrawList_AddLine(pdl, X, y + ln + 1, X, y + h - ln - 1, H.col(H.PALE), ln)
      local Y = math.floor(Y0 + j / 4 * (Y1 - Y0)) + 0.5
      r.ImGui_DrawList_AddLine(pdl, x + ln + 1, Y, x + w - ln - 1, Y, H.col(H.PALE), ln)
    end
    local mx, my = r.ImGui_GetMousePos(ctx)
    local m = L.tapm or { x = mx, y = my, pressed = hov and r.ImGui_IsMouseClicked(ctx, 0), down = r.ImGui_IsMouseDown(ctx, 0), rpressed = hov and r.ImGui_IsMouseClicked(ctx, 1) }
    if L.tapm and not L.tapm.keep then L.tapm = nil end
    L.box = { X0, Y0, X1, Y1 }
    local pts, hs, hover = L.edit(track, cv, X0, Y0, X1, Y1, m)
    local a, n = {}, math.max(16, math.floor(X1 - X0))
    for i = 0, n do local t = i / n; a[#a + 1] = X0 + t * (X1 - X0); a[#a + 1] = Y0 + L.value(pts, t) * (Y1 - Y0) end
    H.curve(pdl, a, H.col(H.INK), 1.5 * ln)
    if src then
      local v = math.max(0, math.min(1, src))
      r.ImGui_DrawList_AddCircleFilled(pdl, X0 + v * (X1 - X0), Y0 + L.value(pts, v) * (Y1 - Y0), 3.3 * H.Z(), H.col(H.ORANGE), 0)
    end
    for j, q in ipairs(hs) do
      local rad = (q.curve and 2.4 or 3.3) * H.Z()
      r.ImGui_DrawList_AddCircleFilled(pdl, q.X, q.Y, rad, H.col(H.INK), 0)
      r.ImGui_DrawList_AddCircleFilled(pdl, q.X, q.Y, rad - ln, H.col(hover == j and H.ORANGE or H.WHITE), 0)
    end
  end


  local function pill(pdl, id, label, w, on, fill)
    local c = H.pill(pdl, id, label, w, on, fill)
    if L.tap == id then L.tap = nil; c = true end
    return c
  end
  L.pill = pill
  function L.bar(pdl, id, v, w, label)
    local c, n, d = H.bar(pdl, id, v, w, label)
    if L.tapbar and L.tapbar[1] == id then c, n, d = true, L.tapbar[2], true; L.tapbar = nil end
    return c, n, d
  end
  local function title(pdl, s)
    local ctx = H.ctx()
    local wx, wy = r.ImGui_GetWindowPos(ctx)
    local ww = r.ImGui_GetWindowWidth(ctx)
    L.pop_rect = { wx, wy, ww, r.ImGui_GetWindowHeight(ctx) }
    r.ImGui_DrawList_AddRectFilled(pdl, wx, wy, wx + ww, wy + u(16), H.col(H.INK), u(4), r.ImGui_DrawFlags_RoundCornersTop())
    local _, th = r.ImGui_CalcTextSize(ctx, s)
    r.ImGui_DrawList_AddText(pdl, wx + u(8), wy + (u(16) - th) // 2, H.col(H.WHITE), s)
    r.ImGui_SetCursorPosY(ctx, u(16) + u(8))
  end
  L.title = title
  local function same(gap) r.ImGui_SameLine(H.ctx(), 0, u(gap or 4)) end
  local function fit(s, w)
    local ctx = H.ctx()
    if (r.ImGui_CalcTextSize(ctx, s)) <= w then return s end
    while #s > 1 and (r.ImGui_CalcTextSize(ctx, s .. "..")) > w do s = s:sub(1, (utf8.offset(s, -1) or #s) - 1) end
    return s .. ".."
  end
  L.fit = fit

  function L.testpos() local q = H.TEST and H.TEST.pop; if q then r.ImGui_SetNextWindowPos(H.ctx(), q[1], q[2], r.ImGui_Cond_Always()) end end
  local function dev_name(track, fx)
    for _, d in ipairs(state.devs or {}) do if d.fx == fx and d.name and track == state.track then return d.name end end
    local _, n = r.TrackFX_GetFXName(track, fx, "")
    return (n:gsub("^%w+: ", ""):gsub(" %(.-%)$", ""))
  end
  function L.target_name(track, fx, p)
    if track == state.track and (fx == state.mod or fx == state.mod2) then return L.own_name(track, fx, p) end
    return dev_name(track, fx) .. ": " .. H.clean_name(select(2, r.TrackFX_GetParamName(track, fx, p, "")))
  end



  function L.gather(track)
    local out = {}
    for fx = 0, r.TrackFX_GetCount(track) - 1 do
      if not L.is_cv(track, fx) then
        for p = 0, r.TrackFX_GetNumParams(track, fx) - 1 do
          if cfg(track, fx, "param." .. p .. ".plink.active") == "1" then
            local ef, ep, cv = L.raw(track, fx, p)
            if ef and ep and ef >= 0 then
              local rank = ef == state.mod and ep or ef == state.mod2 and 7.5 + ep / 100 or 100 + ef
              out[#out + 1] = { tr = track, hf = fx, hp = p, g = r.TrackFX_GetFXGUID(track, fx), src = H.src_name(track, { fx = ef, p = ep }), name = L.target_name(track, fx, p),
                s = { fx = ef, p = ep, hf = fx, hp = p, cv = cv }, rank = rank }
            end
          end
        end
      end
    end
    table.sort(out, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end if a.hf ~= b.hf then return a.hf < b.hf end return a.hp < b.hp end)
    for _, e in ipairs(state.xl.list(track)) do
      if e.tr then
        local _, tn = r.GetTrackName(e.tr)
        out[#out + 1] = { tr = e.tr, hf = e.hf, hp = e.hp, g = r.TrackFX_GetFXGUID(e.tr, e.hf), src = e.src, name = tn .. ": " .. L.target_name(e.tr, e.hf, e.hp), other = true, s = e.s }
      end
    end
    return out
  end
  local lst
  FXRACK_LET[#FXRACK_LET + 1] = function(moved) if moved then lst = nil elseif lst then lst.rows = nil end end
  function L.list_open(X, Y) lst = { X = X, Y = Y } end
  L.list_shown = function() return lst and lst.rows end
  function L.list_popup(track)
    if not lst then return end
    local ctx = H.ctx()
    if not lst.shown then r.ImGui_OpenPopup(ctx, "links"); lst.shown = true end
    if lst.X then r.ImGui_SetNextWindowPos(ctx, lst.X, lst.Y, r.ImGui_Cond_Appearing()) end
    H.popup_style(true); L.testpos()
    if r.ImGui_BeginPopup(ctx, "links") then
      r.ImGui_PushFont(ctx, H.font(), H.size())
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      local cnt = r.GetProjectStateChangeCount(0)
      if not lst.rows or (cnt ~= lst.cnt and r.time_precise() - lst.t > 0.5 and not r.ImGui_IsAnyItemActive(ctx)) then
        lst.rows, lst.cnt, lst.t = L.gather(track), cnt, r.time_precise()
      end
      title(pdl, ("Links (%d)"):format(#lst.rows))
      local W1, W2, WB = u(74), u(190), u(70)
      if #lst.rows == 0 then H.row_text(pdl, "Drag a + from MACRO or MOD onto a knob", H.INK) end
      if #lst.rows > 0 then
        H.row_text(pdl, "", H.INK, u(26)); same(); H.row_text(pdl, "From", H.INK, W1); same(); H.row_text(pdl, "To", H.INK, W2); same()
        H.row_text(pdl, "at 0 %", H.INK, WB); same(); H.row_text(pdl, "at the top", H.INK, WB)
      end
      local scroll = #lst.rows > 14
      if scroll then r.ImGui_BeginChild(ctx, "linkrows", u(26) + W1 + W2 + 2 * WB + u(44) + u(14) + 7 * u(4) + u(8), 14 * u(18)) ; pdl = r.ImGui_GetWindowDrawList(ctx) end
      local act
      for i, e in ipairs(lst.rows) do
        r.ImGui_PushID(ctx, i)
        local tr = e.tr
        local sc, bi, off = L.get(tr, e.hf, e.hp)
        if pill(pdl, "on" .. i, off and "Off" or "On", u(26), not off, H.BLUE) then L.set_on(tr, e.s, off, e.name); lst.cnt = nil end
        same(); H.row_text(pdl, fit(e.src, W1), off and 0x5f7585 or H.INK, W1)
        same(); H.row_text(pdl, fit(e.name, W2), off and 0x5f7585 or H.INK, W2)
        local b = e.b or H.base_get(tr, e.hf, e.hp) or 0
        local lo, hi = bi and b - sc / 2 or b, bi and b + sc / 2 or b + sc
        lo, hi = math.max(0, math.min(1, lo)), math.max(0, math.min(1, hi))
        local wp = tr == track and L.warp(track, e.hf, e.hp)
        local function f(x) return wp and wp.fwd(x) or x end
        same(); local c1, n1, d1 = L.bar(pdl, "lo" .. i, f(lo), WB, wp and wp.txt(lo))
        same(); local c2, n2, d2 = L.bar(pdl, "hi" .. i, f(hi), WB, wp and wp.txt(hi))
        if c1 then lo = wp and wp.inv(n1) or n1 end
        if c2 then hi = wp and wp.inv(n2) or n2 end
        if c1 or c2 then H.set_range(tr, e.s, lo, hi) end
        if d1 or d2 then r.Undo_BeginBlock2(0); H.set_range(tr, e.s, lo, hi); r.Undo_EndBlock2(0, "Tobo FX Rack: range " .. e.name, -1); H.fresh() end
        same()
        if e.other or not L.curve_can(e.s) then H.row_text(pdl, "", H.INK, u(44))
        elseif pill(pdl, "cv" .. i, "Curve", u(44), e.s.cv ~= nil, H.BLUE) then act = { "curve", e } end
        same()
        if pill(pdl, "x" .. i, "x", u(14), false, H.INK) then act = { "unlink", e } end
        r.ImGui_PopID(ctx)
      end
      if scroll then r.ImGui_EndChild(ctx) end
      r.ImGui_PopFont(ctx)
      if act and act[1] == "unlink" then
        H.unlink(act[2].tr, act[2].s, act[2].name); lst.rows = nil; H.fresh()
      elseif act then
        H.open_link(act[2].g, act[2].hp, act[2].name, true)
        r.ImGui_CloseCurrentPopup(ctx)
      end
      r.ImGui_EndPopup(ctx)
    else lst = nil end
    H.popup_style(false)
  end


  local wt
  FXRACK_LET[#FXRACK_LET + 1] = function(moved) if moved then wt = nil end end
  function L.with_open(track, fx, p, name)
    wt = { guid = r.TrackFX_GetFXGUID(track, fx), p = p, name = name or "?" }
  end
  L.with_shown = function() return wt end
  local KINDS = { 1, 2, 3, 4, 5, 6, 7, 8 }
  function L.free_mod(track)
    if not state.mod then return 0 end
    for k = 0, 3 do if math.floor(r.TrackFX_GetParam(track, state.mod, mp(k, 0)) + 0.5) == 0 then return k end end
  end

  function L.with(track, t, src, kind)
    r.Undo_BeginBlock2(0)
    if kind then H.set_type(track, src - 8, kind) end
    local fx = L.fx_of(track, t.guid)
    local ok = fx and H.link_param(track, src, fx, t.p, t.name)
    if ok and src >= 8 and src < 12 then H.select_mod(src - 8) end
    r.Undo_EndBlock2(0, "Tobo FX Rack: " .. (kind and "new " .. H.kind_name(kind) or "link") .. " -> " .. t.name, -1)
    H.fresh()
    return ok
  end
  function L.with_popup(track)
    if not wt then return end
    local ctx = H.ctx()
    if not wt.shown then r.ImGui_OpenPopup(ctx, "modwith"); wt.shown = true end
    H.popup_style(true); L.testpos()
    if r.ImGui_BeginPopup(ctx, "modwith") then
      r.ImGui_PushFont(ctx, H.font(), H.size())
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      title(pdl, "Link  " .. wt.name .. "  to")
      local w, pick = u(58), nil
      H.row_text(pdl, "Macros", H.INK)
      local nm = H.n_macros(track)
      for i = 1, nm do
        if (i - 1) % 4 > 0 then same() end
        if pill(pdl, "wm" .. i, fit(H.macro_name(i), w - u(6)), w, false, H.BLUE) then pick = { i <= 8 and i - 1 or 16 + i - 9 } end
      end
      local any
      for k = 0, 3 do
        local ty = state.mod and math.floor(r.TrackFX_GetParam(track, state.mod, mp(k, 0)) + 0.5) or 0
        if ty >= 1 then
          if not any then H.row_text(pdl, "Modulators", H.INK) else same() end
          any = true
          if pill(pdl, "wk" .. k, (k + 1) .. " " .. H.kind_name(ty), w, false, H.BLUE) then pick = { 8 + k } end
        end
      end
      local free = L.free_mod(track)
      H.row_text(pdl, free and "New modulator" or "New modulator: all 4 are in use", H.INK)
      if free then
        for i, ty in ipairs(KINDS) do
          if (i - 1) % 4 > 0 then same() end
          if pill(pdl, "wn" .. ty, H.kind_name(ty), w, false, H.BLUE) then pick = { 8 + free, ty } end
        end
      end
      r.ImGui_PopFont(ctx)
      if pick then
        local t = wt
        r.ImGui_CloseCurrentPopup(ctx); r.ImGui_EndPopup(ctx); H.popup_style(false)
        wt = nil
        L.with(track, t, pick[1], pick[2])
        return
      end
      r.ImGui_EndPopup(ctx)
    else wt = nil end
    H.popup_style(false)
  end



  local function before_inst(track)
    local ins = r.TrackFX_GetInstrument(track)
    if ins < 0 then return nil end
    for _, d in ipairs(state.devs) do
      if not d.parent and d.fx == ins then return math.min(d.fx, d.an_pre or d.fx, d.guard_pre or d.fx, d.xsel or d.fx) end
    end
    return ins
  end
  local function par(track, i) return (tonumber(cfg(track, i, "parallel") or "0") or 0) > 0 end

  function L.after(track)
    if not state.mod then return false end
    for _, d in ipairs(state.devs or {}) do if not d.parent and d.fx < state.mod then return true end end
    return false
  end
  function L.hear(track, after)
    if not state.mod then tip("There are no modulators on this track yet"); return false end
    if after then
      local at = before_inst(track)
      if not at then tip("There is no instrument on this track"); return false end
      while at > 0 and par(track, at) do at = at - 1 end
      local move = {}
      for _, f in ipairs({ state.mod, state.mod2 or -1, L.find_cv(track) or -1 }) do if f >= 0 then move[#move + 1] = r.TrackFX_GetFXGUID(track, f) end end
      local tg = r.TrackFX_GetFXGUID(track, at)
      r.Undo_BeginBlock2(0)
      for _, g in ipairs(move) do
        local f, t = L.fx_of(track, g), L.fx_of(track, tg)
        if f < t - 1 then r.TrackFX_CopyToTrack(track, f, track, t - 1, true) end
      end
      r.Undo_EndBlock2(0, "Tobo FX Rack: modulators hear the notes after the note FX", -1)
      tip("The modulators hear the notes after the note FX")
    else
      r.Undo_BeginBlock2(0)
      local move = {}
      for _, f in ipairs({ L.find_cv(track) or -1, state.mod2 or -1, state.mod }) do if f >= 0 then move[#move + 1] = r.TrackFX_GetFXGUID(track, f) end end
      for _, g in ipairs(move) do local f = L.fx_of(track, g); if f > 0 then r.TrackFX_CopyToTrack(track, f, track, 0, true) end end
      r.Undo_EndBlock2(0, "Tobo FX Rack: modulators hear the track's own notes", -1)
      tip("The modulators hear the track's own notes")
    end
    state.sig = ""
    return true
  end


  function L.header(track, x0, W)
    local x = x0 + W - 8
    local function button(w, label, on)
      x = x - w
      local bx, by = x, H.M + 2
      H.box(bx, by, w, 12, on and H.BLUE or H.WHITE)
      H.label_box(bx, by, w, 12, label, 3, on and H.WHITE or H.INK)
      x = x - 4
      if H.mouse.pressed and not H.busy() and H.hit_rect(bx, by, w, 12) then H.mouse.pressed = false; return true, H.ox() + u(bx), H.oy() + u(by + 14) end
    end
    local p, X, Y = button(30, "Links", false)
    if p then L.list_open(X, Y) end
    p, X, Y = button(34, "Preset", false)
    if p then H.preset_open(X, Y) end
    if button(38, "Note FX", L.after(track)) then L.hear(track, not L.after(track)) end
  end
  return L
end
