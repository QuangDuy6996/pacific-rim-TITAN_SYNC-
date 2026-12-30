--!strict
-- src/client/UrbanFlood080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 7: Dynamic Coastal City Flood System
-- 6 Flood States: DRY -> WET -> SHALLOW_FLOOD -> MEDIUM_FLOOD -> DEEP_FLOOD -> DRAINING -> DRY.
-- Features:
--   * Distinct elevation basins (Harborfront, LowAvenue, SubwayTunnel, ElevatedDistrict)
--   * Water currents, floating pooled debris (0 runtime alloc), active storm drains
--   * Traffic slowdown/detour/small-car-halt guidance + civilian high-ground evacuation alerts
--   * Clean read-only water-level query API for Claude (`queryWaterLevel(x, z)`) — NEVER modifies robot speed!

local UrbanFlood080 = {}
UrbanFlood080.__index = UrbanFlood080
UrbanFlood080.VERSION = "0.8.0"

export type FloodState080 = "DRY" | "WET" | "SHALLOW_FLOOD" | "MEDIUM_FLOOD" | "DEEP_FLOOD" | "DRAINING"

export type FloodZone = {
	id: string,
	minX: number, maxX: number,
	minZ: number, maxZ: number,
	elevation: number,          -- lower elevation floods first & deepest!
	drainRate: number,          -- studs/s when storm drains are working
	depth: number,              -- local water depth in studs (0..12)
	targetDepth: number,
	state: FloodState080,
	flowX: number,
	flowZ: number,
	trafficSpeedMult: number,   -- advisory for CitySimulation / Traffic
	smallVehiclesBlocked: boolean,
	civilianEvacUphill: boolean,
}

export type FloatingDebris = {
	active: boolean,
	x: number, z: number,
	yaw: number,
	buoyancy: number,
}

UrbanFlood080.STATES = { "DRY", "WET", "SHALLOW_FLOOD", "MEDIUM_FLOOD", "DEEP_FLOOD", "DRAINING" } :: { FloodState080 }
UrbanFlood080.ROBOT_HEIGHT_STUDS = 27.0

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

local function classifyFlood(depth: number, draining: boolean): FloodState080
	if draining and depth > 0.08 then return "DRAINING" end
	if depth >= 6.0 then return "DEEP_FLOOD" end
	if depth >= 2.8 then return "MEDIUM_FLOOD" end
	if depth >= 0.9 then return "SHALLOW_FLOOD" end
	if depth >= 0.08 then return "WET" end
	return "DRY"
end

function UrbanFlood080.new(mapName: string?)
	local self = setmetatable({}, UrbanFlood080)
	self.mapName = mapName or "Shanghai"
	self.simTime = 0.0
	self.surgeLevel = 0.0        -- Global coastal storm surge height (0..11 studs)
	self.rainInflow = 0.0        -- Rain accumulation rate
	self.drainingMode = false
	self.stormDrainsActive = true

	self.zones = {
		{
			id = "HarborWaterfront", minX = -160, maxX = 160, minZ = -165, maxZ = -90,
			elevation = 0.0, drainRate = 0.35, depth = 0, targetDepth = 0, state = "DRY",
			flowX = 0.6, flowZ = 1.4, trafficSpeedMult = 1.0, smallVehiclesBlocked = false, civilianEvacUphill = false,
		},
		{
			id = "UnderpassSubway", minX = -46, maxX = 46, minZ = -56, maxZ = 16,
			elevation = -1.2, drainRate = 0.22, depth = 0, targetDepth = 0, state = "DRY",
			flowX = 0.2, flowZ = 1.1, trafficSpeedMult = 1.0, smallVehiclesBlocked = false, civilianEvacUphill = false,
		},
		{
			id = "CentralAvenue", minX = -95, maxX = 95, minZ = -90, maxZ = 85,
			elevation = 1.4, drainRate = 0.42, depth = 0, targetDepth = 0, state = "DRY",
			flowX = 0.35, flowZ = 0.9, trafficSpeedMult = 1.0, smallVehiclesBlocked = false, civilianEvacUphill = false,
		},
		{
			id = "ElevatedHighGround", minX = -160, maxX = 160, minZ = 85, maxZ = 185,
			elevation = 4.6, drainRate = 0.65, depth = 0, targetDepth = 0, state = "DRY",
			flowX = 0.1, flowZ = -0.5, trafficSpeedMult = 1.0, smallVehiclesBlocked = false, civilianEvacUphill = false,
		},
	} :: { FloodZone }

	-- Pre-allocated floating debris pool (0 runtime alloc!)
	self.floatingDebris = table.create(24) :: { FloatingDebris }
	for i = 1, 24 do
		self.floatingDebris[i] = {
			active = false,
			x = -60 + (i % 8) * 16,
			z = -110 + math.floor((i - 1) / 8) * 55,
			yaw = 0,
			buoyancy = 0.8 + (i % 3) * 0.1,
		}
	end

	self.stats = {
		peakDepth = 0.0,
		floodedZoneCount = 0,
		activeFloatingDebris = 0,
		queriesServed = 0,
	}
	return self
end

function UrbanFlood080:setStormSurge(surgeStuds: number, rainRate: number?)
	self.surgeLevel = math.clamp(finite(surgeStuds, 0), 0, 12.0)
	self.rainInflow = math.clamp(finite(rainRate, 0), 0, 1.0)
	self.drainingMode = false
