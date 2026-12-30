--!strict
-- Inside the head: a room of machinery built round the people who drive. Two uses, one room:
--   the joining, in the hangar: K.new, then room:step(seconds) gives the lens, K.long seconds in all;
--   the fight, seen over the pilots' shoulders: K.new(..., { unit = 1, fight = true }), then room:live(dt, at, input).
-- Layers: hull and window frame, desks and lamps, the open pit with a rig under each boot (FootRig), the arm that holds each back, cuffs with their linkage, hoses.
-- Everything that touches a pilot follows the joints of that pilot, so nothing is moved twice. All lengths in metres; unit is studs for a metre.
local Pilot = require(script.Parent.PilotActor) :: any
local Moves = require(script.Parent.PilotMoves) :: any
local Rig = require(script.Parent.FootRig) :: any
local Parts = require(game:GetService("ReplicatedStorage"):WaitForChild("Titan").MechParts) :: any
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local R = Moves.rest
local TUBE = Enum.PartType.Cylinder
local QUARTER = math.pi / 2
local K = {}
K.__index = K
K.long = 3.9 -- seconds inside while the pilots join
local DEEP = -0.24 -- the floor; the soles of the pilots are at 0, over the pit
K.eye = V(0, 1.98, 1.72) -- where the lens is in a fight
local STEEL, DARK, BRASS, BLACK = C3(70, 74, 80), C3(30, 32, 37), C3(168, 118, 44), C3(16, 17, 20)
local GLOW = C3(255, 190, 128) -- what an amber lamp throws on the walls
local COLD = C3(150, 190, 240)
local AMBER, RED, CYAN, GREEN = C3(255, 158, 60), C3(255, 52, 40), C3(96, 206, 255), C3(80, 240, 150)

local function ease(k: number): number
    k = math.clamp(k, 0, 1)
    return k * k * (3 - 2 * k)
end
local function along(a: Vector3, b: Vector3): CFrame -- a cylinder from a to b
    return CFrame.lookAt((a + b) / 2, b) * A(0, QUARTER, 0)
end
local function knee(a: Vector3, b: Vector3, l1: number, l2: number, pole: Vector3): (Vector3, Vector3) -- two bars from a to b: the joint between them, and the end they reach
    local way = b - a
    local d = way.Unit
    local far = math.clamp(way.Magnitude, math.abs(l1 - l2) + 0.02, l1 + l2 - 0.004)
    local side = pole - d * pole:Dot(d)
    side = if side.Magnitude > 1e-3 then side.Unit else V(0, 1, 0)
    local x = (l1 * l1 - l2 * l2 + far * far) / (2 * far)
    return a + d * x + side * math.sqrt(math.max(0, l1 * l1 - x * x)), a + d * far
end

-- The machine on the glass of the left pod, seen from behind like the pilots see the world: middle x, y, width, height, and whose state it shows (shared/MechParts).
local FIGURE = {
    { 0, 0.176, 0.036, 0.034, { "Head", "Visor" } }, { 0, 0.108, 0.098, 0.082, { "Chest", "Back" } }, { 0, 0.106, 0.026, 0.026, { "Reactor", "CoolingSystem" } }, { 0, 0.040, 0.064, 0.034, { "Pelvis", "HydraulicSystem" } },
    { 1, 0.140, 0.036, 0.040, { "Shoulder" }, 0.072 }, { 1, 0.090, 0.026, 0.050, { "Arm" }, 0.080 }, { 1, 0.028, 0.034, 0.062, { "Forearm", "Hand", "Weapon" }, 0.086 },
    { 1, -0.020, 0.038, 0.070, { "Leg" }, 0.030 }, { 1, -0.092, 0.036, 0.066, { "Knee", "Foot" }, 0.034 },
} :: { any }
K.levels = { C3(64, 226, 196), C3(120, 232, 120), C3(255, 186, 70), C3(255, 120, 44), C3(255, 52, 40) } -- by MechParts.level; 6, out of service, is dark

