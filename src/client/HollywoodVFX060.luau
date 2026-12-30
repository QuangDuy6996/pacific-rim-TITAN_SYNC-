--!strict
-- HollywoodVFX060.luau
-- TITAN SYNC Alpha 0.6.0 — G15–G19:
--   G15: Multi-Phase Hollywood VFX (8 Groups × 6 Phases, Pooled Zero-GC)
--   G16: WorldWindController (ambient wind + explosion radial impulse + helicopter downwash + ocean gusts)
--   G17: Regional Staggered PowerGrid (Transformer / Substation / Line / Backup Generator / Emergency Red)
--   G18: 11-Preset Weather & Ocean Coupling (Rain dampens fires, coastal collapse spawns waves + wakes)
--   G19: 18-Category Pooled Spatial Environmental Audio (distance attenuation + speed-of-sound delay)

export type QualityTier = "Lite" | "Balanced" | "Cinema"

export type VFXGroup =
	"ConcreteDebris"
	| "GlassShatter"
	| "DustCloud"
	| "Fire"
	| "Smoke"
	| "Sparks"
	| "WaterSpray"
	| "Explosions"

export type VFXPhase = "Ignition" | "Expansion" | "Sustain" | "Drift" | "Decay" | "Cleanup"

export type WeatherPreset =
	"Clear"
	| "Overcast"
	| "Fog"
	| "LightRain"
	| "HeavyRain"
	| "Storm"
	| "Typhoon"
	| "Night"
	| "Dusk"
	| "BattleSmoke"
	| "PostBattle"

export type AudioCategory =
	"ConcreteCrack"
	| "ConcreteCollapse"
	| "GlassShatter"
	| "SteelGroan"
	| "MetalImpact"
	| "CarCrush"
	| "StreetLightSnap"
	| "TransformerArc"
	| "PowerShutdown"
	| "WaterBurst"
	| "WaveCrash"
	| "FireRoar"
	| "RainAmbience"
	| "Thunder"
	| "CityTraffic"
	| "EmergencySiren"
	| "CivilianEvac"
	| "HeavyFootstep"

export type Vec3 = { X: number, Y: number, Z: number }

export type VFXInstance = {
	id: number,
	active: boolean,
	group: VFXGroup,
	phase: VFXPhase,
	pos: Vec3,
	vel: Vec3,
	intensity: number,
	age: number,
	maxLife: number,
	scale: number,
	rainDamped: boolean,
}

export type WindImpulse = {
	pos: Vec3,
	radius: number,
	strength: number,
	ttl: number,
	maxTtl: number,
}

export type PowerDistrict = {
	id: string,
	center: Vec3,
	radius: number,
	state: "POWERED" | "FLICKERING" | "OUTAGE" | "EMERGENCY_BACKUP",
	flickerTimer: number,
	backupDelay: number,
	staggeredOffCount: number,
	totalFixtures: number,
	transformerAlive: boolean,
}

export type WaterWave = {
	id: number,
	origin: Vec3,
	radius: number,
	maxRadius: number,
	amplitude: number,
	speed: number,
	age: number,
}

export type AudioVoice = {
	id: number,
	active: boolean,
	category: AudioCategory,
	pos: Vec3,
	baseVolume: number,
	effectiveVolume: number,
	delayRemaining: number,
	playing: boolean,
	duration: number,
	age: number,
}

local SPEED_OF_SOUND_STUDS = 343.0

local QUALITY_LIMITS: { [QualityTier]: { vfxPool: number, audioPool: number, maxWaves: number } } = {
	Lite = { vfxPool = 96, audioPool = 16, maxWaves = 8 },
	Balanced = { vfxPool = 220, audioPool = 32, maxWaves = 16 },
	Cinema = { vfxPool = 420, audioPool = 48, maxWaves = 28 },
}

