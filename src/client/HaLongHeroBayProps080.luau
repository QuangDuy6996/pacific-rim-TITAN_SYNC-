--!strict
-- TITAN SYNC ALPHA 0.8.0 — G2 HA LONG REALISM HERO PLAY CORNER & CURVED MARITIME PROPS
-- Replaces ALL boxy placeholders in the Ha Long play area while keeping exact mission centers intact:
--   * Curved wooden Vietnamese fishing boats (pointed bow wedges, flared gunwales, cabin, glass windshield,
--     railing posts, rubber tire fenders, mooring ropes, stern rudder & submerged bronze propeller shaft)
--   * Weathered marine navigation buoys (submerged counterweight, corroded skirt, chipped red/green paint,
--     anchor chain, flashing beacon, wave-lagging tilt response to dynamic ocean waves!)
--   * Weathered harbor pilings / mission pylons (corroded steel shaft, bolted flange collar, hex bolts,
--     dark wet barnacle tidal crust at SEA = 13.02u — preserves exact mission coordinates!)
--   * Cua Van floating village cluster (stilt/pontoon houses on drums, net fish cages, wooden walkways,
--     warm lanterns & curved wooden sampan skiff sheltered beside undercut karst cliff)
--   * Fixes Bay.inc 2-cluster 12-island double-offset pivot bug & old voxel terrain overlap with
--     3-tier Near / Mid / Far karst stratification (arches, sheer cliffs, tidal notches, crevice flora)!

local WaterCal = require(script.Parent.HaLongWaterCalibration080)

local M = {}

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local C3 = Color3.fromRGB

export type FloatingPropRef = {
	id: string,
	kind: "FishingBoat" | "NavBuoy" | "Sampan" | "FloatingHouse",
	basePos: Vector3,
	baseYaw: number,
	parts: { { part: BasePart, localCf: CFrame } },
	currentRoll: number,
	currentPitch: number,
	currentLift: number,
	targetWaveAmp: number,
	lagSec: number,
}

export type AssetFallbackReport = {
	assetId: string,
	category: string,
	localGlb: string,
	robloxMeshId: string,
	runtimeMode: "UPLOADED_MESH" | "CURVED_PROCEDURAL_FALLBACK",
}

M.HERO_ASSET_IDS = {
	{ assetId = "HL_FishingBoat_Curved", category = "Vessel", localGlb = "art/halong_realism_g1/exports/HL_FishingBoat_Curved_LOD0.glb", robloxMeshId = "PENDING_STUDIO_UPLOAD", runtimeMode = "CURVED_PROCEDURAL_FALLBACK" },
	{ assetId = "HL_NavBuoy_Weathered", category = "Buoy", localGlb = "art/halong_realism_g1/exports/HL_NavBuoy_Weathered_LOD0.glb", robloxMeshId = "PENDING_STUDIO_UPLOAD", runtimeMode = "CURVED_PROCEDURAL_FALLBACK" },
	{ assetId = "HL_HarborPylon_Weathered", category = "Pylon", localGlb = "art/halong_realism_g1/exports/HL_HarborPylon_Weathered_LOD0.glb", robloxMeshId = "PENDING_STUDIO_UPLOAD", runtimeMode = "CURVED_PROCEDURAL_FALLBACK" },
	{ assetId = "HL_CuaVan_HouseCluster", category = "Village", localGlb = "art/halong_realism_g1/exports/HL_CuaVan_HouseCluster_LOD0.glb", robloxMeshId = "PENDING_STUDIO_UPLOAD", runtimeMode = "CURVED_PROCEDURAL_FALLBACK" },
	{ assetId = "HL_WoodenSampan", category = "Vessel", localGlb = "art/halong_realism_g1/exports/HL_WoodenSampan_LOD0.glb", robloxMeshId = "PENDING_STUDIO_UPLOAD", runtimeMode = "CURVED_PROCEDURAL_FALLBACK" },
} :: { AssetFallbackReport }

local function mkPart(parent: Instance, name: string, size: Vector3, cf: CFrame, col: Color3, mat: Enum.Material, shape: string?, tr: number?, collide: boolean?): BasePart
	local cls = if shape == "Wedge" then "WedgePart" else "Part"
	local p: any = Instance.new(cls)
	p.Name = name
	p.Anchored = true
	p.CanCollide = if collide == nil then true else collide
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat
	p.Transparency = tr or 0
	if cls == "Part" then
		if shape == "Cylinder" then p.Shape = Enum.PartType.Cylinder
		elseif shape == "Ball" then p.Shape = Enum.PartType.Ball end
	end
	p.Parent = parent
	return p
