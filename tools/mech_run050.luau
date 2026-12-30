-- Runs the real motion code without the engine, records it for tools/mech_reel050.py and measures it.
-- lune run tools/mech_run050 <model> <script> <out.json|-> [frames a second]
local rb, fs, process, serde, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau")
local Lib = {}
function Lib.load(name, requires)
    local env = { Color3 = rb.Color3, Vector3 = rb.Vector3, CFrame = rb.CFrame, script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) } }
    env.require = function(k) return requires and requires[k] or Lib.load(k, requires) end
    return luau.load(fs.readFile(`src/client/{name}.luau`), { environment = env, debugName = name, codegenEnabled = true })()
end
Lib.scale = 27 / 79.299
-- the bay with the startups of all four machines
function Lib.maint()
    if not Lib.bays then
        Lib.bays = Lib.load("MechMaintenance")
        Lib.startup = Lib.load("MechStartup", { MechMaintenance = Lib.bays })
    end
    return Lib.bays
end
-- a clip that belongs to one machine is not for the others
function Lib.fits(name, clip)
    local own = string.match(clip, "^(%a+)_")
    return own == nil or own == name
end
function Lib.spec(name)
    Lib.all = Lib.all or serde.decode("json", fs.readFile("tests/mech050_specs.json"))
    return Lib.all[name]
end
-- The pilot: a target speed and heading with limits, as a server would move a mech.
function Lib.pilot()
    local p = { x = 0, z = 0, yaw = 0, speed = 0, want = 0, rate = 0, turn = 0, accel = 7, side = 0 }
    function p.step(h)
        p.speed += math.clamp(p.want - p.speed, -p.accel * 1.3 * h, p.accel * h)
        p.rate += math.clamp(p.turn - p.rate, -3 * h, 3 * h)
        p.yaw += p.rate * h
        p.x -= math.sin(p.yaw) * p.speed * h
        p.z -= math.cos(p.yaw) * p.speed * h
    end
    return p
