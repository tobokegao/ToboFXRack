-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)



local r = reaper
local E = {}
local LN10, LN2 = math.log(10), math.log(2)
local function db10(x) return 10 * math.log(math.max(x, 1e-30)) / LN10 end


local function an2(b0, b1, b2, a0, a1, a2, w)
  local nr, ni = b2 - b0 * w * w, b1 * w
  local dr, di = a2 - a0 * w * w, a1 * w
  return (nr * nr + ni * ni) / math.max(dr * dr + di * di, 1e-30)
end

local function dg2(b0, b1, b2, a0, a1, a2, om)
  local c1, s1, c2, s2 = math.cos(om), math.sin(om), math.cos(2 * om), math.sin(2 * om)
  local nr, ni = b0 + b1 * c1 + b2 * c2, -(b1 * s1 + b2 * s2)
  local dr, di = a0 + a1 * c1 + a2 * c2, -(a1 * s1 + a2 * s2)
  return (nr * nr + ni * ni) / math.max(dr * dr + di * di, 1e-30)
end
local function butter_q(order)
  local t = {}
  for k = 0, order // 2 - 1 do t[#t + 1] = 1 / (2 * math.cos(math.pi * (2 * k + 1) / (2 * order))) end
  return t
end





E.PQ_SHAPES = { "Bell", "Low Shelf", "Low Cut", "High Shelf", "High Cut", "Notch", "Band Pass", "Tilt Shelf", "Flat Tilt", "All Pass" }
function E.pq_db(shape, f, f0, g, Q, slope)
  local w = f / f0
  local A = 10 ^ (g / 40)
  local q = Q / math.sqrt(2)
  if shape == 0 then return db10(an2(1, A / q, 1, 1, 1 / (A * q), 1, w))
  elseif shape == 1 or shape == 3 then
    local qs, sa = math.sqrt(Q / 2), math.sqrt(A)
    if shape == 1 then return db10(A * A * an2(1, sa / qs, A, A, sa / qs, 1, w)) end
    return db10(A * A * an2(A, sa / qs, 1, 1, sa / qs, A, w))
  elseif shape == 2 or shape == 4 then
    local order = (slope or 12) > 96 and 16 or math.max(1, math.floor((slope or 12) / 6 + 0.5))
    local qs, m = butter_q(order), 1
    for i, bq in ipairs(qs) do
      local qq = i == #qs and bq * Q or bq
      m = m * (shape == 2 and an2(1, 0, 0, 1, 1 / qq, 1, w) or an2(0, 0, 1, 1, 1 / qq, 1, w))
    end
    if order % 2 == 1 then m = m * (shape == 2 and w * w / (w * w + 1) or 1 / (w * w + 1)) end
    return db10(m)
  elseif shape == 5 then return db10(an2(1, 0, 1, 1, 1 / q, 1, w))
  elseif shape == 6 then return db10(an2(0, 1 / q, 0, 1, 1 / q, 1, w))
  elseif shape == 7 then
    local B = 10 ^ (2 * g / 40); local sb = math.sqrt(B)
    return db10(B * B * an2(B, sb / q, 1, 1, sb / q, B, w)) - g
  elseif shape == 8 then return 2 * g / (math.log(1000) / LN2) * math.log(w) / LN2
  end
  return 0
end

function E.pq_hz(v) return 10 * 3000 ^ v end
function E.pq_hz_v(hz) return math.log(math.max(10, math.min(30000, hz)) / 10) / math.log(3000) end
function E.pq_gain(v) return -30 + 60 * v end
function E.pq_gain_v(g) return (math.max(-30, math.min(30, g)) + 30) / 60 end
function E.pq_q(v) return 0.025 * 1600 ^ v end
function E.pq_q_v(q) return math.log(math.max(0.025, math.min(40, q)) / 0.025) / math.log(1600) end
local SLOPE4 = { { 0, 0 }, { 0.1, 6 }, { 0.2, 12 }, { 0.4, 24 }, { 0.7, 48 }, { 0.8, 72 }, { 0.9, 96 } }
function E.pq_slope(v, version)
  if version == 3 then return ({ 6, 12, 18, 24, 30, 36, 48, 72, 96, 200 })[math.floor(v * 9 + 0.5) + 1] end
  if v > 0.9005 then return 200 end
  for i = 2, #SLOPE4 do
    local a, b = SLOPE4[i - 1], SLOPE4[i]
    if v <= b[1] then return a[2] + (b[2] - a[2]) * (v - a[1]) / (b[1] - a[1]) end
  end
  return 96