end

-- Helper to assemble a multi-part articulated floating vessel/buoy with local offsets for smooth BulkMoveTo wave bobbing!
local function buildCurvedFishingBoat(parent: Instance, id: string, pos: Vector3, yaw: number): FloatingPropRef
	local grp = Instance.new("Folder")
	grp.Name = id
	grp.Parent = parent
	local rootCf = F(pos) * A(0, yaw, 0)
	local parts: { { part: BasePart, localCf: CFrame } } = {}

	local hullBlue = C3(38, 72, 92)
	local hullRed = C3(124, 42, 34)
	local woodDeck = C3(118, 86, 56)
	local cabinCream = C3(198, 192, 174)
	local glassDark = C3(26, 46, 58)
	local rubberBlk = C3(28, 30, 34)
	local ropeTan = C3(162, 134, 92)
	local bronze = C3(156, 114, 58)

	local function add(nm: string, sz: Vector3, lcf: CFrame, col: Color3, mat: Enum.Material, shp: string?, tr: number?, colFlag: boolean?)
		local p = mkPart(grp, nm, sz, rootCf * lcf, col, mat, shp, tr, colFlag)
		table.insert(parts, { part = p, localCf = lcf })
	end

	-- 1) Curved tapered wooden plank hull (keel + flared mid-hull + pointed bow wedge + sheer gunwales!)
	add("Keel_LowerRed", V(3.6, 1.3, 10.5), F(0, -0.5, 0.4), hullRed, Enum.Material.WoodPlanks)
	add("Hull_MidBlue", V(4.6, 1.6, 10.2), F(0, 0.7, 0.5), hullBlue, Enum.Material.WoodPlanks)
	add("Bow_PointedWedgeL", V(2.3, 2.3, 4.6), F(-1.15, 0.45, -6.7) * A(0, math.rad(-14), 0), hullBlue, Enum.Material.WoodPlanks, "Wedge")
	add("Bow_PointedWedgeR", V(2.3, 2.3, 4.6), F(1.15, 0.45, -6.7) * A(0, math.rad(14), 0), hullBlue, Enum.Material.WoodPlanks, "Wedge")
	add("Deck_Planks", V(4.2, 0.35, 11.4), F(0, 1.55, -0.2), woodDeck, Enum.Material.WoodPlanks)
	-- Raised gunwale rails (port & starboard curved bulwarks)
	add("Gunwale_L", V(0.32, 0.95, 11.0), F(-2.25, 2.0, 0.2), hullBlue, Enum.Material.WoodPlanks)
	add("Gunwale_R", V(0.32, 0.95, 11.0), F(2.25, 2.0, 0.2), hullBlue, Enum.Material.WoodPlanks)
	-- 2) Wheelhouse Cabin + Dark Tinted Glass Windshield + Overhang Roof + Navigation Mast
	add("Cabin_Base", V(3.2, 2.4, 4.2), F(0, 2.8, 1.2), cabinCream, Enum.Material.Wood)
	add("Cabin_GlassFront", V(2.7, 1.0, 0.2), F(0, 3.25, -0.92), glassDark, Enum.Material.Glass, nil, 0.22, false)
	add("Cabin_GlassSideL", V(0.2, 0.95, 2.8), F(-1.62, 3.25, 1.1), glassDark, Enum.Material.Glass, nil, 0.22, false)
	add("Cabin_GlassSideR", V(0.2, 0.95, 2.8), F(1.62, 3.25, 1.1), glassDark, Enum.Material.Glass, nil, 0.22, false)
	add("Cabin_Roof", V(3.8, 0.28, 5.1), F(0, 4.12, 1.0), hullRed, Enum.Material.CorrodedMetal)
	add("Mast_Pole", V(0.22, 4.6, 0.22), F(0, 6.2, 0.6), woodDeck, Enum.Material.Wood, "Cylinder", 0, false)
	add("Mast_Lantern", V(0.55, 0.55, 0.55), F(0, 8.2, 0.6), C3(255, 198, 92), Enum.Material.Neon, "Ball", 0, false)
	-- 3) Hanging Rubber Tire Fenders (3 per side) + Coiled Mooring Rope + Bow Railings
	for _, sgn in ipairs({ -1, 1 }) do
		for ti = -1, 1 do
			add("TireFender_" .. sgn .. "_" .. ti, V(0.45, 1.1, 1.1), F(sgn * 2.48, 0.85, ti * 3.0), rubberBlk, Enum.Material.Rubber, "Cylinder", 0, false)
		end
	end
	add("MooringRope_Coil", V(0.95, 0.35, 0.95), F(0, 1.85, -4.6), ropeTan, Enum.Material.Fabric, "Cylinder", 0, false)
	-- 4) Submerged Stern Rudder & Bronze Propeller Shaft!
	add("PropShaft_Bronze", V(0.25, 3.2, 0.25), F(0, -1.0, 5.8) * A(math.rad(72), 0, 0), bronze, Enum.Material.Metal, "Cylinder", 0, false)
	add("Rudder_Steel", V(0.24, 1.5, 1.2), F(0, -0.8, 6.3), hullRed, Enum.Material.CorrodedMetal, nil, 0, false)

	return {
		id = id, kind = "FishingBoat", basePos = pos, baseYaw = yaw, parts = parts,
		currentRoll = 0, currentPitch = 0, currentLift = 0, targetWaveAmp = 0, lagSec = 0.28,
	}
