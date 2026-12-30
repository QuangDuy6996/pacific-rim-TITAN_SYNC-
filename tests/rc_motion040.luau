-- Movement as the pilot sees it: the body glides between network frames instead of jumping with them.
-- Run: lune run tests/rc_motion040      Real Host, Battle, Play and Rig over a stand-in engine. Not a frame rate test.
local Stage = require("./rc_stage")
local function watch(G, seconds, rate)
    local body, cam = G.chassis()[1], G.W.workspace.CurrentCamera
    local speeds, xs = {}, {}
    local last
    G.run(seconds, function()
        local p = body.CFrame.Position
        if last then
            table.insert(speeds, math.sqrt((p.X - last.X) ^ 2 + (p.Z - last.Z) ^ 2) * (rate or 60))
        end
        last = p
        local rel = (cam.CFrame:Inverse() * body.CFrame).Position
        table.insert(xs, rel.X / -rel.Z * 540 / math.tan(math.rad(cam.FieldOfView) / 2))
    end, rate)
    local sum = 0
    for i = 3, #xs do
        sum += (xs[i] - 2 * xs[i - 1] + xs[i - 2]) ^ 2
    end
    return math.min(table.unpack(speeds)), math.max(table.unpack(speeds)), math.sqrt(sum / (#xs - 2))
end

do
    for _, cinema in { false, true } do
        local text = {}
        local G = Stage.game({ cinema = cinema })
        for _, way in { { "W", 0, 130, 0, -20 }, { "D", -60, 90, 0, 0 }, { "S", 0, 40, 0, 0 }, { "A", 60, 90, 0, 0 } } do
            G.place(way[2], way[3], way[4], way[5])
            G.W.key(way[1], true)
            G.run(2.6) -- a heavy machine walks for most of a second, then runs up to speed: Config tune.fight.gather, runAfter
            local lo, hi, rough = watch(G, 1.4)
            G.W.key(way[1], false)
            G.run(0.6)
            table.insert(text, ("%s %.0f-%.0f"):format(way[1], lo, hi))
            assert(lo > 27 and hi < 33, ("%s: body drawn at %.1f to %.1f studs/s, server walks 30"):format(way[1], lo, hi))
            assert(rough < 0.5, way[1] .. ": body shakes on screen " .. rough)
        end
        print(("PASS steady walk in %s, studs/s on screen: %s"):format(if cinema then "Cinema" else "Lite", table.concat(text, ", ")))
    end
end

do
    -- Walls, sudden stops, the foe's flank and dashes: no shooting past the place the server holds.
    local G = Stage.game()
    local body = G.chassis()[1]
    G.place(100, 60, 100, -40)
    G.W.key("D", true)
    local past = 0
    G.run(3, function()
        past = math.max(past, body.CFrame.Position.X - 138)
    end)
    G.W.key("D", false)
    assert(G.m.x > 137.9, "did not reach the wall")
    assert(past < 0.9, "drawn through the wall by " .. past)
    G.place(-60, 60, 0, 60)
    G.W.key("W", true)
    local close = 1e9
    G.run(3, function()
        close = math.min(close, math.abs(body.CFrame.Position.X))
    end)
    G.W.key("W", false)
    assert(close > 14.6, "drawn inside the foe: " .. close)
    G.run(1)
    local p = body.CFrame.Position
    assert(math.abs(p.X - G.m.x) < 0.8 and math.abs(p.Z - G.m.z) < 0.8, "does not settle where the server stands")
    G.place(-90, 60, 60, 60)
    G.W.key("W", true)
    G.run(0.2)
    G.W.press("LeftShift")
    local top, back, prev = 0, 0, nil
    G.run(0.9, function()
        local q = body.CFrame.Position
        if prev then
            top = math.max(top, (q.X - prev.X) * 60)
            back = math.max(back, (prev.X - q.X) * 60)
        end
        prev = q
    end)
    G.W.key("W", false)
    assert(top > 60 and top < 125, "dash drawn at " .. top)
    assert(back < 4, "body slides back after a dash at " .. back)
    print(("PASS wall %.2f studs past, foe kept %.1f away, settles on the server's spot, dash drawn at %.0f studs/s"):format(past, close, top))
end

do
    -- Bad connections and uneven rendering. The body may drift in pace, it may not run back or stand still.
    for _, net in {
        { name = "50 ms", ping = 0.05, jitter = 0.01 },
        { name = "150 ms", ping = 0.15, jitter = 0.03 },
        { name = "250 ms, 3% mat goi", ping = 0.25, jitter = 0.05, loss = 0.03, wide = true },
    } do
        local G = Stage.game({ link = Stage.link({ ping = net.ping, jitter = net.jitter, loss = net.loss, seed = 7 }) })
        G.place(-60, 90, 0, 0)
        G.W.key("D", true)
        G.run(2.6)
        local lo, hi, rough = watch(G, 1.4)
        G.W.key("D", false)
        print(("     mang %s: than may %.0f-%.0f studs/s, rung %.2f px/khung^2"):format(net.name, lo, hi, rough))
        if not net.wide then
            assert(lo > 20 and hi < 40 and rough < 1, "uneven motion at " .. net.name)
        else
            -- A packet sent again holds everything up for 375 ms: the body waits, then catches up slower than a dash.
            assert(hi < 100, "lurches at " .. net.name)
        end
    end
    for _, rate in { 30, 144 } do
        local G = Stage.game({ cinema = true })
        G.place(-60, 90, 0, 0)
        G.W.key("D", true)
        G.run(2.6, nil, rate)
        local lo, hi = watch(G, 1.4, rate)
        G.W.key("D", false)
        assert(lo > 26 and hi < 34, ("%d Hz: body drawn at %.1f to %.1f"):format(rate, lo, hi))
    end
    print("PASS even motion at 50 and 150 ms, 30 and 144 Hz")
end

do
    -- Render steps no engine should send, in the middle of a fight.
    local G = Stage.game({ cinema = true })
    for i, dt in { 0, -1, 0 / 0, 5, math.huge, 1e-9, 1 / 60 } do
        for _ = 1, 20 do
            G.server.beat(1 / 60)
            G.W.run.render(dt)
        end
        local p = G.chassis()[1].CFrame.Position
        assert(p.X == p.X and p.Magnitude < 1e4, "chassis lost after dt " .. dt)
        local c = G.W.workspace.CurrentCamera
        assert(c.CFrame.Position.X == c.CFrame.Position.X and c.FieldOfView == c.FieldOfView, "camera lost after dt " .. dt)
    end
    print("PASS odd render steps keep chassis and camera in place")
end
