--!strict
-- What happens to a city when machines fight in it. Decoration only: it follows the positions and the blows the server has confirmed and never sends or decides anything.
-- Cars, lamps and containers give way under feet and blows; houses go through INTACT, DAMAGED, HEAVY_DAMAGE, PARTIAL_COLLAPSE, COLLAPSED; traffic flees.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local L: any = {}
L.__index = L
L.STATES = { "INTACT", "DAMAGED", "HEAVY_DAMAGE", "PARTIAL_COLLAPSE", "COLLAPSED" }
local AT = { 1, 34, 64, 100 } -- damage at which the next state begins
-- how a kind of wall takes a blow, and the colour of its dust
L.WALLS = {
    Glass = { soft = 1.25, dust = Color3.fromRGB(150, 160, 166), bits = Color3.fromRGB(120, 140, 150) },
    Office = { soft = 1, dust = Color3.fromRGB(150, 146, 138), bits = Color3.fromRGB(120, 116, 110) },
    Stone = { soft = 0.7, dust = Color3.fromRGB(172, 160, 138), bits = Color3.fromRGB(146, 134, 112) },
    Brick = { soft = 0.95, dust = Color3.fromRGB(150, 112, 96), bits = Color3.fromRGB(112, 62, 48) },
    Flats = { soft = 1, dust = Color3.fromRGB(158, 152, 142), bits = Color3.fromRGB(134, 128, 118) },
} :: { [string]: any }

local function part(parent: Instance, size: Vector3, color: Color3, material: Enum.Material): Part
    local p = Instance.new("Part")
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
    p.Size, p.Color, p.Material = size, color, material
    p.CFrame = F(0, -120, 0)
    p.Parent = parent
    return p
end
local function dust(host: Instance): any
    local e = Instance.new("ParticleEmitter")
    e.Texture = "rbxasset://textures/particles/smoke_main.dds"
    e.Enabled, e.Rate = false, 14
    e.Lifetime = NumberRange.new(2.2, 4.4)
    e.Speed = NumberRange.new(5, 15)
    e.SpreadAngle = Vector2.new(80, 80)
    e.Drag, e.Acceleration = 2.2, V(0, 1.4, 0)
    e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-14, 14)
    e.LightEmission, e.LightInfluence = 0, 0.12 -- the lamps of the fight stand inside the cloud: lit in full it burns white and hides the blow
    e.Size = NumberSequence.new(5, 17)
    e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.5, 0.72), NumberSequenceKeypoint.new(1, 1) })
    e.Parent = host
    return e
end

-- city: { props = {…}, houses = { { id, kind, x, z, w, h, d, lower = {parts}, upper = {parts} } }, lanes = { { x0, z0, x1, z1, speed } }, cars = { prop } }
function L.new(parent: Instance, city: any): any
    local folder = Instance.new("Folder")
    folder.Name = "CityLife"
    folder.Parent = parent
    local self: any = setmetatable({ folder = folder, props = {}, houses = {}, lanes = city.lanes or {}, moving = {}, t = 0, clouds = {}, cloud = 0, bits = {}, bit = 0, less = false, heard = {}, last = {} }, L)
    for _, p in city.props or {} do self:prop(p) end
    for _, h in city.houses or {} do self:house(h) end
    for i, c in city.moving or {} do
        c.lane, c.along = (i - 1) % #self.lanes + 1, (i * 0.37) % 1
        table.insert(self.moving, c)
    end
    for i = 1, 14 do
        local p = part(folder, V(6, 1, 6), Color3.new(), Enum.Material.Concrete)
        p.Transparency = 1
        self.clouds[i] = { part = p, dust = dust(p) }
    end
    for i = 1, 42 do self.bits[i] = { part = part(folder, V(1, 1, 1), Color3.new(), Enum.Material.Concrete), live = false } end
    return self
end
function L:prop(p: any)
    p.state, p.v, p.spin, p.off = 0, V(), V(), CFrame.identity
    p.sizes = {}
    p.home, p.glows = p.cf, {}
    for i, e in p.parts do
        p.sizes[i] = e[1].Size
        p.glows[i] = e[1].Material == Enum.Material.Neon
    end
    table.insert(self.props, p)
end
function L:house(h: any)
    h.damage, h.state, h.since, h.lean, h.wounds, h.fall = 0, 0, -9, V(0, 0, 1), {}, 0
    h.base = {}
    for _, set in { h.lower, h.upper } do
        for _, p in set do h.base[p] = p.CFrame end
    end
    h.open, h.gone, h.marks = {} :: { [string]: any }, {} :: { any }, 0
    self.houses[h.id] = h
