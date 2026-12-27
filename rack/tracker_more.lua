-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)






local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = { { "Tobo Tracker", "trk", 650, false } }
  function M.kind(name) if name:find("Tobo Tracker", 1, true) then return "trk" end end
  function M.width(kind) if kind == "trk" then return 650 end end
  function M.scope() return false end
  local GREY, ORANGE, BLUE = 0x8a97a3, 0xff7a14, 0x006599
  local fl = math.floor
  local function rd(v) return fl(v + 0.5) end


  local ST = {}
  M.ST = ST
  local STN = 3712
  local function find_slot(track, d)
    local ti, now, best = rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1, r.time_precise(), nil
    for s = 0, 127 do
      local b = 32000000 + s * 8192
      local hb = r.gmem_read(b)
      if hb > 0 and now - hb < 1.5 and rd(r.gmem_read(b + 1)) == ti and rd(r.gmem_read(b + 2)) == d.fx then

        if rd(r.gmem_read(b + 4)) == rd((r.TrackFX_GetParam(track, d.fx, 0))) then return b end
        best = best or b
      end
    end
    return best
  end
  local function store(track, d)
    local s = ST[d.guid]
    if not s then s = { D = {}, q = {}, t = 0 }; ST[d.guid] = s end
    local now = r.time_precise()
    local ti = rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
    if s.b and (now - r.gmem_read(s.b) > 1.5 or rd(r.gmem_read(s.b + 1)) ~= ti or rd(r.gmem_read(s.b + 2)) ~= d.fx) then s.b = nil end
    if not s.b and now - s.t > 0.1 then s.t = now; s.b = find_slot(track, d); s.rev = nil end
    if not s.b then return s end
    local b = s.b
    local free = r.gmem_read(b + 6) == r.gmem_read(b + 7)
    if free and #s.q > 0 then
      local n = math.min(500, #s.q)
      for i = 1, n do r.gmem_write(b + 14 + i * 2, s.q[i][1]); r.gmem_write(b + 15 + i * 2, s.q[i][2]) end
      r.gmem_write(b + 8, n); r.gmem_write(b + 6, r.gmem_read(b + 6) + 1)
      if n == #s.q then s.q = {} else table.move(s.q, n + 1, #s.q + n, 1) end
    elseif free then
      if s.pend then
        r.Undo_BeginBlock2(0)
        r.TrackFX_SetParam(track, d.fx, 0, ((r.TrackFX_GetParam(track, d.fx, 0)) + 1) % 16777216)
        r.Undo_EndBlock2(0, "Tobo FX Rack: Tracker " .. s.pend, 2)
        s.pend = nil
      end
      local rev = r.gmem_read(b + 5)
      if rev ~= s.rev then
        s.rev = rev
        for i = 0, STN - 1 do s.D[i] = r.gmem_read(b + 4096 + i) end
        s.used = nil
      end
    end
    return s
  end
  M.store = store

  local function edit(s, cells, label)
    for a, v in pairs(cells) do if s.D[a] ~= v then s.D[a] = v; s.q[#s.q + 1] = { a, v } end end
    s.used = nil
    if label then s.pend = label end
  end
  M.edit = edit
  local function used(s)
    if s.used then return s.used end
    local t = {}
    for k = 0, 31 do for i = k * 96, k * 96 + 95 do if (s.D[i] or 0) ~= 0 then t[k] = true; break end end end
    s.used = t
    return t
  end


  local CMD = { { 0, "-   nothing" }, { "A", "A   go to a table" }, { "B", "B   hop, sometimes" }, { "C", "C   chord" }, { "D", "D   delay" }, { "E", "E   level envelope" },
    { "H", "H   hop to a row" }, { "K", "K   stop the note" }, { "L", "L   slide" }, { "M", "M   value out" }, { "O", "O   pan" }, { "P", "P   pitch bend" },
    { "R", "R   play again" }, { "V", "V   vibrato" }, { "Z", "Z   last one, random" } }
  local ITEMS = {}
  for i, c in ipairs(CMD) do ITEMS[i] = { type(c[1]) == "string" and c[1]:byte() or 0, c[2] } end
  local START = { A = 0, B = 0x80, C = 0x470000, D = 3, E = 0xF1, H = 0, K = 3, L = 32, M = 255, O = 128, P = 8, R = 3, V = 0x43, Z = 0x22 }
  local PAIR = { B = true, E = true, H = true, R = true, V = true, Z = true }
  local function sg(v) return v > 0 and "+" .. v or tostring(v) end

  local function shown(c, v)
    if c == "C" then return ("%06X"):format(v) end
    if PAIR[c] then
      local x, y = v // 16, v % 16
      if c == "R" then return sg(x >= 8 and x - 16 or x), tostring(y) end
      if c == "E" then return tostring(x), y % 8 == 0 and "0" or sg(y < 8 and -y or y - 8) end
      return tostring(x), tostring(y)
    end
    if c == "A" then return v >= 32 and "stop" or ("%02d"):format(v) end
    if c == "P" then return sg(v >= 128 and v - 256 or v) end
    if c == "O" then return v == 128 and "mid" or v < 128 and ("L%d"):format(rd((128 - v) / 1.28)) or ("R%d"):format(rd((v - 128) / 1.27)) end
    return tostring(v)
  end
  M.shown = shown
  local function about(c, v, tick)
    local x, y = v // 16, v % 16
    if c == "A" then return v >= 32 and "A: the table stops here" or ("A: on to table %02d"):format(v) end
    if c == "B" then return ("B: %d of 16 times, on to row %d"):format(x, y) end
    if c == "C" then
      local s, t, n = ("%06X"):format(v), { "0" }, 0
      for i = 1, 6 do if s:sub(i, i) ~= "0" then n = i end end
      for i = 1, n do t[#t + 1] = tostring(tonumber(s:sub(i, i), 16)) end
      return n == 0 and "C: the chord ends" or "C: goes round " .. table.concat(t, " ") .. " semitones (hex digits)"
    end
    if c == "D" then return ("D: the note comes %d ticks later"):format(v) end
    if c == "E" then return ("E: level %d of 15, then %s"):format(x, y % 8 == 0 and "steady" or (y < 8 and "down" or "up") .. (" a step every %d/64 s"):format(y % 8)) end
    if c == "H" then return x == 0 and ("H: on to row %d, always"):format(y) or ("H: on to row %d, %d times"):format(y, x) end
    if c == "K" then return v == 0 and "K: no note" or ("K: the note ends after %d ticks"):format(v) end
    if c == "L" then return "L: slides here from the last row's note, " .. (tick and ("%d ticks"):format(v) or ("%.2f s"):format(v / 360)) end
    if c == "M" then return ("M: value %.2f out of M1 (CMD 1) or M2 (CMD 2)"):format(v / 255) end
    if c == "O" then return "O: pan " .. shown("O", v) .. " (CC 10)" end
    if c == "P" then return v == 0 and "P: the bend ends" or ("P: bends %s, speed %d"):format(v < 128 and "up" or "down", v < 128 and v or 256 - v) end
    if c == "R" then return ("R: again every %d ticks, level %s each time"):format(y, sg(x >= 8 and x - 16 or x)) end
    if c == "V" then return v == 0 and "V: the vibrato ends" or ("V: vibrato, speed %d, depth %d"):format(x, y) end
    if c == "Z" then return ("Z: this column's last command, up to +%d and +%d"):format(x, y) end
    return "a command: click for the list"
  end


  local function px(x, y) return H.ox() + H.u(x), H.oy() + H.u(y) end
  local function rect(x, y, w, h, c) local a, b = px(x, y); local e, f = px(x + w, y + h); r.ImGui_DrawList_AddRectFilled(H.dl(), a, b, e, f, H.col(c)) end
  local function clicked(x, y, w, h)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, h) then H.mouse.pressed = false; return true end
  end
  local function btn(x, y, w, h, s, on)
    H.box(x, y, w, h, on and H.ONC or H.WHITE); H.label_box(x, y, w, h, s, 3, H.INK)
    return clicked(x, y, w, h)
  end
  local function P(track, d, p) return (r.TrackFX_GetParam(track, d.fx, p)) end
  local function setp(track, d, p, v, what)
    r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, p, v); r.Undo_EndBlock2(0, "Tobo FX Rack: Tracker " .. what, -1)
  end
  local function row_of(x, y, w, h, names, sel)
    local n, hit = #names, nil
    local bw = (w - (n - 1) * 2) / n
    for i, s in ipairs(names) do if btn(x + (i - 1) * (bw + 2), y, bw, h, s, sel == i) then hit = i end end
    return hit
  end
  local function knob(track, d, p, label, cx, cy, s)
    H.text(cx, label:upper(), 3, H.INK, cy - 15.5, "c")
    H.knob(cx, cy, (H.knob_control(track, { fx = d.fx, name = d.name }, { p = p, name = label }, cx, cy)), H.WHITE, nil, nil, 7.5)
    H.text(cx, s, 3, H.INK, cy + 14, "c")
  end
  local RATES, RKIND = { "1/1", "1/2", "1/4", "1/8", "1/16", "1/32", "1/64" }, { "Straight", "Triplet", "Dotted" }
  local function list(t) local o = {}; for i, s in ipairs(t) do o[i] = { i - 1, s } end; return o end
  local LR, LK = list(RATES), list(RKIND)

  local G = nil
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if G and (moved or not has[G.guid]) then G = nil end end
  local clip = nil
  local last = nil
  M.geo = {}
  local function grab(d, y0, v0, per, lo, hi, put, label) G = { guid = d.guid, y0 = y0, v0 = v0, per = per, lo = lo, hi = hi, put = put, label = label, shift = H.mouse.shift } end
  local function drag_step(d, s)
    if not G or G.guid ~= d.guid then return end
    if H.mouse.shift ~= G.shift then G.v0, G.y0, G.shift = G.v or G.v0, H.mouse.y, H.mouse.shift end
    local v = math.max(G.lo, math.min(G.hi, rd(G.v0 + (G.y0 - H.mouse.y) / H.u(100) * 100 / (G.per * (G.shift and 4 or 1)))))
    if v ~= G.v and (G.v or v ~= G.v0) then G.v = v; G.put(v) end
    if not H.mouse.down then
      if G.v then s.pend = G.label end
      G = nil
    end
  end
  M.dragging = function() return G ~= nil end


  local C = { { 18, 18 }, { 38, 22 }, { 64, 12 }, { 76, 32 }, { 112, 12 }, { 124, 32 } }
  local BW, RH = 158, 12

  local function rows(track, d, s, x0, y0, t, tick)
    local D = s.D
    local b = s.b
    local play = b and rd(r.gmem_read(b + 11)) == t and rd(r.gmem_read(b + 10)) or -1
    local tip
    for blk = 0, 1 do
      local bx = x0 + blk * (BW + 6)
      H.cell(bx, y0, BW, 12 + 8 * RH)
      for i, n in ipairs({ "VOL", "TSP", "CMD 1", nil, "CMD 2" }) do H.text(bx + C[i][1] + (i >= 3 and 2 or C[i][2] / 2), n, 3, GREY, y0 + 7, i < 3 and "c" or nil) end
      H.text(bx + C[5][1] + 2, "CMD 2", 3, GREY, y0 + 7)
      for q = 0, 7 do
        local row = blk * 8 + q
        local y = y0 + 12 + q * RH
        local e = t * 96 + row * 6
        local name = ("table %02d row %d "):format(t, row)
        if q % 4 == 0 and q > 0 then rect(bx + 4, y - 0.4, BW - 8, 0.8, 0xc3cbd4) end
        if row == play then rect(bx + 2, y + 0.5, BW - 4, RH - 1, 0xffe3cf); rect(bx + 2, y + 0.5, 2, RH - 1, ORANGE) end
        H.text(bx + 14, tostring(row), 3, row == play and H.INK or GREY, y + RH / 2, "r")
        local function over(c) return H.mouse.over and not H.busy() and not G and H.hit_rect(bx + C[c][1], y, C[c][2], RH) end
        local function hot(c) if over(c) then rect(bx + C[c][1] - 1, y + 1, C[c][2] + 2, RH - 2, 0xd5e3ee); return true end end

        local function press(c, sub)
          if not over(c) then return end
          if H.mouse.rpressed then H.mouse.rpressed = false; return "clear" end
          if H.mouse.pressed then
            H.mouse.pressed = false
            local id, now = e * 100 + c * 10 + (sub or 0), r.time_precise()
            if last and last.id == id and now - last.t < 0.35 then last = nil; return "clear" end
            last = { id = id, t = now }
            return "drag"
          end
        end

        local vol = rd(D[e] or 0)
        if hot(1) then tip = vol == 0 and "VOL: as it was (drag: 0 silent .. 15 full)" or ("VOL: level %d of 15"):format(vol - 1) end
        H.text(bx + C[1][1] + C[1][2] / 2, vol == 0 and "-" or tostring(vol - 1), 3, vol == 0 and GREY or H.INK, y + RH / 2, "c")
        local a = press(1)
        if a == "clear" then edit(s, { [e] = 0 }, name .. "VOL")
        elseif a then grab(d, H.mouse.y, vol == 0 and 15 or vol - 1, 4, 0, 15, function(v) edit(s, { [e] = v + 1 }) end, name .. "VOL"); if vol == 0 then edit(s, { [e] = 16 }); G.v = 15 end end

        local tsp = rd(D[e + 1] or 0)
        if hot(2) then tip = ("TSP: %s semitones"):format(sg(tsp)) end
        H.text(bx + C[2][1] + C[2][2] / 2, tsp == 0 and "0" or sg(tsp), 3, tsp == 0 and GREY or H.INK, y + RH / 2, "c")
        a = press(2)
        if a == "clear" then edit(s, { [e + 1] = 0 }, name .. "TSP")
        elseif a then grab(d, H.mouse.y, tsp, 3, -60, 60, function(v) edit(s, { [e + 1] = v }) end, name .. "TSP") end

        for k = 0, 1 do
          local ea = e + 2 + k * 2
          local cc, v = rd(D[ea] or 0), rd(D[ea + 1] or 0)
          local c = cc > 0 and string.char(cc) or nil
          local cl, cv = 3 + k * 2, 4 + k * 2
          local lab = name .. "CMD " .. (k + 1)
          if hot(cl) or c and hot(cv) then tip = about(c, v, tick) end
          H.text(bx + C[cl][1] + C[cl][2] / 2, c or "-", 3, c and BLUE or GREY, y + RH / 2, "c")
          if over(cl) and H.mouse.rpressed then H.mouse.rpressed = false; edit(s, { [ea] = 0, [ea + 1] = 0 }, lab)
          elseif clicked(bx + C[cl][1], y, C[cl][2], RH) then
            H.open_list("trk" .. ea, bx + C[cl][1], y, C[cl][2], RH, 104, ITEMS, cc, function(nv)
              edit(s, { [ea] = nv, [ea + 1] = nv > 0 and (START[string.char(nv)] or 0) or 0 }, lab)
            end)
          end
          if c then
            local vx, vw = bx + C[cv][1], C[cv][2]
            local s1, s2 = shown(c, v)
            local mx = H.mouse.x / (H.u(1000) / 1000)
            if s2 then
              H.text(vx + 8, s1, 3, H.INK, y + RH / 2, "c"); H.text(vx + 24, s2, 3, H.INK, y + RH / 2, "c")
              local right = mx >= vx + 16
              a = press(cv, right and 1 or 0)
              if a == "clear" then edit(s, { [ea + 1] = START[c] or 0 }, lab)
              elseif a then
                local x, z = v // 16, v % 16

                local sx, sz = c == "R" and x >= 8 and x - 16 or x, c == "E" and (z < 8 and -z or z - 8) or z
                if right then grab(d, H.mouse.y, sz, 5, c == "E" and -7 or 0, c == "E" and 7 or 15, function(n) edit(s, { [ea + 1] = x * 16 + (c == "E" and (n <= 0 and -n or n + 8) or n) }) end, lab)
                else grab(d, H.mouse.y, sx, 5, c == "R" and -8 or 0, c == "R" and 7 or 15, function(n) edit(s, { [ea + 1] = (n % 16) * 16 + z }) end, lab) end
              end
            elseif c == "C" then
              local w = 5
              local g = math.max(0, math.min(5, fl((mx - vx - 1) / w)))
              for i = 1, 6 do H.text(vx + 1 + (i - 0.5) * w, s1:sub(i, i), 3, tonumber(s1:sub(i), 16) == 0 and GREY or H.INK, y + RH / 2, "c") end
              a = press(cv, g)
              if a == "clear" then edit(s, { [ea + 1] = 0 }, lab)
              elseif a then
                local m = 16 ^ (5 - g) // 1 | 0
                local dig = v // m % 16
                grab(d, H.mouse.y, dig, 5, 0, 15, function(n) edit(s, { [ea + 1] = v + (n - dig) * m }) end, lab)
              end
            else
              H.text(vx + vw / 2, s1, 3, H.INK, y + RH / 2, "c")
              a = press(cv)
              if a == "clear" then edit(s, { [ea + 1] = START[c] or 0 }, lab)
              elseif a then
                if c == "P" then grab(d, H.mouse.y, v >= 128 and v - 256 or v, 1, -127, 127, function(n) edit(s, { [ea + 1] = n % 256 }) end, lab)
                else grab(d, H.mouse.y, v, c == "A" and 4 or 1, 0, c == "A" and 32 or 255, function(n) edit(s, { [ea + 1] = n }) end, lab) end
              end
            end
          end
        end
      end
    end
    M.geo.rows = { x0, y0 }
    H.text(x0 + 2, tip or "Drag a cell up or down (Shift: fine). Click a letter for the commands. Right click: clear.", 3, tip and H.INK or GREY, y0 + 12 + 8 * RH + 10)
  end

  function M.draw(track, d, x0)
    if H.list_open() then H.mouse.pressed = false end
    local s = store(track, d)
    local y = H.M + 23
    local t = math.max(0, math.min(31, rd(P(track, d, 1))))
    M.geo.x0, M.geo.y, M.geo.t = x0, y, t
    local D = s.D
    if not D[0] then H.text(x0 + 8, "waiting for the tracker ...", 3, GREY, y + 40); return end
    local us = used(s)
    local b = s.b
    local pt = b and r.gmem_read(b + 10) >= 0 and rd(r.gmem_read(b + 11)) or -1

    local X = x0 + 8
    for k = 0, 31 do
      local bx, by = X + (k % 8) * 18.4, y + (k // 8) * 13
      H.box(bx, by, 16.4, 11.5, k == t and H.INK or us[k] and 0xd5e3ee or H.WHITE)
      H.label_box(bx, by, 16.4, 11.5, ("%02d"):format(k), 3, k == t and H.WHITE or us[k] and H.INK or GREY)
      if k == pt then rect(bx + 2, by + 9.6, 12.4, 1.4, ORANGE) end
      if clicked(bx, by, 16.4, 11.5) and k ~= t then setp(track, d, 1, k, ("table %02d"):format(k)); t = k end
    end
    local W = 145
    local tn = ("table %02d "):format(t)
    local mode, pm = rd(D[3104 + t] or 0), rd(D[3072 + t] or 0)
    H.text(X, "ROWS", 3, H.INK, y + 61); H.text(X, "PITCH", 3, H.INK, y + 76)
    local h = row_of(X + 28, y + 55, W - 28, 12, { "Step", "Ticks", "Note" }, mode + 1)
    if h and h - 1 ~= mode then edit(s, { [3104 + t] = h - 1 }, tn .. "rows"); mode = h - 1 end
    h = row_of(X + 28, y + 70, W - 28, 12, { "Fast", "Tick", "Step", "Drum" }, pm + 1)
    if h and h - 1 ~= pm then edit(s, { [3072 + t] = h - 1 }, tn .. "pitch") end

    local ga = 3136 + t * 17
    local gn = math.max(0, math.min(8, rd(D[ga] or 0)))
    H.text(X, "GROOVE", 3, mode == 1 and H.INK or GREY, y + 91)
    for i = 1, math.min(8, gn + 1) do
      local bx = X + 34 + (i - 1) * 14
      if i <= gn then
        local v = rd(D[ga + i] or 1)
        H.box(bx, y + 85, 13, 12, H.WHITE); H.label_box(bx, y + 85, 13, 12, tostring(v), 3, mode == 1 and H.INK or GREY)
        if H.mouse.rpressed and H.hit_rect(bx, y + 85, 13, 12) then
          H.mouse.rpressed = false
          local ch = { [ga] = gn - 1 }
          for j = i, gn - 1 do ch[ga + j] = rd(D[ga + j + 1] or 1) end
          ch[ga + gn] = 0; edit(s, ch, tn .. "groove"); break
        elseif clicked(bx, y + 85, 13, 12) then
          grab(d, H.mouse.y, v, 4, 1, 96, function(n) edit(s, { [ga + i] = n }) end, tn .. "groove")
        end
      elseif btn(bx, y + 85, 13, 12, "+", false) then
        edit(s, { [ga] = gn + 1, [ga + i] = gn > 0 and rd(D[ga + gn] or 6) or 6 }, tn .. "groove"); break
      end
    end
    local cr = rd(D[3680 + t] or 0)
    H.text(X, "C RATE", 3, H.INK, y + 106)
    H.box(X + 34, y + 100, 22, 12, H.WHITE); H.label_box(X + 34, y + 100, 22, 12, tostring(cr + 1), 3, H.INK)
    if clicked(X + 34, y + 100, 22, 12) then grab(d, H.mouse.y, cr, 5, 0, 15, function(n) edit(s, { [3680 + t] = n }) end, tn .. "C rate") end
    if btn(X + 60, y + 100, 27, 12, "Copy", false) then
      clip = { c = {}, t = t }; for i = 0, 95 do clip.c[i] = D[t * 96 + i] or 0 end
      clip.p, clip.m, clip.r, clip.g = pm, mode, cr, {}
      for i = 0, 16 do clip.g[i] = D[ga + i] or 0 end
      M.msg = { r.time_precise(), ("table %02d copied"):format(t) }
    end
    if btn(X + 89, y + 100, 27, 12, "Paste", false) and clip then
      local ch = { [3072 + t] = clip.p, [3104 + t] = clip.m, [3680 + t] = clip.r }
      for i = 0, 95 do ch[t * 96 + i] = clip.c[i] end
      for i = 0, 16 do ch[ga + i] = clip.g[i] end
      edit(s, ch, tn .. "pasted")
    end
    if btn(X + 118, y + 100, 27, 12, "Clear", false) then
      local ch = {}; for i = 0, 95 do ch[t * 96 + i] = 0 end
      edit(s, ch, tn .. "cleared")
    end
    local note = M.msg and r.time_precise() - M.msg[1] < 2 and M.msg[2]
      or mode == 0 and "a row a step of the rate" or mode == 1 and "a key starts the table" or "a row a key"
    H.text(X, note, 3, GREY, y + 120)

    rows(track, d, s, x0 + 162, y, t, pm == 1)

    X = x0 + 492
    local ra, rk = rd(P(track, d, 3)), rd(P(track, d, 4))
    H.drop("trkrate", X, y, 38, 12, RATES[ra + 1] or "?", LR, ra, function(v, n) setp(track, d, 3, v, "rate " .. n) end)
    H.drop("trkkind", X + 40, y, 50, 12, RKIND[rk + 1] or "?", LK, rk, function(v, n) setp(track, d, 4, v, "rate " .. n) end)
    local tie, la = P(track, d, 6) >= 0.5, P(track, d, 15) >= 0.5
    if btn(X + 92, y, 26, 12, "Tie", tie) then setp(track, d, 6, tie and 0 or 1, tie and "tie off" or "tie on") end
    if btn(X + 120, y, 30, 12, "Latch", la) then setp(track, d, 15, la and 0 or 1, la and "latch off" or "latch on") end
    H.text(X, "CHORD BY", 3, H.INK, y + 22)
    local pn = rd(P(track, d, 7))
    h = row_of(X + 40, y + 16, 110, 12, { "Notes", "Bend" }, pn + 1)
    if h and h - 1 ~= pn then setp(track, d, 7, h - 1, h == 1 and "chord by notes" or "chord by bend") end
    H.text(X, "LEVEL BY", 3, H.INK, y + 37)
    local lv = rd(P(track, d, 9))
    h = row_of(X + 40, y + 31, 110, 12, { ("CC %d"):format(rd(P(track, d, 10))), "Velocity" }, lv + 1)
    if h and h - 1 ~= lv then setp(track, d, 9, h - 1, h == 1 and "level by CC" or "level by velocity") end
    H.text(X, "RESTART", 3, H.INK, y + 52)
    local rs = rd(P(track, d, 14))
    h = row_of(X + 40, y + 46, 110, 12, { "First key", "Every key" }, rs + 1)
    if h and h - 1 ~= rs then setp(track, d, 14, h - 1, h == 1 and "restart at the first key" or "restart at every key") end
    local ky = y + 81

    if b then
      local n = r.gmem_read(b + 12)
      if s.clips and n > s.clips then s.clip_t = r.time_precise() end
      s.clips = n
    end
    local cut = s.clip_t and r.time_precise() - s.clip_t < 1
    M.geo.cut = cut
    knob(track, d, 5, "Gate", X + 14, ky, ("%d %%"):format(rd(P(track, d, 5))))
    knob(track, d, 8, "Bend +/-", X + 55, ky, ("%d st"):format(rd(P(track, d, 8))))
    if cut then H.text(X + 55, "cut off", 3, ORANGE, ky + 22, "c") end
    knob(track, d, 10, "Level CC", X + 96, ky, tostring(rd(P(track, d, 10))))
    if P(track, d, 11) >= 0.5 then knob(track, d, 13, "Tick BPM", X + 136, ky, tostring(rd(P(track, d, 13)))) else knob(track, d, 12, "Tick x", X + 136, ky, ("x%.2f"):format(P(track, d, 12))) end

    for i = 0, 1 do
      local mx, my = X + i * 77, y + 112
      H.text(mx, "M" .. (i + 1), 3, H.INK, my + 6)
      H.box(mx + 14, my, 40, 12, H.WHITE)
      local v = P(track, d, 16 + i)
      if v > 0 then rect(mx + 15, my + 1, 38 * v, 10, 0x8fc1e3) end
      H.text(mx + 34, ("%.2f"):format(v), 3, H.INK, my + 6, "c")
      if d.fx < 0x1000000 then H.link_handle(track, mx + 62, my + 6, 24 + i, d.guid); M.geo["m" .. i] = { mx + 62, my + 6 } end
    end
    drag_step(d, s)
  end
  return M
end
