-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)







local r = reaper
return function(H, S)
  local M = {}
  M.ott = true
  local W = 548
  M.KINDS = { { "OTT", "ott", W } }
  function M.kind(name) if name:gsub("^VST3?: ", "") == "OTT" then return "ott" end end
  function M.refuse() return false end
  function M.width(kind) if kind == "ott" then return W end end
  function M.scope() return false end
  function M.an_kind(name) return M.kind(name) ~= nil end
  local GREY, GRID, BLUE = 0x56636f, 0xdfe5ea, 0x2f7fd6
  local UP, DOWN, SHUT = 0xbcd6f2, 0xf7cfa3, 0xe3e8ec
  local P_
  local function parts() if not P_ then for _, m in ipairs(S.mods) do if m.PARTS then P_ = m.PARTS end end end return P_ end
  local function rd(v) return math.floor(v + 0.5) end
  local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
  local function z() return H.u(10000) / 10000 end
  local ST, G = {}, nil
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if G and (moved or not has[G.guid]) then G = nil end end
  M.ST = ST

  M.LAW = { { -40.8, -33.8, 13.9 }, { -41.8, -30.2, 9.3 }, { -40.8, -35.5, 13.9 } }
  M.DET = 6.4


  local PP = {}
  local function params(track, d)
    local n = r.TrackFX_GetNumParams(track, d.fx)
    if PP[n] then return PP[n] end
    local t = {}
    for p = 0, n - 1 do local _, s = r.TrackFX_GetParamName(track, d.fx, p, ""); if not t[s] then t[s] = p end end
    PP[n] = t; return t
  end
  local function get(track, d, p) return p and (r.TrackFX_GetParamNormalized(track, d.fx, p)) or 0 end
  local function word(track, d, p) return p and select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")) or "" end
  local function num(track, d, p) local s = word(track, d, p); return tonumber(s:match("%-?[%d%.]+")) or (s:find("inf") and -150 or 0) end
  local function set(track, d, p, v, what)
    r.Undo_BeginBlock2(0); r.TrackFX_SetParamNormalized(track, d.fx, p, v); r.Undo_EndBlock2(0, "Tobo FX Rack: OTT " .. what, -1)
  end


  local AN = "tobo_rack_ottband.jsfx"
  local function meter(track, d)
    if not (d.an_pre or d.an_post) and not FXRACK_alone(track, d) then return end
    r.Undo_BeginBlock2(0)
    if d.an_pre or d.an_post then
      for _, i in ipairs({ d.an_post or -1, d.an_pre or -1 }) do if i >= 0 then r.TrackFX_Delete(track, i) end end
      r.Undo_EndBlock2(0, "Tobo FX Rack: OTT meter off", -1); return
    end
    local function par(i) local ok, v = r.TrackFX_GetNamedConfigParm(track, i, "parallel"); return ok and (tonumber(v) or 0) > 0 end
    if par(d.fx) or d.fx + 1 < r.TrackFX_GetCount(track) and par(d.fx + 1) or not H.install(AN) then r.Undo_EndBlock2(0, "Tobo FX Rack: OTT meter (not here)", -1); return end
    for _, at in ipairs({ d.fx, d.fx + 2 }) do local i = r.TrackFX_AddByName(track, "JS:fx_rack_dock/" .. AN, false, -1000 - at); if i >= 0 then r.TrackFX_Show(track, i, 2) end end
    r.Undo_EndBlock2(0, "Tobo FX Rack: OTT meter on", -1)
  end
  M.meter = meter

  local function levels(track, s, key, fx)
    if not fx then return end
    local now, ti = r.time_precise(), rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
    local function mine(o) local t = r.gmem_read(o); return t > 0 and now - t < 1 and rd(r.gmem_read(o + 1)) == ti and rd(r.gmem_read(o + 2)) == fx end
    local b = s[key]
    if b and not mine(b) then b = nil end
    if not b then for o = 33080000, 33080000 + 63 * 16, 16 do if mine(o) then b = o; break end end end
    s[key] = b
    if b then return { r.gmem_read(b + 5), r.gmem_read(b + 6), r.gmem_read(b + 7) } end
  end

  local function button(x, y, w, label, on)
    H.box(x, y, w, 12, on and H.ONC or H.WHITE); H.label_box(x, y, w, 12, label, 3, H.INK)
    if H.mouse.pressed and not G and not H.busy() and H.hit_rect(x, y, w, 12) then H.mouse.pressed = false; return true end
  end
  local NM = { { "LOW", "under 88 Hz", "L" }, { "MID", "between", "M" }, { "HIGH", "over 2.5 kHz", "H" } }

  function M.draw(track, d, x0)
    local s = ST[d.guid]; if not s then s = {}; ST[d.guid] = s end
    s.x0 = x0
    local A, P, y = parts(), params(track, d), H.M + 22
    local function kn(name, label, cx, cy, unit) if P[name] then A.knob(track, d, P[name], label, cx, y + cy, word(track, d, P[name]) .. unit) end end

    local x = x0 + 8
    H.cell(x, y, 100, 126)
    kn("Depth", "DEPTH", x + 27, 36.5, " %"); kn("Time", "TIME", x + 73, 36.5, " %")
    kn("In Gain", "IN GAIN", x + 27, 91.6, " dB"); kn("Out Gain", "OUT GAIN", x + 73, 91.6, " dB")


    x = x0 + 114; H.cell(x, y, 320, 126)
    local bx, bw = x + 98, 150
    local a, b = levels(track, s, "g1", d.an_pre), levels(track, s, "g2", d.an_post)
    local depth, ing, outg = get(track, d, P["Depth"]), num(track, d, P["In Gain"]), num(track, d, P["Out Gain"])
    local mx, my = H.mouse.x / z(), H.mouse.y / z()
    local function xof(v) return bx + bw * clamp((v + 80) / 80, 0, 1) end
    s.bar = { bx, bw, xof = xof, y = {} }; s.now = {}

    local works = r.TrackFX_GetEnabled(track, d.fx) and get(track, d, P["Bypass"]) < 0.5
    H.text(x + 276, "GAIN", 3, H.INK, y + 9, "c")
    H.text(bx, "lifted", 3, GREY, y + 9); H.text(bx + bw, "pressed down", 3, GREY, y + 9, "r")
    for row = 1, 3 do
      local i = 4 - row
      local L, n, cy = M.LAW[i], NM[i], y + 28 + (row - 1) * 32
      local pt, pg, pu, pd = P["Thresh " .. n[3]], P["Gain " .. n[3]], P["Byp Upwd " .. n[3]], P["Byp Dnwd " .. n[3]]
      local by, bh = cy - 8, 16
      s.bar.y[i] = cy
      H.text(x + 8, n[1], 3, H.INK, cy - 5); H.text(x + 8, n[2], 3, GREY, cy + 6)
      local sh = pt and (get(track, d, pt) - 0.5) * 48 or 0
      local up, dn = L[1] + sh, L[2] + sh
      local noup, nodn = pu and get(track, d, pu) > 0.5, pd and get(track, d, pd) > 0.5
      A.rect(bx, by, bx + bw, by + bh, H.WHITE)
      if up > -80 then A.rect(bx, by, xof(up), by + bh, noup and SHUT or UP) end
      if dn < 0 then A.rect(xof(dn), by, bx + bw, by + bh, nodn and SHUT or DOWN) end

      local bg = num(track, d, pg)
      local lin = a and a[i] > -140 and a[i] + ing + M.DET
      if lin and lin > -80 then
        if works and b and b[i] > -140 and bg > -100 then
          local g = b[i] - a[i] - ing - outg - bg - L[3] * depth
          s.now[i] = { lin, g }
          A.line(bx, cy, xof(lin + g), cy, BLUE, 2 * H.LNp())
          H.text(x + 92, ("%+.1f dB"):format(g), 3, H.INK, cy - 5, "r")
        end
        A.rect(xof(lin) - 0.7, by + 2, xof(lin) + 0.7, by + bh - 2, H.INK)
      end

      if H.mouse.pressed and not G and not H.busy() and pt and H.hit_rect(bx, by, bw, bh) then
        H.mouse.pressed = false
        G = { guid = d.guid, i = i, x = mx, v = get(track, d, pt), p = pt }
      end
      if G and G.guid == d.guid and G.i == i then
        if H.mouse.down then
          if math.abs(mx - G.x) > 2 then G.moved = true end
          if G.moved then r.TrackFX_SetParamNormalized(track, d.fx, G.p, clamp(G.v + (mx - G.x) / bw * 80 / 48, 0, 1)) end
        else
          if G.moved then r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: OTT " .. n[1]:lower() .. " threshold", 2)
          else
            local v = (G.x - bx) / bw * 80 - 80
            if v < up and pu then set(track, d, pu, noup and 0 or 1, n[1]:lower() .. " upward " .. (noup and "on" or "off"))
            elseif v > dn and pd then set(track, d, pd, nodn and 0 or 1, n[1]:lower() .. " downward " .. (nodn and "on" or "off")) end
          end
          G = nil
        end
      end
      if G and G.guid == d.guid and G.i == i and G.moved then H.text(x + 92, word(track, d, pt) .. " %", 3, H.INK, cy + 6, "r") end

      if pg then
        local v, live = H.knob_control(track, { fx = d.fx, name = d.name }, { p = pg, name = n[1] .. " GAIN" }, x + 276, cy)
        H.knob(x + 276, cy, v, H.WHITE, live, nil, 7.5)
        H.text(x + 314, word(track, d, pg) .. " dB", 3, H.INK, cy, "r")
      end
    end
    for v = -80, 0, 20 do H.text(xof(v), tostring(v), 3, GREY, y + 116, "c") end
    H.text(xof(0) + 5, "dB", 3, GREY, y + 116)


    x = x0 + 440; H.cell(x, y, 100, 126)
    kn("Upwd Strgth", "UPWARD", x + 27, 36.5, " %"); kn("Dnwd Strgth", "DOWNWARD", x + 73, 36.5, " %")
    local pc = P["Clean XOV"]
    if pc then
      local on = get(track, d, pc) > 0.5
      if button(x + 8, y + 73, 84, "Clean crossover", on) then set(track, d, pc, on and 0 or 1, "clean crossover " .. (on and "off" or "on")) end
    end
    if d.fx < 0x1000000 and button(x + 8, y + 97, 84, "Meter", d.an_pre or d.an_post) then meter(track, d) end
  end
  return M
end
