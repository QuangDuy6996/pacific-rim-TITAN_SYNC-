-- Pilot combat feel and server authority. Pure simulation, no engine.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local FT = C.tune.fight
local DT = 1 / 30

local function arena(seed)
    local s = B.new({ { frame = 1, kit = 0 } }, 1, seed or 444)
    B.register(s, 1)
    B.register(s, 2)
    local m, e = s.mechs[1], s.enemy
    m.cover = true
    e.x, e.z = m.x, m.z - 26
    e.ready = 1e9
    return s, m, e
end
local function tick(s, n)
    for _ = 1, n do
        B.step(s, DT)
    end
end
local function untilFree(s, m)
    for _ = 1, 120 do
        if not m.pending and s.t >= m.ready then
            return
        end
        B.step(s, DT)
    end
    error("chassis never became free")
end
local function near(a, b, eps)
    return math.abs(a - b) <= (eps or 1e-6)
end

-- Input buffer: a press inside the last 0.25 s of recovery fires on the first free tick.
do
    local s, m = arena()
    B.act(s, 1, 1, "Solo", "Left", 1)
    assert(m.pending and m.action == "Left")
    B.act(s, 1, 1, "Solo", "Right", 1)
    assert(m.bufKey == "", "press 0.9 s early must not be buffered")
    while m.ready - s.t > 0.2 do
        tick(s, 1)
    end
    B.act(s, 1, 1, "Solo", "Right", 1)
    assert(m.bufKey == "Right")
    while s.t < m.bufUntil do
        tick(s, 1)
    end
    assert(m.pending and m.action == "Right", "buffered punch did not fire")
    print("PASS input buffer keeps late presses and drops early ones")
end

-- Three-hit string: alternate inside the window, the third blow is a heavier finisher.
do
    local s, m, e = arena()
    local hp0 = e.hp
    B.act(s, 1, 1, "Solo", "Left", 1)
    assert(m.chain == 1 and near(m.when - m.start, 0.45))
    untilFree(s, m)
    local plain = hp0 - e.hp
    B.act(s, 1, 1, "Solo", "Right", 1)
    assert(m.chain == 2 and near(m.when - m.start, 0.45 * FT.chainWind[2]), "second hit should be quicker")
    untilFree(s, m)
    local heat = m.heat
    local before = e.hp
    B.act(s, 1, 1, "Solo", "Left", 1)
    assert(m.chain == 3 and near(m.heat - heat, C.tune.punchHeat + FT.finisherHeat))
    local recover = m.ready - m.when
    untilFree(s, m)
    assert(before - e.hp > plain, "finisher should out-damage an opener")
    assert(recover > 0.61, "finisher must cost a longer recovery")
    B.act(s, 1, 1, "Solo", "Right", 1)
    assert(m.chain == 1, "string restarts after the finisher")
    untilFree(s, m)
    B.act(s, 1, 1, "Solo", "Right", 1)
    assert(m.chain == 1, "repeating the same fist resets the string")
    untilFree(s, m)
    tick(s, math.ceil((FT.chain + 0.1) / DT))
    B.act(s, 1, 1, "Solo", "Left", 1)
    assert(m.chain == 1, "string expires after the window")
    print("PASS three-hit string, quicker second hit, finisher heat and recovery, resets")
end

-- Defence priority: guard before commit cancels the wind-up, after commit it is queued.
do
    local s, m, e = arena()
    local hp0 = e.hp
    B.act(s, 1, 1, "Solo", "Left", 1)
    tick(s, 3)
    assert(s.t < m.commit)
    B.act(s, 1, 1, "Solo", "Guard", 1)
    assert(not m.pending and m.guard > s.t and m.feints == 1, "guard should cancel an uncommitted punch")
    tick(s, 30)
    assert(e.hp == hp0, "cancelled punch still dealt damage")
    tick(s, 30)
    B.act(s, 1, 1, "Solo", "Left", 1)
    while s.t < m.commit do
        tick(s, 1)
    end
    B.act(s, 1, 1, "Solo", "Guard", 1)
    assert(m.pending and m.bufGuard > 0, "committed punch must not be cancelled")
    untilFree(s, m)
    assert(e.hp < hp0, "committed punch should land")
    assert(m.guard > s.t, "queued guard should rise right after the strike")
    print("PASS feint before commit, queued guard after commit")
end

