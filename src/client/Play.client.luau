--!strict
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
RS:WaitForChild("Titan"):WaitForChild("Config")
RS:WaitForChild("Command")
RS:WaitForChild("Frame")
local W = require(script.Parent.Port)
local C = require(RS.Titan.Config)
local actors = require(script.Parent.MechActor) :: any
local Clash, CombatWorld = require(script.Parent.Clash) :: any, require(script.Parent.CombatWorld) :: any
local make = require(script.Parent.Hud)
local AnimMath = require(script.Parent.AnimMath)
local Keybinds = require(script.Parent.Keybinds)
local Cinematic = require(script.Parent.Cinematic)
local WaterFx = require(script.Parent.WaterFx)
local CameraRig = require(script.Parent.CameraRig)
local HangarLive, HangarPanel = require(script.Parent.HangarLive) :: any, require(script.Parent.HangarPanel) :: any
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local port = W.build()
W.above = function(pos: Vector3, focus: Vector3): (Vector3, Vector3) -- the camera stays out of the ground, and out of a deep sea with more than water in the picture
    local deep = (require(script.Parent.WorldTerrain) :: any).sea or 0
    if math.abs(pos.Z) > 900 then return V(pos.X, math.max(0.4, pos.Y), pos.Z), focus end -- in the bay a lens may stand at the height of a man
    if deep < 9 or math.abs(pos.Z) > 900 then return V(pos.X, math.max(4.5, pos.Y), pos.Z), focus end
    return V(pos.X, math.max(deep + 4, pos.Y), pos.Z), V(focus.X, math.max(deep + 4.8, focus.Y), focus.Z)
end
W.report = function(s: any) -- in Studio only: what is really running, so a picture or a fault can be matched to it
    local info = game:GetService("ReplicatedStorage"):FindFirstChild("BuildInfo") -- only tools/play_place060.mjs puts it there
    if not info or not Run:IsStudio() then return end
    task.delay(5, function()
        local meshes, root = 0, workspace
        for _, p in root:GetDescendants() do if p:IsA("MeshPart") then meshes += 1 end end
        local bodies = {}
        for _, a in actors.live do table.insert(bodies, `{a.name} {if a.ready then "model" else "blocks"}`) end
        for name, why in actors.failed do table.insert(bodies, `{name} failed: {why}`) end
        local issue = "none"
        for _, c in workspace:GetChildren() do issue = c:GetAttribute("MeshIssue") or issue end
        print(`[TITAN] build {(info :: StringValue).Value} | map {s.map} | mission {s.mode} | sea {(require(script.Parent.WorldTerrain) :: any).sea or "dry"} | {table.concat(bodies, ", ")} | meshes {meshes} | missing {issue}`)
    end)
end
local City = require(script.Parent.CityLife) :: any
local townHit, townBlow, crowd = 0, nil :: any, {} :: { any }
-- Map keys F1 to F4 are for a test place alone: a value named WorldQA in the workspace, and only inside Studio.
local function worldQA(): boolean
    return Run:IsStudio() and workspace:FindFirstChild("WorldQA") ~= nil
end
local effects = require(script.Parent.Effects)()
do -- everything that splashes asks the same map
    local Land = require(script.Parent.WorldTerrain) :: any
    local function sea(): number? return Land.sea end
    local bodies, crews = require(script.Parent.MechFx) :: any, require(script.Parent.DropAir) :: any
    WaterFx.sea, bodies.sea, crews.sea = sea, sea, sea
    actors.level = function(x: number, z: number, match: any): number? -- how high the water stands at a point, nil on dry land
        if math.abs(z) > 900 then return nil end -- the bay
        if Land.sea then return Land.sea end
        local deep = WaterFx.waterDepthAt(match, x, z)
        return if deep >= 4 then 0.25 elseif deep > 0 then 2.08 else nil
    end
end
local waterFx = WaterFx.new()
local fightLight = require(script.Parent.MechLight).new(workspace) :: any
local Telegraph = require(script.Parent.Telegraph) :: any
local telegraph = Telegraph.new(workspace)
local small = UIS.TouchEnabled and not UIS.MouseEnabled -- a phone or a tablet: lighter bodies when Lite is on
local cockpitOverlay = CameraRig.makeCockpitOverlay()
local lens = (require(script.Parent.CameraClear) :: any).new() -- no wall between the pilot and the machine
do
    local Clear = require(script.Parent.CameraClear) :: any
    lens.houses = function(): { any } return if City.active then City.active.houses else {} end
    Clear.maps = function(): Instance?
        for _, c in workspace:GetChildren() do
            if c:IsA("Folder") and (string.find(c.Name, "^World_") or string.find(c.Name, "^Bến 07")) then return c end
        end
        return nil
    end
    if (require(script.Parent.WorldTerrain) :: any).ready() then -- not in a test without an engine
        local rock = RaycastParams.new()
        rock.FilterType, rock.IgnoreWater = Enum.RaycastFilterType.Include, true
        rock.FilterDescendantsInstances = { workspace.Terrain }
        Clear.ray = function(from: Vector3, to: Vector3): number
            local way = to - from
            local far = way.Magnitude
            local hit = if far > 1 then workspace:Raycast(from, way, rock) else nil
            return if hit then math.clamp((hit.Distance - 2.5) / far, 0, 1) else 1
        end
    end
