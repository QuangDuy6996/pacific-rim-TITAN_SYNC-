-- Combat state machine, input buffer under simulated delay, control limits and combo value.
-- Delay here is simulated: real networks still need a Studio session.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local DT = 1 / 30
local function match(frame, seed)
    local s = B.new({ { frame = frame or 1, kit = 0 } }, 2, seed or 5)
    B.register(s, 1)
    s.nextCrisis = 1e9
    s.mechs[1].cover = true
    return s, s.mechs[1], s.enemy
end
local function dummy(s, m, e)
    e.ready, e.evadeAt, e.hp, e.max = 1e9, 1e9, 1e7, 1e7
    m.x, m.z = e.x, e.z + 20
end
local function act(s, k)
    return B.act(s, 1, 1, "Solo", k, 1, s.mechs[1].attempt, 0)
end

-- What each state lets a pilot start. Anything not listed must leave the chassis untouched.
do
    local every = { "Left", "Right", "Pin", "Pull", "Gun", "Finish", "Dash", "Burst", "Guard" }
    local states = {
        { "Normal", function() end, { Left = 1, Right = 1, Pin = 1, Pull = 1, Gun = 1, Finish = 1, Dash = 1, Burst = 1, Guard = 1 } },
        { "Critical", function(s, m) m.mode, m.untilAt = "Critical", s.t + 9 end, { Left = 1, Right = 1, Pin = 1, Pull = 1, Gun = 1, Finish = 1, Dash = 1, Guard = 1 } },
        { "Hot", function(_, m) m.mode, m.heat = "Hot", 99 end, { Left = 1, Right = 1, Guard = 1 } },
        { "Vent", function(s, m) m.mode, m.untilAt = "Vent", s.t + 9 end, { Left = 1, Right = 1, Guard = 1 } },
        { "Lock", function(s, m) m.mode, m.untilAt, m.startHeat = "Lock", s.t + 3, 90 end, { Left = 1, Right = 1, Guard = 1 } },
        { "Hitstun", function(s, m) m.reel = s.t + 5 end, { Dash = 1, Guard = 1 } },
        { "Recovery", function(s, m) m.ready = s.t + 5 end, { Dash = 1, Guard = 1 } },
        { "Committed", function(s, m) m.pending, m.action, m.commit, m.when, m.ready = true, "Left", s.t - 1, s.t + 5, s.t + 6 end, {} },
        { "Destroyed", function(s, m) m.hp, m.revive = 0, s.t + 9 end, {} },
        { "Ended", function(s) s.status = "Win" end, {} },
    }
    for _, state in states do
        for _, k in every do
            local s, m, e = match()
            dummy(s, m, e)
            e.hp = if k == "Finish" then e.max * 0.1 else e.hp
            e.opened = s.t + 9
            state[2](s, m)
            local start, dash, guard = m.start, m.dash, m.guard
            act(s, k)
            local began = m.start ~= start or m.dash ~= dash or m.guard ~= guard
            assert(began == (state[3][k] == 1), state[1] .. " + " .. k .. " started=" .. tostring(began))
        end
    end
    print("PASS " .. #states * #every .. " state and action pairs start only what they should")
end

-- Same presses, five delays. Each press may land once at most, and none may land late.
do
    local base
    for _, ms in { 0, 50, 100, 150, 250 } do
        local lag = ms / 1000
        local landed, full, presses, stale = 0, 0, 0, 0
        for seed = 1, 6 do
            local s, m, e = match(1, seed)
            dummy(s, m, e)
            for _, seat in { "Solo" } do
                B.lag(s, 1, seat, lag + C.tune.lag.net)
            end
            local queue, last, key, roll = {}, 0, "Right", seed * 7919
            local nextPress = 0.5
            for _ = 1, 30 / DT do
                -- The pilot follows the rhythm on their own screen and is up to 80 ms off. A full string averages 1.09 s per blow.
                if s.t >= nextPress then
                    roll = roll * 48271 % 2147483647
                    key = if key == "Left" then "Right" else "Left"
                    table.insert(queue, { at = s.t + lag, key = key, born = s.t })
                    presses += 1
                    nextPress = s.t + 1.12 + (roll / 2147483647 - 0.5) * 0.16
                    -- The network repeats one packet in five.
                    if roll % 5 == 0 then
                        table.insert(queue, { at = s.t + lag, key = key, born = s.t })
                    end
                end
                while queue[1] and queue[1].at <= s.t do
                    act(s, table.remove(queue, 1).key)
                end
                local n = m.start
                local hp = e.hp
                B.step(s, DT)
                if e.hp < hp then
                    landed += 1
                    if m.chain == 3 then
                        full += 1
                    end
                end
                if m.start and m.start ~= n and m.bufKey ~= "" and m.bufUntil < s.t then
                    stale += 1
                end
                m.heat, last = 0, s.t
            end
        end
        base = base or landed
        print(string.format("     %3d ms: %d lan bam, %d trung, %d don ket chuoi", ms, presses, landed, full))
        assert(landed <= presses, "a repeated packet struck twice")
        assert(landed >= presses * 0.93, ms .. " ms lost presses")
        assert(math.abs(landed - base) <= base * 0.05 and stale == 0)
        assert(full >= presses / 3 * 0.8, ms .. " ms broke the chain")
    end
    print("PASS buffered strikes at 0 to 250 ms: nothing lost, doubled or stale")
end
do
    -- A press too early for the buffer is dropped and never fires on its own later.
    local s, m, e = match()
    dummy(s, m, e)
    act(s, "Right")
    B.step(s, DT)
    act(s, "Left")
    for _ = 1, 90 do
        B.step(s, DT)
    end
    assert(m.start == 0 and m.bufKey == "", "an expired press fired")
    -- Nor does a press made on the last tick survive the match.
    act(s, "Right")
    m.bufKey, m.bufBy, m.bufUntil = "Left", 1, s.t + 9
    s.status = "Win"
    local hp = e.hp
    B.step(s, 1)
    local again = B.new({ { frame = 1, kit = 0 } }, 2, 5)
    assert(e.hp == hp and again.mechs[1].bufKey == "" and not again.mechs[1].pending)
    print("PASS early and end-of-match presses never fire")
end

-- Best control a pilot can buy: grapple whenever it can hold, punch otherwise.
do
    for kind = 1, 3 do
        local worst, held, total = 0, 0, 0
        for frame = 1, #C.frames do
            local s, m, e = match(frame, 9)
            s.serial = 2
            local f = C.foes[kind]
            e.kind, e.poiseMax, e.hp, e.max = kind, f.poise, 1e7, 1e7
            local turn, since = e.turn, s.t
            for i = 1, 60 / DT do
                m.x, m.z, m.hp, m.heat, m.energy = e.x, math.min(140, e.z + 18), m.max, 0, 100
                if i % 3 == 0 then
                    act(s, if e.immune <= s.t and m.pinned <= s.t then "Pin" elseif m.chainKey == "Right" then "Left" else "Right")
                end
                m.reel = 0
                B.step(s, DT)
                s.core = 100
                if e.stun > s.t then
                    held += DT
                end
                total += DT
                if e.turn ~= turn then
                    turn, since = e.turn, s.t
                end
                worst = math.max(worst, s.t - since)
            end
        end
        print(string.format("     quai %d: bi khong che %.0f%% thoi gian, lau nhat khong danh %.1f giay", kind, held / total * 100, worst))
        assert(held / total < 0.62 and worst < 14, "foe " .. kind .. " can be locked down")
    end
    print("PASS no endless stun or stagger")
end

-- Damage per second of each way to attack a foe that stands still, with heat and energy running.
do
    local ways = {
        { "mot nut", function(s, m, i) act(s, "Right") end },
        { "chuoi ba don", function(s, m, i) act(s, if m.chainKey == "Right" then "Left" else "Right") end },
        { "ghim ket lieu", function(s, m, i, e) act(s, if e.immune <= s.t and m.pinned <= s.t then "Pin" else "Right") end },
        { "chi phao", function(s, m, i) act(s, "Gun") end },
        { "phao xen dam", function(s, m, i) act(s, if m.energy >= 60 and m.heat < 60 then "Gun" else "Right") end },
    }
    for frame = 1, #C.frames do
        local row, dps = {}, {}
        for w, way in ways do
            local s, m, e = match(frame)
            dummy(s, m, e)
            e.poiseMax = 1e9
            for i = 1, 40 / DT do
                m.x, m.z = e.x, e.z + 20
                e.ready = 1e9 -- a broken plate used to wake it: the foe hit back and a pilot who never guards now loses his feet
                way[2](s, m, i, e)
                B.step(s, DT)
            end
            dps[w] = (1e7 - e.hp) / 40
            table.insert(row, string.format("%s %.0f", way[1], dps[w]))
        end
        print("     " .. C.frames[frame].name .. ": " .. table.concat(row, "  "))
        assert(dps[2] > dps[1] * 1.04 and dps[2] < dps[1] * 1.45, "chain should help, not dominate")
        assert(math.max(table.unpack(dps)) < dps[2] * 1.4, "one way dominates")
    end
    print("PASS chain, grapple and cannon stay within one band")
end

-- Perfect dodge pays only for a real blow and cannot be chained into immunity.
do
    local s, m, e = match()
    e.ready = 1e9
    local inv = 0
    for i = 1, 30 / DT do
        act(s, "Dash")
        m.energy = 100
        B.step(s, DT)
        inv += if m.dash > s.t then DT else 0
    end
    assert(s.stats[1].dodge == 0 and m.counter == 0 and m.sync == 0, "paid for dodging nothing")
    assert(inv / 30 < 0.2, "dash immunity " .. inv / 30)
    print(string.format("PASS empty dashes pay nothing, immune %.0f%% of the time at most", inv / 30 * 100))
end
