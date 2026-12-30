-- Holds between a mech and a foe: who may be held, how it ends, and that nothing about it can lock a pilot. luau tests/clinch060.luau
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local Impact = require("../src/shared/Impact")
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), Impact, require("../src/shared/Blocks"))
local I = Impact(C)
local T, DT = C.tune.body, 1 / 30
local function match(kind, attack, frame)
    local s = B.new({ { frame = frame or 1, kit = 0 }, { frame = 1, kit = 0 } }, 2, 5)
    B.register(s, 1) B.register(s, 2)
    s.nextCrisis, s.serial = 1e9, 2
    local m, e = s.mechs[1], s.enemy
    e.kind, e.hp, e.max, e.ready, e.evadeAt = kind, 1e6, 1e6, 1e9, 1e9
    s.mechs[2].x, s.mechs[2].z = 130, 140
    m.x, m.z = 0, 0
    e.x, e.z = 14, -14
    e.attack, e.state, e.untilAt, e.tx, e.tz, e.radius = attack, "Wind", s.t + 0.05, m.x, m.z, C.attacks[attack].radius
    return s, m, e
end
local function run(s, seconds, each)
    for _ = 1, math.floor(seconds / DT + 0.5) do
        s.enemy.ready = 1e9
        if each then each() end
        B.step(s, DT)
    end
end
local function hold(e) return I.readHold(e.grip) end

local n = 0
for _, row in { { 1, "Gore", "Clamp" }, { 2, "Lash", "TailWrap" }, { 2, "Gore", "BiteArm" }, { 3, "Slam", "BiteArm" }, { 3, "Tail", "TailWrap" } } do
    -- nobody answers: the rest of the blow is paid at the end, all together exactly what the blow was worth before there were holds
    local s, m, e = match(row[1], row[2])
    local plain, pm = match(row[1], row[2])
    pm.freeTill = 1e9
    run(plain, 0.2)
    local whole = pm.max - pm.hp
    run(s, 0.2)
    local h = hold(e)
    assert(h and h.state == "HOLD" and h.kind == row[3] and h.i == 1, `{row[2]}: {e.grip}`)
    assert(e.state == "Hold" and m.max - m.hp < whole * 0.62, "the first part is smaller than the blow")
    local x, z = m.x, m.z
    m.dx, m.dz = 1, 1
    run(s, 1)
    local gap = math.sqrt((m.x - e.x) ^ 2 + (m.z - e.z) ^ 2)
    assert(math.abs(gap - T.holdGap[row[3]][row[1]]) < 0.6, `body against body: {gap}`)
    run(s, 1.2)
    h = hold(e)
    assert(h.state == "THROWN" and s.grip == nil, h.state)
    assert(math.abs((m.max - m.hp) - whole) < whole * 0.06 + 0.5, `held {m.max - m.hp}, struck {whole}`)
    local b = I.read(m.blow)
    assert(b.kind == row[3] and (b.kind ~= "BiteArm" or b.part == (if h.side == "L" then "LeftForearm" else "RightForearm")), m.blow)
    assert(m.reel <= s.t + 1.2 or I.down(m) or m.stand == "KNEEL")
    -- and not again for a while, whatever hits
    local before = s.holds
    m.stand, m.sway, m.hp = "STABLE", 0, m.max
    for _ = 1, 12 do
        e.attack, e.state, e.untilAt, e.tx, e.tz, e.x, e.z, m.hp, m.stand, m.steady, e.stun = row[2], "Wind", s.t, m.x, m.z, m.x + 10, m.z, m.max, "STABLE", 1e9, 0
        run(s, 1)
    end
    assert(s.holds == before, "held again too soon")
    n += 1
end
print("PASS", n, "holds: paid in two parts, together no more than the blow alone, 17 s of rest")

-- both arms in turn
do
    local s, m, e = match(1, "Gore")
    run(s, 0.4)
    assert(hold(e).state == "HOLD")
    local pulls, k = 0, "Left"
    run(s, 1.2, function()
        if s.grip and s.t >= (s.grip.lastAt or 0) + 0.12 then
            B.act(s, 1, 1, "Solo", k, 1) pulls += 1
            k = if k == "Left" then "Right" else "Left"
        end
    end)
    assert(hold(e).state == "BROKEN" and s.freed == 1 and pulls <= 5, e.grip)
    assert(m.reel <= s.t and e.state ~= "Hold")
    -- the same hand alone gets there too, only slower
    local s2, _, e2 = match(1, "Gore")
    run(s2, 1.5, function() B.act(s2, 1, 1, "Solo", "Left", 1) end)
    assert(hold(e2).state == "BROKEN", e2.grip)
    -- two pilots, each with one arm
    local s3, _, e3 = match(1, "Gore")
    local who = 0
    run(s3, 1.4, function() who += 1 if who % 5 == 0 then B.act(s3, 1, if who % 10 == 0 then 1 else 2, if who % 10 == 0 then "Left" else "Right", if who % 10 == 0 then "Left" else "Right", 1) end end)
    assert(hold(e3).state == "BROKEN", e3.grip)
    print("PASS torn open: left and right in turn, one hand alone, two pilots")
end
-- the guard: right moment, too early, too late, and only one try
do
    for _, row in { { 0.55, "REVERSED" }, { 0.3, "THROWN" }, { 1.3, "THROWN" } } do
        local s, m, e = match(2, "Gore")
        local at
        run(s, 2.6, function()
            if s.grip and not at then at = s.grip.at end
            if at and s.grip and s.t >= at + row[1] then B.act(s, 1, 1, "Solo", "Guard", 1) end
        end)
        assert(hold(e).state == row[2], `{row[1]}: {e.grip}`)
        if row[2] == "REVERSED" then assert((m.x - e.x) ^ 2 + (m.z - e.z) ^ 2 < 24 ^ 2)
            assert(e.stun > 0 and m.counter > 0) end
    end
    print("PASS turned round by a guard at the right moment only")
