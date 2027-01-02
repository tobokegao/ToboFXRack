-- Tobo FX Rack 0.4.0 - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)








local r = reaper

do
  local old = not r.ImGui_CreateContext
  if not old then
    local ok, _, _, v = pcall(r.ImGui_GetVersion)
    local a, b = tostring(ok and v or ""):match("^(%d+)%.(%d+)")
    old = a and tonumber(a) == 0 and tonumber(b) < 10
  end
  local why = (tonumber(r.GetAppVersion():match("^%d+")) or 7) < 7 and "Tobo FX Rack needs REAPER 7 or later."
    or old and "Tobo FX Rack needs ReaImGui 0.10 or later.\n\nIn REAPER: Extensions > ReaPack > Browse packages..., search for ReaImGui, install it, then restart REAPER."
  if why then r.MB(why, "Tobo FX Rack", 0); return end
end


local FN = {}
FXRACK_LET = {}
local SCRIPT_DIR = debug.getinfo(1, "S").source:match("@?(.*[/\\])")
local EXT = "tobo_fx_rack"
local TEST = FXRACK_TEST

FN.TH = dofile(SCRIPT_DIR .. "theme.lua")(r, FXRACK_THEME or reaper.GetExtState(EXT, "theme"))
function FXRACK_RAW(v) FN.TH.raw(v) end
FN.uni = not (TEST and TEST.old_look)

for _, k in ipairs({ "zoom", "dock", "lastdock" }) do
  if not reaper.HasExtState(EXT, k) and reaper.HasExtState("fx_rack_dock", k) then
    reaper.SetExtState(EXT, k, reaper.GetExtState("fx_rack_dock", k), true)
  end
end
local DEBUG_MOUSE = reaper.GetExtState(EXT, "debug") == "1"


local INK, WHITE, DESK, PALE, BLUE, YEL, ONC, AZURE, ORANGE = 0x0d2233, 0xffffff, 0xe4e9ef, 0xcfe0ea, 0x006599, 0xffcc00, 0x3ddc97, 0x58a6ff, 0xff7a14
local DCOL = { BLUE, AZURE, YEL, ORANGE }
local PW, PH, GAP, M, CW, MW = 216, 156, 6, 8, 50, 40
local MCW = 64
local MODW = 16 + 4 * MCW + (FN.uni and 10 or 0)
local CAPS, CAPR, KC = { 6, nil, 5 }, 0.715, 0.555


function FN.getn(k, d) local v = tonumber(r.GetExtState(EXT, k)); return v or d end
local Z = FN.getn("zoom", 1.5)
local want_dock = TEST and TEST.dock or nil
if not TEST and r.GetExtState(EXT, "dock") ~= "" then want_dock = tonumber(r.GetExtState(EXT, "dock")) end


local ctx = r.ImGui_CreateContext("Tobo FX Rack")
local fonts = { r.ImGui_CreateFont("Meiryo UI", 0), nil, r.ImGui_CreateFont("Meiryo UI", 0) }
r.ImGui_Attach(ctx, fonts[1]); r.ImGui_Attach(ctx, fonts[3])

local dl, ox, oy, cur, LNp, SZ


local u
do local floor = math.floor; u = function(v) return floor(v * Z + 0.5) end end
local function col(c) return (c << 8) | 255 end
local function set_zoom(z)
  Z = z; FN.TH.zoom(z); LNp = math.max(1, math.floor(Z + 0.49)); SZ = { CAPS[1] * Z / CAPR, nil, CAPS[3] * Z / CAPR }
end
set_zoom(Z)
local function font(f) if cur ~= f then if cur then r.ImGui_PopFont(ctx) end r.ImGui_PushFont(ctx, fonts[f], SZ[f]); cur = f end end
function FN.rrect(x0, y0, w, h, rad, c) r.ImGui_DrawList_AddRectFilled(dl, ox + x0, oy + y0, ox + x0 + w, oy + y0 + h, col(c), rad) end




function FN.band() return u(M) + LNp, u(M + 16) - LNp - (Z < 1.4 and 1 or 0) end
function FN.tb(y, h)
  if y ~= M + 2 or h ~= 12 then return u(y), u(y + h) end
  local T, B = FN.band()
  local m = math.max(1, math.floor((B - T - 12 * Z) / 2 + 0.5))
  return T + m, B - m
