-- Limbs that come off: lune run tests/mech060_limbs [model ...]. The limb leaves the way the blow went, falls, lies on the ground, keeps its shape and stays;
-- the body goes on, and both sides of a wound keep their own skin.
local Lib, rb, process = require("../tools/mech_run050"), require("@lune/roblox"), require("@lune/process")
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local Limb = Lib.load("LimbDrop")
local V = rb.Vector3.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
local models = if #process.args > 0 then process.args else { "Gipsy", "Striker", "Atlas", "Hunter", "Leatherback", "Otachi" }
for _, name in models do
    local spec = Lib.spec(name)
    local probe = Limb.new(Loco.new(spec, Styles[name], Lib.scale, 0, 0, 0))
    for which, cut in probe.cuts do
        for turn = 0, 3 do
            local L = Loco.new(spec, Styles[name], Lib.scale, 0, 0, turn * 1.3)
            local D = Limb.new(L)
            local pilot = { x = 0, z = 0, yaw = turn * 1.3 }
            local a = turn * math.pi / 2
            local way = V(math.sin(a), 0, math.cos(a))
            local label = `{name} {which} {turn}`
            local first, last, heard, far, ok = nil, nil, {}, 0, true
            for i = 1, 60 * 6 do
                if i == 30 then
                    check(#D:tell(which, way) == 1 and D:has(which), label .. " told once")
                    check(#D:tell(which, way) == 0, label .. " not twice")
                end
                if i > 120 and i < 300 then pilot.z -= 7 / 60 end
                pilot.guard = i < 40 -- the elbows are bent when it happens
                local pose = L:step(1 / 60, pilot)
                local before = pose[cut.root]
                D:pose(pose, 1 / 60)
                if i == 29 then
                    first = {}
                    for _, j in cut.go do first[j] = pose[cut.root]:ToObjectSpace(pose[j]) end
                    check((pose[cut.root].Position - before.Position).Magnitude < 1e-4, label .. " stays on until then")
                end
                for j, cf in pose do
                    local p = cf.Position
                    if p.X ~= p.X or p.Magnitude > 300 then ok = false end
                end
                for _, e in D:events() do table.insert(heard, e.kind) end
                if i > 31 and last then
                    far = math.max(far, (pose[cut.root].Position - last).Magnitude * 60)
                end
                last = pose[cut.root].Position
                if i == 60 * 6 then
                    local low = math.huge
                    for _, j in cut.go do
                        if L.hull[j] then low = math.min(low, L:lowest(pose, { j })) elseif Limb.tip(j) then low = math.min(low, pose[j].Position.Y - 0.35) end
                    end
                    check(low > -0.6 and low < 0.5, `{label} lies on the ground: {low}`)
                    local g = D.gone[which]
                    check(g.still or g.down, label .. " came to rest")
                    local top, foot = -math.huge, math.huge
                    for _, j in cut.go do
                        if L.hull[j] then top, foot = math.max(top, pose[j].Position.Y), math.min(foot, pose[j].Position.Y) end
                    end
                    check(top - foot < 0.65 * g.far, `{label} lies flat: {top - foot} of {g.far}`)
                    local home = before.Position
                    check((pose[cut.root].Position - home).Magnitude > 4, `{label} away from the body`)
                    if string.sub(which, 1, 3) == "Arm" then
                        for j, rel in first do
                            local now = pose[cut.root]:ToObjectSpace(pose[j])
                            check(math.abs(now.Position.Magnitude - rel.Position.Magnitude) < 0.75 * g.far and now.Position.Magnitude < 2.2 * g.far, `{label} {j} stays with the arm`)
                        end
                    end
                    for twin, t in D.twins do
                        if t[2] == which then
                            local base = pose[if t[3] == "go" then cut.root else cut.stay]
                            check((pose[twin].Position - base.Position).Magnitude < 80, `{label} {twin}`)
                        end
                    end
                    local at, out = D:stump(which, pose)
                    check(at and out and math.abs(out.Magnitude - 1) < 1e-3 and at.Position.Y > 1, label .. " stump")
                end
            end
            check(ok, label .. " no broken number")
            check(far < 75, `{label} never faster than a falling thing: {far}`)
            check(heard[1] == "tear" and table.find(heard, "land") ~= nil, label .. " heard to tear and to land")
            D:tell("", nil)
            check(not D:has(which), label .. " back on for the next match")
        end
    end
end
print(`mech060 limbs: {count - fails} of {count} right`)
if fails > 0 then process.exit(1) end
