-- Night Harbour, Alpha 0.4.0: opening 90 seconds, power vote, rail shot, reward budget.
-- Pure simulation. Nothing here replaces a Studio run.
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local I = require("../src/server/Inventory")
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local DT = 1 / 30
local PINS = { { -62, -55 }, { 62, -55 }, { -62, 55 }, { 62, 55 } }

local function match(mode, frame, mechs, pilots)
    local specs = {}
    for i = 1, mechs or 1 do
        specs[i] = { frame = frame or 1, kit = 0 }
    end
    local s = B.new(specs, mode or 1, 404)
    for id = 1, pilots or 1 do
        B.register(s, id)
    end
    return s, s.mechs[1], s.enemy
end
local function run(s, seconds, each)
    for _ = 1, math.ceil(seconds / DT - 1e-6) do
        if s.status ~= "Play" then
            return
        end
        if each then
            each(s)
        end
        B.step(s, DT)
    end
end
-- One landed punch on a foe that cannot move or answer. Returns the damage of the whole swing.
local function punch(s, m, e)
    e.ready, e.stun, e.immune = 1e9, 1e9, 1e9
    local hp = e.hp
    assert(B.act(s, 1, 1, "Solo", "Left", 1) == "" and m.pending)
    run(s, 0.9)
    return hp - e.hp
end

-- ------------------------------------------------------------ 15 to 45 seconds
do
    for _, lag in { 0, 0.15 } do
        local s, m, e = match()
        B.lag(s, 1, "Solo", lag)
        local covers, blows, last = 0, 0, ""
        run(s, 40, function()
            if m.cover and covers == 0 then
                covers = 1
                assert(m.hp == m.max and e.hp > 0, "covered blow must cost nothing")
            end
            if e.state ~= last and last == "Wind" then
                blows += 1
            end
            last = e.state
        end)
        assert(covers == 1 and blows >= 2, "no second chance after the cover")
        assert(m.hp < m.max, "cover must not repeat")
    end
    -- Guarding the first blow keeps the cover for a later miss, still once.
    local s, m = match()
    m.guard, m.defender = s.t + 1, 1
    assert(B.hurt(s, m, 30, true) == "block" and not m.cover)
    m.guard = 0
    assert(B.hurt(s, m, 30, true) == "cover" and B.hurt(s, m, 30, true) == "hit")
    -- Each chassis has its own, and it ends with the first foe.
    local two = match(1, 1, 2, 2)
    assert(B.hurt(two, two.mechs[1], 30, true) == "cover" and B.hurt(two, two.mechs[2], 30, true) == "cover")
    local late = match()
    late.serial = 2
    assert(B.hurt(late, late.mechs[1], 30, true) == "hit")
    print("PASS missed first blow is covered once per chassis, then a real retry")
end

-- ------------------------------------------------------------ 45 to 90 seconds
do
    for frame = 1, #C.frames do
        for j, p in PINS do
            local function swing(pin)
                local s, m, e = match(1, frame)
                s.pins = { false, false, false, false }
                s.pins[j] = pin
                m.cover = true
                -- Stand on the harbour side so the push goes outward, into the pylon.
                local len = math.sqrt(p[1] ^ 2 + p[2] ^ 2)
                e.x, e.z = p[1] - p[1] / len * 8, p[2] - p[2] / len * 8
                m.x, m.z = e.x - p[1] / len * 20, e.z - p[2] / len * 20
                local first = punch(s, m, e)
                return first, s, m, e
            end
            local plain = swing(false)
            local hard, s, m, e = swing(true)
            assert(not s.pins[j], "pylon should be spent")
            assert(hard - plain == 75, "frame " .. frame .. " pylon paid " .. (hard - plain))
            -- Same spot, same foe: the broken pylon is worth nothing more.
            e.x, e.z = p[1], p[2]
            m.x, m.z = p[1], p[2] + 20
            m.chain, m.ready = 0, 0
            local again = punch(s, m, e)
            assert(again < hard, "pylon paid twice")
        end
    end
    print("PASS every pylon is worth exactly 75, once, for every chassis")
end

