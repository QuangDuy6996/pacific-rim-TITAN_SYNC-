-- Real Host with several simulated pilots and no client: seats, dropouts, rejoins, stale packets.
-- Run: lune run tests/claude_dual040      Simulated, not a network test.
math.randomseed(11)
local fs, luau = require("@lune/fs"), require("@lune/luau")
local function signal()
    local s = { list = {} }
    function s:Connect(cb)
        table.insert(self.list, cb)
    end
    function s.fire(...)
        for _, cb in s.list do
            cb(...)
        end
    end
    return s
end
local function boot()
    local W = { members = {}, uuid = 0 }
    local players = { PlayerAdded = signal(), PlayerRemoving = signal() }
    function players:GetPlayers()
        return W.members
    end
    local remote, beat, frames = { OnServerEvent = signal() }, signal(), {}
    function frames:FireClient(p, d)
        p.data = d
        p.frames = (p.frames or 0) + 1
    end
    local ref = setmetatable({}, { __index = function(_, k)
        return { name = k }
    end })
    local rs = { Command = remote, Frame = frames, Titan = ref }
    local services = {
        Players = players, ReplicatedStorage = rs, RunService = { Heartbeat = beat },
        HttpService = { GenerateGUID = function()
            W.uuid += 1
            return "id" .. W.uuid
        end },
    }
    local game = { GetService = function(_, k)
        return services[k]
    end }
    local loaded = {}
    local env = {
        game = game,
        workspace = { FindFirstChild = function() end },
        script = { Parent = ref },
        task = {
            spawn = function(f, ...)
                f(...)
            end,
            wait = function()
                error("memory records must never yield")
            end,
        },
    }
    local function load(name, path)
        if loaded[name] == nil then
            loaded[name] = luau.load(fs.readFile(path), { debugName = name, environment = table.clone(env), injectGlobals = true })()
        end
        return loaded[name]
    end
    env.require = function(item)
        local name = item.name
        local m = load(name, if name == "Config" or (name == "MechParts" or name == "PrepPlan" or name == "Impact" or name == "Blocks") then "src/shared/" .. name .. ".luau" else "src/server/" .. name .. ".luau")
        if name == "Battle" then
            -- Keep the live match in reach of the test.
            return function(...)
                local B = m(...)
                local new = B.new
                B.new = function(...)
                    W.s = new(...)
                    return W.s
                end
                W.B = B
                return B
            end
        end
        return m
    end
    luau.load(fs.readFile("src/server/Host.server.luau"), { debugName = "Host", environment = env, injectGlobals = true })()
    W.C, W.P = loaded.Config, loaded.Profiles
    function W.join(id)
        local p = { UserId = id, DisplayName = "P" .. id, seq = 0, GetNetworkPing = function()
            return 0.05
        end }
        table.insert(W.members, p)
        players.PlayerAdded.fire(p)
        return p
    end
    function W.leave(p, silent)
        local i = table.find(W.members, p)
        if i then
            table.remove(W.members, i)
        end
        if not silent then
            players.PlayerRemoving.fire(p)
        end
    end
    function W.send(p, k, v, w, epoch, seq)
        p.seq = seq or p.seq + 1
        remote.OnServerEvent.fire(p, epoch or (p.data and p.data.epoch), p.seq, k, v or 0, w or 0)
    end
    W.raw = remote.OnServerEvent.fire
    function W.loop(seconds, each)
        for _ = 1, math.ceil(seconds * 30 - 1e-6) do
            beat.fire(1 / 30)
            if each then
                each()
            end
        end
    end
    return W
