-- The whole actor (MechActor with gear, damage, limbs, wounds, water, sound) on the real server, frame by frame, without the engine's meshes.
-- It finds what breaks at run time and whether the picture of a blow meets the foe at the server's moment. Not a Studio result.
-- lune run tests/actor070 [Gipsy|Striker|Atlas|Hunter] [look]
local process, rb = require("@lune/process"), require("@lune/roblox")
local Stage, Lib = require("./rc_stage"), require("../tools/mech_run050")
local V = rb.Vector3.new
local only, look = process.args[1], process.args[2] == "look"
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 30 then print("FAIL", what) end
    end
end
local C = require("../src/shared/Config")
local I = require("../src/shared/Impact")(C)
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), function() return I end, require("../src/shared/Blocks"))
local Reach = Lib.load("BlowReach")
local none = function() end

local function scene(frame, kind)
    local W = Stage.new()
    local wild = {}
    function wild.FindFirstChild(_, name) return { Name = name } end
    function W.rep:FindFirstChild(name) return if name == "MechData" then wild else nil end
    local bodies = {}
    W.loaded.MechBody = { build = function(data, scale, level)
        local body = { spec = table.clone(Lib.spec(data.Name)), scale = scale, level = level, parts = {}, triangles = 0, model = W.node("Model"), shown = 0 }
        body.show = function(self, pose) self.shown += 1 self.pose = pose end
        for _, k in { "inside", "wound", "weapon", "light", "soil", "glow", "Destroy" } do body[k] = none end
        table.insert(bodies, body)
        return body
    end }
    local mute = setmetatable({}, { __index = function() return none end })
    W.loaded.MechSound = { new = function() return mute end }
    local M = W.load("MechActor")
    local s = B.new({ { frame = frame, kit = 0 } }, 1, 7)
    B.register(s, 1)
    local m, e = s.mechs[1], s.enemy
    if kind ~= e.kind then e.kind = kind end
    e.hp, e.max = 9e5, 9e5
    local mech, foe = M.new(false, frame, nil, 0), M.new(true, kind, nil, 1)
    mech.main, mech.index, foe.main = true, 1, true
    local G = { s = s, m = m, e = e, mech = mech, foe = foe, M = M, W = W }
    function G.step(n, each)
        for _ = 1, n do
            e.ready, e.untilAt = s.t + 9, s.t + 9
            if G.hold then G.hold(s, m, e) end
            B.step(s, 1 / 60)
            M.step(1 / 60)
            mech.match, foe.match = s, s
            mech.draw(m, s.t, 1 / 60, 0)
            foe.draw(e, s.t, 1 / 60, 0)
            if each then each() end
        end
    end
    return G
end

do -- the foe is moved right after it was drawn for the first time: it is still drawn where the server has it
    for kind, beast in { "Leatherback", "Otachi" } do
        local G = scene(1, kind)
        local x = 0 -- first in front of the place it is moved to: that way its snout was measured 56 studs too long
        G.hold = function(_, m, e) m.x, m.z, m.vx, m.vz, e.x, e.z, e.yaw, e.state = 26, 16, 0, 0, x, 16, -math.pi / 2, "Chase" end
        G.step(1)
        x = 56
        G.step(90)
        local p = G.foe.loco.pose.Pelvis.Position
        check((p - V(56, p.Y, 16)).Magnitude < 16, `{beast} stands at 56, 16 and is drawn at {p.X}, {p.Z}`)
    end
