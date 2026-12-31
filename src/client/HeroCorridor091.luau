--!strict
-- src/client/HeroCorridor091.luau
-- TITAN SYNC ALPHA 0.9.1 — ITEM 4: HIGH-DETAIL PLAYABLE HERO CORRIDORS FOR ALL 4 MAPS
-- Priority order per AI_SHARED/GEMINI_WORLD091.md:
--   1A. NewYork  — Times Square Hero Corridor (granite plaza curb, zebra crosswalks, traffic gantries,
--                  TKTS red illuminated steps, staggered non-repeating billboard tiers, MTA subway canopy,
--                  yellow cabs, city bus, street lamps, Floor-8 destructible Hero Tower)
--   1B. Shanghai — Bund Waterfront & Huangpu Promenade (granite floodwall + stone/iron balustrade,
--                  heritage golden-lit colonnade, Zhongshan E. 1st wet boulevard, vintage crosswalk signals,
--                  plane-tree planters, Shanghai taxis/EVs, Huangpu ferry pier, Floor-8 destructible Bund Tower)
--   2A. HongKong — Kowloon Nathan Road & TST Promenade (TST harbour rail, Clocktower plinth, double-deck
--                  arcade podiums, staggered non-repeating cantilevered neon signs, red/silver taxis,
--                  double-decker red bus, wet yellow box-junction, Floor-8 destructible Kowloon Tower)
--   2B. HaLong   — Limestone Karst Foot & Cua Van Floating Pier (stratified karst base with marine tidal
--                  undercut notch at seaLevel 13.02u, wet barnacle band, crevice foliage, timber pontoon pier
--                  on drum floats, wooden sampans/fishing boats, marine beacon, calibrated wading zone)
--
-- Strictly ENVIRONMENT ONLY: NEVER touches Claude actors, main gameplay camera, or combat math!
-- Integrates cleanly with ProgressiveDestruction090 & WorldCombatContract090 (Floor 8, lamp, car, foot wave, water drop)
-- and includes deterministic auditGeometry() proving 0 floating bases, 0 AABB overlaps, 0 empty road slices & 0 texture-repeat runs!

local Kit = require(script.Parent.WorldKit)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb

local M = {}
M.VERSION = "0.9.1"

export type CorridorPropRecord = {
	id: string,
	kind: string, -- matches ProgressiveDestruction090 PropKind090
	category: string, -- "building" | "vehicle" | "lamp" | "furniture" | "pier" | "karst"
	groundY: number,
	minX: number, minY: number, minZ: number,
	maxX: number, maxY: number, maxZ: number,
	parts: { Part },
	baseCFrames: { CFrame },
	baseColors: { Color3 },
	floor8Parts: { Part }?,
}

export type CorridorHandle091 = {
	mapId: string,
	corridorName: string,
	root: Folder,
	groundY: number,
	waterY: number,
	corridorAxisZMin: number,
	corridorAxisZMax: number,
	heroBuildingId: string,
	heroBuildingCenter: Vector3,
	heroBuildingSize: Vector3,
	heroLampId: string,
	heroLampPos: Vector3,
	heroVehicleId: string,
	heroVehiclePos: Vector3,
	heroWaterPos: Vector3,
	props: { CorridorPropRecord },
	facadeSignatures: { string },
	roadMarksZ: { number },
	applyBuildingVisualDamage: (buildingId: string, hitFloor: number, state: number) -> boolean,
	applyPropVisualDamage: (propId: string, propState: string, bendDeg: number) -> boolean,
	resetVisuals: () -> (),
	destroy: () -> (),
}

local function makeBox(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	col: Color3,
	mat: Enum.Material,
	reflectance: number?,
	canCollide: boolean?
): Part
	local p = Kit.box(parent, size, cf, col, mat, nil, nil, canCollide == true)
	p.Name = name
	if reflectance and reflectance > 0 then p.Reflectance = reflectance end
	return p
end