local function bring(seed, frame)
    -- A pilot who only guards keeps the foe alive until it reaches the road.
    local s, m = match(1, frame)
    s.mechs[1].cover = true
    local seen = {}
    run(s, 90, function()
        seen[s.convoy.state] = seen[s.convoy.state] or s.t
        m.hp = m.max
        if s.convoy.state == "Threat" then
            s.stopped = true
        end
        if s.stopped then
            s.status = "Hold"
        end
    end)
    s.status, s.stopped = "Play", nil
    return s, m, s.enemy, seen
end
do
    local s, m, e, seen = bring()
    assert(s.convoy.state == "Threat" and seen.Come >= 44 and seen.Come <= 55 and seen.Threat - seen.Come <= 9, "foe never reached the road")
    -- Ignored: the convoy is hit once, slows down, and the match goes on.
    local core, bonus, cart = s.core, s.bonus, s.cart
    m.x, m.z = -100, -100
    e.ready = 1e9
    local notes = 0
    run(s, 12.2, function()
        m.hp = m.max
    end)
    assert(s.convoy.state == "Hit" and s.status == "Play" and s.core == core and s.bonus == bonus)
    cart = s.cart
    run(s, 3)
    assert(s.cart == cart, "struck convoy should stall")
    run(s, 20, function()
        m.hp = m.max
        assert(s.convoy.state == "Hit", "convoy event restarted")
    end)
    assert(s.cart > cart and s.status == "Play")
    print("PASS ignored convoy is hit once and never loses the match", string.format("Come %.0fs Threat %.0fs", seen.Come, seen.Threat))
end
do
    -- Shove it clear: outward from the convoy. Reward lands on the same tick, once.
    for frame = 1, #C.frames do
        local s, m, e = bring(1, frame)
        e.ready, e.evadeAt = 1e9, 1e9
        -- No pylons: this case measures the shove alone.
        s.pins = { false, false, false, false }
        m.hp, m.energy = 100, 20
        local paid, n = 0, 0
        local before, bonus = m.hp, s.bonus
        run(s, 11, function()
            n += 1
            local dx, dz = e.x - s.cart, e.z - 90
            local len = math.sqrt(dx * dx + dz * dz)
            m.x, m.z = e.x - dx / len * 18, e.z - dz / len * 18
            m.max = 1e6
            B.act(s, 1, 1, "Solo", if n % 2 == 0 then "Left" else "Right", 1)
            if m.hp > before then
                paid += 1
                assert(s.convoy.state == "Saved" and m.hp - before == 45 and s.expiry > s.t)
                before = m.hp
            end
        end)
        assert(paid == 1, "frame " .. frame .. " convoy paid " .. paid .. " " .. s.convoy.state)
        assert(s.bonus == bonus, "convoy must not add to the reward budget")
    end
    -- Into a pylon instead: 75 damage and a stun, no convoy pay on top.
    local s, m, e = bring()
    s.pins[4] = true
    e.x, e.z = 50, 62
    m.x, m.z = 34, 70
    m.hp = 100
    punch(s, m, e)
    assert(not s.pins[4] and s.convoy.state == "Pin" and m.hp == 100)
    run(s, 15, function()
        assert(s.convoy.state == "Pin")
    end)
    -- Killing the blocker also frees the road, once.
    s, m, e = bring()
    m.hp, m.max, e.hp = 100, 1e6, 0
    run(s, 0.1)
    assert(s.convoy.state == "Saved" and m.hp == 145)
    run(s, 8, function()
        m.cover = true
        assert(s.convoy.state == "Saved")
    end)
    print("PASS shove, pylon or kill: one immediate result, never two")
end
do
    -- Held back halfway: pays when the time is up. Nobody stepped in: a quiet pass.
    for _, touched in { true, false } do
        local s, m = match()
        m.cover = true
        run(s, 60, function()
            m.hp = m.max
            if s.convoy.state == "Come" then
                local e = s.enemy
                e.x, e.z, e.ready = -60, -20, 1e9
                m.x, m.z, m.hp = -60, 0, 100
                if touched then
                    B.act(s, 1, 1, "Solo", "Left", 1)
                end
            elseif s.convoy.state ~= "Wait" then
                s.status = "Hold"
            end
        end)
        assert(s.convoy.state == (if touched then "Saved" else "Idle") and m.max > 145)
    end
    -- A downed chassis gets nothing.
    local two = match(1, 1, 2, 2)
    two.convoy.state, two.convoy.serial, two.convoy.untilAt = "Come", two.serial, 1e9
    two.mechs[1].hp, two.mechs[2].hp, two.mechs[2].revive, two.enemy.hp = 0, 100, 0, 0
    run(two, 0.05)
    assert(two.convoy.state == "Saved" and two.mechs[1].hp == 0 and two.mechs[2].hp == 145)
    print("PASS holding the foe off the road counts, standing idle does not")
