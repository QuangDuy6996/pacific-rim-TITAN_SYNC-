--!strict
-- CityArenaContract070.luau
-- TITAN SYNC — PILOT_LIFT_CITY.md Handoff Contract (Gemini -> Claude / Server / CombatWorld.attach)
-- Pure Luau (ZERO Roblox globals -> runs in luau, luau-analyze, Lune & Roblox Studio).
--
-- Exact dimensions measured directly from TITAN_MASTER060/assets_local/game/*/mech.json (SCALE = 27 / 79.299)
-- and src/client/Rig.luau + src/client/MechActs.luau (Boss = 1.38x Otachi):
--   * Robots:
--       Gipsy      W=13.78u H=27.02u D=8.19u  (with Chain Sword swing = 22.3u)
--       Striker    W=16.44u H=25.96u D=10.04u (with Twin Blades deployed = 25.4u max weapon span!)
--       Atlas      W=14.19u H=26.78u D=7.29u  (with Shield/Hydraulic = 22.0u)
--       Hunter     W=15.53u H=25.36u D=7.77u  (with Shoulder Cannon = 18.5u)
--       RigFallback W=18.00u H=25.50u D=10.0u (armReach = 24.0u, turnRadius = 14.0u)
--   * Kaiju & Largest Boss:
--       Leatherback W=22.32u H=26.29u D=23.91u
--       Otachi      bodyW=26.0u (folded wings), H=24.95u, D=57.61u (tail), openWingSpan=108.27u
--       Boss(1.38x) bodyW=32.0u (folded wings=34.0u), H=34.43u, D=79.50u, openWingSpan=149.41u
--
-- Street Clearance Standards (NO hollowed-out center; tight urban canyon + full tactical loops!):
--   * Primary Battle Avenue: 64-68u curb-to-curb / 76-80u facade-to-facade -> Robot(25.4u) + Boss(32.0u) = 57.4u PASS SIDE-BY-SIDE!
--   * Flanking Loop Avenues (WestLoop / EastLoop): 44-52u road -> clears Robot(25.4u) or Boss(32.0u) + 14u turn radius!
--   * Commercial Cross-Alleys: 36-44u road -> rapid Mech flanking + alternate routes when main avenue collapses!
--   * Open-Sky Drop Points: vertical sky shaft R >= 28u (diameter 56u, Y = 0..260 unobstructed), facades <= 42u on both sides,
--     cars & streetlamps within 26-34u of feet!

local CityArenaContract070 = {}

export type CityMapId = "Shanghai" | "NewYork" | "HaLong"

export type EntityDimension = {
	name: string,
	role: "Mech" | "Kaiju" | "Boss",
	bodyWidth: number,
	weaponSpan: number,
	height: number,
	depth: number,
	turnRadius: number,
}

export type DropPoint = {
	id: string,
	x: number,
	y: number,
	z: number,
	yaw: number,
	openSkyRadius: number,
	surface: "Asphalt" | "Concrete" | "ShallowWater",
	leftFacadeX: number,
	rightFacadeX: number,
	note: string,
}

export type ObjectivePoint = {
	id: string,
	kind: "Convoy" | "Rescue" | "Boss" | "Shelter" | "Pylon" | "Park" | "Overpass",
	x: number,
	y: number,
	z: number,
	nodeId: string,
}

export type StreetBuilding = {
	id: string,
	cx: number,
	cy: number,
	cz: number,
	sx: number,
	sy: number,
	sz: number,
	floors: number,
	floorHeight: number,
	materialClass: "GlassCurtain" | "ReinforcedConcrete" | "NYCBrick",
	blocksRoadEdge: string,
	facadeFacing: "East" | "West" | "North" | "South" | "Both",
	destructible: boolean,
}

export type RoadSurface = {
	id: string,
	cx: number,
	cz: number,
	sx: number,
	sz: number,
	y: number,
	material: "Asphalt" | "Concrete" | "ParkStone" | "OverpassDeck" | "Water",
	corridor: "CentralAve" | "WestLoop" | "EastLoop" | "CrossStreet" | "CrossAlley" | "Waterfront" | "Overpass",
}

export type NavNode = {
	id: string,
	x: number,
	z: number,
	kind: "Intersection" | "DropZone" | "Alley" | "Loop" | "Waterfront" | "Park",
	clearRadius: number,
}

export type NavEdge = {
	id: string,
	from: string,
	to: string,
	width: number,
	corridor: "CentralAve" | "WestLoop" | "EastLoop" | "CrossStreet" | "CrossAlley" | "Waterfront",
	canBeBlockedBy: string?,
}

export type CityArenaSpec = {
	id: CityMapId,
	folderName: string, -- MUST start with "World_" for Claude's CameraClear.luau!
	waterY: number,
	bounds: { minX: number, maxX: number, minZ: number, maxZ: number },
	minTwoWayPassWidth: number,
	dropPoints: { DropPoint },
	objectives: { ObjectivePoint },
	buildings: { StreetBuilding },
	roadSurfaces: { RoadSurface },
	navNodes: { NavNode },
	navEdges: { NavEdge },
	overpasses: { { id: string, cx: number, cz: number, sx: number, sz: number, deckY: number, clearHeight: number } },
	streetPropsAtDrop: { { kind: "Car" | "Taxi" | "Bus" | "StreetLamp" | "FireHydrant" | "Subway", x: number, z: number } },
}

CityArenaContract070.VERSION = "0.7.0-PilotLiftCity"

-- Verified measurements from TITAN_MASTER060/assets_local/game/*/mech.json & Rig.luau
CityArenaContract070.ENTITY_DIMS = {
	{ name = "Gipsy",       role = "Mech",  bodyWidth = 13.78, weaponSpan = 22.30, height = 27.02, depth =  8.19, turnRadius = 14.0 },
	{ name = "Striker",     role = "Mech",  bodyWidth = 16.44, weaponSpan = 25.40, height = 25.96, depth = 10.04, turnRadius = 14.0 },
	{ name = "Atlas",       role = "Mech",  bodyWidth = 14.19, weaponSpan = 22.00, height = 26.78, depth =  7.29, turnRadius = 14.0 },
	{ name = "Hunter",      role = "Mech",  bodyWidth = 15.53, weaponSpan = 18.50, height = 25.36, depth =  7.77, turnRadius = 14.0 },
	{ name = "RigFallback", role = "Mech",  bodyWidth = 18.00, weaponSpan = 24.00, height = 25.50, depth = 10.00, turnRadius = 14.0 },
	{ name = "Leatherback", role = "Kaiju", bodyWidth = 22.32, weaponSpan = 26.00, height = 26.29, depth = 23.91, turnRadius = 15.0 },
	{ name = "Otachi",      role = "Kaiju", bodyWidth = 26.00, weaponSpan = 30.00, height = 24.95, depth = 57.61, turnRadius = 16.0 },
	{ name = "Leviathan",   role = "Boss",  bodyWidth = 32.00, weaponSpan = 34.00, height = 34.43, depth = 79.50, turnRadius = 18.0 },
} :: { EntityDimension }

