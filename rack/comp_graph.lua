-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)














local r = reaper
return function(H)
  local C = { mode = {}, style_open = nil }
  local u, M = H.u, H.M



  local SPAN = 4.0
  local GX, GW, GY, GH = 8, 272, 20, 68




  C.RX = GX + GW + 26
  C.W = C.RX + 72 + 8


  if H.uni then GX, GW, GY, GH = 12, 268, 26, 58; C.RX = 314; C.W = 400 end






  local D = {
    { kind = "pc3", match = "Pro%-C 3",
      big = { { "Threshold" }, { "Ratio" }, { "Attack" }, { "Release" } },
      small = { { "Knee" }, { "Range" }, { "Lookahead" }, { "Hold" } },
      list = "Style", toggles = { "Auto Gain" }, knob = { "Dry Gain", "Dry" }, thr = { "Threshold" }, wet = { "Dry Gain", "dry" },
      makeup = "Auto Gain" },
    { kind = "pc2", match = "Pro%-C 2",
      big = { { "Threshold" }, { "Ratio" }, { "Attack" }, { "Release" } },
      small = { { "Knee" }, { "Range" }, { "Lookahead" }, { "Hold" } },
      list = "Style", toggles = { "Auto Gain" }, knob = { "Dry Gain", "Dry" }, thr = { "Threshold" }, wet = { "Dry Gain", "dry" },
      makeup = "Auto Gain" },
    { kind = "ssl2", match = "SSL Native Bus Compressor 2",
      big = { { "Threshold" }, { "Ratio" }, { "Attack" }, { "Release" } },
      small = { { "Makeup Gain", "Makeup" }, { "Sidechain HPF", "S/C HPF" } },
      list = "Oversampling", toggles = { "External S/C" }, knob = { "Dry/Wet Mix", "Mix" },
      units = { Threshold = " dB", Attack = " ms", ["Makeup Gain"] = " dB", ["Dry/Wet Mix"] = " %" }, thr = { "Threshold" },
      wet = { "Dry/Wet Mix", "mix" } },
    { kind = "tdr6", match = "TDR Limiter 6",
      big = { { "Peak Lim Gain", "Gain" }, { "Peak Lim Threshold", "Threshold" }, { "Peak Lim Release", "Release" }, { "Output Ceiling TP", "Ceiling" } },
      small = { { "Comp Thresh", "Comp" }, { "Clipper Threshold", "Clip" }, { "HF Lim Threshold", "HF Lim" }, { "Peak Lim Focus", "Focus" } },
      list = "Quality", toggles = { "Peak Lim Enabled", "Clipper Enabled" }, thr = { "Output Ceiling TP" },
      gain = { "Comp Gain", "Peak Lim Gain", "Clipper Gain", "Output Drive" } },

    { kind = "pl2", match = "Pro%-L 2",
      big = { { "Gain" }, { "Attack" }, { "Release" }, { "Output Level", "Ceiling" } },
      small = { { "Lookahead" }, { "Channel Link Transients", "Link Tr" }, { "Channel Link Release", "Link Rel" } },
      list = "Style", toggles = { "True Peak Limiting", "Unity Gain" }, thr = { "Output Level" },



      gain = { "Gain", "Output Level" }, unity = { "Unity Gain", "Gain" }, learn = "lift",

      style = "pl2",


      span = function(v) return (v >= 0.4 and v < 0.8) and 29.5 or 7.4 end, span_p = "Display Mode" },
    { kind = "oclip", match = "Orange Clip",
      big = { { "Input Level", "Input" }, { "Threshold" }, { "Input Ceiling", "Ceiling" }, { "Output Level", "Output" } },
      small = { { "Dry Level", "Dry" }, { "Wet Level", "Wet" } }, units = { Threshold = " dB", ["Input Ceiling"] = " dB" },
      list = "Oversampling Type", toggles = { "Multi-band", "Input/Output Link" }, gain = { "Input Level", "Output Level" },
      wet = { "Dry Level", "dry" },

      bands = { on = "Multi-band", names = { "Low", "Mid", "High" }, xo = { "Low Crossover Freq", "High Crossover Freq" },
                small = { { "Input Level", "Input" }, { "Output Level", "Output" }, { "Dry Level", "Dry" }, { "Wet Level", "Wet" } } } },
    { kind = "vulf", match = "Vulf Compressor",
      big = { { "Compression Amount", "Comp" }, { "Input Gain", "Input" }, { "Output Gain", "Output" }, { "Master Mix", "Mix" } },
      small = { { "Comp Attack Time Constant", "Attack" }, { "Comp Release Time Constant", "Release" }, { "Wow/Flutter Amount", "Wow" }, { "Lo-Fi Amount", "Lo-Fi" } },
      list = "Lo-Fi Type", toggles = { "Comp Stereo Link" }, wet = { "Master Mix", "mix" }, makeup = true },
    { kind = "la210", match = "LA%-210",
      big = { { "Input" }, { "Comp" }, { "Clip" }, { "Output" } },
      small = { { "Tape" }, { "Tone" }, { "Speed Limit", "Speed" } },
      list = "Ordering", makeup = true },
    { kind = "khcomp", match = "kHs Compressor",
      big = { { "Threshold" }, { "Ratio" }, { "Attack" }, { "Release" } },
      small = { { "Makeup" } }, list = "Mode", thr = { "Threshold" }, makeup = true },
    { kind = "khlim", match = "kHs Limiter",
      big = { { "Input gain", "Input" }, { "Threshold" }, { "Release" }, { "Output gain", "Output" } },
      thr = { "Threshold" }, gain = { "Input gain", "Output gain" } },
    { kind = "khclip", match = "kHs Clipper",
      big = { { "Input gain", "Input" }, { "Threshold" }, { "Knee" }, { "Output gain", "Output" } },
      thr = { "Threshold" }, gain = { "Input gain", "Output gain" } },
    { kind = "khdyn", match = "kHs Dynamics",
      big = { { "Low Threshold", "Low Thr" }, { "Low Ratio", "Low Ratio" }, { "High Threshold", "High Thr" }, { "High Ratio", "High Ratio" } },
      small = { { "Attack" }, { "Release" }, { "Knee" }, { "Mix" } },
      thr = { "High Threshold", "Low Threshold" }, gain = { "In Gain", "Out Gain" }, wet = { "Mix", "mix" } },
    { kind = "khcompact", match = "kHs Compactor",
      big = { { "Threshold" }, { "Range" }, { "Attack" }, { "Release" } },
      small = { { "Hold" }, { "Stereo" }, { "Mix" } }, list = "Mode", thr = { "Threshold" }, wet = { "Mix", "mix" } },
    { kind = "khgate", match = "kHs Gate",
      big = { { "Threshold" }, { "Attack" }, { "Hold" }, { "Release" } },
      small = { { "Tolerance" }, { "Range" } }, toggles = { "Look-ahead", "Flip" }, thr = { "Threshold" } },
    { kind = "khtrans", match = "kHs Transient Shaper",
      big = { { "Attack" }, { "Pump" }, { "Sustain" }, { "Speed" } }, toggles = { "Clip" } },



    { kind = "tqlim", match = "Turquoise Limiter",
      big = { { "Input Gain", "Input" }, { "Limit" }, { "Release" }, { "Output" } },
      toggles = { "TPL", "Maximizer" }, thr = { "Limit" }, gain = { "Input Gain", "Output" },
      units = { ["Input Gain"] = " dB", Limit = " dB", Release = " ms", Output = " dB" } },








    { kind = "rcmp", match = "ReaComp",
      big = { { "Threshold" }, { "Ratio" }, { "Attack" }, { "Release" } },
      small = { { "Knee" }, { "Pre-comp", "Pre-comp" }, { "RMS size", "RMS" }, { "Lowpass", "S/C LP" } },
      toggles = { "Auto Make Up Gain", "Auto Release" }, knob = { "Dry", "Dry" }, thr = { "Threshold" },
      wet = { "Dry", "dry" }, makeup = "Auto Make Up Gain",
      units = { Threshold = " dB", Ratio = ":1", Attack = " ms", Release = " ms", Knee = " dB", ["Pre-comp"] = " ms",
        ["RMS size"] = " ms", Lowpass = " Hz", Dry = " dB" } },
    { kind = "rlim", match = "ReaLimit",
      big = { { "Threshold" }, { "Ceiling" }, { "Release" } },
      thr = { "Threshold", "Ceiling" }, gain = { "Ceiling" }, gain_neg = { "Threshold" },
      units = { Threshold = " dB", Ceiling = " dB", Release = " dB/s" },



      learn = false,


      style = "rl", span = 4.7 },



    { kind = "s1175", match = "1175 ",
      big = { { "Threshold (dB)", "Threshold" }, { "Attack (uS)", "Attack" }, { "Release (mS)", "Release" }, { "Gain (dB)", "Gain" } },
      list = "Ratio", knob = { "Mix (%)", "Mix" }, thr = { "Threshold (dB)" }, gain = { "Gain (dB)" }, wet = { "Mix (%)", "mix" },
      grbar = true,
      units = { ["Threshold (dB)"] = " dB", ["Attack (uS)"] = " us", ["Release (mS)"] = " ms", ["Gain (dB)"] = " dB", ["Mix (%)"] = " %" } },




    { kind = "eh1", match = "Event Horizon Clipper",
      big = { { "Threshold (dB)", "Threshold" }, { "Ceiling (dB)", "Ceiling" }, { "Soft Clip (dB)", "Soft Clip" } },
      thr = { "Ceiling (dB)" }, gain = { "Ceiling (dB)" }, gain_neg = { "Threshold (dB)" },
      units = { ["Threshold (dB)"] = " dB", ["Ceiling (dB)"] = " dB", ["Soft Clip (dB)"] = " dB" } },



    { kind = "stc", match = "Saike Tight Compressor",
      big = { { "Threshold (dB)", "Threshold" }, { "Ratio (-)", "Ratio" }, { "Attack (-)", "Attack" }, { "Release (-)", "Release" } },
      small = { { "Knee (dB)", "Knee" }, { "Pre-Gain", "Pre" }, { "Post-Gain", "Post" }, { "Oversampling factor", "OS" } },
      list = "Topology", toggles = { "Auto make-up gain", "Link Stereo" }, knob = { "Dry/Wet", "Dry/Wet" },
      thr = { "Threshold (dB)" }, gain = { "Pre-Gain", "Post-Gain" }, wet = { "Dry/Wet", "one" }, makeup = "Auto make-up gain",
      curve = { thr = "Threshold (dB)", ratio = "Ratio (-)", knee = "Knee (dB)", pre = "Pre-Gain" },
      units = { ["Threshold (dB)"] = " dB", ["Knee (dB)"] = " dB", ["Pre-Gain"] = " dB", ["Post-Gain"] = " dB", ["Oversampling factor"] = "x" } },
    { kind = "eh2", match = "Event Horizon Limiter",
      big = { { "Threshold" }, { "Ceiling" }, { "Release (ms) (0=auto)", "Release" } },
      thr = { "Ceiling" }, gain = { "Ceiling" }, gain_neg = { "Threshold" },
      units = { Threshold = " dB", Ceiling = " dB", ["Release (ms) (0=auto)"] = " ms" } },
  }
  local BY = {}
  for _, k in ipairs(D) do BY[k.kind] = k end
  C.D = BY

  function C.kind(name)
    for _, k in ipairs(D) do if name:find(k.match) then return k.kind end end
  end

  function C.bands_kind(name)
    local k = C.kind(name)
    return k and BY[k].bands ~= nil
  end
  function C.on(d)
    if d.comp == nil then
      d.comp = C.kind(d.name or "") or false


      local T = FXRACK_TEST
      if d.comp and T and T.knobs and T.knobs[d.comp] and C.mode[d.guid] == nil then C.mode[d.guid] = "knobs" end
    end
    return d.comp and C.mode[d.guid] ~= "knobs"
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
  local function shown(track, d, P, nm)
    return P[nm] and select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, P[nm], "")) or ""
  end

  local function num(s)
    s = s:gsub("\226\136\146", "-")
    return tonumber(s:match("[-+]?%d+%.?%d*"))
  end
  C.num = num

  local lists = {}
  local function style_list(track, fx, p, key)
    if lists[key] then return lists[key] end
    local t = {}
    local last
    for i = 0, 200 do
      local v = i / 200
      local _, s = r.TrackFX_FormatParamValueNormalized(track, fx, p, v, "")
      if s ~= last then t[#t + 1] = { name = s, lo = v }; last = s end
      t[#t].hi = v
    end
    lists[key] = t
    return t
  end




  local hist = {}


  local function slices(track, d, m, out, st)
    if H.rms_of(track, d) <= -149 then return nil end
    if r.TrackFX_GetNumParams(track, m) < 17 then
      out[#out + 1] = { v = H.rms_of(track, d) }; return 0
    end
    local c = math.floor((r.TrackFX_GetParam(track, m, 13)) + 0.5)
    local last = st[m] or c
    st[m] = c
    local n = math.min(8, (c - last) % 1000000)
    for j = n - 1, 0, -1 do
      out[#out + 1] = { k = c - 1 - j, v = (r.TrackFX_GetParam(track, m, 5 + (c - 1 - j) % 8)) }
    end
    return n
  end
  local function trim(list, now, span)
    local k = 0
    while list[k + 1] and list[k + 1].t < now - (span or SPAN) - 0.2 do k = k + 1 end
    if k > 0 then table.move(list, k + 1, #list, 1); for i = #list - k + 1, #list do list[i] = nil end end
  end


  local function exact(track, d, P, K)
    if not K.wet then return true end
    local s = shown(track, d, P, K.wet[1])

    if K.wet[2] == "dry" then return s == "" or s:upper():find("INF") or s:lower():find("off") or num(s) == 0 end
    local v = num(s)

    if K.wet[2] == "one" then return not v or v >= 0.999 end
    return not v or v >= 99.9
  end

  local function gain_of(track, d, P, K)
    local g = 0
    local skip = K.unity and P[K.unity[1]] and r.TrackFX_GetParamNormalized(track, d.fx, P[K.unity[1]]) > 0.5 and K.unity[2]
    for _, nm in ipairs(K.gain or {}) do if nm ~= skip then g = g + (num(shown(track, d, P, nm)) or 0) end end

    for _, nm in ipairs(K.gain_neg or {}) do g = g - (num(shown(track, d, P, nm)) or 0) end
    return g
  end
  local function sample(track, d, gr, P, K)
    local h = hist[d.guid] or { gr = {}, inp = {}, out = {}, loud = {}, seen = {}, inmap = {}, off = 0 }
    hist[d.guid] = h
    local now = H.now()
    h.span = type(K.span) == "number" and K.span
      or K.span and P[K.span_p] and K.span((r.TrackFX_GetParamNormalized(track, d.fx, P[K.span_p]))) or SPAN
    local so, si = {}, {}
    local no = d.lvl and slices(track, d, d.lvl, so, h.seen)
    local pd = H.in_meter(track, d)
    local ni = pd and slices(track, pd, pd.lvl, si, h.seen)




    local ref = (so[#so] and so[#so].k) and so[#so] or ((si[#si] and si[#si].k) and si[#si])
    if ref and (not h.base or math.abs(h.base + (ref.k + 1) * 0.005 - now) > 0.25) then
      h.base = now - (ref.k + 1) * 0.005; h.resync = (h.resync or 0) + 1
      h.inmap = {}
      h.env = {}



      local _, pdc = r.TrackFX_GetNamedConfigParm(track, d.fx, "pdc")
      h.skip = ref.k + math.ceil((tonumber(pdc) or 0) / 220) + 2
    end
    local function stamp(s) s.t = s.k and h.base + (s.k + 1) * 0.005 or now; return s end


    local fall = K.style == "pl2" and C.PL2.fall or nil
    h.env = h.env or {}
    local function env(key, s)
      if not fall or not s.k then return s end
      local e = h.env[key]
      local v = s.v
      if e and s.k > e.k then v = math.max(v, e.v - (key == "g" and C.PL2.gfall or fall) * (s.k - e.k)) end
      h.env[key] = { k = s.k, v = v }
      return { k = s.k, t = s.t, v = v }
    end
    for _, s in ipairs(si) do h.inp[#h.inp + 1] = env("i", stamp(s)); if s.k then h.inmap[s.k] = s.v end end
    for _, s in ipairs(so) do h.out[#h.out + 1] = env("o", stamp(s)) end
    if FXRACK_TEST and FXRACK_TEST.raw_pairs then
      h.rin, h.rout = h.rin or {}, h.rout or {}
      for _, s in ipairs(si) do if s.k then h.rin[s.k] = s.v end end
      for _, s in ipairs(so) do if s.k then h.rout[s.k] = s.v end end
    end
    if not ni and no then
      for _, s in ipairs(so) do h.inp[#h.inp + 1] = { t = s.t, v = s.v + gr } end
    end
    local paired = 0
    local pairing = ni and no and exact(track, d, P, d.cd)
    if pairing then
      local g = gain_of(track, d, P, d.cd)





      local raw


      local mk = d.cd.makeup


      if gr > 0.05 then h.reports = true end
      local mk_on = not h.reports and (mk == true or (type(mk) == "string" and P[mk] and r.TrackFX_GetParamNormalized(track, d.fx, P[mk]) > 0.5))

      local pend = {}
      for _, o in ipairs(so) do
        local i = o.k and h.inmap[o.k]
        if i and h.skip and o.k <= h.skip then i = nil end
        if i then
          if i > -50 then raw = i - o.v + g end
          local v = i > -50 and math.max(0, i - o.v + g + h.off) or gr
          if mk_on and i > -50 then


            local gn = o.v - i
            h.mk = math.max(gn, (h.mk or gn) - 0.015)
            v = math.max(0, h.mk - gn)
          end
          pend[#pend + 1] = { k = o.k, t = o.t, v = v }
          paired = paired + 1
        end
      end




      if K.learn == "lift" and gr > 0.05 then
        local m
        for _, e in ipairs(pend) do if not m or e.v > m.v then m = e end end
        if m and gr > m.v then m.v = math.min(gr, m.v + 2.5) end
      end
      for _, e in ipairs(pend) do h.gr[#h.gr + 1] = env("g", e) end
      if so[1] and so[1].k then
        for k in pairs(h.inmap) do if k < so[1].k - 400 then h.inmap[k] = nil end end
      end
      if raw and gr > 0.05 and math.abs(gr - (h.grp or gr)) < 0.3 and K.learn ~= false and K.learn ~= "lift" then
        h.off = h.off + (gr - raw - h.off) * math.min(1, (now - (h.t or now)) / 1.0)
      end
    end


    if pairing then
      if paired > 0 then d.cg_gr = "slices" end
    else
      h.gr[#h.gr + 1] = { t = now, v = gr }
      d.cg_gr = "reported"
    end
    h.t, h.grp = now, gr
    if K.style == "rl" then


      local play = r.GetPlayState() & 5 ~= 0
      if play and not h.rlplay then
        h.rlmax = 0
        for _, list in ipairs({ h.gr, h.inp, h.out, h.loud }) do
          local k = 0
          for i = 1, #list do if list[i].t and list[i].t >= now - 0.1 then k = k + 1; list[k] = list[i] end end
          for i = #list, k + 1, -1 do list[i] = nil end
        end
      end
      h.rlplay = play
      if play then
        for i = #h.gr, 1, -1 do
          local e = h.gr[i]
          if h.rlt and e.t <= h.rlt then break end
          h.rlmax = math.max(h.rlmax or 0, e.v)
        end
      end
      if h.gr[#h.gr] then h.rlt = h.gr[#h.gr].t end
    end
    d.cg_src = ni and "meter" or (no and "out+gr" or nil)



    if K.style == "pl2" and d.lvl then
      if r.TrackFX_GetNumParams(track, d.lvl) >= 19 then
        local c = math.floor((r.TrackFX_GetParam(track, d.lvl, 15)) + 0.5)
        if c ~= h.lc then
          h.lc = c
          local v = (r.TrackFX_GetParam(track, d.lvl, 14))
          if v > -149 then h.loud[#h.loud + 1] = { t = now, v = v + C.PL2_LOUD } end
        end
      else
        local v = H.rms_of(track, d)
        if v > -149 then h.loud[#h.loud + 1] = { t = now, v = v + 2 } end
      end
    end
    trim(h.gr, now, h.span); trim(h.inp, now, h.span); trim(h.out, now, h.span); trim(h.loud, now, h.span)
    return h, now
  end




  local function columns(list, now, n, span)
    local c = {}
    local dt = (span or SPAN) / n
    local floor = math.floor
    local first = floor(now / dt) - n + 1
    for i = 1, #list do
      local s = list[i]
      local x = floor(s.t / dt) - first
      if x >= 0 and x < n and (not c[x] or s.v > c[x]) then c[x] = s.v end
    end




    local most = math.max(3, math.ceil(0.15 / dt))
    for x = 1, n - 2 do
      if not c[x] and c[x - 1] then
        for k = 1, most do if c[x + k] then c[x] = k <= 3 and most == 3 and c[x - 1] or c[x - 1] + (c[x + k] - c[x - 1]) / (k + 1); break end end
      end
    end
    return c
  end

  local function dashed(dl, x1, x2, y, c)
    local x = x1
    while x < x2 do r.ImGui_DrawList_AddLine(dl, x, y, math.min(x + u(3), x2), y, c, H.LNp()); x = x + u(6) end
  end






  C.band = {}


  local XO = {
    ["Low Crossover Freq"] = { 50, 57, 78, 113, 162, 225, 302, 393, 498, 617, 750, 897, 1100, 1200, 1400, 1600, 1800, 2100,
      2300, 2600, 2800, 3100, 3400, 3800, 4100, 4400, 4800, 5200, 5500, 5900, 6300, 6800, 7200, 7700, 8100, 8600, 9100,
      9600, 10200, 10700, 11200 },
    ["High Crossover Freq"] = { 75, 84, 112, 159, 224, 308, 410, 532, 672, 830, 1000, 1200, 1400, 1700, 1900, 2200, 2500,
      2800, 3100, 3400, 3800, 4200, 4600, 5000, 5400, 5900, 6400, 6900, 7400, 7900, 8500, 9000, 9600, 10200, 10900,
      11500, 12200, 12800, 13500, 14300, 15000 },
  }
  local function xo_hz(t, v)
    local x = math.max(0, math.min(1, v)) * (#t - 1)
    local i = math.floor(x)
    if i >= #t - 1 then return t[#t] end
    local f = x - i
    return math.exp(math.log(t[i + 1]) + (math.log(t[i + 2]) - math.log(t[i + 1])) * f)
  end
  local function xo_norm(t, hz)
    if hz <= t[1] then return 0 end
    for i = 1, #t - 1 do
      if hz <= t[i + 1] then
        local f = (math.log(hz) - math.log(t[i])) / (math.log(t[i + 1]) - math.log(t[i]))
        return (i - 1 + f) / (#t - 1)
      end
    end
    return 1
  end
  local xdrag
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if xdrag and (moved or not has[xdrag.guid]) then xdrag = nil end end

  local function band_k(K, d)
    local b = K.bands.names[C.band[d.guid] or 2]
    local pre = b .. " Band "
    return { big = { { pre .. "Threshold", "Threshold" }, { pre .. "Ceiling", "Ceiling" }, { pre .. "Post Gain", "Post Gain" },
                     { pre .. "Mix", "Mix" } },
             small = K.bands.small, list = K.list, toggles = { K.bands.on, pre .. "Solo", pre .. "Bypass" }, bands = K.bands }
  end







  C.btime = {}
  local BST = {}
  local STRIP = 14
  local function draw_bands(track, d, P, K, gx, gy, GW)
    local dl, ox, oy, col = H.dl(), H.ox(), H.oy(), H.col
    H.cell(gx, gy, GW, GH)
    local L, T, R, B = ox + u(gx) + H.LNp(), oy + u(gy) + H.LNp(), ox + u(gx + GW) - H.LNp(), oy + u(gy + GH) - H.LNp()
    local S = oy + u(gy + STRIP)
    local function xf(hz) return L + (R - L) * math.log(hz / 20) / math.log(1000) end
    local function hzx(x) return 20 * 1000 ^ ((x - L) / (R - L)) end
    local bs = K.bands
    local e = { 20 }
    for i, nm in ipairs(bs.xo) do e[i + 1] = P[nm] and xo_hz(XO[nm], r.TrackFX_GetParamNormalized(track, d.fx, P[nm])) or 1000 * i end
    e[#e + 1] = 20000
    local sel = C.band[d.guid] or 2
    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
    r.ImGui_DrawList_AddRectFilled(dl, xf(e[sel]), T, xf(e[sel + 1]), B, col(0xe4ecf4))
    for _, hz in ipairs({ 100, 1000, 10000 }) do
      local x = math.floor(xf(hz)) + 0.5
      r.ImGui_DrawList_AddLine(dl, x, T, x, B, col(0xd3d8df), 1)
    end
    r.ImGui_DrawList_AddLine(dl, L, math.floor(S) + 0.5, R, math.floor(S) + 0.5, col(0xc3cbd4), 1)

    local red, spec = H.rd_read(track, d), H.rd_in(track, d)
    local g = gain_of(track, d, P, K)
    local pg = {}
    for i, nm in ipairs(bs.names) do pg[i] = num(shown(track, d, P, nm .. " Band Post Gain")) or 0 end
    local st = BST[d.guid] or { inp = {}, cut = {}, top = -60, peak = {}, peakt = {} }
    BST[d.guid] = st
    local now = H.now()
    local dt = math.min(0.2, now - (st.t or now)); st.t = now
    if red and spec then
      local nb = #red
      local loud = -1e9
      for b = 1, nb do
        local hz = 20 * 1000 ^ ((b - 0.5) / nb)
        local k = hz < e[2] and 1 or (hz < e[3] and 2 or 3)
        local c = math.max(0, red[b] + g + pg[k])
        st.cut[b] = math.max(c, (st.cut[b] or 0) * math.exp(-dt / 0.25))
        local v = (spec[b] or -150) + 4.5 * math.log(hz / 1000) / math.log(2)
        st.inp[b] = math.max(v, (st.inp[b] or v) - 20 * dt)
        loud = math.max(loud, st.inp[b])
      end

      local top = 6 * math.ceil(loud / 6)
      st.top = top > st.top and top or math.max(top, st.top - 6 * dt)
      local TOPV, RANGE = st.top, 48
      local function ys(v) return S + (B - S) * math.min(1, math.max(0, (TOPV - v) / RANGE)) end
      local n = math.max(1, math.floor(R - L))
      local band_of = function(x) local hz = hzx(L + x + 0.5); return math.max(1, math.min(nb, math.floor(math.log(hz / 20) / math.log(1000) * nb) + 1)) end
      local INF, OUTF, CUTF = col(0xe3ecf3), col(0xc9dcea), col(0xf3c9a4)
      local yi, yo, yc = {}, {}, {}
      for x = 0, n - 1 do
        local b = band_of(x)
        local cut = st.cut[b]
        yi[x] = ys(st.inp[b]); yo[x] = ys(st.inp[b] - cut)
        yc[x] = T + (S - T) * math.min(1, cut / 12)


        r.ImGui_DrawList_AddRectFilled(dl, L + x, yi[x], L + x + 1, B, INF)
        r.ImGui_DrawList_AddRectFilled(dl, L + x, yo[x], L + x + 1, B, OUTF)
        if cut > 0.05 then r.ImGui_DrawList_AddRectFilled(dl, L + x, yi[x], L + x + 1, yo[x], CUTF) end

        if cut > 0.05 then r.ImGui_DrawList_AddRectFilled(dl, L + x, T, L + x + 1, yc[x], col(0xf6dcc4)) end
      end
      for x = 1, n - 1 do
        r.ImGui_DrawList_AddLine(dl, L + x - 0.5, yo[x - 1], L + x + 0.5, yo[x], col(0x4f7fa3), H.LNp())
        local c = st.cut[band_of(x)]
        r.ImGui_DrawList_AddLine(dl, L + x - 0.5, yi[x - 1], L + x + 0.5, yi[x], c > 0.3 and col(H.ORANGE) or col(0xa9bccb),
          c > 0.3 and 1.5 * H.LNp() or H.LNp())
        r.ImGui_DrawList_AddLine(dl, L + x - 0.5, yc[x - 1], L + x + 0.5, yc[x], col(H.ORANGE), 1.5 * H.LNp())
      end

      for i = 1, 3 do
        local m = 0
        for b = 1, nb do
          local hz = 20 * 1000 ^ ((b - 0.5) / nb)

          if hz >= e[i] * (i > 1 and 2 ^ 0.25 or 1) and hz < e[i + 1] / (i < 3 and 2 ^ 0.25 or 1) then m = math.max(m, st.cut[b]) end
        end
        if m >= (st.peak[i] or 0) or now - (st.peakt[i] or 0) > 1 then st.peak[i], st.peakt[i] = m, now end
      end
    end

    local mx, my = ox + H.mouse.x, oy + H.mouse.y
    local inside = mx >= L and mx < R and my >= T and my < B

    if not red and H.mouse.pressed and not H.busy() and H.hit_rect(gx, gy + GH - 14, GW, 14) then
      H.mouse.pressed = false
      H.rd_add(track, d)
    end

    local sw = H.hit_rect(gx + GW - 32, gy + 3, 29, 11)
    if H.mouse.pressed and not H.busy() and sw then C.btime[d.guid] = true; H.mouse.pressed = false end
    for i = 1, #bs.xo do
      local x = xf(e[i + 1])
      local near = inside and math.abs(mx - x) <= u(4)
      r.ImGui_DrawList_AddLine(dl, x, T, x, B, col(H.INK), (near or (xdrag and xdrag.i == i and xdrag.guid == d.guid)) and 2.5 * H.LNp() or 1.5 * H.LNp())
      if near and H.mouse.pressed and not H.busy() then
        xdrag = { guid = d.guid, i = i }
        r.Undo_BeginBlock2(0)
        H.mouse.pressed = false
      end
    end
    if xdrag and xdrag.guid == d.guid then
      local nm = bs.xo[xdrag.i]
      local hz = math.max(20, math.min(20000, hzx(mx)))

      if xdrag.i == 1 then hz = math.min(hz, e[3] * 0.98) else hz = math.max(hz, e[2] * 1.02) end
      if P[nm] then H.set(track, d.fx, P[nm], xo_norm(XO[nm], hz)) end
      if not H.mouse.down then
        r.Undo_EndBlock2(0, ("Tobo FX Rack: %s: %s"):format(d.name, nm), 2)
        xdrag = nil
      end
    end
    for i, nm in ipairs(bs.names) do
      local a, b = xf(e[i]), xf(e[i + 1])
      if b - a > u(30) then
        local cu = gx + GW * math.log(math.sqrt(e[i] * e[i + 1]) / 20) / math.log(1000)
        local pk = st.peak[i] or 0
        H.text(cu, nm .. (pk >= 0.1 and (" -%.1f"):format(pk) or ""), 3, i == sel and H.INK or 0x8a97a3, gy + STRIP + 6, "c")
      end
      if inside and my > S and H.mouse.pressed and not H.busy() and mx >= a + u(4) and mx < b - u(4) then
        C.band[d.guid] = i; H.mouse.pressed = false
      end
    end
    r.ImGui_DrawList_PopClipRect(dl)
    H.box(gx + GW - 32, gy + 3, 29, 11, H.WHITE)
    H.label_box(gx + GW - 32, gy + 3, 29, 11, "Time", 3, H.INK)

    H.text(gx + GW + 17, "0", 3, H.INK, gy + 2, "r")
    H.text(gx + GW + 17, "-12", 3, H.INK, gy + STRIP, "r")
    if not red then H.text(gx + 4, "Cut per band: click to add the measuring pair", 3, 0x6c7f91, gy + GH - 6) end
  end







  local PL2_Y = { { 0, 0 }, { -15, 0.631 }, { -24, 0.789 }, { -48, 0.962 }, { -52, 1 } }
  C.PL2_LABELS = { 0, -6, -12, -24, -48 }


  C.PL2 = { fall = 0.3, gfall = 0.75, outc = 0xb3c1d0, red = 0.6 }
  C.PL2_LOUD = 0
  function C.pl2_frac(db)
    if db >= 0 then return 0 end
    for i = 2, #PL2_Y do
      local a, b = PL2_Y[i - 1], PL2_Y[i]
      if db >= b[1] then return a[2] + (b[2] - a[2]) * (db - a[1]) / (b[1] - a[1]) end
    end
    return 1
  end







  C.RL = { strip = 0x202020, grid = 0x747474, gr = 0x00ffd3, bg = 0xeaebed, inp = 0xe4e7ea, out = 0x141414,
           red = 0xff0055, label = 0xb5b5b5, part = 68 / 273, half = 1.49 }



  function C.rl_range(peak) return math.max(1, peak or 0) * 1.1 end
  function C.rl_step(rng)
    for _, st in ipairs({ 0.2, 0.5, 1, 1.5, 3, 6, 12, 24 }) do if rng / st <= 6 then return st end end
    return 48
  end
  function C.rl_paint(dl, L, T, R, B, n, ci, co, cg, thr, ceil, rng)
    local K = C.RL
    local function col(c) return (c << 8) | 255 end
    local AddRectFilled, AddLine = r.ImGui_DrawList_AddRectFilled, r.ImGui_DrawList_AddLine
    local rr = u(4) - H.LNp()
    local SB = math.floor(T + (B - T) * K.part + 0.5)
    AddRectFilled(dl, L, T, R, SB, col(K.strip), rr, r.ImGui_DrawFlags_RoundCornersTop())
    AddRectFilled(dl, L, SB, R, B, col(K.bg), rr, r.ImGui_DrawFlags_RoundCornersBottom())
    local st = C.rl_step(rng)
    for i = 1, math.floor(rng / st + 1e-6) do


      local y = math.floor(T + 1 + (SB - T - 2) * i * st / rng)
      AddLine(dl, L, y, R, y, col(K.grid), 1)
    end
    local function inset(x)
      local e = math.min(x + 0.5, R - L - x - 0.5)
      if e >= rr then return 0 end
      local dx = rr - e
      return rr - math.sqrt(rr * rr - dx * dx)
    end
    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)
    local mid, hh = (SB + B) / 2, (B - SB) / 2
    local lift = (ceil or 0) - (thr or 0)
    local function amp(db) return math.min(1, 10 ^ (db / 20) / K.half) * hh end
    for x = 0, n - 1 do
      local bot = B - inset(x)
      if ci[x] then
        local a = amp(ci[x] + lift)
        AddRectFilled(dl, L + x, math.max(SB, mid - a), L + x + 1, math.min(bot, mid + a), col(K.inp))
      end
      if co[x] then
        local a = math.max(0.5, amp(co[x]))
        AddRectFilled(dl, L + x, math.max(SB, mid - a), L + x + 1, math.min(bot, mid + a), col(K.out))
      end
    end

    local ca = amp(ceil or 0)
    for _, y in ipairs({ math.floor(mid - ca), math.floor(mid + ca) }) do AddLine(dl, L, y, R, y, col(K.red), 1) end

    local pts, k = {}, 0
    local function flush()
      if k >= 4 then r.ImGui_DrawList_AddPolyline(dl, r.new_array(pts), col(K.gr), 0, H.lwidth(H.LNp())) end
      pts, k = {}, 0
    end
    for x = 0, n - 1 do
      local v = cg[x]
      if v then pts[k + 1] = L + x + 0.5; pts[k + 2] = T + 1 + (SB - T - 2) * math.min(1, math.max(0, v) / rng); k = k + 2 else flush() end
    end
    flush()
    r.ImGui_DrawList_PopClipRect(dl)
    return SB
  end
  function C.pl2_paint(dl, L, T, R, B, n, ci, co, cg, cl, ths, now, span)
    local frac = C.pl2_frac
    local function col(c, a) return (c << 8) | math.floor((a or 1) * 255 + 0.5) end
    local AddRectFilled, AddLine = r.ImGui_DrawList_AddRectFilled, r.ImGui_DrawList_AddLine
    local function yd(db) return T + (B - T) * frac(db) end
    local rr = u(4) - H.LNp()
    local function inset(x)
      local e = math.min(x + 0.5, R - L - x - 0.5)
      if e >= rr then return 0 end
      local dx = rr - e
      return rr - math.sqrt(rr * rr - dx * dx)
    end
    r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)


    local floor = math.floor
    local function up(x, y, bot, c, a)
      if y >= bot then return end
      local yi = floor(y)
      local cov = yi + 1 - y
      if yi + 1 < bot then AddRectFilled(dl, L + x, yi + 1, L + x + 1, bot, col(c, a)) end
      if cov > 0.02 then AddRectFilled(dl, L + x, yi, L + x + 1, math.min(bot, yi + 1), col(c, a * cov)) end
    end
    local function down(x, top, y, c, a)
      if y <= top then return end
      local yi = floor(y)
      local cov = y - yi
      if yi > top then AddRectFilled(dl, L + x, top, L + x + 1, yi, col(c, a)) end
      if cov > 0.02 then AddRectFilled(dl, L + x, math.max(top, yi), L + x + 1, yi + 1, col(c, a * cov)) end
    end
    for x = 0, n - 1 do
      local e = inset(x)
      local top, bot = T + e, B - e
      if co[x] then up(x, math.max(top, yd(co[x])), bot, C.PL2.outc, 1) end
      if ci[x] then up(x, math.max(top, yd(ci[x])), bot, 0xd3dce6, 1) end
    end

    for _, db in ipairs({ -3, -6, -9, -12, -15, -24, -48 }) do
      local y = math.floor(yd(db)) + 0.5
      AddLine(dl, L, y, R, y, col(0x0d2233, 0.10), 1)
    end
    local function pline(c, colr, w)
      local pts, k = {}, 0
      local function flush()
        if k >= 4 then r.ImGui_DrawList_AddPolyline(dl, r.new_array(pts), colr, 0, H.lwidth(w)) end
        pts, k = {}, 0
      end
      for x = 0, n - 1 do
        local v = c[x]
        if v then
          local e = inset(x)
          pts[k + 1] = L + x + 0.5; pts[k + 2] = math.max(T + e, math.min(B - e, v)); k = k + 2
        else flush() end
      end
      flush()
    end


    local yg = {}
    for x = 0, n - 1 do
      local v = cg[x]
      if v and v > 0.05 then
        local e = inset(x)
        local y = math.min(B - e, yd(-v))
        yg[x] = y
        down(x, T + e, y, 0xe5484d, C.PL2.red)
      elseif v then yg[x] = T end
    end
    pline(yg, col(0xd6363b, 0.85), H.LNp())


    local yl, kx, kv = {}, nil, nil
    for x = 0, n - 1 do
      if cl[x] then
        local v = cl[x]
        if kx then
          for j = kx + 1, x do yl[j] = yd(kv + (v - kv) * (j - kx) / (x - kx)) end
        else
          for j = 0, x do yl[j] = yd(v) end
        end
        kx, kv = x, v
      end
    end
    if kx then for j = kx + 1, n - 1 do yl[j] = yd(kv) end end
    pline(yl, col(0x0d2233, 0.55), H.LNp())



    local W = math.max(1, math.floor(1.0 * n / span + 0.5))
    local last = -1e9
    for x = 0, n - 1 - W do
      local v = cg[x]
      if v and v >= 1 and x - last > W then
        local top = true
        for j = math.max(0, x - W), x + W do
          local w = cg[j]
          if w and (w > v or (w == v and j < x)) then top = false; break end
        end
        if top then
          last = x
          local s = ("-%d dB"):format(math.floor(v + 0.5))
          local w = H.measure(s, 3) + u(4)
          local hh = u(7)
          local cx = math.floor(math.max(L + w / 2 + 1, math.min(R - w / 2 - 1, L + x + 0.5)) + 0.5)
          local ty = math.floor(math.min(B - hh - 1, yg[x] + u(3)) + 0.5)

          local px = math.floor(L + x + 0.5) + 0.5
          r.ImGui_DrawList_AddTriangleFilled(dl, px - u(2), ty + 0.5, px + u(2), ty + 0.5, px, ty - u(2), col(0xffcc00))
          r.ImGui_DrawList_AddRectFilled(dl, cx - w / 2, ty, cx + w / 2, ty + hh, col(0xffcc00), u(2))
          local Z, ox, oy = H.Z(), H.ox(), H.oy()
          H.text((cx - ox) / Z, s, 3, H.INK, (ty + hh / 2 - oy) / Z, "C")
        end
      end
    end
    r.ImGui_DrawList_PopClipRect(dl)
  end




  function C.tight_gain(x, th, ratio, knee)
    local diff = x - th
    if knee > 0 then
      if 2 * diff < -knee then return x end
      if 2 * math.abs(diff) <= knee then
        local q = ((1 / ratio) - 1) / (2 * knee)
        local t = diff + 0.5 * knee
        return x + t * t * q
      end
      return th + diff / ratio
    end
    return x >= th and th + diff / ratio or x
  end
  function C.draw_curve(track, d, P, K, h, now, cx, cy, S)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    H.cell(cx, cy, S, S)
    local L, T, R, B = ox + u(cx) + H.LNp(), oy + u(cy) + H.LNp(), ox + u(cx + S) - H.LNp(), oy + u(cy + S) - H.LNp()
    local function nat(nm) return P[nm] and (r.TrackFX_GetParam(track, d.fx, P[nm])) or 0 end
    local c = K.curve
    local th, rt, kn = nat(c.thr), math.exp(nat(c.ratio) ^ 2), nat(c.knee)
    local FL = -40
    local function X(db) return L + (R - L) * (db - FL) / -FL end
    local function Y(db) return T + (B - T) * math.min(1, math.max(0, db / FL)) end

    r.ImGui_DrawList_AddLine(dl, X(FL), Y(FL), X(0), Y(0), col(0xd3d8df), H.LNp())
    local cur
    for _, s in ipairs(h.inp or {}) do if s.t >= now - 0.05 then cur = math.max(cur or -200, s.v) end end

    if cur and c.pre then cur = cur + nat(c.pre) end
    local N = 60
    local px, py
    for i = 0, N do
      local x = FL + -FL * i / N
      local y = C.tight_gain(x, th, rt, kn)
      local qx, qy = X(x), Y(y)
      if px then
        local on = cur and x <= cur
        r.ImGui_DrawList_AddLine(dl, px, py, qx, qy, col(on and 0x3cb371 or H.INK), (on and 2.5 or 1.5) * H.LNp())
      end
      px, py = qx, qy
    end
    if cur and cur > FL then
      local x = math.min(0, cur)
      r.ImGui_DrawList_AddCircleFilled(dl, X(x), Y(C.tight_gain(x, th, rt, kn)), u(2.6), col(0x3cb371))
      r.ImGui_DrawList_AddCircleFilled(dl, X(x), Y(C.tight_gain(x, th, rt, kn)), u(1.3), col(0xffffff))
    end
    H.text(cx + 3, "in", 3, 0x8a97a3, cy + S - 6)
    H.text(cx + S - 3, ("%.1f:1"):format(rt), 3, 0x8a97a3, cy + S - 6, "r")
  end


  function C.tick(track, d, gr)
    d.cd = BY[d.comp]
    sample(track, d, gr, params(track, d.fx, d.comp), d.cd)
  end
  function C.draw(track, d, x0, gr)
    local K = BY[d.comp]
    d.cd = K
    local P = params(track, d.fx, d.comp)
    local dl, ox, oy, col = H.dl(), H.ox(), H.oy(), H.col
    local h, now = sample(track, d, gr, P, K)


    local band = K.bands and P[K.bands.on] and r.TrackFX_GetParamNormalized(track, d.fx, P[K.bands.on]) > 0.5
    local K0 = K
    if band then K = band_k(K, d) end

    local gx, gy = x0 + GX, M + GY


    local right = (K.list and P[K.list]) or (K.knob and P[K.knob[1]])
    for _, nm in ipairs(K.toggles or {}) do right = right or P[nm] end

    local nside = (K.list and P[K.list] and 1 or 0) + (K.grbar and 1 or 0)
    for _, nm in ipairs(K.toggles or {}) do if P[nm] then nside = nside + 1 end end
    local inrow = H.uni and nside == 1 and not K.grbar
    if H.uni then right = nside > 1 or K.grbar end
    local GW = right and GW or H.uni and (K.style == "rl" and 376 or 358) or C.W - GX - 8 - 20


    local CS = K.curve and GH or 0
    if K.curve then GW = GW - CS - 4 end
    if H.uni then
      H.cell(x0 + 8, M + 22, right and 294 or 384, 66); if right then H.cell(x0 + 308, M + 22, 84, 66) end
      H.cell(x0 + 8, M + 94, 384, 54); H.wc(true)
    end
    if band and not C.btime[d.guid] then draw_bands(track, d, P, K0, gx, gy, GW) else
    H.cell(gx, gy, GW, GH)
    local L, T, R, B = ox + u(gx) + H.LNp(), oy + u(gy) + H.LNp(), ox + u(gx + GW) - H.LNp(), oy + u(gy + GH) - H.LNp()
    local ths = {}
    for _, nm in ipairs(K.thr or {}) do
      local v = num(shown(track, d, P, nm))
      if v then ths[#ths + 1] = math.min(0, v) end
    end
    local th = ths[1]
    local lowest = th or -30
    for _, v in ipairs(ths) do lowest = math.min(lowest, v) end
    local LO = math.max(-60, math.min(-36, 6 * math.floor((lowest - 6) / 6)))
    local function frac(db) return math.min(1, math.max(0, db / LO)) end
    if K.style == "pl2" then frac = C.pl2_frac end
    local function ydb(db) return T + (B - T) * frac(db) end



    local INF, OUTF, INL, OUTL = col(0xe3ecf3), col(0xd2e1ec), col(0xbccdd9), col(0x6c9fbf)
    local n = math.max(1, math.floor(R - L))
    local ci, co, cg = columns(h.inp, now, n, h.span), columns(h.out, now, n, h.span), columns(h.gr, now, n, h.span)
    local AddRectFilled, AddLine = r.ImGui_DrawList_AddRectFilled, r.ImGui_DrawList_AddLine



    local function paint(dl, T, B, poly)
      local function yd(db) return T + (B - T) * frac(db) end
      for db = -6, LO + 1, -6 do
        local y = math.floor(yd(db)) + 0.5
        AddLine(dl, L, y, R, y, col(0xd3d8df), 1)
      end
      r.ImGui_DrawList_PushClipRect(dl, L, T, R, B, true)





      local rr = u(4) - H.LNp()
      local function inset(x)
        local d = math.min(x + 0.5, R - L - x - 0.5)
        if d >= rr then return 0 end
        local dx = rr - d
        return rr - math.sqrt(rr * rr - dx * dx)
      end
      local function ys(c)
        local t = {}
        for x, v in pairs(c) do
          local e = inset(x)
          local y = yd(v)
          if e > 0 then y = math.max(T + e, math.min(B - e, y)) end
          t[x] = y
        end
        return t
      end
      local yi, yo = ys(ci), ys(co)
      for x = 0, n - 1 do
        local e = inset(x)
        local bot = B - e
        if yi[x] and yi[x] < bot then AddRectFilled(dl, L + x, yi[x], L + x + 1, bot, INF) end
        if yo[x] and yo[x] < bot then AddRectFilled(dl, L + x, yo[x], L + x + 1, bot, OUTF) end
      end
      local function line(y, colr, w)
        if poly then

          local pts, k = {}, 0
          local function flush()
            if k >= 4 then r.ImGui_DrawList_AddPolyline(dl, r.new_array(pts), colr, 0, H.lwidth(w)) end
            pts, k = {}, 0
          end
          for x = 0, n - 1 do
            local v = y[x]
            if v then pts[k + 1] = L + x + 0.5; pts[k + 2] = v; k = k + 2 else flush() end
          end
          flush()
        else
          for x = 1, n - 1 do
            local a, b = y[x - 1], y[x]
            if a and b then AddLine(dl, L + x - 0.5, a, L + x + 0.5, b, colr, w) end
          end
        end
      end
      line(yi, INL, H.LNp()); line(yo, OUTL, H.LNp())
      local yg = {}
      for x, v in pairs(cg) do
        local e, y = inset(x), yd(-v)
        if e > 0 then y = math.max(T + e, math.min(B - e, y)) end
        yg[x] = y
      end
      line(yg, col(H.ORANGE), 1.5 * H.LNp())
      for _, v in ipairs(ths) do dashed(dl, L, R, math.floor(yd(v)) + 0.5, col(H.INK)) end
      r.ImGui_DrawList_PopClipRect(dl)
    end
    if K.style == "pl2" then
      C.pl2_paint(dl, L, T, R, B, n, ci, co, cg, columns(h.loud, now, n, h.span), ths, now, h.span)
    elseif K.style == "rl" then
      C.rl_paint(dl, L, T, R, B, n, ci, co, cg, num(shown(track, d, P, "Threshold")), num(shown(track, d, P, "Ceiling")),
        C.rl_range(h.rlmax))
    else
    paint(dl, T, B, not (FXRACK_TEST and FXRACK_TEST.comp_old))
    end
    if FXRACK_TEST and FXRACK_TEST.comp_dup then
      local fg = r.ImGui_GetForegroundDrawList(H.ctx())
      local off = B - T + u(12)
      if FXRACK_TEST.comp_rect then FXRACK_TEST.comp_rect(L, T, R, B, off) end

      r.ImGui_DrawList_AddRectFilled(fg, L - u(4), T + off - u(4), R + u(4), B + off + u(4), col(0xf0f1f3))
      paint(fg, T + off, B + off, false)
    end
    for _, db in ipairs(K.style == "pl2" and C.PL2_LABELS or {}) do
      H.text(gx + GW + 17, tostring(db), 3, H.INK, gy + 2 + (GH - 4) * frac(db), "r")
    end
    if K.style == "rl" then
      local rng = C.rl_range(h.rlmax)
      local st = C.rl_step(rng)
      local sh = GH * C.RL.part



      local last = -99
      for i = 1, math.floor(rng / st + 1e-6) do
        local y = 1 + (sh - 2) * i * st / rng
        if y >= 3.5 and y <= sh - 3.5 and y - last >= 7 then
          H.text(gx + 4, ("%.1f"):format(i * st), 3, C.RL.label, gy + y, "l"); last = y
        end
      end
    end
    if K.style ~= "pl2" and K.style ~= "rl" then
    for db = 0, LO, LO <= -48 and -12 or -6 do
      H.text(gx + GW + 17, tostring(db), 3, H.INK, gy + 2 + (GH - 4) * frac(db), "r")
    end
    end
    if K.curve then C.draw_curve(track, d, P, K, h, now, gx + GW + 22, gy, CS) end
    local im = H.in_meter(track, d)

    local hy = K.style == "rl" and gy + GH * 0.62 or gy + GH - 7.5
    if K.style ~= "rl" then
      for _ = 1, 4 do for _, v in ipairs(ths) do if math.abs(gy + GH * frac(v) - hy) < 6 then hy = gy + GH * frac(v) - 7 end end end
    end
    if not d.lvl and not im then
      H.text(gx + 4, "In / out levels: Add level meters (menu)", 3, 0x5f7585, hy)
    elseif d.cg_gr == "reported" and gr == 0 and not im then

      H.text(gx + 4, "Gain reduction: needs a level meter before it too", 3, 0x5f7585, hy)
    end

    if band then
      H.box(gx + GW - 36, gy + 3, 33, 11, H.WHITE)
      H.label_box(gx + GW - 36, gy + 3, 33, 11, "Bands", 3, H.INK)
      if H.mouse.pressed and not H.busy() and H.hit_rect(gx + GW - 36, gy + 3, 33, 11) then C.btime[d.guid] = nil; H.mouse.pressed = false end
    end
    end
    if H.uni then H.wc(nil) end

    local function k(cx, cy, spec, small)
      local nm = spec[1]
      local p = P[nm]
      if not p then return end
      local lab = spec[2] or nm
      local v, live = H.knob_control(track, d, { p = p, name = lab }, cx, cy)
      H.knob(cx, cy, v, H.WHITE, live, nil, H.uni and 9 or small and 7.5 or nil)
      local _, s = r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")
      if K.units and K.units[spec[1]] and (not H.uni or s:match("%d$")) then s = s .. K.units[spec[1]] end
      if H.uni then
        H.text(cx, lab:upper(), 3, H.INK, cy - 20, "c"); H.text(cx, s, 3, H.INK, cy + 16.5, "c")
      elseif small then
        H.text(cx, lab, 3, H.INK, cy - 17, "c"); H.text(cx, s, 3, H.INK, cy + 15, "c")
      else
        H.text(cx, lab, 1, H.INK, cy - 22 - 1.25, "c"); H.text(cx, s, 3, H.INK, cy + 18.5 - 0.5, "c")
      end
    end


    local big, small = {}, {}
    for _, spec in ipairs(K.big or {}) do if P[spec[1]] then big[#big + 1] = spec end end
    for _, spec in ipairs(K.small or {}) do if P[spec[1]] then small[#small + 1] = spec end end
    local total = 50 * #big + 42 * #small
    local sc = total > 0 and (C.W - 12) / total or 1
    local x = x0 + 8
    if H.uni then

      local all = {}
      for _, t in ipairs({ big, small }) do for _, spec in ipairs(t) do all[#all + 1] = spec end end
      if K.knob and P[K.knob[1]] then all[#all + 1] = K.knob end
      for i, spec in ipairs(all) do k(x0 + 16 + (inrow and 286 or 368) * (i - 0.5) / #all, M + 122, spec) end
      big, small = {}, {}
    end
    for _, spec in ipairs(big) do k(x + 25 * sc, M + 121, spec); x = x + 50 * sc end
    for _, spec in ipairs(small) do k(x + 21 * sc, M + 124, spec, true); x = x + 42 * sc end

    local rx, ry, step = x0 + C.RX, M + 21, 17
    if H.uni then
      local gap = (66 - nside * 13) / (nside + 1)
      ry, step = M + 22 + gap, 13 + gap
      if inrow then
        rx, ry = x0 + 392 - 8 - 72, M + 122 - 6.5
        if K.list and P[K.list] then H.text(rx + 36, K.list:upper(), 3, H.INK, M + 102, "c") end
      end
    end
    if K.list and P[K.list] then
      local _, s = r.TrackFX_GetFormattedParamValue(track, d.fx, P[K.list], "")

      if #s > 12 then s = s:sub(1, 11) .. ".." end
      H.box(rx, ry, 72, 13, H.WHITE)
      H.text(rx + 5, s, 3, H.INK, ry + 6.5 - 0.5)
      local tx, ty = ox + u(rx + 64), oy + u(ry + 6.5)
      local tl, tt = math.floor(tx - u(2.5) + 0.5), math.floor(ty - u(1.5) + 0.5); r.ImGui_DrawList_AddTriangleFilled(dl, tl, tt, tl + u(5), tt, tl + u(2.5), tt + u(3), H.col(H.INK))
      if H.mouse.pressed and not H.busy() and H.hit_rect(rx, ry, 72, 13) then
        C.style_open = { fx = d.fx, p = P[K.list], key = d.comp, name = d.name, label = K.list,
                         X = ox + u(rx), top = oy + u(ry), bottom = oy + u(ry + 13) }
        H.mouse.pressed = false
      end
      ry = ry + step
    end
    for _, nm in ipairs(K.toggles or {}) do
      if P[nm] then
        local on = r.TrackFX_GetParamNormalized(track, d.fx, P[nm]) > 0.5
        H.box(rx, ry, 72, 13, on and H.ONC or H.WHITE)
        H.label_box(rx, ry, 72, 13, (nm:gsub("^Peak Lim ", "Limiter "):gsub(" Enabled$", ""):gsub(" Band ", " "):gsub("^Auto Make Up Gain$", "Auto Makeup")), 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(rx, ry, 72, 13) then
          r.Undo_BeginBlock2(0); H.set(track, d.fx, P[nm], on and 0 or 1)
          r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. ": " .. nm .. " " .. (on and "off" or "on"), 2)
          H.mouse.pressed = false
        end
        ry = ry + step
      end
    end


    if K.grbar then
      local g = gr or 0
      if g <= 0 and h.gr and #h.gr > 0 then g = h.gr[#h.gr].v or 0 end
      g = math.max(0, g)
      C.grbar_v = C.grbar_v or {}; C.grbar_v[d.guid] = g
      H.box(rx, ry, 72, 13, H.WHITE)
      local w = math.min(1, g / 20) * 70
      if w > 0 then
        local L, T = ox + u(rx + 71 - w), oy + u(ry + 1)
        r.ImGui_DrawList_AddRectFilled(dl, L, T, ox + u(rx + 71), oy + u(ry + 12), col(0xd23c32), 0)
      end
      for _, db in ipairs({ 6, 12, 18 }) do
        local x = ox + u(rx + 71 - db / 20 * 70)
        r.ImGui_DrawList_AddLine(dl, x, oy + u(ry + 9), x, oy + u(ry + 12), col(H.INK), H.LNp())
      end
      H.text(rx + 4, ("-%.1f dB"):format(g), 3, H.INK, ry + 6)
      ry = ry + step
    end
    if K.knob and P[K.knob[1]] and not H.uni then
      local p = P[K.knob[1]]
      local cx, cy = rx + 36, math.max(M + 73, ry + 18)
      local v, live = H.knob_control(track, d, { p = p, name = K.knob[2] }, cx, cy)
      H.knob(cx, cy, v, H.WHITE, live, nil, 7.5)
      local _, s = r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")

      if K.units and K.units[K.knob[1]] and s:match("%d$") then s = s .. K.units[K.knob[1]] end
      H.text(cx, K.knob[2], 3, H.INK, cy - 17, "c"); H.text(cx, s, 3, H.INK, cy + 15, "c")
    end
  end

  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) C.style_open = nil end
  function C.popup(track)
    local o = C.style_open
    if not o then return end
    if not o.shown then r.ImGui_OpenPopup(H.ctx(), "pc3style"); o.shown = true end
    local _, st, _, sb = r.my_getViewport(0, 0, 0, 0, o.X, o.top, o.X, o.top, true)
    if o.top > (st + sb) / 2 then r.ImGui_SetNextWindowPos(H.ctx(), o.X, o.top, r.ImGui_Cond_Appearing(), 0, 1)
    else r.ImGui_SetNextWindowPos(H.ctx(), o.X, o.bottom, r.ImGui_Cond_Appearing()) end
    H.popup_style(true)
    if r.ImGui_BeginPopup(H.ctx(), "pc3style") then
      local pdl = r.ImGui_GetWindowDrawList(H.ctx())
      local list = style_list(track, o.fx, o.p, o.key or "pc3")
      local _, cur = r.TrackFX_GetFormattedParamValue(track, o.fx, o.p, "")
      for i, s in ipairs(list) do
        if H.pill(pdl, "style" .. i, s.name, H.u(80), s.name == cur, H.BLUE) then
          r.Undo_BeginBlock2(0); H.set(track, o.fx, o.p, (s.lo + s.hi) / 2)
          r.Undo_EndBlock2(0, ("Tobo FX Rack: %s: %s %s"):format(o.name, o.label or "Style", s.name), 2)
          r.ImGui_CloseCurrentPopup(H.ctx())
        end
      end
      r.ImGui_EndPopup(H.ctx())
    else
      C.style_open = nil
    end
    H.popup_style(false)
  end
  C.NAMES = { "Threshold", "Ratio", "Attack", "Release", "Knee", "Range", "Lookahead", "Hold", "Style", "Auto Gain", "Dry Gain" }
  C.hist, C.columns = hist, columns
  return C
end
