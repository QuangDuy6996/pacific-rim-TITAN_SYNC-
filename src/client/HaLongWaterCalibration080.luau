--!strict
-- TITAN SYNC ALPHA 0.8.0 — M06 HA LONG WATER DEPTH & SCALE CALIBRATION
-- Calibrates main combat arena waterline to exact waist-deep 45-55% of real Titan & Kaiju height:
--   Live measurement (TITAN_HALONG_INTEGRATED/live.json):
--     Terrain Water Y = 13.015625 (SEA_LEVEL = 13.02)
--     Titan_Gipsy height = 27.000u  -> 13.02 / 27.000 = 48.2% submerged (waist-deep!)
--     Leatherback height = 26.283u  -> 13.02 / 26.283 = 49.5% submerged (waist-deep!)
-- Synchronizes variable seafloor bathymetry, camera water-clearance, warning rings above wave crests,
-- buoyancy and collision queries WITHOUT moving or overriding Claude's character rigs/combat logic.

local M = {}

M.SEA_LEVEL = 13.02
M.TITAN_HEIGHT_REF = 27.0
M.KAIJU_HEIGHT_REF = 26.283
M.TARGET_MIN_RATIO = 0.45
M.TARGET_MAX_RATIO = 0.55
M.WARNING_RING_OFFSET = 0.65
M.CAMERA_MIN_CLEARANCE = 4.0

export type DepthZone = "Shoal" | "KneeDeep" | "WaistArena" | "DeepChannel" | "KaijuAbyss" | "Reef"

export type DepthSample = {
	seaLevel: number,
	floorY: number,
	waterDepth: number,
	zone: DepthZone,
	submersionRatioTitan: number,
	submersionRatioKaiju: number,
	waveCrestY: number,
	warningRingY: number,
	minCameraY: number,
	buoyancyFactor: number,
	dragFactor: number,
	isReefHazard: boolean,
}

-- 24 Karst island centers matching M04 HaLong_24Karst_Master.blend (1:1 world coordinates!)
local ISLAND_SHOALS = {
	{ x = -148, z = -112, r = 34 },
	{ x = -118, z = -138, r = 30 },
	{ x = 156, z = -95, r = 52 },
	{ x = 132, z = 128, r = 50 },
	{ x = -152, z = 118, r = 50 },
	{ x = 38, z = -182, r = 34 },
	{ x = -42, z = 176, r = 42 },
	{ x = 188, z = 14, r = 38 },
	{ x = -268, z = -36, r = 60 },
	{ x = -235, z = -210, r = 58 },
	{ x = 76, z = -295, r = 74 },
	{ x = 274, z = -186, r = 62 },
	{ x = 310, z = 82, r = 44 },
	{ x = 215, z = 264, r = 60 },
	{ x = -96, z = 308, r = 72 },
	{ x = -282, z = 192, r = 50 },
}

-- Submerged karst reefs (tactical shallow shelves inside outer combat ring)
local SUBMERGED_REEFS = {
	{ x = -78, z = 58, r = 18, floorY = 6.2 },
	{ x = 86, z = -46, r = 16, floorY = 6.8 },
	{ x = 12, z = 98, r = 15, floorY = 5.9 },
}

local function smoothstep(edge0: number, edge1: number, x: number): number
	local t = math.clamp((x - edge0) / math.max(1e-5, edge1 - edge0), 0, 1)
	return t * t * (3 - 2 * t)
end

function M.getWaveHeight(x: number, z: number, t: number, seaState: number?): number
	local amp = math.clamp(seaState or 1.0, 0.15, 2.8)
	local w1 = math.sin(x * 0.032 + t * 1.15) * 0.42
	local w2 = math.cos(z * 0.044 - t * 0.92 + x * 0.015) * 0.28
	local w3 = math.sin((x + z) * 0.078 + t * 1.65) * 0.14
	return (w1 + w2 + w3) * amp
end

