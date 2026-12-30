--!strict
-- src/client/InteriorUnderground080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 11 & 12: Modular Building Interiors & Visible Underground Layers
-- Eliminates "hollow box" look when robot/Kaiju breaches facades or craters roads!
-- Lazy reveal: interiors activate ONLY when building is breached OR camera is within close threshold (<= 58u).
-- Underground zones (subway, rails, road tunnel, parking, basement, pipes, shelter) reveal ONLY where visible!

local InteriorUnderground080 = {}
InteriorUnderground080.__index = InteriorUnderground080
InteriorUnderground080.VERSION = "0.8.0"

export type InteriorArchetype = "Office" | "Residential" | "CommercialMall" | "Warehouse"
export type UndergroundZoneKind =
	"SubwayStation" | "RailTracks" | "RoadTunnel" | "ParkingGarage"
	| "BuildingBasement" | "UtilityPipes" | "ShelterHall" | "EmergencyExit" | "TechRoom"

InteriorUnderground080.INTERIOR_PROPS = {
	Office         = { "Desk", "OfficeChair", "Monitor", "FilingCabinet", "Partition", "CeilingLight", "ElevatorCore", "MeetingRoom" },
	Residential    = { "Door", "DiningTable", "Chair", "Curtain", "Balcony", "FloorLamp", "Hallway", "Staircase" },
	CommercialMall = { "ShopFront", "WayfinderSign", "Escalator", "KioskStall", "DecorLights" },
	Warehouse      = { "Container", "StorageRack", "Forklift", "CargoCrates", "OverheadPipes" },
} :: { [InteriorArchetype]: { string } }

InteriorUnderground080.UNDERGROUND_KINDS = {
	"SubwayStation", "RailTracks", "RoadTunnel", "ParkingGarage",
	"BuildingBasement", "UtilityPipes", "ShelterHall", "EmergencyExit", "TechRoom",
} :: { UndergroundZoneKind }

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function InteriorUnderground080.new()
	local self: any = setmetatable({}, InteriorUnderground080)
	self.buildings = {} :: { [string]: any }
	self.buildingOrder = {} :: { string }
	self.underground = {} :: { any }
	self.roadCraters = {} :: { { x: number, z: number, radius: number, flooded: boolean } }
	self.stats = {
		interiorsRegistered = 0,
		interiorsVisible = 0,
		undergroundZonesRevealed = 0,
		floodedUndergroundZones = 0,
	}
	self:_populateDefaultUnderground()
	return self
end

function InteriorUnderground080._populateDefaultUnderground(self: any)
	table.clear(self.underground)
	local specs: { { kind: UndergroundZoneKind, x: number, z: number, depthY: number } } = {
		{ kind = "SubwayStation",    x = -38, z =  42, depthY = -8.0 },
		{ kind = "RailTracks",       x =   0, z =  10, depthY = -9.5 },
		{ kind = "RoadTunnel",       x =   0, z = -44, depthY = -7.5 },
		{ kind = "ParkingGarage",    x =  58, z =  28, depthY = -6.5 },
		{ kind = "BuildingBasement", x = -58, z =  28, depthY = -6.0 },
		{ kind = "UtilityPipes",     x = -18, z = -14, depthY = -4.5 },
		{ kind = "ShelterHall",      x = -98, z = -92, depthY = -8.0 },
		{ kind = "EmergencyExit",    x =  38, z =  44, depthY = -5.0 },
		{ kind = "TechRoom",         x =  58, z = -82, depthY = -7.0 },
	}
	for i, sp in ipairs(specs) do
		table.insert(self.underground, {
			id = string.format("UG_%02d_%s", i, sp.kind),
			kind = sp.kind,
			x = sp.x, y = sp.depthY, z = sp.z,
			revealed = false,
			underlightOn = true,
			waterDepth = 0.0,
			debrisCount = 0,
		})
	end
end

function InteriorUnderground080.registerBuildingInterior(self: any, buildingId: string, archetype: InteriorArchetype, cx: number, cz: number, floors: number?)
	local propList = InteriorUnderground080.INTERIOR_PROPS[archetype] or InteriorUnderground080.INTERIOR_PROPS.Office
	self.buildings[buildingId] = {
		id = buildingId,
		archetype = archetype,
		cx = finite(cx, 0), cz = finite(cz, 0),
		floors = math.max(2, math.floor(finite(floors, 8))),
		breached = false,
		breachedFloor = 0,
		visible = false,
		propSet = propList,
		hasStructuralFloorSlab = true,
		hasInteriorWalls = true,
	}
	table.insert(self.buildingOrder, buildingId)
	self.stats.interiorsRegistered = #self.buildingOrder
end

function InteriorUnderground080.onBuildingBreached(self: any, buildingId: string, floorIndex: number?): boolean
	local b = self.buildings[buildingId]
	if not b then return false end
	b.breached = true
	b.breachedFloor = math.clamp(math.floor(finite(floorIndex, 2)), 1, b.floors)
	b.visible = true
	return true
end

function InteriorUnderground080.exposeRoadCrater(self: any, x: number, z: number, radius: number?, floodDepth: number?): number
	local cx, cz, rad = finite(x, 0), finite(z, 0), math.clamp(finite(radius, 18), 6, 48)
	local fDepth = math.max(0, finite(floodDepth, 0))
	table.insert(self.roadCraters, { x = cx, z = cz, radius = rad, flooded = fDepth > 0.5 })

	local newlyRevealed = 0
	for _, ug in ipairs(self.underground) do
		local d = math.sqrt((ug.x - cx) ^ 2 + (ug.z - cz) ^ 2)
		if d <= rad + 22.0 then
			if not ug.revealed then
				ug.revealed = true
				newlyRevealed += 1
			end
			ug.debrisCount += 4
			ug.waterDepth = math.max(ug.waterDepth, fDepth * 0.85)
		end
	end
	return newlyRevealed
end

-- Update lazy visibility culling based on camera proximity & breach status
function InteriorUnderground080.step(self: any, camX: number?, camZ: number?, closeDist: number?, floodDepthAtCenter: number?)
	local cx, cz = finite(camX, 0), finite(camZ, 70)
	local thresh = math.clamp(finite(closeDist, 58), 24, 120)
	local vis = 0
	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		local d = math.sqrt((b.cx - cx) ^ 2 + (b.cz - cz) ^ 2)
		b.visible = b.breached or (d <= thresh)
		if b.visible then vis += 1 end
	end
	local ugRev, ugFlood = 0, 0
	local centerFlood = math.max(0, finite(floodDepthAtCenter, 0))
	for _, ug in ipairs(self.underground) do
		if ug.revealed then
			ugRev += 1
			if centerFlood > 1.2 then ug.waterDepth = math.max(ug.waterDepth, centerFlood * 0.7) end
			if ug.waterDepth > 0.4 then ugFlood += 1 end
		end
	end
	self.stats.interiorsVisible = vis
	self.stats.undergroundZonesRevealed = ugRev
	self.stats.floodedUndergroundZones = ugFlood
end

function InteriorUnderground080.reset(self: any)
	table.clear(self.roadCraters)
	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		b.breached = false; b.breachedFloor = 0; b.visible = false
	end
	for _, ug in ipairs(self.underground) do
		ug.revealed = false; ug.waterDepth = 0; ug.debrisCount = 0
	end
	self.stats.interiorsVisible = 0; self.stats.undergroundZonesRevealed = 0; self.stats.floodedUndergroundZones = 0
end

return InteriorUnderground080
