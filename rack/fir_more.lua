-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)









local r = reaper
return function(H, S)
  local M = {}
  M.reafir = true
  local W = 566
  M.KINDS = { { "ReaFir", "rfi", W } }
  function M.kind(name) if name:gsub("^VST: ", ""):find("^ReaFir") then return "rfi" end end
  function M.refuse() return false end
  function M.width(kind) if kind == "rfi" then return W end end
  function M.scope() return false end
  function M.an_kind(name) return M.kind(name) ~= nil end
  local GREY, GRID, BLUE, ORANGE = 0x56636f, 0xdfe5ea, 0x2f7fd6, 0xe0892f
  local ln, exp = math.log, math.exp
  local function rd(v) return math.floor(v + 0.5) end
  local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
  local P_, B_
  local function parts() if not P_ then for _, m in ipairs(S.mods) do if m.PARTS then P_ = m.PARTS end end end return P_ end
  local function b64() if not B_ then for _, m in ipairs(S.mods) do if m.b64 and m.unb64 then B_ = m end end end return B_ end
  local function z() return H.u(10000) / 10000 end
  local ST, G = {}, nil
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if G and (moved or not has[G.guid]) then G = nil end end
  M.ST = ST



  function M.parse(b)
    if #b < 72 then return end
    local id = ("<I4"):unpack(b)
    if id ~= 4764 and id ~= 4763 then return end
    local i, T = 5, nil
    if id == 4763 then
      T = {}; local n = 0
      while n < 4096 do
        local c = b:byte(i); if not c then return end; i = i + 1
        if c < 128 then
          if i + 4 * (c + 1) > #b then return end
          for _ = 0, c do n = n + 1; T[n], i = ("<f"):unpack(b, i) end
        else local v = T[n] or 1; for _ = 1, math.max(1, c - 128) do n = n + 1; T[n] = v end end
      end
    end
    if #b < i + 27 then return end
    local s = { pre = b:sub(1, i - 1), T = T, P = {} }
    s.lo, s.hi, s.fft, s.show, s.art, s.line, s.n, i = ("<ffI4ffI4I4"):unpack(b, i)
    if s.n > 2000 or #b - i + 1 ~= s.n * 8 + 40 then return end
    for k = 1, s.n do local f, d; f, d, i = ("<ff"):unpack(b, i); s.P[k] = { f, d } end
    s.mode, i = ("<I4"):unpack(b, i); s.rest = b:sub(i)
    return s
  end
  function M.pack(s)
    local t = { s.pre, ("<ffI4ffI4I4"):pack(s.lo, s.hi, s.fft, s.show, s.art, s.line, #s.P) }
    for _, p in ipairs(s.P) do t[#t + 1] = ("<ff"):pack(p[1], p[2]) end
    t[#t + 1] = ("<I4"):pack(clamp(rd(s.mode), 0, 4)); t[#t + 1] = s.rest
    return table.concat(t)
  end
  local function chunk(track, d) local ok, c = r.TrackFX_GetNamedConfigParm(track, d.fx, "vst_chunk"); return ok and c or "" end
  local function read(track, d, s)
    local c = chunk(track, d)
    if c ~= s.c then s.c = c; local q = M.parse(b64().unb64(c)); s.q, s.bad = q or s.q, not q end
    return s.q
  end

  local function change(track, d, f, what)
    local q = M.parse(b64().unb64(chunk(track, d))); if not q then return end
    f(q)
    if what then r.Undo_BeginBlock2(0) end
    r.TrackFX_SetNamedConfigParm(track, d.fx, "vst_chunk", b64().b64(M.pack(q)))
    if what then r.Undo_EndBlock2(0, "Tobo FX Rack: ReaFir " .. what, -1) end
    ST[d.guid].t = 0
  end


  local function line_fn(P, kind)
    local n = #P
    if n == 0 then return function() return 0 end end
    local X = {}; for k = 1, n do X[k] = kind == 0 and P[k][1] or ln(math.max(1, P[k][1])) end
    return function(f)
      local x = kind == 0 and f or ln(math.max(1, f))
      if x <= X[1] then return P[1][2] elseif x >= X[n] then return P[n][2] end
      local k = 1; while k < n - 1 and X[k + 1] <= x do k = k + 1 end
      local x1, x2, y1, y2 = X[k], X[k + 1], P[k][2], P[k + 1][2]
      if x2 - x1 < 1e-9 then return y2 end
      if kind == 0 then return y1 + (y2 - y1) * (x - x1) / (x2 - x1) end
      local m1 = k > 1 and (y2 - P[k - 1][2]) / (x2 - X[k - 1]) or 0
      local m2 = k + 2 <= n and (P[k + 2][2] - y1) / (X[k + 2] - x1) or 0
      local e = 0.25 * (x2 - x1); local a, b, t = 0, 1, 0.5
      for _ = 1, 18 do
        t = (a + b) / 2; local i = 1 - t
        if i * i * i * x1 + 3 * i * i * t * (x1 + e) + 3 * i * t * t * (x2 - e) + t * t * t * x2 < x then a = t else b = t end
      end
      local i = 1 - t
      return i * i * i * y1 + 3 * i * i * t * (y1 + m1 * e) + 3 * i * t * t * (y2 - m2 * e) + t * t * t * y2
    end
  end
  M.line_fn = line_fn
  local function sorted(P) table.sort(P, function(a, b) return a[1] < b[1] end); return P end

  function M.points_of(T, count)
    local P = {}
    for k = 0, count - 1 do
      local f = 30 * (18000 / 30) ^ (k / (count - 1)); local w = (18000 / 30) ^ (0.5 / (count - 1))
      local a, b, sum = math.max(1, rd(f / w * 4096 / 24000)), math.max(1, rd(f * w * 4096 / 24000)), 0
      for i = a, math.min(b, 4095) do sum = sum + T[i + 1] * T[i + 1] end
      P[#P + 1] = { f, clamp(10 * math.log(math.max(1e-15, sum / (math.min(b, 4095) - a + 1)), 10), -120, 24) }
    end
    return P
  end


  local function switch(track, d)
    local h = r.TrackFX_GetFloatingWindow(track, d.fx)
    if not h or not r.JS_Window_ListAllChild then return end
    local _, l = r.JS_Window_ListAllChild(h)
    for a in (l or ""):gmatch("[^,]+") do
      local w = r.JS_Window_HandleFromAddress(a)
      if w and r.JS_Window_GetLong(w, "ID") == 1030 then return w end
    end
  end
  local function pressed(w) return r.JS_WindowMessage_Send(w, "0x00F0", 0, 0, 0, 0) == 1 end

  local function learn(track, d, s)
    if s.learn == 1 then
      local w = switch(track, d)
      if w then if not pressed(w) then r.JS_WindowMessage_Send(w, "0x00F5", 0, 0, 0, 0) end; s.learn, s.since = 2, r.time_precise()
      elseif r.time_precise() - s.since > 2 then s.learn = nil; s.msg = { r.time_precise(), "its window's switch was not found" } end
    elseif s.learn == 2 or s.learn == 3 then
      local w = switch(track, d)
      if not w then s.learn = nil; s.msg = { r.time_precise(), "its window was closed: look whether it still learns" }; return end
      if s.learn == 2 and not pressed(w) then s.learn = nil; return end
      if s.learn == 3 then
        if pressed(w) then r.JS_WindowMessage_Send(w, "0x00F5", 0, 0, 0, 0) end
        if s.opened then r.TrackFX_Show(track, d.fx, 2) end

        if math.abs((r.TrackFX_GetParam(track, d.fx, 7)) - 1) < 0.001 then r.TrackFX_SetParam(track, d.fx, 7, 10 ^ (-3 / 20)) end
        s.learn = nil; r.Undo_OnStateChangeEx2(0, "Tobo FX Rack: ReaFir noise learned", 2, -1)
      end
    end
  end


  local AN = "tobo_rack_finespec.jsfx"
  local function spectrum(track, d)
    if not (d.an_pre or d.an_post) and not FXRACK_alone(track, d) then return end
    r.Undo_BeginBlock2(0)
    if d.an_pre or d.an_post then
      for _, i in ipairs({ d.an_post or -1, d.an_pre or -1 }) do if i >= 0 then r.TrackFX_Delete(track, i) end end
      r.Undo_EndBlock2(0, "Tobo FX Rack: ReaFir spectrum off", -1); return
    end
    local function par(i) local ok, v = r.TrackFX_GetNamedConfigParm(track, i, "parallel"); return ok and (tonumber(v) or 0) > 0 end
    if par(d.fx) or d.fx + 1 < r.TrackFX_GetCount(track) and par(d.fx + 1) or not H.install(AN) then r.Undo_EndBlock2(0, "Tobo FX Rack: ReaFir spectrum (not here)", -1); return end
    for _, at in ipairs({ d.fx, d.fx + 2 }) do local i = r.TrackFX_AddByName(track, "JS:fx_rack_dock/" .. AN, false, -1000 - at); if i >= 0 then r.TrackFX_Show(track, i, 2) end end
    r.Undo_EndBlock2(0, "Tobo FX Rack: ReaFir spectrum on", -1)
  end


  local function press(x, y, w, h) if H.mouse.pressed and not G and not H.busy() and H.hit_rect(x, y, w, h) then H.mouse.pressed = false; return true end end
  local function btn(x, y, w, s, on) H.box(x, y, w, 12, on and H.ONC or H.WHITE); H.label_box(x, y, w, 12, s, 3, H.INK); return press(x, y, w, 12) end
  local function choose(x, y, w, id, text, items, v, pick)
    H.box(x, y, w, 12, H.WHITE); H.label_box(x, y, w - 8, 12, text, 3, H.INK)
    local ax, ay = parts().px(x + w - 8, y + 4.5)
    r.ImGui_DrawList_AddTriangleFilled(H.dl(), ax, ay, ax + H.u(5), ay, ax + H.u(2.5), ay + H.u(3), H.col(H.INK))
    if press(x, y, w, 12) then H.open_list("rfi" .. id, x, y, w, 12, w, items, v, pick) end
  end
  local MODE = { { 0, "EQ" }, { 1, "Gate" }, { 2, "Compressor" }, { 3, "Convolve L/R" }, { 4, "Subtract (noise)" } }
  local LINE, FFT = { { 0, "Straight" }, { 2, "Curved" } }, {}
  for i = 7, 15 do FFT[#FFT + 1] = { 1 << i, tostring(1 << i) } end

  local SAY = { [0] = "the line: how much louder or softer", "over the line is heard, under it is shut", "over the line is pressed down", "left and right multiplied, the line on top", "the line is taken off the sound" }


  function M.set_line(track, d, k)
    change(track, d, function(t) if t.line == 1 and t.T then t.P = M.points_of(t.T, 14) end; t.pre, t.line = ("<I4"):pack(4764), k end, "line: " .. (k == 2 and "curved" or "straight"))
  end
  M.change = change

  M.REST = { [0] = 0, -90, 0, 0, -90 }
  local KIN = { [0] = 1, 2, 3, 1, 2 }


  function M.set_mode(track, d, k)
    local s = ST[d.guid]; s.keep = s.keep or {}; if s.learn then return end
    local t = M.parse(b64().unb64(chunk(track, d))); if not t or t.mode == k then return end
    r.Undo_BeginBlock2(0)
    local a, b = KIN[clamp(t.mode, 0, 4)], KIN[k]
    if a ~= b then
      s.keep[a] = { t.pre, t.line, t.P, (r.TrackFX_GetParam(track, d.fx, 7)) }
      local o, v = s.keep[b], M.REST[k]
      if o then t.pre, t.line, t.P = o[1], o[2], o[3] else t.pre, t.line, t.P = ("<I4"):pack(4764), 2, { { 100, v }, { 1000, v }, { 8000, v } } end
      t.mode = k; r.TrackFX_SetNamedConfigParm(track, d.fx, "vst_chunk", b64().b64(M.pack(t))); r.TrackFX_SetParam(track, d.fx, 7, o and o[4] or 1)
    else t.mode = k; r.TrackFX_SetNamedConfigParm(track, d.fx, "vst_chunk", b64().b64(M.pack(t))) end
    r.Undo_EndBlock2(0, "Tobo FX Rack: ReaFir mode: " .. MODE[k + 1][2], -1); s.t = 0
  end
  function M.draw(track, d, x0)
    if H.list_open() then H.mouse.pressed = false; H.mouse.rpressed = false end
    local s = ST[d.guid]; if not s then s = { t = 0 }; ST[d.guid] = s end
    s.x0 = x0
    local now, y = r.time_precise(), H.M + 22
    if G and G.guid == d.guid and not H.mouse.down and not G.up then G.up = true end
    if not (G and G.guid == d.guid) and now - s.t > (s.learn and 0.2 or 0.1) then s.t = now; read(track, d, s) end
    learn(track, d, s)
    local q = s.q
    if not q or s.bad then H.cell(x0 + 8, y, W - 16, 126); H.text(x0 + W / 2, "its state is not one the rack knows: its own window (Knobs for the parameters)", 3, GREY, y + 62, "c"); return end
    local A = parts()

    local gx, gy, gw, gh = x0 + 30, y + 7, 306, 100
    H.cell(x0 + 8, y, 334, 126)
    A.rect(gx, gy, gx + gw, gy + gh, H.WHITE)
    local lo, hi = q.lo, q.hi; if hi - lo < 6 then lo, hi = -90, 24 end
    local function xof(f) return gx + gw * clamp(ln(math.max(f, 1) / 20) / ln(1000), 0, 1) end
    local function yof(v) return gy + gh * clamp((hi - v) / (hi - lo), 0, 1) end
    s.graph = { gx, gy, gw, gh, xof = xof, yof = yof }
    if d.an_pre or d.an_post then

      local ti = rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
      local pdc = tonumber((select(2, r.TrackFX_GetNamedConfigParm(track, d.fx, "pdc")))) or 0
      local dl, X0, X1, Y1 = H.dl(), 0, 0, 0; X0, Y1 = A.px(gx, gy + gh); X1 = A.px(gx + gw, gy)
      for k, e in ipairs({ { d.an_pre, 0xdbe3ea, pdc }, { d.an_post, 0xbcd6f2, 0 } }) do
        if e[1] then
          if rd((r.TrackFX_GetParam(track, e[1], 0))) ~= math.max(1024, q.fft) then r.TrackFX_SetParam(track, e[1], 0, math.max(1024, q.fft)) end
          if rd((r.TrackFX_GetParam(track, e[1], 1))) ~= e[3] then r.TrackFX_SetParam(track, e[1], 1, e[3]) end
          local key = "sp" .. k; local b = s[key]
          local function mine(o) local hb = r.gmem_read(o); return hb > 0 and now - hb < 1.5 and rd(r.gmem_read(o + 1)) == ti and rd(r.gmem_read(o + 2)) == e[1] end
          if b and not mine(b) then b = nil end
          if not b then for o = 32524400, 32524400 + 46 * 540, 540 do if mine(o) then b = o; break end end end
          s[key] = b
          if b then
            local V, pts, n = {}, {}, math.max(2, math.floor(X1 - X0 + 0.5)); for i = 0, 511 do V[i] = r.gmem_read(b + 8 + i) end
            s["v" .. k] = V
            local _, oy = A.px(0, 0); local c = H.col(e[2])
            for i = 0, n - 1 do
              local u_ = i / (n - 1) * 511; local a = math.min(510, math.floor(u_)); local v = V[a] + (V[a + 1] - V[a]) * (u_ - a)
              local Y = oy + yof(v) * z()
              if Y < Y1 - 0.5 then r.ImGui_DrawList_AddLine(dl, X0 + i + 0.5, Y, X0 + i + 0.5, Y1, c, 1) end
              if k == 2 then
                if Y < Y1 - 0.5 then pts[#pts + 1] = gx + i / z(); pts[#pts + 1] = yof(v) elseif #pts > 0 then if #pts > 3 then A.curve(pts, BLUE, 1.1 * H.LNp()) end; pts = {} end
              end
            end
            if #pts > 3 then A.curve(pts, BLUE, 1.1 * H.LNp()) end
          end
        end
      end
    end
    for v = math.ceil(lo / 24) * 24, hi, 24 do A.line(gx, yof(v), gx + gw, yof(v), v == 0 and 0xb8c2ca or GRID); H.text(gx - 3, ("%.0f"):format(v), 3, GREY, yof(v), "r") end
    for _, f in ipairs({ 100, 1000, 10000 }) do A.line(xof(f), gy, xof(f), gy + gh, GRID); H.text(xof(f), f < 1000 and "100" or ("%.0fk"):format(f / 1000), 3, GREY, gy + gh + 7, "c") end
    local off = 20 * math.log(math.max(1e-7, (r.TrackFX_GetParam(track, d.fx, 7))), 10)
    s.off = off
    local seg, precise = {}, q.line == 1
    if precise and q.T then
      for i = 0, 153 do
        local fa, fb = 20 * 1000 ^ (i / 153), 20 * 1000 ^ ((i + 1) / 153); local a, b, m = rd(fa * 4096 / 24000), rd(fb * 4096 / 24000), 0
        for k = a, clamp(b, a, 4095) do m = math.max(m, q.T[k + 1] or 0) end
        seg[#seg + 1] = gx + gw * i / 153; seg[#seg + 1] = yof(20 * math.log(math.max(1e-9, m), 10) + off)
      end
    elseif not precise then
      local fn = line_fn(q.P, q.line == 2 and 2 or 0); s.fn = fn
      for i = 0, 153 do seg[#seg + 1] = gx + gw * i / 153; seg[#seg + 1] = yof(fn(20 * 1000 ^ (i / 153)) + off) end
    end
    if #seg > 3 then A.curve(seg, ORANGE, 1.8 * H.LNp()) end
    H.text(gx + gw - 4, SAY[q.mode] or "", 3, GREY, gy + 7, "r")

    local mx, my = H.mouse.x / z(), H.mouse.y / z()
    local inside = mx >= gx and mx <= gx + gw and my >= gy and my <= gy + gh
    if not precise then
      local near, nd = nil, 7
      for i, p in ipairs(q.P) do
        local px, py = xof(p[1]), yof(p[2] + off); local dist = math.sqrt((mx - px) ^ 2 + (my - py) ^ 2)
        if inside and dist < nd then near, nd = i, dist end
      end
      for i, p in ipairs(q.P) do
        local a, b = A.px(xof(p[1]), yof(p[2] + off)); local on = G and G.guid == d.guid and G.i == i or not G and near == i
        r.ImGui_DrawList_AddCircleFilled(H.dl(), a, b, H.u(3.2), H.col(on and H.ONC or H.WHITE), 0); r.ImGui_DrawList_AddCircle(H.dl(), a, b, H.u(3.2), H.col(H.INK), 0, H.LNp())
      end
      if inside and H.mouse.rpressed and near and not H.busy() then
        H.mouse.rpressed = false; local f0 = q.P[near][1]
        change(track, d, function(t) for i, p in ipairs(t.P) do if p[1] == f0 then table.remove(t.P, i); break end end end, "point out"); s.c = nil; read(track, d, s)
      elseif inside and press(gx, gy, gw, gh) then
        if near then G = { guid = d.guid, i = near, what = "point" }
        elseif #q.P < 64 then
          local p = { 20 * 1000 ^ clamp((mx - gx) / gw, 0, 1), hi - (hi - lo) * clamp((my - gy) / gh, 0, 1) - off }
          q.P[#q.P + 1] = p; sorted(q.P); for i, e in ipairs(q.P) do if e == p then G = { guid = d.guid, i = i, what = "new point", put = true } end end
        end
        if G then G.last = 0 end
      end
      if G and G.guid == d.guid then
        local p = q.P[G.i]
        if p and not G.up then
          local f, v = 20 * 1000 ^ clamp((mx - gx) / gw, 0, 1), hi - (hi - lo) * clamp((my - gy) / gh, 0, 1) - off

          if q.P[G.i - 1] then f = math.max(f, q.P[G.i - 1][1] * 1.005) end; if q.P[G.i + 1] then f = math.min(f, q.P[G.i + 1][1] / 1.005) end
          if math.abs(f / p[1] - 1) > 0.002 or math.abs(v - p[2]) > 0.05 then p[1], p[2] = f, v; G.put = true end
        end

        if G.put and (G.up or now - G.last > 0.1) then local P = q.P; change(track, d, function(t) t.P = P end, G.up and G.what or nil); G.last, G.put, G.wrote = now, false, true
        elseif G.up and G.wrote then local P = q.P; change(track, d, function(t) t.P = P end, G.what) end
        if p and not G.up then H.text(clamp(xof(p[1]), gx + 34, gx + gw - 34), ("%s, %+.1f dB"):format(p[1] < 1000 and ("%.0f Hz"):format(p[1]) or ("%.2f kHz"):format(p[1] / 1000), p[2]), 3, H.INK, yof(p[2] + off) < gy + 20 and yof(p[2] + off) + 11 or yof(p[2] + off) - 10, "c") end
        if G.up then G = nil; s.c = nil; s.t = now + 0.15 end
      end
    else H.text(gx + 4, s.learn == 2 and "learning ..." or "the learned noise", 3, s.learn == 2 and ORANGE or H.INK, gy + 7) end

    local x = x0 + 348; H.cell(x, y, W - 356, 126)
    H.text(x + 8, "MODE", 3, H.INK, y + 13); choose(x + 36, y + 7, 76, "m", MODE[clamp(q.mode, 0, 4) + 1][2], MODE, q.mode, function(k) M.set_mode(track, d, k) end)
    H.text(x + 122, "FFT", 3, H.INK, y + 13); choose(x + 142, y + 7, 60, "f", tostring(q.fft), FFT, q.fft, function(k) change(track, d, function(t) t.fft = k end, "FFT size") end)
    H.text(x + 8, "LINE", 3, H.INK, y + 30)
    choose(x + 36, y + 24, 76, "l", precise and "Learned" or q.line == 2 and "Curved" or "Straight", LINE, q.line, function(k) M.set_line(track, d, k) end)
    if btn(x + 120, y + 24, 82, "Flat again", false) then change(track, d, function(t) local v = M.REST[t.mode] or 0; t.pre, t.line, t.P = ("<I4"):pack(4764), 2, { { 100, v }, { 1000, v }, { 8000, v } } end, "line flat again") end
    local function kn(p, label, cx, sv) A.knob(track, d, p, label, cx, y + 65, sv) end
    local function sh(p, unit) return select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")) .. (unit or "") end
    kn(7, q.mode == 4 and "STRENGTH" or "SHIFT LINE", x + 27, sh(7, " dB"))
    if q.mode == 1 then kn(2, "GATE FLOOR", x + 79, sh(2, " dB")) elseif q.mode == 2 then kn(3, "RATIO", x + 79, sh(3, ":1")) end
    kn(4, "OUTPUT", x + 131, sh(4, " dB")); kn(9, "WET", x + 183, sh(9, " %"))
    local art = (r.TrackFX_GetParam(track, d.fx, 1)) >= 0.5
    if btn(x + 8, y + 90, 94, "Fewer artifacts", art) then r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, 1, art and 0 or 1); r.Undo_EndBlock2(0, "Tobo FX Rack: ReaFir fewer artifacts " .. (art and "off" or "on"), -1) end
    if d.fx < 0x1000000 and btn(x + 108, y + 90, 94, "Spectrum", d.an_pre or d.an_post) then spectrum(track, d) end
    if q.mode == 4 then
      if btn(x + 8, y + 107, 94, s.learn == 2 and "Stop learning" or "Learn noise", s.learn == 2) then
        if s.learn == 2 then s.learn = 3
        elseif not r.JS_Window_ListAllChild then s.msg = { now, "needs js_ReaScriptAPI (ReaPack)" }
        else s.opened = not r.TrackFX_GetFloatingWindow(track, d.fx); if s.opened then r.TrackFX_Show(track, d.fx, 3) end; s.learn, s.since = 1, now end
      end
      if s.msg and now - s.msg[1] < 6 then H.text(x + 108, s.msg[2], 3, ORANGE, y + 113)
      else H.text(x + 108, s.learn == 2 and "play only the noise now" or "play the noise alone, press", 3, GREY, y + 113) end
    else H.text(x + 8, ("delays the sound %.0f ms"):format(q.fft / math.max(8000, r.GetSetProjectInfo(0, "PROJECT_SRATE_USE", 0, false) > 0 and r.GetSetProjectInfo(0, "PROJECT_SRATE", 0, false) or tonumber((select(2, r.GetAudioDeviceInfo("SRATE", "")))) or 48000) * 1000), 3, GREY, y + 113) end
  end
  return M
end