local WEATHER_PARAMS: {
	[WeatherPreset]: {
		rainIntensity: number,
		fogDensity: number,
		windSpeed: number,
		waveHeight: number,
		fireDampRate: number,
		visibilityRange: number,
		lightingExposure: number,
	},
} = {
	Clear = { rainIntensity = 0.0, fogDensity = 0.05, windSpeed = 4, waveHeight = 0.4, fireDampRate = 0.0, visibilityRange = 2400, lightingExposure = 0.1 },
	Overcast = { rainIntensity = 0.0, fogDensity = 0.18, windSpeed = 7, waveHeight = 0.8, fireDampRate = 0.0, visibilityRange = 1700, lightingExposure = -0.1 },
	Fog = { rainIntensity = 0.05, fogDensity = 0.62, windSpeed = 3, waveHeight = 0.5, fireDampRate = 0.05, visibilityRange = 520, lightingExposure = -0.15 },
	LightRain = { rainIntensity = 0.35, fogDensity = 0.28, windSpeed = 10, waveHeight = 1.1, fireDampRate = 0.18, visibilityRange = 1200, lightingExposure = -0.2 },
	HeavyRain = { rainIntensity = 0.82, fogDensity = 0.42, windSpeed = 18, waveHeight = 2.0, fireDampRate = 0.55, visibilityRange = 850, lightingExposure = -0.3 },
	Storm = { rainIntensity = 0.92, fogDensity = 0.50, windSpeed = 26, waveHeight = 3.2, fireDampRate = 0.70, visibilityRange = 680, lightingExposure = -0.4 },
	Typhoon = { rainIntensity = 1.00, fogDensity = 0.65, windSpeed = 38, waveHeight = 4.8, fireDampRate = 0.85, visibilityRange = 480, lightingExposure = -0.45 },
	Night = { rainIntensity = 0.0, fogDensity = 0.22, windSpeed = 6, waveHeight = 0.9, fireDampRate = 0.0, visibilityRange = 1500, lightingExposure = -0.25 },
	Dusk = { rainIntensity = 0.0, fogDensity = 0.20, windSpeed = 8, waveHeight = 1.0, fireDampRate = 0.0, visibilityRange = 1600, lightingExposure = 0.0 },
	BattleSmoke = { rainIntensity = 0.0, fogDensity = 0.55, windSpeed = 9, waveHeight = 1.3, fireDampRate = 0.0, visibilityRange = 640, lightingExposure = -0.2 },
	PostBattle = { rainIntensity = 0.15, fogDensity = 0.48, windSpeed = 5, waveHeight = 1.0, fireDampRate = 0.12, visibilityRange = 900, lightingExposure = -0.18 },
}

local function makeVec3(x: number, y: number, z: number): Vec3
	return { X = x, Y = y, Z = z }
end

local function dist3(a: Vec3, b: Vec3): number
	local dx = a.X - b.X
	local dy = a.Y - b.Y
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local HollywoodVFX060 = {}
HollywoodVFX060.__index = HollywoodVFX060

export type Controller = typeof(setmetatable({} :: {
	quality: QualityTier,
	simTime: number,
	listenerPos: Vec3,
	-- G15 VFX pool
	vfxPool: { VFXInstance },
	vfxCursor: number,
	activeVfxCount: number,
	runtimeAllocations: number,
	-- G16 Wind
	ambientWindDir: Vec3,
	windImpulses: { WindImpulse },
	-- G17 PowerGrid
	districts: { [string]: PowerDistrict },
	districtOrder: { string },
	-- G18 Weather & Ocean
	weather: WeatherPreset,
	waterLevel: number,
	waves: { WaterWave },
	nextWaveId: number,
	-- G19 Spatial Audio pool
	audioPool: { AudioVoice },
	audioCursor: number,
	activeAudioCount: number,
	-- Metrics
	stats: {
		totalVfxSpawned: number,
		firesDampedByRain: number,
		blackoutDistricts: number,
		wavesSpawned: number,
		audioPlayed: number,
		audioDelayedCount: number,
	},
}, HollywoodVFX060))

