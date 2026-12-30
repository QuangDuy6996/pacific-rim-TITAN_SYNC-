-- Lamps, water, cockpit, cinematics, rejoin and replay on the merged client.
-- Run: lune run tests/rc_client040      Real Host, Battle and client modules over a stand-in engine, not Studio.
local Stage = require("./rc_stage")
local rb = Stage.rb
local V, F, hex = rb.Vector3.new, rb.CFrame.new, rb.Color3.fromHex
local function near(a, b)
    return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
end
local function shown(p)
    return (p.Transparency or 0) < 0.98
end

-- 1. Lamps: dark once the chassis is down or out of power, off in Lite, out of the way in the cockpit.
do
    local W = Stage.new()
    local r, parts = W.rig(false, 1)
    local spot
    for _, x in W.nodes do
        if x.ClassName == "SpotLight" then
            spot = x
        end
    end
    local beams, heads, port, star = {}, {}, nil, nil
    for _, p in parts do
        local s = p.Size
        if math.abs(s.Z - 20) < 0.01 then
            table.insert(beams, p)
        elseif math.abs(s.X - 4.8) + math.abs(s.Y - 0.65) < 0.01 or math.abs(s.X - 1.35) + math.abs(s.Y - 0.55) < 0.01 then
            table.insert(heads, p)
        elseif math.abs(s.X - 0.48) + math.abs(s.Y - 0.48) < 0.01 then
            if port then
                star = p
            else
                port = p
            end
        end
    end
    assert(spot and #beams == 2 and #heads == 3 and port and star, "lamps not found")
    local t = 0
    local function look(over, lod, inside)
        r.inside = inside == true
        for _ = 1, 3 do
            t += 1 / 60
            r.draw(Stage.mech(over), t, 1 / 60, lod)
        end
    end
    local function lit()
        return spot.Enabled and shown(beams[1]) and shown(beams[2]) and near(heads[1].Color, hex("ffffff"))
    end
    local function dark()
        return not spot.Enabled and not shown(beams[1]) and not shown(beams[2]) and not near(heads[1].Color, hex("ffffff"))
    end
    look({}, 0)
    assert(lit(), "headlights must burn on a healthy chassis")
    for _, mode in { "Critical", "Hot", "Lock", "Vent", "Ready" } do
        look({ mode = mode }, 0)
        assert(near(port.Color, hex("ff334b")) and near(star.Color, hex("46ff96")), "navigation lights lost their red and green in " .. mode)
        assert(near(heads[1].Color, hex("ffffff")), "headlights took the reactor's colour in " .. mode)
    end
    look({ hp = 0 }, 0)
    assert(dark(), "a wreck keeps its headlights on")
    look({}, 0)
    look({ energy = 3 }, 0)
    assert(dark(), "headlights burn on an empty battery")
    look({}, 2)
    assert(not spot.Enabled and not shown(beams[1]), "Lite keeps the headlight beams")
    look({}, 0, true)
    assert(spot.Enabled and not shown(beams[1]) and not shown(beams[2]), "beams hang in front of the cockpit window")
    look({}, 0)
    assert(lit(), "headlights do not come back")

    for _, cinema in { true, false } do
        local G = Stage.game({ lobby = true, cinema = cinema })
        local on
        local own = G.chassis()
        for _, x in G.W.nodes do
            -- the chassis' own lamp: the hall has lamps of its own, and they stay on
            if x.ClassName == "SpotLight" and x.Parent and table.find(own, x.Parent) and not x.Parent.Parent.dead then
                on = x.Enabled
            end
        end
        assert(on == cinema, "hangar headlights ignore Lite")
    end
    print("PASS lamps: wreck, empty battery, Lite, cockpit and hangar; navigation lights stay red and green")
end

-- 2. Water: only where the harbour is really flooded, and where the feet really land.
do
    local G = Stage.game({ cinema = true })
    G.s.flood = true
    local pool = G.parts("WaterInteractionPool")
    assert(#pool > 20, "water pool not found")
    local function wet(p)
        return shown(p) and p.CFrame.Position.Y > -50
    end
    local function march(x, z, key, seconds)
        G.place(x, z, 0, 0)
        G.run(1.2)
        G.W.key(key, true)
        local seen, wide, far, landed, last = 0, 0, 0, 0, {}
        G.run(seconds, function()
            local soles = {}
            for _, p in G.chassis() do
                if math.abs(p.Size.X - 4.7) + math.abs(p.Size.Y - 2.1) + math.abs(p.Size.Z - 7) < 0.01 then
                    table.insert(soles, p)
                end
            end
            for i, p in pool do
                if wet(p) then
                    seen += 1
                    local ring = p.Size.X < 0.2
                    local at = p.CFrame.Position
                    if ring then
                        wide = math.max(wide, p.Size.Y / 2)
                        if not last[i] then
                            local best = 1e9
                            for _, q in soles do
                                local c = q.CFrame.Position
                                best = math.min(best, math.sqrt((c.X - at.X) ^ 2 + (c.Z - at.Z) ^ 2))
                            end
                            far = math.max(far, best)
                            landed += 1
                        end
                    end
                end
                last[i] = wet(p)
            end
        end)
        G.W.key(key, false)
        return seen, wide, far, landed
    end
    local dry = march(20, 40, "D", 2) + march(-50, 30, "W", 1.5)
    assert(dry == 0, "water on dry concrete")
    G.s.flood = false
    dry = march(100, 66, "D", 2) -- the open water south of the houses
    assert(dry == 0, "water on a flank that is not flooded")
    G.s.flood = true
    -- The slow zone and the visible water both start past 70.
    G.place(69.3, 0, 0, 0)
    local edge = 0
    G.run(3, function()
        for _, p in pool do
            edge += if wet(p) then 1 else 0
        end
    end)
    assert(edge == 0, "water in front of the waterline")
    local seen, wide, far, landed = march(105, 60, "D", 3)
    assert(seen > 0 and landed >= 3, "no water around the feet on a flooded flank")
    assert(wide < 17, "footstep ring grows to " .. wide .. " studs")
    assert(far < 3.2, "a ring opens " .. far .. " studs away from any foot")

    -- Boss dive and surfacing.
    local function dive(x, z)
        G.place(-90, 60, x, z)
        G.run(1.5)
        G.e.state, G.e.untilAt, G.e.duration, G.e.radius, G.e.tx, G.e.tz = "Dive", G.s.t + 1e6, 1, 20, x, z
        local n = 0
        G.run(0.5, function()
            for _, p in pool do
                local c = p.CFrame.Position
                if wet(p) and math.abs(c.X - x) < 46 and p.Size.X < 0.2 and p.Size.Y > 14 then
                    n += 1
                end
            end
        end)
        G.e.state = "Chase"
        G.run(1.5)
        return n
    end
    G.s.mechs[1].hp = G.s.mechs[1].max
    assert(dive(0, 0) == 0, "a dive throws sea water over dry concrete")
    assert(dive(100, 66) > 0, "a dive in the flooded part makes no wave")
    print(("PASS water only past the waterline, rings within %.1f studs of a sole and %.0f wide at most"):format(far, wide))
end

-- 3. Effects that compare match time with match time.
do
    local G = Stage.game({ cinema = true })
    local fx = G.parts("Wake")
    local function count(colour)
        local n = 0
        for _, p in fx do
            if shown(p) and near(p.Color, hex(colour)) then
                n += 1
            end
        end
        return n
    end
    G.place(-60, 40, 0, 0)
    G.run(1)
    assert(count("64f9ef") == 0)
    G.m.counter = G.s.t + 1.2
    G.run(0.15)
    assert(count("64f9ef") > 4 and G.subs.subParry, "a perfect block shows nothing")
    G.run(1.5)
    G.s.hazard = { x = 30, z = 30, expire = G.s.t + 5 }
    G.run(1)
    assert(count("b4f846") > 0, "the acid pool does not bubble")
    -- Splash colour of a mission flood, dust on dry ground.
    G.s.hazard = nil
    G.s.flood = true
    G.place(110, 60, 0, 0)
    G.run(1.5)
    G.W.key("D", true)
    local splash, dust = 0, 0
    G.run(1.2, function()
        splash += count("58cbe8")
        dust += count("9bb2bf")
    end)
    G.W.key("D", false)
    assert(splash > 0 and dust == 0, "feet kick up dust under water")
    print("PASS perfect block, acid bubbles, splash under water and dust on land")
end

-- 4. Cockpit: the attack rings and the foe stay in sight.
do
    local G = Stage.game({ cinema = true })
    for _ = 1, #require("../src/client/CameraRig").modes() - 2 do -- from the low camera, the second one, to the last
        G.W.press("V")
        G.run(0.1)
    end
    assert(G.cam.FieldOfView == 76, "not in the cockpit")
    local frame = G.parts("Cockpit3DOverlay")
    local function hides(p, from, to)
        if (p.Transparency or 0) >= 0.45 then
            return false
        end
        local inv = p.CFrame:Inverse()
        local o, d = inv * from, inv:VectorToWorldSpace(to - from)
        local h, t0, t1 = p.Size / 2, 0, 0.98
        for _, axis in { "X", "Y", "Z" } do
            if math.abs(d[axis]) < 1e-9 then
                if math.abs(o[axis]) > h[axis] then
                    return false
                end
            else
                local a, b = (-h[axis] - o[axis]) / d[axis], (h[axis] - o[axis]) / d[axis]
                t0, t1 = math.max(t0, math.min(a, b)), math.min(t1, math.max(a, b))
                if t0 > t1 then
                    return false
                end
            end
        end
        return true
    end
    local tan = math.tan(math.rad(38))
    local function inView(p)
        local q = G.cam.CFrame:Inverse() * p
        return q.Z < -0.1 and math.abs(q.Y / q.Z) < tan and math.abs(q.X / q.Z) < tan * 16 / 9
    end
    local worst = 0
    for _, dist in { 18, 25, 35, 50, 80, 120 } do
        G.m.yaw = 0
        G.place(0, dist / 2, 0, -dist / 2)
        local eye, seen, lost = G.cam.CFrame.Position, 0, 0
        for _, ring in { { 0, -dist / 2, 24 }, { 0, -dist / 2, 38 }, { G.m.x, G.m.z, 23 }, { G.m.x, G.m.z, 30 } } do
            for a = 0, 355, 5 do
                local p = V(ring[1] + math.cos(math.rad(a)) * ring[3], 2.4, ring[2] + math.sin(math.rad(a)) * ring[3])
                if inView(p) then
                    seen += 1
                    for _, q in frame do
                        if hides(q, eye, p) then
                            lost += 1
                            break
                        end
                    end
                end
            end
        end
        for _, y in { 12, 16 } do
            for _, x in { -6, 0, 6 } do
                local p = V(x, y, -dist / 2)
                for _, q in frame do
                    assert(not (inView(p) and hides(q, eye, p)), "the cockpit frame covers the foe at " .. dist)
                end
            end
        end
        worst = math.max(worst, lost / seen)
        assert(lost / seen < 0.09, ("cockpit frame hides %.0f%% of the attack rings at %d studs"):format(lost / seen * 100, dist))
    end
    for _, p in G.chassis() do
        if shown(p) then
            local q = G.cam.CFrame:Inverse() * p.CFrame.Position
            assert(not (q.Z < -1 and math.abs(q.X / q.Z) < 0.35 and math.abs(q.Y / q.Z) < 0.35), "own chassis fills the window")
        end
    end
    -- A punch swings the pilot's own arm across the window. The rings must show through it.
    for _, fist in { "Right", "Left" } do
        G.place(0, 15, 0, -15)
        G.act(fist)
        local swung = false
        G.run(1, function(i)
            swung = swung or G.m.action == fist
            if i % 4 == 0 then
                local eye = G.cam.CFrame.Position
                for a = 0, 350, 10 do
                    local p = V(G.m.x + math.cos(math.rad(a)) * 30, 2.4, G.m.z + math.sin(math.rad(a)) * 30)
                    if inView(p) then
                        for _, q in G.chassis() do
                            assert(not hides(q, eye, p), "the arm covers the attack ring during " .. fist)
                        end
                    end
                end
            end
        end)
        assert(swung, "no punch to look at")
    end
    -- A rematch starts outside again.
    local old = G.s
    assert(G.cam.FieldOfView == 76, "the check below needs the cockpit to be on")
    G.s.t = 5000 -- far past every time limit
    G.run(0.5)
    assert(old.status ~= "Play", "the match did not end")
    G.act("Again")
    G.run(6)
    assert(G.server.s ~= old and G.server.s.status == "Play" and G.server.s.t > 1, "no rematch")
    assert(G.cam.FieldOfView ~= 76, "cockpit still on in the rematch")
    print(("PASS cockpit frame hides at most %.1f%% of the attack rings, never the foe"):format(worst * 100))
end

-- 5. The closing ring of a telegraph runs with time, not with network frames.
do
    local G = Stage.game()
    G.place(0, 60, 0, 0)
    G.e.state, G.e.attack, G.e.duration, G.e.radius, G.e.tx, G.e.tz = "Wind", "Rush", 2, 23, 0, 30
    G.e.untilAt = G.s.t + 2
    G.run(0.2)
    local ring
    for _, p in G.W.parts do
        if math.abs(p.Size.X - 0.2) < 1e-6 and p.CFrame.Position.Y > 2.5 and p.CFrame.Position.Y < 2.55 then
            ring = p
        end
    end
    assert(ring, "closing ring not found")
    local last, moved, jump = ring.Size.Y, 0, 0
    G.run(1, function()
        G.e.untilAt = math.max(G.e.untilAt, G.s.t + 0.1)
        local d = last - ring.Size.Y
        moved += if d > 0 then 1 else 0
        jump = math.max(jump, d)
        last = ring.Size.Y
    end)
    assert(moved >= 58 and jump < 46 / 2 / 60 * 2.5, ("closing ring moved in %d of 60 frames, largest step %.2f"):format(moved, jump))
    print(("PASS telegraph closes in %d of 60 frames"):format(moved))
end

-- 6. Cinematics give way to the fight and to the pilot's settings.
do
    local function intro(over)
        return Stage.game({ cinema = not (over and over.lite), start = 1.1 })
    end
    -- The launch takes half a second, so the match is a moment old here.
    local G = intro()
    assert(G.bars == true and G.cam.CFrame.Position.Y < 12, "no intro in Cinema")
    G.e.stun = 0
    G.e.state, G.e.attack, G.e.untilAt, G.e.duration, G.e.radius, G.e.tx, G.e.tz = "Wind", "Rush", G.s.t + 1.6, 1.65, 23, G.m.x, G.m.z
    G.run(0.15)
    assert(G.bars == false, "title bars stay up while the foe winds up")
    G.run(0.5)
    assert(G.cam.CFrame.Position.Y > 25, "camera does not return behind the shoulder")

    G = intro()
    G.W.press("E")
    G.run(0.05)
    assert(G.bars == false, "a key press must end the intro")

    G = intro()
    G.act("CinSkip")
    G.run(0.05)
    assert(G.bars == false, "Skip must end the intro")

    -- Holding G in the middle of the intro reaches the server.
    G = intro()
    G.m.heat = 100
    G.run(0.15)
    assert(G.m.window > G.s.t, "overheating did not open the emergency window")
    G.W.press("G")
    G.run(0.1)
    local sent = G.W.rep.Command.sent
    local hold = false
    for _, c in sent do
        hold = hold or c[3] == "Hold"
    end
    assert(hold and G.bars == false, "emergency hold lost behind the intro")

    G = intro({ lite = true })
    G.run(1, function()
        assert(G.bars ~= true, "title bars in Lite without the shots")
    end)

    G = Stage.game({ cinema = true, lobby = true })
    G.keys.settings.reduceFx = true
    G.hud.reload()
    assert(G.hud.reduceFx(), "setting not taken over")
    G.W.press("Return")
    G.run(3.5, function()
        assert(G.bars ~= true, "title bars with reduced motion")
    end)
    G.bind()
    G.e.stun = 1e9
    G.place(-60, 40, 0, 0)
    G.run(1)
    G.m.hit = G.s.t
    G.W.key("D", true)
    G.run(1, function()
        local up = G.cam.CFrame.UpVector
        local side = G.cam.CFrame.RightVector
        assert(math.abs(side.Y) < 1e-4 and up.Y > 0, "camera rolls with reduced motion")
        assert(math.abs(G.cam.FieldOfView - 58) < 0.01, "field of view moves with reduced motion")
    end)
    print("PASS intro yields to a wind-up, a key, Skip and G; no bars or camera motion in Lite and reduced motion")
end

-- 7. Coming back into a running match.
do
    local G = Stage.game({ cinema = true })
    G.s.breaks = 2
    G.place(-110, 90, 40, -30)
    local server, old = G.server, G.W.pilot
    server.leave(old)
    for _ = 1, 60 do
        server.beat(1 / 60)
    end
    G.m.x, G.m.z = -110, 90
    local H
    local W = Stage.play(server, 1, nil, function(w)
        local make = w.load("Hud")
        w.loaded.Hud = function(...)
            local hud = make(...)
            local bars = hud.setCinematic
            hud.setCinematic = function(on, ...)
                H.bars = H.bars or on
                return bars(on, ...)
            end
            return hud
        end
    end)
    H = { bars = false }
    W.press("L")
    local first
    for _ = 1, 150 do
        server.beat(1 / 60)
        W.run.render(1 / 60)
        if W.pilot.data and W.pilot.data.s then
            for _, p in W.parts do
                if p.Parent and not p.Parent.dead and p.Parent.Name == server.C.frames[G.m.frame].name then
                    first = first or p.CFrame.Position
                    local c = p.CFrame.Position
                    assert(math.sqrt((c.X - G.m.x) ^ 2 + (c.Z - G.m.z) ^ 2) < 12, "chassis glides in from the hangar after a rejoin")
                    break
                end
            end
        end
    end
    assert(W.pilot.data.s and first, "did not come back into the match")
    assert(H.bars == false, "a plate broken before the rejoin plays as a new moment")
    print("PASS rejoin: chassis in its place at once, no stale cinematic")
end

-- 8. Replay runs as smoothly as the match and leaves the camera and cinematics alone.
do
    local G = Stage.game({ cinema = true })
    G.place(-90, 90, 0, 0)
    G.W.key("D", true)
    G.run(4)
    G.W.key("D", false)
    G.run(4)
    G.s.status = "Loss"
    G.run(0.5)
    G.act("Replay")
    G.run(0.3)
    local body, last = G.chassis()[1], nil
    local moving, uneven = 0, 0
    G.run(6, function()
        assert(G.bars ~= true, "cinematic during a replay")
        local p = body.CFrame.Position
        if last then
            local v = math.sqrt((p.X - last.X) ^ 2 + (p.Z - last.Z) ^ 2) * 60
            if v > 24 then
                moving += 1
                uneven += if v > 36 then 1 else 0
            end
        end
        last = p
    end)
    assert(moving > 100, "nothing moves in the replay")
    assert(uneven / moving < 0.05, ("replay judders in %d of %d frames"):format(uneven, moving))
    print("PASS replay glides, no cinematic on top")
end

-- 9. Packets that arrive in the wrong order cannot pull the fight back.
do
    local G = Stage.game({ link = Stage.link({ ping = 0.1, jitter = 0.12, ordered = false, seed = 3 }) })
    G.place(-60, 90, 0, 0)
    G.W.key("D", true)
    G.run(1.2)
    local newest, stale, frames = 0, 0, 0
    G.painted = function(d)
        frames += 1
        stale += if d.s.t < newest then 1 else 0
        newest = math.max(newest, d.s.t)
    end
    local body, last, back = G.chassis()[1], nil, 0
    G.run(1.5, function()
        local p = body.CFrame.Position
        if last then
            local vx, vz = p.X - last.X, p.Z - last.Z
            back = math.max(back, -(vx * G.m.vx + vz * G.m.vz) / 30 * 60)
        end
        last = p
    end)
    assert(frames > 8 and stale == 0, stale .. " of " .. frames .. " frames showed an older state of the fight")
    assert(back < 3, "body drawn backwards at " .. back)
    print("PASS frames out of order never pull the chassis back")
end
