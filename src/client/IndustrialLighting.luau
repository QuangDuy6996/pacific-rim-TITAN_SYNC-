--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07)
-- Module 01/10: IndustrialLighting.luau
-- 6 Lighting Presets (MaintenanceDay, MaintenanceNight, EmergencyRepair, ReactorStartup, Deployment, Shutdown)
-- + Quality LOD (Cinema / Balanced / Lite) + Real-time response to context.reactor (0..1) & context.heat (0..1)
-- + Accessibility reduceFx clamp (disables harsh strobing). Zero runtime Instance.new inside Update().

local IndustrialLighting = {}

export type LightPreset =
	"MaintenanceDay"
	| "MaintenanceNight"
	| "EmergencyRepair"
	| "ReactorStartup"
	| "Deployment"
	| "Shutdown"

export type QualityTier = "Cinema" | "Balanced" | "Lite"

export type LightingHandle = {
	preset: LightPreset,
	quality: QualityTier,
	reduceFx: boolean,
	root: Instance,
	SetPreset: (self: LightingHandle, preset: LightPreset) -> (),
	SetQuality: (self: LightingHandle, quality: QualityTier, reduceFx: boolean?) -> (),
	TriggerVoltageDip: (self: LightingHandle, duration: number) -> (),
	Update: (self: LightingHandle, dt: number, reactor: number?, heat: number?) -> (),
	Reset: (self: LightingHandle) -> (),
	Destroy: (self: LightingHandle) -> (),
	GetState: (self: LightingHandle) -> {
		preset: LightPreset,
		quality: QualityTier,
		dipRemaining: number,
		overheadBrightness: number,
		reactorLightBrightness: number,
		alarmIntensity: number,
	},
}

type PresetConfig = {
	clockTime: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	brightness: number,
	overheadColor: Color3,
	overheadBrightness: number,
	rimColor: Color3,
	rimBrightness: number,
	gateColor: Color3,
	gateBrightness: number,
	alarmColor: Color3,
	alarmRate: number,
}

local rgb = Color3.fromHex
local V, F = Vector3.new, CFrame.new

local PRESETS: { [LightPreset]: PresetConfig } = {
	MaintenanceDay = {
		clockTime = 13.5,
		ambient = rgb("334454"),
		outdoorAmbient = rgb("465a6e"),
		brightness = 2.1,
		overheadColor = rgb("d8efff"),
		overheadBrightness = 2.4,
		rimColor = rgb("7bc8ff"),
		rimBrightness = 1.6,
		gateColor = rgb("b4d8f2"),
		gateBrightness = 1.9,
		alarmColor = rgb("ff9b24"),
		alarmRate = 0.0,
	},
	MaintenanceNight = {
		clockTime = 22.8,
		ambient = rgb("111c2b"),
		outdoorAmbient = rgb("162438"),
		brightness = 1.25,
		overheadColor = rgb("9ad8ff"),
		overheadBrightness = 2.8,
		rimColor = rgb("46aaff"),
		rimBrightness = 2.2,
		gateColor = rgb("3d7ec4"),
		gateBrightness = 1.3,
		alarmColor = rgb("ff8c1a"),
		alarmRate = 0.45,
	},
	EmergencyRepair = {
		clockTime = 23.4,
		ambient = rgb("261012"),
		outdoorAmbient = rgb("1d0c0e"),
		brightness = 0.95,
		overheadColor = rgb("ff4e33"),
		overheadBrightness = 1.7,
		rimColor = rgb("ff7c24"),
		rimBrightness = 2.5,
		gateColor = rgb("6b1c18"),
		gateBrightness = 0.9,
		alarmColor = rgb("ff2418"),
		alarmRate = 2.2,
	},
	ReactorStartup = {
		clockTime = 23.0,
		ambient = rgb("142030"),
		outdoorAmbient = rgb("1c2e44"),
		brightness = 1.35,
		overheadColor = rgb("80ceff"),
		overheadBrightness = 2.2,
		rimColor = rgb("ff8e28"),
		rimBrightness = 2.6,
		gateColor = rgb("4b82b8"),
		gateBrightness = 1.4,
		alarmColor = rgb("ff991f"),
		alarmRate = 1.4,
	},
	Deployment = {
		clockTime = 22.0,
		ambient = rgb("1a2a3e"),
		outdoorAmbient = rgb("26405c"),
		brightness = 1.65,
		overheadColor = rgb("b6e4ff"),
		overheadBrightness = 3.0,
		rimColor = rgb("58c8ff"),
		rimBrightness = 2.4,
		gateColor = rgb("8ed4ff"),
		gateBrightness = 3.8,
		alarmColor = rgb("ffb628"),
		alarmRate = 1.8,
	},
	Shutdown = {
		clockTime = 0.5,
		ambient = rgb("070c14"),
		outdoorAmbient = rgb("080e18"),
		brightness = 0.45,
		overheadColor = rgb("3a5b7a"),
		overheadBrightness = 0.45,
		rimColor = rgb("244260"),
		rimBrightness = 0.35,
		gateColor = rgb("192b40"),
		gateBrightness = 0.3,
		alarmColor = rgb("cc3218"),
		alarmRate = 0.25,
	},
}

