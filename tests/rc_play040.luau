-- Two pilots who drop while both hold G, a session that is replaced, and foes that must never be left without a move.
-- Run: lune run tests/rc_play040      Real Host, Battle and clients over a stand-in engine, not Studio.
local Stage = require("./rc_stage")
local rb = Stage.rb
local gKey = { KeyCode = rb.Enum.KeyCode.G, UserInputType = rb.Enum.UserInputType.Keyboard }

-- A real client that also hands out its HUD buttons.
local function join(server, id)
    return Stage.play(server, id, nil, function(w)
        local make = w.load("Hud")
        w.loaded.Hud = function(act, ...)
            w.act = act
            return make(act, ...)
        end
    end)
end
local function duo()
    local P = { server = Stage.server() }
    P.a, P.b = join(P.server, 1), join(P.server, 2)
    function P.run(seconds)
        for _ = 1, math.floor(seconds * 60 + 0.5) do
            P.server.beat(1 / 60)
            for _, W in { P.a, P.b } do
                if table.find(P.server.members, W.pilot) then
                    W.run.render(1 / 60)
                end
            end
        end
    end
    P.run(0.5)
    P.a.act("Seat")
    P.b.act("Seat")
    P.run(0.1)
    P.b.act("Seat")
    P.run(0.3)
    P.a.press("Return")
    P.b.press("Return")
    P.run(7)
    local s = P.server.s
    assert(s and #s.mechs == 1 and P.a.pilot.data.seat == "Left" and P.b.pilot.data.seat == "Right", "pairing failed")
    s.enemy.stun, s.nextCrisis, s.convoy.state = 1e9, 1e9, "Idle"
    P.s, P.m = s, s.mechs[1]
    return P
end
local function hold(W)
    W.uis.InputBegan.fire(gKey, false)
end
local function free(W)
    W.uis.InputEnded.fire(gKey, false)
end

do
    -- Both hold G, both lose the connection in the same moment, both come back in time and finish the job.
    local P = duo()
    local m = P.m
    m.heat = 100
    P.run(0.3)
    hold(P.a)
    hold(P.b)
    P.run(0.3)
    assert(m.stabilizer == 1 and m.releasePilot == 2, "both seats should be holding")
    P.server.leave(P.a.pilot)
    P.server.leave(P.b.pilot)
    assert(not m.stabilizer and not m.releasePilot and m.ask == "" and not m.used, "a hold outlives its pilot")
    P.run(0.5)
    P.a, P.b = join(P.server, 1), join(P.server, 2)
    P.run(0.2)
    assert(P.server.s == P.s and P.a.pilot.data.seat == "Left" and P.b.pilot.data.seat == "Right", "seats lost")
    hold(P.a)
    hold(P.b)
    P.run(0.6)
    P.b.uis.down[rb.Enum.KeyCode.D] = true
    free(P.b)
    P.run(0.1)
    assert(m.used and m.mode == "Critical" and m.target == 3 and m.ask == "", "the pair cannot finish the emergency after coming back")
    free(P.a)
    P.run(10)
    assert(m.mode == "Normal" and not m.stabilizer and P.a.pilot.data.dual and P.b.pilot.data.dual, "something stays held")

    -- Neither presses again: the window closes by itself, nothing is left behind and both seats still work.
    P = duo()
    m = P.m
    m.heat = 100
    P.run(0.3)
    hold(P.a)
    hold(P.b)
    P.run(0.2)
    P.server.leave(P.a.pilot)
    P.server.leave(P.b.pilot)
    P.a, P.b = join(P.server, 1), join(P.server, 2)
    P.run(3.5)
    assert(m.window == 0 and not m.used and m.ask == "" and not m.stabilizer and not m.releasePilot, "the window stays open")
    m.heat, m.mode = 0, "Normal"
    P.b.act("Right")
    P.run(0.1)
    assert(m.pending and m.action == "Right", "Right cannot strike afterwards")
    P.run(1.5) -- a shield raised before the blow lands would call it off
    P.a.act("Guard")
    P.run(0.1)
    assert(m.guard > P.s.t and m.defender == 1, "Left cannot guard afterwards")
    print("PASS both seats drop while holding G: hold gone at once, both may hold again, nothing left behind")
end

do
    -- A new session arrives while the server still believes in the old one. What the old one held must go.
    local P = duo()
    local m = P.m
    m.heat = 100
    P.run(0.3)
    hold(P.a)
    hold(P.b)
    P.run(0.6)
    local old = P.a.pilot
    P.a = join(P.server, 1)
    assert(not m.stabilizer and m.releasePilot == 2, "the old session still holds the reactor")
    P.b.uis.down[rb.Enum.KeyCode.D] = true
    free(P.b)
    P.run(0.1)
    assert(not m.used, "the emergency was finished with a pilot who is gone")
    P.server.leave(old)
    P.run(0.3)
    assert(P.a.pilot.data.seat == "Left" and P.b.pilot.data.seat == "Right", "the old session's end took the new one's seat")
    print("PASS a replaced session drops what it held and keeps its seat")
end

do
    -- Eleven ways to avoid a foe, with and without dashes, against all three kinds.
    local server = Stage.server()
    local pilot = server.join(1)
    for _ = 1, 30 do
        server.beat(1 / 30)
    end
    server.send(pilot, "Join")
    for _ = 1, 40 do
        server.beat(1 / 30)
    end
    local B, DT, longest, what, still, runs = server.B, 1 / 30, 0, "", 0, 0
    for name, way in {
        corner = function(m)
            return 138 - m.x, 147 - m.z
        end,
        far = function(m)
            return -138 - m.x, -147 - m.z
        end,
        wall = function(m, _, t)
            return 138 - m.x, math.sin(t * 0.5) * 140 - m.z
        end,
        circle = function(m)
            return -m.z - m.x * 0.05, m.x - m.z * 0.05
        end,
        around = function(m, e)
            return e.z - m.z, m.x - e.x
        end,
        flee = function(m, e)
            return if math.abs(m.x) > 130 then 0 else m.x - e.x, if math.abs(m.z) > 140 then 0 else m.z - e.z
        end,
        hug = function(m, e)
            return e.x - m.x, e.z - m.z
        end,
        idle = function()
            return 0, 0
        end,
        core = function(m)
            return -m.x, 144 - m.z
        end,
        pylon = function(m)
            return 62 - m.x, 72 - m.z
        end,
        zigzag = function(_, _, t)
            return math.sin(t * 6) * 9, math.cos(t * 6) * 9
        end,
    } do
        for kind = 1, 3 do
            for seed = 1, 6 do
                local s = B.new({ { frame = seed, kit = 0 } }, 1, seed * 37)
                B.register(s, 1)
                s.convoy.state, s.nextCrisis = "Idle", 1e9
                local m = s.mechs[1]
                s.wave, s.remaining = ({ 1, 1, 4 })[kind], 1
                while s.enemy.kind ~= kind do
                    m.hp, s.enemy.hp = m.max, 0
                    B.step(s, DT)
                    assert(s.t < 60, "no foe of kind " .. kind)
                end
                local start, last, quiet, px, pz = s.t, s.t, 0, 0, 0
                while s.t < start + 40 do
                    local e = s.enemy
                    m.hp, m.energy, m.leg, s.core, s.leak = m.max, 100, 100, 100, 0
                    e.hp = math.max(e.hp, e.max * 0.5)
                    local x, z = way(m, e, s.t)
                    local len = math.max(1, math.sqrt(x * x + z * z))
                    m.dx, m.dz = x / len, z / len
                    if seed % 2 == 0 and s.t % 1.7 < DT then
                        B.act(s, 1, 1, "Solo", "Dash", 1)
                    end
                    B.step(s, DT)
                    assert(s.status == "Play")
                    if e.state == "Wind" or e.state == "Dive" or e.stun > s.t then
                        last = s.t
                    end
                    if s.t - last > longest then
                        longest, what = s.t - last, ("%s, foe %d, seed %d at %.0f s"):format(name, kind, seed, s.t - start)
                    end
                    local d = math.sqrt((m.x - e.x) ^ 2 + (m.z - e.z) ^ 2)
                    -- A missed charge that ends against a pylon slides on the spot until its 2.4 s are over: that is the opening.
                    local idle = d > 60 and e.state == "Chase" and s.t >= e.skidUntil
                    quiet = if idle and math.abs(e.x - px) + math.abs(e.z - pz) < 0.02 then quiet + DT else 0
                    still, px, pz = math.max(still, quiet), e.x, e.z
                end
                runs += 1
            end
        end
    end
    assert(longest < 6, ("a foe goes %.1f s without a blow: %s"):format(longest, what))
    assert(still < 0.5, "a foe stands still far from its target for " .. still)
    print(("PASS %d matches of dodging, hiding and running: at most %.1f s between two blows, never stuck"):format(runs, longest))
end
