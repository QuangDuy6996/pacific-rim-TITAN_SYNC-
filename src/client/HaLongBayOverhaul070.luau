--!strict
-- HaLongBayOverhaul070.luau
-- TITAN SYNC — Ha Long Bay Environment & Ocean Overhaul Master Controller (Stages III–X)
-- Unifies Bathymetry, Multi-Layer Ocean Engine, Helicopter DropFX Bridge, Living Bay Ecosystem & Destruction,
-- and 6 Cinematic Lighting Presets under strict Lite/Balanced/Cinema performance budgets (Intel UHD i5-12450H).

local HaLongBathymetry = require(script.Parent.HaLongBathymetry)
local HaLongOceanEngine = require(script.Parent.HaLongOceanEngine)
local HaLongDropFXBridge = require(script.Parent.HaLongDropFXBridge)
local HaLongLivingBay = require(script.Parent.HaLongLivingBay)
local HaLongLighting070 = require(script.Parent.HaLongLighting070)

export type QualityTier = "Lite" | "Balanced" | "Cinema"
export type LightingPreset = HaLongLighting070.LightingPreset

local HaLongBayOverhaul070 = {}
HaLongBayOverhaul070.__index = HaLongBayOverhaul070
HaLongBayOverhaul070.VERSION = "0.7.0-HaLong"

function HaLongBayOverhaul070.new(opts: {
	parent: Instance?,
	quality: QualityTier?,
	lighting: LightingPreset?,
	waterY: number?,
	robotHeight: number?,
}?)
	local cfg = opts or {}
	local tier: QualityTier = cfg.quality or "Balanced"
	local preset: LightingPreset = cfg.lighting or "ClearDay"

	local self = setmetatable({}, HaLongBayOverhaul070)
	self.quality = tier
	self.lightingPreset = preset
	self.simTime = 0.0

	self.bathymetry = HaLongBathymetry.new(cfg.waterY or 0.0, cfg.robotHeight or 27.0)
	self.bathymetry:registerDefaultArchipelago()

	self.ocean = HaLongOceanEngine.new({
		parent = cfg.parent,
		bathymetry = self.bathymetry,
		quality = tier,
		waterY = cfg.waterY or 0.0,
	})

	self.dropFX = HaLongDropFXBridge.new(self.ocean, self.bathymetry)

	self.livingBay = HaLongLivingBay.new({
		parent = cfg.parent,
		ocean = self.ocean,
		quality = tier,
	})
	self.livingBay:populateDefaultBay()

	self.telemetry = {
		lastStepMs = 0.0,
		peakStepMs = 0.0,
		frameCount = 0,
	}

	self:setLighting(preset)
	return self
end

function HaLongBayOverhaul070:setLighting(preset: LightingPreset)
	self.lightingPreset = preset
	local lCfg = HaLongLighting070.apply(preset, self.quality)
	self.ocean:setStormGain(lCfg.stormWaveGain)
	return lCfg
end

function HaLongBayOverhaul070:setQuality(tier: QualityTier)
	self.quality = tier
	self.ocean:setQuality(tier)
	self.livingBay.quality = tier
	HaLongLighting070.apply(self.lightingPreset, tier)
end

function HaLongBayOverhaul070:setCameraPosition(pos: Vector3)
	self.ocean:setCameraPosition(pos)
	self.livingBay.cameraPos = pos
end

-- Convenience forwarding for Claude's Helicopter Drop contract
function HaLongBayOverhaul070:dispatchDropEvent(payload: HaLongDropFXBridge.DropEventPayload): (boolean, string)
	return self.dropFX:onDropEvent(payload)
end

function HaLongBayOverhaul070:step(dt: number)
	local t0 = os.clock()
	self.simTime += dt
	self.dropFX:step(dt)
	self.ocean:step(dt)
	self.livingBay:step(dt)
	local ms = (os.clock() - t0) * 1000
	self.telemetry.lastStepMs = ms
	if ms > self.telemetry.peakStepMs then
		self.telemetry.peakStepMs = ms
	end
	self.telemetry.frameCount += 1
end

function HaLongBayOverhaul070:getTelemetry(): { [string]: any }
	return {
		version = HaLongBayOverhaul070.VERSION,
		quality = self.quality,
		lighting = self.lightingPreset,
		simTime = self.simTime,
		lastStepMs = self.telemetry.lastStepMs,
		peakStepMs = self.telemetry.peakStepMs,
		activeWaves = self.ocean.stats.activeRings,
		activeFoam = self.ocean.stats.activeFoam,
		culledFoam = self.ocean.stats.culledNodes,
		vesselsRocked = self.livingBay.stats.vesselsRocked,
		vesselsDamaged = self.livingBay.stats.vesselsDamaged,
		vesselsSunk = self.livingBay.stats.vesselsSunk,
		sleepingVessels = self.livingBay.stats.sleepingVessels,
		civiliansEvacuated = self.livingBay.stats.civiliansEvacuated,
		civiliansSafe = self.livingBay.stats.civiliansSafe,
		dropStage = self.dropFX.currentStage,
	}
end

function HaLongBayOverhaul070:reset()
	self.simTime = 0
	self.telemetry.lastStepMs = 0
	self.telemetry.peakStepMs = 0
	self.telemetry.frameCount = 0
	self.dropFX:reset()
	self.ocean:reset()
	self.livingBay:reset()
end

function HaLongBayOverhaul070:destroy()
	self:reset()
	self.ocean:destroy()
	self.livingBay:destroy()
end

return HaLongBayOverhaul070
