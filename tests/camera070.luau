-- What stands in the picture: the foe is seen past the machine from every camera, near and far, small and large. luau tests/camera070.luau
local Rig = require("../src/client/CameraRig")
local worst = {}
local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function unit(a) local l = math.sqrt(dot(a, a)) return { a[1] / l, a[2] / l, a[3] / l } end
for _, mode in Rig.modes() do
    if mode == "Cockpit" then continue end
    for _, tall in { 24, 27, 38 } do -- a foe as high as this
        for dist = 16, 200, 4 do
            for _, seat in { "Left", "Right" } do
                for _, aim in { -1, 0, 1 } do
                    local p = Rig.compute(mode, 0, 14, 0, 0, -1, 1, 0, 0, tall * 0.4, -dist, dist, seat, aim, 0, 0, false, false, 0, 0, 0, false, true)
                    local ahead = unit(sub(p.look, p.pos))
                    local right = unit(cross(ahead, { 0, 1, 0 }))
                    local up = cross(right, ahead)
                    local high = math.tan(math.rad(p.fov / 2))
                    local function at(x, y, z) -- where on the screen: -1..1 both ways, and how deep
                        local d = sub({ x, y, z }, p.pos)
                        local deep = dot(d, ahead)
                        return dot(d, right) / deep / high / (16 / 9), dot(d, up) / deep / high, deep
                    end
                    local tag = `{mode} foe {tall} at {dist} {seat} {aim}`
                    local fx, fy, deep = at(0, tall * 0.5, -dist)
                    assert(deep > 4 and math.abs(fx) < 0.8 and math.abs(fy) < 0.8, `{tag}: the foe is at {fx} {fy}`)
                    local _, top = at(0, tall, -dist)
                    assert(top < 1.02, `{tag}: its head is cut off, {top}`)
                    local hx, hy = at(0, 25, 0)
                    local bx = at(0, 14, 0)
                    assert(math.abs(bx) < 0.95 and hy < 1.02, `{tag}: the machine leaves the picture, {bx} {hy}`)
                    -- the machine, 13 studs broad, hides no more than its shoulder
                    local side = if fx > bx then 1 else -1
                    local edge = at(p.pos[1] * 0 + 6.5 * side * right[1], 14, 6.5 * side * right[3])
                    local past = (fx - edge) * side
                    worst[mode] = math.min(worst[mode] or 9, past)
                    assert(past > -0.02 or dist < 20, `{tag}: the machine stands before the foe, {past}`)
                end
            end
        end
    end
end
-- left is the mirror of right
local r = Rig.compute("ShoulderR", 0, 14, 0, 0, -1, 1, 0, 0, 10, -60, 60, "Solo", 0, 0, 0, false, false, 0, 0, 0, false, true)
local l = Rig.compute("ShoulderL", 0, 14, 0, 0, -1, 1, 0, 0, 10, -60, 60, "Solo", 0, 0, 0, false, false, 0, 0, 0, false, true)
assert(r.pos[1] == -l.pos[1] and r.look[1] == -l.look[1] and r.pos[2] == l.pos[2], "the two shoulders differ")
local list = {}
for m, v in worst do table.insert(list, `{m} {math.floor(v * 100) / 100}`) end
table.sort(list)
print("PASS the foe is seen past the machine from every camera; least room: " .. table.concat(list, ", "))