end





function E.rq_db(kind, f, f0, g, bw, fs)
  fs = fs or 48000
  local w0 = 2 * math.pi * math.min(f0, fs * 0.49) / fs
  local om = 2 * math.pi * math.min(f, fs * 0.5) / fs
  local cs, sn = math.cos(w0), math.sin(w0)
  local A = 10 ^ (g / 40)
  local alpha = sn * ((math.exp(LN2 / 2 * bw * w0 / sn) - math.exp(-LN2 / 2 * bw * w0 / sn)) / 2)
  if kind == 1 or kind == 4 then
    local Q = 0.707 / math.max(bw, 0.9)
    alpha = sn / (2 * Q)
    local sq = 2 * math.sqrt(A) * alpha
    if kind == 1 then
      return db10(dg2(A * ((A + 1) - (A - 1) * cs + sq), 2 * A * ((A - 1) - (A + 1) * cs), A * ((A + 1) - (A - 1) * cs - sq),
        (A + 1) + (A - 1) * cs + sq, -2 * ((A - 1) + (A + 1) * cs), (A + 1) + (A - 1) * cs - sq, om))
    end
    return db10(dg2(A * ((A + 1) + (A - 1) * cs + sq), -2 * A * ((A - 1) + (A + 1) * cs), A * ((A + 1) + (A - 1) * cs - sq),
      (A + 1) - (A - 1) * cs + sq, 2 * ((A - 1) - (A + 1) * cs), (A + 1) - (A - 1) * cs - sq, om))
  elseif kind == 0 then return db10(dg2((1 + cs) / 2, -(1 + cs), (1 + cs) / 2, 1 + alpha, -2 * cs, 1 - alpha, om))
  elseif kind == 5 then return db10(dg2((1 - cs) / 2, 1 - cs, (1 - cs) / 2, 1 + alpha, -2 * cs, 1 - alpha, om))
  elseif kind == 3 then return db10(dg2(1, -2 * cs, 1, 1 + alpha, -2 * cs, 1 - alpha, om))
  elseif kind == 6 then return db10(dg2(alpha, 0, -alpha, 1 + alpha, -2 * cs, 1 - alpha, om))
  end
  return db10(dg2(1 + alpha * A, -2 * cs, 1 - alpha * A, 1 + alpha / A, -2 * cs, 1 - alpha / A, om))
end


local RQF = {
  20, 21.8, 23.7, 25.6, 27.6, 29.7, 31.8, 34, 36.2, 38.6,
  40.9, 43.4, 45.9, 48.6, 51.3, 54, 56.9, 59.8, 62.9, 66,
  69.2, 72.5, 76, 79.5, 83.1, 86.9, 90.7, 94.7, 98.8, 103,
  107.4, 111.9, 116.5, 121.2, 126.1, 131.2, 136.4, 141.8, 147.3, 153,
  158.9, 164.9, 171.1, 177.6, 184.2, 191, 198, 205.3, 212.7, 220.4,
  228.3, 236.5, 244.9, 253.6, 262.5, 271.7, 281.2, 290.9, 301, 311.4,
  322.1, 333.1, 344.4, 356.1, 368.2, 380.6, 393.4, 406.6, 420.2, 434.2,
  448.6, 463.4, 478.8, 494.5, 510.8, 527.6, 544.8, 562.6, 580.9, 599.8,
  619.3, 639.4, 660, 681.3, 703.3, 725.9, 749.2, 773.2, 797.9, 823.4,
  849.7, 876.7, 904.6, 933.4, 963, 993.5, 1024.9, 1057.3, 1090.7, 1125.1,
  1160.5, 1197.1, 1234.7, 1273.5, 1313.4, 1354.6, 1397, 1440.8, 1485.8, 1532.2,
  1580.1, 1629.3, 1680.1, 1732.5, 1786.4, 1842, 1899.2, 1958.2, 2019, 2081.6,
  2146.2, 2212.7, 2281.2, 2351.8, 2424.6, 2499.6, 2576.8, 2656.5, 2738.5, 2823,
  2910.1, 2999.9, 3092.4, 3187.7, 3285.8, 3387, 3491.3, 3598.7, 3709.4, 3823.5,
  3941, 4062.1, 4186.9, 4315.5, 4448.1, 4584.6, 4725.3, 4870.3, 5019.6, 5173.6,
  5332.2, 5495.6, 5664, 5837.6, 6016.4, 6200.6, 6390.5, 6586.1, 6787.7, 6995.5,
  7209.5, 7430, 7657.3, 7891.5, 8132.8, 8381.4, 8637.6, 8901.6, 9173.7, 9454,
  9742.8, 10040.4, 10347.1, 10663.1, 10988.8, 11324.3, 11670, 12026.3, 12393.4, 12771.6,
  13161.4, 13563.1, 13976.9, 14403.3, 14842.8, 15295.5, 15762.1, 16242.9, 16738.2, 17248.7,
  17774.7, 18316.6, 18875.1, 19450.6, 20043.5, 20654.6, 21284.2, 21932.9, 22601.4, 23290.2,
  24000 }
