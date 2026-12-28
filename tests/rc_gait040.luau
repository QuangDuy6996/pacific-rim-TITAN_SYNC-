-- Foot planner: planted feet never slide, whatever the facing, the direction of travel or the frame time.
-- Run: luau tests/rc_gait040.luau      Pure arithmetic, not a frame rate or engine test.
local M = require("../src/client/AnimMath")
local G = require("../src/client/Gait")(M)
local C = require("../src/shared/Config")
local SIZE = { 1, 0.92, 1.07, 1.02, 0.95, 1.04 }
local function setup(id)
    return G.setup(M.profile(id), C.frames[id].speed, SIZE[id])
end
local function deg(v)
    return v * math.pi / 180
end

-- Walks one chassis and checks the rules that hold in every frame. path(t) returns vx, vz, yaw, wide, boosted.
local function walk(id, seconds, dtOf, path, each)
    local set, g = setup(id), G.new()
    local x, z, t, n = 0, 0, 0, 0
    local kept = { [-1] = {}, [1] = {} }
    local stat = { slid = 0, moved = 0, reach = 0, hop = 0, both = 0, frames = 0, air = 0, path = 0 }
    while t < seconds do
        n += 1
        local dt = dtOf(n)
        local vx, vz, yaw, wide, boosted = path(t)
        x += vx * dt
        z += vz * dt
        t += dt
        stat.path += math.sqrt(vx * vx + vz * vz) * dt
        G.step(g, set, x, z, yaw, vx, vz, wide or 0, boosted == true, 1, false, dt)
        stat.frames += 1
        if not g.feet[-1].planted and not g.feet[1].planted then
            stat.air += 1
        end
        for _, side in { -1, 1 } do
            local f, k = g.feet[side], kept[side]
            for _, v in { f.x, f.z, f.yaw, f.lift, f.pitch } do
                assert(v == v and math.abs(v) < 1e6, "foot is not finite")
            end
            assert(f.lift >= 0 and f.lift <= set.lift * 1.05 + 1, "lift out of range " .. f.lift)
            if f.planted then
                assert(f.lift == 0, "planted foot is off the ground")
                if k.planted then
                    stat.slid += math.sqrt((f.x - k.x) ^ 2 + (f.z - k.z) ^ 2) + math.abs(f.yaw - k.yaw)
                end
                stat.reach = math.max(stat.reach, math.sqrt((f.x - x) ^ 2 + (f.z - z) ^ 2))
            end
            if k.lift then
                stat.hop = math.max(stat.hop, math.abs(f.lift - k.lift) / math.max(dt, 1e-3))
            end
            k.planted, k.x, k.z, k.yaw, k.lift = f.planted, f.x, f.z, f.yaw, f.lift
        end
        if each then
            each(g, set, x, z, yaw, t)
        end
    end
    return stat, g, set, x, z
end
local function steady()
    return 1 / 60
end

