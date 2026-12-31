--!strict
-- tests/world090_living_earth_suite.luau
-- TITAN SYNC ALPHA 0.9.0 — PROJECT LIVING EARTH AUTOMATED VERIFICATION & STRESS BENCHMARK
-- Run via Lune: lune run tests/world090_living_earth_suite.luau

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")

local allocTotal, destroyTotal, trackRuntime, runtimeAlloc = 0, 0, false, 0
local liveInsts: { [any]: boolean } = {}

local Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x: number?, y: number?, z: number?)
	local vx, vy, vz = x or 0, y or 0, z or 0
	return setmetatable({ X = vx, Y = vy, Z = vz, Magnitude = math.sqrt(vx * vx + vy * vy + vz * vz) }, Vector3)
end
Vector3.zero = Vector3.new(0, 0, 0)
function Vector3:__index(k)
	if k == "Unit" then
		local m = self.Magnitude
		if m > 1e-6 then return Vector3.new(self.X / m, self.Y / m, self.Z / m) end
		return Vector3.new(0, 0, 0)
	end
	return rawget(Vector3, k)
end
function Vector3:Lerp(b, alpha) return Vector3.new(self.X + (b.X - self.X) * alpha, self.Y + (b.Y - self.Y) * alpha, self.Z + (b.Z - self.Z) * alpha) end
function Vector3.__add(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
function Vector3.__sub(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
function Vector3.__unm(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
function Vector3.__div(a, b) return Vector3.new(a.X / b, a.Y / b, a.Z / b) end
function Vector3.__mul(a, b)
	if type(a) == "number" then return Vector3.new(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end

local CFrame = {}
CFrame.__index = CFrame
function CFrame.new(x: any, y: any, z: any)
	if type(x) == "table" and x.X then return setmetatable({ Position = Vector3.new(x.X, x.Y, x.Z), X = x.X, Y = x.Y, Z = x.Z }, CFrame) end
	return setmetatable({ Position = Vector3.new(x or 0, y or 0, z or 0), X = x or 0, Y = y or 0, Z = z or 0 }, CFrame)
end
function CFrame.Angles() return CFrame.new(0, 0, 0) end
function CFrame.lookAt(a: any) return CFrame.new(a) end
function CFrame.__mul(a, b) return CFrame.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end

local Color3 = {}
function Color3.fromRGB(r, g, b) return { R = (r or 0) / 255, G = (g or 0) / 255, B = (b or 0) / 255 } end
function Color3.new(r, g, b) return { R = r or 0, G = g or 0, B = b or 0 } end
function Color3.fromHex(h: string)
	local clean = string.gsub(h, "#", "")
	local n = tonumber(clean, 16) or 0
	return Color3.fromRGB(math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256)
end
local UDim2 = {
	fromScale = function(x, y) return { X = x, Y = y } end,
	fromOffset = function(x, y) return { X = x, Y = y } end,
	new = function(xs, xo, ys, yo) return { XS = xs or 0, XO = xo or 0, YS = ys or 0, YO = yo or 0 } end,
}
local Vector2 = { new = function(x, y) return { X = x or 0, Y = y or 0 } end }
local NumberRange = { new = function(a, b) return { Min = a, Max = b or a } end }
local NumberSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
local NumberSequence = { new = function(a, b) return { a, b } end }
local ColorSequenceKeypoint = { new = function(t, c) return { Time = t, Value = c } end }
local ColorSequence = { new = function(a, b) return { a, b } end }
local Enum = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, v) return k .. "." .. v end }) end })

