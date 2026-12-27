-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)








return function(H)
  local r = reaper
  local F = { W = 20 }
  local SEC = "tobo_fx_rack_fold"
  local proj, flags, all, t_load = nil, {}, nil, -1
  local function key(g) return tostring(g):upper() end

  local function load()
    local p, now = r.EnumProjects(-1), r.time_precise()
    if p == proj and now - t_load < 0.5 then return end
    proj, t_load, flags = p, now, {}
    local i = 0
    while true do
      local ok, k, v = r.EnumProjExtState(0, SEC, i)
      if not ok then break end
      if v == "1" then flags[key(k)] = true end
      i = i + 1
    end
    all = flags["*ALL"]; flags["*ALL"] = nil
  end
  function F.all() load(); return all or false end
  function F.is(d) load(); return (all or flags[key(d.guid)]) and true or false end
  function F.own(d) load(); return flags[key(d.guid)] or false end
  function F.set(d, on)
    load(); flags[key(d.guid)] = on or nil
    r.SetProjExtState(0, SEC, key(d.guid), on and "1" or "")
    r.MarkProjectDirty(0)
    H.changed()
  end
  function F.set_all(on)
    load(); all = on or nil
    r.SetProjExtState(0, SEC, "*ALL", on and "1" or "")
    r.MarkProjectDirty(0)
    H.changed()
  end
  function F.lw(w) return F.all() and F.W or w end

  local last
  function F.click(k)
    local t = r.time_precise()
    if last and last.k == k and t - last.t < 0.4 then last = nil; return true end
    last = { k = k, t = t }
    return false
  end


  local imgs, n_imgs, gdi, lfont, font_px = {}, 0, nil, nil, nil
  local JS = r.JS_LICE_CreateBitmap and r.ImGui_CreateImageFromLICE and r.ImGui_DrawList_AddImageQuad and true
  local function set_font(px)
    if font_px == px then return end
    if gdi then r.JS_GDI_DeleteObject(gdi) end
    if not lfont then lfont = r.JS_LICE_CreateFont() end
    gdi = r.JS_GDI_CreateFont(px, 400, 0, false, false, false, "Meiryo UI")
    r.JS_LICE_SetFontFromGDI(lfont, gdi, "")
    r.JS_LICE_SetFontColor(lfont, 0xFFFFFFFF)
    font_px = px
  end


  local function render(s, px)
    set_font(px)
    local bw, bh = math.floor(H.measure(s) * 1.4) + 16, math.ceil(px * 1.7)
    local bm = r.JS_LICE_CreateBitmap(true, bw, bh)
    r.JS_LICE_Clear(bm, 0xFF000000)
    r.JS_LICE_DrawText(bm, lfont, s, #s, 2, 0, bw, bh)
    local x0, x1 = nil, 0
    for y = 0, bh - 1 do
      for x = 0, bw - 1 do
        local v = (math.floor(r.JS_LICE_GetPixel(bm, x, y)) >> 8) & 255
        if v > 0 then
          if not x0 or x < x0 then x0 = x end
          if x + 1 > x1 then x1 = x + 1 end
        end
        r.JS_LICE_PutPixel(bm, x, y, (v << 24) | 0xFFFFFF, 1, "COPY")
      end
    end
    return { bm = bm, bw = bw, bh = bh, x0 = x0 or 0, x1 = x1, s = s }
  end
  local caps = {}
  local function cap_rows(px)
    if caps[px] then return caps[px] end
    set_font(px)
    local bh = math.ceil(px * 1.7)
    local bm = r.JS_LICE_CreateBitmap(true, 40, bh)
    r.JS_LICE_Clear(bm, 0xFF000000)
    r.JS_LICE_DrawText(bm, lfont, "H", 1, 2, 0, 40, bh)
    local t, b = nil, 0
    for y = 0, bh - 1 do
      for x = 0, 39 do
        if (math.floor(r.JS_LICE_GetPixel(bm, x, y)) >> 8) & 255 > 128 then
          if not t then t = y end
          b = y + 1
          break
        end
      end
    end
    r.JS_LICE_DestroyBitmap(bm)
    caps[px] = { t or 0, b }
    return caps[px]
  end


  local pxs = {}
  local function px_for(cap)
    if pxs[cap] then return pxs[cap] end
    local px = math.floor(H.size() + 0.5)
    for k = px, px + 12 do
      local c = cap_rows(k)
      px = k
      if c[2] - c[1] >= cap then break end
    end
    pxs[cap] = px
    return px
  end
  local function drop_all()
    for _, e in pairs(imgs) do
      if e.img and r.ImGui_ValidatePtr(e.img, "ImGui_Image*") then r.ImGui_Detach(H.ctx(), e.img) end
      r.JS_LICE_DestroyBitmap(e.bm)
    end
    imgs, n_imgs = {}, 0
  end


  local function name_img(d, s, px, room)
    local k = s .. "|" .. px .. "|" .. room
    local e = imgs[k]
    if e and r.ImGui_ValidatePtr(e.img, "ImGui_Image*") then return e end
    if e then r.JS_LICE_DestroyBitmap(e.bm); imgs[k] = nil; n_imgs = n_imgs - 1 end
    if n_imgs >= 64 then drop_all() end
    local t = render(s, px)
    if t.x1 - t.x0 > room then
      local s2 = H.shorten(d, s, H.measure(s) / H.Z() * room / (t.x1 - t.x0) - 1)
      r.JS_LICE_DestroyBitmap(t.bm)
      t = render(s2, px)
    end
    t.img = r.ImGui_CreateImageFromLICE(t.bm)
    r.ImGui_Attach(H.ctx(), t.img)
    imgs[k], n_imgs = t, n_imgs + 1
    return t
  end
  F.vtext = {}
  local function vname(d, s, x0, c)
    local u, M, PH = H.u, H.M, H.PH
    local cx = (u(x0) + u(x0 + F.W)) / 2
    local Y, room = u(M + 16 + 7), u(PH - 16 - 14)
    if JS then
      local px = px_for(u(6))
      local e = name_img(d, s, px, room)
      local cr = cap_rows(px)


      local X = math.floor(cx - (e.bh - (cr[1] + cr[2]) / 2) + 0.5)
      local ww = e.x1 - e.x0
      local ox, oy = H.ox(), H.oy()
      local u0, u1 = e.x0 / e.bw, e.x1 / e.bw
      r.ImGui_DrawList_AddImageQuad(H.dl(), e.img, ox + X, oy + Y, ox + X + e.bh, oy + Y, ox + X + e.bh, oy + Y + ww, ox + X, oy + Y + ww,
        u0, 1, u0, 0, u1, 0, u1, 1, H.col(c))
      F.vtext[d.guid] = { X = X, Y = Y, w = e.bh, h = ww, caps = cr, s = e.s }
    else

      local step = 11
      local n = math.floor((PH - 16 - 14) / step)
      local i, yy = 0, M + 16 + 7 + 5
      for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        i = i + 1
        if i > n then break end
        if ch ~= " " then H.text(x0 + F.W / 2, ch, 1, c, yy, "C") end
        yy = yy + step
      end
      F.vtext[d.guid] = { stacked = math.min(i, n), s = s }
    end
  end




  function F.strip(track, d, x0, fill)
    local M, PH, mouse = H.M, H.PH, H.mouse
    local W = F.W
    local dev = d.fx ~= nil and d.guid ~= "macros"
    local enabled = dev and r.TrackFX_GetEnabled(track, d.fx)
    H.box(x0, M, W, PH, H.WHITE)
    local hfill = (dev and not enabled) and H.WHITE or fill
    H.header(x0, W, hfill)
    local tc = (dev and not enabled) and H.PALE or H.on_text(hfill)
    if dev then
      H.power(x0 + W / 2, M + 8.5, tc)
      if mouse.pressed and H.hit_rect(x0, M, W, 16) then
        r.Undo_BeginBlock2(0); r.TrackFX_SetEnabled(track, d.fx, not enabled); r.Undo_EndBlock2(0, "Tobo FX Rack: " .. d.name .. (enabled and ": off" or ": on"), 2)
        mouse.pressed = false
      end
      if mouse.rpressed and H.hit_rect(x0, M, W, PH) then H.params(d.guid); mouse.rpressed = false end
    else

      local h = H.u(3)
      local aw = math.floor(h * 1.6 + 0.5)
      local L = math.floor(H.ox() + (H.u(x0) + H.u(x0 + W) - aw) / 2 + 0.5)
      local Y = math.floor(H.oy() + H.u(M + 8)) + 0.5
      r.ImGui_DrawList_AddTriangleFilled(H.dl(), L + aw, Y, L, Y + h, L, Y - h, H.col(tc))
      if mouse.pressed and H.hit_rect(x0, M, W, 16) then F.set_all(false); mouse.pressed = false end
    end
    vname(d, d.name, x0, H.INK)

    if mouse.pressed and H.hit_rect(x0, M + 16, W, PH - 16) then
      if F.click(d.guid) then
        if F.all() then F.set_all(false) else F.set(d, false) end
      end
      mouse.pressed = false
    end
  end

  function F.fold_button(x, y, w, h)
    H.hbox(x, y, w, h, H.WHITE); H.label_box(x, y, w, h, "Fold", 3, H.INK)
    if H.mouse.pressed and H.hit_rect(x, y, w, h) then F.set_all(true); H.mouse.pressed = false end
  end

  function F.header_press(d, w)
    if H.mouse.pressed and H.hit_rect(d.x + 16, H.M, w - 16, 16) and F.click(d.guid) then F.set(d, true); H.mouse.pressed = false end
  end
  return F
end
