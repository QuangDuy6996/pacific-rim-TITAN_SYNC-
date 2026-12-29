--!strict
-- Inside the head, for the seconds in which the pilots join: the spine clamps come down, the suits lock in, two people (or one) raise the same arms.
-- A room of its own far above the bay, made when it is needed and gone right after. Everything moves by hand here; nothing of it is known to the server.
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local U = 3 -- studs for a metre
local K = {}
K.__index = K
K.long = 2.9 -- seconds inside

local function ease(k: number): number
    k = math.clamp(k, 0, 1)
    return k * k * (3 - 2 * k)
end
local STEEL, DARK, SUIT, PLATE = C3(58, 66, 76), C3(24, 28, 34), C3(46, 50, 58), C3(92, 98, 108)

-- two: a pilot on each side; less: fewer lamps
function K.new(at: CFrame, two: boolean, less: boolean): any
    local root = Instance.new("Folder")
    root.Name = "CockpitSet"
    local self: any = setmetatable({ root = root, at = at, two = two, less = less, parts = {}, frames = {}, lamps = {}, people = {}, rings = {}, t = 0 }, K)
    local function part(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?, clear: number?): any
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
        p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
        p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, at * cf, color, mat, clear or 0
        if shape then p.Shape = shape end
        p.Parent = root
        return p
    end
    self.part = part
    local TUBE = Enum.PartType.Cylinder
    local UP = A(0, 0, math.pi / 2) -- a cylinder lies along X: this stands it up
    -- room: floor, ribs and panels in a ring, open toward the window (-Z)
    part(V(0.4, 7.4 * U, 7.4 * U), F(0, -0.2, 0) * UP, DARK, M.DiamondPlate, TUBE)
    part(V(0.3, 2.3 * U, 2.3 * U), F(0, 0.05, -0.2 * U) * UP, STEEL, M.Metal, TUBE)
    for i = 0, 11 do
        local a = i / 12 * math.pi * 2
        local dir = V(math.sin(a), 0, math.cos(a))
        if dir.Z > -0.6 then
            local face = CFrame.lookAt(dir * 3.5 * U + V(0, 1.6 * U, 0), V(0, 1.6 * U, 0))
            part(V(1.86 * U, 3.6 * U, 0.3), face, STEEL:Lerp(DARK, 0.35 + 0.3 * (i % 3) / 2), M.Metal)
            part(V(1.3 * U, 0.8 * U, 0.5), face * F(0, 0.5 * U, -0.3), DARK, M.SmoothPlastic) -- a rack of boxes
            part(V(1.2 * U, 0.34 * U, 0.9), face * F(0, -0.62 * U, -0.5) * A(-0.5, 0, 0), DARK, M.Metal) -- a desk
            for k = 0, (if less then 2 else 6) do -- small lamps, never two walls alike
                local warm = (i * 5 + k * 3) % 7 < 2
                local lamp = part(V(0.24, 0.1, 0.08), face * F((k - 3) * 0.5, 0.5 * U + ((i + k) % 3 - 1) * 0.5, -0.58), if warm then C3(255, 150, 60) else C3(70, 170, 235), M.Neon)
                table.insert(self.lamps, { p = lamp, on = 0.35 + (i * 7 + k * 11) % 13 / 13 * 1.4 })
            end
            if i % 2 == 0 then part(V(0.9 * U, 0.44 * U, 0.06), face * F(0, -0.36 * U, -0.75) * A(-0.35, 0, 0), C3(26, 74, 108), M.Neon, nil, 0.35) end
        end
        local rib = CFrame.lookAt(V(math.sin(a + 0.26), 0, math.cos(a + 0.26)) * 3.42 * U + V(0, 1.7 * U, 0), V(0, 1.7 * U, 0))
        part(V(0.34, 3.8 * U, 0.7), rib, DARK, M.Metal)
    end
    part(V(0.5, 7.2 * U, 7.2 * U), F(0, 3.5 * U, 0) * UP, DARK, M.Metal, TUBE)
    for i = 1, 3 do part(V(0.3, 0.3, 6 * U), F((i - 2) * 1.3 * U, 3.3 * U, 0), STEEL, M.Metal) end
    -- the window: amber glass in two halves, and the bay as a glow behind it
    for s = -1, 1, 2 do part(V(2.1 * U, 1.7 * U, 0.1), F(s * 1.05 * U, 1.85 * U, -3.3 * U) * A(0.12, s * -0.16, s * 0.1), C3(255, 176, 70), M.Glass, nil, 0.72) end
    part(V(0.5, 2.2 * U, 0.5), F(0, 1.8 * U, -3.3 * U), DARK, M.Metal)
    -- cables from the ceiling
    for i = 1, if less then 4 else 9 do
        local a = i * 2.399
        local top = V(math.cos(a) * 1.9 * U, 3.3 * U, math.sin(a) * 1.4 * U + 0.8 * U)
        local last = top
        for k = 1, 4 do
            local u = k / 4
            local p = top + V(math.sin(a) * 0.9 * U * u, -1.1 * U * math.sin(u * math.pi) - 0.25 * U * u, 0.5 * U * u)
            part(V((p - last).Magnitude + 0.06, 0.13, 0.13), CFrame.lookAt((p + last) / 2, p) * A(0, math.pi / 2, 0), DARK, M.Rubber, TUBE)
            last = p
        end
    end
    -- light: cold from the front, warm behind the backs, a cone on each head
    local function light(kind: string, cf: CFrame, color: Color3, far: number, strong: number): any
        local p = part(V(0.2, 0.2, 0.2), cf, color, M.SmoothPlastic, nil, 1)
        local l = Instance.new(kind) :: any
        l.Color, l.Range, l.Brightness, l.Shadows = color, far, strong, false
        if kind == "SpotLight" then l.Angle, l.Face = 62, Enum.NormalId.Front end
        l.Parent = p
        return l
    end
    self.cold = light("PointLight", F(-1.2 * U, 1.2 * U, -2.5 * U), C3(70, 140, 235), 30, 0)
    self.warm = light("PointLight", F(1.7 * U, 1.9 * U, 1.9 * U), C3(255, 138, 52), 26, 1.6)
    self.head = light("SpotLight", CFrame.lookAt(V(0, 3.2 * U, -1.6 * U), V(0, 1.2 * U, 0)), C3(206, 226, 255), 26, 0)
    self.wave = {}
    local many = if less then 16 else 30
    for w = 1, 2 do
        for i = 1, many do
            table.insert(self.wave, { p = part(V(4.4 * U / many * 0.8, 0.07, 0.03), F(), if w == 1 then C3(80, 215, 255) else C3(255, 160, 60), M.Neon, nil, 1), w = w, x = ((i - 0.5) / many - 0.5) * 4.4 * U })
        end
    end
    for _, s in if two then { -1, 1 } else { -1 } do self:pilot(s) end
    for _, s in { -1, 1 } do self:rig(s, two or s == -1) end
    root.Parent = workspace
    return self