end
local Viewer = require(script.Parent.Viewer) :: any
local orbit, orbitShot = Viewer.new(33, 15, 40), Viewer.new(46, 16, 90) -- round the machine in the bay, round the fight in the replay
local Rumble = require(script.Parent.Rumble) :: any
local rumble = Rumble.new(function(big: boolean, k: number)
    pcall(function() -- not every pad has motors
        game:GetService("HapticService"):SetMotor(Enum.UserInputType.Gamepad1, if big then Enum.VibrationMotor.Large else Enum.VibrationMotor.Small, k)
    end)
end)
local headRoom = (require(script.Parent.CockpitLive) :: any).new() -- pilots and machinery round the lens in the cockpit view
local dock = require(script.Parent.Dock).new()
local berthX, berthZ, berthYaw = 0, 0, 0 -- where the launch shot found the chassis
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
    camMode = "Heavy", -- low: a machine this tall is looked up at
    angle = "Side", -- of the replay
    still = false, -- the replay stands still
    xray = false,
    motion = nil,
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
local repeatAction: string? = nil
local repeatNext = 0
local keyStore = Keybinds.new()
local synced = 0
local cin = Cinematic.new()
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
    if o.UserInputType == Enum.UserInputType.MouseButton1 or o.UserInputType == Enum.UserInputType.MouseButton2 then
        repeatAction = nil
    end
    endHold(o, o.UserInputState == Enum.UserInputState.Cancel)
end)
UIS.WindowFocusReleased:Connect(function()
    repeatAction = nil
    endHold(nil, true)
end)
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
-- Options use the same Command channel as numbers. Order matches Record.options on the server.
local SCALES = { 0.9, 1, 1.08 }
local function saveOption(i: number)
    local o: any = keyStore.settings
    local values: { any } = { o.reduceFx, o.subtitles, o.holdRepeat, state.hand, state.lite }
    local n = if i == 6
        then (if o.hudScale < 0.95 then 1 elseif o.hudScale < 1.05 then 2 else 3)
        elseif i == 7 then (if o.lang == "en" then 2 else 1)
        elseif i == 8 then o.sense
        elseif i == 9 then (if o.rumble then 1 else 0)
        elseif i == 10 then (if o.side then 1 else 0)
        elseif values[i] then 1
        else 0
    number += 1
    RS.Command:FireServer(latest.epoch, number, "Option", i, n)
end
local function saveBind(i: number)
    local item = Keybinds.list()[i]
    local code = if item then (Enum.KeyCode :: any)[keyStore.actionToKey[item.action]].Value else 0
    number += 1
    RS.Command:FireServer(latest.epoch, number, "Bind", i, code)
end
local function loadOptions(o: any)
    local names: { [number]: string } = {}
    for _, key in ipairs(Enum.KeyCode:GetEnumItems()) do
        names[key.Value] = key.Name
    end
    local layout: { string } = {}
    for i, code in ipairs(o.binds :: { number }) do
        layout[i] = names[code]
    end
    Keybinds.load(keyStore, layout)
    local set = keyStore.settings
    set.reduceFx, set.subtitles, set.holdRepeat = o.reduceFx == 1, o.subtitles == 1, o.hold == 1
    set.hudScale, set.lang = SCALES[o.scale] or 1, if o.lang == 2 then "en" else "vi"
    set.sense, set.rumble, set.side = o.sense or 2, o.rumble ~= 0, o.side == 1
    state.hand, state.lite = o.hand == 1, o.lite == 1
    hud.reload()
end
local function act(k: string, v: number?)
    if latest and k == "SaveOption" then
        saveOption(v or 0)
        return
    elseif latest and k == "SaveBind" then
        saveBind(v or 0)
        return
    end
    if latest and state.watch and (k == "Angle" or k == "Still" or k == "EndWatch") then
        if k == "Angle" then
            state.angle = Viewer.next(state.angle)
        elseif k == "Still" then
            state.still = not state.still
        else
            state.watch = false
            refresh(latest)
            return
        end
        refresh(rendered)
        return
    end
    if not latest or state.watch then
        return
    end
    local s = latest.s
    if k == "XRay" then
        state.xray = not state.xray
        refresh(latest)
        return
    elseif k == "Motion" then
        local list = Viewer.motions(latest.frame)
        state.motionAt = ((state.motionAt or 0) + (v or 1) - 1) % #list + 1
        state.motion = table.clone(list[state.motionAt]) -- a new table: the same one again is shown again
        refresh(latest)
        return
    end
    if k == "Hand" then
        state.hand = not state.hand
        saveOption(4)
    elseif k == "Lite" then
        state.lite = not state.lite
        saveOption(5)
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
            state.camMode = CameraRig.nextMode(state.camMode)
            state.cockpit = state.camMode == "Cockpit"
        end
        state.menu = false
    elseif k == "CinSkip" then
        Cinematic.skip(cin)
        state.finaleSkip = true
        if hud and hud.setCinematic then
            hud.setCinematic(false, "", "", "", "")
        end
        return
    elseif k == "Ping" then
        state.signals = not state.signals
        state.menu = false
    elseif k == "Replay" and s and s.status ~= "Play" then
        replay = highlights.clip()
        if #replay == 0 then return end
        state.watch, state.still = true, false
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
        if k == "Guard" and s and s.status == "Play" and s.enemy and s.enemy.state == "Wind" and hud and hud.recordGuard then
            hud.recordGuard((s.enemy.untilAt or 0) - s.t)
        end
        if k == "Join" then
            v = state.cinema
        end
        if k ~= "" then
            send(k, v)
        end
    end
    refresh(latest)