-- The cannon arm keeps the shield up, so Left can block while Right fires (Dual and Solo).
do
    local s, m = arena()
    B.act(s, 1, 1, "Left", "Guard", 1)
    assert(B.act(s, 1, 2, "Right", "Gun", 1) == "" and m.pending and m.action == "Gun")
    assert(m.guard > s.t, "Gun lowered the shield")
    untilFree(s, m)
    tick(s, 60)
    B.act(s, 1, 1, "Left", "Guard", 1)
    B.act(s, 1, 2, "Right", "Right", 1)
    assert(m.guard == 0, "a punch drops the guard")
    print("PASS shield stays up under cannon fire, punches lower it")
end

-- Pin & Execute requires a grapple that actually held.
do
    local s, m, e = arena()
    e.immune = 1e9
    B.act(s, 1, 1, "Solo", "Pin", 1)
    untilFree(s, m)
    assert(m.pinned <= s.t, "pin registered through immunity")
    local combos = s.stats[1].combo
    B.act(s, 1, 1, "Solo", "Right", 1)
    untilFree(s, m)
    assert(s.stats[1].combo == combos, "Pin & Execute triggered without a hold")
    e.immune = 0
    B.act(s, 1, 1, "Solo", "Pin", 1)
    untilFree(s, m)
    assert(m.pinned > s.t and e.stun > s.t)
    B.act(s, 1, 1, "Solo", "Right", 1)
    untilFree(s, m)
    assert(s.stats[1].combo == combos + 1, "held pin should allow Pin & Execute")
    print("PASS Pin & Execute only after a grapple that held")
end

-- Enemy attack helper: force a telegraphed blow that lands this tick.
local function blow(s, e, m, attack)
    e.state = "Wind"
    e.attack = attack or "Rush"
    e.ax, e.az = e.x, e.z
    e.tx, e.tz = m.x, m.z
    e.radius = 23
    e.duration = 1.65
    e.untilAt = s.t + DT * 0.5
    e.ready = s.t
    tick(s, 1)
    e.ready = 1e9
end

-- Parry refunds energy and heat, perfect dodge refunds energy and opens a counter.
do
    local s, m, e = arena()
    m.energy, m.heat = 50, 40
    B.act(s, 1, 1, "Solo", "Guard", 1)
    blow(s, e, m)
    assert(s.stats[1].parry == 1 and m.counter > s.t)
    assert(m.energy > 50 + FT.parryEnergy - 1 and m.heat < 40 - FT.parryCool + 1)
    assert(e.state == "Stun" and e.poise > 0)
    s, m, e = arena()
    m.energy = 80
    m.dx, m.dz = 1, 0
    B.act(s, 1, 1, "Solo", "Dash", 1)
    assert(m.dash > s.t and m.energy == 60)
    local hp = m.hp
    blow(s, e, m)
    assert(m.hp == hp and s.stats[1].dodge == 1 and m.counter > s.t)
    assert(m.energy >= 60 + FT.dodgeEnergy - 0.01)
    B.act(s, 1, 1, "Solo", "Pull", 1)
    untilFree(s, m)
    assert(s.stats[1].combo == 1, "dodge counter should enable Counter Launch")
    print("PASS parry and perfect-dodge rewards, dodge into Counter Launch")
end

-- Unguarded heavy hits shove the chassis and stop new strikes briefly.
do
    local s, m, e = arena()
    local z = m.z
    blow(s, e, m)
    assert(m.hp < m.max and m.reel > s.t and m.z > z + FT.knock * 0.5, "no knockback or hitstun")
    B.act(s, 1, 1, "Solo", "Left", 1)
    assert(not m.pending, "struck chassis attacked during hitstun")
    assert(m.bufKey == "Left", "hitstun press should be buffered")
    tick(s, math.ceil(FT.hitstun / DT) + 1)
    assert(m.pending and m.action == "Left")
    s, m, e = arena()
    B.act(s, 1, 1, "Solo", "Guard", 1)
    tick(s, 15)
    local hp = m.hp
    blow(s, e, m)
    assert(m.hp < hp and m.hp > hp - 37 * 0.2 and m.reel <= s.t, "guarded hit should only chip")
    print("PASS knockback, hitstun with buffered follow-up, guarded chip only")
end

-- Poise: sustained pressure staggers and interrupts a wind-up.
do
    local s, m, e = arena()
    e.state = "Wind"
    e.attack = "Rush"
    e.ax, e.az = e.x, e.z
    e.tx, e.tz = m.x + 200, m.z
    e.radius = 1
    e.duration = 30
    e.untilAt = s.t + 30
    e.ready = s.t
    e.poise = e.poiseMax - 1
    B.act(s, 1, 1, "Solo", "Right", 1)
    untilFree(s, m)
    assert(e.state ~= "Wind" and e.poise == 0, "full poise bar should interrupt the wind-up")
    assert(e.immune > s.t)
    local hp = e.hp
    e.state = "Wind"
    e.attack = "Acid"
    e.kind = 2
    e.stun = 0
    e.poise = e.poiseMax - 1
    B.act(s, 1, 1, "Solo", "Left", 1)
    untilFree(s, m)
    assert(hp - e.hp > FT.sac, "Venomjaw sac should rupture when staggered mid spit")
    print("PASS poise stagger interrupts, Venomjaw sac rupture")