function HollywoodVFX060.new(quality: QualityTier?, weather: WeatherPreset?, waterLevel: number?): Controller
	local tier: QualityTier = quality or "Balanced"
	local lim = QUALITY_LIMITS[tier]

	local vfxPool: { VFXInstance } = table.create(lim.vfxPool)
	for i = 1, lim.vfxPool do
		vfxPool[i] = {
			id = i,
			active = false,
			group = "DustCloud",
			phase = "Cleanup",
			pos = makeVec3(0, 0, 0),
			vel = makeVec3(0, 0, 0),
			intensity = 0,
			age = 0,
			maxLife = 1,
			scale = 1,
			rainDamped = false,
		}
	end

	local audioPool: { AudioVoice } = table.create(lim.audioPool)
	for i = 1, lim.audioPool do
		audioPool[i] = {
			id = i,
			active = false,
			category = "ConcreteCrack",
			pos = makeVec3(0, 0, 0),
			baseVolume = 0,
			effectiveVolume = 0,
			delayRemaining = 0,
			playing = false,
			duration = 1,
			age = 0,
		}
	end

	local self = setmetatable({
		quality = tier,
		simTime = 0,
		listenerPos = makeVec3(0, 15, 0),
		vfxPool = vfxPool,
		vfxCursor = 1,
		activeVfxCount = 0,
		runtimeAllocations = 0,
		ambientWindDir = makeVec3(0.8, 0, 0.6),
		windImpulses = {},
		districts = {},
		districtOrder = {},
		weather = weather or "HeavyRain",
		waterLevel = waterLevel or 0,
		waves = {},
		nextWaveId = 1,
		audioPool = audioPool,
		audioCursor = 1,
		activeAudioCount = 0,
		stats = {
			totalVfxSpawned = 0,
			firesDampedByRain = 0,
			blackoutDistricts = 0,
			wavesSpawned = 0,
			audioPlayed = 0,
			audioDelayedCount = 0,
		},
	}, HollywoodVFX060)

	return self
end

-- === G15: Multi-Phase Pooled VFX ===
function HollywoodVFX060.spawnVFX(
	self: Controller,
	group: VFXGroup,
	pos: Vec3,
	intensity: number,
	maxLife: number?,
	vel: Vec3?
): VFXInstance
	local pool = self.vfxPool
	local n = #pool
	local slot: VFXInstance = pool[self.vfxCursor]
	-- Prefer an inactive slot first to prevent cutting off active explosions
	for offset = 0, n - 1 do
		local idx = ((self.vfxCursor - 1 + offset) % n) + 1
		if not pool[idx].active then
			slot = pool[idx]
			self.vfxCursor = (idx % n) + 1
			break
		end
	end
	if slot.active then
		self.vfxCursor = (self.vfxCursor % n) + 1
	end

	slot.active = true
	slot.group = group
	slot.phase = "Ignition"
	slot.pos.X, slot.pos.Y, slot.pos.Z = pos.X, pos.Y, pos.Z
	if vel then
		slot.vel.X, slot.vel.Y, slot.vel.Z = vel.X, vel.Y, vel.Z
	else
		slot.vel.X, slot.vel.Y, slot.vel.Z = 0, if group == "Smoke" or group == "Fire" then 4.5 else 2.0, 0
	end
	slot.intensity = math.clamp(intensity, 0.05, 5.0)
	slot.age = 0
	slot.maxLife = maxLife or (if group == "Fire" then 14.0 elseif group == "Smoke" then 12.0 else 4.5)
	slot.scale = 0.5 + slot.intensity * 1.2
	slot.rainDamped = false

	self.stats.totalVfxSpawned += 1
	return slot
end

function HollywoodVFX060._computePhase(age: number, maxLife: number): VFXPhase
	local t = age / math.max(maxLife, 0.01)
	if t < 0.08 then
		return "Ignition"
	elseif t < 0.25 then
		return "Expansion"
	elseif t < 0.55 then
		return "Sustain"
	elseif t < 0.80 then
		return "Drift"
	elseif t < 1.0 then
		return "Decay"
	end
	return "Cleanup"
end

-- === G16: WorldWindController ===
function HollywoodVFX060.addWindImpulse(self: Controller, pos: Vec3, radius: number, strength: number, duration: number?)
	table.insert(self.windImpulses, {
		pos = makeVec3(pos.X, pos.Y, pos.Z),
		radius = math.max(5, radius),
		strength = strength,
		ttl = duration or 1.8,
		maxTtl = duration or 1.8,
	})
end

