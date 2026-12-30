--!strict
-- CinematicVFX070.luau
-- TITAN SYNC Alpha 0.7.0 — PHẦN 18: 20 Reusable Material-Aware Pooled Cinematic VFX Types
-- Zero runtime Instance.new during combat; strict per-tier pool limits (Lite / Balanced / Cinema);
-- distance culling, directional physics, material-specific routing (NEVER identical explosions everywhere!).

local CinematicVFX070 = {}
CinematicVFX070.__index = CinematicVFX070
CinematicVFX070.VERSION = "0.7.0"

export type QualityTier = "Lite" | "Balanced" | "Cinema"

export type VFXType070 =
	"ConcreteDust"
	| "RoadDust"
	| "GlassShards"
	| "MetalShards"
	| "BrickShards"
	| "ElectricSparks"
	| "LocalFire"
	| "BlackSmoke"
	| "WhiteSmoke"
	| "Steam"
	| "FlyingPaper"
	| "TreeLeaves"
	| "SeaFoam"
	| "WaterColumn"
	| "WaterDroplets"
	| "ShockwaveRing"
	| "FallingRock"
	| "DirtSpray"
	| "FlickeringLamp"
	| "RoadSkidMark"

CinematicVFX070.ALL_20_TYPES = {
	"ConcreteDust",
	"RoadDust",
	"GlassShards",
	"MetalShards",
	"BrickShards",
	"ElectricSparks",
	"LocalFire",
	"BlackSmoke",
	"WhiteSmoke",
	"Steam",
	"FlyingPaper",
	"TreeLeaves",
	"SeaFoam",
	"WaterColumn",
	"WaterDroplets",
	"ShockwaveRing",
	"FallingRock",
	"DirtSpray",
	"FlickeringLamp",
	"RoadSkidMark",
} :: { VFXType070 }

export type VFXSlot = {
	active: boolean,
	kind: VFXType070,
	x: number,
	y: number,
	z: number,
	vx: number,
	vy: number,
	vz: number,
	intensity: number,
	age: number,
	maxLife: number,
	viewDist: number,
	gravity: number,
	part: BasePart?,
}

local TIER_CAPS: { [QualityTier]: { pool: number, distScale: number, burstScale: number } } = {
	Lite     = { pool = 72,  distScale = 0.65, burstScale = 0.45 },
	Balanced = { pool = 156, distScale = 0.85, burstScale = 0.75 },
	Cinema   = { pool = 280, distScale = 1.00, burstScale = 1.00 },
}

local VFX_DEFAULTS: { [VFXType070]: { life: number, dist: number, grav: number, color: { number } } } = {
	ConcreteDust   = { life = 3.8, dist = 260, grav =  -1.2, color = { 176, 174, 168 } },
	RoadDust       = { life = 3.0, dist = 220, grav =  -2.4, color = { 148, 144, 138 } },
	GlassShards    = { life = 2.0, dist = 180, grav = -26.0, color = { 164, 224, 245 } },
	MetalShards    = { life = 2.4, dist = 190, grav = -28.0, color = { 168, 176, 186 } },
	BrickShards    = { life = 2.5, dist = 190, grav = -28.0, color = { 162,  82,  62 } },
	ElectricSparks = { life = 1.2, dist = 220, grav = -18.0, color = {  86, 228, 255 } },
	LocalFire      = { life = 8.5, dist = 280, grav =   3.8, color = { 255, 136,  42 } },
	BlackSmoke     = { life = 9.0, dist = 340, grav =   4.2, color = {  38,  40,  46 } },
	WhiteSmoke     = { life = 7.2, dist = 300, grav =   3.6, color = { 216, 222, 228 } },
	Steam          = { life = 4.6, dist = 220, grav =   4.5, color = { 232, 240, 246 } },
	FlyingPaper    = { life = 3.6, dist = 140, grav =  -2.2, color = { 236, 234, 224 } },
	TreeLeaves     = { life = 3.2, dist = 150, grav =  -3.5, color = {  62, 132,  68 } },
	SeaFoam        = { life = 4.2, dist = 260, grav =  -0.5, color = { 228, 246, 248 } },
	WaterColumn    = { life = 3.4, dist = 360, grav = -20.0, color = { 196, 236, 242 } },
	WaterDroplets  = { life = 2.2, dist = 200, grav = -24.0, color = { 212, 242, 248 } },
	ShockwaveRing  = { life = 1.6, dist = 340, grav =   0.0, color = { 232, 244, 255 } },
	FallingRock    = { life = 2.8, dist = 260, grav = -30.0, color = { 126, 128, 122 } },
	DirtSpray      = { life = 2.4, dist = 190, grav = -22.0, color = { 108,  88,  66 } },
	FlickeringLamp = { life = 3.0, dist = 200, grav =   0.0, color = { 255, 214, 118 } },
	RoadSkidMark   = { life = 12.0, dist = 220, grav =  0.0, color = {  28,  30,  34 } },
}

