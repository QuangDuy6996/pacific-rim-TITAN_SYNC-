--!strict
-- MechLab: a room to look at the six models and how they move. QA only; it is not part of the game's own scripts.
local Run, Input, Players, Stats = game:GetService("RunService"), game:GetService("UserInputService"), game:GetService("Players"), game:GetService("Stats")
assert(Run:IsStudio(), "MechLab is a Studio copy")
local Store = game:GetService("ReplicatedStorage"):WaitForChild("MechLab")
local Body, Loco, Styles, Moves, Fx = require(Store.MechBody) :: any, require(Store.HeavyLocomotion) :: any, require(Store.MechStyles) :: any, require(Store.MechMoves) :: any, require(Store.MechFx) :: any
local Maint = require(Store.MechMaintenance) :: any
local Deployment = require(Store.Deployment) :: any
local Weapons, Impact, React, Damage = require(Store.MechWeapons) :: any, require(Store.MechImpact) :: any, require(Store.MechReact) :: any, require(Store.MechDamage) :: any
local Combo, Camera, Sound, Gear = require(Store.MechCombo) :: any, require(Store.MechCamera) :: any, require(Store.MechSound) :: any, require(Store.MechGear) :: any
local drop: any = nil -- the ocean drop, while it runs
local dropView: any = nil
for k, m in require(Store.KaijuMoves) :: any do
    Moves[k] = m
end
local V, F, C3 = Vector3.new, CFrame.new, Color3.fromRGB
local SCALE = 27 / 79.299
local NAMES = { "Gipsy", "Striker", "Atlas", "Hunter", "Leatherback", "Otachi" }
local TITLES = { "Gipsy Danger", "Striker Eureka", "Atlas Destroyer", "Hunter Vertigo", "Leatherback", "Otachi" }
local BLOWS: { [string]: { string } } = {
    mech = { "Heavy", "Jab", "Straight", "Hook", "Uppercut", "Overhand", "HammerFist", "Smash", "Rocket", "Hydraulic", "RunningPunch", "Counter", "GroundPunch", "Finisher", "Elbow", "Shoulder", "Knee", "FrontKick", "Stomp", "Backhand", "BodyCheck", "GuardBreak",
        "Grab", "GrabThrow", "BodySlam", "GroundPound", "WallSlam", "Tackle", "Execution", "GuardSide", "GuardCross", "HeavyBlock", "Parry", "Evade", "Brace", "Recover", "Knockback", "Knockdown", "GetUp",
        "Plasma", "Slash", "SlashFlat", "SlashHeavy", "Thrust", "SlashReverse", "SlashCross", "BladeParry", "BladeFinisher", "Missiles", "ChestBarrage", "Dash", "Land", "Vent", "Overdrive", "Shutdown" },
    Leatherback = { "Slam", "Swipe", "Charge", "Throw", "Shield", "SweepBack", "Roar", "Pulse", "Reel", "Topple", "Rise", "Collapse" },
    Otachi = { "Bite", "TailStrike", "TailGrab", "Acid", "WingBeat", "Roar", "Reel", "Topple", "Rise", "Collapse" },
}

-- ---- the room --------------------------------------------------------------------------------------------------------------
local room, ground = Instance.new("Folder"), Instance.new("Folder")
room.Name, ground.Name = "Room", "Ground"
room.Parent, ground.Parent = workspace, workspace
local function block(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, up: Instance?, shape: string?): BasePart
    local p = Instance.new(shape or "Part") :: BasePart
    p.Size, p.CFrame, p.Color, p.Material, p.Anchored = size, cf, color, mat, true
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.Parent = up or room
    return p
end
block(V(500, 4, 700), F(0, -2, -100), C3(112, 116, 120), Enum.Material.Concrete, ground)
for i = -25, 25 do
    block(V(0.18, 0.06, 700), F(i * 10, 0.01, -100), if i % 5 == 0 then C3(225, 190, 90) else C3(160, 164, 168), Enum.Material.SmoothPlastic)
end
for i = -45, 25 do
    block(V(500, 0.06, 0.18), F(0, 0.01, i * 10), if i % 5 == 0 then C3(225, 190, 90) else C3(160, 164, 168), Enum.Material.SmoothPlastic)