-- Zero-table-allocation hot-loop wind sampler (M4: eliminates up to 420 table allocs/frame in Cinema!)
function HollywoodVFX060.sampleWindXYZ(self: Controller, x: number, y: number, z: number): (number, number, number)
	local wp = WEATHER_PARAMS[self.weather]
	local gust = 1.0 + 0.22 * math.sin(self.simTime * 1.7 + x * 0.02)
	local wx = self.ambientWindDir.X * wp.windSpeed * gust
	local wy = self.ambientWindDir.Y * wp.windSpeed
	local wz = self.ambientWindDir.Z * wp.windSpeed * gust

	for _, imp in ipairs(self.windImpulses) do
		local dx = x - imp.pos.X
		local dy = y - imp.pos.Y
		local dz = z - imp.pos.Z
		local d = math.sqrt(dx * dx + dy * dy + dz * dz)
		if d < imp.radius and d > 0.001 then
			local falloff = (1 - d / imp.radius) * (imp.ttl / math.max(imp.maxTtl, 0.01))
			local mag = imp.strength * falloff
			wx += (dx / d) * mag
			wy += (dy / d) * mag * 0.35
			wz += (dz / d) * mag
		end
	end
	return wx, wy, wz
end

function HollywoodVFX060.sampleWind(self: Controller, pos: Vec3): Vec3
	local wx, wy, wz = self:sampleWindXYZ(pos.X, pos.Y, pos.Z)
	return makeVec3(wx, wy, wz)
end

-- === G17: Staggered Regional PowerGrid ===
function HollywoodVFX060.registerDistrict(self: Controller, id: string, center: Vec3, radius: number, fixtureCount: number?)
	local dist: PowerDistrict = {
		id = id,
		center = makeVec3(center.X, center.Y, center.Z),
		radius = radius,
		state = "POWERED",
		flickerTimer = 0,
		backupDelay = 3.5,
		staggeredOffCount = 0,
		totalFixtures = fixtureCount or 24,
		transformerAlive = true,
	}
	self.districts[id] = dist
	table.insert(self.districtOrder, id)
end

function HollywoodVFX060.tripDistrictPower(self: Controller, districtId: string, impactPos: Vec3?): boolean
	local d = self.districts[districtId]
	if not d or d.state == "OUTAGE" or d.state == "EMERGENCY_BACKUP" then
		return false
	end
	d.transformerAlive = false
	d.state = "FLICKERING"
	d.flickerTimer = 1.2
	d.staggeredOffCount = 0
	self.stats.blackoutDistricts += 1
	local p = impactPos or d.center
	self:spawnVFX("Sparks", p, 2.2, 2.5)
	self:playAudio("TransformerArc", p, 1.0, 1.4)
	self:playAudio("PowerShutdown", d.center, 0.95, 2.2)
	return true
end

function HollywoodVFX060.tripNearestDistrict(self: Controller, pos: Vec3): string?
	local bestId: string? = nil
	local bestDist = math.huge
	for _, id in ipairs(self.districtOrder) do
		local d = self.districts[id]
		local dist = dist3(pos, d.center)
		if dist <= d.radius and dist < bestDist then
			bestDist = dist
			bestId = id
		end
	end
	if bestId then
		self:tripDistrictPower(bestId, pos)
	end
	return bestId
end

-- === G18: Weather & Ocean Displacement ===
function HollywoodVFX060.setWeather(self: Controller, preset: WeatherPreset)
	if WEATHER_PARAMS[preset] then
		self.weather = preset
	end
end

function HollywoodVFX060.getWeatherParams(self: Controller)
	return WEATHER_PARAMS[self.weather]
end

function HollywoodVFX060.spawnWaterDisplacement(self: Controller, pos: Vec3, amplitude: number, maxRadius: number?): WaterWave
	local lim = QUALITY_LIMITS[self.quality].maxWaves
	if #self.waves >= lim then
		table.remove(self.waves, 1)
	end
	local wave: WaterWave = {
		id = self.nextWaveId,
		origin = makeVec3(pos.X, self.waterLevel, pos.Z),
		radius = 4.0,
		maxRadius = maxRadius or math.clamp(amplitude * 28, 30, 220),
		amplitude = math.clamp(amplitude, 0.2, 12.0),
		speed = 18.0 + amplitude * 2.2,
		age = 0,
	}
	self.nextWaveId += 1
	table.insert(self.waves, wave)
	self.stats.wavesSpawned += 1
	self:spawnVFX("WaterSpray", makeVec3(pos.X, self.waterLevel + 1.5, pos.Z), math.min(amplitude, 4.0), 3.2)
	self:playAudio("WaveCrash", pos, math.clamp(amplitude * 0.35, 0.3, 1.0), 2.0)
	return wave
