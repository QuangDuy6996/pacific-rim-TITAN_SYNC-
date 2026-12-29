--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07)
-- Module 02/10: WeldingFX.luau
-- 7-Layer Physics-Driven Industrial Welding FX (Section 09 + REF_03_Welding.png):
--   Layer 1: Incandescent White-Blue Arc Core
--   Layer 2: Fast Upper Burst Spark Streaks
--   Layer 3: Long Gravity-Arcing Spark Cascade (p = p0 + v0*t + 0.5*g*t^2)
--   Layer 4: Secondary Floor-Bounce Sparks (hits catwalk/floor levels!)
--   Layer 5: Rising Translucent Backlit Smoke / Steam Plumes
--   Layer 6: Flickering Warm Orange Welding PointLight
--   Layer 7: Cooling Orange-Red Glowing Weld Seam Spot
-- 4 Presets (SmallRepair, StandardWelding, HeavyRepair, ArmorReplacement) + 4 Distance LOD tiers (2m, 10m, 30m, 80m)
-- 100% Pre-Allocated Object Pool (ZERO Instance.new during Update/Start/Stop!).

local WeldingFX = {}

export type WeldPreset = "SmallRepair" | "StandardWelding" | "HeavyRepair" | "ArmorReplacement"
export type QualityTier = "Cinema" | "Balanced" | "Lite"

export type WeldingFXHandle = {
	active: boolean,
	preset: WeldPreset,
	root: Instance,
	Start: (self: WeldingFXHandle, position: Vector3, normal: Vector3?, preset: WeldPreset?, duration: number?) -> (),
	BurstLockSpark: (self: WeldingFXHandle, position: Vector3) -> (),
	SetTarget: (self: WeldingFXHandle, position: Vector3, normal: Vector3?) -> (),
	SetQuality: (self: WeldingFXHandle, quality: QualityTier, reduceFx: boolean?) -> (),
	Stop: (self: WeldingFXHandle) -> (),
	Update: (self: WeldingFXHandle, dt: number, cameraPos: Vector3?) -> (),
	Reset: (self: WeldingFXHandle) -> (),
	Destroy: (self: WeldingFXHandle) -> (),
	GetStats: (self: WeldingFXHandle) -> {
		active: boolean,
		pooledParts: number,
		visibleSparks: number,
		lodTier: number,
		heatGlow: number,
	},
}

type SparkSlot = {
	part: Part,
	pos: Vector3,
	vel: Vector3,
	age: number,
	life: number,
	bounced: boolean,
	isFast: boolean,
}

type SmokeSlot = {
	part: Part,
	pos: Vector3,
	age: number,
	life: number,
	driftX: number,
	driftZ: number,
}

local V, F = Vector3.new, CFrame.new
local rgb = Color3.fromHex
local GRAVITY = V(0, -34.0, 0) -- Roblox Y-up gravity (studs/s^2)
local MAX_SPARKS = 44
local MAX_SMOKE = 8

local PRESET_CFG: { [WeldPreset]: { sparkRatio: number, speed: number, lightB: number, heatDecay: number } } = {
	SmallRepair = { sparkRatio = 0.38, speed = 11.0, lightB = 2.6, heatDecay = 1.6 },
	StandardWelding = { sparkRatio = 0.72, speed = 16.5, lightB = 4.2, heatDecay = 1.1 },
	HeavyRepair = { sparkRatio = 1.00, speed = 22.0, lightB = 5.8, heatDecay = 0.75 },
	ArmorReplacement = { sparkRatio = 0.55, speed = 14.0, lightB = 3.4, heatDecay = 1.25 },
}

