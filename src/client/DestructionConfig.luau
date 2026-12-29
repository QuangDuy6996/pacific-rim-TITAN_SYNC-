--!strict
-- TITAN SYNC — WORLD050 LIVING CITIES & LARGE-SCALE DESTRUCTION (M16)
-- DestructionConfig.luau: Authoritative 5-State Destruction (STATE 0..4), 6 Hit Zones,
-- 5 Structural Material Response Profiles (Glass, Concrete, Brick, Steel, Limestone),
-- Momentum Impulse Thresholds & Lite/Balanced/Cinema Budgets!

local DestructionConfig = {}

export type DestructionState = number -- 0=INTACT, 1=DAMAGED, 2=HEAVY_DAMAGE, 3=PARTIAL_COLLAPSE, 4=COLLAPSED
export type HitZone = "Base" | "Mid" | "Upper" | "Roof" | "Glass" | "Corner"
export type MaterialKind = "GlassCurtain" | "ReinforcedConcrete" | "BrickMasonry" | "SteelFrame" | "LimestoneKarst"
export type QualityTier = "Lite" | "Balanced" | "Cinema"

export type StateSpec = {
	id: DestructionState,
	name: string,
	minDamage: number, -- 0..100
	heightScale: number,
	tiltDeg: number,
	collisionActive: boolean,
	lightsRatio: number,
	smokeLevel: number,
	fireChance: number,
	debrisBurst: number,
}

export type MaterialProfile = {
	kind: MaterialKind,
	strength: number, -- multiplier on damage resistance
	dustColorHex: string,
	debrisColorHex: string,
	glassShards: boolean,
	sparks: boolean,
	fireAllowed: boolean,
	waterSplashOnFall: boolean,
}

export type TierBudget = {
	maxVehicles: number,
	maxDebris: number,
	maxFires: number,
	maxSmoke: number,
	maxFootprints: number,
	maxLightFlashes: number,
	cullDistance: number,
	detailedTrafficDist: number,
	targetFpsNote: string,
}

DestructionConfig.STATES = {
	[0] = { id = 0, name = "INTACT", minDamage = 0, heightScale = 1.00, tiltDeg = 0, collisionActive = true, lightsRatio = 1.0, smokeLevel = 0.0, fireChance = 0.0, debrisBurst = 0 },
	[1] = { id = 1, name = "DAMAGED", minDamage = 18, heightScale = 0.98, tiltDeg = 0, collisionActive = true, lightsRatio = 0.72, smokeLevel = 0.25, fireChance = 0.05, debrisBurst = 6 },
	[2] = { id = 2, name = "HEAVY_DAMAGE", minDamage = 46, heightScale = 0.92, tiltDeg = 2.5, collisionActive = true, lightsRatio = 0.35, smokeLevel = 0.65, fireChance = 0.35, debrisBurst = 14 },
	[3] = { id = 3, name = "PARTIAL_COLLAPSE", minDamage = 74, heightScale = 0.66, tiltDeg = 20.0, collisionActive = true, lightsRatio = 0.10, smokeLevel = 0.90, fireChance = 0.55, debrisBurst = 22 },
	[4] = { id = 4, name = "COLLAPSED", minDamage = 100, heightScale = 0.16, tiltDeg = 0, collisionActive = false, lightsRatio = 0.0, smokeLevel = 1.0, fireChance = 0.45, debrisBurst = 28 },
} :: { [number]: StateSpec }

DestructionConfig.MATERIALS = {
	GlassCurtain = {
		kind = "GlassCurtain",
		strength = 0.90,
		dustColorHex = "8ea0b2",
		debrisColorHex = "628cb0",
		glassShards = true,
		sparks = true,
		fireAllowed = true,
		waterSplashOnFall = false,
	},
	ReinforcedConcrete = {
		kind = "ReinforcedConcrete",
		strength = 1.25,
		dustColorHex = "8c8a84",
		debrisColorHex = "575550",
		glassShards = false,
		sparks = false,
		fireAllowed = true,
		waterSplashOnFall = false,
	},
	BrickMasonry = {
		kind = "BrickMasonry",
		strength = 0.82,
		dustColorHex = "8e6352",
		debrisColorHex = "6e3628",
		glassShards = true,
		sparks = false,
		fireAllowed = true,
		waterSplashOnFall = false,
	},
	SteelFrame = {
		kind = "SteelFrame",
		strength = 1.45,
		dustColorHex = "6a727a",
		debrisColorHex = "2b3440",
		glassShards = false,
		sparks = true,
		fireAllowed = false,
		waterSplashOnFall = false,
	},
	LimestoneKarst = {
		kind = "LimestoneKarst",
		strength = 1.55,
		dustColorHex = "a6a8a2",
		debrisColorHex = "666963",
		glassShards = false,
		sparks = false,
		fireAllowed = false, -- Karst limestone NEVER catches fire!
		waterSplashOnFall = true,
	},
} :: { [MaterialKind]: MaterialProfile }

