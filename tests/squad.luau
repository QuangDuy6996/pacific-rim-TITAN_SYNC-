local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local function run(num, seed)
    local specs = {}
    for i = 1, num do
        table.insert(specs, { frame = (i + seed) % 6 + 1, kit = 0 })
    end
    local s = B.new(specs, 1, seed)
    for i = 1, num * 2 do
        B.register(s, i)
    end
    local tick = 0
    while s.status == "Play" do
        tick += 1
        for i, m in s.mechs do
            local function left(k)
                return B.act(s, i, i * 2 - 1, "Left", k, 2, m.attempt, 0)
            end
            local function right(k)
                return B.act(s, i, i * 2, "Right", k, 4, m.attempt, 1)
            end
            local e = s.enemy
            local dx, dz = e.x - m.x, e.z - m.z
            local d = math.sqrt(dx ^ 2 + dz ^ 2)
            m.dx = if d > 26 then dx / d else 0
            m.dz = if d > 26 then dz / d else 0
            if s.voting > s.t then
                left("Pump")
                right("Rail")
            end
            if m.hp <= 0 then
                continue
            end
            if m.hp < m.max - 65 then
                left("Repair")
            end
            if m.hp < m.max - 85 then
                right("Skill")
            end
            if m.sync == 100 then
                left("Drive")
                right("Drive")
            end
            if m.window > s.t then
                left("Hold")
                right("Hold")
                if m.stableAt and s.t >= m.stableAt then right("Release") end
            end
            if
                s.hazard
                and s.hazard.expire > s.t
                and (m.x - s.hazard.x) ^ 2 + (m.z - s.hazard.z) ^ 2 < 23 ^ 2
            then
                m.dx = if m.x > 0 then -1 else 1
                m.dz = 0
                left("Dash")
            end
            if (e.state == "Wind" or e.state == "Dive") and e.untilAt - s.t < 0.4 then
                left("Guard")
            elseif tick % 39 == i and e.hp > 0 then
                if d > 33 then
                    right("Gun")
                elseif tick % 3 == 0 and m.pinned < s.t then
                    left("Pin")
                else
                    right("Right")
                end
            end
        end
        B.step(s, 1 / 30)
        assert(tick < 28000)
        for _, m in s.mechs do
            assert(
                m.energy >= 0
                    and m.heat <= 100
                    and m.hp <= m.max
                    and math.abs(m.x) <= 138
                    and math.abs(m.z) <= 147
            )
        end
    end
    assert(s.branch == "Pump", "tie-break failed")
    return s.status
end
for _, n in { 1, 2, 4 } do
    local wins = 0
    for i = 1, 10 do
        if run(n, i) == "Win" then
            wins += 1
        end
    end
    print("PASS 10 squad loops • pilots", n * 2, "wins", wins)
end
