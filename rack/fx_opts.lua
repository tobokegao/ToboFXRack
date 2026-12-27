-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)









return function(H)
  local r = reaper
  local X = {}
  local CH, PS, SH = {}, {}, {}


  function X.choices(track, d, p)
    local key = d.guid .. "|" .. p
    local c = CH[key]
    if c == nil then
      c = false
      local ok, st = r.TrackFX_GetParameterStepSizes(track, d.fx, p)
      local _, mn, mx = r.TrackFX_GetParam(track, d.fx, p)
      local span = (mx or 1) - (mn or 0)
      if ok and st and st > 0 and span > 0 then
        local n = math.floor(span / st + 0.5) + 1
        if n >= 2 and n <= 32 then
          c = { n = n }
          for i = 1, n do
            local fok, s = r.TrackFX_FormatParamValueNormalized(track, d.fx, p, (i - 1) / (n - 1), "")
            c[i] = (fok and s ~= "") and s or tostring(i)
          end
          c.tog = n == 2 and c[1]:lower() == "off" and c[2]:lower() == "on"
        end
      end
      CH[key] = c
    end
    return c or nil
  end


  local function cur(track, d, p, c, mk)
    local v = mk and H.get_user(track, d.fx, p, H.mod_of(track, d.fx, mk)) or r.TrackFX_GetParamNormalized(track, d.fx, p)
    return math.max(1, math.min(c.n, math.floor(v * (c.n - 1) + 0.5) + 1))
  end
  local function set(track, d, p, c, i, what)
    r.Undo_BeginBlock2(0)
    local mh, v = H.mod_of(track, d.fx, { p = p }), (i - 1) / (c.n - 1)
    H.set_user(track, d.fx, p, mh, v)


    if not mh and cur(track, d, p, c) ~= i then
      for _, e in ipairs({ 0.05, 0.3, 0 }) do r.TrackFX_SetParamNormalized(track, d.fx, p, math.min(1, v + e / (c.n - 1))); if cur(track, d, p, c) == i then break end end
    end
    r.Undo_EndBlock2(0, ("Tobo FX Rack: %s %s %s"):format(d.name, what, c[i]), 2)
  end

  local function fit(s, w, f)
    local key = s .. "|" .. w .. "|" .. f .. "|" .. H.Z()
    local t = SH[key]
    if t then return t end
    t = s
    if H.measure(t, f) > H.u(w) then
      while #t > 1 and H.measure(t .. "…", f) > H.u(w) do t = t:sub(1, -2) end
      t = t .. "…"
    end
    SH[key] = t
    return t
  end
  local function tri(x, y)
    local dl, ox, oy, u = H.dl(), H.ox(), H.oy(), H.u
    local cx, Y = math.floor(ox + u(x)) + 0.5, math.floor(oy + u(y)) + 0.5
    local tl, tt = math.floor(cx - u(2.5) + 0.5), math.floor(Y - u(1.5) + 0.5); r.ImGui_DrawList_AddTriangleFilled(dl, tl, tt, tl + u(5), tt, tl + u(2.5), tt + u(3), H.col(H.INK))
  end
  local function clicked(x, y, w, h)
    if H.mouse.pressed and not H.busy() and H.hit_rect(x, y, w, h) then H.mouse.pressed = false; return true end
  end


  function X.choice(track, d, p, x, y, w, label, enabled)
    local c = X.choices(track, d, p)
    if not c then return 0 end
    local i = cur(track, d, p, c)
    d.opt_boxes = d.opt_boxes or {}
    if c.tog then
      local on = i == 2
      H.hbox(x, y, w, 12, on and H.ONC or H.WHITE, not enabled)
      H.label_box(x, y, w, 12, fit(label, w - 6, 3), 3, H.INK)
      d.opt_boxes[label] = { x = x, y = y, w = w, h = 12, p = p, n = c.n }
      if clicked(x, y, w, 12) then set(track, d, p, c, on and 1 or 2, label) end
      return 15
    end
    H.text(x + w / 2, fit(label:upper(), w, 3), 3, H.INK, y + 4, "c")
    local by = y + 9
    H.hbox(x, by, w, 12, H.WHITE, not enabled)
    H.label_box(x, by, w - 8, 12, fit(c[i], w - 14, 3), 3, H.INK)
    tri(x + w - 7, by + 6)
    d.opt_boxes[label] = { x = x, y = by, w = w, h = 12, p = p, n = c.n }
    if clicked(x, by, w, 12) then
      if c.n == 2 then set(track, d, p, c, 3 - i, label)
      else X.menu = { kind = "choice", track = track, d = d, p = p, c = c, title = label } end
    end
    return 24
  end



  function X.is_named(track, d, p)
    local c = X.choices(track, d, p)
    if not c or c.n < 3 or c.tog then return false end
    if c.named == nil then
      local words = 0
      for i = 1, c.n do if not c[i]:match("^%s*[%-+]?[%d%.]+") then words = words + 1 end end
      c.named = words * 2 > c.n
    end
    return c.named
  end
  function X.knob_choice(track, d, p, cx, cy, w, enabled, label)
    if not X.is_named(track, d, p) then return false end
    local c = X.choices(track, d, p)
    local i = cur(track, d, p, c)
    local x, by = cx - w / 2, cy - 7
    H.hbox(x, by, w, 14, H.WHITE, not enabled)
    H.label_box(x, by, w - 8, 14, fit(c[i], w - 14, 3), 3, H.INK)
    tri(x + w - 7, by + 7)
    d.opt_boxes = d.opt_boxes or {}
    d.opt_boxes[label] = { x = x, y = by, w = w, h = 14, p = p, n = c.n }
    if clicked(x, by, w, 14) then X.menu = { kind = "choice", track = track, d = d, p = p, c = c, title = label } end
    return true
  end



  local SKIPN = { "[Bb]ypass", "^Band %d", " B%d+ ", "Band %d+ ", "Speakers", "Used$", "[Mm]idi", "MIDI", "^Wet$", "^Delta$" }
  function X.all(track, d)
    if d.opt_all then return d.opt_all end
    local t = {}
    for _, p in ipairs(d.stepped or {}) do
      local _, nm = r.TrackFX_GetParamName(track, d.fx, p, "")
      local skip = false
      for _, pat in ipairs(SKIPN) do if nm:find(pat) then skip = true; break end end
      local c = not skip and X.choices(track, d, p)

      local lt = 0
      if c then for i = 1, c.n do if c[i]:find("%a") then lt = lt + 1 end end end
      if c and lt * 2 >= c.n and c[1] ~= c[2] then t[#t + 1] = { p = p, name = nm, c = c } end
      if #t >= 60 then break end
    end
    d.opt_all = t
    return t
  end

  function X.all_button(track, d, x, y, enabled)

    local dl, ox, oy, u = H.dl(), H.ox(), H.oy(), H.u


    H.hbox(x, y, 14, 12, H.WHITE, not enabled)
    local T, B = H.tb(y, 12)
    local h = B - T
    local lw = h % 2 == 1 and 1 or 2
    local g = h < 13 and 2 or math.max(lw + 1, u(2.5))
    local X0, X1, Y0 = ox + u(x) + u(4), ox + u(x + 14) - u(4), oy + T + (h - (2 * g + lw)) // 2
    for j = 0, 2 do r.ImGui_DrawList_AddRectFilled(dl, X0, Y0 + j * g, X1, Y0 + j * g + lw, H.col(H.INK)) end
    d.opt_btn = { x = x, y = y, w = 14, h = 12 }
    if clicked(x, y, 14, 12) then X.menu = { kind = "all", track = track, d = d, list = X.all(track, d), title = d.name .. ": choices" } end
  end

  function X.column(track, d, P, list, x, y, w, enabled, labels)
    for _, nm in ipairs(list) do
      local p = P[nm]
      if p then y = y + X.choice(track, d, p, x, y, w, labels and labels[nm] or nm, enabled) end
    end
    return y
  end



  function X.presets(track, d, fresh)
    local t = PS[d.guid]
    if t and not fresh then return t end
    t = { user = {}, factory = {} }
    local fn = r.TrackFX_GetUserPresetFilename(track, d.fx, "")
    if fn and fn ~= "" then
      local h = io.open(fn)
      if h then for l in h:lines() do local n = l:match("^Name=(.+)$"); if n then t.user[#t.user + 1] = n end end; h:close() end
      h = io.open((fn:gsub("%.ini$", "-builtin.ini")))
      if h then
        local generic = true
        for l in h:lines() do
          local n = l:match("^%d+=(.+)$")
          if n then t.factory[#t.factory + 1] = n; if not n:match("^Program %d+$") then generic = false end end
        end
        h:close()
        if generic then t.factory = {} end
      end
    end
    PS[d.guid] = t
    return t
  end
  function X.has_presets(track, d)
    local t = X.presets(track, d)
    if #t.user + #t.factory > 0 then return true end
    local _, nm = r.TrackFX_GetPreset(track, d.fx, "")
    return nm ~= nil and nm ~= ""
  end

  function X.preset_box(track, d, x, y, w, enabled)
    local _, nm = r.TrackFX_GetPreset(track, d.fx, "")
    if not nm or nm == "" then nm = "Preset" end
    H.hbox(x, y, w, 12, H.WHITE, not enabled)
    H.label_box(x, y, w - 8, 12, fit(nm, w - 14, 3), 3, H.INK)
    tri(x + w - 7, y + 6)
    d.preset_box = { x = x, y = y, w = w, h = 12, name = nm }
    if clicked(x, y, w, 12) then
      X.menu = { kind = "preset", track = track, d = d, list = X.presets(track, d, true), title = "Presets: " .. d.name }
    end
  end
  local function load_preset(track, d, name)
    r.Undo_BeginBlock2(0)
    r.TrackFX_SetPreset(track, d.fx, name)
    r.Undo_EndBlock2(0, ("Tobo FX Rack: %s preset %s"):format(d.name, name), 2)
  end
  local function step_preset(track, d, dir)
    r.Undo_BeginBlock2(0)
    r.TrackFX_NavigatePresets(track, d.fx, dir)
    local _, nm = r.TrackFX_GetPreset(track, d.fx, "")
    r.Undo_EndBlock2(0, ("Tobo FX Rack: %s preset %s"):format(d.name, nm or ""), 2)
  end
  X.load_preset, X.step_preset = load_preset, step_preset

  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) X.menu = nil end

  function X.popup(track)
    local m = X.menu
    if not m then return end
    if m.track ~= track then X.menu = nil; return end
    local ctx = H.ctx()
    if not m.shown then r.ImGui_OpenPopup(ctx, "fxopts"); m.shown = true end
    H.popup_style(true)
    if not r.ImGui_BeginPopup(ctx, "fxopts") then H.popup_style(false); X.menu = nil; return end
    local pdl = r.ImGui_GetWindowDrawList(ctx)
    r.ImGui_Text(ctx, m.title)
    local d = m.d
    if m.kind == "all" then

      for _, e in ipairs(m.list) do
        e.mk = e.mk or { p = e.p }; local i = cur(track, d, e.p, e.c, e.mk)
        if r.ImGui_BeginMenu(ctx, e.name .. ":  " .. e.c[i] .. "##fa" .. e.p) then
          for k = 1, e.c.n do
            if r.ImGui_MenuItem(ctx, e.c[k] .. "##fv" .. k, nil, k == i) and k ~= i then set(track, d, e.p, e.c, k, e.name) end
          end
          r.ImGui_EndMenu(ctx)
        end
      end
      if #m.list == 0 then r.ImGui_Text(ctx, "(none)") end
    elseif m.kind == "choice" then
      local w = H.u(140)
      m.mk = m.mk or { p = m.p }; local i = cur(track, d, m.p, m.c, m.mk)
      for k = 1, m.c.n do
        if H.pill(pdl, "fo" .. k, m.c[k], w, k == i, H.BLUE) then
          if k ~= i then set(track, d, m.p, m.c, k, m.title) end
          r.ImGui_CloseCurrentPopup(ctx)
        end
      end
    else
      local w = H.u(200)
      local _, now = r.TrackFX_GetPreset(track, d.fx, "")
      local hw = (w - H.u(4)) / 2
      if H.pill(pdl, "fprev", "< Previous", hw, false, H.BLUE) then step_preset(track, d, -1) end
      r.ImGui_SameLine(ctx, 0, H.u(4))
      if H.pill(pdl, "fnext", "Next >", hw, false, H.BLUE) then step_preset(track, d, 1) end
      local L = m.list
      local n = #L.user + #L.factory + (#L.user > 0 and 1 or 0) + (#L.factory > 0 and 1 or 0)
      if n == 0 then r.ImGui_Text(ctx, "(no list: Previous / Next step the plug-in's own)")
      elseif r.ImGui_BeginChild(ctx, "fplist", w + H.u(10), math.min(n * H.u(18), H.u(300))) then
        local function group(title, t, id)
          if #t == 0 then return end
          r.ImGui_Text(ctx, title)
          for k, nm in ipairs(t) do
            if H.pill(pdl, id .. k, nm, w, nm == now, H.BLUE) then
              load_preset(track, d, nm); r.ImGui_CloseCurrentPopup(ctx)
            end
          end
        end
        pdl = r.ImGui_GetWindowDrawList(ctx)
        group("User", L.user, "fu"); group("Factory", L.factory, "ff")
        r.ImGui_EndChild(ctx)
      end
    end
    r.ImGui_EndPopup(ctx)
    H.popup_style(false)
  end
  return X
end
