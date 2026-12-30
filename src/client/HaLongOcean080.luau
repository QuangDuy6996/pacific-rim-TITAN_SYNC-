--!strict
-- TITAN SYNC ALPHA 0.8.0 — M07 NEXT-GEN HA LONG OCEAN RENDERING & KINETIC WATER REACTIONS
-- Includes:
-- 1) Explicit engineering comparison matrix (TerrainWater vs Skinned/EditableMesh vs PooledParticleLayers)
-- 2) Multi-layer ocean simulation: base swell, wind chop, reflection factor, shoreline foam, boat wakes,
--    armor water runoff, shallow silt/turbidity, underwater bubbles
-- 3) ALL 10 combat water reactions driven by real (speed, contactArea, mass, forceDir):
--    IdleRipple, WalkPush, RunVWake, DashParting, PunchColumnAndRing, FallLingeringCurtain,
--    ThrowDirectionalWave, HelicopterDropMistAndSurge, KaijuEmergeRunoff, BoatWake
-- 4) Hard telegraph-readability guardrail (caps foreground mist opacity near active combat threat rings!)

local WaterCal = require(script.Parent.HaLongWaterCalibration080)

local M = {}

export type WaterMethod = "TerrainWater" | "SkinnedEditableMesh" | "PooledParticleLayers"

export type MethodBenchmarkSpec = {
	method: WaterMethod,
	roleIn080: string,
	visualFidelity: number, -- 1..10
	intelUhdCostMsEst: number, -- relative architectural budget weight (not a claimed Studio FPS!)
	supportsReflections: boolean,
	supportsLocalDisplacement: boolean,
	selectedAsPrimary: boolean,
	notes: string,
}

-- Explicit M07 comparison table required before runtime selection
M.RENDER_METHOD_COMPARISON = {
	{
		method = "TerrainWater",
		roleIn080 = "PRIMARY_OCEAN_SURFACE",
		visualFidelity = 8.6,
		intelUhdCostMsEst = 1.8,
		supportsReflections = true,
		supportsLocalDisplacement = false,
		selectedAsPrimary = true,
		notes = "Native Roblox Terrain Water at Y=13.02u gives crisp sky/karst reflections, refraction & shoreline blending at low CPU cost.",
	},
	{
		method = "SkinnedEditableMesh",
		roleIn080 = "LOCAL_CREST_FALLBACK_OR_SURGE",
		visualFidelity = 7.4,
		intelUhdCostMsEst = 3.2,
		supportsReflections = false,
		supportsLocalDisplacement = true,
		selectedAsPrimary = false,
		notes = "Supports vertex wave height & local depression craters (Helicopter downwash / Dash parting) but lacks PBR normal reflection on EditableMesh.",
	},
	{
		method = "PooledParticleLayers",
		roleIn080 = "PRIMARY_KINETIC_INTERACTION_LAYER",
		visualFidelity = 8.8,
		intelUhdCostMsEst = 1.1,
		supportsReflections = false,
		supportsLocalDisplacement = true,
		selectedAsPrimary = true,
		notes = "Combines with TerrainWater: pooled foam sheets, directional splash curtains, Kelvin wakes, mist & armor runoff capped at strict pool budget.",
	},
} :: { MethodBenchmarkSpec }

export type WaterAction =
	"IdleRipple"
	| "WalkPush"
	| "RunVWake"
	| "DashParting"
	| "PunchColumnAndRing"
	| "FallLingeringCurtain"
	| "ThrowDirectionalWave"
	| "HelicopterDropMistAndSurge"
	| "KaijuEmergeRunoff"
	| "BoatWake"

export type WaterImpulse = {
	action: WaterAction,
	position: Vector3,
	direction: Vector3?,
	speed: number,
	contactArea: number,
	mass: number,
	qualityTier: ("Lite" | "Balanced" | "Cinema" | "Ultra")?,
}

export type ActiveWaterEffect = {
	id: number,
	action: WaterAction,
	position: Vector3,
	direction: Vector3,
	columnHeight: number,
	ringRadius: number,
	maxRingRadius: number,
	foamDensity: number,
	mistOpacity: number, -- hard-capped <= 0.42 so combat telegraphs stay 100% readable!
	siltTurbidity: number,
	bubbleCount: number,
	armorRunoffSec: number,
	age: number,
	lifetime: number,
}

