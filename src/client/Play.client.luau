--!strict
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
RS:WaitForChild("Titan"):WaitForChild("Config")
RS:WaitForChild("Command")
RS:WaitForChild("Frame")
local W = require(script.Parent.Port)
local rig = require(script.Parent.Rig)
local make = require(script.Parent.Hud)
local AnimMath = require(script.Parent.AnimMath)
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local port = W.build()
local effects = require(script.Parent.Effects)()
local cam = workspace.CurrentCamera :: Camera
cam.CameraType = Enum.CameraType.Scriptable
local state: any = {
    lite = true,
    menu = false,
    photo = false,
    bag = false,
    watch = false,
    signals = false,
    cockpit = false,
    pads = {},
    use = "",
}
local latest: any = nil
local rendered: any = nil
local hud: any = nil
local number = 0
local Highlights = require(script.Parent.Highlights)
local highlights = Highlights()
local replayStart, replayDuration = 0, 0
local replay: { any } = {}
local replayAt = 0
local lastPage = ""
local clock = 0
local stick = Vector2.zero
local aim = 0
local held: any = nil
local facing = V(0, 0, -1)
local function send(k: string, v: number?, w: number?)
    if not latest or state.watch then
        return
    end
    number += 1
    RS.Command:FireServer(latest.epoch, number, k, v or 0, w or 0)
end
local function beginHold(input: any, dir: number)
    if held or state.watch or not latest or not latest.s or latest.s.status ~= "Play" then return end
    local m = latest.s.mechs[latest.index]
    if m.window <= latest.s.t then return end
    held = { input = input, token = m.attempt, dir = dir }
    state.menu = false
    send("Hold", m.attempt)
end
local function endHold(input: any, cancelled: boolean)
    if not held or (input and input ~= held.input and
        (input.UserInputType ~= Enum.UserInputType.Keyboard or input.KeyCode ~= held.input.KeyCode)) then return end
    local dir = held.dir
    if dir == 0 and latest.seat == "Right" then
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir = -1
        elseif UIS:IsKeyDown(Enum.KeyCode.D) then dir = 1
        elseif math.abs(aim) > 0.15 then dir = math.sign(aim) end
    end
    send(if cancelled then "Drop" else "Release", held.token, dir)
    held = nil
end
UIS.InputEnded:Connect(function(o)
    endHold(o, o.UserInputState == Enum.UserInputState.Cancel)
end)
UIS.WindowFocusReleased:Connect(function() endHold(nil, true) end)
local function refresh(d: any)
    if not d then
        return
    end
    rendered = d
    hud.paint(d, state)
    local page = if not d.s then "Home" elseif d.s.status == "Play" or state.watch then "Play" else "Report"
    if page ~= lastPage then
        hud.select(page)
        lastPage = page
    end
