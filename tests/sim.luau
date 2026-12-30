local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local function battle(frame, mode)
    local s = B.new({ { frame = frame, kit = 0 } }, mode, 444)
    B.register(s, 1)
    B.register(s, 2)
    return s, s.mechs[1]
end
local s, m = battle(1, 1)
local function tick(n)
    for i = 1, n do
        B.step(s, 1 / 30)
    end
end
assert(B.act(s, 1, 1, "Left", "Gun", 1) == "Sai ghế")
assert(B.act(s, 1, 2, "Right", "Dash", 1) == "Sai ghế")
m.sync = 100
B.act(s, 1, 1, "Left", "Drive", 1)
B.act(s, 1, 1, "Left", "Drive", 1)
assert(m.sync == 100)
B.act(s, 1, 2, "Right", "Drive", 1)
assert(m.od == 8 and m.sync == 0)
s.enemy.ready = 100
m.hp = 80
m.heat = 100
tick(1)
assert(m.mode == "Hot" and m.window > 0)
local function protocol(id, key, dir)
    return B.act(s, 1, id, if id == 1 then "Left" else "Right", key, 1, m.attempt, dir)
end
protocol(1,"Hold")
protocol(2,"Hold")
protocol(2,"Release",1)
assert(not m.used and not m.releasePilot)
tick(16)
protocol(1,"Hold")
protocol(2,"Release",-1)
assert(not m.used)
protocol(2,"Hold")
protocol(2,"Release",0)
assert(not m.used)
protocol(2,"Hold")
assert(protocol(2,"Release",-1) == "OK")
assert(m.target == 2 and not m.stabilizer)
assert(m.mode == "Critical" and m.used and m.od == 0)
tick(182)
assert(m.mode == "Lock")
for _, action in {"Repair", "Skill", "Gun", "Vent", "Dash"} do
    assert(B.act(s, 1, 1, "Solo", action, 1) == "Khóa làm mát")