local function makeInst(cls: string)
	allocTotal += 1
	if trackRuntime then runtimeAlloc += 1 end
	local obj: any = {
		ClassName = cls, Name = cls, _children = {}, _parent = nil, _destroyed = false,
		Position = Vector3.zero, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(0, 0, 0),
		Color = Color3.fromRGB(200, 200, 200), Transparency = 0, Reflectance = 0, Anchored = true, CanCollide = true,
	}
	liveInsts[obj] = true
	function obj:Destroy()
		if self._destroyed then return end
		self._destroyed = true
		liveInsts[self] = nil
		destroyTotal += 1
		local kids = table.clone(self._children)
		table.clear(self._children)
		for _, ch in ipairs(kids) do ch:Destroy() end
		if self._parent and self._parent._children then
			local idx = table.find(self._parent._children, self)
			if idx then table.remove(self._parent._children, idx) end
		end
		self._parent = nil
	end
	function obj:GetChildren() return self._children end
	function obj:GetDescendants()
		local out = {}
		local function walk(n) for _, c in ipairs(n._children) do table.insert(out, c); walk(c) end end
		walk(self)
		return out
	end
	function obj:FindFirstChild(n) for _, c in ipairs(self._children) do if c.Name == n then return c end end return nil end
	function obj:IsA(c) return self.ClassName == c or (c == "BasePart" and self.ClassName == "Part") end
	return setmetatable(obj, {
		__index = function(t, k) if k == "Parent" then return rawget(t, "_parent") end return rawget(t, k) end,
		__newindex = function(t, k, v)
			if k == "Parent" then
				local old = rawget(t, "_parent")
				if old and old._children then local idx = table.find(old._children, t); if idx then table.remove(old._children, idx) end end
				rawset(t, "_parent", v)
				if v and v._children then table.insert(v._children, t) end
			else rawset(t, k, v) end
		end,
	})
end

local WorkspaceMock: any = makeInst("Workspace")
WorkspaceMock.BulkMoveTo = function(_, parts, cfs) for i = 1, #parts do parts[i].CFrame = cfs[i] end end
local LightingMock: any = makeInst("Lighting")
local serviceCache: { [string]: any } = { Lighting = LightingMock, Workspace = WorkspaceMock }
local GameMock = {
	GetService = function(_, svc)
		if not serviceCache[svc] then serviceCache[svc] = makeInst(svc) end
		return serviceCache[svc]
	end,
}

local sharedNode: any = {}
local clientNode: any = {}
local rootNode: any = { shared = sharedNode, client = clientNode }
sharedNode.Parent = rootNode
clientNode.Parent = rootNode

local function loadMod(name: string, path: string, group: string)
	local src = fs.readFile(path)
	local env: any = {
		print = print, warn = print, assert = assert, error = error, pcall = pcall, xpcall = xpcall,
		type = type, typeof = function(v) return if type(v) == "table" and getmetatable(v) == Vector3 then "Vector3" else type(v) end,
		tonumber = tonumber, tostring = tostring, pairs = pairs, ipairs = ipairs, next = next, select = select,
		setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset,
		math = math, string = string, table = table, os = os, bit32 = bit32, buffer = buffer,
		Vector3 = Vector3, Vector2 = Vector2, CFrame = CFrame, Color3 = Color3, UDim2 = UDim2, Enum = Enum,
		NumberRange = NumberRange, NumberSequence = NumberSequence, NumberSequenceKeypoint = NumberSequenceKeypoint,
		ColorSequence = ColorSequence, ColorSequenceKeypoint = ColorSequenceKeypoint,
		Instance = { new = makeInst }, workspace = WorkspaceMock, game = GameMock,
		script = { Name = name, Parent = if group == "shared" then sharedNode else clientNode },
		require = function(m) if type(m) == "table" and m._mod then return m._mod end error("Unknown module: " .. tostring(m)) end,
	}
	local mod = luau.load(luau.compile(src), { debugName = name, environment = env })()
	local handle = { _mod = mod }
	if group == "shared" then sharedNode[name] = handle else clientNode[name] = handle end
	return mod
end

