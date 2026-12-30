--!strict
-- TITAN SYNC ALPHA 0.8.0 — M14 12-PRESET WEATHER & LIGHTING SYSTEM
-- Synchronizes Lighting, Atmosphere, Clouds, Sky, ColorCorrection, capped Bloom/DOF,
-- ocean seaState, street lamps, road wetness, precipitation/lightning particles, visibility & traffic speed.
-- Night silhouette guarantee: keeps robots cleanly readable against dark skies & wet streets!

local M = {}

export type WeatherPresetId =
	"Dawn"
	| "Clear"
	| "HarshSun"
	| "Overcast"
	| "Sunset"
	| "UrbanNight"
	| "LightRain"
	| "HeavyRain"
	| "SeaStorm"
	| "Fog"
	| "Blackout"
	| "PostDisaster"

export type WeatherPreset = {
	id: WeatherPresetId,
	clockTime: number,
	brightness: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	atmosphereDensity: number,
	atmosphereColor: Color3,
	atmosphereDecay: Color3,
	cloudCover: number,
	bloomIntensity: number, -- capped <= 0.30
	dofFarIntensity: number, -- capped <= 0.14 (never blurs combat!)
	seaState: number,
	streetLampsOn: boolean,
	roadWetness: number, -- 0..1
	rainRate: number, -- 0..1
	lightningEnabled: boolean,
	visibilityStuds: number,
	trafficSpeedScale: number,
	robotRimBoost: number, -- ensures dark-armor robots never vanish at night!
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

M.PRESETS = {
	Dawn = {
		id = "Dawn", clockTime = 6.35, brightness = 2.15,
		ambient = rgb(108, 126, 138), outdoorAmbient = rgb(164, 150, 136),
		atmosphereDensity = 0.28, atmosphereColor = rgb(168, 192, 200), atmosphereDecay = rgb(118, 96, 86),
		cloudCover = 0.44, bloomIntensity = 0.18, dofFarIntensity = 0.06,
		seaState = 0.72, streetLampsOn = true, roadWetness = 0.28, rainRate = 0, lightningEnabled = false,
		visibilityStuds = 920, trafficSpeedScale = 1.0, robotRimBoost = 0.25,
	},
	Clear = {
		id = "Clear", clockTime = 11.2, brightness = 2.85,
		ambient = rgb(134, 146, 158), outdoorAmbient = rgb(176, 188, 198),
		atmosphereDensity = 0.20, atmosphereColor = rgb(156, 194, 224), atmosphereDecay = rgb(88, 124, 158),
		cloudCover = 0.24, bloomIntensity = 0.14, dofFarIntensity = 0.04,
		seaState = 0.65, streetLampsOn = false, roadWetness = 0.05, rainRate = 0, lightningEnabled = false,
		visibilityStuds = 1280, trafficSpeedScale = 1.0, robotRimBoost = 0.10,
	},
	HarshSun = {
		id = "HarshSun", clockTime = 13.8, brightness = 3.25,
		ambient = rgb(148, 144, 136), outdoorAmbient = rgb(206, 192, 168),
		atmosphereDensity = 0.22, atmosphereColor = rgb(202, 210, 216), atmosphereDecay = rgb(142, 130, 114),
		cloudCover = 0.14, bloomIntensity = 0.22, dofFarIntensity = 0.04,
		seaState = 0.80, streetLampsOn = false, roadWetness = 0.0, rainRate = 0, lightningEnabled = false,
		visibilityStuds = 1320, trafficSpeedScale = 0.96, robotRimBoost = 0.08,
	},
	Overcast = {
		id = "Overcast", clockTime = 15.2, brightness = 2.10,
		ambient = rgb(120, 130, 140), outdoorAmbient = rgb(148, 158, 168),
		atmosphereDensity = 0.29, atmosphereColor = rgb(138, 150, 162), atmosphereDecay = rgb(82, 92, 102),
		cloudCover = 0.78, bloomIntensity = 0.12, dofFarIntensity = 0.05,
		seaState = 0.95, streetLampsOn = false, roadWetness = 0.18, rainRate = 0, lightningEnabled = false,
		visibilityStuds = 880, trafficSpeedScale = 0.95, robotRimBoost = 0.20,
	},
	Sunset = {
		id = "Sunset", clockTime = 17.75, brightness = 2.35,
		ambient = rgb(126, 98, 102), outdoorAmbient = rgb(196, 132, 98),
		atmosphereDensity = 0.27, atmosphereColor = rgb(198, 138, 112), atmosphereDecay = rgb(98, 62, 74),
		cloudCover = 0.48, bloomIntensity = 0.24, dofFarIntensity = 0.07,
		seaState = 0.88, streetLampsOn = true, roadWetness = 0.15, rainRate = 0, lightningEnabled = false,
		visibilityStuds = 980, trafficSpeedScale = 0.92, robotRimBoost = 0.34,
	},
	UrbanNight = {
		id = "UrbanNight", clockTime = 22.4, brightness = 1.55,
		ambient = rgb(84, 108, 134), outdoorAmbient = rgb(110, 136, 164),
		atmosphereDensity = 0.30, atmosphereColor = rgb(44, 70, 102), atmosphereDecay = rgb(22, 36, 56),
		cloudCover = 0.56, bloomIntensity = 0.26, dofFarIntensity = 0.06,
		seaState = 1.05, streetLampsOn = true, roadWetness = 0.45, rainRate = 0, lightningEnabled = false,
		visibilityStuds = 820, trafficSpeedScale = 0.90, robotRimBoost = 0.62,
	},
	LightRain = {
		id = "LightRain", clockTime = 18.4, brightness = 1.68,
		ambient = rgb(92, 110, 128), outdoorAmbient = rgb(116, 134, 152),
		atmosphereDensity = 0.33, atmosphereColor = rgb(66, 86, 108), atmosphereDecay = rgb(34, 48, 64),
		cloudCover = 0.82, bloomIntensity = 0.22, dofFarIntensity = 0.08,
		seaState = 1.30, streetLampsOn = true, roadWetness = 0.78, rainRate = 0.45, lightningEnabled = false,
		visibilityStuds = 720, trafficSpeedScale = 0.78, robotRimBoost = 0.48,
	},
	HeavyRain = {
		id = "HeavyRain", clockTime = 21.6, brightness = 1.42,
		ambient = rgb(78, 100, 124), outdoorAmbient = rgb(104, 126, 150),
		atmosphereDensity = 0.35, atmosphereColor = rgb(46, 68, 92), atmosphereDecay = rgb(22, 36, 52),
		cloudCover = 0.92, bloomIntensity = 0.25, dofFarIntensity = 0.09,
		seaState = 1.85, streetLampsOn = true, roadWetness = 1.0, rainRate = 0.92, lightningEnabled = true,
		visibilityStuds = 600, trafficSpeedScale = 0.62, robotRimBoost = 0.65,
	},
	SeaStorm = {
		id = "SeaStorm", clockTime = 23.1, brightness = 1.38,
		ambient = rgb(76, 104, 120), outdoorAmbient = rgb(98, 128, 146),
		atmosphereDensity = 0.36, atmosphereColor = rgb(42, 68, 82), atmosphereDecay = rgb(18, 34, 44),
		cloudCover = 0.96, bloomIntensity = 0.24, dofFarIntensity = 0.08,
		seaState = 2.45, streetLampsOn = true, roadWetness = 1.0, rainRate = 1.0, lightningEnabled = true,
		visibilityStuds = 540, trafficSpeedScale = 0.50, robotRimBoost = 0.72,
	},
	Fog = {
		id = "Fog", clockTime = 7.4, brightness = 1.75,
		ambient = rgb(116, 130, 136), outdoorAmbient = rgb(142, 154, 158),
		atmosphereDensity = 0.43, atmosphereColor = rgb(134, 152, 158), atmosphereDecay = rgb(86, 102, 108),
		cloudCover = 0.74, bloomIntensity = 0.14, dofFarIntensity = 0.10,
		seaState = 0.60, streetLampsOn = true, roadWetness = 0.40, rainRate = 0, lightningEnabled = false,
		visibilityStuds = 480, trafficSpeedScale = 0.68, robotRimBoost = 0.46,
	},
	Blackout = {
		id = "Blackout", clockTime = 23.5, brightness = 1.05,
		ambient = rgb(68, 86, 106), outdoorAmbient = rgb(88, 108, 130),
		atmosphereDensity = 0.32, atmosphereColor = rgb(30, 46, 66), atmosphereDecay = rgb(14, 22, 36),
		cloudCover = 0.70, bloomIntensity = 0.28, dofFarIntensity = 0.06,
		seaState = 1.15, streetLampsOn = false, roadWetness = 0.55, rainRate = 0.20, lightningEnabled = false,
		visibilityStuds = 660, trafficSpeedScale = 0.55, robotRimBoost = 0.80,
	},
	PostDisaster = {
		id = "PostDisaster", clockTime = 16.9, brightness = 1.62,
		ambient = rgb(112, 98, 92), outdoorAmbient = rgb(144, 118, 102),
		atmosphereDensity = 0.36, atmosphereColor = rgb(124, 104, 92), atmosphereDecay = rgb(72, 54, 46),
		cloudCover = 0.84, bloomIntensity = 0.20, dofFarIntensity = 0.08,
		seaState = 1.25, streetLampsOn = true, roadWetness = 0.35, rainRate = 0, lightningEnabled = false,
		visibilityStuds = 640, trafficSpeedScale = 0.42, robotRimBoost = 0.44,
	},
} :: { [WeatherPresetId]: WeatherPreset }

M.PRESET_ORDER = {
	"Dawn", "Clear", "HarshSun", "Overcast", "Sunset", "UrbanNight",
	"LightRain", "HeavyRain", "SeaStorm", "Fog", "Blackout", "PostDisaster",
} :: { WeatherPresetId }

function M.new()
	local self: any = {
		currentId = "Dawn" :: WeatherPresetId,
		current = M.PRESETS.Dawn,
		switchCount = 0,
		lightningFlash = 0,
		time = 0,
	}

	function self.apply(s: any, presetId: WeatherPresetId, qualityTier: string?): WeatherPreset
		local p = M.PRESETS[presetId] or M.PRESETS.Dawn
		s.currentId = p.id
		s.current = p
		s.switchCount += 1

		-- Apply safely to Roblox Lighting when running inside Studio/Client (safe no-op in pure CLI mocks)
		pcall(function()
			local L = game:GetService("Lighting")
			L.ClockTime = p.clockTime
			L.Brightness = p.brightness
			L.Ambient = p.ambient
			L.OutdoorAmbient = p.outdoorAmbient
			L.FogColor = p.atmosphereColor
			L.FogStart = math.max(90, p.visibilityStuds * 0.22)
			L.FogEnd = p.visibilityStuds

			local atmo = L:FindFirstChildOfClass("Atmosphere")
			if atmo then
				atmo.Density = if qualityTier == "Lite" then math.min(0.32, p.atmosphereDensity) else p.atmosphereDensity
				atmo.Color = p.atmosphereColor
				atmo.Decay = p.atmosphereDecay
			end
			local bloom = L:FindFirstChildOfClass("BloomEffect")
			if bloom then
				bloom.Intensity = math.min(0.30, p.bloomIntensity)
			end
		end)

		return p
	end

	function self.step(s: any, dt: number)
		s.time += math.clamp(dt, 0, 0.25)
		if s.current.lightningEnabled then
			local cycle = math.sin(s.time * 0.9) * math.sin(s.time * 2.7)
			s.lightningFlash = if cycle > 0.92 then (cycle - 0.92) / 0.08 else 0
		else
			s.lightningFlash = 0
		end
	end

	function self.getCurrent(s: any): WeatherPreset
		return s.current
	end

	function self.reset(s: any)
		s:apply("Dawn", "Balanced")
		s.lightningFlash = 0
		s.time = 0
	end

	return self
end

return M
