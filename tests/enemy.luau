-- Foe behaviour: targeting, movement, telegraphs, evasion, retreat and cost. No engine.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local Enemy = require("../src/server/Enemy")
local B = require("../src/server/Battle")(C, R, Enemy, require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local AI = Enemy(C)
local A = C.tune.ai
local DT = 1 / 30

local function dist(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end
-- serial 2 lifts the scripted opening foe's restrictions.
local function arena(pilots, seed, kind)
    local specs = {}
    for _ = 1, pilots or 1 do
        table.insert(specs, { frame = 1, kit = 0 })
    end
    local s = B.new(specs, 1, seed or 11)
    for i = 1, #specs do
        B.register(s, i)
        s.mechs[i].cover = true
    end
    s.serial = 2
    local e = s.enemy
    e.kind = kind or 1
    e.hp, e.max = 2000, 2000
    return s, s.mechs[1], e
end
local function tick(s, n)
    for _ = 1, n do
        B.step(s, DT)
    end
end

do
    local s, a, e = arena(2)
    local b = s.mechs[2]
    a.x, a.z, b.x, b.z = -30, 0, 30, 0
    e.x, e.z = -10, 0
    assert(AI.target(s, e) == a, "nearest chassis first")
    b.threat = A.threatCap
    assert(AI.target(s, e) == a, "no re-score before the retarget clock")
    s.t += A.retarget
    assert(AI.target(s, e) == b, "heavy damage should pull attention")
    b.hp = 0
    assert(AI.target(s, e) == a, "a fallen chassis is dropped at once")
    print("PASS target choice: distance, threat, throttling and fallen chassis")
end

do
    for kind = 1, 3 do
        local s, m, e = arena(1, 5, kind)
        m.x, m.z = 0, 80
        e.x, e.z = 0, -90
        e.ready = 1e9
        local start = dist(e, m)
        tick(s, 90)
        assert(dist(e, m) < start - 30, "foe did not approach")
        e.ready = s.t
        e.x, e.z = m.x, m.z - 30
        e.lastAttack = s.t
        tick(s, 1)
        assert(e.state == "Wind" or e.state == "Dive", "no attack in reach")
        assert(e.duration >= 1.1 and e.untilAt > s.t and e.radius > 0, "attack must be telegraphed")
    end
    print("PASS approach and telegraphed attacks of at least 1.1 s")
end

do
    for kind = 1, 3 do
        local s, m, e = arena(1, 77, kind)
        local seen, run, worst, last = {}, 0, 0, ""
        for _ = 1, 60 do
            e.x, e.z = 0, 0
            m.x, m.z = 0, 22
            e.state = "Chase"
            local name = assert(AI.choose(s, e, 22, B.rng), "nothing chosen in reach")
            AI.wind(s, e, name, m)
            seen[name] = true
            run = if name == last then run + 1 else 1
            worst = math.max(worst, run)
            last = name
        end
        for _, move in C.foes[kind].moves do
            assert(seen[move], C.foes[kind].name .. " never used " .. move)
        end
        assert(worst <= A.repeatCap, "same blow repeated " .. worst .. " times")
    end
    print("PASS varied move sets without long repeats")
end

do
    local s, m, e = arena(1, 3)
    e.x, e.z, m.x, m.z = 0, -100, 0, 60
    e.ready = 0
    assert(AI.choose(s, e, dist(e, m), B.rng) == nil, "out of reach should keep walking")
    s.t = A.stuckReset + 0.1
    assert(AI.choose(s, e, dist(e, m), B.rng) == "Rush", "kiting should trigger the gap closer")
    s.t = 0
    e.ready = 1e9
    e.far = A.patience
    local z = e.z
    AI.drive(s, e, DT, B.rng)
    assert(e.z - z > C.foes[1].speed * DT * 2, "kited foe should sprint")
    print("PASS anti-kite sprint and gap closer")
end

do
    local s, m, e = arena(1, 9)
    e.x, e.z = 137.9, 0
    m.x, m.z = 120, 0
    e.ready = 1e9
    e.state = "Recover"
    e.untilAt = 1e9
    local seenZ = e.z
    tick(s, 90)
    assert(math.abs(e.x) <= 138 and math.abs(e.z) <= 147)
    assert(math.abs(e.z - seenZ) > 4 or dist(e, m) > 20, "foe stayed glued to the wall")
    print("PASS stays inside the arena and slides off walls")
end

do
    local s, m, e = arena(1, 4)
    m.x, m.z = 0, 30
    e.x, e.z = 0, 0
    e.ready = 1e9
    e.hp = e.max * 0.2
    local d = dist(e, m)
    tick(s, 30)
    assert(e.plan == "Retreat" and dist(e, m) > d + 8, "wounded foe should back off")
    tick(s, math.ceil(A.retreatTime / DT) + 5)
    assert(e.plan == "Approach", "retreat must end")
    e.hp = e.max * 0.1
    tick(s, 5)
    assert(e.plan == "Approach", "one retreat per foe")
    local boss = select(3, arena(1, 4, 3))
    assert(boss.retreated == false)
    print("PASS one short retreat when badly hurt")
end

-- Swings hopped out of N attempts, with the foe re-placed each time.
local function hops(seed, serial, trials, key)
    local s, m, e = arena(1, seed, 2)
    s.serial = serial
    local count = 0
    for _ = 1, trials do
        m.x, m.z, m.pending, m.ready, m.reel, m.chain = 0, 30, false, 0, 0, 0
        e.x, e.z, e.ready, e.state, e.stun, e.immune, e.evadeAt = 0, 8, 1e9, "Chase", 0, 1e9, 0
        e.hp, e.habit = e.max, 0
        local before = e.hopUntil
        B.act(s, 1, 1, "Solo", key, 1)
        tick(s, 30)
        if e.hopUntil ~= before then
            count += 1
        end
    end
    return count
end
do
    local n = hops(21, 2, 200, "Right")
    assert(n > 25 and n < 100, "evade rate out of bounds: " .. n)
    assert(hops(21, 1, 50, "Right") == 0, "the opening foe never hops")
    assert(hops(21, 2, 50, "Pin") == 0, "a grapple is too fast to read")
    assert(hops(21, 2, 200, "Right") == n, "same seed must replay the same reads")
    print("PASS delayed, limited, deterministic evasion", n .. "/200")
end

do
    local s, m, e = arena(1, 2)
    e.blocks = 2
    e.x, e.z, m.x, m.z = 0, 0, 0, 25
    assert(AI.choose(s, e, 25, B.rng) == "Shock")
    AI.wind(s, e, "Shock", m)
    assert(e.unblockable and e.blocks == 0)
    e.blocks = 2
    assert(AI.choose(s, e, 25, B.rng) ~= "Shock", "guard breaker needs a cooldown")
    print("PASS guard breaker is marked unblockable and rate limited")
end

-- Cost of the whole simulation step per match: what a server pays for each live squad.
do
    local matches = {}
    for i = 1, 50 do
        local s = arena(4, i, i % 3 + 1)
        table.insert(matches, s)
    end
    local t0 = os.clock()
    for _ = 1, 300 do
        for _, s in matches do
            B.step(s, DT)
            for _, m in s.mechs do
                m.hp = m.max
            end
            s.core = 100
        end
    end
    local each = (os.clock() - t0) / (300 * #matches)
    assert(each < 0.0005, "step too slow: " .. each)
    print(string.format("PASS step cost %.1f us per foe (CLI, not Studio)", each * 1e6))
end

do
    local function charge(dodge)
        local s, m, e = arena(1, 6, 1)
        m.x, m.z, e.x, e.z = 0, 30, 0, 0
        e.ready, e.lastAttack = s.t, s.t
        AI.wind(s, e, "Rush", m)
        e.ready = 1e9
        if dodge then
            m.x = 90
        end
        tick(s, math.ceil(C.attacks.Rush.wind / DT) + 2)
        return s, m, e
    end
    local s, m, e = charge(true)
    assert(e.state == "Recover" and e.skidUntil > s.t + 2, "a missed charge should skid")
    local x, z = e.x, e.z
    tick(s, 45)
    assert(e.x == x and e.z == z, "a skidding foe cannot steer")
    tick(s, 45)
    assert(e.state == "Chase")
    local _, _, hit = charge(false)
    assert(hit.skidUntil == 0, "a charge that connects does not skid")
    print("PASS Razorback skids only after a missed charge")
end

do
    local s = B.new({ { frame = 1, kit = 0 } }, 9, 8)
    B.register(s, 1)
    local m = s.mechs[1]
    m.cover = true
    B.drill(s, { attack = "Lash", kind = 2 })
    assert(s.slow and s.enemy.kind == 2 and s.drill.attack == "Lash")
    local seen = {}
    for _ = 1, 900 do
        local e = s.enemy
        m.x, m.z = e.x, e.z + 20
        if e.state == "Wind" then
            seen[e.attack] = true
            if e.untilAt - s.t < 0.3 then
                B.act(s, 1, 1, "Solo", "Guard", 1)
            end
        end
        B.step(s, DT)
    end
    local count = 0
    for _ in seen do
        count += 1
    end
    assert(seen.Lash and count == 1, "drill should only use the missed blow")
    assert(not s.slow, "clean answers should restore full speed")
    local normal = B.new({ { frame = 1, kit = 0 } }, 1, 8)
    B.drill(normal, { attack = "Lash", kind = 2 })
    assert(not normal.drill, "drills exist only in the practice room")
    print("PASS practice drill repeats the missed blow, slow then full speed")
end
