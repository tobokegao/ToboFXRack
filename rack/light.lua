-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)









return function(H)
  local r, TEST = reaper, FXRACK_TEST
  local L = { SLOW = 6, IDLE = 4, STILL = 1.0, n = 0, rested = 0, skipped = 0, drawn = 0, ctx = H.ctx }
  local tp = r.time_precise
  function L.on() return (not TEST or TEST.light or FXRACK_LIGHT) and r.GetExtState(H.EXT, "light") ~= "0" end

  local quiet = false
  function L.seen() quiet = false end


  function L.rest(k, x0, x1, xs, xw, busy)
    quiet = false
    if x1 >= xs and x0 <= xs + xw then return false end
    quiet = true
    if busy or not L.live or (L.drawn + k) % L.SLOW == 0 then return false end
    L.rested = L.rested + 1
    return true
  end


  local sum, ids, nid = 0, {}, 0
  local function num(v)
    local t = type(v)
    if t == "number" then return v end
    if t == "string" then
      local i = ids[v]
      if not i then
        if nid > 5000 then ids, nid = {}, 0 end
        nid = nid + 1; i = nid; ids[v] = i
      end
      return i
    end
    if t == "userdata" then
      local ok, n = pcall(function() return #v end)
      if not ok or n == 0 then return 0 end
      local s = 0
      if n < 48 then for j = 1, n do s = s * 1.0137 + v[j] end return s end


      local m = n // 2 - 14
      for i = 0, 23 do s = s * 1.0137 + v[2 * (8 + i * m // 23)] end
      return s
    end
    return v and 1 or 0
  end
  local real, wrapped = {}, false
  for name, f in pairs(r) do
    if type(f) == "function" and (name:find("^ImGui_DrawList_Add") or name:find("^ImGui_DrawList_Path")) then real[name] = f end
  end
  local wrap = {}
  for name, f in pairs(real) do
    wrap[name] = function(dl, ...)
      local a, b, c, d, e, g, h, i = ...

      if not quiet then sum = (sum * 1.00731 + num(a) + 1.31 * num(b) + 1.73 * num(c) + 2.11 * num(d) + 2.57 * num(e)
        + (g and 3.01 * num(g) or 0) + (h and 3.37 * num(h) or 0) + (i and 3.79 * num(i) or 0)) % 1048576.0 end
      return f(dl, ...)
    end
  end
  local function watch(v)
    if v == wrapped then return end
    wrapped = v
    for name, f in pairs(real) do r[name] = v and wrap[name] or f end
  end

  local last, still_t, awake_sig, rect = nil, nil, nil, nil


  local function restless()
    if r.GetPlayState() ~= 0 then return true end
    if H.held() then L.why = "held"; return true end
    if rect then
      local x, y
      if TEST and TEST.native then x, y = TEST.native(rect) else x, y = r.GetMousePosition() end
      if x >= rect[1] and x <= rect[3] and y >= rect[2] and y <= rect[4] then return true end
    end
    local track = r.GetSelectedTrack(0, 0) or r.GetTrack(0, 0)
    local v = 0
    local ok, ti, _, _, fx, p = r.GetTouchedOrFocusedFX(0)
    if ok then
      local t = ti < 0 and r.GetMasterTrack(0) or r.GetTrack(0, ti)
      if t then v = r.TrackFX_GetParam(t, fx, p) end
    end
    local sig = tostring(track) .. "|" .. r.GetProjectStateChangeCount(0) .. "|" .. tostring(fx) .. "|" .. tostring(p) .. "|" .. v .. "|" .. (r.MIDI_GetRecentInputEvent(0))
    local new = sig ~= awake_sig
    awake_sig = sig
    if new then L.why = sig; return true end
    if track then for ch = 0, 1 do if r.Track_GetPeakInfo(track, ch) > 1e-4 then L.why = "peak"; return true end end end
    return false
  end

  function L.skip()
    L.n = L.n + 1
    L.live = L.on()
    if not L.live then watch(false); still_t = nil; return false end
    if restless() then still_t = nil; watch(false); return false end
    watch(true)
    sum = 0
    if still_t and tp() - still_t > L.STILL and L.n % L.IDLE ~= 0 then
      r.ImGui_GetConfigVar(H.ctx(), r.ImGui_ConfigVar_Flags())
      H.apc()
      L.skipped = L.skipped + 1
      return true
    end
    return false
  end

  function L.done()
    L.drawn = L.drawn + 1
    if not wrapped then last = nil; return end
    if sum ~= last then last, still_t = sum, nil end
    if not still_t then still_t = tp() end
  end

  function L.place()
    local ctx = H.ctx()
    local x, y = r.ImGui_GetWindowPos(ctx)
    local w, h = r.ImGui_GetWindowSize(ctx)
    local x0, y0 = r.ImGui_PointConvertNative(ctx, x, y, true)
    local x1, y1 = r.ImGui_PointConvertNative(ctx, x + w, y + h, true)
    rect = { math.min(x0, x1) - 16, math.min(y0, y1) - 40, math.max(x0, x1) + 16, math.max(y0, y1) + 16 }
  end
  function L.close() watch(false) end
  return L
end