end
local SMALL, GREAT = NumberSequence.new(5, 17), NumberSequence.new(18, 46)
local THIN = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.5, 0.72), NumberSequenceKeypoint.new(1, 1) })
local THICK = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.45, 0.42), NumberSequenceKeypoint.new(1, 1) })
function L:puff(at: Vector3, color: Color3, many: number, wide: number, great: boolean?)
    self.cloud = self.cloud % #self.clouds + 1
    local c = self.clouds[self.cloud]
    c.part.Size = V(wide, 1, wide)
    c.part.CFrame = F(at)
    local hour = game:GetService("Lighting").ClockTime
    c.dust.Color = ColorSequence.new(if hour < 6.4 or hour > 17.6 then color:Lerp(Color3.new(), 0.55) else color) -- it hardly takes light from outside, so the night has to be in its colour
    c.dust.Size, c.dust.Transparency = if great then GREAT else SMALL, if great then THICK else THIN
    c.dust:Emit(if self.less then math.ceil(many * 0.4) else many)
end
function L:throw(at: Vector3, way: Vector3, color: Color3, many: number, size: number)
    for i = 1, if self.less then math.ceil(many / 2) else many do
        self.bit = self.bit % #self.bits + 1
        local b = self.bits[self.bit]
        local r = math.random
        b.part.Size = V(0.4 + r() * size, 0.3 + r() * size * 0.7, 0.4 + r() * size)
        b.part.Color = color
        b.at, b.v = at + V(r() - 0.5, r() - 0.5, r() - 0.5) * 3, way * (8 + r() * 14) + V((r() - 0.5) * 12, 4 + r() * 12, (r() - 0.5) * 12)
        b.spin, b.turn, b.live, b.t = V(r() - 0.5, r() - 0.5, r() - 0.5) * 9, CFrame.identity, true, 0
    end
end

-- power 0..2: what a blow of that strength does to everything within reach of a place on the ground
function L:hit(at: Vector3, way: Vector3, power: number, wide: number)
    local flat = V(way.X, 0, way.Z)
    flat = if flat.Magnitude > 0.05 then flat.Unit else V(0, 0, 1)
    for _, p in self.props do
        if p.state < 2 then
            local d = V(p.x - at.X, 0, p.z - at.Z)
            local m = d.Magnitude
            if m < wide + p.r then
                local k = power * (1 - m / (wide + p.r) * 0.6)
                local out = (if m > 0.3 then d.Unit else flat) * 0.6 + flat * 0.4
                self:shove(p, out, k)
            end
        end
    end
    for _, h in self.houses do
        if not h.served and math.abs(at.X - h.x) < h.w / 2 + 3 and math.abs(at.Z - h.z) < h.d / 2 + 3 then self:strike(h, at, flat, 26 * power) end
    end
end
function L:shove(p: any, way: Vector3, k: number)
    if p.kind == "Lamp" then
        if p.state == 0 then
            p.state, p.t, p.way = 1, 0, way
            for _, e in p.parts do
                local light = e[1]:FindFirstChildWhichIsA("SpotLight")
                if light then light.Enabled = false end
                if e[1].Material == Enum.Material.Neon then e[1].Material = Enum.Material.Glass end
            end
        end
        return
    end
    p.state, p.t = 1, 0
    local lift = if p.kind == "Container" then 5 else 9
    p.v = way * (10 + 16 * k) + V(0, lift * k + 2, 0)
    p.spin = V(way.Z, 0, -way.X) * (2 + 4 * k) + V(0, (p.x * 7 % 3) - 1.5, 0)
    p.pos = p.pos or V(p.x, 0, p.z)
    p.turn = p.turn or p.cf.Rotation
end
-- A foot of a machine: a car under it is flat afterwards.
function L:tread(x: number, z: number, r: number)
    for _, p in self.props do
        if p.state < 3 and p.kind ~= "Lamp" and (p.x - x) ^ 2 + (p.z - z) ^ 2 < (r + p.r * 0.6) ^ 2 then
            local was = p.state
            p.state = 3
            local tall = if p.kind == "Container" then 0.5 else 0.3
            for i, e in p.parts do
                local s = p.sizes[i]
                e[1].Size = V(s.X * 1.12, math.max(0.05, s.Y * tall), s.Z * 1.06)
                e[1].CFrame = p.cf * F(e[2].Position * V(1.05, tall, 1.02)) * e[2].Rotation * A(0.05 * ((i % 3) - 1), 0, 0.06 * ((i % 2) - 0.5))
                if e[1].Material == Enum.Material.Neon then e[1].Material = Enum.Material.Glass end
            end
            if was < 3 then
                self:puff(V(p.x, 0.6, p.z), Color3.fromRGB(96, 96, 98), 5, 2)
                self:throw(V(p.x, 0.8, p.z), V(0, 0.4, 0), Color3.fromRGB(70, 74, 78), 3, 0.35)
                table.insert(self.heard, { "HitMetal", V(p.x, 0.5, p.z), 0.45 })
            end
        elseif p.kind == "Lamp" and p.state == 0 and (p.x - x) ^ 2 + (p.z - z) ^ 2 < (r + p.r) ^ 2 then
            self:shove(p, (V(p.x - x, 0, p.z - z) + V(0.01, 0, 0)).Unit, 1)
        end
    end