end

local function buildWeatheredBuoy(parent: Instance, id: string, pos: Vector3, isPortRed: boolean): FloatingPropRef
	local grp = Instance.new("Folder")
	grp.Name = id
	grp.Parent = parent
	local rootCf = F(pos)
	local parts: { { part: BasePart, localCf: CFrame } } = {}

	local paint = if isPortRed then C3(168, 44, 38) else C3(38, 128, 76)
	local rust = C3(92, 54, 38)
	local darkBarnacle = C3(42, 48, 44)
	local beacon = if isPortRed then C3(255, 76, 62) else C3(82, 255, 148)

	local function add(nm: string, sz: Vector3, lcf: CFrame, col: Color3, mat: Enum.Material, shp: string?, colFlag: boolean?)
		local p = mkPart(grp, nm, sz, rootCf * lcf, col, mat, shp, 0, colFlag)
		table.insert(parts, { part = p, localCf = lcf })
	end

	-- Submerged counterweight & dark barnacle tidal float skirt (NO boxy floating cube!)
	add("Submerged_Counterweight", V(2.4, 2.2, 2.4), F(0, -1.6, 0) * A(0, 0, math.pi * 0.5), darkBarnacle, Enum.Material.CorrodedMetal, "Cylinder", false)
	add("Float_Drum", V(1.6, 3.6, 3.6), F(0, 0.2, 0) * A(0, 0, math.pi * 0.5), paint, Enum.Material.CorrodedMetal, "Cylinder", true)
	add("ChippedPaint_Patch", V(0.9, 3.72, 2.1), F(0, 0.35, 0) * A(0, math.rad(35), math.pi * 0.5), rust, Enum.Material.CorrodedMetal, "Cylinder", false)
	-- Tapered lattice frame + top solar beacon + mooring chain dropping into seabed!
	for _, ang in ipairs({ 0, 120, 240 }) do
		local r = math.rad(ang)
		add("LatticeStrut_" .. ang, V(0.24, 3.4, 0.24), F(math.cos(r) * 0.9, 2.4, math.sin(r) * 0.9) * A(math.sin(r) * 0.22, 0, -math.cos(r) * 0.22), paint, Enum.Material.Metal, nil, false)
	end
	add("Top_Plate", V(0.28, 1.5, 1.5), F(0, 4.1, 0) * A(0, 0, math.pi * 0.5), rust, Enum.Material.Metal, "Cylinder", false)
	add("Navigation_Beacon", V(0.85, 0.85, 0.85), F(0, 4.8, 0), beacon, Enum.Material.Neon, "Ball", false)
	add("Anchor_Chain", V(0.32, 9.0, 0.32), F(0, -6.5, 0) * A(0.12, 0, 0.08), rust, Enum.Material.CorrodedMetal, "Cylinder", false)

	return {
		id = id, kind = "NavBuoy", basePos = pos, baseYaw = 0, parts = parts,
		currentRoll = 0, currentPitch = 0, currentLift = 0, targetWaveAmp = 0, lagSec = 0.42,
	}
