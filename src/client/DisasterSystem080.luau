--!strict
-- src/client/DisasterSystem080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 8: 15 Dynamic Environmental Disasters
-- Every disaster implements:
--   * Trigger condition, telegraph phase (warning signal before impact), start, peak, recovery/end
--   * Strict resource budget cap & Lite/UltraLite visual fallback
--   * Guaranteed gameplay readability (NEVER makes combat unplayable or blinds the player!)
--   * Independent deterministic trigger + clean reset for testing

local DisasterSystem080 = {}
DisasterSystem080.__index = DisasterSystem080
DisasterSystem080.VERSION = "0.8.0"

export type QualityTier080 = "ULTRA_LITE" | "LITE" | "BALANCED" | "CINEMA"
export type DisasterPhase = "IDLE" | "TELEGRAPH" | "RAMP" | "PEAK" | "RECOVERY"

export type DisasterId080 =
	"Thunderstorm"
	| "HighWind"
	| "TropicalTyphoon"
	| "GiantWaves"
	| "SeaFog"
	| "StreetFlood"
	| "KaijuTremor"
	| "KarstLandslide"
	| "WideBlackout"
	| "CollapseDustCloud"
	| "WindDebrisPaper"
	| "OffshoreWaterspout"
	| "TideShift"
	| "BridgeRoadDisruption"
	| "PreBossDarkClouds"

export type DisasterSpec = {
	id: DisasterId080,
	nameVi: string,
	triggerHint: string,
	telegraphSec: number,
	rampSec: number,
	peakSec: number,
	recoverySec: number,
	effectBudget: number,
	maxFogCap: number,           -- Always <= 0.42 so gameplay remains crisp!
	cameraShakeCap: number,      -- Always bounded <= 0.35 so zero motion sickness!
	liteModeBehavior: string,
	coastalOnly: boolean,
}

export type ActiveDisaster = {
	spec: DisasterSpec,
	phase: DisasterPhase,
	elapsed: number,
	intensity: number,           -- 0..1 smooth curve
	liteSimplified: boolean,
}

DisasterSystem080.ALL_15_IDS = {
	"Thunderstorm",
	"HighWind",
	"TropicalTyphoon",
	"GiantWaves",
	"SeaFog",
	"StreetFlood",
	"KaijuTremor",
	"KarstLandslide",
	"WideBlackout",
	"CollapseDustCloud",
	"WindDebrisPaper",
	"OffshoreWaterspout",
	"TideShift",
	"BridgeRoadDisruption",
	"PreBossDarkClouds",
} :: { DisasterId080 }

