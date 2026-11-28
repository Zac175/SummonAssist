-- ============================================================================
-- SHA256.lua  —  SummonAssist
-- Pure-Lua SHA-256, used to authenticate roster syncs with a shared secret.
-- The secret itself is never transmitted: only a truncated HMAC-style tag is.
-- Implemented with the `bit` library (present in WoW Classic Lua 5.1).
-- Validated against the NIST SHA-256 test vectors.
-- Loaded AFTER Core.lua so the SummonAssist table already exists.
-- ============================================================================

local _, addon = ... -- unused; namespace is the global SummonAssist set in Core.lua

local bit = bit or (rawget(_G, "bit"))
if not bit then return end -- no bit lib → sync auth simply unavailable (falls back to trust list)

local band, bor, bxor, bnot = bit.band, bit.bor, bit.bxor, bit.bnot
local rshift, lshift        = bit.rshift, bit.lshift
local sfmt, schar, sbyte    = string.format, string.char, string.byte
local floor                 = math.floor
local TWO32                 = 4294967296

local function u32(n) return n % TWO32 end
local function rrot(x, n) return u32(bor(rshift(x, n), lshift(x, 32 - n))) end

local K = {
0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2,
}

local w = {}

local function sha256(msg)
    local h0,h1,h2,h3 = 0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a
    local h4,h5,h6,h7 = 0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19

    local bitlen = #msg * 8
    msg = msg .. "\128"
    while (#msg % 64) ~= 56 do msg = msg .. "\0" end
    for i = 7, 0, -1 do
        msg = msg .. schar(floor(bitlen / (2 ^ (8 * i))) % 256)
    end

    for chunk = 1, #msg, 64 do
        for i = 0, 15 do
            local p = chunk + i * 4
            w[i] = u32(bor(lshift(sbyte(msg, p), 24), lshift(sbyte(msg, p+1), 16),
                           lshift(sbyte(msg, p+2), 8), sbyte(msg, p+3)))
        end
        for i = 16, 63 do
            local s0 = bxor(rrot(w[i-15], 7), rrot(w[i-15], 18), rshift(w[i-15], 3))
            local s1 = bxor(rrot(w[i-2], 17), rrot(w[i-2], 19), rshift(w[i-2], 10))
            w[i] = u32(w[i-16] + s0 + w[i-7] + s1)
        end

        local a,b,c,d,e,f,g,h = h0,h1,h2,h3,h4,h5,h6,h7
        for i = 0, 63 do
            local S1  = bxor(rrot(e,6), rrot(e,11), rrot(e,25))
            local ch  = bxor(band(e,f), band(bnot(e), g))
            local t1  = u32(h + S1 + ch + K[i+1] + w[i])
            local S0  = bxor(rrot(a,2), rrot(a,13), rrot(a,22))
            local maj = bxor(band(a,b), band(a,c), band(b,c))
            local t2  = u32(S0 + maj)
            h=g; g=f; f=e; e=u32(d + t1); d=c; c=b; b=a; a=u32(t1 + t2)
        end

        h0=u32(h0+a); h1=u32(h1+b); h2=u32(h2+c); h3=u32(h3+d)
        h4=u32(h4+e); h5=u32(h5+f); h6=u32(h6+g); h7=u32(h7+h)
    end

    local function hex(x)
        return sfmt("%02x%02x%02x%02x",
            band(rshift(x,24),0xFF), band(rshift(x,16),0xFF),
            band(rshift(x,8),0xFF), band(x,0xFF))
    end
    return hex(h0)..hex(h1)..hex(h2)..hex(h3)..hex(h4)..hex(h5)..hex(h6)..hex(h7)
end

if SummonAssist then
    SummonAssist.SHA256 = sha256
end
