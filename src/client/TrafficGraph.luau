--!strict
-- TITAN SYNC — WORLD050 LIVING CITIES (M15)
-- TrafficGraph.luau: Directed Multi-Lane Urban Road & Maritime Lane Graph for Shanghai, New York & Ha Long!
-- Features:
--   - Two-way multi-lane avenues, cross streets, intersections, elevated highway lanes & sea channels
--   - Real Red/Green traffic signal phases at intersections
--   - Dynamic roadblock/rubble marking (BlockNear) + automatic detour rerouting so traffic NEVER deadlocks!

local TrafficGraph = {}

export type LaneKind = "Avenue" | "CrossStreet" | "ElevatedHighway" | "SeaChannel" | "AirCorridor"

export type LaneDef = {
	id: string,
	kind: LaneKind,
	axis: "X" | "Z",
	fixedCoord: number, -- X if axis=="Z", Z if axis=="X"
	y: number,
	minSpan: number,
	maxSpan: number,
	dir: number, -- +1 or -1
	speedLimit: number,
	detourLaneId: string?,
	intersectionCoord: number?, -- coordinate along travel axis where traffic light sits
	signalGroup: number, -- 1 = N/S green when phase A, 2 = E/W green when phase B, 0 = free-flowing highway/sea
}

export type BlockZone = {
	x: number,
	z: number,
	radius: number,
}

export type GraphHandle = {
	mapId: string,
	lanes: { LaneDef },
	laneById: { [string]: LaneDef },
	signalPhase: number, -- 1 = N/S Green, 2 = E/W Green
	UpdateSignals: (self: GraphHandle, dt: number, emergency: boolean) -> (),
	IsRedLight: (self: GraphHandle, lane: LaneDef, posAlong: number) -> boolean,
	AddBlockZone: (self: GraphHandle, x: number, z: number, radius: number) -> (),
	ClearBlockZones: (self: GraphHandle) -> (),
	IsBlockedAt: (self: GraphHandle, x: number, z: number) -> boolean,
	GetDetourLane: (self: GraphHandle, lane: LaneDef) -> LaneDef?,
	GetBlockCount: (self: GraphHandle) -> number,
}

local function makeShanghaiLanes(): { LaneDef }
	return {
		-- Main 6-Lane North-South Pudong Avenue (X = -13.5..+13.5)
		{ id = "SH_AV_S1", kind = "Avenue", axis = "Z", fixedCoord = -13.5, y = 0, minSpan = -145, maxSpan = 145, dir = 1, speedLimit = 18, detourLaneId = "SH_AV_S2", intersectionCoord = -18, signalGroup = 1 },
		{ id = "SH_AV_S2", kind = "Avenue", axis = "Z", fixedCoord = -8.5, y = 0, minSpan = -145, maxSpan = 145, dir = 1, speedLimit = 20, detourLaneId = "SH_AV_S3", intersectionCoord = -18, signalGroup = 1 },
		{ id = "SH_AV_S3", kind = "Avenue", axis = "Z", fixedCoord = -3.8, y = 0, minSpan = -145, maxSpan = 145, dir = 1, speedLimit = 22, detourLaneId = "SH_AV_S1", intersectionCoord = -18, signalGroup = 1 },
		{ id = "SH_AV_N1", kind = "Avenue", axis = "Z", fixedCoord = 3.8, y = 0, minSpan = -145, maxSpan = 145, dir = -1, speedLimit = 22, detourLaneId = "SH_AV_N2", intersectionCoord = 18, signalGroup = 1 },
		{ id = "SH_AV_N2", kind = "Avenue", axis = "Z", fixedCoord = 8.5, y = 0, minSpan = -145, maxSpan = 145, dir = -1, speedLimit = 20, detourLaneId = "SH_AV_N3", intersectionCoord = 18, signalGroup = 1 },
		{ id = "SH_AV_N3", kind = "Avenue", axis = "Z", fixedCoord = 13.5, y = 0, minSpan = -145, maxSpan = 145, dir = -1, speedLimit = 18, detourLaneId = "SH_AV_N1", intersectionCoord = 18, signalGroup = 1 },
		-- Cross E-W Street at Z = +-6.2
		{ id = "SH_CR_E", kind = "CrossStreet", axis = "X", fixedCoord = 6.2, y = 0, minSpan = -155, maxSpan = 155, dir = 1, speedLimit = 17, detourLaneId = "SH_CR_W", intersectionCoord = -20, signalGroup = 2 },
		{ id = "SH_CR_W", kind = "CrossStreet", axis = "X", fixedCoord = -6.2, y = 0, minSpan = -155, maxSpan = 155, dir = -1, speedLimit = 17, detourLaneId = "SH_CR_E", intersectionCoord = 20, signalGroup = 2 },
		-- 2-Tier Yan'an Elevated Highway Flyover (Y = 15.0, Z = -46)
		{ id = "SH_HWY_E", kind = "ElevatedHighway", axis = "X", fixedCoord = -42.4, y = 15.0, minSpan = -180, maxSpan = 180, dir = 1, speedLimit = 30, detourLaneId = "SH_HWY_W", intersectionCoord = nil, signalGroup = 0 },
		{ id = "SH_HWY_W", kind = "ElevatedHighway", axis = "X", fixedCoord = -49.6, y = 15.0, minSpan = -180, maxSpan = 180, dir = -1, speedLimit = 30, detourLaneId = "SH_HWY_E", intersectionCoord = nil, signalGroup = 0 },
		-- Huangpu River Freighter Channel
		{ id = "SH_RIVER_1", kind = "SeaChannel", axis = "X", fixedCoord = -255, y = -2.2, minSpan = -300, maxSpan = 300, dir = 1, speedLimit = 8, detourLaneId = nil, intersectionCoord = nil, signalGroup = 0 },
	}