end
do
    -- A hit on a foe that already left the ring is not an instant rescue.
    local s, m, e = bring()
    e.ready, e.evadeAt = 1e9, 1e9
    e.x, e.z = s.cart + 60, 90
    m.x, m.z = e.x - 20, e.z
    punch(s, m, e)
    assert(s.convoy.state == "Threat", "a foe already outside must not pay")
    -- Other missions, Escort and practice keep their old road.
    for mode = 2, #C.modes do
        local x, p = match(mode)
        assert(x.convoy == nil)
        p.cover = true
    end
    local x, p = match(5)
    p.x, p.z = -86, 90
    local at = x.cart
    x.enemy.ready, x.enemy.stun = 1e9, 1e9
    run(x, 5, function()
        p.x, p.z = x.cart, 70
    end)
    assert(math.abs(x.cart - at - 40) < 0.5, "Escort speed changed")
    local d = match(9)
    run(d, 60)
    assert(d.status == "Play" and d.mechs[1].hp >= 1)
    print("PASS Escort, practice and other missions are untouched")
end

-- ------------------------------------------------------------ wave 3: one building gets power
local function ballot(mechs, pilots, frame)
    local s = match(1, frame, mechs, pilots)
    for _, m in s.mechs do
        m.cover = true
    end
    s.convoy.state = "Idle"
    s.t, s.nextCrisis = 200, 1e9
    s.wave, s.remaining, s.enemy.hp = 3, 1, 0
    B.step(s, DT)
    assert(s.voting > s.t, "vote did not open")
    return s
end
local function vote(s, mech, id, seat, k)
    return B.act(s, mech, id, seat, k, 1)
end
local function decide(s)
    run(s, 12.2)
    assert(s.wave == 4 and s.branch ~= "", "vote never closed")
    return s.branch
end
do
    local s = ballot(4, 8)
    assert(math.abs(s.voting - s.t - 12) < 1e-6)
    run(s, 11.9)
    assert(s.branch == "" and s.wave == 3, "closed early")
    assert(vote(s, 1, 1, "Solo", "Rail") == "Đã chọn")
    run(s, 0.2)
    assert(s.branch == "Rail" and s.rail)
    -- Closed is closed.
    assert(vote(s, 1, 2, "Solo", "Pump") ~= "Đã chọn")
    run(s, 2)
    assert(s.branch == "Rail")

    assert(decide(ballot(4, 8)) == "Pump", "silence must save the pump")
    s = ballot(4, 8)
    for id = 1, 8 do
        vote(s, math.ceil(id / 2), id, if id % 2 == 1 then "Left" else "Right", if id <= 4 then "Rail" else "Pump")
    end
    assert(decide(s) == "Pump" and not s.rail, "tie must save the pump")
    -- One pilot shouting ten times is still one voice, and the last word counts.
    s = ballot(2, 3)
    for _ = 1, 10 do
        vote(s, 1, 1, "Left", "Rail")
    end
    vote(s, 1, 2, "Right", "Pump")
    vote(s, 2, 3, "Solo", "Pump")
    assert(decide(s) == "Pump")
    s = ballot(1, 1)
    vote(s, 1, 1, "Solo", "Pump")
    vote(s, 1, 1, "Solo", "Rail")
    assert(decide(s) == "Rail")
    -- Strangers and unknown machines have no say, a downed pilot does.
    s = ballot(1, 1)
    assert(vote(s, 1, 99, "Solo", "Rail") ~= "Đã chọn" and vote(s, 7, 1, "Solo", "Rail") ~= "Đã chọn")
    assert(decide(s) == "Pump")
    s = ballot(2, 2)
    s.mechs[1].hp, s.mechs[1].revive = 0, 1e9
    assert(vote(s, 1, 1, "Solo", "Rail") == "Đã chọn")
    assert(decide(s) == "Rail")
    print("PASS 12 second vote: one voice each, last word, tie and silence save the pump")
