--!strict
-- TITAN SYNC — WORLD050 ROBOT-CITY STREET INTERACTION FX (M18 & M19)
-- EnvironmentalFX.luau: Pooled Footprint Road Cracks (capped!), Wet Asphalt Splashes,
-- Streetlamp/Billboard Sway & Knockdown, Burst Water Mains / Manhole Steam, Electrical Arcs & Local Blackout!
-- ZERO runtime Instance.new inside runtime triggers or Update()!

local DestructionConfig = require(script.Parent.DestructionConfig)

local EnvironmentalFX = {}

type FootprintSlot = {
	part: Part,
	age: number,
	life: number,
	active: boolean,
}

type GeyserSlot = {
	part: Part,
	pos: Vector3,
	age: number,
	life: number,
	isWater: boolean,
	active: boolean,
}

type StreetPropSlot = {
	part: Part,
	lamp: Part,
	basePos: Vector3,
	swayAngle: number,
	swayVel: number,
	knocked: boolean,
	fallDirX: number,
	fallDirZ: number,
	fallAlpha: number,
}

export type EnvFXHandle = {
	quality: DestructionConfig.QualityTier,
	blackoutActive: boolean,
	root: Folder,
	SetQuality: (self: EnvFXHandle, quality: DestructionConfig.QualityTier) -> (),
	SetBlackout: (self: EnvFXHandle, active: boolean) -> (),
	TriggerFootprint: (self: EnvFXHandle, pos: Vector3, isWetRoad: boolean) -> { cracksPlaced: number, lampsShaken: number },
	TriggerStreetPropSweep: (self: EnvFXHandle, pos: Vector3, dir: Vector3, radius: number) -> number,
	TriggerPipeOrManhole: (self: EnvFXHandle, pos: Vector3, isWaterPipe: boolean) -> (),
	Update: (self: EnvFXHandle, dt: number) -> (),
	Reset: (self: EnvFXHandle) -> (),
	Destroy: (self: EnvFXHandle) -> (),
	GetStats: (self: EnvFXHandle) -> {
		activeFootprints: number,
		knockedProps: number,
		activeGeysers: number,
		blackout: boolean,
	},
}

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromHex
local MAX_FOOTPRINTS = 22
local MAX_GEYSERS = 10

