-- What a foe makes of the moment: room, limbs, water, houses. luau tests/ai070.luau. It only ever uses what can be seen.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local Enemy = require("../src/server/Enemy")
local B = require("../src/server/Battle")(C, R, Enemy, require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local Blocks = require("../src/shared/Blocks")
local E = Enemy(C)
local A, DT = C.tune.ai, 1 / 30
local function match(kind, pilots, mission)
    local list = {}
    for _ = 1, pilots or 1 do table.insert(list, { frame = 1, kit = 0 }) end
    local s = B.new(list, mission or 1, 5)
    for i in list do B.register(s, i) end
    s.tier, s.nextCrisis, s.serial = 2, 1e9, 2
    local e = s.enemy
    e.kind, e.hp, e.max = kind, 1e6, 1e6
    for _, m in s.mechs do m.freeTill = 1e9 end
    return s, s.mechs[1], e
end
local seed = 7
local function rng() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
local function share(s, e, d, a, name)
    local n = 0
    for _ = 1, 4000 do
        if E.choose(s, e, d, rng, a) == name then n += 1 end
        e.attack, e.repeats = "", 0
    end
    return n / 4000
end
do -- room
    local s, m, e = match(1)
    local near, far = share(s, e, 20, m, "Rush"), share(s, e, 24, m, "Rush")
    assert(near < 0.35 and near > 0.1 and math.abs(near - far) < 0.05, `near it claws: {near} {far}`)
    local b, n, boss = match(3)
    assert(share(b, boss, 20, n, "Slam") > share(b, boss, 45, n, "Slam") + 0.1, "the boss slams what stands close")
    print("PASS a run-up needs room, claws need none")
end
do -- limbs and company
    local s, m, e = match(3, 2)
    local other = s.mechs[2]
    m.x, m.z, other.x, other.z, e.x, e.z = 0, -40, 0, -44, 0, 0
    local front = share(s, e, 40, m, "Tail")
    other.z = 40
    local both = share(s, e, 40, m, "Tail")
    assert(both > front + 0.08, `between two machines it sweeps: {front} {both}`)
    local aimed = 1 - share(s, e, 40, m, "Tail")
    m.knee = "L"
    assert(1 - share(s, e, 40, m, "Tail") > aimed, "who cannot walk is aimed at")
    print("PASS uses a broken knee, sweeps when it stands between two")
end
do -- it circles to the hurt side; without one it keeps its own
    for _, row in { { "ArmL", "", -1 }, { "ArmR", "", 1 }, { "", "L", -1 }, { "", "R", 1 } } do
        for _, first in { -1, 1 } do
            local s, m, e = match(2)
            m.lost, m.knee, e.side = row[1], row[2], first
            m.x, m.z, m.yaw, e.x, e.z = 0, 0, 0, 0, -38
            e.ready, e.evadeAt, e.state, e.untilAt = 1e9, 1e9, "Recover", 1e9 -- after its own blow it circles
            for _ = 1, 4 / DT do
                E.drive(s, e, DT, rng)
                s.t += DT
            end
            assert(e.x * row[3] > 5, `{row[1]}{row[2]} from {first}: it stands at {e.x}`)
        end
    end
    print("PASS circles to the side that cannot hit back")
end
do -- water
    local far = {}
    for kind = 1, 2 do
        for _, flood in { false, true } do
            local s, m, e = match(kind)
            s.flood = flood
            m.x, m.z, e.x, e.z, e.ready, e.evadeAt = 100, 100, 100, -100, 1e9, 1e9
            for _ = 1, 2 / DT do
                E.drive(s, e, DT, rng)
                s.t += DT
            end
            table.insert(far, e.z + 100)
        end
    end
    assert(far[2] < far[1] * 0.8 and far[4] > far[3] * 1.05, table.concat(far, " "))
    print("PASS deep water slows the land beast and carries the sea beast")
end
do -- a house that falls
    local s, _, e = match(1)
    e.x, e.z, e.state, e.ready = 0, 0, "Chase", 0
    E.quake(s, e, 20, 0)
    assert(e.hopUntil > s.t and e.hx < 0 and e.ready > s.t, "it leaps away from the house")
    e.hopUntil = 0
    E.quake(s, e, 60, 0)
    assert(e.hopUntil == 0, "far away nothing happens")
    e.state, e.untilAt = "Wind", s.t + 1
    E.quake(s, e, 20, 0)
    assert(e.state == "Wind" and e.hopUntil == 0, "a blow on its way stays on its way")
    print("PASS leaps clear of a falling house")
end
do -- the boss: another part gives way in every phase, for a while, and is told
    for _, row in { { 1, "Tail", 3 }, { 2, "Dive", 2 }, { 1, "Rush", 0 }, { 3, "Slam", 0 } } do
        local s, m, e = match(3)
        e.phase, e.attack, e.state = row[1], row[2], if row[2] == "Dive" then "Dive" else "Wind"
        e.tx, e.tz, e.untilAt, e.radius, e.ax, e.az, e.duration = e.x, e.z, s.t + DT, 1, e.x, e.z, 1
        m.x, m.z = e.x, e.z - 90
        B.step(s, DT)
        B.step(s, DT)
        assert(e.state == "Recover" and e.tender == row[3], `{row[2]} in phase {row[1]}: {e.state} {e.tender}`)
        if row[3] == 0 then continue end
        assert(string.find(s.notice, "HỞ"), "nobody is told")
        local took = {}
        for _, part in { row[3], 1 } do
            for _, later in { 0, 10 } do
                e.x, e.z, m.x, m.z, m.target, e.hp, e.opened, e.stun, e.immune, e.cover = 0, 0, 0, 20, part, 1e6, 0, 0, 1e9, 0
                e.plates = { 1e6, 1e6, 1e6 }
                m.ready, m.pending, m.action, m.heat, m.energy, m.chain, m.counter = 0, false, "", 0, 100, 0, 0
                e.tenderUntil = s.t + 3 - later
                e.ready, e.evadeAt, e.state = 1e9, 1e9, "Chase"
                B.act(s, 1, 1, "Solo", "Left", 1)
                for _ = 1, 45 do B.step(s, DT) end
                table.insert(took, 1e6 - e.hp)
            end
        end
        assert(took[1] > took[2] * 1.2 and took[3] == took[4] and took[2] > 0, table.concat(took, " "))
    end
    print("PASS the boss: tail, then legs, then the core, each open for a while after its great blow")
end
do -- a pylon and a rock in the way at once: it used to step to and fro between two ways of the same length
    for _, from in { { -30, 90 }, { -10, 110 }, { 10, 130 } } do
        local s, m, e = match(2, 1, 3)
        e.x, e.z, m.x, m.z = from[1], from[2], -106.654, 23.531
        for _ = 1, 900 do
            e.ready, e.evadeAt, e.stun, m.dx, m.dz, m.hp = 1e9, 1e9, 0, 0, 0, m.max
            s.crisis, s.nextCrisis = 0, 1e9
            B.step(s, DT)
        end
        assert((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2 < (C.foes[2].orbit + 6) ^ 2, `it stands at {e.x} {e.z}`)
    end
end
do -- never lost in the streets
    local worst, runs = 0, 0
    for _, mission in { 1, 3, 6 } do
        for kind = 1, 3 do
            for _ = 1, 40 do
                local s, m, e = match(kind, 1, mission)
                for _, a in { e, m } do -- nobody begins inside a wall
                    repeat
                        a.x, a.z = rng() * 240 - 120, rng() * 240 - 120
                        local x, z = Blocks.clear(s.town, a.x, a.z, if a == m then 7 else C.tune.body.foeWide[kind])
                    until x == a.x and z == a.z
                end
                local far = math.sqrt((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2)
                local limit = far / C.foes[kind].speed * 1.6 + 4
                local at = 0
                while at < limit * 3 do
                    e.ready, e.evadeAt, e.stun, m.dx, m.dz, m.hp = 1e9, 1e9, 0, 0, 0, m.max
                    s.crisis, s.nextCrisis = 0, 1e9
                    B.step(s, DT)
                    at += DT
                    if (e.x - m.x) ^ 2 + (e.z - m.z) ^ 2 < (C.foes[kind].orbit + 6) ^ 2 then break end
                end
                runs += 1
                worst = math.max(worst, at / limit)
                assert(at < limit * 1.5, `mission {mission} foe {kind}: {math.floor(at)} s for {math.floor(far)} studs, it stands at {e.x} {e.z}, the pilot at {m.x} {m.z}`)
            end
        end
    end
    print("PASS finds its way through the streets", runs, "times, the slowest took", math.floor(worst * 100) / 100, "of what was allowed")
end
do -- a punch into the air
    local function when(tier, gap, act)
        local s, m, e = match(1)
        s.tier, s.convoy = tier, nil
        m.x, m.z, e.x, e.z, m.yaw = 0, 0, gap, 0, math.pi / 2
        e.ready, e.evadeAt, e.think, e.target = 4, 1e9, 1e9, 1
        if act then B.act(s, 1, 1, "Solo", "Left", 0) end
        while e.state ~= "Wind" and s.t < 9 do
            m.x, m.z, e.x, e.z = 0, 0, gap, 0
            B.step(s, DT)
        end
        return s.t, e.duration
    end
    local calm, wind = when(2, 45, false)
    local soon, same = when(2, 45, true)
    assert(calm > 3.9 and soon < 2.5, `it does not use the miss: {calm} {soon}`)
    assert(same == wind, "the wind-up became shorter")
    assert(when(1, 45, true) > 3.9, "the first level must stay gentle")
    print("PASS a punch into the air is answered sooner, with the same warning")
end
