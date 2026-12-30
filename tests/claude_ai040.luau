-- Foe focus, charges into pylons, reactions to one-note play, and boss phase edges.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local DT = 1 / 30
local function match(n, seed, mode)
    local specs = {}
    for _ = 1, n or 1 do
        table.insert(specs, { frame = 1, kit = 0 })
    end
    local s = B.new(specs, mode or 2, seed or 17)
    for i = 1, #specs do
        B.register(s, i)
        s.mechs[i].cover = true
    end
    s.nextCrisis, s.serial = 1e9, 2
    return s, s.mechs[1], s.enemy
end
local function run(s, seconds)
    for _ = 1, math.ceil(seconds / DT - 1e-6) do
        B.step(s, DT)
    end
end
local function become(s, kind)
    local e = s.enemy
    e.kind, e.poiseMax, e.hp, e.max = kind, C.foes[kind].poise, 1e7, 1e7
    return e
end

-- Who gets hit when four pilots stand around a foe. active: which of them attack.
local function focus(kind, active)
    local hits, streak, worst, last = { 0, 0, 0, 0 }, 0, 0, 0
    for seed = 1, 4 do
        local s = match(4, seed * 17)
        local e = become(s, kind)
        local turn = e.turn
        for i = 1, 90 / DT do
            s.core = 100
            for j, m in s.mechs do
                m.hp, m.heat = m.max, 0
                local a = j * math.pi / 2 + 0.4
                m.x, m.z = math.clamp(e.x + math.cos(a) * 26, -130, 130), math.clamp(e.z + math.sin(a) * 26, -140, 130)
                if i % 30 == j and active[j] then
                    B.act(s, j, j, "Solo", "Right", 1)
                end
            end
            B.step(s, DT)
            if e.turn ~= turn then
                turn = e.turn
                hits[e.target] += 1
                streak = if e.target == last then streak + 1 else 1
                last = e.target
                worst = math.max(worst, streak)
            end
        end
    end
    return hits, worst
end
do
    for kind = 1, 3 do
        local even, worst = focus(kind, { true, true, true, true })
        local n = even[1] + even[2] + even[3] + even[4]
        print("     quai " .. kind .. " bon may danh deu: " .. table.concat(even, "/") .. "  lien tiep nhieu nhat " .. worst)
        assert(math.max(table.unpack(even)) <= n * 0.5 and math.min(table.unpack(even)) >= n * 0.1, "one pilot takes everything")
        local tank = focus(kind, { true, false, false, false })
        n = tank[1] + tank[2] + tank[3] + tank[4]
        print("     quai " .. kind .. " mot may danh:     " .. table.concat(tank, "/"))
        assert(tank[1] >= n * 0.5, "an aggressive pilot should still draw the foe")
    end
    -- Alone there is nobody to switch to.
    local s, m, e = match(1)
    e.tired[1] = 9
    run(s, 0.1)
    assert(e.target == 1)
    print("PASS attention rotates among equals and still follows the aggressor")
end
do
    -- A charge that misses and ends at a pylon breaks it and stuns the foe, once.
    local function charge(kind, dodge, px)
        local s, m, e = match(1)
        s.pins = { false, false, false, true }
        e.kind = kind
        e.x, e.z, m.x, m.z = 62, 0, 62, 60
        e.state, e.attack, e.untilAt, e.duration = "Wind", "Rush", s.t + 0.3, 1.65
        e.ax, e.az, e.tx, e.tz, e.radius = 62, 0, 62, 60, 23
        if px then
            e.x, e.ax, e.tx, m.x = px, px, px, px
        end
        if dodge then
            m.x -= 40
        end
        local hp = e.hp
        run(s, 0.4)
        return s, e, hp - e.hp
    end
    local s, e, lost = charge(1, true)
    assert(not s.pins[4] and lost == 75 and e.stun > s.t + 1, "charge ignored the pylon")
    run(s, 0.5)
    assert(e.hp > 0)
    -- A pylon already broken gives nothing the second time.
    s.pins, e.stun, e.immune, e.skidUntil = { false, false, false, false }, 0, 0, 0
    e.x, e.z, e.ax, e.az = 62, 0, 62, 0
    e.state, e.attack, e.untilAt, e.tx, e.tz = "Wind", "Rush", s.t + 0.3, 62, 60
    local left = e.hp
    run(s, 0.4)
    assert(e.hp == left and e.skidUntil > s.t, "broken pylon paid again")
    s, e, lost = charge(1, false)
    assert(s.pins[4] and lost == 0, "a charge that connects stops at the pilot")
    s, e, lost = charge(1, true, 0)
    assert(s.pins[4] and lost == 0 and e.skidUntil > s.t, "no pylon near the path")
    s, e, lost = charge(3, true)
    assert(s.pins[4] and lost == 0, "only Razorback slides")
    -- It never finishes a foe by itself, so the last blow belongs to a pilot.
    local x, y, w = match(1)
    w.hp = 20
    w.x, w.z, y.x, y.z = 62, 0, 0, 60
    w.state, w.attack, w.untilAt, w.ax, w.az, w.tx, w.tz, w.radius = "Wind", "Rush", x.t, 62, 0, 62, 60, 23
    run(x, 0.1)
    assert(w.hp == 1 and x.stats[1].damage == 0)
    print("PASS a baited Razorback breaks a pylon on itself")