function E.rq_hz(v)
  v = math.max(0, math.min(1, v)) * 200
  local i = math.min(199, math.floor(v))
  local a, b = math.log(RQF[i + 1]), math.log(RQF[i + 2])
  return math.exp(a + (b - a) * (v - i))
end
function E.rq_hz_v(hz)
  hz = math.max(RQF[1], math.min(RQF[201], hz))
  for i = 1, 200 do
    if hz <= RQF[i + 1] then
      local a, b = math.log(RQF[i]), math.log(RQF[i + 1])
      return ((i - 1) + (math.log(hz) - a) / math.max(b - a, 1e-12)) / 200
    end
  end
  return 1
end
function E.rq_gain(v)
  local amp = v <= 0.5 and 2 * v or 1 + 6 * (v - 0.5)
  return amp > 0 and 20 * math.log(amp) / LN10 or -150
end
function E.rq_gain_v(g)
  local amp = 10 ^ (g / 20)
  return amp <= 1 and amp / 2 or 0.5 + (math.min(4, amp) - 1) / 6
end
function E.rq_bw(v) return 4 * v end
function E.rq_bw_v(bw) return math.max(0, math.min(4, bw)) / 4 end







E.RE_TYPES = { "Bell", "Low Cut (legacy)", "Low Cut", "Low Shelf", "High Shelf", "High Cut (legacy)", "High Cut", "Notch",
  "Band Pass", "Tilt Shelf", "Pultec Low", "All Pass", "Vintage Lo", "Vintage Hi" }
function E.re_hz(x, top) return math.min(10 * math.exp(math.log(2205) * x / 100), top or 30000) end
function E.re_hz_x(hz) return 100 * math.log(math.max(10, hz) / 10) / math.log(2205) end
function E.re_q(x) return 0.1 * math.exp(math.log(400) * x / 100) end
function E.re_q_x(q) return 100 * math.log(math.max(0.1, math.min(40, q)) / 0.1) / math.log(400) end

local function re_sec(k, f, fc, q, db)
  local o = f / fc
  local Z = 0.5 / q
  local G = 10 ^ ((db or 0) / 40)
  local dr, di = 1 - o * o, 2 * Z * o
  local nr, ni = 1, 0
  if k == "hp" then nr = o * o
  elseif k == "lp" then nr = 1
  elseif k == "hs" then
    local rr = math.sqrt(G)
    dr, di = G - o * o, 2 * Z * rr * o
    nr, ni = G * (1 - G * o * o), G * 2 * Z * rr * o
  elseif k == "ls" then
    local rr = math.sqrt(G)
    dr, di = 1 - G * o * o, 2 * Z * rr * o
    nr, ni = G * (G - o * o), G * 2 * Z * rr * o
  elseif k == "bp" then nr, ni = 0, di
  elseif k == "notch" then nr, ni = dr, 0
  elseif k == "bell" then nr, ni = dr, di * G; di = di / G end
  return math.sqrt((nr * nr + ni * ni) / math.max(dr * dr + di * di, 1e-30))
