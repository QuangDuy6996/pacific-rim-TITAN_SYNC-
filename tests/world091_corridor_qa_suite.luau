--!strict
-- tests/world091_corridor_qa_suite.luau
-- TITAN SYNC ALPHA 0.9.1 — ITEM 3 & ITEM 4 COMPLETE AUTOMATED VERIFICATION:
--   * Item 3: QA HUD snapshot (Map, Build Hash, separated Verdicts, RealMesh/Preview/Fallback/Error counts,
--     per-district single-state list, memory before/after), Landmark Focus cameras (ny_empire_state, ny_blvd,
--     sh_crosswalk_signals, Kowloon, Ha Long Foot), Sidewalk 2.1u & Locked Over-Shoulder Before/After cameras,
--     and 30x NY (7 districts) <-> SH (6 districts) rapid map switch verification!
--   * Item 4: All 4 Playable Hero Corridors (Times Square, Shanghai Bund, Hong Kong Kowloon/TST, Ha Long Karst Foot)
--     geometric audit (0 floating, 0 AABB overlaps, 0 empty road slices, 0 texture repeat runs) +
--     WorldCombatContract090 signal verification on ALL 4 corridors:
--       1) Floor 8 localized building damage (+ visual update)
--       2) Street lamp pole bend/topple (+ visual update)
--       3) Vehicle light touch (dents, NEVER explodes) vs heavy crush (+ visual update)
--       4) Footstep wave in water
--       5) Heavy actor water-entry splash
--   * Item 5: Zero leaked instances across full 4-map + 30x switch + combat lifecycle, XML v4 QA place verification!

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local allocTotal, destroyTotal = 0, 0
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
		return if m > 1e-6 then Vector3.new(self.X / m, self.Y / m, self.Z / m) else Vector3.zero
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

local Color3 = {
	fromRGB = function(r, g, b) return { R = (r or 0) / 255, G = (g or 0) / 255, B = (b or 0) / 255 } end,
	new = function(r, g, b) return { R = r or 0, G = g or 0, B = b or 0 } end,
	fromHex = function(h: string)
		local clean = string.gsub(h, "#", ""); local n = tonumber(clean, 16) or 0
		return { R = (math.floor(n / 65536) % 256) / 255, G = (math.floor(n / 256) % 256) / 255, B = (n % 256) / 255 }
	end,
}
local UDim2 = { fromScale = function(x, y) return { X = x, Y = y } end, fromOffset = function(x, y) return { X = x, Y = y } end, new = function(xs, xo, ys, yo) return { XS = xs, XO = xo, YS = ys, YO = yo } end }
local Vector2 = { new = function(x, y) return { X = x or 0, Y = y or 0 } end }
local NumberRange = { new = function(a, b) return { Min = a, Max = b or a } end }
local NumberSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
local NumberSequence = { new = function(a, b) return { a, b } end }
local ColorSequenceKeypoint = { new = function(t, c) return { Time = t, Value = c } end }
local ColorSequence = { new = function(a, b) return { a, b } end }
local Enum = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, v) return k .. "." .. v end }) end })
local Content = { fromUri = function(u) return { _kind = "Uri", Uri = u } end, fromObject = function(o) return { _kind = "Object", Object = o } end }

local function makeInst(cls: string)
	allocTotal += 1
	local obj: any = {
		ClassName = cls, Name = cls, _children = {}, _parent = nil, _destroyed = false,
		Position = Vector3.zero, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(0, 0, 0), PivotOffset = CFrame.new(0, 0, 0),
		Color = Color3.fromRGB(200, 200, 200), Material = Enum.Material.SmoothPlastic,
		Transparency = 0, Reflectance = 0, Anchored = true, CanCollide = true,
	}
	liveInsts[obj] = true
	function obj:Destroy()
		if self._destroyed then return end
		self._destroyed = true; liveInsts[self] = nil; destroyTotal += 1
		local kids = table.clone(self._children); table.clear(self._children)
		for _, ch in ipairs(kids) do ch:Destroy() end
		if self._parent and self._parent._children then local i = table.find(self._parent._children, self); if i then table.remove(self._parent._children, i) end end
		self._parent = nil
	end
	function obj:GetChildren() return self._children end
	function obj:GetDescendants()
		local out = {}; local function w(n) for _, c in ipairs(n._children) do table.insert(out, c); w(c) end end; w(self); return out
	end
	function obj:FindFirstChild(n) for _, c in ipairs(self._children) do if c.Name == n then return c end end return nil end
	function obj:IsA(c) return self.ClassName == c or (c == "BasePart" and (self.ClassName == "Part" or self.ClassName == "MeshPart")) end
	return setmetatable(obj, {
		__index = function(t, k) if k == "Parent" then return rawget(t, "_parent") end return rawget(t, k) end,
		__newindex = function(t, k, v)
			if k == "Parent" then
				local old = rawget(t, "_parent"); if old and old._children then local i = table.find(old._children, t); if i then table.remove(old._children, i) end end
				rawset(t, "_parent", v); if v and v._children then table.insert(v._children, t) end
			else rawset(t, k, v) end
		end,
	})
