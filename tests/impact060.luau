-- Contact and balance: what every client is told about a blow, and when a body loses its feet. luau tests/impact060.luau
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local Impact = require("../src/shared/Impact")
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), Impact)
local I = Impact(C)
local T, DT = C.tune.body, 1 / 30
local function near(a, b, e) return math.abs(a - b) <= (e or 0.06) end
local function match(frame, kind)
    local s = B.new({ { frame = frame or 1, kit = 0 }, { frame = 1, kit = 0 } }, 2, 5)
    B.register(s, 1) B.register(s, 2)
    s.nextCrisis, s.serial = 1e9, 2
    local m, e = s.mechs[1], s.enemy
    e.kind, e.hp, e.max, e.ready, e.evadeAt = kind or 1, 1e6, 1e6, 1e9, 1e9
    s.mechs[2].x, s.mechs[2].z = 130, 140
    return s, m, e
end
local function run(s, seconds, each)
    for _ = 1, math.floor(seconds / DT + 0.5) do
        s.enemy.ready = 1e9
        if each then each() end
        B.step(s, DT)
    end
end

-- Every attack from eight sides on every group of parts: the line survives the wire, the point lies on the side the foe stands on, the push goes the way the blow went.
do
    local n, parts, weapons = 0, {}, {}
    for name in I.attacks do
        for side = 0, 7 do
            for turn = 0, 2 do
                for _, frame in { 1, 3 } do
                    local s, m, e = match(frame, if name == "Crush" or name == "Slam" or name == "Tail" or name == "Dive" then 3 elseif name == "Acid" or name == "Lash" then 2 else 1)
                    local a = side * math.pi / 4
                    m.x, m.z, m.yaw = 10, 20, 0.7
                    e.x, e.z = m.x + math.sin(m.yaw + a) * 22, m.z - math.cos(m.yaw + a) * 22 -- side 0 ahead, 2 to the right, 4 behind
                    e.attack, e.turn, s.blows = name, turn, n % 17
                    local hp = m.hp
                    B.hurt(s, m, 20, true)
                    local b = I.read(m.blow)
                    assert(b, name .. " tells nothing")
                    assert(m.hp < hp and b.by == 0 and b.to == 1 and b.kind == name and b.result == "hit")
                    local ahead, right = math.cos(a), math.sin(a)
                    if math.abs(ahead) > 0.5 then assert(b.lz * ahead > 0, `{name} {side}: the wound is on the wrong side`) end
                    if math.abs(right) > 0.9 then assert(b.lx * right > 0, `{name} {side}: left and right are mixed up`) end
                    if I.attacks[name].way ~= "side" then assert(b.px * -right + b.pz * -ahead > 0.3, `{name} {side}: pushed towards the foe`) end
                    if I.attacks[name].way == "down" then assert(b.py < -0.5) elseif I.attacks[name].way == "up" then assert(b.py > 0.3) end
                    -- the same point, told in the arena and on the body
                    local lx, lz = I.turn(b.x - m.x, b.z - m.z, m.yaw)
                    assert(math.abs(lx - b.lx) < 9.1 and math.abs(lz - b.lz) < 9.1) -- push() moved the mech after the contact was written
                    assert(b.y > 0 and b.y < I.tall and near(b.y, b.ly))
                    if side == 4 and turn == 2 then assert(b.part == "Back" or b.part == "Head", b.part) end
                    parts[b.part], weapons[b.weapon] = true, true
                    n += 1
                end
            end
        end
    end
    local count = 0
    for _ in parts do count += 1 end
    assert(count >= 12, "too few parts are ever met: " .. count)
    print("PASS " .. n .. " contacts by attack, side, part and frame, " .. count .. " parts met")
end
do -- the wire: broken lines are refused, never guessed
    for _, bad in { "", "1;2", "x;0;1;Rush;Horn;Chest;LIGHT;STABLE;WHOLE;hit;1;1;1;1;1;1;1;1;1;1;1", string.rep("1;", 40) } do assert(I.read(bad) == nil) end
    assert(I.read(nil) == nil and I.read(5 :: any) == nil)
    print("PASS a broken line of text is refused")
end
do -- pilots' blows on every species, from all sides, to every aim
    for kind = 1, 3 do
        for _, k in { "Left", "Right", "Gun", "Pull", "Pin", "Burst" } do
            for target = 1, 3 do
                for side = 0, 3 do
                    local s, m, e = match(1, kind)
                    e.yaw = 1.1
                    local a = e.yaw + side * math.pi / 2
                    m.x, m.z, m.target = e.x + math.sin(a) * 20, e.z - math.cos(a) * 20, target
                    m.by, m.action = 1, k
                    m.pending, m.when = true, 0
                    m.defender = 1
                    B.step(s, DT)
                    local b = I.read(e.blow)
                    assert(b and b.by == 1 and b.to == 0 and b.kind == k, k)
                    local part = I.plain(b.part)
                    assert(I.at[part], b.part)
                    assert(C.foes[kind].tail or part ~= "Tail", "a tail it does not have")
                    if target == 2 then assert(part == "Leg" or part == "Knee") end
                end
            end
        end
    end
    print("PASS pilots' blows name a part the foe has")