end
-- a slope up, a deck and a slope down on the right; three low steps on the left; a basin behind
block(V(50, 9, 60), F(90, 4.5, -70) * CFrame.Angles(0, 0, 0), C3(126, 122, 112), Enum.Material.Slate, ground, "WedgePart")
block(V(50, 9, 60), F(90, 4.5, -10 - 120), C3(126, 122, 112), Enum.Material.Slate, ground)
block(V(50, 9, 60), F(90, 4.5, -190) * CFrame.Angles(0, math.pi, 0), C3(126, 122, 112), Enum.Material.Slate, ground, "WedgePart")
for i = 1, 3 do
    block(V(50, 1.3 * i, 24), F(-90, 0.65 * i, -40 - i * 24), C3(118, 124, 130), Enum.Material.Metal, ground)
end
local water = block(V(110, 3.6, 110), F(0, 1.8, 130), C3(38, 92, 108), Enum.Material.Glass)
water.Transparency, water.CanCollide, water.CanQuery = 0.45, false, false
for i = 0, 7 do -- houses and boxes whose size the eye knows; 1 stud is about 0.41 m of a mech 65 m tall shown at 1:6 for the lab
    local h = 14 + (i * 37 % 23)
    local b = block(V(16, h, 16), F(-150 + (i % 2) * 24, h / 2, -240 + i * 34), C3(150 - i * 6, 146, 140), Enum.Material.Concrete)
    for f = 1, math.floor(h / 4) do
        block(V(16.2, 1.4, 14), b.CFrame * F(0, f * 4 - h / 2 - 1, 0), C3(60, 74, 86), Enum.Material.Glass)
    end