DestructionConfig.ZONE_MULT = {
	Base = 1.35, -- Hitting foundation triggers progressive structural collapse faster!
	Mid = 1.05,
	Upper = 0.85,
	Roof = 0.70,
	Glass = 1.20,
	Corner = 1.25,
} :: { [HitZone]: number }

DestructionConfig.TIER_BUDGETS = {
	Lite = {
		maxVehicles = 24,
		maxDebris = 28,
		maxFires = 4,
		maxSmoke = 8,
		maxFootprints = 8,
		maxLightFlashes = 2,
		cullDistance = 260,
		detailedTrafficDist = 80,
		targetFpsNote = "Target 30 FPS (Mobile / low-end — requires Studio Live Profiler verification)",
	},
	Balanced = {
		maxVehicles = 56,
		maxDebris = 56,
		maxFires = 8,
		maxSmoke = 16,
		maxFootprints = 14,
		maxLightFlashes = 4,
		cullDistance = 420,
		detailedTrafficDist = 140,
		targetFpsNote = "Target 45 FPS (i5-12450H / Intel UHD — requires Studio Live Profiler verification)",
	},
	Cinema = {
		maxVehicles = 108,
		maxDebris = 96,
		maxFires = 14,
		maxSmoke = 24,
		maxFootprints = 22,
		maxLightFlashes = 6,
		cullDistance = 680,
		detailedTrafficDist = 220,
		targetFpsNote = "Target 60 FPS (capable PC — requires Studio Live Profiler verification)",
	},
} :: { [QualityTier]: TierBudget }

-- Compute physical damage delta from relative impact velocity, nominal mech/kaiju mass (0.8..2.0), zone & material!
function DestructionConfig.ComputeDamage(
	relSpeed: number,
	mass: number,
	zone: HitZone,
	material: MaterialKind
): number
	local spd = math.clamp(relSpeed, 0, 180)
	local m = math.clamp(mass, 0.4, 3.0)
	local zMul = DestructionConfig.ZONE_MULT[zone] or 1.0
	local prof = DestructionConfig.MATERIALS[material] or DestructionConfig.MATERIALS.ReinforcedConcrete
	-- Non-linear kinetic energy transfer so light shoulder scrapes chip glass, while knockback throws collapse buildings!
	local raw = (spd * 0.62 + (spd * spd) * 0.0055) * m * zMul
	return math.clamp(raw / prof.strength, 0, 100)
end

function DestructionConfig.DamageToState(damage: number): DestructionState
	if damage >= 100 then
		return 4
	elseif damage >= 74 then
		return 3
	elseif damage >= 46 then
		return 2
	elseif damage >= 18 then
		return 1
	end
	return 0
end

function DestructionConfig.InferZone(hitPos: Vector3, bCenter: Vector3, bSize: Vector3): HitZone
	local relY = (hitPos.Y - (bCenter.Y - bSize.Y * 0.5)) / math.max(1.0, bSize.Y)
	local relX = math.abs(hitPos.X - bCenter.X) / math.max(1.0, bSize.X * 0.5)
	local relZ = math.abs(hitPos.Z - bCenter.Z) / math.max(1.0, bSize.Z * 0.5)
	if relY >= 0.90 then
		return "Roof"
	elseif relY <= 0.24 then
		return "Base"
	elseif relX > 0.78 and relZ > 0.78 then
		return "Corner"
	elseif relY >= 0.62 then
		return "Upper"
	end
	return "Mid"
end

return DestructionConfig
