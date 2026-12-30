--!strict
-- What carries a pilot's boots over the pit: for each foot a hub with a cup for the heel and a shoe for the toes, a fork and a track link that fold under it,
-- a piston that slides, a connecting rod with its slide, soft lines. The boot leads, the linkage is solved exactly round the pins the model was built with
-- (tools/footrig060.py), so nothing slips and nothing stretches. Where the engine has no room for the mesh the same bones move a figure of parts.
local Data = require(script.Parent.FootRigMesh) :: any
local turn, Knit = require(script.Parent.MeshTurn) :: any, require(script.Parent.MeshKnit) :: any
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local R = {}
R.__index = R
R.data = Data
R.home = { R = 0.072, L = -0.078 } :: { [string]: number } -- how far back each foot stands: PilotMoves, awake
local SIDE = V(-2 * Data.rest.Hub.X, 0, 0) -- both feet have the same mesh: from the right place to the left one
local function upright(at: Vector3, way: Vector3): CFrame -- +Y along the way, X stays as level as it can
    local y = way.Unit
    local x = V(1, 0, 0) - y * y.X
    x = x.Unit
    return CFrame.fromMatrix(at, x, y, x:Cross(y))
end
-- foot, toe: joints of the pilot, seen from the seat. lock: 0 the clips stand open, 1 they hold the boot. Fills out with bone -> CFrame seen from the seat.
-- Returns how far the two links are from their limits: 1 in the middle, 0 stretched or folded flat.
function R.solve(n: string, foot: CFrame, toe: CFrame, lock: number, out: { [string]: CFrame }): number
    local back = V(0, 0, R.home[n]) + (if n == "L" then SIDE else V(0, 0, 0))
    local hub = foot
    local pin = Data.pin + back
    local d = hub * Data.hub - pin
    local frame = F(pin) * A(0, 0, math.atan2(-d.X, d.Y)) -- the pedestal leans to the side, so both links stay in one plane
    local to = frame:PointToObjectSpace(hub * Data.hub)
    local l1, l2 = Data.track, Data.fork
    local far = math.clamp(math.sqrt(to.Y ^ 2 + to.Z ^ 2), math.abs(l1 - l2) + 0.02, l1 + l2 - 0.002)
    local aim = math.atan2(to.Z, to.Y)
    local fold = math.acos(math.clamp((l1 * l1 + far * far - l2 * l2) / (2 * l1 * far), -1, 1))
    local a1 = aim - fold -- the knee stands out to the front
    out.Base = F(back)
    out.Track = frame * A(a1, 0, 0)
    local knee = out.Track * V(0, l1, 0)
    local rest = frame:VectorToObjectSpace(hub * Data.hub - knee)
    out.Fork = F(knee) * frame.Rotation * A(math.atan2(rest.Z, rest.Y), 0, 0)
    out.Hub = hub
    out.Toe = toe
    out.HeelClip = hub * F(Data.heelPin) * A(1.1 * (1 - lock), 0, 0)
    out.ToeClip = out.Toe * F(Data.toePin) * A(-1.1 * (1 - lock), 0, 0)
    local take, stand = hub * Data.take, Data.foot + back
    out.Barrel = upright(stand, take - stand)
    out.Rod = out.Barrel.Rotation + take
    local crank = out.Track * V(0, -Data.crank, 0)
    local drop = Data.slot - crank.Y
    local slide = V(pin.X, Data.slot, crank.Z - math.sqrt(math.max(0, Data.con ^ 2 - drop ^ 2)))
    out.Slide = F(slide)
    out.Con = upright(crank, slide - crank)
    return math.clamp(math.min(far - math.abs(l1 - l2), l1 + l2 - far) / 0.1, 0, 1)
end