end
hud = make(act, beginHold, keyStore)
RS.Frame.OnClientEvent:Connect(function(d: any)
    if latest and (d.epoch < latest.epoch or (d.epoch == latest.epoch and d.s and latest.s and d.s.t < latest.s.t)) then
        return -- an older frame overtaken on the way
    end
    if not latest or latest.epoch ~= d.epoch or (latest.s and not d.s) then
        held = nil
        repeatAction = nil
        Cinematic.reset(cin, d.epoch)
        if hud and hud.setCinematic then
            hud.setCinematic(false, "", "", "", "")
        end
        highlights = Highlights()
        replay = {}
        state.watch = false
        state.menu = false
        state.photo = false
        state.cockpit = false
        if state.camMode == "Cockpit" then
            state.camMode = "Heavy"
        end
        state.confirm = nil
        state.signals = false
    end
    if held and (not d.s or d.s.status ~= "Play" or d.s.mechs[d.index].window <= d.s.t
        or held.token ~= d.s.mechs[d.index].attempt) then held = nil end
    latest = d
    if d.options and d.sync ~= synced then
        synced = d.sync
        loadOptions(d.options)
    end
    if d.s and d.s.status == "Play" then
        highlights.record(d)
    end
    if not state.watch then
        refresh(d)
    end
end)
local fixedMap: any = {
    One = "Pump",
    Two = "Rail",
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
    -- Nếu cửa sổ Đổi phím đang chờ nhấn phím mới thì ưu tiên tiêu thụ phím đó
    if k ~= "Unknown" and hud and hud.captureKey and hud.captureKey(k) then
        return
    end
    if used and k ~= "Tab" then
        return
    end
    if state.watch then
        if k == "Space" or k == "ButtonA" then act("Still")
        elseif k == "V" or k == "ButtonY" or Keybinds.actionForKey(keyStore, k) == "Cockpit" then act("Angle")
        elseif k == "Return" or k == "Escape" or k == "ButtonB" then act("EndWatch") end
        return
    elseif not latest.s and (k == "X" or state.photo and (k == "Right" or k == "Left" or k == "ButtonX" or k == "DPadRight" or k == "DPadLeft")) then
        if k == "X" or k == "ButtonX" then act("XRay") else act("Motion", if k == "Left" or k == "DPadLeft" then -1 else 1) end
        return
    end
    -- Phím QA chuyển nhanh 3 chiến trường (F1 Thượng Hải, F2 New York, F3 Hạ Long, F4 đổi ánh sáng Thượng Hải)
    if k == "F6" and City.active and City.active.last.m1 and worldQA() then -- a blow for the nearest house
        City.active:nearest(City.active.last.m1.x, City.active.last.m1.z, 34)
        return
    end
    if string.match(k, "^F[1-4]$") and W.controller and worldQA() then
        if k == "F1" then
            W.controller.selectMap("Shanghai")
            return
        elseif k == "F2" then
            W.controller.selectMap("NewYork")
            return
        elseif k == "F3" then
            W.controller.selectMap("HaLong")
            return
        elseif k == "F4" then
            W.controller.toggleShanghaiLight(state.lite)
            return
        end
    end
    if state.finale and (k == "Return" or k == "Space" or k == "Escape" or k == "ButtonA" or k == "ButtonB") then
        state.finaleSkip = true
        return
    end
    local mapped = fixedMap[k] or Keybinds.actionForKey(keyStore, k)
    if not latest.s then
        if k == "Return" then
            act("Join")
        elseif mapped == "Lite" or mapped == "Cockpit" then
            act(mapped)
        end
        return
    end
    if cin.kind ~= "None" then
        Cinematic.skip(cin)
        if hud and hud.setCinematic then
            hud.setCinematic(false, "", "", "", "")
        end
    end
    if latest.s.status ~= "Play" then
        return
    end
    local seat = latest.seat
    if k == "G" or ((k == "C" or k == "ButtonY") and state.use == "Emergency") then
        beginHold(o, 0)
    elseif o.UserInputType == Enum.UserInputType.MouseButton1 or k == "ButtonR2" then
        local strikeAct = if seat == "Right" then "Right" else "Left"
        act(strikeAct)
        if o.UserInputType == Enum.UserInputType.MouseButton1 and hud and hud.holdRepeat and hud.holdRepeat() then
            repeatAction = strikeAct
            repeatNext = clock + 0.24
        end
    elseif o.UserInputType == Enum.UserInputType.MouseButton2 then
        if seat == "Right" then
            act("Target")
        else
            act("Right")
            if hud and hud.holdRepeat and hud.holdRepeat() then
                repeatAction = "Right"
                repeatNext = clock + 0.24
            end
        end
    elseif mapped == "Pin" or k == "ButtonX" then
        local m = latest.s.mechs[latest.index]
        act(if seat == "Right" or (seat == "Solo" and m.counter > latest.s.t) then "Pull" else "Pin")
    elseif k == "C" or k == "ButtonY" then
        act(if state.use ~= "" then state.use else "Drive")
    elseif mapped then
        act(mapped)
    end
end)
-- Dragging turns the viewer of the bay and the free angle of the replay; the wheel or two fingers come closer.
local grip: { [any]: Vector3 } = {}
local function turning(): any
    if not latest then return nil end
    if state.watch then return if state.angle == "Free" then orbitShot else nil end
    return if state.photo and not latest.s then orbit else nil