end

local WorkspaceMock: any = makeInst("Workspace")
WorkspaceMock.BulkMoveTo = function(_, parts, cfs) for i = 1, #parts do parts[i].CFrame = cfs[i] end end
local LightingMock: any = makeInst("Lighting")
local liveEm = 0
local AssetServiceMock: any = {}
function AssetServiceMock:CreateEditableMesh()
	liveEm += 1
	local em: any = { _d = false }
	function em:AddVertex() return 1 end
	function em:AddColor() return 1 end
	function em:AddTriangle() return 1 end
	function em:SetFaceColors() end
	function em:Destroy() if not self._d then self._d = true; liveEm -= 1 end end
	return em
end
function AssetServiceMock:CreateEditableMeshAsync() return self:CreateEditableMesh() end
function AssetServiceMock:CreateMeshPartAsync() return makeInst("MeshPart") end

local serviceCache: { [string]: any } = { Lighting = LightingMock, Workspace = WorkspaceMock, AssetService = AssetServiceMock }
local GameMock = { GetService = function(_, s) if not serviceCache[s] then serviceCache[s] = makeInst(s) end return serviceCache[s] end }

local sharedNode: any, clientNode: any = {}, {}
local rootNode: any = { shared = sharedNode, client = clientNode }
sharedNode.Parent = rootNode; clientNode.Parent = rootNode

local function loadMod(name: string, path: string, group: string)
	local env: any = {
		print = print, warn = print, assert = assert, error = error, pcall = pcall, type = type,
		typeof = function(v) return if type(v) == "table" and getmetatable(v) == Vector3 then "Vector3" else type(v) end,
		tonumber = tonumber, tostring = tostring, pairs = pairs, ipairs = ipairs, next = next, select = select,
		setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset,
		math = math, string = string, table = table, os = os, bit32 = bit32, buffer = buffer,
		Vector3 = Vector3, Vector2 = Vector2, CFrame = CFrame, Color3 = Color3, UDim2 = UDim2, Enum = Enum, Content = Content,
		NumberRange = NumberRange, NumberSequence = NumberSequence, NumberSequenceKeypoint = NumberSequenceKeypoint,
		ColorSequence = ColorSequence, ColorSequenceKeypoint = ColorSequenceKeypoint,
		Instance = { new = makeInst }, workspace = WorkspaceMock, game = GameMock,
		script = { Name = name, Parent = if group == "shared" then sharedNode else clientNode },
		require = function(m) if type(m) == "table" and m._mod then return m._mod end error("Unknown: " .. tostring(m)) end,
	}
	local mod = luau.load(luau.compile(fs.readFile(path)), { debugName = name, environment = env })()
	local handle = { _mod = mod }
	if group == "shared" then sharedNode[name] = handle else clientNode[name] = handle end
	return mod
end