end
local NAMES = { "Gipsy", "Striker", "Atlas", "Hunter" }
for frame, name in NAMES do
    if not only or only == name then
        for kind, beast in { "Leatherback", "Otachi" } do
            local G = scene(frame, kind)
            check(G.mech.ready and G.foe.ready, `{name}: the model does not stand`)
            local seen = {}
            -- set: how the two stand when the key goes down
            local function blow(why, key, far, set)
                local s, m, e = G.s, G.m, G.e
                G.hold = nil
                m.x, m.z, m.vx, m.vz, m.dx, m.dz, m.ready, m.reel, m.pending, m.action, m.heat, m.energy = 0, far, 0, 0, 0, 0, 0, 0, false, "", 0, 100
                m.hp, m.leg, m.knee, m.stand, m.lost, m.chain, m.chainKey, m.counter, m.mode = m.max, 100, "", "STABLE", "", 0, "", 0, "Normal"
                e.x, e.z, e.state, e.stun, e.fell, e.air, e.vx, e.vz = 0, 0, "Chase", 0, -9, 0, 0, 0
                s.grip = nil
                G.hold = function() e.x, e.z = 0, 0 end
                G.step(80)
                if set then set(s, m, e) end
                local hp = e.hp
                B.act(s, 1, 1, "Solo", key, 4, m.attempt, 0)
                local at = `{name} {why} {key} on {beast}`
                check(m.pending, `{at}: the server took no blow`)
                local form, move, gap = m.form, nil, math.huge
                G.step(110, function()
                    local loco, other = G.mech.loco, G.foe.loco
                    local a = loco.action
                    if a and not move and a.move.contact then move = a.move.name end
                    if e.hp < hp and gap == math.huge and a then
                        for j, list in other.hull do
                            local p = Reach.edge(loco, a.move, a.side)
                            local cf = other.pose[j]
                            if cf then gap = math.min(gap, (cf * Reach.nearest(list, cf:PointToObjectSpace(p)) - p).Magnitude) end
                        end
                    end
                    local p = loco.pose.Head.Position
                    check(p.X == p.X and p.Y > -5 and p.Y < 60, `{at}: the head is at {p}`)
                end)
                seen[why] = `{move} {math.round(gap * 10) / 10}`
                if form ~= "" then check(move == form, `{at}: shows {move}, the server said {form}`) end
                check(gap < (if form == "BodyCheck" or form == "Shoulder" then 5.5 else 4), `{at}: {move} is {gap} from the body when it does harm`)
            end
            for _, key in { "Left", "Right" } do
                blow("near", key, 20)
                blow("far", key, 34)
                blow("Close", key, 17)
                blow("Run", key, 29, function(_, m) m.vz, m.dz = -25, -1 end)
                blow("Counter", key, 22, function(s, m) m.counter = s.t + 1 end)
                blow("Dash", key, 30, function(s, m) m.dash, m.vz = s.t + 0.01, -60 end)
                blow("Down", key, 22, function(s, m, e) -- a blow has just thrown it down
                    e.stun, e.fell = s.t + 3.5, s.t
                    local b = I.contact(9100 + s.blows, 1, 0, m, e, "Right", I.blows.Right, "Chest", 60, 1)
                    b.class, b.stand = "FALL", "FALLING"
                    e.blow = I.text(b)
                    G.step(75)
                end)
                if look then
                    local line = `{name} {key} {beast}:`
                    for why, what in seen do line ..= `  {why} {what}` end
                    print(line)
                end
            end
            -- the defences: a parry throws the arm aside, a perfect dodge bends the body
            local s, m = G.s, G.m
            G.step(120)
            local act = nil
            local b = I.contact(9001, 0, 1, G.e, m, "Gore", I.attacks.Gore, "LeftForearm", 30, 0)
            b.result = "parry"
            m.blow = I.text(b)
            G.step(2, function() act = G.mech.loco.action end)
            check(act and act.move.name == (if frame == 2 then "BladeParry" else "Parry") and act.side == "L", `{name}: a parry shows {act and act.move.name}`)
            G.step(120)
            m.dodgeAt = s.t
            G.step(2, function() act = G.mech.loco.action end)
            check(act and act.move.name == "Evade", `{name}: a dodge shows {act and act.move.name}`)
            G.step(60)
            G.mech.destroy()
            G.foe.destroy()
        end
    end
end
print(`actor070 {only or "all"}: {count - fails} of {count} right`)
if fails > 0 then process.exit(1) end
