-- lune: the real Host. A match, its marks, the snapshot, the bay, and what a client may not do. Simulated, no network.
math.randomseed(4)
local Stage = require("./rc_stage")
local good, bad = 0, 0
local function check(ok, what)
    if ok then good += 1 else bad += 1 print("WRONG  " .. what) end
end
local function world(ids)
    local S = Stage.server()
    local pilots = {}
    for _, id in ids do
        local p = S.join(id)
        p.snaps, p.got = 0, nil
        p.receive = function(d)
            p.data = Stage.copy(d)
            if d.bay and d.bay.snap then p.snaps += 1 p.got = Stage.copy(d.bay.snap) end
        end
        table.insert(pilots, p)
    end
    function S.run(seconds, each)
        for _ = 1, math.ceil(seconds * 30) do
            S.beat(1 / 30)
            if each then each() end
        end
    end
    S.run(0.5)
    return S, table.unpack(pilots)
end
local function hurtTo(S, share) -- the real damage function, blow after blow
    local m, e = S.s.mechs[1], S.s.enemy
    local n = 0
    while m.hp > m.max * share and n < 200 do
        n += 1
        e.attack, e.turn = ({ "Rush", "Slam", "Shock" })[n % 3 + 1], n
        S.B.hurt(S.s, m, 22, true)
        m.x, m.z = 0, 47
    end
end
do
    local S, a = world({ 1 })
    check(a.data.bay == nil, "no report before the first match")
    S.send(a, "Join") S.run(1)
    check(S.s ~= nil and #a.data.s.mechs[1].dmg > 20, "the frame carries the state of the parts")
    local whole = a.data.s.mechs[1].dmg
    hurtTo(S, 0.4) S.run(0.2)
    check(a.data.s.mechs[1].dmg ~= whole, "blows change it")
    S.send(a, "Left") S.run(6)
    S.s.enemy.hp = 0
    local last = a.data.s.mechs[1].dmg
    S.s.status = "Play"
    -- end the match the way time ends it
    S.s.t = 1e5 S.run(0.3)
    check(a.data.s.status ~= "Play", "the match is over")
    check(a.got ~= nil, "the report comes with the end")
    local result = a.data.s.status
    check(a.got.MatchResult == result and a.got.MechId == 1 and a.got.MissionId == 1 and a.got.MapId == "Shanghai" and a.got.PilotIds[1] == 1, "the report names match, mech, mission, map, pilot")
    check(a.got.Packed == a.data.s.mechs[1].dmg, "it says the same as the last frame")
    check(a.data.bay.at == -1, "no repair while the pilot still looks at the result")
    check(a.snaps <= 2, "sent twice at most, was " .. a.snaps)
    S.send(a, "Home") S.run(1)
    check(a.data.s == nil and a.data.bay.at > 0.5 and a.data.bay.at < 1.5, "back in the bay the clock runs")
    check(a.data.bay.rev == 1, "leaving does not write a second report")
    local long = a.data.bay.long
    check(long > 5 and long <= 45, "a repair of " .. tostring(long) .. " s")
    -- a client cannot write its own damage
    local before = Stage.copy(a.got)
    for _, junk in { { 5 }, { -1 }, { 0 / 0 }, { 1e9 } } do S.send(a, "Bay", junk[1], 0) end
    S.raw(a, a.data.epoch, a.seq + 50, "Bay", before, before) a.seq += 50
    S.raw(a, a.data.epoch, a.seq + 1, "Snapshot", 1, 1) a.seq += 1
    S.run(0.5)
    S.send(a, "Bay", 0) S.run(0.3)
    check(a.got.Overall == before.Overall and a.data.bay.rev == 1, "junk changes nothing")
    local credits = a.data.credits
    S.send(a, "Bay", 1) S.run(0.3)
    check(a.data.bay.at >= long, "skipping ends the repair")
    check(a.data.credits == credits, "a repair costs nothing and pays nothing")
    S.send(a, "Join") S.run(1)
    check(a.data.s ~= nil and a.data.bay == nil and S.s.mechs[1].hp == S.s.mechs[1].max, "the next match starts whole")
    check(a.data.s.mechs[1].dmg == whole, "and clean")
end
do -- leaving in the middle, then coming back during the repair
    local S, a = world({ 7 })
    S.send(a, "Join") S.run(1)
    hurtTo(S, 0.6)
    S.send(a, "Home") S.run(0.4)
    check(a.got and a.got.MatchResult == "Left", "a pilot who leaves brings the damage home")
    S.leave(a)
    local b = S.join(7)
    b.receive = function(d) b.data = Stage.copy(d) if d.bay and d.bay.snap then b.got = Stage.copy(d.bay.snap) end end
    S.run(1)
    check(b.data and b.data.s == nil, "back after a dropout, the client works")
    S.send(b, "Join") S.run(1)
    check(b.data.s ~= nil, "and the next match opens")
end
do -- two in one chassis get the same report; practice leaves none
    local S, a, b = world({ 1, 2 })
    S.send(a, "Seat") S.send(b, "Seat") S.send(b, "Seat") S.send(a, "Join") S.send(b, "Join") S.run(6.6)
    check(#S.s.mechs == 1, "one chassis for two")
    hurtTo(S, 0.5)
    S.s.t = 1e5 S.run(0.5)
    check(a.got and b.got and a.got.Packed == b.got.Packed and #a.got.PilotIds == 2, "both seats read one report")
    S.send(a, "Home") S.run(0.4)
    check(a.data.bay.at >= 0 and b.data.bay.at == -1, "each pilot goes home alone")
end
do
    local S, a = world({ 3 })
    for _ = 1, 8 do S.send(a, "Contract") S.run(0.1) end
    S.send(a, "Join") S.run(1)
    check(S.s and S.s.mode == 9, "practice room")
    S.send(a, "Home") S.run(0.4)
    check(a.data.bay == nil, "practice leaves no marks")
end
do -- thirty matches: nothing piles up, never a second reward for one match
    local S, a = world({ 5 })
    local most = 0
    for i = 1, 30 do
        S.send(a, "Join") S.run(1)
        assert(S.s and a.data.s, "match " .. i .. " did not open")
        hurtTo(S, 0.7)
        S.s.t = 1e5 S.run(0.3)
        most = math.max(most, a.data.bay.rev)
        check(a.data.bay.rev == i, "one report a match")
        S.send(a, "Home") S.run(0.3)
        if i % 3 == 0 then S.send(a, "Bay", 1) S.run(0.1) end
    end
    print("reports after 30 matches: " .. most)
end
print(string.format("mech050 bay: %d of %d right", good, good + bad))
if bad > 0 then error("the bay is wrong") end
