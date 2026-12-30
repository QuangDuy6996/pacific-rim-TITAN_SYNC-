-- The lens of the pilot: free places stay as they are; in front of a wall it never stands inside or behind it, and it does not jump about. lune run tests/camera060
local rb = require("@lune/roblox")
local Lib = require("../tools/mech_run050")
local C = Lib.load("CameraClear")
local V, F = rb.Vector3.new, rb.CFrame.new
local bad, n = 0, 0
local function check(ok, what)
    n += 1
    if not ok then bad += 1 if bad < 12 then print("FAIL", what) end end
end
local function map(list)
    local root = rb.Instance.new("Folder")
    for _, b in list do
        local p = rb.Instance.new("Part")
        p.Size, p.CFrame, p.Parent = b[1], b[2], root
    end
    return root
end
local function inside(list, p, skin)
    for _, b in list do
        local q, s = b[2]:PointToObjectSpace(p), b[1] / 2
        if math.abs(q.X) < s.X - skin and math.abs(q.Y) < s.Y - skin and math.abs(q.Z) < s.Z - skin then return true end
    end
    return false
end
-- glass: what stands in the way when there is no other place. Only a wall that can be seen through may hold the lens.
local glass = {}
C.glass = function(p, k) glass[p] = k end
local function run(list, center, yaw, seconds, walk)
    local root, lens = map(list), C.new()
    local parts = root:GetChildren()
    local function solid()
        local left = {}
        for i, b in list do if (glass[parts[i]] or 0) < 0.6 then table.insert(left, b) end end
        return left
    end
    C.maps = function() return root end
    local at, last, jumps, hid = nil, nil, 0, 0
    local steps = math.floor(seconds * 60)
    for i = 1, steps do
        local c = center + (walk or V(0, 0, 0)) * (i / steps)
        local f, r = V(math.sin(yaw), 0, -math.cos(yaw)), V(math.cos(yaw), 0, math.sin(yaw))
        local want = c - f * 29 + r * 35 + V(0, 24, 0)
        at = lens:step(1 / 60, c, want, r)
        check(not inside(solid(), at, 0.5), `inside a wall at {math.deg(yaw)}`)
        for k = 0.05, 1, 0.05 do -- a solid wall between machine and lens
            if inside(solid(), c:Lerp(at, k), 0) then hid += 1 break end
        end
        if last and (last - lens.pick) ~= 0 then jumps += 1 end
        last = lens.pick
    end
    return at, jumps, hid / steps, lens
end
-- open ground, and things that are none of its business: the floor, a lamp post, a low truck
local open = { { V(600, 1, 600), F(0, -0.5, 0) }, { V(1.5, 40, 1.5), F(10, 20, 10) }, { V(20, 6, 8), F(18, 3, 18) } }
for deg = 0, 330, 30 do
    local a = math.rad(deg)
    local c = V(0, 14, 0)
    local at = run(open, c, a, 1)
    local want = c - V(math.sin(a), 0, -math.cos(a)) * 29 + V(math.cos(a), 0, math.sin(a)) * 35 + V(0, 24, 0)
    check((at - want).Magnitude < 0.01, `open ground moves the lens at {deg}`)
end
-- backed into a house: that one turns to glass, the one next door stays, and all is solid again outside
do
    local seen = glass
    local root, lens = map({ { V(56, 46, 12), F(0, 23, 0) }, { V(40, 60, 40), F(140, 30, 0) } }), C.new()
    C.maps = function() return root end
    local f, r = V(0, 0, -1), V(1, 0, 0)
    local function stand(c, seconds)
        for _ = 1, seconds * 60 do lens:step(1 / 60, c, c - f * 29 + r * 35 + V(0, 24, 0), r) end
    end
    local one, two = root:GetChildren()[1], root:GetChildren()[2]
    stand(V(0, 14, -40), 1)
    check((seen[one] or 0) == 0, "glass before anybody is in there")
    stand(V(0, 14, 0), 1)
    check((seen[one] or 0) > 0.8, "a house hides the machine that stands in it")
    check((seen[two] or 0) == 0, "the house next door turns to glass")
    stand(V(0, 14, -40), 1)
    check(seen[one] == 0 and next(lens.veils) == nil, "the house stays glass")
    stand(V(0, 14, 0), 1)
    for _ = 1, 60 do lens:veil(1 / 60) end -- into the cockpit
    check(seen[one] == 0 and next(lens.veils) == nil, "the house stays glass from the cockpit")
    root:Destroy()
end
-- one big house, the machine on every side of it and turned every way; towers in a row; a corner
local house = { { V(70, 60, 40), F(0, 30, 0) } }
local street = { { V(40, 80, 30), F(-45, 40, 0) }, { V(40, 80, 30), F(45, 40, 0) }, { V(40, 80, 30), F(0, 40, -60) } }
local corner = { { V(90, 50, 8), F(0, 25, 26) * rb.CFrame.Angles(0, 0.3, 0) }, { V(8, 50, 90), F(26, 25, 0) } }
local shut, calm = 0, 0
for _, one in { { house, { V(0, 14, 30), V(0, 14, -30), V(46, 14, 0), V(-46, 14, 0) } }, { street, { V(0, 14, 0), V(0, 14, 30), V(12, 14, 26) } }, { corner, { V(8, 14, 8), V(0, 14, 0) } } } do
    for _, c in one[2] do
        for deg = 0, 345, 15 do
            local at, jumps, hid, lens = run(one[1], c, math.rad(deg), 3)
            check(hid < 0.02, `hidden {math.round(hid * 100)} % of the time at {c} {deg}`)
            check(jumps <= 2, `{jumps} changes of place in 3 s at {c} {deg}`)
            check((at - c).Magnitude > 22, `in the back of the machine: {(at - c).Magnitude} at {c} {deg}`)
            if lens.pick ~= 1 then shut += 1 else calm += 1 end
        end
    end
end
-- past a house and out into the open again: it comes home
local at, jumps, _, lens = run(house, V(-90, 14, 34), 0, 14, V(220, 0, 0))
check(lens.pick == 1 and lens.share[1] > 0.98, "it does not come home")
check(jumps <= 4, `{jumps} changes along one house`)
-- what it costs
local many = {}
for i = 1, 400 do table.insert(many, { V(20, 40, 20), F((i % 20) * 34 - 340, 20, math.floor(i / 20) * 34 - 340) }) end
local root = map(many)
C.maps = function() return root end
local l, ms = C.new(), math.huge
for _ = 1, 6 do -- the best of six runs: what the code costs, not what else this computer does at the moment
    local t0 = os.clock()
    for i = 1, 100 do l:step(1 / 60, V(17, 14, 17), V(40, 38, 46), V(1, 0, 0)) end
    ms = math.min(ms, (os.clock() - t0) / 100 * 1000)
end
check(ms < 4, `{ms} ms a frame`)
print(string.format("camera060: %d of %d right, other place in %d of %d stands, %.2f ms a frame here with 400 houses", n - bad, n, shut, shut + calm, ms))
if bad > 0 then require("@lune/process").exit(1) end
