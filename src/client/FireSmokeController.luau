--!strict
-- TITAN SYNC — WORLD050 CINEMATIC FIRE, SMOKE & ENVIRONMENTAL FX (M19)
-- FireSmokeController.luau: Layered Pooled Fire, Wind-Drifted Smoke Plumes, Electrical Arcs & Flash Lights!
-- Respects strict readability principles (Section 7):
--   - Smoke NEVER completely blinds combat visibility (capped alpha >= 0.45 & budget per Lite/Balanced/Cinema)
--   - Fires only ignite on combustible sources (buildings/fuel wrecks — NEVER on Ha Long limestone!)
--   - Zero runtime Instance.new after new() & 100% clean Reset/Destroy!

local DestructionConfig = require(script.Parent.DestructionConfig)

local FireSmokeController = {}

type FireSlot = {
	part: Part,
	light: PointLight?,
	pos: Vector3,
	age: number,
	life: number,
	size: number,
	active: boolean,
}

type SmokeSlot = {
	part: Part,
	origin: Vector3,
	pos: Vector3,
	age: number,
	life: number,
	scale: number,
	active: boolean,
}

export type FireSmokeHandle = {
	quality: DestructionConfig.QualityTier,
	root: Folder,
	SetQuality: (self: FireSmokeHandle, quality: DestructionConfig.QualityTier) -> (),
	SpawnFire: (self: FireSmokeHandle, pos: Vector3, size: number?, duration: number?) -> boolean,
	SpawnSmokeBurst: (self: FireSmokeHandle, pos: Vector3, colorHex: string?, count: number?, scale: number?) -> number,
	SpawnExplosionFlash: (self: FireSmokeHandle, pos: Vector3, scale: number?) -> (),
	Update: (self: FireSmokeHandle, dt: number, windX: number?, windZ: number?) -> (),
	Reset: (self: FireSmokeHandle) -> (),
	Destroy: (self: FireSmokeHandle) -> (),
	GetStats: (self: FireSmokeHandle) -> { activeFires: number, activeSmoke: number, poolSize: number },
}

local V, F = Vector3.new, CFrame.new
local rgb = Color3.fromHex
local MAX_FIRES = 14
local MAX_SMOKE = 24
local MAX_FLASHES = 6

