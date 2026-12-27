-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)






local X = {}




function X.zones(n, f)
  local z = {}
  local w = 1 / n
  local o = math.max(0, math.min(1, f)) * w
  for i = 0, n - 1 do
    local lo = i == 0 and 0 or math.max(0, i * w - o / 2)
    local hi = i == n - 1 and 1 or math.min(1, (i + 1) * w + o / 2)
    z[i + 1] = { lo, hi, i == 0 and 0 or o, i == n - 1 and 0 or o }
  end
  return z
end


function X.gain(x, zone, linear)
  local lo, hi, fi, fo = zone[1], zone[2], zone[3], zone[4]
  local t
  if x < lo or x > hi or (fo <= 0 and hi < 1 and x >= hi) then t = 0
  elseif fi > 0 and x < lo + fi then t = (x - lo) / fi
  elseif fo > 0 and x > hi - fo then t = (hi - x) / fo
  else t = 1 end
  t = math.max(0, math.min(1, t))
  return linear and t or math.sin(t * math.pi / 2)
end





local r = reaper
local function cfg(track, fx, k) local ok, v = r.TrackFX_GetNamedConfigParm(track, fx, k); return ok and v or nil end
local function ident(track, fx) return (select(2, FXRACK_ident(track, fx)) or ""):lower() end
local XFADE, XSEL = "JS:fx_rack_dock/tobo_rack_xfade.jsfx", "JS:fx_rack_dock/tobo_rack_xsel.jsfx"
function X.is_gain(track, fx) return ident(track, fx):match("tobo_rack_xfade%.jsfx$") ~= nil end
function X.is_sel(track, fx) return ident(track, fx):match("tobo_rack_xsel%.jsfx$") ~= nil end