end

-- Dash cancels recovery, never a committed wind-up.
do
    local s, m = arena()
    m.dx, m.dz = 1, 0
    B.act(s, 1, 1, "Solo", "Right", 1)
    while s.t < m.when do
        tick(s, 1)
    end
    tick(s, 1)
    assert(not m.pending and s.t < m.ready)
    B.act(s, 1, 1, "Solo", "Dash", 1)
    assert(m.dash > s.t, "dash should cut recovery")
    s, m = arena()
    m.dx, m.dz = 1, 0
    B.act(s, 1, 1, "Solo", "Right", 1)
    while s.t < m.commit do
        tick(s, 1)
    end
    B.act(s, 1, 1, "Solo", "Dash", 1)
    assert(m.pending and m.dash <= s.t, "dash cancelled a committed wind-up")
    print("PASS dash cancels recovery only")
end

-- Fairness: the same intents through Solo or through the two Dual seats give the same fight.
do
    local script = {
        { 0, "Left" },
        { 22, "Right" },
        { 44, "Left" },
        { 80, "Guard" },
        { 95, "Gun" },
        { 130, "Pin" },
        { 150, "Right" },
        { 190, "Dash" },
        { 210, "Left" },
    }
    local function run(dual)
        local s, m, e = arena(777)
        e.ready = 0.8
        local i = 1
        for n = 0, 900 do
            while script[i] and script[i][1] == n do
                local k = script[i][2]
                local seat = if not dual then "Solo" elseif C.right[k] then "Right" else "Left"
                local id = if dual and seat == "Right" then 2 else 1
                B.act(s, 1, id, seat, k, 1)
                i += 1
            end
            B.step(s, DT)
        end
        local st = if dual then s.stats[1].damage + s.stats[2].damage else s.stats[1].damage
        return e.hp, m.hp, m.heat, m.energy, st
    end
    local a = { run(false) }
    local b = { run(true) }
    for i = 1, #a do
        assert(near(a[i], b[i], 1e-9), "Solo and Dual diverged at field " .. i .. ": " .. a[i] .. " vs " .. b[i])
    end
    assert(B.act(B.new({ { frame = 1, kit = 0 } }, 1, 1), 1, 9, "Left", "Gun", 1) == "Sai ghế")
    print("PASS Solo and Dual produce identical outcomes for identical intents", a[1], a[2])
end

-- Aerial Punisher shakes the ground: nearby reinforcements are hurt, distant ones are not.
do
    local function slam(offset)
        local s, m, e = arena()
        e.air = 10
        s.add = { x = e.x + offset, z = e.z, hp = 200, expires = 1e9, step = 0, yaw = 0, hit = 0, air = 0, stun = 0, kind = 1, state = "Chase" }
        B.act(s, 1, 1, "Solo", "Right", 1)
        untilFree(s, m)
        assert(s.stats[1].combo == 1)
        return s.add.hp
    end
    assert(slam(20) == 200 - FT.shockDamage)
    assert(slam(FT.shockRadius + 30) == 200)
    print("PASS Aerial Punisher shockwave reaches only nearby foes")
end

-- Each specialisation pays for its skill.
do
    local function hit(role)
        local s, m, e = arena()
        if role then
            assert(B.act(s, 1, 1, "Solo", "Skill", role) == C.roles[role])
        end
        e.opened = 0
        B.act(s, 1, 1, "Solo", "Right", role or 1)
        untilFree(s, m)
        local dealt = e.max - e.hp
        e.poise = 0
        local hp = m.hp
        blow(s, e, m)
        return dealt, hp - m.hp, m
    end
    local dealt, taken = hit()
    local d1, t1 = hit(1)
    assert(d1 > dealt and t1 > taken, "Assault trades armour for damage")
    local d2, t2 = hit(2)
    assert(d2 < dealt and t2 < taken, "Defensive trades damage for armour")
    local _, _, m3 = hit(3)
    assert(m3.energy < 100, "Tactical pays energy")
    local _, _, m4 = hit(4)
    assert(m4.skill > 25, "Technical waits longer")
    local s, m = arena()
    m.energy = 5
    assert(B.act(s, 1, 1, "Solo", "Skill", 3) == "Thiếu pin" and m.skill == 0)
    print("PASS every specialisation skill has a cost")
end