end
local function re_first(k, f, fc, db)
  local o = f / fc
  local G = 10 ^ ((db or 0) / 40)
  if k == "lp" then return 1 / math.sqrt(1 + o * o) end
  if k == "hp" then return o / math.sqrt(1 + o * o) end
  if k == "ls" then return math.sqrt((o * o + G * G) / (o * o + 1 / (G * G))) end
  return G * G * math.sqrt((o * o + 1 / (G * G)) / (o * o + G * G))
end
local function cut_r(q, ord)
  if ord < 2 or math.abs(q - 0.7071) < 0.0005 then return 1 end
  local m, odd = ord >> 1, ord & 1
  return math.min(q * math.sqrt(2), 60 * math.cos(math.pi * (2 * (m - 1 + odd) + 1 - odd) / (2 * ord)))
end

local function re_cut(k, f, fc, q, ord, legacy)
  local m = 1
  local n2 = ord >> 1
  for i = 0, n2 - 1 do
    local qq = q
    if not legacy then
      qq = 0.5 / math.cos(math.pi * (2 * i + 1 + (ord & 1)) / (2 * ord))
      if i == n2 - 1 then qq = qq * cut_r(q, ord) end
    end
    m = m * re_sec(k, f, fc, qq)
  end
  if ord & 1 == 1 then m = m * re_first(k, f, fc) end
  return m
end

function E.re_db(t, f, fc, g, q, ord)
  local m
  if t == 0 then m = re_sec("bell", f, fc, q, g)
  elseif t == 1 or t == 2 then m = re_cut("hp", f, fc, q, ord, t == 1)
  elseif t == 3 then m = re_sec("ls", f, fc, q, g)
  elseif t == 4 then m = re_sec("hs", f, fc, q, g)
  elseif t == 5 or t == 6 then m = re_cut("lp", f, fc, q, ord, t == 5)
  elseif t == 7 then m = re_sec("notch", f, fc, q)
  elseif t == 8 then m = re_sec("bp", f, fc, q)
  elseif t == 9 then m = re_sec("hs", f, fc, q, g) * re_sec("ls", f, fc, q, -g)
  elseif t == 10 then
    local cut = (q / 40) * math.max(0, math.min(10, g))
    m = re_sec("ls", f, 1.5 * fc, 0.701, g) * re_sec("bell", f, 1.5 * fc, 0.701, -cut)
  elseif t == 12 then m = re_sec("ls", f, 1.25 * fc, 0.701, g) * re_first("hp", f, fc)
  elseif t == 13 then
    local tt = 1 + math.max(g, -12) / 12
    local fc2 = math.min(22040, g > 0 and 22000 or fc * (1 + 3.25 * tt))
    m = re_sec("hs", f, fc, 0.701, g) * re_sec("lp", f, fc2, 0.701)
  else m = 1 end
  return db10(m * m)
end


function E.re_point_db(t, g, q, slope)
  if t == 2 or t == 6 then return slope < 1 and 0 or 20 * math.log(q * math.sqrt(2), 10) end
  if t == 1 or t == 5 then local s = math.floor((slope + 1) / 2); return 6 * s * math.log(q, 2) + 3 * s end
  if t == 7 or t == 8 or t == 11 then return 0 end
  return g
end










