-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)








return function(H)
  local r = reaper
  local u = H.u
  local V = { W = 92 }
  local KV, KX = "P_EXT:tobo_rack_var", "P_EXT:tobo_rack_mx"
  local ROWS, ROWY, ROWH, PITCH = 7, 22, 13, 16


  V.open = not H.TEST and r.GetExtState("tobo_fx_rack", "var_open") == "1"
  local scroll, menu, cache = 0, nil, { key = nil }
  local function set_open(o) V.open = o; if not H.TEST then r.SetExtState("tobo_fx_rack", "var_open", o and "1" or "0", true) end end
  function V.width() return V.open and V.W + H.GAP or 0 end


  local function read(track)
    local key = tostring(track) .. ":" .. r.GetProjectStateChangeCount(0)
    if cache.key == key then return cache.list, cache.ex end
    local _, s = r.GetSetMediaTrackInfo_String(track, KV, "", false)
    local list = {}
    for line in (s or ""):gmatch("[^\n]+") do
      local name, rest = line:match("^([^\t]*)\t(.*)$")
      if name then
        local vals = {}
        for v in rest:gmatch("%S+") do vals[#vals + 1] = math.max(0, math.min(1, tonumber(v) or 0)) end
        for i = #vals + 1, 16 do vals[i] = 0 end
        list[#list + 1] = { name = name, vals = vals }
      end
    end
    local _, x = r.GetSetMediaTrackInfo_String(track, KX, "", false)
    local ex = { v = tonumber((x or ""):match("v(%d+)") or "0"), r = tonumber((x or ""):match("r(%d+)") or "0") }
    cache = { key = key, list = list, ex = ex }
    return list, ex
  end
  local function write(track, list, ex)
    local t = {}
    for _, e in ipairs(list) do
      local vs = {}
      for i = 1, 16 do vs[i] = ("%.3f"):format(e.vals[i]) end
      t[#t + 1] = e.name:gsub("[\t\n\r]", " ") .. "\t" .. table.concat(vs, " ")
    end
    r.GetSetMediaTrackInfo_String(track, KV, table.concat(t, "\n"), true)
    if ex then r.GetSetMediaTrackInfo_String(track, KX, ("v%d r%d"):format(ex.v, ex.r), true) end
    cache.key = nil
  end
  local function excluded(ex, which, i) return (ex[which] >> (i - 1)) & 1 == 1 end
  V.excluded = function(track, which, i) local _, ex = read(track); return excluded(ex, which, i) end
  local function now_vals(track)
    local t = {}
    for i = 1, 16 do t[i] = H.state.mod and H.macro_get(track, i) or 0 end
    return t
  end

  local function matches(e, cur, ex)
    for i = 1, 16 do
      if not excluded(ex, "v", i) and math.abs(e.vals[i] - cur[i]) > 0.0006 then return false end
    end
    return true
  end


  local function new_name(list)
    local used = {}
    for _, e in ipairs(list) do used[e.name] = true end
    for n = 1, 999 do if not used["Var " .. n] then return "Var " .. n end end
    return "Var"
  end
  local A = {}
  function A.save(track)
    local list, ex = read(track)
    r.Undo_BeginBlock2(0)
    H.ensure_mod(track)
    local e = { name = new_name(list), vals = now_vals(track) }
    list[#list + 1] = e
    write(track, list)
    r.Undo_EndBlock2(0, "Tobo FX Rack: save variation " .. e.name, -1)
    scroll = math.max(0, #list - ROWS)
  end
  function A.recall(track, i)
    local list, ex = read(track)
    local e = list[i]; if not e or H.busy() then return end
    r.Undo_BeginBlock2(0)
    if H.ensure_mod(track) then
      for m = 1, 16 do if not excluded(ex, "v", m) then H.macro_set(track, m, e.vals[m]) end end
    end
    r.Undo_EndBlock2(0, "Tobo FX Rack: variation " .. e.name, -1)
  end
  function A.overwrite(track, i)
    local list = read(track)
    if not list[i] then return end
    r.Undo_BeginBlock2(0)
    list[i].vals = now_vals(track)
    write(track, list)
    r.Undo_EndBlock2(0, "Tobo FX Rack: overwrite variation " .. list[i].name, -1)
  end
  function A.rename(track, i, name)
    local list = read(track)
    name = (name or ""):gsub("[\t\n\r]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if not list[i] or name == "" or name == list[i].name then return end
    r.Undo_BeginBlock2(0)
    local was = list[i].name
    list[i].name = name
    write(track, list)
    r.Undo_EndBlock2(0, ("Tobo FX Rack: rename variation %s -> %s"):format(was, name), -1)
  end
  function A.delete(track, i)
    local list = read(track)
    if not list[i] then return end
    r.Undo_BeginBlock2(0)
    local was = table.remove(list, i)
    write(track, list)
    r.Undo_EndBlock2(0, "Tobo FX Rack: delete variation " .. was.name, -1)
  end
  function A.exclude(track, which, m, on)
    local list, ex = read(track)
    local bit = 1 << (m - 1)
    local now = ex[which] & bit ~= 0
    if on == nil then on = not now end
    if on == now then return end
    r.Undo_BeginBlock2(0)
    ex[which] = on and (ex[which] | bit) or (ex[which] & ~bit)
    write(track, list, ex)
    r.Undo_EndBlock2(0, ("Tobo FX Rack: Macro %d %s %s"):format(m, on and "kept out of" or "back in",
      which == "v" and "variations" or "Rand"), -1)
  end

  function A.rand(track)
    if H.busy() then return end
    local _, ex = read(track)
    r.Undo_BeginBlock2(0)
    if H.ensure_mod(track) then
      for m = 1, H.n_macros(track) do if not excluded(ex, "r", m) then H.macro_set(track, m, math.random(0, 1000) / 1000) end end
    end
    r.Undo_EndBlock2(0, "Tobo FX Rack: Macro Rand", -1)
  end
  function V.act(track, op, ...) return A[op](track, ...) end
  function V.list(track) local l = read(track); return l end
  function V.current(track)
    local list, ex = read(track)
    local cur = now_vals(track)
    for i, e in ipairs(list) do if matches(e, cur, ex) then return i end end
  end






  local function hbutton(x, y, w, h, label, on)
    H.box(x, y, w, h, on and H.BLUE or H.WHITE)
    H.label_box(x, y, w, h, label, 3, on and H.WHITE or H.INK)
  end
  function V.header_button(track, x, y, w, h)
    hbutton(x, y, w, h, "Var", V.open)
    local mouse = H.mouse
    if mouse.pressed and not H.busy() and H.hit_rect(x, y, w, h) then set_open(not V.open); mouse.pressed = false end
  end

  function V.rand_button(track, x, y, w, h)
    hbutton(x, y, w, h, "Rand", false)
    local mouse = H.mouse
    if mouse.pressed and not H.busy() and H.hit_rect(x, y, w, h) then A.rand(track); mouse.pressed = false end
  end


  local function fit(s, w)
    if H.measure(s, 3) <= w then return s end
    while #s > 1 and H.measure(s .. "..", 3) > w do s = s:sub(1, -2) end
    return s .. ".."
  end
  function V.panel(track, x0)
    if not V.open then return end
    local M, PH = H.M, H.PH
    H.box(x0, M, V.W, PH, H.WHITE); H.header(x0, V.W, H.INK)
    H.text(x0 + 9, "VAR", 1, H.WHITE, M + 8.5 - 1.5)
    local list = read(track)
    scroll = math.max(0, math.min(scroll, #list - ROWS))
    local cur = V.current(track)
    local mouse = H.mouse
    local lx, lw = x0 + 8, V.W - 16

    if #list > ROWS and not H.busy() and H.hit_rect(x0, M + ROWY, V.W, ROWS * PITCH) then
      local w = H.wheel()
      if w ~= 0 then scroll = math.max(0, math.min(#list - ROWS, scroll - (w > 0 and 1 or -1))) end
    end
    for row = 1, math.min(ROWS, #list - scroll) do
      local i = row + scroll
      local y = M + ROWY + (row - 1) * PITCH
      local on = i == cur
      H.box(lx, y, lw, ROWH, on and H.BLUE or H.WHITE)
      H.label_box(lx, y, lw, ROWH, fit(list[i].name, u(lw - 8)), 3, on and H.WHITE or H.INK)
      if not H.busy() and H.hit_rect(lx, y, lw, ROWH) then
        if mouse.pressed then A.recall(track, i); mouse.pressed = false end
        if mouse.rpressed then menu = { i = i, shown = false, name = list[i].name }; mouse.rpressed = false end
      end
    end

    if #list > ROWS then
      local th = ROWS * PITCH - 3
      local bh = math.max(6, th * ROWS / #list)
      local by = M + ROWY + (th - bh) * scroll / (#list - ROWS)
      H.box(x0 + V.W - 6, by, 3, bh, H.INK)
    end

    local sy = M + PH - 22
    H.box(lx, sy, lw, 14, H.WHITE)
    H.label_box(lx, sy, lw, 14, "+ Save", 3, H.INK)
    if mouse.pressed and not H.busy() and H.hit_rect(lx, sy, lw, 14) then A.save(track); mouse.pressed = false end
  end


  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if moved then menu = nil end end
  function V.popup(track)
    if not menu then return end
    local ctx = H.ctx()
    if not menu.shown then r.ImGui_OpenPopup(ctx, "varmenu"); menu.shown = true; menu.focus = false end
    H.popup_style(true)
    if r.ImGui_BeginPopup(ctx, "varmenu") then
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      local w = u(120)
      if menu.renaming then
        if not menu.focus then r.ImGui_SetKeyboardFocusHere(ctx); menu.focus = true end
        r.ImGui_SetNextItemWidth(ctx, w)
        local enter
        enter, menu.name = r.ImGui_InputText(ctx, "##varname", menu.name, r.ImGui_InputTextFlags_EnterReturnsTrue() | r.ImGui_InputTextFlags_AutoSelectAll())
        if enter then A.rename(track, menu.i, menu.name); r.ImGui_CloseCurrentPopup(ctx) end
      else
        if H.pill(pdl, "varow", "Overwrite", w, false, H.BLUE) then A.overwrite(track, menu.i); r.ImGui_CloseCurrentPopup(ctx) end
        if H.pill(pdl, "varrn", "Rename", w, false, H.BLUE) then menu.renaming = true end
        if H.pill(pdl, "vardel", "Delete", w, false, H.BLUE) then A.delete(track, menu.i); r.ImGui_CloseCurrentPopup(ctx) end
      end
      r.ImGui_EndPopup(ctx)
    else
      menu = nil
    end
    H.popup_style(false)
  end

  local mmenu = nil
  FXRACK_LET[#FXRACK_LET + 1] = function(moved, has) if moved then mmenu = nil end end
  function V.macro_menu_open(m) mmenu = { m = m, shown = false } end
  function V.macro_popup(track)
    if not mmenu then return end
    local ctx = H.ctx()
    if not mmenu.shown then r.ImGui_OpenPopup(ctx, "macromenu"); mmenu.shown = true end
    H.popup_style(true)
    if r.ImGui_BeginPopup(ctx, "macromenu") then
      local pdl = r.ImGui_GetWindowDrawList(ctx)
      local _, ex = read(track)
      local w = u(150)
      if H.pill(pdl, "mxv", "Exclude from Variations", w, excluded(ex, "v", mmenu.m), H.BLUE) then A.exclude(track, "v", mmenu.m); r.ImGui_CloseCurrentPopup(ctx) end

      local mf = H.state.macro_fx(mmenu.m)
      if mf and H.pill(pdl, "mxl", "Its link...", w, false, H.BLUE) then
        H.link_menu(track, mf, mmenu.m <= 8 and mmenu.m - 1 or mmenu.m - 9, "Macro " .. mmenu.m); r.ImGui_CloseCurrentPopup(ctx)
      end
      if H.pill(pdl, "mxr", "Exclude from Rand", w, excluded(ex, "r", mmenu.m), H.BLUE) then A.exclude(track, "r", mmenu.m); r.ImGui_CloseCurrentPopup(ctx) end
      r.ImGui_EndPopup(ctx)
    else
      mmenu = nil
    end
    H.popup_style(false)
  end
  V.menu_open = function() return menu ~= nil or mmenu ~= nil end
  return V
end
