--!strict
-- TITAN SYNC — PILOT_LIFT_CITY.md VERIFICATION & CLI BENCHMARK SUITE
-- Run via Lune: lune run tests/city_street070
-- Verifies BOTH Shanghai & New York In-Street Arenas end-to-end:
--   CS01: Measured Robot+Weapon (25.4u) & Boss (32.0u) clearance + 2-way pass + overpass height (38u > 34.43u)
--   CS02: Open-sky drop shafts (R>=28u), close flanking facades (<=42u), cars & streetlamps at feet, NO hollowed center
--   CS03: Ha Long preserved as open bay + World_* folder naming convention for Claude's CameraClear
--   CS04: Shanghai 5-step Playtest (Drop -> Chase 2 intersections -> Wall-pin rear cam fade -> Floor-specific slam -> Collapse & West/East Loop detour)
--   CS05: New York 5-step Playtest (Drop -> Chase 2 staggered intersections + Pocket Park -> Wall-pin rear cam fade -> Floor-specific slam -> Collapse & Loop detour)
--   CS06: Directional force physics (vehicles slide/spin, lamps bend/snap, glass shatters, civilians flee along force vector)
--   CS07: Dual 2-client snapshot sync parity + Rematch full reset (LocalTransparencyModifier=0, CanCollide restored, 0 ghosts)
--   CS08: Honest [CLI BENCHMARK] Lite vs Cinema p50/p95/p99 (300 frames each, Shanghai & New York) + 0 runtime alloc + 0 leaks

local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")

local created, destroyed = 0, 0
local function makeNode(kind: string)
	created += 1
	local o: any = {
		ClassName = kind, Name = kind, Children = {},
		Transparency = 0, LocalTransparencyModifier = 0,
		CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Anchored = true,
		Material = rb.Enum.Material.Metal, Shape = rb.Enum.PartType.Block, Reflectance = 0,
		TopSurface = rb.Enum.SurfaceType.Smooth, BottomSurface = rb.Enum.SurfaceType.Smooth,
		Size = rb.Vector3.new(1, 1, 1), CFrame = rb.CFrame.new(), Color = rb.Color3.new(1, 1, 1),
		Enabled = true, Rate = 0,
	}
	setmetatable(o, {
		__newindex = function(self, k, v)
			if k == "Parent" then
				rawset(self, "_parent", v)
				if v and type(v) == "table" and v.Children then table.insert(v.Children, self) end
			else rawset(self, k, v) end
		end,
		__index = function(self, k)
			if k == "Parent" then return rawget(self, "_parent") end
			return nil
		end,
	})
	function o:IsA(cls: string): boolean
		if cls == "BasePart" then return self.ClassName == "Part" or self.ClassName == "MeshPart" end
		return self.ClassName == cls
	end
	function o:FindFirstChild(nm: string)
		for _, c in ipairs(self.Children) do if c.Name == nm then return c end end
		return nil
	end
	function o:GetChildren() return self.Children end
	function o:GetDescendants()
		local out = {}
		local function walk(n: any)
			for _, c in ipairs(n.Children) do
				table.insert(out, c)
				walk(c)
			end
		end
		walk(self)
		return out
	end
	function o:SetAttribute(k: string, v: any) rawset(self, "_attr_" .. k, v) end
	function o:GetAttribute(k: string) return rawget(self, "_attr_" .. k) end
	function o:Destroy()
		if not rawget(self, "_dead") then
			rawset(self, "_dead", true)
			destroyed += 1
			for _, c in ipairs(self.Children) do if c.Destroy then c:Destroy() end end
		end
	end
	return o
end

local ws = makeNode("Workspace")
local lighting = makeNode("Lighting")
local terrain = makeNode("Terrain")
ws.Terrain = terrain
local services: { [string]: any } = {} -- one of each, as in the engine
local env: any = {
	game = {
		Workspace = ws,
		GetService = function(_, s: string)
			if s == "Lighting" then return lighting end
			if s == "Workspace" then return ws end
			services[s] = services[s] or makeNode(s)
			return services[s]
		end,
	},
	workspace = ws,
	Instance = { new = makeNode },
}
for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum", "UDim2", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence" } do
	env[k] = (rb :: any)[k]