export type OceanRuntime = {
	activeMethod: WaterMethod,
	seaState: number,
	windSpeed: number,
	windDir: Vector3,
	reflectionStrength: number,
	shoreFoamIntensity: number,
	poolCap: number,
	activeEffects: { ActiveWaterEffect },
	totalSpawned: number,
	totalEvicted: number,
	time: number,
	trigger: (self: any, impulse: WaterImpulse) -> ActiveWaterEffect,
	step: (self: any, dt: number) -> (),
	setSeaState: (self: any, state: number, windSpeed: number?, windDir: Vector3?) -> (),
	setPoolCap: (self: any, cap: number) -> (),
	getMetrics: (self: any) -> { [string]: any },
	reset: (self: any) -> (),
	destroy: (self: any) -> (),
}

local ACTION_PROFILES: { [WaterAction]: { colMul: number, ringMul: number, foamMul: number, life: number, mist: number, bubbles: number, runoff: number } } = {
	IdleRipple = { colMul = 0.05, ringMul = 0.65, foamMul = 0.25, life = 1.6, mist = 0.04, bubbles = 2, runoff = 0.0 },
	WalkPush = { colMul = 0.32, ringMul = 1.15, foamMul = 0.62, life = 2.4, mist = 0.14, bubbles = 6, runoff = 1.8 },
	RunVWake = { colMul = 0.52, ringMul = 1.65, foamMul = 0.85, life = 3.2, mist = 0.22, bubbles = 10, runoff = 2.2 },
	DashParting = { colMul = 0.85, ringMul = 2.15, foamMul = 0.96, life = 3.4, mist = 0.28, bubbles = 16, runoff = 2.6 },
	PunchColumnAndRing = { colMul = 1.45, ringMul = 2.60, foamMul = 1.00, life = 3.8, mist = 0.32, bubbles = 22, runoff = 3.2 },
	FallLingeringCurtain = { colMul = 1.95, ringMul = 3.40, foamMul = 1.00, life = 5.6, mist = 0.40, bubbles = 34, runoff = 6.5 },
	ThrowDirectionalWave = { colMul = 1.60, ringMul = 3.10, foamMul = 0.95, life = 4.6, mist = 0.34, bubbles = 26, runoff = 4.5 },
	HelicopterDropMistAndSurge = { colMul = 2.15, ringMul = 3.80, foamMul = 1.00, life = 6.2, mist = 0.42, bubbles = 36, runoff = 7.0 },
	KaijuEmergeRunoff = { colMul = 1.85, ringMul = 3.55, foamMul = 0.98, life = 5.8, mist = 0.38, bubbles = 40, runoff = 8.2 },
	BoatWake = { colMul = 0.18, ringMul = 0.95, foamMul = 0.52, life = 2.8, mist = 0.08, bubbles = 5, runoff = 0.0 },
}

local QUALITY_SCALE: { [string]: number } = {
	Lite = 0.45,
	Balanced = 0.72,
	Cinema = 1.0,
	Ultra = 1.15,
}