end
tick(92)
assert(m.mode == "Normal" and m.heat <= 40.1)
m.hp = 0
tick(457)
assert(s.status == "Loss")
print("PASS authority, double confirmation, critical, forced cooling, defeat")
for frame = 1, #C.frames do
    for _, vote in ipairs({ "Rail", "Pump" }) do
        s, m = battle(frame, 1)
        for n = 1, 40000 do
            if s.status ~= "Play" then
                break
            end
            local e = s.enemy
            local d = math.sqrt((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2)
            m.dx = if d > 24 then (e.x - m.x) / d else 0
            m.dz = if d > 24 then (e.z - m.z) / d else 0
            -- Answer the objective markers as the HUD instructs.
            if s.crisis > s.t then
                local cx, cz = 80 - m.x, -85 - m.z
                local len = math.max(1, math.sqrt(cx * cx + cz * cz))
                m.dx, m.dz = cx / len, cz / len
            elseif s.add then
                local ax, az = s.add.x - m.x, s.add.z - m.z
                local len = math.max(1, math.sqrt(ax * ax + az * az))
                if len > 100 then
                    m.dx, m.dz = ax / len, az / len
                elseif n % 30 == 0 then
                    B.act(s, 1, 1, "Solo", "Gun", 1)
                end
            end
            if s.voting > s.t then
                B.act(s, 1, 1, "Solo", vote, 1)
            end
            if s.wave == 5 then
                B.rail(s)
            end
            if
                s.hazard
                and s.hazard.expire > s.t
                and (m.x - s.hazard.x) ^ 2 + (m.z - s.hazard.z) ^ 2 < 23 ^ 2
            then
                m.dx = if m.x > 0 then -1 else 1
                m.dz = 0
                B.act(s, 1, 1, "Solo", "Dash", 1)
            end
            if m.hp < m.max - 100 then
                B.act(s, 1, 1, "Solo", "Skill", 4)
            end
            if m.hp < m.max - 70 then
                B.act(s, 1, 1, "Solo", "Repair", 1)
            end
            if e.hp > 0 then
                if e.untilAt > s.t and e.untilAt - s.t < 0.37 and e.state ~= "Recover" then
                    B.act(s, 1, 1, "Solo", "Guard", 1)
                elseif n % 45 == 0 then
                    B.act(s, 1, 1, "Solo", if d < 33 then "Right" else "Gun", 1)
                end
            end
            tick(1)
            assert(m.heat <= 100 and m.energy >= 0 and m.sync <= 100)
        end
        print(frame, vote, s.status, math.floor(s.t), s.score, math.floor(m.hp), s.tip, s.core)
        assert(s.branch == vote and s.status == "Win")
    end
end
for mode = 2, 9 do
    s, m = battle(1, mode)
    if mode == 2 then
        s.t = C.missions[2].limit
        tick(1)
    elseif mode == 3 then
        s.core = 35
        tick(1)
    elseif mode == 4 or mode == 5 or mode == 7 then
        s.wave = 5
        s.remaining = 1
        s.enemy.hp = 0
        tick(1)
    elseif mode == 6 then
        s.t = 330
        tick(1)
    elseif mode == 8 then
        s.leak = 22
        tick(1)
    else
        B.act(s, 1, 1, "Solo", "Slow", 1)
        tick(30)
        assert(math.abs(s.t - 0.5) < 0.001)
        s.enemy.hp = 0
        tick(1)
        assert(s.serial == 2)
    end
    assert(s.status == (if mode == 9 then "Play" elseif mode == 6 then "Win" else "Loss"))
end
print("PASS mode-specific defeat gates, survival timer, practice reset/slow motion")
s, m = battle(1, 1)
m.energy = 0
m.heat = 100
R.check(m, 0)
assert(B.act(s, 1, 1, "Solo", "Gun", 1) ~= "")
B.act(s, 1, 1, "Solo", "Left", 1)
assert(m.pending == true and m.heat == 100)
tick(90)
assert(m.mode == "Normal" and m.energy > 0)
s, m = battle(1, 1)
m.sync = 100
B.act(s, 1, 1, "Left", "Drive", 1)
tick(93)
assert(m.ask == "" and m.sync == 100)
print("PASS defensive controls while hot, recovery and expired duo offer")

-- A second threshold must not refresh the same three-second opportunity.
s, m = battle(1, 1)
m.hp = m.max * 0.2
R.check(m, 10)
assert(m.window == 13)
R.emergency(m, 10, 1, "Left", "Hold", m.attempt, 0)
m.heat = 100
R.check(m, 12.9)
assert(m.window == 13, "heat extended the emergency deadline")
R.tick(m, 13, 0)
assert(m.window == 0 and m.retry == 33 and m.ask == "" and not m.used)
m.heat = 0
R.check(m, 14)
m.heat = 100
R.check(m, 32)
R.check(m, 33)
assert(m.window == 0)
m.heat = 0
R.check(m, 34)
m.heat = 100
R.check(m, 35)
assert(m.window == 38)
R.emergency(m, 36, 1, "Left", "Hold", m.attempt - 1, 0)
assert(not m.stabilizer)
R.emergency(m, 36, 1, "Left", "Hold", m.attempt, 0)
R.emergency(m, 36, 2, "Right", "Hold", m.attempt, 0)
R.detach(m, 2)
assert(R.emergency(m, 37, 1, "Solo", "Release", m.attempt, 0) == "OK")
assert(R.emergency(m, 37, 1, "Solo", "Release", m.attempt, 0) ~= "OK")
assert(m.used and m.untilAt == 37 + C.tune.critical)
print("PASS emergency deadline, cooldown, fresh crossing, Solo takeover and duplicate")

s, m = battle(1, 1)
m.heat = 100
R.check(m, 0)
protocol(1, "Hold")
protocol(2, "Hold")
s.t = 0.6
protocol(1, "Drop")
protocol(2, "Release", 1)
assert(not m.used and not m.stabilizer and not m.releasePilot)
protocol(2, "Hold")
R.detach(m, 1)
s.t = 1.2
assert(B.act(s, 1, 2, "Solo", "Release", 1, m.attempt, 0) == "OK")
assert(m.energy <= 100 and m.mode == "Critical")
s, m = battle(1, 1)
m.hp = 1
R.check(m, 0)
protocol(1, "Hold")
protocol(2, "Hold")
m.hp = 0
R.tick(m, 0.6, 0)
assert(not m.stabilizer and not m.releasePilot and m.window == 0 and not m.used)
print("PASS hold cancellation, Right takeover, death while holding")
