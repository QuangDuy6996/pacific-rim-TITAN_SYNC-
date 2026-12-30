-- What a foe changes when the fight changes it: luau tests/ai060.luau. It only ever uses what has already happened.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local Impact = require("../src/shared/Impact")
local Enemy = require("../src/server/Enemy")
local B = require("../src/server/Battle")(C, R, Enemy, require("../src/server/Boss"), Impact, require("../src/shared/Blocks"))
local E = Enemy(C)
local A, DT = C.tune.ai, 1 / 30
local function match(kind, tier)
    local s = B.new({ { frame = 1, kit = 0 } }, 2, 5)
    B.register(s, 1)
    s.tier = tier or 2
    s.nextCrisis, s.serial = 1e9, 2
    local m, e = s.mechs[1], s.enemy
    e.kind, e.hp, e.max = kind, 1e6, 1e6
    m.freeTill = 1e9
    return s, m, e
end
local seed = 7
local function rng() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
local function count(s, e, d)
    local got = {}
    for _ = 1, 4000 do
        local name = E.choose(s, e, d, rng)
        got[name] = (got[name] or 0) + 1
        e.attack, e.repeats = "", 0
    end
    return got
end
do -- limbs
    local s, _, e = match(3)
    local whole = count(s, e, 20)
    e.lost = "Tail"
    local bare = count(s, e, 20)
    assert(whole.Tail and not bare.Tail and bare.Gore, "no tail, no sweep: the jaws instead")
    e.lost = "ArmL"
    local three = count(s, e, 20)
    assert(three.Rush < whole.Rush * 0.75 and three.Tail > whole.Tail, "on three limbs it seldom charges")
    for kind = 1, 3 do
        for _, lost in { "", "Tail", "ArmL", "Tail ArmR" } do
            local s2, _, e2 = match(kind)
            e2.lost = lost
            for name in count(s2, e2, 20) do
                if string.find(lost, "Tail") then assert(name ~= "Tail" and name ~= "Lash", `{kind} {lost} {name}`) end
            end
        end
    end
    print("PASS a lost limb changes what it does")
end
do -- it guards the place that hurts, for a moment, and never the whole of itself
    local s, m, e = match(1)
    e.plates = { 0, 0, 0 }
    e.ready, e.evadeAt, e.immune, e.poiseMax = 1e9, 1e9, 1e9, 1e9
    local longest, now, rests, last = 0, 0, {}, false
    for _ = 1, 60 / DT do
        e.x, e.z, m.x, m.z, e.stun = 0, 0, 0, 18, 0
        e.ready = 1e9
        B.act(s, 1, 1, "Solo", if s.t % 1.4 < 0.7 then "Left" else "Right", 1)
        B.step(s, DT)
        local on = E.covers(s, e, 1)
        assert(not E.covers(s, e, 2) and not E.covers(s, e, 3))
        now = if on then now + DT else 0
        longest = math.max(longest, now)
        if on and not last then table.insert(rests, s.t) end
        last = on
    end
    assert(#rests >= 3 and longest <= A.coverTime + 0.1, `{#rests} {longest}`)
    for i = 2, #rests do assert(rests[i] - rests[i - 1] >= A.coverRest - 0.05) end
    print("PASS covers a bare place", #rests, "times a minute, at most", math.floor(longest * 10) / 10, "s")
end
do -- feints: only after parries, and the blow that follows has its whole wind-up
    local feints, shortest = 0, 9
    for tier = 1, 3 do
        for start = 1, 40 do
            local s, m, e = match(1, tier)
            e.parried, e.turn, e.ready, e.evadeAt = 2, start, 0, 1e9
            m.x, m.z, e.x, e.z = 0, 0, 0, -18
            local at, was = nil, "Chase"
            for _ = 1, 7 / DT do
                m.hp = m.max
                B.step(s, DT)
                if e.state == "Wind" and was ~= "Wind" then at = s.t end
                if was == "Wind" and e.state == "Chase" then feints += 1 assert(tier > 1) end
                if was == "Wind" and e.state ~= "Wind" and e.state ~= "Chase" then shortest = math.min(shortest, s.t - at) end
                was = e.state
            end
        end
    end
    assert(feints > 5 and shortest > 0.85, `{feints} {shortest}`)
    print("PASS", feints, "feints in 120 runs, none on Normal; every blow is seen for at least", math.floor(shortest * 100) / 100, "s")
end
do -- backs off twice at most, the second time only with a limb gone
    for _, row in { { "", 1 }, { "ArmL", 2 } } do
        local s, m, e = match(1)
        local n, was = 0, false
        e.lost = row[1]
        e.x, e.z, m.x, m.z = 0, 0, 0, 20
        for i = 1, 90 / DT do
            e.hp = e.max * (if s.t < 20 then 0.28 else 0.15)
            m.hp = m.max
            if s.t > 19.8 and s.t < 20 then e.x, e.z = m.x, m.z - 18 end
            B.step(s, DT)
            local now = e.plan == "Retreat"
            if now and not was then n += 1 end
            was = now
        end
        assert(n == row[2], `{row[1]}: {n}`)
    end
    print("PASS retreats once, a second time with a limb gone")
end
