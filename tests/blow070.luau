-- A punch becomes the motion the place calls for, and what strikes meets the body that is struck. Real server rules and the real motion code.
-- lune run tests/blow070 [Gipsy|Striker|Atlas|Hunter|server] [look]
local process, rb = require("@lune/process"), require("@lune/roblox")
local Lib = require("../tools/mech_run050")
local V, F, A = rb.Vector3.new, rb.CFrame.new, rb.CFrame.Angles
local part, look = process.args[1] or "all", process.args[2] == "look"
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 40 then print("FAIL", what) end
    end
end
local Loco, Moves, Reach = Lib.load("HeavyLocomotion"), Lib.load("MechMoves"), Lib.load("BlowReach")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local Acts, Math = Lib.load("MechActs"), Lib.load("AnimMath")
local C = require("../src/shared/Config")
local I = require("../src/shared/Impact")(C)
local MECHS = { "Gipsy", "Striker", "Atlas", "Hunter" }
local H = 1 / 60

-- one blow from its first frame to the walk back, at a distance the server allows
local function blow(name, kind, move, side, far, wind)
    local me = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
    local size = if kind == "Boss" then 1.38 else 1
    local spec = if kind == "Boss" then "Otachi" else kind or "Leatherback"
    local foe = Loco.new(Lib.spec(spec), Styles[spec], Lib.scale * size, 0, -far, math.pi)
    local tip = 0
    foe:step(H, { x = 0, z = -far, yaw = math.pi })
    for _, q in foe.hull.Head do tip = math.max(tip, -q.Z) end
    local ox, oz = Math.standOff(0, -far, math.pi, 0, 0, 2 + math.max(0, foe.pose.Head.Position.Z + far) + tip)
    local function both(x, z)
        foe:step(H, { x = ox, z = -far + oz, yaw = math.pi })
        me:step(H, { x = x, z = z, yaw = 0, wary = 1 })
    end
    for _ = 1, 70 do both(0, 0) end
    local r = Reach.new()
    me:play(Moves[move], wind, side)
    if kind then Reach.aim(r, me, foe) end
    local out = { gap = math.huge, jump = 0, step = 0, left = 0, at = 0 }
    local last = {}
    local contact = nil
    for n = 1, math.ceil((wind + 2.6) / H) do
        local x, z = Reach.step(r, H, me, foe, 0, 0, 0)
        both(x, z)
        out.step = math.max(out.step, -z)
        out.left = math.sqrt(x * x + z * z)
        for j, cf in me.pose do
            if not string.find(j, "Turbine") and not string.find(j, "Blade") and not string.find(j, "Sword") and not string.find(j, "^%a+%d_") and not string.find(j, "^Panel") then -- fingers and shutters go with the hand
                local fast = if last[j] then (cf.Position - last[j]).Magnitude / H else 0
                if fast > out.jump then out.jump, out.who = fast, `{j} at {math.round(n * H * 100) / 100}` end
                last[j] = cf.Position
            end
        end
        for _, q in me.limbs do
            local foot = me.pose[q.foot]
            out.under = math.min(out.under or 0, (foot * (V(0, 0, q.ball.Z) - q.ankle)).Y, (foot * (q.heel - q.ankle)).Y)
        end
        local a = me.action
        if a and a.hit and not contact then
            contact = n
            out.at = n * H
            for _, limb in { "Torso", "Head", "Waist", "Shoulder_L", "Shoulder_R", "Pelvis", "Thigh_L", "Thigh_R" } do
                local cf = foe.pose[limb]
                if cf and foe.hull[limb] then
                    local p = Reach.edge(me, Moves[move], side)
                    local hand = me.pose["Hand_" .. side].Position
                    for k = if Moves[move].blade and me.rest["Blade_" .. side] then 0.3 else 1, 1.6, 0.2 do -- a blade cuts with its whole length
                        if k > 1.01 and not Moves[move].blade then break end
                        local p = if k == 1 then p else hand:Lerp(p, k)
                        local q = Reach.nearest(foe.hull[limb], cf:PointToObjectSpace(p))
                        out.gap = math.min(out.gap, (cf * q - p).Magnitude)
                    end
                end
            end
        end
    end
    return out
end

