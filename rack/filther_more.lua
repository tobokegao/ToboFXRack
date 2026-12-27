-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)








local r = reaper
return function(H, S)
  local M = {}
  local W_ = 1150
  M.KINDS = { { "Filther (Saike)", "fth", W_ } }
  function M.kind(name) if name:find("Filther (Saike)", 1, true) or name:gsub("^JS: ", "") == "Filther" then return "fth" end end
  function M.refuse() return false end
  function M.width(kind) if kind == "fth" then return W_ end end
  function M.scope() return false end
  local GREY, BLUE, ORANGE, PALE, GRID = 0x56636f, 0x2f7fd6, 0xe0892f, 0xcfe0f3, 0xdfe5ea
  local fl, exp, log = math.floor, math.exp, math.log
  local function rd(v) return fl(v + 0.5) end
  local P_, U_
  local function parts() if not P_ then for _, m in ipairs(S.mods) do if m.PARTS then P_ = m.PARTS end end end return P_ end
  local function u2() if not U_ then for _, m in ipairs(S.mods) do if m.svf_db and m.pick then U_ = m end end end return U_ end
  local function z() return H.u(10000) / 10000 end
  local function clamp(v, a, b) return math.max(a, math.min(b, v)) end


  local FN = { [0] = "Off", "LP RC", "Diode ladder", "Vowel", "Karlsen", "Karlsen S", "WS LP", "WS HP", "WS BP", "Moog", "Moog, cheap", "Notch", "Narsty", "Modulator",
    "Phaser OTA", "Phaser FET", "Delay Feedbok", "Phase Mangler", "MS20 LP lin", "MS20 BP lin", "MS20 HP lin", "MS20 LP", "MS20 BP", "MS20 HP", "Experimental", "Rezzy",
    "SSM LP", "SSM LP, cheap", "CEM LP", "SSM LP lin", "CEM LP lin", "Sine", "FM FB", "FM-ish", "Broken conn", "Broken FB", "Waspey lin", "Waspey LP", "Waspey BP",
    "SVF LP", "SVF BP", "SVF HP", "SVF notch", "SVF peak", "Saw", "SVF + shaped reso", "Voodoo", "Junk", "Comb", "Combres LP", "Combres BP", "MS20x LP", "MS20x BP", "MS20x HP",
    "WahDemon", "PWM LP", "PWM BP", "Bit reduction", "Muck", "WahDemon 2", "Crybaby", "Crybaby H", "Crybaby L", "Vowel SVF", "Monstro", "King Of Tone", "Modulon",
    "Octaver down", "Octaver up", "Metallic", "Frazzle", "Phone", "T. Modulon", "Modulatrix", "Vibrato", "Spin", "Wavefold", "Multi wavefold", "Serge wavefold",
    "Metallic diffuser", "Sproing", "Worp", "Crunch", "Athena", "Resonant 1", "Resonant 2", "Resonant 3", "Resonant 4", "Harmonizer x2", "Harmonizer x4", "Harmonizer x1.5",
    "New Moog LP", "New Moog BP", "New Moog HP", "New Moog notch", "Freq shifter" }
  M.FNAME = FN

  local function group(name, ids) local g = { name, {} }; g[2] = nil; for _, i in ipairs(ids) do g[#g + 1] = { i, FN[i] } end; return g end
  local FLIST = { { 0, "Off" },
    group("Low-pass", { 39, 1, 18, 29, 30, 36, 51, 91, 21, 2, 9, 10 }), group("Low-pass, more", { 45, 25, 26, 27, 49, 28, 46, 47, 37, 4, 5, 6 }),
    group("Low-pass, wild", { 32, 33, 12, 35, 44, 84, 85, 86, 87 }), group("Band-pass", { 40, 19, 52, 92, 22, 50, 38, 8 }),
    group("High-pass", { 41, 20, 53, 93, 23, 7, 71 }), group("Notch, peak", { 42, 43, 11, 94, 58 }), group("Wah, vowel", { 60, 61, 62, 54, 59, 63, 3 }),
    group("Phaser, comb, mod", { 14, 15, 16, 17, 24, 48, 66, 69, 70, 72, 73, 13, 74, 75 }), group("Dirt, fold", { 83, 34, 64, 82, 55, 56, 57, 31, 65, 76, 77, 78 }),
    group("Pitch", { 67, 68, 88, 89, 90, 95 }), group("Space", { 79, 80, 81 }) }
  M.FLIST = FLIST
  local function names(t, from) local o = {}; for i, s in ipairs(t) do o[i] = { i - 1 + (from or 0), s } end; return o end
  local SHAPE = { "Drawn curve", "Squashed tanh", "Soft", "None", "Sine", "Tanh" }
  local SMODE = { "Stereo", "Mono, twice", "Side twice", "Mid twice", "Side only", "Mid only", "Side + 3.5 dB", "Stereoize", "Stereoize, less", "Inverted" }
  local ROUTE = { "Serial", "Serial, B clean", "Parallel", "Parallel, B clean", "Morph", "Morph, B clean" }
  local DMODE = { "Level", "Level, direct", "MIDI: decay", "MIDI: held", "MIDI: decay, vel", "MIDI: held, vel", "Level before IN", "Direct, before IN", "Side chain", "Side chain, direct", "Mod wheel" }
  local LFON = { "Off", "Cosine", "Sine", "Cos^2", "Sin^2", "Ramp up", "Ramp down", "Exp", "Exp, soft", "1 - Exp", "Random", "Random exps", "Random exps, soft", "Once", "Once, soft",
    "Pulse 1/16", "Pulse 1/8", "Pulse 1/4", "Pulse 1/2", "Triplet", "Sine pulse", "Polyrhythm 1", "Polyrhythm 2", "Polyrhythm 3", "Triangle", "2 harmonics", "3 harmonics" }
  local RATES = { "256", "224", "192", "160", "144", "128", "112", "96", "80", "64", "56", "48", "40", "32", "28", "24", "16", "8", "7", "6", "16/3", "5", "4", "3", "8/3", "2", "4/3",
    "7/6", "1", "15/16", "7/8", "5/6", "13/16", "3/4", "11/16", "2/3", "5/8", "9/16", "1/2", "7/16", "3/8", "1/3", "5/16", "1/4", "3/16", "1/6", "1/8", "1/12", "1/16", "1/24", "1/32", "1/64" }
  local RTOP = { 0.0196078, 0.0392157, 0.0588235, 0.0784314, 0.0980392, 0.117647, 0.137255, 0.156863, 0.176471, 0.196078, 0.215686, 0.235294, 0.254902, 0.27451, 0.294118, 0.313725, 0.333333,
    0.352941, 0.372549, 0.392157, 0.411765, 0.431373, 0.45098, 0.470588, 0.485196, 0.495196, 0.509804, 0.529412, 0.54902, 0.568627, 0.588235, 0.607843, 0.627451, 0.647059, 0.666667, 0.686275,
    0.705882, 0.72549, 0.745098, 0.764706, 0.784314, 0.803922, 0.823529, 0.843137, 0.862745, 0.882353, 0.901961, 0.921569, 0.941176, 0.960784, 0.980392 }
  local function rate_name(v) for i, t in ipairs(RTOP) do if v < t then return RATES[i] end end return RATES[52] end
  local LEN = { "1/16", "1/12", "1/8", "1/6", "1/5", "1/4", "1/3", "1/2", "1", "2", "3", "4", "6", "7", "8", "12", "16", "24", "32", "64", "128", "256", "512", "1024" }
  local LITEMS = {}
  for i, n in ipairs(LEN) do LITEMS[i] = { i - 1, n .. (i <= 9 and " bar" or " bars") } end


  function M.lfo(k, t)
    local f, tp = t - fl(t), 2 * math.pi
    local function fr(m) return m * t - fl(m * t) end
    local function b(v) return v and 1 or 0 end
    local rn = ({ 0.62, 0.21, 0.93, 0.45 })[fl(t) % 4 + 1]
    if k == 1 then return 0.5 + 0.5 * math.cos(tp * t) elseif k == 2 then return 0.5 + 0.5 * math.sin(tp * t) elseif k == 3 then return math.cos(math.pi * t) ^ 2
    elseif k == 4 then return math.sin(math.pi * t) ^ 2 elseif k == 5 then return f elseif k == 6 then return 1 - f elseif k == 7 then return exp(-4 * f)
    elseif k == 8 then return math.min(15 * f, 1) * exp(-4 * f) elseif k == 9 then return 1 - exp(-4 * f) elseif k == 10 then return rn
    elseif k == 11 then return exp(-4 * rn * f) elseif k == 12 then return math.min(15 * (0.2 + 0.8 * rn) * f, 1) * exp(-4 * rn * f)
    elseif k == 13 then return exp(-t) elseif k == 14 then return math.min(15 * t, 1) * exp(-t) elseif k == 15 then return b(f < 0.0625) elseif k == 16 then return b(f < 0.125)
    elseif k == 17 then return b(f < 0.25) elseif k == 18 then return b(f < 0.5) elseif k == 19 then return b(fr(3) < 0.5) elseif k == 20 then return b(fr(8) < 0.5) * (0.5 + 0.5 * math.cos(tp * t))
    elseif k == 21 then return b(fr(4) < 0.25) * (0.5 + 0.5 * math.cos(tp * t)) * 0.5 + 0.5 * b(fr(3) > 0.25) * (0.5 + 0.5 * math.sin(tp * t))
    elseif k == 22 then return b(fr(8) < 0.25) * (0.5 + 0.5 * math.cos(tp * t)) * 0.5 + 0.5 * b(fr(6) > 0.25) * (0.5 + 0.5 * math.sin(tp * t))
    elseif k == 23 then return b(fr(8) < 0.5) * 0.5 + 0.5 * b(fr(3) < 0.5) * (0.5 + 0.5 * math.sin(tp * t)) elseif k == 24 then return 1 - 2 * math.abs(f - 0.5)
    elseif k == 25 then return math.sin(tp * t) * 0.3 + 0.5 + math.sin(2 * tp * t) * 0.2
    elseif k == 26 then return math.sin(tp * t) * 0.2 + 0.5 + math.sin(2 * tp * t) * 0.2 + math.sin(4 * tp * t) * 0.1 end
    return 0
  end


  function M.spline(X, Y)
    local n, id = #X, {}
    for i = 1, n do id[i] = i end
    local xs = {}; for i = 1, n do xs[i] = X[i] end

    local shift = 0.0001
    for i = 2, n do for j = 1, n do if i ~= j and math.abs(xs[i] - xs[j]) < 0.001 then xs[i] = xs[i] + (xs[i] < 1 and shift or -shift); shift = shift / 2 end end end
    table.sort(id, function(a, b) return xs[a] < xs[b] end)
    local x, y, dx, m = {}, {}, {}, {}
    for i, k in ipairs(id) do x[i], y[i] = xs[k], Y[k] end
    for i = 1, n - 1 do dx[i] = math.max(1e-9, x[i + 1] - x[i]); m[i] = (y[i + 1] - y[i]) / dx[i] end
    m[n - 1] = clamp(m[n - 1], -5, 5)
    local c1 = { m[1] }
    for i = 1, n - 2 do
      if m[i] * m[i + 1] <= 0 then c1[i + 1] = 0
      else local c = dx[i] + dx[i + 1]; c1[i + 1] = 3 * c / ((c + dx[i + 1]) / m[i] + (c + dx[i]) / m[i + 1]) end
    end
    c1[n] = m[n - 1]
    return function(v)
      local i = 1
      while i < n and v >= x[i + 1] do i = i + 1 end
      local d = v - x[i]
      if i == n then return y[n] + c1[n] * d end
      local c = c1[i] + c1[i + 1] - 2 * m[i]
      return y[i] + d * (c1[i] + d * ((m[i] - c1[i] - c) / dx[i] + d * c / (dx[i] * dx[i])))
    end
  end


  local ST = {}
  M.ST = ST
  local ENVK = { "ls", "le", "sp", "soft", "trig", "vel", "auto", "bidi", "noloop" }
  local EDITS = 91
  local function store(track, d)
    local s = ST[d.guid]
    if not s then s = { q = {}, t = 0, page = 1, E = {} }; ST[d.guid] = s end
    if not parts().is_copy(d) then return s end
    local now = r.time_precise()
    local ti = rd(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER")) - 1
    local function mine(b) local hb = r.gmem_read(b); return hb > 0 and now - hb < 1.5 and rd(r.gmem_read(b + 1)) == ti and rd(r.gmem_read(b + 2)) == d.fx end
    if s.b and not mine(s.b) then s.b = nil end
    if not s.b and now - s.t > 0.1 then
      s.t = now; s.rev = nil
      local ed, best = rd((r.TrackFX_GetParam(track, d.fx, EDITS))), nil
      for i = 0, 63 do local b = 32550000 + i * 8192; if mine(b) then if rd(r.gmem_read(b + 4)) == ed then best = b; break end; best = best or b end end
      s.b = best
    end
    local b = s.b
    if not b then return s end
    if r.gmem_read(b + 6) == r.gmem_read(b + 7) then
      if #s.q > 0 then
        local n = math.min(500, #s.q)
        for i = 1, n do r.gmem_write(b + 62 + i * 2, s.q[i][1]); r.gmem_write(b + 63 + i * 2, s.q[i][2]) end
        r.gmem_write(b + 8, n); r.gmem_write(b + 6, r.gmem_read(b + 6) + 1)
        s.q = {}; s.hold = now + 0.12
      else
        if s.pend then
          r.Undo_BeginBlock2(0)
          r.TrackFX_SetParam(track, d.fx, EDITS, ((r.TrackFX_GetParam(track, d.fx, EDITS)) + 1) % 16777216)
          r.Undo_EndBlock2(0, "Tobo FX Rack: Filther " .. s.pend, 2)
          s.pend = nil
        end
        if now > (s.hold or 0) then
          local rev = r.gmem_read(b + 5)
          for e = 1, 2 do
            local o, E = b + 30 + (e - 1) * 16, s.E[e] or { x = {}, y = {}, c = {} }
            for i, k in ipairs(ENVK) do E[k] = r.gmem_read(o + 1 + i) end
            if rev ~= s.rev or #E.x ~= rd(r.gmem_read(o)) then
              E.x, E.y, E.c = {}, {}, {}
              for i = 0, clamp(rd(r.gmem_read(o)), 0, 64) - 1 do
                local a = b + 1100 + (e - 1) * 200
                E.x[i + 1], E.y[i + 1], E.c[i + 1] = r.gmem_read(a + i * 2), r.gmem_read(a + i * 2 + 1), rd(r.gmem_read(a + 128 + i))
              end
            end
            s.E[e] = E
          end
          s.rev = rev
        end
      end
    end
    s.pk = math.max(r.gmem_read(b + 10), (s.pk or 0) * 0.97)
    return s
  end

  local function send(s, e, what)
    local E, o, q = s.E[e], (e - 1) * 1000, s.q
    for i = 1, #E.x do q[#q + 1] = { o + (i - 1) * 2, E.x[i] }; q[#q + 1] = { o + (i - 1) * 2 + 1, E.y[i] }; q[#q + 1] = { o + 199 + i, E.c[i] or 0 } end
    q[#q + 1] = { o + 300, #E.x }
    if what then s.pend = what end
  end
  local function send1(s, e, k, v, what)
    for i, n in ipairs(ENVK) do if n == k then s.q[#s.q + 1] = { (e - 1) * 1000 + 309 + i, v } end end
    s.E[e][k] = v
    if what then s.pend = what end
  end


  local G
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if G and (moved or not has[G.guid]) then G = nil end end
  local function press(x, y, w, h) if H.mouse.pressed and not G and not H.busy() and H.hit_rect(x, y, w, h) then H.mouse.pressed = false; return true end end
  local function btn(x, y, w, s, on, h)
    h = h or 12
    H.box(x, y, w, h, on and H.ONC or H.WHITE); H.label_box(x, y, w, h, s, 3, H.INK)
    return press(x, y, w, h)
  end
  local function get(track, d, n) return (r.TrackFX_GetParam(track, d.fx, n - 1)) end
  local function set(track, d, n, v, what) r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, d.fx, n - 1, v); r.Undo_EndBlock2(0, "Tobo FX Rack: Filther " .. what, -1) end
  local function bit(track, d, n, k) return rd(get(track, d, n)) & k ~= 0 end
  local function flip(track, d, n, k, what)
    local v = rd(get(track, d, n))

    if n == 58 and v & 1 ~= 0 then v = (v & ~1 & ~(256 + 512)) | 4 | 8 | 16 | 32 | 64 | 128 end
    set(track, d, n, v ~ k, what .. (v & k ~= 0 and " off" or " on"))
  end
  local function flag(track, d, n, k, label, x, y, w, what) if btn(x, y, w, label, bit(track, d, n, k)) then flip(track, d, n, k, what or label:lower()) end end
  local function sw(track, d, n, label, x, y, w, inv)
    local on = (get(track, d, n) > 0.5) ~= (inv or false)
    if btn(x, y, w, label, on) then set(track, d, n, get(track, d, n) > 0.5 and 0 or 1, label:lower() .. (on and " off" or " on")) end
  end
  local function choose(x, y, w, id, text, items, v, pick, lw)
    H.box(x, y, w, 12, H.WHITE); H.label_box(x, y, w - 8, 12, text, 3, H.INK)
    local ax, ay = parts().px(x + w - 8, y + 4.5)
    r.ImGui_DrawList_AddTriangleFilled(H.dl(), ax, ay, ax + H.u(5), ay, ax + H.u(2.5), ay + H.u(3), H.col(H.INK))
    if press(x, y, w, 12) then H.open_list("fth" .. id, x, y, w, 12, lw or w, items, v, pick) end
  end
  local function menu(track, d, n, x, y, w, id, t, what, lw)
    local v = rd(get(track, d, n))
    choose(x, y, w, id, t[v + 1] or tostring(v), names(t), v, function(k) set(track, d, n, k, what) end, lw)
  end
  local function kn(track, d, n, label, cx, cy, s, kr) parts().knob(track, d, n - 1, label, cx, cy, s, kr) end
  local pc = function(v) return ("%.0f %%"):format(100 * v) end
  local pm = function(v) return ("%+.0f %%"):format(100 * v) end
  local db = function(v) return ("%+.1f dB"):format(v) end
  local function dot(x, y, on) local a, b = parts().px(x, y)
    r.ImGui_DrawList_AddCircleFilled(H.dl(), a, b, H.u(3), H.col(H.WHITE), 0); r.ImGui_DrawList_AddCircle(H.dl(), a, b, H.u(3), H.col(on and H.INK or 0xb4bfc9), 0, H.LNp()) end
  local function hzs(v) return v and v > 1 and parts().hz(v) end



  local function nodes(track, d, side)
    local n = clamp(rd(get(track, d, side)), 2, 9)
    local o = side == 1 and 17 or 1
    local X, Y = { 0 }, { 0 }
    for k = 1, n - 1 do
      X[k + 1] = k == n - 1 and 1 or math.abs(get(track, d, o + 2 * k)); Y[k + 1] = math.abs(get(track, d, k == 8 and o + 17 or o + 1 + 2 * k))
    end
    return X, Y, n, o
  end
  local function yslider(o, k) return k == 8 and o + 17 or o + 1 + 2 * k end
  local function shaper(track, d, s, x, y, w, h)
    local A = parts()
    A.rect(x, y, x + w, y + h, H.WHITE)
    local cx, cy, hw, hh = x + w / 2, y + h / 2, w / 2 - 3, h / 2 - 3
    A.line(x, cy, x + w, cy, 0xc3cbd4); A.line(cx, y, cx, y + h, 0xc3cbd4); A.line(cx - hw, cy + hh, cx + hw, cy - hh, GRID)
    local kind = rd(get(track, d, 56))

    if s.b then
      local g = function(i) return clamp(r.gmem_read(s.b + i), 0, 1) end
      local ip, op, im, om = math.max(g(24), g(25)), math.max(g(28), g(29)), math.max(g(22), g(23)), math.max(g(26), g(27))
      A.rect(cx, cy - hh * op, cx + hw * ip, cy, PALE); A.rect(cx - hw * im, cy, cx, cy + hh * om, PALE)
    end
    local f
    s.nodes = {}
    if kind == 0 then
      local X1, Y1, n1, o1 = nodes(track, d, 1); local X2, Y2, n2, o2 = nodes(track, d, 2)
      local a, b = M.spline(X1, Y1), M.spline(X2, Y2)
      f = function(v) if v >= 0 then return a(v) end return -b(-v) end
      for k = 1, n1 - 1 do s.nodes[#s.nodes + 1] = { cx + hw * X1[k + 1], cy - hh * Y1[k + 1], 1, k, k == n1 - 1, o1, n1 } end
      for k = 1, n2 - 1 do s.nodes[#s.nodes + 1] = { cx - hw * X2[k + 1], cy + hh * Y2[k + 1], 2, k, k == n2 - 1, o2, n2 } end
    elseif kind == 1 then f = function(v) local t = exp(8 * v); return 0.25 * (t - 1) / (t + 1) end
    elseif kind == 2 then f = function(v) return v / (1 + 2 * math.abs(v)) end
    elseif kind == 4 then f = function(v) return math.sin(2 * math.pi * v) end
    elseif kind == 5 then f = function(v) local t = exp(-2 * v); return 2 / (1 + t) - 1 end
    else f = function(v) return v end end
    local pts = {}
    for i = -48, 48 do pts[#pts + 1] = cx + hw * i / 48; pts[#pts + 1] = cy - hh * clamp(f(i / 48), -1.03, 1.03) end
    A.curve(pts, BLUE, 1.6 * H.LNp())
    for _, q in ipairs(s.nodes) do dot(q[1], q[2], true) end
    s.shp = { cx = cx, cy = cy, hw = hw, hh = hh, f = f }
    if kind ~= 0 then return end
    local mx, my = H.mouse.x / z(), H.mouse.y / z()
    if not H.hit_rect(x, y, w, h) or G or H.busy() then return end
    local best, bd
    for _, q in ipairs(s.nodes) do local e = (q[1] - mx) ^ 2 + (q[2] - my) ^ 2; if not bd or e < bd then best, bd = q, e end end
    if H.mouse.rpressed and bd and bd < 49 then
      H.mouse.rpressed = false
      local side, k, last, o, n = best[3], best[4], best[5], best[6], best[7]
      if last or n <= 2 then M.msg = { r.time_precise(), "the end node stays" }; return end

      r.Undo_BeginBlock2(0)
      local function P(i, v) r.TrackFX_SetParam(track, d.fx, i - 1, v) end
      if k ~= n - 2 then P(o + 2 * k, math.abs(get(track, d, o + 2 * (n - 2)))); P(yslider(o, k), math.abs(get(track, d, yslider(o, n - 2)))) end
      P(yslider(o, n - 2), math.abs(get(track, d, yslider(o, n - 1)))); P(side, n - 1)
      r.Undo_EndBlock2(0, "Tobo FX Rack: Filther node out", -1)
      return
    end
    if not H.mouse.pressed then return end
    H.mouse.pressed = false
    local add
    if not bd or bd > 49 then
      local side = mx >= cx and 1 or 2
      local _, _, n, o = nodes(track, d, side)
      local top = 9 - math.max(bit(track, d, 35, 32) and 2 or 0, rd(get(track, d, 50)) // 2 > 3 and 1 or 0)
      if n >= top then M.msg = { r.time_precise(), ("%d nodes at most"):format(top - 1) }; return end
      r.Undo_BeginBlock2(0)
      local function P(i, v) r.TrackFX_SetParam(track, d.fx, i - 1, v) end
      P(yslider(o, n), math.abs(get(track, d, yslider(o, n - 1))))
      P(o + 2 * (n - 1), clamp(math.abs(mx - cx) / hw, 0, 1)); P(yslider(o, n - 1), clamp((side == 1 and cy - my or my - cy) / hh, 0, 1)); P(side, n + 1)
      best = { mx, my, side, n - 1, false, o, n + 1 }; add = true
    end
    local side, k, last, o = best[3], best[4], best[5], best[6]
    local dx, dy = best[1] - mx, best[2] - my
    G = { guid = d.guid, step = function()
      local px, py = H.mouse.x / z() + dx, H.mouse.y / z() + dy
      if not last then r.TrackFX_SetParam(track, d.fx, o + 2 * k - 1, clamp((side == 1 and px - cx or cx - px) / hw, 0, 1)) end
      r.TrackFX_SetParam(track, d.fx, yslider(o, k) - 1, clamp((side == 1 and cy - py or py - cy) / hh, 0, 1))
    end, done = function() if not add then r.Undo_BeginBlock2(0) end; r.Undo_EndBlock2(0, "Tobo FX Rack: Filther " .. (add and "new node" or "curve"), -1) end }
  end


  local function spectrum(track, d, s, x, y, w, h)
    local A = parts()
    A.rect(x, y, x + w, y + h, H.WHITE)
    local L3 = log(1000)
    local function X_of(f) return x + w * log(clamp(f, 20, 20000) / 20) / L3 end
    for _, g in ipairs({ { 100, "100" }, { 1000, "1k" }, { 10000, "10k" } }) do A.line(X_of(g[1]), y, X_of(g[1]), y + h, GRID); H.text(X_of(g[1]), g[2], 3, GREY, y + h + 6, "c") end
    if not s.b then H.text(x + w / 2, A.is_copy(d) and "waiting for Filther ..." or "the fixed copy shows the spectrum", 3, H.INK, y + h / 2, "c"); return end

    local function lev(o, i) local v = r.gmem_read(s.b + o + i); return v > 1e-7 and clamp((20 * log(v, 10) + 4.5 * (i * L3 / 160 + log(0.02)) / log(2) + 78) / 84, 0, 1) or 0 end
    local pts, any = {}, 0
    for i = 0, 159 do
      local v = lev(1900, i)
      if v > 0 then A.rect(x + w * i / 160, y + h * (1 - v), x + w * (i + 1) / 160, y + h, PALE) end
      local o = lev(2060, i); any = math.max(any, o)
      pts[#pts + 1] = x + w * (i + 0.5) / 160; pts[#pts + 1] = y + 0.8 + (h - 1.6) * (1 - o)
    end
    if any > 0 then A.curve(pts, BLUE, 1.6 * H.LNp()) end
    s.any = any
    for i, e in ipairs({ { 47, 20, 4, "1" }, { 40, 21, 8, "2" } }) do
      local f = r.gmem_read(s.b + e[2])
      if rd(get(track, d, e[1])) > 0 and not bit(track, d, 35, e[3]) and f > 1 then
        A.line(X_of(f), y, X_of(f), y + h, ORANGE); H.text(clamp(X_of(f) + 5, x + 4, x + w - 4), e[4], 3, H.INK, y + 5 + (i - 1) * 9, "c")
      end
    end
  end


  local COLS = { "LEVEL", "LFO", "ENV 1", "ENV 2", "KEY", "PITCH" }
  local ROWS = {
    { "GAIN", { 58, 64 }, { 58, 128 }, 65, 66 }, { "SHAPER", { 58, 2 } },
    { "FILTER 1", { 58, 4, 77 }, { 58, 8, 79 }, { 67, 0, 81 }, { 68, 0, 82 }, { 58, 256 }, { 58, 1024 } },
    { "FILTER 2", { 58, 16, 78 }, { 58, 32, 80 }, { 69, 0, 83 }, { 70, 0, 84 }, { 58, 512 }, { 58, 2048 } },
    { "MORPH", { 35, 1024 }, { 35, 2048 }, 71, 72 }, { "LFO", { 35, 4096 }, false, 73, 74 }, { "FEEDBACK", { 35, 64 }, { 35, 128 }, 75, 76 } }
  M.ROWS = ROWS
  local function matrix(track, d, x, y)
    local copy = parts().is_copy(d)
    for i, c in ipairs(COLS) do H.text(x + 58 + (i - 1) * 25, c, 3, H.INK, y + 8, "c") end
    for j, row in ipairs(ROWS) do
      local yy = y + 15 + (j - 1) * 15.5
      H.text(x + 42, row[1], 3, H.INK, yy + 6, "r")
      for i = 1, 6 do
        local e = row[i + 1]
        if type(e) == "number" then e = { e, 0 } end
        if e and (e[1] < 65 or copy) then
          local on = e[2] == 0 and get(track, d, e[1]) > 0.5 or e[2] ~= 0 and bit(track, d, e[1], e[2])
          local mode = e[3] and copy and rd(get(track, d, e[3])) or 0
          local what = COLS[i]:lower() .. " to " .. row[1]:lower()
          if btn(x + 47 + (i - 1) * 25, yy, 22, on and (e[3] and ({ [0] = "on", "cut", "res" })[mode] or "on") or "", on) then
            local function P(n, v) r.TrackFX_SetParam(track, d.fx, n - 1, v) end
            if not e[3] or not copy or not on or mode == 2 then
              if on and e[3] and copy then r.Undo_BeginBlock2(0); P(e[3], 0); r.Undo_EndBlock2(0, "Tobo FX Rack: Filther " .. what, -1) end
              if e[2] == 0 then set(track, d, e[1], on and 0 or 1, what .. (on and " off" or " on")) else flip(track, d, e[1], e[2], what) end
            else set(track, d, e[3], mode + 1, what .. (mode == 0 and ": cutoff only" or ": resonance only")) end
          end
        end
      end
    end
  end


  local PAGES = { "Level", "LFO", "Env 1", "Env 2", "Feedbk", "Output" }
  local function page_level(track, d, s, x, y)
    local A = parts()
    local m = rd(get(track, d, 45))
    menu(track, d, 45, x + 6, y + 5, 92, "dyn", DMODE, "level mode")
    flag(track, d, 35, 1, "Look-ahead", x + 104, y + 5, 54, "look-ahead")
    local mul = rd(get(track, d, 57))
    local function mx(a, b) return (mul & a ~= 0 and 8 or 1) * (mul & b ~= 0 and 4 or 1) end
    local direct, midi, wheel = m == 1 or m == 7 or m == 9, m == 2 or m == 4, m >= 10
    local th, at, de = get(track, d, 59), get(track, d, 60), get(track, d, 61)
    local function t(v) return v >= 1 and ("%.1f s"):format(v) or ("%.0f ms"):format(v * 1000) end
    kn(track, d, 59, midi and "HOLD" or "THRESH", x + 24, y + 44, midi and t(th) or wheel and pc(th) or ("%.1f dB"):format(10 * log(math.max(1e-6, th), 10)))
    kn(track, d, 60, "ATTACK", x + 72, y + 44, (direct or wheel) and ("%.1f"):format(at) or t(at * mx(1, 2) / 100))
    kn(track, d, 61, "DECAY", x + 120, y + 44, direct and ("%.1f"):format(de) or t(math.max(0.05, de * mx(4, 8)) * log(2) / 100))
    kn(track, d, 64, "RMS", x + 168, y + 44, t(get(track, d, 64) * mx(16, 32) / 1000))
    for i, e in ipairs({ { 72, 1, 2, "attack" }, { 120, 4, 8, "decay" }, { 168, 16, 32, "RMS" } }) do
      flag(track, d, 57, e[2], "x8", x + e[1] - 19, y + 66, 18, e[4] .. " x8"); flag(track, d, 57, e[3], "x4", x + e[1] + 1, y + 66, 18, e[4] .. " x4")
    end
    local gx, gy, gw, gh = x + 6, y + 83, 210, 38
    A.rect(gx, gy, gx + gw, gy + gh, H.WHITE)
    if s.b then
      local h, a, b = rd(r.gmem_read(s.b + 1500)), {}, {}
      for i = 0, 127 do
        local o = s.b + 1501 + ((h + 1 + i) % 128) * 3
        local xx = gx + gw * i / 127
        local v = clamp(r.gmem_read(o + 1), 0, 1)
        if v > 0.004 then A.rect(xx, gy + gh * (1 - v), xx + gw / 127, gy + gh, PALE) end
        a[#a + 1] = xx; a[#a + 1] = gy + gh - 0.7 - (gh - 1.4) * clamp(r.gmem_read(o), 0, 1)
        b[#b + 1] = xx; b[#b + 1] = gy + gh * (1 - clamp(r.gmem_read(o + 2), 0, 1))
      end
      A.curve(b, 0x9aa7b3); A.curve(a, ORANGE, 1.6 * H.LNp())
      if not midi and not wheel then local ty = gy + gh * (1 - math.sqrt(clamp(th, 0, 1))); A.line(gx, ty, gx + gw, ty, H.INK) end
    end
  end
  local function page_lfo(track, d, s, x, y)
    local A = parts()
    local copy, k = A.is_copy(d), rd(get(track, d, 36))
    menu(track, d, 36, x + 6, y + 5, 92, "lfo", LFON, "LFO wave")
    local f = rd(get(track, d, 38))
    flag(track, d, 38, 1, "Note", x + 104, y + 5, 28, "LFO from the notes"); flag(track, d, 38, 2, "Tempo", x + 135, y + 5, 32, "LFO tempo"); flag(track, d, 38, 4, "Center", x + 170, y + 5, 34, "LFO centred")
    local rt = get(track, d, 37)
    kn(track, d, 37, "RATE", x + 24, y + 44, f & 2 ~= 0 and rate_name(rt) or ("%.2f Hz"):format((1 + 2 * rt) ^ 4 - 1))
    kn(track, d, 39, "RANGE", x + 72, y + 44, ("%.2f"):format(get(track, d, 39)))
    if copy then kn(track, d, 89, "RATE MOD", x + 120, y + 44, pm(get(track, d, 89))); kn(track, d, 90, "RANGE MOD", x + 168, y + 44, ("%+.2f"):format(get(track, d, 90))) end
    flag(track, d, 35, 16, "Smooth", x + 180, y + 66, 36, "LFO smooth")
    local gx, gy, gw, gh = x + 6, y + 83, 210, 38
    A.rect(gx, gy, gx + gw, gy + gh, H.WHITE); A.line(gx, gy + gh / 2, gx + gw, gy + gh / 2, GRID)
    if k > 0 then
      local pts, turns = {}, (k >= 10 and k <= 14) and 4 or 2
      for i = 0, 210 do pts[#pts + 1] = gx + gw * i / 210; pts[#pts + 1] = gy + 2 + (gh - 4) * (1 - clamp(M.lfo(k, turns * i / 210), 0, 1)) end
      A.curve(pts, BLUE, 1.4 * H.LNp())
      if s.b then local v = r.gmem_read(s.b + 14) + (f & 4 ~= 0 and 0.5 or 0); local yy = gy + 2 + (gh - 4) * (1 - clamp(v, 0, 1)); A.line(gx, yy, gx + gw, yy, ORANGE) end
    end
  end

  local CURVES = { [0] = "line", "smooth", "fast", "slow" }
  local function at_env(E, v)
    local x0, y0 = 0, 0
    for i = 1, #E.x do
      if v <= E.x[i] or i == #E.x then
        local u, dy, c = clamp((v - x0) / math.max(1e-6, E.x[i] - x0), 0, 1), E.y[i] - y0, E.c[i] or 0
        return y0 + dy * (c == 1 and u * u * (3 - 2 * u) or c == 2 and 1 - exp(-5 * u) or c == 3 and u ^ 3 or u), i
      end
      x0, y0 = E.x[i], E.y[i]
    end
    return 0, 1
  end
  M.at_env = at_env
  local function page_env(track, d, s, x, y, e)
    local A = parts()
    local E = s.E[e]
    if not (s.b and E and #E.x > 1) then H.text(x + 110, A.is_copy(d) and "waiting for Filther ..." or "the fixed copy shows the envelopes", 3, H.INK, y + 60, "c"); return end
    local li = clamp(fl(E.sp * 24), 0, 23)
    choose(x + 6, y + 5, 54, "len" .. e, LITEMS[li + 1][2], LITEMS, li, function(k) send1(s, e, "sp", (k + 0.5) / 24, "envelope length") end)
    local nm = "envelope " .. e .. " "
    if btn(x + 64, y + 5, 28, "Note", E.trig == 1) then send1(s, e, "trig", E.trig == 1 and 2 or 1, nm .. "from the notes") end
    if btn(x + 95, y + 5, 24, "Vel", E.vel == 1) then send1(s, e, "vel", E.vel == 1 and 2 or 1, nm .. "velocity") end
    if btn(x + 122, y + 5, 28, "Soft", E.soft == 1) then send1(s, e, "soft", E.soft == 1 and 2 or 1, nm .. "soft") end
    if btn(x + 153, y + 5, 28, "Loop", E.auto == 1 and E.noloop ~= 1) then
      local on = E.auto == 1 and E.noloop ~= 1
      send1(s, e, "auto", on and 2 or 1); send1(s, e, "noloop", 0, nm .. (on and "loop off" or "loop"))
    end
    if btn(x + 184, y + 5, 32, "Ping", E.bidi > 0) then send1(s, e, "bidi", E.bidi > 0 and 0 or 1, nm .. "both ways") end
    local gx, gy, gw, gh = x + 8, y + 24, 206, 84
    A.rect(gx, gy, gx + gw, gy + gh, H.WHITE)
    for i = 1, 3 do A.line(gx + gw * i / 4, gy, gx + gw * i / 4, gy + gh, GRID) end
    local loops = E.noloop ~= 1 and (E.auto == 1 or E.trig == 1)
    if loops then A.rect(gx + gw * E.ls, gy, gx + gw * E.le, gy + gh, 0xe9f1fa) end
    local pts = {}
    for i = 0, 206 do pts[#pts + 1] = gx + i; pts[#pts + 1] = gy + 2 + (gh - 4) * (1 - clamp(at_env(E, i / 206), 0, 1)) end
    A.curve(pts, BLUE, 1.6 * H.LNp())
    local now = r.gmem_read(s.b + 31 + (e - 1) * 16)
    if now >= 0 and now <= 1 then A.line(gx + gw * now, gy, gx + gw * now, gy + gh, ORANGE) end
    if loops then for _, v in ipairs({ E.ls, E.le }) do A.rect(gx + gw * v - 1.5, gy + gh, gx + gw * v + 1.5, gy + gh + 6, H.INK) end end
    s.epos = {}
    for i = 1, #E.x do s.epos[i] = { gx + gw * E.x[i], gy + 2 + (gh - 4) * (1 - E.y[i]) }; dot(s.epos[i][1], s.epos[i][2], true) end
    H.text(gx, loops and "loop: drag the two black marks" or "press: new point   right click: out   Shift: bend", 3, H.INK, y + 119)
    s.eg = { gx, gy, gw, gh }
    local mx, my = H.mouse.x / z(), H.mouse.y / z()
    if G or H.busy() then return end
    if loops and H.mouse.pressed and H.hit_rect(gx - 4, gy + gh, gw + 8, 9) then
      H.mouse.pressed = false
      local k = math.abs(mx - gx - gw * E.ls) < math.abs(mx - gx - gw * E.le) and "ls" or "le"
      G = { guid = d.guid, step = function() local v = clamp((H.mouse.x / z() - gx) / gw, k == "le" and E.ls + 0.01 or 0, k == "ls" and E.le - 0.01 or 1); if v ~= E[k] and #s.q == 0 then send1(s, e, k, v) end end,
        done = function() send1(s, e, k, E[k], nm .. "loop") end }
      return
    end
    if not H.hit_rect(gx - 3, gy - 2, gw + 6, gh + 2) then return end
    local best, bd
    for i, q in ipairs(s.epos) do local v = (q[1] - mx) ^ 2 + (q[2] - my) ^ 2; if not bd or v < bd then best, bd = i, v end end
    if H.mouse.rpressed and bd < 49 then
      H.mouse.rpressed = false
      if best == #E.x or #E.x <= 2 then M.msg = { r.time_precise(), "the end point stays" }; return end
      table.remove(E.x, best); table.remove(E.y, best); table.remove(E.c, best); send(s, e, nm .. "point out"); return
    end
    if not H.mouse.pressed then return end
    H.mouse.pressed = false
    local vx = clamp((mx - gx) / gw, 0.001, 0.999)
    if H.mouse.shift then
      local _, i = at_env(E, vx); E.c[i] = ((E.c[i] or 0) + 1) % 4
      M.msg = { r.time_precise(), CURVES[E.c[i]] }; send(s, e, nm .. "bend " .. CURVES[E.c[i]]); return
    end
    if bd > 49 then
      if #E.x >= 60 then return end
      local _, i = at_env(E, vx)
      table.insert(E.x, i, vx); table.insert(E.y, i, clamp(1 - (my - gy - 2) / (gh - 4), 0, 1)); table.insert(E.c, i, E.c[i] or 0); best = i
    end
    local i = best
    G = { guid = d.guid, step = function()
      local nx, ny = clamp((H.mouse.x / z() - gx) / gw, (E.x[i - 1] or 0) + 0.002, (E.x[i + 1] or 1.002) - 0.002), clamp(1 - (H.mouse.y / z() - gy - 2) / (gh - 4), 0, 1)
      if i == #E.x then nx = 1 end
      if (nx ~= E.x[i] or ny ~= E.y[i]) and #s.q == 0 then E.x[i], E.y[i] = nx, ny; send(s, e) end
    end, done = function() send(s, e, nm .. "drawn") end }
  end
  local function page_feedback(track, d, s, x, y)
    flag(track, d, 35, 32, "Feedback on", x + 6, y + 5, 70, "feedback")
    local ti = get(track, d, 16)
    local mul = (bit(track, d, 35, 256) and 16 or 1) * (bit(track, d, 35, 512) and 8 or 1) * (bit(track, d, 35, 8192) and 6 or 1)
    if not bit(track, d, 35, 32) then
      H.text(x + 110, "turn it on for its amount and time", 3, H.INK, y + 60, "c"); return
    end
    local ms = 3.125 * (2 ^ clamp(ti, 0, 1) - 1) * mul
    kn(track, d, 15, "AMOUNT", x + 40, y + 52, pc(get(track, d, 15)), 11); kn(track, d, 16, "TIME", x + 94, y + 52, ms >= 1000 and ("%.2f s"):format(ms / 1000) or ("%.1f ms"):format(ms), 11)
    kn(track, d, 31, "AMOUNT MOD", x + 148, y + 50, pm(get(track, d, 31))); kn(track, d, 32, "TIME MOD", x + 194, y + 50, pm(get(track, d, 32)))
    H.text(x + 24, "TIME", 3, H.INK, y + 102)
    flag(track, d, 35, 256, "x16", x + 50, y + 96, 24, "feedback x16"); flag(track, d, 35, 512, "x8", x + 77, y + 96, 24, "feedback x8"); flag(track, d, 35, 8192, "x6", x + 104, y + 96, 24, "feedback x6")
  end
  local function page_output(track, d, s, x, y)
    local copy = parts().is_copy(d)
    local OSN = { "No oversampling", "2 x", "3 x", "4 x", "5 x", "6 x", "7 x", "8 x" }
    local o = clamp(rd(get(track, d, 54)), 1, 8)
    choose(x + 6, y + 5, 92, "os", OSN[o], names(OSN, 1), o, function(k) set(track, d, 54, k, "oversampling") end)
    flag(track, d, 50, 1, "Linear phase", x + 104, y + 5, 62, "linear phase")
    flag(track, d, 55, 4, "Inertia", x + 170, y + 5, 46, "inertia")
    kn(track, d, 33, "KEY AMOUNT", x + 32, y + 50, pc(get(track, d, 33)))
    H.text(x + 32, "how far KEY and", 3, H.INK, y + 84, "c"); H.text(x + 32, "PITCH go", 3, H.INK, y + 94, "c")
    if copy then
      local L = { { 85, "Auto gain" }, { 91, "Ceiling +12" }, { 86, "DC filter", true }, { 88, "Mono" }, { 87, "Invert" } }
      for i, e in ipairs(L) do sw(track, d, e[1], e[2], x + 76 + ((i - 1) % 2) * 72, y + 28 + ((i - 1) // 2) * 17, 68, e[3]) end
    end
    flag(track, d, 35, 16384, "New cutoff scale", x + 76, y + 82, 140, "newer cutoff scale")
  end


  local function filter(track, d, s, x, y, w, i)
    local e = i == 1 and { 47, 48, 49, 62, 63, 4 } or { 40, 41, 42, 43, 44, 8 }
    H.cell(x, y, w, 126)
    local k, off = rd(get(track, d, e[1])), bit(track, d, 35, e[6])
    u2().pick(track, d, e[1] - 1, x + 6, y + 5, w - 34, FN[k] or tostring(k), FLIST, "filter " .. i)
    if btn(x + w - 25, y + 5, 19, "On", not off and k > 0) then flip(track, d, 35, e[6], "filter " .. i .. " bypass") end
    local hz = s.b and hzs(r.gmem_read(s.b + 19 + i))
    kn(track, d, e[2], "CUTOFF", x + 32, y + 48, hz or pc(get(track, d, e[2])), 11); kn(track, d, e[3], "RESO", x + w - 32, y + 48, pc(get(track, d, e[3])), 11)
    kn(track, d, e[4], "CUT MOD", x + 32, y + 104, pm(get(track, d, e[4]))); kn(track, d, e[5], "RESO MOD", x + w - 32, y + 104, pm(get(track, d, e[5])))
  end
  function M.draw(track, d, x0)
    local A = parts()
    if H.list_open() then H.mouse.pressed = false; H.mouse.rpressed = false end
    local s = store(track, d)
    s.x0 = x0
    local y = H.M + 22

    local x, w = x0 + 8, 218
    H.cell(x, y, w, 126)
    shaper(track, d, s, x + 8, y + 8, 118, 94)
    flag(track, d, 55, 1, "Clip in", x + 8, y + 108, 57, "clip in"); flag(track, d, 55, 2, "Clip out", x + 69, y + 108, 57, "clip out")
    menu(track, d, 56, x + 132, y + 5, 80, "shape", SHAPE, "shape")
    kn(track, d, 52, "IN", x + 152, y + 48, db(get(track, d, 52)), 11); kn(track, d, 53, "OUT", x + 194, y + 48, db(get(track, d, 53)), 11)
    kn(track, d, 51, "IN MOD", x + 152, y + 104, pm(get(track, d, 51)))

    local om, used = get(track, d, 17), bit(track, d, 35, 2)
    if not used and om == 0 then s.om0 = true elseif not used and s.om0 then r.TrackFX_SetParam(track, d.fx, 34, rd(get(track, d, 35)) | 2); used = true end
    if used or om == 0 then kn(track, d, 17, "OUT MOD", x + 194, y + 104, pm(om))
    elseif btn(x + 176, y + 98, 36, "Out mod", false) then flip(track, d, 35, 2, "out mod") end

    filter(track, d, s, x0 + 232, y, 112, 1); filter(track, d, s, x0 + 350, y, 112, 2)

    x, w = x0 + 468, 194
    H.cell(x, y, w, 126)
    local ro = rd(get(track, d, 50))
    choose(x + 6, y + 5, 74, "route", ROUTE[ro // 2 + 1] or tostring(ro), names(ROUTE), ro // 2, function(k) set(track, d, 50, k * 2 + ro % 2, "routing") end)
    menu(track, d, 46, x + 84, y + 5, 70, "smode", SMODE, "filter 1's stereo mode", 78)
    if s.pk then local v = 20 * log(math.max(1e-6, s.pk), 10); H.text(x + w - 6, v > -99 and ("%.0f dB"):format(v) or "-", 3, v > 0 and ORANGE or H.INK, y + 15.5, "r"); H.text(x + w - 6, "PEAK", 3, H.INK, y + 7, "r") end
    local morph = ro // 2 >= 4
    spectrum(track, d, s, x + 6, y + 22, morph and 138 or 182, 88)
    if morph then kn(track, d, 18, "MORPH", x + 168, y + 46, pc(get(track, d, 18))); kn(track, d, 34, "MORPH MOD", x + 168, y + 98, pm(get(track, d, 34))) end
    if M.msg and r.time_precise() - M.msg[1] < 2.5 then H.text(x0 + 16, M.msg[2], 3, ORANGE, y + 97) end

    x, w = x0 + 668, 202
    H.cell(x, y, w, 126)
    matrix(track, d, x + 2, y)

    for i, n in ipairs(PAGES) do if btn(x0 + 876, y + 4 + (i - 1) * 21.2, 36, n, s.page == i) then s.page = i end end
    x, w = x0 + 918, 224
    H.cell(x, y, w, 126)
    if G and G.guid == d.guid then G.step(); if not H.mouse.down then local g = G; G = nil; g.done() end end
    local pg = s.page
    if pg == 1 then page_level(track, d, s, x, y) elseif pg == 2 then page_lfo(track, d, s, x, y) elseif pg == 3 or pg == 4 then page_env(track, d, s, x, y, pg - 2)
    elseif pg == 5 then page_feedback(track, d, s, x, y) else page_output(track, d, s, x, y) end
    u2().draw_menu(track, d)
  end

  return M
end