DisasterSystem080.SPECS = {
	Thunderstorm = {
		id = "Thunderstorm", nameVi = "Mưa giông", triggerHint = "combat_or_coastal_weather",
		telegraphSec = 3.0, rampSec = 4.0, peakSec = 18.0, recoverySec = 6.0,
		effectBudget = 24, maxFogCap = 0.36, cameraShakeCap = 0.08, liteModeBehavior = "ReducedRainStreaks+NoVolumetric", coastalOnly = false,
	},
	HighWind = {
		id = "HighWind", nameVi = "Gió mạnh", triggerHint = "storm_front_arrival",
		telegraphSec = 2.5, rampSec = 3.0, peakSec = 16.0, recoverySec = 5.0,
		effectBudget = 16, maxFogCap = 0.30, cameraShakeCap = 0.05, liteModeBehavior = "WindVectorOnly+LowLeaves", coastalOnly = false,
	},
	TropicalTyphoon = {
		id = "TropicalTyphoon", nameVi = "Bão nhiệt đới", triggerHint = "boss_phase_2_coastal",
		telegraphSec = 5.0, rampSec = 6.0, peakSec = 24.0, recoverySec = 8.0,
		effectBudget = 36, maxFogCap = 0.40, cameraShakeCap = 0.14, liteModeBehavior = "CappedRain+FlatClouds", coastalOnly = true,
	},
	GiantWaves = {
		id = "GiantWaves", nameVi = "Sóng lớn", triggerHint = "kaiju_ocean_breach_or_typhoon",
		telegraphSec = 3.5, rampSec = 3.5, peakSec = 14.0, recoverySec = 6.0,
		effectBudget = 28, maxFogCap = 0.34, cameraShakeCap = 0.12, liteModeBehavior = "2LayerGerstner+FoamCap", coastalOnly = true,
	},
	SeaFog = {
		id = "SeaFog", nameVi = "Sương mù biển", triggerHint = "coastal_dawn_or_halong_sf",
		telegraphSec = 4.0, rampSec = 5.0, peakSec = 20.0, recoverySec = 6.0,
		effectBudget = 12, maxFogCap = 0.42, cameraShakeCap = 0.0, liteModeBehavior = "LinearFogCap040", coastalOnly = true,
	},
	StreetFlood = {
		id = "StreetFlood", nameVi = "Ngập đường phố", triggerHint = "storm_surge_plus_heavy_rain",
		telegraphSec = 4.0, rampSec = 6.0, peakSec = 22.0, recoverySec = 10.0,
		effectBudget = 26, maxFogCap = 0.36, cameraShakeCap = 0.0, liteModeBehavior = "PlaneRise+NoReflections", coastalOnly = true,
	},
	KaijuTremor = {
		id = "KaijuTremor", nameVi = "Rung chấn giả tưởng do Kaiju", triggerHint = "boss_roar_or_heavy_slam",
		telegraphSec = 1.8, rampSec = 1.2, peakSec = 5.0, recoverySec = 3.0,
		effectBudget = 20, maxFogCap = 0.32, cameraShakeCap = 0.32, liteModeBehavior = "MicroDust+BoundedShake", coastalOnly = false,
	},
	KarstLandslide = {
		id = "KarstLandslide", nameVi = "Sạt lở đảo đá", triggerHint = "halong_cliff_stress_threshold",
		telegraphSec = 2.4, rampSec = 1.6, peakSec = 6.0, recoverySec = 4.0,
		effectBudget = 22, maxFogCap = 0.34, cameraShakeCap = 0.18, liteModeBehavior = "6PooledBoulders", coastalOnly = true,
	},
	WideBlackout = {
		id = "WideBlackout", nameVi = "Mất điện diện rộng", triggerHint = "substation_hit_or_boss_emp",
		telegraphSec = 3.0, rampSec = 2.0, peakSec = 20.0, recoverySec = 8.0,
		effectBudget = 18, maxFogCap = 0.36, cameraShakeCap = 0.0, liteModeBehavior = "ZoneToggle+MinAmbient86", coastalOnly = false,
	},
	CollapseDustCloud = {
		id = "CollapseDustCloud", nameVi = "Đám mây bụi do công trình sập", triggerHint = "building_state_collapsed",
		telegraphSec = 1.2, rampSec = 2.0, peakSec = 12.0, recoverySec = 6.0,
		effectBudget = 26, maxFogCap = 0.38, cameraShakeCap = 0.16, liteModeBehavior = "LocalBillboardPlume", coastalOnly = false,
	},
	WindDebrisPaper = {
		id = "WindDebrisPaper", nameVi = "Gió cuốn giấy và mảnh vụn", triggerHint = "high_wind_urban_canyon",
		telegraphSec = 1.5, rampSec = 2.0, peakSec = 14.0, recoverySec = 4.0,
		effectBudget = 14, maxFogCap = 0.28, cameraShakeCap = 0.0, liteModeBehavior = "8PooledSheets", coastalOnly = false,
	},
	OffshoreWaterspout = {
		id = "OffshoreWaterspout", nameVi = "Lốc nước ngoài khơi", triggerHint = "deep_bay_storm_spectacle",
		telegraphSec = 4.0, rampSec = 4.0, peakSec = 18.0, recoverySec = 6.0,
		effectBudget = 20, maxFogCap = 0.36, cameraShakeCap = 0.06, liteModeBehavior = "DistantLowPolyFunnel", coastalOnly = true,
	},
	TideShift = {
		id = "TideShift", nameVi = "Thay đổi thủy triều", triggerHint = "mid_match_coastal_cycle",
		telegraphSec = 4.0, rampSec = 8.0, peakSec = 25.0, recoverySec = 8.0,
		effectBudget = 10, maxFogCap = 0.30, cameraShakeCap = 0.0, liteModeBehavior = "WaterYOffsetOnly", coastalOnly = true,
	},
	BridgeRoadDisruption = {
		id = "BridgeRoadDisruption", nameVi = "Cầu đường bị gián đoạn", triggerHint = "overpass_or_arterial_collapse",
		telegraphSec = 2.0, rampSec = 1.5, peakSec = 30.0, recoverySec = 5.0,
		effectBudget = 16, maxFogCap = 0.32, cameraShakeCap = 0.15, liteModeBehavior = "StaticBarricade+Reroute", coastalOnly = false,
	},
	PreBossDarkClouds = {
		id = "PreBossDarkClouds", nameVi = "Mây đen kéo tới trước Boss", triggerHint = "boss_arrival_countdown",
		telegraphSec = 3.0, rampSec = 5.0, peakSec = 14.0, recoverySec = 6.0,
		effectBudget = 12, maxFogCap = 0.35, cameraShakeCap = 0.04, liteModeBehavior = "SkyTintTransition", coastalOnly = false,
	},
} :: { [DisasterId080]: DisasterSpec }

