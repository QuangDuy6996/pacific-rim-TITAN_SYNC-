-- A throw in New York, played by the real server, the real actors and the real town over the stand-in engine; tools/town_reel070.py draws it. Not a Studio result.
-- OUT=<out.json> AT="0 0.7 1.2" lune run tools/town_run070 <machine 1-4> <wall|over|ram|foe>      AT: seconds after the hold takes, or "0:5:24" = from 0 to 5 s, 24 pictures a second. KIND=1|2|3: which foe, 3 is the boss
local process, rb, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Stage, Lib = require("../tests/rc_stage"), require("./mech_run050")
local V, none = rb.Vector3.new, function() end
local C = require("../src/shared/Config")
local Blocks = require("../src/shared/Blocks")
local I = require("../src/shared/Impact")(C)
local R = require("../src/server/Reactor")(C)
local B = require("../src/server/Battle")(C, R, require("../src/server/Enemy"), require("../src/server/Boss"), function() return I end, Blocks)
local frame, case, out = tonumber(process.args[1]), process.args[2], process.env.OUT
local kind, times = tonumber(process.env.KIND or "1"), {}
local a, b, rate = string.match(process.env.AT, "^([%d.]+):([%d.]+):(%d+)$")
if a then for k = 0, (tonumber(b) - tonumber(a)) * tonumber(rate) do table.insert(times, tonumber(a) + k / tonumber(rate)) end end
if not a then for v in string.gmatch(process.env.AT, "%S+") do table.insert(times, tonumber(v)) end end

local W = Stage.new()
local wild = {}
function wild.FindFirstChild(_, name) return { Name = name } end
function W.rep:FindFirstChild(name) return if name == "MechData" then wild else nil end
W.loaded.MechBody = { build = function(data, scale, level)
    local body = { spec = table.clone(Lib.spec(data.Name)), scale = scale, level = level, parts = {}, triangles = 0, model = W.node("Model") }
    body.show = function(self, pose) self.pose = pose end
    for _, k in { "inside", "wound", "weapon", "light", "soil", "glow", "Destroy" } do body[k] = none end
    return body
end }
local mute = setmetatable({}, { __index = function() return none end })
W.loaded.MechSound = { new = function() return mute end }
local before = #W.parts
local life = W.load("CityDress").newYork(W.node("Folder"))
local M, Clash = W.load("MechActor"), W.load("Clash")
local s = B.new({ { frame = frame, kit = 0 } }, 6, 7)
B.register(s, 1)
s.convoy = nil
s.serial = math.max(2, s.serial) -- the first foe of a match does not take hold yet
local m, e = s.mechs[1], s.enemy
e.kind, e.hp, e.max, e.ready, e.evadeAt = kind, 9e5, 9e5, 1e9, 1e9
local mech, foe = M.new(false, frame, nil, 0), M.new(true, kind, nil, 1)
mech.main, mech.index, foe.main = true, 1, true
local clash = Clash.new({ town = function() return life end, body = function(who) return if who == "E" then foe else mech end, tell = none, epoch = function() return 1 end })
local function step(n, each)
    for _ = 1, n do
        e.ready = 1e9
        B.step(s, 1 / 60)
        M.step(1 / 60)
        clash.step(s, true, V(m.x, 0, m.z))
        life:step(1 / 60, {})
        mech.match, foe.match = s, s
        mech.draw(m, s.t, 1 / 60, 0)
        foe.draw(e, s.t, 1 / 60, 0)
        if each then each() end
    end
end
local function row(cf)
    local c = { cf:GetComponents() }
    for k = 1, 12 do c[k] = math.round(c[k] * 1e4) / 1e4 end
    return c
end
local shots = {}
local function shot(t)
    local bodies, boxes = {}, {}
    for _, a in { mech, foe } do
        local joints = {}
        for j, cf in a.loco.pose do joints[j] = row(cf) end
        table.insert(bodies, { model = a.name, scale = a.loco.scale or Lib.scale, joints = joints })
    end
    for k = before + 1, #W.parts do
        local p = W.parts[k]
        if p.Parent and not p.dead and (p.Transparency or 0) < 0.9 and p.CFrame and (p.CFrame.Position - V(m.x, 0, m.z)).Magnitude < 260 then
            local c = p.Color or rb.Color3.new(0.5, 0.5, 0.5)
            table.insert(boxes, { row(p.CFrame), { p.Size.X, p.Size.Y, p.Size.Z }, { c.R, c.G, c.B }, if tostring(p.Material) == "Enum.Material.Neon" then 1 else 0, tostring(p.Shape) })
        end
    end
    table.insert(shots, { t = t, m = { m.x, m.z, m.yaw }, e = { e.x, e.z, e.yaw }, bodies = bodies, boxes = boxes, city = s.city, clash = s.clash })
    print(string.format("%.2f s  mech %.1f %.1f  foe %.1f %.1f  %d boxes  %s", t, m.x, m.z, e.x, e.z, #boxes, s.city))
end
local START = { wall = { 50, 34, 50, 15 }, over = { 50, 34, 50, 15 }, ram = { 40, 16, 56, 16 }, foe = { 58, 16, 42, 16 } }
local at = START[case]
if kind == 3 then at[4] -= 12 end -- a longer body
local hold = true
m.yaw = math.atan2(at[3] - at[1], at[2] - at[4])
local function stand()
    if hold then m.x, m.z, m.vx, m.vz = at[1], at[2], 0, 0 e.x, e.z, e.state = at[3], at[4], "Chase" end
end
step(60, stand)
hold = false
if case == "foe" then
    e.attack, e.state, e.untilAt, e.tx, e.tz, e.radius, e.unblockable, e.duration = "Gore", "Wind", s.t + 0.05, m.x, m.z, C.attacks.Gore.radius, false, 1
else
    B.act(s, 1, 1, "Solo", "Pin", 0)
end
local t, pulled = 0, case == "foe"
for _, to in times do
    while t < to - 1e-6 do
        if not pulled and t >= 0.46 and m.ready <= s.t then -- F with a walk key held: the key says where it goes
            pulled = true
            m.dx, m.dz = if case == "over" then 0 else 1, if case == "over" then 1 else 0
            B.act(s, 1, 1, "Solo", "Pull", 0)
            m.dx, m.dz = 0, 0
        end
        step(1)
        t += 1 / 60
    end
    shot(to)
end
fs.writeFile(out, serde.encode("json", shots))
