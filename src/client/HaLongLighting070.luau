--!strict
-- HaLongLighting070.luau
-- TITAN SYNC — Ha Long Bay Environment & Ocean Overhaul (Stage IX: 6 Cinematic Lighting Presets)
-- Presets: Dawn, ClearDay, Sunset, Overcast, Thunderstorm, Night
-- Eliminates blinding whiteout fog so karst silhouettes, dark Mechs & Kaiju read crisply at every distance!

export type LightingPreset = "Dawn" | "ClearDay" | "Sunset" | "Overcast" | "Thunderstorm" | "Night"

export type PresetConfig = {
	name: LightingPreset,
	clockTime: number,
	brightness: number,
	ambient: { number },
	outdoorAmbient: { number },
	fogColor: { number },
	fogStart: number,
	fogEnd: number,
	atmosphereDensity: number, -- strictly capped <= 0.34 (NO milky whiteout!)
	atmosphereHaze: number,
	glare: number,
	stormWaveGain: number,
	silhouetteContrastRatio: number,
}

local PRESETS: { [LightingPreset]: PresetConfig } = {
	Dawn = {
		name = "Dawn",
		clockTime = 6.35,
		brightness = 2.45,
		ambient = { 76, 94, 108 },
		outdoorAmbient = { 164, 134, 118 },
		fogColor = { 168, 146, 138 },
		fogStart = 240,
		fogEnd = 1350,
		atmosphereDensity = 0.24,
		atmosphereHaze = 1.15,
		glare = 0.32,
		stormWaveGain = 0.85,
		silhouetteContrastRatio = 4.6,
	},
	ClearDay = {
		name = "ClearDay",
		clockTime = 14.5,
		brightness = 3.15,
		ambient = { 82, 108, 114 },
		outdoorAmbient = { 156, 182, 190 },
		fogColor = { 142, 186, 198 },
		fogStart = 320,
		fogEnd = 1650,
		atmosphereDensity = 0.18,
		atmosphereHaze = 0.72,
		glare = 0.18,
		stormWaveGain = 1.0,
		silhouetteContrastRatio = 5.4,
	},
	Sunset = {
		name = "Sunset",
		clockTime = 17.85,
		brightness = 2.60,
		ambient = { 88, 66, 78 },
		outdoorAmbient = { 210, 128, 86 },
		fogColor = { 192, 114, 78 },
		fogStart = 260,
		fogEnd = 1420,
		atmosphereDensity = 0.22,
		atmosphereHaze = 1.25,
		glare = 0.48,
		stormWaveGain = 1.05,
		silhouetteContrastRatio = 5.8,
	},
	Overcast = {
		name = "Overcast",
		clockTime = 11.4,
		brightness = 1.95,
		ambient = { 74, 88, 92 },
		outdoorAmbient = { 126, 140, 144 },
		fogColor = { 116, 134, 138 },
		fogStart = 220,
		fogEnd = 1180,
		atmosphereDensity = 0.28,
		atmosphereHaze = 1.35,
		glare = 0.08,
		stormWaveGain = 1.15,
		silhouetteContrastRatio = 4.2,
	},
	Thunderstorm = {
		name = "Thunderstorm",
		clockTime = 16.2,
		brightness = 1.35,
		ambient = { 44, 62, 74 },
		outdoorAmbient = { 76, 102, 118 },
		fogColor = { 48, 68, 78 },
		fogStart = 185,
		fogEnd = 960,
		atmosphereDensity = 0.32,
		atmosphereHaze = 1.55,
		glare = 0.12,
		stormWaveGain = 2.15,
		silhouetteContrastRatio = 4.9,
	},
	Night = {
		name = "Night",
		clockTime = 22.6,
		brightness = 1.45,
		ambient = { 34, 54, 74 },
		outdoorAmbient = { 62, 92, 122 },
		fogColor = { 22, 42, 62 },
		fogStart = 210,
		fogEnd = 1120,
		atmosphereDensity = 0.26,
		atmosphereHaze = 1.05,
		glare = 0.15,
		stormWaveGain = 1.25,
		silhouetteContrastRatio = 5.1,
	},
}

local HaLongLighting070 = {}
HaLongLighting070.PRESET_ORDER = { "Dawn", "ClearDay", "Sunset", "Overcast", "Thunderstorm", "Night" } :: { LightingPreset }

function HaLongLighting070.getPreset(preset: LightingPreset): PresetConfig
	return PRESETS[preset] or PRESETS.ClearDay
end

function HaLongLighting070.apply(preset: LightingPreset, qualityTier: string?, lightingService: any?): PresetConfig
	local cfg = HaLongLighting070.getPreset(preset)
	local isLite = qualityTier == "Lite"
	local L = lightingService
	if not L then
		local ok, svc = pcall(function() return game:GetService("Lighting") end)
		if ok then L = svc end
	end
	if L and type(L) ~= "table" then
		pcall(function()
			L.ClockTime = cfg.clockTime
			L.Brightness = cfg.brightness
			L.Ambient = Color3.fromRGB(cfg.ambient[1], cfg.ambient[2], cfg.ambient[3])
			L.OutdoorAmbient = Color3.fromRGB(cfg.outdoorAmbient[1], cfg.outdoorAmbient[2], cfg.outdoorAmbient[3])
			L.FogColor = Color3.fromRGB(cfg.fogColor[1], cfg.fogColor[2], cfg.fogColor[3])
			L.FogStart = if isLite then cfg.fogStart + 60 else cfg.fogStart
			L.FogEnd = if isLite then cfg.fogEnd + 180 else cfg.fogEnd
			L.EnvironmentDiffuseScale = 0.62
			L.EnvironmentSpecularScale = if isLite then 0.45 else 0.82
		end)
	end
	return cfg
end

return HaLongLighting070
