--!strict
-- HaLongBathymetry.luau
-- TITAN SYNC — Ha Long Bay Environment & Ocean Overhaul (Stage III: Robot-Height-Calibrated Water Depth)
-- Calibrated strictly to Titan Robot Height = 27.0 studs (matching Claude's DropAir.luau & TS01):
--   * IslandShoal:   10%–20% robot height (2.70 – 5.40 studs)
--   * CombatChannel: 25%–40% robot height (6.75 – 10.80 studs)
--   * DeepChannel:   40%–55% robot height (10.80 – 14.85 studs)
--   * KaijuAbyss:    65%–90% robot height (17.55 – 24.30 studs)
-- Smooth Hermite transitions between all depth zones + synchronized seabed collision & depth-based emerald color.

export type DepthZone = "IslandShoal" | "CombatChannel" | "DeepChannel" | "KaijuAbyss"

export type IslandFootprint = {
	id: string,
	x: number,
	z: number,
	radius: number,
	shoalWidth: number,
}

export type BathymetrySample = {
	depthStuds: number,
	depthRatio: number, -- depthStuds / ROBOT_HEIGHT_STUDS
	zone: DepthZone,
	seafloorY: number,
	waterSurfaceY: number,
	nearestIslandDist: number,
	shoreFoamFactor: number, -- 0..1 crisp shoreline surf mask
}

local ROBOT_HEIGHT_STUDS = 27.0

local function smoothstep(edge0: number, edge1: number, x: number): number
	local t = math.clamp((x - edge0) / math.max(1e-5, edge1 - edge0), 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function sanitizeCoord(v: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then
		return 0.0
	end
	return v
end

local HaLongBathymetry = {}
HaLongBathymetry.__index = HaLongBathymetry
HaLongBathymetry.ROBOT_HEIGHT_STUDS = ROBOT_HEIGHT_STUDS

export type Bathymetry = typeof(setmetatable({} :: {
	waterY: number,
	robotHeight: number,
	islands: { IslandFootprint },
	kaijuTrench: { x: number, z: number, radius: number, maxRatio: number },
}, HaLongBathymetry))

function HaLongBathymetry.new(waterY: number?, robotHeight: number?): Bathymetry
	local self = setmetatable({
		waterY = waterY or 0.0,
		robotHeight = robotHeight or ROBOT_HEIGHT_STUDS,
		islands = {},
		kaijuTrench = { x = 0.0, z = -56.0, radius = 34.0, maxRatio = 0.84 },
	}, HaLongBathymetry)
	return self
end

function HaLongBathymetry.registerDefaultArchipelago(self: Bathymetry)
	table.clear(self.islands)
	local defaults = {
		{ id = "HL_Karst_01_LuonSeaArch",        x = -58, z =  -6, radius = 20, shoalWidth = 14 },
		{ id = "HL_Karst_02_SungSotSeaCave",     x =  56, z = -10, radius = 20, shoalWidth = 14 },
		{ id = "HL_Karst_03_HonTrongMai",        x =  34, z =  30, radius = 11, shoalWidth = 11 },
		{ id = "HL_Karst_06_MushroomOverhang",   x = -38, z =  34, radius = 11, shoalWidth = 11 },
		{ id = "HL_Karst_11_ReefArchipelago",    x =  24, z = -28, radius = 11, shoalWidth = 12 },
		{ id = "HL_Karst_04_CathedralSpire",     x = -68, z = -72, radius = 19, shoalWidth = 14 },
		{ id = "HL_Karst_05_TwinDomeCitadel",    x =  74, z = -76, radius = 22, shoalWidth = 14 },
		{ id = "HL_Karst_07_LagoonBowl",         x = -98, z = -26, radius = 22, shoalWidth = 15 },
		{ id = "HL_Karst_08_SteppedTerrace",     x = 102, z = -24, radius = 22, shoalWidth = 15 },
		{ id = "HL_Karst_09_SplitCleftMonolith", x = -28, z = -118, radius = 18, shoalWidth = 14 },
		{ id = "HL_Karst_10_RockslideCliff",     x =  38, z = -112, radius = 19, shoalWidth = 14 },
		{ id = "HL_Karst_12_HorizonBackbone",    x =   0, z = -210, radius = 38, shoalWidth = 18 },
	}
	for _, isl in ipairs(defaults) do
		table.insert(self.islands, isl)
	end
end

function HaLongBathymetry.addIsland(self: Bathymetry, id: string, x: number, z: number, radius: number, shoalWidth: number?)
	table.insert(self.islands, {
		id = id,
		x = x,
		z = z,
		radius = radius,
		shoalWidth = shoalWidth or 13.0,
	})
end

function HaLongBathymetry.setKaijuTrench(self: Bathymetry, x: number, z: number, radius: number, maxRatio: number?)
	self.kaijuTrench = {
		x = x,
		z = z,
		radius = math.max(12, radius),
		maxRatio = math.clamp(maxRatio or 0.84, 0.60, 1.10),
	}
end

-- Zero-table-allocation hot-loop bathymetry query (M4 Intel UHD optimization + NaN/+-inf safe!)
function HaLongBathymetry.sampleFast(self: Bathymetry, rawX: number, rawZ: number): (number, number, number, number)
	local x = sanitizeCoord(rawX)
	local z = sanitizeCoord(rawZ)

	-- 1. Find nearest island coastline distance & shoal blend factor
	local nearestEdge = math.huge
	local shoalBlend = 1.0
	for _, isl in ipairs(self.islands) do
		local dx = x - isl.x
		local dz = z - isl.z
		local d = math.sqrt(dx * dx + dz * dz) - isl.radius
		if d < nearestEdge then
			nearestEdge = d
		end
		if d < isl.shoalWidth then
			local b = smoothstep(0.0, isl.shoalWidth, d)
			if b < shoalBlend then
				shoalBlend = b
			end
		end
	end

	-- 2. Base combat channel (25%–40% of robot height) smoothly transitioning to deep outer channel (40%–55%)
	local radialCenter = math.sqrt(x * x + (z - 8.0) * (z - 8.0))
	local deepFactor = smoothstep(32.0, 92.0, radialCenter)
	local seabedRipple = 0.024 * math.sin(x * 0.032 + z * 0.025)
	local openRatio = lerp(0.32, 0.48, deepFactor) + seabedRipple

	-- 3. Kaiju deep pelagic trench (65%–85% of robot height)
	local tk = self.kaijuTrench
	local tx = x - tk.x
	local tz = z - tk.z
	local dTrench = math.sqrt(tx * tx + tz * tz)
	local trenchBlend = 1.0 - smoothstep(tk.radius * 0.35, tk.radius * 1.45, dTrench)
	local channelRatio = lerp(openRatio, tk.maxRatio, trenchBlend)

	-- 4. Blend smoothly up onto shallow IslandShoal (11%–19% of robot height)
	local shoalRatio = lerp(0.11, 0.19, shoalBlend)
	local finalRatio = lerp(shoalRatio, channelRatio, smoothstep(0.0, 1.0, shoalBlend))
	finalRatio = math.clamp(finalRatio, 0.10, 0.95)

	local depthStuds = finalRatio * self.robotHeight
	local seafloorY = self.waterY - depthStuds
	return depthStuds, finalRatio, seafloorY, nearestEdge
end

function HaLongBathymetry.sample(self: Bathymetry, x: number, z: number): BathymetrySample
	local depthStuds, finalRatio, seafloorY, nearestEdge = self:sampleFast(x, z)

	local zone: DepthZone
	if finalRatio <= 0.22 then
		zone = "IslandShoal"
	elseif finalRatio <= 0.405 then
		zone = "CombatChannel"
	elseif finalRatio <= 0.58 then
		zone = "DeepChannel"
	else
		zone = "KaijuAbyss"
	end

	local shoreFoam = 0.0
	if nearestEdge > -2.0 and nearestEdge < 5.0 then
		shoreFoam = math.clamp(1.0 - math.abs(nearestEdge - 0.8) / 4.2, 0, 1)
	end

	return {
		depthStuds = depthStuds,
		depthRatio = finalRatio,
		zone = zone,
		seafloorY = seafloorY,
		waterSurfaceY = self.waterY,
		nearestIslandDist = nearestEdge,
		shoreFoamFactor = shoreFoam,
	}
end

-- Exact floor query helper compatible with Claude's loco.ground(x, z) (zero table alloc!)
function HaLongBathymetry.groundY(self: Bathymetry, x: number, z: number): number
	local _, _, seafloorY = self:sampleFast(x, z)
	return seafloorY
end

-- Depth-graded emerald Ha Long Bay water color (shallow turquoise -> mid emerald -> deep pelagic teal)
function HaLongBathymetry.sampleEmeraldColor(self: Bathymetry, depthRatio: number): (number, number, number)
	if depthRatio <= 0.22 then
		local t = smoothstep(0.10, 0.22, depthRatio)
		return lerp(0.24, 0.12, t), lerp(0.66, 0.50, t), lerp(0.58, 0.46, t)
	elseif depthRatio <= 0.45 then
		local t = smoothstep(0.22, 0.45, depthRatio)
		return lerp(0.12, 0.06, t), lerp(0.50, 0.34, t), lerp(0.46, 0.35, t)
	else
		local t = smoothstep(0.45, 0.85, depthRatio)
		return lerp(0.06, 0.025, t), lerp(0.34, 0.16, t), lerp(0.35, 0.22, t)
	end
end

return HaLongBathymetry
