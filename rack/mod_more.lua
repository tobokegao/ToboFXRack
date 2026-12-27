-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)



return function(H)
  local r = reaper
  local u = H.u
  local N = {}
  local function G(track, fx, p) return (r.TrackFX_GetParam(track, fx, p)) end
  local function set(track, fx, k, list, label)
    r.Undo_BeginBlock2(0)
    for p, v in pairs(list) do r.TrackFX_SetParam(track, fx, p, v) end
    r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d %s"):format(k + 1, label), -1)
  end
  local function xp(k, j) return 220 + 7 * k + j end
  local function pp(k, i) return 150 + 18 * k + i end
  N.pp = pp


  local drop = nil
  function N.drop(id, x, y, w, h, text, items, cur, pick)
    H.box(x, y, w, h, H.WHITE)
    H.label_box(x, y, w - 9, h, text, 3, H.INK)
    local ox, oy = H.ox(), H.oy()
    local cx, cy = ox + math.floor(u(x + w - 7)) + 0.5, oy + math.floor(u(y + h / 2)) + 0.5
    local s = math.max(2, math.floor(u(2.5)))
    local tl, tt = math.floor(cx - u(2.5) + 0.5), math.floor(cy - u(1.5) + 0.5); r.ImGui_DrawList_AddTriangleFilled(H.dl(), tl, tt, tl + u(5), tt, tl + u(2.5), tt + u(3), H.col(H.INK))
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, h) then
      drop = { id = id, X = ox + u(x), top = oy + u(y), bottom = oy + u(y + h), W = u(x + w) - u(x), shown = false }
      H.mouse.pressed = false
    end
    if drop and drop.id == id then drop.items, drop.cur, drop.pick = items, cur, pick end
  end

  function N.open_list(id, x, y, w, h, W, items, cur, pick)
    drop = { id = id, X = H.ox() + u(x), top = H.oy() + u(y), bottom = H.oy() + u(y + h), W = u(W), shown = false, items = items, cur = cur, pick = pick }
  end
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) drop = nil end
  function N.popup()
    if not drop or not drop.items then return end
    local ctx = H.ctx()
    if not drop.shown then r.ImGui_OpenPopup(ctx, "moddrop"); drop.shown = true end
    local _, st, sr, sb = r.my_getViewport(0, 0, 0, 0, drop.X, drop.top, drop.X, drop.top, true)

    local n = #drop.items
    local cols = n > 12 and math.ceil(n / 10) or 1
    local rows, gap, w = math.ceil(n / cols), u(4), math.max(u(48), drop.W)

    for _, it in ipairs(drop.items) do w = math.max(w, math.ceil((r.ImGui_CalcTextSize(ctx, it[2]))) + 2 * u(4)) end
    N.pop_w = w
    if cols > 1 then drop.X = math.max(0, math.min(drop.X, sr - cols * w - (cols + 3) * gap)) end
    if drop.top > (st + sb) / 2 then r.ImGui_SetNextWindowPos(ctx, drop.X, drop.top, r.ImGui_Cond_Appearing(), 0, 1)
    else r.ImGui_SetNextWindowPos(ctx, drop.X, drop.bottom, r.ImGui_Cond_Appearing()) end
    H.popup_style(true)
    if r.ImGui_BeginPopup(ctx, "moddrop") then
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      if cols > 1 then r.ImGui_BeginGroup(ctx) end
      for i, it in ipairs(drop.items) do
        if cols > 1 and i > 1 and (i - 1) % rows == 0 then r.ImGui_EndGroup(ctx); r.ImGui_SameLine(ctx, 0, gap); r.ImGui_BeginGroup(ctx) end
        if H.pill(pdl, "md" .. it[1], it[2], w, it[1] == drop.cur, H.BLUE) then
          if it[1] ~= drop.cur then drop.pick(it[1], it[2]) end
          r.ImGui_CloseCurrentPopup(ctx)
        end
      end
      if cols > 1 then r.ImGui_EndGroup(ctx) end
      N.pop_size = { r.ImGui_GetWindowSize(ctx) }; N.pop_pos = { r.ImGui_GetWindowPos(ctx) }
      r.ImGui_EndPopup(ctx)
    else
      drop = nil
    end
    H.popup_style(false)
  end
  N.drop_id = function() return drop and drop.id end
  N.drop_pick = function(v) if drop and drop.items then for _, it in ipairs(drop.items) do if it[1] == v then drop.pick(v, it[2]) end end; drop = nil end end


  local FULL = 1030301
  local function unpack3(v)
    v = math.floor(v + 0.5)
    if v < 1 or v > FULL then return 50, 50, 50 end
    v = v - 1
    return v % 101, (v // 101) % 101, v // 10201
  end

  function N.sget(track, fx, k, i)
    if i < 16 then return G(track, fx, H.mp(k, 16 + i)) end
    local j = i - 16
    return (select(j % 3 + 1, unpack3(G(track, fx, pp(k, j // 3))))) / 100
  end
  function N.sset(track, fx, k, i, v)
    if i < 16 then r.TrackFX_SetParam(track, fx, H.mp(k, 16 + i), v); return end
    local j = i - 16
    local t = { unpack3(G(track, fx, pp(k, j // 3))) }
    t[j % 3 + 1] = math.max(0, math.min(100, math.floor(v * 100 + 0.5)))
    r.TrackFX_SetParam(track, fx, pp(k, j // 3), 1 + t[1] + 101 * t[2] + 10201 * t[3])
  end

  function N.clear_steps(track, fx, k)
    local DEF = { [0] = 384484101, 388327021, 384487941 }
    local packed = false
    for i = 0, 15 do local v = G(track, fx, pp(k, i)); if v >= 1 and v <= FULL then packed = true end end
    if packed then for i = 0, 15 do r.TrackFX_SetParam(track, fx, pp(k, i), DEF[i] or 0) end end
  end
  function N.randomize(track, fx, k, n)
    r.Undo_BeginBlock2(0)
    for i = 0, n - 1 do N.sset(track, fx, k, i, math.random(0, 100) / 100) end
    r.Undo_EndBlock2(0, ("Tobo FX Rack: Mod %d random steps"):format(k + 1), -1)
  end
  N.spage = {}

  function N.step_more(track, fx, k, ex, ew, L)
    local dir = math.floor(G(track, fx, xp(k, 1)) + 0.5)
    if dir > 3 then dir = 0 end
    local hd = H.choice_row(ex, H.M + 79, ew, 14, { "Fwd", "Back", "Ping", "Rnd" }, dir + 1, { true, true, true, true })
    if hd and hd - 1 ~= dir then set(track, fx, k, { [xp(k, 1)] = hd - 1 }, "order " .. ({ "forward", "backward", "there and back", "random" })[hd]) end
    local y = H.M + 103
    H.text(ex + 2, "Back to step 1 at", 3, H.INK, y + 5)
    local src = math.floor(G(track, fx, xp(k, 5)) + 0.5)
    local mac = src >= 3 and "M" .. (src - 2) or "Mac"
    H.box(ex, y + 12, 18, 14, H.WHITE); H.label_box(ex, y + 12, 18, 14, "R", 3, H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(ex, y + 12, 18, 14) then L.retrigger(track, fx, k); H.mouse.pressed = false end
    local sel = src >= 3 and 4 or src + 1
    local ht = H.choice_row(ex + 22, y + 12, ew - 22, 14, { "Off", "Note", "Onset", mac }, sel, { true, true, true, true })
    if ht then
      local v = ht - 1
      if ht == 4 then v = src >= 3 and (src - 2) % 8 + 3 or 3 end
      if v ~= src then set(track, fx, k, { [xp(k, 5)] = v }, "retrigger " .. (({ "off", "note", "onset" })[v + 1] or ("macro " .. (v - 2)))) end
    end
    if src == 2 then L.thresh_bar(track, fx, k, ex, y + 31, ew) end
  end



  local RATIO = { [0] = "1/4", "1/3", "1/2", "1", "2", "3", "4", "8" }
  local RV = { [0] = 1 / 4, 1 / 3, 1 / 2, 1, 2, 3, 4, 8 }
  local SUM = { [0] = "Off", "+", "-", "x", "Min", "Max" }
  local W2N = { [0] = "Sine", "Triangle", "Saw", "Square", nil, "Down" }
  function N.w2_get(track, fx, k)
    local v = math.floor(G(track, fx, pp(k, 15)) + 0.5)
    if v < 1 or v > 527514112 or G(track, fx, pp(k, 14)) >= 1 then return { w = 0, sum = 0, ratio = 3, am = 100, ph = 0, wd = 50 } end
    v = v - 1
    local t = {}
    t.w = v % 8; v = v // 8; t.sum = v % 8; v = v // 8; t.ratio = v % 8; v = v // 8
    t.am = v % 101; v = v // 101; t.ph = v % 101; t.wd = v // 101
    return t
  end
  function N.w2_pack(t)
    if t.sum == 0 and t.wd == 50 then return 0 end
    return 1 + t.w + 8 * (t.sum + 8 * (t.ratio + 8 * (t.am + 101 * (t.ph + 101 * math.max(1, math.min(99, t.wd))))))
  end
  function N.wave2(w, q)
    q = q - math.floor(q)
    if w == 0 then return -math.cos(2 * math.pi * q) elseif w == 1 then return q < 0.5 and 4 * q - 1 or 3 - 4 * q
    elseif w == 2 then return 2 * q - 1 elseif w == 3 then return q < 0.5 and 1 or -1 end
    return 1 - 2 * q
  end

  function N.mix2(t2, v, t)
    if not t2 or t2.sum == 0 then return v end
    local a, b, c = 2 * v - 1, N.wave2(t2.w, t * RV[t2.ratio] + t2.ph / 100), t2.am / 100
    local m = t2.sum
    local y = m == 1 and a + c * b or m == 2 and a - c * b or m == 3 and a * (1 - c + c * b) or m == 4 and a + c * (math.min(a, b) - a) or a + c * (math.max(a, b) - a)
    return 0.5 + 0.5 * math.max(-1, math.min(1, y))
  end

  function N.wave2_page(track, fx, k, ex, ew, cy, name)
    local t = N.w2_get(track, fx, k)
    local y = H.M + 79
    local function change(key, v, label) t[key] = v; set(track, fx, k, { [pp(k, 15)] = N.w2_pack(t) }, label) end
    local ws, ss, rs = {}, {}, {}
    for _, w in ipairs({ 0, 1, 2, 5, 3 }) do ws[#ws + 1] = { w, W2N[w] } end
    for i = 0, 5 do ss[#ss + 1] = { i, SUM[i] == "Off" and "Off" or ({ "Add", "Subtract", "Multiply", "Smaller", "Larger" })[i] } end
    for i = 0, 7 do rs[#rs + 1] = { i, "x " .. RATIO[i] } end
    N.drop("w2sum" .. k, ex, y, 52, 14, ss[t.sum + 1][2], ss, t.sum, function(v, s) change("sum", v, "second wave: " .. s:lower()) end)
    N.drop("w2wave" .. k, ex + 55, y, 48, 14, W2N[t.w] or "?", ws, t.w, function(v, s) change("w", v, "second wave " .. s:lower()) end)
    N.drop("w2ratio" .. k, ex + 106, y, 38, 14, "x " .. RATIO[t.ratio], rs, t.ratio, function(v, s) change("ratio", v, "second wave's rate " .. s) end)
    local off = t.sum == 0
    local function kn(x, key, label, txt, pale)
      H.text(x, label, 1, pale and 0x8fa2b0 or H.INK, cy - 22 - 1.25, "c")
      H.mod_knob(track, fx, pp(k, 15), x, cy, t[key] / 100, function(pos)
        local v = math.floor(pos * 100 + 0.5)
        local q = {}; for a, b in pairs(t) do q[a] = b end
        q[key] = key == "wd" and math.max(1, math.min(99, v)) or v
        return N.w2_pack(q) / 800000000, v / 100
      end, name .. ": " .. label, key)
      H.text(x, txt, 3, pale and 0x8fa2b0 or H.INK, cy + 18.5 - 0.5, "c")
    end
    kn(ex + 24, "am", "Amount", t.am .. " %", off)
    kn(ex + 72, "ph", "Phase", math.floor(t.ph * 3.6 + 0.5) .. " deg", off)
    kn(ex + 120, "wd", "Width", t.wd .. " %")
  end


  local MM = { [0] = "A x B", "A + B", "A - B", "Smaller", "Larger", "Mean" }
  local MS = { [0] = "x", "+", "-", "min", "max", "avg" }
  local function mread(track, fx, k)
    local function P(f) return G(track, fx, H.mp(k, f)) end
    return { a = math.floor(P(16) * 12 + 0.5), b = math.floor(P(17) * 12 + 0.5), m = math.floor(P(18) * 5 + 0.5), ca = P(19), cb = P(20), mid = P(21) >= 0.5 }
  end
  N.math_read = mread
  local function sname(i, short)
    if i == 0 then return short and "1" or "Fixed 1" end
    if i <= 4 then return (short and "" or "Mod ") .. i end
    return (short and "M" or "Macro ") .. (i - 4)
  end
  local function sval(track, fx, i, k) return i == 0 and 1 or i == k + 1 and 0 or G(track, fx, i <= 4 and 7 + i or i - 5) end

  function N.math_start(track, fx, k)
    local a = 5
    for i = 0, 3 do if i ~= k and G(track, fx, H.mp(i, 0)) >= 1 then a = i + 1; break end end
    local b = a == 5 and 6 or 5
    for f, v in pairs({ [16] = a / 12, [17] = b / 12, [18] = 0, [19] = 1, [20] = 1, [21] = 0 }) do r.TrackFX_SetParam(track, fx, H.mp(k, f), v) end
  end
  function N.math_tile(track, fx, k, tx, ty)
    H.hist_line(k, tx + 3, ty + 13, 42, 32, H.INK, nil, 2.7)
    local s = mread(track, fx, k)
    H.text(tx + 5, sname(s.a, true) .. " " .. MS[s.m] .. " " .. sname(s.b, true), 3, H.INK, ty + 54)
  end
  function N.math(track, fx, k, ex, ew, cy, name)
    local s = mread(track, fx, k)
    local hm = H.choice_row(ex + 60, H.M + H.mY[1], ew - 60, 13, { "0 .. 1", "+ / -" }, s.mid and 2 or 1, { true, true })
    if hm and (hm == 2) ~= s.mid then H.mod_set(track, k, 21, hm == 2 and 1 or 0, hm == 2 and "around the middle" or "0 to 1") end
    H.hist_line(k, ex, H.M + H.mY[2], ew, H.mY[3], H.INK, 1.5 * H.LNp(), 3.3)
    local y = H.M + 79
    local src, sums = {}, {}
    for i = 0, 12 do if i ~= k + 1 then src[#src + 1] = { i, sname(i) } end end
    for i = 0, 5 do sums[#sums + 1] = { i, MM[i] } end
    N.drop("mtha" .. k, ex, y, 48, 14, sname(s.a), src, s.a, function(v, t) H.mod_set(track, k, 16, v / 12, "A " .. t) end)
    N.drop("mthm" .. k, ex + 51, y, 42, 14, MM[s.m], sums, s.m, function(v, t) H.mod_set(track, k, 18, v / 5, t) end)
    N.drop("mthb" .. k, ex + 96, y, 48, 14, sname(s.b), src, s.b, function(v, t) H.mod_set(track, k, 17, v / 12, "B " .. t) end)
    local function kn(x, f, label, txt)
      H.text(x, label, 1, H.INK, cy - 22 - 1.25, "c")
      H.knob(x, cy, H.knob_control(track, { fx = fx, name = name }, { p = H.mp(k, f), name = label }, x, cy), H.WHITE)
      H.text(x, txt, 3, H.INK, cy + 18.5 - 0.5, "c")
    end
    kn(ex + 24, 19, "A", ("%d %% (%.2f)"):format(math.floor(s.ca * 100 + 0.5), sval(track, fx, s.a, k)))
    kn(ex + 72, 6, "Smooth", ("%d %%"):format(math.floor(G(track, fx, H.mp(k, 6)) * 100 + 0.5)))
    kn(ex + 120, 20, "B", ("%d %% (%.2f)"):format(math.floor(s.cb * 100 + 0.5), sval(track, fx, s.b, k)))
  end
  return N
end