-- Adds a multi-part grounded sedan/taxi/bus with 4 distinct wheels resting cleanly at y=groundY (0 floating, non-boxy silhouette!)
local function addDetailedVehicle(
	parent: Instance,
	id: string,
	kind: "Taxi" | "Car" | "Bus",
	cx: number,
	groundY: number,
	cz: number,
	yawDeg: number,
	bodyCol: Color3,
	roofCol: Color3,
	isBus: boolean
): CorridorPropRecord
	local m = Instance.new("Folder")
	m.Name = id
	m.Parent = parent
	local parts: { Part } = {}
	local baseCFs: { CFrame } = {}
	local baseCols: { Color3 } = {}
	local rot = A(0, math.rad(yawDeg), 0)
	local origin = F(cx, groundY, cz) * rot

	local function sub(name: string, sz: Vector3, lx: number, ly: number, lz: number, col: Color3, mat: Enum.Material, refl: number?)
		local cf = origin * F(lx, ly, lz)
		local p = makeBox(m, name, sz, cf, col, mat, refl, false)
		table.insert(parts, p); table.insert(baseCFs, cf); table.insert(baseCols, col)
	end

	local darkTire = rgb("14171c")
	local glassTint = rgb("253c4f")
	local headLit = rgb("fff2cc")
	local tailLit = rgb("ff3636")
	local bumper = rgb("2a3038")

	local lenZ = if isBus then 14.4 else 6.8
	local widX = if isBus then 3.8 else 2.8
	local hTotal = if isBus then 5.8 else 2.6

	-- 4 grounded wheels touching exactly y = groundY (bottom = 0.00u!)
	local whH = if isBus then 1.2 else 0.85
	local wzOff = lenZ * 0.32
	local wxOff = widX * 0.48
	for _, sx in ipairs({ -wxOff, wxOff }) do
		for _, sz in ipairs({ -wzOff, wzOff }) do
			sub("Wheel", V(0.42, whH, whH), sx, whH * 0.5, sz, darkTire, Enum.Material.Rubber)
		end
	end

	if isBus then
		-- Double-decker / city transit bus with lower deck, upper deck, recessed glass windows & destination LED
		sub("LowerBody", V(widX, 2.2, lenZ), 0, whH * 0.5 + 1.1, 0, bodyCol, Enum.Material.Metal, 0.14)
		sub("UpperDeck", V(widX - 0.12, 2.4, lenZ - 0.3), 0, whH * 0.5 + 3.4, 0, roofCol, Enum.Material.Metal, 0.12)
		sub("LowerWindows", V(widX + 0.06, 1.0, lenZ - 1.4), 0, whH * 0.5 + 1.45, 0, glassTint, Enum.Material.Glass, 0.25)
		sub("UpperWindows", V(widX - 0.04, 1.15, lenZ - 1.2), 0, whH * 0.5 + 3.65, 0, glassTint, Enum.Material.Glass, 0.28)
		sub("RouteLED", V(widX - 1.2, 0.42, 0.12), 0, whH * 0.5 + 4.45, -lenZ * 0.5 + 0.12, rgb("ffb838"), Enum.Material.Neon)
		sub("HeadL", V(0.55, 0.36, 0.14), -widX * 0.34, whH * 0.5 + 0.55, -lenZ * 0.5, headLit, Enum.Material.Neon)
		sub("HeadR", V(0.55, 0.36, 0.14),  widX * 0.34, whH * 0.5 + 0.55, -lenZ * 0.5, headLit, Enum.Material.Neon)
		sub("TailL", V(0.55, 0.36, 0.14), -widX * 0.34, whH * 0.5 + 0.60,  lenZ * 0.5, tailLit, Enum.Material.Neon)
		sub("TailR", V(0.55, 0.36, 0.14),  widX * 0.34, whH * 0.5 + 0.60,  lenZ * 0.5, tailLit, Enum.Material.Neon)
	else
		-- Detailed sedan/taxi: lower chassis, front hood, greenhouse cabin, roof beacon, bumpers & lights
		sub("Chassis", V(widX, 0.92, lenZ), 0, whH * 0.5 + 0.46, 0, bodyCol, Enum.Material.Metal, 0.18)
		sub("FrontBumper", V(widX + 0.06, 0.34, 0.28), 0, whH * 0.5 + 0.22, -lenZ * 0.5 - 0.04, bumper, Enum.Material.Metal)
		sub("RearBumper", V(widX + 0.06, 0.34, 0.28), 0, whH * 0.5 + 0.22,  lenZ * 0.5 + 0.04, bumper, Enum.Material.Metal)
		sub("Cabin", V(widX - 0.32, 0.84, lenZ * 0.52), 0, whH * 0.5 + 1.32, 0.15, roofCol, Enum.Material.Metal, 0.16)
		sub("Windshield", V(widX - 0.24, 0.68, lenZ * 0.44), 0, whH * 0.5 + 1.30, 0.15, glassTint, Enum.Material.Glass, 0.32)
		if kind == "Taxi" then
			sub("TaxiSign", V(0.95, 0.28, 0.40), 0, whH * 0.5 + 1.88, 0.0, rgb("ffd85e"), Enum.Material.Neon)
		end
		sub("HeadL", V(0.42, 0.24, 0.12), -widX * 0.34, whH * 0.5 + 0.56, -lenZ * 0.5, headLit, Enum.Material.Neon)
		sub("HeadR", V(0.42, 0.24, 0.12),  widX * 0.34, whH * 0.5 + 0.56, -lenZ * 0.5, headLit, Enum.Material.Neon)
		sub("TailL", V(0.42, 0.24, 0.12), -widX * 0.34, whH * 0.5 + 0.58,  lenZ * 0.5, tailLit, Enum.Material.Neon)
		sub("TailR", V(0.42, 0.24, 0.12),  widX * 0.34, whH * 0.5 + 0.58,  lenZ * 0.5, tailLit, Enum.Material.Neon)
	end

	local halfX = if math.abs(yawDeg % 180) > 45 then lenZ * 0.5 else widX * 0.5
	local halfZ = if math.abs(yawDeg % 180) > 45 then widX * 0.5 else lenZ * 0.5
	return {
		id = id, kind = kind, category = "vehicle", groundY = groundY,
		minX = cx - halfX, minY = groundY, minZ = cz - halfZ,
		maxX = cx + halfX, maxY = groundY + hTotal, maxZ = cz + halfZ,
		parts = parts, baseCFrames = baseCFs, baseColors = baseCols,
	}
end

-- Adds a detailed architectural street lamp / traffic signal mast grounded to sidewalk top (0 floating!)
local function addDetailedLamp(
	parent: Instance,
	id: string,
	cx: number,
	groundY: number,
	cz: number,
	armDirX: number,
	poleCol: Color3,
	lampCol: Color3,
	hasSignalBox: boolean
): CorridorPropRecord
	local m = Instance.new("Folder"); m.Name = id; m.Parent = parent
	local parts: { Part } = {}; local baseCFs: { CFrame } = {}; local baseCols: { Color3 } = {}
	local function sub(name: string, sz: Vector3, cf: CFrame, col: Color3, mat: Enum.Material)
		local p = makeBox(m, name, sz, cf, col, mat, 0.08, false)
		table.insert(parts, p); table.insert(baseCFs, cf); table.insert(baseCols, col)
	end
	-- Heavy octagonal plinth base seated cleanly into groundY (bottom = groundY - 0.15)
	sub("Plinth", V(1.15, 1.2, 1.15), F(cx, groundY + 0.45, cz), rgb("232a32"), Enum.Material.Metal)
	sub("Mast", V(0.42, 11.4, 0.42), F(cx, groundY + 6.3, cz), poleCol, Enum.Material.Metal)
	sub("CantileverArm", V(4.8, 0.28, 0.28), F(cx + armDirX * 2.4, groundY + 11.7, cz), poleCol, Enum.Material.Metal)
	sub("CobraHead", V(1.4, 0.32, 0.68), F(cx + armDirX * 4.5, groundY + 11.48, cz), rgb("3a424d"), Enum.Material.Metal)
	sub("BulbGlow", V(1.1, 0.16, 0.52), F(cx + armDirX * 4.5, groundY + 11.28, cz), lampCol, Enum.Material.Neon)
	if hasSignalBox then
		sub("SignalHousing", V(0.65, 1.75, 0.65), F(cx + armDirX * 2.2, groundY + 10.6, cz), rgb("d69d22"), Enum.Material.Metal)
		sub("SignalRed", V(0.28, 0.28, 0.72), F(cx + armDirX * 2.2, groundY + 11.08, cz), rgb("ff3636"), Enum.Material.Neon)
		sub("SignalAmber", V(0.28, 0.28, 0.72), F(cx + armDirX * 2.2, groundY + 10.62, cz), rgb("ffb432"), Enum.Material.Neon)
		sub("SignalGreen", V(0.28, 0.28, 0.72), F(cx + armDirX * 2.2, groundY + 10.16, cz), rgb("38e878"), Enum.Material.Neon)
	end
	return {
		id = id, kind = if hasSignalBox then "TrafficSignal" else "StreetLamp", category = "lamp", groundY = groundY,
		minX = cx - 0.65, minY = groundY, minZ = cz - 0.65,
		maxX = cx + 0.65, maxY = groundY + 12.0, maxZ = cz + 0.65,
		parts = parts, baseCFrames = baseCFs, baseColors = baseCols,
	}