local function finiteOr(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function CinematicVFX070.new(opts: { parent: Instance?, quality: QualityTier? }?)
	local cfg = opts or {}
	local tier: QualityTier = cfg.quality or "Balanced"
	local cap = TIER_CAPS[tier].pool

	local self = setmetatable({}, CinematicVFX070)
	self.quality = tier
	self.cameraPos = Vector3.new(0, 20, 60)
	self.folder = nil :: Folder?
	if cfg.parent then
		local f = Instance.new("Folder")
		f.Name = "CinematicVFX070_Pool"
		f.Parent = cfg.parent
		self.folder = f
	end

	-- Pre-allocate fixed VFX pool (ZERO runtime Instance.new!)
	self.pool = table.create(cap) :: { VFXSlot }
	self.cursor = 0
	for i = 1, cap do
		local pt: BasePart? = nil
		if self.folder then
			local p = Instance.new("Part")
			p.Name = "VFX070_" .. i
			p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
			p.Transparency = 1
			p.Size = Vector3.new(1, 1, 1)
			p.CFrame = CFrame.new(0, -400, 0)
			p.Parent = self.folder
			pt = p
		end
		self.pool[i] = {
			active = false, kind = "ConcreteDust",
			x = 0, y = -400, z = 0, vx = 0, vy = 0, vz = 0,
			intensity = 1, age = 0, maxLife = 1, viewDist = 200, gravity = 0, part = pt,
		}
	end

	self.stats = {
		spawned = 0,
		active = 0,
		culled = 0,
		byType = {} :: { [string]: number },
	}
	return self
end

function CinematicVFX070:spawn(
	kind: VFXType070,
	pos: Vector3,
	dir: Vector3?,
	intensity: number?,
	count: number?
): number
	local def = VFX_DEFAULTS[kind]
	if not def then return 0 end
	local tc = TIER_CAPS[self.quality]
	local nSpawn = math.max(1, math.floor((count or 1) * tc.burstScale + 0.5))
	local inten = math.clamp(finiteOr(intensity, 1.0), 0.1, 4.0)
	local px, py, pz = finiteOr(pos.X, 0), finiteOr(pos.Y, 1), finiteOr(pos.Z, 0)
	local dx = if dir then finiteOr(dir.X, 0) else 0
	local dy = if dir then finiteOr(dir.Y, 0.5) else 0.5
	local dz = if dir then finiteOr(dir.Z, 1) else 1
	local dMag = math.sqrt(dx * dx + dy * dy + dz * dz)
	if dMag > 1e-4 then dx /= dMag; dy /= dMag; dz /= dMag else dx, dy, dz = 0, 1, 0 end

	local nPool = #self.pool
	for k = 1, nSpawn do
		self.cursor = (self.cursor % nPool) + 1
		local s = self.pool[self.cursor]
		local spread = (k - (nSpawn + 1) * 0.5) * 0.35
		local cs, sn = math.cos(spread), math.sin(spread)
		local vx = (dx * cs - dz * sn) * (6.0 + inten * 5.0)
		local vz = (dx * sn + dz * cs) * (6.0 + inten * 5.0)
		local vy = (dy * 7.5 + (k % 3) * 2.2) * inten
		s.active = true
		s.kind = kind
		s.x, s.y, s.z = px, py, pz
		s.vx, s.vy, s.vz = vx, vy, vz
		s.intensity = inten
		s.age = 0
		s.maxLife = def.life
		s.viewDist = def.dist * tc.distScale
		s.gravity = def.grav
		if s.part then
			s.part.Color = Color3.fromRGB(def.color[1], def.color[2], def.color[3])
			s.part.Transparency = 0.25
		end
		self.stats.spawned += 1
		self.stats.byType[kind] = (self.stats.byType[kind] or 0) + 1
	end
	return nSpawn
end

-- Material-aware dispatcher (PHẦN 18: NEVER uses the same generic explosion for all materials!)
function CinematicVFX070:spawnForMaterial(material: string, pos: Vector3, dir: Vector3, intensity: number)
	local m = string.lower(material or "concrete")
	if string.find(m, "glass") then
		self:spawn("GlassShards", pos, dir, intensity, 4)
		self:spawn("WhiteSmoke", pos, Vector3.new(0, 1, 0), intensity * 0.6, 1)
	elseif string.find(m, "brick") then
		self:spawn("BrickShards", pos, dir, intensity, 4)
		self:spawn("ConcreteDust", pos, dir, intensity, 2)
	elseif string.find(m, "metal") or string.find(m, "steel") then
		self:spawn("MetalShards", pos, dir, intensity, 3)
		self:spawn("ElectricSparks", pos, dir, intensity, 3)
	elseif string.find(m, "water") or string.find(m, "ocean") then
		self:spawn("WaterColumn", pos, Vector3.new(0, 1, 0), intensity, 2)
		self:spawn("WaterDroplets", pos, dir, intensity, 4)
		self:spawn("SeaFoam", pos, dir, intensity, 2)
	elseif string.find(m, "asphalt") or string.find(m, "road") then
		self:spawn("RoadDust", pos, dir, intensity, 3)
		self:spawn("DirtSpray", pos, dir, intensity * 0.8, 2)
		self:spawn("RoadSkidMark", pos, dir, intensity, 1)
	elseif string.find(m, "rock") or string.find(m, "karst") then
		self:spawn("FallingRock", pos, dir, intensity, 3)
		self:spawn("ConcreteDust", pos, dir, intensity, 2)
	elseif string.find(m, "wood") or string.find(m, "tree") then
		self:spawn("TreeLeaves", pos, dir, intensity, 4)
		self:spawn("DirtSpray", pos, dir, intensity * 0.6, 2)
	else
		self:spawn("ConcreteDust", pos, dir, intensity, 3)
		self:spawn("ShockwaveRing", pos, Vector3.new(0, 1, 0), intensity, 1)
	end
end

function CinematicVFX070:step(dt: number, camPos: Vector3?)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	if camPos then self.cameraPos = camPos end
	local cx, cz = self.cameraPos.X, self.cameraPos.Z

	local activeN, culledN = 0, 0
	for _, s in ipairs(self.pool) do
		if s.active then
			s.age += safeDt
			if s.age >= s.maxLife then
				s.active = false
				if s.part then s.part.Transparency = 1 end
			else
				activeN += 1
				s.vy += s.gravity * safeDt
				s.x += s.vx * safeDt
				s.y = math.max(0.08, s.y + s.vy * safeDt)
				s.z += s.vz * safeDt
				local drag = math.max(0, 1.0 - safeDt * 1.4)
				s.vx *= drag; s.vz *= drag
				local d = math.sqrt((s.x - cx) ^ 2 + (s.z - cz) ^ 2)
				if d > s.viewDist then
					culledN += 1
					if s.part then s.part.Transparency = 1 end
				elseif s.part then
					local fade = s.age / s.maxLife
					local sz = if s.kind == "ShockwaveRing" then (2.5 + fade * 14 * s.intensity) else (0.7 + s.intensity * 0.9)
					s.part.Size = Vector3.new(sz, if s.kind == "RoadSkidMark" or s.kind == "ShockwaveRing" then 0.14 else sz, sz)
					s.part.CFrame = CFrame.new(s.x, s.y, s.z)
					s.part.Transparency = math.clamp(0.2 + fade * 0.8, 0.2, 1.0)
				end
			end
		end
	end
	self.stats.active = activeN
	self.stats.culled = culledN
end

function CinematicVFX070:setQuality(tier: QualityTier)
	self.quality = tier
end

function CinematicVFX070:reset()
	for _, s in ipairs(self.pool) do
		s.active = false; s.age = 0
		if s.part then s.part.Transparency = 1; s.part.CFrame = CFrame.new(0, -400, 0) end
	end
	self.stats.spawned = 0; self.stats.active = 0; self.stats.culled = 0
	table.clear(self.stats.byType)
end

function CinematicVFX070:destroy()
	self:reset()
	if self.folder then self.folder:Destroy(); self.folder = nil end
end

return CinematicVFX070
