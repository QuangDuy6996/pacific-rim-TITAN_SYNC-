-- LEVIATHAN phases, armour, two-arm counter and Solo completion. No engine.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local K = C.boss
local DT = 1 / 30

local function arena(pilots)
    local specs = {}
    for _ = 1, pilots or 1 do
        table.insert(specs, { frame = 1, kit = 0 })
    end
    local s = B.new(specs, 1, 99)
    for i = 1, #specs * 2 do
        B.register(s, i)
    end
    local e, m = s.enemy, s.mechs[1]
    s.wave, s.remaining, s.serial = 5, 1, 8
    s.nextCrisis = 1e9
    e.kind, e.hp, e.max, e.poiseMax = 3, 3400, 3400, K.poise[1]
    for _, x in s.mechs do
        x.cover = true
        x.x, x.z = 0, 40
    end
    e.x, e.z, e.ready = 0, 10, 1e9
    return s, m, e
end
local function tick(s, n)
    for _ = 1, n do
        B.step(s, DT)
    end
end
local function seconds(s, t)
    tick(s, math.ceil(t / DT))
end
local function crush(s, e, m)
    e.phase, e.since, e.ready, e.lastAttack = 2, 2, s.t, s.t
    e.state = "Chase"
    tick(s, 1)
    assert(e.state == "Wind" and e.attack == "Crush", "Crush not used: " .. e.attack)
    assert(e.duration >= 2.5 and not e.unblockable)
    e.ready = 1e9
end

do
    local s, m, e = arena()
    e.plates = { 0, 50, 105 }
    e.hp = e.max * 0.7 + 1
    e.state, e.attack, e.tx, e.tz, e.radius, e.duration, e.untilAt = "Wind", "Tail", 0, 10, 54, 1.65, s.t + 1
    B.act(s, 1, 1, "Solo", "Gun", 1)
    seconds(s, 0.3)
    assert(e.phase == 2 and e.state == "Recover", "roar should cancel the wind-up")
    assert(e.plates[1] == math.floor(170 * K.scar) and e.plates[2] == 130, "scarred plates")
    assert(e.poiseMax == K.poise[2])
    local hp = m.hp
    seconds(s, 0.9)
    assert(m.hp == hp, "no damage during the roar")
    e.hp = e.max * 0.3
    tick(s, 1)
    assert(e.phase == 3, "phase check without an arm strike (rail cannon)")
    print("PASS three phases by health, roar, scarred armour")
end

