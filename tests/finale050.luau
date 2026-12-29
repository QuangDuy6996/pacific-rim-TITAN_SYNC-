-- The end of a match without the engine: which scene is told, that the pictures are sound, that every scene ends and leaves nothing behind.
-- lune run tests/finale050        Logic only. How it looks is seen in Studio.
local Stage = require("./rc_stage")
local V, F = Stage.rb.Vector3.new, Stage.rb.CFrame.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 15 then print("FAIL", what) end
    end
end
local W = Stage.new()
local Finale = W.load("Finale")
check(Finale.kind("Win", 1) == "Victory", "a sound machine wins")
check(Finale.kind("Win", 0.2) == "HeavyVictory", "a broken machine wins and kneels")
check(Finale.kind("Loss", 0) == "Defeat", "no machine left")
check(Finale.kind("Loss", 0.6) == "Extraction", "the mission is lost, the machine is not")

-- The first picture of a win holds the whole machine, crest to sole, between the two bars (9.5% of the height each).
for _, size in { 0.9, 1, 1.12 } do
    local seen
    local test = Finale.new({ sound = function() return nil end, cam = function(cf, fov) seen = { cf, fov } end })
    test:start("Victory", { less = true })
    local actor = { ready = true, name = "Gipsy", size = size, x = 0, z = 0, loco = { yaw = 0, pose = { Head = F(0, 23 * size, 0), Torso = F(0, 16 * size, 0) } }, play = function() end }
    for _ = 1, 27 do
        test:step(0.1, actor, { x = 0, z = -26, ready = true })
        for _, y in { 0, 27.5 * size } do
            local p = seen[1]:PointToObjectSpace(V(0, y, 0))
            local up, side = p.Y / -p.Z / math.tan(math.rad(seen[2] / 2)), p.X / -p.Z / math.tan(math.rad(seen[2] / 2))
            check(math.abs(up) < 0.81 and math.abs(side) < 1.2, `the winner of size {size} is cut at height {y}: {up} {side}`)
        end
    end
    test:stop()
end

local shots, played, last = 0, {}, nil
local film = Finale.new({ sound = function() return nil end, cam = function(cf, fov)
    shots += 1
    last = cf
    local p, l = cf.Position, cf.LookVector
    check(p.X == p.X and p.Y == p.Y and p.Z == p.Z and l.X == l.X, "the camera is a number")
    check(p.Y > 1, "the camera stays above the ground")
    check(fov > 20 and fov < 80, "a lens")
end })
local function robot(name)
    return { ready = true, name = name, size = 1, x = 12, z = 30, loco = { yaw = 0.7, pose = { Head = F(12, 23, 30), Torso = F(12, 16, 30) } }, play = function(m) table.insert(played, m) end }
end
local function alive()
    local n = 0
    for _, p in W.parts do if not p.dead then n += 1 end end
    return n
end
for round = 1, 30 do
    for _, kind in { "Victory", "HeavyVictory", "Defeat", "Extraction" } do
        local short, foe = round % 3 == 0, if round % 5 == 0 then nil else { x = 18, z = 4 }
        table.clear(played)
        film:start(kind, { less = round % 2 == 0, short = short })
        local long, t = film.long, 0
        check(long >= 4 and long <= 12, `{kind} is {long} s`)
        while not film.over and t < 30 do
            film:step(1 / 30, robot(if round % 2 == 0 then "Gipsy" else "Atlas"), foe)
            t += 1 / 30
            if round % 7 == 0 and t > 1.5 then film:skip() end -- the pilot has seen enough
        end
        check(film.over, `{kind} ends`)
        check(math.abs(t - (if round % 7 == 0 then 1.5 else long)) < 0.1, `{kind} takes the time it says`)
        for _ = 1, 40 do film:step(1 / 30, robot("Gipsy"), foe) end -- the report is open; the picture goes on
        check(film.on, "the last picture stays behind the report")
        film:stop()
        check(not film.on and film.air == nil, "nothing flies on after it")
        if round % 7 ~= 0 then
            check((kind == "Victory" or kind == "HeavyVictory" or kind == "Extraction") == (#played > 0), `{kind} moves the machine`)
        end
    end
end
check(shots > 3000, "pictures were taken")
check(alive() == 0, `no part is left over: {alive()}`)

-- the room in the head: one or two pilots, gone without a trace
local Cockpit, most = W.load("CockpitSet"), 0
for round = 1, 12 do
    local two, less = round % 2 == 0, round % 3 == 0
    local room = Cockpit.new(F(0, 420, 0), two, less)
    most = math.max(most, alive())
    check(#room.people == (if two then 2 else 1), "as many people as pilots")
    for t = 0, Cockpit.long, 1 / 30 do
        local p, l, fov = room:step(t)
        check(p.X == p.X and l.Y == l.Y and (p - l).Magnitude > 1 and fov > 30 and fov < 70, "a picture inside")
    end
    for _, w in room.people do
        check(#w.bits > 20, "a figure of parts where there is no model")
        for _, b in w.bits do check(b.p.CFrame.Position.Y > 419 and b.p.CFrame.Position.Y < 429, "the pilot stands in the room") end
    end
    room:Destroy()
    check(alive() == 0, "the room is gone")
end
check(most < 520, `the room has {most} parts`)

-- the server names the map the film shows; the client lays out the map of the mission: they have to agree
local Config, Meta = W.load("Config"), W.load("WorldMeta")
for mode = 1, 9 do check(Config.map[mode] == Meta.mapForMode(mode), `mission {mode} has one map`) end
print(string.format("%d pictures, %d parts made, %d still in the world", shots, #W.parts, alive()))
print(string.format("finale050: %d/%d", count - fails, count))
if fails > 0 then error("finale050 failed") end