E.KH_TYPES = { "Low pass", "Band pass", "High pass", "Notch", "Low shelf", "Peak", "High shelf" }
local function rbj_db(t, f, f0, q, g, fs)
  local A = 10 ^ (g / 40)
  local w = 2 * math.pi * f0 / fs
  local c, sn = math.cos(w), math.sin(w)
  local al = sn / (2 * q)
  local b0, b1, b2, a0, a1, a2
  if t == 1 then b0, b1, b2, a0, a1, a2 = (1 - c) / 2, 1 - c, (1 - c) / 2, 1 + al, -2 * c, 1 - al
  elseif t == 3 then b0, b1, b2, a0, a1, a2 = (1 + c) / 2, -(1 + c), (1 + c) / 2, 1 + al, -2 * c, 1 - al
  elseif t == 2 then b0, b1, b2, a0, a1, a2 = q * al, 0, -q * al, 1 + al, -2 * c, 1 - al
  elseif t == 4 then b0, b1, b2, a0, a1, a2 = 1, -2 * c, 1, 1 + al, -2 * c, 1 - al
  elseif t == 6 then b0, b1, b2, a0, a1, a2 = 1 + al * A, -2 * c, 1 - al * A, 1 + al / A, -2 * c, 1 - al / A
  else
    local sa = 2 * math.sqrt(A) * al
    if t == 5 then
      b0, b1, b2 = A * ((A + 1) - (A - 1) * c + sa), 2 * A * ((A - 1) - (A + 1) * c), A * ((A + 1) - (A - 1) * c - sa)
      a0, a1, a2 = (A + 1) + (A - 1) * c + sa, -2 * ((A - 1) + (A + 1) * c), (A + 1) + (A - 1) * c - sa
    else
      b0, b1, b2 = A * ((A + 1) + (A - 1) * c + sa), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - sa)
      a0, a1, a2 = (A + 1) - (A - 1) * c + sa, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - sa
    end
  end
  local om = 2 * math.pi * f / fs
  local c1, s1, c2, s2 = math.cos(om), math.sin(om), math.cos(2 * om), math.sin(2 * om)
  local nr, ni = b0 + b1 * c1 + b2 * c2, -(b1 * s1 + b2 * s2)
  local dr, di = a0 + a1 * c1 + a2 * c2, -(a1 * s1 + a2 * s2)
  return 10 * math.log((nr * nr + ni * ni) / math.max(1e-30, dr * dr + di * di), 10)
end
E.rbj_db = rbj_db

function E.khf_db(t, f, f0, g, q, n, fs)
  fs = fs or 48000
  if f >= fs / 2 then f = fs / 2 * 0.999 end
  n = math.max(1, math.floor(n + 0.5))
  local qs, top = {}, 1
  for k = 0, n - 1 do qs[k + 1] = 1 / (2 * math.cos(math.pi * (2 * k + 1) / (4 * n))); if qs[k + 1] > qs[top] then top = k + 1 end end
  qs[top] = qs[top] * q * math.sqrt(2)
  local s = 0
  for k = 1, n do s = s + rbj_db(t, f, f0, qs[k], g / n, fs) end
  return s
end

function E.kh3_db(part, f, fs_hz, g, gm, fs)
  fs = fs or 48000
  if f >= fs / 2 then f = fs / 2 * 0.999 end
  if part == "mid" then return gm end
  return rbj_db(part == "low" and 5 or 7, f, fs_hz, 0.6, g - gm, fs)
end
function E.khl_db(f, fc, res)
  local w = f / (0.9922 * fc)
  local k = 4.0084 * math.max(0, res) ^ 0.9366

  local re, im = 1 - 6 * w * w + w ^ 4 + k, 4 * w - 4 * w ^ 3
  return 20 * math.log((1 + k) ^ 0.7359, 10) - 10 * math.log(re * re + im * im, 10)
end




















E.N5_SHAPES = { "Proportional Q", "Bell", "Band Shelf", "Analog Low Shelf", "Baxandall Low Shelf", "Vintage Low Shelf",
  "Analog High Shelf", "Baxandall High Shelf", "Vintage High Shelf", "Flat Lowpass", "Resonant Lowpass", "Flat Highpass",
  "Resonant Highpass" }

