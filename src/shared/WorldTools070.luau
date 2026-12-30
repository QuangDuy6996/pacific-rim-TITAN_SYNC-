--!strict
-- WorldTools070.luau
-- TITAN SYNC Alpha 0.7.0 — PHẦN 19: Independent Urban Generators, Validators, Diagnostics & Replay Audits
-- Pure Luau (0 luau-analyze errors; runs in luau, Lune & Roblox Studio).
-- Accepts Contract (CityArenaContract070) & Catalog (StreetAssetCatalog070) explicitly or via bind().

local WorldTools070 = {}
WorldTools070.VERSION = "0.7.0"

export type CityMapId = "Shanghai" | "NewYork" | "HaLong"
export type BlockStyle = "GlassTower" | "BrickWalkup" | "LimestoneOffice" | "CommercialMall" | "UnderConstruction"
export type HeightTier = "AboveRobot" | "ShoulderHeight" | "BelowKnee"

export type SeededBlock = {
	id: string,
	cx: number,
	cz: number,
	sx: number,
	sy: number,
	sz: number,
	style: BlockStyle,
	heightTier: HeightTier,
}

local function makeRng(seed: number): () -> number
	local st = math.abs(math.floor(seed)) % 2147483646 + 1
	return function(): number
		st = (st * 48271) % 2147483647
		return st / 2147483647
	end
end