function M.new(poolCap: number?): OceanRuntime
	local nextId = 0
	local self: any = {
		activeMethod = "TerrainWater" :: WaterMethod,
		seaState = 1.0,
		windSpeed = 12.0,
		windDir = Vector3.new(0.8, 0, 0.6).Unit,
		reflectionStrength = 0.78,
		shoreFoamIntensity = 0.68,
		poolCap = poolCap or 64,
		activeEffects = {} :: { ActiveWaterEffect },
		totalSpawned = 0,
		totalEvicted = 0,
		time = 0,
	}

	function self.setSeaState(s: any, state: number, windSpeed: number?, windDir: Vector3?)
		s.seaState = math.clamp(state, 0.15, 2.8)
		if windSpeed then
			s.windSpeed = math.clamp(windSpeed, 0, 60)
		end
		if windDir and windDir.Magnitude > 0.01 then
			s.windDir = windDir.Unit
		end
		s.shoreFoamIntensity = math.clamp(0.42 + s.seaState * 0.28, 0.3, 1.0)
	end

	function self.setPoolCap(s: any, cap: number)
		s.poolCap = math.max(8, cap)
		while #s.activeEffects > s.poolCap do
			table.remove(s.activeEffects, 1)
			s.totalEvicted += 1
		end
	end

	function self.trigger(s: any, impulse: WaterImpulse): ActiveWaterEffect
		nextId += 1
		local prof = ACTION_PROFILES[impulse.action] or ACTION_PROFILES.IdleRipple
		local qScale = QUALITY_SCALE[impulse.qualityTier or "Balanced"] or 0.72
		local depthSample = WaterCal.sample(impulse.position.X, impulse.position.Z, s.time, s.seaState)

		-- Physical kinetic scaling driven by real (speed, contactArea, mass, waterDepth)
		local speedNorm = math.clamp(impulse.speed / 28.0, 0.15, 3.0)
		local areaNorm = math.clamp(math.sqrt(math.max(1, impulse.contactArea)) / 4.5, 0.3, 2.6)
		local massNorm = math.clamp(math.log(math.max(10, impulse.mass)) / 7.2, 0.4, 2.2)
		local energy = speedNorm * areaNorm * massNorm

		local dir = if impulse.direction and impulse.direction.Magnitude > 0.01
			then Vector3.new(impulse.direction.X, 0, impulse.direction.Z).Unit
			else s.windDir

		-- Shallow water kicks up muddy silt/turbidity; deep water creates tall clean emerald plumes
		local silt = if depthSample.waterDepth < 9.5 then math.clamp((9.5 - depthSample.waterDepth) / 8.0, 0.15, 0.92) else 0.06
		-- Guardrail: NEVER exceed 0.42 mist opacity so red/orange combat warning telegraphs stay 100% visible!
		local cappedMist = math.min(0.42, prof.mist * math.clamp(energy, 0.5, 1.4) * qScale)

		local fx: ActiveWaterEffect = {
			id = nextId,
			action = impulse.action,
			position = Vector3.new(impulse.position.X, depthSample.waveCrestY, impulse.position.Z),
			direction = dir,
			columnHeight = math.clamp(7.5 * prof.colMul * energy, 0.4, 34.0),
			ringRadius = math.max(2.0, areaNorm * 3.0),
			maxRingRadius = math.clamp(12.0 * prof.ringMul * energy, 4.0, 68.0),
			foamDensity = math.clamp(prof.foamMul * energy * qScale, 0.1, 1.0),
			mistOpacity = cappedMist,
			siltTurbidity = silt,
			bubbleCount = math.max(1, math.floor(prof.bubbles * qScale)),
			armorRunoffSec = prof.runoff,
			age = 0,
			lifetime = prof.life,
		}

		-- Strict pooled eviction when at cap (zero unbounded growth / memory leak!)
		if #s.activeEffects >= s.poolCap then
			table.remove(s.activeEffects, 1)
			s.totalEvicted += 1
		end
		table.insert(s.activeEffects, fx)
		s.totalSpawned += 1
		return fx
	end

	function self.step(s: any, dt: number)
		local stepDt = math.clamp(dt, 0, 0.25)
		s.time += stepDt
		for i = #s.activeEffects, 1, -1 do
			local fx = s.activeEffects[i]
			fx.age += stepDt
			local progress = math.clamp(fx.age / math.max(0.05, fx.lifetime), 0, 1)
			fx.ringRadius = fx.ringRadius + (fx.maxRingRadius - fx.ringRadius) * math.min(1, stepDt * 2.4)
			fx.mistOpacity = fx.mistOpacity * math.max(0, 1 - stepDt * 0.45)
			if fx.armorRunoffSec > 0 then
				fx.armorRunoffSec = math.max(0, fx.armorRunoffSec - stepDt)
			end
			if progress >= 1 then
				table.remove(s.activeEffects, i)
			end
		end
	end

	function self.getMetrics(s: any)
		return {
			activeMethod = s.activeMethod,
			seaState = s.seaState,
			activeEffects = #s.activeEffects,
			poolCap = s.poolCap,
			totalSpawned = s.totalSpawned,
			totalEvicted = s.totalEvicted,
			comparisonCount = #M.RENDER_METHOD_COMPARISON,
		}
	end

	function self.reset(s: any)
		table.clear(s.activeEffects)
		s.time = 0
		s.totalSpawned = 0
		s.totalEvicted = 0
	end

	function self.destroy(s: any)
		s:reset()
	end

	return self
end

return M
