--!strict
-- src/client/AdaptiveQuality080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 22: 4-Tier Graphics Presets & Hysteresis Adaptive Quality Controller
-- Target hardware: Intel Core i5-12450H / Intel UHD Graphics / Mid-range Mobile.
-- 4 Presets: ULTRA_LITE, LITE, BALANCED, CINEMA.
-- 7-step ordered visual downgrade ladder under sustained frame pressure + slow recovery hysteresis.
-- STRICT INVARIANT: NEVER changes gameplay, telegraphs, destruction results or mission markers!

local AdaptiveQuality080 = {}
AdaptiveQuality080.__index = AdaptiveQuality080
AdaptiveQuality080.VERSION = "0.8.0"

export type QualityTier080 = "ULTRA_LITE" | "LITE" | "BALANCED" | "CINEMA"

export type TierConfig080 = {
	tier: QualityTier080,
	particleScale: number,
	farPropDensity: number,
	farTrafficStepMod: number,
	foliageDetail: number,
	secondaryReflections: boolean,
	debrisDetailScale: number,
	smallAssetCullDist: number,
	targetFrameMs: number,
}

AdaptiveQuality080.PRESETS = {
	ULTRA_LITE = { tier = "ULTRA_LITE", particleScale = 0.28, farPropDensity = 0.25, farTrafficStepMod = 6, foliageDetail = 0.30, secondaryReflections = false, debrisDetailScale = 0.35, smallAssetCullDist = 90,  targetFrameMs = 33.3 },
	LITE       = { tier = "LITE",       particleScale = 0.50, farPropDensity = 0.45, farTrafficStepMod = 4, foliageDetail = 0.55, secondaryReflections = false, debrisDetailScale = 0.55, smallAssetCullDist = 135, targetFrameMs = 25.0 },
	BALANCED   = { tier = "BALANCED",   particleScale = 0.78, farPropDensity = 0.75, farTrafficStepMod = 2, foliageDetail = 0.80, secondaryReflections = true,  debrisDetailScale = 0.80, smallAssetCullDist = 200, targetFrameMs = 18.0 },
	CINEMA     = { tier = "CINEMA",     particleScale = 1.00, farPropDensity = 1.00, farTrafficStepMod = 1, foliageDetail = 1.00, secondaryReflections = true,  debrisDetailScale = 1.00, smallAssetCullDist = 280, targetFrameMs = 16.6 },
} :: { [QualityTier080]: TierConfig080 }

AdaptiveQuality080.DOWNGRADE_LADDER = {
	"SecondaryParticles",
	"FarPropsDensity",
	"FarTrafficCadence",
	"FoliageDetail",
	"SecondaryReflections",
	"DebrisDetail",
	"SmallAssetCullDist",
}

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function AdaptiveQuality080.new(opts: { initialTier: QualityTier080?, autoScale: boolean?, targetFrameMs: number? }?)
	local cfg: any = opts or {}
	local tier: QualityTier080 = cfg.initialTier or "BALANCED"
	local self: any = setmetatable({}, AdaptiveQuality080)
	self.tier = tier
	self.autoScale = if cfg.autoScale ~= nil then cfg.autoScale == true else true
	self.targetFrameMs = finite(cfg.targetFrameMs, AdaptiveQuality080.PRESETS[tier].targetFrameMs)
	self.reductionLevel = 0          -- 0 (full preset) .. 7 (all 7 ordered reductions engaged!)
	self.highPressureSec = 0.0
	self.lowPressureSec = 0.0
	self.samplesMs = {} :: { number }
	self.maxSamples = 300
	self.stats = {
		downgrades = 0,
		upgrades = 0,
		oscillationsPrevented = 0,
	}
	return self
end

function AdaptiveQuality080.setTier(self: any, tier: QualityTier080)
	if not AdaptiveQuality080.PRESETS[tier] then return end
	self.tier = tier
	self.targetFrameMs = AdaptiveQuality080.PRESETS[tier].targetFrameMs
	self.reductionLevel = 0
	self.highPressureSec = 0
	self.lowPressureSec = 0
end

