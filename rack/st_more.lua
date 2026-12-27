-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)


local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = {

    { "kHs Stereo", "ks", 196, true }, { "kHs Haas", "kh", 140, false },
    { "Midside Matrix", "mm", 220, true }, { "Panpot", "pp", 196, true },


    { "Volume/Pan", "vp", 196, true },
  }
  function M.kind(name)
    for _, k in ipairs(M.KINDS) do

      if k[2] == "vp" then if name:gsub("^JS: ", ""):find("Volume/Pan", 1, true) == 1 then return "vp" end
      elseif name:find(k[1], 1, true) then return k[2] end
    end
  end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[4] end end end

  local PP = {}
  local function params(track, d)
    if PP[d.st] then return PP[d.st] end
    local t = {}
    for p = 0, r.TrackFX_GetNumParams(track, d.fx) - 1 do
      local _, pn = r.TrackFX_GetParamName(track, d.fx, p, "")
      if not t[pn] then t[pn] = p end
    end
    PP[d.st] = t
    return t
  end
  local function mix(a, b, f)
    local o = 0
    for _, s in ipairs({ 16, 8, 0 }) do
      local p, q = (a >> s) & 255, (b >> s) & 255
      o = o | (math.floor(p + (q - p) * f + 0.5) << s)
    end
    return o
  end
  local GHZ = 0x4b5aa8
  local GHZP = 0x5b3f9e
  local KHB = 0x6fa8f0


  local function base_of(track, d)
    if not d.st_fx or not S.is_st(track, d.st_fx) then return nil end
    local id = math.floor((r.TrackFX_GetParam(track, d.st_fx, 0)) + 0.5)
    return id >= 1 and 20000000 + id * 10000 or nil
  end

  local function ms_of(base)
    if not base then return nil end
    local ll, rr, lr = r.gmem_read(base + 2), r.gmem_read(base + 3), r.gmem_read(base + 4)
    local pm, ps = math.max(0, (ll + rr + 2 * lr) / 4), math.max(0, (ll + rr - 2 * lr) / 4)
    local corr = ll + rr < 1e-10 and 1 or math.max(-1, math.min(1, lr / math.sqrt(ll * rr + 1e-13)))
    return pm, ps, corr
  end

  local ST = {}
  local function stt(d) local s = ST[d.guid] or { gs = 0 }; ST[d.guid] = s; return s end


  local function shown(track, d, p) return p and select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")) or "" end
  local function knob(track, d, p, label, cx, cy, kr, face)
    if not p then return end
    H.text(cx, label:upper(), 3, H.INK, cy - (kr > 8 and 22 or 19), "c")
    local v = H.knob_control(track, { fx = d.fx, name = d.name }, { p = p, name = label }, cx, cy)
    H.knob(cx, cy, v, face or H.WHITE, nil, nil, kr)
    H.text(cx, shown(track, d, p), 3, H.INK, cy + (kr > 8 and 18.5 or 15), "c")
  end

  local function toggle(track, d, p, label, x, y, w, on_col)
    if not p then return end
    local on = r.TrackFX_GetParamNormalized(track, d.fx, p) > 0.5
    H.box(x, y, w, 12, on and (on_col or H.ONC) or H.WHITE)
    H.label_box(x, y, w, 12, label, 3, (on and on_col and on_col ~= H.ONC) and H.WHITE or H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then
      r.Undo_BeginBlock2(0); H.set(track, d.fx, p, on and 0 or 1)
      r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. label .. (on and " off" or " on"), -1); H.mouse.pressed = false
    end
    return on
  end

  local function seg2(track, d, p, a, b, x, y, w, fill)
    if not p then return end
    local v = r.TrackFX_GetParamNormalized(track, d.fx, p) > 0.5
    local hw = w / 2
    H.box(x, y, w, 12, H.WHITE)
    local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
    local cx = v and x + hw or x
    r.ImGui_DrawList_AddRectFilled(dl, ox + u(cx) + H.LNp(), oy + u(y) + H.LNp(), ox + u(cx + hw) - H.LNp(), oy + u(y + 12) - H.LNp(),
      H.col(fill or H.ONC), u(4) - H.LNp(), v and r.ImGui_DrawFlags_RoundCornersRight() or r.ImGui_DrawFlags_RoundCornersLeft())
    local X = math.floor(ox + u(x + hw))
    r.ImGui_DrawList_AddRectFilled(dl, X, oy + u(y) + H.LNp(), X + H.LNp(), oy + u(y + 12) - H.LNp(), H.col(H.INK))
    H.label_box(x, y, hw, 12, a, 3, (not v and fill) and H.WHITE or H.INK)
    H.label_box(x + hw, y, hw, 12, b, 3, (v and fill) and H.WHITE or H.INK)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, 12) then
      local want = H.mouse.x / (u(10000) / 10000) >= x + hw
      if want ~= v then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, p, want and 1 or 0)
        r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. " " .. (want and b or a), -1)
      end
      H.mouse.pressed = false
    end
  end

  local function vslider(track, d, p, x, y0, y1, col_, from, meter)
    if not p then return end
    local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
    local v = r.TrackFX_GetParamNormalized(track, d.fx, p)
    local X = math.floor(ox + u(x)) + 0.5
    r.ImGui_DrawList_AddRectFilled(dl, X - u(2), oy + u(y0), X + u(2), oy + u(y1), H.col(0xdde6ed), u(2))
    if meter then
      r.ImGui_DrawList_AddRectFilled(dl, X - u(2), oy + u(y1 - meter * (y1 - y0)), X + u(2), oy + u(y1), H.col(0xa9bccb), u(2))
    end
    local ty = y1 - v * (y1 - y0)
    local fy = y1 - (from or 0) * (y1 - y0)
    r.ImGui_DrawList_AddRectFilled(dl, X - u(1), oy + u(math.min(ty, fy)), X + u(1), oy + u(math.max(ty, fy)), H.col(col_))
    local s = shown(track, d, p):gsub(" ", "")
    local pw = 26
    H.box(x - pw / 2, ty - 6, pw, 12, col_)
    H.label_box(x - pw / 2, ty - 6, pw, 12, s, 3, H.WHITE)
    local st = stt(d)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x - 13, y0 - 6, 26, y1 - y0 + 12) then
      st.drag = { p = p, y = H.mouse.y, v = v, y0 = y0, y1 = y1 }; H.mouse.pressed = false
    end
    if st.drag and st.drag.p == p then
      if H.mouse.down then
        local Zs = u(10000) / 10000
        H.set(track, d.fx, p, math.max(0, math.min(1, st.drag.v - (H.mouse.y - st.drag.y) / Zs / (st.drag.y1 - st.drag.y0))))
      else
        r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name, 2); st.drag = nil
      end
    end
  end

  local function hslider(track, d, p, x0, x1, y, col_)
    if not p then return end
    local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
    local v = r.TrackFX_GetParamNormalized(track, d.fx, p)
    local Y = math.floor(oy + u(y)) + 0.5
    r.ImGui_DrawList_AddLine(dl, ox + u(x0), Y, ox + u(x1), Y, H.col(0xc3cbd4), H.LNp())
    local tx = x0 + v * (x1 - x0)
    local pw = 28
    H.box(tx - pw / 2, y - 6, pw, 12, col_)
    H.label_box(tx - pw / 2, y - 6, pw, 12, (shown(track, d, p):gsub(" ", "")), 3, H.WHITE)
    local st = stt(d)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x0 - 6, y - 7, x1 - x0 + 12, 14) then
      st.hdrag = { p = p, x = H.mouse.x, v = v }; H.mouse.pressed = false
    end
    if st.hdrag and st.hdrag.p == p then
      if H.mouse.down then
        local Zs = u(10000) / 10000
        H.set(track, d.fx, p, math.max(0, math.min(1, st.hdrag.v + (H.mouse.x - st.hdrag.x) / Zs / (x1 - x0))))
      else
        r.Undo_BeginBlock2(0); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name, 2); st.hdrag = nil
      end
    end
  end

  local function dots(track, d, base, qx, qy, qw, qh)
    local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
    H.cell(qx, qy, qw, qh)
    qx, qy, qw, qh = qx + 4, qy + 4, qw - 8, qh - 8
    H.wc(true); H.cell(qx, qy, qw, qh); H.wc(nil)
    if not base then H.text(qx + qw / 2, "Scope: off", 3, 0x5f7585, qy + qh / 2, "c"); return end
    local st = stt(d)
    local pk, pts = 0.0001, {}
    for i = 0, 1023 do
      local l, rr = r.gmem_read(base + 4400 + 2 * i), r.gmem_read(base + 4401 + 2 * i)
      pts[i] = { l, rr }; pk = math.max(pk, math.abs(l), math.abs(rr))
    end
    if pk <= 0.0002 then return end
    local tg = 1 / pk
    st.gs = (tg < st.gs or st.gs <= 0) and tg or st.gs + (tg - st.gs) * 0.1
    local cx, cy = ox + u(qx + qw / 2), oy + u(qy + qh / 2)
    local rx, ry = u(qw / 2 - 3), u(qh / 2 - 3)
    local ps = math.max(1, math.floor(u(1) * 0.5 + 0.5))
    local ic = H.col(GHZ)
    for i = 0, 1023 do
      local l, rr = pts[i][1] * st.gs, pts[i][2] * st.gs
      local X, Y = cx + math.max(-1, math.min(1, (rr - l) * 0.5)) * rx, cy - math.max(-1, math.min(1, (l + rr) * 0.5)) * ry
      r.ImGui_DrawList_AddRectFilled(dl, math.floor(X), math.floor(Y), math.floor(X) + ps, math.floor(Y) + ps, ic)
    end
  end



  local function draw_ks(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    H.cell(x0 + 8, gy, 180, 126)

    knob(track, d, P["Mid"], "Mid", x0 + 8 + 30, gy + 48.5, 11, KHB)
    knob(track, d, P["Width"], "Width", x0 + 8 + 90, gy + 48.5, 11, KHB)
    knob(track, d, P["Pan"], "Pan", x0 + 8 + 150, gy + 48.5, 11, KHB)
    local bx, by, bw = x0 + 16, gy + 92.5, 164
    H.box(bx, by, bw, 12, H.WHITE)
    local u, ox, oy, dl = H.u, H.ox(), H.oy(), H.dl()
    local pan = P["Pan"] and r.TrackFX_GetParamNormalized(track, d.fx, P["Pan"]) or 0.5
    local base = base_of(track, d)
    local pm, ps = ms_of(base)
    local L, R = bx + 2, bx + bw - 2
    local px = L + pan * (R - L)
    if pm then
      local half = (R - L) / 2






      local ll, rr, lr = r.gmem_read(base + 2), r.gmem_read(base + 3), r.gmem_read(base + 4)
      local mean, dif = (ll + rr) / 2, math.sqrt(((ll - rr) / 2) ^ 2 + lr * lr)
      local l1, l2 = mean + dif, math.max(0, mean - dif)
      local am = l1 > 1e-12 and math.sqrt(l2 / l1) or 0


      if lr < 0 then am = pm > 1e-12 and math.sqrt(ps / pm) or 0 end
      local gw, tw = 0.43 * math.min(1, am) * half, 0.43 * am * half
      local a, b = math.max(L, px - gw), math.min(R, px + gw)
      r.ImGui_DrawList_AddRectFilled(dl, ox + u(a), oy + u(by + 3), ox + u(b), oy + u(by + 9), H.col(0xa9b4bf))
      if am > 1 then
        r.ImGui_DrawList_AddRectFilled(dl, ox + u(math.max(L, px - tw)), oy + u(by + 3), ox + u(a), oy + u(by + 9), H.col(0xd9534f))
        r.ImGui_DrawList_AddRectFilled(dl, ox + u(b), oy + u(by + 3), ox + u(math.min(R, px + tw)), oy + u(by + 9), H.col(0xd9534f))
      end
    end
    local X = math.floor(ox + u(px)) + 0.5
    r.ImGui_DrawList_AddLine(dl, X, oy + u(by + 1), X, oy + u(by + 11), H.col(0x3f7fd8), u(1.5))
    if not base then H.text(bx + 6, "Scope: off", 3, 0x5f7585, by + 6) end
    d.st_view = { base = base, gy = gy }
  end

  local function draw_kh(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    H.cell(x0 + 8, gy, 124, 126)



    knob(track, d, P["Delay"], "Delay", x0 + 34, gy + 66, 11, KHB)
    H.text(x0 + 62.5 + 29, "CHANNEL", 3, H.INK, gy + 48, "c")
    seg2(track, d, P["Channel"], "Left", "Right", x0 + 62.5, gy + 60, 58)
    d.st_view = { gy = gy }
  end


  local function draw_mm(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    local base = base_of(track, d)
    dots(track, d, base, x0 + 8, gy, 124, 86); H.cell(x0 + 8, gy + 92, 124, 34); H.cell(x0 + 138, gy, 74, 126)
    local pm, ps = ms_of(base)
    local function lvl(p) if not p or p <= 0 then return 0 end return math.max(0, math.min(1, (10 * math.log(p, 10) + 60) / 60)) end

    for i, s in ipairs({ "INPUT", "OUTPUT", "FLIP" }) do H.text(x0 + 13 + 18 + (i - 1) * 39, s, 3, H.INK, gy + 100, "c") end
    seg2(track, d, P["Input Mode"], "L|R", "M|S", x0 + 13, gy + 108, 36)
    seg2(track, d, P["Output Mode"], "L|R", "M|S", x0 + 52, gy + 108, 36)
    seg2(track, d, P["Flip L/R"], "L|R", "R|L", x0 + 91, gy + 108, 36)
    local fx1, fx2 = x0 + 157, x0 + 193
    H.text(fx1, "MID", 3, H.INK, gy + 9, "c"); H.text(fx2, "SIDE", 3, H.INK, gy + 9, "c")
    vslider(track, d, P["Mid Gain"], fx1, gy + 23, gy + 92, GHZ, nil, lvl(pm))
    vslider(track, d, P["Side Gain"], fx2, gy + 23, gy + 92, GHZ, nil, lvl(ps))
    toggle(track, d, P["Mid On/Off"], "On", fx1 - 14, gy + 108, 28)
    toggle(track, d, P["Side On/Off"], "On", fx2 - 14, gy + 108, 28)
    d.st_view = { base = base, gy = gy, f1 = fx1, f2 = fx2 }
  end


  local function draw_pp(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    H.cell(x0 + 8, gy, 180, 126)
    H.text(x0 + 15, "L", 3, 0x5f7585, gy + 11); H.text(x0 + 196 - 15, "R", 3, 0x5f7585, gy + 11, "r")
    hslider(track, d, P["Master Pan"], x0 + 38, x0 + 196 - 38, gy + 11, GHZP)
    local cols = { { "LEVEL", "Level Pan" }, { "DELAY", "Delay Pan" }, { "SPECTRAL", "Spectral Pan" }, { "PHASE", "Phase Pan" } }
    for i, c in ipairs(cols) do
      local cx = x0 + 8 + 22 + (i - 1) * 45
      local onp = P[c[2] .. " On/Off"]
      local on = onp and r.TrackFX_GetParamNormalized(track, d.fx, onp) > 0.5
      H.text(cx, c[1], 3, on and H.INK or 0x8fa2b0, gy + 26, "c")

      if H.mouse.pressed and not H.busy() and H.hit_rect(cx - 18, gy + 18, 36, 12) and onp then
        r.Undo_BeginBlock2(0); H.set(track, d.fx, onp, on and 0 or 1)
        r.Undo_EndBlock2(0, "Tobo FX Rack: Panpot " .. c[1] .. (on and " off" or " on"), -1); H.mouse.pressed = false
      end
      vslider(track, d, P[c[2] .. " Amt"], cx, gy + 40, gy + 94, on and GHZP or 0xb9b2cf, 0)

      local fp = P[c[2] .. " Flip"]
      if fp then seg2(track, d, fp, "L", "R", cx - 17, gy + 108, (c[2] == "Delay Pan" or c[2] == "Phase Pan") and 20 or 34) end
      local mp = P[c[2] .. " Mult"]
      if mp then
        local s = shown(track, d, mp)
        H.box(cx + 5, gy + 108, 14, 12, H.WHITE); H.label_box(cx + 5, gy + 108, 14, 12, s, 3, H.INK)
        if H.mouse.pressed and not H.busy() and H.hit_rect(cx + 5, gy + 108, 14, 12) then
          local v = r.TrackFX_GetParamNormalized(track, d.fx, mp)
          r.Undo_BeginBlock2(0); H.set(track, d.fx, mp, v > 0.5 and 0 or 1)
          r.Undo_EndBlock2(0, "Tobo FX Rack: Panpot " .. c[1] .. " multiplier", -1); H.mouse.pressed = false
        end
      end
    end
    d.st_view = { gy = gy }
  end




  local VPC = 0x2f7fd6
  local function draw_vp(track, d, x0)
    local P = params(track, d)
    local gy = H.M + 22
    H.cell(x0 + 8, gy, 180, 126)
    H.text(x0 + 15, "L", 3, 0x5f7585, gy + 11); H.text(x0 + 196 - 15, "R", 3, 0x5f7585, gy + 11, "r")
    hslider(track, d, P["Pan"], x0 + 38, x0 + 196 - 38, gy + 11, VPC)
    local fx = x0 + 53
    H.text(fx, "VOLUME", 3, H.INK, gy + 30, "c")
    vslider(track, d, P["Volume (dB)"], fx, gy + 45, gy + 112, VPC, 60 / 72)
    knob(track, d, P["Pan Law (dB)"], "PAN LAW", x0 + 143, gy + 76, 11)
    d.st_view = { gy = gy }
  end
  local DRAW = { ks = draw_ks, kh = draw_kh, mm = draw_mm, pp = draw_pp, vp = draw_vp }
  function M.draw(track, d, x0) return DRAW[d.st](track, d, x0) end
  return M
end