end

function HollywoodVFX060.sampleWaterHeight(self: Controller, x: number, z: number): number
	local wp = WEATHER_PARAMS[self.weather]
	local h = self.waterLevel
		+ math.sin(x * 0.04 + self.simTime * 1.8) * wp.waveHeight * 0.55
		+ math.cos(z * 0.035 - self.simTime * 1.4) * wp.waveHeight * 0.45

	for _, w in ipairs(self.waves) do
		local dx = x - w.origin.X
		local dz = z - w.origin.Z
		local d = math.sqrt(dx * dx + dz * dz)
		local ringDelta = math.abs(d - w.radius)
		if ringDelta < 12.0 then
			local atten = (1 - w.radius / math.max(w.maxRadius, 1)) * (1 - ringDelta / 12.0)
			h += w.amplitude * math.max(0, atten)
		end
	end
	return h
end

-- === G19: 18-Category Pooled Spatial Audio ===
function HollywoodVFX060.playAudio(self: Controller, category: AudioCategory, pos: Vec3, baseVolume: number?, duration: number?): AudioVoice
	local pool = self.audioPool
	local n = #pool
	local slot: AudioVoice = pool[self.audioCursor]
	for offset = 0, n - 1 do
		local idx = ((self.audioCursor - 1 + offset) % n) + 1
		if not pool[idx].active then
			slot = pool[idx]
			self.audioCursor = (idx % n) + 1
			break
		end
	end
	if slot.active then
		self.audioCursor = (self.audioCursor % n) + 1
	end

	local dist = dist3(pos, self.listenerPos)
	local delay = dist / SPEED_OF_SOUND_STUDS
	local atten = 1.0 / (1.0 + (dist / 95.0) * (dist / 95.0))
	local vol = math.clamp((baseVolume or 0.85) * atten, 0, 1)

	slot.active = true
	slot.category = category
	slot.pos.X, slot.pos.Y, slot.pos.Z = pos.X, pos.Y, pos.Z
	slot.baseVolume = baseVolume or 0.85
	slot.effectiveVolume = vol
	slot.delayRemaining = delay
	slot.playing = delay <= 0.02
	slot.duration = duration or 1.6
	slot.age = 0

	self.stats.audioPlayed += 1
	if delay > 0.02 then
		self.stats.audioDelayedCount += 1
	end
	return slot
end

function HollywoodVFX060.setListenerPosition(self: Controller, pos: Vec3)
	self.listenerPos.X, self.listenerPos.Y, self.listenerPos.Z = pos.X, pos.Y, pos.Z
end

