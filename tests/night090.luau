-- The orders of the test place say no to a blow without a name; a blow under way lands once, whatever the seats do. Real Host, simulated pilots.
-- Run: lune run tests/night090
local Stage = require("./rc_stage")
local function loop(S, seconds, each)
    for _ = 1, math.ceil(seconds * 30 - 1e-6) do
        S.beat(1 / 30)
        if each then each() end
    end
end
do
    local gate = { Order = "" }
    function gate:GetAttribute(k) return self[k] end
    function gate:SetAttribute(k, v) self[k] = v end
    local S = Stage.server({ FindFirstChild = function(_, k) return if k == "WorldQA" then gate else nil end })
    local a = S.join(1)
    loop(S, 0.5)
    S.send(a, "Join")
    loop(S, 6.5)
    local s = S.s
    local e = s.enemy
    for _, bad in { "Grab", " Grab", "Nonsense Grab", "grab Grab", "Nonsense 90 2 Strike" } do
        local was = { e.attack, e.state, s.mechs[1].hp }
        e.ready, e.evadeAt = 1e9, 1e9
        gate.Order = bad
        S.beat(1 / 30)
        assert(gate.Order == "", bad .. ": the order stays")
        assert(e.attack == was[1] and e.state == was[2] and s.mechs[1].hp == was[3], bad .. ": it did something")
        loop(S, 1.5) -- without the check the match stops here
    end
    gate.Order = "Gore Grab"
    S.beat(1 / 30)
    assert(e.attack == "Gore" and e.state == "Wind", "a good order is refused")
    local held = false
    loop(S, 1.5, function() held = held or s.grip ~= nil end)
    assert(held, "the foe takes no hold")
    -- A pilot cannot send such an order.
    e.state, e.stun, s.grip = "Chase", 0, nil
    local was = e.attack
    for _, k in { "Grab", "Gore Grab", "WorldQA", "Order" } do S.send(a, k) end
    loop(S, 0.2)
    assert(gate.Order == "" and e.attack == was and e.state ~= "Wind", "a client gave an order")
    print("PASS test orders: five bad ones refused, the good one works, a client has no say")
end

local function duo()
    local S = Stage.server()
    local a, b = S.join(1), S.join(2)
    loop(S, 0.5)
    S.send(a, "Seat")
    S.send(b, "Seat")
    S.send(b, "Seat")
    S.send(a, "Join")
    S.send(b, "Join")
    loop(S, 6.5)
    assert(#S.s.mechs == 1 and a.data.seat == "Left" and b.data.seat == "Right", "pairing failed")
    local m, e = S.s.mechs[1], S.s.enemy
    S.s.nextCrisis, m.freeTill = 1e9, 1e9
    local function still()
        e.ready, e.evadeAt, e.stun, e.max, e.hp, m.x, m.z = 1e9, 1e9, 0, 1e6, 1e6, e.x, e.z + 20
    end
    still()
    return S, a, b, m, e, still
end
do
    -- what happens 0.2 s into the blow of the right seat -> how often it may land
    local ways = {
        { "nothing", 1, function() end },
        { "both ask for the other seat", 1, function(S, a, b) S.send(a, "Swap") S.send(b, "Swap") end },
        { "the striker's line drops", 1, function(S, _, b) S.leave(b) end },
        { "the other's line drops", 1, function(S, a) S.leave(a) end },
        { "the striker drops and is back at once", 1, function(S, _, b) S.leave(b) S.join(2) end },
        { "both drop and are back", 1, function(S, a, b) S.leave(a) S.leave(b) S.join(1) S.join(2) end },
        { "the shield goes up before it is committed", 0, function(S, a) S.send(a, "Guard") end },
        { "the same key ten times over", 1, function(S, _, b) for _ = 1, 10 do S.send(b, "Right") end end },
    }
    for _, w in ways do
        local S, a, b, m, e = duo()
        S.send(b, "Right")
        assert(m.pending, w[1] .. ": no blow")
        loop(S, 0.2)
        w[3](S, a, b)
        local lands, hp = 0, e.hp
        loop(S, 0.75, function()
            if e.hp < hp then lands += 1 end
            hp = e.hp
        end)
        assert(lands == w[2], `{w[1]}: it lands {lands} times, not {w[2]}`)
        assert(not m.pending, w[1] .. ": it never ends")
    end
    print("PASS eight things in the middle of a blow: it lands once, or never when it was taken back")
end
do
    -- a match that ends in the middle of a blow and of a held G leaves nothing to the next one
    local S, a, b, m = duo()
    S.send(b, "Right")
    S.send(b, "Move", 1, 0)
    S.send(a, "Move", 1, 0)
    m.heat = 100
    loop(S, 0.1)
    S.send(a, "Hold", m.attempt)
    loop(S, 0.1)
    assert(m.stabilizer == 1, "G is not held")
    local old, epoch = S.s, b.data.epoch
    old.core = -1
    loop(S, 0.5)
    assert(old.status ~= "Play", "the match goes on")
    S.send(a, "Again")
    S.send(b, "Again")
    loop(S, 7)
    local s = S.s
    assert(s ~= old and s.status == "Play", "no new match")
    local n = s.mechs[1]
    assert(not n.pending and n.bufKey == "" and n.action == "" and not n.stabilizer and n.ask == "" and n.dx == 0 and n.dz == 0 and n.heat < 50, "the old match lives on in the new one")
    S.send(b, "Right", 0, 0, epoch)
    loop(S, 0.1)
    assert(not n.pending, "a key of the old match strikes in the new one")
    S.send(b, "Right")
    loop(S, 0.1)
    assert(n.pending, "the new match takes no keys")
    print("PASS a rematch out of a blow and a held G starts clean, keys of the old match are dead")
end