do
    local rows = {}
    for id = 1, 6 do
        local speed = C.frames[id].speed
        for _, share in { 1, 0.6, 0.37 } do
            local first
            for _, face in { 0, 90, 180, 270 } do
                for _, travel in { 0, 45, 90, 135, 180, 225, 270, 315 } do
                    local way = deg(face + travel)
                    local vx, vz = math.sin(way) * speed * share, -math.cos(way) * speed * share
                    local s, g, set = walk(id, 6, steady, function()
                        return vx, vz, deg(face)
                    end)
                    assert(s.slid == 0, ("frame %d facing %d travel %d: planted foot slid %.3f"):format(id, face, travel, s.slid))
                    assert(s.reach < set.reach + set.spread, "leg over-reached " .. s.reach)
                    local rate = g.falls / 6
                    assert(rate > 0.9 and rate < 2.75, ("frame %d takes %.2f steps a second"):format(id, rate))
                    -- Same walk seen from the chassis, whichever way it faces.
                    if travel == 0 then
                        first = first or g.falls
                        assert(math.abs(g.falls - first) <= 1, "the gait depends on the compass")
                    end
                    if face == 0 and share == 1 and travel % 90 == 0 then
                        rows[#rows + 1] = ("%d:%.1f/s %d%%"):format(travel, rate, s.air / s.frames * 100)
                    end
                end
            end
        end
        print(("     khung %d  huong di: so buoc moi giay, ti le hai chan roi dat   %s"):format(id, table.concat(rows, "   ")))
        table.clear(rows)
    end
    print("PASS planted feet stay put for 6 frames, 4 facings, 8 directions of travel, 3 speeds")
end

do
    -- Landing ahead of the hip and leaving behind it by the same amount, right foot opposite the left.
    local speed = C.frames[1].speed
    local set = setup(1)
    local down, up = {}, {}
    local was = { [-1] = true, [1] = true }
    walk(1, 8, steady, function()
        return 0, -speed, 0
    end, function(g, _, x, z, _, t)
        for _, side in { -1, 1 } do
            local f = g.feet[side]
            if t > 2 and f.planted ~= was[side] then
                table.insert(if f.planted then down else up, { side = side, ahead = z - f.z, at = t })
            end
            was[side] = f.planted
        end
    end)
    for i, d in down do
        assert(math.abs(d.ahead - set.stride) < 1.2, "foot landed " .. d.ahead .. " ahead")
        assert(i == 1 or d.side == -down[i - 1].side, "the same foot landed twice in a row")
    end
    for _, u in up do
        assert(math.abs(u.ahead + set.stride) < 1.2, "foot left " .. u.ahead)
    end
    print(("PASS even stride: lands %.1f ahead, leaves %.1f behind, %d alternating steps"):format(down[4].ahead, -up[4].ahead, #down))
end

do
    -- Starting, stopping, reversing, turning on the spot, dashing and bracing.
    local slowest = 0
    for id = 1, 6 do
        local speed = C.frames[id].speed
        local quiet, calm, rest = 0, 0, 0
        local s, g, set, x, z = walk(id, 12, steady, function(t)
            local v = 0
            if t > 0.5 and t < 2 then
                v = speed * math.min(1, (t - 0.5) * 8)
            elseif t >= 2 and t < 3 then
                v = speed * math.exp(-(t - 2) * 8)
            elseif t >= 4 and t < 5 then
                v = -speed
            end
            local yaw = if t > 6 and t < 7.5 then (t - 6) * 2 else if t >= 7.5 then 3 else 0
            local boosted = t > 9 and t < 9.26
            if boosted then
                v = 88
            elseif t >= 9.26 and t < 10 then
                v = 88 * math.exp(-(t - 9.26) * 8)
            end
            return math.sin(yaw) * v, -math.cos(yaw) * v, yaw, if t > 11 then 0.45 else 0, boosted
        end, function(g, _, _, _, _, t)
            if t > 2 and t < 4 and not (g.feet[-1].planted and g.feet[1].planted) then
                rest = t - 2
            end
            if t > 3.6 and t < 4 then
                quiet = math.max(quiet, if g.feet[-1].planted and g.feet[1].planted then 0 else 1)
            end
            if t > 9.05 and t < 9.25 then
                assert(not g.feet[-1].planted and not g.feet[1].planted and g.air, "feet on the ground during a dash")
            end
            if t > 11.9 then
                calm = math.max(calm, if g.feet[-1].planted and g.feet[1].planted then 0 else 1)
            end
        end)
        assert(s.slid == 0, "a planted foot slid while changing pace: " .. s.slid)
        assert(quiet == 0 and calm == 0, "feet still restless long after stopping")
        assert(rest < 1.25, ("frame %d stands still only %.2f s after letting go"):format(id, rest))
        slowest = math.max(slowest, rest)
        for _, side in { -1, 1 } do
            local f = g.feet[side]
            local hx, hz = x + math.cos(3) * side * set.spread, z + math.sin(3) * side * set.spread
            assert(math.sqrt((f.x - hx) ^ 2 + (f.z - hz) ^ 2) < 1.9 * set.size, "stance did not come back under the hips")
            assert(math.abs(M.wrapAngle(f.yaw - 3)) <= 0.36, "foot does not face with the hips")
        end
    end
    print(("PASS start, stop (%.2f s to stand still), reverse, turn on the spot, dash and brace without a sliding foot"):format(slowest))
end

do
    -- A foot that carries the weight must not be left far behind while the chassis gathers speed, at any pace.
    local worst, what = 0, ""
    for id = 1, 6 do
        for way = 0, 315, 45 do
            for case = 0, 7 do
                local share, wide = ({ 1, 0.6, 0.34, 0.2 })[case % 4 + 1], if case > 3 then 0.45 else 0 -- wide on guard
                local speed, v, last = C.frames[id].speed * share, 0, 0
                local dx, dz = math.sin(deg(way)), -math.cos(deg(way))
                walk(id, 2.5, steady, function(t)
                    v += (speed - v) * 8 / 60 -- how the server speeds a chassis up
                    last = t
                    return dx * v, dz * v, 0, wide
                end, function(g, set, x, z)
                    for _, side in { -1, 1 } do
                        local f = g.feet[side]
                        local behind = ((x - f.x) * dx + (z - f.z) * dz) / set.stride
                        if f.planted and behind > worst then
                            worst, what = behind, ("frame %d travel %d at %.0f studs/s after %.2f s"):format(id, way, speed, last)
                        end
                    end
                end)
            end
        end
    end
    assert(worst < 1.25, ("a foot is left %.2f strides behind: %s"):format(worst, what))
    print(("PASS gathering speed: the standing foot is never left more than %.2f strides behind"):format(worst))
end

do
    -- Frame times no engine should send, a stall, a teleport and a value that is not a number.
    local speed = C.frames[1].speed
    local odd = { 0, -1, 0 / 0, 1e-9, 1 / 240, 1 / 15, 0.1, 5, math.huge, 1 / 60 }
    local set, g = setup(1), G.new()
    local x = 0
    for i = 1, 4000 do
        local dt = odd[i % #odd + 1]
        x += speed * (if dt > 0 and dt < 0.2 then dt else 0)
        G.step(g, set, x, 0, 0.3, speed, 0, 0, i % 97 == 0, if i % 5 == 0 then 0.55 else 1, i % 211 == 0, dt)
        for _, side in { -1, 1 } do
            local f = g.feet[side]
            assert(f.x == f.x and f.z == f.z and f.yaw == f.yaw and f.lift == f.lift and f.pitch == f.pitch, "not a number after dt " .. dt)
            assert(math.abs(f.x - x) < 30 and f.lift < 4, "foot ran away")
        end
    end
    local falls = g.falls
    G.step(g, set, x + 200, 50, 1, 0, 0, 0, false, 1, false, 1 / 60)
    assert(g.feet[1].planted and math.abs(g.feet[1].x - x - 200 - math.cos(1) * set.spread) < 1e-6, "teleport left the feet behind")
    assert(g.falls == falls, "teleport counted as a footstep")
    G.step(g, set, 0 / 0, 0, 0, 0, 0, 0, false, 1, false, 1 / 60)
    G.step(g, set, x + 200, 50, 1, 0 / 0, 0 / 0, 0, false, 1, false, 1 / 60)
    assert(g.feet[1].x == g.feet[1].x and g.legYaw == g.legYaw and g.phase == g.phase, "a bad position reached the feet")
    -- 30 and 144 Hz walk the same way as 60.
    local counts = {}
    for _, rate in { 30, 60, 144 } do
        local s, h = walk(1, 10, function()
            return 1 / rate
        end, function()
            return 0, -speed, 0
        end)
        assert(s.slid == 0, "slid at " .. rate .. " Hz")
        table.insert(counts, h.falls)
    end
    assert(math.max(table.unpack(counts)) - math.min(table.unpack(counts)) <= 1, "rhythm depends on frame rate " .. table.concat(counts, " "))
    print("PASS odd frame times, stall, teleport, not a number, 30/60/144 Hz")
end

do
    -- Match clock: uneven and late frames, slow practice, a new match, a stall.
    local seed = 5
    local function random()
        seed = (seed * 16807) % 2147483647
        return seed / 2147483647
    end
    for _, rate in { 1, 0.5 } do
        local c, now, wall, queue, nextSend = M.clockNew(), 0, 0, {}, 0
        local lastT, sum, n, slowest = 0, 0, 0, 1
        for i = 1, 60 * 20 do
            wall += 1 / 60
            now += rate / 60
            if wall >= nextSend then
                nextSend = wall + 1 / 12
                table.insert(queue, { at = wall + 0.05 + random() * 0.04, stamp = math.floor(now * 30) / 30 })
            end
            local t = M.clockTick(c, 1 / 60, rate)
            while queue[1] and queue[1].at <= wall do
                M.clockFrame(c, table.remove(queue, 1).stamp)
                t = c.t
            end
            if i > 60 then
                assert(t >= lastT, "match time ran backwards")
                assert(t >= c.stamp and t <= c.stamp + M.lead + 1e-9, "match time left the newest frame")
                slowest = math.min(slowest, (t - lastT) * 60 / rate)
                sum += now - t
                n += 1
            end
            lastT = t
        end
        assert(slowest >= 0.49, "match time stood still")
        assert(sum / n < 0.08 * rate + 0.02, "match time trails by " .. sum / n)
    end
    local c = M.clockNew()
    M.clockFrame(c, 80)
    M.clockFrame(c, 0.1)
    assert(c.t == 0.1, "a new match keeps the old clock")
    for _ = 1, 600 do
        M.clockTick(c, 1 / 60, 1)
    end
    assert(math.abs(c.t - 0.1 - M.lead) < 1e-9, "clock runs away while nothing arrives")
    M.clockTick(c, 0 / 0, 1)
    M.clockTick(c, math.huge, 1)
    assert(c.t == c.t and c.t < 1, "a bad step broke the clock")
    print("PASS match clock: never back, never ahead by more than 0.2 s, half speed, stall, new match")
end

do
    -- A foe that is shoved, charges, stops and dives is never drawn past where it has been.
    local k, x, stamp, seen = M.trailNew(), 0, 0, 0
    local far, near, moved, lastX = -1e9, 1e9, 0, nil
    for i = 1, 600 do
        local t = i / 60
        if i % 5 == 0 then
            stamp = t
            if i == 100 then
                x += 7
            elseif i == 200 then
                x += 14
            elseif i >= 300 and i < 325 then
                x += 10
            end
            seen = x
        end
        M.trailStep(k, seen, 0, 0, 0, stamp, t, 1 / 60)
        far, near = math.max(far, k.x - x), math.min(near, k.x)
        if lastX then
            assert(k.x >= lastX - 1e-9, "a shoved foe springs back")
            moved = math.max(moved, k.x - lastX)
        end
        lastX = k.x
    end
    assert(far < 1e-6 and near > -1e-6 and math.abs(k.x - x) < 1e-3, "foe drawn past its place by " .. far)
    assert(moved < 3, "foe jumps " .. moved .. " studs in one picture")
    M.trailStep(k, x + 90, 20, 1, 0, 10.1, 10.1, 1 / 60)
    assert(k.x == x + 90 and k.z == 20, "a dive should not streak across the harbour")
    M.trailStep(k, 0 / 0, 0, 0, 0, 10.2, 10.2, 1 / 60)
    M.trailStep(k, x, 0, 0, 0, 0.1, 0.1, 0 / 0)
    assert(k.x == k.x and k.z == k.z, "a bad position reached the foe")

    -- The chassis runs on between frames, but a shove it did not walk is not carried further.
    local c = M.trackNew()
    local px, most = 0, 0
    stamp = 0
    for i = 1, 300 do
        local t = i / 60
        if i % 5 == 0 then
            stamp = t
            if i == 150 then
                px += 9
            end
        end
        M.trackStep(c, px, 0, 0, 0, stamp, t, 1 / 60, 12, 0, 0)
        most = math.max(most, c.x)
    end
    assert(most <= 9 + 1e-6 and math.abs(c.x - 9) < 1e-2, "a shoved chassis overshoots to " .. most)
    print("PASS shoves, charges and dives never overshoot")
end
