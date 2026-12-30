-- The practice room: five courses, three levels, nothing of it in a real fight. luau tests/train070.luau
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local DT = 1 / 30
local function room(mission, course)
    local s = B.new({ { frame = 1, kit = 0 } }, mission or 9, 11)
    B.register(s, 1)
    for _ = 2, course or 1 do B.act(s, 1, 1, "Solo", "Course", 1) end
    return s, s.mechs[1]
end
local function run(s, seconds, each)
    for _ = 1, seconds / DT do
        if each then each() end
        B.step(s, DT)
    end
end
do -- the buttons
    local s = room()
    assert(s.course == 1 and s.level == 1)
    for want = 2, 5 do B.act(s, 1, 1, "Solo", "Course", 1) assert(s.course == want) end
    B.act(s, 1, 1, "Solo", "Course", 1)
    assert(s.course == 1, "after the last comes the first")
    for _, want in { 2, 3, 1 } do B.act(s, 1, 1, "Solo", "Level", 1) assert(s.level == want) end
    local real = room(1)
    B.act(real, 1, 1, "Solo", "Course", 1)
    B.act(real, 1, 1, "Solo", "Level", 1)
    assert(real.course == 0 and real.level == 1 and real.done == 0, "a real fight has no courses")
    print("PASS five courses, three levels, and none of them in a real fight")
end
do -- a dummy never strikes and never dies; the weapon room costs nothing
    for _, course in { 3, 4 } do
        local s, m = room(9, course)
        local hp, serial = m.hp, s.serial
        run(s, 40, function()
            local e = s.enemy
            assert(e.state ~= "Wind", `course {course}: the dummy winds up`)
            m.x, m.z = e.x, e.z + 20
            B.act(s, 1, 1, "Solo", if course == 4 then "Gun" else "Left", 0)
        end)
        assert(m.hp == hp, `course {course}: {hp - m.hp} harm from a dummy`)
        assert(s.serial == serial and s.enemy.hp > 0, `course {course}: the dummy fell`)
        assert(s.last > 0, `course {course}: the harm of a blow is not told`)
        if course == 4 then assert(m.energy == 100 and m.heat < 30, `{m.energy} {m.heat}`) end
    end
    print("PASS the dummy lasts, does not strike, and tells the harm of a blow")
end
do -- the levels: the same blow comes quicker, and never quicker than in a fight
    local took = {}
    for level = 1, 3 do
        local s, m = room(9, 5)
        for _ = 2, level do B.act(s, 1, 1, "Solo", "Level", 1) end
        local sum, n, was = 0, 0, ""
        run(s, 90, function()
            local e = s.enemy
            m.hp, m.x, m.z = m.max, 0, 30
            if e.state == "Wind" and was ~= "Wind" then
                sum, n = sum + e.duration / C.attacks[e.attack].wind, n + 1
                assert(e.duration >= math.min(C.windFloor, C.attacks[e.attack].wind) - 1e-6)
            end
            was = e.state
        end)
        assert(n > 5, `level {level}: only {n} blows`)
        took[level] = sum / n
    end
    assert(took[1] > took[2] and took[2] > took[3], `{took[1]} {took[2]} {took[3]}`)
    print(`PASS wind-up against its own: {math.floor(took[1] * 100) / 100}, {math.floor(took[2] * 100) / 100}, {math.floor(took[3] * 100) / 100}`)
end
do -- counter and throw are counted when they went well, and only in their own course
    for _, course in { 1, 2 } do
        local s, m = room(9, course)
        local e = s.enemy
        m.x, m.z = e.x, e.z + 20
        m.counter = s.t + 1
        B.act(s, 1, 1, "Solo", "Left", 0)
        run(s, 1)
        assert(s.done == (if course == 2 then 1 else 0), `course {course}: counted {s.done}`)
        m.x, m.z, m.counter = e.x, e.z + 20, 0
        run(s, 1)
        B.act(s, 1, 1, "Solo", "Left", 0)
        run(s, 1)
        assert(s.done == (if course == 2 then 1 else 0), "a plain blow is no counter")
    end
    local s, m = room(9, 3)
    for _ = 1, 3 do
        local e = s.enemy
        m.x, m.z, m.dx, m.dz = e.x, e.z + 22, 0, -1
        B.act(s, 1, 1, "Solo", "Pin", 0)
        run(s, 0.4)
        B.act(s, 1, 1, "Solo", "Pull", 0)
        run(s, 6)
    end
    assert(s.done >= 2, `three throws, counted {s.done}`)
    print(`PASS counters and throws are counted: {s.done} of 3 throws`)
end
do -- changing the course in the middle of anything leaves nothing hanging
    local seed = 5
    local function rnd() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
    local keys = { "Left", "Right", "Pin", "Pull", "Gun", "Guard", "Dash", "Course", "Level", "Slow", "Finish" }
    local s, m = room()
    run(s, 300, function()
        if rnd() < 0.2 then B.act(s, 1, 1, "Solo", keys[1 + math.floor(rnd() * #keys)], 0) end
        if rnd() < 0.05 then m.dx, m.dz = rnd() * 2 - 1, rnd() * 2 - 1 end
        assert(s.status == "Play" and m.x == m.x and math.abs(m.x) <= 138.01 and math.abs(m.z) <= 147.01, "the machine is lost")
        assert(m.hp > 0 and s.enemy.hp == s.enemy.hp)
    end)
    print("PASS 300 s of changing courses at any moment")
end
