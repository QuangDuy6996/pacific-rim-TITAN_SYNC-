-- Signature weapons: Striker twin blades and Bastion missile shield. Pure simulation.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local DT = 1 / 30
local function arena(frame, gap)
    local s = B.new({ { frame = frame, kit = 0 } }, 1, 444)
    B.register(s, 1)
    local m, e = s.mechs[1], s.enemy
    m.cover = true
    e.x, e.z = m.x, m.z - (gap or 26)
    e.ready, e.evadeAt = 1e9, 1e9
    e.immune = 1e9
    -- Hold the foe in place so only the weapon is measured.
    e.stun = 1e9
    return s, m, e
end
local function tick(s, n)
    for _ = 1, n do
        B.step(s, DT)
    end
end
local function act(s, k)
    return B.act(s, 1, 1, "Solo", k, 1)
end

-- Blades: two cuts, second one glances off intact armour.
do
    local function punch(frame, bare)
        local s, m, e = arena(frame)
        if bare then
            e.plates = { 0, 0, 0 }
        end
        local hp = e.hp
        act(s, "Left")
        while m.pending do
            tick(s, 1)
        end
        local first = hp - e.hp
        tick(s, 6)
        return first, hp - e.hp - first
    end
    local a, b = punch(2, true)
    local c, d = punch(2, false)
    local fist, none = punch(1, true)
    assert(b > 0 and none == 0, "only blades cut twice")
    assert(d > 0 and d < b * 0.5, "armour should turn the second cut")
    assert((a + b) / fist > (c + d) / select(1, punch(1, false)), "blades should prefer broken armour")
    print("PASS twin blades cut twice and favour broken armour")
end
do
    local s, m, e = arena(2)
    e.plates = { 0, 0, 0 }
    act(s, "Left")
    while m.pending do
        tick(s, 1)
    end
    local hp = e.hp
    act(s, "Guard")
    tick(s, 8)
    assert(m.guard > s.t and e.hp == hp, "raising the guard should give up the second cut")
    -- A cut never carries over to the next foe.
    s, m, e = arena(2)
    act(s, "Left")
    while m.pending do
        tick(s, 1)
    end
    s.serial += 1
    hp = e.hp
    tick(s, 8)
    assert(e.hp == hp and m.echo == nil)
    print("PASS second cut is cancelled by guard and by a new foe")
end

-- Missiles: late arrival, aim fixed at launch, loaded by heavy blocks.
do
    local s, m, e = arena(3, 90)
    local hp = e.hp
    act(s, "Gun")
    while m.pending do
        tick(s, 1)
    end
    assert(#s.shots == 1 and e.hp == hp, "missiles must not land instantly")
    tick(s, 20)
    assert(#s.shots == 0 and e.hp < hp)
    local single = hp - e.hp
    s, m, e = arena(3, 90)
    act(s, "Gun")
    while m.pending do
        tick(s, 1)
    end
    e.x += 40
    hp = e.hp
    tick(s, 20)
    assert(e.hp == hp and #s.shots == 0, "a foe that left the blast must not be hit")
    s, m, e = arena(3, 90)
    for want = 1, 4 do
        m.guard, m.parry, m.defender = s.t + 1, 0, 1
        assert(B.hurt(s, m, 30, true) == "block")
        assert(m.load == math.min(want, C.arms[3].load))
    end
    m.guard = 0
    e.x, e.z = m.x, m.z - 90
    hp = e.hp
    act(s, "Gun")
    while m.pending do
        tick(s, 1)
    end
    assert(m.load == 0 and s.shots[1].n == 4)
    tick(s, 20)
    assert(hp - e.hp > single * 1.7 and hp - e.hp < single * 2.6, "full load should be strong, not absurd")
    -- Chip damage does not load anything.
    m.guard = s.t + 1
    B.hurt(s, m, 2, true)
    assert(m.load == 0)
    print("PASS missiles fly, can be dodged and are loaded by heavy blocks")
end
do
    -- Shield Break judged when the missile leaves, so its flight does not eat the 1.2 s window.
    local s, m, e = arena(3, 90)
    m.shove = s.t + 0.3
    act(s, "Gun")
    tick(s, 25)
    assert(s.stats[1].combo == 1 and e.opened > s.t, "shield break lost in flight")
    -- Reinforcement is hit while it lives; a dead one swallows the shot safely.
    s, m = arena(3, 90)
    s.add = { x = m.x + 30, z = m.z, hp = 90, expires = 1e9, step = 0, yaw = 0, hit = 0 }
    act(s, "Gun")
    tick(s, 20)
    assert(s.add.hp == 38)
    act(s, "Gun")
    while #s.shots == 0 do
        tick(s, 1)
    end
    s.add = nil
    tick(s, 20)
    assert(#s.shots == 0)
    print("PASS missiles keep Shield Break and handle reinforcements")
end
