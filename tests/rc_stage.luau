-- Library, not a suite: loads the real client modules from src with a stand-in for the engine.
-- Used by tests/rc_*040.luau through lune. Nothing here measures frame rate.
local rb = require("@lune/roblox")
local fs, luau = require("@lune/fs"), require("@lune/luau")

local Stage = {}

local function signal()
    local s = { list = {} }
    function s:Connect(cb)
        table.insert(self.list, cb)
        return { Disconnect = function() end }
    end
    function s.fire(...)
        for _, cb in s.list do
            cb(...)
        end
    end
    return s
end
Stage.signal = signal
Stage.rb = rb

function Stage.new(options: any?)
    local W: any = { parts = {}, nodes = {}, made = 0, moves = 0 }
    local meta = {}
    local function node(kind)
        W.made += 1
        local x = { ClassName = kind, children = {}, AbsoluteSize = rb.Vector2.new(1280, 720) }
        for _, k in { "Activated", "InputBegan", "InputEnded" } do
            x[k] = signal()
        end
        if kind == "Part" or kind == "MeshPart" then
            x.Transparency = 0 -- as a new part has in the engine
        end
        setmetatable(x, meta)
        table.insert(W.nodes, x)
        if kind == "Part" or kind == "MeshPart" then
            table.insert(W.parts, x)
        end
        return x
    end
    local methods = {}
    function methods.GetPropertyChangedSignal()
        return signal()
    end
    function methods.PivotTo(self, cf)
        rawset(self, "cf", cf)
    end
    function methods.Play(self)
        rawset(self, "played", (rawget(self, "played") or 0) + 1)
    end
    function methods.Emit(self, many)
        if self.ClassName ~= "ParticleEmitter" then
            error("Emit is not a valid member of " .. self.ClassName, 2)
        end
        rawset(self, "emitted", (rawget(self, "emitted") or 0) + (many or 16))
    end
    function methods.Destroy(self)
        self.dead = true
        for _, child in rawget(self, "children") do
            if not child.dead and rawget(child, "_parent") == self then
                child:Destroy()
            end
        end
    end
    function methods.GetChildren(self)
        local list = {}
        for _, child in rawget(self, "children") do
            if rawget(child, "_parent") == self and not child.dead then
                table.insert(list, child)
            end
        end
        return list
    end
    function methods.GetDescendants(self)
        local list = {}
        for _, child in self:GetChildren() do
            table.insert(list, child)
            for _, deep in child:GetDescendants() do
                table.insert(list, deep)
            end
        end
        return list
    end
    function methods.FindFirstChildOfClass(self, kind) return self:FindFirstChildWhichIsA(kind) end
    function methods.FindFirstChildWhichIsA(self, kind)
        for _, child in self:GetChildren() do
            if child.ClassName == kind then return child end
        end
        return nil
    end
    function methods.FindFirstChild(self, name)
        for _, child in self:GetChildren() do
            if child.Name == name then
                return child
            end
        end
        return nil
    end
    function methods.Clone(self)
        local copy = node(self.ClassName)
        for k, v in self do
            if type(k) == "string" and k ~= "children" and k ~= "_parent" and type(v) ~= "table" then
                rawset(copy, k, v)
            end
        end
        return copy
    end
    function methods.IsA(self, kind)
        return self.ClassName == kind or (kind == "BasePart" and (self.ClassName == "Part" or self.ClassName == "MeshPart"))
    end
    meta.__index = function(self, k)
        if k == "Parent" then
            return rawget(self, "_parent")
        end
        return methods[k]
    end
    -- The engine refuses these when the type is wrong, and the script that set them stops there.
    local typed = { ParticleEmitter = { Size = "NumberSequence", Transparency = "NumberSequence", Color = "ColorSequence", Speed = "NumberRange", Lifetime = "NumberRange", Rotation = "NumberRange", RotSpeed = "NumberRange" }, Beam = { Transparency = "NumberSequence", Color = "ColorSequence" }, Trail = { Transparency = "NumberSequence", Color = "ColorSequence" } }
    meta.__newindex = function(self, k, v)
        local want = typed[rawget(self, "ClassName")]
        if want and want[k] and typeof(v) ~= want[k] then
            error(`Unable to assign property {k}. {want[k]} expected, got {typeof(v)}`, 2)
        end
        if k == "Parent" then
            local old = rawget(self, "_parent")
            if old == v then
                return -- as in the engine
            end
            local list = old and rawget(old, "children")
            if list then
                table.remove(list, table.find(list, self))
            end
            rawset(self, "_parent", v)
            if v and rawget(v, "children") then
                table.insert(rawget(v, "children"), self)
            end
        else
            rawset(self, k, v)
        end
    end
    W.node = node

    local ws = node("Workspace")
    ws.CurrentCamera = { CFrame = rb.CFrame.new(), ViewportSize = rb.Vector2.new(1280, 720), FieldOfView = 70 }
    rawset(ws, "BulkMoveTo", function(_, parts, frames)
        W.moves += 1
        for i, p in parts do
            p.CFrame = frames[i]
        end
    end)
    W.workspace = ws
    local run = { Heartbeat = signal(), RenderStepped = signal() }
    function run:IsStudio()
        return true
    end
    function run:BindToRenderStep(_, _, cb)
        self.render = cb
    end
    W.run = run
    local uis: any = {
        InputBegan = signal(), InputChanged = signal(), InputEnded = signal(), WindowFocusReleased = signal(),
        TouchEnabled = false, KeyboardEnabled = true, down = {},
    }
    function uis:IsKeyDown(k)
        return self.down[k] == true
    end
    function uis:GetFocusedTextBox()
        return nil
    end
    W.uis = uis
    local ref: any = setmetatable({}, { __index = function(_, k)
        return { Name = k }
    end })
    rawset(ref, "WaitForChild", function(_, k)
        return { Name = k }
    end)
    local rep: any = { Titan = ref, Command = { sent = {} }, Frame = { OnClientEvent = signal() } }
    function rep:WaitForChild(name)
        return if name == "Titan" then ref else self
    end
    function rep:FindFirstChild()
        return nil -- no converted models here: every body is the block body, as on a fresh checkout
    end
    function rep.Command:FireServer(...)
        table.insert(self.sent, { ... })
        if W.onSend then
            W.onSend(...)
        end
    end
    W.rep = rep
    local services: any = {
        ReplicatedStorage = rep, RunService = run, UserInputService = uis, Lighting = (function() local l = node("Lighting") l.ClockTime = 14 return l end)(), GuiService = {},
        Players = { LocalPlayer = { WaitForChild = function()
            return node("PlayerGui")
        end } },
    }
    local game = setmetatable({ GetService = function(_, k)
        return services[k]
    end }, { __index = services })
    W.game = game
    local env: any = {
        game = game, workspace = ws, Instance = { new = node },
        Random = { new = function()
            return {
                NextNumber = function(_, x, y)
                    return ((x or 0) + (y or 1)) / 2
                end,
                NextInteger = function(_, x, y)
                    return math.floor((x + y) / 2)
                end,
            }
        end },
        task = { spawn = function(f, ...)
            f(...)
        end, wait = function() return 0 end },
    }
    for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum", "UDim", "UDim2", "ColorSequence", "NumberSequence", "NumberRange", "ColorSequenceKeypoint", "NumberSequenceKeypoint" } do
        env[k] = rb[k]
    end
    for k, v in (options and options.env) or {} do
        env[k] = v
    end
    W.env = env
    local loaded = {}
    function W.load(name)
        if loaded[name] == nil then
            local path = if name == "Config" or name == "MechParts" or name == "PrepPlan" or name == "Impact" or name == "Blocks" then "src/shared/" .. name .. ".luau"
                elseif name == "Play" then "src/client/Play.client.luau"
                else "src/client/" .. name .. ".luau"
            local own = table.clone(env)
            own.script = { Name = name, Parent = ref }
            own.require = function(item)
                return W.load(item.Name)
            end
            local v = luau.load(fs.readFile(path), { debugName = name, environment = own, injectGlobals = true })()
            loaded[name] = if v == nil then true else v
        end
        return loaded[name]
    end
    W.loaded = loaded
    -- Parts whose size before scaling matches, in creation order.
    function W.find(list, a, b, c)
        local hits = {}
        for _, p in list do
            local s = p.Size
            local k = s.X / a
            if math.abs(s.Y - b * k) < 1e-3 and math.abs(s.Z - c * k) < 1e-3 and k > 0.5 and k < 2 then
                table.insert(hits, p)
            end
        end
        return hits
    end
    -- One chassis or foe rig with its own parts.
    function W.rig(foe, id, tint)
        local from = #W.parts
        local r = W.load("Rig")(foe, id, tint)
        local own = table.move(W.parts, from + 1, #W.parts, 1, {})
        return r, own
    end
    return W
end

-- Puts a stand-in for the imported hero meshes into the place: right names, places and boxes, no shapes.
-- at and size say where and how large the importer left it. Returns the model and its parts by name.
function Stage.hero(W, at, size)
    local grow, put = size or 1, at or rb.CFrame.new()
    local model, list = W.node("Model"), {}
    model.Name = "HeroMech_TS01_RC"
    for _, row in W.load("HeroParts").parts do
        local p = W.node("MeshPart")
        p.Name, p.MeshId = row[1], "stand-in"
        p.Size = rb.Vector3.new(row[7], row[8], row[9]) * grow
        p.CFrame = put * rb.CFrame.new(rb.Vector3.new(row[4], row[5], row[6]) * grow)
        p.Parent = model
        list[row[1]] = p
    end
    function W.rep:FindFirstChild(name)
        return if name == model.Name then model else nil
    end
    return model, list
end

-- Smallest set of match fields a chassis rig reads.
function Stage.mech(over)
    local m = {
        x = 0, z = 0, yaw = 0, hp = 100, max = 100, step = 0, walk = 0, vx = 0, vz = 0, hit = 0, action = "", aim = 0, guard = 0,
        dash = 0, od = 0, mode = "Ready", energy = 100, heat = 0, arm = 100, leg = 100, chest = 100, start = 0, when = 0,
        ready = 0, impact = 0, counter = 0, chain = 0, reel = 0, window = 0, sync = 0, target = 1,
    }
    for k, v in over or {} do
        m[k] = v
    end
    return m
end

-- The real Host over the real Battle, with pilots driven by the test.
-- place: a workspace of the test's own, for the orders of the test place.
function Stage.server(place: any?)
    local S: any = { members = {}, uuid = 0 }
    local players = { PlayerAdded = signal(), PlayerRemoving = signal() }
    function players:GetPlayers()
        return S.members
    end
    local remote, beat, frames = { OnServerEvent = signal() }, signal(), {}
    function frames:FireClient(p, d)
        p.data = d
        p.frames = (p.frames or 0) + 1
        if p.receive then
            p.receive(d)
        end
    end
    local ref = setmetatable({}, { __index = function(_, k)
        return { name = k }
    end })
    local services: any = {
        Players = players, ReplicatedStorage = { Command = remote, Frame = frames, Titan = ref },
        RunService = { Heartbeat = beat, IsStudio = function()
            return true
        end },
        HttpService = { GenerateGUID = function()
            S.uuid += 1
            return "id" .. S.uuid
        end },
    }
    local env: any = {
        game = { PlaceId = 0, GetService = function(_, k)
            return services[k]
        end },
        workspace = place or { FindFirstChild = function() end },
        script = { Parent = ref },
        task = { spawn = function(f, ...)
            f(...)
        end, wait = function()
            error("memory records must never yield")
        end },
    }
    local loaded = {}
    env.require = function(item)
        local name = item.name
        if loaded[name] == nil then
            local path = if name == "Config" or name == "MechParts" or name == "PrepPlan" or name == "Impact" or name == "Blocks" then "src/shared/" .. name .. ".luau" else "src/server/" .. name .. ".luau"
            loaded[name] = luau.load(fs.readFile(path), { debugName = name, environment = table.clone(env), injectGlobals = true })()
        end
        if name == "Battle" then
            -- Keep the live match in reach of the test.
            return function(...)
                local B = loaded.Battle(...)
                local new = B.new
                B.new = function(...)
                    S.s = new(...)
                    return S.s
                end
                S.B = B
                return B
            end
        end
        return loaded[name]
    end
    luau.load(fs.readFile("src/server/Host.server.luau"), { debugName = "Host", environment = env, injectGlobals = true })()
    S.C, S.beat = loaded.Config, beat.fire
    function S.join(id)
        local p: any = { UserId = id, DisplayName = "P" .. id, seq = 0, GetNetworkPing = function(self)
            return self.ping or 0.05
        end }
        table.insert(S.members, p)
        players.PlayerAdded.fire(p)
        return p
    end
    function S.leave(p)
        local i = table.find(S.members, p)
        if i then
            table.remove(S.members, i)
        end
        players.PlayerRemoving.fire(p)
    end
    S.raw = remote.OnServerEvent.fire
    function S.send(p, k, v, w, epoch, seq)
        p.seq = seq or p.seq + 1
        S.raw(p, epoch or (p.data and p.data.epoch), p.seq, k, v or 0, w or 0)
    end
    return S
end

-- Copies a frame the way a remote does, so a client can never see the live server table.
function Stage.copy(v)
    if type(v) ~= "table" then
        return v
    end
    local n = {}
    for k, x in v do
        n[k] = Stage.copy(x)
    end
    return n
end

-- One real client on the real Host. deliver(kind, fn) decides when a packet lands, nil means at once.
function Stage.play(server, id, deliver, before)
    local W = Stage.new()
    if before then
        before(W)
    end
    local p = server.join(id)
    W.pilot = p
    local function carry(kind, fn)
        if deliver then
            deliver(kind, fn)
        else
            fn()
        end
    end
    p.receive = function(d)
        local d2 = Stage.copy(d)
        carry("frame", function()
            W.rep.Frame.OnClientEvent.fire(d2)
        end)
    end
    W.onSend = function(...)
        local args = { ... }
        carry("command", function()
            server.raw(p, table.unpack(args))
        end)
    end
    W.load("Play")
    -- The suites here are about the fight: the pilot switches the film before a match off, with the button of the hangar.
    -- The film itself is tested in tests/hangar050.luau.
    function W.films(kind)
        local button
        for _, x in W.nodes do
            if x.ClassName == "TextButton" and x.Name == "Cinema" and not x.dead then
                button = x
            end
        end
        assert(button, "no button for the film before a match")
        for _ = 1, 3 - kind do
            button.Activated.fire()
        end
    end
    if not W.watchFilm then
        W.films(0)
    end
    function W.press(name)
        W.uis.InputBegan.fire({ KeyCode = rb.Enum.KeyCode[name] }, false)
    end
    function W.key(name, on)
        W.uis.down[rb.Enum.KeyCode[name]] = on
    end
    return W
end

-- One pilot in a running match on the real server. Options: cinema, hero, link (see Stage.link), id, server.
-- The foe stands still and no crisis starts unless a test changes that. G.act presses a HUD button by its action,
-- G.bars holds the last call to the cinematic title bars, G.keys the pilot's settings.
function Stage.game(o)
    o = o or {}
    local G: any = { server = o.server or Stage.server(), subs = {} }
    local W = Stage.play(G.server, o.id or 1, o.link and o.link.deliver, function(w)
        if o.hero then
            Stage.hero(w)
        end
        local make = w.load("Hud")
        w.loaded.Hud = function(act, hold, keys)
            local hud = make(act, hold, keys)
            local bars, push = hud.setCinematic, hud.pushSubtitle
            hud.setCinematic = function(on, ...)
                G.bars = on
                return bars(on, ...)
            end
            hud.pushSubtitle = function(key, ...)
                G.subs[key] = (G.subs[key] or 0) + 1
                return push(key, ...)
            end
            local paint = hud.paint
            hud.paint = function(d, ...)
                if G.painted then
                    G.painted(d)
                end
                return paint(d, ...)
            end
            G.act, G.keys, G.hud = act, keys, hud
            return hud
        end
    end)
    G.W, G.cam = W, W.workspace.CurrentCamera
    function G.run(seconds, each, rate)
        local r = rate or 60
        local owed = 0
        for i = 1, math.floor(seconds * r + 0.5) do
            owed += 60 / r
            while owed >= 1 do
                owed -= 1
                G.server.beat(1 / 60)
            end
            if o.link then
                o.link.pump(1 / r)
            end
            W.run.render(1 / r)
            if each then
                each(i)
            end
        end
    end
    function G.bind()
        local s = G.server.s
        G.s, G.m, G.e = s, s.mechs[W.pilot.data.index], s.enemy
    end
    function G.place(x, z, ex, ez)
        G.m.x, G.m.z, G.m.vx, G.m.vz, G.e.x, G.e.z = x, z, 0, 0, ex, ez
        G.run(1)
    end
    -- Parts under a named model or folder that still exists.
    function G.parts(name)
        local list = {}
        for _, p in W.parts do
            local up = p.Parent
            if up and not up.dead and up.Name == name then
                table.insert(list, p)
            end
        end
        return list
    end
    function G.chassis()
        return G.parts(G.server.C.frames[if G.m then G.m.frame else W.pilot.data.frame].name)
    end
    G.run(1.2)
    if o.cinema then
        W.press("L")
        G.run(0.5)
    end
    if o.lobby then
        return G
    end
    W.press("Return")
    G.run(o.start or 4.5)
    G.bind()
    assert(G.s and G.s.status == "Play", "match did not start")
    G.s.enemy.stun, G.s.nextCrisis = 1e9, 1e9
    return G
end

-- A simulated connection. ping is the round trip in seconds, jitter the most a packet may wait on top, loss the
-- share of packets that must be sent again. Remote events are reliable and ordered, so a lost packet holds back
-- the ones behind it. ordered = false lets packets overtake each other, which the engine never does.
function Stage.link(o)
    local seed = o.seed or 1
    local function random()
        seed = (seed * 16807) % 2147483647
        return seed / 2147483647
    end
    local L: any = { now = 0, late = 0, sent = 0, lost = 0 }
    local queues = { frame = {}, command = {} }
    local last = { frame = 0, command = 0 }
    function L.deliver(kind, fn)
        local at = L.now + (o.ping or 0) / 2 + random() * (o.jitter or 0)
        L.sent += 1
        while random() < (o.loss or 0) do
            L.lost += 1
            at += math.max(0.05, o.ping or 0) * 1.5
        end
        if o.ordered ~= false then
            at = math.max(at, last[kind])
            last[kind] = at
        end
        L.late = math.max(L.late, at - L.now)
        table.insert(queues[kind], { at = at, fn = fn })
    end
    function L.pump(dt)
        L.now += dt
        for _, kind in { "command", "frame" } do
            local q = queues[kind]
            if o.ordered == false then
                table.sort(q, function(a, b)
                    return a.at < b.at
                end)
            end
            while q[1] and q[1].at <= L.now do
                table.remove(q, 1).fn()
            end
        end
    end
    return L
end
return Stage