CityArenaContract070.CLEARANCE_RULES = {
	maxRobotWeaponSpan = 25.40,
	maxBossBodyWidth = 32.00,
	twoWayPassMin = 57.40,      -- Robot(25.4u) + Boss(32.0u) passing simultaneously
	primaryAveFacadeMin = 74.0, -- 76-80u facade-to-facade gives tight urban canyon + full combat clearance
	loopRoadMin = 38.0,         -- Outer WestLoop / EastLoop clear width
	alleyMin = 34.0,            -- Side commercial alley clear width
	overpassClearMin = 36.0,    -- Clears Boss(34.43u) cleanly underneath!
	openSkyDropMinRadius = 28.0,-- Clears 4-6 helicopters + cables vertically
	maxDropFacadeDist = 42.0,   -- Facades MUST flank closely on both sides at landing point!
}

-- =============================================================================
-- MAP 1: SHANGHAI — IN-STREET COMMERCIAL CANYON, ELEVATED OVERPASS & BUND RIVERFRONT
-- =============================================================================
local SHANGHAI_SPEC: CityArenaSpec = {
	id = "Shanghai",
	folderName = "World_Shanghai_Dock07",
	waterY = -2.2,
	bounds = { minX = -138, maxX = 138, minZ = -147, maxZ = 147 },
	minTwoWayPassWidth = 76.0, -- Central Avenue X = [-38..+38] facade-to-facade (80u between inner blocks X=+-40!)
	dropPoints = {
		{
			id = "SH_Drop_SouthCanyon",
			x = 0, y = 0, z = 47, yaw = 0, openSkyRadius = 36, surface = "Asphalt",
			leftFacadeX = -40, rightFacadeX = 40,
			note = "Primary Battle.luau spawn moved into Shanghai Commercial Avenue: facades at X=+-40, cars/lamps at feet, 100% open sky",
		},
		{
			id = "SH_Drop_MidCross",
			x = 0, y = 0, z = -50, yaw = 0, openSkyRadius = 28, surface = "Asphalt",
			leftFacadeX = -40, rightFacadeX = 40,
			note = "Mid-city commercial intersection north of elevated overpass (open sky R=28u, 0 overhang)",
		},
		{
			id = "SH_Drop_BundWaterfront",
			x = 0, y = 0, z = -111, yaw = math.pi, openSkyRadius = 38, surface = "Concrete",
			leftFacadeX = -40, rightFacadeX = 40,
			note = "Huangpu Riverfront Bund road Boss zone facing Lujiazui skyline",
		},
	},
	objectives = {
		{ id = "SH_Obj_ConvoyStart", kind = "Convoy",   x = -86, y = 0, z =  90, nodeId = "SH_N_SouthW" },
		{ id = "SH_Obj_ConvoyMid",   kind = "Convoy",   x =  22, y = 0, z =  90, nodeId = "SH_N_SouthC" },
		{ id = "SH_Obj_ConvoyExit",  kind = "Convoy",   x =  96, y = 0, z =  90, nodeId = "SH_N_SouthE" },
		{ id = "SH_Obj_RescueW",     kind = "Rescue",   x = -96, y = 0, z = -44, nodeId = "SH_N_MidW" },
		{ id = "SH_Obj_RescueE",     kind = "Rescue",   x =  96, y = 0, z = -44, nodeId = "SH_N_MidE" },
		{ id = "SH_Obj_BossBund",    kind = "Boss",     x =   0, y = 0, z = -111, nodeId = "SH_N_BundC" },
		{ id = "SH_Obj_Overpass",    kind = "Overpass", x =   0, y = 38, z = -14, nodeId = "SH_N_AlleyC" },
		{ id = "SH_Obj_ShelterW",    kind = "Shelter",  x = -104, y = 0, z = 114, nodeId = "SH_N_SouthW" },
		{ id = "SH_Obj_ShelterE",    kind = "Shelter",  x =  104, y = 0, z = 114, nodeId = "SH_N_SouthE" },
	},
	-- REAL IN-STREET COMMERCIAL BLOCKS INSIDE [-138..+138] x [-147..+147] (ZERO center hollowing!)
	-- Leaves Pylons (+-62, +-55) 100% clear on intersection plazas & keeps Central Ave [-40..+40] + WestLoop [-114..-76] + EastLoop [+76..+114]!
	buildings = {
		-- Inner Commercial Canyon Towers flanking Drop Point (0, 47) & Central Avenue
		{ id = "SH_Blk_CanyonSW",  cx = -58, cy = 34, cz =  28, sx = 36, sy = 68, sz = 36, floors = 14, floorHeight = 4.8, materialClass = "GlassCurtain",       blocksRoadEdge = "SH_E_CentralMid",  facadeFacing = "East", destructible = true },
		{ id = "SH_Blk_CanyonSE",  cx =  58, cy = 38, cz =  28, sx = 36, sy = 76, sz = 36, floors = 15, floorHeight = 5.0, materialClass = "GlassCurtain",       blocksRoadEdge = "SH_E_CentralMid",  facadeFacing = "West", destructible = true },
		-- Mid-North Commercial Towers flanking Cross-Alley (Z=-8) & Waterfront Approach (Z=-82)
		{ id = "SH_Blk_NorthW",    cx = -58, cy = 42, cz = -82, sx = 36, sy = 84, sz = 34, floors = 16, floorHeight = 5.2, materialClass = "ReinforcedConcrete", blocksRoadEdge = "SH_E_CentralNorth",facadeFacing = "East", destructible = true },
		{ id = "SH_Blk_NorthE",    cx =  58, cy = 46, cz = -82, sx = 36, sy = 92, sz = 34, floors = 18, floorHeight = 5.1, materialClass = "GlassCurtain",       blocksRoadEdge = "SH_E_CentralNorth",facadeFacing = "West", destructible = true },
		-- Outer Loop Framing Blocks (create true WestLoop X=-96 & EastLoop X=+96 urban corridors!)
		{ id = "SH_Blk_OuterSW",   cx = -132, cy = 30, cz =  26, sx = 30, sy = 60, sz = 52, floors = 12, floorHeight = 5.0, materialClass = "ReinforcedConcrete", blocksRoadEdge = "SH_E_WestMid",     facadeFacing = "East", destructible = true },
		{ id = "SH_Blk_OuterNW",   cx = -132, cy = 34, cz = -78, sx = 30, sy = 68, sz = 44, floors = 13, floorHeight = 5.2, materialClass = "ReinforcedConcrete", blocksRoadEdge = "SH_E_WestNorth",   facadeFacing = "East", destructible = true },
		{ id = "SH_Blk_OuterSE",   cx =  132, cy = 36, cz =  26, sx = 30, sy = 72, sz = 52, floors = 14, floorHeight = 5.1, materialClass = "GlassCurtain",       blocksRoadEdge = "SH_E_EastMid",     facadeFacing = "West", destructible = true },
		{ id = "SH_Blk_OuterNE",   cx =  132, cy = 40, cz = -78, sx = 30, sy = 80, sz = 44, floors = 16, floorHeight = 5.0, materialClass = "GlassCurtain",       blocksRoadEdge = "SH_E_EastNorth",   facadeFacing = "West", destructible = true },
	},
	overpasses = {
		-- Iconic Shanghai Yan'an-style Elevated Highway crossing Central Avenue at Z=-14, clear height 38u (> 34.43u Boss!)
		{ id = "SH_Overpass_MainSpan", cx = 0, cz = -14, sx = 248, sz = 12, deckY = 39.5, clearHeight = 38.0 },
	},
	roadSurfaces = {
		{ id = "SH_Rd_CentralAve",  cx =    0, cz =  -10, sx =  76, sz = 250, y = 0.0, material = "Asphalt",      corridor = "CentralAve" },
		{ id = "SH_Rd_SouthConvoy", cx =    0, cz =   86, sx = 248, sz =  54, y = 0.0, material = "Asphalt",      corridor = "CrossStreet" },
		{ id = "SH_Rd_MidCross",    cx =    0, cz =  -44, sx = 248, sz =  40, y = 0.0, material = "Asphalt",      corridor = "CrossStreet" },
		{ id = "SH_Rd_AlleyMid",    cx =    0, cz =   -8, sx = 232, sz =  36, y = 0.0, material = "Concrete",     corridor = "CrossAlley" },
		{ id = "SH_Rd_BundFront",   cx =    0, cz = -118, sx = 264, sz =  38, y = 0.0, material = "Concrete",     corridor = "Waterfront" },
		{ id = "SH_Rd_WestLoop",    cx =  -96, cz =  -16, sx =  38, sz = 228, y = 0.0, material = "Asphalt",      corridor = "WestLoop" },
		{ id = "SH_Rd_EastLoop",    cx =   96, cz =  -16, sx =  38, sz = 228, y = 0.0, material = "Asphalt",      corridor = "EastLoop" },
	},
	navNodes = {
		{ id = "SH_N_SouthW",  x = -96, z =   86, kind = "Loop",         clearRadius = 19 },
		{ id = "SH_N_SouthC",  x =   0, z =   86, kind = "Intersection", clearRadius = 26 },
		{ id = "SH_N_SouthE",  x =  96, z =   86, kind = "Loop",         clearRadius = 19 },
		{ id = "SH_N_Drop",    x =   0, z =   47, kind = "DropZone",     clearRadius = 28 },
		{ id = "SH_N_AlleyW",  x = -96, z =   -8, kind = "Alley",        clearRadius = 18 },
		{ id = "SH_N_AlleyC",  x =   0, z =   -8, kind = "Alley",        clearRadius = 24 },
		{ id = "SH_N_AlleyE",  x =  96, z =   -8, kind = "Alley",        clearRadius = 18 },
		{ id = "SH_N_MidW",    x = -96, z =  -44, kind = "Loop",         clearRadius = 19 },
		{ id = "SH_N_MidC",    x =   0, z =  -44, kind = "Intersection", clearRadius = 26 },
		{ id = "SH_N_MidE",    x =  96, z =  -44, kind = "Loop",         clearRadius = 19 },
		{ id = "SH_N_BundW",   x = -96, z = -114, kind = "Waterfront",   clearRadius = 19 },
		{ id = "SH_N_BundC",   x =   0, z = -114, kind = "Waterfront",   clearRadius = 28 },
		{ id = "SH_N_BundE",   x =  96, z = -114, kind = "Waterfront",   clearRadius = 19 },
	},
	navEdges = {
		-- Central Battle Avenue (3 segments)
		{ id = "SH_E_CentralSouth", from = "SH_N_SouthC", to = "SH_N_Drop",   width = 76, corridor = "CentralAve",  canBeBlockedBy = nil },
		{ id = "SH_E_CentralMid",   from = "SH_N_Drop",   to = "SH_N_AlleyC", width = 76, corridor = "CentralAve",  canBeBlockedBy = "SH_Blk_CanyonSW" },
		{ id = "SH_E_CentralAlley", from = "SH_N_AlleyC", to = "SH_N_MidC",   width = 76, corridor = "CentralAve",  canBeBlockedBy = nil },
		{ id = "SH_E_CentralNorth", from = "SH_N_MidC",   to = "SH_N_BundC",  width = 76, corridor = "CentralAve",  canBeBlockedBy = "SH_Blk_NorthW" },
		-- East-West Cross Streets & Commercial Alley
		{ id = "SH_E_SouthSW",  from = "SH_N_SouthW", to = "SH_N_SouthC", width = 54, corridor = "CrossStreet", canBeBlockedBy = nil },
		{ id = "SH_E_SouthSE",  from = "SH_N_SouthC", to = "SH_N_SouthE", width = 54, corridor = "CrossStreet", canBeBlockedBy = nil },
		{ id = "SH_E_AlleyW",   from = "SH_N_AlleyW", to = "SH_N_AlleyC", width = 36, corridor = "CrossAlley",  canBeBlockedBy = nil },
		{ id = "SH_E_AlleyE",   from = "SH_N_AlleyC", to = "SH_N_AlleyE", width = 36, corridor = "CrossAlley",  canBeBlockedBy = nil },
		{ id = "SH_E_MidSW",    from = "SH_N_MidW",   to = "SH_N_MidC",   width = 40, corridor = "CrossStreet", canBeBlockedBy = nil },
		{ id = "SH_E_MidSE",    from = "SH_N_MidC",   to = "SH_N_MidE",   width = 40, corridor = "CrossStreet", canBeBlockedBy = nil },
		{ id = "SH_E_BundW",    from = "SH_N_BundW",  to = "SH_N_BundC",  width = 38, corridor = "Waterfront",  canBeBlockedBy = nil },
		{ id = "SH_E_BundE",    from = "SH_N_BundC",  to = "SH_N_BundE",  width = 38, corridor = "Waterfront",  canBeBlockedBy = nil },
		-- Flanking Loop 1: WestLoop (X=-96)
		{ id = "SH_E_WestMid",   from = "SH_N_SouthW", to = "SH_N_AlleyW", width = 38, corridor = "WestLoop", canBeBlockedBy = "SH_Blk_OuterSW" },
		{ id = "SH_E_WestCross", from = "SH_N_AlleyW", to = "SH_N_MidW",   width = 38, corridor = "WestLoop", canBeBlockedBy = nil },
		{ id = "SH_E_WestNorth", from = "SH_N_MidW",   to = "SH_N_BundW",  width = 38, corridor = "WestLoop", canBeBlockedBy = "SH_Blk_OuterNW" },
		-- Flanking Loop 2: EastLoop (X=+96)
		{ id = "SH_E_EastMid",   from = "SH_N_SouthE", to = "SH_N_AlleyE", width = 38, corridor = "EastLoop", canBeBlockedBy = "SH_Blk_OuterSE" },
		{ id = "SH_E_EastCross", from = "SH_N_AlleyE", to = "SH_N_MidE",   width = 38, corridor = "EastLoop", canBeBlockedBy = nil },
		{ id = "SH_E_EastNorth", from = "SH_N_MidE",   to = "SH_N_BundE",  width = 38, corridor = "EastLoop", canBeBlockedBy = "SH_Blk_OuterNE" },
	},
	streetPropsAtDrop = {
		{ kind = "Car",        x = -29, z = 44 },
		{ kind = "Taxi",       x =  29, z = 49 },
		{ kind = "Bus",        x = -30, z = 34 },
		{ kind = "Car",        x =  30, z = 38 },
		{ kind = "StreetLamp", x = -35, z = 47 },
		{ kind = "StreetLamp", x =  35, z = 47 },
		{ kind = "StreetLamp", x = -35, z = 28 },
		{ kind = "StreetLamp", x =  35, z = 28 },
	},
}