end
do
    -- One-note pilots are answered: endless guard, endless distance.
    local s, m = match(1)
    local e = become(s, 2)
    local shocks, turn, inside = 0, e.turn, 0
    for i = 1, 90 / DT do
        m.hp, s.core = m.max, 100
        m.x, m.z = e.x, math.min(130, e.z + 24)
        B.act(s, 1, 1, "Solo", "Guard", 1)
        B.step(s, DT)
        if e.turn ~= turn then
            turn = e.turn
            shocks += if e.attack == "Shock" then 1 else 0
        end
    end
    assert(shocks >= 4, "guard is never broken: " .. shocks)
    for kind = 1, 3 do
        s, m = match(1)
        e = become(s, kind)
        turn = e.turn
        local n = 0
        for i = 1, 60 / DT do
            m.hp, s.core = m.max, 100
            local a = i * DT * 0.25
            m.x, m.z = math.cos(a) * 120, math.sin(a) * 120
            B.step(s, DT)
            if e.turn ~= turn then
                turn = e.turn
                n += 1
            end
        end
        assert(n >= 6, "foe " .. kind .. " gives up on a runner: " .. n)
    end
    print("PASS endless guarding draws Shock, running away draws charges")
end

-- ------------------------------------------------------------ boss phases
local function boss(n)
    local s, m = match(n, 5, 7)
    s.wave, s.remaining, s.enemy.hp = 4, 1, 0
    run(s, 3.7)
    assert(s.enemy.kind == 3)
    return s, m, s.enemy
end
do
    local s, m, e = boss()
    e.ready = 1e9
    -- Two lines at once: one roar, last phase, armour broken before stays scarred.
    e.plates = { 0, 50, 0 }
    e.hp = e.max * 0.3
    run(s, DT)
    assert(e.phase == 3 and e.state == "Recover")
    local full, scar = C.boss.plates[3], C.boss.scar
    assert(e.plates[1] == math.floor(full[1] * scar) and e.plates[2] == full[2] and e.plates[3] == math.floor(full[3] * scar), table.concat(e.plates, ","))
    local plates = table.clone(e.plates)
    for _ = 1, 200 do
        B.step(s, DT)
        assert(e.phase == 3 and e.plates[1] == plates[1], "phase fired again")
    end
    -- Stunned, diving or winding up as the line is crossed: the roar replaces it cleanly.
    for _, st in { "Stun", "Dive", "Wind", "Crush" } do
        s, m, e = boss()
        m.x, m.z = -130, 130
        if st == "Stun" then
            B.stun(e, s.t, 5, true)
        else
            e.state, e.attack = if st == "Crush" then "Wind" else st, if st == "Dive" then "Dive" elseif st == "Crush" then "Crush" else "Slam"
            e.untilAt, e.tx, e.tz, e.radius = s.t + 1, m.x, m.z, 30
        end
        e.hp = e.max * 0.69
        local hp = m.hp
        run(s, 1.2)
        assert(e.phase == 2 and e.stun <= s.t and m.hp == hp and not e.exposed, st .. " survived the roar")
        local turn = e.turn
        run(s, 14)
        assert(e.turn > turn, "boss frozen after " .. st)
    end
    -- Diving boss cannot be struck by arms, killed on a line it dies once.
    s, m, e = boss()
    e.state, e.attack, e.untilAt, e.tx, e.tz, e.radius = "Dive", "Dive", s.t + 2, 130, 130, 1
    m.x, m.z = e.x, e.z + 20
    local hp = e.hp
    B.act(s, 1, 1, "Solo", "Right", 1)
    run(s, 0.6)
    assert(e.hp == hp and e.state == "Dive")
    s, m, e = boss()
    s.breaks, e.ready = 3, 1e9
    e.hp, e.max, e.plates = 36, 100, { 0, 0, 0 }
    e.phase = 2
    m.x, m.z = e.x, e.z + 20
    B.act(s, 1, 1, "Solo", "Right", 1)
    run(s, 0.6)
    assert(s.status == "Win" and e.phase == 2 and s.score > 0)
    local score, bonus = s.score, s.bonus
    run(s, 5)
    assert(s.score == score and s.bonus == bonus)
    -- Last pilot and boss fall together: the job was done.
    s, m, e = boss()
    s.breaks, e.hp = 3, 0
    m.hp = 0
    run(s, 0.1)
    assert(s.status == "Win")
    -- Time runs out first: a loss with a reason.
    s, m, e = boss()
    s.t = C.tune.limit
    run(s, 0.1)
    assert(s.status == "Loss" and #s.tip > 0)
    print("PASS boss phases: double line, stun, dive, crush, death on the line, shared death, timeout")
end
