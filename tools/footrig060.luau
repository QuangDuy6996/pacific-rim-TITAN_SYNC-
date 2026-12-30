-- Poses for the pictures of tools/footrig060.py, from the game's own pilot and its own solver.
-- lune run tools/footrig060 <poses.json>
local Lib, rb, fs, serde, process = require("./mech_run050"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local Moves = Lib.load("PilotMoves", { HeavyLocomotion = Lib.load("HeavyLocomotion") })
local env = { game = setmetatable({}, { __index = function() return function() error("no engine") end end }), Enum = rb.Enum, Color3 = rb.Color3 }
local Data = Lib.load("FootRigMesh")
local source = fs.readFile("src/client/FootRig.luau")
local Rig = require("@lune/luau").load(source, { environment = { Vector3 = rb.Vector3, CFrame = rb.CFrame, Color3 = rb.Color3, Enum = rb.Enum, script = { Parent = { FootRigMesh = "D", MeshTurn = "T", MeshKnit = "K" } }, require = function(k) return if k == "D" then Data else {} end, game = env.game }, debugName = "FootRig" })()
local w = Moves.new()
local shots = {}
local function row(cf)
    return { cf:GetComponents() }
end
local function shot(name, eye, look, lens, lock)
    local s = { name = name, eye = eye, look = look, lens = lens, R = {}, L = {} }
    for _, n in { "R", "L" } do
        local out = {}
        Rig.solve(n, w.pose["Foot" .. n], w.pose["Toe" .. n], lock or 1, out)
        for k, cf in out do s[n][k] = row(cf) end
        s["Foot" .. n] = row(w.pose["Foot" .. n])
    end
    table.insert(shots, s)
end
local function run(sec, input)
    for _ = 1, sec * 60 do w:step(1 / 60, input()) end
end
run(1, function() return { awake = 1 } end)
shot("stand.png", { -0.55, 0.62, -1.75 }, { 0.78, -0.42, 0.0 }, 30, 0)
local t = 0
local walk = function() t += 5 / 60 return { awake = 1, walk = 1, run = 0.4, step = t } end
run(2, walk)
while t % (2 * math.pi) < 1.4 or t % (2 * math.pi) > 1.6 do run(1 / 60, walk) end
shot("right_up.png", { -0.55, 0.62, -1.75 }, { 0.78, -0.42, 0.0 }, 30)
shot("right_side.png", { 2.35, 0.05, -1.0 }, { 0.8, -0.5, -0.05 }, 34)
while t % (2 * math.pi) < 1.4 + math.pi or t % (2 * math.pi) > 1.6 + math.pi do run(1 / 60, walk) end
shot("left_up.png", { -0.55, 0.62, -1.75 }, { 0.78, -0.42, 0.0 }, 30)
fs.writeFile(process.args[1], serde.encode("json", { x = 0.86, shots = shots }))
print(#shots, "poses")