end
do -- blow after blow without a guard: stagger, knee, ground; and the way up
    local s, m, e = match()
    m.cover = true
    e.attack = "Rush"
    local seen, order = {}, {}
    local function look()
        if not seen[m.stand] then seen[m.stand] = true table.insert(order, m.stand) end
        m.hp = m.max
    end
    for i = 1, 5 do
        if not I.down(m) then B.hurt(s, m, 20, true) end
        look()
        run(s, 0.8, look)
    end
    run(s, 6, look)
    local list = table.concat(order, " ")
    assert(seen.STAGGER and seen.KNEEL and seen.FALLING and seen.GROUNDED and seen.RECOVERING, list)
    assert(m.stand == "STABLE" and m.falls == 1, m.stand .. " " .. m.falls)
    print("PASS stand by stand: " .. list)
end
do -- a guard keeps the feet, an open punch does not; behind and a bad leg weigh more; a heavier body less
    local function sway(prep, frame)
        local s, m, e = match(frame)
        m.cover, e.attack = true, "Rush"
        m.x, m.z, m.yaw = 0, 0, 0
        e.x, e.z = 0, -22
        prep(m, e, s)
        B.hurt(s, m, 20, true)
        return m.sway
    end
    local plain = sway(function() end)
    assert(sway(function(m) m.guard = 1e9 end) < plain * 0.3)
    assert(sway(function(m) m.pending, m.when = true, 1e9 end) > plain * 1.2)
    assert(sway(function(_, e) e.z = 22 end) > plain * 1.3)
    assert(sway(function(m) m.leg = 20 end) > plain * 1.2)
    assert(sway(function(m) m.boost = 1e9 end) < plain * 0.7)
    assert(sway(function() end, 3) < plain and sway(function() end, 2) > plain)
    print("PASS guard, open punch, back, bad leg, mass")
end
do -- never helpless for long: whatever hits, however often
    local worst, down, falls = 0, 0, 0
    for seed = 1, 12 do
        local s, m, e = match(seed % 6 + 1)
        m.cover = true
        local names, lock = { "Rush", "Crush", "Tail", "Slam", "Gore", "Dive" }, 0
        for i = 1, 60 / DT do
            m.hp, e.ready = m.max, 1e9
            if (i * 7 + seed * 13) % (12 + seed) == 0 then
                e.attack = names[(i + seed) % #names + 1]
                e.x = m.x + (if i % 2 == 0 then 20 else -20)
                B.hurt(s, m, 24, true)
            end
            B.step(s, DT)
            local free = s.t >= m.reel and m.stand ~= "RECOVERING" and m.stand ~= "FALLING"
            lock = if free then 0 else lock + DT
            worst = math.max(worst, lock)
            if I.down(m) then down += DT end
        end
        falls += m.falls
    end
    assert(worst < 2.6, "locked for " .. worst)
    assert(down / (12 * 60) < 0.42, "on the ground for " .. down / 720)
    print(string.format("PASS under a hail of blows: %.1f falls a minute, longest without control %.2f s, %.0f%% of the time down", falls / 12, worst, down / 7.2))
end
do -- on the ground: punch, cannon, guard and the roll work, the rest is told why not
    local function lying()
        local s, m, e = match()
        m.cover, e.attack = true, "Crush"
        m.x, m.z = e.x, e.z + 22
        m.sway, m.swayAt = 60, s.t
        B.hurt(s, m, 20, true)
        assert(m.stand == "FALLING")
        run(s, T.falling + 0.1)
        assert(m.stand == "GROUNDED", m.stand)
        m.x, m.z = e.x, e.z + 20
        return s, m, e
    end
    for _, k in { "Left", "Right", "Gun" } do
        local s, m, e = lying()
        local hp = e.hp
        assert(B.act(s, 1, 1, "Solo", k, 1) == "")
        run(s, 0.6)
        assert(e.hp < hp, k .. " from the ground")
        assert(I.down(m))
    end
    local s, m, e = lying()
    assert(string.find(B.act(s, 1, 1, "Solo", "Pin", 1), "nằm"))
    m.hp = m.max
    m.dmg = nil
    e.attack = "Rush"
    local before = m.hp
    B.hurt(s, m, 20, true)
    assert(near((before - m.hp) / (20 * C.frames[1].armor), T.taken, 0.02), "half on a body that lies")
    local t = s.t
    m.dx, m.dz = 1, 0
    B.act(s, 1, 1, "Solo", "Dash", 1)
    assert(m.stand == "RECOVERING" and m.quick and m.dash > s.t, "rolls out")
    run(s, 0.6)
    assert(m.stand == "STABLE" and s.t - t < 0.7, "up at once")
    B.hurt(s, m, 40, true) B.hurt(s, m, 40, true) B.hurt(s, m, 40, true)
    assert(not I.down(m), "not thrown again right away")
    print("PASS ground: punch, cannon, guard, roll, half damage, no second fall")
end
do -- a wreck lies, and stands up when a crew brings it back
    local s, m = match()
    m.hp = 0
    run(s, 2)
    assert(m.stand == "GROUNDED")
    m.hp = 90
    run(s, 0.1)
    assert(m.stand == "RECOVERING")
    run(s, 2)
    assert(m.stand == "STABLE")
    print("PASS wreck and rescue")
end
do -- the same seed gives the same line of blows
    local function lines()
        local Bots = require("./bots")
        local out = {}
        local s = Bots.run("moi", 1, 77, 4, nil, 1)
        table.insert(out, s.mechs[1].blow .. s.enemy.blow .. s.blows .. " " .. s.t)
        return table.concat(out)
    end
    assert(lines() == lines())
    print("PASS replays")
end