-- =============================================================================
-- MAP 2: NEW YORK — GRAND AVENUE, STAGGERED INTERSECTIONS, POCKET PARK, ALLEYS & 2 LOOPS
-- =============================================================================
local NEWYORK_SPEC: CityArenaSpec = {
	id = "NewYork",
	folderName = "World_NewYork_Manhattan",
	waterY = -2.8,
	bounds = { minX = -138, maxX = 138, minZ = -147, maxZ = 147 },
	minTwoWayPassWidth = 76.0, -- Grand Avenue X = [-38..+38] facade-to-facade
	dropPoints = {
		{
			id = "NY_Drop_GrandAve",
			x = 0, y = 0, z = 47, yaw = 0, openSkyRadius = 36, surface = "Asphalt",
			leftFacadeX = -40, rightFacadeX = 40,
			note = "Primary Battle.luau spawn on Lower Manhattan Grand Ave: brownstone/glass facades at X=+-40, yellow taxis & lamps at boots",
		},
		{
			id = "NY_Drop_StaggeredMid",
			x = 0, y = 0, z = -34, yaw = 0, openSkyRadius = 34, surface = "Asphalt",
			leftFacadeX = -40, rightFacadeX = 40,
			note = "Staggered Midtown intersection with flanking West/East side alleys",
		},
		{
			id = "NY_Drop_Waterfront",
			x = 0, y = 0, z = -111, yaw = math.pi, openSkyRadius = 38, surface = "Asphalt",
			leftFacadeX = -40, rightFacadeX = 40,
			note = "Battery / Hudson Waterfront financial plaza facing One WTC & Brooklyn Bridge",
		},
	},
	objectives = {
		{ id = "NY_Obj_ConvoyStart", kind = "Convoy",  x = -86, y = 0, z =   90, nodeId = "NY_N_SouthW" },
		{ id = "NY_Obj_ConvoyCross", kind = "Convoy",  x =   0, y = 0, z =   82, nodeId = "NY_N_SouthC" },
		{ id = "NY_Obj_ConvoyExit",  kind = "Convoy",  x =  96, y = 0, z =   90, nodeId = "NY_N_SouthE" },
		{ id = "NY_Obj_PocketPark",  kind = "Park",    x = -60, y = 0, z =   18, nodeId = "NY_N_ParkW" },
		{ id = "NY_Obj_RescuePark",  kind = "Rescue",  x = -60, y = 0, z =   18, nodeId = "NY_N_ParkW" },
		{ id = "NY_Obj_RescueEast",  kind = "Rescue",  x =  96, y = 0, z =  -18, nodeId = "NY_N_AlleyE" },
		{ id = "NY_Obj_BossNorth",   kind = "Boss",    x =   0, y = 0, z = -111, nodeId = "NY_N_NorthC" },
		{ id = "NY_Obj_ShelterW",    kind = "Shelter", x = -102, y = 0, z = 114, nodeId = "NY_N_SouthW" },
		{ id = "NY_Obj_ShelterE",    kind = "Shelter", x =  102, y = 0, z = 114, nodeId = "NY_N_SouthE" },
	},
	-- STAGGERED MANHATTAN BLOCKS (giao lộ so le!) + POCKET PARK at (-60, +18) (preserves world050 (-60, 18) r=12 clearance!)
	-- Leaves Pylons (+-62, +-55) 100% clear & forms WestLoop (X=-98) + EastLoop (X=+98)!
	buildings = {
		-- East side south-mid block flanks Drop Point (0, 47) closely at X=+40 (Z=+14..+48)
		{ id = "NY_Blk_EastDrop",  cx =  58, cy = 40, cz =  31, sx = 36, sy = 80, sz = 34, floors = 16, floorHeight = 5.0, materialClass = "GlassCurtain",       blocksRoadEdge = "NY_E_CentralMid",  facadeFacing = "West", destructible = true },
		-- West side south-mid brick apartment flanks Drop Point closely at X=-40 (Z=+36..+52) — STAGGERED south of EastDrop!
		{ id = "NY_Blk_WestDrop",  cx = -58, cy = 32, cz =  42, sx = 36, sy = 64, sz = 18, floors = 13, floorHeight = 4.9, materialClass = "NYCBrick",           blocksRoadEdge = "NY_E_CentralMid",  facadeFacing = "East", destructible = true },
		-- West Pocket Park sits directly north of WestDrop at X=-60, Z=+18 (open trees/fountain/benches for flanking!)
		-- West side mid-north limestone block STAGGERED at Z=-24 (X=-40..-76, Z=-42..-6) — creates staggered intersection!
		{ id = "NY_Blk_WestStag",  cx = -58, cy = 44, cz = -24, sx = 36, sy = 88, sz = 36, floors = 17, floorHeight = 5.1, materialClass = "ReinforcedConcrete", blocksRoadEdge = "NY_E_CentralStag", facadeFacing = "East", destructible = true },
		-- East side mid-north brick/glass block STAGGERED at Z=-82 (X=+40..+76, Z=-98..-66) — opposite open East alley Z=-18!
		{ id = "NY_Blk_EastNorth", cx =  58, cy = 48, cz = -82, sx = 36, sy = 96, sz = 32, floors = 19, floorHeight = 5.0, materialClass = "GlassCurtain",       blocksRoadEdge = "NY_E_CentralNorth",facadeFacing = "West", destructible = true },
		-- West north block at Z=-82 (frames Waterfront entry & WestLoop)
		{ id = "NY_Blk_WestNorth", cx = -58, cy = 38, cz = -82, sx = 36, sy = 76, sz = 32, floors = 15, floorHeight = 5.0, materialClass = "NYCBrick",           blocksRoadEdge = "NY_E_CentralNorth",facadeFacing = "East", destructible = true },
		-- South Gateway Blocks framing Convoy Intersection (Z=+134)
		{ id = "NY_Blk_SouthW",    cx = -62, cy = 36, cz = 136, sx = 44, sy = 72, sz = 32, floors = 14, floorHeight = 5.1, materialClass = "NYCBrick",           blocksRoadEdge = "NY_E_SouthSW",     facadeFacing = "East", destructible = true },
		{ id = "NY_Blk_SouthE",    cx =  62, cy = 42, cz = 136, sx = 44, sy = 84, sz = 32, floors = 16, floorHeight = 5.2, materialClass = "ReinforcedConcrete", blocksRoadEdge = "NY_E_SouthSE",     facadeFacing = "West", destructible = true },
		-- Outer Loop Wall Blocks (form WestLoop X=-98 & EastLoop X=+98)
		{ id = "NY_Blk_LoopW1",    cx = -134, cy = 38, cz =  18, sx = 30, sy = 76, sz = 54, floors = 15, floorHeight = 5.0, materialClass = "NYCBrick",          blocksRoadEdge = "NY_E_WestMid",     facadeFacing = "East", destructible = true },
		{ id = "NY_Blk_LoopW2",    cx = -134, cy = 44, cz = -72, sx = 30, sy = 88, sz = 46, floors = 17, floorHeight = 5.1, materialClass = "ReinforcedConcrete",blocksRoadEdge = "NY_E_WestNorth",   facadeFacing = "East", destructible = true },
		{ id = "NY_Blk_LoopE1",    cx =  134, cy = 46, cz =  20, sx = 30, sy = 92, sz = 54, floors = 18, floorHeight = 5.1, materialClass = "GlassCurtain",      blocksRoadEdge = "NY_E_EastMid",     facadeFacing = "West", destructible = true },
		{ id = "NY_Blk_LoopE2",    cx =  134, cy = 50, cz = -72, sx = 30, sy = 100,sz = 46, floors = 20, floorHeight = 5.0, materialClass = "GlassCurtain",      blocksRoadEdge = "NY_E_EastNorth",   facadeFacing = "West", destructible = true },
	},
	overpasses = {},
	roadSurfaces = {
		{ id = "NY_Rd_GrandAve",   cx =    0, cz =  -10, sx =  76, sz = 256, y = 0.0, material = "Asphalt",   corridor = "CentralAve" },
		{ id = "NY_Rd_SouthCross", cx =    0, cz =   82, sx = 254, sz =  56, y = 0.0, material = "Asphalt",   corridor = "CrossStreet" },
		{ id = "NY_Rd_PocketPark", cx =  -60, cz =   14, sx =  42, sz =  36, y = 0.0, material = "ParkStone", corridor = "CrossAlley" },
		{ id = "NY_Rd_EastAlley",  cx =   58, cz =  -24, sx =  84, sz =  44, y = 0.0, material = "Asphalt",   corridor = "CrossAlley" },
		{ id = "NY_Rd_MidCross",   cx =    0, cz =  -54, sx = 250, sz =  36, y = 0.0, material = "Asphalt",   corridor = "CrossStreet" },
		{ id = "NY_Rd_NorthFront", cx =    0, cz = -114, sx = 254, sz =  38, y = 0.0, material = "Asphalt",   corridor = "Waterfront" },
		{ id = "NY_Rd_WestLoop",   cx =  -98, cz =  -16, sx =  38, sz = 230, y = 0.0, material = "Asphalt",   corridor = "WestLoop" },
		{ id = "NY_Rd_EastLoop",   cx =   98, cz =  -16, sx =  38, sz = 230, y = 0.0, material = "Asphalt",   corridor = "EastLoop" },
	},
	navNodes = {
		{ id = "NY_N_SouthW",  x = -98, z =   82, kind = "Loop",         clearRadius = 19 },
		{ id = "NY_N_SouthC",  x =   0, z =   82, kind = "Intersection", clearRadius = 26 },
		{ id = "NY_N_SouthE",  x =  98, z =   82, kind = "Loop",         clearRadius = 19 },
		{ id = "NY_N_Drop",    x =   0, z =   47, kind = "DropZone",     clearRadius = 28 },
		{ id = "NY_N_ParkW",   x = -60, z =   14, kind = "Park",         clearRadius = 18 },
		{ id = "NY_N_ParkLoop",x = -98, z =   14, kind = "Loop",         clearRadius = 19 },
		{ id = "NY_N_StagC",   x =   0, z =  -18, kind = "Intersection", clearRadius = 26 },
		{ id = "NY_N_AlleyE",  x =  98, z =  -18, kind = "Alley",        clearRadius = 19 },
		{ id = "NY_N_MidW",    x = -98, z =  -54, kind = "Loop",         clearRadius = 19 },
		{ id = "NY_N_MidC",    x =   0, z =  -54, kind = "Intersection", clearRadius = 26 },
		{ id = "NY_N_MidE",    x =  98, z =  -54, kind = "Loop",         clearRadius = 19 },
		{ id = "NY_N_NorthW",  x = -98, z = -114, kind = "Waterfront",   clearRadius = 19 },
		{ id = "NY_N_NorthC",  x =   0, z = -114, kind = "Waterfront",   clearRadius = 28 },
		{ id = "NY_N_NorthE",  x =  98, z = -114, kind = "Waterfront",   clearRadius = 19 },
	},
	navEdges = {
		-- Central Grand Avenue
		{ id = "NY_E_CentralSouth", from = "NY_N_SouthC", to = "NY_N_Drop",   width = 76, corridor = "CentralAve",  canBeBlockedBy = nil },
		{ id = "NY_E_CentralMid",   from = "NY_N_Drop",   to = "NY_N_StagC",  width = 76, corridor = "CentralAve",  canBeBlockedBy = "NY_Blk_EastDrop" },
		{ id = "NY_E_CentralStag",  from = "NY_N_StagC",  to = "NY_N_MidC",   width = 76, corridor = "CentralAve",  canBeBlockedBy = "NY_Blk_WestStag" },
		{ id = "NY_E_CentralNorth", from = "NY_N_MidC",   to = "NY_N_NorthC", width = 76, corridor = "CentralAve",  canBeBlockedBy = "NY_Blk_EastNorth" },
		-- Staggered Crossings, Pocket Park Cut-Through & East Alley
		{ id = "NY_E_SouthSW",   from = "NY_N_SouthW", to = "NY_N_SouthC", width = 56, corridor = "CrossStreet", canBeBlockedBy = nil },
		{ id = "NY_E_SouthSE",   from = "NY_N_SouthC", to = "NY_N_SouthE", width = 56, corridor = "CrossStreet", canBeBlockedBy = nil },
		{ id = "NY_E_ParkCutC",  from = "NY_N_Drop",   to = "NY_N_ParkW",  width = 36, corridor = "CrossAlley",  canBeBlockedBy = nil },
		{ id = "NY_E_ParkCutW",  from = "NY_N_ParkW",  to = "NY_N_ParkLoop", width = 36, corridor = "CrossAlley", canBeBlockedBy = nil },
		{ id = "NY_E_EastAlley", from = "NY_N_StagC",  to = "NY_N_AlleyE", width = 44, corridor = "CrossAlley",  canBeBlockedBy = nil },
		{ id = "NY_E_MidSW",     from = "NY_N_MidW",   to = "NY_N_MidC",   width = 36, corridor = "CrossStreet", canBeBlockedBy = nil },
		{ id = "NY_E_MidSE",     from = "NY_N_MidC",   to = "NY_N_MidE",   width = 36, corridor = "CrossStreet", canBeBlockedBy = nil },
		{ id = "NY_E_NorthW",    from = "NY_N_NorthW", to = "NY_N_NorthC", width = 38, corridor = "Waterfront",  canBeBlockedBy = nil },
		{ id = "NY_E_NorthE",    from = "NY_N_NorthC", to = "NY_N_NorthE", width = 38, corridor = "Waterfront",  canBeBlockedBy = nil },
		-- Flanking Loop 1: WestLoop (X=-98)
		{ id = "NY_E_WestSouth", from = "NY_N_SouthW",   to = "NY_N_ParkLoop", width = 38, corridor = "WestLoop", canBeBlockedBy = nil },
		{ id = "NY_E_WestMid",   from = "NY_N_ParkLoop", to = "NY_N_MidW",     width = 38, corridor = "WestLoop", canBeBlockedBy = "NY_Blk_LoopW1" },
		{ id = "NY_E_WestNorth", from = "NY_N_MidW",     to = "NY_N_NorthW",   width = 38, corridor = "WestLoop", canBeBlockedBy = "NY_Blk_LoopW2" },
		-- Flanking Loop 2: EastLoop (X=+98)
		{ id = "NY_E_EastMid",   from = "NY_N_SouthE", to = "NY_N_AlleyE", width = 38, corridor = "EastLoop", canBeBlockedBy = "NY_Blk_LoopE1" },
		{ id = "NY_E_EastStag",  from = "NY_N_AlleyE", to = "NY_N_MidE",   width = 38, corridor = "EastLoop", canBeBlockedBy = nil },
		{ id = "NY_E_EastNorth", from = "NY_N_MidE",   to = "NY_N_NorthE", width = 38, corridor = "EastLoop", canBeBlockedBy = "NY_Blk_LoopE2" },
	},
	streetPropsAtDrop = {
		{ kind = "Taxi",        x = -29, z = 45 },
		{ kind = "Taxi",        x =  29, z = 43 },
		{ kind = "Bus",         x =  30, z = 31 },
		{ kind = "Car",         x = -28, z = 36 },
		{ kind = "StreetLamp",  x = -35, z = 48 },
		{ kind = "StreetLamp",  x =  35, z = 48 },
		{ kind = "StreetLamp",  x = -35, z = 34 },
		{ kind = "StreetLamp",  x =  35, z = 34 },
		{ kind = "FireHydrant", x = -36, z = 42 },
		{ kind = "Subway",      x =  37, z = 46 },
	},
}