end
local function box(x0, y0, w, h, fill, edge)
  local T, B = FN.tb(y0, h)
  if TEST and TEST.texts and TEST.texts.on then local t = TEST.texts.b; t[#t + 1] = { u(x0), u(x0 + w), T, B } end
  FN.rrect(u(x0), T, u(x0 + w) - u(x0), B - T, u(4), edge or INK)
  FN.rrect(u(x0) + LNp, T + LNp, u(x0 + w) - u(x0) - 2 * LNp, B - T - 2 * LNp, u(4) - LNp, fill)
end



local measure
do
  local cache, cz, cn = {}, nil, 0
  measure = function(s, f)
    font(f)
    if cz ~= Z or cn > 3000 then cache, cz, cn = {}, Z, 0 end
    local k = f .. s
    local w = cache[k]
    if not w then w = (r.ImGui_CalcTextSize(ctx, s)); cache[k] = w; cn = cn + 1 end
    return w
  end
end



FN.LB, FN.LBo = {}, {}
function FN.beside(y, x0, x1)
  local best, bg
  for k = y // 4 - 1, y // 4 + 1 do
    local t = FN.LBo[k]
    if t then for i = 1, #t, 4 do
      local g = math.max(t[i] - x1, x0 - t[i + 1])
      if g >= 0 and g < 60 * Z and math.abs(t[i + 2] - y) <= Z and (not bg or g < bg) then best, bg = t[i + 3], g end
    end end
  end
  return best
end
local function text(x0, s, f, c, cy, align)
  if FN.caps and f == 1 then s, f, cy = s:upper(), 3, cy + 1.25 end
  local w = measure(s, f)



  local px = align == "c" and u(x0) - w // 2 - 1 or align == "C" and u(x0) - w // 2 or align == "r" and u(x0) - w or u(x0)
  local ty = f == 3 and align ~= "c" and FN.beside(cy * Z, px, px + w) or math.floor(cy * Z - KC * SZ[f] + 0.5)
  if TEST and TEST.texts and TEST.texts.on then local t = TEST.texts.t; t[#t + 1] = { s, px, w, cy * Z, f, ty } end
  r.ImGui_DrawList_AddText(dl, ox + px, oy + ty, col(c), s)
end



local function label_box(x0, y0, w, h, s, f, c)
  local L, R, T, B = u(x0), u(x0 + w), FN.tb(y0, h)
  local tw = measure(s, f)
  if TEST and TEST.texts and TEST.texts.on and TEST.texts.l then local t = TEST.texts.l; t[#t + 1] = { s, tw, R - L, L, R, T, B, f } end




  local px = math.floor((L + R - tw) / 2 - 0.5 * Z + 0.5) + (Z >= 2 and 1 or 0)



  local fix = ({ [1] = 1, [1.25] = 2, [1.5] = 0, [2] = 1 })[Z] or 0
  local ty = math.floor((T + B) / 2 - 0.5 * Z - KC * SZ[f] + 0.5) - fix
  if f == 3 then
    local k = (T + B) // 8; local t = FN.LB[k]; if not t then t = {}; FN.LB[k] = t end
    local n = #t; t[n + 1], t[n + 2], t[n + 3], t[n + 4] = L, R, (T + B) / 2, ty
  end
  if TEST and TEST.texts and TEST.texts.on and TEST.texts.l then local t = TEST.texts.l; t[#t][9] = ty end
  r.ImGui_DrawList_AddText(dl, ox + px, oy + ty, col(c), s)
end





function FN.wave(shape, t)
  if shape == 0 then return 0.5 - 0.5 * math.cos(2 * math.pi * t)
  elseif shape == 1 then return t < 0.5 and 2 * t or 2 - 2 * t
  elseif shape == 2 then return t
  elseif shape == 3 then return t < 0.5 and 1 or 0
  else local s = { 0.3, 0.8, 0.1, 0.6, 0.45, 0.95, 0.2, 0.7 }; return s[math.floor(t * 8) % 8 + 1] end
end

local RAND = { 0.3, 0.9, 0.1, 0.7, 0.45, 0.8 }


local function wave_line(shape, x, y, w, h, c, th, pad, icon, nodraw)
  pad = pad or 3


  local px_ = math.floor(u(pad) + 0.5)
  local X0, X1 = ox + u(x) + px_ + 0.5, ox + u(x + w) - 1 - px_ + 0.5
  local Y0, Y1 = oy + u(y + h) - 1 - px_ + 0.5, oy + u(y) + px_ + 0.5
  local function P(t, v) return X0 + t * (X1 - X0), Y0 + v * (Y1 - Y0) end
  local pts, snap = {}, false
  if shape == 0 then

    local n = math.max(math.floor(X1 - X0), math.floor((X1 - X0) / 2.5), 6)
    for i = 0, n do local t = i / n
      pts[#pts + 1] = { P(t, icon and 0.5 + 0.5 * math.sin(2 * math.pi * t) or FN.wave(0, t)) } end
  elseif shape == 1 then pts = { { P(0, 0) }, { P(0.5, 1) }, { P(1, 0) } }; snap = true
  elseif shape == 2 then pts = { { P(0, 0) }, { P(1, 1) }, { P(1, 0) } }; snap = true
  elseif shape == 3 then pts = { { P(0, 1) }, { P(0.5, 1) }, { P(0.5, 0) }, { P(1, 0) } }; snap = true
  else
    snap = true


    local L = icon and { 0.35, 1, 0, 0.65 } or RAND
    for i = 1, #L do
      local v = L[i]
      pts[#pts + 1] = { P((i - 1) / #L, v) }; pts[#pts + 1] = { P(i / #L, v) }
    end
  end
  if icon then



    local seen, c_ = {}, col(c)
    local function dotp(X, Y)
      local k = X * 100000 + Y
      if seen[k] then return end
      seen[k] = true
      r.ImGui_DrawList_AddRectFilled(dl, X, Y, X + LNp, Y + LNp, c_)
    end
    local q = {}
    for _, v in ipairs(pts) do
      local X, Y = math.floor(v[1]), math.floor(v[2])
      if #q == 0 or X ~= q[#q][1] or Y ~= q[#q][2] then q[#q + 1] = { X, Y } end
    end
    local h = LNp / 2
    local run = {}
    local function flush()
      if #run >= 4 then r.ImGui_DrawList_AddPolyline(dl, reaper.new_array(run), c_, 0, LNp) end
      run = {}
    end
    for i = 2, #q do
      local A, B = q[i - 1], q[i]
      if A[1] == B[1] or A[2] == B[2] then
        flush()
        for X = math.min(A[1], B[1]), math.max(A[1], B[1]) do
          for Y = math.min(A[2], B[2]), math.max(A[2], B[2]) do dotp(X, Y) end
        end
      else
        if #run == 0 then run = { A[1] + h, A[2] + h } end
        run[#run + 1] = B[1] + h; run[#run + 1] = B[2] + h
        dotp(A[1], A[2]); dotp(B[1], B[2])
      end
    end
    flush()
    dotp(q[1][1], q[1][2]); dotp(q[#q][1], q[#q][2])
    return
  end
  local a, lx, ly = {}, nil, nil
  for _, q in ipairs(pts) do
    local qx, qy = q[1], q[2]
    if snap then qx, qy = math.floor(qx) + 0.5, math.floor(qy) + 0.5 end
    if not lx or math.abs(qx - lx) >= 0.75 or math.abs(qy - ly) >= 0.75 then
      a[#a + 1] = qx; a[#a + 1] = qy; lx, ly = qx, qy
    end
  end
  if nodraw then return a end
  if #a >= 4 then FN.curve(dl, a, col(c), th or LNp) end
end








local function lwidth(th)
  th = th or LNp
  if math.abs(th - math.floor(th + 0.5)) < 0.05 then th = math.floor(th + 0.5) + 0.35 end
  return th
end
FN.lwidth = lwidth
function FN.curve(dlist, a, c, th)
  local n = #a // 2
  if n < 2 then return end
  local b, lx, ly = {}, nil, nil

  local function corner(i)
    if i <= 1 or i >= n then return false end
    local ax, ay = a[2 * i - 1] - a[2 * i - 3], a[2 * i] - a[2 * i - 2]
    local bx, by = a[2 * i + 1] - a[2 * i - 1], a[2 * i + 2] - a[2 * i]
    local la, lb = (ax * ax + ay * ay) ^ 0.5, (bx * bx + by * by) ^ 0.5
    if la < 1e-6 or lb < 1e-6 then return false end
    return (ax * bx + ay * by) / (la * lb) < 0.9
  end
  for i = 1, n do
    local x, y = a[2 * i - 1], a[2 * i]
    if not lx or i == n or (x - lx) ^ 2 + (y - ly) ^ 2 >= 1.44 or (corner(i) and (x - lx) ^ 2 + (y - ly) ^ 2 >= 0.09) then
      b[#b + 1] = x; b[#b + 1] = y; lx, ly = x, y
    end
  end
  local m = #b // 2
  if m < 2 then return end
  local floor = math.floor
  local sx, sy = {}, {}
  for i = 1, m - 1 do
    local x1, y1, x2, y2 = b[2 * i - 1], b[2 * i], b[2 * i + 1], b[2 * i + 2]
    if math.abs(y2 - y1) < 0.01 then sy[i] = true; sy[i + 1] = true end
    if math.abs(x2 - x1) < 0.01 then sx[i] = true; sx[i + 1] = true end
  end
  for i = 1, m do
    if sy[i] then b[2 * i] = floor(b[2 * i]) + 0.5 end
    if sx[i] then b[2 * i - 1] = floor(b[2 * i - 1]) + 0.5 end
  end
  r.ImGui_DrawList_AddPolyline(dlist, reaper.new_array(b), c, 0, lwidth(th))
end



local function wave_dot(shape, x, y, w, h, t, rad, c, pad)
  local a = wave_line(shape, x, y, w, h, nil, nil, pad, false, true)
  if #a < 4 then return end
  local X = a[1] + t * (a[#a - 1] - a[1])
  local Y = a[#a]
  for i = 1, #a - 3, 2 do
    local x1, y1, x2, y2 = a[i], a[i + 1], a[i + 2], a[i + 3]
    if X >= x1 and X <= x2 then Y = x2 > x1 and y1 + (y2 - y1) * (X - x1) / (x2 - x1) or y1; break end
  end

  if c then r.ImGui_DrawList_AddCircleFilled(dl, X, Y, rad * Z, col(c), 0) end
  return X - ox, Y - oy
end

local function wave_at(shape, t) if shape == 4 then return RAND[math.min(#RAND, math.floor(t * #RAND) + 1)] end
  if shape == 2 then return t end; return FN.wave(shape, t) end
function FN.arc(cx, cy, rad, a0, a1, c, th)

  if not (a0 == a0 and a1 == a1) or math.abs(a1 - a0) > 1080 or math.abs(a0) > 1e6 then return end
  r.ImGui_DrawList_PathArcTo(dl, ox + cx, oy + cy, rad, math.rad(a0 - 90), math.rad(a1 - 90), 0)
  r.ImGui_DrawList_PathStroke(dl, col(c), 0, th or LNp)
end
local function knob(cx, cy, v, face, live, rng, kr, ink)


  local X, Y, R = u(cx), u(cy), u(kr or 11)
  if TEST and TEST.texts and TEST.texts.on and TEST.texts.k then local t = TEST.texts.k; t[#t + 1] = { X, cy * Z, R + 3.5 * Z, live ~= nil } end
  local INK = ink or INK


  v = tonumber(v) or 0; if v ~= v then v = 0 end; v = math.max(0, math.min(1, v))
  if live then live = tonumber(live) or 0; if live ~= live then live = 0 end; live = math.max(0, math.min(1, live)) end

  local a0, a1 = 999, 999
  if live then a0, a1 = -135 + 270 * math.min(v, live), -135 + 270 * math.max(v, live) end
  if live and rng then
    a0 = -135 + 270 * math.min(rng[1], rng[2], live); a1 = -135 + 270 * math.max(rng[1], rng[2], live)
  end
  local function ring(lo, hi, c)
    if math.min(hi, a0) - lo > 0.01 then FN.arc(X, Y, R + 3.5 * Z, lo, math.min(hi, a0), c) end
    if hi - math.max(lo, a1) > 0.01 then FN.arc(X, Y, R + 3.5 * Z, math.max(lo, a1), hi, c) end
  end
  ring(-135, 135, PALE)
  if v > 0.001 then ring(-135, -135 + 270 * v, INK) end
  if live then

    if rng then
      local r0, r1 = -135 + 270 * math.min(rng[1], rng[2]), -135 + 270 * math.max(rng[1], rng[2])

      if r1 - r0 > 0.5 then FN.arc(X, Y, R + 3.5 * Z, r0, r1, 0xffd0ad, 3 * LNp) end
      local s0 = -135 + 270 * math.min(rng[1], live); local s1 = -135 + 270 * math.max(rng[1], live)
      if s1 - s0 > 0.5 then FN.arc(X, Y, R + 3.5 * Z, s0, s1, ORANGE, 3 * LNp) end
    elseif a1 - a0 > 0.5 then FN.arc(X, Y, R + 3.5 * Z, a0, a1, ORANGE, 3 * LNp) end
    local a = math.rad(-135 + 270 * live)
    r.ImGui_DrawList_AddCircleFilled(dl, ox + X + math.sin(a) * (R + 3.5 * Z), oy + Y - math.cos(a) * (R + 3.5 * Z), 2.4 * Z, col(ORANGE), 0)
  end
  r.ImGui_DrawList_AddCircleFilled(dl, ox + X, oy + Y, R, col(INK), 0)
  r.ImGui_DrawList_AddCircleFilled(dl, ox + X, oy + Y, R - LNp, col(face), 0)
  local a = math.rad(-135 + 270 * v)
  r.ImGui_DrawList_AddLine(dl, ox + X + math.sin(a) * R * 0.30, oy + Y - math.cos(a) * R * 0.30,
    ox + X + math.sin(a) * (R - (kr and 2 or 3.5) * Z), oy + Y - math.cos(a) * (R - (kr and 2 or 3.5) * Z), col(face == BLUE and WHITE or INK), LNp + 0.5 * Z)
end


local function power(x0, y0, c)
  local sx = u(x0) - LNp // 2
  local rcx, rcy = sx + LNp / 2, u(y0) + 0.5
  FN.arc(rcx, rcy, 3.5 * Z, 35, 325, c)
  r.ImGui_DrawList_AddRectFilled(dl, ox + sx, oy + math.floor(rcy - 5.25 * Z + 0.5), ox + sx + LNp, oy + math.floor(rcy - 1.75 * Z + 0.5), col(c))
end

local function header(x0, w, fill)
  local L, R, T, B = u(x0) + LNp, u(x0 + w) - LNp, FN.band()
  r.ImGui_DrawList_AddRectFilled(dl, ox + L, oy + T, ox + R, oy + B, col(fill), u(4) - LNp, r.ImGui_DrawFlags_RoundCornersTop())
  local dk = FN.TH.dark; if dk then FXRACK_RAW(true) end
  r.ImGui_DrawList_AddRectFilled(dl, ox + L, oy + B, ox + R, oy + B + LNp, col(dk and FN.TH.SCREEN or INK))
  if dk then FXRACK_RAW(false) end
end
local function on_text(fill) return (fill == BLUE or fill == INK) and WHITE or INK end





function FN.test_flow(m)
  local h = FN.tf
  if not h then
    h = { 0, 0 }
    local z = u(1000) / 1000
    local x, y = m.x / z, m.y / z
    for _, s in pairs(TEST.FL.seen) do
      if r.time_precise() - s.t < 0.3 and x >= s.gx and x <= s.gx + s.w and y >= s.top and y <= s.bot then
        for _, k in ipairs(s.kxs and s.old or {}) do if math.abs(x - s.gx - k[1]) < 16 and math.abs(y - k[2]) < 23 then h[1] = (k[3] - k[1]) * z end end
        local bd = 1e9
        for _, c in ipairs(s.map or {}) do
          local d = y < c[1] and c[1] - y or y > c[2] and y - c[2] or 0
          if d < bd then bd = d; h[2] = c[3] * z end
        end
      end
    end
  end
  FN.tf = m.down and h or nil
  return setmetatable({ x = m.x + h[1], y = m.y + h[2] }, { __index = m, __newindex = function(_, k, v) m[k] = v end })
end
function FN.off_veil(x0, w)
  local L, T, R, B = u(x0) + LNp, u(M + 16) + LNp, u(x0 + w) - LNp, u(M + PH) - LNp
  r.ImGui_DrawList_AddRectFilled(dl, ox + L, oy + T, ox + R, oy + B, (WHITE << 8) | 179, u(4) - LNp, r.ImGui_DrawFlags_RoundCornersBottom())
end


local AB = { { "Frequency", "Freq" }, { "Bandwidth", "BW" }, { "Low Shelf", "LS" }, { "High Shelf", "HS" }, { "Band ", "B" },
  { "Length", "Len" }, { "Feedback", "Fdbk" }, { "Lowpass", "LP" }, { "Hipass", "HP" }, { "Resolution", "Res" },
  { "Threshold", "Thresh" }, { "Enabled", "On" }, { "Release", "Rel" }, { "Attack", "Att" } }
local SKIP = { bypass = 1, wet = 1, delta = 1, resvd = 1, reserved = 1 }
function FN.is_toggle_name(n) n = n:lower(); return n:match("enabled?$") or n:match("^on$") or n:match("mute$") or n:match("bypass") end

local LOG = {}
local logged = {}
function FN.logpick(d)
  if logged[d.guid] then return end
  logged[d.guid] = true
  LOG[#LOG + 1] = ("%s (%d params, GR %s, meters %s): knobs %s | toggles %s"):format(d.full, d.n, d.has_gr and "yes" or "no",
    (function() local t = {} for _, m in ipairs(d.meters or {}) do t[#t + 1] = m.p .. "=" .. m.name .. "[" .. m.view .. "," .. m.from .. "]" end return #t > 0 and table.concat(t, ", ") or "-" end)(),
    table.concat((function() local t = {} for _, k in ipairs(d.knobs) do t[#t + 1] = k.p .. "=" .. k.name end return t end)(), ", "),
    table.concat((function() local t = {} for _, k in ipairs(d.toggles) do t[#t + 1] = k.p .. "=" .. k.name .. (k.why and ("[" .. k.why .. "]") or "") end return t end)(), ", "))
  if FN.DIST then return end
  local f = io.open(SCRIPT_DIR .. "picks.log", "a")
  if f then f:write(os.date("%Y-%m-%d %H:%M  "), LOG[#LOG], "\n"); f:close() end
end





local LBX = {}
do
  local ok, t = pcall(dofile, SCRIPT_DIR .. "data/lbx_meters.lua")
  if ok and type(t) == "table" then LBX = t end
end

local LBXL = {}
for k, v in pairs(LBX) do LBXL[k:lower()] = v end




function FN.plugin_key(track, fx, full)
  local k
  if full:match("^JS: ") then
    local ok, ident = r.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
    if ok and ident ~= "" then k = "js:" .. ident:gsub("\\", "/") end
  end
  k = k or full:gsub("^%w+: ", "")
  return "ov " .. k:lower():gsub("[=%[%]\r\n]", "_")
end
function FN.ov_name(s) return (s:gsub("[;:\r\n]", " ")) end
function FN.ov_load(key)
  local t = {}
  for p, s, name in r.GetExtState(EXT, key):gmatch("(%d+):([mc]):([^;]*);") do t[tonumber(p)] = { s = s, name = name } end
  return t
end
function FN.ov_save(key, t)
  local a = {}
  for p, e in pairs(t) do a[#a + 1] = ("%d:%s:%s;"):format(p, e.s, e.name) end
  table.sort(a)
  if #a == 0 then r.DeleteExtState(EXT, key, true) else r.SetExtState(EXT, key, table.concat(a), true) end
end
function FN.clean_name(s) return (s:gsub("%s*//.*$", ""):gsub("%s*%(output%)", ""):gsub("%s+$", "")) end
function FN.jsfx_written(track, fx)
  local ok, ident = r.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
  if not ok or ident == "" then return nil end
  local path = ident:match("^%a:[/\\]") and ident or (r.GetResourcePath() .. "/Effects/" .. ident)
  local f = io.open(path, "r")
  if not f then return nil end
  local order, var, written, hidden, files, sec = {}, {}, {}, {}, {}, ""
  local lines = {}
  for line in f:lines() do lines[#lines + 1] = line end
  f:close()
  for _, line in ipairs(lines) do
    local k, rest = line:match("^slider(%d+):(.*)")
    if k then
      order[#order + 1] = tonumber(k)
      if rest:match(">%s*%-") or rest:match("^[^<>]*,%s*%-") then hidden[tonumber(k)] = true end


      if rest:match("^%s*[%w_%.]*%s*=?%s*/[^:]*:[^:]*:%s*%-") then hidden[tonumber(k)] = true end


      if rest:match("^%s*[%w_%.]*%s*=?%s*/") then files[tonumber(k)] = true end
      local v = rest:match("^%s*([%a_][%w_%.]*)%s*=")
      if v then var[v:lower()] = tonumber(k) end
    end
  end
  table.sort(order)
  for _, line in ipairs(lines) do
    local code = line:gsub("//.*", ""):lower()
    local s = code:match("^@(%w+)")
    if s then sec = s end
    if sec == "block" or sec == "sample" then
      for n in code:gmatch("slider(%d+)%s*=[^=]") do written[tonumber(n)] = true end
      for v in code:gmatch("([%a_][%w_%.]*)%s*=[^=]") do if var[v] then written[var[v]] = true end end
    end
  end
  local res, hid, nvis, fil = {}, {}, 0, {}
  for i, k in ipairs(order) do
    if written[k] then res[i - 1] = true end
    if hidden[k] then hid[i - 1] = true else nvis = nvis + 1 end
    if files[k] then fil[i - 1] = true end
  end
  return res, hid, nvis, fil
end
function FN.view_from_name(n, mn, mx)
  local l = n:lower()
  if l:match("vu") and mn < 0 then return "vu" end
  if l:match("gr$") or l:match("%f[%a]gr%f[%A]") or l:match("reduction") then return "gr" end
  if l:match("led") or l:match("clip") or l:match("over") then return "led" end
  if l:match("correl") and mn < 0 and mx > 0 then return "bar" end
  if mn < 0 and (l:match("dbfs") or l:match("^peak") or l:match("^rms") or l:match("%f[%a][lr]%f[%A]")) and not l:match("lufs") then return "level" end
  return "number"
end
function FN.find_meters(track, fx, full)
  local name = full:gsub("^%w+: ", "")
  local list = LBXL[name:lower()]
  local ok, ident = r.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
  if not list and ok then
    local tail = (ident:match("([^/\\]+)$") or ""):lower()
    list = LBXL[tail] or LBXL[tail .. ".jsfx"] or LBXL[(tail:gsub("%.jsfx$", ""))]
  end
  local is_js = full:match("^JS: ") ~= nil
  local meters, by = {}, {}
  if list then
    for _, e in ipairs(list) do


      local setting = not is_js and (e.view == "led" or e.view == "number")


      local _, pn = r.TrackFX_GetParamName(track, fx, e.p, "")
      local same = FN.clean_name(pn):lower() == FN.clean_name(e.name):lower()
      if e.p < r.TrackFX_GetNumParams(track, fx) and not setting and same then
        meters[#meters + 1] = { p = e.p, name = FN.clean_name(e.name), view = e.view, lo = e.lo, hi = e.hi, from = "lbx" }
        by[e.p] = true
      end
    end
  end
  local w, hid, nvis, fil = FN.jsfx_written(track, fx)
  for p in pairs(fil or {}) do by[p] = by[p] or "file" end
  if hid and nvis > 0 then


    for p in pairs(hid) do by[p] = by[p] or "hidden" end
  end
  if w then
    for p in pairs(w) do
      if not by[p] or by[p] == "hidden" then
        local _, pn = r.TrackFX_GetParamName(track, fx, p, "")
        local _, mn, mx = r.TrackFX_GetParamEx(track, fx, p)


        local okst, _, _, _, istog = r.TrackFX_GetParameterStepSizes(track, fx, p)
        if not pn:lower():match("reset") and not (okst and istog) then
          meters[#meters + 1] = { p = p, name = FN.clean_name(pn), view = FN.view_from_name(FN.clean_name(pn), mn, mx), from = "jsfx" }
          by[p] = true
        end
      end
    end
  end
  local np = r.TrackFX_GetNumParams(track, fx)
  for p, e in pairs(FN.ov_load(FN.plugin_key(track, fx, full))) do
    local _, pn = r.TrackFX_GetParamName(track, fx, p, "")
    if p < np and FN.ov_name(pn) == e.name then
      if e.s == "c" then
        for i = #meters, 1, -1 do if meters[i].p == p then table.remove(meters, i) end end
        by[p] = nil
      elseif not by[p] or by[p] == "hidden" then

        local _, mn, mx = r.TrackFX_GetParamEx(track, fx, p)
        local nm = FN.clean_name(pn)
        meters[#meters + 1] = { p = p, name = nm, view = mn < 0 and FN.view_from_name(nm, mn, mx) or "number", from = "user" }
        by[p] = true
      end
    end
  end
  table.sort(meters, function(a, b) return a.p < b.p end)
  return meters, by
end




local KN = 8
local pages = {}
function FN.kn_key(track, fx, full) return (FN.plugin_key(track, fx, full):gsub("^ov ", "kn ")) end
function FN.kn_load(key)
  local t = {}
  for p, name in r.GetExtState(EXT, key):gmatch("(%d+):([^;]*);") do t[#t + 1] = { p = tonumber(p), name = name } end
  return t
end
local function kn_save(key, list)
  local a = {}
  for _, e in ipairs(list) do a[#a + 1] = ("%d:%s;"):format(e.p, FN.ov_name(e.name)) end
  if #a == 0 then r.DeleteExtState(EXT, key, true) else r.SetExtState(EXT, key, table.concat(a), true) end
end
local TN = 3
function FN.page_knobs(d)


  local np = math.max(1, math.ceil(#d.order / KN), math.ceil(#(d.all_toggles or {}) / TN))
  local pg = math.min(math.max(pages[d.guid] or 1, 1), np)
  pages[d.guid] = pg
  d.page, d.pages, d.knobs, d.toggles = pg, np, {}, {}
  for i = (pg - 1) * KN + 1, math.min(pg * KN, #d.order) do d.knobs[#d.knobs + 1] = d.order[i] end
  for i = (pg - 1) * TN + 1, math.min(pg * TN, #(d.all_toggles or {})) do d.toggles[#d.toggles + 1] = d.all_toggles[i] end
end

function FN.scan(track, fx)
  local d = { fx = fx, knobs = {}, toggles = {}, all_toggles = {}, n = 0, guid = r.TrackFX_GetFXGUID(track, fx) }

  local okp, pv = r.TrackFX_GetNamedConfigParm(track, fx, "parallel")
  d.par = okp and (tonumber(pv) or 0) > 0 or nil
  local okc, cc = r.TrackFX_GetNamedConfigParm(track, fx, "container_count")
  if okc then



    d.items = {}
    local pend
    for k = 0, (tonumber(cc) or 0) - 1 do
      local _, a = r.TrackFX_GetNamedConfigParm(track, fx, "container_item." .. k)
      a = tonumber(a)
      if a then
        local _, id = r.TrackFX_GetNamedConfigParm(track, a, "fx_ident")
        id = (id or ""):lower()
        if id:match("tobo_rack_xsel%.jsfx$") then pend = a
        elseif id:match("tobo_rack_xfade%.jsfx$") then d.has_gain, d.gain = true, a
        else
          d.items[#d.items + 1] = a
          if pend then d.sel_before = d.sel_before or {}; d.sel_before[a] = pend; pend = nil end
        end
      end
    end
    d.cont = #d.items
    local _, wl = r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_rack_wraps", "", false)
    if d.cont == 1 and (wl or ""):find(d.guid, 1, true) then
      local c = FN.scan(track, d.items[1])
      c.par, c.wrap, c.wrap_guid, c.has_gain, c.gain = d.par, fx, d.guid, d.has_gain, d.gain
      return c
    end
  end
  local _, nm = r.TrackFX_GetFXName(track, fx, "")
  d.full = nm; d.name = nm:gsub("^%w+: ", ""):gsub(" %- %[.*$", ""):gsub(" %(.-%)$", "")


  local okn, onm = r.TrackFX_GetNamedConfigParm(track, fx, "fx_name")
  d.orig = okn and onm:gsub("^%w+: ", ""):gsub(" %- %[.*$", ""):gsub(" %(.-%)$", "") or nil


  if FN.DIST and FN.is_unfixed(track, fx, d) then d.st, d.comp, d.unfixed = false, false, true end
  local is_meter
  d.meters, is_meter = FN.find_meters(track, fx, nm)
  local np = r.TrackFX_GetNumParams(track, fx)


  d.offline = r.TrackFX_GetOffline(track, fx) or nil
  if d.offline then d.st, d.comp, d.eq, d.meters, np = false, false, false, {}, 0 end

  local auto, by_p, skipped = {}, {}, {}
  d.is_toggle = {}
  d.stepped = {}
  for p = 0, np - 1 do
    local _, name = r.TrackFX_GetParamName(track, fx, p, "")
    if not is_meter[p] then
      local ok, step, small, large, istog = r.TrackFX_GetParameterStepSizes(track, fx, p)
      if ok and step and step > 0 then d.stepped[#d.stepped + 1] = p end
      local why = (ok and istog) and "toggle" or (FN.is_toggle_name(name) and "name") or nil
      if why then
        d.is_toggle[p] = true
        if not SKIP[name:lower()] then
          d.n = d.n + 1
          d.all_toggles[#d.all_toggles + 1] = { p = p, name = name, why = why .. (ok and (" step=" .. tostring(step)) or " nostep") }
        end
      else
        local k = { p = p, name = name }
        by_p[p] = k
        if SKIP[name:lower()] then skipped[p] = k else auto[#auto + 1] = k; d.n = d.n + 1 end
      end
    end
  end

  d.kn_key, d.by_p = FN.kn_key(track, fx, nm), by_p
  d.order, d.chosen = {}, 0
  local used = {}
  for _, e in ipairs(FN.kn_load(d.kn_key)) do
    local k = by_p[e.p]
    if k and not used[e.p] and FN.ov_name(k.name) == e.name then d.order[#d.order + 1] = k; used[e.p] = true; d.chosen = d.chosen + 1 end
  end
  for _, k in ipairs(auto) do if not used[k.p] then d.order[#d.order + 1] = k end end
  FN.page_knobs(d)


  local pre = 0
  for _, k in ipairs(d.order) do if k.name:match("^%d+: ") then pre = pre + 1 end end
  for _, t in ipairs(d.all_toggles) do if t.name:match("^%d+: ") then pre = pre + 1 end end
  d.strip = pre * 2 >= #d.order + #d.all_toggles

  d.has_gr = (r.TrackFX_GetNamedConfigParm(track, fx, "GainReduction_dB"))
  FN.logpick(d)
  return d
end

local function shorten(d, s, maxw, f)
  if d.strip then s = s:gsub("^%d+: ", "") end
  if measure(s, f) <= u(maxw) then return s end
  for _, a in ipairs(AB) do
    s = s:gsub(a[1], a[2])
    if measure(s, f) <= u(maxw) then return s end
  end
  s = s:gsub("%s*%(time%)", " t"):gsub("%s*%(musical%)", " mus")
  if measure(s, f) <= u(maxw) then return s end
  while #s > 1 and measure(s .. "…", f) > u(maxw) do s = s:sub(1, -2) end
  return s .. "…"
end










function FN.plain_rows(d)
  local n = d.one_col and #d.knobs or (#d.order > 4 and 2 or 1)
  if #d.order == 0 then n = 0 end
  local tg = #d.all_toggles > 0
  local gap = (126 - 48 * n - (tg and 14 or 0)) / (n + (tg and 1 or 0) + 1)
  return M + 22 + gap + 26, 48 + gap, M + 22 + gap + (48 + gap) * n
end

function FN.plain_x(d, i)
  local n = d.one_col and 1 or math.max(1, math.min(4, #d.order))
  local w = (d.knob_w - 24) / n
  return 12 + w * ((d.one_col and 0 or (i - 1) % 4) + 0.5)
end
function FN.knob_y0(d)
  if FN.uni then return (FN.plain_rows(d)) end
  local n = d.one_col and #d.knobs or (#d.order > 4 and 2 or 1)
  local tg = #d.all_toggles > 0
  if #d.order == 0 or (tg and n == 2) then return M + 16 + 8 + 3 + 22 end

  local y = M + 16 + ((tg and PH - 22 - 4 or PH) - 16 - ((n - 1) * 56 + 46.75)) / 2 + 26.25 - 1.5
  return math.floor(y * 2 + 0.5) / 2
end



function FN.cap_label(d, name, w, tail)
  tail = tail and tail ~= "" and " " .. tail:upper() or ""
  for m = w, 8, -2 do
    local s = shorten(d, name, m, 3):upper()
    if measure(s .. tail, 3) <= u(w) then return s .. tail end
  end
  return shorten(d, name, 8, 3):upper() .. tail
end
function FN.label_names(d)

  if d.labels and d.labels_z == Z then return end
  local seen = {}
  for _, k in ipairs(d.order) do
    k.label = FN.uni and FN.cap_label(d, k.name, d.lab_w or CW - 6) or shorten(d, k.name, CW - 4, 1)
    seen[k.label] = (seen[k.label] or 0) + 1
  end
  for _, k in ipairs(d.order) do
    if seen[k.label] > 1 then
      local tail = k.name:match("%((%w+)%)") or k.name:match("(%w+)$") or ""
      if FN.uni then

        tail = k.name:match("%((%w+)") or tail
        k.label = FN.cap_label(d, (k.name:gsub("%s*%(.-%)", "")), CW - 6, tail:sub(1, 4))
      else k.label = shorten(d, (k.name:gsub("%s*%(.-%)", "")) .. " " .. tail:sub(1, 3), CW - 4, 1) end
    end
  end
  for _, t in ipairs(d.all_toggles) do t.label = shorten(d, t.name, 58, 3) end
  d.labels, d.labels_z = true, Z
end

local state = { track = nil, sig = "", devs = {}, open = {} }
do local h = io.open(SCRIPT_DIR .. "dist.lua"); if h then h:close(); FN.DIST = true end end

function FN.apc_on() return not FN.DIST or r.GetExtState(EXT, "apc40") == "1" end
function FN.is_unfixed(track, fx, d)
  local SG, CG = state.SG, state.CG
  local kind = SG and (SG.kind(d.name) or (d.orig and SG.kind(d.orig))) or CG and CG.kind(d.name)
  if not (kind and SG and SG.has_fix(kind)) then return false end
  local ok, id = r.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
  return not (ok and id:find("fx_rack_dock", 1, true))
end
local is_level_fx


do
  local names


  function FXRACK_alone(track, d, quiet)
    local function par(i) local ok, v = r.TrackFX_GetNamedConfigParm(track, i, "parallel"); return ok and (tonumber(v) or 0) > 0 end
    local nxt = math.max(d.fx, d.an_post or 0, d.st_fx or 0, d.note_fx or 0, d.aux_fx or 0, d.guard_post or 0, d.lvl or 0) + 1
    if d.fx < 0x1000000 and not par(d.fx) and not (nxt < r.TrackFX_GetCount(track) and par(nxt)) then return true end
    if not quiet then local x, y = r.GetMousePosition(); r.TrackCtl_SetToolTip("Not in a parallel group or a container: a measuring part there would change the sound", x + 12, y + 16, true) end
    return false
  end
  function FXRACK_ident(track, fx)
    local ok, id = r.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
    if not ok or id ~= "" then return ok, id end
    if not names then
      names = {}
      for _, f in ipairs({ "tobo_rack_mod", "tobo_rack_macros2", "tobo_rack_analyzer", "tobo_rack_finespec", "tobo_rack_reduction", "tobo_rack_lowspec", "tobo_rack_ottband", "tobo_rack_note",
        "tobo_rack_bits", "tobo_rack_guard", "tobo_rack_xsel", "tobo_rack_xfade", "tobo_rack_stereo", "tobo_rack_recv", "tobo_rack_send", "tobo_rack_curves", "fx_rack_meter", "tobo_rack_tracker", "tobo_rack_seq" }) do
        local h = io.open(SCRIPT_DIR .. "jsfx/" .. f .. ".jsfx")
        if h then for l in h:lines() do local d = l:match("^desc:%s*(.-)%s*$"); if d then names[d] = "fx_rack_dock/" .. f .. ".jsfx" break end end h:close() end
      end
    end
    local _, nm = r.TrackFX_GetNamedConfigParm(track, fx, "original_name")
    return ok, names[(nm or ""):gsub("^JS: ", "")] or ""
  end
end


function FN.fx_signature(track)
  local n = r.TrackFX_GetCount(track)
  local t = { tostring(track), n }
  local function add(fx, depth)
    local ok, par = r.TrackFX_GetNamedConfigParm(track, fx, "parallel")
    t[#t + 1] = r.TrackFX_GetFXGUID(track, fx) .. (ok and par or "") .. (r.TrackFX_GetOffline(track, fx) and "o" or "")
    local okc, cc = r.TrackFX_GetNamedConfigParm(track, fx, "container_count")
    if okc and depth < 8 then
      for k = 0, (tonumber(cc) or 0) - 1 do
        local _, a = r.TrackFX_GetNamedConfigParm(track, fx, "container_item." .. k)
        if tonumber(a) then add(tonumber(a), depth + 1) end
      end
    end
  end
  for i = 0, n - 1 do add(i, 0) end
  return table.concat(t, "|")
end
is_level_fx = function(track, fx)
  local ok, id = FXRACK_ident(track, fx)
  return ok and id:lower():match("fx_rack_meter%.jsfx$") ~= nil
end


function FN.is_mod_fx(track, fx)
  local ok, id = FXRACK_ident(track, fx)
  return ok and id:lower():match("tobo_rack_mod%.jsfx$") ~= nil
end

function state.is_m2(track, fx)
  local ok, id = FXRACK_ident(track, fx)
  return ok and id:lower():match("tobo_rack_macros2%.jsfx$") ~= nil
end


function state.is_an(track, fx)
  local ok, id = FXRACK_ident(track, fx)

  return ok and (id:lower():match("tobo_rack_analyzer%.jsfx$") ~= nil or id:lower():match("tobo_rack_finespec%.jsfx$") ~= nil or id:lower():match("tobo_rack_reduction%.jsfx$") ~= nil
    or id:lower():match("tobo_rack_lowspec%.jsfx$") ~= nil or id:lower():match("tobo_rack_ottband%.jsfx$") ~= nil)
end
function state.is_note(track, fx)
  local ok, id = FXRACK_ident(track, fx)
  return ok and id:lower():match("tobo_rack_note%.jsfx$") ~= nil
end



function state.is_aux(track, fx)
  local ok, id = FXRACK_ident(track, fx)
  if not ok then return false end
  id = id:lower()
  if id:match("tobo_rack_bits%.jsfx$") then return true end
  if id:match("loudness_meter$") then
    local ok2, nm = r.TrackFX_GetNamedConfigParm(track, fx, "renamed_name")
    return ok2 and nm == "Tobo Rack Loudness"
  end
  return false
end


function state.is_guard(track, fx)
  local ok, id = FXRACK_ident(track, fx)
  if not (ok and id:lower():match("tobo_rack_guard%.jsfx$")) then return nil end
  local role = (r.TrackFX_GetParam(track, fx, 0)) >= 0.5 and 1 or 0
  local _, nm = r.TrackFX_GetFXName(track, fx + (role == 0 and 1 or -1), "")
  if not nm:find("MODO BASS 2", 1, true) then return nil end
  return role
end
function state.is_xsel(track, fx)
  local ok, id = FXRACK_ident(track, fx)
  return ok and id:lower():match("tobo_rack_xsel%.jsfx$") ~= nil
end




FN.IDKIND = { ["tobo_rack_reduction.jsfx"] = 63, ["tobo_rack_lowspec.jsfx"] = 511, ["tobo_rack_stereo.jsfx"] = 255, ["tobo_rack_guard.jsfx"] = 4095 }
function FN.own_ids(track)
  local want
  local function kind_of(tr, f)
    local g, id = FXRACK_ident(tr, f)
    id = g and id:lower():match("tobo_rack_[a-z]+%.jsfx$"); return id and FN.IDKIND[id] and id
  end
  local function num(tr, f, k) return math.floor((r.TrackFX_GetParam(tr, f, k == "tobo_rack_guard.jsfx" and 1 or 0)) + 0.5) end
  for _, d in ipairs(state.devs) do
    if not d.parent then for _, f in ipairs({ d.an_pre or -1, d.st_fx or -1, d.guard_pre or -1 }) do
      local k = f >= 0 and kind_of(track, f)
      if k then want = want or {}; want[#want + 1] = { k = k, id = num(track, f, k), fx = f == d.st_fx and { f } or f == d.guard_pre and { d.guard_pre, d.guard_post } or { d.an_pre, d.an_post } } end
    end end
  end
  if not want then return end
  local used, p = {}, 0
  while true do
    local proj = r.EnumProjects(p); if not proj then break end
    for t = 0, r.CountTracks(proj) - 1 do local tr = r.GetTrack(proj, t)
      if tr ~= track then for f = 0, r.TrackFX_GetCount(tr) - 1 do local k = kind_of(tr, f); if k then used[k .. num(tr, f, k)] = true end end end
    end
    p = p + 1
  end
  local late = {}
  for _, w in ipairs(want) do if used[w.k .. w.id] then late[#late + 1] = w else used[w.k .. w.id] = true end end
  if #late == 0 then return end
  r.Undo_BeginBlock2(0)
  for _, w in ipairs(late) do
    local id = 1; while used[w.k .. id] and id < FN.IDKIND[w.k] do id = id + 1 end
    used[w.k .. id] = true; for _, f in ipairs(w.fx) do r.TrackFX_SetParam(track, f, w.k == "tobo_rack_guard.jsfx" and 1 or 0, id) end
  end
  r.Undo_EndBlock2(0, "Tobo FX Rack: measuring parts of a copy numbered", -1)
end
function FN.refresh()
  local track = r.GetSelectedTrack(0, 0) or r.GetTrack(0, 0)
  if not track then state.track, state.devs = nil, {}; return end
  local sig = FN.fx_signature(track)
  if track == state.track and sig == state.sig then return end
  state.track, state.sig, state.devs, state.mod, state.pend_sel = track, sig, {}, nil, nil
  state.mod2, state.pend_guard = nil, nil
  state.mk = {}; for _, m in ipairs(FN.macros or {}) do m.mt = nil end
  local an_pre
  for fx = 0, r.TrackFX_GetCount(track) - 1 do
    if FN.is_mod_fx(track, fx) then
      state.mod = state.mod or fx
    elseif state.is_m2(track, fx) then
      state.mod2 = state.mod2 or fx
    elseif state.LK and state.LK.is_cv(track, fx) then
    elseif state.is_an(track, fx) then
      local d = state.devs[#state.devs]




      local _, aid = FXRACK_ident(track, fx)
      if d and d.an_pre and not d.an_post and d.an_id == aid then d.an_post = fx

      elseif an_pre and an_pre == fx - 1 and state.an_id == aid then an_pre = nil
      else an_pre, state.an_id = fx, aid end
    elseif state.SG and state.SG.is_st(track, fx) then
      local d = state.devs[#state.devs]
      if d and not d.st_fx then d.st_fx = fx end
    elseif state.xl and (state.xl.is_recv(track, fx) or state.xl.is_send(track, fx)) then

    elseif state.is_xsel(track, fx) then

      state.pend_sel = fx
    elseif state.is_guard(track, fx) then
      if state.is_guard(track, fx) == 0 then state.pend_guard = fx
      else local d = state.devs[#state.devs]; if d and d.fx == fx - 1 then d.guard_post = fx end end
    elseif state.is_note(track, fx) then
      local d = state.devs[#state.devs]
      if d and not d.note_fx then d.note_fx = fx end
    elseif state.is_aux(track, fx) then
      local d = state.devs[#state.devs]
      if d and not d.aux_fx then d.aux_fx = fx end
    elseif is_level_fx(track, fx) then
      local d = state.devs[#state.devs]
      if d and not d.lvl then d.lvl = fx end
    else
      state.devs[#state.devs + 1] = FN.scan(track, fx)
      if state.at5_fix then state.at5_fix(track, state.devs[#state.devs]) end
      state.devs[#state.devs].xsel, state.pend_sel = state.pend_sel, nil
      if state.pend_guard == fx - 1 then state.devs[#state.devs].guard_pre = state.pend_guard end
      state.pend_guard = nil
      if an_pre == fx - 1 then state.devs[#state.devs].an_pre, state.devs[#state.devs].an_id = an_pre, state.an_id end
      local d = state.devs[#state.devs]
      if d.cont and state.open[d.guid] and not state.FD.is(d) then state.add_inner(track, d, 1) end
      an_pre = nil
    end
  end
  FN.own_ids(track)
end


function state.add_inner(track, parent, depth)
  parent.children = {}
  for _, a in ipairs(parent.items or {}) do
    local c = FN.scan(track, a)
    c.xsel = parent.sel_before and parent.sel_before[a]
    c.parent, c.depth = parent, depth
    state.devs[#state.devs + 1] = c
    parent.children[#parent.children + 1] = c
    if c.cont and state.open[c.guid] and not state.FD.is(c) and depth < 6 then state.add_inner(track, c, depth + 1) end
  end
end



local LVL_NAME = "JS:fx_rack_dock/fx_rack_meter.jsfx"
local MOD_NAME = "JS:fx_rack_dock/tobo_rack_mod.jsfx"
function FN.install_fx(file)
  local from = SCRIPT_DIR .. "jsfx/" .. file
  local dir = r.GetResourcePath() .. "/Effects/fx_rack_dock"
  local f = io.open(from, "rb"); if not f then return false, "missing " .. from end
  local body = f:read("a"); f:close()
  local g = io.open(dir .. "/" .. file, "rb"); local old = g and g:read("a"); if g then g:close() end
  if old ~= body then
    r.RecursiveCreateDirectory(dir, 0)
    local w = io.open(dir .. "/" .. file, "wb"); if not w then return false, "cannot write " .. dir end
    w:write(body); w:close()
  end
  return true
end
function FN.install_level_fx() return FN.install_fx("fx_rack_meter.jsfx") end
local function add_level_meters(track)
  local ok, err = FN.install_level_fx()
  if not ok then r.ShowConsoleMsg("Tobo FX Rack: " .. err .. "\n"); return 0 end
  local added = 0
  r.Undo_BeginBlock2(0); r.PreventUIRefresh(1)
  for i = #state.devs, 1, -1 do
    local d = state.devs[i]



    local ok_n, nxt = r.TrackFX_GetNamedConfigParm(track, d.fx + 1, "parallel")
    local in_group = d.fx < 0x2000000 and ok_n and (tonumber(nxt) or 0) > 0
    if not d.lvl and not in_group and not d.parent then

      local at = r.TrackFX_AddByName(track, LVL_NAME, false, -1000 - (math.max(d.fx, d.an_post or 0, d.st_fx or 0, d.note_fx or 0, d.aux_fx or 0, d.guard_post or 0) + 1))
      if at < 0 then r.ShowConsoleMsg("Tobo FX Rack: could not insert " .. LVL_NAME .. "\n"); break end
      r.TrackFX_Show(track, at, 2)
      added = added + 1
    end
  end
  r.PreventUIRefresh(-1); r.Undo_EndBlock2(0, "Tobo FX Rack: add level meters", -1)
  return added
end
local function remove_level_meters(track)
  r.Undo_BeginBlock2(0); r.PreventUIRefresh(1)
  local n = 0
  for fx = r.TrackFX_GetCount(track) - 1, 0, -1 do
    if is_level_fx(track, fx) then r.TrackFX_Delete(track, fx); n = n + 1 end
  end
  r.PreventUIRefresh(-1); r.Undo_EndBlock2(0, "Tobo FX Rack: remove level meters", -1)
  return n
end


local mouse = { x = 0, y = 0, down = false, pressed = false, released = false, shift = false, rpressed = false }
local params_ui = { open = nil, filter = "" }
function FN.read_mouse()
  local was = mouse.down
  if TEST and TEST.mouse then
    local m = TEST.mouse()
    if TEST.FL and not TEST.raw then m = FN.test_flow(m) end
    mouse.x, mouse.y, mouse.down, mouse.shift = m.x, m.y, m.down, m.shift or false
    mouse.rpressed = m.right and not mouse.rwas or false; mouse.rwas = m.right
    mouse.over = m.x > -50
    mouse.pressed = mouse.down and not was
    mouse.released = was and not mouse.down
  else
    local mx, my = r.ImGui_GetMousePos(ctx)
    mouse.x, mouse.y = mx - ox, my - oy




    local hov = r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_ChildWindows())
    mouse.over = hov
    local held = r.ImGui_IsMouseDown(ctx, 0)
    mouse.shift = r.ImGui_IsKeyDown(ctx, r.ImGui_Mod_Shift())
    mouse.pressed = r.ImGui_IsMouseClicked(ctx, 0) and hov


    mouse.rpressed = r.ImGui_IsMouseReleased(ctx, 1) and hov
    if r.ImGui_IsMouseReleased(ctx, 1) then params_ui.rclicks = (params_ui.rclicks or 0) + (hov and 100 or 1) end
    mouse.down = held and (was or mouse.pressed)
    mouse.released = (was or mouse.pressed) and not held
    if mouse.released then mouse.down = false end
  end

  if DEBUG_MOUSE then
    local mx, my = r.ImGui_GetMousePos(ctx)
    r.SetExtState(EXT, "mouse", ("%.0f %.0f | o %.0f %.0f | down %s raw %s hov %s | x %.0f y %.0f"):format(mx, my, ox, oy, tostring(mouse.down),
      tostring(r.ImGui_IsMouseDown(ctx, 0)), tostring(r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_ChildWindows())), mouse.x, mouse.y), false)
    if mouse.pressed then r.SetExtState(EXT, "pressed", ("%.0f %.0f"):format(mouse.x, mouse.y), false) end
  end
end
local drag = nil
local reorder = nil

local function save_order(d, upto)
  local list = {}
  for i = 1, math.min(upto, #d.order) do list[#list + 1] = d.order[i] end
  kn_save(d.kn_key, list)
  state.sig = ""
end
local function swap_knobs(d, i, j)
  if i == j or not d.order[i] or not d.order[j] then return end
  d.order[i], d.order[j] = d.order[j], d.order[i]
  save_order(d, math.max(i, j, d.chosen or 0))
end
local function hit_circle(cx, cy, rad) if TEST and TEST.hits then TEST.hits(cx - rad, cy - rad, 2 * rad, 2 * rad) end return (mouse.x - u(cx)) ^ 2 + (mouse.y - u(cy)) ^ 2 <= u(rad) ^ 2 end
local function hit_rect(x0, y0, w, h) if TEST and TEST.hits then TEST.hits(x0, y0, w, h) end return mouse.x >= u(x0) and mouse.x < u(x0 + w) and mouse.y >= u(y0) and mouse.y < u(y0 + h) end







function FN.cfg(track, fx, k) local ok, v = r.TrackFX_GetNamedConfigParm(track, fx, k); return ok and v or nil end








state.nbase = {}
function state.lin(track, fx, p)
  local _, mn, mx = r.TrackFX_GetParamEx(track, fx, p)
  if not mx or mx == mn then return true end
  local v, n = r.TrackFX_GetParam(track, fx, p), r.TrackFX_GetParamNormalized(track, fx, p)
  return math.abs((v - mn) / (mx - mn) - n) < 1e-4
end
local function base_get(track, fx, p)
  local b = tonumber(FN.cfg(track, fx, "param." .. p .. ".mod.baseline"))
  if not b then return nil end
  local _, mn, mx = r.TrackFX_GetParamEx(track, fx, p)
  if not mx or mx == mn then return b end
  local key = r.TrackFX_GetFXGUID(track, fx) .. ":" .. p
  local c = state.nbase[key]
  if c and c.b == b then return c.n end
  if state.lin(track, fx, p) then return (b - mn) / (mx - mn) end


  local pre = "param." .. p .. "."
  if FN.cfg(track, fx, pre .. "plink.active") == "1" and FN.cfg(track, fx, pre .. "lfo.active") ~= "1" and FN.cfg(track, fx, pre .. "acs.active") ~= "1" then
    local out = r.TrackFX_GetParamNormalized(track, fx, p)
    local ef, ep = tonumber(FN.cfg(track, fx, pre .. "plink.effect")), tonumber(FN.cfg(track, fx, pre .. "plink.param"))
    if ef and ep and ef >= 0 and out > 0.0005 and out < 0.9995 then
      local src = r.TrackFX_GetParamNormalized(track, ef, ep)
      local n = out - (tonumber(FN.cfg(track, fx, pre .. "plink.scale")) or 1) * (src + (tonumber(FN.cfg(track, fx, pre .. "plink.offset")) or 0))
      state.nbase[key] = { b = b, n = n }
      return n
    end
  end
  return (b - mn) / (mx - mn)
end
local function base_set(track, fx, p, v)
  local _, mn, mx = r.TrackFX_GetParamEx(track, fx, p)
  if not mx or mx == mn then mn, mx = 0, 1 end
  local b = mn + v * (mx - mn)
  if not state.lin(track, fx, p) then

    local out = r.TrackFX_GetParamNormalized(track, fx, p)
    r.TrackFX_SetParamNormalized(track, fx, p, v)
    b = r.TrackFX_GetParam(track, fx, p)
    r.TrackFX_SetParamNormalized(track, fx, p, out)
  end
  r.TrackFX_SetNamedConfigParm(track, fx, "param." .. p .. ".mod.baseline", tostring(b))
  state.nbase[r.TrackFX_GetFXGUID(track, fx) .. ":" .. p] = { b = tonumber(tostring(b)), n = v }
end

function state.base_raw(track, fx, p, n)
  local b = r.TrackFX_GetParam(track, fx, p)
  r.TrackFX_SetNamedConfigParm(track, fx, "param." .. p .. ".mod.baseline", tostring(b))
  state.nbase[r.TrackFX_GetFXGUID(track, fx) .. ":" .. p] = { b = tonumber(tostring(b)), n = n }
end
function FN.mod_home(track, fx, p, depth, up)
  local pre = "param." .. p .. "."
  if FN.cfg(track, fx, pre .. "mod.active") == "1" and (FN.cfg(track, fx, pre .. "plink.active") == "1"
      or FN.cfg(track, fx, pre .. "lfo.active") == "1" or FN.cfg(track, fx, pre .. "acs.active") == "1") then
    return fx, p
  end
  local fi = tonumber(FN.cfg(track, fx, pre .. "container_map.fx_index") or "")
  if fi and (depth or 0) < 8 and not up then
    local inner = tonumber(FN.cfg(track, fx, "container_item." .. fi) or "")
    local ip = tonumber(FN.cfg(track, fx, pre .. "container_map.fx_parm") or "")
    if inner and ip then
      local hf, hp = FN.mod_home(track, inner, ip, (depth or 0) + 1)
      if hf then return hf, hp end
    end
  end




  if (depth or 0) < 8 then
    local par = tonumber(FN.cfg(track, fx, "parent_container") or "")
    if par then
      local idx
      for i = 0, (tonumber(FN.cfg(track, par, "container_count") or "0") or 0) - 1 do
        if tonumber(FN.cfg(track, par, "container_item." .. i) or "") == fx then idx = i; break end
      end
      local q = idx and tonumber(FN.cfg(track, par, ("container_map.get.%d.%d"):format(idx, p)) or "")
      if q and q >= 0 then return FN.mod_home(track, par, q, (depth or 0) + 1, true) end
    end
  end
end
local function mod_of(track, fx, k)
  local now = r.time_precise()
  if not k.mt or now - k.mt > 0.25 then
    k.mt = now
    local hf, hp = FN.mod_home(track, fx, k.p)
    k.mh = hf and { fx = hf, p = hp } or false

    k.rng, k.src, k.mode, k.off = nil, nil, nil, nil
    if hf and FN.cfg(track, hf, "param." .. hp .. ".plink.active") == "1" then
      local b = base_get(track, hf, hp) or 0
      local sc, bi, off = state.LK.get(track, hf, hp)
      local of = bi and -0.5 or 0
      local ef, ep, cv = state.LK.raw(track, hf, hp)
      k.off = off or nil
      local function c01(x) return math.max(0, math.min(1, x)) end
      k.rng = { c01(b + sc * of), c01(b + sc * (1 + of)) }
      k.src = { fx = ef, p = ep, hf = hf, hp = hp, cv = cv }


      k.mode = state.remote_get(track, hf, hp) and "remote" or (bi and "bi" or "mod")
      k.mh.remote = k.mode == "remote" or nil
    end
  end
  return k.mh
end



function state.hl_scan(track)
  local hs = state.hsrc
  local key = hs and (hs.fx .. ":" .. hs.p) or nil
  state.hl_knobs = 0
  if key == state.hl_key then return end
  state.hl_key, state.hl_set = key, {}
  if not hs then return end
  for _, d in ipairs(state.devs or {}) do
    if d.fx and d.guid then
      for p = 0, r.TrackFX_GetNumParams(track, d.fx) - 1 do
        local ef, ep = state.LK.plink(track, d.fx, p)
        if ef == hs.fx and ep == hs.p then
          state.hl_set[d.guid] = true
          break
        end
      end
    end
  end
end
local function get_user(track, fx, p, mh)
  if mh then
    local b = base_get(track, mh.fx, mh.p)
    if b then return b end
  end
  return r.TrackFX_GetParamNormalized(track, fx, p)
end
local function set_user(track, fx, p, mh, v)
  if mh and mh.remote then return end
  if mh then base_set(track, mh.fx, mh.p, v)
  else r.TrackFX_SetParamNormalized(track, fx, p, v) end
end





FN.DEF = {}
function FN.default_value(track, fx, p)
  local _, nm = r.TrackFX_GetNamedConfigParm(track, fx, "fx_name")
  local np = r.TrackFX_GetNumParams(track, fx)
  if nm == "" or nm == "Container" then return nil end
  local key = nm .. "|" .. np
  local t = FN.DEF[key]
  if t == nil then
    local s = r.GetExtState("tobo_fx_rack_defaults", key)
    if s ~= "" then
      t = {}
      for v in s:gmatch("[^,]+") do t[#t + 1] = tonumber(v) end
      if #t ~= np then t = nil end
    end
  end
  if t == nil then
    local _, ident = r.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
    r.PreventUIRefresh(1)
    local n = r.CountTracks(0)
    r.InsertTrackAtIndex(n, false)
    local tr = r.GetTrack(0, n)
    r.SetMediaTrackInfo_Value(tr, "B_MUTE", 1)
    local i = r.TrackFX_AddByName(tr, nm, false, -1)
    if i < 0 and ident ~= "" then i = r.TrackFX_AddByName(tr, ident, false, -1) end
    t = false
    if i >= 0 then
      r.TrackFX_Show(tr, i, 2)
      if r.TrackFX_GetNumParams(tr, i) == np then
        t = {}
        for q = 0, np - 1 do t[q + 1] = r.TrackFX_GetParamNormalized(tr, i, q) end
      end
    end
    r.DeleteTrack(tr)
    r.PreventUIRefresh(-1)
    if t then
      local s = {}
      for q = 1, np do s[q] = ("%.9g"):format(t[q]) end
      r.SetExtState("tobo_fx_rack_defaults", key, table.concat(s, ","), true)
    end
  end
  FN.DEF[key] = t
  return t and t[p + 1] or nil
end

local function knob_control(track, d, k, cx, cy)
  if FN.knob_link then FN.knob_link(track, d, k, cx, cy) end
  local mh = (drag and drag.fx == d.fx and drag.p == k.p) and drag.mh or mod_of(track, d.fx, k)
  local v = get_user(track, d.fx, k.p, mh)

  local hs = state.hsrc
  if hs and k.src and k.src.fx == hs.fx and k.src.p == hs.p then
    r.ImGui_DrawList_AddCircleFilled(dl, ox + u(cx), oy + u(cy), u(k.hr and k.hr + 1 or 16), col(0xffd7b9), 0)
    state.hl_knobs = (state.hl_knobs or 0) + 1
  end


  local wf, wi = k.warp and k.warp[1], k.warp and k.warp[2]
  if wf then v = wf(v) end

  if mouse.pressed and not drag and hit_circle(cx, cy, k.hr or 15) and not (mh and mh.remote) then


    local t, kk = r.time_precise(), tostring(track) .. ":" .. d.fx .. ":" .. k.p
    local dv = FN.kclick and FN.kclick.k == kk and t - FN.kclick.t < 0.4 and FN.default_value(track, d.fx, k.p)
    if dv then
      FN.kclick = nil; mouse.pressed = false
      r.Undo_BeginBlock2(0)
      set_user(track, d.fx, k.p, mh, dv)
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. ": " .. k.name .. " to default", 2)
      v = wf and wf(dv) or dv
    else
      FN.kclick = { k = kk, t = t }
      drag = { fx = d.fx, p = k.p, v0 = v, v = v, y0 = mouse.y, shift = mouse.shift, mh = mh, name = d.name .. ": " .. k.name }
    end
  end
  if drag and drag.fx == d.fx and drag.p == k.p then
    if mouse.shift ~= drag.shift then drag.v0, drag.y0, drag.shift = v, mouse.y, mouse.shift end
    local nv = drag.v0 + (drag.y0 - mouse.y) / Z / (drag.shift and 900 or 150)


    if nv < 0 or nv > 1 then nv = math.max(0, math.min(1, nv)); drag.v0, drag.y0 = nv, mouse.y end
    if math.abs(nv - v) > 1e-6 then
      drag.moved = true

      local pv = wi and wi(nv) or nv
      set_user(track, d.fx, k.p, mh, pv); v = nv; drag.v = pv
    end
  end
  return v, mh and not k.off and r.TrackFX_GetParamNormalized(track, d.fx, k.p) or nil, k.rng
end


local peak = { 0, 0 }





local OUT_MAX = 16
local out = { hold = { -150, -150 }, hold_t = { 0, 0 }, clip = { false, false }, rms = { nil, nil }, track = nil, nch = 2 }
function FN.out_w() return 12 + 14 * out.nch end
local function db(v) return v > 0 and 20 * math.log(v, 10) or -150 end
function FN.meter_levels(track)



  local nt = math.min(OUT_MAX, math.max(2, math.floor(r.GetMediaTrackInfo_Value(track, "I_NCHAN"))))
  local multi = (math.floor(r.GetMediaTrackInfo_Value(track, "I_VUMODE")) & 30) == 2
  local n = multi and nt or 2
  if out.track ~= track or out.nch ~= n then
    out.track, out.nch, out.hold, out.hold_t, out.clip, out.rms = track, n, {}, {}, {}, {}
    for i = 1, n do out.hold[i], out.hold_t[i], out.clip[i] = -150, 0, false; peak[i] = peak[i] or 0 end
  end
  local now = r.time_precise()
  for ch = 0, n - 1 do
    local i = ch + 1
    local p = r.Track_GetPeakInfo(track, ch)
    peak[i] = math.max(p, peak[i] * 0.85)
    local d = db(p)
    if d >= out.hold[i] or now - out.hold_t[i] > 1 then out.hold[i], out.hold_t[i] = d, now end
    if p > 1 then out.clip[i] = true end
    local q = r.Track_GetPeakInfo(track, 1024 + ch)
    out.rms[i] = q > 0 and db(q) or nil
  end
end




local GRW = 150
local gr_s, gr_t = {}, nil
function FN.gr_follow(d, target, dt)
  local g = gr_s[d.guid] or 0
  g = g + (target - g) * (1 - math.exp(-dt / 0.065))
  gr_s[d.guid] = g
  return g
end

function FN.vu_pos(db) return 10 ^ (db / 20) / 10 ^ (3 / 20) end
local VU_MARKS = { -20, -10, -7, -5, -3, -2, -1, 0, 1, 2, 3 }
local VU_SPAN = 45


function FN.vu_meter(x0, y0, w, h, g, name)
  box(x0, y0, w, h, WHITE)
  local R = (w / 2 - 14) / math.sin(math.rad(VU_SPAN))
  local py = y0 + 21 + R
  local function ang(t) return math.rad(-VU_SPAN + 2 * VU_SPAN * t) end


  local lx, rx = math.huge, -math.huge
  for _, m in ipairs(VU_MARKS) do
    local a, hw = ang(FN.vu_pos(m)), measure(tostring(math.abs(m)), 1) / Z / 2
    local sh = 1 / Z
    lx = math.min(lx, math.sin(a) * (R + 12.5) - hw - sh); rx = math.max(rx, math.sin(a) * (R + 12.5) + hw - sh)
  end
  rx = math.max(rx, math.sin(ang(1)) * (R + 5.5))
  local cx = x0 + w / 2 - (lx + rx) / 2
  local X, Y = u(cx), u(py)
  local function pt(a, rr) return ox + X + math.sin(a) * u(rr), oy + Y - math.cos(a) * u(rr) end

  FN.arc(X, Y, u(R), math.deg(ang(0)), math.deg(ang(FN.vu_pos(0))), INK)
  r.ImGui_DrawList_PathArcTo(dl, ox + X, oy + Y, u(R + 1.25), ang(FN.vu_pos(0)) - math.pi / 2, ang(1) - math.pi / 2, 0)
  r.ImGui_DrawList_PathStroke(dl, col(ORANGE), 0, u(2.5))
  for _, m in ipairs(VU_MARKS) do
    local a = ang(FN.vu_pos(m))
    local c = m > 0 and ORANGE or INK
    local x1, y1 = pt(a, R + (m > 0 and 2.5 or 0)); local x2, y2 = pt(a, R + 5.5)
    r.ImGui_DrawList_AddLine(dl, x1, y1, x2, y2, col(c), LNp)
    text(cx + math.sin(a) * (R + 12.5), tostring(math.abs(m)), 1, c, py - math.cos(a) * (R + 12.5), "c")
  end

  for p = 0, 100, 20 do
    local a = ang(p / 100 * FN.vu_pos(0))
    local x1, y1 = pt(a, R - 4)
    r.ImGui_DrawList_AddCircleFilled(dl, x1, y1, math.max(1, u(1)), col(INK), 0)
    text(cx + math.sin(a) * (R - 10.5), tostring(p), 3, INK, py - math.cos(a) * (R - 10.5), "c")
  end



  local th, arm, gap = 2 * LNp, u(3) - LNp, u(4)
  local iL, iR, iT = u(x0) + LNp, u(x0 + w) - LNp, u(y0) + LNp
  local size = 2 * arm + th
  local by = iT + gap + arm
  local bx = iR - gap - arm - th
  r.ImGui_DrawList_AddRectFilled(dl, ox + bx - arm, oy + by, ox + bx + th + arm, oy + by + th, col(ORANGE))
  r.ImGui_DrawList_AddRectFilled(dl, ox + bx, oy + by - arm, ox + bx + th, oy + by + th + arm, col(ORANGE))
  r.ImGui_DrawList_AddRectFilled(dl, ox + iL + gap, oy + by, ox + iL + gap + size, oy + by + th, col(INK))
  text(x0 + w - 6, name or "GR", 1, INK, y0 + h - 7, "r")

  local a = ang(FN.vu_pos(-math.min(g, 60)))
  r.ImGui_DrawList_PushClipRect(dl, ox + u(x0) + LNp, oy + u(y0) + LNp, ox + u(x0 + w) - LNp, oy + u(y0 + h) - LNp, true)
  local x2, y2 = pt(a, R + 3)
  r.ImGui_DrawList_AddLine(dl, ox + X, oy + Y, x2, y2, col(INK), LNp + 0.5 * Z)
  r.ImGui_DrawList_PopClipRect(dl)
end
function FN.gr_meter(d, x0, g)
  local v = ("%.1f dB"):format(-g); if v == "-0.0 dB" then v = "0.0 dB" end
  FN.vu_meter(x0, M + 16 + 8, GRW - 8, 78, g)
  text(x0 + (GRW - 8) / 2, v, 1, INK, M + 16 + 8 + 78 + 12, "c")
end




function FN.dot_column(X, top, bot, n, lo, step, pk, rms, hold, clip)
  local function idx(v) return v and math.floor((v - lo) / step + 0.5) or -1 end
  local lp, lr, lh = idx(pk), idx(rms), idx(hold)
  for s = 0, n - 1 do
    local Y = u(bot - s * (bot - top) / (n - 1))
    local c = nil
    if s == n - 1 and clip then c = ORANGE
    elseif hold and s == lh and s > lp then c = ORANGE
    elseif s < lr then c = INK
    elseif s < lp then c = (rms and BLUE or INK) end
    r.ImGui_DrawList_AddCircleFilled(dl, ox + X, oy + Y, u(3), col(c or INK), 0)
    if not c then r.ImGui_DrawList_AddCircleFilled(dl, ox + X, oy + Y, u(3) - LNp, col(WHITE), 0) end
  end
end



function FN.dot_columns(x0, w, dbl, dbr, o)
  o = o or {}
  local top, bot = o.top or (M + 16 + 8 + 3), M + PH - 8 - 3
  local c, sp = ((u(x0) + LNp) + (u(x0 + w) - LNp)) / 2, u(14)
  FN.dot_column(c - sp / 2, top, bot, 14, -36 + 3, 3, dbl, o.rmsl, o.holdl, o.clipl)
  FN.dot_column(c + sp / 2, top, bot, 14, -36 + 3, 3, dbr, o.rmsr, o.holdr, o.clipr)
end



function FN.view_bar(x, y, w, h, v, lo, hi, marks, label, o)
  box(x, y, w, h, WHITE)
  local t = math.max(0, math.min(1, (v - lo) / (hi - lo)))
  if o then
    local L, iw = ox + u(x) + LNp, u(x + w) - u(x) - 2 * LNp
    local function px(val) return L + math.floor(iw * math.max(0, math.min(1, (val - lo) / (hi - lo))) + 0.5) end
    local a, b = px(o.from), px(v)
    if a > b then a, b = b, a end
    if b > a then r.ImGui_DrawList_AddRectFilled(dl, a, oy + u(y) + LNp, b, oy + u(y + h) - LNp, col(INK)) end
    for _, m in ipairs(marks or {}) do
      local X = m <= lo and L - LNp or m >= hi and L + iw or px(m)
      r.ImGui_DrawList_AddRectFilled(dl, X, oy + u(y + h), X + LNp, oy + u(y + h + 2.5), col(INK))
      text(x + (m - lo) / (hi - lo) * w, (m > 0 and "+" or "") .. ("%g"):format(m), 3, INK, y + h + 7, "c")
    end
  else
    if t > 0 then
      r.ImGui_DrawList_AddRectFilled(dl, ox + u(x) + LNp, oy + u(y) + LNp, ox + u(x) + LNp + math.floor((u(x + w) - u(x) - 2 * LNp) * t + 0.5), oy + u(y + h) - LNp, col(INK))
    end
    for _, m in ipairs(marks or {}) do
      local mx = x + (m - lo) / (hi - lo) * w
      r.ImGui_DrawList_AddRectFilled(dl, ox + u(mx) - LNp // 2, oy + u(y + h), ox + u(mx) - LNp // 2 + LNp, oy + u(y + h + 2.5), col(INK))
      text(mx, m > 0 and ("+" .. m) or tostring(math.abs(m)), 3, INK, y + h + 7, "c")
    end
  end
  if label then text(x - 6, label, 3, INK, y + h / 2, "r") end
end


local CELL, CELL_LINE = 0xf0f1f3, 0xa9b0b8


state.CR = { n = 0, cache = {}, cached = 0 }
function FN.view_cell(x, y, w, h)
  FN.rrect(u(x), u(y), u(x + w) - u(x), u(y + h) - u(y), u(4), CELL_LINE)
  FN.rrect(u(x) + LNp, u(y) + LNp, u(x + w) - u(x) - 2 * LNp, u(y + h) - u(y) - 2 * LNp, u(4) - LNp, FN.wc and WHITE or CELL)
  state.CR.n = state.CR.n + 1
  if TEST and TEST.texts and TEST.texts.on then local t = TEST.texts.c; t[#t + 1] = { u(x), u(x + w), u(y), u(y + h) } end
  state.CR[state.CR.n] = { ox + u(x), oy + u(y), ox + u(x + w), oy + u(y + h) }
end


function state.CR.round()
  local R, Ri, N = u(4), u(4) - LNp, 6
  local fill = r.ImGui_DrawList_AddConcavePolyFilled
  for i = 1, state.CR.n do
    local c = state.CR[i]
    local X0, Y0, X1, Y1 = c[1], c[2], c[3], c[4]
    local bg = WHITE
    for j = 1, i - 1 do
      local o = state.CR[j]
      if X0 >= o[1] and Y0 >= o[2] and X1 <= o[3] and Y1 <= o[4] then bg = CELL end
    end


    local key = X0 .. "," .. Y0 .. "," .. X1 .. "," .. Y1 .. "," .. R .. "," .. LNp
    local geo = state.CR.cache[key]
    if not geo then
      if state.CR.cached > 256 then state.CR.cache, state.CR.cached = {}, 0 end
      geo = {}
      for k = 0, 3 do
        local sx, sy = (k == 0 or k == 3) and 1 or -1, k < 2 and 1 or -1
        local qx, qy = sx > 0 and X0 or X1, sy > 0 and Y0 or Y1
        local cx, cy = qx + sx * R, qy + sy * R
        local out, ring = { qx, qy }, {}
        for t = 0, N do
          local a = t / N * math.pi / 2
          local dx, dy = -sx * math.cos(a), -sy * math.sin(a)
          out[#out + 1] = cx + dx * R; out[#out + 1] = cy + dy * R
          ring[2 * t + 1] = cx + dx * R; ring[2 * t + 2] = cy + dy * R
        end
        for t = N, 0, -1 do
          local a = t / N * math.pi / 2
          ring[#ring + 1] = cx - sx * math.cos(a) * Ri; ring[#ring + 1] = cy - sy * math.sin(a) * Ri
        end

        local function poly(t)
          local a, m = 0, #t
          for q = 1, m, 2 do
            local x2, y2 = t[(q + 1) % m + 1], t[(q + 2) % m + 1]
            a = a + t[q] * y2 - x2 * t[q + 1]
          end
          if a < 0 then
            local rv = {}
            for q = m - 1, 1, -2 do rv[#rv + 1] = t[q]; rv[#rv + 1] = t[q + 1] end
            t = rv
          end
          return r.new_array(t)
        end
        geo[#geo + 1] = poly(out); geo[#geo + 1] = poly(ring)
      end
      state.CR.cache[key] = geo; state.CR.cached = state.CR.cached + 1
    end
    for k = 1, 8, 2 do fill(dl, geo[k], col(bg)); fill(dl, geo[k + 1], col(CELL_LINE)) end
  end
  for i = 1, state.CR.n do state.CR[i] = nil end
  state.CR.n = 0
end

function FN.view_led(cx, cy, on, label)

  local ly = label and cy - 4.5 or cy
  r.ImGui_DrawList_AddCircleFilled(dl, ox + u(cx), oy + u(ly), u(3.5), col(INK), 0)
  r.ImGui_DrawList_AddCircleFilled(dl, ox + u(cx), oy + u(ly), u(3.5) - LNp, col(on and ORANGE or WHITE), 0)
  if label then text(cx, label, 3, INK, cy + 5.5, "c") end
end

function FN.view_number(cx, cy, label, value, lf)


  text(cx, label, lf or 1, INK, cy - 6.5, "c")
  text(cx, value, 1, INK, cy + 6.5, "c")
end

local LVW = 34
local lvl_seen = {}
local function level_of(track, d)
  local b = r.TrackFX_GetParam(track, d.lvl, 4)
  local now = r.time_precise()
  local s = lvl_seen[d.guid]
  if not s or s.b ~= b then lvl_seen[d.guid] = { b = b, t = now } ; s = lvl_seen[d.guid] end
  if now - s.t > 0.25 then return -150, -150 end
  return r.TrackFX_GetParam(track, d.lvl, 0), r.TrackFX_GetParam(track, d.lvl, 1)
end





local NUMW, PAIRW = 130, 34
function FN.parts_of(d)
  if d.parts then return d.parts end
  local p, lv, gb, leds, nums = {}, {}, {}, {}, {}
  for _, m in ipairs(d.meters or {}) do
    local nm = m.name:lower()
    if m.view == "gr" or m.view == "vu" then p[#p + 1] = { kind = "needle", m = m, w = GRW }
    elseif m.view == "bar" then p[#p + 1] = { kind = "bar", m = m, w = NUMW }
    elseif m.view == "grbar" then gb[#gb + 1] = m
    elseif m.view == "level" and not (nm:match("peak") or nm:match("rms") or nm:match("dbfs") or nm:match("%f[%a][lr]%f[%A]")) then
      nums[#nums + 1] = m
    elseif m.view == "level" then lv[#lv + 1] = m
    elseif m.view == "led" then leds[#leds + 1] = m
    else nums[#nums + 1] = m end
  end
  for i = 1, #gb, 2 do
    local lab = gb[i].name:gsub("%f[%a][LR]%f[%A]", ""):gsub("[%-%(%)]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    p[#p + 1] = { kind = "grpair", a = gb[i], b = gb[i + 1], w = PAIRW, label = lab }
  end
  local function lr_base(n)
    local b, c = n:gsub("%f[%a]L%f[%A]", "", 1); if c > 0 then return b, "L" end
    b, c = n:gsub("%f[%a]R%f[%A]", "", 1); if c > 0 then return b, "R" end
    b, c = n:gsub("Left", "", 1); if c > 0 then return b, "L" end
    b, c = n:gsub("Right", "", 1); if c > 0 then return b, "R" end
  end
  local i = 1
  while i <= #lv do
    local ba, sa = lr_base(lv[i].name)
    local bb, sb
    if lv[i + 1] then bb, sb = lr_base(lv[i + 1].name) end
    if sa == "L" and sb == "R" and ba == bb then
      local lab = ba:gsub("[%(%)]", ""):gsub("^%s+", ""):gsub("%s+$", "")
      p[#p + 1] = { kind = "pair", a = lv[i], b = lv[i + 1], w = PAIRW, label = lab }; i = i + 2
    else

      local lab = lv[i].name:match("^[^/%s]+") or lv[i].name

      p[#p + 1] = { kind = "single", a = lv[i], w = math.max(24, #lab * 5 + 6), label = lab }; i = i + 1
    end
  end
  if #leds > 0 or #nums > 0 then
    while #leds > 4 do table.remove(leds) end
    while #nums > 6 do table.remove(nums) end
    p[#p + 1] = { kind = "ln", leds = leds, nums = nums, w = NUMW }
  end


  local nk = math.min(KN, #d.order)
  local kc = math.min(4, nk)
  d.knob_w = 0
  if kc > 0 then d.knob_w = 16 + kc * CW end
  local nt = math.min(TN, #d.all_toggles)
  if nt > 0 then d.knob_w = math.max(d.knob_w, 8 + nt * 68 + 4) end
  if nk > 4 then d.knob_w = PW end
  local w = d.knob_w + (d.has_gr and GRW or 0)
  for _, q in ipairs(p) do w = w + q.w end
  d.meters_w = w - d.knob_w - (d.has_gr and GRW or 0)


  d.one_col = nk >= 1 and nk <= 2 and nt == 0 and #p == 0 and not d.has_gr and not d.cont and not d.eq and not d.comp
  d.lab_w = nil
  if d.one_col then


    local n = #d.name * 5.7 + 14
    for _, k in ipairs(d.order) do n = math.max(n, #k.name * 6.4 + 22) end
    d.knob_w = 16 + math.max(CW, math.min(102, math.ceil(n - 16))); w = d.knob_w
    d.lab_w = d.knob_w - 16 - 6
  end
  if w < 150 and not d.one_col then d.knob_w = d.knob_w + 150 - w end

  if FN.uni and d.knob_w > 0 and (#d.order > 0 or nt > 0) then d.knob_w = math.max(d.knob_w + 8, nt > 0 and 24 + 68 * nt or 0) end
  d.parts = p
  return p
end
local EQG
local function dev_w(d)
  if state.FD and state.FD.is(d) then return state.FD.W end
  if EQG and EQG.on(d) then return EQG.W + EQG.OK.extra(d) + (d.lvl and LVW or 0) end
  if state.CG and state.CG.on(d) then return state.CG.W + (d.lvl and LVW or 0) end
  if state.SG and state.SG.on(d) then return state.SG.width(d) + (d.lvl and LVW or 0) end
  FN.parts_of(d)
  return d.knob_w + (d.has_gr and GRW or 0) + d.meters_w + (d.lvl and LVW or 0)
end





function FN.layout(devs)
  local top = {}
  for _, d in ipairs(devs) do if not d.parent then top[#top + 1] = d end end
  state.groups = {}
  local function lay(items, x, chain)
    local i = 1
    while i <= #items do
      local mem, j = { items[i] }, i + 1
      while items[j] and items[j].par do mem[#mem + 1] = items[j]; j = j + 1 end




      if #mem > 1 then x = x + 5 + (mem[1].xsel and 12 + state.ZN.width(mem[1].guid, #mem) or 0) end
      local g = #mem > 1 and { key = mem[1].guid, nrows = #mem, x = x, members = mem, chain = chain, xsel = mem[1].xsel } or nil
      local colw, panw = 0, 0
      for row, d in ipairs(mem) do
        local ch = chain
        if g then
          ch = {}
          for k, c in ipairs(chain) do ch[k] = c end
          ch[#ch + 1] = { g = g, row = row - 1 }
        end
        d.x, d.chain, d.g, d.row = x, ch, g, row - 1
        local w = dev_w(d)
        panw = math.max(panw, w)
        d.frame_w = nil
        if d.children and #d.children > 0 and state.open[d.guid] and not state.FD.is(d) then
          d.frame_w = lay(d.children, x + w + GAP, ch) - GAP - x
          w = d.frame_w
        end
        colw = math.max(colw, w)
      end
      if g then g.colw = colw; state.groups[#state.groups + 1] = g end


      for _, d in ipairs(mem) do d.col_w, d.pan_w = colw, panw end
      x = x + colw + GAP
      i = j
    end
    return x
  end
  return lay(top, M + state.FD.lw(state.macro_w(state.track)) + GAP + (state.varw or 0) + state.FD.lw(MODW) + GAP, {})
end

function FN.content_size(devs)
  local w = FN.layout(devs)
  return w + FN.out_w() + M, M + PH + M
end


function FN.pval(track, d, m) local v = r.TrackFX_GetParamEx(track, d.fx, m.p); return v end



function FN.pdb(track, d, m)
  local v, mn = r.TrackFX_GetParamEx(track, d.fx, m.p)
  if mn < 0 or d.full:match("^JS: ") then return v end
  local _, s = r.TrackFX_GetFormattedParamValue(track, d.fx, m.p, "")
  local l = s:lower()
  local n = l:match("(%-?%d+%.?%d*)%s*db")
  if n then return tonumber(n) end
  if l:match("inf") then return -150 end
  return -36 + 42 * r.TrackFX_GetParamNormalized(track, d.fx, m.p)
end
function FN.ptext(track, d, m)
  local _, s = r.TrackFX_GetFormattedParamValue(track, d.fx, m.p, "")
  local n = s:match("^%s*(%-?%d+%.%d%d%d+)%s*$")
  if n then s = ("%.1f"):format(tonumber(n)) end
  return s
end
function FN.draw_part(track, d, q, x)
  if q.kind == "needle" then
    local v = FN.pdb(track, d, q.m)
    local g = q.m.view == "gr" and math.abs(v) or -v
    local nm = q.m.view == "gr" and "GR" or "VU"
    FN.vu_meter(x, M + 16 + 8, GRW - 8, 78, g, nm)
    text(x + (GRW - 8) / 2, shorten(d, ("%s  %s"):format(q.m.name, FN.ptext(track, d, q.m)), GRW - 16, 1), 1, INK, M + 16 + 8 + 78 + 12, "c")
  elseif q.kind == "grpair" then

    local span = math.abs(q.a.lo or -20)
    local top, bot = M + 16 + 8 + 3 + 6, M + PH - 8 - 3
    if q.label and q.label ~= "" then text(x + q.w / 2, shorten(d, q.label, q.w - 2, 3), 3, INK, M + 16 + 6.5, "c") end
    local c, sp = ((u(x) + LNp) + (u(x + PAIRW) - LNp)) / 2, u(14)
    for j, m in ipairs({ q.a, q.b or q.a }) do
      local g = math.abs(FN.pdb(track, d, m))
      local X = c + (j == 1 and -sp / 2 or sp / 2)
      for s = 0, 13 do
        local Y = u(top + s * (bot - top) / 13)
        local lit = g >= span * (s + 0.5) / 14
        r.ImGui_DrawList_AddCircleFilled(dl, ox + X, oy + Y, u(3), col(INK), 0)
        if not lit then r.ImGui_DrawList_AddCircleFilled(dl, ox + X, oy + Y, u(3) - LNp, col(WHITE), 0) end
      end
    end
  elseif q.kind == "pair" or q.kind == "single" then

    local top = M + 16 + 8 + 3 + 6
    if q.label and q.label ~= "" then text(x + q.w / 2, shorten(d, q.label, q.w - 2, 3), 3, INK, M + 16 + 6.5, "c") end
    if q.kind == "pair" then
      FN.dot_columns(x, PAIRW, FN.pdb(track, d, q.a), FN.pdb(track, d, q.b), { top = top })
    else
      local c = ((u(x) + LNp) + (u(x + q.w) - LNp)) / 2
      FN.dot_column(c, top, M + PH - 8 - 3, 14, -36 + 3, 3, FN.pdb(track, d, q.a))
    end
  elseif q.kind == "bar" then


    local gp, gw = 8, NUMW - 16
    local y, h = M + 16 + gp, PH - 16 - 2 * gp
    FN.view_cell(x + gp, y, gw, h)
    local v, lo, hi = r.TrackFX_GetParamEx(track, d.fx, q.m.p)
    if not (hi > lo) then lo, hi = -1, 1 end
    local mid = lo < 0 and hi > 0
    local cy = y + h / 2
    text(x + gp + gw / 2, shorten(d, q.m.name, gw - 16, 3), 3, INK, cy - 24, "c")
    FN.view_bar(x + gp + 10, cy - 11, gw - 20, 10, v, lo, hi, mid and { lo, 0, hi } or { lo, hi }, nil, { from = mid and 0 or lo })
    text(x + gp + gw / 2, ("%.2f"):format(v), 1, INK, cy + 22, "c")
  elseif q.kind == "ln" then
    local gp, gw = 8, NUMW - 16
    local y = M + 16 + gp
    local h1 = #q.leds > 0 and 30 or 0
    local h2 = #q.nums > 0 and (M + PH - gp - (y + (h1 > 0 and h1 + gp or 0))) or 0
    local c1, c2 = x + gp + gw / 4, x + gp + gw * 3 / 4
    if h1 > 0 then
      FN.view_cell(x + gp, y, gw, h1)

      local nl = math.min(2, #q.leds)
      for i = 1, nl do
        local m = q.leds[i]
        local cx = nl == 1 and (x + gp + gw / 2) or (i == 1 and c1 or c2)
        FN.view_led(cx, y + h1 / 2 - 0.67, FN.pval(track, d, m) > 0, shorten(d, m.name, (nl == 1 and gw or gw / 2) - 6, 3))
      end
      y = y + h1 + gp
    end
    if h2 > 0 then
      FN.view_cell(x + gp, y, gw, h2)


      local cols = #q.nums <= 2 and 1 or 2
      local rows = math.ceil(#q.nums / cols)


      local tw = cols == 1 and gw - 16 or gw / 2 - 12
      for i, m in ipairs(q.nums) do
        local row = (i - 1) // cols
        local cy = y + h2 * (2 * row + 1) / (2 * rows)
        local cx = cols == 1 and (x + gp + gw / 2) or ((i % 2 == 1) and c1 or c2)
        FN.view_number(cx, cy - 1, shorten(d, m.name, tw, 3), shorten(d, FN.ptext(track, d, m), tw, 1), 3)
      end
    end
  end
end






local listen = nil
local cands = {}
local function set_override(track, fx, p, s)
  local _, full = r.TrackFX_GetFXName(track, fx, "")
  local key = FN.plugin_key(track, fx, full)
  local t = FN.ov_load(key)
  local _, pn = r.TrackFX_GetParamName(track, fx, p, "")
  t[p] = s and { s = s, name = FN.ov_name(pn) } or nil
  FN.ov_save(key, t)
  state.sig = ""
end
local function start_listen(sec)
  listen = { t_end = r.time_precise() + (sec or 3), seen = {} }
  cands = {}
end
function FN.listen_frame(track)
  if not listen then return end
  for _, d in ipairs(state.devs) do
    local s = listen.seen[d.guid] or {}
    listen.seen[d.guid] = s
    for p = 0, r.TrackFX_GetNumParams(track, d.fx) - 1 do
      local e = s[p] or { v = {}, n = 0 }
      s[p] = e
      if e.n < 3 then
        local k = math.floor(r.TrackFX_GetParamNormalized(track, d.fx, p) * 10000 + 0.5)
        if not e.v[k] then e.v[k] = true; e.n = e.n + 1 end
      end
    end
  end
  if r.time_precise() < listen.t_end then return end
  for _, d in ipairs(state.devs) do
    local mtr = {}
    for _, m in ipairs(d.meters or {}) do mtr[m.p] = true end
    local c = {}
    for p, e in pairs(listen.seen[d.guid] or {}) do
      if e.n >= 3 and not mtr[p] and not (drag and drag.fx == d.fx and drag.p == p)
        and not FN.mod_home(track, d.fx, p, 0) and not r.GetFXEnvelope(track, d.fx, p, false) then c[p] = true end
    end
    cands[d.guid] = c
  end
  listen = nil
end



local function popup_style(push)
  if not push then r.ImGui_PopStyleColor(ctx, 15); r.ImGui_PopStyleVar(ctx, 8); return end
  for _, c in ipairs({ { r.ImGui_Col_PopupBg(), WHITE }, { r.ImGui_Col_Border(), INK }, { r.ImGui_Col_Text(), INK },
      { r.ImGui_Col_FrameBg(), WHITE }, { r.ImGui_Col_FrameBgHovered(), WHITE }, { r.ImGui_Col_FrameBgActive(), WHITE },
      { r.ImGui_Col_ScrollbarBg(), WHITE }, { r.ImGui_Col_ScrollbarGrab(), PALE }, { r.ImGui_Col_ScrollbarGrabHovered(), BLUE },
      { r.ImGui_Col_ScrollbarGrabActive(), BLUE }, { r.ImGui_Col_HeaderHovered(), PALE }, { r.ImGui_Col_Header(), PALE },
      { r.ImGui_Col_Separator(), PALE }, { r.ImGui_Col_CheckMark(), INK }, { r.ImGui_Col_ChildBg(), WHITE } }) do
    r.ImGui_PushStyleColor(ctx, c[1], col(c[2]))
  end
  local fh = SZ[1]
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), u(8), u(8))
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_PopupRounding(), u(4))
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_PopupBorderSize(), LNp)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), u(4))
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameBorderSize(), LNp)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), u(4), math.max(0, (u(14) - fh) / 2))
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ItemSpacing(), u(4), u(4))
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_ScrollbarSize(), u(6))
end
local function pill(pdl, id, label, w, on, fill)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local h = u(14)
  local clicked = r.ImGui_InvisibleButton(ctx, id, w, h)
  local hov = r.ImGui_IsItemHovered(ctx)
  r.ImGui_DrawList_AddRectFilled(pdl, x, y, x + w, y + h, col(INK), u(4))
  r.ImGui_DrawList_AddRectFilled(pdl, x + LNp, y + LNp, x + w - LNp, y + h - LNp, col(on and fill or (hov and PALE or WHITE)), u(4) - LNp)
  local tw, th = r.ImGui_CalcTextSize(ctx, label)
  r.ImGui_DrawList_AddText(pdl, x + (w - tw) // 2, y + (h - th) // 2, col(on and on_text(fill) or INK), label)
  return clicked
end


function FN.bar_control(pdl, id, v, w, label)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local h = u(14)
  r.ImGui_InvisibleButton(ctx, id, w, h)
  local active = r.ImGui_IsItemActive(ctx)
  local nv = v
  if active then
    local mx = r.ImGui_GetMousePos(ctx)
    nv = math.max(0, math.min(1, (mx - x - LNp) / (w - 2 * LNp)))
  end
  local done = r.ImGui_IsItemDeactivated(ctx)
  r.ImGui_DrawList_AddRectFilled(pdl, x, y, x + w, y + h, col(INK), u(4))
  r.ImGui_DrawList_AddRectFilled(pdl, x + LNp, y + LNp, x + w - LNp, y + h - LNp, col(WHITE), u(4) - LNp)
  local fw = math.floor((w - 2 * LNp) * nv + 0.5)
  if fw > 0 then r.ImGui_DrawList_AddRectFilled(pdl, x + LNp, y + LNp, x + LNp + fw, y + h - LNp, col(PALE), u(4) - LNp) end
  local s = label or ("%d %%"):format(math.floor(nv * 100 + 0.5))
  local tw, th = r.ImGui_CalcTextSize(ctx, s)
  r.ImGui_DrawList_AddText(pdl, x + (w - tw) // 2, y + (h - th) // 2, col(INK), s)
  return math.abs(nv - v) > 1e-9, nv, done
end
function FN.row_text(pdl, s, c, w)
  local x, y = r.ImGui_GetCursorScreenPos(ctx)
  local _, th = r.ImGui_CalcTextSize(ctx, s)
  r.ImGui_DrawList_AddText(pdl, x, y + (u(14) - th) // 2, col(c), s)
  r.ImGui_Dummy(ctx, w or (r.ImGui_CalcTextSize(ctx, s)), u(14))
end
function FN.params_popup(track)
  if params_ui.open then
    r.ImGui_OpenPopup(ctx, "params"); params_ui.guid, params_ui.open = params_ui.open, nil

    for _, x in ipairs(state.devs) do
      if x.guid == params_ui.guid then


        local X, top = ox + u(x.x), oy + u(M)
        local _, st, _, sb = r.my_getViewport(0, 0, 0, 0, X, top, X, top, true)
        if top > (st + sb) / 2 then r.ImGui_SetNextWindowPos(ctx, X, top, r.ImGui_Cond_Always(), 0, 1)
        else r.ImGui_SetNextWindowPos(ctx, X, oy + u(M + 16)) end
      end
    end
  end
  r.ImGui_SetNextWindowSize(ctx, u(330), 0, r.ImGui_Cond_Appearing())
  params_ui.shown = false
  if cur then r.ImGui_PopFont(ctx); cur = nil end
  popup_style(true)
  if not r.ImGui_BeginPopup(ctx, "params") then popup_style(false); return end
  params_ui.shown = true
  r.ImGui_PushFont(ctx, fonts[1], SZ[1])
  local d
  for _, x in ipairs(state.devs) do if x.guid == params_ui.guid then d = x end end
  if d then
    local pdl = r.ImGui_GetWindowDrawList(ctx)

    local wx, wy = r.ImGui_GetWindowPos(ctx)
    local ww = r.ImGui_GetWindowWidth(ctx)
    r.ImGui_DrawList_AddRectFilled(pdl, wx, wy, wx + ww, wy + u(16), col(INK), u(4), r.ImGui_DrawFlags_RoundCornersTop())
    local _, th = r.ImGui_CalcTextSize(ctx, d.name)
    r.ImGui_DrawList_AddText(pdl, wx + u(8), wy + (u(16) - th) // 2, col(WHITE), d.name)
    r.ImGui_SetCursorPosY(ctx, u(16) + u(8))
    if pill(pdl, "listen", listen and "Listening" or "Listen 3 s", u(64), listen ~= nil, ONC) and not listen then start_listen(3) end
    r.ImGui_SameLine(ctx, 0, u(6))
    local c = cands[d.guid]
    if listen then
      FN.row_text(pdl, ("%.1f s - play some sound"):format(math.max(0, listen.t_end - r.time_precise())), INK)
    elseif c then
      local n = 0
      for _ in pairs(c) do n = n + 1 end
      FN.row_text(pdl, n > 0 and (n .. " moved by itself (orange dot)") or "nothing moved by itself", INK)
    else
      FN.row_text(pdl, "play sound, then listen: finds meters", BLUE)
    end
    r.ImGui_SetNextItemWidth(ctx, -1)
    local _, f = r.ImGui_InputTextWithHint(ctx, "##search", "Search", params_ui.filter); params_ui.filter = f
    local ov = FN.ov_load(FN.plugin_key(track, d.fx, d.full))
    local mtr = {}
    for _, m in ipairs(d.meters or {}) do mtr[m.p] = m end
    if r.ImGui_BeginChild(ctx, "plist", 0, u(200)) then
      local cdl = r.ImGui_GetWindowDrawList(ctx)

      local rows, slot = {}, {}
      for i = 1, d.chosen do rows[#rows + 1] = d.order[i].p; slot[d.order[i].p] = i end
      for p = 0, r.TrackFX_GetNumParams(track, d.fx) - 1 do if not slot[p] then rows[#rows + 1] = p end end
      for _, p in ipairs(rows) do
        local _, pn = r.TrackFX_GetParamName(track, d.fx, p, "")
        if f == "" or pn:lower():find(f:lower(), 1, true) then
          local e = ov[p] and ov[p].name == FN.ov_name(pn) and ov[p].s or nil
          r.ImGui_PushID(ctx, p)

          if d.by_p[p] then
            if pill(cdl, "knob", slot[p] and ("knob " .. slot[p]) or "knob", u(40), slot[p] ~= nil, BLUE) then
              local list = {}
              for i = 1, d.chosen do if d.order[i].p ~= p then list[#list + 1] = d.order[i] end end
              if not slot[p] then list[#list + 1] = d.by_p[p] end
              kn_save(d.kn_key, list); state.sig = ""
            end
          else
            local x, y = r.ImGui_GetCursorScreenPos(ctx)
            r.ImGui_DrawList_AddRect(cdl, x, y, x + u(40), y + u(14), col(PALE), u(4), 0, LNp)
            r.ImGui_Dummy(ctx, u(40), u(14))
          end
          r.ImGui_SameLine(ctx, 0, u(6))
          for i, o in ipairs({ { nil, "auto" }, { "m", "meter" }, { "c", "control" } }) do
            if i > 1 then r.ImGui_SameLine(ctx, 0, u(2)) end
            if pill(cdl, o[2], o[2], u(i == 3 and 40 or 32), e == o[1], INK) and e ~= o[1] then set_override(track, d.fx, p, o[1]) end
          end
          r.ImGui_SameLine(ctx, 0, u(6))

          local x, y = r.ImGui_GetCursorScreenPos(ctx)
          if c and c[p] then r.ImGui_DrawList_AddCircleFilled(cdl, x + u(2.5), y + u(7), u(2.5), col(ORANGE), 0) end
          r.ImGui_Dummy(ctx, u(8), u(14)); r.ImGui_SameLine(ctx, 0, 0)
          local _, v = r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")
          if slot[p] then
            local x, y = r.ImGui_GetCursorScreenPos(ctx)
            local tw = r.ImGui_CalcTextSize(ctx, pn)
            r.ImGui_InvisibleButton(ctx, "name", math.max(tw, 1), u(14))
            local _, th = r.ImGui_CalcTextSize(ctx, pn)
            r.ImGui_DrawList_AddText(cdl, x, y + (u(14) - th) // 2, col(INK), pn)
            if r.ImGui_BeginDragDropSource(ctx) then
              r.ImGui_SetDragDropPayload(ctx, "knob", tostring(slot[p])); r.ImGui_Text(ctx, pn); r.ImGui_EndDragDropSource(ctx)
            end
            if r.ImGui_BeginDragDropTarget(ctx) then
              local ok, from = r.ImGui_AcceptDragDropPayload(ctx, "knob")
              if ok then
                local a_, b_ = tonumber(from), slot[p]
                local k = table.remove(d.order, a_); table.insert(d.order, b_, k)
                save_order(d, d.chosen)
              end
              r.ImGui_EndDragDropTarget(ctx)
            end
          else
            FN.row_text(cdl, pn, INK)
          end
          if mtr[p] then r.ImGui_SameLine(ctx, 0, u(4)); FN.row_text(cdl, "meter", BLUE) end

          r.ImGui_SameLine(ctx, 0, 0)
          local vw = r.ImGui_CalcTextSize(ctx, v)
          local cx = r.ImGui_GetCursorPosX(ctx)
          local right = r.ImGui_GetContentRegionAvail(ctx)
          r.ImGui_SetCursorPosX(ctx, cx + math.max(u(4), right - vw))
          FN.row_text(cdl, v, INK)
          r.ImGui_PopID(ctx)
        end
      end
      r.ImGui_EndChild(ctx)
    end
  end
  r.ImGui_PopFont(ctx)
  r.ImGui_EndPopup(ctx)
  popup_style(false)
end








local macros = {}
FN.macros = macros
for i = 1, 16 do macros[i] = { p = (i - 1) % 8, name = "Macro " .. i } end



function state.n_macros(track)
  if not track then return 8 end
  local ok, v = r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_m16", "", false)
  return ok and v == "1" and 16 or 8
end
function state.set_n_macros(track, n)
  r.Undo_BeginBlock2(0)
  r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_m16", n == 16 and "1" or "", true)
  r.Undo_EndBlock2(0, "Tobo FX Rack: " .. n .. " macros", -1)
end
function state.macro_w(track) return state.n_macros(track) == 16 and PW + 4 * CW or PW end
function state.macro_fx(i) if i > 8 then return state.mod2 end return state.mod end
function state.msrc(i) return i <= 8 and i - 1 or 16 + i - 9 end


local HANDLE = { fill = WHITE, ring = INK, plus = INK }
local link_drag = nil
local link_ui = { open = nil }
function FN.add_tracker(track)
  if not FN.install_fx("tobo_rack_tracker.jsfx") then return -1 end
  r.Undo_BeginBlock2(0)
  local f = r.TrackFX_AddByName(track, "JS:fx_rack_dock/tobo_rack_tracker.jsfx", false, -1000)
  if f >= 0 then r.TrackFX_Show(track, f, 2) end
  r.Undo_EndBlock2(0, "Tobo FX Rack: add tracker", -1)
  state.sig = ""
  return f
end
function FN.src_name(track, src)
  if not src or not src.fx or src.fx < 0 then return "?" end
  if state.xl.is_recv(track, src.fx) then return state.xl.src_name(track, src.fx, src.p) end
  if src.fx == state.mod2 then return "Macro " .. (src.p + 9) end
  if (src.p == 16 or src.p == 17) and select(2, r.TrackFX_GetFXName(track, src.fx, "")):find("Tobo Tracker", 1, true) then return "Tracker M" .. (src.p - 15) end
  if src.fx == state.mod then
    if src.p < 8 then return "Macro " .. (src.p + 1) end
    if src.p < 12 then return "Mod " .. (src.p - 7) end
  end
  local _, n = r.TrackFX_GetFXName(track, src.fx, ""); return (n:gsub("^%w+: ", "")) .. " p" .. src.p
end


function FN.map_to_top(track, fx, p)
  for _ = 1, 8 do
    local par = tonumber(FN.cfg(track, fx, "parent_container") or "")
    if not par then return fx, p end
    local idx
    for i = 0, (tonumber(FN.cfg(track, par, "container_count") or "0") or 0) - 1 do
      if tonumber(FN.cfg(track, par, "container_item." .. i) or "") == fx then idx = i end
    end
    if not idx then return nil end
    local q = tonumber(FN.cfg(track, par, ("container_map.get.%d.%d"):format(idx, p)) or "")
    q = q or tonumber(FN.cfg(track, par, ("container_map.add.%d.%d"):format(idx, p)) or "")
    if not q then return nil end
    fx, p = par, q
  end
end



function FN.link_top(track, fx, p)
  local _, nm = r.TrackFX_GetFXName(track, fx, "")
  if not nm:find("Saike SEQS", 1, true) then return function() return 1 end end
  local _, lo, hi = r.TrackFX_GetParam(track, fx, p)
  if lo ~= -48 or hi ~= 48 then return function() return 1 end end
  return function(base) return base < 0.499 and 0.5 or math.min(1, base + 6 / 96) end
end
local function link_param(track, src, tfx, p, label)
  if not tfx or not p then return false end
  local ok, err = FN.install_fx("tobo_rack_mod.jsfx")
  if not ok then r.ShowConsoleMsg("Tobo FX Rack: " .. err .. "\n"); return false end
  r.Undo_BeginBlock2(0); r.PreventUIRefresh(1)
  local top = FN.link_top(track, tfx, p)

  local own = tfx == state.mod or tfx == state.mod2
  if own and tfx == state.mod and not state.mod_up(track, tfx) then r.PreventUIRefresh(-1); r.Undo_EndBlock2(0, "Tobo FX Rack: link (failed)", -1); return false end
  if own and state.LK.circle(track, src >= 24 and -1 or src >= 16 and (state.mod2 or -2) or state.mod or -2, src >= 16 and src < 24 and src - 16 or src, tfx, p) then
    r.PreventUIRefresh(-1); r.Undo_EndBlock2(0, "Tobo FX Rack: link (failed)", -1); state.LK.refuse(); return false
  end
  if tfx == state.mod and p >= 250 and p < 254 then p = state.LK.depth_out(track, tfx, p - 250) end
  if own then top = state.LK.top(track, tfx, p) end
  if tfx == state.mod and p >= 17 and p < 145 and (p - 17) % 32 == 4 then
    local k = (p - 17) // 32; local t = state.LK.tget(track, tfx, k); if t.marks < 2 then t.marks = t.marks + 2; state.LK.tset(track, tfx, k, t) end
  end
  local tf, tp = FN.map_to_top(track, tfx, p)


  local modfx
  if src >= 24 then
    for _, x in ipairs(state.devs) do if x.guid == state.trk_src then modfx = x.fx end end
    if not modfx or modfx == tf then tf = nil end
  elseif src >= 16 then modfx = state.mod2 else modfx = state.mod end
  if tf and not modfx and src >= 16 then

    if FN.install_fx("tobo_rack_macros2.jsfx") then
      local pos = state.mod and state.mod + 1 or 0
      modfx = r.TrackFX_AddByName(track, "JS:fx_rack_dock/tobo_rack_macros2.jsfx", false, -1000 - pos)
      if modfx >= 0 then
        r.TrackFX_Show(track, modfx, 2); state.mod2 = modfx
        if tf < 0x1000000 and tf >= modfx then tf = tf + 1 end
      end
    end
  elseif tf and not modfx then
    modfx = r.TrackFX_AddByName(track, MOD_NAME, false, -1000)
    if modfx >= 0 then r.TrackFX_Show(track, modfx, 2); tf = tf + 1 end
  end
  if not tf or not modfx or modfx < 0 then
    r.PreventUIRefresh(-1); r.Undo_EndBlock2(0, "Tobo FX Rack: link (failed)", -1); return false
  end
  local pre = "param." .. tp .. "."
  local was = FN.cfg(track, tf, pre .. "mod.active") == "1" and base_get(track, tf, tp) or nil
  local base = was or r.TrackFX_GetParamNormalized(track, tf, tp)
  if FN.cfg(track, tf, pre .. "plink.active") == "1" then state.LK.forget(track, tf, tp) end
  if not was then state.base_raw(track, tf, tp, base) end

  for k, v in pairs({ ["plink.active"] = 1, ["plink.effect"] = modfx, ["plink.param"] = src >= 24 and src - 8 or src >= 16 and src - 16 or src, ["plink.scale"] = top(base) - base,
      ["plink.offset"] = 0, ["mod.active"] = 1 }) do
    r.TrackFX_SetNamedConfigParm(track, tf, pre .. k, tostring(v))
  end
  if was then base_set(track, tf, tp, base) end
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock2(0, ("Tobo FX Rack: %s -> %s"):format(src >= 24 and ("Tracker M" .. (src - 23)) or src < 8 and ("Macro " .. (src + 1)) or src >= 16 and ("Macro " .. (src - 7)) or ("Mod " .. (src - 7)), label or "?"), -1)
  state.sig = ""
  return true, tf, tp
end



function FN.knob_link(track, d, k, cx, cy)
  if not k.p then return end

  local own = d.fx == state.mod or d.fx == state.mod2
  if own and not state.LK.takes(d.fx, k.p) then return end
  if TEST then state.knob_at = state.knob_at or {}; state.knob_at[d.fx .. ":" .. k.p] = { cx, cy } end
  if link_drag and hit_circle(cx, cy, k.hr and k.hr + 1 or 16) then
    link_drag.target = { d = { fx = d.fx, name = d.name or "" }, k = { p = k.p, name = k.name or "" } }
    r.ImGui_DrawList_AddCircle(dl, ox + u(cx), oy + u(cy), u(k.hr and k.hr + 1 or 16), col(INK), 0, 2 * LNp)
  end

  if mouse.rpressed and not drag and not link_drag and hit_circle(cx, cy, k.hr or 15) and not (own and k.p < 8) then
    mouse.rpressed = false
    FN.link_menu(track, d.fx, k.p, own and state.LK.own_name(track, d.fx, k.p) or k.name)
  end
end
function FN.link_menu(track, fx, p, name)
  local t = { p = p }
  mod_of(track, fx, t)
  if t.src then link_ui.open = { guid = r.TrackFX_GetFXGUID(track, fx), p = p, name = name }
  else state.LK.with_open(track, fx, p, name) end
end
local function make_link(track, src, d, kn) return link_param(track, src, d.fx, kn.p, d.name .. ": " .. kn.name) end


local learn = nil
function FN.touched()
  local ok, ti, _, _, fxi, pi = r.GetTouchedOrFocusedFX(0)
  if not ok then return nil end
  return ti, fxi, pi, ti .. ":" .. fxi .. ":" .. pi
end
function FN.learn_frame(track)
  if not learn or not learn.src then return end
  local ti, fxi, pi, sig = FN.touched()
  if not sig or sig == learn.sig then return end
  learn.sig = sig
  if ti ~= r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") - 1 then


    local ok, ti2, ii, _, fx2, p2 = r.GetTouchedOrFocusedFX(0)
    if not ok or ti2 < 0 or ii >= 0 or (fx2 >= 0x1000000 and fx2 < 0x2000000) then return end
    local tt = r.GetTrack(0, ti2)
    if not tt or FN.is_mod_fx(tt, fx2) or state.LK.is_cv(tt, fx2) or is_level_fx(tt, fx2) or state.xl.is_recv(tt, fx2) or state.xl.is_send(tt, fx2) then return end
    local _, fn = r.TrackFX_GetFXName(tt, fx2, ""); local _, pn = r.TrackFX_GetParamName(tt, fx2, p2, "")

    if learn.src >= 16 then state.xl.msg = { t = r.time_precise(), text = learn.src >= 24 and "Tracker M: this track only" or "Macro 9-16: this track only" }; learn = nil; return end
    local carrier = r.GetExtState(EXT, "xcarrier") == "send" and "send" or "memory"
    if state.xl.link(track, learn.src, tt, fx2, p2, carrier, fn:gsub("^%w+: ", "") .. ": " .. pn) then learn = nil end
    return
  end
  if FN.is_mod_fx(track, fxi) or state.is_m2(track, fxi) or state.LK.is_cv(track, fxi) or is_level_fx(track, fxi) or state.is_note(track, fxi) then return end
  local _, fn = r.TrackFX_GetFXName(track, fxi, ""); local _, pn = r.TrackFX_GetParamName(track, fxi, pi, "")
  if link_param(track, learn.src, fxi, pi, fn:gsub("^%w+: ", "") .. ": " .. pn) then learn = nil end
end
local function set_range(track, s, lo, hi)

  local _, bi, off = state.LK.get(track, s.hf, s.hp)
  base_set(track, s.hf, s.hp, bi and (lo + hi) / 2 or lo)
  state.LK.put(track, s.hf, s.hp, hi - lo, bi, off)
end


function FN.rmt_key(track, fx, p) return "P_EXT:tobo_rmt_" .. r.TrackFX_GetFXGUID(track, fx):gsub("[^%w]", "") .. "_" .. p end
function state.remote_get(track, fx, p)
  local ok, v = r.GetSetMediaTrackInfo_String(track, FN.rmt_key(track, fx, p), "", false)
  return ok and v == "1"
end



function state.link_mode(track, s, mode, name)
  local b = base_get(track, s.hf, s.hp) or r.TrackFX_GetParamNormalized(track, s.hf, s.hp)
  local sc, was_bi, off = state.LK.get(track, s.hf, s.hp)
  r.Undo_BeginBlock2(0)
  if mode == "bi" then
    if not was_bi then
      base_set(track, s.hf, s.hp, b + sc / 2)
      state.LK.put(track, s.hf, s.hp, sc, true, off)
    end
  else
    if was_bi then base_set(track, s.hf, s.hp, b - sc / 2) end
    state.LK.put(track, s.hf, s.hp, sc, false, off)
  end
  r.GetSetMediaTrackInfo_String(track, FN.rmt_key(track, s.hf, s.hp), mode == "remote" and "1" or "", true)
  r.Undo_EndBlock2(0, "Tobo FX Rack: " .. (name or "") .. ": " .. ({ mod = "Mod", bi = "Mod +-", remote = "Remote" })[mode], -1)
end
local function unlink(track, s, label)
  local pre = "param." .. s.hp .. "."
  r.Undo_BeginBlock2(0)
  local base = base_get(track, s.hf, s.hp) or r.TrackFX_GetParamNormalized(track, s.hf, s.hp)
  local braw = tonumber(FN.cfg(track, s.hf, pre .. "mod.baseline"))
  state.LK.forget(track, s.hf, s.hp)
  r.TrackFX_SetNamedConfigParm(track, s.hf, pre .. "plink.active", "0")
  r.GetSetMediaTrackInfo_String(track, FN.rmt_key(track, s.hf, s.hp), "", true)


  if FN.cfg(track, s.hf, pre .. "lfo.active") ~= "1" and FN.cfg(track, s.hf, pre .. "acs.active") ~= "1" then
    r.TrackFX_SetNamedConfigParm(track, s.hf, pre .. "mod.active", "0")
    if braw then r.TrackFX_SetParam(track, s.hf, s.hp, braw) else r.TrackFX_SetParamNormalized(track, s.hf, s.hp, base) end
  end
  if state.xl.is_recv(track, s.fx or -1) then state.xl.cleanup(track) end
  r.Undo_EndBlock2(0, "Tobo FX Rack: unlink " .. (label or ""), -1)
  state.sig = ""
end

state.xl = dofile(SCRIPT_DIR .. "xlink.lua")({ is_mod_fx = FN.is_mod_fx, install_fx = FN.install_fx, MOD_NAME = MOD_NAME,
  map_to_top = FN.map_to_top, cfg = FN.cfg, target = function(...) return state.LK.target_name(...) end, base_get = base_get, base_set = base_set, state = state, unlink = unlink })
function FN.macro_panel(track, x0)
  local W, nm = state.macro_w(track), state.n_macros(track)
  box(x0, M, W, PH, WHITE); header(x0, W, INK)
  text(x0 + 9, "MACRO", 1, WHITE, M + 8.5 - 1.5)
  state.V.header_button(track, x0 + W - 8 - 30, M + 2, 30, 12)
  state.V.rand_button(track, x0 + W - 8 - 30 - 4 - 34, M + 2, 34, 12)
  state.FD.fold_button(x0 + W - 8 - 30 - 4 - 34 - 4 - 32, M + 2, 32, 12)

  local bx = x0 + W - 8 - 30 - 4 - 34 - 4 - 32 - 4 - 24
  box(bx, M + 2, 24, 12, nm == 16 and ONC or WHITE); label_box(bx, M + 2, 24, 12, "16", 3, INK)
  if mouse.pressed and not drag and hit_rect(bx, M + 2, 24, 12) then state.set_n_macros(track, nm == 16 and 8 or 16); mouse.pressed = false end
  local uni = FN.uni
  if uni then FN.view_cell(x0 + 8, M + 22, W - 16, 128) end
  for i = 1, nm do
    local k = macros[i]
    local dm = { fx = state.macro_fx(i), name = "Macro", guid = "macros" }
    local cx = x0 + (uni and 4 or 8) + CW / 2 + ((i - 1) % 4 + (i > 8 and 4 or 0)) * CW
    local cy = M + (uni and 52.5 or 49) + (((i - 1) % 8) // 4) * (uni and 51.5 or 56)
    local v, live = 0, nil
    if dm.fx then v, live = knob_control(track, dm, k, cx, cy) end

    state.macro_pos = state.macro_pos or {}; state.macro_pos[i] = { cx, cy }
    if dm.fx and mouse.over and not drag and not link_drag and hit_circle(cx, cy, 20) then state.hsrc = { fx = dm.fx, p = i <= 8 and i - 1 or i - 9 } end
    if uni then text(cx, k.name:match("^Macro %d+$") and k.name:upper() or k.name, 3, INK, cy - 22, "c")
    else text(cx, k.name, 1, INK, cy - 22 - 1.25, "c") end
    knob(cx, cy, v, WHITE, live, live and k.rng or nil)
    text(cx, ("%d%%"):format(math.floor(v * 100 + 0.5)), 3, INK, cy + 18.5 - 0.5, "c")

    local xv, xr = state.V.excluded(track, "v", i), state.V.excluded(track, "r", i)
    if xv or xr then text(cx - 19, (xv and "V" or "") .. (xr and "R" or ""), 3, INK, cy + 12, "c") end
    if mouse.rpressed and not drag and hit_circle(cx, cy, 15) then state.V.macro_menu_open(i); mouse.rpressed = false end




    local hx, hy = cx + 19, cy + 12
    local PX, PY = math.floor(ox + u(hx)), math.floor(oy + u(hy))
    local HR = u(4.5)
    local arm = math.max(1, math.floor(HR * 0.5))
    local hs = HANDLE
    r.ImGui_DrawList_AddCircleFilled(dl, PX + 0.5, PY + 0.5, HR, col(hs.ring or hs.fill), 0)
    if hs.ring then r.ImGui_DrawList_AddCircleFilled(dl, PX + 0.5, PY + 0.5, HR - LNp, col(hs.fill), 0) end
    r.ImGui_DrawList_AddRectFilled(dl, PX - arm, PY, PX + arm + 1, PY + 1, col(hs.plus))
    r.ImGui_DrawList_AddRectFilled(dl, PX, PY - arm, PX + 1, PY + arm + 1, col(hs.plus))
    k.handle_px = { PX, PY }
    if learn and learn.src == state.msrc(i) then
      r.ImGui_DrawList_AddCircleFilled(dl, PX + 0.5, PY + 0.5, HR, col(BLUE), 0)
      r.ImGui_DrawList_AddRectFilled(dl, PX - arm, PY, PX + arm + 1, PY + 1, col(WHITE))
      r.ImGui_DrawList_AddRectFilled(dl, PX, PY - arm, PX + 1, PY + arm + 1, col(WHITE))
    end
    if mouse.pressed and not drag and not reorder and not link_drag and hit_circle(hx, hy, 6) then
      if learn then
        learn.src = state.msrc(i); learn.sig = select(4, FN.touched())
      else link_drag = { src = state.msrc(i), hx = hx, hy = hy } end
      mouse.pressed = false
    end
  end

  local lx, ly = x0 + (uni and 14 or 8), M + PH - (uni and 27 or 22)
  box(lx, ly, 64, 14, learn and ONC or WHITE)
  text(lx + 32, "Learn", 3, INK, ly + 6, "c")
  if mouse.pressed and not drag and hit_rect(lx, ly, 64, 14) then learn = not learn and {} or nil; mouse.pressed = false end

  local xm = state.xl.msg and r.time_precise() - state.xl.msg.t < 6 and state.xl.msg.text
  text(lx + 72, xm or (learn and (learn.src and "touch a parameter in REAPER" or "now click a +") or "drag a + onto a knob"),
    3, INK, ly + 6)
end



local SHAPES = { "Sine", "Tri", "Saw", "Square", "Random" }
local function mp(k, f) return 17 + 32 * k + f end
local function ensure_mod(track)
  if state.mod then return state.mod end
  if not FN.install_fx("tobo_rack_mod.jsfx") then return nil end
  local fx = r.TrackFX_AddByName(track, MOD_NAME, false, -1000)
  if fx < 0 then return nil end
  r.TrackFX_Show(track, fx, 2)
  state.mod, state.sig = fx, ""
  return fx
end
local function mod_set(track, k, f, v, label)
  r.Undo_BeginBlock2(0)
  local fx = ensure_mod(track)
  if fx then r.TrackFX_SetParam(track, fx, mp(k, f), v) end
  r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d %s"):format(k + 1, label), -1)
end
local function beats_label(b)
  local names = { [4] = "1 bar", [2] = "1/2", [1] = "1/4", [0.5] = "1/8", [0.25] = "1/16", [0.125] = "1/32", [8] = "2 bars", [16] = "4 bars" }
  for v, n in pairs({ [1 / 6] = "1/16T", [1 / 3] = "1/8T", [2 / 3] = "1/4T", [4 / 3] = "1/2T" }) do if math.abs(b - v) < 0.0005 then return n end end
  return names[b] or ("%.2f b"):format(b)
end

function FN.link_handle(track, hx, hy, src, own)
  local PX, PY = math.floor(ox + u(hx)), math.floor(oy + u(hy))
  local HR = u(4.5)
  local arm = math.max(1, math.floor(HR * 0.5))
  local waiting = learn and learn.src == src
  r.ImGui_DrawList_AddCircleFilled(dl, PX + 0.5, PY + 0.5, HR, col(waiting and BLUE or HANDLE.ring), 0)
  if not waiting then r.ImGui_DrawList_AddCircleFilled(dl, PX + 0.5, PY + 0.5, HR - LNp, col(HANDLE.fill), 0) end
  local pc = waiting and WHITE or HANDLE.plus
  r.ImGui_DrawList_AddRectFilled(dl, PX - arm, PY, PX + arm + 1, PY + 1, col(pc))
  r.ImGui_DrawList_AddRectFilled(dl, PX, PY - arm, PX + 1, PY + arm + 1, col(pc))
  if mouse.pressed and not drag and not reorder and not link_drag and hit_circle(hx, hy, 6) then
    if own then state.trk_src = own end
    if learn then learn.src = src; learn.sig = select(4, FN.touched())
    else link_drag = { src = src, hx = hx, hy = hy } end
    mouse.pressed = false
  end
  return PX, PY
end




local mod_sel = 0

local BEATS = { 0.125, 1 / 6, 0.25, 1 / 3, 0.5, 2 / 3, 1, 4 / 3, 2, 4, 8, 16 }
function FN.hz_of(pos) return 0.01 * 2000 ^ pos end
function FN.pos_of_hz(hz) return math.log(math.max(0.01, hz) / 0.01) / math.log(2000) end


function FN.knob_linked(cx, cy, v, live, rng) knob(cx, cy, v, WHITE, live, live and rng or nil) end
function FN.pale_box(x, y, w, h)
  FN.rrect(u(x), u(y), u(x + w) - u(x), u(y + h) - u(y), u(4), PALE)
  FN.rrect(u(x) + LNp, u(y) + LNp, u(x + w) - u(x) - 2 * LNp, u(y + h) - u(y) - 2 * LNp, u(4) - LNp, WHITE)
end

local function choice_row(x, y, w, h, labels, sel, usable)
  local n, gp = #labels, u(2)
  local L0, T = u(x), u(x + w) - u(x)
  local bw = (T - (n - 1) * gp) // n
  local start = L0 + (T - n * bw - (n - 1) * gp) // 2
  local hit
  for i, s_ in ipairs(labels) do
    local bx, bwu = (start + (i - 1) * (bw + gp)) / Z, bw / Z
    if usable[i] then
      local uni = FN.uni
      box(bx, y, bwu, h, i == sel and (uni and ONC or INK) or WHITE)
      label_box(bx, y, bwu, h, s_, 3, i == sel and not uni and WHITE or INK)
      if mouse.pressed and not drag and hit_rect(bx, y, bwu, h) then hit = i; mouse.pressed = false end
    else
      FN.pale_box(bx, y, bwu, h)
      label_box(bx, y, bwu, h, s_, 3, PALE)
    end
  end
  return hit
end




local function mod_knob(track, mfx, p, cx, cy, pos, to, name, lk, top)
  local mine = drag and drag.own and drag.fx == mfx and drag.p == p and drag.name == name
  local mh, k2, live, rng
  if lk then
    state.mk = state.mk or {}
    k2 = state.mk[p] or { p = p, name = (name:gsub("^.*: ", "")) }; state.mk[p] = k2
    FN.knob_link(track, { fx = mfx, name = "MOD" }, k2, cx, cy)
    mh = mine and drag.mh or mod_of(track, mfx, k2)
    if mh then
      pos = lk(get_user(track, mfx, p, mh))
      if not k2.off then live = lk(r.TrackFX_GetParamNormalized(track, mfx, p)); rng = k2.rng and { lk(k2.rng[1]), lk(k2.rng[2]) } end
    end
    local hs = state.hsrc
    if hs and k2.src and k2.src.fx == hs.fx and k2.src.p == hs.p then r.ImGui_DrawList_AddCircleFilled(dl, ox + u(cx), oy + u(cy), u(16), col(0xffd7b9), 0) end
  end
  local function now_() local v = r.TrackFX_GetParamNormalized(track, mfx, p); return top and math.floor(v * top + 0.5) / top or v end
  if mouse.pressed and not drag and hit_circle(cx, cy, 15) and not (mh and mh.remote) then
    drag = { fx = mfx, p = p, v0 = pos, v = now_(), y0 = mouse.y, shift = mouse.shift,
      mh = mh or nil, name = name, pos = pos, own = true }
    if mh then drag.v = get_user(track, mfx, p, mh) end
    mouse.pressed = false
  end

  if drag and drag.own and drag.fx == mfx and drag.p == p and drag.name == name then
    if mouse.shift ~= drag.shift then drag.v0, drag.y0, drag.shift = drag.pos, mouse.y, mouse.shift end
    local np = drag.v0 + (drag.y0 - mouse.y) / Z / (drag.shift and 900 or 150)
    if np < 0 or np > 1 then np = math.max(0, math.min(1, np)); drag.v0, drag.y0 = np, mouse.y end
    local nv, shown = to(np)
    drag.pos = shown or np
    if math.abs(nv - drag.v) > (top and 0.5 / top or 1e-7) then
      drag.moved = true; drag.v = nv
      if drag.mh then set_user(track, mfx, p, drag.mh, nv) else r.TrackFX_SetParamNormalized(track, mfx, p, nv) end
    end
    pos = drag.pos
  end
  knob(cx, cy, pos, WHITE, live, rng)
end




function state.xget(track, mfx, k)
  local t = state.LK.tget(track, mfx, k)
  local v = t.lo
  local d = math.floor(v % 101)
  if t.marks % 2 == 1 then d = math.floor(r.TrackFX_GetParam(track, mfx, mp(k, 13)) * 100 + 0.5) end
  return d, math.floor((v // 101) % 101), math.floor(math.min(100, v // 10201)), t
end
function state.xknob(track, mfx, k, which, cx, cy, name)
  local d, dl, mx, t = state.xget(track, mfx, k)
  local cur = which == "depth" and d or which == "delay" and dl or mx
  if which == "depth" and t.marks % 2 == 1 then
    state.mk = state.mk or {}
    local key = "depth" .. k
    state.mk[key] = state.mk[key] or { p = mp(k, 13), name = "Depth" }
    local v, live, rng = knob_control(track, { fx = mfx, name = name }, state.mk[key], cx, cy)
    knob(cx, cy, v, WHITE, live, live and rng or nil)
    return cur
  end
  if which == "depth" then FN.knob_link(track, { fx = mfx, name = "MOD" }, { p = 250 + k, name = "Depth" }, cx, cy) end
  mod_knob(track, mfx, 250 + k, cx, cy, cur / 100, function(pos)
    local n = math.floor(pos * 100 + 0.5)
    local a, b, c = math.floor(t.lo % 101), dl, mx
    if which == "depth" then a = n elseif which == "delay" then b = n else c = n end
    local q = {}; for x, y in pairs(t) do q[x] = y end
    q.lo = a + 101 * b + 10201 * c
    return state.LK.tpack(q) / state.LK.PTOP, n / 100
  end, name .. ": " .. which, nil, state.LK.PTOP)
  return cur
end

function state.tknob(track, mfx, k, which, cx, cy, name)
  local t = state.LK.tget(track, mfx, k)
  local n0, n1 = which == "sw" and -50 or 0, which == "sw" and 50 or 47
  mod_knob(track, mfx, 250 + k, cx, cy, (t[which] - n0) / (n1 - n0), function(pos)
    local n = math.floor(n0 + pos * (n1 - n0) + 0.5)
    local q = {}; for x, y in pairs(t) do q[x] = y end
    q[which] = n
    return state.LK.tpack(q) / state.LK.PTOP, (n - n0) / (n1 - n0)
  end, name .. ": " .. ({ sw = "Swing", dl = "Delay", fd = "Fade-in" })[which], nil, state.LK.PTOP)
  if which == "sw" then return t.sw == 0 and "0 %" or ("%+d %%"):format(math.floor(t.sw * 2)) end
  return state.LK.ms_text(t[which])
end


local mv = { q = { {}, {}, {}, {} }, now = { {}, {}, {}, {} }, lead = 0 }



function mv.wheel()
  if TEST and TEST.mouse then local m = TEST.mouse(); local w = m.wheel or 0; m.wheel = 0; return m.shift and 0 or w end
  if r.ImGui_GetKeyMods(ctx) & r.ImGui_Mod_Shift() ~= 0 then return 0 end
  return r.ImGui_IsWindowHovered(ctx, r.ImGui_HoveredFlags_ChildWindows()) and r.ImGui_GetMouseWheel(ctx) or 0
end



function mv.group_scroll(gr, dt, busy)
  local g = mv.gpos
  mv.gtgt = mv.gtgt or {}
  local tgt = math.min(mv.gtgt[gr.key] or 0, gr.nrows - 1)
  local pos = g[gr.key] or 0
  local over = mouse.x >= u(gr.x - GAP - 5) and mouse.x < u(gr.x + gr.colw) and mouse.y >= u(M) and mouse.y < u(M + PH)
  if over and not busy then
    local shown = gr.members[math.floor(pos + 0.5) + 1]
    local on_graph = shown and not shown.frame_w and EQG.on(shown) and hit_rect(shown.x + 8, M + 22, 240, 126)

    if not on_graph and not mv.wheel_used then
      local w = mv.wheel()
      if w ~= 0 then tgt = math.max(0, math.min(gr.nrows - 1, tgt - (w > 0 and 1 or -1))); mv.wheel_used = true end
    end
  end

  local X = gr.x - 6
  local step = math.min(10, (PH - 40) / math.max(1, gr.nrows - 1))
  local y0 = M + PH / 2 - step * (gr.nrows - 1) / 2
  for i = 0, gr.nrows - 1 do
    local cy = y0 + i * step
    if i == tgt then
      r.ImGui_DrawList_AddCircleFilled(dl, ox + u(X), oy + u(cy), u(2.2), col(INK))
    else
      r.ImGui_DrawList_AddCircle(dl, ox + u(X), oy + u(cy), u(2), col(INK), 0, LNp)
    end
    if not busy and mouse.pressed and hit_rect(X - 4, cy - step / 2, 8, step) then tgt = i; mouse.pressed = false end
  end
  if gr.xsel then mv.xf_bar(gr, busy, y0, step) end
  if gr.xsel and state.ZN.open[gr.key] then state.ZN.panel(state.track, gr, gr.x - 17 - state.ZN.width(gr.key, gr.nrows), busy) end

  local gl = gr.x - 5 - (gr.xsel and 12 or 0) - GAP
  if not busy and mouse.rpressed and hit_rect(gl + 1, M, gr.x - gl - 1, PH) then
    mv.xf_menu = { head = gr.members[1].guid, sel = gr.xsel, members = gr.members }; mouse.rpressed = false
  end
  pos = pos + (tgt - pos) * math.min(1, dt * 14)
  if math.abs(tgt - pos) < 0.002 then pos = tgt end
  g[gr.key], mv.gtgt[gr.key] = pos, tgt
end








mv.xfk = {}
mv.XF_R, mv.XF_SNAP, mv.XF_DOT = 2.5, 2, 1.75
function mv.xf_bar(gr, busy, y0, step)
  local track, fx = state.track, gr.xsel
  local top, len = y0 - step / 2, step * gr.nrows
  local bx = gr.x - 15
  local k = mv.xfk[fx] or { p = 0, name = "Select" }; mv.xfk[fx] = k
  local mh = (drag and drag.fx == fx and drag.p == 0) and drag.mh or mod_of(track, fx, k)
  local v = get_user(track, fx, 0, mh)
  local now = r.TrackFX_GetParamNormalized(track, fx, 0)

  box(bx - 3.5, top - mv.XF_R - 1, 7, len + 2 * mv.XF_R + 2, BLUE)
  local Y = math.floor(oy + u(top + len * now) + 0.5)
  local CX = math.floor(ox + u(bx) + 0.5)
  r.ImGui_DrawList_AddCircleFilled(dl, CX, Y, u(mv.XF_DOT), col(WHITE))
  local miss = 0
  for _, d in ipairs(gr.members) do if not d.has_gain then miss = miss + 1 end end
  if miss > 0 then text(bx, "!", 1, ORANGE, top - 6, "C") end
  if link_drag and hit_rect(bx - 4.5, top - mv.XF_R, 9, len + 2 * mv.XF_R) then
    link_drag.target = { d = { fx = fx, name = "Crossfade", guid = "xsel" .. fx }, k = k }
    r.ImGui_DrawList_AddRect(dl, ox + u(bx - 5.5), oy + u(top - 1), ox + u(bx + 5.5), oy + u(top + len + 1), col(INK), u(2), 0, 2 * LNp)
  end
  if not busy and mouse.pressed and hit_rect(bx - 4.5, top - mv.XF_R - 1, 9, len + 2 * mv.XF_R + 2) then



    local grid = {}
    local per = r.TrackFX_GetParam(track, fx, 3) >= 0.5
    for i, d in ipairs(gr.members) do
      local ga = per and d.gain
      if ga then
        local function P(j) return (r.TrackFX_GetParam(track, ga, j)) end
        grid[i] = (P(1) + P(3) + P(2) - P(4)) / 2
      else grid[i] = (i - 0.5) / gr.nrows end
    end
    drag = { fx = fx, p = 0, v0 = v, v = v, y0 = mouse.y, mh = mh, name = "Crossfade: Select", grid = grid }
    mouse.pressed = false
  end
  if drag and drag.fx == fx and drag.p == 0 then
    local nv = math.max(0, math.min(1, (mouse.y - u(top)) / (u(top + len) - u(top))))
    if not mouse.shift then
      for _, gv in ipairs(drag.grid or {}) do
        if math.abs(nv - gv) * len <= mv.XF_SNAP then nv = gv; break end
      end
    end
    if math.abs(nv - v) > 1e-6 then drag.moved = true; set_user(track, fx, 0, mh, nv); drag.v = nv end
  end
end

function mv.xf_popup(track)
  local mn = mv.xf_menu
  if not mn then return end
  if not mn.shown then r.ImGui_OpenPopup(ctx, "xfmenu"); mn.shown = true end
  popup_style(true)
  if not r.ImGui_BeginPopup(ctx, "xfmenu") then popup_style(false); mv.xf_menu = nil; return end
  local pdl = r.ImGui_GetWindowDrawList(ctx)
  local w = u(150)
  local XF = state.XF
  if pill(pdl, "xfon", mn.sel and "Crossfade: on" or "Crossfade: off", w, mn.sel ~= nil, BLUE) then
    local ok_, why = (mn.sel and XF.disable or XF.enable)(track, mn.head)
    if not ok_ then mv.xf_msg = why end
    r.ImGui_CloseCurrentPopup(ctx)
  end
  if mn.sel then
    local s = mn.sel
    r.ImGui_Text(ctx, "Fade")
    local f = r.TrackFX_GetParam(track, s, 1)
    local changed, nv, ended = FN.bar_control(pdl, "xffade", f, w, ("%d%%"):format(math.floor(f * 100 + 0.5)))
    if changed then r.TrackFX_SetParam(track, s, 1, nv); XF.write_zones(track, mn.head) end
    if ended then
      r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, s, 1, r.TrackFX_GetParam(track, s, 1)); XF.write_zones(track, mn.head)
      r.Undo_EndBlock2(0, "Tobo FX Rack: crossfade fade", -1)
    end
    local function choice(id, label, slot, val)
      local on = math.abs(r.TrackFX_GetParam(track, s, slot) - val) < 0.5
      if pill(pdl, id, label, w, on, BLUE) and not on then
        r.Undo_BeginBlock2(0); r.TrackFX_SetParam(track, s, slot, val); XF.write_zones(track, mn.head)
        r.Undo_EndBlock2(0, "Tobo FX Rack: crossfade " .. label:lower(), -1)
      end
    end
    choice("xfeq", "Equal power", 2, 0); choice("xflin", "Linear", 2, 1)
    choice("xfze", "Equal zones", 3, 0); choice("xfzp", "Zones per branch", 3, 1)

    local per = r.TrackFX_GetParam(track, s, 3) >= 0.5
    if state.ZN.open[mn.head] and not per then state.ZN.open[mn.head] = nil end
    if per and mn.was_per == false then state.ZN.open[mn.head] = true end
    mn.was_per = per
    if per and pill(pdl, "xfzed", state.ZN.open[mn.head] and "Hide zones" or "Edit zones", w, state.ZN.open[mn.head] == true, BLUE) then
      state.ZN.open[mn.head] = not state.ZN.open[mn.head] or nil
    end
    local miss = 0
    for _, d in ipairs(mn.members) do if not d.has_gain then miss = miss + 1 end end
    if miss > 0 then
      r.ImGui_Text(ctx, ("%d branch%s without a gain"):format(miss, miss > 1 and "es" or ""))
      if pill(pdl, "xfre", "Apply again", w, false, BLUE) then
        XF.enable(track, mn.head); r.ImGui_CloseCurrentPopup(ctx)
      end
    end
  end
  r.ImGui_EndPopup(ctx)
  popup_style(false)
end


function mv.hbox(x, y, w, h, fill, flat)
  if not flat then box(x, y, w, h, fill); return end
  local T, B = FN.tb(y, h)
  if TEST and TEST.texts and TEST.texts.on then local t = TEST.texts.b; t[#t + 1] = { u(x), u(x + w), T, B } end
  FN.rrect(u(x), T, u(x + w) - u(x), B - T, u(4), fill == WHITE and 0xe2e8ee or fill)
end


function mv.cont_list(track, d, x0, W)
  local y, last = M + 16 + 8, M + PH - 10
  for k = 0, d.cont - 1 do
    local a = d.items[k + 1]
    if not a then break end
    if y + 22 > last and k < d.cont - 1 then text(x0 + 18, ("+%d more"):format(d.cont - k), 3, PALE, y); break end
    local _, nm = r.TrackFX_GetFXName(track, a, "")
    nm = nm:gsub("^%w+: ", ""):gsub(" %(.-%)$", "")
    local okp, pv = r.TrackFX_GetNamedConfigParm(track, a, "parallel")
    local par = okp and (tonumber(pv) or 0) > 0
    local c = r.TrackFX_GetEnabled(track, a) and INK or PALE
    if par then
      for _, dx in ipairs({ 11, 13.5 }) do
        local X = math.floor(ox + u(x0 + dx)) + 0.5
        r.ImGui_DrawList_AddLine(dl, X, oy + u(y + 1), X, oy + u(y + 9), col(c), LNp)
      end
    end
    text(x0 + 18, shorten(d, nm, W - 28, 3), 3, c, y)
    y = y + 11
  end
end
mv.HIST_N = 96
local mod_hist = { {}, {}, {}, {} }
function FN.hist_push(k, v)
  local h = mod_hist[k + 1]
  h[#h + 1] = v
  if #h > mv.HIST_N then table.remove(h, 1) end
end
local function hist_line(k, x, y, w, h, c, th, rad)
  local px_ = math.floor(u(3) + 0.5)
  local X0, X1 = ox + u(x) + px_ + 0.5, ox + u(x + w) - 1 - px_ + 0.5
  local Y0, Y1 = oy + u(y + h) - 1 - px_ + 0.5, oy + u(y) + px_ + 0.5
  local hs = mod_hist[k + 1]
  if #hs < 2 then return end
  local a = {}
  for i, v in ipairs(hs) do
    a[#a + 1] = X1 - (#hs - i) * (X1 - X0) / (mv.HIST_N - 1); a[#a + 1] = Y0 + v * (Y1 - Y0)
  end
  FN.curve(dl, a, col(c), th or LNp)
  r.ImGui_DrawList_AddCircleFilled(dl, a[#a - 1], a[#a], rad * Z, col(ORANGE), 0)
end
function mv.ms_of(pos, lo, hi) return lo * (hi / lo) ^ pos end
function mv.pos_of_ms(ms, lo, hi) return math.log(math.max(lo, ms) / lo) / math.log(hi / lo) end





function mv.read(track, mfx)
  local now = r.time_precise()
  local pp = mfx and r.TrackFX_GetParam(track, mfx, 145) or -1
  if mfx and pp >= 0 and (r.GetPlayState() & 1) == 1 then
    local d = pp - r.GetPlayPosition()
    if d >= 0 and d < 1.5 then mv.lead = mv.lead > 0 and mv.lead + (d - mv.lead) * 0.1 or d end
  else
    mv.lead = 0
  end
  for k = 0, 3 do
    local q = mv.q[k + 1]
    q[#q + 1] = { now, mfx and r.TrackFX_GetParam(track, mfx, 8 + k) or 0, mfx and r.TrackFX_GetParam(track, mfx, 12 + k) or 0 }
    local i = 1
    for j = #q, 1, -1 do if q[j][1] <= now - mv.lead then i = j; break end end
    for _ = 1, i - 1 do table.remove(q, 1) end
    while #q > 400 do table.remove(q, 1) end
    mv.now[k + 1] = { q[1][2], q[1][3] }
  end
end

function mv.rate_knob(track, mfx, k, cx, cy, sync, name)
  if sync then
    local b, bi = r.TrackFX_GetParam(track, mfx, mp(k, 4)), 1
    for i, v in ipairs(BEATS) do if math.abs(v - b) < math.abs(BEATS[bi] - b) then bi = i end end
    mod_knob(track, mfx, mp(k, 4), cx, cy, (bi - 1) / (#BEATS - 1), function(pos)
      local j = math.floor(pos * (#BEATS - 1) + 0.5) + 1
      return (BEATS[j] - 0.0625) / (16 - 0.0625), (j - 1) / (#BEATS - 1)
    end, name .. ": Rate", state.LK.warp(track, mfx, mp(k, 4)).fwd)
  else
    mod_knob(track, mfx, mp(k, 3), cx, cy, FN.pos_of_hz(r.TrackFX_GetParam(track, mfx, mp(k, 3))), function(pos)

      local hz = FN.hz_of(pos)
      hz = hz < 1 and math.floor(hz * 1000 + 0.5) / 1000 or math.floor(hz * 100 + 0.5) / 100
      return (math.max(0.01, math.min(20, hz)) - 0.01) / (20 - 0.01)
    end, name .. ": Rate", state.LK.warp(track, mfx, mp(k, 3)).fwd)
  end
end


function mv.center_text(X, Y, s, f, c)
  local tw = measure(s, f)



  local up = ({ [1] = 2, [1.25] = 2, [1.5] = 2, [2] = 2 })[Z] or math.floor(Z + 0.5)
  local right = ({ [1.25] = 1 })[Z] or 0
  r.ImGui_DrawList_AddText(dl, math.floor(X - tw / 2) + right, math.floor(Y - KC * SZ[f] + 0.5) - up, col(c), s)
end




function mv.bars(vals, n, cur, x, y, w, h)
  local px_ = math.floor(u(3) + 0.5)
  local L, R = math.floor(ox + u(x) + 0.5) + px_, math.floor(ox + u(x + w) + 0.5) - px_
  local Y0, Y1 = oy + u(y + h) - px_, oy + u(y) + px_
  local gap = n > 8 and 1 or 2


  if (R - L + 1) / n < 2 then
    gap = 0
    if n > R - L then
      for X = L, R - 1 do
        local i0, i1, v, on = math.floor((X - L) * n / (R - L)), math.max(1, math.ceil((X + 1 - L) * n / (R - L))) - 1, 0, false
        for i = i0, math.min(n - 1, i1) do v = math.max(v, vals[i + 1]); on = on or i == cur end
        r.ImGui_DrawList_AddRectFilled(dl, X, math.min(math.floor(Y0 - v * (Y0 - Y1) + 0.5), Y0 - 1), X + 1, Y0, col(on and ORANGE or INK))
      end
      return L, R, Y0, Y1, L, R
    end
  end
  local pitch = math.max(gap + 1, math.floor((R - L + gap) / n))
  local X0 = L + math.floor((R - L + gap - pitch * n) / 2)
  for i = 0, n - 1 do
    local a = X0 + i * pitch
    local top = math.floor(Y0 - vals[i + 1] * (Y0 - Y1) + 0.5)
    r.ImGui_DrawList_AddRectFilled(dl, a, math.min(top, Y0 - 1), a + pitch - gap, Y0, col(i == cur and ORANGE or INK))
  end
  return X0, X0 + pitch * n, Y0, Y1, L, R
end

mv.Y = FN.uni and { 27, 44, 31 } or { 22, 39, 36 }
function FN.mod_panel(track, x0) FN.mod_panel0(track, x0); FN.wc, FN.caps = nil, nil end
function FN.mod_panel0(track, x0)
  box(x0, M, MODW, PH, WHITE); header(x0, MODW, INK)
  text(x0 + 9, "MOD", 1, WHITE, M + 8.5 - 1.5)
  state.LK.header(track, x0, MODW)
  local uni = FN.uni
  if uni then FN.view_cell(x0 + 114, M + 22, 160, 128); FN.caps = true end
  local mfx = state.mod
  mv.read(track, mfx)
  local function P(k, f) return mfx and r.TrackFX_GetParam(track, mfx, mp(k, f)) or 0 end
  local function rate_text(k)
    if P(k, 2) >= 0.5 then return beats_label(P(k, 4)) end
    local hz = P(k, 3)
    return hz < 0.1 and ("%.3f Hz"):format(hz) or hz < 10 and ("%.2f Hz"):format(hz) or ("%.1f Hz"):format(hz)
  end

  for k = 0, 3 do
    local typ = mfx and math.floor(P(k, 0) + 0.5) or 0
    local tx, ty = x0 + 8 + (k % 2) * 52, M + 22 + (k // 2) * 66
    local on = typ >= 1
    if typ == 2 or typ == 5 or typ == 6 or typ == 8 then FN.hist_push(k, mv.now[k + 1][1]) end
    if on then
      if uni then FN.wc = nil; FN.view_cell(tx, ty, 48, 62); FN.wc = true else box(tx, ty, 48, 62, WHITE) end
      text(tx + 5, tostring(k + 1), 3, INK, ty + 7)
      text(tx + 43, mv.K.NAMES[typ + 1] or "?", 3, INK, ty + 7, "r")
      if typ == 4 then
        mv.K.tile(track, mfx, k, tx, ty)
      elseif typ == 5 then
        mv.K.random_tile(track, mfx, k, tx, ty)
      elseif typ == 6 then
        mv.K.midi_tile(track, mfx, k, tx, ty)
      elseif typ == 7 then
        mv.K.shape_tile(track, mfx, k, tx, ty)
      elseif typ == 8 then
        mv.N.math_tile(track, mfx, k, tx, ty)
      elseif typ >= 9 then
        text(tx + 24, "not yet", 3, PALE, ty + 32, "c")
      elseif typ == 3 then
        local n, vals = math.max(1, math.min(64, math.floor(P(k, 11) + 0.5))), {}
        for i = 1, n do vals[i] = mv.N.sget(track, mfx, k, i - 1) end
        mv.bars(vals, n, math.min(n - 1, math.floor(mv.now[k + 1][2] * n)), tx + 3, ty + 13, 42, 32)
        text(tx + 5, rate_text(k), 3, INK, ty + 54)
      elseif typ == 2 then
        hist_line(k, tx + 3, ty + 13, 42, 32, INK, nil, 2.7)
        local dsrc = state.DK.source(track, k)
        text(tx + 5, dsrc and shorten({}, select(2, r.GetTrackName(dsrc)), 40, 3) or P(k, 10) >= 0.5 and "SC 3/4" or "In 1/2", 3, INK, ty + 54)
      else
        mv.L.tile(track, mfx, k, tx + 3, ty + 13, 42, 32)
        text(tx + 5, rate_text(k), 3, INK, ty + 54)
      end
    else
      FN.pale_box(tx, ty, 48, 62)
      text(tx + 5, tostring(k + 1), 3, 0x5f7585, ty + 7)
      text(tx + 24, "Off", 3, 0x5f7585, ty + 32, "c")
    end
    if k == mod_sel then
      r.ImGui_DrawList_AddRect(dl, ox + u(tx), oy + u(ty), ox + u(tx + 48), oy + u(ty + 62), col(INK), u(4), 0, 2.5 * LNp)
    end
    if on then FN.link_handle(track, tx + 40, ty + 54, 8 + k) end


    if on then
      local cch, ccc = mv.K.cc_get(track, mfx, k)
      if cch >= 1 then
        local s = mv.K.cc_name(ccc, true)
        r.ImGui_DrawList_AddRectFilled(dl, ox + u(tx + 3), oy + u(ty + 13), ox + u(tx + 9 + 4.2 * #s), oy + u(ty + 22), col(WHITE), u(2))
        text(tx + 5, s, 3, BLUE, ty + 17.5)
      end
      if mouse.rpressed and not drag and hit_rect(tx, ty, 48, 62) then mv.K.cc_menu_open(k, ox + u(tx), oy + u(ty + 64)); mouse.rpressed = false end
    end
    state.mod_tiles = state.mod_tiles or {}; state.mod_tiles[k] = { tx, ty }
    if on and mouse.over and not drag and not link_drag and hit_rect(tx, ty, 48, 62) then state.hsrc = { fx = mfx, p = 8 + k } end
    if mouse.pressed and not drag and hit_rect(tx, ty, 48, 62) then mod_sel = k; mouse.pressed = false end
  end

  local k = mod_sel
  local typ = mfx and math.floor(P(k, 0) + 0.5) or 0
  local ex, ew = x0 + (uni and 122 or 120), 144
  if uni then FN.wc = true end

  mv.K.type_button(track, k, typ, ex, M + mv.Y[1], typ == 7 and 44 or typ == 1 and 48 or (typ == 2 or typ == 3 or typ == 5 or typ == 8) and 56 or ew, 13)
  FN.view_cell(ex, M + mv.Y[2], ew, mv.Y[3])
  if typ == 0 or not mfx then
    text(ex + ew / 2, "choose a kind above", 3, 0x5f7585, M + mv.Y[2] + mv.Y[3] / 2, "c")
    return
  end
  local name = "Mod " .. (k + 1)
  local cy = M + (uni and 123 or 124)
  if typ == 4 then mv.K.adsr(track, mfx, k, ex, ew, cy, name); return end
  if typ == 5 then mv.K.random(track, mfx, k, ex, ew, cy, name); return end
  if typ == 6 then mv.K.midi(track, mfx, k, ex, ew, cy, name); return end
  if typ == 7 then mv.K.shapes_button(track, k, ex + 47, M + mv.Y[1], 46, 13); mv.K.shape(track, mfx, k, ex, ew, cy, name); return end
  if typ == 8 then mv.K.upgrade(track, mfx); mv.N.math(track, mfx, k, ex, ew, cy, name); return end
  if typ >= 9 then text(ex + ew / 2, "not yet", 3, PALE, M + 57, "c"); return end
  if typ == 3 then


    mv.K.upgrade(track, mfx)
    local n, vals = math.max(1, math.min(64, math.floor(P(k, 11) + 0.5))), {}
    for i = 1, n do vals[i] = mv.N.sget(track, mfx, k, i - 1) end
    local sp = choice_row(ex + 60, M + mv.Y[1], ew - 60, 13, { "Main", "More" }, mv.N.spage[k] and 2 or 1, { true, true })
    if sp then mv.N.spage[k] = sp == 2 or nil end
    local X0, X1, Y0, Y1, BL, BR = mv.bars(vals, n, math.min(n - 1, math.floor(mv.now[k + 1][2] * n)), ex, M + mv.Y[2], ew, mv.Y[3])
    if mouse.pressed and not drag and hit_rect(ex, M + mv.Y[2], ew, mv.Y[3]) then mv.paint = { k = k, fx = mfx, set = {} }; mouse.pressed = false end
    if mv.paint and mv.paint.k == k then



      local fx_ = (mouse.x + ox - X0) / math.max(1, X1 - X0) * n

      if mouse.x + ox >= BL and fx_ < 0 then fx_ = 0 elseif mouse.x + ox <= BR and fx_ >= n then fx_ = n - 0.001 end
      local v = math.max(0, math.min(1, (Y0 - (mouse.y + oy + 0.5)) / math.max(1, Y0 - Y1)))
      local last = mv.paint.last or { fx_, v }
      local a0, a1 = last[1], fx_
      local i0, i1 = math.floor(math.min(a0, a1)), math.floor(math.max(a0, a1))
      for i = math.max(0, i0), math.min(n - 1, i1) do
        local c = i + 0.5
        local f = a1 ~= a0 and math.max(0, math.min(1, (c - a0) / (a1 - a0))) or 1
        if i == math.floor(a1) then f = 1 end
        local vi = math.floor((last[2] + (v - last[2]) * f) * 100 + 0.5) / 100
        mv.N.sset(track, mfx, k, i, vi); mv.paint.set[i] = vi
      end
      mv.paint.last = { fx_, v }
      if not mouse.down then
        r.Undo_BeginBlock2(0)
        for j, v in pairs(mv.paint.set) do mv.N.sset(track, mfx, k, j, v) end
        r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d steps"):format(k + 1), -1)
        mv.paint = nil
      end
    end
    if mv.N.spage[k] then mv.N.step_more(track, mfx, k, ex, ew, mv.L); return end
    mv.hbox(ex, M + 79, 58, 14, WHITE); label_box(ex, M + 79, 58, 14, "Randomize", 3, INK)
    if mouse.pressed and not drag and hit_rect(ex, M + 79, 58, 14) then mv.N.randomize(track, mfx, k, n); mouse.pressed = false end
    local sync = P(k, 2) >= 0.5
    local h2 = choice_row(ex + 96, M + 79, 48, 14, { "Hz", "Beat" }, sync and 2 or 1, { true, true })
    if h2 and (h2 == 2) ~= sync then mod_set(track, k, 2, h2 == 2 and 1 or 0, h2 == 2 and "beat" or "Hz"); sync = h2 == 2 end
    for i, nm in ipairs({ "Rate", "Steps", "Smooth", "Swing" }) do text(ex + 18 + (i - 1) * 36, nm, 1, INK, cy - 22 - 1.25, "c") end
    mv.rate_knob(track, mfx, k, ex + 18, cy, sync, name)
    text(ex + 18, rate_text(k), 3, INK, cy + 18.5 - 0.5, "c")
    mod_knob(track, mfx, mp(k, 11), ex + 54, cy, (n - 1) / 63, function(pos)
      local m = math.floor(pos * 63 + 0.5) + 1
      return (m - 1) / 63, (m - 1) / 63
    end, name .. ": Steps", function(v) return v end)
    text(ex + 54, tostring(n), 3, INK, cy + 18.5 - 0.5, "c")
    local ksm = { p = mp(k, 6), name = "Smooth" }
    local sv, sl, sr = knob_control(track, { fx = mfx, name = name }, ksm, ex + 90, cy)
    knob(ex + 90, cy, sv, WHITE, sl, sl and sr)
    text(ex + 90, ("%d %%"):format(math.floor(P(k, 6) * 100 + 0.5)), 3, INK, cy + 18.5 - 0.5, "c")
    text(ex + 126, state.tknob(track, mfx, k, "sw", ex + 126, cy, name), 3, INK, cy + 18.5 - 0.5, "c")
    return
  end
  if typ == 2 then


    hist_line(k, ex, M + mv.Y[2], ew, mv.Y[3], INK, 1.5 * LNp, 3.3)


    local sc = P(k, 10) >= 0.5
    local src = state.DK.source(track, k)
    local sel = src and 3 or (sc and 2 or 1)
    local hi_ = choice_row(ex, M + 79, ew - 46, 14, { "1/2", "3/4", "Track" }, sel, { true, true, true })
    if hi_ == 3 then state.DK.open_pick(k)
    elseif hi_ and hi_ ~= sel then state.DK.set(track, k, nil, hi_ == 2 and 1 or 0) end
    if src then text(ex + 4, shorten({}, "from " .. select(2, r.GetTrackName(src)), ew - 8, 3), 3, INK, M + mv.Y[2] + 5) end
    local dk = state.DK.ducked(track, mfx, k)
    mv.hbox(ex + ew - 42, M + 79, 42, 14, dk and ONC or WHITE); label_box(ex + ew - 42, M + 79, 42, 14, "Duck", 3, INK)
    if mouse.pressed and not drag and hit_rect(ex + ew - 42, M + 79, 42, 14) then state.DK.duck(track, mfx, k, not dk); mouse.pressed = false end

    mv.fpage = mv.fpage or {}
    local fp = choice_row(ex + 60, M + mv.Y[1], ew - 60, 13, { "Main", "More" }, mv.fpage[k] and 2 or 1, { true, true })
    if fp then mv.fpage[k] = fp == 2 or nil end
    if mv.fpage[k] then
      local _, dl, mx = state.xget(track, mfx, k)
      text(ex + 36, "Delay", 1, INK, cy - 22 - 1.25, "c"); text(ex + 108, "Mix", 1, INK, cy - 22 - 1.25, "c")
      state.xknob(track, mfx, k, "delay", ex + 36, cy, name)
      text(ex + 36, ("%d ms"):format(dl * 10), 3, INK, cy + 18.5 - 0.5, "c")
      state.xknob(track, mfx, k, "mix", ex + 108, cy, name)
      text(ex + 108, ("%d %%"):format(mx), 3, (sc or src) and INK or 0x8fa2b0, cy + 18.5 - 0.5, "c")
      return
    end
    for i, nm in ipairs({ "Attack", "Release", "Gain" }) do text(ex + 24 + (i - 1) * 48, nm, 1, INK, cy - 22 - 1.25, "c") end
    mod_knob(track, mfx, mp(k, 7), ex + 24, cy, mv.pos_of_ms(P(k, 7), 0.1, 500), function(pos)
      local ms = mv.ms_of(pos, 0.1, 500); ms = ms < 10 and math.floor(ms * 10 + 0.5) / 10 or math.floor(ms + 0.5)

      local _, lo_, hi_ = r.TrackFX_GetParamEx(track, mfx, mp(k, 7))
      return (ms - lo_) / (hi_ - lo_)
    end, name .. ": Attack", function(v) return math.max(0, math.min(1, mv.pos_of_ms(0.1 + v * 4999.9, 0.1, 500))) end)
    local at = P(k, 7)
    text(ex + 24, at < 10 and ("%.1f ms"):format(at) or ("%d ms"):format(math.floor(at + 0.5)), 3, INK, cy + 18.5 - 0.5, "c")
    mod_knob(track, mfx, mp(k, 8), ex + 72, cy, mv.pos_of_ms(P(k, 8), 1, 5000), function(pos)
      local ms = math.floor(mv.ms_of(pos, 1, 5000) + 0.5)
      return (ms - 1) / (5000 - 1)
    end, name .. ": Release", function(v) return mv.pos_of_ms(1 + v * 4999, 1, 5000) end)
    text(ex + 72, ("%d ms"):format(math.floor(P(k, 8) + 0.5)), 3, INK, cy + 18.5 - 0.5, "c")
    local kg = { p = mp(k, 9), name = "Gain" }
    local gv, gl, gr = knob_control(track, { fx = mfx, name = name }, kg, ex + 120, cy)
    knob(ex + 120, cy, gv, WHITE, gl, gl and gr)
    text(ex + 120, ("%+.1f dB"):format(P(k, 9)), 3, INK, cy + 18.5 - 0.5, "c")
    return
  end

  mv.L.editor(track, mfx, k, ex, ew, cy, name, P(k, 2) >= 0.5)
end
function FN.link_popup(track)
  if link_ui.open then r.ImGui_OpenPopup(ctx, "link"); link_ui.cur, link_ui.open = link_ui.open, nil end
  popup_style(true); state.LK.testpos()
  local shown = r.ImGui_BeginPopup(ctx, "link")
  if not shown then popup_style(false); return end
  r.ImGui_PushFont(ctx, fonts[1], SZ[1])
  local c = link_ui.cur
  local LK = state.LK
  local d, kn
  for _, x in ipairs(state.devs) do if x.guid == c.guid then d = x end end
  if d then for _, x in ipairs(d.order) do if x.p == c.p then kn = x end end end
  if not kn then
    local fx = LK.fx_of(track, c.guid)
    if fx then d = { fx = fx }; c.kn = c.kn or { p = c.p, name = c.name or LK.target_name(track, fx, c.p) }; kn = c.kn end
  end
  if kn then mod_of(track, d.fx, kn) end
  local s = kn and kn.src
  if s then
    local pdl = r.ImGui_GetWindowDrawList(ctx)
    LK.title(pdl, FN.src_name(track, s) .. "  ->  " .. (c.name or kn.name))
    if LK.pill(pdl, "lkon", kn.off and "Off" or "On", u(32), not kn.off, BLUE) then LK.set_on(track, s, kn.off, kn.name); kn.mt = nil end


    for _, m in ipairs({ { "mod", "Mod" }, { "bi", "Mod +-" }, { "remote", "Remote" } }) do
      r.ImGui_SameLine(ctx, 0, u(4))
      if LK.pill(pdl, "mode" .. m[1], m[2], u(50), kn.mode == m[1], BLUE) and kn.mode ~= m[1] then
        state.link_mode(track, s, m[1], kn.name); kn.mt = nil; mod_of(track, d.fx, kn)
      end
    end
    local lo, hi = kn.rng[1], kn.rng[2]
    local wp = LK.warp(track, s.hf, s.hp)
    local function f(x) return wp and wp.fwd(x) or x end

    local ch1, nlo, done1 = LK.bar(pdl, "lo", f(lo), u(140), wp and wp.txt(lo))
    r.ImGui_SameLine(ctx, 0, u(6)); FN.row_text(pdl, "at 0 %", INK)
    local ch2, nhi, done2 = LK.bar(pdl, "hi", f(hi), u(140), wp and wp.txt(hi))
    r.ImGui_SameLine(ctx, 0, u(6)); FN.row_text(pdl, "at the top", INK)
    if ch1 or ch2 then
      lo, hi = ch1 and (wp and wp.inv(nlo) or nlo) or lo, ch2 and (wp and wp.inv(nhi) or nhi) or hi
      set_range(track, s, lo, hi); kn.rng = { lo, hi }; kn.mt = nil
    end
    if done1 or done2 then
      r.Undo_BeginBlock2(0); set_range(track, s, lo, hi); r.Undo_EndBlock2(0, "Tobo FX Rack: range " .. kn.name, -1)
    end

    local act
    if LK.curve_can(s) then
      if s.cv then
        LK.curve_box(pdl, track, s.cv, u(194), u(96), s.fx < r.TrackFX_GetCount(track) and (r.TrackFX_GetParam(track, s.cv.fx, 16 + s.cv.slot)) or nil)
        for i, sh in ipairs(LK.SHAPES) do
          if (i - 1) % 4 > 0 then r.ImGui_SameLine(ctx, 0, u(4)) end
          if LK.pill(pdl, "shape" .. i, sh[1], u(45.5), false, BLUE) then
            r.Undo_BeginBlock2(0); LK.write(track, s.cv, sh[2]); r.Undo_EndBlock2(0, "Tobo FX Rack: link curve " .. sh[1], -1)
          end
        end
      end
      if LK.pill(pdl, "curveon", s.cv and "Remove curve" or "Add curve", u(80), false, BLUE) then act = s.cv and "cvoff" or "cvon" end
      r.ImGui_SameLine(ctx, 0, u(4))
    end
    if LK.pill(pdl, "unlink", "Unlink", u(56), false, INK) then act = "unlink" end
    if act == "cvon" then LK.curve_add(track, s.hf, s.hp); kn.mt = nil
    elseif act == "cvoff" then LK.curve_remove(track, s.hf, s.hp); kn.mt = nil
    elseif act then unlink(track, s, kn.name); r.ImGui_CloseCurrentPopup(ctx) end
  else
    r.ImGui_Text(ctx, "not linked")
  end
  r.ImGui_PopFont(ctx)
  r.ImGui_EndPopup(ctx)
  popup_style(false)
end


EQG = dofile(SCRIPT_DIR .. "eq_graph.lua")({ uni = FN.uni, wc = function(v) FN.wc = v end,
  E = dofile(SCRIPT_DIR .. "eq_model.lua"), u = u, M = M, ox = function() return ox end, oy = function() return oy end,
  dl = function() return dl end, ctx = function() return ctx end, col = col, mouse = mouse, LNp = function() return LNp end, curve = FN.curve, lwidth = FN.lwidth,
  INK = INK, PALE = PALE, BLUE = BLUE, WHITE = WHITE, ONC = ONC, cell = FN.view_cell, text = text, box = box, label_box = label_box,
  center_text = mv.center_text, knob = knob, knob_control = knob_control, hit_circle = hit_circle, hit_rect = hit_rect,
  busy = function() return drag ~= nil or reorder ~= nil or link_drag ~= nil end,
  set = function(track, fx, p, v) r.TrackFX_SetParamNormalized(track, fx, p, v) end,
  wheel = function() return mv.wheel() end,

  rd_in = function(track, d)
    if not d.an_pre then return nil end
    local id = math.floor((r.TrackFX_GetParam(track, d.an_pre, 0)) + 0.5)
    if id < 1 then return nil end
    local base = 10000000 + id * 100000 + 49750
    local t = state.eq_spec or {}
    state.eq_spec = t
    for b = 1, 192 do t[b] = r.gmem_read(base + b - 1) end
    return t
  end,

  rd_fine = function(track, d)
    if not d.an_pre then return nil end
    local id = math.floor((r.TrackFX_GetParam(track, d.an_pre, 0)) + 0.5)
    if id < 1 then return nil end
    local B = 10000000 + id * 100000 + 70000
    local n = math.floor(r.gmem_read(B + 2) + 0.5)
    if n < 2 or n > 400 then return nil end
    local t = state.eq_fine or { mid = {}, side = {} }
    state.eq_fine = t
    t.sr, t.k0, t.n = r.gmem_read(B), r.gmem_read(B + 1), n
    for i = 1, n do t.mid[i] = r.gmem_read(B + 9 + i); t.side[i] = r.gmem_read(B + 409 + i) end
    return t
  end,

  rd_side = function(track, d)
    if not d.an_pre then return nil end
    local id = math.floor((r.TrackFX_GetParam(track, d.an_pre, 0)) + 0.5)
    if id < 1 then return nil end
    local t = state.eq_side or {}
    state.eq_side = t
    for b = 1, 192 do t[b] = r.gmem_read(10000000 + id * 100000 + 99200 + b - 1) end
    return t
  end,
  popup_style = popup_style, pill = pill, install = FN.install_fx,
})
EQG.OK = dofile(SCRIPT_DIR .. "oek_graph.lua")(EQG.H, EQG)
state.eqkind = EQG.kind

state.FD = dofile(SCRIPT_DIR .. "fold.lua")({
  changed = function() state.sig = "" end, measure = function(s) return measure(s, 1) end, Z = function() return Z end,
  shorten = function(d, s, w) return shorten(d, s, w, 1) end, size = function() return SZ[1] end,
  u = u, M = M, PH = PH, mouse = mouse, hit_rect = hit_rect, box = box, header = header, power = power, text = text,
  on_text = on_text, label_box = label_box, hbox = function(...) return mv.hbox(...) end, col = col,
  ctx = function() return ctx end, dl = function() return dl end, ox = function() return ox end, oy = function() return oy end,
  params = function(g) params_ui.open = g end, INK = INK, WHITE = WHITE, PALE = PALE,
})

state.DK = dofile(SCRIPT_DIR .. "duck.lua")({
  mp = mp, ctx = function() return ctx end, popup_style = popup_style, font = function() return fonts[1] end, size = function() return SZ[1] end,
  mod_fx = function(track) for i = 0, r.TrackFX_GetCount(track) - 1 do if FN.is_mod_fx(track, i) then return i end end end,
})

do
  local T = { TEST = TEST, state = state, cfg = FN.cfg, install = FN.install_fx, is_mod_fx = FN.is_mod_fx, u = u, M = M, ctx = function() return ctx end,
    ox = function() return ox end, oy = function() return oy end, Z = function() return Z end, LNp = function() return LNp end, col = col, curve = FN.curve,
    INK = INK, WHITE = WHITE, PALE = PALE, BLUE = BLUE, ORANGE = ORANGE, box = box, label_box = label_box, mouse = mouse, hit_rect = hit_rect,
    busy = function() return drag ~= nil or reorder ~= nil or link_drag ~= nil end,
    pill = pill, bar = function(...) return FN.bar_control(...) end, row_text = FN.row_text, popup_style = popup_style, font = function() return fonts[1] end, size = function() return SZ[1] end,
    unlink = unlink, set_range = set_range, base_get = base_get, src_name = FN.src_name, clean_name = FN.clean_name, link_param = link_param,
    fresh = function() state.sig = ""; for _, m in ipairs(macros) do m.mt = nil end end,
    set_type = function(...) return mv.K.set_type(...) end, kind_name = function(i) return mv.K.NAMES[i + 1] end, upgrade = function(...) return mv.K.upgrade(...) end,
    select_mod = function(k) mod_sel = k end, selected = function() return mod_sel end,
    n_macros = function(t) return state.n_macros(t) end, macro_name = function(i) return macros[i].name end,
    hz_of = FN.hz_of, pos_of_hz = FN.pos_of_hz, BEATS = BEATS, beats_label = beats_label,
    open_link = function(guid, p, name) link_ui.open = { guid = guid, p = p, name = name } end,
    preset_open = function(X, Y) state.MP.open(X, Y) end,

    user_value = function(track, fx, p)
      local hf, hp = FN.mod_home(track, fx, p)
      if hf then local _, mn, mx = r.TrackFX_GetParamEx(track, fx, p); return mn + (base_get(track, hf, hp) or 0) * (mx - mn) end
      return (r.TrackFX_GetParam(track, fx, p))
    end,
    user_set = function(track, fx, p, v)
      local hf, hp = FN.mod_home(track, fx, p)
      if hf then local _, mn, mx = r.TrackFX_GetParamEx(track, fx, p); base_set(track, hf, hp, (v - mn) / (mx - mn)) else r.TrackFX_SetParam(track, fx, p, v) end
    end }
  state.LK = dofile(SCRIPT_DIR .. "link_more.lua")(T)
  state.MP = dofile(SCRIPT_DIR .. "mod_preset.lua")(T)
end

state.APC = dofile(SCRIPT_DIR .. "apc_dev.lua")({
  test = TEST and TEST.apc,
  track = function() return state.track end, devs = function() return state.devs end, mod_fx = function() return state.mod end,
  mod2_fx = function() return state.mod2 end, n_macros = function(tr) return state.n_macros(tr) end,
  set_page = function(d, pg) pages[d.guid] = pg; FN.page_knobs(d) end,
  mod_of = mod_of, get_user = get_user, set_user = set_user,
  graph_on = function(d) return not d.macros and (EQG.on(d) or state.CG.on(d) or state.SG.on(d)) end,
  toggle_view = function(d)
    if d.macros then return end
    if EQG.on(d) or d.eq then EQG.mode[d.guid] = EQG.on(d) and "knobs" or nil
    elseif state.CG.on(d) or d.comp then state.CG.mode[d.guid] = state.CG.on(d) and "knobs" or nil
    elseif state.SG.on(d) or d.st then state.SG.mode[d.guid] = state.SG.on(d) and "knobs" or nil end
  end,

  dev_by_guid = function(tr, guid)
    if not r.ValidatePtr(tr, "MediaTrack*") then return nil end
    if tr == state.track then
      if guid == "macros" then return state.mod and { macros = true, fx = state.mod, guid = "macros", name = "Macros" } or nil, tr end
      if guid == "macros2" then return state.mod2 and { macros = true, fx = state.mod2, guid = "macros2", name = "Macros 9-16", m0 = 8 } or nil, tr end
      for _, d in ipairs(state.devs) do if d.guid == guid then return d, tr end end
      return nil
    end
    local c = state.apc_lk
    if c and c.tr == tr and c.guid == guid and r.time_precise() - c.t < 0.5 then return c.d, tr end
    for fx = 0, r.TrackFX_GetCount(tr) - 1 do
      local d
      if guid == "macros" and FN.is_mod_fx(tr, fx) then d = { macros = true, fx = fx, guid = "macros", name = "Macros" }
      elseif guid == "macros2" and state.is_m2(tr, fx) then d = { macros = true, fx = fx, guid = "macros2", name = "Macros 9-16", m0 = 8 }
      elseif guid ~= "macros" and guid ~= "macros2" and r.TrackFX_GetFXGUID(tr, fx) == guid then d = FN.scan(tr, fx) end
      if d then state.apc_lk = { tr = tr, guid = guid, d = d, t = r.time_precise() }; return d, tr end
    end
  end,
})


local function rd_read(track, d)
  state.cg_rdk = state.cg_rdk or { red_sigma = 0.1 }
  return EQG.OK.reduction(track, d, {}, state.cg_rdk)
end
local function rd_add(track, d, what)
  if d.an_pre or d.an_post or not FXRACK_alone(track, d) then return end
  local file = EQG.OK.RD_FILE
  r.Undo_BeginBlock2(0)
  if not FN.install_fx(file) then r.Undo_EndBlock2(0, "Tobo FX Rack: " .. what .. " (not installed)", -1); return end
  local name = "JS:fx_rack_dock/" .. file
  local a = r.TrackFX_AddByName(track, name, false, -1000 - d.fx)
  local b = r.TrackFX_AddByName(track, name, false, -1000 - (d.fx + 2))
  if a >= 0 and b >= 0 then EQG.OK.pair_setup(track, "sp", a, a + 1, b) end
  r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. what .. " on", -1)
end

state.CG = dofile(SCRIPT_DIR .. "comp_graph.lua")({ uni = FN.uni, wc = function(v) FN.wc = v end,
  u = u, M = M, ox = function() return ox end, oy = function() return oy end, dl = function() return dl end,
  ctx = function() return ctx end, col = col, mouse = mouse, LNp = function() return LNp end, curve = FN.curve, lwidth = FN.lwidth, measure = measure, Z = function() return Z end,
  INK = INK, PALE = PALE, BLUE = BLUE, WHITE = WHITE, ONC = ONC, ORANGE = ORANGE, cell = FN.view_cell, text = text, box = box,
  label_box = label_box, knob = knob, knob_control = knob_control, hit_rect = hit_rect, pill = pill, popup_style = popup_style,
  busy = function() return drag ~= nil or reorder ~= nil or link_drag ~= nil end,
  set = function(track, fx, p, v) r.TrackFX_SetParamNormalized(track, fx, p, v) end,
  now = function() return r.time_precise() end,


  rms_of = function(track, d)
    if level_of(track, d) <= -149 then return -150 end
    return math.max((r.TrackFX_GetParam(track, d.lvl, 2)), (r.TrackFX_GetParam(track, d.lvl, 3)))
  end,

  rd_read = rd_read,

  rd_in = function(track, d)
    if not d.an_pre then return nil end
    local id = math.floor((r.TrackFX_GetParam(track, d.an_pre, 0)) + 0.5)
    if id < 1 then return nil end
    local base = 10000000 + id * 100000 + 49750
    local t = state.cg_spec or {}
    state.cg_spec = t
    for b = 1, 192 do t[b] = r.gmem_read(base + b - 1) end
    return t
  end,
  rd_add = function(track, d) rd_add(track, d, "band cut") end,


  in_meter = function(track, d)
    if d.g then return nil end
    for i, e in ipairs(state.devs) do
      if e == d then
        local p = state.devs[i - 1]
        if p and not p.g and p.fx < d.fx and p.lvl then return p end
        break
      end
    end

    local m = d.fx - 1
    if d.an_pre and d.an_pre == m then m = m - 1 end
    if m >= 0 and is_level_fx(track, m) then
      state.in_lvl = state.in_lvl or {}
      local t = state.in_lvl[d.guid] or { guid = d.guid .. ":in" }
      state.in_lvl[d.guid] = t
      t.lvl = m
      return t
    end
  end,

  prev_dev = function(d)
    if d.g then return nil end
    for i, e in ipairs(state.devs) do
      if e == d then local p = state.devs[i - 1]; return p and not p.g and p.fx < d.fx and p or nil end
    end
  end,
})

state.SG = dofile(SCRIPT_DIR .. "st_graph.lua")({ wc = function(v) FN.wc = v end,
  u = u, M = M, ox = function() return ox end, oy = function() return oy end, dl = function() return dl end,
  col = col, mouse = mouse, LNp = function() return LNp end, curve = FN.curve, lwidth = FN.lwidth,
  INK = INK, PALE = PALE, WHITE = WHITE, ONC = ONC, cell = FN.view_cell, text = text, box = box, label_box = label_box,
  knob = knob, knob_control = knob_control, hit_rect = hit_rect, install = FN.install_fx,
  inflate = dofile(SCRIPT_DIR .. "inflate.lua"),



  more = { SCRIPT_DIR .. "st_more.lua", SCRIPT_DIR .. "rv_more.lua", SCRIPT_DIR .. "dl_more.lua", SCRIPT_DIR .. "aw_more.lua",
    SCRIPT_DIR .. "ld_more.lua", SCRIPT_DIR .. "seq_more.lua",
    SCRIPT_DIR .. "at5_more.lua",
    SCRIPT_DIR .. "modo_more.lua",
    SCRIPT_DIR .. "used_more.lua",
    SCRIPT_DIR .. "tracker_more.lua",
    SCRIPT_DIR .. "verb_more.lua",
    SCRIPT_DIR .. "seqs_more.lua",
    SCRIPT_DIR .. "partials_more.lua",
    SCRIPT_DIR .. "midi_more.lua",
    SCRIPT_DIR .. "fir_more.lua",
    SCRIPT_DIR .. "ott_more.lua",
    SCRIPT_DIR .. "tools_more.lua",
    SCRIPT_DIR .. "split_more.lua",
    SCRIPT_DIR .. "filther_more.lua",
    SCRIPT_DIR .. "play_more.lua",
    SCRIPT_DIR .. "used2_more.lua" },
  measure = measure,
  ctx = function() return ctx end, popup_style = popup_style,

  level_of = level_of, is_level = is_level_fx,
  power = power,

  rd_add = function(track, d) rd_add(track, d, "measuring pair") end,
  rd_read = rd_read,

  add_note = function(track, at)
    if not FN.install_fx("tobo_rack_note.jsfx") then return -1 end
    local f = r.TrackFX_AddByName(track, "JS:fx_rack_dock/tobo_rack_note.jsfx", false, -1000 - at)
    if f >= 0 then r.TrackFX_Show(track, f, 2) end
    return f
  end,
  big_text = function(cx, s, size, c, cy)
    if cur then r.ImGui_PopFont(ctx); cur = nil end
    r.ImGui_PushFont(ctx, fonts[1], size * Z)
    local w, h = r.ImGui_CalcTextSize(ctx, s)
    r.ImGui_DrawList_AddText(dl, ox + u(cx) - w // 2, oy + math.floor(cy * Z - h / 2 + 0.5), col(c), s)
    r.ImGui_PopFont(ctx)
  end,
  add_meter = function(track, at)
    if not FN.install_level_fx() then return -1 end
    local f = r.TrackFX_AddByName(track, LVL_NAME, false, -1000 - at)
    if f >= 0 then r.TrackFX_Show(track, f, 2) end
    return f
  end,
  busy = function() return drag ~= nil or reorder ~= nil or link_drag ~= nil end,
  set = function(track, fx, p, v) if p then r.TrackFX_SetParamNormalized(track, fx, p, v) end end,
  drop = function(...) return mv.N.drop(...) end, open_list = function(...) return mv.N.open_list(...) end,
  list_open = function() return mv.N.drop_id() ~= nil end, link_handle = function(...) return FN.link_handle(...) end,
  rescan = function() state.sig = nil end,
})



function state.at5_fix(track, d)
  local nm = d.name or ""
  if not (nm:find("AmpliTube 5", 1, true) or nm:find("MODO BASS 2", 1, true)) then return end
  local names
  for _, m in ipairs(state.SG.mods or {}) do if m.knob_names and m.kind(nm) then names = m.knob_names(track, d) end end
  if not names then return end
  local keep = {}
  for _, k in ipairs(d.order) do if names[k.p] then k.name = names[k.p]; keep[#keep + 1] = k end end
  d.order, d.n, d.labels = keep, #keep + #d.all_toggles, nil
  FN.page_knobs(d)
end

mv.K = dofile(SCRIPT_DIR .. "mod_kinds.lua")({ mY = mv.Y, ONC = ONC,
  u = u, M = M, Z = function() return Z end, ox = function() return ox end, oy = function() return oy end,
  dl = function() return dl end, ctx = function() return ctx end, col = col, mouse = mouse, LNp = function() return LNp end, curve = FN.curve, lwidth = FN.lwidth,
  INK = INK, PALE = PALE, BLUE = BLUE, WHITE = WHITE, ORANGE = ORANGE, box = box, label_box = label_box, text = text,
  knob = knob, knob_control = knob_control, knob_linked = FN.knob_linked, mod_knob = mod_knob, rate_knob = mv.rate_knob, hit_rect = hit_rect,
  choice_row = choice_row, mod_set = mod_set, ensure_mod = ensure_mod, mp = mp, beats_label = beats_label,
  popup_style = popup_style, pill = pill, install = FN.install_fx, now = function(k) return mv.now[k + 1] end,
  busy = function() return drag ~= nil or reorder ~= nil or link_drag ~= nil end,
  mod_type = function(track, k) return state.mod and math.floor(r.TrackFX_GetParam(track, state.mod, mp(k, 0)) + 0.5) or 0 end,
  on_type_changed = function(k) mod_hist[k + 1] = {} end, hist_line = hist_line,
  mod_fx = function() return state.mod end, bar = function(...) return FN.bar_control(...) end,
  more = function() return mv.N end, LK = function() return state.LK end,
})
state.mod_up = mv.K.upgrade

mv.N = dofile(SCRIPT_DIR .. "mod_more.lua")({ mY = mv.Y, ONC = ONC,
  u = u, M = M, ox = function() return ox end, oy = function() return oy end, dl = function() return dl end, ctx = function() return ctx end,
  col = col, mouse = mouse, LNp = function() return LNp end, INK = INK, PALE = PALE, BLUE = BLUE, WHITE = WHITE,
  box = box, label_box = label_box, text = text, knob = knob, knob_control = knob_control, knob_linked = FN.knob_linked, mod_knob = mod_knob, hit_rect = hit_rect,
  choice_row = choice_row, mod_set = mod_set, mp = mp, popup_style = popup_style, pill = pill, hist_line = hist_line,
  busy = function() return drag ~= nil or reorder ~= nil or link_drag ~= nil end,
})

mv.L = dofile(SCRIPT_DIR .. "lfo_more.lua")({ mY = mv.Y, ONC = ONC,
  u = u, M = M, PH = PH, ox = function() return ox end, oy = function() return oy end, dl = function() return dl end,
  col = col, LNp = function() return LNp end, curve = FN.curve, lwidth = FN.lwidth, INK = INK, PALE = PALE, BLUE = BLUE, WHITE = WHITE, ORANGE = ORANGE,
  box = box, header = header, label_box = label_box, text = text, knob = knob, choice_row = choice_row,
  Z = function() return Z end, mouse = mouse, hit_rect = hit_rect, knob_control = knob_control, knob_linked = FN.knob_linked, rate_knob = mv.rate_knob,
  mod_set = mod_set, mp = mp, beats_label = beats_label, now = function(k) return mv.now[k + 1] end,
  xknob = function(...) return state.xknob(...) end, tknob = function(...) return state.tknob(...) end, ctx = function() return ctx end, popup_style = popup_style,
  busy = function() return drag ~= nil or reorder ~= nil or link_drag ~= nil end,
  upgrade = function(track, fx) return mv.K.upgrade(track, fx) end,
  more = function() return mv.N end,
})

state.XF = dofile(SCRIPT_DIR .. "xfade.lua")
state.XF.install = FN.install_fx

state.ZN = dofile(SCRIPT_DIR .. "xzone.lua")({
  u = u, M = M, PH = PH, GAP = GAP, ox = function() return ox end, oy = function() return oy end,
  dl = function() return dl end, col = col, LNp = function() return LNp end, curve = FN.curve, lwidth = FN.lwidth, XF = function() return state.XF end,
  INK = INK, PALE = PALE, BLUE = BLUE, WHITE = WHITE, box = box, header = header, text = text,
  measure = measure, hit_rect = hit_rect, mouse = mouse,
})

state.V = dofile(SCRIPT_DIR .. "macro_var.lua")({
  u = u, M = M, PH = PH, GAP = GAP, TEST = TEST, state = state, ctx = function() return ctx end, mouse = mouse,
  INK = INK, PALE = PALE, BLUE = BLUE, WHITE = WHITE, box = box, header = header, label_box = label_box, text = text,
  measure = measure, hit_rect = hit_rect, popup_style = popup_style, pill = pill, ensure_mod = ensure_mod, link_menu = function(...) FN.link_menu(...) end,
  wheel = function() return mv.wheel() end,
  busy = function() return drag ~= nil or reorder ~= nil or link_drag ~= nil end,
  macro_get = function(track, i) local k, f = macros[i], state.macro_fx(i); if not f then return 0 end; return get_user(track, f, k.p, mod_of(track, f, k)) end,
  macro_set = function(track, i, v) local k, f = macros[i], state.macro_fx(i); if f then set_user(track, f, k.p, mod_of(track, f, k), v) end end,
  n_macros = function(track) return state.n_macros(track) end,
})

state.FO = dofile(SCRIPT_DIR .. "fx_opts.lua")({
  mod_of = mod_of, get_user = get_user, set_user = set_user,
  u = u, tb = FN.tb, Z = function() return Z end, ox = function() return ox end, oy = function() return oy end,
  dl = function() return dl end, ctx = function() return ctx end, col = col, mouse = mouse, hit_rect = hit_rect,
  text = text, label_box = label_box, hbox = function(...) return mv.hbox(...) end, measure = measure,
  popup_style = popup_style, pill = pill, INK = INK, WHITE = WHITE, PALE = PALE, BLUE = BLUE, ONC = ONC,
  busy = function() return drag ~= nil or reorder ~= nil or link_drag ~= nil end,
})
EQG.H.FO = state.FO

state.RP = dofile(SCRIPT_DIR .. "rack_preset.lua")({ ctx = function() return ctx end, popup_style = popup_style, pill = pill, u = u, BLUE = BLUE })

state.LT = dofile(SCRIPT_DIR .. "light.lua")({ EXT = EXT, ctx = function() return ctx end,
  held = function() return FN.busy_ui or drag or reorder or link_drag or mouse.down or FXRACK.learning() or FXRACK.listening() end,
  apc = function() FN.apc_tick() end })

function EQG.on(d)
  if d.eq == nil then d.eq = EQG.kind(d.name or "") or false end
  return d.eq and EQG.mode[d.guid] ~= "knobs"
end

function FN.fix_room(track, d)
  if d.fix_room then return d.fix_room end
  local id = select(2, r.TrackFX_GetNamedConfigParm(track, d.fx, "fx_ident")) or ""
  d.fix_room = (d.st and d.st ~= "btc" and state.SG.has_fix(d.st) and not id:find("fx_rack_dock", 1, true)) and 66 or 0
  return d.fix_room
end
function FN.panel(track, d, k, x0, dt)
  local hc = DCOL[(k - 1) % #DCOL + 1]
  local enabled = r.TrackFX_GetEnabled(track, d.fx)


  local W = (d.g and not d.frame_w and not state.FD.is(d)) and d.pan_w or dev_w(d)
  if state.FD.is(d) then state.FD.strip(track, d, x0, hc); return end
  if state.hsrc and state.hl_set and state.hl_set[d.guid] then
    r.ImGui_DrawList_AddRect(dl, ox + u(x0 - 2.5), oy + u(M - 2.5), ox + u(x0 + W + 2.5), oy + u(M + PH + 2.5), col(ORANGE), u(6), 0, u(2))
  end
  box(x0, M, W, PH, WHITE)
  local hfill = enabled and hc or WHITE
  header(x0, W, hfill)
  local tc = enabled and on_text(hfill) or PALE
  power(x0 + 9, M + 8.5, tc)
  if mouse.pressed and not drag and hit_rect(x0, M, 16, 16) then
    r.Undo_BeginBlock2(0); r.TrackFX_SetEnabled(track, d.fx, not enabled); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. (enabled and ": off" or ": on"), 2)
  end




  local hp = not d.one_col and state.FO.has_presets(track, d)

  local hob = not d.one_col and #(d.stepped or {}) > 0 and #state.FO.all(track, d) > 0
  local hk = d.page .. "|" .. Z .. "|" .. W .. "|" .. tostring(hp) .. "|" .. tostring(hob) .. "|" .. tostring(EQG.on(d) or state.CG.on(d) or state.SG.on(d))
  if d.hdr_k ~= hk then
    d.hdr_k = hk
    d.hdr_cnt = d.pages > 1 and (#d.knobs > 0 and ("%d-%d / %d"):format((d.page - 1) * KN + 1, (d.page - 1) * KN + #d.knobs, #d.order)
      or ("- / %d"):format(#d.order)) or (#d.knobs .. " / " .. #d.order)
    if d.one_col then d.hdr_cnt = "" end
    d.hdr_cw = measure(d.hdr_cnt, 3) / Z
    local room = W - 18 - 7 - 6 - measure(#d.knobs .. " / " .. math.max(#d.order, 10) .. "-00", 3) / Z - (d.pages > 1 and 22 or 0)
      - ((d.eq or d.comp or d.st) and 46 or 0) - ((d.st and state.SG.has_scope(d)) and 46 or 0) - (d.cont and 10 or 0)
      - ((d.comp and state.SG.has_fix(d.comp)) and 66 or 0)

    if d.cont and #d.order == 0 then room = W - 28 - 8 end
    if d.one_col then room = W - 18 - 6 end

    if d.st and state.SG.on(d) then room = W - 18 - 10 - 46 - (state.SG.has_scope(d) and 46 or 0) - FN.fix_room(track, d) end
    d.hdr_name = shorten(d, d.name, room - (hob and 18 or 0), 1)
    d.hdr_pw = nil
    if hp then

      local nx = d.cont and 28 or 18
      local lim
      if EQG.on(d) then lim = W - 8 - 42 - 4 - 56 - 6
      elseif state.CG.on(d) then lim = W - 8 - 42 - 6 - (state.SG.has_fix(d.comp) and 66 or 0)
      elseif state.SG.on(d) then lim = W - 8 - 42 - (state.SG.has_scope(d) and 46 or 0) - 6 - FN.fix_room(track, d)
      else lim = W - 7 - d.hdr_cw - 4 - (d.pages > 1 and 22 or 0) - ((d.eq or d.comp or d.st) and 44 or 0) - 6 end
      local avail = lim - nx - (hob and 18 or 0)

      local nw = math.min(measure(d.name, 1) / Z + 1, math.max(avail * 0.45, avail - 150))
      local pw = math.min(120, avail - nw - 6 - 30)
      if pw >= 40 then
        d.hdr_name = shorten(d, d.name, nw, 1)
        d.hdr_pw, d.hdr_px = pw, nx + measure(d.hdr_name, 1) / Z + 6
      end
    end
  end
  text(x0 + (d.cont and 28 or 18), d.hdr_name, 1, enabled and tc or INK, M + 8.5 - 1.5)
  if d.hdr_pw then state.FO.preset_box(track, d, x0 + d.hdr_px, M + 2, d.hdr_pw, enabled) end
  if hob then
    if d.hdr_obk ~= hk then
      d.hdr_obk = hk
      d.hdr_ox = d.hdr_pw and (d.hdr_px + d.hdr_pw + 4) or ((d.cont and 28 or 18) + measure(d.hdr_name, 1) / Z + 5)
    end
    state.FO.all_button(track, d, x0 + d.hdr_ox, M + 2, enabled)
  end

  if mouse.rpressed and hit_rect(x0, M, W, 16) then params_ui.open = d.guid; mouse.rpressed = false end

  if state.CG.on(d) or d.comp then
    local graph = state.CG.on(d)
    local pw = 42
    local pxl = graph and x0 + W - (enabled and 8 or 2 - 1 / Z) - pw or x0 + W - 7 - d.hdr_cw - 4 - (d.pages > 1 and 22 or 0) - pw - 2
    mv.hbox(pxl, M + 2, pw, 12, WHITE, not enabled); label_box(pxl, M + 2, pw, 12, graph and "Knobs" or "Graph", 3, INK)
    if mouse.pressed and not drag and not reorder and hit_rect(pxl, M + 2, pw, 12) then
      state.CG.mode[d.guid] = graph and "knobs" or nil; mouse.pressed = false
    end

    if graph and not drag and not reorder and state.SG.has_fix(d.comp) then
      state.SG.fix_box_for(track, d, d.comp, pxl - 4, M + 2, enabled)
    end
    if graph then
      local gr = TEST and TEST.gr and TEST.gr(d)
      if not gr then
        gr = 0
        if enabled then
          local ok, s = r.TrackFX_GetNamedConfigParm(track, d.fx, "GainReduction_dB")
          gr = ok and math.abs(tonumber(s) or 0) or 0
        end
      end
      state.CG.draw(track, d, x0, gr)
      if d.lvl then local l, rr = level_of(track, d); FN.dot_columns(x0 + W - LVW, LVW, l, rr) end
      return
    end
  end


  if state.SG.on(d) or d.st then
    local graph = state.SG.on(d)
    local pw = 42
    local pxl = graph and x0 + W - (enabled and 8 or 2 - 1 / Z) - pw or x0 + W - 7 - d.hdr_cw - 4 - (d.pages > 1 and 22 or 0) - pw - 2
    mv.hbox(pxl, M + 2, pw, 12, WHITE, not enabled); label_box(pxl, M + 2, pw, 12, graph and "Knobs" or "Graph", 3, INK)
    if mouse.pressed and not drag and not reorder and hit_rect(pxl, M + 2, pw, 12) then
      state.SG.mode[d.guid] = graph and "knobs" or nil; mouse.pressed = false
    end
    if graph and state.SG.has_scope(d) then
      local sx, sw = pxl - 4 - 42, 42
      local on = d.st_fx ~= nil
      mv.hbox(sx, M + 2, sw, 12, on and ONC or WHITE, not enabled); label_box(sx, M + 2, sw, 12, "Scope", 3, INK)
      if mouse.pressed and not drag and not reorder and hit_rect(sx, M + 2, sw, 12) then
        if on then state.SG.remove(track, d) else state.SG.add(track, d) end
        mouse.pressed = false
      end
    end

    if graph and not drag and not reorder then
      state.SG.fix_box(track, d, pxl - 4 - (state.SG.has_scope(d) and 46 or 0), M + 2, enabled)
    end
    if graph then
      state.SG.draw(track, d, x0)
      if d.lvl then local l, rr = level_of(track, d); FN.dot_columns(x0 + W - LVW, LVW, l, rr) end
      return
    end
  end

  if d.eq then
    local graph = EQG.on(d)
    local pw = 42
    local pxl = graph and x0 + W - (enabled and 8 or 2 - 1 / Z) - pw or x0 + W - 7 - d.hdr_cw - 4 - (d.pages > 1 and 22 or 0) - pw - 2
    mv.hbox(pxl, M + 2, pw, 12, WHITE, not enabled); label_box(pxl, M + 2, pw, 12, graph and "Knobs" or "Graph", 3, INK)
    if mouse.pressed and not drag and not reorder and hit_rect(pxl, M + 2, pw, 12) then
      EQG.mode[d.guid] = graph and "knobs" or nil; mouse.pressed = false
    end

    if graph then
      local sx, sw = pxl - 4 - 56, 56
      local on = d.an_pre or d.an_post


      local par = EQG.in_parallel(track, d)
      if par and not on then
        mv.hbox(sx, M + 2, sw, 12, WHITE, not enabled); label_box(sx, M + 2, sw, 12, "Spectrum", 3, PALE)
      else
        mv.hbox(sx, M + 2, sw, 12, on and ONC or WHITE, not enabled); label_box(sx, M + 2, sw, 12, EQG.OK.D[d.eq] and "Reduction" or "Spectrum", 3, INK)
        if mouse.pressed and not drag and not reorder and hit_rect(sx, M + 2, sw, 12) then
          EQG.toggle_spectrum(track, d); mouse.pressed = false
        end
      end
    end
    if graph then
      EQG.draw(track, d, x0)
      if d.lvl then local l, rr = level_of(track, d); FN.dot_columns(x0 + W - LVW, LVW, l, rr) end
      return
    end
  end


  local cnt = d.hdr_cnt
  local ctc = enabled and tc or INK
  if d.cont then




    local none = #d.order == 0
    local open = state.open[d.guid]
    local h = u(3)
    local aw = math.floor(h * 1.6 + 0.5)
    local L, Y = math.floor(ox + u(x0 + 19)), math.floor(oy + u(M + 8)) + 0.5
    local c = col(enabled and tc or INK)
    if open then
      local cx = L + math.floor(aw / 2 + 0.5)
      r.ImGui_DrawList_AddTriangleFilled(dl, cx - h, Y - aw / 2, cx + h, Y - aw / 2, cx, Y + aw / 2, c)
    else
      r.ImGui_DrawList_AddTriangleFilled(dl, L + aw, Y, L, Y + h, L, Y - h, c)
    end
    d.disc = { L = L, Y = Y, open = open }
    local nw = measure(d.hdr_name, 1) / Z
    if mouse.pressed and not drag and not reorder and hit_rect(x0 + 16, M, 12 + nw + 4, 16) then
      state.open[d.guid] = not open or nil; state.sig = ""; mouse.pressed = false
    end
    if none then mv.cont_list(track, d, x0, W) end
  end
  if not (d.cont and #d.order == 0) then text(x0 + W - 7, cnt, 3, ctc, M + 8.5 - 1, "r") end
  if d.pages > 1 then
    local cw = d.hdr_cw
    local ax = x0 + W - 7 - cw - 4



    local h = u(3)
    local aw = math.floor(h * 1.6 + 0.5)
    local Y = math.floor(oy + u(M + 8)) + 0.5
    local function tri(xc, dir, live)
      local L = math.floor(ox + u(xc))
      d.arrows = d.arrows or {}
      d.arrows[dir] = { L = L, T = Y - h, w = aw, h = 2 * h, x0 = math.floor(ox + u(x0)) }
      local c = live and col(ctc) or ((ctc << 8) | 0x50)
      if dir < 0 then r.ImGui_DrawList_AddTriangleFilled(dl, L, Y, L + aw, Y - h, L + aw, Y + h, c)


      else r.ImGui_DrawList_AddTriangleFilled(dl, L + aw, Y, L, Y + h, L, Y - h, c) end
    end
    tri(ax - 16, -1, d.page > 1); tri(ax - 6, 1, d.page < d.pages)
    if mouse.pressed and not drag and not reorder then
      if hit_rect(ax - 18, M, 10, 16) and d.page > 1 then pages[d.guid] = d.page - 1; FN.page_knobs(d); mouse.pressed = false
      elseif hit_rect(ax - 8, M, 10, 16) and d.page < d.pages then pages[d.guid] = d.page + 1; FN.page_knobs(d); mouse.pressed = false end
    end
  end
  if d.has_gr then
    local gr = TEST and TEST.gr and TEST.gr(d)
    if not gr then
      gr = 0
      if enabled then
        local ok, s = r.TrackFX_GetNamedConfigParm(track, d.fx, "GainReduction_dB")
        gr = ok and math.abs(tonumber(s) or 0) or 0
      end
    end
    FN.gr_meter(d, x0 + d.knob_w, FN.gr_follow(d, gr, dt))
  end
  local px = x0 + d.knob_w + (d.has_gr and GRW or 0)
  for _, q in ipairs(d.parts) do FN.draw_part(track, d, q, px); px = px + q.w end
  if d.lvl then
    local l, rr = level_of(track, d)
    FN.dot_columns(x0 + W - LVW, LVW, l, rr)
  end
  FN.label_names(d)
  local uni = FN.uni
  local row0, pitch, tgy = FN.knob_y0(d), 56, M + PH - 22
  if uni then
    row0, pitch, tgy = FN.plain_rows(d)
    if #d.order > 0 or #d.all_toggles > 0 then FN.view_cell(x0 + 8, M + 22, d.knob_w - 16, 126) end
    if d.offline then FN.view_cell(x0 + 8, M + 22, d.knob_w - 16, 126); text(x0 + d.knob_w / 2, "Offline", 1, 0x5c6b78, M + 85, "c") end
  end
  for i, kn in ipairs(d.knobs) do
    local cx = uni and x0 + FN.plain_x(d, i) or x0 + 8 + CW / 2 + (d.one_col and 0 or (i - 1) % 4) * CW
    local cy = row0 + (d.one_col and i - 1 or (i - 1) // 4) * pitch


    local lx, ly, lw, lh = cx - CW / 2, cy - 22 - 7, CW, 11
    if mouse.pressed and not drag and not reorder and hit_rect(lx, ly, lw, lh) then
      reorder = { guid = d.guid, i = (d.page - 1) * KN + i, x = mouse.x, y = mouse.y, moved = false }
    end
    if reorder and reorder.guid == d.guid and reorder.moved and hit_rect(cx - CW / 2, cy - 22 - 7, CW, 56) then
      reorder.over = (d.page - 1) * KN + i
      r.ImGui_DrawList_AddRect(dl, ox + u(cx - CW / 2 + 2), oy + u(cy - 22 - 7), ox + u(cx + CW / 2 - 2), oy + u(cy + 22),
        col(BLUE), u(4), 0, LNp)
    end
    local held = reorder and reorder.guid == d.guid and reorder.moved and reorder.i == (d.page - 1) * KN + i

    if not kn.src and state.FO.knob_choice(track, d, kn.p, cx, cy, CW - 10, enabled, kn.name) then
      text(cx, kn.label, uni and 3 or 1, held and BLUE or INK, uni and cy - 22 or cy - 22 - 1.25, "c")
      goto next_knob
    end
    do
    local v, live = knob_control(track, d, kn, cx, cy)
    text(cx, kn.label, uni and 3 or 1, held and BLUE or INK, uni and cy - 22 or cy - 22 - 1.25, "c")
    knob(cx, cy, v, kn.mode == "remote" and PALE or WHITE, live, live and kn.rng or nil)

    if link_drag and hit_circle(cx, cy, 16) then
      link_drag.target = { d = d, k = kn }
      r.ImGui_DrawList_AddCircle(dl, ox + u(cx), oy + u(cy), u(16), col(INK), 0, 2 * LNp)
    end

    if not kn.fv or kn.fv_v ~= v or kn.fv_m ~= (live ~= nil) then
      kn.fv_v, kn.fv_m = v, live ~= nil
      local ok, s
      if live then ok, s = r.TrackFX_FormatParamValueNormalized(track, d.fx, kn.p, v, "") end
      kn.fv = ok and s or select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, kn.p, ""))
    end
    text(cx, shorten(d, kn.fv, CW - 4, 3), 3, INK, cy + 18.5 - 0.5, "c")
    end
    ::next_knob::
  end
  for i, t in ipairs(d.toggles) do
    local px0 = uni and x0 + (d.knob_w - 68 * #d.toggles + 4) / 2 + (i - 1) * 68 or x0 + 8 + (i - 1) * 68
    local tmh = mod_of(track, d.fx, t)
    local on = get_user(track, d.fx, t.p, tmh) > 0.5
    if mouse.pressed and not drag and hit_rect(px0, tgy, 64, 14) then
      r.Undo_BeginBlock2(0)
      set_user(track, d.fx, t.p, tmh, on and 0 or 1); on = not on
      if not tmh then r.TrackFX_EndParamEdit(track, d.fx, t.p) end
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. ": " .. t.name, 2)
    end
    box(px0, tgy, 64, 14, on and ONC or WHITE)
    text(px0 + 32, t.label, 3, INK, tgy + 6, "c")
  end
end

function FN.meter(x0)
  local MWn = FN.out_w()
  box(x0, M, MWn, PH, WHITE); header(x0, MWn, INK)



  local inp = state.track and r.GetMediaTrackInfo_Value(state.track, "I_RECINPUT") or -1
  local armed = state.track and r.GetMediaTrackInfo_Value(state.track, "I_RECARM") == 1 and inp >= 0 and inp < 4096
  text(x0 + MWn / 2, armed and "IN" or "OUT", 1, WHITE, M + 8.5 - 1.5, armed and "C" or "c")

  local c, sp = ((u(x0) + LNp) + (u(x0 + MWn) - LNp)) / 2, u(14)
  local top, bot = M + 16 + 8 + 3, M + PH - 8 - 3
  for i = 1, out.nch do
    FN.dot_column(c + (i - (out.nch + 1) / 2) * sp, top, bot, 14, -36 + 3, 3, db(peak[i]), out.rms[i], out.hold[i], out.clip[i])
  end
  if mouse.pressed and not drag and hit_rect(x0, M, MWn, PH) then for i = 1, out.nch do out.clip[i] = false end end
end


local stats = { n = 0, sum = 0, max = 0 }
local dock_seen
local rack_docked = false
function FN.context_menu()

  if mouse.rpressed then r.ImGui_OpenPopup(ctx, "rackmenu"); state.xl.menu_list = nil; state.rp_list = nil end
  params_ui.menu_shown = false
  popup_style(true)
  local menu_open = r.ImGui_BeginPopup(ctx, "rackmenu")
  if not menu_open then popup_style(false) end
  if menu_open then
    params_ui.menu_shown = true
    r.ImGui_PushFont(ctx, fonts[1], SZ[1])
    for _, z in ipairs({ 1, 1.25, 1.5, 2 }) do
      if r.ImGui_MenuItem(ctx, ("Zoom %gx"):format(z), nil, Z == z) then set_zoom(z); r.SetExtState(EXT, "zoom", tostring(z), true) end
    end
    r.ImGui_Separator(ctx)
    for _, e in ipairs({ { "light", "Light colours" }, { "dark", "Dark colours" }, { "theme", "Colours of the REAPER theme" } }) do
      if r.ImGui_MenuItem(ctx, e[2], nil, FN.TH.name == e[1]) then FN.TH.next = e[1]; r.SetExtState(EXT, "theme", e[1], true) end
    end
    r.ImGui_Separator(ctx)
    if r.ImGui_MenuItem(ctx, state.FD.all() and "Unfold the rack" or "Fold the rack") then state.FD.set_all(not state.FD.all()) end
    r.ImGui_Separator(ctx)

    if FN.DIST and r.ImGui_MenuItem(ctx, "Use the APC40 mkII's DEVICE section", nil, FN.apc_on()) then
      if FN.apc_on() then state.APC.quit(); r.SetExtState(EXT, "apc40", "0", true) else r.SetExtState(EXT, "apc40", "1", true) end
    end
    if FN.apc_on() then
    r.ImGui_MenuItem(ctx, state.APC.status(), nil, false, false)
    if state.apc_err then r.ImGui_MenuItem(ctx, "APC40 error: " .. state.apc_err:sub(1, 80), nil, false, false) end
    if r.ImGui_MenuItem(ctx, "Send everything to the APC40 again") then state.APC.resend() end
    end
    r.ImGui_Separator(ctx)
    if state.track and r.ImGui_MenuItem(ctx, "Add level meters (after each device)") then add_level_meters(state.track) end
    if state.track and r.ImGui_MenuItem(ctx, "Remove level meters") then remove_level_meters(state.track) end

    if state.track and r.ImGui_MenuItem(ctx, "Add step sequencer") then
      if FN.install_fx("tobo_rack_seq.jsfx") then
        r.Undo_BeginBlock2(0)
        local f = r.TrackFX_AddByName(state.track, "JS:fx_rack_dock/tobo_rack_seq.jsfx", false, -1000)
        if f >= 0 then r.TrackFX_Show(state.track, f, 2) end
        r.Undo_EndBlock2(0, "Tobo FX Rack: add step sequencer", -1)
        state.sig = ""
      end
    end

    if state.track and r.ImGui_MenuItem(ctx, "Add tracker") then FN.add_tracker(state.track) end

    for _, e in ipairs({ { "Add note gate", "tobo_rack_notegate.jsfx", -1000 }, { "Add Dynameter", "tobo_rack_dynameter.jsfx", -1 } }) do
      if state.track and r.ImGui_MenuItem(ctx, e[1]) and FN.install_fx(e[2]) then
        r.Undo_BeginBlock2(0)
        local f = r.TrackFX_AddByName(state.track, "JS:fx_rack_dock/" .. e[2], false, e[3])
        if f >= 0 then r.TrackFX_Show(state.track, f, 2) end
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. e[1]:lower(), -1); state.sig = ""
      end
    end
    r.ImGui_Separator(ctx)


    if state.track then
      if r.ImGui_MenuItem(ctx, "Save rack preset...") then state.RP.open_save(state.track) end
      state.rp_list = state.rp_list or state.RP.list()
      if #state.rp_list == 0 then
        r.ImGui_MenuItem(ctx, "No rack presets yet", nil, false, false)
      elseif r.ImGui_BeginMenu(ctx, ("Rack presets (%d)"):format(#state.rp_list)) then
        for i, nm in ipairs(state.rp_list) do
          if r.ImGui_BeginMenu(ctx, nm .. "##rp" .. i) then
            if r.ImGui_MenuItem(ctx, "Insert as a new track") then state.RP.insert(state.track, nm); state.sig = "" end
            if r.ImGui_MenuItem(ctx, "Load onto this track (its FX and the rack)") then state.RP.replace(state.track, nm); state.sig = "" end
            r.ImGui_EndMenu(ctx)
          end
        end
        r.ImGui_EndMenu(ctx)
      end
      if state.RP.msg then r.ImGui_MenuItem(ctx, state.RP.msg, nil, false, false) end
    end
    r.ImGui_Separator(ctx)

    local xs = r.GetExtState(EXT, "xcarrier") == "send"
    if r.ImGui_MenuItem(ctx, "Links to other tracks: shared memory", nil, not xs) then r.SetExtState(EXT, "xcarrier", "memory", true) end
    if r.ImGui_MenuItem(ctx, "Links to other tracks: a send (exact when armed)", nil, xs) then r.SetExtState(EXT, "xcarrier", "send", true) end


    if state.track then
      state.xl.menu_list = state.xl.menu_list or state.xl.list(state.track)
      local L = state.xl.menu_list
      if #L == 0 then
        r.ImGui_MenuItem(ctx, "No links from this track to other tracks", nil, false, false)
      elseif r.ImGui_BeginMenu(ctx, ("Links from this track to other tracks (%d)"):format(#L)) then
        for i, e in ipairs(L) do
          if r.ImGui_MenuItem(ctx, "Remove: " .. e.label .. "##xl" .. i) then e.remove(); state.xl.menu_list = nil end
        end
        r.ImGui_EndMenu(ctx)
      end
    end
    r.ImGui_Separator(ctx)
    local docked = rack_docked

    local last = tonumber(r.GetExtState(EXT, "lastdock")) or -1
    if r.ImGui_MenuItem(ctx, docked and "Undock" or "Dock") then
      want_dock = docked and 0 or last; r.SetExtState(EXT, "dock", tostring(want_dock), true)
    end
    r.ImGui_PopFont(ctx)
    r.ImGui_EndPopup(ctx)
    popup_style(false)
  end
end





function FN.holds()
  local moved, changed = state.track ~= FN.h_track, state.sig ~= FN.h_sig
  if moved or changed then
    FN.h_track, FN.h_sig = state.track, state.sig
    local has = {}; for _, d in ipairs(state.devs) do has[d.guid] = true end
    if moved then reorder, link_drag = nil, nil end
    mv.xf_menu, state.xl.menu_list = nil, nil
    for _, f in ipairs(FXRACK_LET) do f(moved, has) end
  end
  if drag then
    local g = state.track and r.TrackFX_GetFXGUID(state.track, drag.fx)
    if not drag.gid then drag.gid, drag.tr = g, state.track end
    if not g or drag.gid ~= g or drag.tr ~= state.track then
      if drag.moved and not drag.mh and state.track == drag.tr and state.track then
        for f = 0, r.TrackFX_GetCount(state.track) - 1 do if r.TrackFX_GetFXGUID(state.track, f) == drag.gid then r.TrackFX_EndParamEdit(state.track, f, drag.p) end end
      elseif drag.moved and not drag.mh and drag.tr and r.ValidatePtr(drag.tr, "MediaTrack*") then r.TrackFX_EndParamEdit(drag.tr, drag.fx, drag.p) end
      drag = nil
    end
  end
end
function FN.apc_tick()
  if TEST then if not FXRACK_LIVE then state.APC.tick() end else
    local okA, eA = true, nil; if FN.apc_on() then okA, eA = pcall(state.APC.tick) end
    if not okA then state.apc_err = tostring(eA) end
  end
end
function FN.frame()
  local t0 = r.time_precise()
  local tr0 = r.time_precise()
  FN.TH.frame()
  FN.refresh(); FN.holds()



  FN.apc_tick()
  stats.ref = (stats.ref or 0) + r.time_precise() - tr0
  if want_dock then r.ImGui_SetNextWindowDockID(ctx, want_dock); want_dock = nil end
  r.ImGui_SetNextWindowSize(ctx, 900, u(PH + 2 * M) + 40, r.ImGui_Cond_FirstUseEver())
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_WindowBg(), col(DESK))
  r.ImGui_PushStyleColor(ctx, r.ImGui_Col_ChildBg(), col(DESK))
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 0, 0)
  local vis, open = r.ImGui_Begin(ctx, "Tobo FX Rack", true, r.ImGui_WindowFlags_NoScrollbar() | r.ImGui_WindowFlags_NoScrollWithMouse())
  r.ImGui_PopStyleVar(ctx)
  if vis then
    state.varw = state.FD.all() and 0 or state.V.width()
    local W, H = FN.content_size(state.devs)
    local now = r.time_precise(); local dt = gr_t and math.min(0.2, now - gr_t) or 0; gr_t = now
    rack_docked = r.ImGui_IsWindowDocked(ctx)
    state.LT.place()
    if r.ImGui_BeginChild(ctx, "rack", 0, 0, r.ImGui_ChildFlags_None(), r.ImGui_WindowFlags_HorizontalScrollbar()) then
      dl = r.ImGui_GetWindowDrawList(ctx); ox, oy = r.ImGui_GetCursorScreenPos(ctx); cur = nil; FN.LBo, FN.LB = FN.LB, {}
      FN.read_mouse()
      local track = state.track

      if mouse.pressed and FN.apc_on() then state.APC.touch() end
      if track then
        FN.meter_levels(track)
        local mw = state.FD.lw(state.macro_w(track))

        if mouse.pressed and hit_rect(M, M, mw, PH) then state.APC.select(hit_rect(M + PW, M, mw - PW, PH) and "macros2" or "macros") end
        if state.FD.all() then

          state.FD.strip(track, { guid = "macros", name = "MACRO" }, M, INK)
          state.FD.strip(track, { guid = "mod", name = "MOD" }, M + mw + GAP, INK)
        else
          state.hsrc = nil
          FN.macro_panel(track, M)
          state.V.panel(track, M + mw + GAP)
          FN.mod_panel(track, M + mw + GAP + state.varw)
        end
        state.hl_scan(track)
        state.CR.round()
        if state.APC.shown() == "macros" or state.APC.shown() == "macros2" then
          r.ImGui_DrawList_AddRect(dl, ox + u(M - 2), oy + u(M - 2), ox + u(M + mw + 2), oy + u(M + PH + 2), col(BLUE), u(5), 0, u(1.5))
        end
        local x = FN.layout(state.devs)
        local tp0 = r.time_precise()


        local oy0, my0 = oy, mouse.y
        local busy = drag ~= nil or reorder ~= nil or link_drag ~= nil
        mv.gpos, mv.wheel_used = mv.gpos or {}, nil



        local clipped
        local function enter(chain)
          local dy, vis, cx0, cx1 = 0, true, -1e9, 1e9
          for _, c in ipairs(chain) do
            local p = mv.gpos[c.g.key] or 0
            dy = dy + (c.row - p) * (PH + GAP)
            if math.abs(c.row - p) >= 1 then vis = false end
            cx0, cx1 = math.max(cx0, c.g.x - GAP - 5), math.min(cx1, c.g.x + c.g.colw)
          end
          oy, mouse.y = oy0 + u(dy), my0 - u(dy)
          clipped = #chain > 0 and vis
          if #chain > 0 then
            if not busy and not (my0 >= u(M) and my0 < u(M + PH) and mouse.x >= u(cx0) and mouse.x < u(cx1)) then mouse.y = -1e6 end
            if vis then r.ImGui_DrawList_PushClipRect(dl, ox + u(cx0), oy0 + u(M - 2.5), ox + u(cx1) + 1, oy0 + u(M + PH + 2.5), true) end
          end
          return vis
        end
        local function leave() if clipped then r.ImGui_DrawList_PopClipRect(dl) end; clipped = nil; oy, mouse.y = oy0, my0 end

        for _, d in ipairs(state.devs) do
          if d.frame_w then
            if enter(d.chain) then
              local p = math.max(0.5, 2.5 - (d.depth or 0))
              local fw = math.max(d.frame_w, d.g and d.col_w or 0)
              local fill = (d.depth or 0) % 2 == 0 and 0xd5dde6 or 0xc5d0db
              r.ImGui_DrawList_AddRectFilled(dl, ox + u(d.x - p), oy + u(M - p), ox + u(d.x + fw + p), oy + u(M + PH + p), col(fill), u(5))
              r.ImGui_DrawList_AddRect(dl, ox + u(d.x - p), oy + u(M - p), ox + u(d.x + fw + p), oy + u(M + PH + p), col(INK), u(5), 0, LNp)
            end
            leave()
          end
        end
        local xs, xw = r.ImGui_GetScrollX(ctx), r.ImGui_GetWindowWidth(ctx)
        for k, d in ipairs(state.devs) do
          if state.LT.rest(k, u(d.x - 4), u(d.x + math.max(d.pan_w or 0, dev_w(d)) + 4), xs, xw, busy or mouse.down or mouse.released) then
            if state.CG.on(d) and not state.FD.is(d) and r.TrackFX_GetEnabled(track, d.fx) then
              local ok, s = r.TrackFX_GetNamedConfigParm(track, d.fx, "GainReduction_dB")
              state.CG.tick(track, d, ok and math.abs(tonumber(s) or 0) or 0)
            end
          elseif enter(d.chain or {}) then
            local aw = (d.g and not d.frame_w and not state.FD.is(d)) and d.pan_w or dev_w(d)
            if mouse.pressed and hit_rect(d.x, M, aw, PH) then state.APC.select(d.guid) end
            FN.panel(track, d, k, d.x, dt)
            if not state.FD.is(d) and not r.TrackFX_GetEnabled(track, d.fx) then FN.off_veil(d.x, aw) end
            state.CR.round()

            if not state.FD.is(d) then state.FD.header_press(d, aw) end

            if state.APC.shown() == d.guid then
              r.ImGui_DrawList_AddRect(dl, ox + u(d.x - 2), oy + u(M - 2), ox + u(d.x + aw + 2), oy + u(M + PH + 2), col(BLUE), u(5), 0, u(1.5))
            end

            local pa = d.parent
            while pa and r.TrackFX_GetEnabled(track, pa.fx) do pa = pa.parent end
            if pa then
              local W = (d.g and not d.frame_w and not state.FD.is(d)) and d.pan_w or dev_w(d)
              r.ImGui_DrawList_AddRectFilled(dl, ox + u(d.x), oy + u(M), ox + u(d.x + W), oy + u(M + PH), (DESK << 8) | 0xa8, u(4))
            end
          end
          leave()
        end
        state.LT.seen()
        for _, g in ipairs(state.groups) do
          if enter(g.chain) then mv.group_scroll(g, dt, busy) end
          leave()
        end
        oy, mouse.y = oy0, my0
        stats.pan = (stats.pan or 0) + r.time_precise() - tp0
        state.CR.round()
        FN.meter(x)
        if TEST and TEST.draw then TEST.draw(x + FN.out_w() + GAP) end
      else
        text(M, "No track", 1, INK, M + 8)
      end
      if link_drag then

        r.ImGui_DrawList_AddLine(dl, ox + u(link_drag.hx), oy + u(link_drag.hy), ox + mouse.x, oy + mouse.y, col(INK), 2 * LNp)
        if mouse.released or not mouse.down then
          local tg = link_drag.target
          if tg then make_link(track, link_drag.src, tg.d, tg.k) end
          link_drag = nil
        else link_drag.target = nil end
      end
      if reorder then
        if (mouse.x - reorder.x) ^ 2 + (mouse.y - reorder.y) ^ 2 > u(4) ^ 2 then reorder.moved = true end
        if mouse.released or not mouse.down then
          if reorder.moved and reorder.over then
            for _, d in ipairs(state.devs) do if d.guid == reorder.guid then swap_knobs(d, reorder.i, reorder.over) end end
          end
          reorder = nil
        else reorder.over = nil end
      end
      if mouse.released and drag then







        if drag.moved then
          r.Undo_BeginBlock2(0)
          set_user(track, drag.fx, drag.p, drag.mh, drag.v)
          if not drag.mh then r.TrackFX_EndParamEdit(track, drag.fx, drag.p) end
          r.Undo_EndBlock2(0, "Tobo FX Rack: " .. drag.name, 2)
        end
        drag = nil
      end
      if cur then r.ImGui_PopFont(ctx); cur = nil end
      r.ImGui_Dummy(ctx, u(W), u(H))


      if not TEST and not r.ImGui_IsAnyItemActive(ctx) and r.ImGui_IsWindowFocused(ctx, r.ImGui_FocusedFlags_RootAndChildWindows()) and r.ImGui_IsKeyPressed(ctx, r.ImGui_Key_Space(), false) then
        r.Main_OnCommand(40044, 0)
      end
      FN.context_menu()
      if track then FN.listen_frame(track); FN.learn_frame(track); state.xl.tick(); FN.params_popup(track); FN.link_popup(track); state.LK.with_popup(track); state.LK.list_popup(track); state.MP.popup(track); EQG.popup(track); state.CG.popup(track); mv.K.popup(track); mv.K.shapes_popup(track); state.V.popup(track); state.V.macro_popup(track); mv.K.cc_popup(track); mv.N.popup(); mv.xf_popup(track); state.FO.popup(track); state.RP.popup(); state.DK.popup(track); mv.L.wave_popup(track) end
      r.ImGui_EndChild(ctx)
    end

    if not TEST and r.ImGui_IsWindowDocked(ctx) then
      local id = r.ImGui_GetWindowDockID(ctx)
      if id ~= dock_seen then dock_seen = id; r.SetExtState(EXT, "lastdock", tostring(id), true); r.SetExtState(EXT, "dock", tostring(id), true) end
    end

    r.ImGui_End(ctx)
  end
  r.ImGui_PopStyleColor(ctx, 2)
  FN.busy_ui = r.ImGui_IsAnyItemActive(ctx) or r.ImGui_IsPopupOpen(ctx, "", r.ImGui_PopupFlags_AnyPopup())
  state.LT.done()
  local dt = r.time_precise() - t0
  stats.n, stats.sum, stats.max = stats.n + 1, stats.sum + dt, math.max(stats.max, dt)
  if TEST and TEST.frame then TEST.frame(state, stats, drag, LOG) end


  if r.GetExtState(EXT, "quit") == "1" then r.DeleteExtState(EXT, "quit", false); open = false end

  if FXRACK_LIVE and FXRACK_LIVE.stop then open = false end




  if r.GetExtState(EXT, "geom_req") == "1" and ox then
    r.DeleteExtState(EXT, "geom_req", false)
    local t = { ("o %d %d z %g M %g PH %g PW %g GAP %g modx %g"):format(ox, oy, Z, M, PH, PW, GAP, M + state.FD.lw(state.macro_w(state.track)) + GAP + (state.varw or 0)) }
    for _, g in ipairs(state.groups or {}) do
      t[#t + 1] = ("g %g %d %s %s %s"):format(g.x, g.nrows, g.xsel and "1" or "0", state.ZN.open[g.key] and "1" or "0", g.key)
    end

    for _, d in ipairs(state.devs or {}) do if d.x then t[#t + 1] = ("d %d %g"):format(d.fx, d.x) end end
    r.SetExtState(EXT, "geom", table.concat(t, ";"), false)
  end
  if open then r.defer(mv.run) end
end

FXRACK = { theme = FN.TH, eqg = function() return EQG end, mod_shown = function(k) return mv.now[k + 1][1], mv.lead end, draw = { knob = knob, wave = FN.wave, label_box = label_box, center_text = function(...) return mv.center_text(...) end, wave_line = wave_line, wave_at = wave_at, wave_dot = wave_dot, dl = function() return dl end, col = col, ink = INK, white = WHITE,
    pale = PALE, blue = BLUE, onc = ONC, orange = ORANGE, desk = DESK, lnp = function() return LNp end },
  mod_set = mod_set, mp = mp, link_param = link_param, learn_start = function(k) learn = { src = k, sig = select(4, FN.touched()) } end,
  learning = function() return learn end, make_link = make_link, unlink = unlink, set_range = set_range, macros = macros, PW = PW,
  open_link = function(guid, p) link_ui.open = { guid = guid, p = p } end, dev_w = function(d) return dev_w(d) end, swap_knobs = swap_knobs, save_order = save_order, kn_save = kn_save, KN = KN,
  set_page = function(d, pg) pages[d.guid] = pg; FN.page_knobs(d) end, set_override = set_override, start_listen = start_listen, cands = function() return cands end,
  listening = function() return listen ~= nil end, open_params = function(guid) params_ui.open = guid end, params_shown = function() return params_ui.shown end, menu_shown = function() return params_ui.menu_shown end,
  origin = function() return ox, oy end, rclicks = function() return params_ui.rclicks or 0 end,
  set_zoom = function(z) set_zoom(z) end,
  mouse_pos = function() return r.ImGui_GetMousePos(ctx) end, out = out, views = { dot_column = FN.dot_column, dot_columns = FN.dot_columns, bar = FN.view_bar, led = FN.view_led, number = FN.view_number, cell = FN.view_cell, vu = FN.vu_meter, box = box, header = header, text = text }, stats = stats, state = state, gr_s = gr_s, add_level_meters = add_level_meters, remove_level_meters = remove_level_meters, base_get = base_get, base_set = base_set, mod_of = mod_of, set_user = set_user, mv = mv, content_h = function() local _, h = FN.content_size(state.devs); return h end, units = { M = M, PW = PW, GAP = GAP, CW = CW, PH = PH }, u = function(v) return u(v) end }
FXRACK.knob_y0 = FN.knob_y0
FXRACK.plain_rows, FXRACK.plain_x = FN.plain_rows, FN.plain_x
FXRACK.add_tracker = FN.add_tracker
FXRACK.link_ui = link_ui
FXRACK.select_mod = function(k) mod_sel = k end

mv.run = function()
  if state.LT.skip() then r.defer(mv.run); return end
  if not (TEST and TEST.error) then return FN.frame() end
  local ok, e = xpcall(FN.frame, debug.traceback)
  if not ok then TEST.error(e) end
end
r.defer(mv.run)

r.atexit(function() if state.APC and not FXRACK_LIVE then state.APC.quit() end end)