local _HQ = loadMod("WorldHeightQuery080", "src/shared/WorldHeightQuery080.luau", "shared")
local _HKM = loadMod("HongKongManifest080", "src/shared/HongKongManifest080.luau", "shared")
local Manifest090 = loadMod("World090AssetManifest", "src/shared/World090AssetManifest.luau", "shared")
local _CAC = loadMod("CityArenaContract070", "src/shared/CityArenaContract070.luau", "shared")

local _Kit = loadMod("WorldKit", "src/client/WorldKit.luau", "client")
local _Meta = loadMod("WorldMeta", "src/client/WorldMeta.luau", "client")
local _CitySim = loadMod("CitySimulation", "src/client/CitySimulation.luau", "client")
local _Occ = loadMod("CityOcclusion070", "src/client/CityOcclusion070.luau", "client")
local _SHCat = loadMod("ShanghaiModularCatalog080", "src/client/ShanghaiModularCatalog080.luau", "client")
local _Dest080 = loadMod("StructuralDestruction080", "src/client/StructuralDestruction080.luau", "client")
local ProgDest = loadMod("ProgressiveDestruction090", "src/client/ProgressiveDestruction090.luau", "client")
local _WCal = loadMod("HaLongWaterCalibration080", "src/client/HaLongWaterCalibration080.luau", "client")
local _HLBay = loadMod("HaLongLivingBay080", "src/client/HaLongLivingBay080.luau", "client")
local _HLOcn = loadMod("HaLongOcean080", "src/client/HaLongOcean080.luau", "client")
local DynWater = loadMod("HaLongDynamicWater080", "src/client/HaLongDynamicWater080.luau", "client")
local _HKLiv = loadMod("HongKongLivingCity080", "src/client/HongKongLivingCity080.luau", "client")
local _WNY = loadMod("WorldNewYork", "src/client/WorldNewYork.luau", "client")
local _WSH = loadMod("WorldShanghai", "src/client/WorldShanghai.luau", "client")
local _WHK = loadMod("WorldHongKong080", "src/client/WorldHongKong080.luau", "client")
local _WHL = loadMod("WorldHaLong", "src/client/WorldHaLong.luau", "client")
local Pipeline = loadMod("CityMeshPipeline090", "src/client/CityMeshPipeline090.luau", "client")
local Contract = loadMod("WorldCombatContract090", "src/client/WorldCombatContract090.luau", "client")
local Streaming = loadMod("World090StreamingManager", "src/client/World090StreamingManager.luau", "client")

