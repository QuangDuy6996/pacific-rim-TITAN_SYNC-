-- One pilot on a bad connection: real client, real Host, packets held up, lost, doubled or out of order.
-- Run: lune run tests/rc_net040 [clean | bad]      A model of a connection, not Studio and not a real network.
-- Remote events are reliable and ordered: a lost packet is sent again and holds back all behind it.
local Stage = require("./rc_stage")
local only = require("@lune/process").args[1]
local gKey = { KeyCode = Stage.rb.Enum.KeyCode.G, UserInputType = Stage.rb.Enum.UserInputType.Keyboard }

-- The longest time a walk was ordered while the server did not move the body and the picture did not move either. A share of the server's speed cannot see this: 0 is not less than 0.
local function idle(list)
    local long, now = 0, 0
    for _, f in list do
        now = if f.order and f.speed < 1 and f.moved < 1 then now + f.dt else 0
        long = math.max(long, now)
    end
    return long
end
do -- it has to see its own fault
    local function row(n, order, speed, moved) local l = {} for i = 1, n do l[i] = { order = order, speed = speed, moved = moved, dt = 1 / 60 } end return l end
    assert(idle(row(120, true, 0, 0)) > 1.9, "an ordered walk that stands still is not seen")
    assert(idle(row(120, false, 0, 0)) == 0 and idle(row(120, true, 20, 20)) == 0 and idle(row(120, true, 20, 0)) == 0, "a fault where there is none")
    local start = {} -- a heavy body gathers speed from a standstill: under 1 stud a second for the first tenth
    for i = 1, 120 do start[i] = { order = true, speed = i * 0.25, moved = i * 0.25, dt = 1 / 60 } end
    assert(idle(start) < 0.1, "gathering speed is taken for standing still")
end
local function pilot(o)
    local link, server = Stage.link(o), Stage.server()
    if o.double then
        -- Every command arrives twice, the second time a little later.
        local raw = server.raw
        server.raw = function(...)
            local again = table.pack(...)
            raw(...)
            table.insert(link.echo, { at = link.now + 0.05, fn = function()
                raw(table.unpack(again, 1, again.n))
            end })
        end
        link.echo = {}
        local pump = link.pump
        link.pump = function(dt)
            pump(dt)
            while link.echo[1] and link.echo[1].at <= link.now do
                table.remove(link.echo, 1).fn()
            end
        end
    end
    local G = Stage.game({ link = link, server = server, start = 5 })
    G.W.pilot.ping = o.ping
    G.s.convoy.state = "Idle" -- or the foe walks off to the road in the middle of the measurement
    local M, r = G.W.load("AnimMath"), { stop = 0, halt = 0, frames = 0 }
    local tick, halted = M.clockTick, false
    M.clockTick = function(c, dt, rate)
        local was = c.t
        local t = tick(c, dt, rate)
        halted = rate > 0 and t - was < 1e-6
        return t
    end
    local seen, age = nil, 0
    G.painted = function(d)
        if d.s then
            seen, age = d.s, 0
        end
    end

    -- Walking to and fro. The order must not run out while the key is down, the match clock must not stop.
    G.place(-60, 60, 0, -100)
    r.stuck = 0
    local walk = {}
    local body = G.chassis()[1]
    for leg = 1, 4 do
        local key = if leg % 2 == 1 then "D" else "A"
        G.W.key(key, true)
        G.run(1.6) -- it turns round through a standstill: that takes a heavy machine a moment
        local was = body.CFrame.Position
        G.run(3.2, function()
            local at = body.CFrame.Position
            -- Frozen: under 8 of the 29 studs a second of a full walk. A share of what the server walks just now, for a heavy machine is still gathering speed here.
            r.stuck += if (at - was).Magnitude * 60 < 8 / 29 * math.min(29, math.sqrt(G.m.vx ^ 2 + G.m.vz ^ 2)) then 1 else 0
            table.insert(walk, { order = G.m.dx ~= 0 or G.m.dz ~= 0, speed = math.sqrt(G.m.vx ^ 2 + G.m.vz ^ 2), moved = (at - was).Magnitude * 60, dt = 1 / 60 })
            was = at
            r.frames += 1
            r.stop += if G.m.dx == 0 and G.m.dz == 0 then 1 else 0
            r.halt += if halted then 1 else 0
        end)
        G.W.key(key, false)
    end

    r.idle = idle(walk)
    assert(r.idle < 0.25, `walk ordered for {r.idle} s while server and picture stand still`)

    -- One press, one strike.
    G.place(0, 11, 0, -11)
    r.pressed, r.struck = 0, 0
    local pending = false
    for i = 1, 12 do
        G.act(if i % 2 == 0 then "Left" else "Right")
        r.pressed += 1
        G.run(1.5, function()
            G.e.hp, G.m.heat = G.e.max, 0
            G.e.x, G.e.z = G.m.x, G.m.z - 22
            r.struck += if G.m.pending and not pending then 1 else 0
            pending = G.m.pending
        end, 30)
    end

    -- Q when the ring on the pilot's own screen has 0.2 s left.
    local answered, stats = 0, G.s.stats[1]
    G.e.stun, G.e.immune, G.e.ready, G.m.cover = 0, 0, G.s.t + 1, true
    r.asked = 0
    G.run(24, function()
        age += 1 / 30
        G.m.hp, G.e.hp, G.m.energy, G.e.evadeAt = G.m.max, G.e.max, 100, 1e9
        G.e.ready, G.e.blocks = math.min(G.e.ready, G.s.t + 0.6), 0 -- one blow after another, none of them unblockable
        local e = seen.enemy
        if e.state == "Wind" and not e.unblockable and e.untilAt ~= answered and e.untilAt - seen.t - age < 0.2 then
            answered = e.untilAt
            r.asked += 1
            G.W.press("Q")
        end
    end, 30)
    r.parry = stats.parry

    -- The emergency hold as the HUD shows it: see the window, press, let go when the ring is full.
    G.e.stun = 1e9
    G.run(2, nil, 30)
    G.m.heat, G.m.used, G.m.hot, G.m.retry = 100, false, false, 0
    local down, up = false, false
    G.run(5, function()
        local m = seen.mechs[1]
        if not down and m.window > seen.t then
            down = true
            G.W.uis.InputBegan.fire(gKey, false)
        elseif down and not up and m.stableAt and seen.t >= m.stableAt then
            up = true
            G.W.uis.InputEnded.fire(gKey, false)
        end
    end, 30)
    r.saved = G.m.used
    print(("     %3.0f ms, mat %.0f%%%s: mat lenh di %.1f%%, dong ho dung %.1f%%, hinh khung %.1f%%, ra don %d/%d, do hoan hao %d/%d, giu G %s, dung yen khi co lenh %.2f s"):format(
        o.ping * 1000, (o.loss or 0) * 100, if o.double then ", goi lap" elseif o.ordered == false then ", dao thu tu" else "",
        r.stop / r.frames * 100, r.halt / r.frames * 100, r.stuck / r.frames * 100, r.struck, r.pressed, r.parry, r.asked, tostring(r.saved), r.idle))
    return r
