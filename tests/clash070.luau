-- Throws both ways and what the houses do about them, all of it decided by the server. luau tests/clash070.luau
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local Impact = require("../src/shared/Impact")
local Blocks = require("../src/shared/Blocks")
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), Impact, Blocks)
local I = Impact(C)
local T, DT = C.tune.body, 1 / 30
local n = 0
local function ok(v, why) n += 1 if not v then error(why, 2) end end
local NEWYORK, SHANGHAI, HALONG = 6, 1, 3
ok(C.map[NEWYORK] == "NewYork" and C.map[SHANGHAI] == "Shanghai" and C.map[HALONG] == "HaLong", "the maps moved")
local function match(mode, kind, frame)
    local s = B.new({ { frame = frame or 1, kit = 0 }, { frame = 1, kit = 0 } }, mode, 5)
    B.register(s, 1) B.register(s, 2)
    s.nextCrisis, s.serial, s.blackout = 1e9, 2, 1e9
    s.convoy, s.flood = nil, false
    local m, e = s.mechs[1], s.enemy
    e.kind, e.hp, e.max, e.ready, e.evadeAt = kind, 1e6, 1e6, 1e9, 1e9
    e.poiseMax = C.foes[kind].poise
    s.mechs[2].x, s.mechs[2].z = -10, 140
    return s, m, e
end
local function run(s, seconds, each)
    for _ = 1, math.floor(seconds / DT + 0.5) do
        s.enemy.ready = 1e9
        if each then each() end
        B.step(s, DT)
    end