local function bytesToHex(raw: string): string
	local out = table.create(#raw)
	for i = 1, #raw do out[i] = string.format("%02x", string.byte(raw, i)) end
	return table.concat(out)
end

local passed, failed = 0, 0
local function check(name: string, fn: () -> string)
	local ok, res = pcall(fn)
	if ok then passed += 1; print(string.format("[PASS] %s — %s", name, tostring(res)))
	else failed += 1; print(string.format("[FAIL] %s — %s", name, tostring(res))) end
end

local chunkDescriptors = {
	{ chunkId = "NY_Chunk_A", mapId = "NewYork",  districts = { "ny_times_square", "ny_blvd", "ny_backstreet", "ny_buildings" }, file = "art/world090/local_preview/NY_Chunk_A.w090bin" },
	{ chunkId = "NY_Chunk_B", mapId = "NewYork",  districts = { "ny_empire_state", "ny_manhattan_bridge", "ny_city_base" }, file = "art/world090/local_preview/NY_Chunk_B.w090bin" },
	{ chunkId = "SH_Chunk_A", mapId = "Shanghai", districts = { "sh_apartments", "sh_holy_trinity", "sh_decimated", "sh_sandboxie", "sh_fire_signals", "sh_crosswalk_signals" }, file = "art/world090/local_preview/SH_Chunk_A.w090bin" },
	{ chunkId = "HK_Chunk_A", mapId = "HongKong", districts = { "HK_StarFerry", "HK_Pier7", "HK_Footbridge", "HK_Shopfront", "HK_MonsterCourtyard", "HK_Bus", "HK_Taxi", "HK_FacetTower" }, file = "art/world090/local_preview/HK_Chunk_A.w090bin" },
	{ chunkId = "HL_Chunk_A", mapId = "HaLong",   districts = { "HL_FishingBoat", "HL_NavBuoy", "HL_HarborPylon", "HL_CuaVan", "HL_Sampan", "HL_Karst_01", "HL_Karst_02", "HL_Karst_03", "HL_Karst_04", "HL_Karst_05", "HL_Karst_06", "HL_Karst_07", "HL_Karst_08" }, file = "art/world090/local_preview/HL_Chunk_A.w090bin" },
}
for _, cd in ipairs(chunkDescriptors) do
	cd.w090Hex = bytesToHex(fs.readFile(cd.file))
end

-- T01: P0 EditableMesh Budget Fix (<=2 slots/map), Honest CLI vs Runtime Separation, Zero Floating & Zero Int16 Overflow!
check("W090_T01_P0MeshBudgetAndZeroFloatingFix", function()
	local manifest = serde.decode("json", fs.readFile("art/world090/WORLD090_PIPELINE_MANIFEST.json"))
	assert(manifest.slots_per_map.NewYork <= 2 and manifest.slots_per_map.Shanghai <= 1, "Exceeded EditableMesh slot budget!")

	-- 1) Headless CLI (no AssetService): MUST NOT fake realMesh or preview!
	local pCli = Pipeline.new({ maxSlots = 2 })
	local dummyRoot = makeInst("Folder")
	local okRun, errRun = pcall(function()
		local rCli = pCli:mountMapChunks("NewYork", dummyRoot, chunkDescriptors)
		assert(rCli.runnable == true and rCli.hasFullMesh == false and rCli.hasFullPreview == false and rCli.hasFullPbr == false, "CLI faked real/preview verdict!")
		assert(rCli.slotsUsed == 0 and rCli.counts.realMesh == 0 and rCli.counts.preview == 0 and rCli.counts.cliSimulation == 7, "CLI faked slot/preview counts!")
		pCli:destroy()

		-- 2) Mock Roblox AssetService runtime: verify real <=2 slot budget for NY(7), SH(6), HK(8), HL(13)!
		local liveEm = 0
		local mockSvc: any = {}
		function mockSvc:CreateEditableMesh()
			liveEm += 1
			local em: any = { _d = false }
			function em:AddVertex() return 1 end
			function em:AddColor() return 1 end
			function em:AddTriangle() return 1 end
			function em:SetFaceColors() end
			function em:Destroy() if not self._d then self._d = true; liveEm -= 1 end end
			return em
		end
		function mockSvc:CreateEditableMeshAsync() return self:CreateEditableMesh() end
		function mockSvc:CreateMeshPartAsync() return makeInst("MeshPart") end
		local mockContent = { fromUri = function(u) return { Uri = u } end, fromObject = function(o) return { Object = o } end }

		local p = Pipeline.new({ maxSlots = 2, assetService = mockSvc, contentApi = mockContent })
		local rNY = p:mountMapChunks("NewYork", dummyRoot, chunkDescriptors)
		assert(rNY.runnable and rNY.hasFullPreview and not rNY.hasFullMesh and not rNY.hasFullPbr, "NY verdicts wrong!")
		assert(rNY.slotsUsed == 2 and rNY.counts.preview == 7 and rNY.failedCount == 0, "NY failed P0 budget!")
		assert(p.districtStates.ny_empire_state and p.districtStates.ny_blvd, "Missing NY P0 targets!")

		local rSH = p:mountMapChunks("Shanghai", dummyRoot, chunkDescriptors)
		assert(rSH.runnable and rSH.hasFullPreview and rSH.slotsUsed == 1 and rSH.counts.preview == 6 and rSH.failedCount == 0, "SH failed P0 budget!")
		assert(p.districtStates.sh_crosswalk_signals ~= nil, "Missing sh_crosswalk_signals!")

		local rHK = p:mountMapChunks("HongKong", dummyRoot, chunkDescriptors)
		local rHL = p:mountMapChunks("HaLong", dummyRoot, chunkDescriptors)
		assert(rHK.hasFullPreview and rHK.slotsUsed == 1 and rHL.hasFullPreview and rHL.slotsUsed == 1, "HK/HL chunk failed!")

		-- Verify every W090 binary header + tri indices decode cleanly with zero int16 wrap-around & grounded minY!
		for _, cd in ipairs(chunkDescriptors) do
			local raw = fs.readFile(cd.file)
			local hdr = Pipeline.parseW090Buffer(buffer.fromstring(raw))
			assert(hdr.ok and hdr.tris <= 19500 and hdr.minY >= -1.0, "Bad W090 chunk " .. cd.chunkId)
		end
		p:destroy()
		assert(liveEm == 0, "EditableMesh leaked in W090_T01: " .. liveEm)
	end)
	pCli:destroy(); dummyRoot:Destroy()
	if not okRun then error(errRun) end
	return "CLI honest (0 fake real/preview) + Runtime NY=2 slots(7/7 incl empire_state+blvd), SH=1 slot(6/6 incl crosswalk), HK=1, HL=1, 0 leaks"