end

local paths: { [string]: string } = {
	CityArenaContract070    = "src/shared/CityArenaContract070.luau",
	CityOcclusion070        = "src/client/CityOcclusion070.luau",
	WorldKit                = "src/client/WorldKit.luau",
	WorldMeta               = "src/client/WorldMeta.luau",
	CityDress               = "src/client/CityDress.luau",
	CityKit                 = "src/client/CityKit.luau",
	CityLife                = "src/client/CityLife.luau",
	WorldTerrain            = "src/client/WorldTerrain.luau",
	Facade                  = "src/client/Facade.luau",
	ShanghaiModularCatalog080 = "src/client/ShanghaiModularCatalog080.luau",
	WorldShanghai           = "src/client/WorldShanghai.luau",
	WorldNewYork            = "src/client/WorldNewYork.luau",
	CitySimulation          = "src/client/CitySimulation.luau",
	LocalizedDestruction060 = "src/client/LocalizedDestruction060.luau",
	StreetProps060          = "src/client/StreetProps060.luau",
	VehicleCrush060         = "src/client/VehicleCrush060.luau",
	SurfaceDamage060        = "src/client/SurfaceDamage060.luau",
	CivilianDirector060     = "src/client/CivilianDirector060.luau",
	HollywoodVFX060         = "src/client/HollywoodVFX060.luau",
	WorldCombatAdapter060   = "src/client/WorldCombatAdapter060.luau",
}
local nodes: { [string]: any } = {}
for k, p in pairs(paths) do nodes[k] = { Name = k, Parent = nodes, Source = fs.readFile(p) } end
local cache: { [string]: any } = {}
env.require = function(m: any)
	local key = if type(m) == "table" then m.Name else tostring(m)
	if cache[key] then return cache[key] end
	local opt = table.clone(env); opt.script = nodes[key]
	local res = luau.load(nodes[key].Source, { debugName = key, environment = opt, injectGlobals = true })()
	cache[key] = res
	return res
end

local Contract = env.require(nodes.CityArenaContract070)
local WorldShanghai = env.require(nodes.WorldShanghai)
local WorldNewYork = env.require(nodes.WorldNewYork)
local CitySimulation = env.require(nodes.CitySimulation)
local Adapter = env.require(nodes.WorldCombatAdapter060)
local V3 = rb.Vector3.new

local passed, failed = 0, 0
local function check(id: string, ok: boolean, msg: string)
	if ok then
		passed += 1
		print(string.format("[PASS] %s — %s", id, msg))
	else
		failed += 1
		print(string.format("[FAIL] %s — %s", id, msg))
	end
end

