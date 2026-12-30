-- Damage that stays where it was done: cracks in the visor, torn pistons, a hand that hangs, steam, a creature that drags a leg. Not a Studio result.
-- lune run tests/wound070 [look]
local process, rb, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Stage, Lib = require("./rc_stage"), require("../tools/mech_run050")
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 30 then print("FAIL", what) end
    end
end
local DT = 1 / 60
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local function body(name)
    local own = Styles[name].engine or Loco
    local spec = table.clone(Lib.spec(name))
    local real = `assets_local/game/{name}/mech.json`
    if fs.isFile(real) then
        spec.wounds = serde.decode("json", fs.readFile(real)).wounds -- the measured points
    else -- no model on this computer: points before the joints
        local function at(j) local p = spec.joints[j] return { j, p[1], p[2], p[3] - 2, 0, 0, -1, 1.5 } end
        spec.wounds = { Visor = { at("Head"), at("Head"), at("Head") }, LeftKnee = { at("Shin_L") }, RightKnee = { at("Shin_R") }, LeftArm = { at("UpperArm_L") }, RightArm = { at("UpperArm_R") } }
    end
    return own.new(spec, Styles[name], Lib.scale, 0, 0, 0)
end
for _, name in { "Gipsy", "Striker", "Atlas", "Hunter" } do
    local W = Stage.new()
    local moved = {}
    function W.env.workspace.BulkMoveTo(_, parts, frames) for i, p in parts do p.CFrame = frames[i] moved[p] = true end end
    local loco = body(name)
    local Damage, Wounds = W.load("MechDamage"), W.load("MechWounds")
    local d = Damage.new(loco)
    local w = Wounds.new(W.node("Folder"), d, 26)
    local function seen(p) return p.CFrame.Position.Y > -100 end
    local function run(n, yaw)
        for _ = 1, n do
            local out = d:step(DT)
            local pose = loco:step(DT, { x = 0, z = 0, yaw = yaw or 0 })
            d:pose(pose, DT)
            w:step(pose, DT, nil)
            check(#out < 60, `{name}: too many effects at once`)
        end
    end
    run(30)
    check(#w.glass == 3 and #w.rods >= 2, `{name}: {#w.glass} stars, {#w.rods} rods`)
    for _, star in w.glass do for _, b in star.bits do check(not seen(b.p), `{name}: a new visor is cracked`) end end
    for _, h in w.rods do check(not seen(h.rod), `{name}: a piston hangs on a new machine`) end
    local straight = loco.pose.Forearm_L:ToObjectSpace(loco.pose.Hand_L)
    -- hurt step by step
    local last = 0
    for _, v in { 0.8, 0.6, 0.3, 0.1 } do
        d:set({ Visor = v, LeftKnee = v, RightArm = v })
        run(20)
        local n = 0
        for _, star in w.glass do if star.site then n += 1 end end
        check(n >= last, `{name}: cracks went away by themselves`)
        last = n
    end
    check(last == math.min(3, #d.sites.Visor), `{name}: {last} cracks`)
    for _, h in w.rods do
        local broken = h.part == "LeftKnee" or h.part == "RightArm"
        check(seen(h.rod) == broken, `{name}: {h.part} rod {seen(h.rod)}`)
    end
    -- they turn with the body and keep their place on it
    local function places()
        local list = {}
        for _, star in w.glass do
            if star.site then table.insert(list, loco.pose[star.site.joint]:PointToObjectSpace(star.bits[1].p.CFrame.Position)) end
        end
        for _, h in w.rods do
            if h.site then table.insert(list, loco.pose[h.site.joint]:PointToObjectSpace(h.rod.CFrame.Position)) end
        end
        return list
    end
    local before = places()
    run(240, 1.4)
    for i, p in places() do check((p - before[i]).Magnitude < 1.6, `{name}: mark {i} moved {(p - before[i]).Magnitude} on the body`) end
    for _, h in w.rods do
        if h.site then
            local seat = (loco.pose[h.site.joint] * h.site.off).Position
            check(h.rod.CFrame.Position.Y < seat.Y and (h.rod.CFrame.Position - seat).Magnitude < h.long, `{name}: {h.part} rod does not hang from its seat`)
        end
    end
    -- the hand of a broken forearm hangs, and does not jump there
    local worst, was = 0, loco.pose.Hand_L.Position
    d:set({ LeftForearm = 0 })
    for _ = 1, 120 do
        run(1, 1.4)
        worst = math.max(worst, (loco.pose.Hand_L.Position - was).Magnitude)
        was = loco.pose.Hand_L.Position
    end
    local now = loco.pose.Forearm_L:ToObjectSpace(loco.pose.Hand_L)
    local turn = math.acos(math.clamp(straight.LookVector:Dot(now.LookVector), -1, 1))
    check(turn > 0.25 and turn < 1.6, `{name}: the hand hangs {turn}`)
    check(worst < 1, `{name}: the arm jumped {worst}`)
    -- steam only when hot
    d:reset()
    local function steam()
        local n = 0
        for _ = 1, 120 do
            for _, e in d:step(DT) do if e.part == "CoolingSystem" and e.kind == "Smoke" then n += 1 end end
        end
        return n
    end
    check(steam() == 0, `{name}: steams when cold`)
    d.hot = 0.95
    local n = steam()
    check(n >= 3 and n <= 6, `{name}: {n} puffs in two seconds`)
    if process.args[1] == "look" then print(name, "cracks", last, "rods", #w.rods, "hand", math.floor(turn * 100) / 100, "puffs", n) end
    d:reset()
    run(120)
    for _, h in w.rods do check(not seen(h.rod), `{name}: the rod is still there after a reset`) end
    check(loco.wristHurt.L < 0.01, `{name}: the hand still hangs`)
end
do -- a creature whose legs lost their plate drags one, and walks on
    for _, name in { "Leatherback", "Otachi" } do
        local W = Stage.new()
        local loco = body(name)
        local d = W.load("MechDamage").new(loco)
        local z, down, low = 0, { [-1] = 0, [1] = 0 }, 0
        d.lame = 0.8
        for _ = 1, 600 do
            z -= 9 * DT
            local out = d:step(DT)
            check(#out == 0, `{name}: a creature throws sparks like a machine`)
            loco:step(DT, { x = 0, z = z, yaw = 0 })
            low = math.max(low, loco.limp.x)
        end
        check(low > 0.02 * loco.leg, `{name}: does not limp: {low}`)
        d.lame = 0
        for _ = 1, 240 do d:step(DT) loco:step(DT, { x = 0, z = z, yaw = 0 }) end
        check(loco.hurt.L < 0.01, `{name}: never heals`)
    end
end
print(`wound070: {count - fails} of {count} right`)
if fails > 0 then process.exit(1) end
