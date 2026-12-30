-- A thrown foe lies where the server has it, gets up on that spot and turns like something heavy. lune run tests/rise090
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
for kind = 1, 2 do
    local G = scene(1, kind)
    local m, e, s = G.m, G.e, G.s
    s.serial, s.convoy, s.flood = 2, nil, false
    m.x, m.z, e.x, e.z, m.yaw = 0, 0, 18, 0, math.pi / 2
    e.state, e.stun, e.immune = "Chase", 0, 0
    G.step(10)
    B.act(s, 1, 1, "Solo", "Pin", 0)
    G.step(40)
    m.dx, m.dz = 0, 0
    B.act(s, 1, 1, "Solo", "Pull", 0)
    check(m.toss == "Throw", "not the throw to the side: " .. tostring(m.toss))
    local laid, off, last, turn, saw = nil, 0, G.foe.yaw, 0, false
    G.step(300, function()
        m.dx, m.dz = 0, 0
        turn, last = math.max(turn, math.abs((G.foe.yaw - last + math.pi) % (2 * math.pi) - math.pi)), G.foe.yaw
        local a = G.foe.loco.action
        if a and a.move.name == "KRiseSide" and a.t > 0.25 then
            local p = G.foe.loco.pose.Torso.Position
            saw, laid = true, laid or V(e.x, 0, e.z)
            off = math.max(off, (V(p.X, 0, p.Z) - laid).Magnitude)
        end
    end)
    check(saw, "it never got up")
    check(off < 7, `kind {kind}: gets up {off} studs from where it lay`)
    check(turn < 4.6 / 60, `kind {kind}: turns {turn * 60} radians a second`)
    print(`kind {kind}: {off} studs, {turn * 60} rad/s`)
end
print(`{if fails == 0 then "PASS" else "FAIL"} rise090: {count} checks`)
process.exit(if fails == 0 then 0 else 1)
