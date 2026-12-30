-- One case per defect found in the Alpha 0.4.0 audit. Each failed before its fix.
-- Every case runs even if an earlier one fails, so one run lists all that is broken.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local DT = 1 / 30
local bad = 0
local function case(name, fn)
    local ok, err = pcall(fn)
    if not ok then
        bad += 1
    end
    print((if ok then "PASS " else "FAIL ") .. name .. (if ok then "" else "  <- " .. tostring(err)))
end
local function match(mode, frame, mechs)
    local specs = {}
    for _ = 1, mechs or 1 do
        table.insert(specs, { frame = frame or 1, kit = 0 })
    end
    local s = B.new(specs, mode or 2, 11)
    for id = 1, 4 do
        B.register(s, id)
    end
    s.nextCrisis = 1e9
    for _, m in s.mechs do
        m.cover = true
    end
    return s, s.mechs[1], s.enemy
end
local function run(s, seconds, each)
    for _ = 1, math.ceil(seconds / DT - 1e-6) do
        B.step(s, DT)
        if each then
            each()
        end
    end
end
local function quiet(e)
    e.ready, e.evadeAt = 1e9, 1e9
end
local function beside(m, e, gap)
    m.x, m.z = e.x, e.z + gap
end
local function solo(s, k)
    return B.act(s, 1, 1, "Solo", k, 1)
end
local function boss(mode, frame, mechs)
    local s, m = match(mode or 1, frame, mechs)
    s.wave, s.remaining, s.enemy.hp = 4, 1, 0
    if s.convoy then
        s.convoy.state = "Idle"
    end
    run(s, 3.6)
    run(s, 0.1)
    assert(s.wave == 5 and s.enemy.kind == 3, "no boss")
    return s, m, s.enemy
end

-- ------------------------------------------------------------ strikes and recovery
for _, why in { "pin", "nhiet", "chan" } do
    case("refused dash keeps the recovery of a landed strike (" .. why .. ")", function()
        local s, m, e = match()
        quiet(e)
        beside(m, e, 20)
        solo(s, "Right")
        run(s, 0.5)
        assert(not m.pending and m.ready > s.t + 0.3)
        if why == "pin" then
            m.energy, m.nextEnergy = 5, 1e9
        elseif why == "nhiet" then
            m.mode, m.heat = "Hot", 99
        else
            m.leg = 10
        end
        local ready = m.ready
        solo(s, "Dash")
        assert(m.ready == ready, "recovery skipped for free")
    end)
end
case("refused dash does not throw away a wind-up", function()
    local s, m, e = match()
    quiet(e)
    beside(m, e, 20)
    m.energy, m.nextEnergy = 5, 1e9
    solo(s, "Right")
    solo(s, "Dash")
    assert(m.pending, "punch lost, no dash given")
end)
case("no Reactor Burst during hitstun", function()
    local s, m, e = match()
    quiet(e)
    beside(m, e, 20)
    e.opened, m.reel = s.t + 9, s.t + 0.3
    solo(s, "Burst")
    assert(not m.pending and m.energy == 100, "struck while disabled")
end)
case("second cut dies with the pilot, not after the rescue", function()
    local s, m, e = match(2, 2, 2)
    quiet(e)
    beside(m, e, 20)
    s.mechs[2].x, s.mechs[2].z = m.x + 10, m.z + 10
    solo(s, "Right")
    run(s, 0.5)
    assert(m.echo, "no second cut queued")
    m.hp = 0.1
    B.hurt(s, m, 50, false)
    assert(m.hp == 0)
    run(s, 2)
    local hp = e.hp
    B.act(s, 2, 2, "Solo", "Repair", 1)
    assert(m.hp > 0, "rescue failed")
    run(s, 0.2)
    assert(e.hp == hp, "ghost cut " .. hp - e.hp)
end)