end
-- { {at, function(p, L, moves)} ... }, seconds
Lib.scripts = {
    show = { long = 17.6, { 1.0, function(p) p.want = 7.4 end }, { 7.0, function(p) p.want = 0 end }, { 9.0, function(p) p.turn = -0.95 end }, { 10.34, function(p) p.turn = 0 end },
        { 11.6, function(p) p.guard = true end }, { 13.0, function(p) p.guard = false end }, { 13.2, function(_, L, M) L:play(M.Heavy) end } },
    beast = { long = 17.6, { 1.0, function(p) p.want = 7 end }, { 5.6, function(p) p.want = 0 end }, { 7.4, function(p) p.turn = -0.95 end }, { 8.74, function(p) p.turn = 0 end },
        { 9.8, function(_, L, M) L:play(M.Roar) end }, { 13.2, function(_, L, M) L:play(if L.style.wings then M.TailStrike else M.Slam) end } },
    moves = { long = 17.6, { 0.5, function(_, L, M) L:play(if L.style.wings then M.Bite else M.Swipe) end }, { 3, function(_, L, M) L:play(if L.style.wings then M.Acid else M.Charge) end },
        { 6.2, function(_, L, M) L:play(if L.style.wings then M.TailGrab else M.Throw) end }, { 9.6, function(_, L, M) L:play(if L.style.wings then M.WingBeat else M.Pulse) end }, { 13.4, function(_, L, M) L:play(M.Collapse) end } },
    fly = { long = 12, { 1, function(p) p.fly = true p.high = 16 end }, { 3, function(p) p.want = 16 end }, { 6.5, function(p) p.want = 5 end }, { 7, function(p) p.fly = false end }, { 9, function(p) p.want = 0 end } },
    walk = { long = 9, { 0.6, function(p) p.want = 7.4 end }, { 7.6, function(p) p.want = 0 end } },
    game = { long = 11, { 0.5, function(p) p.accel = 55 p.want = 23 end }, { 2.5, function(p) p.want = 30 end }, { 4.5, function(p) p.want = 39 end }, { 6.5, function(p) p.want = 0 end }, { 7.6, function(p) p.want = 30 p.turn = 0.8 end }, { 9.4, function(p) p.want, p.turn = 0, 0 end } },
    wary = { long = 9, { 0.2, function(p) p.want = 9 end }, { 2.4, function(p) p.wary = 1 end }, { 4, function(p) p.want = 0 end }, { 6.2, function(_, L, M) L:play(M.Straight) end } },
    fast = { long = 9, { 0.6, function(p) p.want = 14 end }, { 6.6, function(p) p.want = 0 end } },
    combo = { long = 6.4, { 0.4, function(_, L, M) L:play(M.Jab) end }, { 1.0, function(_, L, M) L:play(M.Straight) end }, { 1.85, function(_, L, M) L:play(M.Hook, nil, "L") end }, { 2.95, function(_, L, M) L:play(M.Uppercut) end }, { 4.3, function(_, L, M) L:play(M.Overhand) end } },
    heavy = { long = 3, { 0.4, function(_, L, M) L:play(M.Heavy) end } },
    rocket = { long = 3.6, { 0.4, function(_, L, M) L:play(M.Rocket) end } },
    plasma = { long = 7.2, { 0.4, function(_, L, M) L:play(M.PlasmaReady) end }, { 2.75, function(_, L, M) L:play(M.PlasmaShot) end }, { 4.7, function(_, L, M) L:play(M.PlasmaStow) end } },
    blade = { long = 8.6, { 0.4, function(_, L, M) L.keep.R.blade = true L:play(M.BladeDraw) end }, { 1.8, function(_, L, M) L:play(M.Slash) end }, { 2.95, function(_, L, M) L:play(M.SlashReverse) end }, { 4.3, function(_, L, M) L:play(M.SlashHeavy) end }, { 6.5, function(_, L, M) L:play(M.Thrust) end }, { 7.9, function(_, L) L.keep.R.blade = nil end } },
    chest = { long = 4.9, { 0.4, function(_, L, M) L:play(M.ChestBarrage) end } },
    forms = { long = 9.4, { 0.4, function(_, L, M) L:play(M.SideKick) end }, { 2.7, function(_, L, M) L:play(M.Push) end }, { 4.8, function(_, L, M) L:play(M.Knee) end }, { 6.9, function(_, L, M) L:play(M.RunningPunch) end } },
    legs = { long = 6.6, { 0.4, function(_, L, M) L:play(M.Knee) end }, { 2.2, function(_, L, M) L:play(M.FrontKick) end }, { 4.3, function(_, L, M) L:play(M.Stomp) end } },
    hold = { long = 5.4, { 0.4, function(_, L, M) L:play(M.Grab) end }, { 1.8, function(_, L, M) L:play(M.BodySlam) end } },
    fists = { long = 2, { 0, function(_, L) L:play({ name = "Fists", long = 2.4, near = { { 0, 1.3, 0, 0, 0.6, 0 }, { 0.3, 1.3, 0, 0, 0.6, 0 }, { 1.8, 1.3, 0, 0, 0.6, 2 }, { 2.4, 1.3, 0, 0, 0.6, 2 } }, far = { { 0, 1.3, 0, 0, 0.6, 0 } } }) end } },
    down = { long = 6.4, { 0.4, function(_, L, M) L:play(M.Knockdown) end }, { 2.6, function(_, L, M) L:play(M.GetUp) end } },
    turns = { long = 12, { 0.5, function(p) p.turn = 1.1 end }, { 1.95, function(p) p.turn = 0 end }, { 3.2, function(p) p.turn = -1.1 end }, { 6.1, function(p) p.turn = 0 end }, { 7.2, function(p) p.want = 7 p.turn = 0.5 end }, { 10, function(p) p.want = 0 p.turn = 0 end } },
}
function Lib.run(name, script, rate, each, style)
    local Loco = Lib.load("HeavyLocomotion")
    local Creature = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco })
    local Moves, Styles = Lib.load("MechMoves"), Lib.load("MechStyles", { CreatureLocomotion = Creature })
    for k, m in Lib.load("KaijuMoves") do Moves[k] = m end
    for k, m in Lib.load("ReactMoves").moves do Moves[k] = m end
    local L = Loco.new(Lib.spec(name), style or Styles[name], Lib.scale, 0, 0, 0)
    local p, at, plan = Lib.pilot(), 1, Lib.scripts[script]
    if not plan then -- "react:<Name>[+<Name>...]": one reaction after the other, each when the one before it has run out
        plan = { long = 0.4 }
        for one in string.gmatch(string.match(script, "^react:(.+)$"), "[^+]+") do
            table.insert(plan, { plan.long, function(_, l, M) l:play(M[one]) end })
            plan.long += Moves[one].long
        end
        plan.long += 0.8
    end
    local t = 0
    while t < plan.long - 1e-6 do
        local dt = if type(rate) == "function" then rate(t) else 1 / rate
        while plan[at] and t >= plan[at][1] do
            plan[at][2](p, L, Moves)
            at += 1
        end
        local parts = math.ceil(dt * 240)
        for _ = 1, parts do p.step(dt / parts) end
        local pose = L:step(dt, { x = p.x, z = p.z, yaw = p.yaw, guard = p.guard, wary = p.wary, fly = p.fly, high = p.high })
        t += dt
        each(t, L, pose, p)
        table.clear(L.events)
    end
    return L
