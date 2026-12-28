-- Difficulty tiers, optional goals, terrain variants and bonus ceilings.
local Bots = require("./bots")
local C, B = Bots.C, Bots.B
local I = require("../src/server/Inventory")
local DT = 1 / 30
assert(#C.missions == #C.modes)
local function match(mode, tier)
    local s = B.new({ { frame = 1, kit = 0 } }, mode, 5, tier)
    B.register(s, 1)
    s.mechs[1].cover = true
    return s
end
do
    local last = 0
    for tier = 1, #C.tiers do
        local s = match(1, tier)
        assert(s.enemy.max > last, "harder rooms need tougher foes")
        last = s.enemy.max
        local e, m = s.enemy, s.mechs[1]
        e.x, e.z, m.x, m.z = 0, 0, 0, 30
        e.ready, e.lastAttack = 0, 0
        for _ = 1, 3 do
            B.step(s, DT)
        end
        assert(e.state == "Wind" and e.duration >= C.windFloor, "telegraph shorter than the reaction floor")
    end
    assert(match(9, 3).tier == 1, "practice has no difficulty")
    for _, spec in C.attacks do
        for _, tier in C.tiers do
            assert(math.max(math.min(spec.wind, C.windFloor), spec.wind * tier.wind) >= C.windFloor)
        end
    end
    print("PASS difficulty scales foes and keeps readable telegraphs")
end
do
    -- State that meets, then misses, each optional goal at the moment of victory.
    local good = { saved = 3, core = 100, failed = 0, leaks = 0, downs = 0, breaks = 6, leak = 0 }
    local bad = { saved = 2, core = 40, failed = 1, leaks = 1, downs = 1, breaks = 5, leak = 15 }
    for mode = 1, 8 do
        for _, ok in { true, false } do
            local s = match(mode)
            for k, v in if ok then good else bad do
                s[k] = v
            end
            -- Main conditions stay satisfied so only the optional goal differs.
            if mode == 4 then
                s.saved = 3
            elseif mode == 5 then
                s.cart = 90
            elseif mode == 7 then
                s.breaks = if ok then 6 else 5
            end
            s.t = if ok then 100 else 430
            s.nextCrisis = 1e9
            s.wave, s.remaining, s.enemy.hp = 5, 1, 0
            if mode == 6 then
                s.t = 330
            end
            B.step(s, DT)
            assert(s.status == "Win", mode .. " " .. s.status .. " " .. s.tip)
            assert(s.side.ok == ok and s.bonus == (if ok then 2 else 0), "goal " .. mode)
        end
    end
    print("PASS eight optional goals pay out once and never fail the mission")
end
do
    assert(match(8).flood and not match(8).pins[1] and match(1).pins[1])
    assert(match(4).blackout > 0 and match(1).blackout == 0)
    match(8).pins[3] = false
    assert(C.missions[8].pins[3], "a match must not edit the shared table")
    local s = match(8)
    local dry = match(1)
    for _, x in { s, dry } do
        x.mechs[1].x, x.mechs[1].dx, x.enemy.ready = 100, 1, 1e9
        for _ = 1, 15 do
            B.step(x, DT)
        end
    end
    assert(s.mechs[1].x < dry.mechs[1].x, "flooded edge should slow a chassis")
    print("PASS terrain variants: pylons, flood and opening blackout")
end
do
    local function pay(mode, tier)
        local s = match(mode, tier)
        local p = I.new()
        I.apply(p, {
            kind = "Result", id = "x", win = true, bonus = 50, cap = B.cap(s), week = 1, foe = 3, frame = 1,
            item = I.roll("u", function()
                return 1
            end), route = "Pump", wave = 5,
        })
        return p.credits, #p.items
    end
    for mode = 1, 8 do
        local a, items = pay(mode, 1)
        local b, more = pay(mode, 3)
        assert(a == 120 + C.missions[mode].cap and b == 120 + C.missions[mode].cap * 2)
        assert(items == 1 and more == 1, "difficulty must not add item rolls")
    end
    print("PASS reward ceilings per mission and tier, one item roll each")
end
