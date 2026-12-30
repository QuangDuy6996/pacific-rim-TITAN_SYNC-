-- The test arena: every machine against every foe, Solo and Dual, on dry land and in the sea, whole or with something broken off, with a pilot who drops out while he
-- holds G, with a foe that takes hold. 22 s of a real match on the server's rules for each, and every blow is read and answered the way a client does it.
-- lune run tests/arena060 [part] [parts]      Simulated: no engine, no network. Prints the seed of whatever fails.
local Lib, Stage, process = require("../tools/mech_run050"), require("./rc_stage"), require("@lune/process")
local C = require("../src/shared/Config")
local R = require("../src/server/Reactor")(C)
local Impact = require("../src/shared/Impact")
local I = Impact(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), Impact, require("../src/shared/Blocks"))
local Answer, World = Lib.load("MechAnswer"), Lib.load("CombatWorld")
local React = Lib.load("ReactMoves")
local Kaiju, Beast, Mech = Lib.load("KaijuReact"), Lib.load("KaijuMoves"), Lib.load("MechMoves")
local V = Stage.rb.Vector3.new
local part, parts = tonumber(process.args[1]) or 1, tonumber(process.args[2]) or 1
local MECHS, FOES = { "Gipsy", "Striker", "Atlas", "Hunter" }, { "Leatherback", "Otachi", "Otachi" }
local fails, count, runs = 0, 0, 0
local label = ""
local sum = { blows = 0, taken = 0, falls = 0, kneels = 0, grabs = 0, loose = 0, arms = 0, cuts = 0, saved = 0, lost = 0, longest = 0, moves = {}, kinds = {} }
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 25 then print("FAIL", label, if type(what) == "function" then what() else what) end
    end
end
local HARM = { "whole", "ArmL", "ArmR", "KneeR", "foe Tail", "foe ArmL" }
local STORY = { "fight", "drop", "grab" }
local PLACE = { 1, 3, 6 } -- a street, a bay with water, a flooded town
local DT = 1 / 30
local function bad(n) return type(n) ~= "number" or n ~= n or math.abs(n) > 1e5 end