-- two: a pilot on each side; less: fewer small things; opt: { unit, fight, paint, look }
function K.new(at: CFrame, two: boolean, less: boolean, opt: any?): any
    local o = opt or {}
    local U = o.unit or 3
    local root = Instance.new("Folder")
    root.Name = "CockpitSet"
    local self: any = setmetatable({ root = root, at = at, two = two, less = less, unit = U, fight = o.fight == true, still = {}, lamps = {}, people = {}, seats = {}, shine = if o.fight then 0.2 else 1, t = 0, clock = 0, heat = 0, fear = 0, jolt = 0, sway = { x = 0, z = 0, vx = 0, vz = 0 } }, K)
    local function part(size: Vector3, cf: CFrame?, color: Color3, mat: Enum.Material, shape: Enum.PartType?, clear: number?): any
        if self.fight and (mat == M.DiamondPlate or mat == M.Metal and math.max(size.X, size.Y, size.Z) > 0.45 and math.min(size.X, size.Y, size.Z) > 0.055) then
            mat, color = M.SmoothPlastic, color:Lerp(BLACK, 0.72) -- at this size the grain of the engine's metal would be as large as a hand
        end
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
        p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
        p.Size, p.Color, p.Material, p.Transparency = size * U, color, mat, clear or 0
        if shape then p.Shape = shape end
        if cf then -- part of the hull: goes where the room goes
            local off = F(cf.Position * U) * cf.Rotation
            p.CFrame = at * off
            table.insert(self.still, { p, off })
        end
        p.Parent = root
        return p
    end
    self.part = part
    local function beam(a: Vector3, b: Vector3, w: number, h: number, color: Color3, mat: Enum.Material?): any
        return part(V(w, h, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, mat or M.Metal)
    end
    local function pipe(a: Vector3, b: Vector3, d: number, color: Color3, mat: Enum.Material?): any
        return part(V((b - a).Magnitude, d, d), along(a, b), color, mat or M.Metal, TUBE)
    end
    local function lamp(size: Vector3, cf: CFrame, color: Color3, on: number, shape: Enum.PartType?): any
        local p = part(size, cf, color, M.Neon, shape)
        table.insert(self.lamps, { p = p, on = on, color = color })
        return p
    end
    -- ---- hull: a drum of ribs, narrower at the window. In a fight the window is nearer and as wide as the picture allows: the foe is what the pilot looks at.
    local fight = self.fight
    local high = if fight then 3.95 else 3.35
    self.high = high
    for _, e in { { 6.4, 2.3, 0, -2.1 }, { 6.4, 2.3, 0, 2.0 }, { 1.4, 2.0, -2.45, -0.06 }, { 1.4, 2.0, 2.45, -0.06 } } do -- the floor leaves the pit open; the mesh lies on it
        part(V(e[1], 0.1, e[2]), F(e[3], DEEP - 0.07, e[4]), DARK, M.Metal)
    end
    part(V(3.6, 0.06, 1.9), F(0, -1.27, -0.06), BLACK, M.SmoothPlastic)
    self.pit = Rig.pit(root, U, part)
    part(V(0.2, 6.2, 6.2), F(0, high, 0) * A(0, 0, QUARTER), BLACK, M.Metal, TUBE)
    local first, last = if self.fight then -3 else -5, if self.fight then 3 else 6 -- in a fight nobody sees what is behind the lens
    for i = first, last do
        local a = i / 12 * math.pi * 2 + math.pi -- 0 is ahead
        if math.abs(i) >= (if fight then 3 else 2) then
            local dir = V(math.sin(a), 0, math.cos(a))
            local face = CFrame.lookAt(dir * 2.95 + V(0, 1.6, 0), V(0, 1.6, 0))
            part(V(1.62, high * 2 - 2.8, 0.16), face, STEEL:Lerp(DARK, 0.4 + 0.25 * (i % 3)), M.Metal)
            part(V(1.16, 0.66, 0.2), face * F(0, 0.62, -0.14), DARK, M.Metal) -- a rack
            part(V(1.16, 0.07, 0.42), face * F(0, -0.5, -0.24) * A(-0.42, 0, 0), DARK, M.Metal) -- a desk
            part(V(1.0, 0.7, 0.24), face * F(0, -1.1, -0.14), BLACK, M.Metal)
            if i % 2 == 0 then
                part(V(0.5, 0.3, 0.02), face * F(-0.2, 0.62, -0.25), C3(34, 92, 126), M.Neon, nil, 0.3)
                part(V(0.4, 0.015, 0.022), face * F(-0.2, 0.66, -0.262), C3(150, 225, 255), M.Neon)
            else
                part(V(0.5, 0.26, 0.02), face * F(0.24, 0.62, -0.25), C3(120, 66, 20), M.Neon, nil, 0.35)
                part(V(0.3, 0.015, 0.022), face * F(0.24, 0.58, -0.262), AMBER, M.Neon)
            end
            for k = 0, if less then 1 elseif fight then 5 else 3 do -- small lamps, no two walls alike
                local warm = (i * 5 + k * 3) % 7 < 4
                lamp(V(0.055, 0.03, 0.02), face * F(0.42 - k * 0.1, 0.22 + 0.06 * (k % 2), -0.25), if warm then AMBER else CYAN, 0.5 + ((i + 9) * 7 + k * 11) % 13 / 13 * 1.6)
            end
            if not less then
                pipe(face * V(-0.5, 1.6, -0.18), face * V(-0.5, 0.98, -0.18), 0.07, BRASS)
                pipe(face * V(-0.38, 1.6, -0.16), face * V(-0.38, 0.98, -0.16), 0.045, BLACK, M.Rubber)
                pipe(face * V(0.52, -0.7, -0.3), face * V(0.52, 1.6, -0.16), 0.05, BLACK, M.Rubber)
            end
        end
        local b = a + math.pi / 12
        local dir = V(math.sin(b), 0, math.cos(b))
        if dir.Z > (if fight then -0.3 else -0.8) then
            beam(dir * 2.84 + V(0, DEEP, 0), dir * 2.78 + V(0, high - 0.05, 0), 0.2, 0.26, DARK)
            beam(dir * 2.7 + V(0, high - 1.15, 0), dir * 2.0 + V(0, high - 0.11, 0), 0.12, 0.14, STEEL) -- knees under the roof
        end
    end
    for i = -1, 1 do beam(V(i * 1.15, high - 0.23, if fight then -1.8 else -2.5), V(i * 1.15, high - 0.23, if fight then 1.2 else 2.6), 0.16, 0.2, STEEL) end
    beam(V(-2.5, high - 0.35, 0.45), V(2.5, high - 0.35, 0.45), 0.24, 0.3, DARK)
    beam(V(-2.3, high - 0.33, -1.2), V(2.3, high - 0.33, -1.2), 0.14, 0.18, DARK)
    if fight then -- the cheeks between the window and the walls
        for s = -1, 1, 2 do
            local cheek = CFrame.lookAt(V(s * 3.0, 1.9, -1.35), V(0, 1.9, 0.1))
            part(V(1.0, 4.0, 0.12), cheek, STEEL:Lerp(DARK, 0.5), M.Metal)
            part(V(0.5, 0.36, 0.1), cheek * F(0, 0.1, -0.08), BLACK, M.Metal)
            part(V(0.42, 0.28, 0.02), cheek * F(0, 0.1, -0.14), C3(120, 66, 20), M.Neon, nil, 0.35)
            for k = 0, 2 do lamp(V(0.06, 0.03, 0.02), cheek * F(-0.12 + k * 0.12, -0.2, -0.08), if k == 1 then CYAN else AMBER, 0) end
            pipe(cheek * V(0.36, -1.6, -0.1), cheek * V(0.36, 1.9, -0.1), 0.07, BRASS)
            pipe(cheek * V(0.24, -1.6, -0.1), cheek * V(0.24, 1.9, -0.1), 0.045, BLACK, M.Rubber)
        end
    end
    -- ---- the window: a wide hexagon, two thin bars well away from the middle
    local edge = if fight then { V(-2.1, 0.5, -1.8), V(-2.85, 1.75, -1.66), V(-2.05, 3.62, -1.76), V(2.05, 3.62, -1.76), V(2.85, 1.75, -1.66), V(2.1, 0.5, -1.8) }
        else { V(-1.75, 0.98, -2.42), V(-2.3, 1.75, -2.2), V(-1.7, 2.78, -2.36), V(1.7, 2.78, -2.36), V(2.3, 1.75, -2.2), V(1.75, 0.98, -2.42) }
    for i = 1, 6 do
        local a, b = edge[i], edge[i % 6 + 1]
        beam(a, b, 0.2, 0.22, DARK)
    end
    for s = -1, 1, 2 do
        if fight then beam(V(s * 1.35, 0.5, -1.82), V(s * 1.6, 3.62, -1.78), 0.05, 0.07, DARK) else beam(V(s * 1.02, 0.98, -2.44), V(s * 1.2, 2.78, -2.38), 0.06, 0.08, DARK) end
        if fight then
            part(V(2.5, 0.6, 0.18), F(s * 1.2, 0.2, -1.86) * A(0, s * -0.1, 0), DARK, M.Metal)
            part(V(2.5, 0.4, 0.16), F(s * 1.2, 3.86, -1.8) * A(0, s * -0.06, 0), DARK, M.Metal)
            continue
        end
        part(V(2.2, 1.28, 0.18), F(s * 1.1, 0.36, -2.46) * A(0, s * -0.1, 0), DARK, M.Metal)
        part(V(2.2, 0.5, 0.16), F(s * 1.1, 3.02, -2.4) * A(0, s * -0.06, 0), DARK, M.Metal)
    end
    if not self.fight then
        for s = -1, 1, 2 do part(V(1.9, 1.75, 0.03), F(s * 0.98, 1.88, -2.46), C3(255, 176, 90), M.Glass, nil, 0.8) end
        part(V(7, 4, 0.05), F(0, 1.8, -4.4), C3(24, 38, 56), M.SmoothPlastic) -- the bay outside: work lights, girders, haze
        for i = -3, 3 do
            part(V(0.42, 0.05, 0.03), F(i * 0.8 + 0.2, 2.55 - 0.1 * math.abs(i), -4.34), C3(196, 220, 255), M.Neon, nil, 0.1)
            part(V(0.07, 3.4, 0.05), F(i * 0.8 - 0.2, 1.6, -4.3), C3(12, 18, 27), M.Metal)
            if i % 2 == 0 then part(V(0.12, 0.05, 0.03), F(i * 0.8, 1.35, -4.28), AMBER, M.Neon) end
        end
        part(V(6, 0.12, 0.05), F(0, 1.95, -4.3), C3(12, 18, 27), M.Metal)
    end
    -- ---- the desk under the window
    local desk = (if fight then F(0, 0.52, -1.52) else F(0, 0.86, -2.12)) * A(0.5, 0, 0)
    part(V(3.3, 0.08, 0.52), desk, DARK, M.Metal)
    part(V(3.34, 0.05, 0.05), desk * F(0, 0.05, 0.27), BRASS, M.Metal)
    for i = -2, 2 do
        part(V(0.46, 0.012, 0.28), desk * F(i * 0.6, 0.045, -0.04), if i % 2 == 0 then C3(28, 84, 118) else C3(108, 60, 20), M.Neon, nil, 0.25)
        if not less then
            for k = 0, if fight then 2 else 1 do part(V(0.3 - 0.07 * k, 0.014, 0.012), desk * F(i * 0.6 - 0.04, 0.047, -0.12 + k * 0.07), if i % 2 == 0 then C3(150, 226, 255) else C3(255, 206, 140), M.Neon) end
        end
    end
    self.tell = {} -- six lamps that say how the machine is: power, heat, sync, reactor, limbs, the other pilot
    for i = 1, 6 do self.tell[i] = part(V(0.13, 0.03, 0.05), desk * F(-0.95 + (i - 1) * 0.38, 0.05, 0.2), DARK, M.Neon) end
    self:pods(if fight then F(0, 0.80, -1.60) else F(0, 1.16, -2.18))
    -- ---- cables hanging from the roof
    for i = 1, if less then 3 elseif fight then 8 else 5 do
        local a = i * 2.399
        local top = V(math.cos(a) * 1.6, high - 0.15, if self.fight then -0.6 - 1.2 * ((i * 0.37) % 1) else math.sin(a) * 1.4 + 0.5)
        local prev = top
        for k = 1, 4 do
            local u = k / 4
            local p = top + V(math.sin(a) * 0.7 * u, -0.42 * math.sin(u * math.pi), 0.6 * u * math.cos(a * 1.7))
            pipe(prev, p, 0.035 + 0.012 * (i % 3), BLACK, M.Rubber)
            prev = p
        end
    end
    -- ---- light: amber from the roof and the walls, cold from the window
    local function light(kind: string, cf: CFrame, color: Color3, far: number, strong: number, wide: number?): any
        local p = part(V(0.06, 0.06, 0.06), cf, color, M.SmoothPlastic, nil, 1)
        local l = Instance.new(kind) :: any
        l.Color, l.Range, l.Brightness, l.Shadows = color, far * U, strong, false
        if kind == "SpotLight" then l.Angle, l.Face = wide or 62, Enum.NormalId.Front end
        l.Parent = p
        return l
    end
    self.cold = light("PointLight", F(0, 1.9, if fight then -1.5 else -2.0), COLD, 9, 0)
    self.warm = light("PointLight", F(0, high - 0.7, 0.75), GLOW, 8, 1)
    self.side = { light("PointLight", F(-2.3, 1.7, -0.6), GLOW, 5, 1), light("PointLight", F(2.3, 1.7, -0.6), GLOW, 5, 1) }
    self.foot = { light("PointLight", F(-0.8, -0.95, -0.3), C3(255, 130, 48), 2.6, 1), light("PointLight", F(0.8, -0.95, -0.3), C3(255, 130, 48), 2.6, 1) } -- from the bottom of the pit
    self.rim = light("PointLight", F(0, 0.35, -1.5), C3(170, 205, 255), 3.4, 1) -- cold, from the panels
    for s = -1, 1, 2 do
        lamp(V(0.34, 0.07, 0.07), F(s * 0.62, high - 0.39, -0.9), AMBER, 0, TUBE)
        for k = -1, 1, 2 do part(V(0.03, 0.12, 0.12), F(s * 0.62 + k * 0.1, high - 0.39, -0.9), BLACK, M.Metal, TUBE) end
    end
    self.alarm = {}
    for s = -1, 1, 2 do table.insert(self.alarm, part(V(0.12, 0.09, 0.12), if fight then F(s * 1.7, 3.42, -1.66) else F(s * 1.45, 2.62, -2.2), RED, M.Neon, nil, 0.75)) end
    -- ---- steam at three joints of the hull, sparks from the roof
    self.vents = {}
    if not less then
        for i, p in { V(-2.0, 0.05, -1.2), V(2.0, 0.05, -1.2), V(0.7, high - 0.3, -1.1) } do
            local box = part(V(0.06, 0.06, 0.06), F(p) * (if i == 3 then A(math.pi, 0, 0) else A(0, 0, if i == 1 then -0.7 else 0.7)), BLACK, M.Metal)
            local e = Instance.new("ParticleEmitter") :: any
            e.Rate, e.LightEmission, e.EmissionDirection = 0, if i == 3 then 1 else 0.15, Enum.NormalId.Top
            if i == 3 then
                e.Color, e.Size, e.Transparency = ColorSequence.new(C3(255, 214, 140), C3(255, 110, 30)), NumberSequence.new(0.02 * U, 0.006 * U), NumberSequence.new(0, 0.4)
                e.Speed, e.SpreadAngle, e.Lifetime, e.Acceleration = NumberRange.new(1.2 * U, 3 * U), Vector2.new(60, 60), NumberRange.new(0.25, 0.7), V(0, -9 * U, 0)
            else
                e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(C3(214, 206, 196))
                e.Size, e.Transparency = NumberSequence.new(0.12 * U, 0.75 * U), NumberSequence.new(0.78, 1)
                e.Speed, e.SpreadAngle, e.Lifetime, e.Drag = NumberRange.new(1.1 * U, 2 * U), Vector2.new(14, 14), NumberRange.new(0.6, 1.3), 2
            end
            e.Parent = box
            self.vents[i] = e
        end
    end
    for _, s in { -1, 1 } do self:seat(s, two or s == -1, o.paint, (o.look or 0) + (if s < 0 then 1 else 2)) end
    root.Parent = workspace
    return self
end

-- Two instruments on short arms before the window. Left: the state of every part of the machine, in three layers of glass. Right: three dials with needles.
function K:pods(at: CFrame)
    local part, less = self.part, self.less
    self.figure, self.dials = {}, {}
    for s = -1, 1, 2 do
        local pod = at * F(s * 0.60, 0, 0) * A(0.16, -s * 0.16, 0)
        part(V(0.05, 0.34, 0.05), pod * F(0, -0.38, -0.05), DARK, M.Metal)
        if s < 0 then
            part(V(0.32, 0.42, 0.035), pod * F(0, 0.03, -0.035), BLACK, M.SmoothPlastic)
            part(V(0.29, 0.39, 0.004), pod * F(0, 0.03, -0.014), C3(9, 34, 48), M.Neon)
            if not less then for k = -1, 1 do part(V(0.27, 0.002, 0.002), pod * F(0, 0.03 + k * 0.12, -0.008), C3(20, 84, 106), M.Neon) end end
            for _, f in FIGURE do
                for h = -1, 1, 2 do
                    if f[1] == 0 and h > 0 then continue end
                    local names = {}
                    for _, n in f[5] do
                        local side = if h < 0 then "Left" else "Right"
                        table.insert(names, if f[1] == 0 then n elseif n == "Weapon" then n .. side else side .. n)
                    end
                    local p = part(V(f[3], f[4], 0.004), pod * F(if f[1] == 0 then 0 else h * f[6], f[2], if f[3] == 0.026 and f[1] == 0 then 0.016 else 0.008), K.levels[1], M.Neon, nil, 0.1)
                    table.insert(self.figure, { p = p, names = names, was = 100, hit = 0, side = if f[1] == 0 then nil elseif h < 0 then "L" else "R", arm = f[1] == 1 and f[2] > 0 })
                end
            end
        else
            part(V(0.46, 0.18, 0.035), pod * F(0, -0.06, -0.035), BLACK, M.SmoothPlastic)
            for i = -1, 1 do
                local dial = pod * F(i * 0.15, -0.06, 0)
                part(V(0.02, 0.138, 0.138), dial * F(0, 0, -0.012) * A(0, QUARTER, 0), BRASS, M.Metal, TUBE)
                part(V(0.02, 0.122, 0.122), dial * F(0, 0, -0.008) * A(0, QUARTER, 0), C3(222, 214, 190), M.SmoothPlastic, TUBE)
                if self.fight and not less then
                    for k = 0, 2 do -- where it is well, where it is not
                        local a = (if i == 0 then 1 else -1) * math.rad(-78 + 78 * k)
                        part(V(0.030, 0.007, 0.003), dial * A(0, 0, a) * F(0, 0.050, 0.0035), ({ RED, AMBER, C3(60, 150, 90) })[k + 1], M.SmoothPlastic)
                    end
                end
                local needle = part(V(0.007, 0.056, 0.004), nil, C3(26, 22, 20), M.SmoothPlastic)
                table.insert(self.dials, { p = needle, at = dial, a = -2, v = 0 })
            end
        end
    end
end
-- parts: MechParts.unpack(...).parts or nil for a whole machine; lost: "ArmL" ...; awake 0..1; dials: three numbers 0..1
function K:tellBody(dt: number, parts: any?, lost: string, awake: number, dials: { number }, put: (any, CFrame) -> ())
    local t = self.clock
    for i, f in self.figure do
        local v = 100
        if parts then for _, n in f.names do v = math.min(v, parts[n] or 100) end end
        if f.arm and f.side and string.find(lost, "Arm" .. f.side, 1, true) then v = 0 end
        if v < f.was - 0.5 then f.hit = 0.45 end -- it lights up white where the blow went
        f.was, f.hit = v, math.max(0, f.hit - dt)
        local level = Parts.level(v)
        local on = awake >= i / #self.figure
        local clear = if not on or level == 6 then 0.93 elseif level == 5 and math.sin(t * 9) < -0.2 then 0.75 else 0.1
        local color = if f.hit > 0 then C3(255, 255, 255) else K.levels[math.min(level, 5)]
        if f.color ~= color then f.color, f.p.Color = color, color end
        if f.clear ~= clear then f.clear, f.p.Transparency = clear, clear end
    end
    for i, d in self.dials do -- a needle has weight: it swings past and comes back, and a blow shakes it
        local goal = (1 - 2 * math.clamp(dials[i] or 0, 0, 1) * awake) * math.rad(78) + self.jolt * 0.5 * math.sin(t * 60 + i * 2)
        for _ = 1, 2 do
            d.v += (140 * (goal - (if d.a == -2 then goal else d.a)) - 11 * d.v) * dt / 2
            d.a = (if d.a == -2 then goal else d.a) + d.v * dt / 2
        end
        put(d.p, d.at * A(0, 0, d.a) * F(0, 0.022, 0.006))
    end
end
-- The own gun, or the reactor letting go: the light comes in through the window and lies on everybody for a moment.
function K:flash(color: Color3, strength: number)
    self.shot, self.shotColor = math.max(self.shot or 0, strength), color
end

-- One place to stand, and the person in it.
local STAND = {} -- where a boot and its toe are when nobody is there
for n, h in { L = -1, R = 1 } do
    local foot = F(h * 0.165, 0.098, Rig.home[n]) * A(0, -h * 0.12, 0)
    STAND[n] = { foot, foot * F(R["Toe" .. n] - R["Foot" .. n]) }
end
function K:seat(s: number, used: boolean, paint: Color3?, look: number)
    local part, less = self.part, self.less
    local x = s * (if self.fight then 0.74 else 0.86)
    local e: any = { s = s, x = x, used = used, bits = {}, cuffs = {}, hoses = {}, links = {}, rigs = {} }
    for _, n in { "L", "R" } do e.rigs[n] = Rig.new(self.root, n, self.unit, part) end
    -- the column behind, its carriage, the clamp on the back
    part(V(0.26, self.high - DEEP, 0.16), F(x, (self.high + DEEP) / 2, 0.98), DARK, M.Metal)
    for k = -1, 1, 2 do part(V(0.04, self.high - DEEP, 0.05), F(x + k * 0.1, (self.high + DEEP) / 2, 0.88), C3(150, 156, 162), M.Metal) end
    part(V(0.5, 0.3, 0.22), F(x, 2.75, 0.94), STEEL, M.Metal)
    e.sled = part(V(0.42, 0.34, 0.14), nil, STEEL, M.Metal)
    local function bit(size: Vector3, off: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?) table.insert(e.bits, { part(size, nil, color, mat, shape), off }) end
    bit(V(0.24, 0.42, 0.07), F(0, 0.07, 0.235), DARK, M.Metal)
    bit(V(0.46, 0.06, 0.09), F(0, 0.17, 0.215), BRASS, M.Metal)
    bit(V(0.4, 0.05, 0.08), F(0, -0.06, 0.21), STEEL, M.Metal)
    bit(V(0.1, 0.12, 0.1), F(0, 0.07, 0.3), STEEL, M.Metal, TUBE)
    e.lamp = part(V(0.09, 0.03, 0.02), nil, RED, M.Neon)
    e.rams = {}
    for k = -1, 1, 2 do table.insert(e.rams, { part(V(0.34, 0.075, 0.075), nil, DARK, M.Metal, TUBE), part(V(0.36, 0.042, 0.042), nil, C3(186, 192, 198), M.Metal, TUBE), k }) end
    -- cuffs round the forearms, each held by two bars and an elbow from the column; a grip in the fist
    for _, n in { "L", "R" } do
        local h = if n == "R" then 1 else -1
        local a, b = R["Fore" .. n], R["Hand" .. n]
        local frame = CFrame.lookAt((b - a) * 0.60, b - a) -- in the frame of the forearm
        local many = if less then 6 else 9
        for i = 1, many do table.insert(e.cuffs, { part(V(0.058, 0.026, 0.10), nil, if i % 3 == 0 then BRASS else DARK, M.Metal), h, frame, i / many * math.pi * 2, 0.088 }) end
        if not less then
            for i = 1, 8 do table.insert(e.cuffs, { part(V(0.075, 0.012, 0.014), nil, CYAN, M.Neon), h, frame * F(0, 0, -0.056), i / 8 * math.pi * 2 + 0.2, 0.094, true }) end
        end
        local grip = CFrame.lookAt((R["Middle1" .. n] - b) * 0.82, (R["Index1" .. n] - b) * 0.82 + V(0, 0, -0.02)) * F(-0.03 * h, -0.02, 0) * A(0, QUARTER, 0)
        table.insert(e.links, {
            n = n, h = h,
            up = part(V(0.78, 0.07, 0.07), nil, STEEL, M.Metal, TUBE), low = part(V(0.7, 0.05, 0.05), nil, C3(150, 156, 162), M.Metal, TUBE),
            joint = part(V(0.1, 0.11, 0.11), nil, BRASS, M.Metal, TUBE), grip = part(V(0.15, 0.03, 0.03), nil, BLACK, M.Rubber, TUBE), gripAt = grip,
        })
    end
    -- hoses from the back to the roof
    for i = 1, if less then 1 else 3 do
        local bits = {}
        for k = 1, 5 do bits[k] = part(V(0.36, 0.034 + 0.008 * (i % 2), 0.034 + 0.008 * (i % 2)), nil, if i == 2 then C3(120, 66, 24) else BLACK, M.Rubber, TUBE) end
        e.hoses[i] = { bits = bits, from = V((i - 2) * 0.1, 0.12, 0.2), to = V(x + (i - 2) * 0.34, self.high - 0.15, 0.5 + 0.1 * i) }
    end
    -- the lever for the reactor, by the outer hand
    e.pull = part(V(0.04, 0.34, 0.04), nil, RED, M.Metal)
    part(V(0.1, 0.12, 0.16), F(x + s * 0.5, 2.5, -0.2), BLACK, M.Metal)
    part(V(0.04, self.high - 2.5, 0.05), F(x + s * 0.5, (self.high + 2.5) / 2, -0.2), STEEL, M.Metal)
    self.seats[if s < 0 then 1 else 2] = e
    if used then
        e.who = Pilot.new(self.root, { unit = self.unit, paint = paint, level = if self.fight then Pilot.fight.level else 0, small = self.fight or self.less, look = look })
        e.who.s = s
        table.insert(self.people, e.who)
    end
end

-- Puts one seat and its pilot where they are now. pose is nil for an empty place. lock: the clamp on the back, cuff: the rings on the arms, boots: the clips on the feet, 0..1.
function K:place(e: any, pose: any, lock: number, cuff: number, live: number, put: (any, CFrame) -> (), boots: number?)
    local base = F(e.x, 0, 0)
    for n, rig in e.rigs do
        local foot, toe = STAND[n][1], STAND[n][2]
        if pose then foot, toe = pose["Foot" .. n], pose["Toe" .. n] end
        rig:step(foot, toe, boots or lock, if e.who then e.who.moves.load[n] else 0, function(p, cf) put(p, base * cf) end)
    end
    local function j(name: string): CFrame return base * pose[name] end
    local chest = if pose then j("Chest") else base * F(0, 1.27, 0)
    local clamp = chest * F(0, (1 - lock) * 0.62, (1 - lock) * 0.22)
    for _, b in e.bits do put(b[1], clamp * b[2]) end
    put(e.lamp, clamp * F(0, 0.24, 0.27))
    e.lamp.Color = if not e.used then C3(110, 78, 30) elseif lock > 0.98 then GREEN else RED
    local sled = base * F(0, math.clamp((clamp * V(0, 0.07, 0.3)).Y + 0.12, 0.9, 2.5), 0.84)
    put(e.sled, sled)
    for _, r in e.rams do
        local a, b = sled * V(r[3] * 0.16, 0.08, -0.06), clamp * V(r[3] * 0.09, 0.12, 0.27)
        local d = b - a
        d = if d.Magnitude > 0.01 then d.Unit else V(0, 0, -1)
        put(r[1], along(a + d * -0.1, a + d * 0.24))
        put(r[2], along(b - d * 0.36, b))
    end
    -- the open rings wait in front of the chest; the hands go through them, then they close on the forearms and stay there
    local rings: { [number]: CFrame }, open = {}, 1 - cuff
    for h = -1, 1, 2 do
        local n = if h > 0 then "R" else "L"
        local wait = base * F(h * (if pose then 0.27 else 0.18), 1.2 + (if pose then 0 else 1.15), if pose then -0.36 else 0.42) * A(if pose then 0.12 else 1.1, -h * 0.05, 0) -- where nobody stands they are folded up
        rings[h] = wait
        if pose and cuff > 0 then
            local a, b = R["Fore" .. n], R["Hand" .. n]
            rings[h] = wait:Lerp(j("Fore" .. n) * CFrame.lookAt((b - a) * 0.60, b - a), cuff)
        end
    end
    for _, c in e.cuffs do
        put(c[1], rings[c[2]] * F(0, 0, if c[6] then -0.056 else 0) * A(0, 0, c[4]) * F(0, c[5] * (1 + 0.35 * open), 0))
        if c[6] then c[1].Transparency = 1 - 0.9 * math.min(cuff, live) end
    end
    for _, l in e.links do
        local n, h = l.n, l.h
        local shoulder = base * V(h * 0.2, 1.72, 0.86)
        local hold = rings[h].Position + V(h * 0.06, 0.09, 0.03)
        local mid, tip = knee(shoulder, hold, 0.74, 0.68, V(h * (if h == e.s then 1 else -0.3), 0.4, 0.7)) -- the elbow of the linkage stands out to the side
        put(l.up, along(shoulder, mid))
        put(l.low, along(mid, tip))
        put(l.joint, CFrame.lookAt(mid, mid + (mid - shoulder):Cross(tip - mid) + V(0, 0, 1e-4)) * A(0, QUARTER, 0))
        local grip = rings[h] * F(0, 0, -0.22) * A(0, 0, QUARTER)
        put(l.grip, if pose and cuff > 0 then grip:Lerp(j("Hand" .. n) * l.gripAt, cuff) else grip)
    end
    for _, hose in e.hoses do
        local a, b = clamp * hose.from, hose.to
        local prev = a
        for k = 1, 5 do
            local u = k / 5
            local p = a:Lerp(b, u) + V(math.sin(self.clock * 1.3 + k + e.s) * 0.012, -0.05 * math.sin(u * math.pi), 0.36 * math.sin(u * math.pi) + self.sway.z * 0.5 * math.sin(u * math.pi))
            local mid, d = (p + prev) / 2, (p - prev)
            put(hose.bits[k], CFrame.lookAt(mid, mid + d) * A(0, QUARTER, 0))
            prev = p
        end
    end
    put(e.pull, base * F(e.s * 0.5, 2.36 - 0.42 * (e.pulled or 0), -0.24) * A(0.5 * (e.pulled or 0), 0, 0))
end

local function glowing(self: any, live: number, t: number, fear: number, flick: number)
    local wave, flick = 0.5 + 0.5 * math.sin(t * 7), flick * self.shine -- a smaller room needs less light
    local shot = self.shot or 0
    self.cold.Brightness = (1 + 2.6 * live + 16 * shot) * self.shine
    self.cold.Color = COLD:Lerp(self.shotColor or COLD, math.min(1, shot * 2))
    self.shot = if shot > 0.01 then shot * 0.84 else 0
    self.warm.Brightness = (2.4 - 0.7 * live) * flick
    for _, l in self.foot do l.Brightness = (1.5 + 0.4 * live) * flick end
    self.rim.Brightness = (0.35 + 0.25 * live) * self.shine
    self.warm.Color = GLOW:Lerp(RED, fear * (0.35 + 0.65 * wave))
    for _, l in self.side do
        l.Brightness = (1.0 + 0.6 * live) * flick
        l.Color = GLOW:Lerp(RED, fear * wave)
    end
    for _, p in self.alarm do p.Transparency = 0.78 - 0.7 * fear * wave end
end

-- The mesh of the pit comes a moment after the room.
function K:dig()
    local p, off = self.pit:dig()
    if p then
        table.insert(self.still, { p, off })
        p.CFrame = self.at * off
    end
end

-- The joining. t: seconds inside. Returns where the lens is, what it looks at and how wide it is.
function K:step(t: number): (Vector3, Vector3, number)
    local dt = math.clamp(t - self.t, 0, 0.5)
    self.t, self.clock = t, t
    self:dig()
    local parts, frames, U, at = {}, {}, self.unit, self.at
    local function put(p: any, cf: CFrame)
        table.insert(parts, p)
        table.insert(frames, at * (F(cf.Position * U) * cf.Rotation))
    end
    local live = ease((t - 2.0) / 0.5)
    local kick = math.exp(-((t - 0.72) / 0.09) ^ 2) + 0.6 * math.exp(-((t - 2.2) / 0.08) ^ 2)
    self.sway.x, self.sway.z = 0.012 * math.sin(t * 2.1) * live, 0.03 * kick
    for _, e in self.seats do
        local w = e.who
        if w then
            if not w.begun then
                w.begun = true
                w.moves:play("Enter", if e.s < 0 then "R" else "L")
            end
            -- the second pilot starts a little behind and has caught up when the two become one
            local slow = if e.s > 0 then (if t < 0.5 then 0.62 elseif t < 2.1 then 1.12 else 1) else 1
            local left = dt
            while left > 1e-4 or not w.pose do
                local h = math.min(left, 0.033)
                if w.moves.act then w.moves.act.rate = slow end
                w.pose = w.moves:step(math.max(h, 1e-4), { awake = ease((t - 0.3) / 1.6), tiltX = -self.sway.z, tiltZ = self.sway.x, tired = 0.2 })
                left -= h
            end
            local lock, cuff = ease((t - 0.42) / 0.3), ease((t - 1.45) / 0.35)
            self:place(e, w.pose, lock, cuff, live, put, ease((t - (if e.s > 0 then 0.78 else 0.62)) / 0.14)) -- the clips close when the second boot is down
            w:show(at * F(e.x * U, 0, 0), w.pose)
        else
            self:place(e, nil, 0, 0, 0, put)
        end
    end
    local up = ease((t - 2.1) / 0.9)
    self:tellBody(math.max(dt, 1e-4), nil, "", up, { 1, 0.12, 1 }, put)
    for _, l in self.lamps do l.p.Transparency = if t > l.on then 0 else 0.86 end
    for i, p in self.tell do p.Color = if t > 1.7 + i * 0.09 then (if i % 2 == 0 then AMBER else CYAN) else DARK end
    glowing(self, live, t, 0, 1 - 0.5 * math.exp(-((t - 2.2) / 0.05) ^ 2))
    if self.vents[1] and not self.blew and t > 0.66 then
        self.blew = true
        for i = 1, 2 do self.vents[i]:Emit(14) end
    end
    workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    local p, l, fov
    -- The panel with the pilots' bars covers the lower part of the picture, so the people stand above its middle.
    local mid = if self.two then 0 else -0.86
    if t < 1.3 then -- low over the edge of the pit: the boots come back onto their rigs, the clips close, the pistons take the weight
        local k = t / 1.3
        p, l, fov = V(-1.30 + 0.18 * k, 0.40 - 0.08 * k, -1.10 + 0.06 * k), V(-0.80, -0.46 + 0.04 * k, 0), 58
    elseif t < 2.55 then -- one of them, close: arms into the cuffs, the helmet closes, both fists
        local k = (t - 1.3) / 1.25
        p, l, fov = V(-0.1 - 0.16 * k, 1.62 - 0.02 * k, -1.02 + 0.05 * k), V(-0.84, 1.4, -0.04), 50
    else -- past the shoulders, out through the glass
        local k = (t - 2.55) / 1.35
        p, l, fov = V(mid + (if self.two then 0 else 0.75) * (1 - 0.3 * k), 2.02, 1.95 - 0.28 * k), V(mid * 0.4, 1.42, -2.4), if self.two then 60 else 56
    end
    return at * (p * U), at * (l * U), fov
end

-- A frame of the fight. at: where the room is (soles of the pilots' floor). input: what PilotMoves:step takes, and
-- heat 0..1, fear 0..1 (a hull about to give), lamps (six colours), parts and lost (what the board shows), dials (power, heat, hull).
function K:live(dt: number, at: CFrame, input: any)
    self.at = at
    self.clock += dt
    self:dig()
    local t, U = self.clock, self.unit
    local parts, frames = {}, {}
    local function put(p: any, cf: CFrame)
        table.insert(parts, p)
        table.insert(frames, at * (F(cf.Position * U) * cf.Rotation))
    end
    for _, s in self.still do
        table.insert(parts, s[1])
        table.insert(frames, at * s[2])
    end
    local w = self.sway -- the floor gives way under a blow and comes back
    for _ = 1, 2 do
        w.vx += (-190 * (w.x - (input.tiltZ or 0) * 0.5) - 15 * w.vx) * dt / 2
        w.vz += (-190 * (w.z - (input.tiltX or 0) * 0.5) - 15 * w.vz) * dt / 2
        w.x, w.z = math.clamp(w.x + w.vx * dt / 2, -0.16, 0.16), math.clamp(w.z + w.vz * dt / 2, -0.16, 0.16)
    end
    self.jolt = math.max(0, self.jolt - dt * 2.4)
    self.fear += ((input.fear or 0) - self.fear) * math.min(1, dt * 3)
    for _, e in self.seats do
        local who = e.who
        if who then
            for i = #(e.wait or {}), 1, -1 do -- what the second pilot does a moment later
                local q = e.wait[i]
                q.t -= dt
                if q.t <= 0 then
                    who.moves:play(q.name, q.side, q.left)
                    table.remove(e.wait, i)
                end
            end
            who.pose = who.moves:step(dt, input)
            local act = who.moves.act
            local pull = if act and act.name == "Lever" then ease((act.t - 0.52) / 0.22) * (1 - ease((act.t - 1.15) / 0.4)) else 0
            e.pulled = pull
            self:place(e, who.pose, 1, 1, input.awake or 1, put)
            who:show(at * F(e.x * U, 0, 0), who.pose)
        else
            self:place(e, nil, 0, 0, 0, put)
        end
    end
    self:tellBody(dt, input.parts, input.lost or "", 1, input.dials or {}, put)
    workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    local flick = if self.jolt > 0 then (if math.sin(t * 90) * math.sin(t * 37) > 0.1 then 0.35 else 1) else 1
    glowing(self, 1, t, self.fear, flick)
    for i, c in input.lamps or {} do
        if self.tell[i] and self.tell[i].Color ~= c then self.tell[i].Color = c end
    end
    local hot = input.heat or 0
    if self.vents[1] then
        self.next = (self.next or 1) - dt * (0.25 + 2.2 * math.max(0, hot - 0.55) + (input.strain or 0))
        if self.next <= 0 then
            self.next = 1
            self.vents[if math.sin(t * 5) > 0 then 1 else 2]:Emit(5 + math.floor(9 * hot))
        end
    end
end
-- Both do what the machine does. side: the arm it uses; that pilot leads, the other is a heartbeat behind. left: seconds until the blow lands.
function K:act(name: string, side: string?, left: number?)
    local n = side or "R"
    for _, e in self.seats do
        if e.who then
            local lead = not self.two or (e.s > 0) == (n == "R")
            if lead then
                e.who.moves:play(name, n, left)
            else
                e.wait = e.wait or {}
                local late = 0.07
                local what = if name == "Cannon" then "Lever" else name -- one aims, the other gives the power
                table.insert(e.wait, { t = late, name = what, side = if what == "Lever" then "L" else n, left = if left then math.max(0.1, left - late * 0.6) else nil })
            end
        end
    end
end
-- A quiet moment: one looks after the instruments, the other after the gear on the arm.
function K:rest(n: number)
    for i, w in self.people do
        if not w.moves.act then w.moves:play(if (i + n) % 2 == 0 then "Look" else "Check", if w.s < 0 then "L" else "R") end
    end
end
-- way: where a blow pushes, seen from the room (x right, z back), strength 0..1
function K:hit(way: Vector3, strength: number)
    for _, e in self.seats do
        if e.who then e.who.moves:hit(way, strength * (if (way.X > 0) == (e.s < 0) then 1 else 0.8)) end
    end
    self.sway.vx += way.X * 1.5 * strength
    self.sway.vz += way.Z * 1.5 * strength
    if strength > 0.35 then
        self.jolt = math.max(self.jolt, 0.25 + 0.5 * strength)
        if self.vents[3] then self.vents[3]:Emit(math.floor(8 + 26 * strength)) end
    end
end
function K:Destroy()
    self.pit:Destroy()
    for _, e in self.seats do
        for _, rig in e.rigs do rig:Destroy() end
    end
    for _, w in self.people do w:Destroy() end
    table.clear(self.people)
    self.root:Destroy()
end
return K