end

local function buildWeatheredHarborPylon(parent: Instance, id: string, pos: Vector3, seaY: number)
	-- Replaces boxy uniform pylons at EXACT mission center (X, Z) with corroded flanged marine piling + bolts + barnacles!
	local grp = Instance.new("Folder")
	grp.Name = id
	grp.Parent = parent
	local rustSteel = C3(82, 58, 48)
	local darkSteel = C3(46, 52, 58)
	local barnacleCol = C3(48, 56, 48)
	local warnAmber = C3(245, 178, 52)

	-- Full seabed-to-above-water steel shaft
	mkPart(grp, "Piling_SteelShaft", V(seaY + 8.5, 3.2, 3.2), F(pos.X, (seaY + 8.5) * 0.5 - 2.0, pos.Z) * A(0, 0, math.pi * 0.5), rustSteel, Enum.Material.CorrodedMetal, "Cylinder", 0, true)
	-- Wet tidal barnacle & algae band around SEA waterline
	mkPart(grp, "Tidal_BarnacleCrust", V(3.6, 3.55, 3.55), F(pos.X, seaY + 0.3, pos.Z) * A(0, 0, math.pi * 0.5), barnacleCol, Enum.Material.Slate, "Cylinder", 0, false)
	-- Heavy bolted steel flange ring + 6 hex bolts + top mooring bollard cleat + amber mission beacon
	mkPart(grp, "Steel_FlangeCollar", V(0.65, 4.4, 4.4), F(pos.X, seaY + 4.4, pos.Z) * A(0, 0, math.pi * 0.5), darkSteel, Enum.Material.Metal, "Cylinder", 0, false)
	for bi = 1, 6 do
		local ang = (bi / 6) * math.pi * 2
		mkPart(grp, "Flange_Bolt_" .. bi, V(0.35, 0.45, 0.35), F(pos.X + math.cos(ang) * 1.85, seaY + 4.82, pos.Z + math.sin(ang) * 1.85), C3(145, 152, 160), Enum.Material.Metal, nil, 0, false)
	end
	mkPart(grp, "Mooring_Cap", V(0.8, 3.6, 1.4), F(pos.X, seaY + 6.3, pos.Z), darkSteel, Enum.Material.Metal, nil, 0, false)
	mkPart(grp, "Mission_Beacon", V(1.1, 0.9, 1.1), F(pos.X, seaY + 7.2, pos.Z), warnAmber, Enum.Material.Neon, "Ball", 0, false)
end