local function makeP(parent: Instance, name: string, sz: Vector3, col: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat or Enum.Material.Concrete
	p.Color = col
	p.Size = sz
	p.CFrame = F(0, -400, 0)
	p.Transparency = 1
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

function EnvironmentalFX.new(parent: Instance, initialQuality: DestructionConfig.QualityTier?): EnvFXHandle
	local folder = Instance.new("Folder")
	folder.Name = "World050_EnvironmentalFX"
	folder.Parent = parent

	local tier: DestructionConfig.QualityTier = initialQuality or "Balanced"
	local blackout = false
	local destroyed = false
	local fpCursor = 0
	local gCursor = 0

	-- Pool 1: Road Footprint Cracks (strictly capped to prevent unbounded decals/parts!)
	local footprints: { FootprintSlot } = {}
	for i = 1, MAX_FOOTPRINTS do
		local p = makeP(folder, "FootCrack_" .. i, V(5.8, 0.14, 7.2), rgb("23262a"), Enum.Material.Concrete)
		table.insert(footprints, { part = p, age = 99, life = 18.0, active = false })
	end

	-- Pool 2: Water Main Geysers / Manhole Steam / Wet Road Splashes
	local geysers: { GeyserSlot } = {}
	for i = 1, MAX_GEYSERS do
		local p = makeP(folder, "StreetGeyser_" .. i, V(1.6, 6.0, 1.6), rgb("bfe8ff"), Enum.Material.Neon, Enum.PartType.Ball)
		table.insert(geysers, { part = p, pos = V(0, -400, 0), age = 99, life = 4.0, isWater = true, active = false })
	end

	-- Interactive Streetlamps & Signs lining main combat corridor (sway on footsteps, topple on tail sweep!)
	local props: { StreetPropSlot } = {}
	for _, z in ipairs({ -90, -60, -30, 30, 60, 90 }) do
		for _, x in ipairs({ -18.5, 18.5 }) do
			local pole = makeP(folder, "StreetLamp_" .. x .. "_" .. z, V(0.35, 8.2, 0.35), rgb("2b3540"), Enum.Material.Metal)
			local lamp = makeP(folder, "LampHead_" .. x .. "_" .. z, V(1.1, 0.35, 0.55), rgb("d8f0ff"), Enum.Material.Neon)
			pole.Transparency = 0
			lamp.Transparency = 0.05
			pole.CFrame = F(x, 4.1, z)
			lamp.CFrame = F(x + (if x > 0 then -1.4 else 1.4), 8.2, z)
			table.insert(props, {
				part = pole,
				lamp = lamp,
				basePos = V(x, 0, z),
				swayAngle = 0,
				swayVel = 0,
				knocked = false,
				fallDirX = 1,
				fallDirZ = 0,
				fallAlpha = 0,
			})
		end
	end

	local function poseProp(pr: StreetPropSlot)
		local sgn = if pr.basePos.X > 0 then -1 else 1
		if pr.knocked then
			local tilt = pr.fallAlpha * (math.pi * 0.47)
			local yaw = math.atan2(pr.fallDirX, pr.fallDirZ)
			local cf = F(pr.basePos + V(0, 0.25, 0)) * A(0, yaw, 0) * A(tilt, 0, 0)
			pr.part.CFrame = cf * F(0, 4.1, 0)
			pr.lamp.CFrame = cf * F(0, 8.2, 0)
			pr.lamp.Transparency = 0.85 -- Broken dark bulb!
		else
			local cf = F(pr.basePos) * A(0, 0, pr.swayAngle)
			pr.part.CFrame = cf * F(0, 4.1, 0)
			pr.lamp.CFrame = cf * F(sgn * 1.4, 8.2, 0)
			pr.lamp.Transparency = if blackout then 0.92 else 0.05
		end
	end

	local handle: EnvFXHandle = {
		quality = tier,
		blackoutActive = blackout,
		root = folder,
		SetQuality = function(self, nextQuality)
			tier = nextQuality
			self.quality = nextQuality
		end,
		SetBlackout = function(self, active)
			blackout = active
			self.blackoutActive = active
			for _, pr in ipairs(props) do
				poseProp(pr)
			end
		end,
		TriggerFootprint = function(self, pos, isWetRoad)
			if destroyed then
				return { cracksPlaced = 0, lampsShaken = 0 }
			end
			local maxFP = DestructionConfig.TIER_BUDGETS[tier].maxFootprints
			fpCursor = (fpCursor % maxFP) + 1
			local slot = footprints[fpCursor]
			slot.age = 0
			slot.life = if tier == "Lite" then 10.0 else 18.0
			slot.active = true
			slot.part.CFrame = F(pos.X, pos.Y + 0.08, pos.Z)
			slot.part.Transparency = 0.15

			if isWetRoad then
				self:TriggerPipeOrManhole(pos, true)
			end

			local shaken = 0
			for _, pr in ipairs(props) do
				if not pr.knocked then
					local d = (pr.basePos - V(pos.X, 0, pos.Z)).Magnitude
					if d <= 34.0 then
						pr.swayVel += (1.0 - d / 34.0) * 1.6
						shaken += 1
					end
				end
			end
			return { cracksPlaced = 1, lampsShaken = shaken }
		end,
		TriggerStreetPropSweep = function(_, pos, dir, radius)
			if destroyed then
				return 0
			end
			local r2 = radius * radius
			local mag = math.max(0.01, math.sqrt(dir.X * dir.X + dir.Z * dir.Z))
			local nx, nz = dir.X / mag, dir.Z / mag
			local knockedN = 0
			for _, pr in ipairs(props) do
				if not pr.knocked then
					local dx = pr.basePos.X - pos.X
					local dz = pr.basePos.Z - pos.Z
					if (dx * dx + dz * dz) <= r2 then
						pr.knocked = true
						pr.fallDirX = nx
						pr.fallDirZ = nz
						pr.fallAlpha = 0.05
						knockedN += 1
					end
				end
			end
			return knockedN
		end,
		TriggerPipeOrManhole = function(_, pos, isWaterPipe)
			if destroyed then
				return
			end
			gCursor = (gCursor % MAX_GEYSERS) + 1
			local g = geysers[gCursor]
			g.pos = pos
			g.age = 0
			g.life = if isWaterPipe then 5.5 else 3.2
			g.isWater = isWaterPipe
			g.active = true
			g.part.Color = if isWaterPipe then rgb("bceaff") else rgb("dce4ec")
		end,
		Update = function(_, dt)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			local maxFP = DestructionConfig.TIER_BUDGETS[tier].maxFootprints

			for i, fp in ipairs(footprints) do
				if fp.active and i <= maxFP then
					fp.age += step
					if fp.age >= fp.life then
						fp.active = false
						fp.part.Transparency = 1
					elseif fp.age > fp.life * 0.7 then
						local fade = (fp.age - fp.life * 0.7) / (fp.life * 0.3)
						fp.part.Transparency = 0.15 + 0.85 * fade
					end
				elseif fp.part.Transparency < 1 then
					fp.active = false
					fp.part.Transparency = 1
				end
			end

			for _, g in ipairs(geysers) do
				if g.active then
					g.age += step
					if g.age >= g.life then
						g.active = false
						g.part.Transparency = 1
					else
						local u = g.age / g.life
						local h = (if g.isWater then 9.5 else 6.0) * math.sin(u * math.pi)
						g.part.Size = V(1.6 + u * 2.2, math.max(0.4, h), 1.6 + u * 2.2)
						g.part.CFrame = F(g.pos + V(0, h * 0.5, 0))
						g.part.Transparency = 0.35 + 0.62 * u
					end
				end
			end

			for _, pr in ipairs(props) do
				if pr.knocked then
					if pr.fallAlpha < 1.0 then
						pr.fallAlpha = math.min(1.0, pr.fallAlpha + step * 2.6)
						poseProp(pr)
					end
				elseif math.abs(pr.swayAngle) + math.abs(pr.swayVel) > 0.002 then
					local acc = -24.0 * pr.swayAngle - 3.6 * pr.swayVel
					pr.swayVel += acc * step
					pr.swayAngle = math.clamp(pr.swayAngle + pr.swayVel * step, -0.22, 0.22)
					poseProp(pr)
				end
			end
		end,
		Reset = function(self)
			blackout = false
			self.blackoutActive = false
			for _, fp in ipairs(footprints) do
				fp.active = false
				fp.age = 99
				fp.part.Transparency = 1
			end
			for _, g in ipairs(geysers) do
				g.active = false
				g.age = 99
				g.part.Transparency = 1
			end
			for _, pr in ipairs(props) do
				pr.knocked = false
				pr.fallAlpha = 0
				pr.swayAngle = 0
				pr.swayVel = 0
				poseProp(pr)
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
			local afp, kp, ag = 0, 0, 0
			for _, fp in ipairs(footprints) do if fp.active then afp += 1 end end
			for _, pr in ipairs(props) do if pr.knocked then kp += 1 end end
			for _, g in ipairs(geysers) do if g.active then ag += 1 end end
			return { activeFootprints = afp, knockedProps = kp, activeGeysers = ag, blackout = blackout }
		end,
	}

	return handle
end

return EnvironmentalFX