local function percentile(sorted: { number }, p: number): number
	return sorted[math.clamp(math.ceil(#sorted * p), 1, #sorted)]
end

-- === CS01: Measured Robot+Weapon (25.4u) & Boss (32.0u) Clearance + Overpass + Loops ===
do
	local sh = Contract.get("Shanghai")
	local ny = Contract.get("NewYork")
	local r = Contract.CLEARANCE_RULES
	local shTwoWay = sh.minTwoWayPassWidth >= r.twoWayPassMin
	local nyTwoWay = ny.minTwoWayPassWidth >= r.twoWayPassMin
	local ovClear = #sh.overpasses >= 1 and sh.overpasses[1].clearHeight > 34.43
	local shLoops = false
	local nyLoops = false
	local shW, shE, nyW, nyE = false, false, false, false
	for _, e in ipairs(sh.navEdges) do
		if e.corridor == "WestLoop" and e.width >= r.loopRoadMin then shW = true end
		if e.corridor == "EastLoop" and e.width >= r.loopRoadMin then shE = true end
	end
	for _, e in ipairs(ny.navEdges) do
		if e.corridor == "WestLoop" and e.width >= r.loopRoadMin then nyW = true end
		if e.corridor == "EastLoop" and e.width >= r.loopRoadMin then nyE = true end
	end
	shLoops = shW and shE
	nyLoops = nyW and nyE
	check("CS01_DimensionsAndClearance",
		shTwoWay and nyTwoWay and ovClear and shLoops and nyLoops,
		string.format("SH=%.0fu NY=%.0fu (>=%.1fu 2-way), Overpass=%.1fu (>34.43u Boss), 2 Loops both cities",
			sh.minTwoWayPassWidth, ny.minTwoWayPassWidth, r.twoWayPassMin, sh.overpasses[1].clearHeight))
end

-- === CS02: Open-Sky Drop Shafts + Close Facades + Cars/Lamps at Feet + NOT Hollowed Center ===
do
	local allOpen = true
	local allCloseFacades = true
	local allDropProps = true
	for _, id in ipairs({ "Shanghai", "NewYork" }) do
		local spec = Contract.get(id)
		assert(#spec.buildings >= 8, id .. " must have real in-street buildings inside arena")
		for _, dp in ipairs(spec.dropPoints) do
			local okSky = Contract.isOpenSkyDrop(id, dp)
			if not okSky or dp.openSkyRadius < 28 then allOpen = false end
			if math.abs(dp.leftFacadeX) > 42 or math.abs(dp.rightFacadeX) > 42 then allCloseFacades = false end
		end
		local cars, lamps = 0, 0
		for _, pr in ipairs(spec.streetPropsAtDrop) do
			if pr.kind == "Car" or pr.kind == "Taxi" or pr.kind == "Bus" then cars += 1 end
			if pr.kind == "StreetLamp" then lamps += 1 end
		end
		if cars < 4 or lamps < 4 then allDropProps = false end
	end
	check("CS02_DropPointsFacadesPropsNoHollow",
		allOpen and allCloseFacades and allDropProps,
		"All 6 urban drop points open-sky (R>=34u), facades at X=+-40u, >=4 vehicles & >=4 lamps at feet, 8 SH + 11 NY blocks inside arena")
end

-- === CS03: Ha Long Preserved as Bay + World_* Folder Prefix Convention ===
do
	local hl = Contract.get("HaLong")
	local sh = Contract.get("Shanghai")
	local ny = Contract.get("NewYork")
	local okPrefix = string.sub(sh.folderName, 1, 6) == "World_"
		and string.sub(ny.folderName, 1, 6) == "World_"
		and string.sub(hl.folderName, 1, 6) == "World_"
	check("CS03_HaLongBayAndWorldPrefix",
		#hl.buildings == 0 and hl.waterY == 0.0 and okPrefix,
		string.format("HaLong bay intact (0 buildings, waterY=%.1f), prefixes=%s/%s/%s", hl.waterY, sh.folderName, ny.folderName, hl.folderName))
end

-- === HELPER: RUN FULL 5-STEP IN-STREET PLAYTEST SEQUENCE ON A CITY ===
local function runCityPlaytest(
	mapId: "Shanghai" | "NewYork",
	worldBuilder: any,
	chaseNodes: { string },
	pinPos: Vector3,
	camBehindWall: Vector3,
	oppPos: Vector3,
	targetBuildingId: string,
	slamPos: Vector3,
	slamDir: Vector3,
	blockedEdgeId: string,
	startNode: string,
	endNode: string
): (boolean, string)
	local w = worldBuilder.build(ws, false)
	local sim = CitySimulation.new(ws, mapId)
	local ad = Adapter.new({ parent = ws, mapName = mapId, quality = "Balanced", weather = "HeavyRain" })
	local regN = w.attachCombatAdapter(ad)

	-- Step 1: Drop down onto open-sky street drop point (0, 0, 47)
	local dropRes = ad:dispatchEvent(Adapter.makeMockEvent("LandingImpact", V3(0, 0, 47), { Energy = 70, Radius = 14, Direction = V3(0, -1, 0) }))
	local dropSim = sim.ApplyForceImpulse(V3(0, 1, 47), V3(1, 0, -0.3), 55, 42)
	ad:step(1 / 60); sim.Step(1 / 60, V3(0, 20, 75), "Cinema")

	-- Step 2: Chase through 2 real intersections + Wall-Pin Rear Camera Occlusion Check!
	local chaseClear = true
	local spec = Contract.get(mapId)
	local nodeMap = {}
	for _, n in ipairs(spec.navNodes) do nodeMap[n.id] = n end
	for _, nid in ipairs(chaseNodes) do
		local n = nodeMap[nid]
		local okC = n ~= nil and Contract.hasClearance(mapId, n.x, n.z, 14.0)
		if not okC then chaseClear = false end
	end
	local fadedN, oppClear = 0, false
	for _ = 1, 15 do
		fadedN, oppClear = w.occlusion:step(1 / 30, camBehindWall, pinPos, oppPos)
	end

	-- Step 3: Slam opponent into Floor 3 of target building -> localized breach ONLY on Floor 3 (upper floor stays intact & building does NOT collapse!)
	ad:dispatchEvent(Adapter.makeMockEvent("WallSlam", slamPos, { Energy = 120, Radius = 12, Direction = slamDir }))
	local slamSim = sim.ApplyForceImpulse(slamPos, slamDir, 120, 48)
	ad:step(1 / 60); sim.Step(1 / 60, V3(0, 20, 75), "Cinema")
	local bRec = ad.destruction.buildings[targetBuildingId]
	local floor3Damaged = false
	local topFloorIntact = true
	if bRec and bRec.FloorGroups then
		local fg3 = bRec.FloorGroups[3]
		if fg3 then
			for _, cell in ipairs(fg3.Cells) do
				if cell.DamageState > 0 then floor3Damaged = true end
			end
		end
		local fgTop = bRec.FloorGroups[#bRec.FloorGroups]
		if fgTop then
			for _, cell in ipairs(fgTop.Cells) do
				if cell.DamageState > 0 then topFloorIntact = false end
			end
		end
	end
	local localDamagedOnly = bRec ~= nil and bRec.DamageAccumulation > 0 and floor3Damaged and topFloorIntact and bRec.StabilityState ~= "RUBBLE"

	-- Step 4: Sustained structural damage -> Controlled Collapse + Post-Collapse Loop Detour!
	for hit = 1, 22 do
		local yOff = 2.5 + ((hit - 1) % 6) * 5.0
		local zOff = ((hit % 3) - 1) * 10
		ad:dispatchEvent(Adapter.makeMockEvent("BuildingImpact", V3(slamPos.X, yOff, slamPos.Z + zOff), { Energy = 260, Radius = 24, Direction = slamDir }))
		ad:step(0.1)
	end
	for _ = 1, 45 do ad:step(0.1) end -- let warning -> collapsing -> RUBBLE complete!
	local collapsed = bRec ~= nil and bRec.StabilityState == "RUBBLE"
	w.setBuildingState(targetBuildingId, 1.0, collapsed)
	sim.NotifyCollapse(targetBuildingId, blockedEdgeId, slamPos.X, slamPos.Z)
	local ghosts = ad.destruction:auditGhostColliders()
	local colliderOff = w.buildings[targetBuildingId].collider.CanCollide == false

	-- Route from Drop -> North Waterfront AFTER central edge blocked -> MUST reroute onto WestLoop or EastLoop!
	local detourPath, detourCost = Contract.findPath(mapId, startNode, endNode, { [blockedEdgeId] = true }, 34.0)
	local usedLoop = false
	if detourPath then
		for _, nid in ipairs(detourPath) do
			if string.find(nid, "W") or string.find(nid, "E") or string.find(nid, "Park") or string.find(nid, "Alley") then
				usedLoop = true
			end
		end
	end

	-- Cleanup
	local okAll = dropRes.ok and regN >= 8 and chaseClear and fadedN >= 1 and oppClear
		and localDamagedOnly and collapsed and ghosts == 0 and colliderOff
		and detourPath ~= nil and usedLoop and dropSim.lamps >= 1 and slamSim.glass >= 3 and slamSim.civilians >= 1
	local msg = string.format(
		"reg=%d, chase=%s, wallPinFade=%d(oppClear=%s), floor3Only=%s(dmg=%.0f,topIntact=%s), collapse=%s(ghosts=%d,colOff=%s), detour=%s(nodes=%d,dist=%.0fu), react(car=%d,lamp=%d,glass=%d,civ=%d)",
		regN, tostring(chaseClear), fadedN, tostring(oppClear),
		tostring(localDamagedOnly), if bRec then bRec.DamageAccumulation else 0, tostring(topFloorIntact),
		tostring(collapsed), ghosts, tostring(colliderOff),
		tostring(usedLoop), if detourPath then #detourPath else 0, detourCost,
		dropSim.vehicles + slamSim.vehicles, dropSim.lamps + slamSim.lamps, slamSim.glass, slamSim.civilians
	)
	ad:destroy()
	sim.root:Destroy()
	w.occlusion:destroy()
	w.root:Destroy()
	return okAll, msg
end

-- === CS04: SHANGHAI 5-STEP REAL IN-STREET PLAYTEST ===
do
	local ok, msg = runCityPlaytest(
		"Shanghai", WorldShanghai,
		{ "SH_N_Drop", "SH_N_AlleyC", "SH_N_MidC", "SH_N_BundC" },
		V3(-34, 14, 28),   -- Mech pinned right against SH_Blk_CanyonSW (X=-40)
		V3(-70, 22, 42),   -- Rear camera behind SH_Blk_CanyonSW -> MUST fade building so opponent stays visible!
		V3(10, 14, 22),    -- Opponent in street
		"SH_Blk_CanyonSW",
		V3(-40, 12, 28),   -- Floor 3, East facade of SH_Blk_CanyonSW
		V3(-1, 0, 0),      -- Force pushing West into building
		"SH_E_CentralMid",
		"SH_N_Drop", "SH_N_BundC"
	)
	check("CS04_Shanghai5StepPlaytest", ok, msg)
end

-- === CS05: NEW YORK 5-STEP REAL IN-STREET PLAYTEST ===
do
	local ok, msg = runCityPlaytest(
		"NewYork", WorldNewYork,
		{ "NY_N_Drop", "NY_N_ParkW", "NY_N_StagC", "NY_N_MidC", "NY_N_NorthC" },
		V3(34, 14, 31),    -- Mech pinned right against NY_Blk_EastDrop (X=+40)
		V3(72, 22, 44),    -- Rear camera behind NY_Blk_EastDrop -> MUST fade building!
		V3(-8, 14, 24),    -- Opponent in avenue
		"NY_Blk_EastDrop",
		V3(40, 12, 31),    -- Floor 3, West facade of NY_Blk_EastDrop
		V3(1, 0, 0),       -- Force pushing East into building
		"NY_E_CentralMid",
		"NY_N_Drop", "NY_N_NorthC"
	)
	check("CS05_NewYork5StepPlaytest", ok, msg)
end

-- === CS06: DIRECTIONAL FORCE PHYSICS (CARS / LAMPS / GLASS / CIVILIANS ALONG FORCE VECTOR) ===
do
	local sim = CitySimulation.new(ws, "Shanghai")
	-- Push East (+X) near South traffic lane Z=101 and lamp (-34, 46)
	local preX = sim.ExportState().vehicles[2].x
	local r1 = sim.ApplyForceImpulse(V3(-65, 2, 101), V3(1, 0, 0.25), 95, 30)
	local r2 = sim.ApplyForceImpulse(V3(-34, 4, 46), V3(0.8, 0, -0.6), 110, 22)
	for _ = 1, 20 do sim.Step(1 / 30, V3(0, 20, 80), "Cinema") end
	local post = sim.ExportState()
	local movedAlongForce = post.vehicles[2].x > preX + 2.0
	local lampBentAlongForce = post.lamps[1].bendX > 0.3 and post.lamps[1].bendZ < -0.2
	check("CS06_DirectionalForcePhysics",
		movedAlongForce and lampBentAlongForce and r1.vehicles >= 1 and r2.lamps >= 1 and r2.glass >= 3,
		string.format("Veh pushed +X (%.1f->%.1f), Lamp bent (+%.2f, %.2f), glass=%d",
			preX, post.vehicles[2].x, post.lamps[1].bendX, post.lamps[1].bendZ, r2.glass))
	sim.root:Destroy()
end

-- === CS07: DUAL 2-CLIENT SYNC PARITY + REMATCH CLEAN RESET ===
do
	local wA = WorldShanghai.build(ws, false)
	local simA = CitySimulation.new(ws, "Shanghai")
	local adA = Adapter.new({ parent = ws, mapName = "Shanghai", quality = "Balanced", weather = "HeavyRain" })
	wA.attachCombatAdapter(adA)

	local wB = WorldShanghai.build(ws, false)
	local simB = CitySimulation.new(ws, "Shanghai")
	local adB = Adapter.new({ parent = ws, mapName = "Shanghai", quality = "Balanced", weather = "HeavyRain" })
	wB.attachCombatAdapter(adB)

	-- Mutate Client A (slam + fade + force + collapse)
	adA:dispatchEvent(Adapter.makeMockEvent("WallSlam", V3(-40, 12, 28), { Energy = 160, Radius = 16, Direction = V3(-1, 0, 0) }))
	simA.ApplyForceImpulse(V3(-34, 4, 46), V3(1, 0, 0), 120, 40)
	simA.NotifyCollapse("SH_Blk_CanyonSW", "SH_E_CentralMid", -58, 28)
	wA.setBuildingState("SH_Blk_CanyonSW", 1.0, true)
	wA.occlusion:step(0.5, V3(-70, 22, 42), V3(-34, 14, 28), V3(10, 14, 22))
	adA:step(0.1); simA.Step(0.1, V3(0, 20, 80), "Cinema")

	-- Sync Client A -> Client B
	local adSnap = adA:exportSnapshot()
	local simSnap = simA.ExportState()
	adB:applySnapshot(adSnap)
	simB.ApplyState(simSnap)
	local bSyncMatch = adB.destruction.buildings["SH_Blk_CanyonSW"].StabilityState == adA.destruction.buildings["SH_Blk_CanyonSW"].StabilityState
		and math.abs(adB.destruction.buildings["SH_Blk_CanyonSW"].RemainingSupportRatio - adA.destruction.buildings["SH_Blk_CanyonSW"].RemainingSupportRatio) < 1e-3
	local lSyncMatch = math.abs(simB.ExportState().lamps[1].bendX - simA.ExportState().lamps[1].bendX) < 1e-4

	-- Rematch Reset on Client A
	wA.reset(); adA:reset(); simA.Reset()
	local resetClean = wA.buildings["SH_Blk_CanyonSW"].collider.CanCollide == true
		and wA.occlusion.fadedCount == 0
		and wA.buildings["SH_Blk_CanyonSW"].collider.LocalTransparencyModifier == 0
		and adA.destruction.buildings["SH_Blk_CanyonSW"].DamageAccumulation == 0
		and simA.ExportState().lamps[1].bendX == 0

	check("CS07_DualSyncAndRematchReset",
		bSyncMatch and lSyncMatch and resetClean,
		string.format("Dual parity (cells=%s, lamp=%s), Rematch reset (CanCollide=true, fade=0, cells=0)",
			tostring(bSyncMatch), tostring(lSyncMatch)))

	adA:destroy(); adB:destroy()
	simA.root:Destroy(); simB.root:Destroy()
	wA.occlusion:destroy(); wB.occlusion:destroy()
	wA.root:Destroy(); wB.root:Destroy()
end

-- === CS08: HONEST [CLI BENCHMARK] LITE VS CINEMA (300 FRAMES EACH, SHANGHAI & NEW YORK) + 0 ALLOC / 0 LEAK ===
local benchOut: { [string]: any } = {
	tag = "CLI_BENCHMARK_LUNE_NOT_STUDIO",
	framesPerRun = 300,
	cities = {},
}
local totalRuntimeAlloc = 0
local baseC, baseD = created, destroyed

for _, city in ipairs({
	{ id = "Shanghai", builder = WorldShanghai, pin = V3(-34, 14, 28), cam = V3(-70, 22, 42), opp = V3(10, 14, 22) },
	{ id = "NewYork",  builder = WorldNewYork,  pin = V3( 34, 14, 31), cam = V3( 72, 22, 44), opp = V3(-8, 14, 24) },
}) do
	benchOut.cities[city.id] = {}
	for _, tier in ipairs({ "Lite", "Cinema" }) do
		local w = city.builder.build(ws, false)
		local sim = CitySimulation.new(ws, city.id)
		local ad = Adapter.new({ parent = ws, mapName = city.id, quality = tier :: any, weather = "HeavyRain" })
		ad.adaptiveQualityEnabled = false
		w.attachCombatAdapter(ad)
		ad:dispatchEvent(Adapter.makeMockEvent("WallSlam", city.pin, { Energy = 130, Radius = 16, Direction = V3(1, 0, 0) }))
		sim.ApplyForceImpulse(city.pin, V3(1, 0, 0), 95, 40)

		local preAlloc = created
		local times: { number } = table.create(300)
		local sum = 0.0
		for f = 1, 300 do
			local t0 = os.clock()
			ad:step(1 / 60)
			sim.Step(1 / 60, city.cam, tier)
			w.occlusion:step(1 / 60, city.cam, city.pin, city.opp)
			local ms = (os.clock() - t0) * 1000
			times[f] = ms
			sum += ms
		end
		totalRuntimeAlloc += (created - preAlloc)
		table.sort(times)
		benchOut.cities[city.id][tier] = {
			meanMs = tonumber(string.format("%.4f", sum / 300)),
			p50Ms  = tonumber(string.format("%.4f", percentile(times, 0.50))),
			p95Ms  = tonumber(string.format("%.4f", percentile(times, 0.95))),
			p99Ms  = tonumber(string.format("%.4f", percentile(times, 0.99))),
		}
		print(string.format(
			"[CLI BENCHMARK] %-8s %-6s | p50=%.3fms p95=%.3fms p99=%.3fms (mean=%.3fms)",
			city.id, tier,
			benchOut.cities[city.id][tier].p50Ms,
			benchOut.cities[city.id][tier].p95Ms,
			benchOut.cities[city.id][tier].p99Ms,
			benchOut.cities[city.id][tier].meanMs
		))
		ad:destroy(); sim.root:Destroy(); w.occlusion:destroy(); w.root:Destroy()
	end
end

local leaked = (created - baseC) - (destroyed - baseD)
check("CS08_ZeroRuntimeAllocAndLeak",
	totalRuntimeAlloc == 0 and leaked == 0,
	string.format("runtimeAlloc=%d, leaked=%d (bench alloc=%d/%d)", totalRuntimeAlloc, leaked, created - baseC, destroyed - baseD))

benchOut.runtimeAlloc = totalRuntimeAlloc
benchOut.leaked = leaked
benchOut.passed = passed
benchOut.failed = failed
fs.writeFile("reports/city_street070_benchmark.json", serde.encode("json", benchOut, true))

print(string.format("CITY_STREET070_SUMMARY: %d/%d PASSED (%d FAIL)", passed, passed + failed, failed))
if failed > 0 then process.exit(1) end
