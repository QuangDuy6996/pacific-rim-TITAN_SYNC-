--!strict
-- src/client/EnvAudio080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 19: 3D Spatial Environmental Audio Director
-- 26 original environmental cue groups (12 City + 8 Ocean + 6 Weather).
-- Features: distance rolloff, strict max-voice limit by tier, priority preemption,
-- underwater low-pass dampening, simple building occlusion dampening, smooth zone fade.
-- ZERO copyrighted movie audio; ZERO unauthorized uploads!

local EnvAudio080 = {}
EnvAudio080.__index = EnvAudio080
EnvAudio080.VERSION = "0.8.0"

export type QualityTier080 = "ULTRA_LITE" | "LITE" | "BALANCED" | "CINEMA"
export type AudioCategory = "City" | "Ocean" | "Weather"

export type CueSpec = {
	id: string,
	category: AudioCategory,
	priority: number,     -- 1 (ambient) .. 10 (collapse / siren)
	refDist: number,
	maxDist: number,
	baseVol: number,
	duration: number,
}

export type ActiveVoice = {
	id: string,
	spec: CueSpec,
	x: number, y: number, z: number,
	age: number,
	gain: number,
	lowPassFactor: number, -- 1.0 dry -> 0.25 underwater/occluded
	occluded: boolean,
}

EnvAudio080.CUES = {
	-- 12 City cues
	CityTraffic      = { id = "CityTraffic",      category = "City",    priority = 2,  refDist = 35, maxDist = 180, baseVol = 0.35, duration = 6.0 },
	CarHorn          = { id = "CarHorn",          category = "City",    priority = 4,  refDist = 28, maxDist = 140, baseVol = 0.45, duration = 1.8 },
	SignalTick       = { id = "SignalTick",       category = "City",    priority = 1,  refDist = 15, maxDist = 70,  baseVol = 0.20, duration = 3.0 },
	ElevatedTrain    = { id = "ElevatedTrain",    category = "City",    priority = 5,  refDist = 45, maxDist = 220, baseVol = 0.55, duration = 5.0 },
	EvacSiren        = { id = "EvacSiren",        category = "City",    priority = 9,  refDist = 65, maxDist = 320, baseVol = 0.72, duration = 6.0 },
	AmbulanceWail    = { id = "AmbulanceWail",    category = "City",    priority = 7,  refDist = 40, maxDist = 200, baseVol = 0.58, duration = 4.5 },
	CrowdMurmur      = { id = "CrowdMurmur",      category = "City",    priority = 3,  refDist = 25, maxDist = 120, baseVol = 0.38, duration = 4.0 },
	GlassShatter     = { id = "GlassShatter",     category = "City",    priority = 8,  refDist = 35, maxDist = 180, baseVol = 0.75, duration = 2.2 },
	MetalFall        = { id = "MetalFall",        category = "City",    priority = 7,  refDist = 40, maxDist = 210, baseVol = 0.70, duration = 2.6 },
	ConcreteBreak    = { id = "ConcreteBreak",    category = "City",    priority = 8,  refDist = 45, maxDist = 230, baseVol = 0.80, duration = 2.8 },
	BuildingCollapse = { id = "BuildingCollapse", category = "City",    priority = 10, refDist = 90, maxDist = 420, baseVol = 0.95, duration = 5.5 },
	CanyonWind       = { id = "CanyonWind",       category = "City",    priority = 2,  refDist = 60, maxDist = 260, baseVol = 0.32, duration = 6.0 },
	-- 8 Ocean cues
	OceanWaves       = { id = "OceanWaves",       category = "Ocean",   priority = 3,  refDist = 55, maxDist = 280, baseVol = 0.45, duration = 6.0 },
	SeaWind          = { id = "SeaWind",          category = "Ocean",   priority = 2,  refDist = 60, maxDist = 300, baseVol = 0.35, duration = 6.0 },
	HullSplash       = { id = "HullSplash",       category = "Ocean",   priority = 4,  refDist = 32, maxDist = 150, baseVol = 0.48, duration = 2.4 },
	ShipHorn         = { id = "ShipHorn",         category = "Ocean",   priority = 7,  refDist = 75, maxDist = 360, baseVol = 0.68, duration = 4.0 },
	Seabirds         = { id = "Seabirds",         category = "Ocean",   priority = 2,  refDist = 35, maxDist = 160, baseVol = 0.30, duration = 3.5 },
	FoamHiss         = { id = "FoamHiss",         category = "Ocean",   priority = 2,  refDist = 25, maxDist = 110, baseVol = 0.28, duration = 3.2 },
	UnderwaterImpact = { id = "UnderwaterImpact", category = "Ocean",   priority = 9,  refDist = 65, maxDist = 320, baseVol = 0.85, duration = 3.0 },
	GiantWaveRoar    = { id = "GiantWaveRoar",    category = "Ocean",   priority = 9,  refDist = 80, maxDist = 380, baseVol = 0.88, duration = 4.5 },
	-- 6 Weather cues
	RainLoop         = { id = "RainLoop",         category = "Weather", priority = 3,  refDist = 80, maxDist = 400, baseVol = 0.40, duration = 6.0 },
	GaleWind         = { id = "GaleWind",         category = "Weather", priority = 4,  refDist = 80, maxDist = 400, baseVol = 0.50, duration = 6.0 },
	ThunderRoll      = { id = "ThunderRoll",      category = "Weather", priority = 8,  refDist = 120,maxDist = 600, baseVol = 0.82, duration = 4.5 },
	RainOnMetalRoof  = { id = "RainOnMetalRoof",  category = "Weather", priority = 2,  refDist = 30, maxDist = 130, baseVol = 0.32, duration = 5.0 },
	RainOnWater      = { id = "RainOnWater",      category = "Weather", priority = 2,  refDist = 40, maxDist = 180, baseVol = 0.34, duration = 5.0 },
	RainOnAsphalt    = { id = "RainOnAsphalt",    category = "Weather", priority = 2,  refDist = 35, maxDist = 150, baseVol = 0.32, duration = 5.0 },
} :: { [string]: CueSpec }