local function makeFixture(parent: Instance, name: string, pos: Vector3, color: Color3, range: number, shadows: boolean): (Part, PointLight)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = V(2.8, 0.35, 1.0)
	p.CFrame = F(pos)
	p.Parent = parent

	local l = Instance.new("PointLight")
	l.Name = name .. "_Light"
	l.Color = color
	l.Brightness = 1.5
	l.Range = range
	l.Shadows = shadows
	l.Parent = p
	return p, l
end

function IndustrialLighting.new(parent: Instance, initialPreset: LightPreset?, quality: QualityTier?): LightingHandle
	local folder = Instance.new("Folder")
	folder.Name = "HangarV3_IndustrialLighting"
	folder.Parent = parent

	local preset: LightPreset = initialPreset or "MaintenanceNight"
	local tier: QualityTier = quality or "Balanced"
	local reduceFx = false
	local clock = 0.0
	local dipDuration = 0.0
	local dipRemaining = 0.0
	local destroyed = false

	-- Pre-allocated lighting fixtures (zero runtime Instance.new!)
	local overheadParts: { Part } = {}
	local overheadLights: { PointLight } = {}
	local overheadPositions = {
		V(-12, 40.5, -10),
		V(12, 40.5, -10),
		V(-12, 40.5, 10),
		V(12, 40.5, 10),
	}
	for i, pos in ipairs(overheadPositions) do
		local p, l = makeFixture(folder, "OverheadBayLight_" .. tostring(i), pos, rgb("9ad8ff"), 58, i <= 2)
		table.insert(overheadParts, p)
		table.insert(overheadLights, l)
	end

	local rimPart, rimLight = makeFixture(folder, "RearGantryRimLight", V(0, 34, 16), rgb("46aaff"), 54, false)
	local gatePart, gateLight = makeFixture(folder, "DeploymentGateFlood", V(0, 22, -31), rgb("3d7ec4"), 60, false)
	local reactorPart, reactorLight = makeFixture(folder, "ReactorBounceLight", V(0, 20.5, -4.5), rgb("ff6614"), 28, false)
	reactorPart.Transparency = 1 -- Pure bounce emitter tracking mech chest reactor!
	local alarmLPart, alarmLLight = makeFixture(folder, "AlarmBeacon_L", V(-15, 32, -31), rgb("ff8c1a"), 26, false)
	local alarmRPart, alarmRLight = makeFixture(folder, "AlarmBeacon_R", V(15, 32, -31), rgb("ff8c1a"), 26, false)

	local curOverheadB = 2.0
	local curReactorB = 0.8
	local curAlarmI = 0.0

	local function applyLightingService(cfg: PresetConfig)
		pcall(function()
			local lighting = game:GetService("Lighting")
			if lighting then
				lighting.ClockTime = cfg.clockTime
				lighting.Brightness = cfg.brightness
				lighting.Ambient = cfg.ambient
				lighting.OutdoorAmbient = cfg.outdoorAmbient
			end
		end)
	end

	local function applyQualityCaps()
		local shadowOn = tier == "Cinema"
		local maxOverhead = if tier == "Lite" then 2 else 4
		for i, l in ipairs(overheadLights) do
			l.Enabled = i <= maxOverhead
			l.Shadows = shadowOn and i <= 2
		end
		rimLight.Enabled = tier ~= "Lite"
		gateLight.Enabled = true
		alarmRLight.Enabled = tier ~= "Lite"
	end

	local handle: LightingHandle = {
		preset = preset,
		quality = tier,
		reduceFx = reduceFx,
		root = folder,
		SetPreset = function(self, nextPreset)
			if not PRESETS[nextPreset] then
				return
			end
			preset = nextPreset
			self.preset = nextPreset
			applyLightingService(PRESETS[preset])
		end,
		SetQuality = function(self, nextQuality, nextReduceFx)
			tier = nextQuality
			self.quality = nextQuality
			if nextReduceFx ~= nil then
				reduceFx = nextReduceFx
				self.reduceFx = nextReduceFx
			end
			applyQualityCaps()
		end,
		TriggerVoltageDip = function(_, duration)
			dipDuration = math.max(0.25, duration)
			dipRemaining = dipDuration
		end,
		Update = function(_, dt, reactor, heat)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.25)
			clock += step
			local cfg = PRESETS[preset]
			local rVal = math.clamp(reactor or 0.25, 0, 1)
			local hVal = math.clamp(heat or 0.0, 0, 1)

			-- Voltage sag during ReactorStartup (smooth industrial dimming + gentle recovery!)
			local dipMul = 1.0
			if dipRemaining > 0 then
				dipRemaining = math.max(0, dipRemaining - step)
				local u = 1.0 - (dipRemaining / math.max(0.001, dipDuration))
				local dipCurve = math.sin(u * math.pi)
				local flutter = if reduceFx then 0.0 else 0.08 * math.sin(clock * 28.0)
				dipMul = math.clamp(1.0 - 0.58 * dipCurve + flutter, 0.22, 1.0)
			end

			local qualityScale = if tier == "Cinema" then 1.0 elseif tier == "Balanced" then 0.9 else 0.78
			curOverheadB = cfg.overheadBrightness * dipMul * qualityScale
			for i, l in ipairs(overheadLights) do
				l.Color = cfg.overheadColor
				l.Brightness = curOverheadB
				overheadParts[i].Color = cfg.overheadColor
			end

			rimLight.Color = cfg.rimColor
			rimLight.Brightness = cfg.rimBrightness * dipMul * qualityScale
			rimPart.Color = cfg.rimColor

			gateLight.Color = cfg.gateColor
			gateLight.Brightness = cfg.gateBrightness * qualityScale
			gatePart.Color = cfg.gateColor

			-- Reactor chest bounce reacts continuously to context.reactor & context.heat!
			local warmShift = Color3.new(
				1.0,
				math.clamp(0.45 + 0.35 * (1.0 - hVal), 0.18, 0.85),
				math.clamp(0.08 + 0.55 * rVal * (1.0 - hVal * 0.7), 0.04, 0.78)
			)
			curReactorB = (0.4 + 3.2 * rVal + 1.2 * hVal) * qualityScale
			reactorLight.Color = warmShift
			reactorLight.Brightness = curReactorB

			-- Alarm beacons (smooth sine pulse; steady dim glow if reduceFx is enabled!)
			local alarmWave = 0.0
			if cfg.alarmRate > 0 then
				if reduceFx then
					alarmWave = 0.65
				else
					alarmWave = 0.25 + 0.75 * (0.5 + 0.5 * math.sin(clock * cfg.alarmRate * math.pi * 2.0))
				end
			end
			curAlarmI = alarmWave
			alarmLLight.Color = cfg.alarmColor
			alarmRLight.Color = cfg.alarmColor
			alarmLLight.Brightness = alarmWave * 2.4 * qualityScale
			alarmRLight.Brightness = alarmWave * 2.4 * qualityScale
			alarmLPart.Color = cfg.alarmColor
			alarmRPart.Color = cfg.alarmColor
		end,
		Reset = function(self)
			clock = 0.0
			dipDuration = 0.0
			dipRemaining = 0.0
			self:SetPreset("MaintenanceNight")
			self:Update(0, 0.25, 0.0)
		end,
		Destroy = function(_)
			if destroyed then
				return
			end
			destroyed = true
			folder:Destroy()
		end,
		GetState = function(_)
			return {
				preset = preset,
				quality = tier,
				dipRemaining = dipRemaining,
				overheadBrightness = curOverheadB,
				reactorLightBrightness = curReactorB,
				alarmIntensity = curAlarmI,
			}
		end,
	}

	applyQualityCaps()
	applyLightingService(PRESETS[preset])
	handle:Update(0, 0.25, 0.0)
	return handle
end

return IndustrialLighting