end
-- Everything the clients were told, each number once.
local function ears(s)
    local seen, list = {}, {}
    return list, function()
        for _, e in Blocks.heard(s.clash) do
            if not seen[e.n] then
                ok(#list == 0 or e.n == list[#list].n + 1, "a number is missing or came twice")
                seen[e.n] = true
                table.insert(list, e)
            end
        end
    end
end
local function count(list, kind) local k = 0 for _, e in list do if e.type == kind then k += 1 end end return k end
local function first(list, kind) for _, e in list do if e.type == kind then return e end end return nil end
-- F, F with a walk key held: mx, mz where the machine stands, ex, ez the foe, dx, dz the key.
local function throw(s, m, e, mx, mz, ex, ez, dx, dz, each)
    m.x, m.z, e.x, e.z, m.dx, m.dz, m.vx, m.vz = mx, mz, ex, ez, 0, 0, 0, 0
    m.yaw = math.atan2(ex - mx, mz - ez)
    m.ready, m.reel, m.pinned, m.stand, m.sway = 0, 0, 0, "STABLE", 0
    e.stun, e.immune, e.state, e.x0 = 0, 0, "Chase", ex
    B.act(s, 1, 1, "Solo", "Pin", 0)
    run(s, 0.3, each)
    ok(e.stun > s.t, "the hold did not take")
    m.dx, m.dz = 0, 0
    run(s, 0.17, each)
    m.dx, m.dz = dx, dz -- the key counts at the press, and only then
    B.act(s, 1, 1, "Solo", "Pull", 0)
    local plan = m.toss
    m.dx, m.dz = -dx, -dz
    run(s, T.throwWind - 0.1, function() m.vx, m.vz = 0, 0 if each then each() end end)
    ok(#s.town.flights == 0 and e.stun > s.t and m.pinned > s.t, "it flies before it is thrown, or stands loose while it is lifted")
    m.dx, m.dz = 0, 0
    run(s, 0.2, each)
    ok(plan ~= "" and string.match(m.catch, "^%d+;(%a+);") == plan, `prepares {plan}, does {m.catch}`)
    local by = string.match(m.catch, "^%d+;(%a+);")
    run(s, 1.6, each)
    return by
end

-- ---- the wall as a thing ------------------------------------------------------------------------------------------------------------------------------------
do -- sweeps: whatever the speed, nobody ends inside a wall and nobody jumps over one
    local seed = 7
    local function rnd() seed = seed * 48271 % 2147483647 return seed / 2147483647 end
    local function inside(b, x, z, r)
        local px, pz = math.max(math.abs(x - b.x) - b.w / 2, 0), math.max(math.abs(z - b.z) - b.d / 2, 0)
        return px * px + pz * pz < (r - 0.02) ^ 2
    end
    local walls = 0
    for _, map in { "NewYork", "HaLong", "Shanghai" } do
        local town = Blocks.new(map)
        for _ = 1, 6000 do
            local r = 7 + rnd() * 7
            local x, z = Blocks.clear(town, (rnd() - 0.5) * 276, (rnd() - 0.5) * 294, r)
            x, z = Blocks.clear(town, x, z, r)
            local free = true
            for _, b in town.list do free = free and not inside(b, x, z, r) end
            if free then
                local a, v = rnd() * 6.283, 5 + rnd() * 160
                local dx, dz = math.cos(a) * v, math.sin(a) * v
                local share, hit = Blocks.sweep(town, x, z, dx, dz, r)
                if hit then
                    walls += 1
                    ok(math.abs(hit.nx ^ 2 + hit.nz ^ 2 - 1) < 1e-6 and dx * hit.nx + dz * hit.nz < 1e-6, "the wall pushes the wrong way")
                end
                for k = 0, 12 do
                    local q = k / 12 * share
                    for _, b in town.list do ok(not inside(b, x + dx * q, z + dz * q, r), `{map}: inside {b.id} on the way`) end
                end
            end
        end
    end
    ok(walls > 3000, "too few walls met: " .. walls)
    -- who starts inside a wall is set beside it
    local town = Blocks.new("NewYork")
    for _, b in town.list do
        for _ = 1, 40 do
            local x, z = Blocks.clear(town, b.x + (rnd() - 0.5) * b.w, b.z + (rnd() - 0.5) * b.d, 8)
            ok(not inside(b, x, z, 8), b.id)
        end
    end
end
do -- how a wall wears: a touch leaves nothing, a real blow cracks, enough of them open it, only then the house comes down
    for kind, w in Blocks.walls do
        local town = Blocks.new("Shanghai")
        local b = { id = "X", x = 0, z = 0, w = 60, d = 40, h = 60, kind = kind, state = 0, wear = 0, open = 0, bays = {} }
        town.list = { b }
        local hit = { block = b, side = "S", along = 3, nx = 0, nz = 1 }
        for _ = 1, 200 do ok(Blocks.strike(hit, 0.1, 9) == "LIGHT", "a touch marks the wall") end
        ok(b.state == 0 and b.wear == 0 and Blocks.text(town) == "", kind .. ": touches add up")
        if w.breach > 1e6 then
            for _ = 1, 50 do ok(Blocks.strike(hit, 9, 9) == "CRACK" and b.state == 0 and Blocks.text(town) == "", "rock breaks") end
            continue
        end
        local result, left = Blocks.strike(hit, w.breach * 0.6, 9)
        ok(result == "CRACK" and left == 0 and b.state == 1, `{kind}: {result} {b.state}`)
        ok(select(1, Blocks.sweep(town, 3, 40, 0, -40, 9)) < 0.3, "a cracked wall still holds")
        result, left = Blocks.strike(hit, w.breach * 1.2, 9)
        ok(result == "BREACH" and left > 0.2 and left < 0.76 and b.state == 2, `{kind}: {result} {left}`)
        local x, z = 3, 40 -- in through the hole, but only there, and not out behind
        local share = Blocks.sweep(town, x, z, 0, -60, 9)
        local deep = 20 - (z - 60 * share) + 9
        ok(deep > 9 and deep < 24, `{kind}: {deep} deep`)
        ok(select(1, Blocks.sweep(town, 24, 40, 0, -60, 9)) < 11.1 / 60, "the wall beside the hole is open too")
        local cx, cz = Blocks.clear(town, x, z - 60 * share, 9)
        ok(math.abs(cx - x) < 0.01 and math.abs(cz - (z - 60 * share)) < 0.01, "whoever stands in the hole is pushed out")
        local again = Blocks.read(Blocks.text(town))
        ok(again.X and again.X.state == 2 and again.X.bays.S2 and again.X.bays.S2.stage == 2 and math.abs(again.X.bays.S2.deep - b.bays.S2.deep) < 0.06, Blocks.text(town))
        local more = 0
        while b.state < 4 and more < 60 do
            more += 1
            Blocks.strike({ block = b, side = "E", along = -12, nx = 1, nz = 0 }, 1, 9)
            Blocks.strike(hit, 1, 9)
        end
        ok(b.state == 4 and more >= 1, `{kind}: {more}`)
        ok(Blocks.sweep(town, 3, 40, 0, -60, 9) == 1, "rubble still blocks")
    end
end
do -- a way round
    local town = Blocks.new("NewYork")
    local x, z, long = 60, -60, 0
    while math.sqrt((x - 100) ^ 2 + (z - 70) ^ 2) > 20 and long < 400 do
        local dx, dz = Blocks.way(town, x, z, 100, 70, 10)
        local l = math.sqrt(dx * dx + dz * dz)
        x, z = Blocks.clear(town, x + dx / l * 2, z + dz / l * 2, 10)
        long += 2
    end
    ok(long < 190, `lost between the houses after {long} studs`)
end

-- ---- in the match -------------------------------------------------------------------------------------------------------------------------------------------
do -- 1. a Razorback thrown at the corner of a glass house
    local s, m, e = match(NEWYORK, 1, 3)
    local heard, listen = ears(s)
    local hp = e.hp
    local how = throw(s, m, e, 52, 34, 52, 15, 1, 0, listen)
    ok(how == "Throw", how)
    ok(count(heard, "GrappleLock") == 1 and count(heard, "GrappleThrow") == 1, s.clash)
    local hit = first(heard, "FacadeBreach") or first(heard, "WallImpact")
    ok(hit and hit.house == "NY_Block_NE" and hit.who == "E" and hit.by == "M1" and hit.nx < -0.7, s.clash)
    ok(hit.work > 0.5 and hit.vx > 30, `work {hit.work}`)
    ok(e.fell > 0 and e.stun > 0, "it does not lie")
    ok(count(heard, "KaijuFall") == 1, "the fall was told more than once, or not at all")
    ok(s.city ~= "" and Blocks.read(s.city).NY_Block_NE, "the house forgot it: " .. s.city)
    local wall = hp - e.hp
    ok(wall > T.wallHurt * 0.6 + 40 and wall < 230, `took {wall}`)
end
do -- 2. nothing in the way: the houses stay whole, no wall is told
    local s, m, e = match(NEWYORK, 1, 1)
    s.pins = { false, false, false, false }
    local heard, listen = ears(s)
    throw(s, m, e, 0, 20, 0, 0, 1, 0, listen)
    ok(count(heard, "GrappleThrow") == 1 and count(heard, "KaijuFall") == 1, s.clash)
    ok(count(heard, "WallImpact") + count(heard, "FacadeBreach") + count(heard, "StructuralImpact") + count(heard, "BodyCollision") == 0 and s.city == "", "an open field broke a house")
end
do -- 3. how far depends on who throws whom; an ape goes further than a boss, an Atlas throws further than a Striker
    local far = {}
    for _, row in { { 2, 1 }, { 1, 1 }, { 3, 1 }, { 3, 2 }, { 3, 3 } } do
        local s, m, e = match(SHANGHAI, row[2], row[1])
        s.pins = { false, false, false, false }
        throw(s, m, e, 0, 20, 0, 0, 1, 0)
        far[row[1] .. row[2]] = math.sqrt((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2)
    end
    ok(far["21"] < far["11"] - 0.5 and far["11"] < far["31"] - 0.5, `{far["21"]} {far["11"]} {far["31"]}`)
    ok(far["32"] < far["31"] - 0.5, `a heavier one flies as far: {far["32"]} {far["31"]}`)
    print(string.format("  thrown (studs from the machine): Striker %.1f  Gipsy %.1f  Atlas %.1f | Atlas with Otachi %.1f, boss %.1f", far["21"], far["11"], far["31"], far["32"], far["33"]))
end
do -- 4. arms that are gone lift nothing; one arm shoves; nobody is lifted by a wreck
    local s, m, e = match(SHANGHAI, 1, 1)
    s.pins = { false, false, false, false }
    m.lost, m.arm = "ArmL", 10
    ok(I.lift(m, e, 0) < T.shove, "a machine without arms lifts")
    local how = throw(s, m, e, 0, 20, 0, 0, 1, 0)
    ok(how == "Topple" and m.falls == 1 and e.fell > 0, how)
    s, m, e = match(SHANGHAI, 1, 1)
    m.lost = "ArmL"
    s.pins = { false, false, false, false }
    m.energy = 10
    local x = e.x
    how = throw(s, m, e, 0, 20, 0, 0, 1, 0)
    ok(how == "Shove" or how == "Throw", how)
    ok(math.sqrt((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2) < 40, "one arm throws like two")
    for f = 1, 6 do for k = 1, 3 do
        local s2, m2, e2 = match(SHANGHAI, k, f)
        local whole = I.lift(m2, e2, 0)
        for _, bad in { { lost = "ArmL" }, { arm = 10 }, { knee = "L" }, { energy = 5 }, { mode = "Hot" }, { stand = "KNEEL" } } do
            local keep = {}
            for a, v in bad do keep[a] = m2[a]; m2[a] = v end
            ok(I.lift(m2, e2, 0) < whole, "harm makes it stronger")
            for a in bad do m2[a] = keep[a] end
        end
        ok(whole > (if k == 3 then 0.3 else 0.62), `{C.frames[f].name} cannot even throw a {C.foes[k].name}: {whole}`)
    end end
end
do -- 5. forward: it drives the foe on, into the wall, and the wall gives way after a second time
    local s, m, e = match(NEWYORK, 1, 3)
    local heard, listen = ears(s)
    local how = throw(s, m, e, 48, 16, 64, 16, 1, 0, listen)
    ok(how == "Ram", how)
    local hit = first(heard, "WallImpact") or first(heard, "FacadeBreach")
    ok(hit and hit.house == "NY_Block_NE" and count(heard, "GrappleThrow") == 0, s.clash)
    ok(e.x < 79 + 12 and e.x > 55, `stands at {e.x}`)
end
do -- 6. the foe throws a machine through a weak front; a strong one stops it
    for _, row in { { NEWYORK, 58, 16, "NY_Block_NE" }, { NEWYORK, -58, 16, "NY_Block_NW" } } do
        local s, m, e = match(row[1], 1, 1)
        local heard, listen = ears(s)
        m.x, m.z, e.x, e.z = row[2], row[3], row[2] - 14 * math.sign(row[2]), row[3]
        e.attack, e.state, e.untilAt, e.tx, e.tz, e.radius = "Gore", "Wind", s.t + 0.05, m.x, m.z, C.attacks.Gore.radius
        run(s, 0.2, listen)
        ok(I.readHold(e.grip).state == "HOLD" and count(heard, "GrappleLock") == 1, "no hold")
        run(s, 3.4, listen)
        ok(I.readHold(e.grip).state == "THROWN", e.grip)
        local toss, hit = first(heard, "GrappleThrow"), first(heard, "FacadeBreach") or first(heard, "WallImpact")
        ok(toss and toss.who == "M1" and toss.by == "E", s.clash)
        ok(hit and hit.house == row[4] and hit.who == "M1", s.clash)
        ok(count(heard, "MechFall") == 1, "it never came down")
        ok(m.hp > 0, "a wall killed a pilot")
        if row[4] == "NY_Block_NW" then ok(hit.type == "WallImpact" and math.abs(m.x) < 79 + 1e-3 - T.wide + 0.1, `stone let it through: {m.x}`) end
        if row[4] == "NY_Block_NE" then
            ok(hit.type == "FacadeBreach" and m.x > 79 - T.wide, `glass held: {hit.type} {m.x}`)
            m.dx, m.dz = -1, 0 -- and it walks out again
            m.stand, m.steady = "STABLE", 1e9
            e.x, e.z = 0, -100
            run(s, 3)
            ok(m.x < 60, `stuck in the house at {m.x}`)
        end
    end
end
do -- 7. a hold that is broken in time throws nobody and breaks nothing; weak hands lose the foe, and it may take hold itself
    local s, m, e = match(NEWYORK, 1, 1)
    local heard, listen = ears(s)
    m.x, m.z, e.x, e.z = 58, 16, 44, 16
    e.attack, e.state, e.untilAt, e.tx, e.tz, e.radius = "Gore", "Wind", s.t + 0.05, m.x, m.z, C.attacks.Gore.radius
    run(s, 0.4, listen)
    for i = 1, 4 do B.act(s, 1, 1, "Solo", if i % 2 == 1 then "Left" else "Right", 0) run(s, 0.12, listen) end
    run(s, 1.5, listen)
    ok(I.readHold(e.grip).state == "BROKEN" and count(heard, "GrappleRelease") == 1 and count(heard, "GrappleThrow") == 0 and s.city == "", s.clash)
    for _, weak in { false, true } do
        s, m, e = match(SHANGHAI, 1, 1)
        heard, listen = ears(s)
        m.lost, m.arm = "ArmL", if weak then 10 else 100
        m.energy = if weak then 100 else 0
        m.x, m.z, e.x, e.z = 0, 18, 0, 0
        m.yaw = 0
        B.act(s, 1, 1, "Solo", "Pin", 0)
        run(s, 0.4, listen)
        ok(m.wrench > s.t, "weak hands hold for ever: " .. I.lift(m, e, s.t))
        run(s, 0.8, listen)
        ok(m.pinned == 0 and first(heard, "GrappleRelease") ~= nil, "it never got loose")
        ok((s.grip ~= nil) == weak, "who turned the tables?")
    end
end
do -- 8. the same place again and again: it cracks, opens, comes down only in the end; every number once; each throw pays the wall once
    local s, m, e = match(NEWYORK, 1, 3)
    local heard, listen = ears(s)
    local downAt, breaches = nil, 0
    for k = 1, 14 do
        local before = #heard
        throw(s, m, e, 48, 34, 48, 14, 1, 0, listen)
        local st = Blocks.read(s.city).NY_Block_NE
        for i = before + 1, #heard do if heard[i].type == "FacadeBreach" then breaches += 1 end end
        if st and st.state == 4 and not downAt then downAt = k end
        m.energy, m.heat, m.mode = 100, 0, "Normal"
    end
    ok(breaches >= 2 and downAt and downAt >= 3, `down after {downAt} throws, {breaches} breaches`)
    print(string.format("  the glass house came down after %d throws at one place", downAt))
end
do -- 9. it always ends: the foe dies in the air, the next one comes, the pilot leaves, the boss changes its phase, the machine is lost
    for _, how in { "dies", "next", "leaves", "phase", "lost", "dive" } do
        local s, m, e = match(NEWYORK, if how == "phase" or how == "dive" then 3 else 1, 3)
        m.x, m.z, e.x, e.z, m.yaw = 40, 34, 40, 14, 0
        B.act(s, 1, 1, "Solo", "Pin", 0)
        run(s, 0.4)
        B.act(s, 1, 1, "Solo", "Pull", 0)
        run(s, T.throwWind + 0.1)
        ok(#s.town.flights == 1, `{how}: nothing flies`)
        if how == "dies" then e.hp = 0
        elseif how == "next" then s.serial += 1
        elseif how == "leaves" then m.dx, m.dz = 0, 0 s.stats[1] = nil
        elseif how == "phase" then e.hp = e.max * 0.3
        elseif how == "lost" then m.hp = 0
        else e.state, e.tx, e.tz, e.untilAt, e.attack, e.radius, e.ax, e.az, e.duration = "Dive", 0, 0, s.t + 1, "Dive", 10, e.x, e.z, 1 end
        run(s, 2.6)
        ok(#s.town.flights == 0, `{how}: still flying`)
        ok(s.enemy.x == s.enemy.x and math.abs(s.enemy.x) <= 138 and math.abs(s.enemy.z) <= 147, how)
    end
    local s = B.new({ { frame = 1, kit = 0 } }, NEWYORK, 9)
    ok(s.city == "" and s.clash == "" and s.town.n == 0, "the next match begins in ruins")
end
do -- 10. an ape that charges into a house stops there
    local s, m, e = match(NEWYORK, 1, 1)
    local heard, listen = ears(s)
    s.pins = { false, false, false, false }
    m.x, m.z, e.x, e.z = 104, 60, 60, 0
    e.attack, e.state, e.ax, e.az, e.tx, e.tz, e.duration, e.untilAt, e.radius = "Rush", "Wind", 60, 0, 104, 60, 0.6, s.t + 0.6, C.attacks.Rush.radius
    local hp = m.hp
    run(s, 1, listen)
    ok(m.hp == hp and count(heard, "KaijuFall") == 0 and count(heard, "BodyCollision") + count(heard, "WallImpact") + count(heard, "FacadeBreach") == 1, "the charge went through the wall")
end
do -- 11. long fights in every place: no body inside a wall, nothing stuck, nothing that is not a number
    local seed = 11
    local function rnd() seed = seed * 48271 % 2147483647 return seed / 2147483647 end
    local KEYS = { "Left", "Right", "Pin", "Pull", "Guard", "Dash", "Gun" }
    local throws, walls, stuckMost = 0, 0, 0
    for _, mode in { 6, 3, 1, 7, 5 } do
        for frame = 1, 4 do
            local s = B.new({ { frame = frame, kit = 0 } }, mode, frame * 31 + mode)
            B.register(s, 1)
            local m = s.mechs[1]
            local heard, listen = ears(s)
            local still = 0
            for k = 1, 30 * 75 do
                local e = s.enemy
                m.hp, s.core, s.loss = math.max(m.hp, m.max * 0.7), 100, 0
                if k % 45 == 1 then
                    local a = rnd() * 6.283
                    local near = math.sqrt((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2)
                    if near > 26 then m.dx, m.dz = (e.x - m.x) / near, (e.z - m.z) / near else m.dx, m.dz = math.cos(a), math.sin(a) end
                end
                if k % 8 == 0 then B.act(s, 1, 1, "Solo", if m.pinned > s.t then "Pull" else KEYS[1 + math.floor(rnd() * #KEYS)], 0) end
                local ex, ez = e.x, e.z
                B.step(s, DT)
                listen()
                if s.status ~= "Play" then break end
                ok(m.x == m.x and e.x == e.x, "not a number")
                for _, a in { m, s.enemy } do
                    if a.state == "Dive" or s.t < 0.2 then continue end
                    local r = if a.frame then T.wide else T.foeWide[a.kind]
                    local x, z = Blocks.clear(s.town, a.x, a.z, r)
                    ok((x - a.x) ^ 2 + (z - a.z) ^ 2 < 6, `{if a.frame then "machine" else "foe"} stands {math.sqrt((x - a.x) ^ 2 + (z - a.z) ^ 2)} studs inside a wall, mode {mode}, {s.t}`)
                end
                local d = math.sqrt((s.enemy.x - m.x) ^ 2 + (s.enemy.z - m.z) ^ 2)
                if s.enemy.state == "Chase" and s.enemy.hp > 0 and s.enemy.stun < s.t and d > 90 and (s.enemy.x - ex) ^ 2 + (s.enemy.z - ez) ^ 2 < 1e-4 then still += DT else still = 0 end
                stuckMost = math.max(stuckMost, still)
            end
            throws += count(heard, "GrappleThrow")
            walls += count(heard, "WallImpact") + count(heard, "FacadeBreach") + count(heard, "StructuralImpact")
        end
    end
    ok(throws > 30, "too few throws: " .. throws)
    ok(stuckMost < 3, `a foe stood at a wall for {stuckMost} s`)
    print(string.format("  25 minutes of fights: %d throws, %d walls, longest halt of a foe that wants to come %.1f s", throws, walls, stuckMost))
end
do -- 12. the awkward places: a broken knee, a foe with its back to the wall, the edge of the water, a pilot who is gone while it lifts
    local s, m, e = match(NEWYORK, 1, 3)
    m.knee = "L"
    m.x, m.z, e.x, e.z = -20, 34, -20, 14
    local lame = throw(s, m, e, -20, 34, -20, 14, 1, 0)
    local s2, m2, e2 = match(NEWYORK, 1, 3)
    local whole = throw(s2, m2, e2, -20, 34, -20, 14, 1, 0)
    ok(whole == "Throw" and math.abs(e.x + 20) < math.abs(e2.x + 20) * 0.8, `a broken knee throws {lame} {e.x + 20}, a whole one {whole} {e2.x + 20}`)
    print(string.format("  broken knee: %s, %.1f studs; whole: %s, %.1f", lame, math.abs(e.x + 20), whole, math.abs(e2.x + 20)))
    for _, key in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do -- whatever the key, a foe at the wall ends beside it
        s, m, e = match(NEWYORK, 1, 3)
        local heard, listen = ears(s)
        throw(s, m, e, 46, 16, 63, 16, key[1], key[2], listen)
        run(s, 1.5, listen)
        for _, a in { m, e } do
            local x, z = Blocks.clear(s.town, a.x, a.z, if a.frame then T.wide else T.foeWide[a.kind])
            ok(math.abs(x - a.x) + math.abs(z - a.z) < 0.6, `key {key[1]} {key[2]}: a body in the wall at {a.x} {a.z}`)
        end
        ok(#s.town.flights == 0 and m.pinned <= s.t, `it does not end at the wall: {#s.town.flights} {m.toss} {m.pinned - s.t}`)
        ok(count(heard, "WallImpact") + count(heard, "FacadeBreach") <= 2, "the wall is paid more than once")
    end
    for _, side in { -1, 1 } do -- over the edge of the flooded quay and back out of it
        for _, out in { 1, -1 } do
            s, m, e = match(SHANGHAI, 1, 1)
            s.pins, s.flood = { false, false, false, false }, true
            local heard, listen = ears(s)
            throw(s, m, e, side * 66, 20, side * 66, 0, side * out, 0, listen)
            local wet = math.abs(e.x) > 70
            ok(count(heard, "WaterEntry") == (if wet then 1 else 0) and count(heard, "KaijuFall") == (if wet then 0 else 1), `lands at {e.x}: {s.clash}`)
            ok(math.abs(e.x) <= 138 and math.abs(m.x) <= 138, "thrown out of the world")
        end
    end
    s, m, e = match(NEWYORK, 1, 3) -- gone while the foe is in its arms: the seat is empty, nobody steers
    m.x, m.z, e.x, e.z, m.yaw = 40, 34, 40, 14, 0
    B.act(s, 1, 1, "Solo", "Pin", 0)
    run(s, 0.3)
    m.dx = 1
    B.act(s, 1, 1, "Solo", "Pull", 0)
    m.dx, m.dz, s.stats[1] = 0, 0, nil
    run(s, 4)
    ok(#s.town.flights == 0 and s.t > m.pinned, "a hold without a pilot never ends")
end
print(`clash070: {n} of {n} right`)