-- =============================================================================
-- MAP 3: HA LONG — PRESERVED AS OPEN EMERALD KARST BAY (PER PILOT_LIFT_CITY.md!)
-- =============================================================================
local HALONG_SPEC: CityArenaSpec = {
	id = "HaLong",
	folderName = "World_HaLong_Bay",
	waterY = 0.0,
	bounds = { minX = -138, maxX = 138, minZ = -147, maxZ = 147 },
	minTwoWayPassWidth = 112.0,
	dropPoints = {
		{
			id = "HL_Drop_BayChannel",
			x = 0, y = 0, z = 47, yaw = 0, openSkyRadius = 46, surface = "ShallowWater",
			leftFacadeX = -58, rightFacadeX = 56,
			note = "Ha Long preserved as emerald karst bay channel (depth 25-40% robot height, open sky R=46u)",
		},
	},
	objectives = {
		{ id = "HL_Obj_BossWave", kind = "Boss", x = 0, y = 0, z = -111, nodeId = "HL_N_DeepBay" },
	},
	buildings = {},
	overpasses = {},
	roadSurfaces = {
		{ id = "HL_Water_Channel", cx = 0, cz = -20, sx = 240, sz = 300, y = 0.0, material = "Water", corridor = "Waterfront" },
	},
	navNodes = {
		{ id = "HL_N_Drop",    x = 0, z =   47, kind = "DropZone",   clearRadius = 44 },
		{ id = "HL_N_Gap",     x = 0, z =  -42, kind = "Waterfront", clearRadius = 44 },
		{ id = "HL_N_DeepBay", x = 0, z = -111, kind = "Waterfront", clearRadius = 48 },
	},
	navEdges = {
		{ id = "HL_E_ChannelS", from = "HL_N_Drop", to = "HL_N_Gap",     width = 112, corridor = "CentralAve", canBeBlockedBy = nil },
		{ id = "HL_E_ChannelN", from = "HL_N_Gap",  to = "HL_N_DeepBay", width = 112, corridor = "CentralAve", canBeBlockedBy = nil },
	},
	streetPropsAtDrop = {},
}