end
-- The frame a pilot stands in: a column with a clamp for the back, a plate for the feet, a ring of light for each arm.
function K:rig(s: number, used: boolean)
    local part = self.part
    local x = s * 1.05 * U
    part(V(0.35, 0.95 * U, 0.95 * U), F(x, 0.2, 0) * A(0, 0, math.pi / 2), C3(44, 50, 58), M.DiamondPlate, Enum.PartType.Cylinder)
    local e: any = { s = s, x = x, used = used, bits = {} }
    local function bit(size: Vector3, off: CFrame, color: Color3, mat: Enum.Material) table.insert(e.bits, { part(size, F(), color, mat), off }) end
    bit(V(0.8, 5.0, 0.8), F(0, 5.4, 0.9), STEEL, M.Metal) -- comes down with the clamp
    bit(V(1.3, 1.5, 0.6), F(0, 1.25, 0.2), DARK, M.Metal)
    bit(V(2.5, 0.35, 0.8), F(0, 2.3, 0.1), C3(196, 140, 44), M.Metal)
    bit(V(2.3, 0.3, 0.7), F(0, 0.9, 0.1), STEEL, M.Metal)
    e.lamp = part(V(0.4, 0.12, 0.12), F(), C3(255, 70, 50), M.Neon)
    e.halo = {}
    local many = if self.less then 8 else 14
    for h = -1, 1, 2 do
        for i = 1, many do table.insert(e.halo, { p = part(V(0.05, 0.05, 1.45 * math.pi * 2 / many * 0.72), F(), C3(80, 210, 255), M.Neon, nil, 1), h = h, a = i / many * math.pi * 2 }) end
    end
    table.insert(self.rings, e)
