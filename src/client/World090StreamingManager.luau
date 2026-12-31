--!strict
-- src/client/World090StreamingManager.luau
-- TITAN SYNC ALPHA 0.9.0 — SECTION 14 & 17: UNIFIED 4-MAP STREAMING, 10 PER-MAP WEATHER/LIGHTING PRESETS,
-- 3 PERFORMANCE PROFILES (LITE / BALANCED / CINEMA) & LOD0..LOD3 DISTANCE CULLING
-- Guarantees:
--   * Strictly ONE map loaded in memory at a time (unload previous map + EditableMeshes synchronously before mount!)
--   * Distinct per-map ColorCorrection/Atmosphere (NEVER one flat ColorCorrection across all 4 maps, NEVER pitch black!)
--   * Intel UHD friendly: dynamic shadow/particle budgets, LOD0/1/2/3 hysteresis, 0 runtime Instance.new per frame!

local WorldNY = require(script.Parent.WorldNewYork)
local WorldSH = require(script.Parent.WorldShanghai)
local WorldHK = require(script.Parent.WorldHongKong080)
local WorldHL = require(script.Parent.WorldHaLong)
local Pipeline = require(script.Parent.CityMeshPipeline090)
local okHero, HeroCorridor = pcall(function()
	return require((script.Parent :: any).HeroCorridor091)
end)
local okGov, BudgetGovernor = pcall(function()
	return require((script.Parent :: any).World092BudgetGovernor)
end)
local okReqMan, RequiredManifest = pcall(function()
	return require(((script.Parent :: any).Parent :: any).shared.World092RequiredManifest)
end)

local M = {}
M.VERSION = "0.9.2"

M.EXPECTED_DISTRICTS_BY_MAP = {
	NewYork  = { "ny_times_square", "ny_blvd", "ny_backstreet", "ny_buildings", "ny_empire_state", "ny_manhattan_bridge", "ny_city_base" },
	Shanghai = { "sh_apartments", "sh_holy_trinity", "sh_decimated", "sh_sandboxie", "sh_fire_signals", "sh_crosswalk_signals" },
	HongKong = { "HK_StarFerry", "HK_Pier7", "HK_Footbridge", "HK_Shopfront", "HK_MonsterCourtyard", "HK_Bus", "HK_Taxi", "HK_FacetTower" },
	HaLong   = { "HL_FishingBoat", "HL_NavBuoy", "HL_HarborPylon", "HL_CuaVan", "HL_Sampan", "HL_Karst_01", "HL_Karst_02", "HL_Karst_03", "HL_Karst_04", "HL_Karst_05", "HL_Karst_06", "HL_Karst_07", "HL_Karst_08" },
}

M.MAP_ROOT_NAME = {
	NewYork  = "World_NewYork_Manhattan",
	Shanghai = "World_Shanghai_Dock07",
	HongKong = "World_HongKong_VictoriaHarbour",
	HaLong   = "World_HaLong_Bay",
}

export type MapId090 = "NewYork" | "Shanghai" | "HongKong" | "HaLong"
export type QualityProfile090 = "LITE" | "BALANCED" | "CINEMA"
export type WeatherPreset090 =
	"ClearMorning" | "Overcast" | "Sunset" | "BlueHour" | "Night"
	| "LightRain" | "HeavyRain" | "Thunderstorm" | "CoastalFog" | "EmergencyBlackout"

M.MAPS = { "NewYork", "Shanghai", "HongKong", "HaLong" } :: { MapId090 }
M.PROFILES = { "LITE", "BALANCED", "CINEMA" } :: { QualityProfile090 }
M.PRESETS = {
	"ClearMorning", "Overcast", "Sunset", "BlueHour", "Night",
	"LightRain", "HeavyRain", "Thunderstorm", "CoastalFog", "EmergencyBlackout",
} :: { WeatherPreset090 }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Per-map distinct visual identity (Section 14: NY urban glass/billboard, SH riverside mist, HK humid neon/wet, HL emerald karst)
local MAP_TINT: { [MapId090]: { tint: Color3, fogShift: Color3, sat: number, contrast: number, minAmbient: number } } = {
	NewYork  = { tint = rgb(246, 236, 224), fogShift = rgb(22, 26, 36), sat = 0.08, contrast = 0.08, minAmbient = 92 },
	Shanghai = { tint = rgb(232, 242, 252), fogShift = rgb(16, 28, 42), sat = 0.06, contrast = 0.07, minAmbient = 90 },
	HongKong = { tint = rgb(236, 246, 248), fogShift = rgb(14, 30, 38), sat = 0.05, contrast = 0.09, minAmbient = 94 },
	HaLong   = { tint = rgb(232, 250, 246), fogShift = rgb(18, 42, 46), sat = 0.07, contrast = 0.06, minAmbient = 98 },
}

