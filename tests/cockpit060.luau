-- The room in the head during a fight, without the engine: every machine move has an answer or a reason, nothing is left behind, nothing stands before the lens.
-- lune run tests/cockpit060        Logic only. How it looks is seen in Studio.
local Stage = require("./rc_stage")
local Lib = require("../tools/mech_run050")
local V, F, A = Stage.rb.Vector3.new, Stage.rb.CFrame.new, Stage.rb.CFrame.Angles
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 25 then print("FAIL", if type(what) == "function" then what() else what) end
    end
end
local W = Stage.new()
local Live, Room = W.load("CockpitLive"), W.load("CockpitSet")
local Moves, Pilot = Lib.load("MechMoves"), W.load("PilotMoves")
local function alive()
    local n = 0
    for _, p in W.parts do if not p.dead and p.Parent and p.Parent.Parent then n += 1 end end
    return n
end
-- every blow of a machine is a blow of its pilots
local idle, seen = {}, {}
for name, move in Moves do
    if type(move) == "table" and move.long then
        local k = Live.kind(name, move.contact)
        if k then
            check(Pilot.moves[k] ~= nil, `{name} asks for {k}, which nobody can do`)
            seen[k] = (seen[k] or 0) + 1
        elseif move.contact then table.insert(idle, name) end
    end
end
table.sort(idle)
print("blows the pilots only ride out:", table.concat(idle, " "))
for _, k in { "Punch", "Cannon", "Slash", "Grab", "Throw", "Finish", "Lever", "Land" } do check(seen[k] ~= nil, `nothing makes the pilots do {k}`) end

local seed = 11
local function dice()
    seed = (seed * 16807) % 2147483647
    return seed / 2147483647
end
local function blow(n, x, z, force) -- as the server writes it, see Impact.fields
    return table.concat({ n, 1, 1, "Slam", "Claw", "Chest", "HEAVY", "STABLE", "FULL", "hit", math.floor(force), 20, 0, 12, 0, 0, 12, 0, math.floor(x * 100) / 100, 0, math.floor(z * 100) / 100 }, ";")