end
-- One person in a drive suit: dark cloth, pale plates, a helmet with amber glass.
function K:pilot(s: number)
    local part = self.part
    local BALL, TUBE = Enum.PartType.Ball, Enum.PartType.Cylinder
    local w: any = { s = s, x = s * 1.05 * U, bits = {} }
    local function bit(joint: string, size: Vector3, off: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?, clear: number?)
        table.insert(w.bits, { p = part(size, F(), color, mat, shape, clear), j = joint, off = off })
    end
    local UP = A(0, 0, math.pi / 2)
    bit("Hip", V(1.05, 0.62, 0.68), F(0, 0, 0), SUIT, M.Fabric)
    bit("Hip", V(1.14, 0.2, 0.76), F(0, 0.24, 0), PLATE, M.SmoothPlastic)
    bit("Chest", V(0.9, 0.92, 0.92), F(0, 0.36, 0), SUIT, M.Fabric, BALL)
    bit("Chest", V(1.26, 0.98, 0.74), F(0, 0.98, 0), SUIT, M.Fabric)
    bit("Chest", V(1.12, 0.62, 0.3), F(0, 1.12, -0.3) * A(0.14, 0, 0), PLATE, M.SmoothPlastic)
    bit("Chest", V(0.7, 0.34, 0.26), F(0, 0.56, -0.32), PLATE, M.SmoothPlastic)
    bit("Hip", V(0.86, 0.7, 0.62), F(0, 0.5, 0.02), SUIT, M.Fabric)
    bit("Chest", V(1.5, 0.3, 0.6), F(0, 1.36, 0.04), SUIT, M.Fabric)
    bit("Chest", V(0.1, 0.6, 0.06), F(-0.4, 1.08, -0.45) * A(0.14, 0, 0), C3(196, 140, 44), M.SmoothPlastic)
    bit("Chest", V(0.16, 0.16, 0.08), F(0, 1.1, -0.47), C3(90, 200, 255), M.Neon)
    bit("Chest", V(0.86, 1.2, 0.34), F(0, 0.94, 0.42), DARK, M.Metal) -- the spine that the clamp takes
    bit("Head", V(0.3, 0.42, 0.42), F(0, -0.02, 0) * UP, SUIT, M.Rubber, TUBE)
    bit("Head", V(0.94, 0.94, 0.94), F(0, 0.5, 0), PLATE, M.SmoothPlastic, BALL)
    bit("Head", V(0.8, 0.72, 0.8), F(0, 0.47, -0.16), C3(214, 118, 26), M.Glass, BALL, 0)
    bit("Head", V(0.46, 0.05, 0.05), F(0, 0.56, -0.545), C3(255, 206, 120), M.Neon) -- the room mirrored in the glass
    bit("Head", V(0.14, 0.2, 0.8), F(0, 0.93, 0.06), DARK, M.Metal)
    bit("Head", V(0.62, 0.16, 0.3), F(0, 0.14, -0.36), DARK, M.Metal)
    bit("Head", V(0.2, 0.3, 0.3), F(0.46, 0.46, 0.02), DARK, M.Metal, TUBE)
    bit("Head", V(0.2, 0.3, 0.3), F(-0.46, 0.46, 0.02), DARK, M.Metal, TUBE)
    for _, h in { -1, 1 } do
        local n = if h < 0 then "L" else "R"
        bit("Arm" .. n, V(0.56, 0.56, 0.56), F(0, 0, 0), PLATE, M.SmoothPlastic, BALL)
        bit("Arm" .. n, V(0.86, 0.36, 0.36), F(0, -0.46, 0) * UP, SUIT, M.Fabric, TUBE)
        bit("Fore" .. n, V(0.36, 0.36, 0.36), F(0, 0, 0), SUIT, M.Fabric, BALL)
        bit("Fore" .. n, V(0.72, 0.4, 0.4), F(0, -0.4, 0) * UP, PLATE, M.SmoothPlastic, TUBE)
        bit("Fore" .. n, V(0.12, 0.46, 0.46), F(0, -0.68, 0) * UP, C3(80, 210, 255), M.Neon, TUBE, 0.3)
        bit("Fore" .. n, V(0.28, 0.34, 0.32), F(0, -0.94, 0), DARK, M.Rubber)
        bit("Leg" .. n, V(1.2, 0.5, 0.5), F(0, -0.62, 0) * UP, SUIT, M.Fabric, TUBE)
        bit("Leg" .. n, V(0.46, 0.7, 0.2), F(0, -0.6, -0.2), PLATE, M.SmoothPlastic)
        bit("Shin" .. n, V(0.42, 0.42, 0.42), F(0, 0, -0.03), PLATE, M.SmoothPlastic, BALL)
        bit("Shin" .. n, V(1.1, 0.4, 0.4), F(0, -0.58, 0) * UP, SUIT, M.Fabric, TUBE)
        bit("Shin" .. n, V(0.4, 0.86, 0.18), F(0, -0.6, -0.17), PLATE, M.SmoothPlastic)
        bit("Shin" .. n, V(0.46, 0.34, 0.86), F(0, -1.22, -0.14), DARK, M.Rubber)
    end
    table.insert(self.people, w)
