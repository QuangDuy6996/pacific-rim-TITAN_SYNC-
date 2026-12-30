--!strict
-- The drop into the sea, as agreed in reports/DEPLOYMENT_CONTRACT050.md. This module owns the clock, the robots and the camera.
-- Helicopters, cables, sea and weather belong to the environment module that is handed in; without one the scene still runs.
-- Only a show on this client: the server decides when the match begins and where the mechs stand, and the scene ends exactly there.
local Moves = require(script.Parent.MechMoves) :: any
local M: any = {}
M.__index = M

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local G = 60
local ABOVE = 14.7 -- feet over the water when the hooks open
local HOOK = 35 -- the robot swings about a point this high over its feet
local WALK = 12 -- studs of the last walk up to the place the server gave
local clamp = math.clamp
local function smooth(x: number): number
    x = clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
local function spring(s: any, goal: number, hertz: number, damp: number, h: number)
    local w = hertz * 6.2831853
    s.v += (w * w * (goal - s.x) - 2 * damp * w * s.v) * h
    s.x += s.v * h
end

-- When things happen. Up to Release by the clock, after it counted from the moment the feet touch.
local BEFORE = { { 0, "TransportStart" }, { 2.0, "Approach" }, { 5.6, "PrepareRelease" } }
M.RELEASE = 6.4
M.AFTER = { Compression = 0.05, Recovery = 0.95, Activation = 2.35, Walk = 2.7, Face = 3.55, GameplayStart = 6.35, Cleanup = 7.75 }
M.SECOND = 0.55 -- the second robot of a pair falls this much later

local function arms(p: number, o: number, e: number, f: number): any
    return { { 0, p, o, 0, e, f } }
end
M.moves = {
    Carried = { name = "Carried", long = 1e6, stay = true, near = arms(-0.04, 0.13, 0.16, 0.35), far = arms(0.03, 0.12, 0.2, 0.35), chest = { { 0, 0, -0.03, 0 } }, head = { { 0, 0, -0.24 } } },
    Brace = { name = "Brace", long = 1e6, stay = true, near = arms(0.25, 0.3, 0.7, 1.0), far = arms(0.2, 0.32, 0.75, 1.0), chest = { { 0, 0, 0.05, 0 } }, head = { { 0, 0, -0.4 } } },
    Falling = { name = "Falling", long = 1e6, stay = true, near = arms(-0.3, 0.85, 0.75, 0.7), far = arms(0.15, 0.95, 0.6, 0.7), chest = { { 0, 0.05, -0.1, 0 } }, head = { { 0, 0, -0.45 } } },
    -- hip: yaw, forward, down, sideways: down fast, a second of weight, then up with the legs first and the chest after them
    Splash = {
        name = "Splash", long = 3.2,
        hip = { { 0, 0, 0, 0.05, 0 }, { 0.16, 0, -0.03, 0.3, 0 }, { 0.32, 0, -0.03, 0.34, 0 }, { 0.95, 0, -0.03, 0.31, 0.01 }, { 1.9, 0, 0, 0.06, 0 }, { 2.3, 0, 0, 0, 0 }, { 3.2, 0, 0, 0, 0 } },
        chest = { { 0, 0.05, -0.1, 0 }, { 0.22, 0.05, -0.52, 0.03 }, { 0.4, 0.04, -0.56, 0.03 }, { 1.05, 0.04, -0.5, 0.02 }, { 2.05, 0, 0.05, 0 }, { 2.5, 0, 0.02, 0 }, { 3.2, 0, 0, 0 } },
        near = { { 0, -0.3, 0.85, 0, 0.75, 0.7 }, { 0.2, 0.75, 0.3, 0, 0.35, 0.5 }, { 0.45, 0.85, 0.22, 0, 0.25, 0.4 }, { 1.05, 0.75, 0.2, 0, 0.3, 0.5 }, { 2.0, -0.12, 0.2, 0, 0.5, 1.2 }, { 3.2, 0.02, 0.08, 0, 0.22, 0.35 } },
        far = { { 0, 0.15, 0.95, 0, 0.6, 0.7 }, { 0.2, -0.35, 0.75, 0, 0.6, 0.9 }, { 0.45, -0.25, 0.7, 0, 0.7, 1.0 }, { 1.05, -0.1, 0.5, 0, 0.7, 1.0 }, { 2.0, 0, 0.2, 0, 0.4, 0.9 }, { 3.2, 0.02, 0.08, 0, 0.22, 0.35 } },
        head = { { 0, 0, -0.45 }, { 0.3, 0, -0.1 }, { 1.0, 0, -0.22 }, { 2.3, 0, -0.3 }, { 2.75, 0, 0.06 }, { 3.2, 0, 0 } },
    },
}

