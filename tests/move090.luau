-- Heavy movement as the directive for 0.9.0 asks it, measured on the server's own motion and on the body that is drawn. lune run tests/move090 [print]
local Lib = require("../tools/mech_run050")
local C = require("../src/shared/Config")
local I = require("../src/shared/Impact")(C)
local B = require("../src/server/Battle")(C, require("../src/server/Reactor")(C), require("../src/server/Enemy"), require("../src/server/Boss"), function() return I end, require("../src/shared/Blocks"))
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local MECHS = require("../src/client/MechActs").mechs
local DT = 1 / 60

-- drive(frame, plan, long): plan(t, m, e) moves the stick and the foe; gives one row a frame
local function drive(frame, plan, long)
    local s = B.new({ { frame = frame, kit = 0 } }, 1, 7, nil, "HaLong")
    B.register(s, 1)
    s.nextCrisis, s.serial = 1e9, 2
    local m, e = s.mechs[1], s.enemy
    m.freeTill = 1e9
    m.x, m.z = 0, 0
    local L, rows, start = nil, {}, s.t
    for i = 1, long / DT do
        local t = i * DT
        e.ready, e.untilAt, e.state, e.hp = 1e9, 1e9, "Chase", e.max
        plan(t, m, e)
        B.step(s, DT)
        plan(t, m, e)
        L = L or Loco.new(Lib.spec(MECHS[frame]), Styles[MECHS[frame]], Lib.scale, m.x, m.z, -m.yaw)
        L.hurt.L = if m.leg < 25 then 0.8 else 0
        local pose = L:step(DT, { x = m.x, z = m.z, yaw = -m.yaw })
        local steps = 0
        for _, ev in L.events do if ev.kind == "step" then steps += 1 end end
        table.clear(L.events)
        rows[i] = { t = t, x = m.x, z = m.z, v = math.sqrt(m.vx ^ 2 + m.vz ^ 2), yaw = m.yaw, steps = steps, hip = pose.Pelvis, chest = pose.Torso, L = L.limbs[1], up = { L.limbs[1].swing, L.limbs[2].swing }, foot = { L.limbs[1].pos, L.limbs[2].pos }, lean = L.pitch.x }
    end
    return rows, L
end
local function between(rows, a, b)
    local at = {}
    for _, r in rows do if r.t > a and r.t < b and r.steps > 0 then table.insert(at, r.t) end end
    return if #at > 1 then (at[#at] - at[1]) / (#at - 1) else 0, #at
end
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
for frame = 1, #MECHS do
    if not MECHS[frame] then continue end
    local top = C.frames[frame].speed
    local run = { near = {}, far = {}, lame = {} }
    for key, gap in { near = 24, far = 150, lame = 23 } do -- the foe keeps this far ahead
        local rows = drive(frame, function(t, m, e)
            m.dx, m.dz = 0, if t < 5 then -1 else 0
            if key == "lame" then m.leg = 20 end -- a wounded leg carries less: the heavy step of the directive
            if m.z < -110 then m.z += 150 end
            e.x, e.z = m.x, m.z - gap
        end, 9)
        local r = run[key]
        r.first = 0
        for _, q in rows do if q.steps > 0 then r.first = q.t break end end
        r.step = between(rows, if key == "lame" then 1 else 2.5, 5)
        r.v = rows[math.floor(4.9 / DT)].v
        r.half, r.full = 0, 0
        for _, q in rows do
            if r.half == 0 and q.v > 0.5 * r.v then r.half = q.t end
            if r.full == 0 and q.v > 0.9 * r.v then r.full = q.t end
        end
        r.stop, r.rest = 0, 0
        local last = nil
        for _, q in rows do
            if q.t > 5 then
                if last and math.abs(q.z - last) < 20 then r.stop += math.abs(q.z - last) end
                last = q.z
                if q.v > 0.5 then r.rest = q.t - 5 end
            end
        end
    end
    local turn = drive(frame, function(t, m, e)
        m.dx, m.dz = 0, 0
        e.x, e.z = m.x, m.z + (if t < 2 then -60 else 60)
    end, 8)
    local yaw0, done, feet, hipFirst, chestLast, moved = turn[math.floor(2 / DT)].yaw, 0, 0, 0, 0, 0
    local from = turn[math.floor(2 / DT)].hip.Position
    for _, q in turn do
        if q.t > 2 then
            feet += q.steps
            moved = math.max(moved, (q.hip.Position - from).Magnitude)
            if done == 0 and math.abs(q.yaw - yaw0) > math.rad(176) then done = q.t - 2 end
        end
    end
    local n = MECHS[frame]
    check(run.near.step > 0.88 and run.near.step < 1.5, `{n} walks beside its foe in steps of {run.near.step} s`)
    check(run.far.step > (if n == "Striker" then 0.42 else 0.55) and run.far.step < 0.95, `{n} runs in steps of {run.far.step} s`) -- Striker: short legs at 39 studs a second
    check(run.lame.step >= 1.25 and run.lame.step <= 2, `{n} drags a wounded leg in steps of {run.lame.step} s`)
    check(run.far.v > 0.97 * top, `{n} still reaches its full speed: {run.far.v}`)
    check(run.near.half < 0.4, `{n} answers the stick late: {run.near.half} s`)
    check(run.far.full < 2.1, `{n} needs {run.far.full} s to run`)
    check(run.near.stop > 2.5 and run.far.stop > 1.7 * run.near.stop, `{n} stops in {run.near.stop} and {run.far.stop} studs`)
    check(done > 1.8 and done < 3 and feet >= 4 and moved > 1, `{n} turns round in {done} s, {feet} steps, hips {moved}`)
    print(string.format("%-8s top %2d | near: %4.1f st/s step %.2f s first %.2f half %.2f full %.2f stop %.1f st in %.2f s | far: %4.1f st/s step %.2f first %.2f half %.2f full %.2f stop %.1f st in %.2f s | 180: %.2f s, %d steps, hips move %.1f",
        MECHS[frame], top, run.near.v, run.near.step, run.near.first, run.near.half, run.near.full, run.near.stop, run.near.rest, run.far.v, run.far.step, run.far.first, run.far.half, run.far.full, run.far.stop, run.far.rest, done, feet, moved))
end
print(`move090: {count - fails} of {count} right`)
assert(fails == 0)