end
local function act(k: string, v: number?)
    if not latest or state.watch then
        return
    end
    local s = latest.s
    if k == "Hand" then
        state.hand = not state.hand
    elseif k == "Lite" then
        state.lite = not state.lite
    elseif k == "Photo" then
        state.photo = not state.photo
    elseif k == "Bag" then
        state.bag = not state.bag
    elseif k == "Menu" then
        state.menu = not state.menu
        state.signals = false
    elseif k == "Cockpit" then
        if not s then
            state.photo = not state.photo
        else
            state.cockpit = not state.cockpit
        end
        state.menu = false
    elseif k == "Ping" then
        state.signals = not state.signals
        state.menu = false
    elseif k == "Replay" and s and s.status ~= "Play" then
        replay = highlights.clip()
        if #replay == 0 then return end
        state.watch = true
        replayStart = replay[1].s.t
        replayDuration = replay[#replay].s.t - replayStart
        replayAt = clock
        refresh(replay[1])
        return
    else
        state.menu = false
        state.signals = false
        if k == "Pad" then
            k = state.pads[v] or ""
        end
        if k == "Context" then
            k = state.use
        end
        if k == "Join" and latest.ready then
            k = "Unready"
        end
        if
            k == "Skill"
            or k == "Tune"
            or k == "Evolve"
            or k == "Fuse"
            or k == "Recycle"
            or k == "Craft"
            or k == "Home"
        then
            if
                k ~= "Skill"
                and not (k == "Home" and s and s.status ~= "Play")
                and (state.confirm ~= k or state.timeout < clock)
            then
                state.confirm = k
                state.timeout = clock + 3
                state.menu = k == "Home"
                refresh(latest)
                return
            end
        end
        state.confirm = nil
        if k ~= "" then
            send(k, v)
        end
    end
    refresh(latest)
end
hud = make(act, beginHold)
RS.Frame.OnClientEvent:Connect(function(d: any)
    if not latest or latest.epoch ~= d.epoch or (latest.s and not d.s) then
        held = nil
        highlights = Highlights()
        replay = {}
        state.watch = false
        state.menu = false
        state.photo = false
        state.cockpit = false
        state.confirm = nil
        state.signals = false
    end
    if held and (not d.s or d.s.status ~= "Play" or d.s.mechs[d.index].window <= d.s.t
        or held.token ~= d.s.mechs[d.index].attempt) then held = nil end
    latest = d
    if d.s and d.s.status == "Play" then
        highlights.record(d)
    end
    if not state.watch then
        refresh(d)
    end
end)
local map: any = {
    Q = "Guard",
    LeftShift = "Dash",
    E = "Gun",
    R = "Finish",
    X = "Vent",
    H = "Repair",
    Z = "Ping",
    K = "Skill",
    T = "Slow",
    B = "Target",
    V = "Cockpit",
    L = "Lite",
    One = "Pump",
    Two = "Rail",
    Y = "Cannon",
    J = "Burst",
    Tab = "Menu",
    ButtonL2 = "Guard",
    ButtonR1 = "Gun",
    ButtonL1 = "Dash",
    ButtonB = "Repair",
    DPadUp = "Menu",
    DPadRight = "Target",
    DPadLeft = "Vent",
    DPadDown = "Ping",
}
UIS.InputBegan:Connect(function(o, used)
    if not latest or UIS:GetFocusedTextBox() then
        return
    end
    local k = o.KeyCode.Name
    if used and k ~= "Tab" then
        return
    end
    if not latest.s then
        if k == "Return" then
            act("Join")
        elseif k == "L" or k == "V" then
            act(map[k])
        end
        return
    end
    if latest.s.status ~= "Play" then
        return
    end
    local seat = latest.seat
    if k == "G" or ((k == "C" or k == "ButtonY") and state.use == "Emergency") then
        beginHold(o, 0)
    elseif o.UserInputType == Enum.UserInputType.MouseButton1 or k == "ButtonR2" then
        act(if seat == "Right" then "Right" else "Left")
    elseif o.UserInputType == Enum.UserInputType.MouseButton2 then
        if seat == "Right" then
            act("Target")
        else
            act("Right")
        end
    elseif k == "F" or k == "ButtonX" then
        local m = latest.s.mechs[latest.index]
        act(if seat == "Right" or (seat == "Solo" and m.counter > latest.s.t) then "Pull" else "Pin")
    elseif k == "C" or k == "ButtonY" then
        act(if state.use ~= "" then state.use else "Drive")
    elseif map[k] then
        act(map[k])
    end
end)
UIS.InputChanged:Connect(function(o)
    if o.KeyCode == Enum.KeyCode.Thumbstick2 then
        aim = o.Position.X
    end
    if o.UserInputType == Enum.UserInputType.MouseMovement and latest and latest.seat == "Right" then
        aim = math.clamp(o.Position.X / math.max(1, cam.ViewportSize.X) * 2 - 1, -1, 1)
    end
    if o.KeyCode == Enum.KeyCode.Thumbstick1 then
        stick = Vector2.new(o.Position.X, -o.Position.Y)
    end
end)
local function key(k: Enum.KeyCode): number
    return if UIS:IsKeyDown(k) then 1 else 0
end
local team: any = {}
local beast: any = nil
local add: any = nil
local sent = 0
local function disposeRig(old: any)
    if not old then
        return
    end
    if old.destroy then
        old.destroy()
    elseif old.root then
        old.root:Destroy()
    end
end
local function ensure(old: any, foe: boolean, keyId: number, tint: number?): any
    if old and old.key == keyId and old.tint == tint then
        return old
    end
    disposeRig(old)
    local built = rig(foe, keyId, tint)
    built.tint = tint
    return built
end
local beam = W.box(workspace, V(1, 1, 1), F(0, -20, 0), Color3.fromHex("5fffea"), Enum.Material.Neon)
local beamColGun = Color3.fromHex("5fffea")
local beamColBurst = Color3.fromHex("ffb84d")
local flare = W.box(workspace, V(1, 1, 1), F(0, -20, 0), Color3.fromHex("ffc958"), Enum.Material.Neon, "Ball")
local hitTime = 0
local lastHit = -1
local flash = 0
local curFov = 61
local trauma = AnimMath.traumaNew()
local function view(pos: Vector3, focus: Vector3, fov: number, dt: number, fast: boolean?, roll: number?)
    local safePos = V(pos.X, math.max(4.5, pos.Y), pos.Z)
    local cf = CFrame.lookAt(safePos, focus) * A(0, 0, roll or 0)
    cam.CameraType = Enum.CameraType.Scriptable
    cam.CFrame = cam.CFrame:Lerp(cf, if fast then 1 else 1 - math.exp(-dt * 8))
    cam.Focus = F(focus)
    curFov = if fast then fov else AnimMath.lerp(curFov, fov, 1 - math.exp(-dt * 9))
    cam.FieldOfView = curFov
end
local prev = 0
local lastClock = 0
local simT = -1
local function update(dt: number)
    clock += dt
    if hud and hud.step then
        hud.step(dt)
    end
    if not latest then
        return
    end
    if state.confirm and clock > state.timeout then
        state.confirm = nil
    end
    if state.watch then
        local elapsed = clock - replayAt
        if elapsed > replayDuration + 0.2 or not latest.s then
            state.watch = false
            refresh(latest)
        else
            while
                #replay > 1
                and replay[2].s.t - replayStart <= elapsed
            do
                table.remove(replay, 1)
            end
            if rendered ~= replay[1] then
                refresh(replay[1])
            end
        end
    end
    local d = rendered
    local s = d.s
    port(s, state.lite)
    if add and (not s or not s.add) then
        disposeRig(add)
        add = nil
    end
    local count = if s then #s.mechs else 1
    for i = #team, count + 1, -1 do
        disposeRig(team[i])
        team[i] = nil
    end
    if not s then
        if beast then
            disposeRig(beast)
            beast = nil
        end
        beam.Transparency = 1
        flare.Transparency = 1
        effects(nil, nil, clock, state.lite)
        team[1] = ensure(team[1], false, d.frame, d.tint)
        team[1].draw(
            { x = 0, z = 0, yaw = 0, hp = 100, step = 0, walk = 0, hit = 0, action = "", aim = 0, guard = 0 },
            clock,
            dt
        )
        local theta = if state.photo then clock * 0.38 else 0.62 + math.sin(clock * 0.23) * 0.16
        local off = if state.photo then 0 else -8.4
        local focus = V(-math.cos(theta) * off, 13, -math.sin(theta) * off)
        view(focus + V(math.sin(theta) * 43, 2, -math.cos(theta) * 43), focus, 49, dt)
        return
    end
    local m, e = s.mechs[d.index], s.enemy
    if simT ~= s.t then
        simT = s.t
        lastClock = clock
    end
    local t = s.t + math.min(0.1, clock - lastClock)
    local reduceFx = hud ~= nil and hud.reduceFx ~= nil and hud.reduceFx()
    local impulse = effects(m, e, clock, state.lite, s, reduceFx)
    if impulse > 0 and not state.watch then
        AnimMath.traumaAdd(trauma, impulse)
    end
    local sx, sy, sroll = AnimMath.traumaStep(trauma, dt, state.lite or reduceFx or state.watch)
    local center = V(m.x, 14, m.z)
    local target = V(e.x, if e.kind == 3 then 16 else 9, e.z)
    if m.target == 2 then
        target -= V(0, 6, 0)
    elseif m.target == 3 then
        target += V(-math.sin(e.yaw) * 11, 0, math.cos(e.yaw) * 11)
    end
    local dir = V(e.x - m.x, 0, e.z - m.z)
    if dir.Magnitude > 0.1 then
        facing = dir.Unit
    end
    local right = facing:Cross(Vector3.yAxis)
    if not state.watch and s.status == "Play" and clock - sent >= 0.075 then
        sent = clock
        if d.seat ~= "Right" then
            local axis = Vector2.new(
                key(Enum.KeyCode.D) - key(Enum.KeyCode.A),
                key(Enum.KeyCode.S) - key(Enum.KeyCode.W)
            ) + hud.axis()
            if stick.Magnitude > 0.13 then
                axis += stick
            end
            local move = right * axis.X - facing * axis.Y
            send("Move", move.X, move.Z)
        else
            send("Aim", aim)
        end
    end
    if m.impact ~= lastHit then
        lastHit = m.impact
        if lastHit > 0 then
            hitTime = clock + 0.105
            flash = clock + 0.24
        end
    end
    local freeze = if not state.lite and not reduceFx and clock < hitTime then 0.001 else dt
    local camPos = cam.CFrame.Position
    local lowRate = clock - prev >= 1 / 30
    if lowRate then
        prev = clock
    end
    for i, b in ipairs(s.mechs :: { any }) do
        team[i] = ensure(team[i], false, b.frame, b.tint)
        local distCam = math.sqrt((b.x - camPos.X) ^ 2 + (b.z - camPos.Z) ^ 2)
        local lod = AnimMath.lodTier(distCam, state.lite or reduceFx, i == d.index)
        if lod == 0 or lowRate then
            team[i].draw(b, t, if lod == 0 then freeze else math.max(freeze, 1 / 30), lod)
        end
    end
    beast = ensure(beast, true, e.kind)
    local foeDistCam = math.sqrt((e.x - camPos.X) ^ 2 + (e.z - camPos.Z) ^ 2)
    local foeLod = AnimMath.lodTier(foeDistCam, state.lite or reduceFx, false)
    if foeLod == 0 or lowRate then
        beast.draw(e, t, if foeLod == 0 then freeze else math.max(freeze, 1 / 30), foeLod)
    end
    if s.add then
        add = ensure(add, true, 1)
        local addDistCam = math.sqrt((s.add.x - camPos.X) ^ 2 + (s.add.z - camPos.Z) ^ 2)
        local addLod = AnimMath.lodTier(addDistCam, state.lite or reduceFx, false)
        if addLod == 0 or lowRate then
            add.draw(s.add, t, if addLod == 0 then freeze else math.max(freeze, 1 / 30), addLod)
        end
    end
    local fire = m.action == "Gun" or m.action == "Burst"
    if fire and t >= m.when - 0.03 and t < m.when + 0.19 then
        if m.action == "Gun" and s.add and (m.x - s.add.x) ^ 2 + (m.z - s.add.z) ^ 2 < 110 ^ 2 then
            target = V(s.add.x, 9, s.add.z)
        end
        local start = center + right * 7 + facing * 8
        local thick = if m.action == "Burst" then 2.35 else 1.35
        beam.Color = if m.action == "Burst" then beamColBurst else beamColGun
        beam.Size = V(thick, thick, (target - start).Magnitude)
        beam.CFrame = CFrame.lookAt((start + target) * 0.5, target)
        beam.Transparency = 0.1
    else
        beam.Transparency = 1
    end
    if clock < flash then
        flare.Position = target - facing * 5
        flare.Size = Vector3.one * (2 + 10 * (1 - (flash - clock) / 0.24))
        flare.Transparency = 1 - (flash - clock) / 0.24
    else
        flare.Transparency = 1
    end
    local shakeVec = right * sx + V(0, sy, 0)
    if state.cockpit and not state.watch then
        local eye = center + V(0, 8, 0) + facing * 6 + shakeVec * 0.45
        view(eye, eye + facing * 40 + V(0, -5, 0), 82, dt, true, sroll * 0.6)
    else
        local radius = math.clamp(dir.Magnitude * 0.36, 16, 39)
        local focus = center + facing * radius + right * (4 + (if d.seat == "Right" then 5 * m.aim else 0))
        local side = if state.watch then -41 else math.clamp(41 - dir.Magnitude * 0.2, 16, 39)
        local pos = center - facing * 29 + right * side + V(0, if state.watch then 12 else 24, 0) + shakeVec
        if m.action == "Finish" and not state.lite then
            pos = center + right * 42 + V(0, 1, 0) + shakeVec * 0.5
        end
        local targetFov = if state.watch
            then 54
            elseif not state.lite and not reduceFx and (m.dash or 0) > t then 64.5
            elseif not state.lite and not reduceFx and ((m.od or 0) > t or m.mode == "Critical") then 63
            else 61
        view(pos, focus + V(0, sy * 0.5, 0), targetFov, dt, false, sroll)
    end
end
Run:BindToRenderStep("TSBridge", Enum.RenderPriority.Camera.Value + 1, update)