end

for _, net in if only == "bad" then {} else {
    { ping = 0, jitter = 0 }, { ping = 0.05, jitter = 0.01 }, { ping = 0.15, jitter = 0.03 }, { ping = 0.25, jitter = 0.05 },
} do
    local r = pilot(net)
    assert(r.stop == 0 and r.halt == 0 and r.stuck == 0, "walk or clock stops at " .. net.ping)
    assert(r.struck == r.pressed, "a strike went missing at " .. net.ping)
    assert(r.asked > 5 and r.parry >= r.asked - 1, "good parries lost at " .. net.ping)
    assert(r.saved, "emergency hold failed at " .. net.ping)
end
if only ~= "bad" then
    print("PASS 0, 50, 150 and 250 ms: steady orders and clock, every press one strike, parry and emergency hold as drawn")
end
if only == "clean" then
    return
end

for _, seed in { 3, 7 } do
    local r = pilot({ ping = 0.25, jitter = 0.05, loss = 0.03, seed = seed })
    assert(r.stop == 0, "one lost packet stops the walk")
    assert(r.halt / r.frames < 0.01, "one lost packet stops the clock")
    assert(r.stuck / r.frames < 0.04, "one lost packet freezes the chassis on screen")
    assert(r.struck == r.pressed and r.saved, "a lost packet cost a strike or the emergency hold")
end
do
    local r = pilot({ ping = 0.15, jitter = 0.03, loss = 0.03, double = true })
    assert(r.struck == r.pressed and r.saved and r.stop == 0, "a doubled packet acted twice")
    -- The engine never does this. Late commands are dropped, none may act twice.
    r = pilot({ ping = 0.15, jitter = 0.03, loss = 0.03, ordered = false })
    assert(r.struck <= r.pressed and r.stop == 0, "out of order commands acted twice")
end
print("PASS 3% loss at 250 ms, doubled and overtaken packets: no lost walk, no second strike")
