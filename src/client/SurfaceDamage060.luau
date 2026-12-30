--!strict
-- SurfaceDamage060.luau — G11: Pooled Road & Ground Deformation (Footprints, Sprint Cracks, Fall Impact, Slide Trenches)
-- Supports 8 materials: Asphalt, Concrete, Metal, Sand, Mud, Grass, Rock, ShallowWater.
-- Strict hard cap & circular pool recycling (0 runtime Instance.new during combat!).

export type SurfaceMaterial = "Asphalt" | "Concrete" | "Metal" | "Sand" | "Mud" | "Grass" | "Rock" | "ShallowWater"
export type MarkKind = "Footprint" | "SprintCrack" | "FallCrater" | "SlideTrench"

export type SurfaceMark = {
	active: boolean,
	kind: MarkKind,
	material: SurfaceMaterial,
	position: Vector3,
	direction: Vector3,
	area: number,
	depth: number,
	age: number,
	part: BasePart?,
}

local SurfaceDamage060 = {}
SurfaceDamage060.__index = SurfaceDamage060

local MAT_COLORS: { [string]: Color3 } = {
	Asphalt = Color3.fromRGB(32, 34, 38),
	Concrete = Color3.fromRGB(88, 90, 92),
	Metal = Color3.fromRGB(58, 64, 72),
	Sand = Color3.fromRGB(142, 126, 94),
	Mud = Color3.fromRGB(64, 52, 40),
	Grass = Color3.fromRGB(48, 68, 36),
	Rock = Color3.fromRGB(78, 82, 76),
	ShallowWater = Color3.fromRGB(165, 224, 232),
}

function SurfaceDamage060.new(parent: Instance?, qualityTier: string?)
	local self = setmetatable({}, SurfaceDamage060)
	local cap = if qualityTier == "Lite" then 24 elseif qualityTier == "Cinema" then 72 else 48
	self.capacity = cap
	self.cursor = 0
	self.totalRecorded = 0
	self.marks = {} :: { SurfaceMark }
	self.folder = nil :: Folder?

	if parent then
		local f = Instance.new("Folder")
		f.Name = "World060_SurfaceDamage"
		f.Parent = parent
		self.folder = f
	end

	for i = 1, cap do
		local p: BasePart? = nil
		if self.folder then
			local pt = Instance.new("Part")
			pt.Name = "SurfMark_" .. i
			pt.Anchored = true
			pt.CanCollide = false
			pt.Transparency = 1
			pt.Size = Vector3.new(3.5, 0.12, 4.2)
			pt.CFrame = CFrame.new(0, -500, 0)
			pt.Parent = self.folder
			p = pt
		end
		table.insert(self.marks, {
			active = false, kind = "Footprint", material = "Asphalt",
			position = Vector3.zero, direction = Vector3.new(0, 0, 1),
			area = 1, depth = 0.1, age = 0, part = p,
		})
	end
	return self
end

function SurfaceDamage060:stamp(kind: MarkKind, material: SurfaceMaterial, pos: Vector3, dir: Vector3, area: number, force: number): SurfaceMark
	self.cursor = (self.cursor % self.capacity) + 1
	self.totalRecorded += 1
	local m = self.marks[self.cursor]
	m.active = true
	m.kind = kind
	m.material = material
	m.position = pos
	m.direction = if dir.Magnitude > 0.05 then Vector3.new(dir.X, 0, dir.Z).Unit else Vector3.new(0, 0, 1)
	m.area = math.max(1.0, area)
	m.depth = math.min(0.85, 0.08 + force * 0.004)
	m.age = 0

	if m.part then
		local yaw = math.atan2(m.direction.X, m.direction.Z)
		local sx = if kind == "FallCrater" then math.sqrt(m.area) * 1.4 elseif kind == "SlideTrench" then 4.2 else math.sqrt(m.area)
		local sz = if kind == "SlideTrench" then math.max(6.0, m.area * 0.6) else sx * 1.25
		m.part.Size = Vector3.new(sx, 0.14, sz)
		m.part.CFrame = CFrame.new(pos.X, pos.Y + 0.07, pos.Z) * CFrame.Angles(0, yaw, 0)
		m.part.Color = MAT_COLORS[material] or MAT_COLORS.Asphalt
		m.part.Transparency = if material == "ShallowWater" then 0.35 else 0.08
	end
	return m
end

function SurfaceDamage060:stampSlideTrack(p0: Vector3, p1: Vector3, material: SurfaceMaterial, force: number): number
	local d = p1 - p0
	local count = math.max(2, math.min(6, math.ceil(d.Magnitude / 6.5)))
	local dir = if d.Magnitude > 0.01 then d.Unit else Vector3.new(0, 0, 1)
	for i = 0, count - 1 do
		local pt = p0:Lerp(p1, i / math.max(1, count - 1))
		self:stamp("SlideTrench", material, pt, dir, 12.0, force)
	end
	return count
end

function SurfaceDamage060:step(dt: number)
	for _, m in ipairs(self.marks) do
		if m.active then
			m.age += dt
			if m.material == "ShallowWater" and m.age > 3.5 then
				m.active = false
				if m.part then m.part.Transparency = 1 end
			end
		end
	end
end

function SurfaceDamage060:activeCount(): number
	local n = 0
	for _, m in ipairs(self.marks) do if m.active then n += 1 end end
	return n
end

function SurfaceDamage060:reset()
	self.cursor = 0
	self.totalRecorded = 0
	for _, m in ipairs(self.marks) do
		m.active = false; m.age = 0
		if m.part then m.part.Transparency = 1; m.part.CFrame = CFrame.new(0, -500, 0) end
	end
end

function SurfaceDamage060:destroy()
	self:reset()
	if self.folder then self.folder:Destroy(); self.folder = nil end
	self.marks = {}
end

return SurfaceDamage060
