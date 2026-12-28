-- The launch from Dock 07: locks that open around the feet, a frame that shows them, and a match that never waits.
-- Run: lune run tests/rc_launch040      Real Host, Battle and client modules over a stand-in engine, not Studio.
local Stage = require("./rc_stage")
local rb = Stage.rb
local V = rb.Vector3.new
local START = 0.55 -- seconds from the key press until the match is about 0.07 s old

local function bay(G)
    local list = G.parts("Dock")
    assert(#list > 10, "the bay was not built")
    return list
end
local function out(p)
    return p.CFrame.Position.Y > -60
end
local function any(list)
    for _, p in list do
        if out(p) then
            return true
        end
    end
    return false
end
-- Where a point lands on the screen, -1 to 1 both ways, nil behind the camera.
local function screen(G, at)
    local q = G.cam.CFrame:Inverse() * at
    if q.Z > -1 then
        return nil
    end
    local tan = math.tan(math.rad(G.cam.FieldOfView / 2))
    return q.X / -q.Z / tan * 9 / 16, q.Y / -q.Z / tan
end
local function framed(G, at, edge)
    local x, y = screen(G, at)
    return x ~= nil and math.abs(x) < edge and math.abs(y) < edge
end
local function ends(p)
    local list, h = {}, p.Size / 2
    for _, x in { -1, 1 } do
        for _, y in { -1, 1 } do
            for _, z in { -1, 1 } do
                table.insert(list, p.CFrame * V(x * h.X, y * h.Y, z * h.Z))
            end
        end
    end
    return list
end
-- Do two boxes overlap by more than the given depth? Separating axes over the six face directions.
local function cuts(a, b, depth)
    local pa, pb = ends(a), ends(b)
    for _, p in { a, b } do
        for _, axis in { p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector } do
            local a0, a1, b0, b1 = 1e9, -1e9, 1e9, -1e9
            for i = 1, 8 do
                local u, v = pa[i]:Dot(axis), pb[i]:Dot(axis)
                a0, a1, b0, b1 = math.min(a0, u), math.max(a1, u), math.min(b0, v), math.max(b1, v)
            end
            if math.min(a1, b1) - math.max(a0, b0) < depth then
                return false
            end
        end
    end
    return true
end

-- 1. The shot itself, for the built-in chassis, the hero meshes and the largest and smallest frames.
for _, case in { { 1, false }, { 1, true }, { 3, false }, { 2, false } } do
    local id, hero = case[1], case[2]
    local name = if hero then "hero" else "frame " .. id
    local G = Stage.game({ cinema = true, lobby = true, hero = hero })
    G.server.members[1].frame = nil
    if id ~= 1 then
        G.act("Frame", id)
        G.run(0.3)
    end
    G.W.press("Return")
    G.run(START)
    G.bind()
    if G.m.frame ~= id then
        G.m.frame = id -- not unlocked yet: only the drawn body matters here
        G.run(0.1)
    end
    local list = bay(G)
    assert(G.bars == true and any(list), name .. ": no launch shot")
    local made = G.W.made
    local shut, cleared, over, blow, wide, jump, last = nil, nil, nil, nil, 0, 0, nil
    G.run(3, function()
        local pos = G.cam.CFrame.Position
        if last then
            jump = math.max(jump, (pos - last).Magnitude)
        end
        last = pos
        local shown = any(list)
        if shown and not shut then
            shut = G.s.t
            local near = 1e9
            for _, p in list do
                if out(p) and p.CFrame.Position.Y < 6 then
                    near = math.min(near, (p.CFrame.Position - V(G.m.x, 3, G.m.z)).Magnitude)
                end
            end
            assert(near < 8, name .. ": the locks stand away from the feet")
        end
        if shown and G.s.t < 0.8 then
            -- Both ankles, both locks and the foe are in the picture while the locks open.
            assert(framed(G, V(G.m.x, 2.5, G.m.z), 0.92), name .. ": feet out of the picture")
            assert(framed(G, V(G.e.x, 9, G.e.z), 0.95), name .. ": foe out of the picture")
        end
        if shown then
            local touch = false
            for _, p in list do
                if out(p) then
                    for _, q in G.chassis() do
                        if (q.Transparency or 0) < 0.8 and q.Size.Z < 15 and cuts(p, q, 0.6) then
                            touch = true
                        end
                    end
                end
            end
            if not touch then
                cleared = cleared or G.s.t
            else
                wide += 1
                cleared = nil
            end
        end
        if G.bars == false and not over then
            over = G.s.t
        end
        if G.e.state == "Wind" and not blow then
            blow = G.s.t
        end
    end)
    assert(shut and over and over < 1.99, name .. ": the shot is still running when the foe may wind up")
    assert(cleared and cleared < 0.6, name .. ": a lock stays in the legs until " .. tostring(cleared))
    assert(not any(list), name .. ": the bay stays in the arena")
    assert(G.W.made == made, name .. ": the shot creates parts")
    assert(jump < 2.2, name .. ": the camera jumps " .. jump)
end
print("PASS launch shot: feet, locks and foe in frame, locks clear of the legs, over before the first wind-up")