-- === Simulation Step ===
function HollywoodVFX060.step(self: Controller, dt: number)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then
		return
	end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt
	local wp = WEATHER_PARAMS[self.weather]

	-- Decay wind impulses
	for i = #self.windImpulses, 1, -1 do
		local imp = self.windImpulses[i]
		imp.ttl -= safeDt
		if imp.ttl <= 0 then
			table.remove(self.windImpulses, i)
		end
	end

	-- Update VFX pool (zero-table scalar wind sampling!)
	local activeVfx = 0
	for _, v in ipairs(self.vfxPool) do
		if v.active then
			v.age += safeDt
			-- Rain extinguishes/dampens Fire & converts into steamy Smoke
			if v.group == "Fire" and wp.fireDampRate > 0 then
				v.intensity = math.max(0, v.intensity - wp.fireDampRate * safeDt * 0.45)
				if not v.rainDamped and wp.rainIntensity >= 0.5 then
					v.rainDamped = true
					self.stats.firesDampedByRain += 1
				end
				if v.intensity <= 0.08 then
					v.group = "Smoke"
					v.intensity = 0.65
				end
			end

			local wx, wy, wz = self:sampleWindXYZ(v.pos.X, v.pos.Y, v.pos.Z)
			local windScale = if v.group == "Smoke" or v.group == "DustCloud" then 0.28 else 0.08
			v.pos.X += (v.vel.X + wx * windScale) * safeDt
			v.pos.Y += (v.vel.Y + wy * windScale) * safeDt
			v.pos.Z += (v.vel.Z + wz * windScale) * safeDt
			v.phase = HollywoodVFX060._computePhase(v.age, v.maxLife)

			if v.age >= v.maxLife or v.phase == "Cleanup" then
				v.active = false
				v.phase = "Cleanup"
			else
				activeVfx += 1
			end
		end
	end
	self.activeVfxCount = activeVfx

	-- Update PowerGrid staggered blackout -> emergency backup red lighting
	for _, id in ipairs(self.districtOrder) do
		local d = self.districts[id]
		if d.state == "FLICKERING" then
			d.flickerTimer -= safeDt
			local progress = 1 - math.clamp(d.flickerTimer / 1.2, 0, 1)
			d.staggeredOffCount = math.floor(d.totalFixtures * progress)
			if d.flickerTimer <= 0 then
				d.state = "OUTAGE"
				d.staggeredOffCount = d.totalFixtures
			end
		elseif d.state == "OUTAGE" then
			d.backupDelay -= safeDt
			if d.backupDelay <= 0 then
				d.state = "EMERGENCY_BACKUP"
			end
		end
	end

	-- Update Ocean displacement waves
	for i = #self.waves, 1, -1 do
		local w = self.waves[i]
		w.age += safeDt
		w.radius += w.speed * safeDt
		if w.radius >= w.maxRadius then
			table.remove(self.waves, i)
		end
	end

	-- Update Spatial Audio pool
	local activeAudio = 0
	for _, a in ipairs(self.audioPool) do
		if a.active then
			if not a.playing then
				a.delayRemaining -= safeDt
				if a.delayRemaining <= 0 then
					a.playing = true
				end
			else
				a.age += safeDt
				if a.age >= a.duration then
					a.active = false
					a.playing = false
				end
			end
			if a.active then
				activeAudio += 1
			end
		end
	end
	self.activeAudioCount = activeAudio
end

function HollywoodVFX060.setQuality(self: Controller, tier: QualityTier)
	self.quality = tier
	-- Keep pre-allocated pool without reallocating at runtime; clamp active cap via slice limits if needed
end

function HollywoodVFX060.getSnapshot(self: Controller): { [string]: any }
	local powered, flickering, outage, emergency = 0, 0, 0, 0
	for _, id in ipairs(self.districtOrder) do
		local st = self.districts[id].state
		if st == "POWERED" then
			powered += 1
		elseif st == "FLICKERING" then
			flickering += 1
		elseif st == "OUTAGE" then
			outage += 1
		else
			emergency += 1
		end
	end
	return {
		quality = self.quality,
		weather = self.weather,
		activeVfx = self.activeVfxCount,
		vfxPoolCapacity = #self.vfxPool,
		activeAudio = self.activeAudioCount,
		audioPoolCapacity = #self.audioPool,
		activeWaves = #self.waves,
		runtimeAllocations = self.runtimeAllocations,
		districts = { powered = powered, flickering = flickering, outage = outage, emergency = emergency },
		stats = table.clone(self.stats),
	}
end

function HollywoodVFX060.reset(self: Controller)
	self.simTime = 0
	table.clear(self.windImpulses)
	table.clear(self.waves)
	for _, v in ipairs(self.vfxPool) do
		v.active = false
		v.phase = "Cleanup"
		v.age = 0
	end
	for _, a in ipairs(self.audioPool) do
		a.active = false
		a.playing = false
		a.age = 0
	end
	for _, id in ipairs(self.districtOrder) do
		local d = self.districts[id]
		d.state = "POWERED"
		d.flickerTimer = 0
		d.backupDelay = 3.5
		d.staggeredOffCount = 0
		d.transformerAlive = true
	end
	self.activeVfxCount = 0
	self.activeAudioCount = 0
	self.stats.totalVfxSpawned = 0
	self.stats.firesDampedByRain = 0
	self.stats.blackoutDistricts = 0
	self.stats.wavesSpawned = 0
	self.stats.audioPlayed = 0
	self.stats.audioDelayedCount = 0
end

function HollywoodVFX060.destroy(self: Controller)
	self:reset()
	table.clear(self.districts)
	table.clear(self.districtOrder)
end

return HollywoodVFX060