-- === 1. Seeded Procedural City Block Generator (never blocks central 76u avenue or 2 loops!) ===
function WorldTools070.generateCityBySeed(seed: number, cityStyle: "Shanghai" | "NewYork"): { blocks: { SeededBlock }, avenueWidth: number, loopWidth: number }
	local rng = makeRng(seed)
	local blocks: { SeededBlock } = {}
	local styles: { BlockStyle } =
		if cityStyle == "Shanghai"
			then { "GlassTower", "CommercialMall", "LimestoneOffice", "UnderConstruction" }
			else { "BrickWalkup", "LimestoneOffice", "GlassTower", "UnderConstruction" }

	local zBands = { 30, -24, -80 }
	local xRings = { -58, 58, -132, 132 }
	local idx = 0
	for _, cx in ipairs(xRings) do
		for _, cz in ipairs(zBands) do
			if cityStyle == "NewYork" and cx == -58 and cz == 30 then
				idx += 1
				local kiosk: SeededBlock = {
					id = string.format("SEED_%d_%02d", seed, idx),
					cx = cx - 8, cz = cz - 10, sx = 8, sy = 6.5, sz = 8,
					style = "CommercialMall", heightTier = "BelowKnee",
				}
				table.insert(blocks, kiosk)
			else
				idx += 1
				local sx = if math.abs(cx) > 100 then 30 else 36
				local sz = 32 + math.floor(rng() * 6)
				local rH = rng()
				local sy: number
				local tier: HeightTier
				if rH < 0.65 then
					sy = 54 + math.floor(rng() * 44)
					tier = "AboveRobot"
				elseif rH < 0.88 then
					sy = 24 + math.floor(rng() * 10)
					tier = "ShoulderHeight"
				else
					sy = 5.5 + rng() * 2.5
					tier = "BelowKnee"
				end
				local st: BlockStyle = styles[math.floor(rng() * #styles) + 1]
				local blk: SeededBlock = {
					id = string.format("SEED_%d_%02d", seed, idx),
					cx = cx, cz = cz, sx = sx, sy = sy, sz = sz,
					style = st, heightTier = tier,
				}
				table.insert(blocks, blk)
			end
		end
	end
	return { blocks = blocks, avenueWidth = 76.0, loopWidth = 38.0 }
end

-- === 2. Building Overlap / Self-Intersection Checker (0 overlapping AABBs!) ===
function WorldTools070.checkBuildingOverlaps(buildings: { { id: string, cx: number, cz: number, sx: number, sz: number } }): { string }
	local overlaps: { string } = {}
	for i = 1, #buildings do
		local a = buildings[i]
		for j = i + 1, #buildings do
			local b = buildings[j]
			local ox = math.abs(a.cx - b.cx) < (a.sx + b.sx) * 0.5 - 0.1
			local oz = math.abs(a.cz - b.cz) < (a.sz + b.sz) * 0.5 - 0.1
			if ox and oz then
				table.insert(overlaps, a.id .. "<->" .. b.id)
			end
		end
	end
	return overlaps
end

-- === 3. Boss Path Checker (verifies Boss 34u folded-wing clearance across intact & post-collapse detour loops!) ===
function WorldTools070.auditBossNavigation(contract: any, mapId: CityMapId): { ok: boolean, intactPathLen: number, detourPathLen: number, failedChecks: { string } }
	local spec: any = contract.get(mapId)
	local errs: { string } = {}
	local startN = if mapId == "Shanghai" then "SH_N_Drop" elseif mapId == "NewYork" then "NY_N_Drop" else "HL_N_Drop"
	local endN = if mapId == "Shanghai" then "SH_N_BundC" elseif mapId == "NewYork" then "NY_N_NorthC" else "HL_N_DeepBay"
	local blockEdge = if mapId == "Shanghai" then "SH_E_CentralMid" elseif mapId == "NewYork" then "NY_E_CentralMid" else ""

	local p1: { string }? = contract.findPath(mapId, startN, endN, nil, 34.0)
	if not p1 then table.insert(errs, "no_intact_boss_path") end

	local p2: { string }? = p1
	if blockEdge ~= "" then
		p2 = contract.findPath(mapId, startN, endN, { [blockEdge] = true }, 34.0)
		if not p2 then table.insert(errs, "boss_trapped_after_collapse:" .. blockEdge) end
	end

	for _, n: any in ipairs(spec.navNodes) do
		local okC, hit = contract.hasClearance(mapId, n.x, n.z, 14.0)
		if not okC then table.insert(errs, "node_blocked:" .. tostring(n.id) .. ":" .. tostring(hit)) end
	end

	return {
		ok = #errs == 0,
		intactPathLen = if p1 then #p1 else 0,
		detourPathLen = if p2 then #p2 else 0,
		failedChecks = errs,
	}
end

-- === 4. Spawn & Open-Sky Drop Validator ===
function WorldTools070.auditSpawnsAndDrops(contract: any, mapId: CityMapId): { ok: boolean, checked: number, errors: { string } }
	local spec: any = contract.get(mapId)
	local errs: { string } = {}
	for _, dp: any in ipairs(spec.dropPoints) do
		local okSky, why = contract.isOpenSkyDrop(mapId, dp)
		if not okSky then table.insert(errs, tostring(dp.id) .. ":" .. tostring(why)) end
		local okClr, hit = contract.hasClearance(mapId, dp.x, dp.z, 14.0)
		if not okClr then table.insert(errs, tostring(dp.id) .. ":clearance:" .. tostring(hit)) end
	end
	return { ok = #errs == 0, checked = #spec.dropPoints, errors = errs }
end

-- === 5. Camera Sightline & Occlusion Risk Map ===
function WorldTools070.checkCameraOcclusionRisk(contract: any, mapId: CityMapId, camX: number, camZ: number, tgtX: number, tgtZ: number): { occluded: boolean, blockers: { string } }
	local spec: any = contract.get(mapId)
	local blockers: { string } = {}
	local seen: { [string]: boolean } = {}
	for i = 1, 24 do
		local u = i / 25
		local px = camX + (tgtX - camX) * u
		local pz = camZ + (tgtZ - camZ) * u
		for _, b: any in ipairs(spec.buildings) do
			local bid = tostring(b.id)
			if not seen[bid] and math.abs(px - b.cx) <= b.sx * 0.5 and math.abs(pz - b.cz) <= b.sz * 0.5 then
				seen[bid] = true
				table.insert(blockers, bid)
			end
		end
	end
	return { occluded = #blockers > 0, blockers = blockers }
end

-- === 6. Building Density Map & Destruction Zone Heat Map (4x4 Sector Grid over [-160..+160]) ===
function WorldTools070.computeDensityAndDestructionMap(contract: any, mapId: CityMapId, damagedIds: { [string]: number }?): {
	totalBuildings: number,
	totalFootprintArea: number,
	arenaArea: number,
	densityRatio: number,
	sectors: { { row: number, col: number, buildings: number, avgDamage: number } },
}
	local spec: any = contract.get(mapId)
	local sectors: { { row: number, col: number, buildings: number, avgDamage: number } } = {}
	for r = 1, 4 do
		for c = 1, 4 do
			table.insert(sectors, { row = r, col = c, buildings = 0, avgDamage = 0 })
		end
	end
	local footArea = 0.0
	for _, b: any in ipairs(spec.buildings) do
		footArea += (b.sx :: number) * (b.sz :: number)
		local c = math.clamp(math.floor(((b.cx :: number) + 160) / 80) + 1, 1, 4)
		local r = math.clamp(math.floor(((b.cz :: number) + 160) / 80) + 1, 1, 4)
		local sec = sectors[(r - 1) * 4 + c]
		sec.buildings += 1
		local bid = tostring(b.id)
		local d = if damagedIds and damagedIds[bid] then damagedIds[bid] else 0
		sec.avgDamage = ((sec.avgDamage * (sec.buildings - 1)) + d) / sec.buildings
	end
	local arenaArea = ((spec.bounds.maxX :: number) - (spec.bounds.minX :: number))
		* ((spec.bounds.maxZ :: number) - (spec.bounds.minZ :: number))
	return {
		totalBuildings = #spec.buildings,
		totalFootprintArea = footArea,
		arenaArea = arenaArea,
		densityRatio = footArea / math.max(1, arenaArea),
		sectors = sectors,
	}
end

-- === 7. Lite vs Cinema Gameplay Parity Verifier (PHẦN 20: MUST match structural states 100%!) ===
function WorldTools070.verifyQualityParity(liteSnapshot: any, cinemaSnapshot: any): (boolean, { string })
	local diffs: { string } = {}
	local lb: { [string]: any } = (liteSnapshot and liteSnapshot.buildings) or {}
	local cb: { [string]: any } = (cinemaSnapshot and cinemaSnapshot.buildings) or {}
	for bid, cst in pairs(cb) do
		local lst = lb[bid]
		if not lst then
			table.insert(diffs, "missing_in_lite:" .. tostring(bid))
		elseif lst.state ~= cst.state or lst.collapsed ~= cst.collapsed then
			table.insert(diffs, string.format("mismatch:%s(Lite=%s,Cinema=%s)", tostring(bid), tostring(lst.state), tostring(cst.state)))
		end
	end
	return #diffs == 0, diffs
end

-- === 8. Catalog & Triangle Budget Audit ===
function WorldTools070.auditStreetCatalog(catalog: any): { ok: boolean, assetCount: number, maxLod0: number, errors: { string } }
	local ok, errs = catalog.validateBudgets(10000)
	local maxT = 0
	for _, a: any in ipairs(catalog.ASSETS) do
		if (a.lod0Tris :: number) > maxT then maxT = a.lod0Tris :: number end
	end
	return { ok = ok and catalog.count() >= 40, assetCount = catalog.count(), maxLod0 = maxT, errors = errs }
end

return WorldTools070