do
    local s, m, e = arena()
    e.phase = 1
    e.since = 9
    e.ready, e.lastAttack = s.t, s.t
    tick(s, 1)
    assert(e.attack ~= "Crush", "phase one has no Crush")
    s, m, e = arena()
    local seen = {}
    e.phase, e.hp = 2, e.max * 0.6
    for _ = 1, 9 do
        e.state, e.ready, e.lastAttack = "Chase", s.t, s.t
        tick(s, 1)
        table.insert(seen, e.attack)
        m.hp = m.max
    end
    local gaps, last = {}, nil
    for i, name in seen do
        if name == "Crush" then
            if last then
                table.insert(gaps, i - last)
            end
            last = i
        end
    end
    assert(#gaps >= 2 and gaps[1] == 3 and gaps[2] == 3, "Crush cadence in phase two")
    print("PASS Crush only from phase two, every third blow")
end

do
    local s, m, e = arena()
    crush(s, e, m)
    assert(not B.stun(e, s.t, 2, true), "Crush must not be interrupted")
    e.poise = e.poiseMax
    B.poise(s, e, 999)
    B.act(s, 1, 1, "Solo", "Pin", 1)
    seconds(s, 0.5)
    assert(e.state == "Wind" and m.pinned <= s.t)
    seconds(s, e.untilAt - s.t - K.crush.expose + 0.1)
    assert(e.exposed and e.opened > s.t, "core should be exposed")
    print("PASS Crush ignores control and exposes the core late")
end

-- Dual: Left holds the shield, Right shoots the exposed core.
local function duo(left, right)
    local s, m, e = arena()
    crush(s, e, m)
    seconds(s, e.untilAt - s.t - 0.9)
    local hp, boss = m.hp, e.hp
    if right then
        assert(B.act(s, 1, 2, "Right", "Gun", 1) == "")
    end
    seconds(s, 0.3)
    if left then
        B.act(s, 1, 1, "Left", "Guard", 1)
    end
    seconds(s, 0.8)
    return s, e, hp - m.hp, boss - e.hp
end
do
    local s, e, taken, dealt = duo(true, true)
    assert(taken == 0 and e.state == "Stun" and e.opened > s.t + 4)
    assert(dealt >= math.floor(e.max * K.crush.bonus))
    assert(s.stats[1].block == 1)
    local t3_full = C.foes[3].damage * C.attacks.Crush.power * C.tune.foeDamage
    local s2, e2, t2 = duo(true, false)
    assert(e2.state ~= "Stun" and t2 > 0 and t2 < t3_full * 0.25, "shield alone only softens it")
    local s3, e3, t3 = duo(false, true)
    assert(e3.state ~= "Stun" and t3 > C.foes[3].damage * C.attacks.Crush.power * C.tune.foeDamage * 0.9, "cannon alone does not stop it")
    print("PASS two-arm counter needs both seats", math.floor(taken), math.floor(t2), math.floor(t3))
end

do
    -- Seats cannot do each other's half, while one Solo pilot can do both.
    local s, m, e = arena()
    assert(B.act(s, 1, 1, "Left", "Gun", 1) == "Sai ghế")
    assert(B.act(s, 1, 2, "Right", "Guard", 1) == "Sai ghế")
    crush(s, e, m)
    seconds(s, e.untilAt - s.t - 0.9)
    B.act(s, 1, 1, "Solo", "Guard", 1)
    B.act(s, 1, 1, "Solo", "Gun", 1)
    local hp = m.hp
    seconds(s, 1)
    assert(e.state == "Stun" and m.hp == hp)
    -- Or walk out: no stagger, but no damage either.
    s, m, e = arena()
    crush(s, e, m)
    m.x = e.tx + K.crush.stagger + e.radius + 5
    hp = m.hp
    seconds(s, 3)
    assert(m.hp == hp and e.state ~= "Stun")
    print("PASS Solo can counter Crush or simply evade it")
end

do
    -- Squads: one chassis braces in the blast, another supplies the shot.
    local s, m, e = arena(2)
    local other = s.mechs[2]
    crush(s, e, m)
    m.x, m.z = e.tx, e.tz
    other.x, other.z = 100, 100
    seconds(s, e.untilAt - s.t - 0.9)
    B.act(s, 2, 4, "Right", "Gun", 1)
    B.act(s, 1, 1, "Left", "Guard", 1)
    seconds(s, 1)
    assert(e.state == "Stun")
    print("PASS two chassis can split the counter")
end

-- A Solo pilot who never uses the counter still finishes the boss fight.
for frame = 1, #C.frames do
    local s = B.new({ { frame = frame, kit = 0 } }, 1, 500 + frame)
    B.register(s, 1)
    local m = s.mechs[1]
    -- Clear wave four so the match itself spawns the wave-five boss.
    s.wave, s.remaining, s.respawn, s.enemy.hp = 4, 0, 0.001, 0
    s.serial = 7
    tick(s, 1)
    assert(s.enemy.kind == 3 and s.wave == 5, "boss did not spawn")
    local phases, n = {}, 0
    while s.status == "Play" and s.enemy.kind == 3 do
        n += 1
        assert(n < 40000, "boss fight never ended")
        local e = s.enemy
        phases[e.phase] = true
        local d = math.sqrt((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2)
        m.dx = if d > 26 then (e.x - m.x) / d else 0
        m.dz = if d > 26 then (e.z - m.z) / d else 0
        -- Answer the objective markers as the HUD instructs.
        if s.crisis > s.t then
            local cx, cz = 80 - m.x, -85 - m.z
            local len = math.max(1, math.sqrt(cx * cx + cz * cz))
            m.dx, m.dz = cx / len, cz / len
        elseif s.add then
            local ax, az = s.add.x - m.x, s.add.z - m.z
            local len = math.max(1, math.sqrt(ax * ax + az * az))
            if len > 100 then
                m.dx, m.dz = ax / len, az / len
            elseif n % 30 == 0 then
                B.act(s, 1, 1, "Solo", "Gun", 1)
            end
        end
        if m.hp < m.max - 100 then
            B.act(s, 1, 1, "Solo", "Skill", 4)
        end
        if m.hp < m.max - 70 then
            B.act(s, 1, 1, "Solo", "Repair", 1)
        end
        if e.state == "Wind" and e.attack == "Crush" then
            -- Walk out of the blast and hold fire: the counter is never performed.
            local ax, az = m.x - e.tx, m.z - e.tz
            if ax * ax + az * az < 1 then
                ax = 1
            end
            local len = math.sqrt(ax * ax + az * az)
            m.dx, m.dz = ax / len, az / len
            if math.abs(m.x) > 130 or math.abs(m.z) > 140 then
                m.dx, m.dz = -m.z / 150, m.x / 150
            end
        elseif e.hp > 0 then
            if e.untilAt > s.t and e.untilAt - s.t < 0.37 and e.state ~= "Recover" then
                B.act(s, 1, 1, "Solo", "Guard", 1)
            elseif n % 45 == 0 then
                B.act(s, 1, 1, "Solo", if d < 33 then "Right" else "Gun", 1)
            end
        end
        tick(s, 1)
    end
    assert(s.status == "Win" and phases[1] and phases[2] and phases[3], "Solo frame " .. frame .. " " .. s.tip .. " core " .. s.core .. " t " .. s.t)
    print("PASS Solo boss clear without counter", frame, math.floor(s.t), math.floor(m.hp))
end

do
    local function choose(prepare)
        local s, m, e = arena(2)
        e.phase, e.since, e.ready, e.lastAttack = 2, 2, s.t, s.t
        prepare(s)
        tick(s, 1)
        return e.attack
    end
    assert(choose(function() end) == "Crush")
    assert(choose(function(s)
        s.crisis = 20
    end) ~= "Crush", "no forced counter during a power failure")
    assert(choose(function(s)
        s.mechs[2].hp = 0
        s.mechs[2].revive = 15
    end) ~= "Crush", "no forced counter while a mate awaits rescue")
    print("PASS Crush waits for crises and rescues to clear")
end