end

-- A house is struck: a wound where it was hit, and the next state when enough has been taken.
function L:strike(h: any, at: Vector3, way: Vector3, amount: number)
    if h.state >= 4 or self.t - h.since < 0.35 then return end
    h.since = self.t
    local wall = L.WALLS[h.kind] or L.WALLS.Office
    h.damage += amount * wall.soft
    -- the point of the front that was hit
    local dx, dz = at.X - h.x, at.Z - h.z
    local px, pz = math.abs(dx) / (h.w / 2), math.abs(dz) / (h.d / 2)
    local n = if px > pz then V(math.sign(dx), 0, 0) else V(0, 0, math.sign(dz))
    if n.Magnitude < 0.5 then n = V(1, 0, 0) end
    local y = math.clamp(at.Y, 4, h.h * 0.8)
    local spot = V(h.x, y, h.z) + V(n.X * h.w / 2, 0, n.Z * h.d / 2) + (if n.X ~= 0 then V(0, 0, math.clamp(dz, -h.d / 2 + 4, h.d / 2 - 4)) else V(math.clamp(dx, -h.w / 2 + 4, h.w / 2 - 4), 0, 0))
    self:puff(spot + n * 2, wall.dust, 12, 6)
    self:throw(spot + n, n * 0.6 + V(0, 0.2, 0), wall.bits, 7, 1.3)
    table.insert(self.heard, { "HitMetal", spot, 0.8, 0.55 })
    if #h.wounds < 5 then self:wound(h, spot, n) end
    local to = 0
    for i, a in AT do
        if h.damage >= a then to = i end
    end
    if to > h.state then
        h.state = to
        h.lean = n -- it gives way where it was opened: towards the street the blow came from
        if to >= 3 then
            h.fall = 0
            for _, o in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) } do -- the break breathes out on every side
                self:puff(V(h.x + o.X * h.w * 0.52, if to == 3 then h.split else h.split * 0.5, h.z + o.Z * h.d * 0.52), wall.dust, 12, 18, true)
            end
            self:ruin(h, to)
            table.insert(self.heard, { "Step", spot, 1.2, 0.5 })
        end
    end
end
-- Broken storeys: a dark hollow, floors that stick out of it, bent steel, embers inside.
function L:wound(h: any, at: Vector3, n: Vector3)
    local cf = CFrame.lookAt(at, at + n)
    local set = if at.Y > h.split then h.upper else h.lower
    local w, tall = 5 + math.random() * 3, 4.8 + math.random() * 2.4
    local function add(size: Vector3, off: CFrame, col: Color3, m: Enum.Material)
        local p = part(self.folder, size, col, m)
        p.CFrame = cf * off
        table.insert(set, p)
        table.insert(h.wounds, p)
        h.base[p] = p.CFrame
    end
    for k = 1, 4 do add(V(w * (0.5 + math.random() * 0.6), tall * (0.4 + math.random() * 0.4), 0.3), F((math.random() - 0.5) * w * 0.6, (math.random() - 0.5) * tall * 0.6, -0.06 - k * 0.02) * A(0, 0, math.random() * 0.9 - 0.45), Color3.fromRGB(17, 15, 14), Enum.Material.Slate) end
    for k = -2, 2 do add(V(w * (0.45 + math.random() * 0.4), 0.18, 1.1 + math.random() * 1.3), F((math.random() - 0.5) * 2, k * 1.2, -0.5) * A(-0.12 - math.random() * 0.22, 0, (math.random() - 0.5) * 0.16), Color3.fromRGB(108, 104, 98), Enum.Material.Concrete) end
    for _ = 1, 4 do add(V(0.1, 0.1, 2 + math.random() * 1.6), F((math.random() - 0.5) * w, (math.random() - 0.5) * tall, -1) * A(math.random() - 0.5, math.random() - 0.5, 0), Color3.fromRGB(86, 58, 40), Enum.Material.CorrodedMetal) end
    for _ = 1, 2 do add(V(0.8 + math.random(), 0.16, 0.2), F((math.random() - 0.5) * w * 0.6, -tall * 0.25 - math.random(), -0.32), Color3.fromRGB(190, 74, 20), Enum.Material.Neon) end
end