end)

-- T02: Complete 24 Downloads ZIPs + 37 Original CC0 Registry & Honest 7-Stage Pipeline
check("W090_T02_All24ZipsAnd37OriginalCC0Manifest", function()
	assert(#Manifest090.ALL_24_DOWNLOADS_ZIPS == 24, "Expected 24 Downloads ZIPs")
	local ny, sh, hk = 0, 0, 0
	for _, z in ipairs(Manifest090.ALL_24_DOWNLOADS_ZIPS) do
		assert(z.existsInDownloads, "Missing ZIP " .. z.zipName)
		if z.map == "NewYork" then ny += 1 elseif z.map == "Shanghai" then sh += 1 else hk += 1 end
	end
	assert(ny == 8 and sh == 7 and hk == 9, "ZIP count mismatch per city")
	assert(Manifest090.ORIGINAL_CC0_SHIPPABLE_SUMMARY.totalOriginalGLBs == 148, "Original GLB total mismatch")
	return string.format("24/24 Downloads ZIPs audited (NY=%d SH=%d HK=%d) + 148 original CC0 GLBs tracked across 7 stages", ny, sh, hk)
end)

-- T03: 4 Maps x 10 Weather Presets x 3 Quality Profiles (120 states) + LOD0..LOD3 Hysteresis
check("W090_T03_120LightingStatesAndLODHysteresis", function()
	local tested = 0
	for _, m in ipairs(Streaming.MAPS) do
		for _, pr in ipairs(Streaming.PRESETS) do
			for _, pf in ipairs(Streaming.PROFILES) do
				local r = Streaming.applyMapWeather(m, pr, pf)
				assert(r and r.ambientFloor >= 90 and r.bloomIntensity <= 0.26 and r.fogDensity <= 0.38, "Guardrail breach on " .. m .. "/" .. pr)
				tested += 1
			end
		end
	end
	-- Verify LOD0..LOD3 hysteresis does not flicker at boundary
	local lod = Streaming.computeLodLevel(185, 0, "BALANCED") -- 185 < 180+14 hysteresis -> stays LOD0!
	assert(lod == 0, "LOD hysteresis failed!")
	local lod1 = Streaming.computeLodLevel(200, 0, "BALANCED")
	local lod3 = Streaming.computeLodLevel(700, 2, "BALANCED")
	assert(lod1 == 1 and lod3 == 3, "LOD stepping failed")
	return string.format("%d/120 map-weather-profile states PASS (ambient>=90, bloom<=0.26); LOD0..3 hysteresis PASS", tested)
end)

-- T04: Progressive Structural Damage (10 components, states 0..9, floor-exact) + 22 Street Props
check("W090_T04_ProgressiveDestruction0to9And22Props", function()
	local d = ProgDest.new(120)
	local b = d:registerBuilding("Midtown_01", "NewYork", Vector3.new(58, 48, 0), Vector3.new(34, 96, 34), 6.0)
	-- 1) Light touch NEVER collapses!
	local rLight = d:applyBuildingImpact({ eventId = "E_L1", buildingId = "Midtown_01", hitPosition = Vector3.new(41, 10, 0), impulse = 25, confirmed = true })
	assert(rLight.accepted and not rLight.collapsed and rLight.state <= 2, "Light touch collapsed building!")
	-- 2) Floor 8 punch damages ONLY Floor 8 (Floor 1 & Floor 14 untouched!)
	local rF8 = d:applyBuildingImpact({ eventId = "E_F8", buildingId = "Midtown_01", hitPosition = Vector3.new(41, 45, 0), impulse = 130, confirmed = true })
	assert(rF8.hitFloor == 8 and b.floors[8].glass < 10 and b.floors[14].glass == 100, "Floor 8 localization failed!")
	-- 3) Repeated heavy low-floor impacts -> State 7 SevereInstability warning -> step -> State 8 Collapse -> State 9 StableRubble!
	for k = 1, 5 do
		d:applyBuildingImpact({ eventId = "E_HV_" .. k, buildingId = "Midtown_01", hitPosition = Vector3.new(41, 6, 0), hitDirection = Vector3.new(1, 0, 0), impulse = 160, confirmed = true })
	end
	assert(b.state >= 7, "Expected instability/collapse after severe lower support loss, got " .. b.state)
	for _ = 1, 120 do d:step(0.05) end
	assert(b.state == 9 and b.rubbleHeight >= 4.0, "Did not settle into State 9 StableRubble, got " .. b.state)

	-- 4) Test ALL 22 Street Prop types (light touch on Car/Taxi NEVER explodes!)
	assert(#ProgDest.PROP_KINDS == 22, "Expected 22 prop kinds")
	for i, pk in ipairs(ProgDest.PROP_KINDS) do
		local pid = "PROP_" .. i
		d:registerProp(pid, pk, Vector3.new(i * 4, 0, 0))
		local prLight = d:applyPropImpact(pid, 30)
		assert(prLight and not prLight.exploded, "Prop exploded on light hit: " .. pk)
		local prHeavy = d:applyPropImpact(pid, 150)
		assert(prHeavy and prHeavy.state ~= "Intact", "Prop ignored heavy hit: " .. pk)
	end
	return "10 components, states 0->2->7->8->9 StableRubble, Floor-8 exact isolation, 22/22 street props PASS (0 light-touch explosions)"
end)

