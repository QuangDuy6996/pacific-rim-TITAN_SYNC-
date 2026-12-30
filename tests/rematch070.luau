-- Thirty fights one after the other with the real server and the real client over a stand-in engine: every one begins clean and nothing piles up.
-- In each of them something is left unfinished on purpose: a hold, a throw, a hole in a house, a lost arm. lune run tests/rematch070      Not Studio.
local Stage = require("./rc_stage")
local G = Stage.game({ cinema = true })
local W, server = G.W, G.server
local function alive()
    local n = 0
    for _, x in W.nodes do if not x.dead and x.Parent then n += 1 end end
    return n
end
local LEFT = { "Slam 90 2 Strike", "Throw Toss", "Ram Toss", "Foe Toss", "ArmL Lost", "KneeR Lost", "Gore Grab", "Reactor Hurt" }
local seen, first, last, epoch, spoiled = 0, nil, nil, 0, 0
for round = 1, 30 do
    G.bind()
    local s, m, e = G.s, G.m, G.e
    assert(s.status == "Play" and m.hp == m.max and e.hp == e.max, `round {round}: not a fresh fight`)
    assert(s.city == "" and #s.town.flights == 0 and not s.grip, `round {round}: the town remembers: {s.city} {#s.town.flights}`)
    assert((m.lost or "") == "" and (m.knee or "") == "" and (m.toss or "") == "" and m.pinned <= s.t, `round {round}: the machine remembers`)
    assert(W.pilot.data.epoch > epoch, "the number of the match does not grow")
    epoch = W.pilot.data.epoch
    e.stun, s.nextCrisis = 0, 1e9
    -- it answers the pilot
    local x = m.x
    W.key("D", true)
    G.run(0.7)
    W.key("D", false)
    assert(math.abs(m.x - x) > 1, `round {round}: the machine does not walk`)
    -- something is left open
    local what = round % 6
    if what == 0 then
        m.lost, m.lostAt = "ArmL", s.t
    elseif what == 1 or what == 2 then
        e.stun, e.immune = 0, 0
        m.x, m.z, m.yaw = e.x, e.z + 22, 0
        G.act("Pin")
        G.run(0.45)
        G.act("Pull")
        G.run(if what == 1 then 0.3 else 1)
    elseif what == 3 then
        m.knee = "R"
    elseif what == 4 then
        m.hp = m.max * 0.3
        G.run(0.5)
    else
        G.act("Left")
        G.run(0.2)
    end
    if #s.town.flights > 0 or (m.toss or "") ~= "" or (m.lost or "") ~= "" or (m.knee or "") ~= "" then spoiled += 1 end
    s.core = 0 -- the harbour is lost: the server itself ends the fight
    G.run(if round % 5 == 0 then 10 else 1.5)
    if round % 3 == 0 then -- the replay, left in the middle
        G.act("Replay")
        G.run(0.4)
        G.act("EndWatch")
    end
    G.act("Again")
    local waited = 0
    while server.s == s and waited < 15 do
        G.run(0.1)
        waited += 0.1
    end
    assert(server.s ~= s, `round {round}: no rematch after {waited} s`)
    G.run(0.1)
    local n = alive()
    if round == 6 then first = n end
    last = n
    seen += 1
    if #require("@lune/process").args > 0 then print(round, n) end
    assert(W.workspace.CurrentCamera.FieldOfView > 30, "no camera")
end
assert(seen == 30 and spoiled >= 15, `only {spoiled} fights were left in disorder`)
assert(last <= first * 1.03 + 10, `{first} things after 6 fights, {last} after 30`)
print(`PASS thirty rematches: every one clean, {first} live objects after the sixth, {last} after the last`)