-- ---- houses the server keeps (shared/Blocks) -------------------------------------------------------------------------------------------------------------
-- Nothing this client sees changes them: what cracks, opens and falls is the server's word, the same for everybody.
local SIDE = { N = V(0, 0, -1), S = V(0, 0, 1), W = V(-1, 0, 0), E = V(1, 0, 0) } :: { [string]: Vector3 }
-- states: Blocks.read. known: which houses are the server's. quiet: this is how the city is, not what just happens.
function L:serve(states: any, known: any, quiet: boolean)
    for id, h in self.houses do
        if not known[id] then continue end
        h.served = true
        local s = states[id]
        local to = if s then s.state else 0
        local fewer = to < h.state
        for name in h.open do fewer = fewer or not (s and s.bays[name] and s.bays[name].deep) end
        if fewer then self:mend(h) end -- a replay, or the next match
        if s and to < 4 then
            for name, bay in s.bays do
                local n = SIDE[string.sub(name, 1, 1)]
                if n and bay.deep then self:open(h, name, n, bay.c, bay.half, bay.deep) end
            end
        end
        if to > h.state then
            h.state = to
            if to >= 3 then
                h.fall = 0
                if not quiet then
                    for _, o in SIDE do self:puff(V(h.x + o.X * h.w * 0.52, if to == 3 then h.split else h.split * 0.5, h.z + o.Z * h.d * 0.52), (L.WALLS[h.kind] or L.WALLS.Office).dust, 12, 18, true) end
                    table.insert(self.heard, { "Step", V(h.x, 8, h.z), 1.2, 0.5 })
                end
                self:ruin(h, to)
                if quiet then h.shown, h.fall = to, 0.985 end
            end
        end
    end
end
-- A body met the wall of a house at this place: what everybody sees of it. work: 1 = a full throw of a Razorback.
function L:met(id: string, at: Vector3, n: Vector3, work: number)
    local h = self.houses[id]
    if not h then return end
    local wall, k = L.WALLS[h.kind] or L.WALLS.Office, math.clamp(work, 0.2, 1.8)
    h.lean = n
    self:puff(at + n * 2, wall.dust, math.floor(8 + 14 * k), 6 + 7 * k, k > 0.6)
    self:throw(at + n, n * 0.9 + V(0, 0.25, 0), wall.bits, math.floor(5 + 13 * k), 1.1 + 0.8 * k)
    table.insert(self.heard, { "HitMetal", at, 0.7 + 0.3 * k, 0.5 })
    for _, o in h.open do
        if math.abs((at - o.at):Dot(o.along)) < o.half + 3 and math.abs((at - o.at):Dot(o.n)) < 6 then return end
    end
    if k > 0.24 and h.marks < 4 then
        h.marks += 1
        self:wound(h, V(at.X, math.min(at.Y, h.split - 4), at.Z), n)
    end