local function walk(track)
  local top = { kids = {}, n = r.TrackFX_GetCount(track) }
  local function fill(node, depth)
    for i = 0, node.n - 1 do
      local addr
      if node.addr == nil then addr = i else addr = tonumber(cfg(track, node.addr, "container_item." .. i)) end
      if not addr then break end
      local c = { addr = addr, idx = i, guid = r.TrackFX_GetFXGUID(track, addr), parent = node, kids = {},
        par = tonumber(cfg(track, addr, "parallel") or "0") or 0, n = tonumber(cfg(track, addr, "container_count") or "") }
      node.kids[#node.kids + 1] = c
      if c.n and depth < 8 then fill(c, depth + 1) end
    end
  end
  fill(top, 0)
  return top
end
local function find(node, guid)
  for _, c in ipairs(node.kids) do
    if c.guid == guid then return c end
    local f = find(c, guid); if f then return f end
  end
end

local function slot(track, node, i)
  if node.addr == nil then return i end
  local chain = {}
  local c = node
  while c.addr ~= nil do table.insert(chain, 1, c); c = c.parent end
  local sum, mult = chain[1].idx + 1, r.TrackFX_GetCount(track) + 1
  for k = 2, #chain do sum = sum + (chain[k].idx + 1) * mult; mult = mult * (chain[k - 1].n + 1) end
  return 0x2000000 + sum + (i + 1) * mult
end
X.walk, X.find, X.slot = walk, find, slot



function X.group(track, guid)
  local t = walk(track)
  local f = find(t, guid); if not f then return nil end

  local _, wl = r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_rack_wraps", "", false)
  if f.parent.guid and (wl or ""):find(f.parent.guid, 1, true) then f = f.parent end
  local kids = f.parent.kids
  local h = f.idx + 1
  while h > 1 and kids[h].par > 0 do h = h - 1 end
  local g = { chain = f.parent, branches = {} }
  for i = h, #kids do
    if i > h and kids[i].par == 0 then break end
    g.branches[#g.branches + 1] = kids[i]
  end
  g.sel = h > 1 and X.is_sel(track, kids[h - 1].addr) and kids[h - 1] or nil
  return g
end
local function wraps_add(track, guid)
  local _, s = r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_rack_wraps", "", false)
  s = s or ""
  if not s:find(guid, 1, true) then r.GetSetMediaTrackInfo_String(track, "P_EXT:tobo_rack_wraps", s .. guid, true) end
end
local function link(track, fx, p, src, sp)
  local k = "param." .. p .. "."
  for _, kv in ipairs({ { "plink.active", 1 }, { "plink.effect", src }, { "plink.param", sp }, { "plink.scale", 1 },
      { "plink.offset", 0 }, { "mod.active", 1 } }) do
    r.TrackFX_SetNamedConfigParm(track, fx, k .. kv[1], tostring(kv[2]))
  end
end

local function gain_of(track, guid)
  local n = find(walk(track), guid)
  local last = n and n.kids[#n.kids]
  return last and X.is_gain(track, last.addr) and last.addr or nil
end
X.gain_of = gain_of


function X.write_zones(track, guid)
  local g = X.group(track, guid); if not g or not g.sel then return end
  local s = g.sel.addr
  local fade, curve, per = r.TrackFX_GetParam(track, s, 1), r.TrackFX_GetParam(track, s, 2), r.TrackFX_GetParam(track, s, 3) >= 0.5
  local z = X.zones(#g.branches, fade)
  for i, b in ipairs(g.branches) do
    local ga = gain_of(track, b.guid)
    if ga then
      if not per then for j = 1, 4 do r.TrackFX_SetParam(track, ga, j, z[i][j]) end end
      r.TrackFX_SetParam(track, ga, 5, curve)
    end
  end
end








function X.enable(track, guid, install)
  local g = X.group(track, guid)
  if not g then return false, "not found" end
  if #g.branches < 2 then return false, "not a parallel group" end
  local repair = g.sel ~= nil
  install = install or X.install
  if not (install("tobo_rack_xfade.jsfx") and install("tobo_rack_xsel.jsfx")) then return false, "cannot install the JSFX" end
  local guids, all = {}, {}
  for i, b in ipairs(g.branches) do
    all[i] = b.guid
    if not repair or not gain_of(track, b.guid) then guids[#guids + 1] = b.guid end
  end
  if repair and #guids == 0 then return false, "nothing to add" end
  local sg = repair and g.sel.guid
  local cg = g.chain.guid
  local function chain(t) return cg and find(t, cg) or t end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  for i, bg in ipairs(guids) do
    local t = walk(track)
    local b = find(t, bg)
    if not b.n then
      local par, at = b.par, b.idx



      local bases = {}
      for p = 0, r.TrackFX_GetNumParams(track, b.addr) - 1 do
        if cfg(track, b.addr, "param." .. p .. ".mod.active") == "1" then bases[p] = cfg(track, b.addr, "param." .. p .. ".mod.baseline") end
      end
      r.TrackFX_AddByName(track, "Container", false, -1000 - slot(track, chain(t), at))
      t = walk(track)
      local kn = chain(t).kids[at + 1]
      r.TrackFX_CopyToTrack(track, find(t, bg).addr, track, slot(track, kn, 0), true)
      t = walk(track)
      kn = chain(t).kids[at + 1]
      r.TrackFX_SetNamedConfigParm(track, kn.addr, "parallel", tostring(par))
      r.TrackFX_SetNamedConfigParm(track, find(t, bg).addr, "parallel", "0")
      for p, v in pairs(bases) do
        local q = cfg(track, kn.addr, ("container_map.get.0.%d"):format(p))
        if q and v then r.TrackFX_SetNamedConfigParm(track, kn.addr, "param." .. q .. ".mod.baseline", v) end
      end
      wraps_add(track, kn.guid)
      for j, a in ipairs(all) do if a == bg then all[j] = kn.guid end end
      guids[i] = kn.guid
    end
  end
  for _, bg in ipairs(guids) do
    local t = walk(track)
    local b = find(t, bg)
    r.TrackFX_AddByName(track, XFADE, false, -1000 - slot(track, b, b.n))
  end
  if not repair then
    local t = walk(track)
    r.TrackFX_AddByName(track, XSEL, false, -1000 - slot(track, chain(t), find(t, guids[1]).idx))
  end
  local t = walk(track)
  local ch = chain(t)
  local sel = repair and find(t, sg) or ch.kids[find(t, guids[1]).idx]
  for _, bg in ipairs(guids) do
    local b = find(t, bg)
    local q = tonumber(cfg(track, b.addr, ("container_map.add.%d.0"):format(b.n - 1)))
    if q then link(track, b.addr, q, ch.addr == nil and sel.addr or sel.idx, 0) end
  end
  if repair and r.TrackFX_GetParam(track, sel.addr, 3) >= 0.5 then

    local z = X.zones(#all, (r.TrackFX_GetParam(track, sel.addr, 1)))
    local new = {}
    for _, bg in ipairs(guids) do new[bg] = true end
    for i, bg in ipairs(all) do
      local ga = new[bg] and gain_of(track, bg)
      if ga then for j = 1, 4 do r.TrackFX_SetParam(track, ga, j, z[i][j]) end end
    end
  end
  X.write_zones(track, all[1])
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock2(0, repair and ("Tobo FX Rack: crossfade: %d branch%s added"):format(#guids, #guids > 1 and "es" or "")
    or ("Tobo FX Rack: crossfade on (%d branches)"):format(#guids), -1)
  return true
end


function X.disable(track, guid)
  local g = X.group(track, guid)
  if not g or not g.sel then return false, "not on" end
  local guids, sg = {}, g.sel.guid
  for i, b in ipairs(g.branches) do guids[i] = b.guid end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  for _, bg in ipairs(guids) do
    local ga = gain_of(track, bg)
    if ga then r.TrackFX_Delete(track, ga) end
  end
  local s = find(walk(track), sg)
  if s then r.TrackFX_Delete(track, s.addr) end
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock2(0, "Tobo FX Rack: crossfade off", -1)
  return true
end

return X