end
local names = {}
for name, move in Moves do if type(move) == "table" and move.long and Live.kind(name, move.contact) then table.insert(names, name) end end
table.sort(names)
local before, most, slow = alive(), 0, 0
local fixed = {}
for round = 1, 4 do
    local dual, less = round % 2 == 0, round > 2
    local live = Live.new()
    local loco = { yaw = 0, phase = 0, duty = 0.6, limbs = { { side = -1, off = 0 }, { side = 1, off = 0.5 } }, pose = { Torso = F(0, 16, 0) }, action = nil }
    local actor = { ready = true, name = ({ "Gipsy", "Striker", "Atlas", "Hunter" })[round], loco = loco, gait = { moving = false, pace = 0, phase = 0 } }
    local m = { hp = 800, max = 800, guard = 0, energy = 100, heat = 0, sync = 60, mode = "Normal", od = 0, blow = "", arm = 100, leg = 100, chest = 100 }
    local cam, t, blows = F(0, 24, 0), 0, 0
    for n = 1, 60 * 14 do
        t += 1 / 60
        if n % 37 == 0 then
            local name = names[1 + math.floor(dice() * (#names - 0.001))]
            local move = table.clone(Moves[name])
            move.name = name
            loco.action = { move = move, t = 0, rate = 0.8 + dice() * 0.5, side = if dice() < 0.5 then "L" else "R" }
            actor.gait.moving, actor.gait.pace = dice() < 0.5, dice()
            m.guard = if dice() < 0.3 then t + 0.8 else 0
            m.heat, m.energy, m.sync = dice() * 100, dice() * 100, dice() * 100
            m.mode = ({ "Normal", "Critical", "Lock", "Vent" })[1 + math.floor(dice() * 3.99)]
            m.hp = 800 * dice()
        end
        if n % 53 == 0 then
            blows += 1
            m.blow = blow(blows, dice() * 2 - 1, dice() * 2 - 1, 20 + dice() * 60)
        end
        loco.phase = (loco.phase + 0.012) % 1
        loco.pose.Torso = F(0, 16, 0) * A(0.4 * math.sin(t), 0, 0.3 * math.sin(t * 0.7))
        cam = F(math.sin(t) * 30, 24, math.cos(t) * 30) * A(0.2 * math.sin(t * 2), t, 0)
        local began = os.clock()
        local shown = live:step(true, 1 / 60, cam, actor, m, dual, t, less, 1)
        slow = math.max(slow, if n > 5 then os.clock() - began else 0)
        check(shown, "the pilots are there")
        if n == 1 then
            for _, e in live.room.still do fixed[e[1]] = true end
        end
        if n % 21 == 0 then
            most = math.max(most, alive())
            check(#live.room.people == (if dual then 2 else 1), "as many people as pilots")
            check(blows == 0 or live.room.people[1].moves.pitch.x ~= 0, "a blow reaches the pilots")
            for _, p in W.parts do
                if not p.dead and p.Parent and p.Parent.Parent then
                    local q = cam:PointToObjectSpace(p.CFrame.Position)
                    check(q.X == q.X and q.Magnitude < 6.5, function() return `a part {q.Magnitude} studs from the lens` end)
                    -- a cone of 13 degrees straight ahead belongs to the foe; what is fixed to an arm may dip into its rim while that arm strikes, up to 6.5
                    local ahead = -q.Z
                    if ahead > 0.3 and p.Transparency < 0.9 then
                        local off = math.max(0, math.sqrt(q.X ^ 2 + q.Y ^ 2) - math.min(p.Size.X, p.Size.Y, p.Size.Z) / 2)
                        check(off / ahead > math.tan(math.rad(if fixed[p] then 13 else 6.5)), function() return `round {round}: something stands before the foe: {p.Size} at {q}` end)
                    end
                end
            end
        end
    end
    live:step(false, 1 / 60, cam, actor, m, dual, t, less, 1)
    check(alive() == before, `looking from outside: {alive() - before} parts still there`)
    live:step(true, 1 / 60, cam, actor, m, not dual, t, less, 1)
    check(#live.room.people == (if dual then 1 else 2), "the other pilot comes or goes")
    live:close()
    check(alive() == before, `closed: {alive() - before} parts left`)
end
-- the board shows what the server says about every part, the needles where the numbers are
do
    local MP = Lib.shared and Lib.shared("MechParts") or require("../src/shared/MechParts")
    local live = Live.new()
    local loco = { yaw = 0, phase = 0, duty = 0.6, limbs = {}, pose = { Torso = F(0, 16, 0) }, action = nil }
    local actor = { ready = true, name = "Gipsy", loco = loco, gait = { moving = false, pace = 0, phase = 0 } }
    local hurt = { LeftForearm = 30, RightKnee = 12, Head = 0 }
    local m = { hp = 800, max = 800, guard = 0, energy = 100, heat = 0, sync = 60, mode = "Normal", od = 0, blow = "", arm = 100, leg = 100, chest = 100, lost = "ArmR" }
    local cam = F(0, 24, 0)
    for n = 1, 90 do live:step(true, 1 / 60, cam, actor, m, true, n / 60, false, 1) end
    local seen = 0
    for _, f in live.room.figure do
        if f.side == "R" and f.arm then check(f.p.Transparency > 0.9, "a lost arm is still on the board") seen += 1 else check(f.p.Color == Room.levels[1], "a whole part is not shown whole") end
    end
    check(seen == 3, `{seen} pieces of the lost arm`)
    m.dmg = MP.pack(function(n) return hurt[n] or 100 end, function() return 0 end, function() return false end)
    live:step(true, 1 / 60, cam, actor, m, true, 1.6, false, 1)
    local white = 0
    for _, f in live.room.figure do if f.p.Color == Stage.rb.Color3.fromRGB(255, 255, 255) then white += 1 end end
    check(white == 3, `{white} parts light up where the blow went`)
    for n = 1, 90 do live:step(true, 1 / 60, cam, actor, m, true, 1.6 + n / 60, false, 1) end
    for _, f in live.room.figure do
        local n = f.names[1]
        if n == "LeftForearm" then check(f.p.Color == Room.levels[4], "a heavy wound is not shown as one")
        elseif n == "RightKnee" then check(f.p.Color == Room.levels[5], "a critical knee is not shown as one")
        elseif n == "Head" then check(f.p.Transparency > 0.9, "a head out of service is still lit") end
    end
    local function turned(i) local d = live.room.dials[i] return d.a end
    local full, cold = turned(1), turned(2)
    m.energy, m.heat = 0, 100
    for n = 1, 120 do live:step(true, 1 / 60, cam, actor, m, true, 4 + n / 60, false, 1) end
    check(full < -1.3 and turned(1) > 1.3 and cold > 1.3 and turned(2) < -1.3, function() return `needles: {full} to {turned(1)}, {cold} to {turned(2)}` end)
    -- a gun lights the room once, at the shot
    local calm = live.room.cold.Brightness
    loco.action = { move = { name = "PlasmaShot", contact = 0.3, long = 1 }, t = 0, rate = 1, side = "R" }
    local bright, when = calm, 0
    for n = 1, 50 do
        loco.action.t = n / 60
        live:step(true, 1 / 60, cam, actor, m, true, 6 + n / 60, false, 1)
        if live.room.cold.Brightness > bright then bright, when = live.room.cold.Brightness, n / 60 end
    end
    check(bright > calm * 2 and math.abs(when - 0.3) < 0.05, function() return `the shot is seen at {when}: {bright} instead of {calm}` end)
    loco.action = nil
    -- and in a quiet moment they look after their instruments
    local did = {}
    for n = 1, 60 * 20 do
        live:step(true, 1 / 60, cam, actor, m, true, 8 + n / 60, false, 1)
        for _, w in live.room.people do if w.moves.act then did[w.moves.act.name] = true end end
    end
    check(did.Look and did.Check, "nobody looks after the instruments")
    live:close()
end
check(Live.kind("ThrownIntoBuilding") == "Brace" and Live.kind("GetUpFromBack") == "Rise" and Live.kind("OverThrow", 0.8) == "Throw" and Live.kind("GroundKick", 0.45) == nil, "falls and throws are mixed up")
print(string.format("at most %d parts, slowest frame %.1f ms here", most, slow * 1000))
check(most < 560, `{most} parts`)
print(string.format("cockpit060: %d of %d right", count - fails, count))
if fails > 0 then error("cockpit060 failed") end
