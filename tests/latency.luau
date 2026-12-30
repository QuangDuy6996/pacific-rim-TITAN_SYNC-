-- Weak network model: the pilot sees old frames and presses reach the server late.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local DT = 1 / 30
local NET = C.tune.lag.net

-- Runs one telegraphed blow. early: seconds before the impact the pilot SEES that they press.
-- comp: whether the server is told about the delay. Reliable remotes turn packet loss into jitter.
local function blow(rtt, early, key, comp, jitter)
    local s = B.new({ { frame = 1, kit = 0 } }, 1, 7)
    B.register(s, 1)
    local m, e = s.mechs[1], s.enemy
    m.cover = true
    e.evadeAt = 1e9
    if comp then
        B.lag(s, 1, "Solo", rtt + NET)
    end
    while e.state ~= "Wind" do
        m.dx, m.dz = 0, 0
        B.step(s, DT)
        assert(s.t < 60)
    end
    local impact = e.untilAt
    -- Seen late by the down trip plus frame age, delivered late by the up trip.
    local arrive = impact + rtt + NET - early + (jitter or 0)
    local pressed = false
    local hp = m.hp
    while s.t < impact + 0.8 do
        if not pressed and s.t >= arrive then
            pressed = true
            if key == "Dash" then
                m.dx = 1
            end
            B.act(s, 1, 1, "Solo", key, 1)
        end
        B.step(s, DT)
    end
    local st = s.stats[1]
    return if st.parry > 0 then "parry" elseif st.dodge > 0 then "dodge" elseif st.block > 0 then "block" elseif m.hp < hp then "hit" else "none"
end

local trips = { 0, 0.05, 0.1 }
for _, rtt in trips do
    assert(blow(rtt, 0.1, "Guard", true) == "parry", "good parry lost at " .. rtt)
    assert(blow(rtt, 0.3, "Guard", true) == "parry", "early parry lost at " .. rtt)
    assert(blow(rtt, 0.1, "Dash", true) == "dodge", "good dodge lost at " .. rtt)
    -- Same window for everyone: lag must not turn a sloppy block into a parry.
    assert(blow(rtt, 0.6, "Guard", true) == "block", "lag widened the parry window at " .. rtt)
    -- Pressing after the impact was visible is never forgiven.
    assert(blow(rtt, -0.12, "Guard", true) == "hit", "answer after the impact accepted at " .. rtt)
end
assert(blow(0.1, 0.05, "Guard", false) == "hit", "test should fail without compensation")
print("PASS parry and dodge windows look the same at 0, 50 and 100 ms")
do
    -- Beyond the ceiling the pilot has to lead the blow, the server never waits longer.
    assert(blow(0.25, 0.05, "Guard", true) == "hit")
    assert(blow(0.25, 0.25, "Guard", true) == "parry")
    assert(blow(0.15, 0.08, "Guard", true) == "parry" and blow(0.15, 0.08, "Guard", false) == "hit")
    local s = B.new({ { frame = 1, kit = 0 } }, 1, 7)
    B.lag(s, 1, "Solo", 9)
    assert(s.mechs[1].lagLeft == C.tune.lag.max)
    B.lag(s, 1, "Solo", 0 / 0)
    assert(s.mechs[1].lagLeft == 0)
    B.lag(s, 1, "Right", 0.1)
    assert(s.mechs[1].lagLeft == 0 and s.mechs[1].lagRight == 0.1, "each seat keeps its own delay")
    print("PASS compensation is capped, per seat and rejects bad numbers")
end
do
    -- How many presses inside the true window succeed when every trip also jitters.
    local function rate(rtt, comp)
        local good, total, roll = 0, 0, 77
        for i = 1, 60 do
            roll = roll * 48271 % 2147483647
            local jitter = (roll % 1000) / 1000 * 0.05
            total += 1
            local r = blow(rtt, 0.06 + i / 60 * 0.32, "Guard", comp, jitter)
            good += if r == "parry" then 1 else 0
        end
        return good / total
    end
    for _, rtt in { 0.05, 0.15, 0.25 } do
        local on, off = rate(rtt, true), rate(rtt, false)
        print(string.format("     %3d ms + jitter: parry %3d%% bu tre, %3d%% khong bu", rtt * 1000, on * 100, off * 100))
        assert(on >= off, "compensation made things worse")
    end
    assert(rate(0.05, true) >= 0.9 and rate(0.15, true) >= 0.75)
    print("PASS jittered links keep most parries")
end
do
    -- Combo windows: a counter thrown just as the window closes on screen still counts, once.
    local function pull(lag, over)
        local s = B.new({ { frame = 1, kit = 0 } }, 1, 7)
        B.register(s, 1)
        local m, e = s.mechs[1], s.enemy
        e.x, e.z, e.ready, e.evadeAt = m.x, m.z - 30, 1e9, 1e9
        B.lag(s, 1, "Solo", lag)
        m.counter = s.t - over
        B.act(s, 1, 1, "Solo", "Pull", 1)
        return m.countered
    end
    assert(pull(0.15, 0.1) and not pull(0, 0.1) and not pull(0.15, 0.2) and not pull(5, 0.2))
    print("PASS combo windows get the same bounded allowance")
end