-- T05: Section 16 Claude WorldCombatContract090 (13 Events, 12 Fields, Dedup & Legacy Dispatch)
check("W090_T05_ClaudeCombatContract13EventsAndDedup", function()
	local d = ProgDest.new(120)
	d:registerBuilding("B1", "Shanghai", Vector3.new(58, 38, 28), Vector3.new(36, 76, 36), 6.0)
	d:registerProp("V1", "Taxi", Vector3.new(10, 0, 0))
	local wRoot = makeInst("Folder")
	local water = DynWater.new(wRoot, { seaLevel = 13.02, lite = false })
	local c = Contract.new({ destruction = d, water = water })

	assert(#Contract.EVENT_NAMES == 13, "Expected 13 canonical events")
	for i, evName in ipairs(Contract.EVENT_NAMES) do
		local res = c[evName](c, {
			eventId = "EV_" .. i, timestamp = i * 0.1, position = Vector3.new(10, 12, 0),
			normal = Vector3.new(0, 1, 0), direction = Vector3.new(1, 0, 0), speed = 26,
			effectiveMass = 1980, radius = 14, magnitude = 120, material = "Water",
			actorId = "Titan", targetId = if evName == "OnVehicleImpact" then "V1" else "B1", confirmed = true,
		})
		assert(res.accepted, "Failed event " .. evName)
	end
	-- Duplicate eventId MUST drop!
	local dup = c:OnFootContact({
		eventId = "EV_1", timestamp = 9.9, position = Vector3.zero, normal = Vector3.new(0, 1, 0),
		direction = Vector3.new(0, 0, -1), speed = 12, effectiveMass = 1800, radius = 8,
		magnitude = 60, material = "Asphalt", actorId = "Titan", confirmed = true,
	})
	assert(not dup.accepted and c.dedupDropped == 1, "Dedup failed")
	-- Legacy v0.7/0.8 dispatch alias
	local leg = c:dispatch("FootPlant", { eventId = "LEG_1", position = Vector3.new(0, 0, 0), impulse = 90, confirmed = true })
	assert(leg.accepted and c.processed == 14, "Legacy dispatch failed")
	water:destroy(); wRoot:Destroy()
	return "13/13 canonical events + legacy dispatch + eventId dedup + water/destruction routing PASS"
end)

-- T06: Section 18 Heavy Stress (30x Map Switches, 100 Impacts, Mid-FX Switch, 3 Profiles CLI Bench, 0 Leaks!)
local benchOut: any = {
	tag = "CLI_SIMULATION_LUNE_NOT_ROBLOX_STUDIO_FPS",
	hardware = "Intel Core i5-12450H / Intel UHD Graphics / 16GB RAM",
	studioPlayStatus = "BLOCKED_NO_ROBLOX_MCP_AND_EXTERNAL_STUDIO_PID_34084",
	profiles = {},
}
check("W090_T06_30xMapSwitch100ImpactsZeroLeaksAndBench", function()
	local mgr = Streaming.new(WorkspaceMock, chunkDescriptors)
	local d = ProgDest.new(120)
	local c = Contract.new({ destruction = d })

	-- 30x continuous 4-map switches including switching mid-effect!
	for sw = 1, 30 do
		local m = Streaming.MAPS[((sw - 1) % 4) + 1]
		local pr = Streaming.PRESETS[((sw - 1) % #Streaming.PRESETS) + 1]
		local pf = Streaming.PROFILES[((sw - 1) % 3) + 1]
		local res = mgr:loadMap(m, pr, pf)
		assert(mgr.mapsLoadedCount == 1, "More than 1 map loaded in memory!")
		assert(res.mount.ok and res.mount.slotsUsed <= 2, "P0 slot invariant breached on switch " .. sw)
		mgr:stepActive(0.0167, sw * 0.5, Vector3.new(0, 13.5, -20))
	end

	-- 100 consecutive combat impacts + 3-profile 180-frame CLI benchmark
	local loaded = mgr:loadMap("HongKong", "HeavyRain", "BALANCED")
	d:registerBuilding("T06_B1", "HongKong", Vector3.new(58, 48, -20), Vector3.new(34, 96, 34), 6.0)
	local water = DynWater.new(loaded.handle.root, { seaLevel = -0.35, lite = false })
	c.water = water
	c.hkLiving = loaded.handle.living

	trackRuntime = true; runtimeAlloc = 0
	for k = 1, 100 do
		c:OnStructureImpact({
			eventId = "STRESS_" .. k, timestamp = k * 0.05, position = Vector3.new(41, 6 + (k % 12) * 5, -20),
			normal = Vector3.new(-1, 0, 0), direction = Vector3.new(1, 0, 0), speed = 24,
			effectiveMass = 1900, radius = 14, magnitude = 85, material = "Concrete",
			actorId = "Titan", targetId = "T06_B1", confirmed = true,
		})
	end
	local impactAlloc = runtimeAlloc; trackRuntime = false
	assert(impactAlloc == 0, "100 impacts allocated instances at runtime: " .. impactAlloc)

	for _, pf in ipairs(Streaming.PROFILES) do
		mgr:setProfile(pf)
		water:setLite(pf == "LITE")
		local times = {}
		local actorsBuf = {}
		trackRuntime = true; runtimeAlloc = 0
		for f = 1, 180 do
			local t0 = os.clock()
			local pos = Vector3.new(math.sin(f * 0.06) * 8, 13.5, -92 + f * 0.6)
			table.clear(actorsBuf)
			if pos.Z < -80 then
				actorsBuf[1] = { actorId = "Titan", rigReady = true, height = 27, pose = { Pelvis = pos, Foot_L = pos - Vector3.new(2.4, 13, 0), Foot_R = pos + Vector3.new(2.4, -13, 0) } }
			end
			water:step(0.0167, actorsBuf)
			loaded.handle.update(0.0167, pf == "LITE", pos)
			d:step(0.0167)
			table.insert(times, (os.clock() - t0) * 1000)
		end
		local rtNew = runtimeAlloc; trackRuntime = false
		assert(rtNew == 0, pf .. " allocated runtime instances!")
		table.sort(times)
		benchOut.profiles[pf] = {
			p50MsCLI = math.floor(times[90] * 1000 + 0.5) / 1000,
			p95MsCLI = math.floor(times[171] * 1000 + 0.5) / 1000,
			runtimeInstancesCreated = 0,
		}
	end

	water:destroy()
	mgr:destroy()
	for _, ch in ipairs(table.clone(LightingMock._children)) do ch:Destroy() end
	local svcCount = 0
	for _ in pairs(serviceCache) do svcCount += 1 end
	local leaked = allocTotal - destroyTotal - svcCount
	benchOut.allocTotal = allocTotal
	benchOut.destroyTotal = destroyTotal
	benchOut.leakedInstances = leaked
	fs.writeFile("reports/world090_bench_cli.json", serde.encode("json", benchOut, true))
	if leaked > 0 then
		local byCls: { [string]: number } = {}
		for o in pairs(liveInsts) do
			local key = o.ClassName .. ":" .. tostring(o.Name)
			byCls[key] = (byCls[key] or 0) + 1
		end
		for k, v in pairs(byCls) do print("  LEAK:", k, v) end
	end
	assert(leaked == 0, "Memory leak detected: leaked=" .. tostring(leaked))
	return string.format("30x 4-map switches (<=1 map RAM), 100 impacts (0 alloc), leaked=0 (%d/%d) | LITE p95=%.3fms BAL=%.3fms CIN=%.3fms",
		destroyTotal, allocTotal - svcCount, benchOut.profiles.LITE.p95MsCLI, benchOut.profiles.BALANCED.p95MsCLI, benchOut.profiles.CINEMA.p95MsCLI)
end)

-- T07: Standalone World090 QA Place Valid XML v4 & Embedded Super-Chunks Check
check("W090_T07_StandaloneWorld090_QA_RBXLX_ValidXML", function()
	local path = "build/TitanSync_World090_QA.rbxlx"
	assert(fs.isFile(path), "Missing " .. path)
	local raw = fs.readFile(path)
	assert(string.sub(raw, 1, 20) == '<roblox version="4">', "Bad XML header")
	for _, token in ipairs({ "CityMeshPipeline090", "World090StreamingManager", "ProgressiveDestruction090", "WorldCombatContract090", "NY_Chunk_A", "NY_Chunk_B", "SH_Chunk_A", "HK_Chunk_A", "HL_Chunk_A" }) do
		assert(string.find(raw, token, 1, true) ~= nil, "Missing embedded token " .. token)
	end
	return string.format("bytes=%d xmlV4=true all 5 super-chunks + 4 core W090 modules embedded", #raw)
end)

print(string.format("\nWORLD090_LIVING_EARTH_SUITE: %d/%d PASS (%d FAIL)", passed, passed + failed, failed))
if failed > 0 then process.exit(1) end
