--!strict
-- TITAN SYNC — WORLD050 LARGE-SCALE WATER DISPLACEMENT (M20 — Ha Long Bay & Shanghai River!)
-- WaterDisplacement.luau: Pooled Radial Impact Waves, Vertical Water Columns, Mech Ankle Foam
-- & Dynamic Wave-Height Feed for Boats (`GetWaveAmplitude()`)!
-- ZERO runtime Instance.new after new(), strictly respects actual waterY (no splashes on dry roads!).

local DestructionConfig = require(script.Parent.DestructionConfig)

local WaterDisplacement = {}

type WaveRing = {
	part: Part,
	origin: Vector3,
	age: number,
	life: number,
	maxR: number,
	active: boolean,
}

type SprayColumn = {
	part: Part,
	origin: Vector3,
	age: number,
	life: number,
	maxH: number,
	active: boolean,
}

export type WaterHandle = {
	waterY: number,
	quality: DestructionConfig.QualityTier,
	root: Folder,
	SetQuality: (self: WaterHandle, quality: DestructionConfig.QualityTier) -> (),
	TriggerWaterStep: (self: WaterHandle, pos: Vector3, strength: number?) -> boolean,
	TriggerSeaDropOrFall: (self: WaterHandle, pos: Vector3, strength: number?) -> boolean,
	Update: (self: WaterHandle, dt: number) -> (),
	GetBoatWaveAmplitude: (self: WaterHandle) -> number,
	Reset: (self: WaterHandle) -> (),
	Destroy: (self: WaterHandle) -> (),
	GetStats: (self: WaterHandle) -> { activeWaves: number, activeColumns: number, totalDisplacements: number },
}

local V, F = Vector3.new, CFrame.new
local rgb = Color3.fromHex
local MAX_RINGS = 12
local MAX_COLS = 8

local function makeP(parent: Instance, name: string, col: Color3, ball: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = col
	p.Size = V(2, 0.4, 2)
	p.CFrame = F(0, -400, 0)
	p.Transparency = 1
	if ball then
		p.Shape = Enum.PartType.Ball
	end
	p.Parent = parent
	return p
end

function WaterDisplacement.new(parent: Instance, waterY: number, initialQuality: DestructionConfig.QualityTier?): WaterHandle
	local folder = Instance.new("Folder")
	folder.Name = "World050_WaterDisplacement"
	folder.Parent = parent

	local tier: DestructionConfig.QualityTier = initialQuality or "Balanced"
	local destroyed = false
	local ringCursor = 0
	local colCursor = 0
	local totalHits = 0
	local surgeEnergy = 0.0

	local rings: { WaveRing } = {}
	for i = 1, MAX_RINGS do
		table.insert(rings, { part = makeP(folder, "WaveRing_" .. i, rgb("c4f0ff"), false), origin = V(0, waterY, 0), age = 99, life = 2.4, maxR = 24, active = false })
	end
	local cols: { SprayColumn } = {}
	for i = 1, MAX_COLS do
		table.insert(cols, { part = makeP(folder, "WaterPlume_" .. i, rgb("e4f8ff"), true), origin = V(0, waterY, 0), age = 99, life = 1.6, maxH = 14, active = false })
	end

	local function spawnRing(pos: Vector3, maxR: number, life: number)
		local cap = if tier == "Lite" then 4 elseif tier == "Balanced" then 8 else MAX_RINGS
		ringCursor = (ringCursor % cap) + 1
		local r = rings[ringCursor]
		r.origin = V(pos.X, waterY + 0.18, pos.Z)
		r.age = 0
		r.life = life
		r.maxR = maxR
		r.active = true
	end

	local function spawnCol(pos: Vector3, maxH: number, life: number)
		local cap = if tier == "Lite" then 3 elseif tier == "Balanced" then 6 else MAX_COLS
		colCursor = (colCursor % cap) + 1
		local c = cols[colCursor]
		c.origin = V(pos.X, waterY, pos.Z)
		c.age = 0
		c.life = life
		c.maxH = maxH
		c.active = true
	end

	local handle: WaterHandle = {
		waterY = waterY,
		quality = tier,
		root = folder,
		SetQuality = function(self, nextQuality)
			tier = nextQuality
			self.quality = nextQuality
		end,
		TriggerWaterStep = function(_, pos, strength)
			if destroyed or pos.Y > waterY + 3.5 then
				return false -- Dry ground: never trigger sea splash!
			end
			local s = math.clamp(strength or 0.7, 0.2, 1.5)
			spawnRing(pos, 14.0 + 18.0 * s, 2.0)
			spawnCol(pos, 4.5 + 5.0 * s, 1.1)
			surgeEnergy = math.min(2.0, surgeEnergy + 0.35 * s)
			totalHits += 1
			return true
		end,
		TriggerSeaDropOrFall = function(_, pos, strength)
			if destroyed or pos.Y > waterY + 8.0 then
				return false
			end
			local s = math.clamp(strength or 1.0, 0.3, 2.0)
			spawnRing(pos, 26.0 + 36.0 * s, 3.2)
			spawnRing(pos, 16.0 + 20.0 * s, 2.2)
			spawnCol(pos, 12.0 + 14.0 * s, 1.8)
			surgeEnergy = math.min(2.5, surgeEnergy + 1.1 * s)
			totalHits += 1
			return true
		end,
		Update = function(_, dt)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			surgeEnergy = math.max(0.0, surgeEnergy - step * 0.45)

			for _, r in ipairs(rings) do
				if r.active then
					r.age += step
					if r.age >= r.life then
						r.active = false
						r.part.Transparency = 1
					else
						local u = r.age / r.life
						local diam = 4.0 + r.maxR * u
						r.part.Size = V(diam, 0.28, diam)
						r.part.CFrame = F(r.origin)
						r.part.Transparency = 0.28 + 0.72 * u
					end
				end
			end
			for _, c in ipairs(cols) do
				if c.active then
					c.age += step
					if c.age >= c.life then
						c.active = false
						c.part.Transparency = 1
					else
						local u = c.age / c.life
						local h = c.maxH * math.sin(u * math.pi)
						local w = 3.2 + 5.5 * u
						c.part.Size = V(w, math.max(0.4, h), w)
						c.part.CFrame = F(c.origin + V(0, h * 0.42, 0))
						c.part.Transparency = 0.22 + 0.76 * u
					end
				end
			end
		end,
		GetBoatWaveAmplitude = function(_)
			return 0.20 + surgeEnergy * 0.55
		end,
		Reset = function(_)
			surgeEnergy = 0
			totalHits = 0
			for _, r in ipairs(rings) do
				r.active = false
				r.age = 99
				r.part.Transparency = 1
			end
			for _, c in ipairs(cols) do
				c.active = false
				c.age = 99
				c.part.Transparency = 1
			end
		end,
		Destroy = function(_)
			if destroyed then
				return
			end
			destroyed = true
			folder:Destroy()
		end,
		GetStats = function(_)
			local aw, ac = 0, 0
			for _, r in ipairs(rings) do if r.active then aw += 1 end end
			for _, c in ipairs(cols) do if c.active then ac += 1 end end
			return { activeWaves = aw, activeColumns = ac, totalDisplacements = totalHits }
		end,
	}

	return handle
end

return WaterDisplacement
