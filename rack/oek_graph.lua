-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)
















local r = reaper
return function(H, G)
  local E = H.E
  local O = { sel = {} }
  local GX, GW, GH = 12, 232, 118
  local function lin(t, x)
    if x <= t[1][1] then return t[1][2] end
    for i = 2, #t do
      if x <= t[i][1] then local a, b = t[i - 1], t[i]; return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1]) end
    end
    return t[#t][2]
  end
  local function inv(t) local o = {} for i = 1, #t do o[i] = { t[i][2], t[i][1] } end table.sort(o, function(a, b) return a[1] < b[1] end) return o end

  local function warp(c, f0, f1)
    local a, b = math.log(f0 + c), math.log(f1 + c)
    return function(hz) return (math.log(math.max(1, hz) + c) - a) / (b - a) end,
      function(x) return math.exp(a + x * (b - a)) - c end
  end

  local S2X = {}
  for _, p in ipairs({ { 34.5, 234 }, { 63, 261 }, { 125, 292 }, { 250, 333 }, { 500, 383 }, { 1000, 442 }, { 2000, 509 },
      { 4000, 586 }, { 8000, 670 }, { 16000, 763 }, { 20200, 795 } }) do
    S2X[#S2X + 1] = { math.log(p[1]) / math.log(2), (p[2] - 234) / (795 - 234) }
  end
  local S2XI = inv(S2X)

  local S2Y = { { -24, 496 }, { -18, 465 }, { -12, 417 }, { -6, 350 }, { 0, 273 }, { 6, 201 }, { 12, 145 }, { 18, 108 }, { 24, 77 } }
  local SPY = { { -30, 527 }, { -24, 495 }, { -18, 455 }, { -12, 407 }, { -6, 353 }, { 0, 297 }, { 6, 242 }, { 12, 192 }, { 18, 150 }, { 24, 115 }, { 30, 81 } }
  local function ytab(t, top, bot) local o = {} for i, p in ipairs(t) do o[i] = { p[1], (p[2] - top) / (bot - top) } end return o end
  local function n2(s) return tonumber((s or ""):match("[-%d%.]+")) end
  local D = {}

  D.s2 = {
    name = "soothe2", freq = function(v) return 20 * 1000 ^ v end, freq_v = function(hz) return math.log(hz / 20) / math.log(1000) end,
    sens = function(v) return -12 + 24 * v end, sens_v = function(db) return (db + 12) / 24 end,
    q = function(v) return 0.1 * 100 ^ v end, q_v = function(q) return math.log(q / 0.1) / math.log(100) end,
    y = ytab(S2Y, 77, 496), red2 = 2, ylab = { 18, 12, 6, 0, -6, -12, -18 },
    xlab = { { 125, "125" }, { 250, "250" }, { 500, "500" }, { 1000, "1k" }, { 2000, "2k" }, { 4000, "4k" }, { 8000, "8k" }, { 16000, "16k" } },
    knobs = { "depth", "sharpness", "selectivity", "attack", "release", "mix" }, trim = "trim", delta = "delta",
    opts = { "mode", "resolution", "oversample", "stereo mode", "delta" },
  }
  D.s2.x = function(hz) return lin(S2X, math.log(math.max(1, hz)) / math.log(2)) end
  D.s2.hz = function(x) return 2 ^ lin(S2XI, x) end
  function D.s2.bands(P, g)
    local t = {}
    local SL = { 6, 12, 24, 48 }
    local function cut(i, pre, shape)
      t[#t + 1] = { i = i, on = g(P[pre .. " on"]) > 0.5, hz = D.s2.freq(g(P[pre .. " freq"])), db = 0, flat = true, shape = shape,
        q = 0.7 * (10 / 0.7) ^ g(P[pre .. " q"]) / 0.7071, slope = SL[math.floor(g(P[pre .. " slope"]) * 3 + 0.5) + 1],
        pf = P[pre .. " freq"], pq = P[pre .. " q"], qf = function(v) return 0.7 * (10 / 0.7) ^ v end }
    end
    cut(1, "low cut", 2)

    local MAP = { [0] = 1, 0, 0, 3, 5, 8 }
    for k = 1, 4 do
      local pre = "band" .. k
      local m = math.floor(g(P[pre .. " mode"]) * 5 + 0.5)
      t[#t + 1] = { i = k + 1, on = g(P[pre .. " on"]) > 0.5, hz = D.s2.freq(g(P[pre .. " freq"])), db = D.s2.sens(g(P[pre .. " sens"])),
        q = D.s2.q(g(P[pre .. " q"])), shape = MAP[m], band_shelf = m == 2, pf = P[pre .. " freq"], pg = P[pre .. " sens"], pq = P[pre .. " q"] }
    end
    cut(6, "high cut", 4)
    return t
  end

  local s3x, s3hz = warp(151.4, 19.2, 19884)
  D.s3 = {
    name = "soothe3", x = s3x, hz = s3hz,
    freq = function(v) return 171.4 * (20151.4 / 171.4) ^ v - 151.4 end,
    freq_v = function(hz) return math.log((hz + 151.4) / 171.4) / math.log(20151.4 / 171.4) end,
    sens = function(v) return -10 + 20 * v end, sens_v = function(db) return (db + 10) / 20 end,
    q = function(v) return 0.1 * 100 ^ (math.max(0, v) ^ 1.243) end,
    q_v = function(q) return (math.log(math.max(0.1, q) / 0.1) / math.log(100)) ^ (1 / 1.243) end,

    y = ytab({ { -15.2, 637 }, { 0, 352 }, { 14.6, 89 } }, 89, 637), red_px = 28.6 / 18, ylab = { 10, 5, 0, -5 }, rlab = { -3, -6, -9 },
    xlab = { { 100, "100" }, { 250, "250" }, { 500, "500" }, { 1000, "1k" }, { 2000, "2k" }, { 4000, "4k" }, { 8000, "8k" }, { 16000, "16k" } },
    knobs = { "Depth", "Detail", "Attack", "Release", "Mix", "Out trim" }, trim = "Out trim", trim2 = "Wet trim", delta = "Delta",
    opts = { "Mode", "Quality", "Stereo mode", "Linear phase", "Low latency", "Delta" },
  }
  function D.s3.bands(P, g)
    local t = {}

    local MAP = { [0] = 2, 1, 0, 6, 5, 8, 3, 4 }
    for k = 1, 8 do
      local pre = "Band " .. k .. " "
      if P[pre .. "used"] and g(P[pre .. "used"]) > 0.5 then
        local sh = MAP[math.floor(g(P[pre .. "shape"]) * 7 + 0.5)]
        local cut = sh == 2 or sh == 4


        t[#t + 1] = { i = #t + 1, on = g(P[pre .. "enabled"]) > 0.5, hz = D.s3.freq(g(P[pre .. "frequency"])),
          db = cut and 0 or D.s3.sens(g(P[pre .. "depth"])), flat = cut, shape = sh, q = D.s3.q(g(P[pre .. "q"])),
          soft = 4.4 * 1.38 ^ (10 * g(P[pre .. "slope"]) - 2), slope = 6 * (10 * g(P[pre .. "slope"])), pf = P[pre .. "frequency"], pg = not cut and P[pre .. "depth"] or nil, pq = P[pre .. "q"] }
      end
    end
    return t
  end

  local spx, sphz = warp(25.9, 11.6, 21625)
  D.sp = {
    name = "spiff", x = spx, hz = sphz,
    freq = D.s2.freq, freq_v = D.s2.freq_v, q = D.s2.q, q_v = D.s2.q_v,
    sens = function(v) return -18 + 36 * v end, sens_v = function(db) return (db + 18) / 36 end,
    y = ytab(SPY, 81, 559), red2 = 2, ylab = { 24, 18, 12, 6, 0, -6, -12, -18, -24 },
    xlab = { { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } },
    knobs = { "depth", "sensitivity", "sharpness", "decay", "mix", "trim" }, trim = "trim", delta = "delta",
    opts = { "gain mode", "resolution", "stereo mode", "oversample", "phase mode", "window length", "delta" }, opt_cols = 2,



    red_gain = 1.6,


    red_sigma = 0.3,






    boost_soft = 13,






    boost_khz = 80,





    boost_sigma = 0.05, boost_pair = { 0.05, 2 },





    boost_detail = { 1.5, 0.4, 0.33 },





    boost_release = 0.1, boost_gain = 1.4,
  }
  function D.sp.bands(P, g)
    local t = {}
    local SL = { 6, 12, 24, 48 }
    local function cut(i, pre, shape)
      t[#t + 1] = { i = i, on = g(P[pre .. " on"]) > 0.5, hz = D.sp.freq(g(P[pre .. " freq"])), db = 0, flat = true, shape = shape,
        q = 1, slope = SL[math.floor(g(P[pre .. " slope"]) * 3 + 0.5) + 1], pf = P[pre .. " freq"] }
    end
    cut(1, "lo cut", 2)
    local MAP = { [0] = 1, 0, 3, 8 }
    for k = 1, 3 do
      local pre = "band" .. k
      t[#t + 1] = { i = k + 1, on = g(P[pre .. " on"]) > 0.5, hz = D.sp.freq(g(P[pre .. " freq"])), db = D.sp.sens(g(P[pre .. " sens"])),
        q = D.sp.q(g(P[pre .. " q"])), shape = MAP[math.floor(g(P[pre .. " mode"]) * 3 + 0.5)], pf = P[pre .. " freq"], pg = P[pre .. " sens"], pq = P[pre .. " q"] }
    end
    cut(5, "hi cut", 4)
    return t
  end




  local fxx, fxhz = warp(750, 60, 6000)
  D.fx = {
    name = "Fixate Midrange", x = fxx, hz = fxhz,
    freq = function(v) return v end, freq_v = function(v) return v end, q = function(v) return v end, q_v = function(v) return v end,
    sens = function(v) return 0 end, sens_v = function(v) return 0.5 end,
    y = ytab({ { -12, 100 }, { 12, 0 } }, 0, 100), red_px = 1, ylab = { 12, 6, 0, -6, -12 },
    xlab = { { 217, "217" }, { 503, "503" }, { 1100, "1.1k" }, { 2000, "2k" }, { 4000, "4k" } },
    knobs = { "Demud", "Dethin", "Dehonk", "Denasal", "Deharsh", "Correct Balance" }, klabel = { ["Correct Balance"] = "Balance" },
    trim = "Output Level",
    delta = "Resonance Delta", signed = true,
  }
  function D.fx.bands(P, g) return {} end
  O.D = D
  function O.kind(name)
    if name:find("soothe2", 1, true) then return "s2" end
    if name:find("soothe3", 1, true) then return "s3" end
    if name:find("spiff", 1, true) then return "sp" end
    if name:find("Fixate Midrange", 1, true) then return "fx" end
  end
  local PP = {}
  local function params(track, fx, kind)
    if PP[kind] then return PP[kind] end
    local t = {}
    for p = 0, r.TrackFX_GetNumParams(track, fx) - 1 do
      local _, pn = r.TrackFX_GetParamName(track, fx, p, "")
      if not t[pn] then t[pn] = p end
    end
    PP[kind] = t
    return t
  end


  local function soft_cut(A, L)
    local k = 1.154 / A
    local z = L / k
    if z > 30 then return -A * L end
    return -A * k * math.log(1 + math.exp(z))
  end
  local function hshelf(hz, f0, db, q)
    local A, w = 10 ^ (db / 40), hz / f0
    local sa = math.sqrt(A) / q * w
    return 10 * math.log(A * A * ((1 - A * w * w) ^ 2 + sa * sa) / ((A - w * w) ^ 2 + sa * sa), 10)
  end
  O.S2BS = { 0.683, 0.877 }
  O.S2RJ = { 0.849, 0.753, 6 }
  O.S3RJ = { 0.909, 33.4, 0.671 }
  local function band_db(b, hz)
    if not b.on then return 0 end
    if b.soft and (b.shape == 2 or b.shape == 4) then
      return math.max(-60, soft_cut(b.soft, (b.shape == 2 and 1 or -1) * math.log(b.hz / hz) / math.log(2)))
    end
    if b.soft and b.shape == 6 then

      local w = O.BPW / b.q
      local l2 = math.log(hz / b.hz) / math.log(2)
      return math.max(-60, b.db + soft_cut(b.soft, -l2 - w) + soft_cut(b.soft, l2 - w))
    end
    if b.shape == 2 or b.shape == 4 then
      local v = E.pq_db(b.shape, hz, b.hz, 0, b.q * math.sqrt(2), b.slope)
      return math.max(-60, v)
    end





    if b.shape == 5 then
      local l2 = math.log(hz / b.hz) / math.log(2)
      local lp, hp
      if b.soft then
        local w = O.S3RJ[1] / b.q ^ O.S3RJ[3]
        lp, hp = 10 ^ (soft_cut(O.S3RJ[2], l2 + w) / 20), 10 ^ (soft_cut(O.S3RJ[2], w - l2) / 20)
      else
        local w = O.S2RJ[1] / b.q ^ O.S2RJ[2]
        local N = O.S2RJ[3]
        lp = 1 / math.sqrt(1 + (2 ^ (l2 + w)) ^ (2 * N)); hp = 1 / math.sqrt(1 + (2 ^ (w - l2)) ^ (2 * N))
      end
      return math.max(-60, 20 * math.log(math.max(1e-6, b.soft and lp + hp or math.abs(lp - hp)), 10))
    end


    if b.band_shelf then
      local w = O.S2BS[1] / b.q
      return hshelf(hz, b.hz / 2 ^ w, b.db, O.S2BS[2]) - hshelf(hz, b.hz * 2 ^ w, b.db, O.S2BS[2])
    end

    if b.shape == 8 then return E.pq_db(7, hz, b.hz, b.db, b.q * math.sqrt(2)) end
    return E.pq_db(b.shape, hz, b.hz, b.db, b.q * math.sqrt(2))
  end
  O.band_db = band_db
  O.BPW = 0.65




  O.RD_FILE = "tobo_rack_reduction.jsfx"
  local MODE = { s2 = 0, s3 = 1, sp = 2, fx = 3 }
  local NB = 192
  local function is_rd(track, fx)
    local ok, id = FXRACK_ident(track, fx)
    return ok and id:lower():find("tobo_rack_reduction.jsfx", 1, true) ~= nil
  end


  function O.pair_setup(track, kind, pre, fx_plugin, post)
    local used = {}
    for t = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, t)
      for f = 0, r.TrackFX_GetCount(tr) - 1 do if is_rd(tr, f) then used[math.floor((r.TrackFX_GetParam(tr, f, 0)) + 0.5)] = true end end
    end
    local id = 1
    while used[id] and id < 64 do id = id + 1 end
    local _, pdc = r.TrackFX_GetNamedConfigParm(track, fx_plugin, "pdc")
    for _, f in ipairs({ pre, post }) do
      r.TrackFX_SetParam(track, f, 0, id)
      r.TrackFX_SetParam(track, f, 1, f == pre and 0 or 1)
      r.TrackFX_SetParam(track, f, 3, MODE[kind] or 0)
      r.TrackFX_Show(track, f, 2)
    end
    r.TrackFX_SetParam(track, pre, 2, tonumber(pdc) or 0); r.TrackFX_SetParam(track, post, 2, tonumber(pdc) or 0)
  end

  local function reduction(track, d, P, k)
    if not (d.an_pre and d.an_post and is_rd(track, d.an_pre) and is_rd(track, d.an_post)) then d.oek_red = nil; return nil end
    local id = math.floor((r.TrackFX_GetParam(track, d.an_pre, 0)) + 0.5)
    if id < 1 then d.oek_red = nil; return nil end


    local _, pdc = r.TrackFX_GetNamedConfigParm(track, d.fx, "pdc")
    pdc = tonumber(pdc) or 0
    for _, f in ipairs({ d.an_pre, d.an_post }) do if (r.TrackFX_GetParam(track, f, 2)) ~= pdc then r.TrackFX_SetParam(track, f, 2, pdc) end end

    local md = MODE[d.eq] or 0
    for _, f in ipairs({ d.an_pre, d.an_post }) do if math.floor((r.TrackFX_GetParam(track, f, 3)) + 0.5) ~= md then r.TrackFX_SetParam(track, f, 3, md) end end



    local ch = 0
    if d.eq == "s3" and P["Stereo link"] and P["Stereo mode"] and (r.TrackFX_GetParamNormalized(track, d.fx, P["Stereo link"])) < 0.995 then
      ch = (r.TrackFX_GetParamNormalized(track, d.fx, P["Stereo mode"])) > 0.5 and 2 or 1
    end
    if r.TrackFX_GetNumParams(track, d.an_pre) < 9 then ch = 0 end

    if k.boost_pair and P["gain mode"] then
      local bm = (r.TrackFX_GetNumParams(track, d.an_pre) >= 11) and (r.TrackFX_GetNumParams(track, d.an_post) >= 11)
        and (r.TrackFX_GetParamNormalized(track, d.fx, P["gain mode"])) > 0.5
      local v7, v8 = bm and k.boost_pair[1] or -1, bm and k.boost_pair[2] or 0
      for _, f in ipairs({ d.an_pre, d.an_post }) do if r.TrackFX_GetNumParams(track, f) >= 11 then
        if math.abs((r.TrackFX_GetParam(track, f, 6)) - v7) > 0.001 then r.TrackFX_SetParam(track, f, 6, v7) end
        if math.floor((r.TrackFX_GetParam(track, f, 7)) + 0.5) ~= v8 then r.TrackFX_SetParam(track, f, 7, v8) end
      end end
    end
    for _, f in ipairs({ d.an_pre, d.an_post }) do if ch > 0 or r.TrackFX_GetNumParams(track, f) >= 9 then
      if math.floor((r.TrackFX_GetParam(track, f, 5)) + 0.5) ~= ch then r.TrackFX_SetParam(track, f, 5, ch) end
    end end
    local function txt(nm) if not P[nm] then return 0 end local _, s = r.TrackFX_GetFormattedParamValue(track, d.fx, P[nm], ""); return n2(s) or 0 end
    local trim = txt(k.trim) + (k.trim2 and txt(k.trim2) or 0)
    local base = 10000000 + id * 100000 + 49152
    local t = d.oek_red or {}
    local boostm = P["gain mode"] and (r.TrackFX_GetParamNormalized(track, d.fx, P["gain mode"])) > 0.5
    local gain = (boostm and k.boost_gain) or k.red_gain or 1
    local raw = {}
    for b = 1, NB do raw[b] = r.gmem_read(base + b - 1) * gain end
    if k.boost_khz and boostm then

      if not k.gkb then
        k.gkb = {}
        local bpo = NB / (math.log(1000) / math.log(2))
        for b = 1, NB do
          local f = 20 * 1000 ^ ((b - 0.5) / NB)
          local sb = math.max(k.boost_sigma or k.red_sigma, k.boost_khz / (f * math.log(2))) * bpo
          local h = math.ceil(3 * sb); local w = {}
          for j = math.max(1, b - h), math.min(NB, b + h) do w[j] = math.exp(-0.5 * ((j - b) / sb) ^ 2) end
          k.gkb[b] = w
        end
      end
      for b = 1, NB do
        local s, w = 0, 0
        for j, g in pairs(k.gkb[b]) do s = s + raw[j] * g; w = w + g end
        t[b] = s / w + trim
      end
    elseif k.red_sigma then
      local sb = k.red_sigma * NB / (math.log(1000) / math.log(2))
      local h = math.ceil(3 * sb)
      if not k.gk then k.gk = {}; for j = -h, h do k.gk[j] = math.exp(-0.5 * (j / sb) ^ 2) end end
      for b = 1, NB do
        local s, w = 0, 0
        for j = -h, h do local q = b + j; if q >= 1 and q <= NB then s = s + raw[q] * k.gk[j]; w = w + k.gk[j] end end
        t[b] = s / w + trim
      end
    else
      for b = 1, NB do t[b] = raw[b] + trim end
    end

    if k.boost_soft and boostm then
      local c = k.boost_soft
      for b = 1, NB do local x = t[b] - trim; if x < 0 then local e2 = math.exp(-2 * x / c); t[b] = -c * (e2 - 1) / (e2 + 1) + trim end end
    end

    if k.boost_release and boostm then
      local now = r.time_precise(); local hold = d.oek_bhold
      local a = (hold and d.oek_bt) and math.exp(-math.max(0, now - d.oek_bt) / k.boost_release) or 0
      if not hold then hold = {}; d.oek_bhold = hold end
      for b = 1, NB do
        local x = t[b] - trim; local h = (hold[b] or 0) * a
        if h < x then x = h end
        hold[b] = x; t[b] = x + trim
      end
      d.oek_bt = now
    else d.oek_bhold = nil end

    if k.boost_detail and boostm then
      local a, c, so = k.boost_detail[1], k.boost_detail[2], k.boost_detail[3]
      if not k.gkd then
        local sb = so * NB / (math.log(1000) / math.log(2)); k.gkd = {}
        for j = -math.ceil(3 * sb), math.ceil(3 * sb) do k.gkd[j] = math.exp(-0.5 * (j / sb) ^ 2) end
      end
      local x = {}
      for b = 1, NB do x[b] = t[b] - trim end
      for b = 1, NB do
        local f = 20 * 1000 ^ ((b - 0.5) / NB)
        local m = math.max(0, math.min(1, (f - 700) / 300))
        if m > 0 then
          local s_, w = 0, 0
          for j, g in pairs(k.gkd) do local q = b + j; if q >= 1 and q <= NB then s_ = s_ + x[q] * g; w = w + g end end
          local S = s_ / w; local dd = x[b] - S
          local e2 = math.exp(2 * dd / c); local th = c * (e2 - 1) / (e2 + 1)
          local v = S + a * th
          t[b] = math.min(0, x[b] + m * (v - x[b])) + trim
        end
      end
    end
    d.oek_red = t

    if ch > 0 then
      local t2, raw2, base2 = d.oek_red2 or {}, {}, 10000000 + id * 100000 + 99400
      for b = 1, NB do raw2[b] = r.gmem_read(base2 + b - 1) * gain end
      for b = 1, NB do
        if k.red_sigma then
          local sb = k.red_sigma * NB / (math.log(1000) / math.log(2)); local h = math.ceil(3 * sb)
          local s, w = 0, 0
          for j = -h, h do local q = b + j; if q >= 1 and q <= NB then s = s + raw2[q] * k.gk[j]; w = w + k.gk[j] end end
          t2[b] = s / w + trim
        else t2[b] = raw2[b] + trim end
      end
      d.oek_red2 = t2
    else d.oek_red2 = nil end
    return t
  end
  O.reduction = reduction

  local pdrag
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if pdrag and (moved or not has[pdrag.guid]) then pdrag = nil end end

















  local FST = {}

  local FX_PTS = { 74, 217, 351, 503, 678, 878, 1100, 1400, 1700, 2000, 2400, 2900, 3400, 4000, 4809 }





  local FX_CAL = { 6, 5.4, 2.5, 0.8, 2.3, 0.5, -0.1, 0.0, -1.4, -0.7, -1.4, -3.4, -3.4, -3.6, -1.7 }
  local FX_LAB = { "LOW", "217", "351", "503", "678", "878", "1.1k", "1.4k", "1.7k", "2.0k", "2.4k", "2.9k", "3.4k", "4.0k", "HIGH" }

  local FX_BR = { { 0, 0.156, "Mud / Thin" }, { 0.171, 0.630, "Honk" }, { 0.700, 0.876, "Nasal" }, { 0.890, 1, "Harsh" } }
  local FX_RLO, FX_RHI = 221, 3990
  local FX_SGHZ, FX_TILT, FX_RNG = 30, 1.5, 42
  local FX_KW = 20
  local FX_FALL = 60


  local FX_HEAD = 0.95
  local FX_EQY = { { -6, 1 }, { -3, 0.883 }, { 0, 0.596 }, { 3, 0.298 }, { 6, 0.128 }, { 12, 0 } }
  local function draw_fixate(track, d, P, k, gx, gy, L, R, T, B, fx_of, hz_of, g)
    local dl, ox, oy, col, u = H.dl(), H.ox(), H.oy(), H.col, H.u
    local red = reduction(track, d, P, k)
    local spec = H.rd_in and H.rd_in(track, d)
    local st = FST[d.guid] or { inp = {}, ch = {}, top = -60, rng = 3, view = "res", sb = {}, eq = {}, kv = {} }
    FST[d.guid] = st
    local now = r.time_precise()
    local dt = math.min(0.2, now - (st.t or now)); st.t = now

    local TB = 12
    for i, nm in ipairs(k.knobs) do
      local v = g(P[nm])
      if st.kv[i] and math.abs(v - st.kv[i]) > 0.0005 then st.view = nm == "Correct Balance" and "eq" or "res" end
      st.kv[i] = v
    end
    for i, v in ipairs({ "res", "eq" }) do
      local x = gx + (i - 1) * GW / 2
      if H.mouse.pressed and not H.busy() and H.hit_rect(x, gy, GW / 2, TB) then st.view = v end
    end
    d.fx_view = st.view

    local nb = red and #red or 0
    local most, loud = 0, -1e9
    for b = 1, nb do
      local c = red[b]
      local h = (st.ch[b] or 0) * math.exp(-dt / 0.25)
      st.ch[b] = math.abs(c) > math.abs(h) and c or h
      most = math.max(most, math.abs(st.ch[b]))
      if spec then
        local hz = 20 * 1000 ^ ((b - 0.5) / nb)
        local v = (spec[b] or -150) + 4.5 * math.log(hz / 1000) / math.log(2)
        st.inp[b] = math.max(v, (st.inp[b] or v) - 20 * dt)
        if hz >= 60 and hz <= 6000 then loud = math.max(loud, st.inp[b]) end
      end
    end
    local want = most > 6 and 12 or (most > 3 and 6 or 3)
    if want > st.rng then st.rng, st.small_t = want, nil
    elseif want < st.rng then
      st.small_t = st.small_t or now
      if now - st.small_t > 2 then st.rng, st.small_t = want, nil end
    else st.small_t = nil end
    local top = 6 * math.ceil(loud / 6)
    st.top = top > st.top and top or math.max(top, st.top - 6 * dt)
    local function band_of(hz) return math.max(1, math.min(math.max(1, nb), math.floor(math.log(math.max(20, hz) / 20) / math.log(1000) * nb) + 1)) end

    local YT = math.floor(oy + u(gy + TB)) + 0.5
    r.ImGui_DrawList_AddLine(dl, L, YT, R, YT, col(0xc3cbd4), 1)
    for i, v in ipairs({ { "res", "Resonance" }, { "eq", "EQ Balance" } }) do
      local x = gx + (i - 1) * GW / 2
      local on = st.view == v[1]
      if on then r.ImGui_DrawList_AddRectFilled(dl, ox + u(x) + 1, oy + u(gy) + 1, ox + u(x + GW / 2) - 1, YT, col(0xe3ecf3)) end
      H.text(x + GW / 4, v[2], 3, on and H.INK or 0x8a9bab, gy + TB / 2 + 0.5, "c")
    end
    local XM = math.floor(ox + u(gx + GW / 2)) + 0.5
    r.ImGui_DrawList_AddLine(dl, XM, T, XM, YT, col(0xc3cbd4), 1)
    if st.view == "res" then




      local S, Bb = YT + 1, oy + u(gy + GH - 15)
      local Ym = math.floor(S + (Bb - S) * 0.45) + 0.5
      local side = H.rd_side and H.rd_side(track, d)

      st.side, st.mid0 = st.side or {}, st.mid0 or {}
      for b = 1, nb do
        if side then local v = side[b] or -150; st.side[b] = math.max(v, (st.side[b] or v) - FX_FALL * dt) end
        if spec then local v = spec[b] or -150; st.mid0[b] = math.max(v, (st.mid0[b] or v) - FX_FALL * dt) end
      end








      local X0, n = math.floor(L), math.max(1, math.floor(R) - math.floor(L))



      local cb, hzc = {}, {}
      for x = 1, n do
        hzc[x] = FX_RLO * (FX_RHI / FX_RLO) ^ ((x - 0.5) / n)
        cb[x] = band_of(hzc[x])
      end
      local function smooth(src)
        if not src then return {} end
        local o = {}
        for x = 1, n do
          local f = hzc[x]
          local b0, b1 = band_of(math.max(20, f - FX_KW * FX_SGHZ)), band_of(f + FX_KW * FX_SGHZ)
          local sw, sv = 0, 0
          for b = b0, b1 do
            local fb = 20 * 1000 ^ ((b - 0.5) / nb)

            local w = 1 / (1 + ((fb - f) / FX_SGHZ) ^ 2)
            sw = sw + w; sv = sv + w * 10 ^ ((src[b] or -150) / 10)
          end
          o[x] = sw > 0 and 10 * math.log(math.max(1e-15, sv / sw), 10) + FX_TILT * math.log(f / 1000, 2) or nil
        end
        return o
      end
      local smi = spec and smooth(st.mid0) or {}
      local sms = side and smooth(st.side) or {}


      local fine = H.rd_fine and H.rd_fine(track, d)
      if fine and spec then
        st.fm, st.fs = st.fm or {}, st.fs or {}
        local pmid, psid, fq = {}, {}, {}
        for i = 1, fine.n do
          local v = fine.mid[i] or -150; st.fm[i] = math.max(v, (st.fm[i] or v) - FX_FALL * dt)
          v = fine.side[i] or -150; st.fs[i] = math.max(v, (st.fs[i] or v) - FX_FALL * dt)
          pmid[i], psid[i] = 10 ^ (st.fm[i] / 10), 10 ^ (st.fs[i] / 10)
          fq[i] = (fine.k0 + i - 1) * fine.sr / 4096
        end
        local df = fine.sr / 4096
        local function smooth_f(pw)
          local o = {}
          for x = 1, n do
            local f = hzc[x]
            local i0 = math.max(1, math.floor((f - FX_KW * FX_SGHZ) / df - fine.k0 + 1))
            local i1 = math.min(fine.n, math.ceil((f + FX_KW * FX_SGHZ) / df - fine.k0 + 1))
            local sw, sv = 0, 0
            for i = i0, i1 do
              local w = 1 / (1 + ((fq[i] - f) / FX_SGHZ) ^ 2)
              sw = sw + w; sv = sv + w * pw[i]
            end
            o[x] = sw > 0 and 10 * math.log(math.max(1e-15, sv / sw), 10) + FX_TILT * math.log(f / 1000, 2) or nil
          end
          return o
        end
        smi = smooth_f(pmid)
        if side then sms = smooth_f(psid) end
        d.fx_fine = fine.n
      end
      local function held(arr, key)
        local hi = -1e9
        for x = 1, n do if arr[x] then hi = math.max(hi, arr[x]) end end
        local t = 3 * math.ceil(hi / 3)
        st[key] = (not st[key] or t > st[key]) and t or math.max(t, st[key] - 6 * dt)
        return st[key]
      end
      local topm, tops = held(smi, "topm"), held(sms, "tops")


      tops = math.max(tops, topm - 24)
      r.ImGui_DrawList_PushClipRect(dl, L, S, R, Bb, true)
      local function lv(v, top) return math.min(1, math.max(0, FX_HEAD * (v - (top - FX_RNG)) / FX_RNG)) end
      local function mix(a, b, f)
        local function ch(s) return (a >> s) & 255, (b >> s) & 255 end
        local o = 0
        for _, s in ipairs({ 16, 8, 0 }) do local p, q = ch(s); o = o | (math.floor(p + (q - p) * f + 0.5) << s) end
        return o
      end
      if red and spec then
        for x = 1, n do
          local X = X0 + x - 1
          local c = st.ch[cb[x]] or 0
          local f = math.min(1, math.abs(c) / st.rng)

          local tc = mix(0x9fbfd9, c > 0 and 0xf0a868 or 0xd98fb8, f)


          local cc, bc = col(tc), col(mix(tc, 0xeef2f6, 0.6))
          local yi = Bb - (Bb - Ym - 1) * lv(smi[x] or -150, topm)
          r.ImGui_DrawList_AddRectFilledMultiColor(dl, X, yi, X + 1, Bb, cc, cc, bc, bc)

          if sms[x] then
            local ys = S + (Ym - 1 - S) * lv(sms[x], tops)
            r.ImGui_DrawList_AddRectFilledMultiColor(dl, X, S, X + 1, ys, bc, bc, cc, cc)
          end
        end
      end
      r.ImGui_DrawList_AddLine(dl, L, Ym, R, Ym, col(0xc3cbd4), 1)
      r.ImGui_DrawList_PopClipRect(dl)
      H.text(gx + 4, "Side", 3, 0x8a9bab, gy + TB + 6)
      H.text(gx + 4, "Mid", 3, 0x8a9bab, gy + GH - 21)

      if red then
        local ym = (Ym - oy) / (u(1000) / 1000)
        H.text(gx + GW - 4, ("%d dB"):format(st.rng), 3, 0x6d8496, ym + 6, "r")
        local sx = gx + GW - 30
        r.ImGui_DrawList_AddRectFilled(dl, ox + u(sx), oy + u(ym + 3), ox + u(sx + 6), oy + u(ym + 9), col(0xf0a868))
      else
        H.text(gx + 28, "Reduction: off", 3, 0x5f7585, gy + TB + 6)
      end

      local yb = math.floor(oy + u(gy + GH - 12)) + 0.5
      for _, br in ipairs(FX_BR) do
        local x0, x1 = gx + 3 + br[1] * (GW - 6), gx + 3 + br[2] * (GW - 6)
        local X0, X1 = math.floor(ox + u(x0)) + 0.5, math.floor(ox + u(x1)) + 0.5
        r.ImGui_DrawList_AddLine(dl, X0, yb - u(3), X0, yb, col(0x8a9bab), 1)
        r.ImGui_DrawList_AddLine(dl, X0, yb, X1, yb, col(0x8a9bab), 1)
        r.ImGui_DrawList_AddLine(dl, X1, yb - u(3), X1, yb, col(0x8a9bab), 1)
        H.text((x0 + x1) / 2, br[3], 3, 0x6d8496, gy + GH - 5, "c")
      end
      return
    end

    local npt = #FX_PTS
    local function px_x(i) return fx_of(FX_PTS[i]) end

    local function stretch(i)
      local a = i > 1 and fxhz((fxx(FX_PTS[i - 1]) + fxx(FX_PTS[i])) / 2) or 60
      local b = i < npt and fxhz((fxx(FX_PTS[i]) + fxx(FX_PTS[i + 1])) / 2) or 6000
      return band_of(a), band_of(b)
    end
    local src, eqv, ref = {}, {}, {}
    local RN = { "Low" }
    for i = 2, 14 do RN[i] = tostring(i) end
    RN[15] = "High"
    for i = 1, npt do
      local p = P["Balance Ref Shape " .. RN[i]]
      ref[i] = p and (-48 + 96 * g(p)) or 0
      if red and spec then
        local b0, b1 = stretch(i)
        local s, n = 0, 0
        for b = b0, b1 do s = s + 10 ^ ((spec[b] or -150) / 10); n = n + 1 end
        src[i] = 10 * math.log(math.max(1e-15, s / n), 10)


        local fb = math.log(FX_PTS[i] / 20) / math.log(1000) * nb + 0.5
        local j = math.max(1, math.min(nb - 1, math.floor(fb))); local f = fb - j
        eqv[i] = -((red[j] or 0) * (1 - f) + (red[j + 1] or 0) * f)
      end
    end
    local SB0, SB1 = gy + TB + 3, gy + TB + 41
    local EQ0, EQ1 = gy + TB + 51, gy + GH - 18
    local function sby(db) return SB0 + (SB1 - SB0) * (12 - math.max(-12, math.min(12, db))) / 24 end
    local function eqy(db) return EQ0 + (EQ1 - EQ0) * lin(FX_EQY, math.max(-6, math.min(12, db))) end
    for _, v in ipairs({ { 6, 0 }, { 0, 1 }, { -6, 0 } }) do
      local Y = math.floor(oy + u(sby(v[1]))) + 0.5
      r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(v[2] == 1 and 0xaebfcc or 0xdde6ed), 1)
    end
    for _, v in ipairs({ 6, 3, 0, -3 }) do
      local Y = math.floor(oy + u(eqy(v))) + 0.5
      r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(v == 0 and 0xaebfcc or 0xdde6ed), 1)
    end

    H.text(gx + GW - 4, "Spectral balance", 3, 0x8a9bab, gy + TB + 5, "r")
    H.text(gx + GW - 4, "Midrange EQ", 3, 0x8a9bab, EQ0 - 4, "r")

    local function curve(vals, yf, lc, fill0)
      local pts, prev = {}, nil
      local x1, xn = ox + u(px_x(1)), ox + u(px_x(npt))
      for X = math.floor(x1), math.floor(xn) do
        local q = (X - x1) / (xn - x1) * (npt - 1)
        local i = math.min(npt - 1, math.floor(q)); local f = q - i
        local function v(j) return vals[math.max(1, math.min(npt, j + 1))] end
        local p0, p1, p2, p3 = v(i - 1), v(i), v(i + 1), v(i + 2)
        local y = p1 + 0.5 * f * (p2 - p0 + f * (2 * p0 - 5 * p1 + 4 * p2 - p3 + f * (3 * (p1 - p2) + p3 - p0)))
        local Y = oy + u(yf(y))
        if fill0 then
          local Z0 = oy + u(yf(0))
          r.ImGui_DrawList_AddRectFilled(dl, X, math.min(Y, Z0), X + 1, math.max(Y, Z0), col(y >= 0 and 0xecd2e1 or 0xf6dcc4))
        end
        if prev then r.ImGui_DrawList_AddLine(dl, X - 0.5, prev, X + 0.5, Y, col(lc), 1.3 * H.LNp()) end
        prev = Y
      end
    end

    local mr, ms = 0, 0
    for i = 1, npt do mr = mr + ref[i] / npt end
    if red and spec then
      for i = 1, npt do ms = ms + src[i] / npt end
      local bal = {}
      for i = 1, npt do
        local v = (src[i] - ms) - (ref[i] - mr) - FX_CAL[i]

        st.sb[i] = (st.sb[i] or v) + (v - (st.sb[i] or v)) * math.min(1, dt / 3)
        bal[i] = st.sb[i]
        st.eq[i] = (st.eq[i] or eqv[i]) + (eqv[i] - (st.eq[i] or eqv[i])) * math.min(1, dt / 1)
      end
      curve(bal, sby, 0x2f8fb0)
      curve(st.eq, eqy, 0x4f7fa3, true)
      for i = 1, npt do
        local X, Y = math.floor(ox + u(px_x(i))) + 0.5, math.floor(oy + u(eqy(st.eq[i]))) + 0.5
        r.ImGui_DrawList_AddCircleFilled(dl, X, Y, u(2.5), col(0x4f7fa3), 0)
        r.ImGui_DrawList_AddCircleFilled(dl, X, Y, u(2.5) - H.LNp(), col(H.WHITE), 0)
      end
      d.fx_eq = st.eq; d.fx_bal = bal
    else
      H.text(gx + 6, "Reduction: off", 3, 0x5f7585, (SB0 + SB1) / 2)
    end

    for i = 1, npt, 2 do
      if red and spec then H.text(px_x(i), ("%.1f"):format(st.eq[i]), 3, 0x4f7fa3, gy + GH - 13, "c") end
      H.text(px_x(i), FX_LAB[i], 3, 0x8a9bab, gy + GH - 5, "c")
    end
  end

  O.OPT_W = 66
  function O.extra(d)
    local k = d.eq and D[d.eq]
    return (k and k.opts) and (k.opt_cols or 1) * (O.OPT_W + 4) + 14 or 0
  end
  function O.draw(track, d, x0)
    local k = D[d.eq]


    local _, fxn = r.TrackFX_GetFXName(track, d.fx, "")
    if O.kind(fxn or "") ~= d.eq then return end
    local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
    local col, mouse = H.col, H.mouse
    local P = params(track, d.fx, d.eq)
    local function g(p) return p and r.TrackFX_GetParamNormalized(track, d.fx, p) or 0 end
    local bands = k.bands(P, g)
    local gx, gy = x0 + GX, H.M + 26
    local function fx_of(hz) return gx + 1 + k.x(hz) * (GW - 2) end
    local function fy_of(db) return gy + 1 + lin(k.y, db) * (GH - 2) end
    local YI = d.oek_yi or inv(k.y); d.oek_yi = YI
    local Zs = u(10000) / 10000
    local function hz_of(px) return k.hz(((px - ox) / Zs - gx - 1) / (GW - 2)) end
    local function db_of(py) return lin(YI, ((py - oy) / Zs - gy - 1) / (GH - 2)) end
    local function ry_of(red)
      if k.red_px then return fy_of(-red * k.red_px) end
      return fy_of(-red * k.red2)
    end
    d.eqmap = { fx_of = fx_of, fy_of = fy_of, ry_of = ry_of }
    H.cell(x0 + 8, H.M + 22, 240, 126); H.cell(x0 + 254, H.M + 22, 112, 126)
    H.wc(true); H.cell(gx, gy, GW, GH); H.wc(nil)
    local L, R, T, B = ox + u(gx) + 1, ox + u(gx + GW) - 1, oy + u(gy) + 1, oy + u(gy + GH) - 1
    local boost_k = d.eq == "sp" and P["gain mode"] and g(P["gain mode"]) > 0.5
    if k.signed then
      draw_fixate(track, d, P, k, gx, gy, L, R, T, B, fx_of, hz_of, g)
    else
    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)

    local red = reduction(track, d, P, k)
    local delta = k.delta and P[k.delta] and g(P[k.delta]) > 0.5
    local boost = d.eq == "sp" and P["gain mode"] and g(P["gain mode"]) > 0.5
    if red and not delta then



      local fillc = boost and 0xd9b3c8ff or 0xa5c0d4ff
      local lq = math.log(1000)
      local red2 = d.oek_red2
      local function at(q, rr)
        rr = rr or red
        local i = math.floor(q); local f = q - i
        local function v(j) j = math.max(0, math.min(NB - 1, j)); return rr[j + 1] end
        local p0, p1, p2, p3 = v(i - 1), v(i), v(i + 1), v(i + 2)
        return p1 + 0.5 * f * (p2 - p0 + f * (2 * p0 - 5 * p1 + 4 * p2 - p3 + f * (3 * (p1 - p2) + p3 - p0)))
      end
      local Y0 = math.floor(oy + u(ry_of(0)) + 0.5)
      for X = math.floor(L), math.floor(R) - 1 do
        local hz = hz_of(X + 0.5)
        local v = 0


        local hzc = math.max(20, math.min(20000, hz))
        do
          v = at(NB * math.log(hzc / 20) / lq - 0.5)


          if not k.signed then v = boost and math.min(0, v) or math.max(0, v - 0.2) end
        end
        local Y = math.max(T, math.min(B, oy + ry_of(v) * Zs))
        if red2 and not k.signed then



          local v2 = 0
          v2 = math.max(0, at(NB * math.log(hzc / 20) / lq - 0.5, red2) - 0.2)
          local Y2 = math.max(T, math.min(B, oy + u(ry_of(v2))))
          local ya, yb = math.floor(math.min(Y, Y2) + 0.5), math.floor(math.max(Y, Y2) + 0.5)
          if yb > ya then r.ImGui_DrawList_AddRectFilled(dl, X, ya, X + 1, yb, 0xc5d8e9ff) end
          Y = math.max(Y, Y2)
        end
        if k.signed then

          if math.abs(v) > 0.2 then
            local y = math.floor(Y + 0.5)
            r.ImGui_DrawList_AddRectFilled(dl, X, math.min(y, Y0), X + 1, math.max(y, Y0), v > 0 and 0xa5c0d4ff or 0xd9b3c8ff)
          end
        elseif red2 then
          r.ImGui_DrawList_AddRectFilled(dl, X, math.floor(Y + 0.5), X + 1, B, fillc)
        else

          local yi = math.floor(Y); local cov = yi + 1 - Y
          r.ImGui_DrawList_AddRectFilled(dl, X, yi + 1, X + 1, B, fillc)
          if cov > 0.02 then r.ImGui_DrawList_AddRectFilled(dl, X, yi, X + 1, yi + 1, (fillc & 0xffffff00) | math.floor(cov * 255 + 0.5)) end
        end
      end
    end

    for _, t in ipairs(k.xlab) do
      local X = math.floor(ox + u(fx_of(t[1]))) + 0.5
      r.ImGui_DrawList_AddLine(dl, X, T, X, B, col(t[2]:find("k") == 2 and 0xc8d6e0 or 0xdde6ed), 1)
    end
    for _, db in ipairs(k.ylab) do
      local Y = math.floor(oy + u(fy_of(db))) + 0.5
      r.ImGui_DrawList_AddLine(dl, L, Y, R, Y, col(db == 0 and 0xaebfcc or 0xdde6ed), 1)
    end

    local key = { ("%d|%d|%d|%d"):format(math.floor(L), math.floor(R), math.floor(oy), u(1000)) }
    for _, b in ipairs(bands) do
      if not (b.shape and b.hz and b.db and b.q) then
        d.oek_bad = ("band %s: shape %s hz %s db %s q %s"):format(tostring(b.i), tostring(b.shape), tostring(b.hz), tostring(b.db), tostring(b.q))
        return
      end
      key[#key + 1] = ("%s%d:%.6g:%.6g:%.6g:%s:%s"):format(b.on and "+" or "-", b.shape, b.hz, b.db, b.q, tostring(b.slope), tostring(b.band_shelf))
    end
    key = table.concat(key, "|")
    if not d.oek_geo or d.oek_geo.key ~= key then
      local pts = {}
      for X = math.floor(L), math.floor(R) do
        local hz = hz_of(X + 0.5)
        local s = 0
        for _, b in ipairs(bands) do s = s + band_db(b, hz) end



        local y = fy_of(s)
        local y1, y2 = k.y[1], k.y[#k.y]
        if s < y1[1] then y = fy_of(y1[1]) + (y1[1] - s) * (fy_of(y1[1]) - fy_of(k.y[2][1])) / (k.y[2][1] - y1[1])
        elseif s > y2[1] then y = fy_of(y2[1]) - (s - y2[1]) * (fy_of(k.y[#k.y - 1][1]) - fy_of(y2[1])) / (y2[1] - k.y[#k.y - 1][1]) end
        pts[#pts + 1] = X; pts[#pts + 1] = math.max(T - 6, math.min(B + 6, oy + y * Zs))
      end
      d.oek_geo = { key = key, arr = reaper.new_array(pts), n = #pts }
    end
    r.ImGui_DrawList_AddPolyline(dl, d.oek_geo.arr, col(H.INK), 0, 1.5 * H.LNp())

    local sel = O.sel[d.guid] or 1
    local hit
    d.eqpts = {}
    for _, b in ipairs(bands) do
      local cx, cy = fx_of(b.hz), fy_of(b.flat and 0 or b.db)
      local X, Y = math.floor(ox + u(cx)) + 0.5, math.floor(oy + u(cy)) + 0.5
      r.ImGui_DrawList_AddCircleFilled(dl, X, Y, u(6), col(b.on and H.INK or H.PALE), 0)
      r.ImGui_DrawList_AddCircleFilled(dl, X, Y, u(6) - H.LNp(), col(b.i == sel and H.BLUE or H.WHITE), 0)
      H.center_text(X, Y, tostring(b.i), 3, b.i == sel and H.WHITE or (b.on and H.INK or 0x8fa2b0))
      d.eqpts[#d.eqpts + 1] = { i = b.i, cx = cx, cy = cy }
      if H.hit_circle(cx, cy, 7) then hit = b end
    end
    r.ImGui_DrawList_PopClipRect(dl)

    for _, t in ipairs(k.xlab) do H.text(fx_of(t[1]), t[2], 3, 0x6d8496, gy + GH - 6, "c") end
    for _, db in ipairs(k.ylab) do
      local under_pt = false
      for _, q in ipairs(d.eqpts or {}) do if q.cx > gx + GW - 22 and math.abs(q.cy - fy_of(db)) < 10 then under_pt = true end end
      if not under_pt then H.text(gx + GW - 3, (db > 0 and "+" or "") .. db, 3, 0x6d8496, fy_of(db), "r") end
      if db < 0 and k.red2 then H.text(gx + GW - 22, ("%g"):format(db / k.red2), 3, 0x4f8ab8, fy_of(db), "r") end
    end
    if k.rlab then for _, rd in ipairs(k.rlab) do H.text(gx + GW - 22, tostring(rd), 3, 0x4f8ab8, ry_of(-rd), "r") end end
    if delta then H.text(gx + 6, "delta", 3, 0x4f8ab8, gy + 8) end
    if not red then H.text(gx + 6, "Reduction: off", 3, 0x5f7585, gy + 8) end

    if mouse.pressed and not H.busy() and hit then
      O.sel[d.guid] = hit.i; sel = hit.i
      pdrag = { guid = d.guid, i = hit.i, x0 = mouse.x, y0 = mouse.y, hz0 = hit.hz, db0 = hit.db, moved = false }
      mouse.pressed = false
    end
    local function set_band(b, hz, db)
      if b.pf then H.set(track, d.fx, b.pf, math.max(0, math.min(1, k.freq_v(hz)))) end
      if b.pg and not b.flat then H.set(track, d.fx, b.pg, math.max(0, math.min(1, k.sens_v(db)))) end
    end
    if pdrag and pdrag.guid == d.guid then
      local b
      for _, x in ipairs(bands) do if x.i == pdrag.i then b = x end end
      if b then
        local dx, dy = mouse.x - pdrag.x0, mouse.y - pdrag.y0
        if math.abs(dx) + math.abs(dy) > 0 then pdrag.moved = true end
        if pdrag.moved then
          local hz = math.max(20, math.min(20000, hz_of(ox + u(fx_of(pdrag.hz0)) + dx)))
          local db = db_of(oy + u(fy_of(pdrag.db0)) + dy)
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
        if b.i == sel and b.pq then
          local qf = b.qf or k.q
          local v0 = g(b.pq)

          local want = qf(v0) * (wh > 0 and 1.1 or 1 / 1.1)
          local lo, hi = 0, 1
          for _ = 1, 30 do local m = (lo + hi) / 2; if qf(m) < want then lo = m else hi = m end end
          r.Undo_BeginBlock2(0)
          H.set(track, d.fx, b.pq, (lo + hi) / 2)
          r.Undo_EndBlock2(0, ("Tobo FX Rack: %s band %d width"):format(d.name, b.i), 2)
        end
      end
    end
    end



    local kx = x0 + 258
    local dd = { fx = d.fx, name = d.name }
    for i, nm in ipairs(k.knobs) do
      local p = P[nm]
      if d.eq == "sp" and nm == "depth" then p = boost_k and P["boost depth"] or P["cut depth"] end
      local cx, cy = kx + 26 + ((i - 1) % 2) * 52, H.M + 46.5 + ((i - 1) // 2) * 40.5
      if p then
        H.text(cx, (k.klabel and k.klabel[nm] or nm):upper(), 3, H.INK, cy - 17, "c")
        local v = H.knob_control(track, dd, { p = p, name = nm }, cx, cy)
        H.knob(cx, cy, v, H.WHITE, nil, nil, 7.5)
        local _, s = r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")
        H.text(cx, s, 3, H.INK, cy + 13, "c")
      end
    end

    if k.opts and H.FO then
      local enabled = r.TrackFX_GetEnabled(track, d.fx)


      local rows, sum = {}, 0
      for _, nm in ipairs(k.opts) do
        local c = P[nm] and H.FO.choices(track, d, P[nm])
        if c then
          local q = rows[#rows]
          if not c.tog and q and not q.tog and #q < (k.opt_cols or 1) then q[#q + 1] = nm
          else rows[#rows + 1] = { nm, tog = c.tog, h = c.tog and 12 or 21 }; sum = sum + rows[#rows].h end
        end
      end
      local gap = #rows > 1 and math.min(20, (GH - sum) / (#rows - 1)) or 0
      local y, w1 = gy, O.OPT_W
      H.cell(x0 + 372, H.M + 22, (k.opt_cols or 1) * (w1 + 4) + 8, 126)
      for _, q in ipairs(rows) do
        for i, nm in ipairs(q) do
          H.FO.choice(track, d, P[nm], x0 + 378 + (i - 1) * (w1 + 4), y, q.tog and (k.opt_cols or 1) * (w1 + 4) - 4 or w1, nm, enabled)
        end
        y = y + q.h + gap
      end
    end
  end
  return O
end
