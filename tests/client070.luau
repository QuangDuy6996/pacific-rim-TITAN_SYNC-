-- The new buttons with the real client, the real HUD and the real server over a stand-in engine: viewer of the bay, practice courses, shoulder cameras,
-- replay, analysis, settings that are kept. lune run tests/client070      Not Studio.
local Stage = require("./rc_stage")
local rb = Stage.rb
local V = rb.Vector3.new
local function shown(G, name) -- a label or a button that says this
    for _, n in G.W.nodes do
        if not n.dead and type(n.Text) == "string" and string.find(n.Text, name, 1, true) then
            local up, ok = n, true
            while up and ok do
                if up.Visible == false then ok = false end
                up = up.Parent
            end
            if ok then return n end
        end
    end
    return nil
end
local function mouse(G, dx, dy)
    local at = V(400, 300, 0)
    G.W.uis.InputBegan.fire({ KeyCode = { Name = "Unknown" }, UserInputType = rb.Enum.UserInputType.MouseButton1, Position = at }, false)
    for i = 1, 10 do
        G.W.uis.InputChanged.fire({ KeyCode = { Name = "Unknown" }, UserInputType = rb.Enum.UserInputType.MouseMovement, Position = at + V(dx * i / 10, dy * i / 10, 0) }, false)
    end
    G.W.uis.InputEnded.fire({ KeyCode = { Name = "Unknown" }, UserInputType = rb.Enum.UserInputType.MouseButton1, Position = at }, false)
end
local function wheel(G, n)
    G.W.uis.InputChanged.fire({ KeyCode = { Name = "Unknown" }, UserInputType = rb.Enum.UserInputType.MouseWheel, Position = V(0, 0, n) }, false)
end
do -- the viewer
    local G = Stage.game({ lobby = true })
    assert(not shown(G, "XEM XUYÊN GIÁP"), "the viewer is open before anybody asked")
    G.act("Photo")
    G.run(1)
    assert(shown(G, "XEM XUYÊN GIÁP") and shown(G, "THỬ ĐỘNG TÁC"), "the viewer shows no buttons")
    local function lens() return G.cam.CFrame.Position end
    local a = lens()
    mouse(G, 300, 0)
    G.run(1.5)
    local b = lens()
    assert((a - b).Magnitude > 8, `dragging moves the lens only {(a - b).Magnitude}`)
    local home = V(0, 13.4, 1500)
    for _ = 1, 6 do wheel(G, 1) end
    G.run(2)
    local near = (lens() - home).Magnitude
    for _ = 1, 12 do wheel(G, -1) end
    G.run(2)
    assert(near < 20 and (lens() - home).Magnitude > near + 10, `the wheel does nothing: {near}, {(lens() - home).Magnitude}`)
    G.W.press("Right")
    G.run(0.3)
    assert(not shown(G, "THỬ ĐỘNG TÁC"), "no motion is named")
    G.W.press("X")
    G.run(0.3)
    assert(shown(G, "ẨN KHUNG TRONG"), "X does not look through the armour")
    G.act("Photo")
    G.run(1)
    assert(not shown(G, "ẨN KHUNG TRONG"), "the viewer stays open")
    print("PASS viewer: drag, wheel, motions, X, and out again")
end
do -- settings: kept by the server, and back in the next session
    local G = Stage.game({ lobby = true })
    G.act("SaveOption", 8)
    assert(G.keys.settings.sense == 2 and G.keys.settings.rumble == true and G.keys.settings.side == false, "defaults")
    G.keys.settings.sense, G.keys.settings.rumble, G.keys.settings.side = 3, false, true
    for i = 8, 10 do G.act("SaveOption", i) G.run(0.1) end
    G.run(8)
    G.server.leave(G.W.pilot)
    for _ = 1, 60 do G.server.beat(1 / 60) end
    local again = G.server.join(1)
    for _ = 1, 60 do G.server.beat(1 / 60) end
    local o = again.data.options
    assert(o and o.sense == 3 and o.rumble == 0 and o.side == 1, "the settings are gone after coming back")
    print("PASS three new settings survive leaving and coming back")
