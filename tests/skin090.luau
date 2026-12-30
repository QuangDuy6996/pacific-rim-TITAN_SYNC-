-- The painted surfaces of the bay: seams meet over the edge of a tile, most of the paint below stays visible, small and glowing parts get none. lune run tests/skin090
local Lib, rb = require("../tools/mech_run050"), require("@lune/roblox")
local S = require("@lune/luau").load(require("@lune/fs").readFile("src/client/HangarSkin.luau"), { environment = { Vector2 = { new = function() end }, Vector3 = rb.Vector3, Enum = rb.Enum } })()
local now = os.clock()
for kind in S.kinds do
    local b, sum, jump, inner = S.pixels(kind), 0, 0, 0
    local function a(x, y) return buffer.readu8(b, (y * 256 + x) * 4 + 3) end
    for y = 0, 255 do
        for x = 0, 255 do sum += a(x, y) / 255 / 65536 end
        jump += math.abs(a(0, y) - a(255, y)) / 256
        inner += math.abs(a(100, y) - a(101, y)) / 256
    end
    assert(sum > 0.05 and sum < 0.45, `{kind} covers {sum}`)
    assert(jump < inner + 14, `{kind}: a seam where the tiles meet, {jump} against {inner}`)
end
assert(os.clock() - now < 3, "too slow to paint")
local M = rb.Enum.Material
local function part(x, y, z, m) return { Size = rb.Vector3.new(x, y, z), Material = m or M.Metal, Transparency = 0, Shape = rb.Enum.PartType.Block } end
assert(S.pick(part(13, 14, 1)) == "Plate" and S.pick(part(1, 58, 1)) == "Paint" and S.pick(part(27, 3, 27, M.Concrete)) == "Slab")
assert(S.pick(part(0.1, 9, 0.1)) == nil and S.pick(part(5, 5, 5, M.Neon)) == nil)
print("PASS skin090", os.clock() - now)