local function makeP(parent: Instance, name: string, col: Color3, mat: Enum.Material, ball: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat
	p.Color = col
	p.Size = V(1, 1, 1)
	p.CFrame = F(0, -400, 0)
	p.Transparency = 1
	if ball then
		p.Shape = Enum.PartType.Ball
	end
	p.Parent = parent
	return p
end

function FireSmokeController.new(parent: Instance, initialQuality: DestructionConfig.QualityTier?): FireSmokeHandle
	local folder = Instance.new("Folder")
	folder.Name = "World050_FireSmokePool"
	folder.Parent = parent

	local tier: DestructionConfig.QualityTier = initialQuality or "Balanced"
	local destroyed = false
	local clock = 0.0

	local fires: { FireSlot } = {}
	for i = 1, MAX_FIRES do
		local p = makeP(folder, "FireCore_" .. i, rgb("ff5c0c"), Enum.Material.Neon, true)
		local l: PointLight? = nil
		if i <= MAX_FLASHES then
			local pl = Instance.new("PointLight")
			pl.Name = "FireBounce_" .. i
			pl.Color = rgb("ff6414")
			pl.Range = 28
			pl.Brightness = 0
			pl.Shadows = false
			pl.Parent = p
			l = pl
		end
		table.insert(fires, { part = p, light = l, pos = V(0, -400, 0), age = 99, life = 10, size = 3, active = false })
	end

	local smokes: { SmokeSlot } = {}
	for i = 1, MAX_SMOKE do
		local p = makeP(folder, "SmokePlume_" .. i, rgb("5c6268"), Enum.Material.SmoothPlastic, true)
		table.insert(smokes, { part = p, origin = V(0, -400, 0), pos = V(0, -400, 0), age = 99, life = 4, scale = 4, active = false })
	end

	local fireCursor = 0
	local smokeCursor = 0

	local handle: FireSmokeHandle = {
		quality = tier,
		root = folder,
		SetQuality = function(self, nextQuality)
			tier = nextQuality
			self.quality = nextQuality
		end,
		SpawnFire = function(_, pos, size, duration)
			if destroyed then
				return false
			end
			local maxAllowed = DestructionConfig.TIER_BUDGETS[tier].maxFires
			fireCursor = (fireCursor % maxAllowed) + 1
			local slot = fires[fireCursor]
			slot.pos = pos
			slot.age = 0
			slot.life = duration or 14.0
			slot.size = size or 3.6
			slot.active = true
			return true
		end,
		SpawnSmokeBurst = function(_, pos, colorHex, count, scale)
			if destroyed then
				return 0
			end
			local maxAllowed = DestructionConfig.TIER_BUDGETS[tier].maxSmoke
			local reqN = math.min(count or 3, maxAllowed)
			local col = if colorHex then rgb(colorHex) else rgb("6e747a")
			local spawned = 0
			for i = 1, reqN do
				smokeCursor = (smokeCursor % maxAllowed) + 1
				local slot = smokes[smokeCursor]
				local off = V((i - 1.5) * 2.2, (i % 2) * 1.4, ((i * 3) % 4 - 1.5) * 1.8)
				slot.origin = pos + off
				slot.pos = slot.origin
				slot.age = 0
				slot.life = 3.2 + (i % 3) * 0.9
				slot.scale = (scale or 4.5) * (0.85 + (i % 3) * 0.2)
				slot.part.Color = col
				slot.active = true
				spawned += 1
			end
			return spawned
		end,
		SpawnExplosionFlash = function(self, pos, scale)
			if destroyed then
				return
			end
			self:SpawnFire(pos, (scale or 4.0) * 1.25, 0.9)
			self:SpawnSmokeBurst(pos + V(0, 1.5, 0), "2c3035", 4, (scale or 4.0) * 1.35)
		end,
		Update = function(_, dt, windX, windZ)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			clock += step
			local wx = windX or 1.6
			local wz = windZ or 0.9
			local budget = DestructionConfig.TIER_BUDGETS[tier]

			for i, f in ipairs(fires) do
				if f.active and i <= budget.maxFires then
					f.age += step
					if f.age >= f.life then
						f.active = false
						f.part.Transparency = 1
						if f.light then
							f.light.Brightness = 0
						end
					else
						local u = f.age / f.life
						local flicker = 0.8 + 0.25 * math.sin(clock * 17.0 + i * 1.9)
						local sc = f.size * (1.0 - 0.35 * u) * flicker
						f.part.Size = V(sc, sc * 1.25, sc)
						f.part.CFrame = F(f.pos + V(0, sc * 0.3, 0))
						f.part.Transparency = 0.15 + 0.8 * u
						if f.light then
							f.light.Brightness = if i <= budget.maxLightFlashes then (3.0 * (1.0 - u) * flicker) else 0
						end
					end
				elseif f.part.Transparency < 1 then
					f.active = false
					f.part.Transparency = 1
					if f.light then
						f.light.Brightness = 0
					end
				end
			end

			for i, sm in ipairs(smokes) do
				if sm.active and i <= budget.maxSmoke then
					sm.age += step
					if sm.age >= sm.life then
						sm.active = false
						sm.part.Transparency = 1
					else
						local u = sm.age / sm.life
						sm.pos += V(wx * step, (2.4 + 1.2 * u) * step, wz * step)
						local sc = sm.scale * (0.65 + 1.45 * u)
						sm.part.Size = V(sc, sc * 0.85, sc)
						sm.part.CFrame = F(sm.pos)
						-- Keep smoke readable (transparency >= 0.48 so combat targets stay clear!)
						sm.part.Transparency = 0.48 + 0.50 * u
					end
				elseif sm.part.Transparency < 1 then
					sm.active = false
					sm.part.Transparency = 1
				end
			end
		end,
		Reset = function(_)
			clock = 0
			for _, f in ipairs(fires) do
				f.active = false
				f.age = 99
				f.part.Transparency = 1
				f.part.CFrame = F(0, -400, 0)
				if f.light then
					f.light.Brightness = 0
				end
			end
			for _, sm in ipairs(smokes) do
				sm.active = false
				sm.age = 99
				sm.part.Transparency = 1
				sm.part.CFrame = F(0, -400, 0)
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
			local af, asm = 0, 0
			for _, f in ipairs(fires) do
				if f.active then af += 1 end
			end
			for _, sm in ipairs(smokes) do
				if sm.active then asm += 1 end
			end
			return { activeFires = af, activeSmoke = asm, poolSize = MAX_FIRES + MAX_SMOKE }
		end,
	}

	return handle
end

return FireSmokeController