-- ---- the mesh, one for each foot, and one for the pit -----------------------------------------------------------------------------------------------
-- colour, metal, rough
local PAINT = { { 34, 36, 41, 0.6, 0.45 }, { 128, 124, 114, 0.7, 0.4 }, { 126, 126, 120, 0.15, 0.5 }, { 14, 14, 16, 0, 0.75 }, { 176, 178, 182, 1, 0.2 }, { 150, 104, 20, 0, 0.55 }, { 118, 84, 38, 0.9, 0.35 }, { 58, 62, 68, 0.7, 0.42 }, { 20, 21, 24, 0.4, 0.65 }, { 28, 32, 38, 0.4, 0.6 }, { 92, 52, 24, 0.2, 0.6 } }
local store: { [string]: any } = {}
local begun = false
R.ready, R.failed = false, nil :: string?
local function skin(): any
    local Assets = game:GetService("AssetService") :: any
    local maps: any = {}
    for slot, of in { ColorMap = 0, MetalnessMap = 4, RoughnessMap = 5 } do
        local pixels = buffer.create(16 * 4 * 4)
        for i = 0, 15 do
            local c = PAINT[math.min(i + 1, #PAINT)]
            for y = 0, 3 do
                local shade = 0.84 + 0.1 * y -- no two castings are quite alike
                for k = 0, 2 do
                    buffer.writeu8(pixels, (y * 16 + i) * 4 + k, math.clamp(math.round(if of == 0 then c[k + 1] * shade else c[of] * 255), 0, 255))
                end
                buffer.writeu8(pixels, (y * 16 + i) * 4 + 3, 255)
            end
        end
        local image = Assets:CreateEditableImage({ Size = Vector2.new(16, 4) })
        if not image then error("no room for a picture") end
        image:WritePixelsBuffer(Vector2.zero, Vector2.new(16, 4), pixels)
        maps[slot] = (Content :: any).fromObject(image)
    end
    return Assets:CreateSurfaceAppearanceAsync(maps)
end
-- Two small meshes, made once in a session and kept. The bay asks first, before the large ones take the room; whoever builds a cockpit asks again if there was none.
function R.prepare()
    if begun or R.ready then return end
    begun = true
    if not pcall(function() return (game:GetService("AssetService") :: any).CreateEditableMesh end) then -- a test without an engine
        R.failed = "no engine"
        return
    end
    task.spawn(function()
        for try = 1, 6 do
            local ok, why = pcall(function()
                store.skin = store.skin or skin()
                for _, n in { "Pit", "Rig" } do
                    store[n] = store[n] or turn(function()
                        return if n == "Pit" then Knit(Data.Pit, { "Base" }, { Base = V(0, 0, 0) }, 1, 4) else Knit(Data.Rig, Data.order, Data.rest, 1, 2)
                    end)
                    task.wait()
                end
            end)
            R.ready, R.failed = ok, if ok then nil else tostring(why)
            if ok then break end
            if try == 1 then warn(`TITAN foot rigs: {why}`) end
            task.wait(3)
        end
        begun = false
    end)
end
local function copy(n: string, unit: number, parent: Instance): any
    local from = store[n]
    local part = from.part:Clone()
    store.skin:Clone().Parent = part
    part.Name = "Foot" .. n
    local bones = {}
    if unit ~= 1 then
        part.Size *= unit
        for _, b in part:GetChildren() do
            if b:IsA("Bone") then b.CFrame = F(b.CFrame.Position * unit) end
        end
    end
    for _, name in if n == "Pit" then {} else Data.order do table.insert(bones, { part:FindFirstChild(name), name, F(-Data.rest[name] * unit) }) end
    part.Parent = parent
    return { part = part, bones = bones, middle = F(from.middle * unit) }
end

-- the figure of parts: bone, size, middle seen from the pin, colour
local DARK, PALE, CHROME, BRASS = C3(48, 51, 58), C3(176, 176, 170), C3(200, 204, 208), C3(150, 112, 56)
local BITS = {
    { "Hub", V(0.09, 0.02, 0.10), V(0.006, -0.11, 0.02), PALE }, { "Hub", V(0.10, 0.10, 0.10), Data.hub, DARK },
    { "Toe", V(0.10, 0.018, 0.11), V(0, -0.046, -0.033), PALE }, { "HeelClip", V(0.11, 0.02, 0.02), V(0, 0.11, -0.012), BRASS }, { "ToeClip", V(0.12, 0.02, 0.02), V(0, 0.098, 0.072), BRASS },
    { "Track", V(0.06, Data.track + 0.1, 0.12), V(0, Data.track / 2, 0), PALE }, { "Fork", V(0.02, Data.fork + 0.08, 0.09), V(-0.066, Data.fork / 2, 0), DARK }, { "Fork", V(0.02, Data.fork + 0.08, 0.09), V(0.066, Data.fork / 2, 0), DARK },
    { "Barrel", V(0.06, Data.barrel, 0.06), V(0, Data.barrel / 2, 0), DARK }, { "Rod", V(0.032, Data.rod, 0.032), V(0, -Data.rod / 2, 0), CHROME },
} :: { any }
local GLOW = { load = C3(255, 70, 40), lock = C3(80, 240, 150) } :: { [string]: Color3 }

-- part: the maker of parts of the room (size in metres, no place yet)
function R.new(parent: Instance, n: string, unit: number, part: (...any) -> any): any
    R.prepare()
    local self: any = setmetatable({ n = n, unit = unit, parent = parent, make = part, pose = {}, lit = {}, load = 0.5 }, R)
    for i, l in Data.lit do self.lit[i] = { p = part(l[3], nil, GLOW[l[4]], M.Neon), bone = l[1], off = F(l[2]), kind = l[4] } end
    return self
end
-- foot, toe, lock as in solve; load: the share of the weight on this foot; put: as in CockpitSet.
function R:step(foot: CFrame, toe: CFrame, lock: number, load: number, put: (any, CFrame) -> ())
    local pose = self.pose
    self.free = R.solve(self.n, foot, toe, lock, pose)
    self.load = load
    if R.ready and not self.body then
        self.body = copy("Rig", self.unit, self.parent)
        for _, b in self.bits or {} do b[1]:Destroy() end
        self.bits = nil
    end
    if self.body then
        put(self.body.part, F(self.body.middle.Position / self.unit))
        for _, b in self.body.bones do
            local cf = pose[b[2]]
            b[1].Transform = b[3] * (F(cf.Position * self.unit) * cf.Rotation)
        end
    else
        if not self.bits then
            self.bits = {}
            for i, b in BITS do self.bits[i] = { self.make(b[2], nil, b[4], M.SmoothPlastic), b[1], F(b[3]) } end
        end
        for _, b in self.bits do put(b[1], pose[b[2]] * b[3]) end
    end
    local on = 0
    for _, l in self.lit do
        put(l.p, pose[l.bone] * l.off)
        if l.kind == "load" then
            on += 1
            l.p.Transparency = if load * 3 >= on - 0.5 then 0 else 0.8
        elseif l.kind == "lock" then
            l.p.Color = if lock > 0.98 then GLOW.lock else GLOW.load
        end
    end
end
function R:Destroy()
    if self.body then self.body.part:Destroy() end
    for _, b in self.bits or {} do b[1]:Destroy() end
end

-- The pit below both seats. at: in metres, as everything in the room. still: the list of what goes where the room goes (CockpitSet).
function R.pit(parent: Instance, unit: number, part: (...any) -> any): any
    R.prepare()
    for _, g in Data.glow do
        local kind, d = g[4], g[3]
        local size = if kind == "heat" then V(g[2].X, g[2].Z, g[2].Y) else g[2]
        part(size, CFrame.lookAlong(g[1], d, if kind == "heat" then V(0, 0, 1) else V(0, 1, 0)), if kind == "window" then C3(255, 214, 140) elseif kind == "strip" then C3(190, 220, 255) else C3(255, 96, 24), M.Neon, nil, if kind == "heat" then 0.25 else 0.05)
    end
    return setmetatable({ parent = parent, unit = unit }, R)
end
-- Until the mesh is there: nothing, the room is dark below. Returns the part once, when it comes.
function R:dig(): (any, CFrame?)
    if self.body or not R.ready then return nil end
    self.body = copy("Pit", self.unit, self.parent)
    return self.body.part, self.body.middle
end
return R