function AdaptiveQuality080.recordFrame(self: any, frameMs: number, dt: number?)
	local ms = math.clamp(finite(frameMs, 16.6), 0.01, 250.0)
	local safeDt = math.clamp(finite(dt, ms / 1000.0), 0.001, 0.2)
	table.insert(self.samplesMs, ms)
	if #self.samplesMs > self.maxSamples then table.remove(self.samplesMs, 1) end
	if not self.autoScale then return end

	-- Strict hysteresis: require 3.0s sustained high pressure to step down, 6.0s sustained headroom to recover!
	if ms > self.targetFrameMs * 1.18 then
		self.highPressureSec += safeDt
		self.lowPressureSec = 0.0
		if self.highPressureSec >= 3.0 then
			if self.reductionLevel < 7 then
				self.reductionLevel += 1
				self.stats.downgrades += 1
			end
			self.highPressureSec = 0.0
		end
	elseif ms < self.targetFrameMs * 0.78 then
		self.lowPressureSec += safeDt
		self.highPressureSec = 0.0
		if self.lowPressureSec >= 6.0 then
			if self.reductionLevel > 0 then
				self.reductionLevel -= 1
				self.stats.upgrades += 1
			end
			self.lowPressureSec = 0.0
		end
	else
		-- Inside deadband -> prevents ping-pong oscillation!
		if self.highPressureSec > 0 or self.lowPressureSec > 0 then
			self.stats.oscillationsPrevented += 1
		end
		self.highPressureSec = math.max(0, self.highPressureSec - safeDt * 0.5)
		self.lowPressureSec = math.max(0, self.lowPressureSec - safeDt * 0.5)
	end
end

function AdaptiveQuality080.getEffectiveSettings(self: any): {
	tier: QualityTier080,
	reductionLevel: number,
	particleScale: number,
	farPropDensity: number,
	farTrafficStepMod: number,
	foliageDetail: number,
	secondaryReflections: boolean,
	debrisDetailScale: number,
	smallAssetCullDist: number,
	gameplayParityIntact: boolean,
	telegraphsPreserved: boolean,
	missionsPreserved: boolean,
}
	local base = AdaptiveQuality080.PRESETS[self.tier]
	local lvl = self.reductionLevel
	return {
		tier = self.tier,
		reductionLevel = lvl,
		particleScale = if lvl >= 1 then base.particleScale * 0.65 else base.particleScale,
		farPropDensity = if lvl >= 2 then base.farPropDensity * 0.60 else base.farPropDensity,
		farTrafficStepMod = if lvl >= 3 then base.farTrafficStepMod + 2 else base.farTrafficStepMod,
		foliageDetail = if lvl >= 4 then base.foliageDetail * 0.55 else base.foliageDetail,
		secondaryReflections = if lvl >= 5 then false else base.secondaryReflections,
		debrisDetailScale = if lvl >= 6 then base.debrisDetailScale * 0.55 else base.debrisDetailScale,
		smallAssetCullDist = if lvl >= 7 then math.max(70, base.smallAssetCullDist * 0.68) else base.smallAssetCullDist,
		gameplayParityIntact = true,
		telegraphsPreserved = true,
		missionsPreserved = true,
	}
end

function AdaptiveQuality080.computeTelemetry(self: any, extra: { [string]: any }?): { [string]: any }
	local ex: any = extra or {}
	local n = #self.samplesMs
	local sorted = table.clone(self.samplesMs)
	table.sort(sorted)
	local sum = 0.0
	for _, v in ipairs(sorted) do sum += v end
	local meanMs = if n > 0 then sum / n else 0
	local p50 = if n > 0 then sorted[math.max(1, math.ceil(n * 0.50))] else 0
	local p95 = if n > 0 then sorted[math.max(1, math.ceil(n * 0.95))] else 0
	local p99 = if n > 0 then sorted[math.max(1, math.ceil(n * 0.99))] else 0
	return {
		sourceTag = ex.sourceTag or "CLI_SIMULATION", -- NEVER masquerades CLI timing as Roblox Studio FPS!
		tier = self.tier,
		reductionLevel = self.reductionLevel,
		samples = n,
		meanMs = meanMs,
		p50Ms = p50,
		p95Ms = p95,
		p99Ms = p99,
		instanceCount = ex.instanceCount or 0,
		basePartCount = ex.basePartCount or 0,
		meshPartCount = ex.meshPartCount or 0,
		particleCount = ex.particleCount or 0,
		loadMs = ex.loadMs or 0,
		resetMs = ex.resetMs or 0,
		connections = ex.connections or 0,
		simObjects = ex.simObjects or 0,
	}
end

function AdaptiveQuality080.reset(self: any)
	self.reductionLevel = 0; self.highPressureSec = 0; self.lowPressureSec = 0
	table.clear(self.samplesMs)
	for k in pairs(self.stats) do self.stats[k] = 0 end
end

return AdaptiveQuality080