E.N5_SHAPE_LO = { 0, 0.0425, 0.125, 0.21, 0.2925, 0.375, 0.46, 0.5425, 0.625, 0.71, 0.7925, 0.875, 0.96 }
E.N5_SHAPE_MID = { 0.02, 0.0825, 0.166, 0.25, 0.3325, 0.416, 0.5, 0.5825, 0.666, 0.75, 0.8325, 0.916, 0.98 }
E.N5_QT = { 0.10, 0.30, 0.55, 0.84, 1.20, 1.63, 2.14, 2.77, 3.51, 4.41, 5.50, 6.80, 8.37, 10.26, 12.53, 15.27, 18.57, 22.54, 27.32, 33.07, 40.00 }
function E.n5_hz(v) return 22050 ^ v end
function E.n5_hz_v(hz) return math.log(math.max(1, math.min(22050, hz))) / math.log(22050) end
function E.n5_gain(v) return -30 + 45 * v end
function E.n5_gain_v(g) return (math.max(-30, math.min(15, g)) + 30) / 45 end
function E.n5_q(v)
  local x = math.max(0, math.min(1, v)) * 20
  local i = math.min(19, math.floor(x))
  local t = E.N5_QT
  return math.exp(math.log(t[i + 1]) + (math.log(t[i + 2]) - math.log(t[i + 1])) * (x - i))
end
function E.n5_q_v(q)
  local t = E.N5_QT
  q = math.max(t[1], math.min(t[#t], q))
  for i = 1, #t - 1 do
    if q <= t[i + 1] then return ((i - 1) + (math.log(q) - math.log(t[i])) / (math.log(t[i + 1]) - math.log(t[i]))) / 20 end
  end
  return 1
end
function E.n5_shape(v)
  local k = 1
  for i, lo in ipairs(E.N5_SHAPE_LO) do if v >= lo - 1e-6 then k = i end end
  return k
end
local function a_ls(w, g, q)
  local A = 10 ^ (g / 40); local b = math.sqrt(A) / q * w
  return 20 * math.log(A, 10) + 10 * math.log(((A - w * w) ^ 2 + b * b) / ((1 - A * w * w) ^ 2 + b * b), 10)
end
local function a_hs(w, g, q)
  local A = 10 ^ (g / 40); local b = math.sqrt(A) / q * w
  return 20 * math.log(A, 10) + 10 * math.log(((1 - A * w * w) ^ 2 + b * b) / ((A - w * w) ^ 2 + b * b), 10)
end
local function a_peak(w, g, q)
  local A = 10 ^ (g / 40)
  return 10 * math.log(((1 - w * w) ^ 2 + (A / q * w) ^ 2) / ((1 - w * w) ^ 2 + (w / (A * q)) ^ 2), 10)
end
function E.n5_db(shape, f, f0, g, q)
  local w = f / f0
  local mq = math.min(q, 1)
  local A40 = 10 ^ (math.abs(g) / 40)
  if shape == 1 then return a_peak(w, g, q * 10 ^ (math.abs(g) / 40))
  elseif shape == 2 then return E.rbj_db(6, math.min(f, 23900), f0, q, g, 48000)
  elseif shape == 3 then return g / (1 + math.abs(0.7734 * q ^ 0.9182 * (w - 1 / w)) ^ 3.7978)
  elseif shape == 4 then return a_ls(w, 2 * g, 0.707 * mq ^ 0.8051)
  elseif shape == 5 then return a_ls(f / (f0 * 0.0626 * A40 ^ 0.529), 2.3551 * g, 0.3861)
  elseif shape == 6 then return a_ls(f / (f0 * 3.8364), g * (0.876 - 0.01 * math.log(q)), 0.4935)
  elseif shape == 7 then return a_hs(w, 2 * g, 0.7065 * mq ^ 0.5632)
  elseif shape == 8 then return a_hs(f / (f0 * 0.8797 * A40 ^ 0.8809), 0.9686 * g, 0.4679)
  elseif shape == 9 then return a_hs(f / (f0 * 0.2578), g * (0.8717 + 0.0092 * math.log(q)), 0.5022)
  elseif shape == 10 then
    if q < 3 then return -10 * math.log(1 + w * w, 10) end
    return -10 * math.log(1 + w ^ 4, 10)
  elseif shape == 11 then return -10 * math.log((1 - w * w) ^ 2 + (w / q) ^ 2, 10)
  elseif shape == 12 then
    if q < 3 then return 10 * math.log(w * w / (1 + w * w), 10) end
    return 10 * math.log(w ^ 4 / (1 + w ^ 4), 10)
  else return E.rbj_db(3, math.min(f, 23900), f0, q, 0, 48000) end
end

function E.n5_point_db(shape, g) return shape >= 10 and 0 or g end

return E