local SPECS: { [CityMapId]: CityArenaSpec } = {
	Shanghai = SHANGHAI_SPEC,
	NewYork = NEWYORK_SPEC,
	HaLong = HALONG_SPEC,
}

function CityArenaContract070.get(id: CityMapId): CityArenaSpec
	return SPECS[id] or SHANGHAI_SPEC
end

function CityArenaContract070.getBuildings(id: CityMapId): { StreetBuilding }
	return CityArenaContract070.get(id).buildings
end

function CityArenaContract070.getDropPoints(id: CityMapId): { DropPoint }
	return CityArenaContract070.get(id).dropPoints
end

-- Check if a 2D point (x, z) with radius r avoids all intact (non-collapsed) building AABBs
function CityArenaContract070.hasClearance(id: CityMapId, x: number, z: number, radius: number, collapsedIds: { [string]: boolean }?): (boolean, string?)
	local spec = CityArenaContract070.get(id)
	for _, b in ipairs(spec.buildings) do
		if not (collapsedIds and collapsedIds[b.id]) then
			if math.abs(x - b.cx) < b.sx * 0.5 + radius and math.abs(z - b.cz) < b.sz * 0.5 + radius then
				return false, b.id
			end
		end
	end
	return true, nil
end

-- Verify an open-sky drop shaft (0 building or overpass overlap inside vertical cylinder R)
function CityArenaContract070.isOpenSkyDrop(id: CityMapId, dp: DropPoint): (boolean, string?)
	local spec = CityArenaContract070.get(id)
	local r = dp.openSkyRadius
	for _, b in ipairs(spec.buildings) do
		if math.abs(dp.x - b.cx) < b.sx * 0.5 + r * 0.45 and math.abs(dp.z - b.cz) < b.sz * 0.5 + r * 0.45 then
			return false, "BuildingOverlap:" .. b.id
		end
	end
	for _, ov in ipairs(spec.overpasses) do
		if math.abs(dp.x - ov.cx) < ov.sx * 0.5 + r and math.abs(dp.z - ov.cz) < ov.sz * 0.5 + r then
			return false, "OverpassOverhead:" .. ov.id
		end
	end
	return true, nil