local function play(frame, foe, harm, dual, mode, story, seed)
    local r = seed
    local function roll() r = (r * 16807) % 2147483647 return r / 2147483647 end
    local s = B.new({ { frame = frame, kit = 0 } }, mode, seed)
    B.register(s, 1)
    if dual then B.register(s, 2) end
    s.serial, s.nextCrisis = 2, 1e9
    local m, e = s.mechs[1], s.enemy
    e.kind, e.max = foe, if foe == 3 then 5000 else 900
    e.hp, e.poiseMax = e.max, C.foes[foe].poise
    e.x, e.z, m.x, m.z = 0, -30, 0, 0
    local two, blowM, blowE, stand, tail = dual, "", "", "STABLE", nil
    local helpless, held, press, hold = 0, 0, 0.3, nil
    local broke, dropped = false, false
    local first = s.enemy
    for step = 1, 22 / DT do
        local t = s.t
        e = s.enemy
        if e ~= first then blowE, tail, first = e.blow or "", nil, e end -- the next one
        if s.status ~= "Play" then break end
        -- what this run is about
        if t > 3 and not broke then -- a dash or a shield may turn the first of these blows away: the next one comes with the next step
            broke = true
            m.hp = m.max * (if harm == "whole" or string.sub(harm, 1, 3) == "foe" then 0.7 else 0.4) -- an arm goes only when the hull is down to half
            if harm == "ArmL" or harm == "ArmR" or harm == "KneeR" then
                m.worn[string.gsub(harm, "Knee", "Leg")], m.cover, m.guard, m.boost, m.dash = 1, true, 0, 0, 0
                local where = B.where
                B.where = function() return (if string.sub(harm, -1) == "L" then "Left" else "Right") .. (if string.sub(harm, 1, 3) == "Arm" then "Forearm" else "Knee") end
                e.attack = "Rush"
                B.hurt(s, m, 20, true)
                B.where = where
                broke = (if string.sub(harm, 1, 3) == "Arm" then m.lost == harm else m.knee == "R") or m.hp <= 0
                check(broke or t < 4, function() return `after a second of blows {harm} still holds` end)
            elseif harm == "foe Tail" or harm == "foe ArmL" then
                m.target = if harm == "foe Tail" and C.foes[foe].tail then 3 else 2
                e.plates[m.target], e.worn = 0, if m.target == 3 then { Tail = 1 } else { ArmL = 1, ArmR = 1 }
            end
        end
        if story == "grab" and (math.abs(t - 6) < DT / 2 or math.abs(t - 14) < DT / 2) and e.hp > 0 then
            m.freeTill, m.hp, m.guard, m.dash, m.stand, m.sway, m.reel = 0, m.max, 0, 0, "STABLE", 0, 0
            e.x, e.z = m.x + math.sin(m.yaw) * 20, m.z - math.cos(m.yaw) * 20
            e.attack, e.state, e.stun, e.grabs, e.unblockable, e.feintAt = if foe == 1 or string.find(e.lost, "Tail") then "Gore" else "Lash", "Wind", 0, 0, false, 0
            e.duration, e.untilAt, e.tx, e.tz, e.radius = 1, t + 1, m.x, m.z, C.attacks[e.attack].radius
        end
        if story == "drop" and t > 8 and not dropped and m.hp > 0 then -- the reactor is about to give up and both hold on
            if not hold then
                m.used, m.window, m.attempt = false, t + 6, (m.attempt or 0) + 1
                hold = t
                B.act(s, 1, 1, if two then "Left" else "Solo", "Hold", 1, m.attempt)
                if two then B.act(s, 1, 2, "Right", "Hold", 1, m.attempt) end
            elseif t > hold + 0.4 then
                dropped = true
                B.detach(s, 1, 2)
                two = false
                check(m.releasePilot ~= 2 and m.stabilizer ~= 2, "somebody who left still holds the reactor")
                check(m.stabilizer == 1, "the one who stayed lost his hold with him")
            end
        elseif dropped and hold and m.hp > 0 then
            if m.stabilizer == 1 and m.stableAt and t >= m.stableAt then
                local answer = B.act(s, 1, 1, "Solo", "Release", 1, m.attempt)
                check(answer == "OK" and m.mode == "Critical" and m.used, function() return `the pilot who stayed cannot save the reactor: {answer}` end)
                sum.saved += 1
                hold = nil
            elseif m.stabilizer ~= 1 or t > hold + 7 then hold = nil end
        end
        -- the pilots: close in, strike, guard, dash, now and then stand still
        local dx, dz = e.x - m.x, e.z - m.z
        local far = math.max(0.1, math.sqrt(dx * dx + dz * dz))
        local go = if far > 24 then 1 elseif far < 12 then -0.7 else 0
        m.dx, m.dz = dx / far * go + (if far < 30 then -dz / far * 0.4 else 0), dz / far * go + (if far < 30 then dx / far * 0.4 else 0)
        if t > press then
            press = t + 0.14 + 0.5 * roll()
            local k = ({ "Left", "Right", "Left", "Right", "Guard", "Gun", "Pin", "Pull", "Dash", "Left", "Right", "Finish", "Burst" })[math.floor(roll() * 13) + 1]
            local held_ = I.readHold and I.readHold(e.grip)
            if held_ and held_.state == "HOLD" then k = if roll() < 0.5 then "Left" elseif roll() < 0.7 then "Right" else "Gun" end
            local seat, id = "Solo", 1
            if two then if C.right[k] then seat, id = "Right", 2 else seat = "Left" end end
            B.act(s, 1, id, seat, k, 1)
        end
        B.step(s, DT)
        t = s.t
        -- ---- what must always hold
        if bad(m.x) or bad(m.z) or bad(m.hp) or bad(e.x) or bad(e.z) or bad(e.hp) or bad(m.sway) or bad(m.yaw) then check(false, `no number at {t}: {m.x} {m.z} {m.hp} {e.x} {e.z} {e.hp} {m.sway}`) return end
        check(m.hp >= 0 and m.hp <= m.max + 1e-6 and e.hp <= e.max + 1e-6, function() return `{t}: {m.hp} of {m.max}, {e.hp} of {e.max}` end)
        check(math.abs(m.x) < 140 and math.abs(m.z) < 190, function() return `{t}: the machine left the field: {m.x} {m.z}` end)
        check(table.find(I.stands, m.stand) ~= nil, function() return `stand {m.stand}` end)
        if m.stand ~= stand then
            if m.stand == "FALLING" then sum.falls += 1 elseif m.stand == "KNEEL" then sum.kneels += 1 end
            check(not (stand == "GROUNDED" and m.stand ~= "RECOVERING" and m.hp > 0 and m.stand ~= "STABLE"), function() return `from {stand} to {m.stand}` end)
            stand = m.stand
        end
        local h = I.readHold and I.readHold(e.grip)
        local gripped = h ~= nil and h.state == "HOLD"
        if gripped and held == 0 then sum.grabs += 1 end
        if not gripped and held > 0 then sum.loose += 1 end
        held = if gripped then held + DT else 0
        check(held < 6, function() return `{t}: held for {held} s` end)
        check(not (gripped and m.catch ~= "" and e.stun > t and e.hp > 0 and m.pinned > t), function() return `{t}: both hold each other` end)
        helpless = if m.hp > 0 and not gripped and (I.down(m) or m.reel > t) then helpless + DT else 0
        sum.longest = math.max(sum.longest, helpless)
        check(helpless < 6, function() return `{t}: {helpless} s off its feet, {m.stand}` end)
        if string.find(e.lost, "Tail") then
            tail = tail or t
            if t > tail + 2.5 and e.state == "Wind" then check(e.attack ~= "Tail" and e.attack ~= "Lash", function() return `{t}: {e.attack} without a tail` end) end
        end
        -- ---- the client: every line can be read, has a motion that exists, and the world takes it
        for who, now in { m.blow or "", e.blow or "" } do
            local old = if who == 1 then blowM else blowE
            if now ~= old and now ~= "" then
                if who == 1 then blowM = now sum.taken += 1 else blowE = now sum.blows += 1 end
                local b = I.read(now)
                check(b ~= nil, function() return `{t}: unreadable: {now}` end)
                if b then
                    local name, side, soak
                    if who == 1 then name, side, soak = Answer.pick(b, { leg = m.leg, last = "", wet = mode == 3, wall = false, busy = m.pending }) else name, side, soak = Kaiju.pick(b, { last = "", dead = e.hp <= 0, busy = false }) end
                    check(name == nil or React.moves[name] ~= nil or (who == 1 and Mech[name] ~= nil) or Kaiju.moves[name] ~= nil or Beast[name] ~= nil, function() return `no motion {name}` end)
                    check((side == "L" or side == "R") and soak >= 0 and soak < 2, function() return `{name}: {side} {soak}` end)
                    if name then sum.moves[name] = (sum.moves[name] or 0) + 1 end
                    local a = if who == 1 then World.blow(b, V(b.px, b.py, -b.pz), { id = "foe", name = FOES[e.kind], size = if e.kind == 3 then 1.38 else 1 }, { id = "mech1", foe = false })
                        else World.blow(b, V(b.px, b.py, -b.pz), { id = "mech1", name = MECHS[frame] }, { id = "foe", foe = true }, m.lost)
                    check(a ~= nil and (World.payload(a) ~= nil or a.type == "GrappleStart"), function() return `the world does not hear of {a and a.type}` end) -- hands on a body break no house: the 060 world has no word for them
                    if a then
                        sum.kinds[a.type] = (sum.kinds[a.type] or 0) + 1
                        if who == 2 and m.lost ~= "" and b.kind == (if m.lost == "ArmL" then "Left" else "Right") then check(a.type == "ShoulderCollision" or a.type == "BladeImpact", function() return `a blow with an arm that is gone: {a.type}` end) end
                    end
                end
            end
        end
    end
    if m.lost ~= "" then sum.arms += 1 end
    if s.enemy.lost ~= "" then sum.cuts += 1 end
    if m.hp <= 0 then sum.lost += 1 end
