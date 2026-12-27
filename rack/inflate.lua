-- Tobo FX Rack - Copyright (C) 2026 Tobokegao - AGPL-3.0 (see LICENSE and THIRD_PARTY_NOTICES.md)



local M = {}

local B64 = {}
do
  local a = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  for i = 1, 64 do B64[a:byte(i)] = i - 1 end
end
function M.b64(s)
  local out, n, acc, bits = {}, 0, 0, 0
  for i = 1, #s do
    local v = B64[s:byte(i)]
    if v then
      acc = (acc << 6) | v; bits = bits + 6
      if bits >= 8 then
        bits = bits - 8
        n = n + 1; out[n] = string.char((acc >> bits) & 255)
      end
    end
  end
  return table.concat(out)
end


local function reader(s, pos)
  local R = { s = s, p = pos, bit = 0, cur = 0 }
  function R.need(n)
    local v, got = 0, 0
    while got < n do
      if R.bit == 0 then
        R.cur = R.s:byte(R.p) or error("inflate: past the end")
        R.p = R.p + 1; R.bit = 8
      end
      local take = math.min(n - got, R.bit)
      v = v | (((R.cur >> (8 - R.bit)) & ((1 << take) - 1)) << got)
      R.bit = R.bit - take; got = got + take
    end
    return v
  end
  function R.align() R.bit = 0 end
  return R
end


local function huff(lengths, n)
  local count, offs, sym = {}, {}, {}
  for l = 0, 15 do count[l] = 0 end
  for i = 0, n - 1 do count[lengths[i] or 0] = count[lengths[i] or 0] + 1 end
  count[0] = 0
  offs[1] = 0
  for l = 1, 14 do offs[l + 1] = offs[l] + count[l] end
  for i = 0, n - 1 do
    local l = lengths[i] or 0
    if l > 0 then sym[offs[l]] = i; offs[l] = offs[l] + 1 end
  end
  return { count = count, sym = sym }
end
local function decode(R, h)
  local code, first, index = 0, 0, 0
  for l = 1, 15 do
    code = code | R.need(1)
    local c = h.count[l]
    if code - c < first then return h.sym[index + (code - first)] end
    index = index + c; first = (first + c) << 1; code = code << 1
  end
  error("inflate: bad code")
end

local LBASE = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
local LEXT = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
local DBASE = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073,
  4097, 6145, 8193, 12289, 16385, 24577 }
local DEXT = { 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13 }
local FIXL, FIXD
do
  local l = {}
  for i = 0, 143 do l[i] = 8 end
  for i = 144, 255 do l[i] = 9 end
  for i = 256, 279 do l[i] = 7 end
  for i = 280, 287 do l[i] = 8 end
  FIXL = huff(l, 288)
  local d = {}
  for i = 0, 29 do d[i] = 5 end
  FIXD = huff(d, 30)
end
local ORD = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }


function M.inflate(s, pos)
  local R = reader(s, pos or 1)
  local out, n = {}, 0
  repeat
    local final = R.need(1)
    local typ = R.need(2)
    if typ == 0 then
      R.align()
      local len = s:byte(R.p) | (s:byte(R.p + 1) << 8)
      R.p = R.p + 4
      for i = 0, len - 1 do n = n + 1; out[n] = s:byte(R.p + i) end
      R.p = R.p + len
    else
      local lh, dh
      if typ == 1 then lh, dh = FIXL, FIXD
      elseif typ == 2 then
        local nlen, ndist, ncode = R.need(5) + 257, R.need(5) + 1, R.need(4) + 4
        local cl = {}
        for i = 1, 19 do cl[ORD[i]] = 0 end
        for i = 1, ncode do cl[ORD[i]] = R.need(3) end
        local ch = huff(cl, 19)
        local lens, i = {}, 0
        while i < nlen + ndist do
          local sym = decode(R, ch)
          if sym < 16 then lens[i] = sym; i = i + 1
          else
            local rep, val = 0, 0
            if sym == 16 then val = lens[i - 1]; rep = 3 + R.need(2)
            elseif sym == 17 then rep = 3 + R.need(3)
            else rep = 11 + R.need(7) end
            for _ = 1, rep do lens[i] = val; i = i + 1 end
          end
        end
        local ll, dl = {}, {}
        for k = 0, nlen - 1 do ll[k] = lens[k] end
        for k = 0, ndist - 1 do dl[k] = lens[nlen + k] end
        lh, dh = huff(ll, nlen), huff(dl, ndist)
      else error("inflate: bad block type") end
      while true do
        local sym = decode(R, lh)
        if sym < 256 then n = n + 1; out[n] = sym
        elseif sym == 256 then break
        else
          sym = sym - 257
          local len = LBASE[sym + 1] + R.need(LEXT[sym + 1])
          local ds = decode(R, dh)
          local dist = DBASE[ds + 1] + R.need(DEXT[ds + 1])
          local from = n - dist
          for k = 1, len do n = n + 1; out[n] = out[from + k] end
        end
      end
    end
  until final == 1

  local parts = {}
  for i = 1, n, 4096 do parts[#parts + 1] = string.char(table.unpack(out, i, math.min(n, i + 4095))) end
  return table.concat(parts)
end


function M.zlib(s)
  for i = 1, math.min(#s - 2, 64) do
    local a, b = s:byte(i), s:byte(i + 1)
    if a == 0x78 and (b == 0x01 or b == 0x5e or b == 0x9c or b == 0xda) then
      local ok, r = pcall(M.inflate, s, i + 2)
      if ok then return r end
    end
  end
end
return M