end
UIS.InputBegan:Connect(function(o, used)
    if not used and (o.UserInputType == Enum.UserInputType.Touch or o.UserInputType == Enum.UserInputType.MouseButton1) then
        grip[if o.UserInputType == Enum.UserInputType.Touch then o else "mouse"] = o.Position
    end
end)
UIS.InputEnded:Connect(function(o)
    if o.UserInputType == Enum.UserInputType.MouseButton1 then grip.mouse = nil else grip[o] = nil end
end)
UIS.InputChanged:Connect(function(o, used)
    local eye = turning()
    local id: any = if o.UserInputType == Enum.UserInputType.MouseMovement then "mouse" else o
    local from = grip[id]
    if from then
        local by, fingers = o.Position - from, 0
        for k in grip do if k ~= "mouse" then fingers += 1 end end
        if eye and fingers < 2 then
            Viewer.drag(eye, by.X, by.Y, Viewer.senses[keyStore.settings.sense])
        elseif eye then
            for k, p in grip do
                if k ~= "mouse" and k ~= id then Viewer.zoom(eye, ((o.Position - p).Magnitude - (from - p).Magnitude) / 40) end
            end
        end
        grip[id] = o.Position
    elseif eye and not used and o.UserInputType == Enum.UserInputType.MouseWheel then
        Viewer.zoom(eye, o.Position.Z)
    end
end)
UIS.InputChanged:Connect(function(o)
    if o.KeyCode == Enum.KeyCode.Thumbstick2 then
        aim = math.clamp(o.Position.X * Viewer.senses[keyStore.settings.sense], -1, 1)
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
local lodCache: { [string]: number } = {}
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
local function ensure(old: any, foe: boolean, keyId: number, tint: number?, level: number?): any
    if old and old.key == keyId and old.tint == tint then
        return old
    end
    disposeRig(old)
    local built = actors.new(foe, keyId, tint, if level then level + (if state.lite and (small or level > 0) then 1 else 0) else nil)
    built.tint = tint
    return built
end
local clash = Clash.new({ -- what the server says about throws and walls
    town = function() return if CombatWorld.owned then nil else City.active end, -- somebody else keeps the houses: it hears the same events
    body = function(who: string) return if who == "E" then beast else team[tonumber(string.sub(who, 2)) or 0] end,
    tell = CombatWorld.tell,
    epoch = function() return if latest then latest.epoch or 0 else 0 end,
})
local wideTill, wideBy = 0, 0
local beam = W.box(workspace, V(1, 1, 1), F(0, -20, 0), Color3.fromHex("5fffea"), Enum.Material.Neon)
local beamColGun = Color3.fromHex("5fffea")
local beamColBurst = Color3.fromHex("ffb84d")
local missiles: { BasePart } = {}
for _ = 1, 8 do
    table.insert(missiles, W.box(workspace, V(1.3, 1.3, 5), F(0, -20, 0), Color3.fromHex("ffbe4e"), Enum.Material.Neon))
end
local flare = W.box(workspace, V(1, 1, 1), F(0, -20, 0), Color3.fromHex("ffc958"), Enum.Material.Neon, "Ball")
flare.Transparency = 1 -- never seen itself: a blow throws light on both bodies, it is not a ball
local glare = Instance.new("PointLight")
glare.Color, glare.Range, glare.Brightness, glare.Parent = Color3.fromRGB(255, 196, 120), 30, 0, flare
local hitTime = 0
local lastHit = -1
local flash = 0
local curFov = 61
local trauma = AnimMath.traumaNew()
local round: Vector3? = nil -- the machine the lens belongs to: on its way to another side it goes round it, never through
local function view(pos: Vector3, focus: Vector3, fov: number, dt: number, fast: boolean?, roll: number?)
    local safePos: Vector3
    safePos, focus = W.above(pos, focus)
    local cf = CFrame.lookAt(safePos, focus) * A(0, 0, roll or 0)
    cam.CameraType = Enum.CameraType.Scriptable
    local ease = if fast then 1 else 1 - math.exp(-dt * 8)
    local arc = false
    if round and not fast then
        local from, to = cam.CFrame.Position - round, safePos - round
        local r0, r1 = math.sqrt(from.X ^ 2 + from.Z ^ 2), math.sqrt(to.X ^ 2 + to.Z ^ 2)
        if r0 > 1 and r0 < 90 and r1 > 1 then
            local a = math.atan2(from.X, from.Z)
            local turn = math.atan2(to.X, to.Z) - a
            a += math.clamp(math.atan2(math.sin(turn), math.cos(turn)) * ease, -4 * dt, 4 * dt)
            local r = r0 + (r1 - r0) * ease
            safePos = round + V(math.sin(a) * r, from.Y + (to.Y - from.Y) * ease, math.cos(a) * r)
            cf, arc = CFrame.lookAt(safePos, focus) * A(0, 0, roll or 0), true
        end
    end
    local now = cam.CFrame:Lerp(cf, ease)
    if arc then now = now.Rotation + safePos end
    -- between two level pictures the shortest turn leans a little; with reduced motion the horizon stays level
    if hud ~= nil and hud.reduceFx ~= nil and hud.reduceFx() then now = CFrame.lookAt(now.Position, now.Position + now.LookVector) end
    cam.CFrame = now
    cam.Focus = F(focus)
    curFov = if fast then fov else AnimMath.lerp(curFov, fov, 1 - math.exp(-dt * 9))
    cam.FieldOfView = curFov
end
local prev = 0
local timeline = AnimMath.clockNew()
local bayView = { home = false, focus = nil :: string?, rev = 0, skipped = "", blind = 0, passed = -1 }
local bay = HangarLive.new({ view = view, send = send })
local bayPanel: any = nil
-- the last seconds of a match; the report waits for them, and any key opens it at once
local Finale = require(script.Parent.Finale) :: any
local finale = Finale.new({
    gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"),
    lang = function() return keyStore.settings.lang end,
    cam = function(cf: CFrame, fov: number)
        cam.CameraType = Enum.CameraType.Scriptable
        cam.CFrame, cam.Focus, cam.FieldOfView, curFov = cf, cf, fov, fov
    end,
})
local wasPlay = -1
local dropped = false -- the match began with a drop: the short shot at the start would say the same again
local drop = require(script.Parent.DropScene).new({
    cam = function(cf: CFrame, fov: number)
        cam.CameraType = Enum.CameraType.Scriptable
        cam.CFrame, cam.Focus, cam.FieldOfView, curFov = cf, F((cf * F(0, 0, -30)).Position), fov, fov
    end,
    camera = function(at: Vector3): CFrame -- as the match will show it in its first frame
        local p = CameraRig.compute(state.camMode, at.X, 14, at.Z, 0, -1, 1, 0, 0, 9, -111, 158, "Solo", 0, 0, 0, false, false, 0, 0, 0, false, true)
        return CFrame.lookAt(W.above(V(p.pos[1], p.pos[2], p.pos[3]), V(p.look[1], p.look[2], p.look[3])))
    end,
    map = function(id: string)
        bay:leave()
        if W.controller and W.controller.selectMap and id then W.controller.selectMap(id) end
    end,
    sound = function() return actors.sound() end,
}) :: any
state.cinema = 3 -- what the pilot wants to see before a match: 3 all of it, 2 short, 1 a glance, 0 nothing. After the first time: short
bayPanel = HangarPanel.new(function(k: string, v: any)
    if k == "Home" then
        bayView.home = true
    elseif k == "Open" then
        bayView.home = false
    elseif k == "Focus" then
        bayView.focus = if bayView.focus == v then nil else v
    elseif k == "Skip" then
        send("Bay", 1)
    elseif k == "PrepSkip" then
        send("Prep", 1)
    elseif k == "Cinema" then
        state.cinema = (state.cinema - 1) % 4
        state.chosen = true
    end
end)
-- The engine's list of players lies on the panels of the HUD, which names the team itself.
pcall(function()
    game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)
-- The engine's chat steps back while a film runs, and while there is nobody to write to; it comes back the way it was.
local chatOff, chatWas = false, false
local function quiet(on: boolean)
    if on == chatOff then return end
    chatOff = on
    local gui = game:GetService("StarterGui")
    pcall(function()
        if on then
            chatWas = gui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat)
            gui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
        elseif chatWas then
            gui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
        end
    end)