local PRESET_BASE: { [WeatherPreset090]: {
	clock: number, bright: number, amb: { number }, fogD: number, bloom: number, rain: number, seaState: number,
} } = {
	ClearMorning      = { clock = 8.4,  bright = 2.65, amb = { 132, 144, 154 }, fogD = 0.20, bloom = 0.14, rain = 0.0, seaState = 0.65 },
	Overcast          = { clock = 14.5, bright = 2.05, amb = { 122, 132, 142 }, fogD = 0.28, bloom = 0.12, rain = 0.0, seaState = 0.90 },
	Sunset            = { clock = 17.7, bright = 2.25, amb = { 126, 104, 106 }, fogD = 0.26, bloom = 0.22, rain = 0.0, seaState = 0.85 },
	BlueHour          = { clock = 18.4, bright = 1.92, amb = { 104, 118, 138 }, fogD = 0.28, bloom = 0.20, rain = 0.15, seaState = 0.95 },
	Night             = { clock = 21.2, bright = 1.75, amb = { 96,  114, 134 }, fogD = 0.29, bloom = 0.23, rain = 0.0, seaState = 1.05 },
	LightRain         = { clock = 19.6, bright = 1.78, amb = { 98,  114, 130 }, fogD = 0.31, bloom = 0.21, rain = 0.45, seaState = 1.30 },
	HeavyRain         = { clock = 21.5, bright = 1.62, amb = { 92,  108, 126 }, fogD = 0.34, bloom = 0.24, rain = 0.92, seaState = 1.85 },
	Thunderstorm      = { clock = 22.8, bright = 1.56, amb = { 90,  108, 124 }, fogD = 0.35, bloom = 0.24, rain = 1.00, seaState = 2.35 },
	CoastalFog        = { clock = 7.2,  bright = 1.95, amb = { 116, 132, 138 }, fogD = 0.36, bloom = 0.15, rain = 0.05, seaState = 0.78 },
	EmergencyBlackout = { clock = 22.4, bright = 1.48, amb = { 92,  102, 116 }, fogD = 0.30, bloom = 0.20, rain = 0.20, seaState = 1.15 },
}

-- Profile budgets tuned for Intel Core i5-12450H + Intel UHD Graphics
M.PROFILE_BUDGETS = {
	LITE     = { maxParticles = 32,  maxDynamicLights = 4,  lod0Dist = 110, lod1Dist = 240, lod2Dist = 420, shadows = false, bloomScale = 0.55 },
	BALANCED = { maxParticles = 84,  maxDynamicLights = 10, lod0Dist = 180, lod1Dist = 360, lod2Dist = 640, shadows = true,  bloomScale = 0.85 },
	CINEMA   = { maxParticles = 160, maxDynamicLights = 18, lod0Dist = 260, lod1Dist = 520, lod2Dist = 920, shadows = true,  bloomScale = 1.00 },
}

-- Pure LOD level calculator with hysteresis (0=LOD0, 1=LOD1, 2=LOD2, 3=LOD3/Impostor)
function M.computeLodLevel(dist: number, currentLod: number, profile: QualityProfile090): number
	local b = M.PROFILE_BUDGETS[profile] or M.PROFILE_BUDGETS.BALANCED
	local hys = 14.0
	local target = if dist < b.lod0Dist then 0 elseif dist < b.lod1Dist then 1 elseif dist < b.lod2Dist then 2 else 3
	if target == currentLod then return currentLod end
	if target > currentLod then
		local bound = if currentLod == 0 then b.lod0Dist elseif currentLod == 1 then b.lod1Dist else b.lod2Dist
		return if dist > bound + hys then target else currentLod
	else
		local bound = if target == 0 then b.lod0Dist elseif target == 1 then b.lod1Dist else b.lod2Dist
		return if dist < bound - hys then target else currentLod
	end
end

local function upsertLighting(L: Instance, cls: string, name: string): any
	local ex = L:FindFirstChild(name)
	if ex and ex.ClassName == cls then return ex end
	local inst = Instance.new(cls :: any)
	inst.Name = name
	inst.Parent = L
	return inst
end

