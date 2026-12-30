-- A foe that is suddenly behind the machine: the lens goes round the machine and never through it. lune run tests/arc090
local Stage = require("./rc_stage")
local G = Stage.game({ cinema = true })
G.bind()
G.e.stun = 1e9
G.place(0, 20, 0, -10)
G.m.yaw = 0
G.run(2)
local near, last, jump = 99, G.cam.CFrame.Position, 0
G.e.x, G.e.z = 0, 50
G.m.yaw = math.pi
G.run(2.5, function()
    local p = G.cam.CFrame.Position
    near = math.min(near, math.sqrt((p.X - G.m.x) ^ 2 + (p.Z - G.m.z) ^ 2))
    jump = math.max(jump, (p - last).Magnitude)
    last = p
end)
assert(near > 20, "through the machine: " .. near)
assert(jump < 6, "the picture jumps: " .. jump)
assert(last.Z < 20, "the lens never came round")
print(`PASS arc090: nearest {near}, fastest {jump} studs a frame`)