local function makePoolPart(parent: Instance, name: string, size: Vector3, color: Color3, mat: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat
	p.Color = color
	p.Size = size
	p.CFrame = F(0, -400, 0)
	p.Transparency = 1
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

function WeldingFX.new(parent: Instance, quality: QualityTier?): WeldingFXHandle
	local folder = Instance.new("Folder")
	folder.Name = "HangarV3_WeldingFX_Pool"
	folder.Parent = parent

	local tier: QualityTier = quality or "Balanced"
	local reduceFx = false
	local curPreset: WeldPreset = "StandardWelding"
	local active = false
	local destroyed = false
	local timeLeft = 0.0
	local clock = 0.0
	local seed = 1337
	local arcPos = V(-6.4, 21.0, -1.2)
	local arcNormal = V(-1, 0.1, -0.35).Unit
	local heatGlow = 0.0
	local curLod = 1
	local visibleCount = 0

	-- Deterministic LCG so Lune tests & headless runs behave identically without os.clock/math.random mutation!
	local function nextRand(): number
		seed = (seed * 1664525 + 1013904223) % 4294967296
		return seed / 4294967296
	end

	-- Layer 1: Incandescent Arc Core + Layer 6: Flickering Warm Orange Welding PointLight
	local arcCore = makePoolPart(folder, "Weld_ArcCore", V(0.45, 0.45, 0.45), rgb("e4f4ff"), Enum.Material.Neon, Enum.PartType.Ball)
	local arcLight = Instance.new("PointLight")
	arcLight.Name = "Weld_FlickerLight"
	arcLight.Color = rgb("ff7418")
	arcLight.Range = 28
	arcLight.Brightness = 0
	arcLight.Shadows = false
	arcLight.Parent = arcCore

	-- Layer 7: Cooling Hot Metal Weld Spot
	local heatSpot = makePoolPart(folder, "Weld_HeatSpot", V(0.75, 0.75, 0.18), rgb("ff4408"), Enum.Material.Neon, Enum.PartType.Ball)

	-- Layers 2, 3, 4: Pre-allocated Ballistic Spark Streak Pool (44 parts)
	local sparks: { SparkSlot } = {}
	for i = 1, MAX_SPARKS do
		local p = makePoolPart(folder, "WeldSpark_" .. tostring(i), V(0.07, 0.07, 0.75), rgb("ffbc38"), Enum.Material.Neon)
		table.insert(sparks, {
			part = p,
			pos = V(0, -400, 0),
			vel = V(0, 0, 0),
			age = 99,
			life = 0.8,
			bounced = false,
			isFast = i <= 14,
		})
	end

	-- Layer 5: Rising Translucent Backlit Smoke Plumes (8 parts)
	local smokes: { SmokeSlot } = {}
	for i = 1, MAX_SMOKE do
		local p = makePoolPart(folder, "WeldSmoke_" .. tostring(i), V(1.8, 1.8, 1.8), rgb("9fb8cc"), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		table.insert(smokes, {
			part = p,
			pos = V(0, -400, 0),
			age = 99,
			life = 2.4,
			driftX = 0,
			driftZ = 0,
		})
	end

	local function respawnSpark(slot: SparkSlot, speedScale: number)
		local rx = (nextRand() - 0.5) * 2.0
		local ry = (nextRand() - 0.15) * 1.4
		local rz = (nextRand() - 0.5) * 2.0
		local dir = (arcNormal * 0.9 + V(rx * 0.85, ry * 0.65, rz * 0.85)).Unit
		local spd = speedScale * (if slot.isFast then (0.95 + nextRand() * 0.55) else (0.45 + nextRand() * 0.6))
		slot.pos = arcPos
		slot.vel = dir * spd
		slot.age = 0
		slot.life = if slot.isFast then (0.35 + nextRand() * 0.35) else (0.9 + nextRand() * 0.75)
		slot.bounced = false
	end

	local function respawnSmoke(slot: SmokeSlot)
		slot.pos = arcPos + V((nextRand() - 0.5) * 0.6, 0.35, (nextRand() - 0.5) * 0.6)
		slot.age = 0
		slot.life = 1.8 + nextRand() * 1.2
		slot.driftX = (nextRand() - 0.5) * 1.1
		slot.driftZ = (nextRand() - 0.5) * 1.1
	end

	local function hideAll()
		arcCore.Transparency = 1
		arcLight.Brightness = 0
		heatSpot.Transparency = 1
		for _, s in ipairs(sparks) do
			s.age = 99
			s.part.Transparency = 1
			s.part.CFrame = F(0, -400, 0)
		end
		for _, sm in ipairs(smokes) do
			sm.age = 99
			sm.part.Transparency = 1
			sm.part.CFrame = F(0, -400, 0)
		end
		visibleCount = 0
		heatGlow = 0
	end

	local handle: WeldingFXHandle = {
		active = false,
		preset = curPreset,
		root = folder,
		Start = function(self, position, normal, preset, duration)
			if destroyed then
				return
			end
			arcPos = position
			if normal and normal.Magnitude > 0.001 then
				arcNormal = normal.Unit
			end
			if preset and PRESET_CFG[preset] then
				curPreset = preset
				self.preset = preset
			end
			active = true
			self.active = true
			timeLeft = duration or 9999
			heatGlow = 1.0
		end,
		BurstLockSpark = function(_, position)
			if destroyed then
				return
			end
			arcPos = position
			heatGlow = math.max(heatGlow, 0.55)
			local burstN = if reduceFx or tier == "Lite" then 6 else 12
			for i = 1, math.min(burstN, MAX_SPARKS) do
				respawnSpark(sparks[i], 13.0)
			end
		end,
		SetTarget = function(_, position, normal)
			arcPos = position
			if normal and normal.Magnitude > 0.001 then
				arcNormal = normal.Unit
			end
		end,
		SetQuality = function(_, nextQuality, nextReduceFx)
			tier = nextQuality
			if nextReduceFx ~= nil then
				reduceFx = nextReduceFx
			end
		end,
		Stop = function(self)
			active = false
			self.active = false
			timeLeft = 0
		end,
		Update = function(self, dt, cameraPos)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			clock += step
			if active and timeLeft > 0 then
				timeLeft -= step
				if timeLeft <= 0 then
					active = false
					self.active = false
				end
			end

			-- Distance LOD calculation (Section 09: 2m / 10m / 30m / 80m -> mapped to studs!)
			local dist = if cameraPos then (cameraPos - arcPos).Magnitude else 18.0
			local lodMul = 1.0
			if dist <= 12 then
				curLod = 1
				lodMul = 1.0
			elseif dist <= 38 then
				curLod = 2
				lodMul = 0.72
			elseif dist <= 90 then
				curLod = 3
				lodMul = 0.40
			else
				curLod = 4
				lodMul = 0.12
			end

			local tierMul = if tier == "Cinema" then 1.0 elseif tier == "Balanced" then 0.72 else 0.38
			if reduceFx then
				tierMul *= 0.45
			end

			local cfg = PRESET_CFG[curPreset]
			local allowedSparks = math.max(2, math.floor(MAX_SPARKS * cfg.sparkRatio * lodMul * tierMul + 0.5))

			-- Layer 1 & Layer 6: Arc Core + Flickering Orange Light
			if active and curLod <= 3 then
				local flicker = if reduceFx then 0.85 else (0.72 + 0.28 * math.sin(clock * 47.0) * math.cos(clock * 19.0))
				local pulse = 0.34 + 0.16 * flicker
				arcCore.Size = V(pulse, pulse, pulse)
				arcCore.CFrame = F(arcPos)
				arcCore.Transparency = 0.05
				arcLight.Brightness = cfg.lightB * flicker * tierMul
				arcLight.Range = if tier == "Lite" then 18 else 30
				heatGlow = math.min(1.0, heatGlow + step * 3.5)
			else
				arcCore.Transparency = 1
				arcLight.Brightness = 0
				heatGlow = math.max(0.0, heatGlow - step * cfg.heatDecay)
			end

			-- Layer 7: Glowing Hot Weld Spot cooling down naturally after weld ends
			if heatGlow > 0.02 then
				heatSpot.CFrame = F(arcPos - arcNormal * 0.08)
				heatSpot.Transparency = 1.0 - heatGlow * 0.85
				heatSpot.Color = Color3.new(1.0, 0.14 + 0.38 * heatGlow, 0.02 + 0.08 * heatGlow)
			else
				heatSpot.Transparency = 1
			end

			-- Layers 2, 3, 4: Ballistic Spark Streaks + Secondary Floor-Bounce Sparks!
			visibleCount = 0
			local deckFloorY = math.max(0.2, math.floor((arcPos.Y - 4.2) / 4.6) * 4.6)
			for i, slot in ipairs(sparks) do
				if slot.age >= slot.life then
					if active and i <= allowedSparks then
						respawnSpark(slot, cfg.speed)
					else
						slot.part.Transparency = 1
					end
				end
				if slot.age < slot.life then
					slot.age += step
					slot.vel += GRAVITY * step
					local nextPos = slot.pos + slot.vel * step

					-- Layer 4: Secondary Floor/Catwalk Bounce!
					if not slot.bounced and nextPos.Y <= deckFloorY then
						slot.bounced = true
						nextPos = V(nextPos.X, deckFloorY + 0.05, nextPos.Z)
						slot.vel = V(slot.vel.X * 0.55, math.abs(slot.vel.Y) * 0.38, slot.vel.Z * 0.55)
					end

					slot.pos = nextPos
					local u = math.clamp(slot.age / slot.life, 0, 1)
					local vMag = math.max(0.5, slot.vel.Magnitude)
					local streakLen = math.clamp(0.18 + vMag * 0.032, 0.20, 1.15) * (1.0 - u * 0.45)
					slot.part.Size = V(0.055, 0.055, streakLen)
					slot.part.CFrame = CFrame.lookAt(slot.pos, slot.pos + slot.vel)
					slot.part.Transparency = 0.08 + u * 0.88
					if u < 0.18 then
						slot.part.Color = rgb("fff0c8")
					elseif u < 0.55 then
						slot.part.Color = rgb("ffab24")
					else
						slot.part.Color = rgb("ff4b0a")
					end
					visibleCount += 1
				end
			end

			-- Layer 5: Translucent Rising Backlit Smoke Plumes (disabled on LOD4 / Lite)
			local allowedSmoke = if (tier == "Lite" or curLod >= 3) then 0 else math.floor(MAX_SMOKE * tierMul)
			for i, sm in ipairs(smokes) do
				if sm.age >= sm.life then
					if active and i <= allowedSmoke then
						respawnSmoke(sm)
					else
						sm.part.Transparency = 1
					end
				end
				if sm.age < sm.life then
					sm.age += step
					local u = math.clamp(sm.age / sm.life, 0, 1)
					sm.pos += V(sm.driftX * step, (1.8 + 0.8 * u) * step, sm.driftZ * step)
					local sc = 0.75 + u * 2.4
					sm.part.Size = V(sc, sc, sc)
					sm.part.CFrame = F(sm.pos)
					sm.part.Transparency = 0.82 + 0.17 * u
				end
			end
		end,
		Reset = function(self)
			active = false
			self.active = false
			timeLeft = 0
			clock = 0
			hideAll()
		end,
		Destroy = function(self)
			if destroyed then
				return
			end
			destroyed = true
			active = false
			self.active = false
			folder:Destroy()
		end,
		GetStats = function(_)
			return {
				active = active,
				pooledParts = MAX_SPARKS + MAX_SMOKE + 2,
				visibleSparks = visibleCount,
				lodTier = curLod,
				heatGlow = heatGlow,
			}
		end,
	}

	return handle
end

return WeldingFX