end
do -- the lens at both shoulders, and a wall of numbers in none of them
    local G = Stage.game({ cinema = true })
    local seen = {}
    for _ = 1, 7 do
        G.run(1.2)
        local f = G.cam.CFrame.Position - V(G.m.x, 14, G.m.z)
        local ax, az = G.e.x - G.m.x, G.e.z - G.m.z
        local l = math.sqrt(ax * ax + az * az)
        table.insert(seen, (f.X * -az + f.Z * ax) / l)
        G.W.press("V")
    end
    local left, right = 0, 0
    for _, s in seen do if s < -10 then left += 1 elseif s > 10 then right += 1 end end
    assert(left == 1 and right >= 4, `left {left}, right {right}`)
    print("PASS seven cameras, one of them over the left shoulder")
end
do -- replay: angles, standing still, the way out; then the page of numbers
    local G = Stage.game({ cinema = true })
    G.e.hp = G.e.max
    for _ = 1, 16 do
        G.act("Left")
        G.run(0.5)
    end
    G.s.status = "Loss"
    G.run(12)
    assert(shown(G, "PHÂN TÍCH"), "no button for the analysis")
    G.act("Replay")
    G.run(0.5)
    local at = {}
    for i = 1, 4 do
        at[i] = G.cam.CFrame.Position
        G.W.press("V")
        G.run(0.4)
    end
    for i = 1, 3 do assert((at[i] - at[i + 1]).Magnitude > 6, `angle {i} looks like the next`) end
    G.W.press("Space")
    G.run(0.2)
    local clock = G.cam.CFrame.Position
    G.run(12)
    assert(shown(G, "CHẠY") and (G.cam.CFrame.Position - clock).Magnitude < 3, "it does not stand still")
    G.W.press("Space")
    G.run(0.2)
    G.W.press("Return")
    G.run(0.5)
    assert(shown(G, "PHÂN TÍCH"), "no way out of the replay")
    print("PASS replay: four angles, pause for as long as one likes, out again")
end
do -- practice
    local G = Stage.game({ lobby = true })
    for _ = 1, 12 do
        if G.W.pilot.data.contract == 9 then break end
        G.act("Contract")
        G.run(0.3)
    end
    if G.W.pilot.data.contract ~= 9 then G.act("Practice") G.run(0.3) end
    G.W.press("Return")
    G.run(5)
    G.bind()
    assert(G.s and G.s.mode == 9, `not in the practice room: {G.W.pilot.data.contract}`)
    G.act("Course")
    G.run(0.3)
    assert(G.s.course == 2 and shown(G, "ĐÁNH TRẢ"), "the course button")
    G.act("Level")
    G.run(0.3)
    assert(G.s.level == 2 and shown(G, "CẤP 2"), "the level button")
    print("PASS practice: course and level from the HUD to the server and back")
end
do -- the pad falls still when the match is left in the middle of a blow
    local G = Stage.game()
    G.W.uis.GamepadEnabled = true
    local R = G.W.load("Rumble")
    local step, pad, motors = R.step, nil, { 0, 0 }
    R.step = function(self, dt, on)
        if not pad then
            pad = self
            self.motor = function(big, k) motors[if big then 1 else 2] = k end
        end
        return step(self, dt, on)
    end
    G.run(0.1)
    assert(pad, "nobody moves the motors")
    R.hit(pad, 1)
    G.run(0.05)
    assert(motors[1] > 0.5, "a blow is not felt")
    G.act("Home")
    G.act("Home")
    local waited = 0
    while G.W.pilot.data.s and waited < 5 do
        R.hit(pad, 1)
        G.run(1 / 60)
        waited += 1 / 60
    end
    assert(not G.W.pilot.data.s, "it does not leave the match")
    G.run(0.1)
    assert(motors[1] == 0 and motors[2] == 0, `the pad shakes on in the bay: {motors[1]} {motors[2]}`)
    print("PASS pad: a blow is felt, and it is still after leaving")
end