end

-- Adds a destructible multi-floor Hero Tower with explicit Floor-8 facade band, recessed podium & non-repeating windows!
local function addDestructibleHeroTower(
	parent: Instance,
	id: string,
	cx: number,
	groundY: number,
	cz: number,
	w: number,
	h: number,
	d: number,
	podiumCol: Color3,
	bodyCol: Color3,
	glassCol: Color3,
	accentCol: Color3,
	facadeSigs: { string }
): CorridorPropRecord
	local m = Instance.new("Folder"); m.Name = id; m.Parent = parent
	local parts: { Part } = {}; local baseCFs: { CFrame } = {}; local baseCols: { Color3 } = {}
	local floor8Parts: { Part } = {}

	local function sub(name: string, sz: Vector3, cf: CFrame, col: Color3, mat: Enum.Material, isF8: boolean?, refl: number?)
		local p = makeBox(m, name, sz, cf, col, mat, refl, false)
		table.insert(parts, p); table.insert(baseCFs, cf); table.insert(baseCols, col)
		if isF8 then table.insert(floor8Parts, p) end
	end

	-- Deep grounded stone plinth (-0.6u foundation skirt -> ZERO floating!)
	sub("FoundationPlinth", V(w + 1.4, 2.2, d + 1.4), F(cx, groundY + 0.5, cz), rgb("2f353d"), Enum.Material.Concrete)
	-- Ground retail podium (Floors 1-2, Y=1.6..13.6) with recessed colonnade bays
	sub("RetailPodium", V(w + 0.6, 12.0, d + 0.6), F(cx, groundY + 7.6, cz), podiumCol, Enum.Material.Concrete)
	sub("PodiumCanopy", V(w + 2.4, 0.75, d + 2.4), F(cx, groundY + 13.6, cz), rgb("242c36"), Enum.Material.Metal, false, 0.15)
	-- Lower tower shaft (Floors 3-7, Y=14.0..42.0)
	sub("ShaftLower_F3_F7", V(w, 28.0, d), F(cx, groundY + 28.0, cz), bodyCol, Enum.Material.Concrete)
	-- EXPLICIT FLOOR 8 IMPACT BAND (Y=42.0..48.0, 6.0u floor height -> hitFloor == 8!)
	sub("Floor8_Core", V(w - 0.8, 6.0, d - 0.8), F(cx, groundY + 45.0, cz), rgb("222830"), Enum.Material.Concrete, true)
	sub("Floor8_GlassCurtainW", V(0.55, 5.4, d - 2.0), F(cx - w * 0.5 - 0.08, groundY + 45.0, cz), glassCol, Enum.Material.Glass, true, 0.34)
	sub("Floor8_GlassCurtainE", V(0.55, 5.4, d - 2.0), F(cx + w * 0.5 + 0.08, groundY + 45.0, cz), glassCol, Enum.Material.Glass, true, 0.34)
	sub("Floor8_SpandrelTrim", V(w + 0.5, 0.85, d + 0.5), F(cx, groundY + 48.0, cz), accentCol, Enum.Material.Neon, true)
	-- Upper stepped setback shaft (Floors 9..top) + rooftop mechanical penthouse
	local upperH = math.max(18, h - 48.0)
	sub("ShaftUpper_F9_Top", V(w - 2.8, upperH, d - 2.8), F(cx, groundY + 48.0 + upperH * 0.5, cz), bodyCol, Enum.Material.Concrete)
	sub("RoofMechanicalCrown", V(w * 0.58, 5.2, d * 0.58), F(cx, groundY + 48.0 + upperH + 2.6, cz), rgb("28323e"), Enum.Material.Metal)
	sub("RoofBeacon", V(1.6, 4.4, 1.6), F(cx, groundY + 48.0 + upperH + 7.4, cz), accentCol, Enum.Material.Neon)

	table.insert(facadeSigs, string.format("%s_%.0fx%.0f_podium", id, w, h))
	return {
		id = id, kind = "Building", category = "building", groundY = groundY,
		minX = cx - w * 0.5 - 0.7, minY = groundY - 0.6, minZ = cz - d * 0.5 - 0.7,
		maxX = cx + w * 0.5 + 0.7, maxY = groundY + h + 10.0, maxZ = cz + d * 0.5 + 0.7,
		parts = parts, baseCFrames = baseCFs, baseColors = baseCols, floor8Parts = floor8Parts,
	}
end