end
for i = 0, 5 do
    block(V(3, 3, 7), F(34 + (i % 2) * 3.2, 1.5 + (i // 4) * 3, -30 - i * 11), if i % 2 == 0 then C3(150, 62, 40) else C3(40, 92, 124), Enum.Material.Metal)
end
local dummy = block(V(5, 22, 5), F(0, 11, -160), C3(70, 74, 80), Enum.Material.DiamondPlate)
local lamp = block(V(5.2, 1, 5.2), F(0, 18, -160), C3(255, 120, 60), Enum.Material.Neon)
local params = RaycastParams.new()
params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { ground }
local rays = 0
local function floor(x: number, z: number): (number, Vector3)
    rays += 1
    local hit = workspace:Raycast(V(x, 60, z), V(0, -120, 0), params)
    if hit then
        return hit.Position.Y, hit.Normal
    end
    return 0, V(0, 1, 0)
end

-- ---- state -----------------------------------------------------------------------------------------------------------------
local actor: any, foe: any = nil, nil
local pilot = { x = 0, z = 0, yaw = 0, speed = 0, rate = 0, side = 0 }
local speedScale, paused, camera, marks, blowAt, level, demo, busy, info = 1, false, 1, false, 1, 0, nil :: any, false, true
local CAMERAS = { "Sau vai", "Ngang", "Trước", "Góc thấp", "Tự do", "Chiến đấu" }
local CLIPS = { "FirstStartup", "QuickDeployment", "ArmorRemoval", "ArmorInstallation", "HandTest", "PostBattleRepair", "HeavyRepair", "WeaponInstallation", "EmergencyShutdown" }
local clipAt = 1
local free = { yaw = 0.6, pitch = -0.2, far = 70 }
local wanted, serial = 1, 0
local flying = false
local fx = Fx.new(workspace)
local sound = Sound.new(workspace, 0.8)
local lens = Camera.new()
local less = false
local serverId = 0 -- the lab plays the server's part: it alone gives a hit its number
local hub: any
local sideAt: any = nil

local function make(index: number, x: number, z: number, yaw: number, lod: number, stop: () -> boolean): any
    local name = NAMES[index]
    local data = Store.Data:FindFirstChild(name)
    if not data or not Styles[name] then
        return nil
    end
    local began = os.clock()
    local body = Body.build(data, SCALE, lod, stop)
    if not body then
        return nil
    end
    local loco = Loco.new(body.spec, Styles[name], SCALE, x, z, yaw)
    loco.ground = floor
    loco:place(x, z, yaw)
    body:show(loco:step(0, { x = x, z = z, yaw = yaw }), V(x, 0, z))
    body.model.Parent = workspace
    print(string.format("MECHLAB built %s lod %d in %.2f s, %d triangles, %d meshes, %d bones; %s", name, lod, os.clock() - began, body.triangles, #body.parts, body.bones, body.times))
    local bay = Maint.new(loco, function(event, d)
        workspace:SetAttribute("BayEvent", string.format("%.2f %s", d.time or 0, event))
    end)
    local new: any = { bay = bay, body = body, loco = loco, name = name, index = index, blows = BLOWS[name] or BLOWS.mech, health = 1 }
    new.gear = Gear.new(workspace, loco, less)
    new.react = React.new(loco, Moves, name)
    new.damage = Damage.new(loco)
    if index <= 4 then
        new.weapons = Weapons.new(loco, Moves, name, function(event, d)
            if event == "WeaponState" then
                workspace:SetAttribute("Weapon", d.weapon and `{d.weapon} {d.state}` or d.state)
            else
                workspace:SetAttribute("Weapon", `{d.weapon}: {d.why}`)
            end
        end)
        new.combo = Combo.new(loco, Moves)
    end
    return new
end
local function away(a: any)
    a.bay:Destroy()
    a.gear:Destroy()
    a.body:Destroy()
end
-- What stands before the pilot's fists: the second body, or the post.
local function goal(): (Vector3, number)
    if foe and foe.loco.pose.Torso then
        return foe.loco.pose[if foe.loco.pose.Head then "Head" else "Torso"].Position, 0
    end
    return V(0, 18, -160), 0
end
-- The lab's stand-in for the server: is somebody within reach of this blow? It answers with one numbered event.
local FARSHOT = { Plasma = true, PlasmaShot = true, Missiles = true, ChestBarrage = true, ShoulderShot = true }
local function judge(from: any, to: any, move: string, side: string)
    if not to then return end
    local hand = from.loco.pose[(if string.find(move, "Knee") or string.find(move, "Kick") or move == "Stomp" then "Foot_" else "Hand_") .. side]
    local at = (hand or from.loco.pose.Torso).Position
    local best, near = math.huge, to.loco.pose.Torso.Position
    for _, j in { "Head", "Torso", "UpperArm_L", "UpperArm_R", "Pelvis" } do
        local cf = to.loco.pose[j]
        if cf and (cf.Position - at).Magnitude < best then
            best, near = (cf.Position - at).Magnitude, cf.Position
        end
    end
    if best > (if FARSHOT[move] then 200 elseif string.find(move, "Slash") or move == "Thrust" then 24 else 15) then return end
    local out = (from.loco.pose.Torso.Position - near) * V(1, 0.3, 1)
    serverId += 1
    local what = Impact.attacks[move]
    hub:receive({ EventId = serverId, AttackerId = 1, TargetId = if to == foe then 2 else 1, AttackType = move, ContactPosition = near + out.Unit * 3.5, ContactNormal = out.Unit, RelativeVelocity = -out.Unit * 40,
        ImpactStrength = if what then what.strength else 0.6, MaterialType = if to.index <= 4 then "Metal" else "Flesh", ArmorState = "Intact", ServerTimestamp = os.clock() }, os.clock())
end
hub = Impact.new({
    attacker = function(e)
        local a = if e.TargetId == 2 then actor else foe
        if a then a.loco:impact(e.ImpactStrength) end
    end,
    target = function(e, what)
        local b = if e.TargetId == 2 then foe else actor
        if b then
            local did, zone = React.hit(b.react, e, what)
            workspace:SetAttribute("Hit", `{e.EventId} {e.AttackType} {zone} {did}`)
            if b.weapons then b.weapons:stun(e.ImpactStrength) end
        end
    end,
    camera = function(e) lens:bump(e.ImpactStrength) if e.TargetId == 2 then lens:kick(0.6 * e.ImpactStrength) end end,
    effects = function(e, what) fx:impact(e, what) end,
    sound = function(e, what) sound:play(if what.cut then "Cut" elseif e.MaterialType == "Metal" then "HitMetal" else "HitFlesh", e.ContactPosition, e.ImpactStrength) end,
    damage = function(e)
        local b = if e.TargetId == 2 then foe else actor
        if b then
            b.health = math.max(0, b.health - 0.06 * e.ImpactStrength)
            local zone = React.zone(b.loco, e.ContactPosition)
            local part = ({ Torso = "Chest", Hips = "Pelvis", Neck = "Head", Head = "Head", Tail = "Back", ArmL = "LeftForearm", ArmR = "RightForearm", LegL = "LeftKnee", LegR = "RightKnee" })[zone] or "Chest"
            b.damage:set({ [part] = b.damage.health[part] - 0.14 * e.ImpactStrength })
        end
    end,
    world = function(e, what) workspace:SetAttribute("World", Impact.world(e, what)) end,
})
local function choose(index: number)
    wanted = index
    serial += 1
    local mine = serial
    busy = true
    if actor then -- two full models do not fit into Studio's budget for editable meshes: the old one goes first
        away(actor)
        actor = nil
    end
    task.spawn(function()
        local ok, new = pcall(make, index, pilot.x, pilot.z, pilot.yaw, level, function() return mine ~= serial end)
        if mine ~= serial then
            return
        end
        busy = false
        if not ok then
            warn("MECHLAB", new)
        elseif new then
            actor, blowAt = new, 1
        end
    end)
end
local function reset()
    pilot.x, pilot.z, pilot.yaw, pilot.speed, pilot.rate, pilot.side = 0, 0, 0, 0, 0, 0
    demo = nil
    if drop then
        drop:Skip()
        drop = nil
    end
    if actor then
        actor.bay:Reset()
        actor.loco:stop()
        actor.loco:place(0, 0, 0)
        actor.damage:reset()
        if actor.weapons then actor.weapons:reset() end
        actor.health = 1
    end
end

-- ---- words on the screen -------------------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn = "MechLab", true, false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local text = Instance.new("TextLabel")
text.Size, text.Position, text.BackgroundColor3, text.BackgroundTransparency = UDim2.fromOffset(470, 292), UDim2.fromOffset(10, 44), C3(8, 14, 20), 0.35
text.TextColor3, text.TextSize, text.Font, text.TextXAlignment, text.TextYAlignment = C3(220, 235, 240), 13, Enum.Font.RobotoMono, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
text.Parent = gui
pcall(function()
    game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingTop, pad.Parent = UDim.new(0, 8), UDim.new(0, 6), text

-- ---- markers -----------------------------------------------------------------------------------------------------------------
local dots: { BasePart } = {}
for i = 1, 5 do
    local d = block(V(1.4, 0.25, 1.4), F(0, -50, 0), if i == 5 then C3(80, 200, 255) else C3(255, 70, 50), Enum.Material.Neon)
    d.CanQuery = false
    dots[i] = d
end

-- ---- keys ----------------------------------------------------------------------------------------------------------------------
local down: { [Enum.KeyCode]: boolean } = {}
local function blow(name: string, side: string?)
    if actor and Moves[name] then
        actor.loco.target = nil
        if foe then
            local at = goal()
            actor.loco.target = at
        end
        actor.loco:play(Moves[name], nil, side)
    end
end
local DEMO = {
    { 0.6, "go", 7.4 }, { 7.0, "go", 0 }, { 8.8, "turn", -0.95 }, { 10.45, "turn", 0 }, { 11.6, "guard", true }, { 13, "guard", false }, { 13.2, "blow", 1 }, { 16, "blow", 2 }, { 17.5, "blow", 3 }, { 20.5, "end" },
}
Input.InputBegan:Connect(function(key: InputObject, taken: boolean)
    if taken then return end
    local k = key.KeyCode
    down[k] = true
    local n = k.Value - Enum.KeyCode.One.Value + 1
    if n >= 1 and n <= 6 then
        choose(n)
    elseif actor and actor.combo and (k == Enum.KeyCode.Y or k == Enum.KeyCode.U or k == Enum.KeyCode.K) then -- light, heavy, leg: they chain
        local held = actor.weapons.state == "Hold"
        actor.combo:press(if k == Enum.KeyCode.Y then (if held then "Blade" else "Light") elseif k == Enum.KeyCode.U then (if held then "BladeHeavy" else "Heavy") else "Leg")
    elseif actor and actor.weapons and k == Enum.KeyCode.Seven then
        local w = actor.weapons
        if w.kind == "Plasma" then w:fire() else w:want("Plasma", "R") end
    elseif actor and actor.weapons and k == Enum.KeyCode.Eight then
        actor.weapons:want(if actor.name == "Atlas" then "Hydraulic" elseif actor.name == "Hunter" then "ShoulderCannon" else "Rocket", "R")
    elseif actor and actor.weapons and k == Enum.KeyCode.Nine then
        actor.weapons:want("Missiles")
    elseif actor and actor.weapons and k == Enum.KeyCode.Zero then
        if actor.weapons.kind == "Plasma" then actor.weapons:stow() else actor.weapons:want(if actor.name == "Striker" then "TwinBlades" else "Blade", "R") end
    elseif k == Enum.KeyCode.I then -- reduced effects
        less = not less
        lens.options.less = less
        fx.less = less
        for _, a in { actor, foe } do
            if a then a.gear.less = less end
        end
    elseif k == Enum.KeyCode.Z and foe then -- the second body strikes
        foe.at2 = ((foe.at2 or 0) % #foe.blows) + 1
        local name = foe.blows[foe.at2]
        if Moves[name].contact then foe.loco:play(Moves[name]) end
    elseif k == Enum.KeyCode.F then
        if actor then blow(actor.blows[blowAt], if down[Enum.KeyCode.LeftAlt] then "L" else "R") end
    elseif k == Enum.KeyCode.G then
        if actor then blowAt = blowAt % #actor.blows + 1 end
    elseif k == Enum.KeyCode.P then
        paused = not paused
    elseif k == Enum.KeyCode.T then
        speedScale = if speedScale == 1 then 0.5 elseif speedScale == 0.5 then 0.25 else 1
    elseif k == Enum.KeyCode.C then
        camera = camera % #CAMERAS + 1
        sideAt = nil
    elseif k == Enum.KeyCode.B then
        marks = not marks
    elseif k == Enum.KeyCode.L then
        level = (level + 1) % 3
        choose(wanted)
    elseif k == Enum.KeyCode.R then
        reset()
    elseif k == Enum.KeyCode.X then
        if actor then
            local y = pilot.yaw
            actor.loco:hit(V(math.sin(y) * 0.8 + math.cos(y) * 0.5, 0, math.cos(y) * 0.8 - math.sin(y) * 0.5), 1)
        end
    elseif k == Enum.KeyCode.V then
        reset()
        demo = { t = 0, at = 1, go = 0, turn = 0, guard = false }
    elseif k == Enum.KeyCode.M then -- the bay: next clip; N skips
        if actor and actor.index <= 4 then
            reset()
            actor.bay:play(CLIPS[clipAt])
            clipAt = clipAt % #CLIPS + 1
        end
    elseif k == Enum.KeyCode.O then -- the drop into the pool; N skips
        if actor and actor.index <= 4 and not drop then
            reset()
            local home = V(0, 0, 118)
            drop = Deployment.new({
                map = "HaLong", quality = "Balanced", reduceFx = false, waterY = 3.6, yaw = 0, mine = 1, fov = 50,
                robots = { { id = 1, model = actor.name, loco = actor.loco, spot = home } },
                gameCamera = function() return CFrame.lookAt(home + V(9, 24, 42), home + V(0, 13, -8)) end,
                on = function(event, d)
                    if event == "WaterEntry" and actor then -- a stand-in; the sea itself is the environment's work
                        for _, p in d.feet do
                            table.insert(actor.loco.events, { kind = "step", at = V(p.X, 1, p.Z), side = 1, force = 2 * d.strength })
                        end
                    end
                    workspace:SetAttribute("Drop", string.format("%s%.2f %s; ", if event == "TransportStart" then "" else workspace:GetAttribute("Drop") or "", d.time, event))
                end,
            })
            drop:Start()
        end
    elseif k == Enum.KeyCode.N then
        if drop then drop:Skip() end
        if actor then actor.bay:Skip() end
    elseif k == Enum.KeyCode.Space then
        flying = not flying
    elseif k == Enum.KeyCode.H then
        info = not info
        gui.Enabled = info
    elseif k == Enum.KeyCode.J then -- a second body, to measure two at once
        if foe then
            away(foe)
            foe = nil
        else
            task.spawn(function()
                foe = make(5, pilot.x, pilot.z - 24, pilot.yaw + math.pi, math.max(level, 1), function() return false end)
            end)
        end
    end
end)
Input.InputEnded:Connect(function(key: InputObject)
    down[key.KeyCode] = nil
end)
Input.InputChanged:Connect(function(key: InputObject)
    if key.UserInputType == Enum.UserInputType.MouseWheel then
        free.far = math.clamp(free.far - key.Position.Z * 6, 14, 220)
    elseif key.UserInputType == Enum.UserInputType.MouseMovement and Input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        free.yaw -= key.Delta.X * 0.006
        free.pitch = math.clamp(free.pitch - key.Delta.Y * 0.005, -1.3, 0.35)
    end
end)

-- ---- every frame ------------------------------------------------------------------------------------------------------------------
local cam = workspace.CurrentCamera
cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 50
local focus = V(0, 12, 0)
local shake, clock, frames, slow, fps, spent = 0, 0, {} :: { number }, 0, 0, 0
local lastText, kept = 0, 0
workspace:SetAttribute("Ready", true)

local function drive(dt: number): any
    local go, turn, guard, blade = 0, 0, false, nil :: any
    if demo then
        demo.t += dt
        while DEMO[demo.at] and demo.t >= DEMO[demo.at][1] :: number do
            local what, value = DEMO[demo.at][2], DEMO[demo.at][3]
            if what == "blow" then
                blow(actor.blows[value :: number])
            elseif what == "end" then
                demo = nil
                break
            else
                demo[what :: string] = value
            end
            demo.at += 1
        end
        if demo then
            go, turn, guard = demo.go, demo.turn, demo.guard
        end
    else
        local fast = if down[Enum.KeyCode.LeftShift] then 14 else 7.4
        go = (if down[Enum.KeyCode.W] then fast else 0) - (if down[Enum.KeyCode.S] then 5 else 0)
        turn = (if down[Enum.KeyCode.A] then 1 else 0) - (if down[Enum.KeyCode.D] then 1 else 0)
        guard = down[Enum.KeyCode.Q] == true
        blade = if down[Enum.KeyCode.E] then true else nil
    end
    local act = actor and actor.loco.action
    if act then
        go = 0
    end
    local a = if math.abs(go) > math.abs(pilot.speed) then 7 else 9
    pilot.speed += math.clamp(go - pilot.speed, -a * dt, a * dt)
    pilot.rate += math.clamp(turn - pilot.rate, -3 * dt, 3 * dt)
    pilot.yaw += pilot.rate * dt
    pilot.x -= math.sin(pilot.yaw) * pilot.speed * dt
    pilot.z -= math.cos(pilot.yaw) * pilot.speed * dt
    return { x = pilot.x, z = pilot.z, yaw = pilot.yaw, guard = guard, blade = blade }
end

Run.RenderStepped:Connect(function(real: number)
    table.insert(frames, real)
    if #frames > 240 then
        table.remove(frames, 1)
    end
    local dt = if paused then 0 else math.min(real, 0.1) * speedScale
    clock += dt
    rays = 0
    local began = os.clock()
    if actor then
        local loco = actor.loco
        if actor.combo and dt > 0 then
            actor.combo:step(dt, math.abs(pilot.speed))
            actor.weapons:step(dt, { energy = math.min(1, actor.weapons.energy + dt * 0.05), hurtL = loco.hurt.ArmL, hurtR = loco.hurt.ArmR })
        end
        React.step(actor.react, dt)
        actor.gear:hurt(actor.damage:step(dt))
        local go = drive(dt)
        go.fly, go.high = flying, if actor.name == "Otachi" then 18 else nil
        if actor.bay.clip then
            local more = actor.bay:step(dt)
            go.spin, go.blade = more.spin, more.blade
        end
        local scene = drop and drop:Update(dt)
        dropView = nil
        if scene and scene.control then -- the scene hands over: the pilot stands where it ended
            if not drop.taken then
                drop.taken = true
                pilot.x, pilot.z, pilot.yaw = loco.at.X, loco.at.Z, loco.yaw
                go = drive(0)
            end
            if scene.done then
                drop = nil
            end
        end
        if scene and not scene.control then
            dropView = scene
            local r = drop.robots[1]
            actor.body:light(r.light.reactor, r.light.visor, r.light.lamps)
            actor.body:show(r.pose, r.at)
        else
            local pose = loco:step(dt, go)
            actor.body:light(actor.bay.reactor * actor.damage.reactor, actor.bay.visor * actor.damage.visor, actor.bay.lamps * actor.damage.lamps)
            actor.body:show(pose, V(pilot.x, 0, pilot.z))
        end
        actor.body:weapon(math.max(loco.deploy.L, loco.deploy.R))
        actor.gear.target = if foe then (goal()) else nil
        actor.gear:step(dt)
        actor.gear:lamps(actor.body)
        for _, e in loco.events do
            if e.kind == "mark" then
                sound:play(e.name, actor.gear:mark(e), 1)
                if e.name == "GroundSlam" or e.name == "BodyCollision" or e.name == "KneePlant" then lens:bump(1) end
                if e.name == "MissileFire" and foe then judge(actor, foe, "Missiles", e.side) end
                if e.name == "PlasmaFire" and foe then judge(actor, foe, "Plasma", e.side) end
            elseif e.kind == "contact" and not FARSHOT[e.move] then
                judge(actor, foe, e.move, e.side)
            elseif e.kind == "step" then
                sound:play(if water and e.at.Y < 1 and math.abs(e.at.X) < 55 and math.abs(e.at.Z - 130) < 55 then "StepWet" else "Step", e.at, e.force)
                lens:bump(0.35 * e.force)
            end
        end
        shake = math.max(shake, fx:events(loco.events, actor, water, true))
        table.clear(loco.events)
        for i = 1, 5 do
            local q = loco.limbs[i]
            local dot = dots[i]
            if marks and i == 5 then
                local x, z, w = 0, 0, 0
                for _, l in loco.limbs do x += l.pos.X * l.load z += l.pos.Z * l.load w += l.load end
                dot.CFrame = F(x / w, floor(x / w, z / w) + 0.3, z / w)
            elseif marks and q then
                dot.CFrame = F(q.pos + V(0, 0.2, 0))
                dot.Color = if q.swing then C3(90, 90, 90) else C3(255, 70, 50)
            else
                dot.CFrame = F(0, -50, 0)
            end
        end
    end
    if foe then
        local loco = foe.loco
        foe.at = foe.at or V(loco.at.X, 0, loco.at.Z)
        React.step(foe.react, dt)
        foe.gear:hurt(foe.damage:step(dt))
        foe.body:show(loco:step(dt, { x = foe.at.X, z = foe.at.Z, yaw = math.pi }), foe.at)
        for _, e in loco.events do
            if e.kind == "mark" then
                sound:play(e.name, foe.gear:mark(e), 1, 1.4)
            elseif e.kind == "contact" and actor then
                judge(foe, actor, e.move, e.side)
            end
        end
        fx:events(loco.events, foe, water, true)
        table.clear(loco.events)
    end
    spent += (os.clock() - began - spent) * 0.05
    fx:step(dt)
    sound:step(dt)

    local tall = if actor then actor.body.spec.high[2] * SCALE else 27
    local wide = if actor and actor.name == "Otachi" then 1.5 else 1
    local base = V(pilot.x, floor(pilot.x, pilot.z), pilot.z)
    focus = focus:Lerp(base + V(0, tall * 0.5, 0), 1 - math.exp(-6 * math.max(dt, real * 0.2)))
    local turn = CFrame.Angles(0, pilot.yaw, 0)
    if camera == 1 then
        local at = focus + turn * V(9 * wide, tall * 0.42, 36 * wide)
        cam.CFrame = CFrame.lookAt(at, focus + turn * V(3, 1, -24))
    elseif camera == 2 then
        sideAt = sideAt or { at = V(pilot.x + 74 * wide, 13, pilot.z - 24), to = V(pilot.x, 12.5, pilot.z - 24) }
        if (V(sideAt.to.X, 0, sideAt.to.Z) - V(pilot.x, 0, pilot.z)).Magnitude > 40 then
            sideAt = nil
        else
            cam.CFrame = CFrame.lookAt(sideAt.at, sideAt.to)
        end
    elseif camera == 3 then
        cam.CFrame = CFrame.lookAt(focus + turn * V(-20 * wide, 0, -44 * wide), focus)
    elseif camera == 6 then
        local to = if foe then { at = foe.at or foe.loco.at, tall = 22 } else nil
        lens.mode = "Fight"
        local cf, fov = lens:step(dt, { at = base, yaw = pilot.yaw, tall = tall }, to, function(a: Vector3, b: Vector3): number?
            local hit = workspace:Raycast(a, b - a, params)
            return if hit then hit.Distance / (b - a).Magnitude else nil
        end)
        cam.CFrame, cam.FieldOfView = cf, fov
    elseif camera == 4 then
        cam.CFrame = CFrame.lookAt(base + turn * V(-14 * wide, 2.2, -26 * wide), focus + V(0, 4, 0))
    else
        cam.CFrame = F(focus) * CFrame.Angles(0, free.yaw, 0) * CFrame.Angles(free.pitch, 0, 0) * F(0, 0, free.far)
    end
    if camera ~= 6 then cam.FieldOfView = 50 end
    if dropView and dropView.camera then
        cam.CFrame, cam.FieldOfView = dropView.camera, dropView.fov
    elseif actor and actor.bay.camera then
        local at, fov = Maint.lens(actor.bay.camera, actor.loco, actor.bay.cameraAt)
        cam.CFrame, cam.FieldOfView = at, fov
    end
    shake *= math.exp(-7 * dt)
    if camera ~= 2 and camera ~= 6 and not less and shake > 0.01 then
        cam.CFrame *= CFrame.Angles(math.sin(clock * 41) * shake * 0.004, math.sin(clock * 33) * shake * 0.003, 0)
    end
    if os.clock() - lastText > 0.25 then
        lastText = os.clock()
        local sorted = table.clone(frames)
        table.sort(sorted)
        local sum = 0
        for _, t in sorted do sum += t end
        local n = #sorted
        fps = n / sum
        local p95, p99 = sorted[math.max(1, math.floor(n * 0.95))] * 1000, sorted[math.max(1, math.floor(n * 0.99))] * 1000
        local stat = string.format("FPS %.0f   p95 %.1f ms   p99 %.1f ms\nchuyển động + xương %.2f ms   tia %d   bộ nhớ %.0f MB", fps, p95, p99, spent * 1000, rays, Stats:GetTotalMemoryUsageMb())
        workspace:SetAttribute("Stat", stat)
        local l = actor and actor.loco
        text.Text = `{if actor then TITLES[actor.index] else "..."}{if busy then "  (đang dựng)" else ""}\n{stat}\n`
            .. (if actor then string.format("LOD%d   %d tam giác   %d mesh   %d xương\ntốc độ %.1f   nhịp %.2f s   bước %.1f stud\nđòn (F, đổi G): %s%s", actor.body.level, actor.body.triangles, #actor.body.parts, actor.body.bones, math.abs(pilot.speed), l.T or 0, l.stepLen or 0, actor.blows[blowAt], if l.action then string.format("  %.2f s", l.action.t) else "") else "")
            .. `\n\n1-6 chọn model   WASD đi   Shift nhanh\nQ đỡ   E vũ khí   X trúng đòn   V tự diễn\nC camera: {CAMERAS[camera]}   T tốc độ {speedScale}x\nP dừng   B chân trụ/trọng tâm   L LOD\nJ thêm Leatherback   Z nó đánh   R đặt lại   H ẩn bảng\nM bảo dưỡng: {CLIPS[clipAt]}   N bỏ qua   O thả xuống biển   Space bay (Otachi)\nY nhẹ  U nặng  K chân   7 plasma  8 phản lực/pháo  9 tên lửa  0 kiếm   I giảm hiệu ứng`
    end
end)
lamp.CanQuery = false
dummy.CanQuery = false
choose(1)
