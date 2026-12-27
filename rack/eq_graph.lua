-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)









local r = reaper
return function(H)
  local E = H.E
  local G = { sel = {}, mode = {}, shape_open = nil }
  local GX, GW, GH = 8, 240, 126
  local KY, R1, R2, KW = H.uni and 27 or 23, H.uni and 70 or 66, H.uni and 121 or 120, H.uni and 84 or 70
  if H.uni then GX, GW, GH = 12, 232, 118 end
  G.W = H.uni and 374 or GX + GW + 8 + 104 + 8
  local F0, F1 = 10, 30000
  local TOP, BOT = 13.3 / 12, -24.8 / 12


  G.H = H
  function G.kind(name)
    if G.OK and G.OK.kind(name) then return G.OK.kind(name) end
    if name:find("ReEQ2", 1, true) then return "re2" end
    if name:find("ReEQ", 1, true) then return "re1" end
    if name:find("ReaEQ", 1, true) then return "rq" end
    if name:find("Pro%-Q 4") then return "pq4" end
    if name:find("Pro%-Q 3") then return "pq3" end

    if name:find("kHs Filter", 1, true) then return "khf" end
    if name:find("kHs 3%-Band EQ") then return "kh3" end
    if name:find("kHs Ladder Filter", 1, true) then return "khl" end

    if name:find("Neutron %d+ Equalizer") then return "n5" end
  end


  local function kh_num(s)
    if not s then return nil end
    s = s:gsub("\226\136\146", "-")
    local v = tonumber(s:match("[-+]?%d+%.?%d*"))
    return v and v * (s:find("kHz") and 1000 or 1)
  end
  G.kh_num = kh_num
  local function kh_shown(track, fx, p) return kh_num(select(2, r.TrackFX_GetFormattedParamValue(track, fx, p, ""))) end
  local function kh_norm(track, fx, p, want)
    local lo, hi = 0, 1
    for _ = 1, 24 do
      local m = (lo + hi) / 2
      local v = kh_num(select(2, r.TrackFX_FormatParamValueNormalized(track, fx, p, m, "")))
      if v and v < want then lo = m else hi = m end
    end
    return (lo + hi) / 2
  end
  G.kh_norm = kh_norm
  local PQP = {}
  local function pq_layout(track, fx, kind)
    if PQP[kind] then return PQP[kind] end
    local L = { f = {}, g = {} }
    local n = r.TrackFX_GetNumParams(track, fx)
    for p = 0, n - 1 do
      local _, pn = r.TrackFX_GetParamName(track, fx, p, "")
      local b, fld = pn:match("^Band (%d+) (.+)$")
      if b == "1" then L.f[fld] = p
      elseif b == "2" and not L.stride then L.stride = p - L.f.Used
      elseif not b and not pn:match("^MIDI CC") then L.g[pn] = p end
    end
    PQP[kind] = L
    return L
  end

  local function read_bands(track, d)
    local t = {}
    local fx = d.fx
    if d.eq == "rq" then

      local n = r.TrackFX_GetNumParams(track, fx)
      if not d.rqmap or d.rqmap.n ~= n then
        local m, by = { n = n }, {}
        for p = 0, n - 1 do
          local ok, bt, bi, pt = r.TrackFX_GetEQParam(track, fx, p)
          if ok and bt >= 0 and pt >= 0 then
            local k = bt * 100 + bi
            if not by[k] then by[k] = { bt = bt, bi = bi, p = {} }; m[#m + 1] = by[k] end
            by[k].p[pt] = p
          end
        end
        d.rqmap = m
      end
      for _, b in ipairs(d.rqmap) do t[#t + 1] = { bt = b.bt, bi = b.bi, p = b.p } end
      for i, b in ipairs(t) do
        b.i = i; b.kind = b.bt
        b.hz = E.rq_hz(r.TrackFX_GetParamNormalized(track, fx, b.p[0]))
        b.db = E.rq_gain(r.TrackFX_GetParamNormalized(track, fx, b.p[1]))
        b.bw = E.rq_bw(r.TrackFX_GetParamNormalized(track, fx, b.p[2]))
        b.on = r.TrackFX_GetEQBandEnabled(track, fx, b.bt, b.bi)
        b.flat = b.kind == 0 or b.kind == 5 or b.kind == 3 or b.kind == 6
      end
      return t, 12, 1
    end
    if d.eq == "re2" or d.eq == "re1" then



      local n = r.TrackFX_GetNumParams(track, fx)
      if not d.remap or d.remap.n ~= n then
        local m, idx = { n = n }, {}
        for p = 0, n - 1 do local _, pn = r.TrackFX_GetParamName(track, fx, p, ""); idx[pn] = p end
        for k = 1, 16 do
          local function f(x) return idx[("Filter%d %s"):format(k, x)] end
          if f("Mode") then m[#m + 1] = { i = k, p = { f("Mode"), f("Group"), f("Type"), f("Frequency"), f("Gain"), f("Q"), f("Slope") } } end
        end
        m.range, m.scale = idx["dB Range"], idx["Scale"]
        m.an = { tilt = idx["Tilt"], floor = idx["Floor"], ceil = idx["Ceiling"], disp = idx["Display"], pre = idx["Show Pre-EQ"] }
        d.remap = m
      end
      local m = d.remap
      local function raw(p) return (r.TrackFX_GetParam(track, fx, p)) end
      local scale = (d.eq == "re2" and m.scale) and raw(m.scale) / 100 or 1
      local rng = m.range and ({ 6, 12, 18, 24, 30 })[math.floor(raw(m.range) + 0.5) + 1] or 18
      local top = d.eq == "re1" and 22050 or 30000
      for _, x in ipairs(m) do
        local mode = math.floor(raw(x.p[1]) + 0.5)
        if mode > 0 then
          local b = { i = x.i, p = x.p }
          b.kind = math.floor(raw(x.p[3]) + 0.5)
          b.hz = E.re_hz(raw(x.p[4]), top)
          b.db = raw(x.p[5]) * scale
          b.q = E.re_q(raw(x.p[6]))
          b.slope = raw(x.p[7])
          b.ord = math.min(20, math.max(1, math.floor(b.slope) + 1))
          b.on = mode == 2
          b.flat = b.kind == 1 or b.kind == 2 or b.kind == 5 or b.kind == 6 or b.kind == 7 or b.kind == 8 or b.kind == 11
          b.pdb = E.re_point_db(b.kind, b.db, b.q, b.slope)
          b.scale = scale
          t[#t + 1] = b
        end
      end



      local a = m.an
      local function iv(p, def) return p and math.floor(raw(p) + 0.5) or def end
      d.anset = {
        range = ({ 90, 140, 200 })[iv(a.floor, 0) + 1] or 90, tilt = iv(a.tilt, 3) * 1.5, ceil = ({ 0, 20, 40 })[iv(a.ceil, 0) + 1] or 0,
        tau = 0.85, pre = iv(a.pre, 0) == 1, post = iv(a.disp, 0) ~= 2,




        span = d.eq == "re1" and 1.31 or 1.63, off = -12, pivot = 1024,
      }
      return t, rng, scale
    end
    if d.eq == "n5" then

      local n = r.TrackFX_GetNumParams(track, fx)
      if not d.n5map or d.n5map.n ~= n or d.n5map.fx ~= fx then
        local m, idx = { n = n, fx = fx }, {}
        for p = 0, math.min(n, 120) - 1 do local _, pn = r.TrackFX_GetParamName(track, fx, p, ""); idx[pn] = p end
        for k = 1, 12 do
          local function f(x) return idx[("EQ Stereo/Main B%d %s"):format(k, x)] end
          if f("Frequency") then m[#m + 1] = { i = k, p = { f("Frequency"), f("Gain"), f("Q"), f("Shape"), f("Enable") } } end
        end
        d.n5map = m
      end
      for _, x in ipairs(d.n5map) do
        local function nv(j) return r.TrackFX_GetParamNormalized(track, fx, x.p[j]) end
        if nv(5) > 0.5 then
          local b = { i = x.i, n5p = x.p, on = true }
          b.kind = E.n5_shape(nv(4))
          b.hz, b.db, b.q = E.n5_hz(nv(1)), E.n5_gain(nv(2)), E.n5_q(nv(3))
          b.flat = b.kind >= 10
          b.pdb = E.n5_point_db(b.kind, b.db)
          t[#t + 1] = b
        end
      end
      return t, 12, 1
    end
    if d.eq == "khf" or d.eq == "kh3" or d.eq == "khl" then
      local n = r.TrackFX_GetNumParams(track, fx)
      if not d.khmap or d.khmap.n ~= n or d.khmap.fx ~= fx then
        local m = { n = n, fx = fx }
        for p = 0, math.min(n, 40) - 1 do local _, pn = r.TrackFX_GetParamName(track, fx, p, ""); if pn ~= "" then m[pn] = m[pn] or p end end
        d.khmap = m
      end
      local m = d.khmap


      if not (m.Cutoff or m["Low Split"]) then return t, 12, 1 end
      local function v(nm) return m[nm] and kh_shown(track, fx, m[nm]) end
      if d.eq == "khf" then
        local _, ty = r.TrackFX_GetFormattedParamValue(track, fx, m.Type, "")
        local kind = 1
        for i, nm in ipairs(E.KH_TYPES) do if nm == ty then kind = i end end
        t[1] = { i = 1, kind = kind, hz = v("Cutoff") or 1000, db = v("Gain") or 0, q = v("Q") or 0.707,
                 slope = v("Slope") or 1, on = true, flat = kind <= 4, khp = { f = m.Cutoff, g = m.Gain, q = m.Q, t = m.Type, s = m.Slope } }
      elseif d.eq == "kh3" then
        local fl, fh, gm = v("Low Split") or 220, v("High Split") or 2200, v("Mid") or 0
        t[1] = { i = 1, kind = 1, part = "low", hz = fl, db = v("Low") or 0, gm = gm, on = true, khp = { f = m["Low Split"], g = m.Low } }
        t[2] = { i = 2, kind = 2, part = "mid", hz = math.sqrt(fl * fh), db = gm, gm = gm, on = true, khp = { g = m.Mid } }
        t[3] = { i = 3, kind = 3, part = "high", hz = fh, db = v("High") or 0, gm = gm, on = true, khp = { f = m["High Split"], g = m.High } }
      else
        local res = (v("Resonance") or 0) / 100
        local fc = v("Cutoff") or 440

        t[1] = { i = 1, kind = 0, hz = fc, res = res, db = E.khl_db(fc, fc, res),
                 on = true, khp = { f = m.Cutoff, r = m.Resonance, dr = m.Drive, b = m.Bias, tp = m.Topology } }
      end
      return t, 12, 1
    end
    local L = pq_layout(track, fx, d.eq)
    local scale = L.g["Gain Scale"] and r.TrackFX_GetParamNormalized(track, fx, L.g["Gain Scale"]) * 2 or 1
    local range = L.g["Display Range"] and ({ 3, 6, 12, 30 })[math.floor(r.TrackFX_GetParamNormalized(track, fx, L.g["Display Range"]) * 3 + 0.5) + 1] or 12
    local nsh = d.eq == "pq4" and 9 or 8
    for k = 0, 23 do
      local o = k * L.stride
      if r.TrackFX_GetParamNormalized(track, fx, L.f.Used + o) > 0.5 then
        local b = { i = k + 1, p = { L.f.Frequency + o, L.f.Gain + o, L.f.Q + o, L.f.Shape + o, L.f.Slope + o, L.f.Enabled + o } }
        b.hz = E.pq_hz(r.TrackFX_GetParamNormalized(track, fx, b.p[1]))
        b.db = E.pq_gain(r.TrackFX_GetParamNormalized(track, fx, b.p[2])) * scale
        b.q = E.pq_q(r.TrackFX_GetParamNormalized(track, fx, b.p[3]))
        b.kind = math.floor(r.TrackFX_GetParamNormalized(track, fx, b.p[4]) * nsh + 0.5)
        b.slope = E.pq_slope(r.TrackFX_GetParamNormalized(track, fx, b.p[5]), d.eq == "pq4" and 4 or 3)
        b.on = r.TrackFX_GetParamNormalized(track, fx, b.p[6]) > 0.5
        b.flat = b.kind == 2 or b.kind == 4 or b.kind == 5 or b.kind == 6 or b.kind == 9
        b.scale = scale
        t[#t + 1] = b
      end
    end


    local function gv(nm) return L.g[nm] and r.TrackFX_GetParamNormalized(track, fx, L.g[nm]) end
    d.anset = {
      range = gv("Analyzer Range") and ({ 60, 90, 120 })[math.floor(gv("Analyzer Range") * 2 + 0.5) + 1] or 90,
      tilt = gv("Analyzer Tilt") and math.floor(gv("Analyzer Tilt") * 4 + 0.5) * 1.5 or 4.5,


      tau = gv("Analyzer Speed") and ({ 3.31, 1.66, 0.85, 0.43, 0.21 })[math.floor(gv("Analyzer Speed") * 4 + 0.5) + 1] or 0.85,
      pre = not gv("Analyzer Show Pre-Processing") or gv("Analyzer Show Pre-Processing") > 0.5,
      post = not gv("Analyzer Show Post-Processing") or gv("Analyzer Show Post-Processing") > 0.5,
    }
    return t, range, scale
  end
  local function band_db(d, b, hz)
    if d.eq == "rq" then return E.rq_db(b.kind, hz, b.hz, b.db, b.bw) end
    if d.eq == "re2" or d.eq == "re1" then return E.re_db(b.kind, hz, b.hz, b.db, b.q, b.ord) end
    if d.eq == "khf" then return E.khf_db(b.kind, hz, b.hz, b.db, b.q, b.slope) end
    if d.eq == "n5" then return E.n5_db(b.kind, hz, b.hz, b.db, b.q) end
    if d.eq == "kh3" then return E.kh3_db(b.part, hz, b.hz, b.db, b.gm) end
    if d.eq == "khl" then return E.khl_db(hz, b.hz, b.res) end
    return E.pq_db(b.kind, hz, b.hz, b.db, b.q, b.slope)
  end




  local AN_FILE, AN_NAME = "tobo_rack_analyzer.jsfx", "JS:fx_rack_dock/tobo_rack_analyzer.jsfx"

  function G.in_parallel(track, d)
    if d.fx >= 0x2000000 then return true end
    local function par(i) local ok, v = r.TrackFX_GetNamedConfigParm(track, i, "parallel"); return ok and (tonumber(v) or 0) > 0 end
    local nxt = (d.an_post or d.fx) + 1
    return par(d.fx) or (nxt < r.TrackFX_GetCount(track) and par(nxt))
  end
  function G.toggle_spectrum(track, d)
    if d.fx >= 0x2000000 then return end
    r.Undo_BeginBlock2(0)
    if d.an_pre or d.an_post then
      local list = {}
      if d.an_post then list[#list + 1] = d.an_post end
      if d.an_pre then list[#list + 1] = d.an_pre end
      table.sort(list, function(a, b) return a > b end)
      for _, i in ipairs(list) do r.TrackFX_Delete(track, i) end
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " spectrum off", -1)
    else
      if G.in_parallel(track, d) then r.Undo_EndBlock2(0, "Tobo FX Rack: spectrum (in a parallel group)", -1); return end


      local oek = G.OK and G.OK.D[d.eq]
      local file = oek and G.OK.RD_FILE or AN_FILE
      if not H.install(file) then r.Undo_EndBlock2(0, "Tobo FX Rack: spectrum (not installed)", -1); return end
      local name = "JS:fx_rack_dock/" .. file
      local a = r.TrackFX_AddByName(track, name, false, -1000 - d.fx)
      local b = r.TrackFX_AddByName(track, name, false, -1000 - (d.fx + 2))
      if oek and a >= 0 and b >= 0 then G.OK.pair_setup(track, d.eq, a, a + 1, b) end
      for _, i in ipairs({ a, b }) do if i >= 0 then r.TrackFX_Show(track, i, 2) end end
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " spectrum on", -1)
    end
  end


  local function spectra(track, d)
    if not (d.an_pre or d.an_post) then d.anq = nil; return nil end
    local now = r.time_precise()
    local function read(fx)
      if not fx then return nil end
      local t = {}
      for b = 0, 95 do t[b + 1] = r.TrackFX_GetParam(track, fx, b) end
      return t
    end
    local q = d.anq or { lead = 0 }
    d.anq = q
    q[#q + 1] = { now, read(d.an_pre), read(d.an_post) }
    local pp = r.TrackFX_GetParam(track, d.an_post or d.an_pre, 96)
    if pp >= 0 and (r.GetPlayState() & 1) == 1 then
      local lead = pp - r.GetPlayPosition()
      if lead >= 0 and lead < 1.5 then q.lead = q.lead > 0 and q.lead + (lead - q.lead) * 0.1 or lead end
    else
      q.lead = 0
    end
    local i = 1
    for j = #q, 1, -1 do if q[j][1] <= now - q.lead then i = j; break end end
    for _ = 1, i - 1 do table.remove(q, 1) end
    while #q > 200 do table.remove(q, 1) end


    local tau = d.eq ~= "rq" and d.anset and d.anset.tau or 0.85
    local hold = d.anhold or { t = now }
    local k = math.exp(-math.max(0, now - hold.t) / tau)
    for which = 2, 3 do
      local lv = q[1][which]
      if lv then
        local h = hold[which] or {}
        local set = d.eq ~= "rq" and d.anset
        if set and set.span then



          local full = set.range + (set.ceil or 0)
          local dk = 0.99 ^ (math.max(0, now - hold.t) * 30)
          for b = 1, 96 do
            local tl = (set.off or 0) + set.tilt * math.log(10 * 3000 ^ ((b - 0.5) / 96) / (set.pivot or 1000)) / math.log(2) - (set.ceil or 0)
            local function y01(v) return math.max(0, 1 + (v + tl) / full) end
            local hy = math.max(y01(lv[b]), y01(h[b] or -150) * dk)
            h[b] = (hy - 1) * full - tl
          end
        else
          for b = 1, 96 do h[b] = math.max(lv[b], -110 + ((h[b] or -150) + 110) * k) end
        end
        hold[which] = h
      else hold[which] = nil end
    end
    hold.t = now
    d.anhold = hold
    return { q[1][1], hold[2], hold[3] }
  end

  local RQ_NAMES = { [0] = "High Pass", "Low Shelf", "Band", "Notch", "High Shelf", "Low Pass", "Band Pass" }
  local sdrag
  local pdrag = nil
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if pdrag and (moved or not has[pdrag.guid]) then pdrag = nil end end
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if sdrag and (moved or not has[sdrag.guid]) then sdrag = nil end end
  function G.draw(track, d, x0)
    if G.OK and G.OK.D[d.eq] then return G.OK.draw(track, d, x0) end
    local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
    local col = H.col
    local mouse = H.mouse
    local bands, rng, scale = read_bands(track, d)
    local re = d.eq == "re2" or d.eq == "re1"
    local F1 = d.eq == "re1" and 22050 or F1


    local TOP, BOT, STEPS = TOP, BOT, { 3, 6, 12, 30 }
    if d.eq == "rq" then TOP, BOT, STEPS = 1.1, -1.1, { 6, 12, 24, 48 } end

    if re then TOP, BOT, STEPS = 1, -1, { 6, 12, 18, 24, 30 } end
    local need = 0
    for _, b in ipairs(bands) do if b.on and not b.flat then need = math.max(need, math.abs(b.db)) end end




    local r0 = rng; rng = math.max(r0, STEPS[#STEPS])
    for _, R in ipairs(STEPS) do if R >= r0 and R >= need then rng = R; break end end
    if pdrag and pdrag.guid == d.guid and pdrag.rng then
      rng = math.max(rng, pdrag.rng)
      if rng ~= pdrag.rng and pdrag.db then
        pdrag.y0, pdrag.db0, pdrag.x0, pdrag.hz0 = H.mouse.y, pdrag.db, H.mouse.x, pdrag.hz
      end
      pdrag.rng = rng
    end
    local gx, gy = x0 + GX, H.M + (H.uni and 26 or 22)
    local function fx_of(hz) return gx + 1 + (math.log(hz / F0) / math.log(F1 / F0)) * (GW - 2) end
    local function fy_of(db) return gy + 1 + (TOP * rng - db) / ((TOP - BOT) * rng) * (GH - 2) end
    local function hz_of_x(px) return F0 * (F1 / F0) ^ ((px + 0.5 - (ox + u(gx + 1))) / u(GW - 2)) end
    local function db_of_y(py) return TOP * rng - ((py - (oy + u(gy + 1))) / u(GH - 2)) * (TOP - BOT) * rng end
    d.eqmap = { fx_of = fx_of, fy_of = fy_of, rng = rng }
    if H.uni then H.cell(x0 + 8, H.M + 22, 240, 126); H.cell(x0 + 254, H.M + 22, 112, 126); H.wc(true) end
    H.cell(gx, gy, GW, GH)
    if H.uni then H.wc(nil) end
    local L, R, T, B = ox + u(gx) + 1, ox + u(gx + GW) - 1, oy + u(gy) + 1, oy + u(gy + GH) - 1
    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)


    local sp = spectra(track, d)
    if sp then
      local a0 = oy + u(fy_of(rng))
      local hpx = 0.81 * u(GH - 2)
      local set0 = d.eq ~= "rq" and d.anset
      if set0 and set0.span then hpx = set0.span * (u(fy_of(-rng)) - u(fy_of(rng))) end
      local set = d.eq ~= "rq" and d.anset or { range = 90, tilt = 4.5, pre = true, post = true }
      for which = 2, 3 do
        local lv = sp[which]
        if lv and ((which == 2 and set.pre) or (which == 3 and set.post)) then
          local pts = {}
          for b = 1, 96 do
            local fc = 10 * 3000 ^ ((b - 0.5) / 96)
            local l = lv[b] + (set.off or 0) + set.tilt * math.log(fc / (set.pivot or 1000)) / math.log(2) - (set.ceil or 0)
            local X = ox + u(fx_of(fc))
            local Y = math.min(B, a0 + (-l / (set.range + (set.ceil or 0))) * hpx)
            pts[#pts + 1] = X; pts[#pts + 1] = Y
          end
          local poly = {}
          for k = 1, #pts do poly[k] = pts[k] end
          poly[#poly + 1] = pts[#pts - 1]; poly[#poly + 1] = B
          poly[#poly + 1] = pts[1]; poly[#poly + 1] = B


          r.ImGui_DrawList_AddConcavePolyFilled(dl, reaper.new_array(poly), which == 2 and 0xe4e9eeff or 0xd6e0eaff)
          r.ImGui_DrawList_AddPolyline(dl, reaper.new_array(pts), which == 2 and 0x9fb3c2ff or 0x4f8ab8ff, 0, H.lwidth(1))
        end
      end
    end

    for _, hz in ipairs({ 20, 30, 50, 100, 200, 300, 500, 1000, 2000, 3000, 5000, 10000, 20000 }) do
      local X = math.floor(ox + u(fx_of(hz))) + 0.5
      local strong = hz == 100 or hz == 1000 or hz == 10000
      r.ImGui_DrawList_AddLine(dl, X, T, X, B, col(strong and 0xc8d6e0 or 0xdde6ed), 1)
    end

    local step = re and rng / 3 or rng / 2
    for k = re and -3 or -6, re and 3 or 2 do
      local db = k * step
      if db >= BOT * rng and db <= TOP * rng then
        local Y = math.floor(oy + u(fy_of(db))) + 0.5
        r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(db == 0 and 0xaebfcc or 0xdde6ed), 1)
      end
    end



    local sel = G.sel[d.guid] or 1
    local y0 = oy + u(fy_of(0))
    local parts = { ("%d|%d|%d|%d|%d|%d"):format(math.floor(L), math.floor(R), math.floor(oy), rng, sel, u(1000)) }
    for _, b in ipairs(bands) do
      parts[#parts + 1] = ("%s%d:%d:%.6g:%.6g:%.6g:%.6g:%.6g"):format(b.on and "+" or "-", b.i, b.kind or 0, b.hz, b.db, b.bw or b.q or 0, b.slope or 0, b.gm or b.res or 0)
    end
    local key = table.concat(parts, "|")
    if not d.eqgeo or d.eqgeo.key ~= key then
      local geo = { key = key, lines = {}, fills = {} }
      local xs = {}
      for X = math.floor(L), math.floor(R) do xs[#xs + 1] = X end
      local sum = {}
      for j = 1, #xs do sum[j] = 0 end
      local function add_fill(ys, c)
        local i, n = 1, #xs
        while i <= n do
          while i <= n and math.abs(ys[i] - y0) < 0.5 do i = i + 1 end
          if i > n then break end
          local side, j = ys[i] < y0, i
          while j + 1 <= n and math.abs(ys[j + 1] - y0) >= 0.5 and (ys[j + 1] < y0) == side do j = j + 1 end
          local a = { xs[i], y0 }
          for k = i, j do a[#a + 1] = xs[k] + 0.5; a[#a + 1] = ys[k] end
          a[#a + 1] = xs[j] + 1; a[#a + 1] = y0


          if not side then
            local rv = {}
            for k = #a - 1, 1, -2 do rv[#rv + 1] = a[k]; rv[#rv + 1] = a[k + 1] end
            a = rv
          end
          if #a >= 6 then geo.fills[#geo.fills + 1] = { reaper.new_array(a), c } end
          i = j + 1
        end
      end
      for _, b in ipairs(bands) do
        if b.on then
          local pts, ys = {}, {}
          local c = b.i == sel and 0x3c7fb2ff or 0x8ea6b8b0
          local function flush()
            if #pts >= 4 then geo.lines[#geo.lines + 1] = { reaper.new_array(pts), c, 1 } end
            pts = {}
          end


          local vs = {}
          for j, X in ipairs(xs) do
            local v = band_db(d, b, hz_of_x(X))
            sum[j] = sum[j] + v; vs[j] = v
            ys[j] = oy + u(fy_of(math.max(BOT * rng - 2, v)))
          end
          local on = {}
          for j = 1, #xs do on[j] = math.abs(vs[j]) > 0.1 end
          local j = 1
          while j <= #xs do
            if not on[j] then
              local k = j
              while k <= #xs and not on[k] do k = k + 1 end
              if j > 1 and k <= #xs and k - j < 4 then for q = j, k - 1 do on[q] = true end end
              j = k
            else j = j + 1 end
          end
          for jj, X in ipairs(xs) do
            if on[jj] then pts[#pts + 1] = X + 0.5; pts[#pts + 1] = ys[jj] else flush() end
          end
          flush()
          if b.i == sel then add_fill(ys, 0x5aa0d040) end
        end
      end
      local pts, ys = {}, {}
      for j, X in ipairs(xs) do
        local yy = oy + u(fy_of(math.max(BOT * rng - 2, sum[j])))
        ys[j] = yy; pts[#pts + 1] = X + 0.5; pts[#pts + 1] = yy
      end
      add_fill(ys, 0x0d22330f)
      geo.sum = reaper.new_array(pts)
      d.eqgeo = geo
    end
    local geo = d.eqgeo
    for _, f in ipairs(geo.fills) do r.ImGui_DrawList_AddConcavePolyFilled(dl, f[1], f[2]) end
    for _, l in ipairs(geo.lines) do r.ImGui_DrawList_AddPolyline(dl, l[1], l[2], 0, H.lwidth(l[3])) end
    r.ImGui_DrawList_AddPolyline(dl, geo.sum, col(H.INK), 0, 1.5 * H.LNp())


    if d.eq == "kh3" then
      local T0 = oy + u(gy) + 1
      for _, b in ipairs(bands) do
        if b.khp and b.khp.f then
          local X = math.floor(ox + u(fx_of(b.hz))) + 0.5
          local on = sdrag and sdrag.guid == d.guid and sdrag.i == b.i
          r.ImGui_DrawList_AddLine(dl, X, T0, X, oy + u(gy + GH) - 1, col(on and 0x6d8496 or 0xa9bccb), H.LNp())
          r.ImGui_DrawList_AddTriangleFilled(dl, X - u(4.5), T0, X + u(4.5), T0, X, T0 + u(6), col(on and H.BLUE or 0x6d8496))
          if mouse.pressed and not H.busy() and H.hit_rect(fx_of(b.hz) - 5, gy, 10, 9) then
            sdrag = { guid = d.guid, i = b.i, p = b.khp.f, name = b.i == 1 and "Low Split" or "High Split" }
            mouse.pressed = false
          end
        end
      end
      if sdrag and sdrag.guid == d.guid then
        local hz = math.max(F0, math.min(F1, hz_of_x(ox + mouse.x)))
        local v = kh_norm(track, d.fx, sdrag.p, hz)
        H.set(track, d.fx, sdrag.p, v)


        if not mouse.down then
          r.Undo_BeginBlock2(0); H.set(track, d.fx, sdrag.p, v)
          r.Undo_EndBlock2(0, ("Tobo FX Rack: %s %s"):format(d.name, sdrag.name), 2)
          sdrag = nil
        end
      end
    end

    local hit
    d.eqpts = {}
    for _, b in ipairs(bands) do
      local cx, cy = fx_of(b.hz), fy_of(math.max(BOT * rng, math.min(TOP * rng, b.pdb or (b.flat and 0 or b.db))))
      local X, Y = math.floor(ox + u(cx)) + 0.5, math.floor(oy + u(cy)) + 0.5
      local rr = u(6)
      local on = b.on
      r.ImGui_DrawList_AddCircleFilled(dl, X, Y, rr, col(on and H.INK or H.PALE), 0)
      r.ImGui_DrawList_AddCircleFilled(dl, X, Y, rr - H.LNp(), col(b.i == sel and H.BLUE or H.WHITE), 0)
      H.center_text(X, Y, tostring(b.i), 3, b.i == sel and H.WHITE or (on and H.INK or 0x8fa2b0))
      d.eqpts[#d.eqpts + 1] = { i = b.i, cx = cx, cy = cy }
      if H.hit_circle(cx, cy, 7) then hit = b end
    end
    r.ImGui_DrawList_PopClipRect(dl)
    for _, t in ipairs({ { 20, "20" }, { 50, "50" }, { 100, "100" }, { 200, "200" }, { 500, "500" }, { 1000, "1k" }, { 2000, "2k" },
        { 5000, "5k" }, { 10000, "10k" }, { 20000, "20k" } }) do
      local lx = fx_of(t[1])
      if lx > gx + GW - 10 then H.text(gx + GW - 4, t[2], 3, 0x6d8496, gy + GH - 6, "r") else H.text(lx, t[2], 3, 0x6d8496, gy + GH - 6, "c") end
    end
    for k = re and 2 or 2, re and -2 or -3, -1 do
      local db = k * step

      if d.eq ~= "rq" or math.abs(k) <= 1 then H.text(gx + GW - 3, (db > 0 and "+" or "") .. (db == math.floor(db) and ("%d"):format(db) or ("%.1f"):format(db)), 3, 0x6d8496, fy_of(db) - (db == 0 and 5.5 or 0), "r") end
    end


    if mouse.pressed and not H.busy() and hit then
      G.sel[d.guid] = hit.i; sel = hit.i
      pdrag = { guid = d.guid, i = hit.i, x0 = mouse.x, y0 = mouse.y, hz0 = hit.hz, db0 = hit.db, moved = false, rng = rng }
      mouse.pressed = false
    end
    local function set_band(b, hz, db)
      if b.n5p then
        H.set(track, d.fx, b.n5p[1], E.n5_hz_v(hz))
        if not b.flat then H.set(track, d.fx, b.n5p[2], E.n5_gain_v(db)) end
        return
      end
      if b.khp then


        if b.khp.f then H.set(track, d.fx, b.khp.f, kh_norm(track, d.fx, b.khp.f, hz)) end
        if d.eq == "khl" then
          local best, br = 1e9, 0
          for k = 0, 50 do local rr = k / 50; local e = math.abs(E.khl_db(hz, hz, rr) - db); if e < best then best, br = e, rr end end
          H.set(track, d.fx, b.khp.r, kh_norm(track, d.fx, b.khp.r, br * 100))
        elseif b.khp.g and not b.flat then
          H.set(track, d.fx, b.khp.g, kh_norm(track, d.fx, b.khp.g, db))
        end
        return
      end
      if d.eq == "rq" then
        H.set(track, d.fx, b.p[0], E.rq_hz_v(hz))
        if not b.flat then H.set(track, d.fx, b.p[1], E.rq_gain_v(db)) end
      elseif re then
        r.TrackFX_SetParam(track, d.fx, b.p[4], math.min(d.eq == "re1" and 100 or 104, E.re_hz_x(hz)))
        if not b.flat then r.TrackFX_SetParam(track, d.fx, b.p[5], math.max(-18, math.min(18, db / (b.scale ~= 0 and b.scale or 1)))) end
      else
        H.set(track, d.fx, b.p[1], E.pq_hz_v(hz))
        if not b.flat then H.set(track, d.fx, b.p[2], E.pq_gain_v(db / (b.scale > 0 and b.scale or 1))) end
      end
    end
    if pdrag and pdrag.guid == d.guid then
      local b
      for _, x in ipairs(bands) do if x.i == pdrag.i then b = x end end
      if b then
        local dx, dy = mouse.x - pdrag.x0, mouse.y - pdrag.y0
        if math.abs(dx) + math.abs(dy) > 0 then pdrag.moved = true end
        if pdrag.moved then
          local hz = math.max(F0, math.min(F1, hz_of_x(ox + u(fx_of(pdrag.hz0)) + dx)))
          local db = math.max(BOT * rng, math.min(TOP * rng, pdrag.db0 - dy / u(GH - 2) * (TOP - BOT) * rng))
          set_band(b, hz, db); pdrag.hz, pdrag.db, pdrag.b = hz, db, b
        end
      end
      if not mouse.down then
        if pdrag.moved and pdrag.b then
          r.Undo_BeginBlock2(0); set_band(pdrag.b, pdrag.hz, pdrag.db)
          r.Undo_EndBlock2(0, ("Tobo FX Rack: %s band %d"):format(d.name, pdrag.i), 2)
        end
        pdrag = nil
      end
    end


    local wh = H.hit_rect(gx, gy, GW, GH) and H.wheel() or 0
    if wh ~= 0 then
      for _, b in ipairs(bands) do
        if b.i == sel then
          r.Undo_BeginBlock2(0)
          if d.eq == "n5" then H.set(track, d.fx, b.n5p[3], E.n5_q_v(b.q * (wh > 0 and 1.1 or 1 / 1.1)))
          elseif d.eq == "khf" then H.set(track, d.fx, b.khp.q, kh_norm(track, d.fx, b.khp.q, b.q * (wh > 0 and 1.1 or 1 / 1.1)))
          elseif d.eq == "khl" then H.set(track, d.fx, b.khp.r, kh_norm(track, d.fx, b.khp.r, math.max(0, math.min(100, b.res * 100 + (wh > 0 and 5 or -5)))))
          elseif d.eq == "kh3" then
          elseif d.eq == "rq" then H.set(track, d.fx, b.p[2], E.rq_bw_v(b.bw * (wh > 0 and 0.9 or 1 / 0.9)))
          elseif re then r.TrackFX_SetParam(track, d.fx, b.p[6], E.re_q_x(b.q * (wh > 0 and 1.1 or 1 / 1.1)))
          else H.set(track, d.fx, b.p[3], E.pq_q_v(b.q * (wh > 0 and 1.1 or 1 / 1.1))) end
          r.Undo_EndBlock2(0, ("Tobo FX Rack: %s band %d width"):format(d.name, b.i), 2)
        end
      end
    end

    local b
    for _, x in ipairs(bands) do if x.i == sel then b = x end end
    local kx = x0 + (H.uni and 258 or GX + GW + 8)
    if not b then H.text(kx + 52, "no band", 3, 0x5f7585, H.M + (H.uni and 85 or 70), "c"); return end
    local X, Y = math.floor(ox + u(kx + 8)) + 0.5, math.floor(oy + u(H.M + KY + 6)) + 0.5
    r.ImGui_DrawList_AddCircleFilled(dl, X, Y, u(6), col(H.INK), 0)
    r.ImGui_DrawList_AddCircleFilled(dl, X, Y, u(6) - H.LNp(), col(H.BLUE), 0)
    H.center_text(X, Y, tostring(b.i), 3, H.WHITE)
    local dd = { fx = d.fx, name = d.name }
    local function list_mark(x, y) local tl, tt = math.floor((ox + u(x)) - u(2.5) + 0.5), math.floor((oy + u(y)) - u(1.5) + 0.5); r.ImGui_DrawList_AddTriangleFilled(dl, tl, tt, tl + u(5), tt, tl + u(2.5), tt + u(3), col(H.INK)) end
    local function k(cx, cy, nm, p, pale, txt)
      if H.uni then nm = nm:upper() end

      H.text(cx, nm, H.uni and 3 or 1, pale and 0x8fa2b0 or H.INK, H.uni and cy - 20 or cy - 22 - 1.25, "c")
      local v = H.knob_control(track, dd, { p = p, name = ("%s %d"):format(nm, b.i) }, cx, cy)
      H.knob(cx, cy, v, H.WHITE)
      local s = txt or select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, ""))
      H.text(cx, s, 3, pale and 0x8fa2b0 or H.INK, cy + 18.5 - 0.5, "c")
    end
    if d.eq == "n5" then
      H.box(kx + 18, H.M + KY, KW, 13, H.WHITE)
      H.label_box(kx + 18, H.M + KY, KW - 8, 13, E.N5_SHAPES[b.kind] or "?", 3, H.INK); list_mark(kx + 10 + KW, H.M + KY + 6.5)
      if mouse.pressed and not H.busy() and H.hit_rect(kx + 18, H.M + KY, KW, 13) then
        G.shape_open = { guid = d.guid, fx = d.fx, p = b.n5p[4], n = 12, i = b.i, name = d.name, names = E.N5_SHAPES,
          vals = E.N5_SHAPE_MID, X = ox + u(kx + 18), top = oy + u(H.M + KY), bottom = oy + u(H.M + KY + 13) }
        mouse.pressed = false
      end

      local hz = b.hz >= 1000 and ("%.2f kHz"):format(b.hz / 1000) or ("%.0f Hz"):format(b.hz)
      k(kx + 26, H.M + R1, "Freq", b.n5p[1], false, hz)
      k(kx + 78, H.M + R1, "Gain", b.n5p[2], b.flat, ("%+.1f dB"):format(b.db))
      k(kx + 26, H.M + R2, "Q", b.n5p[3], false, ("%.2f"):format(b.q))
      H.box(kx + 58, H.M + 108, 40, 13, H.ONC)
      H.label_box(kx + 58, H.M + 108, 40, 13, "On", 3, H.INK)
      if mouse.pressed and not H.busy() and H.hit_rect(kx + 58, H.M + 108, 40, 13) then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, b.n5p[5], 0)
        r.Undo_EndBlock2(0, ("Tobo FX Rack: %s band %d off"):format(d.name, b.i), 2)
        mouse.pressed = false
      end
    elseif d.eq == "khf" then
      H.box(kx + 18, H.M + KY, KW, 13, H.WHITE)
      H.label_box(kx + 18, H.M + KY, KW - 8, 13, E.KH_TYPES[b.kind] or "?", 3, H.INK); list_mark(kx + 10 + KW, H.M + KY + 6.5)
      if mouse.pressed and not H.busy() and H.hit_rect(kx + 18, H.M + KY, KW, 13) then


        G.shape_open = { guid = d.guid, fx = d.fx, p = b.khp.t, n = 6, i = b.i, name = d.name, names = E.KH_TYPES,
          vals = { 0.04, 0.165, 0.335, 0.5, 0.665, 0.835, 0.96 },
          X = ox + u(kx + 18), top = oy + u(H.M + KY), bottom = oy + u(H.M + KY + 13) }
        mouse.pressed = false
      end
      k(kx + 26, H.M + R1, "Freq", b.khp.f); k(kx + 78, H.M + R1, "Gain", b.khp.g, b.flat)
      k(kx + 26, H.M + R2, "Q", b.khp.q); k(kx + 78, H.M + R2, "Slope", b.khp.s)
    elseif d.eq == "kh3" then
      H.text(kx + 19, ({ "Low", "Mid", "High" })[b.i], 3, H.INK, H.M + KY + 6)
      local cy3 = H.uni and 95 or R1
      k(kx + ((H.uni and not b.khp.f) and 52 or 26), H.M + cy3, "Gain", b.khp.g)
      if b.khp.f then k(kx + 78, H.M + cy3, b.i == 1 and "Low Split" or "High Split", b.khp.f) end
    elseif d.eq == "khl" then
      H.text(kx + 19, "Ladder", 3, H.INK, H.M + KY + 6)
      k(kx + 26, H.M + R1, "Cutoff", b.khp.f); k(kx + 78, H.M + R1, "Reso", b.khp.r)
      k(kx + 26, H.M + R2, "Drive", b.khp.dr); k(kx + 78, H.M + R2, "Bias", b.khp.b)
    elseif d.eq == "rq" then
      H.text(kx + 19, RQ_NAMES[b.kind] or "?", 3, H.INK, H.M + KY + 6)

      local function un(p, s) return select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")) .. s end
      k(kx + 26, H.M + R1, "Freq", b.p[0], false, un(b.p[0], " Hz")); k(kx + 78, H.M + R1, "Gain", b.p[1], b.flat, un(b.p[1], " dB"))
      k(kx + (H.uni and 52 or 26), H.M + R2, "BW", b.p[2], false, un(b.p[2], " oct"))
      local bx, by, bw = kx + 58, H.M + 108, 40
      if H.uni then bx, by, bw = kx + 70, H.M + KY, 32 end
      H.box(bx, by, bw, 13, b.on and H.ONC or H.WHITE)
      H.label_box(bx, by, bw, 13, b.on and "On" or "Off", 3, H.INK)
      if mouse.pressed and not H.busy() and H.hit_rect(bx, by, bw, 13) then



        r.TrackFX_SetEQBandEnabled(track, d.fx, b.bt, b.bi, not b.on)
        mouse.pressed = false
      end
    elseif re then

      local n = d.eq == "re1" and 10 or 13
      H.box(kx + 18, H.M + KY, KW, 13, H.WHITE)
      H.label_box(kx + 18, H.M + KY, KW - 8, 13, E.RE_TYPES[b.kind + 1] or "?", 3, H.INK); list_mark(kx + 10 + KW, H.M + KY + 6.5)
      if mouse.pressed and not H.busy() and H.hit_rect(kx + 18, H.M + KY, KW, 13) then
        local names = {}
        for i = 1, n + 1 do names[i] = E.RE_TYPES[i] end
        G.shape_open = { guid = d.guid, fx = d.fx, p = b.p[3], n = n, i = b.i, name = d.name, names = names,
          X = ox + u(kx + 18), top = oy + u(H.M + KY), bottom = oy + u(H.M + KY + 13) }
        mouse.pressed = false
      end
      local cut = b.kind == 1 or b.kind == 2 or b.kind == 5 or b.kind == 6
      local hz = b.hz >= 1000 and ("%.2f kHz"):format(b.hz / 1000) or ("%.0f Hz"):format(b.hz)
      k(kx + 26, H.M + R1, "Freq", b.p[4], false, hz)
      k(kx + 78, H.M + R1, "Gain", b.p[5], b.flat, ("%+.1f dB"):format(b.db))
      k(kx + 26, H.M + R2, "Q", b.p[6], false, ("%.2f"):format(b.q))
      k(kx + 78, H.M + R2, "Slope", b.p[7], not cut, ("%d dB/oct"):format(6 * b.ord))
    else
      H.box(kx + 18, H.M + KY, KW, 13, H.WHITE)
      H.label_box(kx + 18, H.M + KY, KW - 8, 13, E.PQ_SHAPES[b.kind + 1] or "?", 3, H.INK); list_mark(kx + 10 + KW, H.M + KY + 6.5)
      if mouse.pressed and not H.busy() and H.hit_rect(kx + 18, H.M + KY, KW, 13) then
        G.shape_open = { guid = d.guid, fx = d.fx, p = b.p[4], n = d.eq == "pq4" and 9 or 8, i = b.i, name = d.name,
          X = ox + u(kx + 18), top = oy + u(H.M + KY), bottom = oy + u(H.M + KY + 13) }
        mouse.pressed = false
      end
      local cut = b.kind == 2 or b.kind == 4
      k(kx + 26, H.M + R1, "Freq", b.p[1]); k(kx + 78, H.M + R1, "Gain", b.p[2], b.flat)
      k(kx + 26, H.M + R2, "Q", b.p[3]); k(kx + 78, H.M + R2, "Slope", b.p[5], not cut)
    end
  end

  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) G.shape_open = nil end
  function G.popup(track)
    if G.shape_open and not G.shape_open.shown then r.ImGui_OpenPopup(H.ctx(), "eqshape"); G.shape_open.shown = true end
    if not G.shape_open then return end


    local o = G.shape_open
    local _, st, _, sb = r.my_getViewport(0, 0, 0, 0, o.X, o.top, o.X, o.top, true)
    if o.top > (st + sb) / 2 then r.ImGui_SetNextWindowPos(H.ctx(), o.X, o.top, r.ImGui_Cond_Appearing(), 0, 1)
    else r.ImGui_SetNextWindowPos(H.ctx(), o.X, o.bottom, r.ImGui_Cond_Appearing()) end
    H.popup_style(true)
    if r.ImGui_BeginPopup(H.ctx(), "eqshape") then
      local o = G.shape_open
      local pdl = r.ImGui_GetWindowDrawList(H.ctx())
      local cur = math.floor(r.TrackFX_GetParamNormalized(track, o.fx, o.p) * o.n + 0.5)
      if o.vals then
        local v, best = r.TrackFX_GetParamNormalized(track, o.fx, o.p), 1e9
        for i, x in ipairs(o.vals) do if math.abs(x - v) < best then best, cur = math.abs(x - v), i - 1 end end
      end
      local names = o.names or E.PQ_SHAPES
      for i = 0, o.n do
        if H.pill(pdl, "shape" .. i, names[i + 1], H.u(80), i == cur, H.BLUE) then
          r.Undo_BeginBlock2(0); H.set(track, o.fx, o.p, o.vals and o.vals[i + 1] or i / o.n)
          r.Undo_EndBlock2(0, ("Tobo FX Rack: %s band %d %s"):format(o.name, o.i, names[i + 1]), 2)
          r.ImGui_CloseCurrentPopup(H.ctx())
        end
      end
      r.ImGui_EndPopup(H.ctx())
    else
      G.shape_open = nil
    end
    H.popup_style(false)
  end
  G.dragging = function() return pdrag ~= nil or sdrag ~= nil end
  return G
end
