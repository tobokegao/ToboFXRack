-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)















local r = reaper
return function(H, S)
  local M = {}
  M.KINDS = { { "AmpliTube 5", "at5", 452, false } }
  function M.kind(name) for _, k in ipairs(M.KINDS) do if name:find(k[1], 1, true) then return k[2] end end end
  function M.width(kind) for _, k in ipairs(M.KINDS) do if k[2] == kind then return k[3] end end end
  function M.scope() return false end
  local BLUE, LINE, CELL, ORANGE = 0x006599, 0xa9b0b8, 0xf0f1f3, 0xff7a14
  local DIR = debug.getinfo(1, "S").source:match("@?(.*[/\\])")
  local PAK = "C:/Program Files/IK Multimedia/AmpliTube 5/AmpliTube 5.pak"
  local EMPTY = "773b8ea7-b54a-4a3c-99df-ffbbf6d29271"


  local NAMES
  local function names()
    if NAMES then return NAMES end
    NAMES = {}
    local f = io.open(PAK, "rb")
    if not f then return NAMES end
    local size = f:seek("end")
    local cache = DIR .. "data/at5_names.lua"
    local ok, t = pcall(dofile, cache)
    if ok and type(t) == "table" and t.size == size and t.names then f:close(); NAMES = t.names; return NAMES end


    f:seek("set", 0)
    local s = f:read(16 * 1024 * 1024) or ""
    f:close()
    local a = s:find('"Models"', 1, true)
    if not a then return NAMES end
    local n = 0
    for o in s:gmatch("{([^{}]*)}", a) do
      local g = o:match('"Guid"%s*:%s*"([%x%-]+)"')
      local nm = o:match('"Name"%s*:%s*"([^"]*)"')
      if g and nm and not NAMES[g] then NAMES[g] = nm; n = n + 1 end
    end
    local h = io.open(cache, "w")
    if h then
      h:write("-- AmpliTube 5's model names (GUID -> name), read from AmpliTube 5.pak by at5_more.lua; made again when the\n")
      h:write("-- .pak's size changes\nreturn { size = ", tostring(size), ", names = {\n")
      local keys = {}
      for g in pairs(NAMES) do keys[#keys + 1] = g end
      table.sort(keys)
      for _, g in ipairs(keys) do h:write(("  [%q] = %q,\n"):format(g, NAMES[g])) end
      h:write("} }\n")
      h:close()
    end
    return NAMES
  end
  M.names = names

  local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local B64I = {}
  for i = 1, 64 do B64I[B64:byte(i)] = i - 1 end
  local function unb64(t)
    local out, acc, bits = {}, 0, 0
    for i = 1, #t do
      local v = B64I[t:byte(i)]
      if v then
        acc = ((acc << 6) | v) & 0xFFFFFF; bits = bits + 6
        if bits >= 8 then bits = bits - 8; out[#out + 1] = string.char((acc >> bits) & 0xFF) end
      end
    end
    return table.concat(out)
  end
  local function unesc(s)
    return (s:gsub("&apos;", "'"):gsub("&quot;", '"'):gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&"))
  end
  local function attrs(s)
    local t, order = {}, {}
    for k, v in s:gmatch('([%w_]+)="([^"]*)"') do t[k] = unesc(v); order[#order + 1] = k end
    return t, order
  end

  local function b64(t)
    local out = {}
    for i = 1, #t, 3 do
      local a1, a2, a3 = t:byte(i, i + 2)
      local n = (a1 << 16) | ((a2 or 0) << 8) | (a3 or 0)
      out[#out + 1] = B64:sub((n >> 18) + 1, (n >> 18) + 1) .. B64:sub(((n >> 12) & 63) + 1, ((n >> 12) & 63) + 1)
        .. (a2 and B64:sub(((n >> 6) & 63) + 1, ((n >> 6) & 63) + 1) or "=") .. (a3 and B64:sub((n & 63) + 1, (n & 63) + 1) or "=")
    end
    return table.concat(out)
  end


  local function rle(t, i) local b1, b2, b3, b4 = t:byte(i, i + 3); return b1 | (b2 << 8) | (b3 << 16) | (b4 << 24) end
  local function rbe(t, i) local b1, b2, b3, b4 = t:byte(i, i + 3); return (b1 << 24) | (b2 << 16) | (b3 << 8) | b4 end
  local function le32(v) return string.char(v & 255, (v >> 8) & 255, (v >> 16) & 255, (v >> 24) & 255) end
  local function be32(v) return string.char((v >> 24) & 255, (v >> 16) & 255, (v >> 8) & 255, v & 255) end
  local function put(t, i, b) return t:sub(1, i - 1) .. b .. t:sub(i + #b) end
  M.b64, M.unb64 = b64, unb64
  function M.with_automation(bin, el)
    local a, b = bin:find("<Automation[^>]*/>")
    local px = bin:find('<?xml version="1.0" encoding="UTF-8" ?><Program', 1, true)
    if not a or not px or bin:byte(px - 4) ~= 2 or bin:sub(9, 12) ~= "VstW" or bin:sub(25, 28) ~= "CcnK" then return nil end
    local dl = #el - (b - a + 1)
    local js = bin:byte(px - 3) | (bin:byte(px - 2) << 8)
    if js + dl > 65535 then return nil end
    local t = bin:sub(1, a - 1) .. el .. bin:sub(b + 1)
    t = put(t, 1, le32(rle(t, 1) + dl)); t = put(t, 29, be32(rbe(t, 29) + dl)); t = put(t, 181, be32(rbe(t, 181) + dl))
    return put(t, px - 3, string.char((js + dl) & 255, ((js + dl) >> 8) & 255))
  end

  function M.slots(P)
    local t = {}
    for k, v in pairs((P.blocks.Automation or { a = {} }).a) do
      local n = tonumber(k:match("^Slot(%d+)$"))
      local g, key, loc = v:match("^([%x%-]+):([^:]+):%((%w+)%)$")
      if n and g then t[n] = { guid = g, key = key, loc = loc } end
    end
    return t
  end





  local LEARNT = {}
  function M.is_dead(model, key) return LEARNT[(model or "") .. key] == false end
  function M.names_for(key)
    local ch, base = key:match("^Ch(%d+)_(.+)$")
    base = base or key
    local bases = { base }
    local sp = base:gsub("(%l)(%u)", "%1 %2"):gsub("(%a)(%d)", "%1 %2")
    if sp ~= base then bases[#bases + 1] = sp; bases[#bases + 1] = (sp:gsub(" ", " - ")) end

    local AL = { Mid = { "Middle" }, Vol = { "Volume" }, Eq = { "EQ" }, Pres = { "Presence" }, Lo = { "Low" }, Hi = { "High" },
      Volume = { "Output Master", "Master Volume", "Master" }, Gain = { "Input Gain" }, LeadVolume = { "Lead Master" } }
    for _, x in ipairs(AL[base] or {}) do bases[#bases + 1] = x end
    local t, seen = {}, {}
    local function add(x) if not seen[x] and #x < 60 then seen[x] = true; t[#t + 1] = x end end
    for _, b in ipairs(bases) do
      if ch then add(("%s (Ch. %s)"):format(b, ch)); add(("%s Ch. %s"):format(b, ch)); add(("%s (Ch %s)"):format(b, ch)); add(("%s Ch %s"):format(b, ch))
      else add(b) end
    end
    return t
  end

  function M.attr_of(P, loc, shown)
    local blk = P.blocks[loc]
    if not blk then return nil end
    for _, k in ipairs(M.amp_knobs(blk)) do
      if LEARNT[(blk.a.Model or "") .. k.key] == shown then return k.key end
      for _, nm in ipairs(M.names_for(k.key)) do if nm == shown then return k.key end end
    end
  end
  function M.slot_of(P, loc, key)
    for n, sl in pairs(M.slots(P)) do if sl.loc == loc and (sl.key == key or M.attr_of(P, loc, sl.key) == key) then return n end end
  end
  local function auto_el(P, slots)
    local nslots = tonumber((P.blocks.Automation or { a = {} }).a.Slots) or 16
    local t = { ('<Automation Slots="%d"'):format(nslots) }
    for n = 0, nslots - 1 do
      local sl = slots[n]
      if sl then t[#t + 1] = (' Slot%d="%s:%s:(%s)"'):format(n, sl.guid, sl.key, sl.loc) end
    end
    return table.concat(t) .. " />"
  end


  local CHAINS = { Chain11 = { "A" }, Chain12 = { "A", "B" }, Chain13 = { "A", "B", "C" }, Chain22 = { "A", "B" } }
  local CHAIN_NAME = { Chain11 = "1 amp", Chain12 = "2 amps", Chain13 = "3 amps", Chain22 = "Stereo" }
  function M.parse(x)
    local P = { blocks = {} }
    local pa = attrs(x:match("<Program([^>]*)>") or "")
    P.preset = pa.PresetName or ""
    P.chain = attrs(x:match("<Chain([^>]*)/?>") or "").Preset or ""
    P.out = tonumber(attrs(x:match("<Output([^>]*)/?>") or "").Output or "")

    local i = 1
    while true do
      local s, e, tag, a = x:find("<(%u[%w]*)%s([^>]*)>", i)
      if not s then break end
      local selfclose = a:sub(-1) == "/"
      local body = ""
      local ne = e
      if not selfclose then
        local cs, ce = x:find("</" .. tag .. ">", e + 1, true)
        if cs then body = x:sub(e + 1, cs - 1); ne = ce end
      end
      if tag ~= "Program" then
        local at = attrs(a)
        P.blocks[tag] = { a = at, body = body }
        i = ne + 1
      else
        i = e + 1
      end
    end
    return P
  end



  local TONE = { "gain", "drive", "input", "volume", "master", "bass", "low", "mid", "treble", "high", "presence",
    "reverb", "output" }
  function M.amp_knobs(blk)
    local a, order = attrs(blk.body:match("<Amp%s([^>]*)/?>") or "")
    local ch = nil
    for _, k in ipairs(order) do
      local base = k:match("^Channel_") and a[k]
      if base then ch = tonumber(base:match("%d+")) end
    end
    local t = {}
    for i, k in ipairs(order) do
      local nm = k:gsub("_[^_]+$", "")
      local c = nm:match("^Ch(%d+)_")
      if not c or tonumber(c) == ch then
        nm = nm:gsub("^Ch%d+_", "")
        t[#t + 1] = { name = nm, v = a[k], num = tonumber(a[k]), i = i, key = k:gsub("_[^_]+$", "") }
      end
    end

    local function rank(k)
      local l = k.name:lower()
      for j, w in ipairs(TONE) do if l == w or l:find("^" .. w) then return j end end
      return k.num and 100 or 200
    end
    table.sort(t, function(p, q) local a1, b1 = rank(p), rank(q); if a1 ~= b1 then return a1 < b1 end; return p.i < q.i end)
    for _, k in ipairs(t) do k.tone = rank(k) < 100 end
    return t
  end

  local function slots(blk)
    local t = {}
    if not blk then return t end
    for k = 0, 7 do
      local g = blk.a["Stomp" .. k]
      if g and g ~= EMPTY then t[#t + 1] = names()[g] or "?" end
    end
    return t
  end
  local function off(blk) return blk and (blk.a.Bypass == "1" or blk.a.Mute == "1") end
  local function model_name(blk, key)
    if not blk then return nil end
    local g = blk.a[key]
    local nm = g and names()[g]
    if nm then return nm end

    local suf = blk.body:match('[%w]+_([%w]+)="')
    return suf or "?"
  end

  local ST = {}
  local function stt(d) local s = ST[d.guid] or { path = 1, t = -1 }; ST[d.guid] = s; return s end
  M.st = stt

  function M.state(track, d)
    local s = stt(d)
    local now = r.time_precise()
    if now - s.t >= 1.0 or not s.P then
      s.t = now
      local ok, c = r.TrackFX_GetNamedConfigParm(track, d.fx, "vst_chunk")
      if ok and c ~= s.raw then
        s.raw = c
        local bin = unb64(c)
        s.bin = bin
        local a = bin:find("<Program", 1, true)
        local b = a and bin:find("</Program>", a, true)
        s.P = a and b and M.parse(bin:sub(a, b + 9)) or { blocks = {}, preset = "", chain = "" }
        M.sync(track, d, s)
      end
    end
    return s.P
  end

  local function state_value(P, loc, key)
    local blk = P.blocks[loc]
    if not blk then return nil end
    return tonumber(blk.body:match("[%s<]" .. key:gsub("%p", "%%%0") .. '_[%w]+="([^"]*)"'))
  end





  function M.range(track, fx, n)
    local _, a = r.TrackFX_FormatParamValueNormalized(track, fx, n, 0, "")
    local _, b = r.TrackFX_FormatParamValueNormalized(track, fx, n, 1, "")
    local lo, hi = tonumber(a), tonumber(b)
    if lo and hi and hi > lo then return lo, hi end
  end
  local function to_norm(track, fx, n, v)
    local lo, hi = M.range(track, fx, n)
    if not lo then return nil end
    return math.max(0, math.min(1, (v - lo) / (hi - lo)))
  end
  function M.sync(track, d, s)
    s.synced = s.synced or {}
    for n, sl in pairs(M.slots(s.P)) do
      local ak = M.attr_of(s.P, sl.loc, sl.key)
      local sv = ak and state_value(s.P, sl.loc, ak)
      local tag = sl.guid .. sl.key .. sl.loc
      if sv and s.synced[n] ~= tag and not H.busy() then
        s.synced[n] = tag
        local nv = to_norm(track, d.fx, n, sv)
        if nv and math.abs(r.TrackFX_GetParamNormalized(track, d.fx, n) - nv) > 0.002 then
          r.TrackFX_SetParamNormalized(track, d.fx, n, nv)
          s.synced_n = (s.synced_n or 0) + 1
        end
      end
    end
  end





  local function raw_write(track, d, slots)
    local s = stt(d)
    s.t = -1; M.state(track, d)
    local nb = s.bin and M.with_automation(s.bin, auto_el(s.P, slots))
    if not nb then return false end
    local ok = r.TrackFX_SetNamedConfigParm(track, d.fx, "vst_chunk", b64(nb))
    M.writes = (M.writes or 0) + 1
    s.t = -1; s.raw = nil
    M.state(track, d)
    for n, sl in pairs(M.slots(s.P)) do
      local ak = M.attr_of(s.P, sl.loc, sl.key)
      local sv = ak and state_value(s.P, sl.loc, ak)
      local nv = sv and to_norm(track, d.fx, n, sv)
      if nv then r.TrackFX_SetParamNormalized(track, d.fx, n, nv) end
    end
    return ok
  end



  local function batch(track, d, what, fn)
    r.Undo_OnStateChangeEx2(0, "Tobo FX Rack: AmpliTube 5 state", 2, d.fx)
    r.Undo_BeginBlock2(0)
    local res = fn()
    r.Undo_EndBlock2(0, "Tobo FX Rack: AmpliTube 5 " .. what, -1)
    if H.rescan then H.rescan() end
    return res
  end




  local XS = "tobo_fx_rack_at5"
  local function learnt(lk)
    if LEARNT[lk] == nil then
      local v = r.GetExtState(XS, lk)
      if v == "-" then LEARNT[lk] = false elseif v ~= "" then LEARNT[lk] = v end
    end
    return LEARNT[lk]
  end
  local function remember(lk, v) LEARNT[lk] = v; r.SetExtState(XS, lk, v or "-", true) end
  M.learnt = learnt






  function M.apply(track, d, adds, outs)
    local s = stt(d)
    s.t = -1; M.state(track, d)
    local P = s.P
    local slots = M.slots(P)
    for _, n in ipairs(outs or {}) do slots[n] = nil end
    local nslots = tonumber((P.blocks.Automation or { a = {} }).a.Slots) or 16
    local function free() for i = 0, nslots - 1 do if not slots[i] then return i end end end
    local new = {}
    for _, ad in ipairs(adds or {}) do
      local blk = P.blocks[ad.loc]
      if blk and blk.a.Model then
        local list = {}
        for _, k in ipairs(M.amp_knobs(blk)) do
          if k.num and k.key == ad.first then table.insert(list, 1, k) elseif k.num and k.tone then list[#list + 1] = k end
        end
        for _, k in ipairs(list) do
          local lk = blk.a.Model .. k.key
          local known = learnt(lk)
          local here = false
          for _, sl in pairs(slots) do if sl.loc == ad.loc and (sl.key == known or M.attr_of(P, ad.loc, sl.key) == k.key) then here = true end end
          if known ~= false and not here then
            local n = free()
            if not n then break end
            local c = M.names_for(k.key)
            local nm = known or c[1]
            slots[n] = { guid = blk.a.Model, key = nm, loc = ad.loc }
            new[#new + 1] = { n = n, lk = lk, loc = ad.loc, key = k.key, guid = blk.a.Model, known = known ~= nil, rest = c, tried = nm }
          end
        end
      end
    end
    local what = #new > 0 and "knobs to slots" or "slots"
    batch(track, d, what, function()
      raw_write(track, d, slots)
      for round = 1, 5 do
        local again = false
        local got = M.slots(s.P)
        for _, e in ipairs(new) do
          if not e.done then
            local sl = got[e.n]
            if sl and sl.loc == e.loc and sl.key == e.tried then
              if M.range(track, d.fx, e.n) then remember(e.lk, e.tried)
              else remember(e.lk, false); slots[e.n] = nil; again = true; M.dead = (M.dead or 0) + 1 end
              e.done = true
            else
              local nxt
              if not e.known and round <= 3 then for i, nm in ipairs(e.rest) do if nm == e.tried then nxt = e.rest[i + 1] end end end
              if nxt then e.tried = nxt; slots[e.n] = { guid = e.guid, key = nxt, loc = e.loc }
              else remember(e.lk, false); slots[e.n] = nil; e.done = true end
              again = true
            end
          end
        end
        if not again then break end
        raw_write(track, d, slots)
      end
    end)
    local first = adds and adds[1]
    return first and M.slot_of(s.P, first.loc, first.first)
  end

  local function busy_transport() return r.GetPlayState() & 5 ~= 0 end
  function M.request(track, d, add, out)
    local s = stt(d)
    if busy_transport() then
      s.pend = s.pend or { adds = {}, outs = {} }
      if add then
        local dup = false
        for _, a in ipairs(s.pend.adds) do if a.loc == add.loc then dup = true end end
        if not dup then s.pend.adds[#s.pend.adds + 1] = add end
      end
      if out then s.pend.outs[#s.pend.outs + 1] = out end
      return nil
    end
    return M.apply(track, d, add and { add } or {}, out and { out } or {})
  end
  function M.pending(d, loc, n)
    local p = stt(d).pend
    if not p then return false end
    if loc then for _, a in ipairs(p.adds) do if a.loc == loc then return true end end end
    if n then for _, o in ipairs(p.outs) do if o == n then return true end end end
    return false
  end
  function M.pending_first(d, loc)
    local p = stt(d).pend
    if p then for _, a in ipairs(p.adds) do if a.loc == loc then return a.first end end end
  end
  function M.flush(track, d)
    local s = stt(d)
    if s.pend and not busy_transport() and not H.busy() then
      local p = s.pend; s.pend = nil
      M.apply(track, d, p.adds, p.outs)
    end
  end
  function M.unassign(track, d, n) return M.request(track, d, nil, n) end

  function M.knob_names(track, d)
    local s = stt(d)
    if not s.P then M.state(track, d) end
    if not s.P then return nil end
    local t = {}
    for n, sl in pairs(M.slots(s.P)) do t[n] = sl.key:gsub("^Ch(%d+)_", "Ch%1 ") .. " " .. sl.loc:sub(-1) end
    return t
  end

  local function pill(x, y, w, label, on, pale)
    H.box(x, y, w, 13, on and H.ONC or H.WHITE)
    H.label_box(x, y, w, 13, label, 3, not on and pale and H.PALE or H.INK)
  end

  local function fit(s, w)
    local px = H.u(w)
    if H.measure(s, 3) <= px then return s end
    while #s > 1 and H.measure(s .. "..", 3) > px do s = s:sub(1, -2) end
    return s .. ".."
  end

  function M.draw(track, d, x0)
    local s = stt(d)
    M.flush(track, d)
    local P = M.state(track, d)
    local W = M.width("at5")
    local y = H.M + 22

    H.text(x0 + 8, "PRESET", 3, H.INK, y + 6.5)

    local PWD = W - 8 - 44 - 50 - 6 - (P.out and 46 or 0)
    H.box(x0 + 44, y, PWD, 13, H.WHITE)
    H.label_box(x0 + 44, y, PWD, 13, fit(P.preset ~= "" and P.preset or "(no name)", PWD - 10), 3, H.INK)
    pill(x0 + 44 + PWD + 6, y, 50, CHAIN_NAME[P.chain] or (P.chain ~= "" and P.chain or "?"), false)
    if P.out then H.text(x0 + W - 8, ("Out %d%%"):format(math.floor(P.out * 100 + 0.5)), 3, H.INK, y + 6.5, "r") end

    local paths = CHAINS[P.chain] or { "A", "B", "C" }
    local B = P.blocks
    local spare = (3 - math.min(3, #paths)) * 17 / 4
    local gy = y + 17 + spare
    local RH = 17
    local stomps = {}
    for _, g in ipairs({ "StompA1", "StompA2", "StompStereo", "StompB1", "StompB2", "StompB3" }) do
      for _, nm in ipairs(slots(B[g])) do stomps[#stomps + 1] = nm end
    end
    H.text(x0 + 8, "STOMPS", 3, H.INK, gy + 6.5)
    H.text(x0 + 52, fit(#stomps > 0 and table.concat(stomps, ", ") or "none", 160), 3, #stomps > 0 and H.INK or H.PALE, gy + 6.5)

    local ms = slots(B.RackMaster)
    local mx = x0 + 228
    H.text(mx, "MASTER", 3, H.INK, gy + 6.5)
    H.text(mx + 42, fit(#ms > 0 and table.concat(ms, ", ") .. (off(B.RackMaster) and " (off)" or "") or "none", W - 8 - (mx + 42 - x0)), 3,
      (#ms > 0 and not off(B.RackMaster)) and H.INK or H.PALE, gy + 6.5)
    gy = gy + 15 + spare
    for i, L in ipairs(paths) do
      local yy = gy + (i - 1) * RH
      local amp, cab = B["Amp" .. L], B["Cab" .. L]
      local sel = s.path == i
      if H.mouse.pressed and not H.busy() and H.hit_rect(x0 + 6, yy - 1, W - 12, 15) then s.path = i; H.mouse.pressed = false; sel = true end
      pill(x0 + 8, yy, 14, L, sel)
      local rk = slots(B["LoopFx" .. L])
      for _, nm in ipairs(slots(B["Rack" .. L])) do rk[#rk + 1] = nm end
      local x = x0 + 28
      pill(x, yy, 96, fit(#rk > 0 and table.concat(rk, ", ") or "no rack", 88), false, #rk == 0)
      x = x + 100
      pill(x, yy, 140, fit(model_name(amp, "Model") or "-", 132), false, off(amp))
      x = x + 144
      pill(x, yy, W - 8 - (x - x0), fit(model_name(cab, "CabModel") or "-", W - 16 - (x - x0)), false, off(cab))
    end

    local amp = B["Amp" .. (paths[s.path] or "A")]
    local ky = gy + math.min(3, #paths) * RH + 4.5 + spare
    if amp then
      local ks = M.amp_knobs(amp)
      local n, kx = 0, x0 + 8
      local cw = math.max(40, (W - 16) / math.max(1, #ks))
      d.at5_geo = { cw = cw, y = ky + 21, row = gy }
      for _, k in ipairs(ks) do
        if kx + cw > x0 + W - 4 then break end
        local cx = kx + cw / 2


        local cy = ky + 21
        local loc = "Amp" .. (paths[s.path] or "A")
        local sn = M.slot_of(P, loc, k.key)
        local hit = H.hit_rect(cx - 12, cy - 12, 24, 24)
        if sn == nil and k.num and k.num >= 0 and k.num <= 10 and H.mouse.pressed and not H.busy() and hit then
          sn = M.request(track, d, { loc = loc, first = k.key })


          H.mouse.pressed = false
        end


        local dead = sn == nil and M.is_dead(B[loc] and B[loc].a.Model, k.key)


        local wait = (sn == nil and not dead and k.num and (k.tone or M.pending_first(d, loc) == k.key) and M.pending(d, loc))
          or (sn ~= nil and M.pending(d, nil, sn))
        H.text(cx, fit((k.name:upper():gsub("SENSITIVITY", "SENS")), cw - 2), 3, wait and ORANGE or (sn ~= nil and BLUE or (dead and H.PALE or H.INK)), cy - 19, "c")
        if sn ~= nil then

          local v = H.knob_control(track, { fx = d.fx, name = d.name }, { p = sn, name = k.name }, cx, cy)
          H.knob(cx, cy, v, H.WHITE, nil, nil, 7)
          local _, fv = r.TrackFX_GetFormattedParamValue(track, d.fx, sn, "")
          H.text(cx, fv ~= "" and fv or ("%.1f"):format(v * 10), 3, H.INK, cy + 15, "c")
          if H.mouse.rpressed and hit then H.mouse.rpressed = false; M.unassign(track, d, sn) end
        elseif k.num and k.num >= 0 and k.num <= 10 then
          H.knob(cx, cy, k.num / 10, H.WHITE, nil, nil, 7)
          H.text(cx, ("%.1f"):format(k.num), 3, H.INK, cy + 15, "c")
        else
          H.label_box(kx + 2, cy - 6.5, cw - 4, 13, fit(k.v, cw - 6), 3, H.INK)
        end
        kx = kx + cw; n = n + 1
      end
      d.at5_knobs = n
    end
    d.at5 = P
  end
  return M
end