for i, name in MECHS do
    if part == "all" or part == name then
        local list = {}
        for _, key in { "Left", "Right" } do
            for chain = 1, 3 do
                local move, side = Acts.act(name, key, chain)
                list[move .. side] = { move, side, 18, 38 }
            end
            for why, row in I.forms[i] do
                if why ~= "Down" then
                    local move, side = row[if key == "Left" then 1 else 2], if key == "Left" then "L" else "R"
                    check(Moves[move] ~= nil, `{name} {why}: there is no {move}`)
                    list[move .. side] = list[move .. side] or { move, side, if why == "Close" then 16 elseif why == "Run" then 22 else 18, if why == "Close" then 19 elseif why == "Side" then 30 else 38 }
                end
            end
        end
        for _, e in list do
            local all = ""
            local near = if Moves[e[1]].body then 4.4 elseif Moves[e[1]].limb == "Knee" or Moves[e[1]].limb == "Elbow" then 3.4 else 2.2 -- a joint is measured from its middle
            local fast = if Moves[e[1]].limb == "Foot" then 420 else 300
            local bare = blow(name, nil, e[1], e[2], 20, 0.42)
            local kick = I.legs[e[1]]
            if kick then e[4] = math.min(e[4], 31) end
            for _, kind in if kick then { "Leatherback", "Otachi" } else { "Leatherback", "Otachi", "Boss" } do
                for _, far in { e[3], (e[3] + e[4]) // 2, e[4] } do
                    local o = blow(name, kind, e[1], e[2], far, 0.42)
                    local at = `{name} {e[1]} {e[2]} on {kind} from {far}`
                    all ..= string.format(" %.1f", o.gap)
                    check(o.gap < near + (if far > 36 then 1.6 elseif Moves[e[1]].blade then 0.6 elseif kick and far > 28 then 1 else 0), `{at}: misses by {o.gap}`)
                    check(o.step <= 20.01, `{at}: steps {o.step}`)
                    check(o.left < 0.3, `{at}: still {o.left} from its place`)
                    check(o.jump < math.max(fast, bare.jump * 1.3), `{at}: {o.who} jumps, {o.jump // 1} studs/s`)
                    check((o.under or 0) > -0.03, `{at}: a sole {o.under} under the ground`)
                    check(math.abs(o.at - 0.42) < 0.035, `{at}: lands at {o.at}`)
                end
            end
            if look then print(name, e[1], e[2], all) end
        end
    end
end
if part == "all" or part == "server" then
    local R = require("../src/server/Reactor")(C)
    local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), function() return I end, require("../src/shared/Blocks"))
    -- one punch on the real server: how the two stand is set by hand
    local function punch(frame, key, set)
        local s = B.new({ { frame = frame, kit = 0 } }, 1, 7)
        B.register(s, 1)
        local m, e = s.mechs[1], s.enemy
        m.x, m.z, m.yaw, m.vx, m.vz = 0, 25, 0, 0, 0
        e.x, e.z, e.state, e.ready, e.untilAt = 0, 0, "Chase", s.t + 60, s.t + 60
        set(s, m, e)
        B.act(s, 1, 1, "Solo", key, 4, m.attempt, 0)
        local form, hp, when = m.form, e.hp, nil
        for _ = 1, 60 do
            B.step(s, 1 / 60)
            if not when and e.hp < hp then when = s.t end
        end
        return form, hp - e.hp, when, e.blow, s
    end
    local ways = {
        [""] = function() end,
        Close = function(_, m) m.z = 17 end,
        Run = function(_, m) m.z, m.vz = 27, -24 end,
        Counter = function(s, m) m.counter = s.t + 1 end,
        Dash = function(s, m) m.dash, m.vz = s.t + 0.01, -60 end,
        Side = function(_, m) m.yaw = 1.5 end,
        Down = function(s, _, e) e.stun, e.fell = s.t + 2, s.t - 0.4 end,
    }
    local real = I.form
    for frame, name in MECHS do
        for j, key in { "Left", "Right" } do
            for why, set in ways do
                local form, harm, when, told = punch(frame, key, set)
                local want = if why == "" then "" else I.forms[frame][why][j]
                check(form == want, `{name} {key} {why}: {form}, not {want}`)
                check(harm > 0 and told ~= "", `{name} {key} {why}: does no harm`)
                I.form = function() return "" end
                local _, harm2, when2 = punch(frame, key, set)
                I.form = real
                check(harm == harm2 and when == when2, `{name} {key} {why}: the motion changes the blow, {harm} {when} and {harm2} {when2}`)
                if I.legs[form] then check(string.find(told, "Chest", 1, true) ~= nil, `{name} {key} {why}: a kick told as {told}`) end
            end
            -- what cannot be done is not shown
            local form = punch(frame, key, function(_, m) m.leg, m.z = 20, 17 end)
            check(not I.legs[form], `{name} {key}: kicks with a broken leg`)
            form = punch(frame, key, function(s, m, e) m.knee = "L" e.stun, e.fell = s.t + 2, s.t - 0.4 end)
            check(not I.legs[form], `{name} {key}: stamps with a broken knee`)
            form = punch(frame, key, function(s, m) m.lost, m.counter = if key == "Left" then "ArmL" else "ArmR", s.t + 1 end)
            check(form == "" or form == "Shoulder" or form == "BodyCheck", `{name} {key}: strikes with a lost arm, {form}`)
            form = punch(frame, key, function(_, m, e) m.z, e.kind = 17, 3 end)
            check(not I.legs[form], `{name} {key}: kicks the boss`)
        end
    end
    for _, frame in { 5, 6 } do check(punch(frame, "Left", ways.Run) == "", `frame {frame} has no model and gets a motion`) end
end
print(`blow070 {part}: {count - fails} of {count} right`)
if fails > 0 then process.exit(1) end