function M.applyMapWeather(mapId: MapId090, preset: WeatherPreset090, profile: QualityProfile090)
	local ok, L = pcall(function() return game:GetService("Lighting") end)
	if not ok or not L then return nil end
	local base = PRESET_BASE[preset] or PRESET_BASE.Night
	local mt = MAP_TINT[mapId] or MAP_TINT.NewYork
	local pb = M.PROFILE_BUDGETS[profile] or M.PROFILE_BUDGETS.BALANCED

	local ambR = math.max(mt.minAmbient, base.amb[1])
	local ambG = math.max(mt.minAmbient, base.amb[2])
	local ambB = math.max(mt.minAmbient, base.amb[3])

	;(L :: any).ClockTime = base.clock
	;(L :: any).Brightness = base.bright
	;(L :: any).Ambient = rgb(ambR, ambG, ambB)
	;(L :: any).OutdoorAmbient = rgb(math.min(255, ambR + 24), math.min(255, ambG + 24), math.min(255, ambB + 26))
	;(L :: any).GlobalShadows = pb.shadows

	local atmo = upsertLighting(L, "Atmosphere", "W090_Atmosphere")
	atmo.Density = math.min(0.38, base.fogD)
	atmo.Color = rgb(
		math.clamp(math.floor(ambR * 0.8 + mt.fogShift.R * 255), 30, 210),
		math.clamp(math.floor(ambG * 0.85 + mt.fogShift.G * 255), 40, 220),
		math.clamp(math.floor(ambB * 0.9 + mt.fogShift.B * 255), 50, 230)
	)

	local bloom = upsertLighting(L, "BloomEffect", "W090_Bloom")
	bloom.Intensity = math.min(0.26, base.bloom * pb.bloomScale)
	bloom.Threshold = 1.26
	bloom.Size = if profile == "LITE" then 12 else 18

	local cc = upsertLighting(L, "ColorCorrectionEffect", "W090_ColorCorrection")
	cc.Enabled = profile ~= "LITE"
	cc.TintColor = mt.tint
	cc.Saturation = mt.sat
	cc.Contrast = mt.contrast

	return {
		mapId = mapId,
		preset = preset,
		profile = profile,
		ambientFloor = math.min(ambR, ambG, ambB),
		bloomIntensity = bloom.Intensity,
		fogDensity = atmo.Density,
		rainRate = base.rain,
		seaState = base.seaState,
	}
end