end
-- Two pilots in one chassis, seats Left and Right.
local function duo()
    local W = boot()
    local a, b = W.join(1), W.join(2)
    W.loop(0.5)
    W.send(a, "Seat")
    W.send(b, "Seat")
    W.send(b, "Seat")
    W.send(a, "Join")
    W.send(b, "Join")
    W.loop(6.5)
    assert(W.s and #W.s.mechs == 1 and a.data.seat == "Left" and b.data.seat == "Right", "pairing failed")
    W.s.nextCrisis = 1e9
    return W, a, b
end
local function safe(W)
    local m = W.s.mechs[1]
    W.s.enemy.ready, W.s.enemy.evadeAt = 1e9, 1e9
    m.x, m.z = W.s.enemy.x, W.s.enemy.z + 20
    return m, W.s.enemy
end
local function seats(W, a, b)
    W.loop(0.2)
    return a.data.seat, b.data.seat
end

do
    -- Roles really are split, and either survivor gets everything at once.
    local W, a, b = duo()
    local m = safe(W)
    W.send(a, "Right")
    W.send(b, "Left")
    W.send(b, "Guard")
    W.send(b, "Move", 1, 0)
    W.send(a, "Aim", 1, 0)
    assert(not m.pending and m.guard == 0 and m.dx == 0 and m.aim == 0, "a seat used the other one's controls")
    for _, stay in { "Left", "Right" } do
        W, a, b = duo()
        m = safe(W)
        local keep, gone = if stay == "Left" then a else b, if stay == "Left" then b else a
        W.leave(gone)
        -- Before any Heartbeat.
        W.send(keep, "Guard")
        assert(m.guard > W.s.t, stay .. " survivor cannot guard")
        W.send(keep, "Move", 1, 0)
        W.send(keep, "Aim", -0.5, 0)
        assert(m.dx == 1 and m.target == 2, stay .. " survivor cannot move or aim")
        W.loop(2)
        safe(W)
        W.send(keep, "Right")
        assert(m.pending and m.by == keep.UserId)
        W.loop(1.5)
        assert(keep.data.seat == "Solo" and not keep.data.dual and #W.s.mechs == 1)
        local back = W.join(gone.UserId)
        W.loop(1)
        local x, y = seats(W, keep, back)
        assert(x == stay and y ~= stay and y ~= "Solo" and keep.data.dual, stay .. " did not return to Dual: " .. x .. " " .. y)
    end
    print("PASS seats are exclusive, either survivor takes over before the next tick, Dual returns")
end
do
    -- Leaving in the middle of something.
    local W, a, b = duo()
    local m, e = safe(W)
    W.send(b, "Right")
    W.loop(0.9)
    W.send(b, "Right")
    assert(m.bufKey == "Right", "nothing queued")
    W.leave(b)
    local hits = W.s.stats[2].damage
    assert(m.bufKey == "", "leaver's press still queued")
    W.loop(1.5)
    assert(W.s.stats[2].damage == hits and not m.pending)
    -- Emergency: Right walks out while both hold, Left finishes alone.
    W, a, b = duo()
    m = safe(W)
    m.heat = 100
    W.loop(0.1)
    assert(m.window > 0)
    W.send(a, "Hold", m.attempt)
    W.send(b, "Hold", m.attempt)
    W.loop(0.6)
    W.leave(b)
    assert(m.stabilizer == 1 and not m.releasePilot)
    W.send(a, "Release", m.attempt)
    assert(m.used and m.mode == "Critical")
    -- Left walks out instead: nothing stays held, Right can start over.
    W, a, b = duo()
    m = safe(W)
    m.heat = 100
    W.loop(0.1)
    W.send(a, "Hold", m.attempt)
    W.loop(0.6)
    W.leave(a)
    assert(not m.stabilizer and m.ask == "", "G stuck after leaving")
    W.send(b, "Hold", m.attempt)
    W.loop(0.6)
    W.send(b, "Release", m.attempt)
    assert(m.used and m.mode == "Critical", "Right survivor cannot finish the emergency")
    print("PASS leaving mid-combo and mid-emergency, both seats")
end
do
    -- Leaving during the power vote and during a boss phase change.
    local W, a, b = duo()
    local s = W.s
    local m = safe(W)
    s.convoy.state = "Idle"
    s.wave, s.remaining, s.enemy.hp = 3, 1, 0
    W.loop(0.1)
    W.send(a, "Rail")
    W.send(b, "Pump")
    W.leave(b)
    W.send(a, "Rail")
    W.loop(2)
    b = W.join(2)
    W.loop(1)
    assert(b.data.vote == "Pump", "returning pilot lost their vote")
    W.send(b, "Rail")
    W.loop(11)
    assert(s.branch == "Rail" and s.rail and s.wave == 4)
    s.wave, s.remaining, s.enemy.hp = 4, 1, 0
    W.loop(3.8)
    assert(s.enemy.kind == 3)
    s.enemy.hp = s.enemy.max * 0.7 - 1
    W.leave(a)
    W.loop(0.1)
    assert(s.enemy.phase == 2 and b.data.seat == "Solo")
    a = W.join(1)
    W.loop(0.5)
    assert(s.enemy.phase == 2 and #s.mechs == 1 and s.mechs[1] == m)
    print("PASS leaving during the vote and a boss phase change")
end
do
    -- Leaving at the moment of victory: paid once, whatever they do next.
    local W, a, b = duo()
    local s = W.s
    safe(W)
    for i = 1, 5 do
        W.send(a, "Left")
        W.loop(1.2)
        W.send(b, "Right")
        W.loop(1.2)
    end
    s.wave, s.remaining, s.enemy.hp = 5, 1, 0
    W.leave(b)
    W.loop(0.1)
    assert(s.status == "Win")
    local vault = W.P.db.mem
    local first = vault["pilot:2"].credits
    assert(first >= 120 and vault["pilot:1"].credits == first, "unequal or missing pay " .. first)
    for _ = 1, 4 do
        b = W.join(2)
        W.loop(0.3)
        W.send(b, "Again")
        W.leave(b)
        W.loop(0.3)
    end
    assert(vault["pilot:2"].credits == first and vault["pilot:2"].wins == 1 and #vault["pilot:2"].items == 1, "paid twice")
    print("PASS leaving at the reward pays exactly once")
end
do
    -- Both drop within one frame, then both return to the same chassis.
    local W, a, b = duo()
    local s = W.s
    safe(W)
    W.send(a, "Move", 1, 0)
    W.leave(a)
    W.leave(b)
    W.loop(5)
    assert(s.mechs[1].dx == 0)
    a, b = W.join(1), W.join(2)
    W.loop(1)
    local x, y = seats(W, a, b)
    assert(W.s == s and x == "Left" and y == "Right", "pair lost: " .. x .. " " .. y)
    -- Fifteen quick reconnects leave one chassis, two pilots and no stuck seat.
    for i = 1, 15 do
        local old = if i % 2 == 0 then a else b
        local id = old.UserId
        -- The new session may arrive before the old one is reported gone.
        local new
        if i % 3 == 0 then
            new = W.join(id)
            W.leave(old)
        else
            W.leave(old)
            W.loop(0.1)
            new = W.join(id)
        end
        if i % 2 == 0 then
            a = new
        else
            b = new
        end
        W.loop(0.4)
        assert(#W.s.mechs == 1 and new.data.index == 1)
    end
    W.loop(1)
    x, y = seats(W, a, b)
    assert(x == "Left" and y == "Right" and #a.data.team == 2)
    print("PASS both drop at once, then fifteen reconnects")
end
do
    -- Packets from a previous session, match or sequence change nothing.
    local W, a, b = duo()
    local m = safe(W)
    local epoch = a.data.epoch
    W.leave(b)
    local new = W.join(2)
    W.loop(1)
    W.send(b, "Right", 0, 0, epoch, 900)
    assert(not m.pending, "old session still commands")
    W.send(new, "Right", 0, 0, epoch - 1)
    assert(not m.pending, "old match still commands")
    new.seq = 20
    W.send(new, "Aim", 0.5, 0)
    W.send(new, "Right", 0, 0, epoch, 20)
    W.send(new, "Right", 0, 0, epoch, 5)
    assert(not m.pending, "old sequence accepted")
    -- Rubbish never throws and never moves anything.
    local before = m.dx
    for _, bad in { 0 / 0, math.huge, -math.huge, "x", {}, true } do
        W.raw(new, epoch, bad, "Right", 0, 0)
        W.raw(new, epoch, 1000, bad, 0, 0)
        W.raw(new, epoch, 1000, "Move", bad, 0)
        W.raw(new, epoch, 1000, "Right", 0, bad)
        W.raw(new, bad, 1000, "Right", 0, 0)
    end
    W.raw(new)
    W.raw(new, epoch, nil, nil, nil, nil)
    W.raw(new, epoch, 1000, string.rep("A", 4000), 0, 0)
    W.raw({ UserId = 77 }, epoch, 1, "Right", 0, 0)
    W.loop(0.2)
    assert(not m.pending and m.dx == before)
    -- Lobby commands cannot reach into a match, match commands cannot reach the lobby.
    local frame = new.data.frame
    for _, k in { "Frame", "Kit", "Contract", "Tier", "Craft", "Join" } do
        W.send(new, k, 1)
    end
    W.loop(0.2)
    assert(new.data.frame == frame and W.s.mode == 1 and W.s.tier == 1)
    print("PASS stale sessions, matches, sequences and malformed packets are ignored")
end
do
    -- Rematch and Home: fresh chassis, the one who stays plays Solo.
    local W, a, b = duo()
    local s = W.s
    local m = safe(W)
    W.send(b, "Right")
    m.heat, m.sync, m.energy = 80, 60, 10
    s.core = 0
    W.loop(0.1)
    assert(s.status == "Loss")
    W.send(a, "Again")
    W.send(b, "Again")
    W.loop(4)
    assert(W.s ~= s and #W.s.mechs == 1, "no rematch")
    local n = W.s.mechs[1]
    assert(n.heat == 0 and n.sync == 0 and n.energy == 100 and not n.pending and n.bufKey == "" and not n.used)
    local x, y = seats(W, a, b)
    assert(x == "Left" and y == "Right")
    W.send(b, "Home")
    W.loop(0.3)
    assert(a.data.seat == "Solo" and a.data.index == 1 and b.data.index == 0)
    W.send(b, "Join")
    W.loop(1)
    assert(#W.s.mechs == 1 and b.data.index == 0, "joined a running match")
    print("PASS rematch starts clean, Home leaves the partner in Solo")
end
do
    -- Somebody's line drops while the foe holds the machine, while it flies, and while the machine throws the foe.
    local function grab(W)
        local s = W.s
        local m, e = s.mechs[1], s.enemy
        s.serial, s.convoy.state, m.freeTill, m.guard, m.dash, m.hp, m.yaw = math.max(2, s.serial), "Idle", 0, 0, 0, m.max, 0
        e.x, e.z = m.x, m.z - 20
        e.attack, e.state, e.stun, e.grabs, e.unblockable, e.feintAt = "Gore", "Wind", 0, 0, false, 0
        e.duration, e.untilAt, e.tx, e.tz, e.radius = 1, s.t + 1, m.x, m.z, W.C.attacks.Gore.radius
        for _ = 1, 60 do
            W.loop(1 / 30)
            if s.grip then return s, m, e end
        end
        error("the foe took no hold")
    end
    for _, who in { "Left", "Right", "both" } do
        for _, wait in { 0, 0.4 } do -- in the hold, and a little later
            local W, a, b = duo()
            local s, m, e = grab(W)
            W.loop(wait)
            if who ~= "Right" then W.leave(a) end
            if who ~= "Left" then W.leave(b) end
            if who ~= "both" and s.grip then
                local stay = if who == "Left" then b else a
                for i = 1, 12 do
                    W.send(stay, if i % 2 == 0 then "Left" else "Right")
                    W.loop(0.12)
                end
            end
            W.loop(6)
            assert(not s.grip and e.state ~= "Hold", who .. ": the hold never ends")
            assert(m.x == m.x and math.abs(m.x) < 500 and math.abs(m.z) < 500, "the machine left the field")
            if who ~= "Right" then a = W.join(1) end
            if who ~= "Left" then b = W.join(2) end
            W.loop(1)
            local x, y = seats(W, a, b)
            assert(s == W.s and x == "Left" and y == "Right", who .. ": seats lost " .. x .. " " .. y)
        end
    end
    local caught = 0
    for _, late in { 0.1, 0.45, 0.8, 1.2 } do
        local W, a, b = duo()
        local s = W.s
        local m, e = safe(W)
        e.stun, e.immune, s.convoy.state = 0, 0, "Idle"
        m.z, m.yaw = e.z + 22, 0
        W.send(b, "Pin")
        W.send(a, "Pin")
        W.loop(0.45)
        W.send(b, "Pull")
        W.send(a, "Pull")
        W.loop(late)
        if (m.toss or "") ~= "" or #s.town.flights > 0 then caught += 1 end
        W.leave(a)
        W.leave(b)
        W.loop(6)
        assert(#s.town.flights == 0 and e.x == e.x and math.abs(e.x) < 500 and math.abs(e.z) < 500, "a throw never lands")
        a = W.join(1)
        W.loop(1)
        assert(a.data.seat == "Solo" or a.data.seat == "Left", a.data.seat)
    end
    assert(caught >= 2, "only " .. caught .. " left in the middle of a throw")
    print("PASS leaving in the foe's hold, in a throw of one's own, alone and both at once")
end
do
    -- The film before the match: who leaves during it holds nobody back, and one alone starts nothing.
    for _, at in { 0.5, 4, 9 } do
        local W = boot()
        local a, b = W.join(1), W.join(2)
        W.loop(0.5)
        W.send(a, "Join", 3)
        W.send(b, "Join", 1)
        W.loop(at)
        assert(not W.s, "began during the film")
        W.leave(a)
        W.loop(12)
        assert(W.s and #W.s.mechs == 1 and b.data.seat == "Solo", at .. " s: the one who stayed still waits")
        a = W.join(1)
        W.loop(1)
        assert(a.data.seat == "" or a.data.seat == nil or #W.s.mechs == 1, "the leaver took a machine")
        W = boot()
        a = W.join(1)
        W.loop(0.5)
        W.send(a, "Join", 3)
        W.loop(at)
        W.leave(a)
        W.loop(50)
        assert(not W.s, at .. " s: a match for nobody")
        a = W.join(1)
        W.loop(0.5)
        W.send(a, "Join", 3)
        W.loop(3)
        W.send(a, "Prep", 1) -- skipped
        W.loop(6)
        assert(W.s and W.s.status == "Play" and a.data.seat == "Solo", "skipping does not begin the match")
    end
    -- Another battlefield is a matter of the lobby: a press in a match changes nothing.
    local W = boot()
    local a = W.join(1)
    W.loop(0.5)
    W.send(a, "Map", 2)
    W.loop(0.2)
    W.send(a, "Join")
    W.loop(6.5)
    local map = W.s.map
    assert(map and map ~= "Shanghai", tostring(map))
    W.send(a, "Map", 1)
    W.loop(0.5)
    assert(W.s.map == map and W.s.status == "Play")
    print("PASS leaving and skipping the film before the match, changing the map only in the lobby")
end