end
do
    -- A seat drops during the vote. Its voice stays one, the survivor may still change their own,
    -- and coming back replaces the old choice instead of adding another.
    local s = ballot(1, 2)
    vote(s, 1, 1, "Left", "Pump")
    vote(s, 1, 2, "Right", "Rail")
    R.detach(s.mechs[1], 2)
    vote(s, 1, 1, "Solo", "Rail")
    vote(s, 1, 2, "Right", "Pump")
    B.register(s, 2)
    local n = 0
    for _ in s.votes do
        n += 1
    end
    assert(n == 2 and decide(s) == "Pump", "seat change altered the count")
    print("PASS dropped seat keeps one voice through takeover and return")
end

-- ------------------------------------------------------------ rail shot
local function boss(branch)
    local s = ballot(1, 1)
    if branch then
        vote(s, 1, 1, "Solo", branch)
    end
    decide(s)
    s.wave, s.remaining, s.enemy.hp = 4, 1, 0
    run(s, 4)
    assert(s.wave == 5 and s.enemy.kind == 3)
    return s
end
do
    local s = ballot(1, 1)
    vote(s, 1, 1, "Solo", "Rail")
    decide(s)
    local hp = s.enemy.hp
    B.rail(s)
    assert(s.rail and s.enemy.hp == hp, "rail fired before the boss")
    s = boss("Rail")
    local e = s.enemy
    hp = e.hp
    B.rail(s)
    B.rail(s)
    assert(not s.rail and math.abs(hp - e.hp - e.max * 0.16) < 1e-6 and e.opened > s.t, "rail must fire exactly once")
    run(s, 1)
    hp = e.hp
    B.rail(s)
    assert(e.hp == hp)
    -- A late shot never steals the kill or leaves the boss below one point.
    s = boss("Rail")
    s.enemy.hp = 5
    B.rail(s)
    assert(s.enemy.hp == 1 and s.status == "Play")
    s = boss("Rail")
    s.status = "Loss"
    B.rail(s)
    assert(s.rail)
    s = boss("Pump")
    hp = s.enemy.hp
    B.rail(s)
    assert(s.enemy.hp == hp and not s.rail, "pump branch has no rail")
    print("PASS rail fires once, on the boss only")
end

-- Rail against armour: every plate still standing counts once for the team, never for a pilot.
do
    local function hunt(plates, breaks)
        local s = match(7, 1, 2, 2)
        s.nextCrisis, s.wave, s.remaining, s.enemy.hp = 1e9, 4, 1, 0
        run(s, 4)
        local e = s.enemy
        assert(s.wave == 5 and e.kind == 3)
        e.plates, e.ready, s.breaks, s.rail = table.clone(plates), 1e9, breaks, true
        s.stats[1].breaks = breaks
        return s, e
    end
    local cases = {
        { "intact", { 130, 110, 105 }, 0, 3 },
        { "scratched", { 1, 0.5, 105 }, 0, 3 },
        { "one broken", { 0, 110, 105 }, 1, 3 },
        { "two broken, one overkilled", { -40, 110, 0 }, 2, 3 },
        { "all broken", { 0, -5, 0 }, 3, 3 },
    }
    for _, c in cases do
        local s, e = hunt(c[2], c[3])
        local own, bonus, hp = table.clone(s.stats[1]), s.bonus, e.hp
        B.rail(s)
        assert(s.breaks == c[4], c[1] .. ": counted " .. s.breaks)
        for i = 1, 3 do
            assert(e.plates[i] == 0)
        end
        -- Second press, and the ticks after it, add nothing.
        B.rail(s)
        run(s, 0.5)
        assert(s.breaks == c[4], c[1] .. ": counted twice")
        for k, v in own do
            assert(s.stats[1][k] == v, c[1] .. ": changed pilot stat " .. k)
        end
        assert(s.stats[2].breaks == 0 and s.bonus == bonus)
        -- Same shot as before: 16% and a 12 second opening, whatever armour was left.
        assert(math.abs(hp - e.hp - e.max * 0.16) < 1e-6 and e.opened - s.t > 11)
    end
    -- A refused shot counts nothing.
    for _, spoil in { "rail", "wave", "status", "hp" } do
        local s, e = hunt({ 130, 110, 105 }, 0)
        if spoil == "rail" then
            s.rail = false
        elseif spoil == "wave" then
            s.wave = 4
        elseif spoil == "status" then
            s.status = "Loss"
        else
            e.hp = 0
        end
        B.rail(s)
        assert(s.breaks == 0 and e.plates[1] == 130, spoil)
    end
    -- Hunt is winnable on the rail branch, and armour grown back in a new phase counts again.
    local s, e = hunt({ 130, 110, 105 }, 0)
    B.rail(s)
    e.hp = 0
    run(s, 0.1)
    assert(s.status == "Win", s.tip)
    s, e = hunt({ 130, 110, 105 }, 0)
    e.hp = e.max * 0.72
    B.rail(s)
    run(s, 0.1)
    assert(e.phase == 2 and e.plates[1] > 0 and s.breaks == 3, "regrown armour must wait for its own break")
    print("PASS rail counts standing plates once, pilot stats and damage unchanged")