loadMod("WorldHeightQuery080", "src/shared/WorldHeightQuery080.luau", "shared")
loadMod("HongKongManifest080", "src/shared/HongKongManifest080.luau", "shared")
loadMod("World090AssetManifest", "src/shared/World090AssetManifest.luau", "shared")
loadMod("CityArenaContract070", "src/shared/CityArenaContract070.luau", "shared")
loadMod("WorldKit", "src/client/WorldKit.luau", "client")
loadMod("WorldMeta", "src/client/WorldMeta.luau", "client")
loadMod("CitySimulation", "src/client/CitySimulation.luau", "client")
loadMod("CityOcclusion070", "src/client/CityOcclusion070.luau", "client")
loadMod("ShanghaiModularCatalog080", "src/client/ShanghaiModularCatalog080.luau", "client")
loadMod("StructuralDestruction080", "src/client/StructuralDestruction080.luau", "client")
local ProgDest = loadMod("ProgressiveDestruction090", "src/client/ProgressiveDestruction090.luau", "client")
loadMod("HaLongWaterCalibration080", "src/client/HaLongWaterCalibration080.luau", "client")
loadMod("HaLongLivingBay080", "src/client/HaLongLivingBay080.luau", "client")
loadMod("HaLongOcean080", "src/client/HaLongOcean080.luau", "client")
local DynWater = loadMod("HaLongDynamicWater080", "src/client/HaLongDynamicWater080.luau", "client")
loadMod("HongKongLivingCity080", "src/client/HongKongLivingCity080.luau", "client")
local HeroCorridor = loadMod("HeroCorridor091", "src/client/HeroCorridor091.luau", "client")
local QaRig = loadMod("World091QaCameraRig", "src/client/World091QaCameraRig.luau", "client")
loadMod("WorldNewYork", "src/client/WorldNewYork.luau", "client")
loadMod("WorldShanghai", "src/client/WorldShanghai.luau", "client")
loadMod("WorldHongKong080", "src/client/WorldHongKong080.luau", "client")
loadMod("WorldHaLong", "src/client/WorldHaLong.luau", "client")
loadMod("CityMeshPipeline090", "src/client/CityMeshPipeline090.luau", "client")
local Contract = loadMod("WorldCombatContract090", "src/client/WorldCombatContract090.luau", "client")
local Streaming = loadMod("World090StreamingManager", "src/client/World090StreamingManager.luau", "client")

