-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)







local r = reaper
return function(H, S)
  local M = {}
  local DIR = debug.getinfo(1, "S").source:match("@?(.*[/\\])")
  local okd, DATA = pcall(dofile, DIR .. "aw_data.lua")
  if not okd or type(DATA) ~= "table" then DATA = {} end

  if FXRACK_TEST and FXRACK_TEST.aw_drop then DATA[FXRACK_TEST.aw_drop] = nil end
  local COLW, DESCW = 110, 170
  M.KINDS = { { "Airwindows Consolidated", "aw", COLW + DESCW + 16, false } }
  function M.kind(name) for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope(kind) return false end


  local AW = {}
  local function state(track, d)
    local st = AW[d.guid] or {}
    AW[d.guid] = st
    local now = r.time_precise()
    if st.t and now - st.t < 0.5 and st.fx == d.fx then return st end
    st.t, st.fx = now, d.fx
    local ok, ch = r.TrackFX_GetNamedConfigParm(track, d.fx, "vst_chunk")
    if ok and ch ~= st.ch then
      st.ch = ch
      local raw = H.inflate.b64(ch)
      st.name = raw and raw:match('currentProcessorName="([^"]*)"') or nil
    end

    st.slots = {}
    for p = 0, math.min(9, r.TrackFX_GetNumParams(track, d.fx) - 1) do
      local _, pn = r.TrackFX_GetParamName(track, d.fx, p, "")
      if pn ~= "-" and pn ~= "" then st.slots[#st.slots + 1] = { p = p, name = pn } end
    end
    st.inp, st.outp = nil, nil
    for p = 10, math.min(20, r.TrackFX_GetNumParams(track, d.fx) - 1) do
      local _, pn = r.TrackFX_GetParamName(track, d.fx, p, "")
      if pn == "Input Level" then st.inp = p elseif pn == "Output Level" then st.outp = p end
    end
    return st
  end
  local function cols_of(n) return n > 5 and 2 or 1 end

  function M.dev_width(d)
    local st = AW[d.guid]
    return (st and st.slots and cols_of(#st.slots) or 1) * COLW + DESCW + 16
  end

  local function shown(track, d, p) return select(2, r.TrackFX_GetFormattedParamValue(track, d.fx, p, "")) end
  local function Zs() return H.u(10000) / 10000 end

  local function fit(s, f, w)
    local z = Zs()
    if H.measure(s, f) / z <= w then return s end
    while #s > 1 and H.measure(s .. "...", f) / z > w do s = s:sub(1, -2) end
    return s .. "..."
  end

  local function wrap(s, f, w, n)
    local z, lines, cur = Zs(), {}, ""
    for word in s:gmatch("%S+") do
      local t = cur == "" and word or cur .. " " .. word
      if H.measure(t, f) / z <= w then cur = t
      else
        lines[#lines + 1] = cur; cur = word
        if #lines == n then break end
      end
    end
    if #lines < n and cur ~= "" then lines[#lines + 1] = cur
    elseif #lines == n and cur ~= "" then lines[n] = fit(lines[n] .. " " .. cur, f, w) end
    return lines
  end
  local GREY = 0x8a9bab









  local okm, MISS = pcall(dofile, DIR .. "aw_missing.lua")
  if not okm or type(MISS) ~= "table" then MISS = {} end
  local CATS, BY, POS = {}, {}, {}
  for nm, e in pairs(DATA) do
    if e[1] ~= "Unclassified" or not MISS[nm] then
      if not BY[e[1]] then BY[e[1]] = {}; CATS[#CATS + 1] = e[1] end
      table.insert(BY[e[1]], nm)
    end
  end
  table.sort(CATS)
  for _, c in ipairs(CATS) do
    table.sort(BY[c], function(a, b) return a:lower() < b:lower() end)
    for i, nm in ipairs(BY[c]) do POS[nm] = { c, i } end
  end

  local AV, AVPOS = {}, {}
  for _, c in ipairs(CATS) do
    AV[c] = {}
    for _, nm in ipairs(BY[c]) do if not MISS[nm] then AV[c][#AV[c] + 1] = nm; AVPOS[nm] = { c, #AV[c] } end end
  end
  M.CATS, M.BY, M.AV, M.MISS = CATS, BY, AV, MISS
  local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local function enc(bytes)
    local o = {}
    for i = 1, #bytes, 3 do
      local a, b, c = bytes:byte(i, i + 2)
      local v = a * 65536 + (b or 0) * 256 + (c or 0)
      local q = { (v >> 18) & 63, (v >> 12) & 63, (v >> 6) & 63, v & 63 }
      o[#o + 1] = B64:sub(q[1] + 1, q[1] + 1) .. B64:sub(q[2] + 1, q[2] + 1) .. (b and B64:sub(q[3] + 1, q[3] + 1) or "=") .. (c and B64:sub(q[4] + 1, q[4] + 1) or "=")
    end
    return table.concat(o)
  end
  local function u32(b, i) local a1, a2, a3, a4 = b:byte(i, i + 3); return a1 + a2 * 256 + a3 * 65536 + a4 * 16777216 end
  local function w32(v) return string.char(v & 255, (v >> 8) & 255, (v >> 16) & 255, (v >> 24) & 255) end
  local function switch(track, d, name)
    local ok, ch = r.TrackFX_GetNamedConfigParm(track, d.fx, "vst_chunk")
    local raw = ok and H.inflate.b64(ch)
    local q = raw and raw:find("VC2!", 1, true)
    if not q or q < 9 then return false end
    local xl = u32(raw, q + 4)
    local xml = raw:sub(q + 8, q + 8 + xl - 1)
    local nx = xml:gsub('currentProcessorName="[^"]*"', function() return 'currentProcessorName="' .. name .. '"' end, 1)
    nx = nx:gsub(' awp_%d+="[^"]*"', "")
    local defs = DATA[name] and DATA[name][4] or {}
    local add = {}
    for i = 1, 10 do add[#add + 1] = (' awp_%d="%s"'):format(i - 1, tostring(defs[i] or 0)) end
    nx = nx:gsub('(currentProcessorName="[^"]*")', function(a) return a .. table.concat(add) end, 1)
    local dl = #nx - #xml
    local out = raw:sub(1, q - 9) .. w32(u32(raw, q - 8) + dl) .. raw:sub(q - 4, q + 3) .. w32(xl + dl) .. nx .. raw:sub(q + 8 + xl)


    r.Undo_BeginBlock2(0)
    r.TrackFX_SetNamedConfigParm(track, d.fx, "vst_chunk", enc(out))
    local _, now = r.TrackFX_GetNamedConfigParm(track, d.fx, "vst_chunk")
    local got = (H.inflate.b64(now) or ""):match('currentProcessorName="([^"]*)"')
    local st = AW[d.guid]
    if got ~= name then
      r.TrackFX_SetNamedConfigParm(track, d.fx, "vst_chunk", ch)
      r.Undo_EndBlock2(0, "Tobo FX Rack: Airwindows " .. name .. " (not in this version)", -1)
      if st then st.t = nil; st.msg = name .. ": not in this version" end
      return false
    end
    r.Undo_EndBlock2(0, "Tobo FX Rack: Airwindows " .. name, -1)
    if st then st.t = nil; st.msg = nil end
    return true
  end
  M.switch = switch
  local MENU = {}
  local function menu(track, d)
    local ctx = H.ctx()
    if MENU.guid ~= d.guid then return end
    if not MENU.shown then r.ImGui_OpenPopup(ctx, "awmenu"); MENU.shown = true end
    H.popup_style(true)
    if not r.ImGui_BeginPopup(ctx, "awmenu") then H.popup_style(false); MENU.guid = nil; return end
    local cur = AW[d.guid] and AW[d.guid].name
    for _, c in ipairs(CATS) do
      if r.ImGui_BeginMenu(ctx, c) then
        for _, nm in ipairs(BY[c]) do
          if r.ImGui_MenuItem(ctx, nm, nil, nm == cur, not MISS[nm]) then switch(track, d, nm); MENU.guid = nil end
        end
        r.ImGui_EndMenu(ctx)
      end
    end
    r.ImGui_EndPopup(ctx)
    H.popup_style(false)
  end

  local function arrow(x, y, up, hot)
    local u, ox, oy, dl, col = H.u, H.ox(), H.oy(), H.dl(), H.col
    H.box(x, y, 12, 11, H.WHITE)
    local cx, cy = ox + u(x + 6), oy + u(y + 5.5)
    local a, b = u(3), u(2)
    if up then r.ImGui_DrawList_AddTriangleFilled(dl, cx - a, cy + b, cx + a, cy + b, cx, cy - b, col(hot and H.INK or GREY))
    else r.ImGui_DrawList_AddTriangleFilled(dl, cx - a, cy - b, cx + a, cy - b, cx, cy + b, col(hot and H.INK or GREY)) end
  end

  local function slot(track, d, p, name, cx, cy, w)
    local v = H.knob_control(track, { fx = d.fx, name = d.name }, { p = p, name = name }, cx, cy)
    H.knob(cx, cy, v, H.WHITE, nil, nil, 6.5)
    H.text(cx + 14, fit(name:upper(), 3, w), 3, H.INK, cy - 5)
    H.text(cx + 14, fit((shown(track, d, p):gsub("^%s+", "")), 3, w), 3, GREY, cy + 5)
  end
  function M.draw(track, d, x0)
    local st = state(track, d)
    local gy = H.M + 22
    local x = x0 + 8
    local n = #st.slots
    local cols = cols_of(n)
    H.cell(x, gy, cols * COLW + DESCW, 126)

    local rows = math.min(n, 5)


    local top = gy + 17.5 + (5 - rows) * 11.75
    for i, s in ipairs(st.slots) do
      local c, rr = (i - 1) // 5, (i - 1) % 5
      slot(track, d, s.p, s.name, x + 17.5 + c * COLW, top + rr * 23.5, COLW - 32)
    end
    if n == 0 then H.text(x + COLW / 2, "no parameters", 3, GREY, gy + 63, "c") end

    local dx = x + cols * COLW
    local info = st.name and DATA[st.name]


    H.text(dx + 6, info and info[1] or "", 3, GREY, gy + 12)
    H.text(dx + 6, fit(st.name or "Airwindows", 1, DESCW - 46), 1, H.INK, gy + 26)

    local pos = st.name and AVPOS[st.name]
    local rx = dx + DESCW - 6
    arrow(rx - 26, gy + 6, true, pos ~= nil); arrow(rx - 12, gy + 6, false, pos ~= nil)
    if H.mouse.pressed and not H.busy() then
      if H.hit_rect(dx + 4, gy + 18, DESCW - 44, 16) then MENU.guid, MENU.shown = d.guid, false; H.mouse.pressed = false
      elseif pos and H.hit_rect(rx - 26, gy + 6, 12, 11) then
        local L = AV[pos[1]]; switch(track, d, L[(pos[2] - 2) % #L + 1]); H.mouse.pressed = false
      elseif pos and H.hit_rect(rx - 12, gy + 6, 12, 11) then
        local L = AV[pos[1]]; switch(track, d, L[pos[2] % #L + 1]); H.mouse.pressed = false
      end
    end
    menu(track, d)
    if st.msg then H.text(dx + 6, fit(st.msg, 3, DESCW - 12), 3, 0xc0392b, gy + 95) end
    if info then
      for k, ln in ipairs(wrap(info[2], 3, DESCW - 12, 5)) do H.text(dx + 6, ln, 3, H.INK, gy + 42 + (k - 1) * 11) end
    end
    if st.inp then slot(track, d, st.inp, "In", dx + 14, gy + 111, 56) end
    if st.outp then slot(track, d, st.outp, "Out", dx + 14 + 84, gy + 111, 56) end
    d.st_view = { gy = gy, aw_name = st.name, aw_n = n, aw_cat = info and info[1], aw_msg = st.msg, aw_dx = dx }
  end
  return M
end