end
local function update(dt: number)
    local safeDt = AnimMath.clamp(dt, 0.0001, 0.1)
    clock += safeDt
    if hud and hud.step then
        hud.step(safeDt)
    end
    if not latest then
        return
    end
    if state.menu or state.signals or state.watch or not latest.s or latest.s.status ~= "Play" then
        repeatAction = nil
    end
    if state.confirm and clock > state.timeout then
        state.confirm = nil
    end
    if state.watch then
        if state.still then replayAt += safeDt end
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
    local t = 0
    -- before anything returns: the pad must also fall still when the match is left in the middle of a blow
    Rumble.step(rumble, safeDt, s ~= nil and s.status == "Play" and not state.watch and keyStore.settings.rumble and UIS.GamepadEnabled)
    if s then
        -- Match time as drawn: runs on smoothly between frames, half speed in slow practice, still once the match is over.
        t = AnimMath.clockTick(timeline, safeDt, if s.status ~= "Play" or state.watch and state.still then 0 elseif s.slow then 0.5 else 1)
        if s.t ~= timeline.stamp or not timeline.ready then
            AnimMath.clockFrame(timeline, s.t)
            t = timeline.t
        end
    end
    if s and (bay.on or drop.on) then
        dropped = drop.on
        drop:stop()
        bay:leave()
        bayPanel.hide()
        state.stage = false
        bayView.home, bayView.focus = false, nil
        if not state.chosen then state.cinema = 2 end
        if W.controller and W.controller.selectMap then W.controller.selectMap(s.map or C.map[s.mode]) end
        W.report(s)
        refresh(rendered)
    end
    quiet(state.finale == true or (d.prep ~= nil and not s) or (d.team ~= nil and #d.team < 2))
    if s or drop.on then port(Telegraph.hide(s), state.lite, if s then t else clock) end -- in the bay the battlefield rests
    if drop.on and City.active then City.active:step(safeDt, crowd) end
    actors.step(safeDt, state.lite)
    do
        local sea = (require(script.Parent.WorldTerrain) :: any).sea
        telegraph:step(if state.finale or state.watch then nil else s, t, if sea then sea + 0.9 else 0.6)
    end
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
        if finale.on then
            finale:stop()
            state.finale = false
        end
        table.clear(lodCache)
        if beast then
            disposeRig(beast)
            beast = nil
        end
        beam.Transparency = 1
        glare.Brightness = 0
        effects(nil, nil, clock, state.lite)
        waterFx(nil, nil, clock, state.lite, false)
        cockpitOverlay(false, cam.CFrame, nil, nil, 0)
        headRoom:close()
        fightLight:off()
        team[1] = ensure(team[1], false, d.frame, d.tint, 0)
        if d.bay and d.bay.rev ~= bayView.rev then
            bayView.rev, bayView.home, bayView.focus = d.bay.rev, false, nil
        end
        local less = state.lite or (hud ~= nil and hud.reduceFx ~= nil and hud.reduceFx())
        if d.prep and not team[1].ready then -- no machine to show: nobody sits before a still picture until the film would be over
            bayView.blind += dt
            if bayView.blind > 3 and bayView.passed ~= d.prep.id then
                bayView.passed = d.prep.id
                send("Prep", 1)
            end
        else
            bayView.blind = 0
        end
        local shown
        if drop:wants(d, team[1], safeDt) then
            shown = drop:step(d, team[1], safeDt, { less = less })
            fightLight:step(drop.where, nil, cam.CFrame.LookVector, safeDt, 1)
        else
            if drop.on then drop:stop() end
            local x, y, z = Viewer.off(orbit)
            Viewer.step(orbit, safeDt, state.photo)
            shown = bay:step(d, team[1], safeDt, { lens = V(x, y, z), xray = state.xray, motion = state.motion, less = less, lite = state.lite, photo = state.photo, home = bayView.home and not d.prep, focus = bayView.focus })
        end
        local stage = bayPanel.show(shown, { home = bayView.home, photo = state.photo, focus = bayView.focus, cinema = state.cinema, name = game:GetService("Players").LocalPlayer.DisplayName })
        if stage ~= (state.stage == true) then
            state.stage = stage
            refresh(d)
        end
        return
    end
    local m, e = s.mechs[d.index], s.enemy
    if s.status == "Play" then
        wasPlay = d.epoch
        if finale.on then finale:stop() end
    elseif wasPlay == d.epoch and not state.watch then
        wasPlay = -1
        local calm = hud ~= nil and hud.reduceFx ~= nil and hud.reduceFx()
        if not calm and (not state.chosen or state.cinema >= 2) then -- who switched the films off gets the report at once
            local kind = Finale.kind(s.status, m.hp / math.max(1, m.max))
            finale:start(kind, { less = state.lite, short = state.chosen == true and state.cinema == 2 })
            state.finale, state.finaleSkip = true, false
            refresh(rendered)
        end
    end
    do
        local hour = game:GetService("Lighting").ClockTime
        fightLight:step(V(m.x, 0, m.z), if e.hp > 0 then V(e.x, 0, e.z) else nil, cam.CFrame.LookVector, safeDt, if hour < 6.4 or hour > 17.6 then 1 else 0, if headRoom.on then cam.CFrame.Position else nil)
    end
    local reduceFx = hud ~= nil and hud.reduceFx ~= nil and hud.reduceFx()
    local camMode: CameraRig.Mode = if state.cockpit then "Cockpit" else state.camMode

    if m.impact ~= lastHit then
        lastHit = m.impact
        if lastHit > 0 then
            hitTime = clock + 0.105
            flash = clock + 0.24
        end
    end
    local freeze = if state.watch and state.still or not state.lite and not reduceFx and clock < hitTime then 0.001 else safeDt
    local camPos = cam.CFrame.Position
    local lowRate = clock - prev >= 1 / 30
    if lowRate then
        prev = clock
    end
    -- The pilot's chassis and the foe are drawn every frame, others less often when far away or in Lite.
    for i, b in ipairs(s.mechs :: { any }) do
        team[i] = ensure(team[i], false, b.frame, b.tint, if i == d.index then 0 else 2)
        local distCam = math.sqrt((b.x - camPos.X) ^ 2 + (b.z - camPos.Z) ^ 2)
        local lKey = "m" .. tostring(i)
        local own = i == d.index
        local lod = AnimMath.lodTierHysteresis(distCam, lodCache[lKey], state.lite or reduceFx, own)
        lodCache[lKey] = lod
        team[i].match, team[i].index = s, i
        team[i].inside = own and camMode == "Cockpit" and not state.watch
        if own or lod == 0 or lowRate then
            team[i].near = if s.status == "Play" and e.hp > 0 then math.sqrt((e.x - b.x) ^ 2 + (e.z - b.z) ^ 2) else nil -- a foe at hand: the fists come up
            team[i].draw(b, t, if own or lod == 0 then freeze else math.max(freeze, 1 / 30), lod, s.t)
        end
    end
    beast = ensure(beast, true, e.kind, nil, 1)
    beast.match, beast.main = s, true
    local foeDistCam = math.sqrt((e.x - camPos.X) ^ 2 + (e.z - camPos.Z) ^ 2)
    local foeLod = AnimMath.lodTierHysteresis(foeDistCam, lodCache.foe, state.lite or reduceFx, false)
    lodCache.foe = foeLod
    beast.draw(e, t, freeze, foeLod, s.t)
    if s.add then
        add = ensure(add, true, 1, nil, 2)
        local addDistCam = math.sqrt((s.add.x - camPos.X) ^ 2 + (s.add.z - camPos.Z) ^ 2)
        local addLod = AnimMath.lodTierHysteresis(addDistCam, lodCache.add, state.lite or reduceFx, false)
        lodCache.add = addLod
        if addLod == 0 or lowRate then
            add.draw(s.add, t, if addLod == 0 then freeze else math.max(freeze, 1 / 30), addLod, s.t)
        end
    end
    local me = team[d.index]
    local jolt = clash.step(s, not state.watch, V(me.x, 0, me.z))
    if jolt > 0.3 or m.action == "Pull" and (m.toss or "") ~= "" and t < m.when then wideTill = clock + 0.9 end -- a throw needs room in the picture
    local town = City.active
    if town then -- the city gives way to what the server has already decided: where the bodies are and which blows have landed
        town.less = state.lite or reduceFx
        if (m.impact or 0) ~= townHit then
            townHit = m.impact or 0
            local dx, dz = beast.x - me.x, beast.z - me.z
            local far = math.max(0.1, math.sqrt(dx * dx + dz * dz))
            if townHit > 0 then town:hit(V(beast.x, 9, beast.z), V(dx / far, 0, dz / far), 0.9, 10) end
        end
        if e.state == "Wind" or e.state == "Dive" then
            townBlow = { e.tx or e.x, e.tz or e.z, e.radius or 18 }
        elseif townBlow then
            if (e.stun or 0) <= t and e.hp > 0 then
                town:hit(V(townBlow[1], 6, townBlow[2]), V(townBlow[1] - e.x, 0, townBlow[2] - e.z), 1.2, townBlow[3] * 0.7)
            end
            townBlow = nil
        end
        table.clear(crowd)
        for i, b in team do
            if s.mechs[i] then table.insert(crowd, { id = "m" .. i, x = b.x, z = b.z, r = 5 }) end
        end
        table.insert(crowd, { id = "foe" .. tostring(e.kind), x = beast.x, z = beast.z, r = 6 })
        town:step(freeze, crowd)
        actors.hear(town.heard)
    end
    local impulse, subKey = effects(m, e, clock, state.lite, s, reduceFx, me, t)
    if me.ready then waterFx(nil, nil, clock, state.lite, false) else waterFx(s, m, clock, state.lite, reduceFx, me, t) end -- a real model has its own water: BodyWater
    if subKey and hud and hud.pushSubtitle then
        hud.pushSubtitle(subKey)
    end
    impulse = math.max(impulse, jolt)
    if impulse > 0 and not state.watch then
        AnimMath.traumaAdd(trauma, impulse)
        Rumble.hit(rumble, impulse)
    end
    local sx, sy, sroll = AnimMath.traumaStep(trauma, safeDt, state.lite or reduceFx or state.watch)

    -- Tùy chọn Trợ năng: Giữ thay bấm liên tục cho đòn đánh cơ bản (không chạm Emergency hold)
    if repeatAction and not held and not state.watch and s.status == "Play" and clock >= repeatNext then
        if hud and hud.holdRepeat and hud.holdRepeat() then
            repeatNext = clock + 0.24
            send(repeatAction, 0)
        else
            repeatAction = nil
        end
    end

    -- Khoảnh khắc điện ảnh cục bộ (tự hủy tức thì khi có đòn báo trước / khẩn cấp, trận không bao giờ chờ)
    if finale.on then Cinematic.skip(cin) end
    local before = cin.kind
    local cinKind, cinU = Cinematic.step(cin, safeDt, d.epoch, s, m, e, state.watch)
    -- Title bars belong to the camera shots, so they stay away whenever the shots do.
    local shots = not state.lite and not reduceFx and camMode ~= "Cockpit" and not state.watch
    if cinKind == "Intro" and dropped then
        Cinematic.skip(cin)
        cinKind = "None"
    elseif cinKind == "Intro" then
        if before ~= "Intro" then
            berthX, berthZ, berthYaw = me.x, me.z, math.atan2(beast.x - me.x, me.z - beast.z)
        elseif (me.x - berthX) ^ 2 + (me.z - berthZ) ^ 2 > 1.5 then
            Cinematic.skip(cin) -- already walking, by stick or touch: hand the camera over
            cinKind = "None"
        end
    end
    dock(if cinKind == "Intro" and shots then cinU else nil, berthX, berthZ, berthYaw, me.size)
    if hud and hud.setCinematic and not state.finale then
        if not shots then
            hud.setCinematic(false, "", "", "", "")
        elseif cinKind == "Intro" then
            hud.setCinematic(true, Cinematic.caption(cinU))
        else
            hud.setCinematic(cinKind ~= "None", cin.titleVi, cin.titleEn, cin.subVi, cin.subEn)
        end
    end
    -- Camera, aim line and flashes follow the bodies as drawn, not the last frame received.
    local center = V(me.x, 14, me.z)
    local target = V(beast.x, if e.kind == 3 then 16 else 9, beast.z)
    if m.target == 2 then
        target -= V(0, 6, 0)
    elseif m.target == 3 then
        target += V(-math.sin(beast.yaw) * 11, 0, math.cos(beast.yaw) * 11)
    end
    local dir = V(beast.x - me.x, 0, beast.z - me.z)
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
    local arms = C.arms[m.frame]
    -- Missiles fly in from the server's own launch and landing times.
    local used = 0
    for _, shot in ipairs(s.shots or {}) do
        local u = math.clamp((t - shot.start) / math.max(0.05, shot.at - shot.start), 0, 1)
        for j = 1, shot.n do
            used += 1
            local p = missiles[used]
            if p then
                local side = (j - (shot.n + 1) / 2) * 5 * math.sin(u * math.pi)
                local from, to = V(shot.x, 20, shot.z), V(shot.tx, 10, shot.tz)
                local dir = to - from
                local lateral = V(-dir.Z, 0, dir.X)
                local flat = if lateral.Magnitude > 0.001 then lateral.Unit else right
                local at = from:Lerp(to, u) + V(0, math.sin(u * math.pi) * 9, 0) + flat * side
                p.CFrame = CFrame.lookAt(at, to + V(0, 0.01, 0))
                p.Transparency = 0
            end
        end
    end
    for j = used + 1, #missiles do
        missiles[j].Transparency = 1
    end
    local fire = (m.action == "Gun" and not (arms and arms.missiles)) or m.action == "Burst"
    if fire and t >= m.when - 0.03 and t < m.when + 0.19 then
        if m.action == "Gun" and s.add and (m.x - s.add.x) ^ 2 + (m.z - s.add.z) ^ 2 < 110 ^ 2 then
            target = V(s.add.x, 9, s.add.z)
        end
        local start = (me.muzzle and me.muzzle(m.action)) or center + right * 7 + facing * 8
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
        glare.Brightness = 7 * (flash - clock) / 0.24
    else
        glare.Brightness = 0
    end
    local shakeVec = right * sx + V(0, sy, 0)
    local noMotion = state.lite or reduceFx or state.watch
    local camPose = CameraRig.compute(
        camMode,
        center.X,
        center.Y,
        center.Z,
        facing.X,
        facing.Z,
        right.X,
        right.Z,
        target.X,
        target.Y,
        target.Z,
        dir.Magnitude,
        d.seat,
        m.aim or 0,
        me.gait.phase - 0.9, -- lowest just after a foot lands
        me.gait.pace,
        (m.dash or 0) > t,
        (m.od or 0) > t or m.mode == "Critical",
        sx,
        sy,
        sroll,
        state.watch,
        noMotion
    )
    local combatPos = V(camPose.pos[1], camPose.pos[2], camPose.pos[3])
    local combatFocus = V(camPose.look[1], camPose.look[2], camPose.look[3])
    if state.watch then
        Viewer.step(orbitShot, safeDt, false)
        local p, look, fov = Viewer.replay(state.angle, orbitShot, { center.X, center.Y, center.Z }, { target.X, target.Y, target.Z }, facing.X, facing.Z)
        if p then
            combatPos, combatFocus, camPose.fov = V(p[1], p[2], p[3]), V(look[1], look[2], look[3]), fov
        end
    end
    if camMode ~= "Cockpit" and not state.watch then combatPos = lens:step(safeDt, center, combatPos, right) else lens:veil(safeDt) end
    local chest = camMode ~= "Cockpit" and not state.watch and beast and beast.loco and beast.loco.pose and beast.loco.pose.Torso
    if chest then -- a foe that is thrown over the shoulder must not fly through the lens: it gives way backwards and up
        local near = math.clamp(1 - (combatPos - chest.Position).Magnitude / 24, 0, 1)
        combatPos += (V(0, 9, 0) - facing * 30) * near * near * (3 - 2 * near)
    end
    local showCockpit3D = false
    if finale.on and not state.watch then
        if state.finaleSkip then finale:skip() end
        finale:step(safeDt, me, beast)
        if state.finale and finale.over then
            state.finale, state.finaleSkip = false, false
            refresh(rendered)
        end
    elseif cinKind ~= "None" and shots then
        if cinKind == "Intro" then
            -- Low behind the heels while the locks open, the foe framed ahead, then up to the shoulder on one short path.
            local rise = math.clamp((cinU - 0.42) / 0.58, 0, 1)
            rise = rise * rise * (3 - 2 * rise)
            local size = me.size
            local low = V(me.x, 5.2, me.z) + right * (20 - 2 * cinU) * size - facing * (25 - 3 * cinU) * size
            local lowLook = V(me.x, 10.5 * size, me.z) + facing * 5
            view(low:Lerp(combatPos, rise), lowLook:Lerp(combatFocus, rise), 62 + (camPose.fov - 62) * rise, safeDt, true, 0)
        elseif cinKind == "FirstBreak" then
            local ease = math.sin(cinU * math.pi)
            local breakPos = center + right * 32 - facing * 14 + V(0, 11, 0)
            local breakLook = (center + target) * 0.5 + V(0, 2, 0)
            view(combatPos:Lerp(breakPos, ease * 0.65) + shakeVec * 0.4, combatFocus:Lerp(breakLook, ease * 0.7), camPose.fov - 5 * ease, safeDt, false, sroll * 0.35)
        elseif cinKind == "Victory" then
            local ang = cinU * 2.1
            local cPos = center + V(math.sin(ang) * 44, 14, math.cos(ang) * 44)
            view(cPos, center + V(0, 3, 0), 52, safeDt, false, 0)
        else
            local ease = math.sin(cinU * math.pi)
            local finPos = center + right * 38 - facing * 10 + V(0, 12, 0)
            local finLook = (center + target) * 0.5
            view(combatPos:Lerp(finPos, ease * 0.55) + shakeVec * 0.35, combatFocus:Lerp(finLook, ease * 0.65), camPose.fov - 4 * ease, safeDt, false, sroll * 0.3)
        end
    else
        if headRoom.on and me.body and me.ready then -- a foe that comes close stays outside the glass; the own body is not drawn then
            local back = facing * math.clamp(27 - dir.Magnitude, 0, 13) * 0.75
            combatPos -= back
            combatFocus -= back
        end
        wideBy += ((if clock < wideTill and not noMotion and camMode ~= "Cockpit" then 8 else 0) - wideBy) * math.min(1, safeDt * 5)
        round = if camMode == "Cockpit" or state.watch then nil else center
        view(combatPos, combatFocus, camPose.fov + wideBy, safeDt, camPose.snap, camPose.roll)
        round = nil
        showCockpit3D = camMode == "Cockpit" and not state.watch and not state.lite
    end
    local inHead = headRoom:step(showCockpit3D and me ~= nil, safeDt, cam.CFrame, me, m, d.dual == true, t, reduceFx, m.frame)
    cockpitOverlay(showCockpit3D and not inHead, cam.CFrame, m, d, t) -- the plain frame until the pilots stand there
end
Run:BindToRenderStep("TSBridge", Enum.RenderPriority.Camera.Value + 1, update)