end

-- ------------------------------------------------------------ endings, budget, rematch
local function pay(s, id)
    local p = I.new()
    I.apply(p, {
        kind = "Result", id = id, at = 1, win = s.status == "Win", bonus = s.bonus, cap = B.cap(s), week = 1,
        foe = s.enemy.kind, frame = 1, route = s.branch, wave = s.wave,
        item = { uid = id, tier = 1, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 },
    })
    return p
end
do
    for saved = 0, 3 do
        local got = {}
        for _, branch in { "Pump", "Rail" } do
            local s = boss(branch)
            s.saved, s.bonus = saved, saved
            if branch == "Rail" then
                B.rail(s)
            end
            s.enemy.hp = 0
            run(s, 0.1)
            assert(s.status == "Win" and s.branch == branch)
            got[branch] = pay(s, branch)
        end
        assert(got.Pump.credits == got.Rail.credits and got.Pump.scrap == got.Rail.scrap and #got.Pump.items == 1 and #got.Rail.items == 1, "branches pay differently")
    end
    print("PASS both branches share one reward budget")
end
do
    -- Three ways to lose, each with a reason, each after the vote.
    local s = boss("Rail")
    s.core = 0
    run(s, 0.1)
    assert(s.status == "Loss" and s.tip ~= "" and pay(s, "x").credits == 20)
    s = boss("Pump")
    s.mechs[1].hp, s.mechs[1].revive = 0, 0
    local t = s.t
    run(s, 14.8)
    assert(s.status == "Play", "rescue time cut short")
    run(s, 0.4)
    assert(s.status == "Loss" and s.t - t <= 15.2 and s.tip ~= "")
    s = boss("Pump")
    s.t = C.tune.limit
    run(s, 0.1)
    assert(s.status == "Loss")
    -- Failed extras alone never end a match.
    s = boss("Rail")
    s.convoy.state, s.saved, s.failed, s.leaks = "Hit", 0, 3, 1
    s.enemy.hp = 0
    run(s, 0.1)
    assert(s.status == "Win" and not s.side.ok)
    print("PASS loss reasons, 15 second rescue, failed extras still allow a win")
end
do
    -- Start to finish with a pilot model, both branches, then a clean rematch.
    local Bots = require("./bots")
    for _, branch in { "Pump", "Rail" } do
        local s = Bots.run("gioi", 1, 11, 4, branch)
        assert(s.status == "Win" and s.branch == branch and not s.rail and s.convoy.state ~= "Wait" and s.convoy.state ~= "Threat")
        local again = Bots.B.new({ { frame = 1, kit = 0 } }, 1, 11)
        assert(again.branch == "" and not again.rail and next(again.votes) == nil and again.convoy.state == "Wait" and again.convoy ~= s.convoy)
        assert(again.pins ~= s.pins and again.pins[1] and again.pins[4] and not again.mechs[1].cover and again.cart == -86 and again.bonus == 0)
    end
    print("PASS Pump and Rail matches from start to reward, rematch starts clean")
end