end
function Lib.measure(name, script, rate, style, spoil)
    local r = { slide = 0, under = 0, jump = 0, knee = 0, stretch = 0, steps = 0, nan = false, peak = 0, stepAt = {} }
    local held, last = {}, {}
    local lastT = 0
    Lib.run(name, script, rate, function(t, L, pose, _)
        if spoil then spoil(t, L, pose) end
        for i, q in L.limbs do
            -- the point that carries: heel while the toe is up, ball while the heel is up
            local foot = q.held or pose[q.foot]
            local pivot = if q.shown < -1e-4 then rb.Vector3.new(0, 0, q.ball.Z) else q.heel
            local p = foot * (pivot - q.ankle)
            local sole = math.min((foot * (rb.Vector3.new(0, 0, q.ball.Z) - q.ankle)).Y, (foot * (q.heel - q.ankle)).Y)
            r.under = math.max(r.under, -sole)
            if not q.swing and not q.lifted and L.high.x < 0.01 then
                local kind = q.shown < -1e-4
                local h = held[i]
                if h and h.kind == kind and h.steps == q.pos then
                    local gone = ((p - h.p) * rb.Vector3.new(1, 0, 1)).Magnitude
                    if gone > r.slide then r.slide, r.where = gone, `{q.foot} at {math.round(t * 100) / 100}` end
                else
                    held[i] = { p = p, kind = kind, steps = q.pos }
                end
            else
                held[i] = nil
            end
            local a, b = pose[q.root].Position, pose[q.knee].Position
            local c = foot.Position
            r.stretch = math.max(r.stretch, math.abs((c - b).Magnitude - q.b), math.abs((b - a).Magnitude - q.a))
            if not q.front and L.high.x < 0.01 then
                local mid = (a + c) / 2
                local fwd = (pose.Pelvis.LookVector + foot.LookVector)
                r.knee = math.min(r.knee, (b - mid):Dot(fwd) * -q.pole)
            end
        end
        for _, e in L.events do
            if e.kind == "step" then r.steps += 1 table.insert(r.stepAt, t) end
        end
        for joint, cf in pose do
            local p = cf.Position
            if p.X ~= p.X or math.abs(p.X) > 1e4 then r.nan = true end
            local was = last[joint]
            if was then
                local v = (p - was).Magnitude / (t - lastT)
                if v > r.peak then r.peak, r.who = v, `{joint} at {math.round(t * 100) / 100}` end
            end
        end
        for joint, cf in pose do last[joint] = cf.Position end
        lastT = t
    end, style)
    return r