end
-- A bay that gave way: a hole through storeys as wide as the body that made it. Whatever stands in that room is cut round it: walls, ledges, shops.
function L:open(h: any, name: string, n: Vector3, c: number, half: number, deep: number)
    local was = h.open[name]
    if was and was.half >= half - 0.05 and was.deep >= deep - 0.05 then return end
    if was then
        for _, p in was.parts do self:drop(h, p) end
    end
    local along = V(math.abs(n.Z), 0, math.abs(n.X))
    local high = math.min(h.split - 2.5, half * 2.5)
    local at = V(h.x, 0, h.z) + V(n.X * h.w / 2, 0, n.Z * h.d / 2) + along * c -- the foot of the hole, in the plane of the front
    local a, b = at - along * half + n * 3, at + along * half - n * deep + V(0, high, 0)
    local lo, hi = a:Min(b), a:Max(b)
    for i = #h.lower, 1, -1 do
        local p = h.lower[i]
        local cf = h.base[p]
        if p.Parent == nil or not cf then continue end
        local s, o = p.Size / 2, cf.Position
        local low, top = o - s, o + s
        if math.max(p.Size.X, p.Size.Z) > 12 and cf.XVector.X > 0.999 then
            if low.X > hi.X - 0.05 or low.Y > hi.Y - 0.05 or low.Z > hi.Z - 0.05 or top.X < lo.X + 0.05 or top.Y < lo.Y + 0.05 or top.Z < lo.Z + 0.05 then continue end
            local front = p:FindFirstChildOfClass("Texture") ~= nil
            local function piece(from: Vector3, to: Vector3)
                local size = to - from
                if math.min(size.X, size.Y, size.Z) < 0.15 then return end
                local q = self:add(h, size, F((from + to) / 2), p.Color, p.Material)
                q.CastShadow = p.CastShadow
                if front and h.dress then h.dress(q) end
            end
            -- what is left of a box without a box: along the front, above, below, behind
            local x0, x1, z0, z1 = math.max(low.X, lo.X), math.min(top.X, hi.X), math.max(low.Z, lo.Z), math.min(top.Z, hi.Z)
            piece(low, V(x0, top.Y, top.Z))
            piece(V(x1, low.Y, low.Z), top)
            piece(V(x0, low.Y, low.Z), V(x1, top.Y, z0))
            piece(V(x0, low.Y, z1), V(x1, top.Y, top.Z))
            piece(V(x0, math.max(low.Y, hi.Y), z0), V(x1, top.Y, z1))
            piece(V(x0, low.Y, z0), V(x1, math.min(top.Y, lo.Y), z1))
            self:drop(h, p)
        elseif o.X > lo.X - 0.5 and o.X < hi.X + 0.5 and o.Y > lo.Y - 0.5 and o.Y < hi.Y + 1 and o.Z > lo.Z - 0.5 and o.Z < hi.Z + 0.5 then
            self:drop(h, p)
        end
    end
    -- inside: dark walls, torn floors, bent steel, and the heap that came down
    local wall, r = L.WALLS[h.kind] or L.WALLS.Office, Random.new(math.floor(h.x * 7 + h.z * 3 + c) % 997)
    local parts = {}
    local frame = CFrame.lookAt(at, at + n) -- looks out into the street
    local dark, grey = Color3.fromRGB(38, 36, 34), Color3.fromRGB(104, 100, 94)
    local function put(size: Vector3, cf: CFrame, color: Color3, m: Enum.Material)
        table.insert(parts, self:add(h, size, frame * cf, color, m))
    end
    put(V(half * 2, high, 0.3), F(0, high / 2, deep - 0.2), dark, Enum.Material.Concrete)
    for _, s in { -1, 1 } do put(V(0.3, high, deep), F(s * (half - 0.15), high / 2, deep / 2), dark, Enum.Material.Concrete) end
    put(V(half * 2, 0.3, deep), F(0, high - 0.15, deep / 2), dark, Enum.Material.Concrete)
    for y = 4.6, high - 2, 4.8 do
        local back = r:NextNumber(2, 4.6)
        put(V(half * 2 - 0.6, 0.55, back), F(0, y, deep - back / 2), grey, Enum.Material.Concrete)
        for _, s in { -1, 1 } do
            local w, l = r:NextNumber(1, 3), deep * r:NextNumber(0.6, 0.95)
            put(V(w, 0.55, l), F(s * (half - w / 2), y - r:NextNumber(0, 0.3), l / 2 + 0.3) * A(0, 0, s * r:NextNumber(0, 0.16)), grey, Enum.Material.Concrete)
            put(V(0.14, 0.14, r:NextNumber(2, 4)), F(s * (half - w - 0.6), y, r:NextNumber(1, deep * 0.6)) * A(r:NextNumber(-0.5, 0.5), r:NextNumber(-0.8, 0.8), 0), Color3.fromRGB(86, 58, 40), Enum.Material.CorrodedMetal)
        end
        if r:NextNumber() < 0.6 then put(V(r:NextNumber(1.4, 3), 0.5, 0.12), F(r:NextNumber(-0.6, 0.6) * half, y + 3.6, deep - 0.42), Color3.fromRGB(190, 150, 96), Enum.Material.Neon) end
    end
    for i = 1, 16 do -- the edge is torn, not cut
        local up = i > 10
        local size = V(r:NextNumber(0.7, 2.2), r:NextNumber(1, 3.4), r:NextNumber(0.8, 1.8))
        local s = if i % 2 == 0 then 1 else -1
        put(size, (if up then F(r:NextNumber(-0.95, 0.95) * half, high - size.Y * 0.35, 0.5) else F(s * (half - size.X * 0.3), r:NextNumber(1, high), 0.5)) * A(0, 0, r:NextNumber(-0.5, 0.5)), wall.bits, Enum.Material.Concrete)
    end
    for i = 1, 13 do
        local out = r:NextNumber(-0.7, 1)
        local big = r:NextNumber(0.5, 1) * (1.1 - math.abs(out) * 0.4)
        local size = if i % 3 == 0 then V(6 * big, 0.5, 4.4 * big) else V(3.4 * big, 2.4 * big, 3 * big)
        put(size, F(r:NextNumber(-0.9, 0.9) * half, size.Y * 0.3, if out > 0 then out * deep * 0.9 else out * 12) * A(r:NextNumber(-0.5, 0.5), r:NextNumber(0, 3), r:NextNumber(-0.5, 0.5)), if i % 4 == 0 then dark elseif i % 2 == 0 then grey else wall.bits, Enum.Material.Concrete)
    end
    h.open[name] = { at = at, along = along, n = n, half = half, deep = deep, parts = parts }
end
-- One more piece of a house, until it is mended. drop: one away, for good if it is such a piece.
function L:add(h: any, size: Vector3, cf: CFrame, color: Color3, m: Enum.Material): Part
    local p = part(self.folder, size, color, m)
    p.CFrame = cf
    h.base[p] = cf
    table.insert(h.lower, p)
    table.insert(h.wounds, p)
    return p
end
function L:drop(h: any, p: any)
    local i = table.find(h.wounds, p)
    if not i then
        table.insert(h.gone, { p, p.Parent })
        p.Parent = nil
        return
    end
    table.remove(h.wounds, i)
    h.base[p] = nil
    local j = table.find(h.lower, p)
    if j then table.remove(h.lower, j) end
    p:Destroy()