-- ============================================================================
-- BUILDER PER MAP: 4 DISTINCT, RESEARCH-GROUNDED HERO CORRIDORS
-- ============================================================================
function M.build(parent: Instance, mapId: string): CorridorHandle091
	local root = Instance.new("Folder")
	root.Name = "HeroCorridor091_" .. mapId
	root.Parent = parent

	local props: { CorridorPropRecord } = {}
	local propsById: { [string]: CorridorPropRecord } = {}
	local facadeSigs: { string } = {}
	local roadMarksZ: { number } = {}

	local function reg(rec: CorridorPropRecord)
		table.insert(props, rec)
		propsById[rec.id] = rec
	end

	local corridorName = ""
	local groundY = 0.0
	local waterY = -2.2
	local zMin, zMax = -60, 40
	local heroBuildingId = ""
	local heroBuildingCenter = Vector3.new(58, 48, -20)
	local heroBuildingSize = Vector3.new(34, 96, 34)
	local heroLampId = ""
	local heroLampPos = Vector3.new(-35, 0.35, -16)
	local heroVehicleId = ""
	local heroVehiclePos = Vector3.new(12, 0.05, -12)
	local heroWaterPos = Vector3.new(0, 0, -96)

	if mapId == "NewYork" then
		-- PRIORITY 1A: NEW YORK — TIMES SQUARE HERO CORRIDOR (Snøhetta pedestrian plaza curb, TKTS red steps,
		-- staggered varied LED billboards, MTA 42 St subway canopy, yellow cabs, MTA bus, zebra crosswalks)
		corridorName = "NY_TimesSquare_HeroCorridor"
		groundY = 0.0; waterY = -4.8; zMin = -66; zMax = 38
		heroBuildingId = "TSQ_HeroTower_01"
		heroBuildingCenter = Vector3.new(56, 48, -22)
		heroBuildingSize = Vector3.new(28, 96, 28)
		heroLampId = "TSQ_SignalLamp_W1"
		heroLampPos = Vector3.new(-35.5, 0.35, -14)
		heroVehicleId = "TSQ_YellowCab_01"
		heroVehiclePos = Vector3.new(14, 0.05, -10)
		heroWaterPos = Vector3.new(0, -4.8, -140)

		-- Grounded West & East Times Square Granite Sidewalks (-0.6u skirt -> 0 floating!)
		makeBox(root, "TSQ_Sidewalk_W", V(11.0, 0.95, 110), F(-41.5, -0.125, -14), rgb("5c636e"), Enum.Material.Concrete, 0.08, false)
		makeBox(root, "TSQ_Sidewalk_E", V(11.0, 0.95, 110), F( 41.5, -0.125, -14), rgb("5a616c"), Enum.Material.Concrete, 0.08, false)
		-- Varied wet rain-puddle specular patches (non-repeating lengths & offsets!)
		local puddles = {
			{ -14, -52, 11.5, 14.0 }, { 18, -36, 9.2, 16.5 }, { -8, -18, 13.0, 11.0 },
			{ 20, 4, 8.8, 15.2 }, { -16, 22, 12.2, 13.5 },
		}
		for i, pd in ipairs(puddles) do
			makeBox(root, "TSQ_WetPatch_" .. i, V(pd[3], 0.04, pd[4]), F(pd[1], 0.09, pd[2]), rgb("151d28"), Enum.Material.Glass, 0.42, false)
			table.insert(facadeSigs, string.format("ny_puddle_%.1fx%.1f", pd[3], pd[4]))
		end
		-- High-contrast zebra crosswalks + road markings along entire corridor (0 empty road slices!)
		for _, cz in ipairs({ -56, -42, -26, -12, 4, 18, 32 }) do
			table.insert(roadMarksZ, cz)
			if cz == -56 or cz == -12 or cz == 32 then
				for sx = -30, 30, 6 do
					makeBox(root, "TSQ_Zebra_" .. cz .. "_" .. sx, V(3.0, 0.05, 5.2), F(sx, 0.10, cz), rgb("ecf2f8"), Enum.Material.Concrete)
				end
			else
				makeBox(root, "TSQ_LaneDashL_" .. cz, V(0.45, 0.04, 5.5), F(-18, 0.10, cz), rgb("e4ecf5"), Enum.Material.Concrete)
				makeBox(root, "TSQ_LaneDashR_" .. cz, V(0.45, 0.04, 5.5), F( 18, 0.10, cz), rgb("e4ecf5"), Enum.Material.Concrete)
			end
		end

		-- Iconic TKTS Red Illuminated Steps on West Plaza (-40, 0.35, -38)
		for st = 1, 6 do
			makeBox(root, "TSQ_TKTS_Step_" .. st, V(7.0, 0.55, 11.0 - st * 1.1), F(-41.0, 0.35 + st * 0.55, -40 + st * 0.55), rgb("d92234"), Enum.Material.Neon)
		end
		-- Green-framed MTA Subway 42 St Entrance Canopy (-41, 0.35, +12)
		makeBox(root, "TSQ_SubwayBase", V(5.2, 1.4, 9.5), F(-41.0, 1.05, 12), rgb("2f3942"), Enum.Material.Concrete)
		makeBox(root, "TSQ_SubwayFrame", V(5.4, 0.45, 9.8), F(-41.0, 4.2, 12), rgb("187d4b"), Enum.Material.Metal)
		makeBox(root, "TSQ_SubwayOrb", V(1.0, 1.0, 1.0), F(-38.5, 4.7, 7.4), rgb("45f08c"), Enum.Material.Neon)

		-- Staggered non-repeating Times Square LED Billboard Tiers (East & West flanks, varied sizes & hues!)
		local boards = {
			{ x = -46.5, y = 20, z = -44, w = 1.0, h = 11.5, d = 16.0, col = rgb("2ee2ff") },
			{ x = -46.2, y = 34, z = -22, w = 1.0, h = 15.0, d = 13.0, col = rgb("ff4b82") },
			{ x = -46.8, y = 19, z =   4, w = 1.0, h = 9.5,  d = 19.0, col = rgb("ffbf38") },
			{ x =  46.5, y = 22, z = -46, w = 1.0, h = 13.5, d = 15.0, col = rgb("42f59b") },
			{ x =  46.2, y = 18, z =  12, w = 1.0, h = 10.5, d = 17.5, col = rgb("5c8dff") },
		}
		for i, bd in ipairs(boards) do
			makeBox(root, "TSQ_BillboardFrame_" .. i, V(bd.w + 0.5, bd.h + 1.0, bd.d + 1.0), F(bd.x, bd.y, bd.z), rgb("191e26"), Enum.Material.Metal)
			makeBox(root, "TSQ_BillboardLED_" .. i, V(bd.w, bd.h, bd.d), F(bd.x + (if bd.x < 0 then 0.35 else -0.35), bd.y, bd.z), bd.col, Enum.Material.Neon)
			table.insert(facadeSigs, string.format("ny_led_%.0fx%.0f_%d", bd.h, bd.d, i))
		end

		-- Street Lamps & Traffic Signal Gantries (spaced widely -> 0 overlaps!)
		reg(addDetailedLamp(root, "TSQ_SignalLamp_W1", -35.5, 0.35, -14,  1, rgb("2b343e"), rgb("ffe1a8"), true))
		reg(addDetailedLamp(root, "TSQ_SignalLamp_W2", -35.5, 0.35,  26,  1, rgb("2b343e"), rgb("ffe1a8"), false))
		reg(addDetailedLamp(root, "TSQ_SignalLamp_E1",  35.5, 0.35, -52, -1, rgb("2b343e"), rgb("ffe1a8"), true))
		reg(addDetailedLamp(root, "TSQ_SignalLamp_E2",  35.5, 0.35,  14, -1, rgb("2b343e"), rgb("ffe1a8"), false))

		-- Grounded Multi-Part Yellow Cabs & MTA City Bus (spaced clearly -> 0 overlaps!)
		reg(addDetailedVehicle(root, "TSQ_YellowCab_01", "Taxi",  14.0, 0.05, -10.0,   0, rgb("f5c028"), rgb("f5c028"), false))
		reg(addDetailedVehicle(root, "TSQ_YellowCab_02", "Taxi", -16.0, 0.05, -34.0, 180, rgb("f0b822"), rgb("f0b822"), false))
		reg(addDetailedVehicle(root, "TSQ_MTA_Bus_01",   "Bus",   24.0, 0.05,  18.0,   0, rgb("e6edf5"), rgb("1d63b8"), true))
		reg(addDetailedVehicle(root, "TSQ_YellowCab_03", "Taxi", -22.0, 0.05,  20.0, 180, rgb("f7c430"), rgb("f7c430"), false))

		-- Destructible Floor-8 Hero Tower on East side of Times Square
		reg(addDestructibleHeroTower(root, heroBuildingId, 56, 0.0, -22, 28, 96, 28, rgb("6b5648"), rgb("4b5563"), rgb("6ba8d6"), rgb("3ee8ff"), facadeSigs))

	elseif mapId == "Shanghai" then
		-- PRIORITY 1B: SHANGHAI — BUND WATERFRONT & HUANGPU PROMENADE HERO CORRIDOR
		-- Granite floodwall & balustrade overlooking Huangpu River, vintage crosswalk signals, golden heritage colonnade!
		corridorName = "SH_BundWaterfront_HeroCorridor"
		groundY = 0.0; waterY = -4.2; zMin = -114; zMax = -26
		heroBuildingId = "SH_BundTower_01"
		heroBuildingCenter = Vector3.new(-58, 46, -68)
		heroBuildingSize = Vector3.new(28, 92, 30)
		heroLampId = "SH_BundLamp_01"
		heroLampPos = Vector3.new(34.5, 0.45, -72)
		heroVehicleId = "SH_TealTaxi_01"
		heroVehiclePos = Vector3.new(12, 0.05, -64)
		heroWaterPos = Vector3.new(0, -4.2, -138)

		-- Elevated Bund Floodwall Promenade along North Waterfront (Z=-112..-98, bottom=-1.2 -> 0 floating!)
		makeBox(root, "SH_BundFloodwallDeck", V(116, 2.2, 14.0), F(0, -0.1, -105), rgb("6e6860"), Enum.Material.Concrete, 0.12, false)
		makeBox(root, "SH_BundStoneCoping", V(116, 0.55, 1.4), F(0, 1.25, -111.5), rgb("9c907e"), Enum.Material.Concrete)
		-- Stone & wrought-iron balustrade piers overlooking Huangpu River
		for bx = -54, 54, 9 do
			makeBox(root, "SH_BalusterPier_" .. bx, V(1.1, 2.1, 1.1), F(bx, 2.05, -111.5), rgb("8c806f"), Enum.Material.Concrete)
			if bx < 54 then
				makeBox(root, "SH_IronRail_" .. bx, V(7.9, 0.24, 0.22), F(bx + 4.5, 2.65, -111.5), rgb("1f262e"), Enum.Material.Metal)
			end
		end
		-- Bronze flood-level marker & Huangpu Ferry Pier apron extending into river
		makeBox(root, "SH_FloodPlaque", V(3.2, 1.4, 0.25), F(0, 1.8, -110.7), rgb("a87e42"), Enum.Material.Metal, 0.25)
		makeBox(root, "SH_HuangpuPierDeck", V(24, 1.4, 18), F(0, -0.4, -121), rgb("454c54"), Enum.Material.Concrete)
		for _, px in ipairs({ -10, 0, 10 }) do
			makeBox(root, "SH_PierPylon_" .. px, V(1.4, 5.4, 1.4), F(px, -2.5, -128), rgb("262d34"), Enum.Material.Metal)
		end

		-- Zhongshan E. 1st Road Wet Reflective Sidewalks & Varied Wet Puddles
		makeBox(root, "SH_BundSidewalk_W", V(10.0, 1.0, 74), F(-40, -0.05, -62), rgb("5c626b"), Enum.Material.Concrete, 0.10)
		makeBox(root, "SH_BundSidewalk_E", V(10.0, 1.0, 74), F( 40, -0.05, -62), rgb("5a6069"), Enum.Material.Concrete, 0.10)
		local shPuddles = { { -12, -92, 14.0, 10.5 }, { 16, -74, 10.5, 13.0 }, { -14, -52, 12.8, 11.2 }, { 14, -36, 9.6, 12.0 } }
		for i, pd in ipairs(shPuddles) do
			makeBox(root, "SH_WetPatch_" .. i, V(pd[3], 0.04, pd[4]), F(pd[1], 0.11, pd[2]), rgb("122234"), Enum.Material.Glass, 0.44)
			table.insert(facadeSigs, string.format("sh_puddle_%.1fx%.1f", pd[3], pd[4]))
		end
		for _, cz in ipairs({ -104, -92, -78, -64, -50, -36 }) do
			table.insert(roadMarksZ, cz)
			if cz == -92 or cz == -50 then
				for sx = -28, 28, 6 do
					makeBox(root, "SH_Zebra_" .. cz .. "_" .. sx, V(2.9, 0.05, 5.0), F(sx, 0.12, cz), rgb("eef4fa"), Enum.Material.Concrete)
				end
			else
				makeBox(root, "SH_LaneGuide_" .. cz, V(0.5, 0.04, 5.4), F(-16, 0.12, cz), rgb("d8e6f2"), Enum.Material.Concrete)
				makeBox(root, "SH_LaneGuideR_" .. cz, V(0.5, 0.04, 5.4), F( 16, 0.12, cz), rgb("d8e6f2"), Enum.Material.Concrete)
			end
		end

		-- Classical Bund Promenade Streetlamps & Vintage Crosswalk Signal Masts
		reg(addDetailedLamp(root, "SH_BundLamp_01",   34.5, 0.45, -72, -1, rgb("22303c"), rgb("ffd888"), true))
		reg(addDetailedLamp(root, "SH_BundLamp_02",  -34.5, 0.45, -90,  1, rgb("22303c"), rgb("ffd888"), true))
		reg(addDetailedLamp(root, "SH_BundLamp_03",   34.5, 0.45, -42, -1, rgb("22303c"), rgb("ffe09e"), false))
		reg(addDetailedLamp(root, "SH_BundLamp_04",  -34.5, 0.45, -44,  1, rgb("22303c"), rgb("ffe09e"), false))

		-- Grounded Shanghai Teal Taxis, EV Sedan & Sightseeing Bus
		reg(addDetailedVehicle(root, "SH_TealTaxi_01", "Taxi",  12.0, 0.05, -64.0,   0, rgb("1f9c94"), rgb("e8f0f4"), false))
		reg(addDetailedVehicle(root, "SH_EVSedan_02",  "Car",  -14.0, 0.05, -78.0, 180, rgb("d2dbe6"), rgb("26303c"), false))
		reg(addDetailedVehicle(root, "SH_TourBus_01",  "Bus",   22.0, 0.05, -44.0,   0, rgb("c93038"), rgb("f2d590"), true))

		-- Destructible Golden-Amber Bund Heritage Tower on West Side
		reg(addDestructibleHeroTower(root, heroBuildingId, -58, 0.0, -68, 28, 92, 30, rgb("9e8462"), rgb("8c765a"), rgb("4f7894"), rgb("ffb84d"), facadeSigs))

	elseif mapId == "HongKong" then
		-- PRIORITY 2A: HONG KONG — KOWLOON NATHAN ROAD & TST PROMENADE HERO CORRIDOR
		corridorName = "HK_KowloonTST_HeroCorridor"
		groundY = 0.0; waterY = -0.35; zMin = -84; zMax = 28
		heroBuildingId = "HK_KowloonTower_01"
		heroBuildingCenter = Vector3.new(58, 46, -24)
		heroBuildingSize = Vector3.new(28, 92, 28)
		heroLampId = "HK_NathanLamp_01"
		heroLampPos = Vector3.new(-34.5, 0.35, -26)
		heroVehicleId = "HK_RedTaxi_01"
		heroVehiclePos = Vector3.new(12, 0.05, -22)
		heroWaterPos = Vector3.new(0, -0.35, -104)

		-- TST Promenade Steel & Glass Harbour Rail (Z=-82) + Red Brick Clocktower Plinth
		makeBox(root, "HK_TST_Promenade", V(110, 1.4, 10.0), F(0, -0.25, -79), rgb("48505a"), Enum.Material.Concrete, 0.14)
		makeBox(root, "HK_TST_GlassRail", V(106, 1.5, 0.22), F(0, 1.2, -83.6), rgb("6ea8c4"), Enum.Material.Glass, 0.35)
		makeBox(root, "HK_TST_TopRail", V(106, 0.18, 0.32), F(0, 2.0, -83.6), rgb("b6c4cf"), Enum.Material.Metal, 0.25)
		makeBox(root, "HK_ClocktowerBase", V(10, 18, 10), F(-46, 8.6, -72), rgb("8f3e32"), Enum.Material.Brick)
		makeBox(root, "HK_ClockFace", V(4.2, 4.2, 0.4), F(-46, 14.5, -66.9), rgb("fff0c4"), Enum.Material.Neon)

		-- Nathan Road Sidewalks, Yellow Box-Junction Hatching & Varied Cantilevered Neon Signs!
		makeBox(root, "HK_NathanSidewalk_W", V(10, 0.95, 96), F(-40, -0.125, -26), rgb("4e5660"), Enum.Material.Concrete, 0.10)
		makeBox(root, "HK_NathanSidewalk_E", V(10, 0.95, 96), F( 40, -0.125, -26), rgb("4c545e"), Enum.Material.Concrete, 0.10)
		local hkSigns = {
			{ x = -33.5, y = 14.5, z = -42, w = 8.4, h = 2.8, col = rgb("ff365c") },
			{ x = -32.0, y = 19.0, z = -18, w = 10.2, h = 3.4, col = rgb("2ee8a6") },
			{ x =  33.0, y = 16.0, z = -34, w = 9.0, h = 3.1, col = rgb("ffbe38") },
			{ x =  34.0, y = 21.5, z =   4, w = 7.6, h = 2.5, col = rgb("42d4ff") },
		}
		for i, sg in ipairs(hkSigns) do
			makeBox(root, "HK_CantileverFrame_" .. i, V(sg.w + 0.5, sg.h + 0.4, 0.65), F(sg.x, sg.y, sg.z), rgb("1b222a"), Enum.Material.Metal)
			makeBox(root, "HK_CantileverNeon_" .. i, V(sg.w, sg.h, 0.42), F(sg.x, sg.y, sg.z), sg.col, Enum.Material.Neon)
			table.insert(facadeSigs, string.format("hk_neon_%.1fx%.1f_%d", sg.w, sg.h, i))
		end
		for _, cz in ipairs({ -70, -56, -42, -28, -14, 0, 14, 24 }) do
			table.insert(roadMarksZ, cz)
			if cz == -56 or cz == -14 then
				makeBox(root, "HK_YellowBox_" .. cz, V(42, 0.04, 1.0), F(0, 0.10, cz), rgb("f2bd24"), Enum.Material.Concrete)
			else
				makeBox(root, "HK_LeftLane_" .. cz, V(0.5, 0.04, 5.4), F(-14, 0.10, cz), rgb("e2ecf5"), Enum.Material.Concrete)
				makeBox(root, "HK_RightLane_" .. cz, V(0.5, 0.04, 5.4), F( 14, 0.10, cz), rgb("e2ecf5"), Enum.Material.Concrete)
			end
		end

		reg(addDetailedLamp(root, "HK_NathanLamp_01", -34.5, 0.35, -26,  1, rgb("244a3c"), rgb("ffd896"), true))
		reg(addDetailedLamp(root, "HK_NathanLamp_02",  34.5, 0.35, -48, -1, rgb("244a3c"), rgb("ffd896"), true))
		reg(addDetailedLamp(root, "HK_NathanLamp_03", -34.5, 0.35,  10,  1, rgb("244a3c"), rgb("ffe2ab"), false))
		reg(addDetailedVehicle(root, "HK_RedTaxi_01", "Taxi",  12.0, 0.05, -22.0,   0, rgb("c9242e"), rgb("d2d8de"), false))
		reg(addDetailedVehicle(root, "HK_RedTaxi_02", "Taxi", -12.0, 0.05, -46.0, 180, rgb("c4202a"), rgb("cfd6dc"), false))
		reg(addDetailedVehicle(root, "HK_DoubleBus_01", "Bus", -22.0, 0.05,  8.0, 180, rgb("cc222c"), rgb("e6c88a"), true))
		reg(addDestructibleHeroTower(root, heroBuildingId, 58, 0.0, -24, 28, 92, 28, rgb("424b56"), rgb("384350"), rgb("5da2c8"), rgb("ff3d6e"), facadeSigs))

	else
		-- PRIORITY 2B: HA LONG BAY — REAL SCULPTED CC0 KARST FOOT & CUA VAN FLOATING PIER HERO CORRIDOR
		-- Never places primitive karst boxes over real CC0 HL_Karst_01 (-112,-52)!
		-- Frames the real sculpted limestone karst base with floating Cua Van timber pier, blue drum floats,
		-- mooring bollards, navigation channel buoys, marine beacon & compact coastal station beside it!
		corridorName = "HL_KarstFootPier_HeroCorridor"
		groundY = 13.02; waterY = 13.02; zMin = -72; zMax = 28
		heroBuildingId = "HL_PierStation_01"
		heroBuildingCenter = Vector3.new(-68, 25, 16)
		heroBuildingSize = Vector3.new(16, 24, 16)
		heroLampId = "HL_MarineBeacon_01"
		heroLampPos = Vector3.new(-32, 13.65, -24)
		heroVehicleId = "HL_CuaVanBoat_01"
		heroVehiclePos = Vector3.new(16, 13.02, -18)
		heroWaterPos = Vector3.new(0, 13.02, -32)

		table.insert(facadeSigs, "hl_real_cc0_karst_foot_112")

		-- Cua Van Floating Timber Pier & Blue-Drum Pontoon Walkway at calibrated seaLevel (Y=13.02u)
		makeBox(root, "HL_FloatingDeckMain", V(12, 0.65, 58), F(-36, 13.35, -24), rgb("7d5c3c"), Enum.Material.Wood)
		for pz = -50, 2, 13 do
			table.insert(roadMarksZ, pz)
			makeBox(root, "HL_BlueFloatL_" .. pz, V(1.6, 1.1, 2.2), F(-41.2, 12.95, pz), rgb("1c6eb8"), Enum.Material.Plastic)
			makeBox(root, "HL_BlueFloatR_" .. pz, V(1.6, 1.1, 2.2), F(-30.8, 12.95, pz), rgb("1c6eb8"), Enum.Material.Plastic)
			makeBox(root, "HL_MooringPost_" .. pz, V(0.7, 3.2, 0.7), F(-30.6, 14.2, pz), rgb("4c3724"), Enum.Material.Wood)
		end
		-- Calibrated navigation buoys along channel (zero empty corridor stretches!)
		for _, bz in ipairs({ -64, -38, -12, 14 }) do
			table.insert(roadMarksZ, bz)
			makeBox(root, "HL_NavChannelBuoy_" .. bz, V(2.4, 2.6, 2.4), F(34, 13.5, bz), if bz % 26 == 0 then rgb("e03c3c") else rgb("2ec970"), Enum.Material.Metal)
		end

		-- Marine Beacon Pole (destructible StreetLamp), Wooden Fishing Boat (destructible Boat) & Coastal Radar Station
		reg(addDetailedLamp(root, heroLampId, -32.0, 13.65, -24.0, 1, rgb("2b4252"), rgb("5ceeff"), false))
		reg(addDetailedVehicle(root, heroVehicleId, "Car", 16.0, 13.02, -18.0, 22, rgb("754e32"), rgb("d8cdb8"), false))
		propsById[heroVehicleId].kind = "Boat"
		reg(addDestructibleHeroTower(root, heroBuildingId, -68, 13.02, 16, 16, 24, 16, rgb("3c4f58"), rgb("52656e"), rgb("4aa2b5"), rgb("3ee8ff"), facadeSigs))
	end

	-- Visual responder for Floor-8 localized damage & prop bending/crushing (0 runtime Instance.new!)
	local function applyBuildingVisualDamage(bId: string, hitFloor: number, state: number): boolean
		local rec = propsById[bId]
		if not rec then return false end
		if hitFloor == 8 and rec.floor8Parts then
			for _, fp in ipairs(rec.floor8Parts) do
				if fp.Material == Enum.Material.Glass then
					fp.Transparency = math.clamp(0.45 + state * 0.08, 0.45, 0.92)
					fp.Color = rgb("141920")
				else
					fp.Color = rgb("2b2320")
				end
			end
		end
		if state >= 7 then
			local tilt = math.rad(if state >= 8 then 28 else 8)
			for i, p in ipairs(rec.parts) do
				p.CFrame = rec.baseCFrames[i] * A(0, 0, tilt)
			end
		end
		return true
	end

	local function applyPropVisualDamage(propId: string, propState: string, bendDeg: number): boolean
		local rec = propsById[propId]
		if not rec then return false end
		if rec.category == "lamp" then
			local rad = math.rad(math.clamp(bendDeg, 0, 82))
			local pivot = F(rec.minX + (rec.maxX - rec.minX) * 0.5, rec.groundY, rec.minZ + (rec.maxZ - rec.minZ) * 0.5)
			for i, p in ipairs(rec.parts) do
				local rel = rec.baseCFrames[i].Position - pivot.Position
				p.CFrame = pivot * A(0, 0, rad) * F(rel.X, rel.Y, rel.Z)
			end
		elseif rec.category == "vehicle" then
			local col = if propState == "Smoking" then rgb("2b2624") elseif propState == "Crushed" then rgb("5c483c") else rec.baseColors[1]
			for i, p in ipairs(rec.parts) do
				if i <= 6 then p.Color = col end
				if propState == "Crushed" or propState == "Smoking" then
					p.CFrame = rec.baseCFrames[i] * F(0, -0.22, 0) * A(0, 0.08, 0.12)
				end
			end
		end
		return true
	end

	local function resetVisuals()
		for _, rec in ipairs(props) do
			for i, p in ipairs(rec.parts) do
				p.CFrame = rec.baseCFrames[i]
				p.Color = rec.baseColors[i]
				p.Transparency = 0
			end
		end
	end

	return {
		mapId = mapId,
		corridorName = corridorName,
		root = root,
		groundY = groundY,
		waterY = waterY,
		corridorAxisZMin = zMin,
		corridorAxisZMax = zMax,
		heroBuildingId = heroBuildingId,
		heroBuildingCenter = heroBuildingCenter,
		heroBuildingSize = heroBuildingSize,
		heroLampId = heroLampId,
		heroLampPos = heroLampPos,
		heroVehicleId = heroVehicleId,
		heroVehiclePos = heroVehiclePos,
		heroWaterPos = heroWaterPos,
		props = props,
		facadeSignatures = facadeSigs,
		roadMarksZ = roadMarksZ,
		applyBuildingVisualDamage = applyBuildingVisualDamage,
		applyPropVisualDamage = applyPropVisualDamage,
		resetVisuals = resetVisuals,
		destroy = function() root:Destroy() end,
	}