end

local function makeNewYorkLanes(): { LaneDef }
	return {
		{ id = "NY_AV_S1", kind = "Avenue", axis = "Z", fixedCoord = -11.5, y = 0, minSpan = -145, maxSpan = 145, dir = 1, speedLimit = 17, detourLaneId = "NY_AV_S2", intersectionCoord = -18, signalGroup = 1 },
		{ id = "NY_AV_S2", kind = "Avenue", axis = "Z", fixedCoord = -5.5, y = 0, minSpan = -145, maxSpan = 145, dir = 1, speedLimit = 19, detourLaneId = "NY_AV_S1", intersectionCoord = -18, signalGroup = 1 },
		{ id = "NY_AV_N1", kind = "Avenue", axis = "Z", fixedCoord = 5.5, y = 0, minSpan = -145, maxSpan = 145, dir = -1, speedLimit = 19, detourLaneId = "NY_AV_N2", intersectionCoord = 18, signalGroup = 1 },
		{ id = "NY_AV_N2", kind = "Avenue", axis = "Z", fixedCoord = 11.5, y = 0, minSpan = -145, maxSpan = 145, dir = -1, speedLimit = 17, detourLaneId = "NY_AV_N1", intersectionCoord = 18, signalGroup = 1 },
		{ id = "NY_CR_E", kind = "CrossStreet", axis = "X", fixedCoord = 82.0, y = 0, minSpan = -150, maxSpan = 150, dir = 1, speedLimit = 16, detourLaneId = "NY_CR_W", intersectionCoord = -18, signalGroup = 2 },
		{ id = "NY_CR_W", kind = "CrossStreet", axis = "X", fixedCoord = 74.0, y = 0, minSpan = -150, maxSpan = 150, dir = -1, speedLimit = 16, detourLaneId = "NY_CR_E", intersectionCoord = 18, signalGroup = 2 },
	}
end

local function makeHaLongLanes(): { LaneDef }
	return {
		-- Ha Long Maritime Channels (Cruise Junks & Fishing Boats) + Bai Chay Coastal Boulevard!
		{ id = "HL_SEA_1", kind = "SeaChannel", axis = "Z", fixedCoord = -26, y = 0, minSpan = -150, maxSpan = 150, dir = -1, speedLimit = 9, detourLaneId = "HL_SEA_2", intersectionCoord = nil, signalGroup = 0 },
		{ id = "HL_SEA_2", kind = "SeaChannel", axis = "Z", fixedCoord = 28, y = 0, minSpan = -150, maxSpan = 150, dir = 1, speedLimit = 8, detourLaneId = "HL_SEA_1", intersectionCoord = nil, signalGroup = 0 },
		{ id = "HL_SEA_3", kind = "SeaChannel", axis = "X", fixedCoord = -62, y = 0, minSpan = -190, maxSpan = 190, dir = 1, speedLimit = 7, detourLaneId = nil, intersectionCoord = nil, signalGroup = 0 },
		{ id = "HL_COAST_E", kind = "Avenue", axis = "X", fixedCoord = 178, y = 2.8, minSpan = -220, maxSpan = 220, dir = 1, speedLimit = 16, detourLaneId = "HL_COAST_W", intersectionCoord = nil, signalGroup = 0 },
		{ id = "HL_COAST_W", kind = "Avenue", axis = "X", fixedCoord = 186, y = 2.8, minSpan = -220, maxSpan = 220, dir = -1, speedLimit = 16, detourLaneId = "HL_COAST_E", intersectionCoord = nil, signalGroup = 0 },
	}
end

function TrafficGraph.new(mapId: string): GraphHandle
	local lanes = if mapId == "NewYork"
		then makeNewYorkLanes()
		elseif mapId == "HaLong" then makeHaLongLanes()
		else makeShanghaiLanes()

	local byId: { [string]: LaneDef } = {}
	for _, l in ipairs(lanes) do
		byId[l.id] = l
	end

	local blocks: { BlockZone } = {}
	local timer = 0.0
	local phase = 1

	local handle: GraphHandle = {
		mapId = mapId,
		lanes = lanes,
		laneById = byId,
		signalPhase = phase,
		UpdateSignals = function(self, dt, emergency)
			-- During emergency evacuation, signals flash & prioritize fast egress!
			local cycle = if emergency then 4.5 else 9.0
			timer += math.clamp(dt, 0, 0.25)
			if timer >= cycle then
				timer -= cycle
				phase = if phase == 1 then 2 else 1
				self.signalPhase = phase
			end
		end,
		IsRedLight = function(_, lane, posAlong)
			if lane.signalGroup == 0 or lane.intersectionCoord == nil then
				return false
			end
			if lane.signalGroup == phase then
				return false
			end
			-- Stop only inside the stop-line approach zone (0..10 studs before intersection!)
			local stopLine = lane.intersectionCoord
			local distToLine = (stopLine - posAlong) * lane.dir
			return distToLine >= 0.0 and distToLine <= 9.5
		end,
		AddBlockZone = function(_, x, z, radius)
			table.insert(blocks, { x = x, z = z, radius = math.max(4.0, radius) })
		end,
		ClearBlockZones = function(_)
			table.clear(blocks)
		end,
		IsBlockedAt = function(_, x, z)
			for _, b in ipairs(blocks) do
				local dx = x - b.x
				local dz = z - b.z
				if (dx * dx + dz * dz) <= (b.radius * b.radius) then
					return true
				end
			end
			return false
		end,
		GetDetourLane = function(_, lane)
			if lane.detourLaneId then
				return byId[lane.detourLaneId]
			end
			return nil
		end,
		GetBlockCount = function(_)
			return #blocks
		end,
	}

	return handle
end

return TrafficGraph