end

-- For tests by hand: the house nearest to a place takes a blow on the side that faces it.
function L:nearest(x: number, z: number, amount: number)
    local best, far = nil, 1e9
    for _, h in self.houses do
        local d = math.max(0, math.abs(x - h.x) - h.w / 2) + math.max(0, math.abs(z - h.z) - h.d / 2)
        if h.state < 4 and d < far then best, far = h, d end
    end
    if best then
        local px, pz = math.clamp(x, best.x - best.w / 2, best.x + best.w / 2), math.clamp(z, best.z - best.d / 2, best.z + best.d / 2)
        best.since = -9
        self:strike(best, V(px, 6 + math.random() * 16, pz), V(best.x - x, 0, best.z - z).Unit, amount)
    end
end

-- What stays behind: a torn edge where the storeys broke off, floors that hang, and the heap in the street.
function L:ruin(h: any, state: number)
    local wall = L.WALLS[h.kind] or L.WALLS.Office
    local r = Random.new(math.floor(h.x * 7 + h.z * 3) % 1000 + state)
    h.ruins = h.ruins or {}
    local function add(size: Vector3, cf: CFrame, color: Color3, m: Enum.Material, own: boolean?)
        local p = part(self.folder, size, color, m)
        p.CastShadow = size.X * size.Z > 30
        table.insert(h.ruins, { p, cf, state })
        if own then
            h.base[p] = cf
            table.insert(h.lower, p)
        end
    end
    local grey, dark = Color3.fromRGB(104, 100, 94), Color3.fromRGB(44, 41, 38)
    if state == 3 then
        for _, s in { { h.w, h.d / 2, 0 }, { h.w, -h.d / 2, 0 }, { h.d, h.w / 2, 1 }, { h.d, -h.w / 2, 1 } } do
            local at = -s[1] / 2
            while at < s[1] / 2 - 1 do
                local w = math.min(r:NextNumber(2.4, 7), s[1] / 2 - at)
                local tall = r:NextNumber(0.6, 7) * (if r:NextNumber() < 0.3 then 1.5 else 1)
                local mid = at + w / 2
                local pos = if s[3] == 0 then V(h.x + mid, h.split + tall / 2 - 0.4, h.z + s[2]) else V(h.x + s[2], h.split + tall / 2 - 0.4, h.z + mid)
                add(if s[3] == 0 then V(w, tall, 0.9) else V(0.9, tall, w), F(pos) * A((r:NextNumber() - 0.5) * 0.14, 0, (r:NextNumber() - 0.5) * 0.14), wall.bits, Enum.Material.Concrete, true)
                at += w * r:NextNumber(0.9, 1.25)
            end
        end
        for _ = 1, 9 do
            add(V(r:NextNumber(8, h.w * 0.6), 0.5, r:NextNumber(8, h.d * 0.6)), F(h.x + (r:NextNumber() - 0.5) * h.w * 0.5, h.split + r:NextNumber(-0.2, 2.4), h.z + (r:NextNumber() - 0.5) * h.d * 0.5) * A((r:NextNumber() - 0.5) * 0.7, r:NextNumber(), (r:NextNumber() - 0.5) * 0.7), grey, Enum.Material.Concrete, true)
        end
        for _ = 1, 10 do
            add(V(0.28, r:NextNumber(4, 9), 0.28), F(h.x + (r:NextNumber() - 0.5) * h.w * 0.9, h.split + 2, h.z + (r:NextNumber() - 0.5) * h.d * 0.9) * A((r:NextNumber() - 0.5) * 1.1, 0, (r:NextNumber() - 0.5) * 1.1), Color3.fromRGB(86, 58, 42), Enum.Material.CorrodedMetal, true)
        end
        for _ = 1, 5 do add(V(r:NextNumber(3, 7), 0.4, r:NextNumber(1, 3)), F(h.x + (r:NextNumber() - 0.5) * h.w * 0.7, h.split + 0.1, h.z + (r:NextNumber() - 0.5) * h.d * 0.7), Color3.fromRGB(176, 66, 18), Enum.Material.Neon, true) end
    end
    for i = 1, if state == 3 then 26 else 34 do
        local along, out = r:NextNumber(-0.5, 0.5), r:NextNumber() ^ 1.4
        local x, z
        if state == 3 then -- on the side it fell to
            local side = V(-h.lean.Z, 0, h.lean.X)
            local reach = (if math.abs(h.lean.X) > math.abs(h.lean.Z) then h.w else h.d) / 2 - 2 + out * 20
            x, z = h.x + h.lean.X * reach + side.X * along * h.d, h.z + h.lean.Z * reach + side.Z * along * h.w
        else
            x, z = h.x + along * h.w * 1.25, h.z + r:NextNumber(-0.62, 0.62) * h.d
        end
        local big = (if state == 3 then 1 - out * 0.7 else 0.9) * r:NextNumber(0.5, 1)
        local slab = i % 3 == 0
        local size = if slab then V(9 * big + 1, 0.6, 7 * big + 1) else V(6 * big + 0.8, 4.4 * big + 0.6, 5.4 * big + 0.8)
        add(size, F(x, size.Y * 0.28 + (1 - out) * (if state == 3 then 3 else 5) * r:NextNumber(), z) * A(r:NextNumber(-0.7, 0.7), r:NextNumber(0, 3), r:NextNumber(-0.7, 0.7)), if i % 4 == 0 then dark elseif slab then grey else wall.bits, if i % 4 == 0 then Enum.Material.Slate else Enum.Material.Concrete)
    end