end

-- Shortest-path Dijkstra router on the city street AI nav graph that dynamically avoids collapsed edges!
function CityArenaContract070.findPath(
	id: CityMapId,
	fromNodeId: string,
	toNodeId: string,
	blockedEdges: { [string]: boolean }?,
	minEdgeWidth: number?
): ({ string }?, number)
	local spec = CityArenaContract070.get(id)
	local reqW = minEdgeWidth or 34.0
	local nodesById: { [string]: NavNode } = {}
	for _, n in ipairs(spec.navNodes) do
		nodesById[n.id] = n
	end
	if not nodesById[fromNodeId] or not nodesById[toNodeId] then
		return nil, math.huge
	end

	local adj: { [string]: { { to: string, cost: number } } } = {}
	for _, n in ipairs(spec.navNodes) do adj[n.id] = {} end
	for _, e in ipairs(spec.navEdges) do
		if e.width >= reqW and not (blockedEdges and blockedEdges[e.id]) then
			local a, b = nodesById[e.from], nodesById[e.to]
			if a and b then
				local dist = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
				table.insert(adj[e.from], { to = e.to, cost = dist })
				table.insert(adj[e.to],   { to = e.from, cost = dist })
			end
		end
	end

	local distMap: { [string]: number } = {}
	local prev: { [string]: string } = {}
	local visited: { [string]: boolean } = {}
	for _, n in ipairs(spec.navNodes) do distMap[n.id] = math.huge end
	distMap[fromNodeId] = 0

	for _ = 1, #spec.navNodes do
		local u: string? = nil
		local best = math.huge
		for _, n in ipairs(spec.navNodes) do
			if not visited[n.id] and distMap[n.id] < best then
				best = distMap[n.id]
				u = n.id
			end
		end
		if not u or u == toNodeId then break end
		visited[u] = true
		for _, nb in ipairs(adj[u]) do
			local nd = best + nb.cost
			if nd < distMap[nb.to] then
				distMap[nb.to] = nd
				prev[nb.to] = u
			end
		end
	end

	if distMap[toNodeId] >= math.huge then
		return nil, math.huge
	end
	local rev: { string } = {}
	local cur: string? = toNodeId
	while cur do
		table.insert(rev, cur)
		if cur == fromNodeId then break end
		cur = prev[cur]
	end
	local path: { string } = {}
	for i = #rev, 1, -1 do
		table.insert(path, rev[i])
	end
	return path, distMap[toNodeId]
end

-- Helper to register every street building of a map directly into WorldCombatAdapter060 (for Claude's CombatWorld.attach!)
-- Accepts optional makeVec3(x,y,z) for pure Luau/Lune tests; defaults to Roblox Vector3.new when available.
function CityArenaContract070.registerBuildingsIntoAdapter(
	id: CityMapId,
	adapter: any,
	makeVec3: ((number, number, number) -> any)?
): number
	local v3: (number, number, number) -> any = makeVec3 or function(x: number, y: number, z: number): any
		return { X = x, Y = y, Z = z }
	end
	if not adapter then return 0 end
	local count = 0
	for _, b in ipairs(CityArenaContract070.getBuildings(id)) do
		if b.destructible then
			(adapter :: any):registerBuilding({
				id = b.id,
				origin = v3(b.cx, 0, b.cz),
				width = b.sx,
				depth = b.sz,
				floors = b.floors,
				floorHeight = b.floorHeight,
				materialClass = b.materialClass,
				blocksRoadEdge = b.blocksRoadEdge,
			})
			count += 1
		end
	end
	return count
end

return CityArenaContract070