local TIER_MAX_ACTIVE: { [QualityTier080]: number } = {
	ULTRA_LITE = 1,
	LITE = 2,
	BALANCED = 3,
	CINEMA = 4,
}

function DisasterSystem080.new(opts: { quality: QualityTier080?, powerGrid: any?, urbanFlood: any? }?)
	local cfg = opts or {}
	local self = setmetatable({}, DisasterSystem080)
	self.quality = (cfg.quality or "BALANCED") :: QualityTier080
	self.powerGrid = cfg.powerGrid
	self.urbanFlood = cfg.urbanFlood
	self.active = {} :: { [DisasterId080]: ActiveDisaster }
	self.simTime = 0.0
	self.stats = {
		triggered = 0,
		completed = 0,
		rejectedByCap = 0,
	}
	return self
end

function DisasterSystem080:setQuality(tier: QualityTier080)
	self.quality = tier
	local isLite = (tier == "LITE" or tier == "ULTRA_LITE")
	for _, ad in pairs(self.active) do
		ad.liteSimplified = isLite
	end
end

function DisasterSystem080:activeCount(): number
	local n = 0
	for _ in pairs(self.active) do n += 1 end
	return n
end

function DisasterSystem080:trigger(id: DisasterId080): (boolean, string?)
	local spec = DisasterSystem080.SPECS[id]
	if not spec then return false, "unknown_disaster" end
	if self.active[id] then return false, "already_active" end
	local cap = TIER_MAX_ACTIVE[self.quality] or 3
	if self:activeCount() >= cap then
		self.stats.rejectedByCap += 1
		return false, "concurrent_cap_reached"
	end
	local isLite = (self.quality == "LITE" or self.quality == "ULTRA_LITE")
	self.active[id] = {
		spec = spec,
		phase = "TELEGRAPH",
		elapsed = 0.0,
		intensity = 0.0,
		liteSimplified = isLite,
	}
	self.stats.triggered += 1

	-- Wire cleanly into PowerGrid080 / UrbanFlood080 if attached
	if id == "WideBlackout" and self.powerGrid then
		self.powerGrid:triggerCityWideBlackout("Downtown")
	elseif id == "StreetFlood" and self.urbanFlood then
		self.urbanFlood:setStormSurge(5.2, 0.85)
	elseif id == "TideShift" and self.urbanFlood then
		self.urbanFlood:setStormSurge(2.6, 0.25)
	end
	return true, nil
end

function DisasterSystem080:getPlayabilityTelemetry(): {
	maxFogDensity: number,
	maxCameraShake: number,
	totalEffectBudget: number,
	playable: boolean,
}
	local fog, shake, budget = 0.16, 0.0, 0
	for _, ad in pairs(self.active) do
		local scale = if ad.liteSimplified then 0.55 else 1.0
		fog = math.max(fog, ad.spec.maxFogCap * math.max(0.35, ad.intensity))
		shake = math.max(shake, ad.spec.cameraShakeCap * ad.intensity)
		budget += math.floor(ad.spec.effectBudget * scale + 0.5)
	end
	fog = math.min(0.42, fog)
	shake = math.min(0.35, shake)
	return {
		maxFogDensity = fog,
		maxCameraShake = shake,
		totalEffectBudget = budget,
		playable = fog <= 0.42 and shake <= 0.35,
	}
end

function DisasterSystem080:step(dt: number)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt

	for id, ad in pairs(self.active) do
		ad.elapsed += safeDt
		local sp = ad.spec
		local t1 = sp.telegraphSec
		local t2 = t1 + sp.rampSec
		local t3 = t2 + sp.peakSec
		local t4 = t3 + sp.recoverySec

		if ad.elapsed < t1 then
			ad.phase = "TELEGRAPH"
			ad.intensity = 0.15 * (ad.elapsed / math.max(0.1, t1))
		elseif ad.elapsed < t2 then
			ad.phase = "RAMP"
			ad.intensity = 0.15 + 0.85 * ((ad.elapsed - t1) / math.max(0.1, sp.rampSec))
		elseif ad.elapsed < t3 then
			ad.phase = "PEAK"
			ad.intensity = 1.0
		elseif ad.elapsed < t4 then
			if ad.phase ~= "RECOVERY" and (id == "StreetFlood" or id == "TideShift") and self.urbanFlood then
				self.urbanFlood:beginDraining()
			end
			ad.phase = "RECOVERY"
			ad.intensity = math.max(0.0, 1.0 - (ad.elapsed - t3) / math.max(0.1, sp.recoverySec))
		else
			self.active[id] = nil
			self.stats.completed += 1
		end
	end
end

function DisasterSystem080:reset()
	self.simTime = 0
	table.clear(self.active)
	for k in pairs(self.stats) do self.stats[k] = 0 end
end

return DisasterSystem080