-- ------------------------------------------------------------ weight and position
case("shoves during a charge wind-up are not undone", function()
    local s, m, e = match()
    s.serial = 2
    quiet(e)
    beside(m, e, 20)
    e.state, e.attack, e.untilAt, e.duration = "Wind", "Rush", s.t + 3, 3
    e.ax, e.az, e.tx, e.tz, e.radius = e.x, e.z, m.x, m.z, 23
    m.x, m.z = e.x - 14, e.z + 14
    local x, z = e.x, e.z
    solo(s, "Right")
    run(s, 0.5)
    local side, back = e.x - x, z - e.z
    assert(side > 1 and back > 1, "foe snapped back, moved " .. side .. " " .. back)
    run(s, 1)
    assert(math.abs(e.x - x - side) < 1e-6 and math.abs(z - e.z - back) < 1e-6, "shove undone later")
end)
case("point-blank Pull never pushes away", function()
    local s, m, e = match()
    quiet(e)
    beside(m, e, 16.5)
    local z = e.z
    solo(s, "Pull")
    run(s, 0.5)
    assert(e.z >= z - 1e-6, "pushed " .. z - e.z)
end)

-- ------------------------------------------------------------ open core
case("no action shortens an open core", function()
    local s, m, e = boss()
    quiet(e)
    s.rail = true
    B.rail(s)
    local open = e.opened
    B.act(s, 1, 1, "Solo", "Skill", 3)
    assert(e.opened >= open, "Tactical cut it to " .. e.opened - s.t)
    beside(m, e, 30)
    m.shove = s.t + 9
    solo(s, "Gun")
    run(s, 0.4)
    assert(e.opened >= open, "Shield Break cut it to " .. e.opened - s.t)
    e.phase = 3
    e.state, e.attack, e.untilAt, e.tx, e.tz, e.radius = "Wind", "Slam", s.t, e.x, e.z, 1
    run(s, 0.1)
    assert(e.opened >= open, "phase three cut it to " .. e.opened - s.t)
end)
case("Pin & Execute needs the boss to still be held after a phase change", function()
    local s, m, e = boss()
    quiet(e)
    beside(m, e, 20)
    e.immune = 0
    e.hp = e.max * 0.7 + 10
    solo(s, "Pin")
    run(s, 0.3)
    assert(e.phase == 2 and e.stun <= s.t, "setup")
    m.ready = 0
    solo(s, "Right")
    run(s, 0.46)
    assert(e.plates[m.target] > 0, "fresh plate executed at once")
end)

-- ------------------------------------------------------------ team
case("a lost wreck does not block repairs", function()
    local s, m, e = match(2, 1, 2)
    quiet(e)
    local w = s.mechs[2]
    w.x, w.z, w.hp, w.revive = m.x + 5, m.z, 0, s.t - 1
    m.hp = 100
    solo(s, "Repair")
    assert(m.hp > 100 and w.hp == 0, "repair refused beside a wreck")
end)
case("a missile that lands as its pilot falls still wins", function()
    local s, m, e = boss(1, 3)
    quiet(e)
    beside(m, e, 60)
    e.hp = 5
    solo(s, "Gun")
    run(s, 0.25)
    assert(#s.shots == 1, "no missile in flight")
    m.hp = 0
    run(s, 1)
    assert(e.hp == 0 and s.status == "Win", s.status .. " with boss at " .. e.hp)
end)
case("a delayed dodge still makes the charge skid", function()
    local s, m, e = match()
    s.serial = 2
    m.lagLeft, m.lagRight = 0.12, 0.12
    m.x, m.z, e.x, e.z = 0, 0, 0, -40
    e.state, e.attack, e.untilAt, e.duration = "Wind", "Rush", s.t + 0.05, 1.65
    e.ax, e.az, e.tx, e.tz, e.radius = e.x, e.z, 0, 0, 23
    run(s, 0.1)
    assert(m.late, "blow was not held")
    solo(s, "Dash")
    run(s, 0.1)
    assert(m.dodgeAt > 0 and e.skidUntil > s.t, "laggy pilot loses the opening")
end)
case("a seat handover drops the leaver's queued press, keeps the partner's", function()
    local s, m, e = match()
    quiet(e)
    beside(m, e, 20)
    for _, leaver in { 1, 2 } do
        m.bufGuard, m.bufGuardBy = s.t + 0.2, 1
        m.bufKey, m.bufBy, m.bufUntil = "Left", 1, s.t + 1
        B.detach(s, 1, leaver)
        assert((m.bufKey == "") == (leaver == 1) and (m.bufGuard == 0) == (leaver == 1), "leaver " .. leaver)
    end
end)
case("core never reads below zero", function()
    local s = match()
    s.core, s.crisis = 5, s.t + 0.01
    s.mechs[1].x = -100
    run(s, 0.1)
    assert(s.status == "Loss" and s.core == 0, tostring(s.core))
end)
assert(bad == 0, bad .. " regression(s)")