end
-- A clip of the bay: lune run tools/mech_run050 <model> bay:<Clip> <out.json>
function Lib.bay(name, clip, rate, each)
    local Loco = Lib.load("HeavyLocomotion")
    local Creature = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco })
    local Styles, Maint = Lib.load("MechStyles", { CreatureLocomotion = Creature }), Lib.maint()
    local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
    local list = {}
    local bay = Maint.new(L, function(e, d) table.insert(list, { e, d.time }) end)
    bay:play(clip)
    local t = 0
    while bay.clip do
        local dt = if type(rate) == "function" then rate(t) else 1 / rate
        t += dt
        local more = bay:step(dt)
        local pose = L:step(dt, { x = 0, z = 0, yaw = 0, spin = more.spin, blade = more.blade })
        each(t, L, pose, bay, Maint)
    end
    return list, L, bay
end
if process.args[3] and string.match(process.args[2] or "", "^bay:") then
    local name, clip, out = process.args[1], string.sub(process.args[2], 5), process.args[3]
    local frames, order, lens, fov = {}, nil, nil, 40
    local round = function(cf)
        local c = { cf:GetComponents() }
        for k = 1, 12 do c[k] = math.round(c[k] * 1e4) / 1e4 end
        return c
    end
    local list = Lib.bay(name, clip, 30, function(_, L, pose, bay, Maint)
        if not order then
            order = {}
            for j in pose do table.insert(order, j) end
            table.sort(order)
        end
        if bay.camera then
            lens, fov = Maint.lens(bay.camera, L, bay.cameraAt)
        end
        local rowOf = {}
        for i, j in order do rowOf[i] = round(pose[j]) end
        table.insert(frames, { j = rowOf, at = { 0, 0, 0 }, lens = round(lens), fov = fov, light = { bay.reactor, bay.visor, bay.lamps }, state = bay.state })
    end)
    fs.writeFile(out, serde.encode("json", { model = name, script = clip, scale = Lib.scale, rate = 30, joints = order, frames = frames }))
    local names = {}
    for _, e in list do table.insert(names, `{math.round(e[2] * 100) / 100} {e[1]}`) end
    print(#frames, "frames;", table.concat(names, ", "))
elseif process.args[3] then
    local name, script, out = process.args[1], process.args[2], process.args[3]
    local rate = tonumber(process.args[4]) or 30
    if out ~= "-" then
        local frames, order = {}, nil
        Lib.run(name, script, rate * 2, function(_, L, pose, p)
            Lib.odd = not Lib.odd
            for _, e in L.events do
                Lib.note = Lib.note or {}
                table.insert(Lib.note, { e.kind, e.at and { e.at.X, e.at.Y, e.at.Z } or {}, e.force or 0, e.side, e.name or "", e.move or "" })
            end
            if Lib.odd then return end
            if not order then
                order = {}
                for j in pose do table.insert(order, j) end
                table.sort(order)
            end
            local row = {}
            for i, j in order do
                local c = { pose[j]:GetComponents() }
                for k = 1, 12 do c[k] = math.round(c[k] * 1e4) / 1e4 end
                row[i] = c
            end
            local feet = {}
            for i, q in L.limbs do
                feet[i] = { q.pos.X, q.pos.Y, q.pos.Z, if q.swing then 1 else 0, math.round(q.load * 100) / 100 }
            end
            local gear = { L = table.clone(L.gear.L), R = table.clone(L.gear.R), chest = L.gear.chest, rack = L.gear.rack, tube = L.gear.tube, blade = { L.deploy.L, L.deploy.R } }
            table.insert(frames, { j = row, feet = feet, at = { p.x, p.z, p.yaw }, events = Lib.note, gear = gear })
            Lib.note = nil
        end)
        fs.writeFile(out, serde.encode("json", { model = name, script = script, scale = Lib.scale, rate = rate, joints = order, frames = frames }))
        print("frames", #frames)
    end
    local r = Lib.measure(name, script, 60)
    print(string.format("%s %s: steps %d, slide %.4f, under ground %.4f, knee back %.4f, stretch %.4f, fastest joint %.1f, nan %s   %s | %s", name, script, r.steps, r.slide, r.under, r.knee, r.stretch, r.peak, tostring(r.nan), r.who, r.where or ""))
end
return Lib
