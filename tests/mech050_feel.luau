-- Buttons, chains and the camera: nothing lost, nothing doubled, no picture that jumps. lune run tests/mech050_feel
local Lib, rb = require("../tools/mech_run050"), require("@lune/roblox")
local V = rb.Vector3.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local Moves, Combo, Camera = Lib.load("MechMoves"), Lib.load("MechCombo"), Lib.load("MechCamera")
local HOME = { x = 0, z = 0, yaw = 0 }
local function fight(presses, long, allow, moving)
    local L = Loco.new(Lib.spec("Gipsy"), Styles.Gipsy, Lib.scale, 0, 0, 0)
    local C = Combo.new(L, Moves, allow)
    local out, at, fastest, old = {}, 1, 0, nil
    for i = 0, long * 60 do
        local t = i / 60
        while presses[at] and t >= presses[at][1] do C:press(presses[at][2]) at += 1 end
        local name = C:step(1 / 60, moving)
        if name then table.insert(out, { name, t }) end
        local pose = L:step(1 / 60, HOME)
        local now = {}
        for _, j in { "Hand_L", "Hand_R", "Head", "Torso" } do
            now[j] = pose[j].Position
            if old then fastest = math.max(fastest, (now[j] - old[j]).Magnitude * 60) end
        end
        old = now
    end
    local names = {}
    for _, o in out do table.insert(names, o[1]) end
    return table.concat(names, " "), out, fastest
end
do
    local mash = {}
    for i = 0, 40 do table.insert(mash, { 0.2 + i * 0.12, "Light" }) end
    local s, out, v = fight(mash, 5.2)
    check(string.find(s, "^Jab Straight Hook Uppercut Jab"), `light chain: {s}`) check(v < 190, `no jump inside the chain: {v}`)
    for i = 2, #out do check(out[i][2] - out[i - 1][2] >= Moves[out[i - 1][1]].contact, `{out[i][1]} waits for the hit before it`) end
    s, out = fight({ { 0.2, "Heavy" }, { 1.0, "Heavy" }, { 2.2, "Heavy" } }, 5) check(s == "Heavy Overhand Smash", `heavy chain: {s}`)
    s = fight({ { 0.2, "Light" }, { 0.7, "Light" }, { 1.3, "Heavy" } }, 3) check(s == "Jab Straight HammerFist", `an end of another kind: {s}`)
    s, out = fight({ { 0.2, "Light" }, { 0.35, "Light" } }, 2) check(s == "Jab Straight", `an early press is kept: {s}`)
    s = fight({ { 0.2, "Heavy" }, { 0.3, "Light" } }, 3) check(s == "Heavy", `a much too early one is not: {s}`)
    s = fight({ { 0.2, "Light" }, { 2.5, "Light" } }, 4) check(s == "Jab Jab", `a pause starts over: {s}`)
    s = fight({ { 0.2, "Light" } }, 2, function() return false end) check(s == "", "the server's no is a no")
    s = fight({ { 0.2, "Heavy" } }, 2, nil, 12) check(s == "RunningPunch", "out of a run")
    s, out, v = fight({ { 0.2, "Blade" }, { 0.95, "Blade" }, { 1.75, "BladeHeavy" }, { 3.4, "Leg" }, { 4.4, "Body" }, { 5.2, "Nonsense" } }, 7) check(s == "Slash SlashReverse SlashCross FrontKick Elbow", `mixed: {s}`) check(v < 190, `mixed: {v}`)
end
do
    for _, mode in Camera.modes do
        for _, rate in { 30, 60, 144 } do
            local cam = Camera.new()
            cam.mode = mode
            local body, foe = { at = V(0, 0, 0), yaw = 0, tall = 27 }, { at = V(6, 0, -45), tall = 23 }
            local last, most, clean, off = nil, 0, true, 0
            for i = 1, 8 * rate do
                local t = i / rate
                if t > 1 and t < 5 then body.at += V(0, 0, -9 / rate) end
                if t > 5 then body.yaw += 0.9 / rate end
                if i % (2 * rate) == 0 then cam:bump(1.6) cam:kick(1) end
                local cf, fov, aim = cam:step(1 / rate, body, foe, function() return if t > 3 and t < 3.5 then 0.5 else nil end)
                if cf.X ~= cf.X or fov < 40 or fov > 80 or cf.Y < 1 then clean = false end
                if last and (t < 2.95 or t > 5) then most = math.max(most, (cf.Position - last).Magnitude * rate) end
                local to = (aim - cf.Position).Unit
                off = math.max(off, math.acos(math.clamp(cf.LookVector:Dot(to), -1, 1)))
                last = cf.Position
            end
            check(clean, `{mode} {rate}: sane`) check(most < 95, `{mode} {rate}: smooth, {most} studs/s`) check(off < 0.025, `{mode} {rate}: a shake stays under a degree and a half, {math.deg(off)}`)
        end
    end
    local cam = Camera.new({ less = true })
    cam:bump(2) cam:kick(2)
    local a = cam:step(1 / 60, { at = V(0, 0, 0), yaw = 0, tall = 27 })
    local b = cam:step(1 / 60, { at = V(0, 0, 0), yaw = 0, tall = 27 })
    check((a.Position - b.Position).Magnitude < 1e-4 and a.LookVector:Dot(b.LookVector) > 1 - 1e-6, "reduced effects: the picture is still")
    cam = Camera.new() cam:look(0.8, 0.1)
    cam:step(1 / 60, { at = V(0, 0, 0), yaw = 0, tall = 27 }, { at = V(40, 0, 0), tall = 23 })
    check(math.abs(cam.turn - 0.8) < 1e-9, "the pilot's own view wins over the lock")
end
print(`mech050 feel: {count - fails} of {count} right`)
if fails > 0 then require("@lune/process").exit(1) end