end

local function rest(set: { any }, base: any, move: CFrame)
    for _, p in set do
        local b = base[p]
        if b then p.CFrame = move * b end
    end
end
function L:houseStep(h: any, dt: number)
    if h.state < 3 or h.fall >= 1 and h.shown == h.state then return end
    if h.shown ~= h.state then
        h.shown, h.fall = h.state, 0
    end
    h.fall = math.min(1, h.fall + dt / (if h.state == 3 then 5.2 else 5.8))
    local k = h.fall ^ 2.3 -- it hangs, then it goes
    local side = V(-h.lean.Z, 0, h.lean.X) * -1
    if h.state == 3 then
        -- the upper storeys break off, tip the way of the blow and go down through the front
        local pivot = V(h.x, h.split, h.z) + h.lean * math.min(h.w, h.d) * 0.4
        rest(h.upper, h.base, F(pivot + h.lean * k * 9 - V(0, k * (h.split + (h.h - h.split) * 0.72), 0)) * CFrame.fromAxisAngle(side, -(k * 0.75 + math.min(0.12, h.fall * 0.4))) * F(-pivot))
    else
        local pivot = V(h.x, 0, h.z)
        local move = F(pivot + h.lean * k * 3 - V(0, k * (h.split * 0.94), 0)) * CFrame.fromAxisAngle(side, -k * 0.16) * F(-pivot)
        rest(h.lower, h.base, move)
        if h.fall >= 1 or h.goneUpper then
            h.goneUpper = true
        else
            rest(h.upper, h.base, F(0, -k * h.h, 0))
        end
    end
    for _, u in h.ruins or {} do -- the heap grows while the dust covers it
        if h.base[u[1]] then
            if h.state == 3 and h.fall > 0.07 then u[1].CFrame = u[2] end
        elseif u[3] == h.state then u[1].CFrame = F(0, -7 * (1 - math.clamp((h.fall - 0.45) * 2.2, 0, 1)), 0) * u[2] end
    end
    if h.fall > 0.2 and h.fall < 0.98 and math.random() < dt * 8 then
        local w = L.WALLS[h.kind] or L.WALLS.Office
        self:puff(V(h.x + (math.random() - 0.5) * h.w, 3, h.z + (math.random() - 0.5) * h.d) + h.lean * h.w * 0.6, w.dust, 9, 26, true)
    end
    if math.random() < dt * 7 then
        local w = L.WALLS[h.kind] or L.WALLS.Office
        self:puff(V(h.x + (math.random() - 0.5) * h.w, 2 + math.random() * h.split * (1 - k), h.z + (math.random() - 0.5) * h.d) + h.lean * 6, w.dust, 9, 14)
        self:throw(V(h.x, h.split * (1 - k) + 2, h.z) + h.lean * h.w * 0.5, h.lean, w.bits, 3, 1.8)
    end
end