local MAX_VOICES: { [QualityTier080]: number } = {
	ULTRA_LITE = 6,
	LITE = 10,
	BALANCED = 16,
	CINEMA = 24,
}

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function EnvAudio080.new(quality: QualityTier080?)
	local self: any = setmetatable({}, EnvAudio080)
	self.quality = (quality or "BALANCED") :: QualityTier080
	self.listenerX = 0.0; self.listenerY = 14.0; self.listenerZ = 60.0
	self.underwater = false
	self.zoneBlend = 0.0 -- 0=City, 1=Ocean smooth crossfade
	self.voices = {} :: { ActiveVoice }
	self.stats = {
		played = 0,
		preempted = 0,
		droppedByCap = 0,
		activeVoices = 0,
	}
	return self
end

function EnvAudio080.setQuality(self: any, tier: QualityTier080)
	self.quality = tier
end

function EnvAudio080.setListener(self: any, x: number, y: number, z: number, waterY: number?)
	self.listenerX = finite(x, 0)
	self.listenerY = finite(y, 14)
	self.listenerZ = finite(z, 60)
	self.underwater = self.listenerY < finite(waterY, -0.5)
end

function EnvAudio080.play(self: any, cueId: string, x: number, y: number, z: number, occluded: boolean?): boolean
	local spec = EnvAudio080.CUES[cueId]
	if not spec then return false end
	local px, py, pz = finite(x, 0), finite(y, 4), finite(z, 0)
	local d = math.sqrt((px - self.listenerX) ^ 2 + (py - self.listenerY) ^ 2 + (pz - self.listenerZ) ^ 2)
	if d > spec.maxDist then return false end

	local cap = MAX_VOICES[self.quality] or 16
	if #self.voices >= cap then
		-- Find lowest priority active voice to preempt if incoming is higher priority!
		local lowIdx, lowPri = 0, spec.priority
		for i, v in ipairs(self.voices) do
			if v.spec.priority < lowPri then
				lowPri = v.spec.priority
				lowIdx = i
			end
		end
		if lowIdx > 0 then
			table.remove(self.voices, lowIdx)
			self.stats.preempted += 1
		else
			self.stats.droppedByCap += 1
			return false
		end
	end

	local occ = occluded == true
	local atten = 1.0 / (1.0 + d / math.max(1, spec.refDist))
	local lp = if self.underwater then 0.28 elseif occ then 0.52 else 1.0
	table.insert(self.voices, {
		id = cueId, spec = spec, x = px, y = py, z = pz,
		age = 0.0,
		gain = math.clamp(spec.baseVol * atten * lp, 0, 1),
		lowPassFactor = lp,
		occluded = occ,
	})
	self.stats.played += 1
	self.stats.activeVoices = #self.voices
	return true
end

function EnvAudio080.step(self: any, dt: number, targetOceanBlend: number?)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	if targetOceanBlend ~= nil then
		local t = math.clamp(finite(targetOceanBlend, 0), 0, 1)
		self.zoneBlend += (t - self.zoneBlend) * math.min(1, safeDt * 2.5)
	end
	for i = #self.voices, 1, -1 do
		local v = self.voices[i]
		v.age += safeDt
		if v.age >= v.spec.duration then
			table.remove(self.voices, i)
		else
			local d = math.sqrt((v.x - self.listenerX) ^ 2 + (v.y - self.listenerY) ^ 2 + (v.z - self.listenerZ) ^ 2)
			local atten = 1.0 / (1.0 + d / math.max(1, v.spec.refDist))
			v.lowPassFactor = if self.underwater then 0.28 elseif v.occluded then 0.52 else 1.0
			v.gain = math.clamp(v.spec.baseVol * atten * v.lowPassFactor, 0, 1)
		end
	end
	self.stats.activeVoices = #self.voices
end

function EnvAudio080.reset(self: any)
	table.clear(self.voices)
	self.underwater = false; self.zoneBlend = 0
	for k in pairs(self.stats) do self.stats[k] = 0 end
end

return EnvAudio080