function M.new(parent: Instance, chunkRegistry: { Pipeline.ChunkDescriptor }?, pipeOpts: any?)
	local pipe = Pipeline.new(pipeOpts or { maxSlots = 2 })
	local self: any = {
		parent = parent,
		chunks = chunkRegistry or {},
		pipeline = pipe,
		governor = nil :: any,
		activeMap = nil :: MapId090?,
		activeHandle = nil :: any,
		activeCorridor = nil :: any,
		activePreset = "Night" :: WeatherPreset090,
		activeProfile = "BALANCED" :: QualityProfile090,
		mapsLoadedCount = 0, -- invariant: ALWAYS <= 1!
		switchHistory = 0,
	}
	if okGov and BudgetGovernor and BudgetGovernor.new then
		self.governor = BudgetGovernor.new({ pipeline = pipe, streamingManager = self, initialTier = 3 })
	end

	function self.setDisplayMode(s: any, mode: Pipeline.DisplayMode092)
		return s.pipeline:setDisplayMode(mode, true)
	end

	-- Official Codex hook (Item 3): degrade environment FIRST and free old chunks when MechActor/MechBody hits mesh budget!
	function self.onActorMeshBudgetPressure(s: any, req: any?)
		if s.governor then
			return s.governor:onActorMeshBudgetPressure(req)
		end
		s.pipeline:unloadAll()
		s.pipeline:setDisplayMode("FALLBACK_ONLY", false)
		return { degraded = true, prevTier = 3, newTier = 1, freedSlots = 0, envSlotsHeld = 0, retryRecommended = true }
	end

	function self.getHeldResources(s: any)
		if s.governor then return s.governor:getHeldResources() end
		local tel = s.pipeline:getTelemetry()
		return { activeMap = tel.activeMap, activeTier = 3, envEditableSlotsHeld = tel.liveSlots, envLivePartsHeld = #s.pipeline.liveParts, envEstimatedMemKB = tel.estimatedMeshMemKB }
	end

	function self.unloadCurrent(s: any)
		s.pipeline:unloadAll()
		if s.activeCorridor then
			if s.activeCorridor.destroy then pcall(function() s.activeCorridor.destroy() end) end
			s.activeCorridor = nil
		end
		if s.activeHandle then
			if s.activeHandle.occlusion and s.activeHandle.occlusion.destroy then
				pcall(function() s.activeHandle.occlusion:destroy() end)
			end
			if s.activeHandle.destroy then
				s.activeHandle.destroy()
			elseif s.activeHandle.root then
				s.activeHandle.root:Destroy()
			end
			s.activeHandle = nil
		end
		s.activeMap = nil
		s.mapsLoadedCount = 0
	end

	function self.loadMap(s: any, mapId: MapId090, preset: WeatherPreset090?, profile: QualityProfile090?, opts: { useBoundedRetry: boolean?, maxRetries: number?, enforceManifest: boolean? }?)
		-- Strict single-map-in-RAM guarantee: unload previous map completely BEFORE creating new map!
		s:unloadCurrent()
		s.activeMap = mapId
		s.activePreset = preset or s.activePreset
		s.activeProfile = profile or s.activeProfile
		local isDay = (s.activePreset == "ClearMorning" or s.activePreset == "Overcast")

		-- Isolated staging scope (F08): builder parents ONLY into buildScope, never directly into s.parent.
		-- Ownership is structural (scope containment), never inferred from name, class, timing, or creation order.
		local buildScope = Instance.new("Folder")
		buildScope.Name = "__World092_BuildScope_" .. tostring(mapId)

		local okBuild, h: any = pcall(function()
			if mapId == "NewYork" then
				return WorldNY.build(buildScope, true)
			elseif mapId == "Shanghai" then
				return WorldSH.build(buildScope, true)
			elseif mapId == "HongKong" then
				return WorldHK.build(buildScope, isDay)
			else
				return WorldHL.build(buildScope, true)
			end
		end)
		if not okBuild then
			pcall(function() buildScope:Destroy() end)
			s.activeMap = nil
			s.activeHandle = nil
			s.mapsLoadedCount = 0
			error(h, 0)
		end

		if buildScope.GetChildren then
			for _, ch in ipairs(table.clone(buildScope:GetChildren())) do
				ch.Parent = s.parent
			end
		end
		if h and h.root and h.root.Parent ~= s.parent then
			h.root.Parent = s.parent
		end
		pcall(function() buildScope:Destroy() end)

		s.activeHandle = h
		if okHero and HeroCorridor and HeroCorridor.build then
			s.activeCorridor = HeroCorridor.build(h.root, mapId)
		end
		s.mapsLoadedCount = 1
		s.switchHistory += 1

		local mountOpts: any = { expectedDistricts = M.EXPECTED_DISTRICTS_BY_MAP[mapId] }
		if opts and opts.enforceManifest and okReqMan and RequiredManifest and RequiredManifest.getMapManifest then
			mountOpts.requiredManifest = RequiredManifest.getMapManifest(mapId)
		end

		local mountRes: any
		local retryInfo: any = nil
		if opts and opts.useBoundedRetry and s.governor then
			retryInfo = s.governor:mountWithBoundedRetry(mapId, h.root, s.chunks, mountOpts, opts.maxRetries or 2)
			mountRes = retryInfo.result
		else
			mountRes = s.pipeline:mountMapChunks(mapId, h.root, s.chunks, mountOpts)
		end
		local lightRes = M.applyMapWeather(mapId, s.activePreset, s.activeProfile)
		return { handle = h, corridor = s.activeCorridor, mount = mountRes, retry = retryInfo, lighting = lightRes }
	end

	function self.setWeather(s: any, preset: WeatherPreset090)
		s.activePreset = preset
		if s.activeMap then return M.applyMapWeather(s.activeMap, preset, s.activeProfile) end
		return nil
	end

	function self.setProfile(s: any, profile: QualityProfile090)
		s.activeProfile = profile
		if s.activeMap then return M.applyMapWeather(s.activeMap, s.activePreset, profile) end
		return nil
	end

	function self.stepActive(s: any, dt: number, elapsed: number, actorPos: Vector3?)
		local h = s.activeHandle
		if not h or not h.update then return end
		local isLite = (s.activeProfile == "LITE")
		if s.activeMap == "HongKong" then
			h.update(dt, isLite, actorPos)
		else
			h.update({ t = elapsed, wave = 1 }, isLite)
		end
	end

	function self.destroy(s: any)
		s:unloadCurrent()
	end

	return self
end

return M