-- bodies: { { id, x, z, r, feet = { {x, z, down} }? } } as they stand in the picture now
function L:step(dt: number, bodies: { any })
    self.t += dt
    for _, b in bodies do
        local was = self.last[b.id]
        local vx, vz = 0, 0
        if was and dt > 0 then vx, vz = (b.x - was.x) / dt, (b.z - was.z) / dt end
        local speed = math.sqrt(vx * vx + vz * vz)
        self.last[b.id] = { x = b.x, z = b.z }
        if speed < 220 then
            if b.feet then
                for _, f in b.feet do
                    if f[3] then self:tread(f[1], f[2], b.foot or 2.6) end
                end
            elseif speed > 1 then
                self:tread(b.x, b.z, b.foot or 3)
            end
            if speed > 5 then
                for _, h in self.houses do
                    if h.state < 4 and not h.served and math.abs(b.x - h.x) < h.w / 2 + b.r and math.abs(b.z - h.z) < h.d / 2 + b.r then
                        self:strike(h, V(b.x, 10, b.z), V(vx, 0, vz).Unit, if speed > 26 then 44 else 13)
                    end
                end
            end
        end
    end
    for _, p in self.props do
        if p.state == 1 then
            if p.kind == "Lamp" then
                p.t = math.min(1, p.t + dt * 1.3)
                local axis = V(p.way.Z, 0, -p.way.X)
                local a = p.t ^ 2.2 * 1.5
                local root = p.cf.Position
                for _, e in p.parts do e[1].CFrame = CFrame.fromAxisAngle(axis, a) * (p.cf * e[2] - root) + root end
                if p.t >= 1 then p.state = 2 end
            else
                p.t += dt
                p.v -= V(0, 32 * dt, 0)
                p.pos += p.v * dt
                p.turn = A(p.spin.X * dt, p.spin.Y * dt, p.spin.Z * dt) * p.turn
                local floor = if p.kind == "Container" then 0.2 else 0.15
                if p.pos.Y < floor then
                    p.pos = V(p.pos.X, floor, p.pos.Z)
                    p.v = V(p.v.X * 0.55, -p.v.Y * 0.28, p.v.Z * 0.55)
                    p.spin *= 0.5
                    if p.v.Magnitude < 2 or p.t > 4 then p.state, p.v = 2, V() end
                end
                p.cf, p.x, p.z = F(p.pos) * p.turn, p.pos.X, p.pos.Z
                for _, e in p.parts do e[1].CFrame = p.cf * e[2] end
            end
        end
    end
    for _, h in self.houses do self:houseStep(h, dt) end
    for _, b in self.bits do
        if b.live then
            b.t += dt
            b.v -= V(0, 34 * dt, 0)
            b.at += b.v * dt
            b.turn = A(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt) * b.turn
            if b.at.Y < 0.2 then
                b.at = V(b.at.X, 0.2, b.at.Z)
                b.v = V(b.v.X * 0.4, -b.v.Y * 0.25, b.v.Z * 0.4)
                b.spin *= 0.4
            end
            b.part.CFrame = F(b.at) * b.turn
            if b.t > 9 then
                b.live = false
                b.part.CFrame = F(0, -120, 0)
            end
        end
    end
    -- traffic: everyone drives out of the city, and nobody drives through a machine
    for _, c in self.moving do
        local l = self.lanes[c.lane]
        local dx, dz = l[3] - l[1], l[4] - l[2]
        local long = math.sqrt(dx * dx + dz * dz)
        local x, z = l[1] + dx * c.along, l[2] + dz * c.along
        local slow = 1
        for _, b in bodies do
            local ahead = ((b.x - x) * dx + (b.z - z) * dz) / long
            if ahead > -3 and ahead < 22 and (b.x - x) ^ 2 + (b.z - z) ^ 2 < 22 ^ 2 then slow = 0 end
        end
        c.pace = (c.pace or 1) + (slow - (c.pace or 1)) * math.min(1, dt * 2)
        c.along += l[5] * c.pace * dt / long
        if c.along > 1 then c.along -= 1 end
        local cf = CFrame.lookAt(V(x, l[6] or 0, z), V(l[3], l[6] or 0, l[4]))
        for _, e in c.parts do e[1].CFrame = cf * e[2] end
    end
end
-- A new fight finds the city whole again.
function L:reset()
    table.clear(self.last)
    for _, p in self.props do
        if p.state > 0 then
            p.state, p.pos, p.turn = 0, nil, nil
            p.cf = p.home or p.cf
            p.x, p.z = p.cf.X, p.cf.Z
            for i, e in p.parts do
                e[1].Size, e[1].CFrame = p.sizes[i], p.cf * e[2]
                if p.glows and p.glows[i] then e[1].Material = Enum.Material.Neon end
                local light = e[1]:FindFirstChildWhichIsA("SpotLight")
                if light then light.Enabled = true end
            end
        end
    end
    for _, h in self.houses do self:mend(h) end
    for _, b in self.bits do
        b.live = false
        b.part.CFrame = F(0, -120, 0)
    end
end
function L:mend(h: any)
    for _, p in h.wounds do
        h.base[p] = nil
        for _, set in { h.lower, h.upper } do
            local i = table.find(set, p)
            if i then table.remove(set, i) end
        end
        p:Destroy()
    end
    for _, u in h.ruins or {} do
        h.base[u[1]] = nil
        local i = table.find(h.lower, u[1])
        if i then table.remove(h.lower, i) end
        u[1]:Destroy()
    end
    h.ruins = nil
    table.clear(h.wounds)
    for _, g in h.gone do g[1].Parent = g[2] end
    table.clear(h.gone)
    table.clear(h.open)
    h.damage, h.state, h.fall, h.shown, h.goneUpper, h.since, h.marks = 0, 0, 0, nil, nil, -9, 0
    rest(h.lower, h.base, CFrame.identity)
    rest(h.upper, h.base, CFrame.identity)
end
function L:Destroy()
    self.folder:Destroy()
    table.clear(self.props)
    table.clear(self.houses)
    table.clear(self.moving)
end
return L
