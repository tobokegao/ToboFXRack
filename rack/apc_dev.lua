-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)






return function(H)
  local r = reaper
  local A = { mine = false, sel = nil, lock = nil, why = "" }
  local T = H.test
  local RSNS, OWNNS = "ReaScratch_video", "tobo_rack"
  local KNOB, TYPE, BTN = 16, 24, 58
  local now = r.time_precise


  local others = { rs = false, rl = nil, t = -1, n = -1 }
  local function fx_ident(tr, fx) local ok, id = r.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident"); return ok and id:lower() or "" end
  local function find_others()
    local rs, rl, old = false, nil, false
    local function chain(tr, rec)
      local n = rec and r.TrackFX_GetRecCount(tr) or r.TrackFX_GetCount(tr)
      for i = 0, n - 1 do
        local fx = rec and 0x1000000 + i or i
        local id = fx_ident(tr, fx)
        if id:find("reascratch.jsfx", 1, true) and not id:find("guide", 1, true) then rs = true
        elseif not rl and (id:find("realearn", 1, true) or id:find("helgobox", 1, true)) then
          local _, pn = r.TrackFX_GetParamName(tr, fx, 10, "")
          local _, p6 = r.TrackFX_GetParamName(tr, fx, 6, "")
          if pn == "DEVICE owner (rack)" then rl = { tr = tr, fx = fx }
          elseif p6 == "Device FX index" then old = true end
        end
      end
    end
    local m = r.GetMasterTrack(0)
    chain(m, false); chain(m, true)
    for t = 0, r.CountTracks(0) - 1 do chain(r.GetTrack(0, t), false) end
    others.rs, others.rl, others.old = rs, rl, old
  end
  local function fx_total()
    local n = r.TrackFX_GetCount(r.GetMasterTrack(0))
    for t = 0, r.CountTracks(0) - 1 do n = n + r.TrackFX_GetCount(r.GetTrack(0, t)) end
    return n + 1000 * r.CountTracks(0)
  end


  local function rs_do(fn) r.gmem_attach(RSNS); local ok, v = pcall(fn); r.gmem_attach(OWNNS); return ok and v end
  local hb, rs_req = 0, nil
  local function rl_get() local o = others.rl; return o and r.ValidatePtr(o.tr, "MediaTrack*") and (r.TrackFX_GetParam(o.tr, o.fx, 10)) or 0 end
  local function rl_set(v) local o = others.rl; if o and r.ValidatePtr(o.tr, "MediaTrack*") then r.TrackFX_SetParam(o.tr, o.fx, 10, v) end end


  local out_i, out_t = nil, -10
  local function find_out()
    if now() - out_t < 2 then return out_i end
    out_t, out_i = now(), nil
    for i = 0, r.GetMaxMidiOutputs() - 1 do
      local ok, n = r.GetMIDIOutputName(i, "")
      if ok and n:find("APC40", 1, true) then out_i = i; break end
    end
    return out_i
  end
  local function send(b1, b2, b3)
    if T and T.sent then T.sent[#T.sent + 1] = { b1, b2, b3 }; return true end
    local o = find_out(); if not o then return false end
    r.SendMIDIMessageToHardware(o, string.char(b1, b2, b3)); return true
  end
  local function has_out() if T and T.no_out then return false end; return (T and T.sent) and true or find_out() ~= nil end
  local function send_mode()
    local m = { 0xF0, 0x47, 0x7F, 0x29, 0x60, 0x00, 0x04, 0x41, 0x09, 0x07, 0x01, 0xF7 }
    if T and T.sent then T.sent[#T.sent + 1] = m; return end
    local o = find_out(); if o then r.SendMIDIMessageToHardware(o, string.char(table.unpack(m))) end
  end


  local last_seq, in_names = nil, {}
  local function in_name(dev)
    dev = dev & 0xFFFF
    if in_names[dev] == nil then local ok, n = r.GetMIDIInputName(dev, ""); in_names[dev] = ok and n or "" end
    return in_names[dev]
  end
  local function read_in()
    if T and T.input then return T.input() end
    local ev = {}
    local seq0 = r.MIDI_GetRecentInputEvent(0)
    if last_seq == nil then last_seq = seq0; return ev end
    local i = 0
    while true do
      local seq, buf, _, dev = r.MIDI_GetRecentInputEvent(i)
      if seq == 0 or seq <= last_seq or i > 200 then break end
      if #buf == 3 and in_name(dev):find("APC40", 1, true) then table.insert(ev, 1, { "APC40", buf:byte(1), buf:byte(2), buf:byte(3) }) end
      i = i + 1
    end
    last_seq = math.max(last_seq, seq0)
    return ev
  end


  local function devices()
    local list = {}
    local tr = H.track()
    if not tr then return list, tr end
    local mfx = H.mod_fx()
    if mfx then list[#list + 1] = { macros = true, fx = mfx, guid = "macros", name = "Macros" } end

    local m2 = H.mod2_fx and H.mod2_fx()
    if m2 and H.n_macros(tr) == 16 then list[#list + 1] = { macros = true, fx = m2, guid = "macros2", name = "Macros 9-16", m0 = 8 } end
    for _, d in ipairs(H.devs()) do if d.order and #d.order > 0 then list[#list + 1] = d end end
    return list, tr
  end
  local function cur_dev()
    if A.lock then
      local d, tr = H.dev_by_guid(A.lock.tr, A.lock.guid)
      if d then return d, { d }, tr, 1 end
      A.lock = nil
    end
    local list, tr = devices()
    if #list == 0 then return nil, list, tr end
    local idx
    for i, d in ipairs(list) do if d.guid == A.sel then idx = i end end
    if not idx then idx = math.min(#list, (list[1].macros and #list > 1) and 2 or 1); A.sel = list[idx].guid end
    return list[idx], list, tr, idx
  end
  local function knobs_of(d)
    if d.macros then
      local k = {}
      for i = 1, 8 do k[i] = { p = i - 1, name = "Macro " .. (i + (d.m0 or 0)) } end
      return k
    end
    return d.knobs or {}
  end
  local rt_cache = {}
  local function ring_type(tr, d, k)
    if not k then return 1 end
    local key = d.guid .. ":" .. k.p
    if rt_cache[key] then return rt_cache[key] end
    rt_cache[key] = A.ring_type0(tr, d, k)
    return rt_cache[key]
  end
  function A.ring_type0(tr, d, k)

    local ok, step, _, _, istog = r.TrackFX_GetParameterStepSizes(tr, d.fx, k.p)
    local _, lo, hi = r.TrackFX_GetParamEx(tr, d.fx, k.p)
    if ok and (istog or (step and step > 0 and lo and hi and (hi - lo) / step <= 24)) then return 1 end
    if lo and hi and lo < 0 and math.abs(lo + hi) < 1e-9 then return 3 end
    local n = (k.name or ""):lower()
    if n:find("pan", 1, true) or n:find("balance", 1, true) then return 3 end
    return 2
  end


  local sent_v, sent_t, sent_l, last_in, pick, pick_last = {}, {}, {}, {}, {}, {}
  local function clear_sent() sent_v, sent_t, sent_l, pick, pick_last = {}, {}, {}, {}, {} end
  local full_t, in_t = 0, 0
  local function led(n, on) local v = on and 1 or 0; if sent_l[n] ~= v then if send(0x90, n, v) then sent_l[n] = v end end end

  local function take()
    if A.mine then return end
    A.mine = true; A.take_t = now(); clear_sent()
    if others.rl then rl_set(1) end
    if others.rs then rs_do(function() r.gmem_write(440, 1); rs_req = r.gmem_read(442) end) end
    if not others.rs and not others.rl then send_mode() end
  end
  local function give_back()
    if not A.mine then return end
    A.mine = false
    for i = 0, 7 do send(0xB0, TYPE + i, 1) end
    if others.rl then rl_set(0) end
    if others.rs then rs_do(function() r.gmem_write(440, 0) end) end
    clear_sent()
  end
  A.take, A.give_back = take, give_back
  function A.touch() if not others.old then take() end end
  function A.resend() clear_sent(); if A.mine then send_mode() end end

  local shift = false
  local function on_button(n, d, list, tr, idx)
    if shift and n == BTN + 5 then if A.mine then give_back() elseif not others.old then take() end; return end
    if not A.mine or not d then return end
    if shift then
      if not d.macros then H.set_page(d, n - BTN + 1) end; clear_sent(); return
    end
    if n == BTN or n == BTN + 1 then
      local j = idx + (n == BTN and -1 or 1)
      if list[j] then A.sel = list[j].guid; clear_sent() end
    elseif n == BTN + 2 or n == BTN + 3 then
      if not d.macros then
        local pg = (d.page or 1) + (n == BTN + 2 and -1 or 1)
        if pg >= 1 and pg <= (d.pages or 1) then H.set_page(d, pg); clear_sent() end
      end
    elseif n == BTN + 4 then
      if not d.macros then r.TrackFX_SetEnabled(tr, d.fx, not r.TrackFX_GetEnabled(tr, d.fx)) end
    elseif n == BTN + 5 then
      if A.lock then A.lock = nil else A.lock = { tr = tr, guid = d.guid } end
    elseif n == BTN + 6 then
      r.TrackFX_Show(tr, d.fx, r.TrackFX_GetOpen(tr, d.fx) and 2 or 3)
    elseif n == BTN + 7 then
      H.toggle_view(d)
    end
  end

  function A.tick()
    local t = now()

    local n = fx_total()
    if n ~= others.n or t - others.t > 0.5 then
      others.n, others.t = n, t
      local had_rs, had_rl = others.rs, others.rl ~= nil
      find_others()
      if A.mine and ((others.rs and not had_rs) or (others.rl and not had_rl)) then

        A.mine = false; clear_sent()
      end
    end
    if not others.rs and not others.rl and not others.old and not A.mine then take() end

    if A.mine and others.rs then
      hb = hb + 1
      local req = rs_do(function() r.gmem_write(440, 1); r.gmem_write(441, hb); return r.gmem_read(442) end)
      if rs_req == nil then rs_req = req elseif req and req ~= rs_req then rs_req = req; give_back() end
    end
    if A.mine and others.rl and t - (A.take_t or 0) > 0.5 and rl_get() < 0.5 then A.mine = false; clear_sent() end

    local d, list, tr, idx = cur_dev()
    local ks = d and knobs_of(d) or {}
    for _, e in ipairs(read_in()) do
      local st, ch, b2, b3 = e[2] & 0xF0, e[2] & 0x0F, e[3], e[4]
      if ch == 0 then
        if (st == 0x90 or st == 0x80) and b2 == 98 then shift = st == 0x90 and b3 > 0
        elseif st == 0x90 and b3 > 0 and b2 >= BTN and b2 < BTN + 8 then
          on_button(b2, d, list, tr, idx); d, list, tr, idx = cur_dev(); ks = d and knobs_of(d) or {}
        elseif st == 0xB0 and b2 >= KNOB and b2 < KNOB + 8 and A.mine and d then
          local i = b2 - KNOB + 1
          local k = ks[i]
          in_t = t
          if k then
            local mh = H.mod_of(tr, d.fx, k)
            local v, cur = b3 / 127, H.get_user(tr, d.fx, k.p, mh)

            local go = true
            if not has_out() then
              local key = d.guid .. ":" .. k.p
              if not pick[key] then
                local lv = pick_last[key]
                if math.abs(v - cur) <= 0.03 or (lv and (lv - cur) * (v - cur) <= 0) then pick[key] = true end
                pick_last[key] = v
              end
              go = pick[key] == true
            end
            if go then H.set_user(tr, d.fx, k.p, mh, v); last_in[i] = t; sent_v[i] = b3 end
          end
        end
      end
    end
    if not A.mine then return end

    if t - full_t > 3 and t - in_t > 1 then full_t = t; clear_sent() end

    if A.take_t and (t - A.take_t > 0.2 and not A.sent2) then A.sent2 = true; clear_sent() end
    if A.take_t and (t - A.take_t > 0.5 and not A.sent5) then A.sent5 = true; clear_sent(); A.take_t = nil end
    if A.take_t == nil then A.sent2, A.sent5 = nil, nil end
    for i = 1, 8 do
      local k = ks[i]
      local ty = d and ring_type(tr, d, k) or 1
      if sent_t[i] ~= ty then if send(0xB0, TYPE + i - 1, ty) then sent_t[i] = ty end end
      local v = 0
      if k then v = math.floor(H.get_user(tr, d.fx, k.p, H.mod_of(tr, d.fx, k)) * 127 + 0.5) end
      if sent_v[i] ~= v and t - (last_in[i] or 0) > 0.4 then if send(0xB0, KNOB + i - 1, v) then sent_v[i] = v end end
    end
    local multi = d and not d.macros and (d.pages or 1) > 1
    led(BTN, idx and idx > 1)
    led(BTN + 1, idx and list[idx + 1] ~= nil)
    led(BTN + 2, multi and (d.page or 1) > 1)
    led(BTN + 3, multi and (d.page or 1) < (d.pages or 1))
    led(BTN + 4, d and not d.macros and r.TrackFX_GetEnabled(tr, d.fx))
    led(BTN + 5, A.lock ~= nil)
    led(BTN + 6, d and r.TrackFX_GetOpen(tr, d.fx))
    led(BTN + 7, d and H.graph_on(d))
  end


  function A.shown() return A.mine and A.sel or nil end
  function A.status()
    if A.mine then return "APC40 DEVICE: rack" end
    if others.rs then return "APC40 DEVICE: ReaScratch (click the rack or SHIFT + DEVICE LOCK)" end
    if others.rl then return "APC40 DEVICE: ReaLearn (click the rack or SHIFT + DEVICE LOCK)" end
    if others.old then return "APC40 DEVICE: ReaLearn (its preset has no owner switch yet: load the APC40 preset again)" end
    return "APC40 DEVICE: -"
  end
  function A.select(guid) A.sel = guid; clear_sent() end

  function A.quit()
    if not A.mine then return end
    A.mine = false
    if others.rl then rl_set(0) end
    if others.rs then rs_do(function() r.gmem_write(440, 0) end) end
  end
  return A
end