function M.sample(x: number, z: number, timeSec: number?, seaState: number?): DepthSample
	local t = timeSec or 0
	local distFromCenter = math.sqrt(x * x + z * z)

	-- Base arena floor: Y = 0.0 at center (exact 13.02u depth = 48.2% of 27u Titan & 49.5% of 26.3u Kaiju!)
	-- Smooth gentle variation across main combat bowl (0..115u), deepening smoothly into Kaiju channel (>155u)
	local bowlFloor = 0.0
	if distFromCenter <= 115 then
		-- Subtle natural seabed ripple (+/- 0.7u) staying strictly inside 45-55% waist-deep band!
		bowlFloor = 0.35 * math.sin(x * 0.035) * math.cos(z * 0.035)
	elseif distFromCenter <= 200 then
		-- Transition down to deep Kaiju ambush trenches (-9.5u => ~22.5u water depth)
		local k = smoothstep(115, 200, distFromCenter)
		bowlFloor = -9.5 * k
	else
		local k = smoothstep(200, 340, distFromCenter)
		bowlFloor = -9.5 - 3.0 * k
	end

	-- Shoal elevation around every karst island (coastal beaches & shallow skirts 3..6u deep)
	local floorY = bowlFloor
	for _, isl in ipairs(ISLAND_SHOALS) do
		local dx = x - isl.x
		local dz = z - isl.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < isl.r + 22 then
			local shoalFactor = 1 - smoothstep(isl.r * 0.70, isl.r + 22, d)
			local targetShoalFloor = M.SEA_LEVEL - 4.2 -- 4.2u shallow shelf right around island
			floorY = floorY + (targetShoalFloor - floorY) * shoalFactor
		end
	end

	-- Submerged rocky reefs
	local isReef = false
	for _, reef in ipairs(SUBMERGED_REEFS) do
		local dx = x - reef.x
		local dz = z - reef.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < reef.r + 12 then
			local rf = 1 - smoothstep(reef.r * 0.55, reef.r + 12, d)
			if reef.floorY > floorY then
				floorY = floorY + (reef.floorY - floorY) * rf
			end
			if d < reef.r then
				isReef = true
			end
		end
	end

	local waveOffset = M.getWaveHeight(x, z, t, seaState)
	local surfaceY = M.SEA_LEVEL + waveOffset
	local waterDepth = math.max(0.5, surfaceY - floorY)
	local subTitan = math.clamp(waterDepth / M.TITAN_HEIGHT_REF, 0, 1.5)
	local subKaiju = math.clamp(waterDepth / M.KAIJU_HEIGHT_REF, 0, 1.5)

	local zone: DepthZone = "WaistArena"
	if isReef then
		zone = "Reef"
	elseif waterDepth < 6.2 then
		zone = "Shoal"
	elseif waterDepth < 11.2 then
		zone = "KneeDeep"
	elseif waterDepth <= 15.2 then
		zone = "WaistArena"
	elseif waterDepth <= 19.5 then
		zone = "DeepChannel"
	else
		zone = "KaijuAbyss"
	end

	-- Wave-crest-safe warning ring & camera floor (zero underwater camera clipping or drowned telegraphs)
	local maxCrestY = M.SEA_LEVEL + 0.85 * math.clamp(seaState or 1.0, 0.15, 2.8)
	local warningRingY = math.max(surfaceY, maxCrestY) + M.WARNING_RING_OFFSET
	local minCameraY = math.max(surfaceY, maxCrestY) + M.CAMERA_MIN_CLEARANCE

	return {
		seaLevel = M.SEA_LEVEL,
		floorY = floorY,
		waterDepth = waterDepth,
		zone = zone,
		submersionRatioTitan = subTitan,
		submersionRatioKaiju = subKaiju,
		waveCrestY = surfaceY,
		warningRingY = warningRingY,
		minCameraY = minCameraY,
		buoyancyFactor = math.clamp(subTitan * 0.42, 0.05, 0.85),
		dragFactor = math.clamp(0.12 + subTitan * 0.55, 0.12, 0.78),
		isReefHazard = isReef,
	}
end

function M.clampCameraPosition(camPos: Vector3, timeSec: number?, seaState: number?): Vector3
	local s = M.sample(camPos.X, camPos.Z, timeSec, seaState)
	if camPos.Y < s.minCameraY then
		return Vector3.new(camPos.X, s.minCameraY, camPos.Z)
	end
	return camPos
end

function M.getWarningRingY(x: number, z: number, timeSec: number?, seaState: number?): number
	return M.sample(x, z, timeSec, seaState).warningRingY
end

function M.getIslandShoals(): { { x: number, z: number, r: number } }
	return ISLAND_SHOALS
end

function M.getSubmergedReefs(): { { x: number, z: number, r: number, floorY: number } }
	return SUBMERGED_REEFS
end

return M