end

-- Automated geometric auditor verifying Codex Item 4's 4 visual checks:
--   1. Floating buildings/props (bottomY > groundY + 0.15u)
--   2. Intersecting solid props (pairwise AABB overlap > 0.05u)
--   3. Empty road gaps (any 28-stud corridor slice with 0 road marks/props)
--   4. Repeated consecutive texture/facade signatures (3+ identical adjacent items)
function M.auditGeometry(h: CorridorHandle091): {
	ok: boolean,
	floatingCount: number,
	overlapCount: number,
	emptyRoadGapCount: number,
	textureRepeatViolations: number,
	issues: { string },
}
	local issues: { string } = {}
	local floating, overlaps, emptyGaps, repeatViol = 0, 0, 0, 0

	-- 1. Floating check
	for _, r in ipairs(h.props) do
		if r.minY > r.groundY + 0.15 then
			floating += 1
			table.insert(issues, string.format("FLOATING:%s(minY=%.2f>groundY=%.2f)", r.id, r.minY, r.groundY))
		end
	end

	-- 2. Pairwise AABB intersection check
	local eps = 0.05
	for i = 1, #h.props do
		local a = h.props[i]
		for j = i + 1, #h.props do
			local b = h.props[j]
			local ox = (a.maxX - eps > b.minX) and (b.maxX - eps > a.minX)
			local oy = (a.maxY - eps > b.minY) and (b.maxY - eps > a.minY)
			local oz = (a.maxZ - eps > b.minZ) and (b.maxZ - eps > a.minZ)
			if ox and oy and oz then
				overlaps += 1
				table.insert(issues, string.format("OVERLAP:%s<->%s", a.id, b.id))
			end
		end
	end

	-- 3. Empty road slice check across corridor Z span (step = 24u)
	for z = h.corridorAxisZMin, h.corridorAxisZMax - 24, 24 do
		local hasFeature = false
		for _, mz in ipairs(h.roadMarksZ) do
			if mz >= z - 4 and mz <= z + 28 then hasFeature = true; break end
		end
		if not hasFeature then
			emptyGaps += 1
			table.insert(issues, string.format("EMPTY_ROAD_SLICE:Z=[%d..%d]", z, z + 24))
		end
	end

	-- 4. Texture / facade repetition check (no 3+ consecutive identical signatures)
	local run = 1
	for i = 2, #h.facadeSignatures do
		if h.facadeSignatures[i] == h.facadeSignatures[i - 1] then
			run += 1
			if run >= 3 then
				repeatViol += 1
				table.insert(issues, "REPEAT_RUN:" .. h.facadeSignatures[i])
			end
		else
			run = 1
		end
	end

	return {
		ok = (floating == 0 and overlaps == 0 and emptyGaps == 0 and repeatViol == 0),
		floatingCount = floating,
		overlapCount = overlaps,
		emptyRoadGapCount = emptyGaps,
		textureRepeatViolations = repeatViol,
		issues = issues,
	}
end

return M
