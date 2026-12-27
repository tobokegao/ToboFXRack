-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)









return function(H)
  local r = reaper
  local u = H.u
  local Z = { open = {} }
  local NW, BW, RH, RP, ROWS = 40, 104, 9, 13, 9
  local SNAP, GRAB = 2, 3
  local drag
  FXRACK_LET[#FXRACK_LET + 1] = function(moved) if moved then drag = nil end end

  function Z.width(key, n) return Z.open[key] and NW + BW + 8 + H.GAP or 0 end

  local names = {}
  local function fit(s)
    local k = s .. "|" .. u(100)
    if names[k] then return names[k] end
    local t = s
    while #t > 0 and H.measure(t, 3) > u(NW - 8) do t = t:gsub("[%z\1-\127\194-\244][\128-\191]*$", "") end
    names[k] = t
    return t
  end

  local function poly(pts, c)
    local arr = r.new_array(#pts * 2)
    for i, p in ipairs(pts) do arr[2 * i - 1] = H.ox() + p[1]; arr[2 * i] = H.oy() + p[2] end
    r.ImGui_DrawList_AddConvexPolyFilled(H.dl(), arr, H.col(c))
  end
  local function line(x1, y1, x2, y2, c, w)
    r.ImGui_DrawList_AddLine(H.dl(), H.ox() + x1, H.oy() + y1, H.ox() + x2, H.oy() + y2, H.col(c), w)
  end
  local function disc(x, y, rad, c) r.ImGui_DrawList_AddCircleFilled(H.dl(), H.ox() + x, H.oy() + y, rad, H.col(c)) end

  local function read(track, ga) local z = {}; for j = 1, 4 do z[j] = (r.TrackFX_GetParam(track, ga, j)) end; return z end

  local function valid(z)
    local lo, hi = math.max(0, math.min(1, z[1])), math.max(0, math.min(1, z[2]))
    if hi < lo then hi = lo end
    local fi, fo = math.max(0, z[3]), math.max(0, z[4])
    if fi + fo > hi - lo then
      local k = (hi - lo) / (fi + fo)
      fi, fo = fi * k, fo * k
    end
    return { lo, hi, fi, fo }
  end
  Z.valid = valid


  local function moved(z0, what, v, dv, targets, free)
    local function snap(x)
      if free then return x end
      for _, t in ipairs(targets) do if math.abs(x - t) * BW <= SNAP then return t end end
      return x
    end
    local lo, hi, fi, fo = z0[1], z0[2], z0[3], z0[4]
    if what == "lo" then
      lo = math.min(snap(v), hi)
    elseif what == "hi" then
      hi = math.max(snap(v), lo)
    elseif what == "fi" then
      fi = math.max(0, math.min(snap(v) - lo, hi - lo - fo))
    elseif what == "fo" then
      fo = math.max(0, math.min(hi - snap(v), hi - lo - fi))
    else
      local w = hi - lo
      local nl = math.max(0, math.min(1 - w, lo + dv))
      local sl, sh = snap(nl), snap(nl + w)
      if sl ~= nl then nl = sl elseif sh ~= nl + w then nl = sh - w end
      lo = math.max(0, math.min(1 - w, nl))
      hi = lo + w
    end
    return valid({ lo, hi, fi, fo })
  end
  Z.moved = moved


  function Z.panel(track, gr, x0, busy)
    local n = #gr.members
    local W = Z.width(gr.key, n) - H.GAP
    local M, PH, LNp, mouse = H.M, H.PH, H.LNp(), H.mouse
    H.box(x0, M, W, PH, H.WHITE); H.header(x0, W, H.INK)
    H.text(x0 + 8, "ZONES", 1, H.WHITE, M + 8.5)
    local sel = gr.xsel and (r.TrackFX_GetParamNormalized(track, gr.xsel, 0)) or 0
    local lx = x0 + NW
    local function X(v) return u(lx + BW * v) end
    local function V(px) return (px - u(lx)) / (u(lx + BW) - u(lx)) end
    local zs = {}
    for i = 1, math.min(n, ROWS) do
      local d = gr.members[i]
      if d.gain then zs[i] = read(track, d.gain) end
    end
    for i = 1, math.min(n, ROWS) do
      local cy = M + 26 + (i - 1) * RP
      local d = gr.members[i]
      H.text(x0 + 6, fit(d.name or ""), 3, H.INK, cy)
      H.box(lx - 2, cy - RH / 2 - 1, BW + 4, RH + 2, H.PALE, H.PALE)
      local z = zs[i]
      if z then
        local T, B = u(cy - RH / 2), u(cy + RH / 2)
        local lo, hi, fi, fo = z[1], z[2], z[3], z[4]
        if X(hi) > X(lo) then poly({ { X(lo), B }, { X(lo + fi), T }, { X(hi - fo), T }, { X(hi), B } }, H.BLUE) end
        line(X(lo), B - 3 * LNp, X(lo), B + 2 * LNp, H.INK, LNp)
        line(X(hi), B - 3 * LNp, X(hi), B + 2 * LNp, H.INK, LNp)
        disc(X(lo + fi), T + u(2), u(1.6), H.WHITE)
        disc(X(hi - fo), T + u(2), u(1.6), H.WHITE)


        if not busy and not drag and mouse.pressed and H.hit_rect(lx - GRAB, cy - RP / 2, BW + 2 * GRAB, RP) then
          local v = V(mouse.x)
          local top = mouse.y < u(cy)
          local cand = top and { { "fi", lo + fi }, { "fo", hi - fo } } or { { "lo", lo }, { "hi", hi } }
          local what, best = nil, GRAB / BW
          for _, c in ipairs(cand) do
            local dd = math.abs(v - c[2])
            if dd <= best then what, best = c[1], dd end
          end
          if not what and v >= lo and v <= hi then what = "body" end
          if what then
            drag = { key = gr.key, i = i, what = what, ga = d.gain, z0 = z, v0 = v, name = d.name or "" }
            mouse.pressed = false
          end
        end
      end
    end
    local sx = X(sel)
    line(sx, u(M + 19), sx, u(M + 26 + (math.min(n, ROWS) - 1) * RP + RH / 2 + 3), H.INK, LNp)
    if drag and drag.key == gr.key then
      if mouse.down then
        local targets = { 0, 1 }
        for j, z in pairs(zs) do
          if j ~= drag.i then for _, t in ipairs({ z[1], z[2], z[1] + z[3], z[2] - z[4] }) do targets[#targets + 1] = t end end
        end
        local v = V(mouse.x)
        local nz = moved(drag.z0, drag.what, math.max(0, math.min(1, v)), v - drag.v0, targets, mouse.shift)
        for j = 1, 4 do r.TrackFX_SetParam(track, drag.ga, j, nz[j]) end
        drag.moved = true
      else
        if drag.moved then
          r.Undo_BeginBlock2(0)
          local z = read(track, drag.ga)
          for j = 1, 4 do r.TrackFX_SetParam(track, drag.ga, j, z[j]) end
          r.Undo_EndBlock2(0, "Tobo FX Rack: crossfade zone " .. drag.name, -1)
        end
        drag = nil
      end
    end
  end
  function Z.busy() return drag ~= nil end
  return Z
end
