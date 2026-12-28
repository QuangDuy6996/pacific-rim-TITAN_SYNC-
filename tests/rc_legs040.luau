-- The drawn legs of the real rig, not just the planner: soles, ankles, knees and arms.
-- Run: lune run tests/rc_legs040      Real Rig over a stand-in engine. Not a frame rate test.
local Stage = require("./rc_stage")
local rb = Stage.rb
local V, F = rb.Vector3.new, rb.CFrame.new
local function deg(v)
    return v * math.pi / 180
end

do
    local worst, deepest, widest = 0, 0, 0
    for id = 1, 6 do
        for _, face in if id <= 3 then { 0, 90, 180, 270 } else { 0, 90 } do
            for _, travel in if id == 1 then { 0, 45, 90, 180, 270 } else { 0, 90, 180 } do
                local W = Stage.new()
                local r, parts = W.rig(false, id)
                local soles, knees, fists = W.find(parts, 4.7, 2.1, 7), W.find(parts, 4, 3.5, 4.2), W.find(parts, 4.1, 3.6, 4.4)
                assert(#soles == 2 and #knees == 2 and #fists == 2, "rig parts not found")
                local size = soles[1].Size.X / 4.7
                local speed = W.load("Config").frames[id].speed
                local yaw, way = deg(face), deg(face + travel)
                local vx, vz = math.sin(way) * speed, -math.cos(way) * speed
                local ahead = V(math.sin(yaw), 0, -math.cos(yaw))
                local m, stamp = Stage.mech({ yaw = yaw, vx = vx, vz = vz, walk = speed }), 0
                local seen, slid, ground, arm, path = {}, 0, 0, 0, 0
                for f = 1, 240 do
                    local t = f / 60
                    if f % 5 == 1 then
                        m.x, m.z, m.step, stamp = vx * t, vz * t, speed * t / 6, t
                    end
                    -- The detail level changes under way and must not show in the pose.
                    local lod = if f < 120 then 0 elseif f < 160 then 1 elseif f < 200 then 2 else 0
                    r.draw(m, t, 1 / 60, lod, stamp)
                    if f > 45 then
                        path += speed / 60
                        for i, p in soles do
                            local h, edge = p.Size / 2, {}
                            for k, z in { -1, 1 } do
                                local a = (p.CFrame * F(-h.X, -h.Y, z * h.Z)).Position
                                local b = (p.CFrame * F(h.X, -h.Y, z * h.Z)).Position
                                edge[k] = (a + b) / 2
                                deepest = math.min(deepest, a.Y, b.Y)
                            end
                            local sole = (p.CFrame * F(0, -0.95 * size, 1.1 * size)).Position
                            local ankle = (knees[i].CFrame * F(0, -6.4 * size, 0)).Position
                            widest = math.max(widest, (ankle - sole).Magnitude / size)
                            local prev = seen[i]
                            if prev then
                                assert((sole - prev.sole).Magnitude < speed / 60 * 5.5 + 0.3, "a foot jumped at frame " .. f)
                                local k = if edge[1].Y < edge[2].Y then 1 else 2
                                if edge[k].Y < 0.05 * size and prev.edge[k].Y < 0.05 * size then
                                    ground += speed / 60
                                    slid += (V(edge[k].X, 0, edge[k].Z) - V(prev.edge[k].X, 0, prev.edge[k].Z)).Magnitude
                                end
                            end
                            seen[i] = { sole = sole, edge = edge }
                        end
                        local feet = (seen[1].sole - seen[2].sole):Dot(ahead)
                        arm += feet * (fists[1].CFrame.Position - fists[2].CFrame.Position):Dot(ahead)
                    end
                end
                worst = math.max(worst, slid / ground)
                assert(ground / path > 0.55, ("frame %d hardly touches the ground"):format(id))
                assert(slid / ground < 0.1, ("frame %d facing %d travel %d slides %.0f%% of its way"):format(id, face, travel, slid / ground * 100))
                if travel % 180 == 0 then
                    assert(arm < 0, ("frame %d facing %d travel %d swings arm and leg on the same side together"):format(id, face, travel))
                end
            end
        end
    end
    assert(deepest > -0.16, "sole sinks " .. deepest)
    assert(widest < 0.02, "ankle comes apart by " .. widest)
    print(("PASS drawn legs: slip at most %.1f%% of the way, sole at most %.2f studs under, ankles closed, arms opposite, detail switches invisible"):format(worst * 100, -deepest))
end

-- Nothing of the chassis cuts into the ground, whatever it is doing. The blades of a fallen Striker may.
do
    local deepest, what = 0, ""
    for _, id in { 1, 2, 3 } do
        for name, path in {
            strafe = function()
                return 30, 0, 0
            end,
            guard = function()
                return 12, 0, 0, { guard = 1e9 }
            end,
            vent = function()
                return 0, -18, 0, { mode = "Vent" }
            end,
            limp = function()
                return 0, -18, 0, { leg = 10 }
            end,
            dash = function(t)
                local on = t > 1 and t < 1.26
                return 0, if on then -108 else -30, 0, { dash = if on then 1.26 else 0 }
            end,
            turn = function(t)
                return 0, 0, t * 3
            end,
            wreck = function(t)
                return 0, if t < 1.1 then -30 else 0, 0, { hp = if t < 1.1 then 100 else 0 }
            end,
        } do
            local W = Stage.new()
            local r, parts = W.rig(false, id)
            local m, stamp, x, z = Stage.mech(), 0, 0, 0
            for f = 1, 200 do
                local t = f / 60
                local vx, vz, yaw, over = path(t)
                x += vx / 60
                z += vz / 60
                if f % 5 == 1 then
                    m.x, m.z, m.yaw, m.vx, m.vz, stamp = x, z, yaw, vx, vz, t
                    for k, v in over or {} do
                        m[k] = v
                    end
                end
                r.draw(m, t, 1 / 60, 0, stamp)
                for _, p in parts do
                    local blade = p.Size.Y > 9
                    if (p.Transparency or 0) < 0.8 and not blade then
                        local c, h = p.CFrame, p.Size / 2
                        local y = c.Position.Y - math.abs(c.RightVector.Y) * h.X - math.abs(c.UpVector.Y) * h.Y - math.abs(c.LookVector.Y) * h.Z
                        if y < deepest then
                            deepest, what = y, name .. " of frame " .. id
                        end
                    end
                end
            end
        end
    end
    assert(deepest > -0.6, ("a part sinks %.2f studs in %s"):format(-deepest, what))
    print(("PASS no part sinks more than %.2f studs in strafe, guard, vent, limp, dash, turn or wreck"):format(-deepest))
end

-- A pilot can go down at any moment of a step, with a foot in the air or far behind.
do
    local deepest, what = 0, ""
    for id = 1, 6 do
        for _, way in { 0, 90 } do
            for die = 1, 1.62, 0.125 do
                local W = Stage.new()
                local r, parts = W.rig(false, id)
                local dx, dz = math.sin(deg(way)), -math.cos(deg(way))
                local m, stamp, x, z = Stage.mech(), 0, 0, 0
                for f = 1, math.floor(die * 60) + 40 do
                    local t = f / 60
                    local alive = t < die
                    if alive then
                        x += dx / 2
                        z += dz / 2
                    end
                    if f % 5 == 1 then
                        m.x, m.z, stamp, m.hp = x, z, t, if alive then 100 else 0
                        m.vx, m.vz = if alive then dx * 30 else 0, if alive then dz * 30 else 0
                    end
                    r.draw(m, t, 1 / 60, 0, stamp)
                    if not alive then
                        for _, p in parts do
                            if (p.Transparency or 0) < 0.8 and p.Size.Y <= 9 then
                                local c, h = p.CFrame, p.Size / 2
                                local y = c.Position.Y - math.abs(c.RightVector.Y) * h.X - math.abs(c.UpVector.Y) * h.Y - math.abs(c.LookVector.Y) * h.Z
                                if y < deepest then
                                    deepest, what = y, ("frame %d down after %.2f s, travel %d"):format(id, die, way)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    assert(deepest > -1.1, ("a wreck sinks %.2f studs: %s"):format(-deepest, what))
    print(("PASS a wreck kneels on the ground whenever it goes down, at most %.2f studs under"):format(-deepest))
end

-- The first steps from a standstill: the hips stay up and the weight never hangs on a foot far behind.
do
    local low, fast, what, lowAt = 99, 0, "", ""
    for id = 1, 6 do
        for _, way in { 0, 45, 90, 180, 225 } do
            for _, share in { 1, 0.6, 0.34 } do -- full speed, on guard, on guard in the flood
                local W = Stage.new()
                local r, parts = W.rig(false, id)
                local size = ({ 1, 0.92, 1.07, 1.02, 0.95, 1.04 })[id]
                local hips = W.find(parts, 8.2, 3.1, 5.2)[1]
                local speed = W.load("Config").frames[id].speed * share
                local dx, dz = math.sin(deg(way)), -math.cos(deg(way))
                local m, stamp, x, z, v, was = Stage.mech(), 0, 0, 0, 0, nil
                for f = 1, 90 do
                    local t = f / 60
                    if t > 0.2 then
                        v += (speed - v) * 8 / 60 -- how the server speeds a chassis up
                    end
                    x += dx * v / 60
                    z += dz * v / 60
                    if f % 5 == 1 then
                        m.x, m.z, m.vx, m.vz, stamp = x, z, dx * v, dz * v, t
                    end
                    r.draw(m, t, 1 / 60, 0, stamp)
                    local y = hips.CFrame.Position.Y / size
                    if was then
                        if y < low then
                            low, lowAt = y, ("frame %d travel %d at %.0f studs/s"):format(id, way, speed)
                        end
                        if math.abs(y - was) * 60 > fast then
                            fast, what = math.abs(y - was) * 60, ("frame %d travel %d at %.0f studs/s"):format(id, way, speed)
                        end
                    end
                    was = y
                end
            end
        end
    end
    assert(low > 9, ("hips drop to %.1f: %s"):format(low, lowAt))
    assert(fast < 30, ("hips jerk at %.0f studs/s: %s"):format(fast, what))
    print(("PASS first steps: hips never below %.1f, moving at most %.0f studs/s"):format(low, fast))
end