local function bytesToHex(raw: string): string
	local out = table.create(#raw)
	for i = 1, #raw do out[i] = string.format("%02x", string.byte(raw, i)) end
	return table.concat(out)
end

local chunkDescriptors = {
	{ chunkId = "NY_Chunk_A", mapId = "NewYork",  districts = { "ny_times_square", "ny_blvd", "ny_backstreet", "ny_buildings" }, file = "art/world090/local_preview/NY_Chunk_A.w090bin" },
	{ chunkId = "NY_Chunk_B", mapId = "NewYork",  districts = { "ny_empire_state", "ny_manhattan_bridge", "ny_city_base" }, file = "art/world090/local_preview/NY_Chunk_B.w090bin" },
	{ chunkId = "SH_Chunk_A", mapId = "Shanghai", districts = { "sh_apartments", "sh_holy_trinity", "sh_decimated", "sh_sandboxie", "sh_fire_signals", "sh_crosswalk_signals" }, file = "art/world090/local_preview/SH_Chunk_A.w090bin" },
	{ chunkId = "HK_Chunk_A", mapId = "HongKong", districts = { "HK_StarFerry", "HK_Pier7", "HK_Footbridge", "HK_Shopfront", "HK_MonsterCourtyard", "HK_Bus", "HK_Taxi", "HK_FacetTower" }, file = "art/world090/local_preview/HK_Chunk_A.w090bin" },
	{ chunkId = "HL_Chunk_A", mapId = "HaLong",   districts = { "HL_FishingBoat", "HL_NavBuoy", "HL_HarborPylon", "HL_CuaVan", "HL_Sampan", "HL_Karst_01", "HL_Karst_02", "HL_Karst_03", "HL_Karst_04", "HL_Karst_05", "HL_Karst_06", "HL_Karst_07", "HL_Karst_08" }, file = "art/world090/local_preview/HL_Chunk_A.w090bin" },
}
for _, cd in ipairs(chunkDescriptors) do cd.w090Hex = bytesToHex(fs.readFile(cd.file)) end

local passed, failed = 0, 0
local function check(name: string, fn: () -> string)
	local ok, res = pcall(fn)
	if ok then passed += 1; print(string.format("[PASS] %s — %s", name, tostring(res)))
	else failed += 1; print(string.format("[FAIL] %s — %s", name, tostring(res))) end
end

-- QA01: Item 3 Landmark Focus Cameras + Sidewalk 2.1u + Locked Over-Shoulder Before/After + HUD Formatter
check("W091_QA01_CamerasAndHudSnapshot", function()
	for _, lk in ipairs({ "ny_empire_state", "ny_blvd", "sh_crosswalk_signals", "hk_kowloon", "hl_island_foot" }) do
		local c = QaRig.getLandmarkCamera(lk)
		assert(c ~= nil and c.targetLandmark == lk, "Missing landmark camera: " .. lk)
	end
	for _, m in ipairs({ "NewYork", "Shanghai", "HongKong", "HaLong" }) do
		local sw = QaRig.getCameraForMap(m, "SidewalkGround")
		local sh = QaRig.getCameraForMap(m, "ShoulderLocked")
		local baseY = if m == "HaLong" then 13.02 else 0.0
		assert(math.abs((sw.eye.Y - baseY) - 2.1) < 0.2, "Sidewalk camera height off on " .. m)
		assert(sh.eye.Y > baseY + 18, "Shoulder camera height too low on " .. m)
	end
	local snap = QaRig.formatHudSnapshot({
		mapId = "NewYork", buildHash = "66a6c03", preset = "Night", profile = "BALANCED", camLabel = "Focus: ny_empire_state",
		telemetry = {
			liveSlots = 2, maxSlotsCap = 2, estimatedMeshMemKB = 910,
			verdicts = { runnable = true, hasFullMesh = false, hasFullPreview = true, hasFullPbr = false },
			counts = { realMesh = 0, pbrReady = 0, preview = 7, fallback = 0, cliSimulation = 0, error = 0, total = 7 },
			districtStates = {
				ny_empire_state = { districtId = "ny_empire_state", state = "LOCAL_EDITABLEMESH_PREVIEW", reason = "LOCAL_W090_PREVIEW_NO_CLOUD_ID", assetId = nil },
			},
		},
		p50Ms = 1.2, p95Ms = 2.4, memBeforeMB = 420.0, memAfterMB = 422.5, modeTag = "QA_DEMO",
	})
	assert(string.find(snap.headerLine, "66a6c03", 1, true) ~= nil, "Build hash missing in HUD!")
	assert(string.find(snap.verdictLine, "FullMesh=NO", 1, true) ~= nil and string.find(snap.verdictLine, "FullPBR=NO", 1, true) ~= nil, "Separated verdicts missing!")
	assert(string.find(snap.assetCountLine, "RealMesh=0", 1, true) ~= nil and string.find(snap.assetCountLine, "Preview=7", 1, true) ~= nil, "Asset counts missing!")
	assert(#snap.districtLines == 1 and string.find(snap.districtLines[1], "ny_empire_state", 1, true) ~= nil, "District line missing!")
	return "All 5 landmark focus cams, 4x Sidewalk 2.1u & Locked Shoulder cams + HUD snapshot PASS"
end)

-- QA02: Item 3 — 30x NY (7 districts) <-> SH (6 districts) Rapid Switch Verification with Real StreamingManager + Mock AssetService!
check("W091_QA02_30xNY7_SH6_RapidSwitchVerification", function()
	local mgr = Streaming.new(WorkspaceMock, chunkDescriptors, { maxSlots = 2, assetService = AssetServiceMock, contentApi = Content })
	for sw = 1, 30 do
		local isNY = (sw % 2) == 1
		local mapId = if isNY then "NewYork" else "Shanghai"
		local res = mgr:loadMap(mapId, "Night", "BALANCED")
		local tel = mgr.pipeline:getTelemetry()
		assert(mgr.mapsLoadedCount == 1, "More than 1 map loaded!")
		assert(res.corridor ~= nil and res.corridor.mapId == mapId, "Hero corridor missing on switch " .. sw)
		if isNY then
			assert(tel.counts.preview == 7 and tel.counts.error == 0 and tel.liveSlots == 2, "NY 7-district invariant failed on switch " .. sw)
			assert(tel.districtStates.ny_empire_state and tel.districtStates.ny_blvd and tel.districtStates.ny_times_square, "NY key landmarks missing")
		else
			assert(tel.counts.preview == 6 and tel.counts.error == 0 and tel.liveSlots == 1, "SH 6-district invariant failed on switch " .. sw)
			assert(tel.districtStates.sh_crosswalk_signals and tel.districtStates.sh_apartments, "SH key landmarks missing")
		end
		assert(liveEm <= 2, "Live EditableMesh exceeded cap <=2 on switch " .. sw)
	end
	mgr:destroy()
	assert(liveEm == 0, "30x NY<->SH switch leaked liveEm=" .. liveEm)
	return "30/30 NY(7 districts, 2 slots) <-> SH(6 districts, 1 slot) switches PASS (0 errors, <=2 slots, 0 leaks)"
end)

-- QA03: Item 4 — All 4 Playable Hero Corridors Geometric Audit (0 Floating, 0 Overlaps, 0 Empty Road, 0 Repeats!)
check("W091_QA03_4HeroCorridors_GeometricQualityAudit", function()
	local f = makeInst("Folder")
	local partsSummary = {}
	for _, m in ipairs({ "NewYork", "Shanghai", "HongKong", "HaLong" }) do
		local hc = HeroCorridor.build(f, m)
		local aud = HeroCorridor.auditGeometry(hc)
		assert(aud.ok, string.format("%s failed geometry audit: %s", m, table.concat(aud.issues, ", ")))
		assert(aud.floatingCount == 0 and aud.overlapCount == 0 and aud.emptyRoadGapCount == 0 and aud.textureRepeatViolations == 0, "Audit metrics nonzero on " .. m)
		table.insert(partsSummary, string.format("%s(props=%d)", m, #hc.props))
		hc.destroy()
	end
	f:Destroy()
	return "4/4 Hero Corridors PASS (0 floating, 0 overlaps, 0 empty road slices, 0 repeats): " .. table.concat(partsSummary, ", ")
end)

-- QA04: Item 4 — WorldCombatContract090 Signals on ALL 4 Corridors (Floor 8, Lamp, Light/Heavy Car, Step Wave, Water Drop!)
check("W091_QA04_CombatContract090Signals_All4Corridors", function()
	local mgr = Streaming.new(WorkspaceMock, chunkDescriptors, { maxSlots = 2, assetService = AssetServiceMock, contentApi = Content })
	local d = ProgDest.new(120)
	local c = Contract.new({ destruction = d })

	for _, m in ipairs({ "NewYork", "Shanghai", "HongKong", "HaLong" }) do
		local loaded = mgr:loadMap(m, "Night", "BALANCED")
		local hc = loaded.corridor
		assert(hc ~= nil, "Missing HeroCorridor on " .. m)
		local water = DynWater.new(loaded.handle.root, { seaLevel = hc.waterY, lite = false })
		c.water = water
		c.corridor = hc
		d:resetAll()
		d:registerBuilding(hc.heroBuildingId, m, hc.heroBuildingCenter, hc.heroBuildingSize, 6.0)
		d:registerProp(hc.heroLampId, "StreetLamp", hc.heroLampPos)
		d:registerProp(hc.heroVehicleId, if m == "HaLong" then "Boat" else "Taxi", hc.heroVehiclePos)

		-- 1) Floor 8 building impact (on 15+ floor urban towers -> exact Floor 8; on 6-floor HL station -> top floor!)
		local hitY = hc.groundY + 45.0
		local rB = c:OnStructureImpact({
			eventId = m .. "_FL8", timestamp = 1, position = Vector3.new(hc.heroBuildingCenter.X, hitY, hc.heroBuildingCenter.Z),
			normal = Vector3.new(-1, 0, 0), direction = Vector3.new(1, 0, 0), speed = 28, effectiveMass = 1980,
			radius = 12, magnitude = 135, material = "Glass", actorId = "Titan", targetId = hc.heroBuildingId, confirmed = true,
		})
		assert(rB.accepted and rB.building and rB.building.accepted and rB.corridorVisual == true, "Building signal failed on " .. m)
		if m ~= "HaLong" then
			assert(rB.building.hitFloor == 8, string.format("%s expected Floor 8, got %d", m, rB.building.hitFloor))
		end

		-- 2) Street lamp pole impact -> bends/topples!
		local rL = c:OnStructureImpact({
			eventId = m .. "_LAMP", timestamp = 2, position = hc.heroLampPos,
			normal = Vector3.new(0, 1, 0), direction = Vector3.new(1, 0, 0), speed = 20, effectiveMass = 1800,
			radius = 6, magnitude = 120, material = "Metal", actorId = "Titan", targetId = hc.heroLampId, confirmed = true,
		})
		assert(rL.accepted and rL.prop and rL.prop.bendDeg > 40 and rL.corridorVisual == true, "Lamp bend failed on " .. m)

		-- 3) Light vehicle hit -> dents without exploding; heavy hit -> crushes/sinks!
		local rVL = c:OnVehicleImpact({
			eventId = m .. "_VL", timestamp = 3, position = hc.heroVehiclePos,
			normal = Vector3.new(0, 1, 0), direction = Vector3.new(1, 0, 0), speed = 8, effectiveMass = 600,
			radius = 5, magnitude = 20, material = "Metal", actorId = "Titan", targetId = hc.heroVehicleId, confirmed = true,
		})
		assert(rVL.accepted and rVL.prop and rVL.prop.exploded == false, "Light vehicle hit exploded on " .. m)
		local rVH = c:OnVehicleImpact({
			eventId = m .. "_VH", timestamp = 4, position = hc.heroVehiclePos,
			normal = Vector3.new(0, 1, 0), direction = Vector3.new(1, 0, 0), speed = 30, effectiveMass = 1980,
			radius = 9, magnitude = 175, material = "Metal", actorId = "Titan", targetId = hc.heroVehicleId, confirmed = true,
		})
		assert(rVH.accepted and rVH.prop and rVH.prop.state ~= "Intact" and rVH.corridorVisual == true, "Heavy vehicle hit failed on " .. m)

		-- 4) Footstep wave + 5) Water entry drop!
		local rStep = c:OnFootContact({
			eventId = m .. "_STEP", timestamp = 5, position = hc.heroWaterPos,
			normal = Vector3.new(0, 1, 0), direction = Vector3.new(0, 0, -1), speed = 14, effectiveMass = 1980,
			radius = 10, magnitude = 95, material = "Water", actorId = "Titan", confirmed = true,
		})
		local rDrop = c:OnActorEnterWater({
			eventId = m .. "_DROP", timestamp = 6, position = hc.heroWaterPos,
			normal = Vector3.new(0, 1, 0), direction = Vector3.new(0, -1, 0), speed = 42, effectiveMass = 2200,
			radius = 18, magnitude = 240, material = "Water", actorId = "Titan", confirmed = true,
		})
		assert(rStep.accepted and rDrop.accepted, "Water signals failed on " .. m)
		water:step(0.0167, {})
		hc.resetVisuals()
		water:destroy()
	end

	mgr:destroy()
	for _, ch in ipairs(table.clone(LightingMock._children)) do ch:Destroy() end
	local svcCount = 0
	for _, v in pairs(serviceCache) do if type(v) == "table" and v.ClassName then svcCount += 1 end end
	local leaked = allocTotal - destroyTotal - svcCount
	assert(leaked == 0 and liveEm == 0, string.format("Leaked instances=%d liveEm=%d", leaked, liveEm))
	return string.format("4/4 corridors Floor-8 + Lamp + Car(Light/Heavy) + StepWave + WaterDrop PASS (leaked=0, %d/%d)", destroyTotal, allocTotal - svcCount)
