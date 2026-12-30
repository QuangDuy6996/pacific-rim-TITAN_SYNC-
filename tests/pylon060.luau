-- A mooring pylon that still stands is walked round, by machines and by foes, and nobody is caught behind it. luau tests/pylon060.luau
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local DT, KEEP = 1 / 30, C.tune.ai.pylon
local function match(kind)
    local s = B.new({ { frame = 2, kit = 0 } }, 2, 5, nil, "HaLong") -- open water round the pylons; in Shanghai a house stands beside them
    B.register(s, 1)
    s.nextCrisis, s.serial = 1e9, 2
    local m, e = s.mechs[1], s.enemy
    e.kind, e.hp, e.max, e.ready = kind or 1, 1e6, 1e6, 1e9
    m.freeTill = 1e9
    return s, m, e
end
local worst, slowest = 99, 0
for angle = 0, 345, 15 do -- walks from every side, a little off the middle and straight at it
    for _, off in { 0, 0.4, 3 } do
        local s, m, e = match()
        local a = math.rad(angle)
        local gx, gz = math.sin(a), -math.cos(a)
        m.x, m.z = 62 - gx * 26 - gz * off, 55 - gz * 26 + gx * off
        e.x, e.z = -100, -120
        local at = nil
        for i = 1, 6 / DT do
            e.ready, e.state, e.x, e.z = 1e9, "Chase", -100, -120
            local x, z = 62 + gx * 26 - m.x, 55 + gz * 26 - m.z
            local n = math.sqrt(x * x + z * z)
            m.dx, m.dz = x / math.max(n, 0.1), z / math.max(n, 0.1)
            B.step(s, DT)
            local far = math.sqrt((m.x - 62) ^ 2 + (m.z - 55) ^ 2)
            worst = math.min(worst, far)
            if n < 3 then at = i * DT break end
        end
        if off > 0 then
            assert(at, `caught behind the pylon, from {angle}, {off} off the middle`)
            slowest = math.max(slowest, at)
        end
    end
end
assert(worst > KEEP - 1.4, `a machine stands inside the pylon: {worst}`)
for kind = 1, 3 do -- the foe comes for the machine on the other side of a pylon
    local s, m, e = match(kind)
    m.x, m.z, e.x, e.z = 62, 95, 62.5, 10
    local near = 99
    for _ = 1, 9 / DT do
        m.x, m.z, m.hp, e.ready, e.state = 62, 95, m.max, 1e9, "Chase"
        B.step(s, DT)
        near = math.min(near, math.sqrt((e.x - 62) ^ 2 + (e.z - 55) ^ 2))
    end
    local left = math.sqrt((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2)
    assert(near > KEEP - 1.4, `{C.foes[kind].name} walks through the pylon: {near}`)
    assert(left < C.foes[kind].orbit + 14, `{C.foes[kind].name} is caught behind the pylon, {left} studs away`)
end
do -- knocked into it: pressed out, never moved in one step; broken pylons are no longer in the way
    local s, m, e = match()
    m.x, m.z, e.x, e.z, m.dx, m.dz = 62, 55.2, -100, -120, 0, 0
    local px, pz, most = m.x, m.z, 0
    for _ = 1, 1 / DT do
        e.ready, e.x, e.z = 1e9, -100, -120
        B.step(s, DT)
        most = math.max(most, math.sqrt((m.x - px) ^ 2 + (m.z - pz) ^ 2))
        px, pz = m.x, m.z
    end
    assert(math.sqrt((m.x - 62) ^ 2 + (m.z - 55) ^ 2) > KEEP - 0.1 and most < 2.2, `{most}`)
    s.pins[4], m.x, m.z = false, 62, 55
    for _ = 1, 10 do e.x, e.z = -100, -120 B.step(s, DT) end
    assert(math.abs(m.x - 62) < 0.1, "a broken pylon still pushes")
end
print(string.format("PASS a standing pylon is walked round: never nearer than %.1f studs, at most %.1f s for 52 studs", worst, slowest))