end
-- t: seconds inside. Returns where the camera is, what it looks at and its lens.
function K:step(t: number): (Vector3, Vector3, number)
    local parts, frames = {}, {}
    local function put(p: any, cf: CFrame)
        table.insert(parts, p)
        table.insert(frames, self.at * cf)
    end
    local lock = ease((t - 0.15) / 0.55) -- the clamps
    local live = ease((t - 0.75) / 0.6) -- the room wakes
    for _, w in self.people do
        local late = if w.s > 0 then 0.24 * (1 - ease((t - 0.9) / 1.2)) else 0 -- the second one starts behind and catches up: that is the joining
        local u = t - late
        local jolt = math.exp(-((u - 0.7) / 0.07) ^ 2) * 0.09 -- the clamp takes hold
        local up = ease((u - 0.95) / 0.7)
        local fist = ease((u - 1.75) / 0.35) * (1 - ease((u - 2.2) / 0.5) * 0.35)
        local breath = math.sin(u * 2.4) * 0.012
        local hip = F(w.x, 2.62 - jolt - 0.1 * up, 0) * A(0, 0, 0)
        local chest = hip * F(0, 0.3, 0) * A(-0.05 - jolt + breath - 0.05 * fist, 0.1 * (fist - up * 0.4), 0)
        local at: { [string]: CFrame } = { Hip = hip, Chest = chest, Head = chest * F(0, 1.56, 0) * A(0.14 - 0.2 * up + breath, -0.08 * w.s * (1 - up), 0) }
        for _, h in { -1, 1 } do
            local n = if h < 0 then "L" else "R"
            local lead = if h > 0 then 1 else 0.55
            local arm = chest * F(h * 0.82, 1.24, 0) * A(0.12 + 1.05 * up + 0.35 * fist * lead, 0, h * (0.16 + 0.34 * up - 0.2 * fist))
            at["Arm" .. n] = arm
            at["Fore" .. n] = arm * F(0, -0.92, 0) * A(0.25 + 0.95 * up + 0.35 * fist, 0, 0)
            local bend = 0.05 + 0.13 * up + jolt
            local leg = hip * F(h * 0.32, -0.2, 0) * A(bend + h * 0.08 * up, 0, h * 0.07)
            at["Leg" .. n] = leg
            at["Shin" .. n] = leg * F(0, -1.24, 0) * A(-bend * 2 - h * 0.05 * up, 0, 0)
        end
        for _, b in w.bits do put(b.p, at[b.j] * b.off) end
    end
    for _, e in self.rings do
        local down = if e.used then (1 - lock) * 2.6 else 2.6 -- nobody on that side: its arm stays up
        local base = F(e.x, 2.62 + down, 0.62)
        for _, b in e.bits do put(b[1], base * b[2]) end
        put(e.lamp, base * F(0, 2.95, -0.3))
        e.lamp.Color = if not e.used then C3(120, 84, 30) elseif lock > 0.98 then C3(70, 255, 150) else C3(255, 70, 50)
        for _, r in e.halo do
            local on = if e.used then ease((t - 1.05) / 0.5) else 0.25 * live
            local a = r.a + r.h * t * 1.7
            put(r.p, F(e.x + r.h * (0.95 + 0.2 * on), 3.35 + 0.5 * on, -0.75) * A(0, r.h * 0.5, 0) * A(0, 0, a) * F(0.72, 0, 0) * A(math.pi / 2, 0, 0))
            r.p.Transparency = 1 - 0.75 * on
        end
    end
    local apart = 1 - ease((t - 1.0) / 1.7)
    for _, w in self.wave do
        local a = if w.w == 1 then 0 else apart * 2.6
        local tall = 0.5 * math.exp(-(w.x / 4.6) ^ 2) * (1 + (if w.w == 1 then 0.2 else -0.35) * apart)
        put(w.p, F(w.x, 6.1 + tall * math.sin(w.x * 1.5 - t * 7 + a) + (if w.w == 2 then 0.05 + 0.3 * apart else 0), -2.35 * U))
        w.p.Transparency = 1 - 0.85 * ease((t - 0.8) / 0.4)
    end
    for _, l in self.lamps do l.p.Transparency = if t > l.on then 0 else 0.86 end
    self.cold.Brightness, self.head.Brightness, self.warm.Brightness = 0.5 + 1.7 * live, 0.5 + 0.8 * live, 1.8 - 0.7 * live
    workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    local p, l, fov
    -- The panel with the pilots' bars covers the lower half of the picture, so the lens points low and the people stand above it.
    if t < 1.65 then -- from the window, a slow push
        local k = t / 1.65
        p, l, fov = V(-1.1 + 0.5 * k, 4.2 + 0.3 * k, -7.4 + 1.1 * k), V(if self.two then 0 else -2.2, 2.75, 0), if self.two then 54 else 46
    else -- past the shoulders, out through the glass
        local k = (t - 1.65) / 1.25
        if self.two then
            p, l, fov = V(0.3 - 0.3 * k, 6.3, 7.4 - 0.9 * k), V(0, 3.2, -5), 56
        else
            p, l, fov = V(2.7 - 0.5 * k, 5.4, 3.5 + 0.3 * k), V(-2.1, 3.0, -4), 54
        end
    end
    return self.at * p, self.at * l, fov
end
function K:Destroy()
    self.root:Destroy()
end
return K