-- Where the hooks sit on the torso, in studs from its joint at rest: half width, front height, front depth, back height, back depth. Measured on the skin.
M.lift = {
    Gipsy = { 3.4, 5.2, -0.9, 5.2, 2.6 },
    Striker = { 2.6, 4.5, -0.9, 7.6, 2.6 },
    Atlas = { 2.6, 2.7, -0.9, 1.6, 2.6 },
    Hunter = { 2.9, 3.4, -0.9, 6.4, 2.6 },
}
M.mass = { Gipsy = 1.0, Striker = 0.95, Atlas = 1.3, Hunter = 0.85 }

-- The four places of the hooks for a pose, front left, front right, back left, back right. Also used in the bay.
function M.hooks(name: string, torso: CFrame, scale: number, out: { CFrame }?): { CFrame }
    local list, l, size = out or {}, M.lift[name] or M.lift.Gipsy, scale / 0.3404835
    for k = 1, 4 do
        local back = k > 2
        list[k] = torso * F((if k % 2 == 1 then -1 else 1) * l[1] * size, (if back then l[4] else l[2]) * size, (if back then l[5] else l[3]) * size)
    end
    return list
end

-- opts: from (seconds of the flight that nobody sees), map, quality, reduceFx, waterY, yaw, mine (index of the player's own robot), gameCamera() -> CFrame, fov?, env?, on(name, data)?, spawn?
--       robots = { { id, model, loco, spot = Vector3 } }   spot: where the server puts the mech; loco.ground knows the floor there
function M.new(opts: any): any
    local forward = CFrame.Angles(0, opts.yaw, 0).LookVector
    local self: any = setmetatable({
        opts = opts, t = opts.from or 0, wait = 0, state = "loading", env = opts.env, robots = {}, forward = forward, side = forward:Cross(Vector3.yAxis),
        queue = 1, shake = 0, seed = 0, fired = {}, control = false,
        context = { map = opts.map, quality = opts.quality or "Balanced", reduceFx = opts.reduceFx == true, waterY = opts.waterY, robots = {}, camera = CFrame.new() },
    }, M)
    for i, r in ipairs(opts.robots) do
        local floor = r.loco.ground(r.spot.X, r.spot.Z)
        local drop = r.spot - forward * WALK
        local bed = r.loco.ground(drop.X, drop.Z)
        local top = opts.waterY + ABOVE
        self.robots[i] = {
            id = r.id, model = r.model, loco = r.loco, spot = V(r.spot.X, floor, r.spot.Z), drop = V(drop.X, bed, drop.Z), top = top,
            y = top, vy = 0, phase = "hang", late = (i - 1) * M.SECOND, pitch = { x = 0, v = 0 }, roll = { x = 0, v = 0 }, down = nil, fired = {},
            mass = r.mass or M.mass[r.model] or 1, at = V(drop.X, top, drop.Z), velocity = Vector3.zero, pose = nil,
            light = { reactor = 0.3, visor = 0.06, lamps = 0 },
        }
        self.robots[i].loco:stop()
        self.robots[i].loco:play(M.moves.Carried)
    end
    return self
end

-- The environment may fail; the player must not notice more than its absence.
local function call(self: any, method: string, ...: any)
    local env = self.env
    if not env then
        return
    end
    local ok, why = pcall(env[method], env, ...)
    if not ok then
        self.env = nil
        warn(`Deployment: environment dropped at {method}: {why}`)
        pcall(env.Destroy, env)
    end
end
local function fire(self: any, name: string, data: any?)
    local d = data or {}
    d.time = self.t
    if self.opts.on then
        self.opts.on(name, d)
    end
    call(self, "HandleEvent", name, d)
end

-- Starts at once; the clock waits up to four seconds for the environment, then goes on without it.
function M:Start()
    self:fill()
    if not self.env then
        self.state = "ready"
        return
    end
    (self.opts.spawn or task.spawn)(function()
        call(self, "Initialize", self.context)
        if self.state == "loading" then
            self.state = "ready"
        end
    end)
end

-- Way of the robot under the helicopters: feet, without the swing.
function M:carry(r: any, t: number): Vector3
    local u = clamp(t / 5.4, 0, 1)
    local left = (1 - u) ^ 2.2
    local high = 26 * (1 - smooth((t - 1.2) / 4.2))
    local bump = math.sin(t * 1.3 + r.late * 5) * 0.25 + math.sin(t * 2.9) * 0.08
    return V(r.drop.X, r.top + high + bump, r.drop.Z) - self.forward * (120 * left)
end

local function robotStep(self: any, r: any, h: number)
    local t = self.t
    local loco = r.loco
    if r.phase == "hang" then
        local before, now, after = self:carry(r, t - 0.05), self:carry(r, t), self:carry(r, t + 0.05)
        local acc = (after - 2 * now + before) / 0.0025
        r.velocity = (after - before) / 0.1
        spring(r.pitch, clamp(-acc:Dot(self.forward) / G, -0.2, 0.2) + math.sin(t * 0.9) * 0.012, 0.42, 0.16, h)
        spring(r.roll, math.sin(t * 1.15 + r.late * 4) * 0.028 + math.sin(t * 0.43) * 0.02, 0.42, 0.2, h)
        r.at = now
        r.y = now.Y
        if t >= M.RELEASE + r.late then
            r.phase, r.vy = "fall", r.velocity.Y
            fire(self, "Release", { robot = r.id })
            loco:play(M.moves.Falling)
        end
    elseif r.phase == "fall" then
        local wet = r.y < self.opts.waterY
        r.vy -= (G - (if wet then math.max(0, -r.vy) * 1.1 else 0)) * h
        r.y += r.vy * h
        r.at = V(r.drop.X, r.y, r.drop.Z)
        r.velocity = V(0, r.vy, 0)
        spring(r.pitch, 0, 0.9, 0.7, h)
        spring(r.roll, 0, 0.9, 0.7, h)
        if r.y <= self.opts.waterY and not r.fired.WaterEntry then
            r.fired.WaterEntry = true
            r.strength = math.min(1, clamp(-r.vy / 48, 0, 1) * r.mass)
            fire(self, "WaterEntry", { robot = r.id, at = V(r.at.X, self.opts.waterY, r.at.Z), speed = -r.vy, feet = self:feet(r), size = 9, strength = r.strength })
        end
        if r.y <= r.drop.Y then
            r.y, r.phase, r.down = r.drop.Y, "down", t
            r.at = r.drop
            r.strength = r.strength or math.min(1, clamp(-r.vy / 48, 0, 1) * r.mass)
            loco.thud.v -= 34 * r.strength
            loco.plate.v += 7 * r.strength
            loco:play(M.moves.Splash)
            self.shake = math.max(self.shake, r.strength * (if r == self.robots[self:mine()] then 1 else 0.5))
            fire(self, "GroundContact", { robot = r.id, at = r.at, strength = r.strength })
            r.velocity = Vector3.zero
        end
    elseif self.control then
        r.at, r.velocity = V(loco.at.X, loco.floor.x, loco.at.Z), loco.vel -- the player drives it now; the environment only follows
    else
        local s = t - r.down
        for _, name in ipairs({ "Compression", "Recovery", "Activation" }) do
            if s >= M.AFTER[name] and not r.fired[name] then
                r.fired[name] = true
                fire(self, name, { robot = r.id })
            end
        end
        spring(r.pitch, 0, 1.2, 1, h)
        spring(r.roll, 0, 1.2, 1, h)
        -- the walk ends where the server has the mech, at the moment the player gets it
        local long = M.AFTER.GameplayStart - M.AFTER.Walk
        local u = clamp((s - M.AFTER.Walk) / long, 0, 1)
        local go = if u <= 0 then 0 elseif u >= 1 then 1 else (u - math.sin(u * 2 * math.pi) / (2 * math.pi)) * 0.6 + smooth(u) * 0.4
        local was = r.at
        r.at = r.drop:Lerp(r.spot, go)
        r.velocity = (r.at - was) / math.max(h, 1e-4)
    end
    -- lights: nearly dark on the hooks, chest lamps before the drop, the core and the eyes when it stands
    local l = r.light
    local wake = if r.down then t - r.down - M.AFTER.Activation else -1
    l.lamps = if t > 5.6 + r.late or r.down then (if t < 5.75 + r.late and math.sin(t * 90) < 0 then 0 else 1) else 0
    if wake <= 0 then
        l.reactor = 0.3 + 0.06 * math.sin(t * 2.4) + (if r.phase == "down" then 0.12 else 0)
        l.visor = 0.06
    else
        l.reactor = if wake < 0.7 then 0.42 + 0.8 * smooth(wake / 0.7) else 1 + 0.22 * math.exp(-(wake - 0.7) * 2.5)
        l.visor = if wake < 0.45 then (if math.sin(wake * 48) > 0.1 then 0.75 else 0.12) else 1
    end
end

function M:mine(): number
    return clamp(self.opts.mine or 1, 1, math.max(1, #self.robots))
end
function M:feet(r: any): { Vector3 }
    local out = {}
    for i, q in ipairs(r.loco.limbs) do
        out[i] = if r.pose then r.pose[q.foot].Position else r.at + q.spot
    end
    return out
end

-- Hands the current state to the environment. The tables are kept, nothing is allocated for a robot but its CFrames.
function M:fill()
    local list = self.context.robots
    for i = #list, #self.robots + 1, -1 do
        list[i] = nil
    end
    for i, r in ipairs(self.robots) do
        local c = list[i]
        if not c or c.id ~= r.id then
            c = { id = r.id, model = r.model, mass = r.mass, lift = {}, feet = {}, drip = {} }
            list[i] = c
        end
        c.velocity = r.velocity
        c.root = CFrame.lookAlong(r.at, self.forward)
        c.feet = self:feet(r)
        if r.pose then
            local p = r.pose
            M.hooks(r.model, p.Torso, r.loco.scale, c.lift)
            for _, j in ipairs({ "Shoulder_L", "Shoulder_R", "Forearm_L", "Forearm_R", "Head", "Torso", "Shin_L", "Shin_R" }) do
                c.drip[j] = p[j]
            end
        end
    end
end

-- ---- camera ------------------------------------------------------------------------------------------------------------------------------------
-- Every shot gives eye, target and view angle; f, s, u are the robot's forward, right and up.
function M:shot(): (Vector3, Vector3, number)
    local r = self.robots[self:mine()]
    local f, s, u = self.forward, self.side, Vector3.yAxis
    local t, sea = self.t, self.opts.waterY
    local at = r.at
    local land = V(r.drop.X, sea, r.drop.Z)
    if t < 1.5 then -- above and behind the formation: rotors, cables, the machine and the city far below
        return at + u * (86 - 5 * t) - f * (52 - 3 * t) + s * (26 - 3 * t), at + u * 26 + f * 6, 52
    elseif t < 2.7 or t < (self.opts.from or 0) + 1.1 then -- the whole flight comes towards the lens
        local k = t - math.max(1.5, self.opts.from or 0)
        return at + s * (36 - 4 * k) + f * (58 - 6 * k) + u * (15 + 2 * k), at + u * 31, 58
    elseif t < 4.3 then -- beside the chest, over the horizon
        local k = t - 2.7
        return at + s * (46 - 2.5 * k) + f * (17 - 3 * k) + u * (17 - k), at + u * 13 + f * 2, 42
    elseif not r.down or t < r.down + M.AFTER.Recovery - 0.1 then -- low over the water where it will come down; the lens stays, the target falls
        local k = smooth((t - 4.3) / 1.6)
        local follow = r.down and smooth((t - r.down) / 0.8) or 0
        return land + s * 21 + f * 31 + u * 2.6, V(at.X, math.max(at.Y, sea - 4), at.Z) + u * (13 - 3 * follow) - f * (4 * (1 - k)), 50
    end
    local d = t - r.down
    local head = r.pose and r.pose.Head.Position or at + u * 24
    local torso = r.pose and r.pose.Torso.Position or at + u * 19
    if d < M.AFTER.Activation - 0.05 then -- water running off the shoulders while it rises
        local k = d - M.AFTER.Recovery
        return at + f * (22 - 2 * k) - s * (13 - 1.5 * k) + u * 13, torso + u * 0.5, 40
    elseif d < M.AFTER.Face then -- the face, when the eyes come on
        local k = d - M.AFTER.Activation
        return head + f * (11.5 - 1.2 * k) + s * (4.6 - 0.8 * k) - u * 1.2, head + u * 0.2 - f * 0.5, 38
    end
    -- the first steps, seen low from the front quarter, then round behind into the player's own camera
    local k = d - M.AFTER.Face
    return at + f * (27 + 2 * k) + s * 15 + u * 4, at + u * 12, 48
end

function M:view(h: number): (CFrame, number)
    local eye, target, fov = self:shot()
    eye = V(eye.X, math.max(eye.Y, self.opts.waterY + 1.6), eye.Z)
    local cf = CFrame.lookAt(eye, target)
    local r = self.robots[self:mine()]
    if r.down and self.opts.gameCamera then
        local k = smooth((self.t - r.down - (M.AFTER.GameplayStart - 1.5)) / 1.5)
        if k > 0 then
            local goal = self.opts.gameCamera()
            cf = if k >= 1 then goal else self:swing(cf, goal, k, r)
            fov += ((self.opts.fov or 70) - fov) * k
        end
    end
    self.shake *= math.exp(-2.6 * h)
    if not self.context.reduceFx and self.shake > 0.01 then
        local t, a = self.t * 31, self.shake * 0.55
        cf = cf * F(math.sin(t) * a, math.sin(t * 1.37 + 1) * a, 0) * A(0, 0, math.sin(t * 0.83) * a * 0.03)
    end
    return cf, fov
end
-- round the robot and not through it
function M:swing(from: CFrame, goal: CFrame, k: number, r: any): CFrame
    local c = r.at + V(0, 12, 0)
    local a, b = from.Position - c, goal.Position - c
    local ya, yb = math.atan2(a.X, a.Z), math.atan2(b.X, b.Z)
    local turn = (yb - ya + math.pi) % (2 * math.pi) - math.pi
    local far = V(a.X, 0, a.Z).Magnitude
    far += (V(b.X, 0, b.Z).Magnitude - far) * k
    local y = ya + turn * k
    local eye = c + V(math.sin(y) * far, a.Y + (b.Y - a.Y) * k, math.cos(y) * far)
    local look = (c - eye).Unit:Lerp(goal.LookVector, k)
    return CFrame.lookAt(eye, eye + look)
end

-- ---- clock -------------------------------------------------------------------------------------------------------------------------------------
-- Returns the camera, its view angle, and whether the player has the controls. done is true once nothing is left of the scene.
function M:Update(dt: number): any
    if self.state == "done" then
        return { done = true, control = true }
    end
    if self.state == "loading" then
        self.wait += dt
        if self.wait >= 4 then
            self.env = nil -- too late: it is not used any more, whoever made it destroys it
            self.state = "ready"
        end
        dt = 0
    end
    if self.state == "ready" then
        self.state = "running"
        call(self, "Start")
    end
    if #self.robots == 0 then
        self:Cancel()
        return { done = true, control = true }
    end
    local n = math.max(1, math.ceil(dt * 120 - 1e-6))
    local h = dt / n
    if self.state == "running" and dt > 0 then
        for _ = 1, n do
            while BEFORE[self.queue] and self.t >= BEFORE[self.queue][1] do
                local e = BEFORE[self.queue]
                self.queue += 1
                local r = self.robots[1]
                if e[2] == "TransportStart" then
                    local path = {}
                    for k = 0, 8 do
                        path[k + 1] = self:carry(r, M.RELEASE * k / 8)
                    end
                    fire(self, e[2], { path = path })
                elseif e[2] == "Approach" then
                    fire(self, e[2], { dropAt = V(r.drop.X, self.opts.waterY, r.drop.Z), eta = M.RELEASE - self.t })
                else
                    for _, q in ipairs(self.robots) do
                        q.loco:play(M.moves.Brace)
                    end
                    fire(self, e[2], { eta = M.RELEASE - self.t })
                end
            end
            self.t += h
            for _, r in ipairs(self.robots) do
                robotStep(self, r, h)
            end
            local last = self.robots[#self.robots]
            if last.down then
                local s = self.t - last.down
                if s >= M.AFTER.GameplayStart and not self.fired.GameplayStart then
                    self.fired.GameplayStart, self.control = true, true
                    fire(self, "GameplayStart")
                end
                if s >= M.AFTER.Cleanup then
                    self:finish()
                    break
                end
            end
        end
    end
    for _, r in ipairs(self.robots) do
        local loco = r.loco
        if self.state == "done" or self.control then
            break
        end
        local floor = loco.ground(r.at.X, r.at.Z)
        local high = if r.phase == "down" then 0 else math.max(0, r.at.Y - floor)
        -- the swing goes about the hook: what hangs lower moves further
        local arm = HOOK - loco.rest.Pelvis.Y
        local x = r.at + self.forward * math.sin(r.pitch.x) * arm + self.side * math.sin(r.roll.x) * arm
        local at = if r.phase == "down" then r.at else x
        r.pose = loco:step(dt, { x = at.X, z = at.Z, yaw = self.opts.yaw, high = high, tilt = if high > 0 then A(r.pitch.x, 0, r.roll.x) else nil, spin = 0.6 + 9 * r.light.reactor })
        if r.down and self.t - r.down > M.AFTER.Walk and not r.fired.FirstStep then
            for _, e in ipairs(loco.events) do
                if e.kind == "step" then
                    r.fired.FirstStep = true
                    fire(self, "FirstStep", { robot = r.id, foot = if e.side < 0 then "L" else "R", at = e.at })
                    break
                end
            end
        end
    end
    if self.state == "done" then
        return { done = true, control = true }
    end
    local cf, fov = self:view(dt)
    self.context.camera = cf
    self:fill()
    if self.state == "running" then
        call(self, "Update", dt, self.context)
    end
    return { camera = if self.control then nil else cf, fov = fov, control = self.control, done = false }
end

-- Puts everything where the match wants it. Nothing of the scene may outlive this.
function M:rest()
    for _, r in ipairs(self.robots) do
        r.light.reactor, r.light.visor, r.light.lamps = 1, 1, 1
        if self.gave then
            continue
        end
        r.loco:stop()
        r.loco.fade, r.loco.last = nil, nil
        r.loco.high.x, r.loco.tilt = 0, nil
        if (r.loco.at - V(r.spot.X, 0, r.spot.Z)).Magnitude > 0.5 or r.phase ~= "down" then
            r.loco:place(r.spot.X, r.spot.Z, self.opts.yaw)
        end
    end
end
function M:finish()
    if self.state == "done" then
        return
    end
    self.state, self.gave, self.control = "done", self.control, true
    self:rest()
    fire(self, "Cleanup")
    local env = self.env
    self.env = nil
    if env then
        pcall(env.Destroy, env)
    end
end
-- Any moment, also before the start and twice. After it only Cleanup is heard.
function M:Skip()
    if self.state == "done" then
        return
    end
    call(self, "Skip")
    self:finish()
end
function M:Cancel()
    self:Skip()
end
-- A player of a pair has gone: the robot leaves the list, the scene goes on for the other one.
function M:Leave(id: any)
    for i, r in ipairs(self.robots) do
        if r.id == id then
            local mine = self.robots[self:mine()]
            table.remove(self.robots, i)
            self.opts.mine = table.find(self.robots, mine) or 1
            break
        end
    end
    if #self.robots == 0 then
        self:Cancel()
    end
end
function M:Destroy()
    self:Skip()
    table.clear(self.robots)
end
return M