end
-- the cannon against the body
do
    local s, m, e = match(2, "Lash")
    run(s, 0.4)
    m.energy = 100
    local hp = e.hp
    assert(B.act(s, 1, 1, "Solo", "Gun", 1) == "")
    run(s, 0.4)
    assert(hold(e).state == "SHOT" and e.hp < hp - 50, e.grip)
    s, m, e = match(1, "Gore")
    run(s, 0.4)
    assert(B.act(s, 1, 1, "Solo", "Gun", 1) ~= "" and s.grip, "both shoulders are held: no cannon")
    assert(B.act(s, 1, 1, "Solo", "Dash", 1) ~= "" or s.grip)
    print("PASS cannon against the body, when its arm is free")
end
-- an ally, a stagger, the end of either one
do
    local s, m, e = match(1, "Gore")
    s.mechs[2].x, s.mechs[2].z = e.x + 15, e.z
    run(s, 1.8, function() if s.t > 0.3 then B.act(s, 2, 2, "Solo", "Left", 1) B.act(s, 2, 2, "Solo", "Right", 1) end end)
    assert(hold(e).pulls > 0, "the ally counts: " .. e.grip)
    s, m, e = match(1, "Gore") run(s, 0.4)
    B.stun(e, s.t, 1, true) run(s, 0.1)
    assert(hold(e).state == "CUT" and not s.grip)
    s, m, e = match(1, "Gore") run(s, 0.4) m.hp = 0 run(s, 0.1)
    assert(hold(e).state == "CUT" and not s.grip)
    s, m, e = match(1, "Gore") run(s, 0.4) e.hp = 0 run(s, 0.1)
    assert(not s.grip)
    print("PASS an ally helps; a stagger, a wreck or a dead foe ends it")
end
-- who is never held: a guard, a dash, somebody on the ground, the first foe, the practice room; one arm is never bitten
do
    local function try(change, kind, attack)
        local s, m, e = match(kind or 1, attack or "Gore")
        change(s, m, e)
        run(s, 0.3)
        return hold(e), s, m, e
    end
    assert(not try(function(s, m) m.guard = s.t + 2 end))
    assert(not try(function(s, m) m.dash = s.t + 2 end))
    assert(not try(function(_, m) m.stand, m.standBy = "GROUNDED", 9 end))
    assert(not try(function(s) s.serial = 1 end))
    assert(not try(function(s) s.mode = 9 end))
    local h = try(function(_, m) m.lost = "ArmL" end, 2, "Gore")
    assert(h.kind == "Clamp" and h.need == T.holdPulls + 1)
    assert(not try(function(_, _, e) e.lost = "Tail" end, 3, "Tail"))
    print("PASS nobody is held behind a guard, in a dash, on the ground or in training")
end
-- the pilot's own hold: named by what is there; F again throws it down, into a pylon when one stands near
do
    local s, m, e = match(1, "Gore")
    e.untilAt, e.x, e.z = s.t + 1.1, 0, -20
    m.freeTill = 1e9
    B.act(s, 1, 1, "Solo", "Pin", 1)
    run(s, 0.4)
    assert(string.find(m.catch, "CatchClaw") and e.stun > s.t, m.catch)
    run(s, 0.1, function() B.act(s, 1, 1, "Solo", "Pull", 1) end)
    run(s, T.throwWind)
    assert(string.find(m.catch, "Throw") and e.fell > 0 and e.stun > s.t, m.catch)
    s, m, e = match(2, "Lash")
    e.state, m.x, m.z, e.x, e.z = "Chase", 44, -50, 44, -70
    m.freeTill = 1e9
    B.act(s, 1, 1, "Solo", "Pin", 1) run(s, 0.42)
    assert(string.find(m.catch, "JawLock"), m.catch)
    B.act(s, 1, 1, "Solo", "Pull", 1) run(s, T.throwWind + 0.2)
    assert(not s.pins[2], `thrown into the pylon at 62,-55: {e.x} {e.z}`)
    print("PASS catches and throws, the pylon breaks on the foe")
end
do
    local want = { { { lost = "ArmL" }, {}, "OneArm" }, { {}, { air = true }, "Aerial" }, { {}, { wall = true }, "Wall" }, { {}, { ground = true }, "Ground" }, { {}, { wet = true }, "Ocean" }, { { sync = 90 }, { two = true }, "DualPilot" }, { { sync = 10 }, { two = true }, "Plasma" }, { { frame = 2 }, {}, "Blade" }, { { frame = 3 }, {}, "Heavy" }, { { frame = 4 }, {}, "Rocket" } }
    for _, w in want do
        local m = { lost = "", sync = 0, frame = 1 }
        for k, v in w[1] do m[k] = v end
        assert(I.finisher(m, w[2]) == w[3], w[3])
    end
    print("PASS ten finishers, each only where it can be done")
end
-- at the edge of the bay: nobody is pushed out of it and the two still end at the right distance
do
    local s, m, e = match(2, "Gore")
    m.x, m.z, e.x, e.z, e.tx, e.tz = 128, 138, 137, 146, 128, 138
    run(s, 1.4)
    local gap = math.sqrt((m.x - e.x) ^ 2 + (m.z - e.z) ^ 2)
    assert(s.grip and math.abs(gap - T.holdGap.BiteArm[2]) < 1 and m.x <= 138 and m.z <= 147, tostring(gap))
    print("PASS a hold in the corner of the bay")
end