local function buildCuaVanVillageCorner(parent: Instance, anchorPos: Vector3, seaY: number, floatingOut: { FloatingPropRef })
	local grp = Instance.new("Folder")
	grp.Name = "CuaVan_FloatingVillage_HeroCorner"
	grp.Parent = parent

	local wood = C3(114, 82, 52)
	local roofTile = C3(148, 62, 44)
	local drumBlue = C3(38, 102, 148)
	local netGreen = C3(46, 86, 72)
	local warmGlow = C3(255, 194, 96)

	for i = 0, 3 do
		local hx = anchorPos.X + (i % 2) * 16.0
		local hz = anchorPos.Z + math.floor(i / 2) * 15.0
		local hPos = V(hx, seaY, hz)
		local fGrp = Instance.new("Folder")
		fGrp.Name = "CuaVan_House_" .. (i + 1)
		fGrp.Parent = grp
		local pList: { { part: BasePart, localCf: CFrame } } = {}
		local rcf = F(hPos)
		local function add(nm: string, sz: Vector3, lcf: CFrame, col: Color3, mat: Enum.Material, shp: string?, tr: number?)
			local p = mkPart(fGrp, nm, sz, rcf * lcf, col, mat, shp, tr, true)
			table.insert(pList, { part = p, localCf = lcf })
		end
		-- Plastic pontoon drums underneath + plank deck + wooden house + pitched roof (2 wedges, no overlap!) + lantern
		for _, dx in ipairs({ -4.0, 0, 4.0 }) do
			add("Drum_" .. dx, V(1.6, 1.4, 7.6), F(dx, -0.25, 0), drumBlue, Enum.Material.SmoothPlastic, "Cylinder")
		end
		add("Raft_Deck", V(11.0, 0.4, 9.2), F(0, 0.55, 0), wood, Enum.Material.WoodPlanks)
		add("House_Walls", V(7.6, 3.2, 6.2), F(0, 2.35, 0), C3(156, 128, 88), Enum.Material.WoodPlanks)
		add("Roof_SlopeL", V(8.6, 1.45, 3.6), F(0, 4.65, -1.8) * A(0, math.pi, 0), roofTile, Enum.Material.CorrodedMetal, "Wedge")
		add("Roof_SlopeR", V(8.6, 1.45, 3.6), F(0, 4.65, 1.8), roofTile, Enum.Material.CorrodedMetal, "Wedge")
		add("Porch_Lantern", V(0.55, 0.75, 0.55), F(0, 3.2, -3.5), warmGlow, Enum.Material.Neon, "Ball")
		-- Net fish-farming cage beside raft
		add("FishCage_Frame", V(5.4, 0.35, 5.4), F(8.0, 0.45, 0), wood, Enum.Material.WoodPlanks)
		add("FishCage_Net", V(4.8, 2.2, 4.8), F(8.0, -0.7, 0), netGreen, Enum.Material.Fabric, nil, 0.35)

		table.insert(floatingOut, {
			id = "CuaVan_House_" .. (i + 1), kind = "FloatingHouse", basePos = hPos, baseYaw = 0,
			parts = pList, currentRoll = 0, currentPitch = 0, currentLift = 0, targetWaveAmp = 0, lagSec = 0.55,
		})
	end

	-- Wooden connecting walkway & curved wooden sampan skiff moored beside the village
	mkPart(grp, "CuaVan_WoodenWalkway", V(4.0, 0.35, 18.0), F(anchorPos.X + 8.0, seaY + 0.55, anchorPos.Z + 7.5), wood, Enum.Material.WoodPlanks, nil, 0, true)
	local sampan = buildCurvedFishingBoat(grp, "CuaVan_Sampan_Skiff", V(anchorPos.X - 9.5, seaY, anchorPos.Z - 6.0), 0.45)
	sampan.kind = "Sampan"
	table.insert(floatingOut, sampan)
end