end
local n = 0
for frame = 1, 4 do for foe = 1, 3 do for _, harm in HARM do for _, dual in { false, true } do for _, mode in PLACE do for _, story in STORY do
    n += 1
    if n % parts == part % parts then
        local seed = n * 7919 + 13
        label = `[{MECHS[frame]} {C.foes[foe].name} {harm} {if dual then "Dual" else "Solo"} mode {mode} {story} seed {seed}]`
        runs += 1
        local ok, why = pcall(play, frame, foe, harm, dual, mode, story, seed)
        if not ok then check(false, "broke: " .. tostring(why)) end
    end
end end end end end end
local moves, kinds = 0, {}
for _ in sum.moves do moves += 1 end
for k, v in sum.kinds do table.insert(kinds, `{k} {v}`) end
table.sort(kinds)
print(string.format("%d matches: %d blows given, %d taken, %d falls, %d kneels, %d holds (%d ended), %d arms lost, %d foes cut, %d reactors saved by the pilot who stayed, %d machines down, %d motions, longest off its feet or reeling %.1f s", runs, sum.blows, sum.taken, sum.falls, sum.kneels, sum.grabs, sum.loose, sum.arms, sum.cuts, sum.saved, sum.lost, moves, sum.longest))
print(table.concat(kinds, ", "))
print(string.format("%s arena060 %d/%d", if fails == 0 then "PASS" else "FAIL", count - fails, count))
if fails > 0 then process.exit(1) end