end

function UrbanFlood080:beginDraining()
	self.surgeLevel = 0.0
	self.rainInflow = 0.0
	self.drainingMode = true
end

-- === Read-Only Water Level Query API for Claude's Robot/Kaiju Locomotion & Audio ===
-- NEVER modifies robot movement speed or combat mechanics directly!
function UrbanFlood080:queryWaterLevel(rawX: number, rawZ: number): {
	depth: number,
	state: FloodState080,
	zoneId: string,
	flowX: number,
	flowZ: number,
	submergedRatio27u: number,
	wallWaveSplash: boolean,
}
	self.stats.queriesServed += 1
	local x = finite(rawX, 0)
	local z = finite(rawZ, 0)
	local best: FloodZone = self.zones[3]
	local bestDepth = -1
	for _, zn in ipairs(self.zones) do
		if x >= zn.minX and x <= zn.maxX and z >= zn.minZ and z <= zn.maxZ then
			if zn.depth > bestDepth then
				bestDepth = zn.depth
				best = zn
			end
		end
	end
	local ripple = if best.depth > 0.2 then math.sin(self.simTime * 2.6 + x * 0.08 + z * 0.08) * 0.12 else 0
	local effDepth = math.max(0, best.depth + ripple)
	return {
		depth = effDepth,
		state = best.state,
		zoneId = best.id,
		flowX = best.flowX,
		flowZ = best.flowZ,
		submergedRatio27u = math.clamp(effDepth / UrbanFlood080.ROBOT_HEIGHT_STUDS, 0, 1),
		wallWaveSplash = effDepth >= 2.2 and (math.abs(x) >= 34 and math.abs(x) <= 44),
	}
end

function UrbanFlood080:getGlobalState(): FloodState080
	local maxD = 0.0
	for _, zn in ipairs(self.zones) do
		if zn.depth > maxD then maxD = zn.depth end
	end
	return classifyFlood(maxD, self.drainingMode)
end

function UrbanFlood080:step(dt: number)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt

	local floodedCount = 0
	local peak = 0.0
	for _, zn in ipairs(self.zones) do
		local baseTarget = math.max(0.0, (self.surgeLevel - zn.elevation) + self.rainInflow * 1.4)
		zn.targetDepth = math.clamp(baseTarget, 0.0, 10.5)
		if self.drainingMode or zn.targetDepth < zn.depth then
			local drain = zn.drainRate * (if self.stormDrainsActive then 1.0 else 0.25)
			zn.depth = math.max(zn.targetDepth, zn.depth - drain * safeDt)
		else
			local rise = 0.85 + self.rainInflow * 0.9
			zn.depth = math.min(zn.targetDepth, zn.depth + rise * safeDt)
		end
		zn.state = classifyFlood(zn.depth, self.drainingMode)

		-- Advisory traffic & evacuation flags
		if zn.state == "DEEP_FLOOD" then
			zn.trafficSpeedMult = 0.0
			zn.smallVehiclesBlocked = true
			zn.civilianEvacUphill = true
		elseif zn.state == "MEDIUM_FLOOD" then
			zn.trafficSpeedMult = 0.35
			zn.smallVehiclesBlocked = true
			zn.civilianEvacUphill = true
		elseif zn.state == "SHALLOW_FLOOD" then
			zn.trafficSpeedMult = 0.65
			zn.smallVehiclesBlocked = false
			zn.civilianEvacUphill = true
		elseif zn.state == "WET" or zn.state == "DRAINING" then
			zn.trafficSpeedMult = 0.85
			zn.smallVehiclesBlocked = false
			zn.civilianEvacUphill = false
		else
			zn.trafficSpeedMult = 1.0
			zn.smallVehiclesBlocked = false
			zn.civilianEvacUphill = false
		end

		if zn.depth >= 0.9 then floodedCount += 1 end
		if zn.depth > peak then peak = zn.depth end
	end

	-- Advance pooled floating debris along zone currents
	local activeFloat = 0
	for _, d in ipairs(self.floatingDebris) do
		local q = self:queryWaterLevel(d.x, d.z)
		if q.depth >= 0.85 then
			d.active = true
			d.x = math.clamp(d.x + q.flowX * 2.4 * safeDt, -150, 150)
			d.z = math.clamp(d.z + q.flowZ * 2.4 * safeDt, -155, 160)
			d.yaw += 0.6 * safeDt
			activeFloat += 1
		else
			d.active = false
		end
	end
	self.stats.peakDepth = math.max(self.stats.peakDepth, peak)
	self.stats.floodedZoneCount = floodedCount
	self.stats.activeFloatingDebris = activeFloat
end

function UrbanFlood080:reset()
	self.simTime = 0; self.surgeLevel = 0; self.rainInflow = 0; self.drainingMode = false
	for _, zn in ipairs(self.zones) do
		zn.depth = 0; zn.targetDepth = 0; zn.state = "DRY"
		zn.trafficSpeedMult = 1.0; zn.smallVehiclesBlocked = false; zn.civilianEvacUphill = false
	end
	for i, d in ipairs(self.floatingDebris) do
		d.active = false
		d.x = -60 + (i % 8) * 16; d.z = -110 + math.floor((i - 1) / 8) * 55; d.yaw = 0
	end
	for k in pairs(self.stats) do self.stats[k] = 0 end
end

return UrbanFlood080
