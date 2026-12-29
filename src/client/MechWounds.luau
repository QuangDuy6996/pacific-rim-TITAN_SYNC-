--!strict
-- The wounds themselves: scorched skin, torn edges, bare cables, embers, each at an open point of the part that was met (spec.wounds). Small parts from one pool; nothing is made during a fight.
local W = {}
W.__index = W
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local FAR = F(0, -300, 0)
local MARKS = { 0, 1, 2, 3, 4, 4 } -- wounds shown at each level

local function piece(up: Instance, shape: string, color: Color3, mat: Enum.Material): BasePart
    local p = Instance.new(if shape == "Wedge" then "WedgePart" else "Part") :: any
    if shape == "Tube" then p.Shape = Enum.PartType.Cylinder end
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
    p.Color, p.Material, p.Size, p.CFrame = color, mat, V(0.2, 0.2, 0.2), FAR
    p.Parent = up
    return p
end
-- many: how many wounds can be seen at once on this body
function W.new(parent: Instance, damage: any, many: number): any
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "MechWounds", parent
    local self: any = setmetatable({ folder = folder, damage = damage, pool = {}, shown = {}, key = "", clock = 0, parts = {}, frames = {} }, W)
    for i = 1, many do
        local set = { bits = {} :: { any } }
        -- { piece, place on the skin (x right, y up, -z outward), size }, all in shares of the wound's radius
        local r = Random.new(i * 7)
        local function add(shape: string, color: Color3, mat: Enum.Material, at: CFrame, size: Vector3, kind: string)
            table.insert(set.bits, { p = piece(folder, shape, color, mat), at = at, size = size, kind = kind })
        end
        local turn = A(0, 0, r:NextNumber(0, 6.28))
        -- a dent of burnt metal: overlapping dark scales, never one round patch
        for k = 1, 3 do
            add("Block", C3(26 + 6 * k, 23 + 5 * k, 21 + 5 * k), if k == 2 then Enum.Material.CorrodedMetal else Enum.Material.Slate, turn * A(0, 0, k * 2.1) * F(0.34 * (k - 1), 0.2 * (k - 2), 0) * A(r:NextNumber(-0.12, 0.12), r:NextNumber(-0.12, 0.12), r:NextNumber(0, 1)), V(1.15 - 0.2 * k, 0.85 - 0.12 * k, 0.09), "Scar")
        end
        -- edges bent outward by the blow
        for k = 1, 3 do
            local a = k * 2.09 + r:NextNumber(-0.5, 0.5)
            add("Wedge", C3(92, 90, 88), Enum.Material.Metal, turn * A(0, 0, a) * F(0.62, 0, -0.1) * A(0, -0.75, 1.57), V(0.12, 0.42 + 0.2 * r:NextNumber(), 0.36), "Edge")
        end
        add("Tube", C3(150, 42, 30), Enum.Material.SmoothPlastic, turn * F(-0.1, 0.05, -0.12) * A(0.3, 0.2, 0.4), V(1.0, 0.07, 0.07), "Cable")
        add("Tube", C3(196, 150, 40), Enum.Material.SmoothPlastic, turn * F(0.1, -0.16, -0.14) * A(-0.2, -0.3, -0.7), V(0.8, 0.06, 0.06), "Cable")
        add("Block", C3(255, 106, 30), Enum.Material.Neon, turn * F(0.05, 0.1, -0.06) * A(0, 0, 0.5), V(0.5, 0.06, 0.05), "Ember")
        self.pool[i] = set
    end
    return self
end
local function choose(self: any)
    local d = self.damage
    local list = {}
    for _, part in d.parts do
        local n = d.level[part]
        local sites = d.sites[part]
        if sites and n >= 2 then
            for i = 1, math.min(MARKS[n], #sites) do
                table.insert(list, { part = part, site = sites[i], n = n, weight = n * 10 - i * 4 })
            end
        end
    end
    table.sort(list, function(a, b) return a.weight > b.weight end)
    self.shown = list
end
function W:refresh()
    local key = {}
    for i, part in self.damage.parts do key[i] = self.damage.level[part] end
    local now = table.concat(key)
    if now ~= self.key then
        self.key = now
        choose(self)
        for i, set in self.pool do
            local e = self.shown[i]
            for _, b in set.bits do
                local on = e and (b.kind == "Scar" or (b.kind == "Edge" and e.n >= 3) or (b.kind == "Cable" and e.n >= 4) or (b.kind == "Ember" and e.n >= 5))
                b.on = on
                if on then
                    local r = e.site.free * (0.55 + 0.13 * e.n)
                    b.p.Size = V(math.max(0.05, b.size.X * r), math.max(0.05, b.size.Y * r), math.max(0.05, b.size.Z * r))
                    b.off = e.site.off * (b.at.Rotation + b.at.Position * r)
                else
                    b.p.CFrame = FAR
                end
            end
        end
    end
end
-- pose: the engine's pose after MechDamage:pose. heal: 0..1 of one part, from the repair (name -> share done).
function W:step(pose: any, dt: number, heal: { [string]: number }?)
    self.clock += dt
    self:refresh()
    local parts, frames = self.parts, self.frames
    table.clear(parts)
    table.clear(frames)
    local glow = 0.55 + 0.45 * math.abs(math.sin(self.clock * 6.1)) * math.abs(math.sin(self.clock * 2.3))
    for i, set in self.pool do
        local e = self.shown[i]
        if not e then continue end
        local cf = pose[e.site.joint]
        local done = heal and heal[e.part] or 0
        for k, b in set.bits do
            if b.on and cf then
                table.insert(parts, b.p)
                -- cleaned piece by piece, the loose bits first
                table.insert(frames, if done > (#set.bits - k + 1) / (#set.bits + 1) then FAR else cf * b.off)
                if b.kind == "Ember" then b.p.Color = Color3.new(1, 0.42 * glow, 0.12 * glow) end
            end
        end
    end
    if #parts > 0 then
        workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    end
end
function W:Destroy()
    self.folder:Destroy()
end
return W
