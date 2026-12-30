-- A machine of thousands of tonnes: it takes time to come up to speed, runs on a little when the stick is let go, turns slowly and sets its feet for a blow.
-- lune run tests/inertia070
local C = require("../src/shared/Config")
local I = require("../src/shared/Impact")(C)
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), function() return I end, require("../src/shared/Blocks"))
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
local s = B.new({ { frame = 1, kit = 0 } }, 1, 7)
B.register(s, 1)
local m, e = s.mechs[1], s.enemy
local top = C.frames[m.frame].speed
local function hold(n, each)
    for _ = 1, n do
        e.x, e.z, e.ready, e.untilAt = m.x + 200, m.z, s.t + 9, s.t + 9
        if each then each() end
        B.step(s, 1 / 60)
    end
end
hold(60, function() m.dx, m.dz = 0, 0 end)
hold(12, function() m.dx, m.dz = 0, 1 end) -- a fifth of a second
check(m.walk < top * 0.5, `after 0.2 s it already runs {m.walk} of {top}`)
hold(108, function() m.dx, m.dz = 0, 1 end)
check(m.walk > top * 0.9, `after 2 s it runs only {m.walk} of {top}`)
hold(9, function() m.dx, m.dz = 0, 0 end)
check(m.walk > top * 0.4, `0.15 s after the stick is let go it has nearly stopped: {m.walk}`)
hold(120, function() m.dx, m.dz = 0, 0 end)
check(m.walk < 0.5, `it never stops: {m.walk}`)
hold(120, function() m.dx, m.dz = 0, 1 end)
hold(6, function() m.dx, m.dz = 0, -1 end) -- straight back: it has to stop first
check(m.vz > 0, `0.1 s after the stick went back it already runs back at {m.vz}`)
hold(180, function() m.dx, m.dz = 0, -1 end) -- it stops, walks, then runs
check(m.vz < -top * 0.9, `it never turned back: {m.vz}`)
hold(120, function() m.dx, m.dz = 0, 0 end)
local before = m.yaw
e.x, e.z = m.x, m.z - 200
B.step(s, 0.5)
check(math.abs(m.yaw - before) < 1.0, `it turns {math.abs(m.yaw - before)} rad in half a second`)
check(C.tune.fight.footing < 0.5, "a blow is thrown from set feet")
print(`inertia070: {count - fails} of {count} right`)
if fails > 0 then require("@lune/process").exit(1) end
