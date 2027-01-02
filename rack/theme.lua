-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)


















return function(r, name)
  local T = { name = name or "light", DESK = 0x333333, LIGHT = 0xe6e6e6, DARK = 0x1c1c1c, BLOCK = 0x5f656b, RIM = 0x9aa0a6, SCREEN = 0x26292c, EDGE = 0x8b9197, ON = 0x36b58a }
  local on, hold, px = T.name ~= "light", 0, 1.5
  local LO, TA, TB, FAM, WH, NEED = 0.37, 0, 0, "dark", 1, 1
  local floor, max, min, abs = math.floor, math.max, math.min, math.abs


  local function lin(v) v = v / 255; return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  local function gam(v) v = v <= 0.0031308 and v * 12.92 or 1.055 * v ^ (1 / 2.4) - 0.055; return floor(max(0, min(1, v)) * 255 + 0.5) end
  local function lab(c)
    local R, G, B = lin(c >> 16 & 255), lin(c >> 8 & 255), lin(c & 255)
    local l, m, s = (0.4122214708 * R + 0.5363325363 * G + 0.0514459929 * B) ^ (1 / 3), (0.2119034982 * R + 0.6806995451 * G + 0.1073969566 * B) ^ (1 / 3),
      (0.0883024619 * R + 0.2817188376 * G + 0.6299787005 * B) ^ (1 / 3)
    return 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
      0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
  end
  local function rgb(L, a, b)
    local l, m, s = (L + 0.3963377774 * a + 0.2158037573 * b) ^ 3, (L - 0.1055613458 * a - 0.0638541728 * b) ^ 3, (L - 0.0894841775 * a - 1.2914855480 * b) ^ 3
    return gam(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s) << 16 | gam(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s) << 8
      | gam(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
  end
  local function lum(c) return 0.2126 * lin(c >> 16 & 255) + 0.7152 * lin(c >> 8 & 255) + 0.0722 * lin(c & 255) end
  local function ratio(a, b) a, b = lum(a), lum(b); return (max(a, b) + 0.05) / (min(a, b) + 0.05) end
  T.ratio = ratio


  local function map(c, role)

    if NEED > 1 and c == 0xcfe0ea then return FAM == "light" and rgb(0.79, TA - 0.012, TB - 0.016) or rgb(0.55, TA, TB) end
    if FAM == "light" then
      if c == 0xe4e9ef then return T.DESK end
      if c == 0xffffff and role ~= "area" then return c end
      local L, a, b = lab(c)
      if L < 0.75 or (a * a + b * b) ^ 0.5 > 0.03 then return c end
      return rgb(L * WH, a * 0.5 + TA, b * 0.5 + TB)
    end
    if c == 0xe4e9ef then return T.DESK end
    if c == 0xffffff and role ~= "area" then return T.LIGHT end
    if c == 0x3ddc97 and role ~= "line" then return T.ON end
    local L, a, b = lab(c)
    local C = (a * a + b * b) ^ 0.5
    if role == "face" and C >= 0.055 and L <= 0.8 then return rgb(min(L, 0.52), a * 0.68, b * 0.68) end

    if (role == "area" or role == "small") and L > 0.6 and C >= 0.03 and C < 0.14 then
      local s = C / 0.14
      return rgb((LO + (0.92 - LO) * min(1, (1 - L) / 0.755) ^ 0.8) * (1 - s) + min(L, 0.62) * s, a * 0.95 + TA * (1 - s), b * 0.95 + TB * (1 - s))
    end
    if C < 0.055 or (L > 0.8 and C < 0.09) then
      if L < 0.2 then return c end
      if role == "area" and L < 0.36 then return T.BLOCK end
      local x = min(1, (1 - L) / 0.755)
      local k = L > 0.8 and 0.9 or 0.3
      return rgb(LO + (0.92 - LO) * x ^ 0.8, a * k + TA * (1 - 0.7 * x), b * k + TB * (1 - 0.7 * x))
    end
    local to = role ~= "line" and max(L, 0.505) or max(L, 0.5 + 0.38 * L)
    local k = C > 0.15 and 0.92 or 1
    return rgb(to, a * k, b * k)
  end
  local memo, count = {}, 0
  local function forget() memo, count = { area = {}, line = {}, small = {}, face = {} }, 0 end
  forget()

  local function get(c, role)
    local m = memo[role][c]
    if m then return m end
    if count > 20000 then forget() end
    count = count + 1
    m = map(c >> 8 & 0xffffff, role) << 8 | (c & 255)
    memo[role][c] = m
    return m
  end




  local N = 32
  local RX0, RY0, RX1, RY1, RC, at = {}, {}, {}, {}, {}, 0
  for i = 0, N - 1 do RX0[i], RY0[i], RX1[i], RY1[i], RC[i] = 1, 1, 0, 0, 0 end
  local DX0, DY0, DX1, DY1, nd = {}, {}, {}, {}, 0
  local function under(x0, y0, x1, y1, c)
    if c & 255 < 200 then return end
    at = (at + 1) % N
    RX0[at], RY0[at], RX1[at], RY1[at], RC[at] = x0, y0, x1, y1, c >> 8
  end
  local function ground(x, y)
    for i = 0, N - 1 do
      local k = (at - i) % N
      if x >= RX0[k] and x <= RX1[k] and y >= RY0[k] and y <= RY1[k] then return RC[k] end
    end
  end
  local function dark_at(x, y)
    for i = nd, 1, -1 do if x >= DX0[i] and x <= DX1[i] and y >= DY0[i] and y <= DY1[i] then return true end end
    return false
  end
  local pair = {}

  local function mark(x, y, c)
    if nd > 0 and dark_at(x, y) then return c end
    local m = get(c, "line")
    if c & 255 < 200 then return m end
    local g = ground(x, y) or NEED > 1 and map(0xffffff, "area")
    if not g then return m end
    local key = (c >> 8) << 24 | g
    local v = pair[key]
    if not v then
      v = m >> 8

      local R, G, B = c >> 24 & 255, c >> 16 & 255, c >> 8 & 255
      local need = c >> 8 == 0xffffff and 3 or (c >> 8 == 0x0d2233 or max(R, G, B) - min(R, G, B) > 70) and 4.5 or max(1.9 * NEED, min(3.6 * NEED, ratio(c >> 8, 0xf0f1f3) * 1.25 * NEED))
      if ratio(v, g) < need then
        local to = ratio(T.LIGHT, g) >= ratio(T.DARK, g) and T.LIGHT or T.DARK
        for k = (c >> 8 == 0xffffff or c >> 8 == 0x0d2233) and 6 or 1, 6 do
          local q = 0
          for s = 0, 16, 8 do local m0 = v >> s & 255; q = q | floor(m0 + ((to >> s & 255) - m0) * k / 6 + 0.5) << s end
          if k == 6 or ratio(q, g) >= need then v = q; break end
        end
      end
      pair[key] = v
    end
    return v << 8 | (c & 255)
  end

  local isdark = setmetatable({}, { __index = function(s, c)
    local L, a, b = lab(c)
    local v = L < 0.36 and (a * a + b * b) ^ 0.5 < 0.055
    rawset(s, c, v); return v
  end })


  local function go() return on and hold == 0 end
  local function wrap(nm, f) local k = "ImGui_" .. nm; local real = r[k]; if real then r[k] = f(real) end end
  local function rect(x0, y0, x1, y1, c, rnd, flags)
    local w, h, q = x1 - x0, y1 - y0, c >> 8
    if nd > 0 and dark_at((x0 + x1) / 2, (y0 + y1) / 2) then
      if q ~= 0xffffff or w < 24 * px or h < 24 * px then return c end
      nd = nd - 1
    end
    if (w < 3 * px or h < 3 * px) and w < 12 * px and h < 12 * px and (q == 0xffffff or isdark[q]) then return mark((x0 + x1) / 2, (y0 + y1) / 2, c) end
    if FAM == "light" then
      if c & 255 >= 200 and isdark[q] and q ~= 0x0d2233 and (w > 16 * px or h > 16 * px) then
        nd = nd + 1; DX0[nd], DY0[nd], DX1[nd], DY1[nd] = x0, y0, x1, y1; return c
      end
      c = get(c, "area"); if w > 5 * px and h > 5 * px then under(x0, y0, x1, y1, c) end
      return c
    end
    if c & 255 >= 200 and isdark[q] then
      local big = w > 24 * px and h > 24 * px
      if q == 0x0d2233 and big and (rnd or 0) == 0 or q ~= 0x0d2233 and (w > 16 * px or h > 16 * px) then
        nd = nd + 1; DX0[nd], DY0[nd], DX1[nd], DY1[nd] = x0, y0, x1, y1
        return T.SCREEN << 8 | (c & 255)
      end


      if q == 0x0d2233 and (rnd or 0) > 0 and not flags and h < 15 * px and h > 5 * px then c = T.EDGE << 8 | (c & 255)
      else c = get(c, (w < 5 * px or h < 5 * px or (rnd or 0) == 0) and "small" or "area") end
    elseif q == 0xffffff then
      c = get(c, "area")
    else
      c = get(c, (w < 5 * px or h < 5 * px) and "small" or "area")
    end
    if w > 5 * px and h > 5 * px then under(x0, y0, x1, y1, c) end
    return c
  end
  wrap("DrawList_AddRectFilled", function(f) return function(d, x0, y0, x1, y1, c, rnd, ...)
    if go() then c = rect(x0, y0, x1, y1, c, rnd, ...) end
    if rnd then return f(d, x0, y0, x1, y1, c, rnd, ...) end
    return f(d, x0, y0, x1, y1, c)
  end end)
  wrap("DrawList_AddRectFilledMultiColor", function(f) return function(d, x0, y0, x1, y1, a, b, c, e)
    if go() and not dark_at(x0, y0) then a, b, c, e = get(a, "area"), get(b, "area"), get(c, "area"), get(e, "area") end
    return f(d, x0, y0, x1, y1, a, b, c, e)
  end end)
  wrap("DrawList_AddCircleFilled", function(f) return function(d, x, y, rad, c, ...)
    if go() and not dark_at(x, y) then

      local q = c >> 8
      if q == 0xffffff then c = get(c, "area")
      elseif FAM == "light" then c = get(c, "area")
      elseif rad > 6 * px then c = q == 0x0d2233 and (T.RIM << 8 | (c & 255)) or get(c, "face")
      else c = get(c, "small") end
      under(x - rad * 0.8, y - rad * 0.8, x + rad * 0.8, y + rad * 0.8, c)
    end
    return f(d, x, y, rad, c, ...)
  end end)
  wrap("DrawList_AddText", function(f) return function(d, x, y, c, s, ...)
    if go() then c = mark(x + 2, y + 5 * px, c) end
    return f(d, x, y, c, s, ...)
  end end)

  wrap("DrawList_AddLine", function(f) return function(d, a, b, e, g, c, ...)
    if go() then
      if abs(e - a) > 24 * px or abs(g - b) > 24 * px then
        if not dark_at((a + e) / 2, (b + g) / 2) then c = get(c, c >> 8 == 0xffffff and "area" or "line") end
      else c = mark((a + e) / 2, (b + g) / 2, c) end
    end
    return f(d, a, b, e, g, c, ...)
  end end)
  wrap("DrawList_AddRect", function(f) return function(d, a, b, e, g, c, ...)
    if go() and not dark_at(a + 1, b + 1) then c = get(c, "line") end
    return f(d, a, b, e, g, c, ...)
  end end)
  wrap("DrawList_AddCircle", function(f) return function(d, x, y, rad, c, ...)
    if go() and not dark_at(x, y) then c = get(c, "line") end
    return f(d, x, y, rad, c, ...)
  end end)
  wrap("DrawList_AddTriangle", function(f) return function(d, a, b, e, g, h, i, c, ...)
    if go() and not dark_at(a, b) then c = get(c, "line") end
    return f(d, a, b, e, g, h, i, c, ...)
  end end)
  wrap("DrawList_AddTriangleFilled", function(f) return function(d, a, b, e, g, h, i, c, ...)
    if go() then c = mark((a + e + h) / 3, (b + g + i) / 3, c) end
    return f(d, a, b, e, g, h, i, c, ...)
  end end)

  wrap("DrawList_AddPolyline", function(f) return function(d, p, c, ...)
    if go() and not (nd > 0 and dark_at(p[1], p[2])) then c = get(c, "line") end
    return f(d, p, c, ...)
  end end)
  for _, nm in ipairs({ "AddConvexPolyFilled", "AddConcavePolyFilled" }) do
    wrap("DrawList_" .. nm, function(f) return function(d, p, c, ...)
      if go() and not (nd > 0 and dark_at(p[1], p[2])) then c = get(c, "area") end
      return f(d, p, c, ...)
    end end)
  end
  local ax, ay, ar = 0, 0, 0
  wrap("DrawList_PathArcTo", function(f) return function(d, x, y, rad, ...) ax, ay, ar = x, y, rad; return f(d, x, y, rad, ...) end end)
  wrap("DrawList_PathStroke", function(f) return function(d, c, ...)
    if go() then c = ar < 6 * px and mark(ax, ay, c) or get(c, "line") end
    return f(d, c, ...)
  end end)
  wrap("DrawList_AddImageQuad", function(f) return function(d, im, a, b, e, g, h, i, j, k, l, m, n, o, p, q, s, t, c, ...)
    if go() and c then c = get(c, "line") end
    if c then return f(d, im, a, b, e, g, h, i, j, k, l, m, n, o, p, q, s, t, c, ...) end
    return f(d, im, a, b, e, g, h, i, j, k, l, m, n, o, p, q, s, t)
  end end)
  local text_col, mark_col, border = r.ImGui_Col_Text(), r.ImGui_Col_CheckMark(), r.ImGui_Col_Border()
  wrap("PushStyleColor", function(f) return function(x, i, c, ...)
    if go() then c = get(c, (i == text_col or i == mark_col) and "line" or i == border and "area" or "area") end
    return f(x, i, c, ...)
  end end)


  local DARKS = { DESK = T.DESK, BLOCK = T.BLOCK, RIM = T.RIM, SCREEN = T.SCREEN, EDGE = T.EDGE }
  local seen

  function T.round(bg)
    for k, v in pairs(DARKS) do T[k] = v end
    LO, TA, TB, FAM, WH, NEED = 0.37, 0, 0, "dark", 1, 1
    if bg then
      local L, a, b = lab(bg)
      local C = (a * a + b * b) ^ 0.5
      local k = C > 1e-6 and min(C, 0.02) / C or 0
      TA, TB = a * k, b * k; NEED = 1.25; T.DESK = bg
      if L < 0.62 then
        LO = max(0.26, min(0.335, L + 0.04))
        local function g(l) return rgb(l, TA, TB) end
        T.BLOCK, T.RIM, T.EDGE, T.SCREEN = g(LO + 0.17), g(0.72), g(0.68), g(max(0.15, LO - 0.1))
      else
        FAM, WH = "light", 0.99; TA, TB = TA * 0.3, TB * 0.3
      end
    end
    T.dark = on and FAM == "dark"
    forget(); pair = {}
  end
  local function theme_bg()
    if FXRACK_THEME_BG then return FXRACK_THEME_BG end
    local R, G, B = r.ColorFromNative(r.GetThemeColor("col_main_bg2", 0) & 0xffffff)
    return R << 16 | G << 8 | B
  end
  local function look()
    local bg = T.name == "theme" and theme_bg() or nil
    if bg ~= seen then seen = bg; T.round(bg) end
  end
  function T.set(n) T.name = (n == "dark" or n == "theme") and n or "light"; on = T.name ~= "light"; seen = nil; T.round(nil); look() end
  function T.zoom(z) px = z end
  local tick = 0
  function T.raw(v) hold = max(0, hold + (v and 1 or -1)) end
  function T.frame() hold = 0; nd = 0; if T.next then T.set(T.next); T.next = nil end; tick = tick + 1; if on and tick % 15 == 0 then look() end end
  T.set(T.name)
  return T
end