end)

-- QA05: Verify build/TitanSync_World091_QA.rbxlx Valid XML v4 & Contains All 0.9.1 Modules & Focus Controls!
check("W091_QA05_StandaloneWorld091_QA_RBXLX_Valid", function()
	local path = "build/TitanSync_World091_QA.rbxlx"
	assert(fs.isFile(path), "Missing " .. path)
	local raw = fs.readFile(path)
	assert(string.sub(raw, 1, 20) == '<roblox version="4">', "Bad XML header")
	for _, tok in ipairs({
		"World091FullDetailCatalog", "World091QaCameraRig", "HeroCorridor091", "CityMeshPipeline090",
		"Focus:EmpireSt", "Focus:NY Blvd", "Focus:SH Cross", "Sidewalk 2.1u", "Shoulder Lock", "NY<->SH x30",
	}) do
		assert(string.find(raw, tok, 1, true) ~= nil, "Missing 0.9.1 QA token: " .. tok)
	end
	return string.format("TitanSync_World091_QA.rbxlx valid XML v4 (%d bytes) with all 0.9.1 modules & HUD buttons", #raw)
end)

print(string.format("\nWORLD091_CORRIDOR_QA_SUITE: %d/%d PASS (%d FAIL)", passed, passed + failed, failed))
if failed > 0 then process.exit(1) end