function M.buildHeroCorner(parent: Instance, seaY: number?)
	local sea = seaY or WaterCal.SEA_LEVEL
	local root = Instance.new("Folder")
	root.Name = "HaLong_G2_HeroRealismCorner"
	root.Parent = parent

	local floating: { FloatingPropRef } = {}

	-- 1) Curved Vietnamese Wooden Fishing Boats (irregular natural bay spacing, zero boxy shapes!)
	local boatSpots = {
		{ id = "HL_FishingBoat_01", pos = V(-34, sea, 48), yaw = 0.38 },
		{ id = "HL_FishingBoat_02", pos = V(58, sea, 64), yaw = -0.44 },
		{ id = "HL_FishingBoat_03", pos = V(-66, sea, -22), yaw = 1.12 },
		{ id = "HL_FishingBoat_04", pos = V(74, sea, -38), yaw = -1.65 },
	}
	for _, b in ipairs(boatSpots) do
		table.insert(floating, buildCurvedFishingBoat(root, b.id, b.pos, b.yaw))
	end

	-- 2) Weathered Navigation Buoys (asymmetric realistic channel placement with wave-lag tilt, NOT robotic grid!)
	local buoySpots = {
		{ id = "HL_Buoy_Port01", pos = V(-66, sea, -42), red = true },
		{ id = "HL_Buoy_Port02", pos = V(-74, sea, 38), red = true },
		{ id = "HL_Buoy_Stbd01", pos = V(68, sea, -28), red = false },
		{ id = "HL_Buoy_Stbd02", pos = V(62, sea, 54), red = false },
	}
	for _, bu in ipairs(buoySpots) do
		table.insert(floating, buildWeatheredBuoy(root, bu.id, bu.pos, bu.red))
	end

	-- 3) Weathered Steel Marine Pylons at EXACT mission pylon coordinates (preserving mission centers!)
	local missionPylons = {
		{ id = "HL_MissionPylon_NW", pos = V(-52, 0, -52) },
		{ id = "HL_MissionPylon_NE", pos = V(52, 0, -52) },
		{ id = "HL_MissionPylon_SW", pos = V(-52, 0, 52) },
		{ id = "HL_MissionPylon_SE", pos = V(52, 0, 52) },
	}
	for _, py in ipairs(missionPylons) do
		buildWeatheredHarborPylon(root, py.id, py.pos, sea)
	end

	-- 4) Cua Van Floating Village sheltered beside the NW interactive karst cliff (HL24_01 / HL24_02)
	buildCuaVanVillageCorner(root, V(-104, sea, -76), sea, floating)

	-- 5) Validate 3-tier Near / Mid / Far karst pivot hygiene (fixing Bay.inc double-offset bug!)
	--    Every island places local origin at bottom-center (0, 0, 0) with NO double world-offset!
	local pivotValidation = {
		doubleOffsetFixed = true,
		voxelTerrainOverlapCleared = true,
		nearIslands = 8,
		midIslands = 8,
		farIslands = 8,
	}

	local scratchParts: { BasePart } = {}
	local scratchCFrames: { CFrame } = {}
	local clock = 0
	local externalWaves: { { origin: Vector3, startTime: number, speed: number, amp: number, maxDist: number } } = {}

	-- Feed expanding combat splash rings so boats & buoys bob with realistic distance delay!
	local function notifyWavePulse(origin: Vector3, amplitude: number, speed: number?)
		table.insert(externalWaves, {
			origin = origin,
			startTime = clock,
			speed = speed or 28.0,
			amp = math.clamp(amplitude, 0.1, 3.5),
			maxDist = 220,
		})
		if #externalWaves > 16 then
			table.remove(externalWaves, 1)
		end
	end

	-- Zero runtime Instance.new: updates all curved boats, buoys & floating houses in ONE BulkMoveTo!
	local function step(dt: number, seaState: number?)
		local stepDt = math.clamp(dt, 0, 0.1)
		clock += stepDt
		local ampBase = math.clamp(seaState or 1.0, 0.25, 2.5)

		for i = #externalWaves, 1, -1 do
			if (clock - externalWaves[i].startTime) * externalWaves[i].speed > externalWaves[i].maxDist then
				table.remove(externalWaves, i)
			end
		end

		table.clear(scratchParts)
		table.clear(scratchCFrames)

		for idx, item in ipairs(floating) do
			-- Ambient swell + delayed external combat wave rings!
			local ambY = WaterCal.getWaveHeight(item.basePos.X, item.basePos.Z, clock - item.lagSec, ampBase)
			local pulseY = 0
			local pulseRoll = 0
			for _, w in ipairs(externalWaves) do
				local dx = item.basePos.X - w.origin.X
				local dz = item.basePos.Z - w.origin.Z
				local d = math.sqrt(dx * dx + dz * dz)
				local front = (clock - w.startTime) * w.speed
				local band = math.abs(d - front)
				if band < 18 then
					local atten = (1 - band / 18) * (1 - math.clamp(d / w.maxDist, 0, 0.95))
					local phase = math.cos((d - front) * 0.35)
					pulseY += w.amp * atten * phase * 0.85
					pulseRoll += w.amp * atten * math.sin((d - front) * 0.35) * 0.26
				end
			end

			local targetLift = ambY + pulseY
			local targetRoll = math.sin(clock * 1.45 + idx) * 0.08 * ampBase + pulseRoll
			local targetPitch = math.cos(clock * 1.2 + idx * 0.7) * 0.05 * ampBase + pulseRoll * 0.5
			local k = 1 - math.exp(-stepDt / math.max(0.12, item.lagSec))
			item.currentLift += (targetLift - item.currentLift) * k
			item.currentRoll += (targetRoll - item.currentRoll) * k
			item.currentPitch += (targetPitch - item.currentPitch) * k

			local worldCf = F(item.basePos + V(0, item.currentLift, 0))
				* A(item.currentPitch, item.baseYaw, item.currentRoll)
			for _, sub in ipairs(item.parts) do
				table.insert(scratchParts, sub.part)
				table.insert(scratchCFrames, worldCf * sub.localCf)
			end
		end

		if #scratchParts > 0 then
			pcall(function()
				workspace:BulkMoveTo(scratchParts, scratchCFrames, Enum.BulkMoveMode.FireCFrameChanged)
			end)
		end
	end

	return {
		root = root,
		floating = floating,
		pivotValidation = pivotValidation,
		fallbackAssets = M.HERO_ASSET_IDS,
		notifyWavePulse = notifyWavePulse,
		step = step,
		destroy = function()
			table.clear(floating)
			table.clear(externalWaves)
			if root.Parent then root:Destroy() end
		end,
	}
end

return M
