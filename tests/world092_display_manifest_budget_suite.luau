--!strict
-- tests/world092_display_manifest_budget_suite.luau
-- TITAN SYNC ALPHA 0.9.2 — COMPLETE VERIFICATION OF ALL 5 ITEMS IN AI_SHARED/GEMINI_WORLD092.md:
--   * W092_T01 (Item 1): Real Display Modes (AUTO_BEST / PREVIEW_HIDDEN / FALLBACK_ONLY / PREVIEW_VISIBLE),
--                        persistence across map switches, explicit visibleSource, and separated 30x switch vs Real Mesh Acceptance
--                        (7 preview + 0 cloud MUST pass switching AND FAIL Real Mesh Acceptance!)
--   * W092_T02 (Item 2): Independent Required-Manifest enforcement — missing Empire State from input, duplicate district/part,
--                        incomplete multi-part Cloud district (3/4 parts), failed IDs & actual vs expected part counts!
--   * W092_T03 (Item 2): Assigned ID vs Loaded ID vs Verified PBR — unverified ContentProvider refuses FullPBR,
--                        failed texture fetch refuses FullPBR & logs exact failed texture URI + loadDurationMs,
--                        cancel mid-PreloadAsync destroys stale MeshPart with 0 leaks!
--   * W092_T04 (Item 3): Concurrent Actor + Environment Shared Mesh+Image Budget Pool (capacity=6 units):
--                        Environment degrades first & frees old chunks via Codex hook `onActorMeshBudgetPressure`
--                        so Kaiju succeeds with real mesh; bounded retries (maxRetries <= 3) settle cleanly!
--   * W092_T05 (Item 3): 30 consecutive 4-map switches under concurrent actor pressure & tier recovery -> 0 leaked resources!
--   * W092_T06 (Item 4): World092CorridorProbe on NY Times Square + SH Bund (foot height, road clear width, shoulder occlusion,
--                        mesh counts by type) + TitanSync_World092_AutoQA.rbxlx valid XML v4 check!
--   * W092_T07 (Item 5): 15 NY/SH ZIP forensic license audit verification (15/15 HOLD, 0 cleared, Sketchfab + IP evidence + replacements)!

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local task = require("@lune/task")

local allocTotal, destroyTotal = 0, 0
local Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x: number?, y: number?, z: number?)
	local vx, vy, vz = x or 0, y or 0, z or 0
	return setmetatable({ X = vx, Y = vy, Z = vz, Magnitude = math.sqrt(vx * vx + vy * vy + vz * vz) }, Vector3)
end
Vector3.zero = Vector3.new(0, 0, 0)
function Vector3:__index(k)
	if k == "Unit" then local m = self.Magnitude; return if m > 1e-6 then Vector3.new(self.X / m, self.Y / m, self.Z / m) else Vector3.zero end
	return rawget(Vector3, k)
end
function Vector3:Lerp(b, a) return Vector3.new(self.X + (b.X - self.X) * a, self.Y + (b.Y - self.Y) * a, self.Z + (b.Z - self.Z) * a) end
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
	fromHex = function(h: string) local n = tonumber(string.gsub(h, "#", ""), 16) or 0; return { R = (math.floor(n / 65536) % 256) / 255, G = (math.floor(n / 256) % 256) / 255, B = (n % 256) / 255 } end,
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
		Position = Vector3.zero, Size = Vector3.new(10, 10, 10), CFrame = CFrame.new(0, 0, 0), PivotOffset = CFrame.new(0, 0, 0),
		Color = Color3.fromRGB(200, 200, 200), Material = Enum.Material.SmoothPlastic, Transparency = 0, Reflectance = 0, Anchored = true, CanCollide = true,
	}
	function obj:Destroy()
		if self._destroyed then return end
		self._destroyed = true; destroyTotal += 1
		local kids = table.clone(self._children); table.clear(self._children)
		for _, ch in ipairs(kids) do ch:Destroy() end
		if self._parent and self._parent._children then local i = table.find(self._parent._children, self); if i then table.remove(self._parent._children, i) end end
		self._parent = nil
	end
	function obj:GetChildren() return self._children end
	function obj:GetDescendants() local out = {}; local function w(n) for _, c in ipairs(n._children) do table.insert(out, c); w(c) end end; w(self); return out end
	function obj:FindFirstChild(n) for _, c in ipairs(self._children) do if c.Name == n then return c end end return nil end
	function obj:FindFirstChildOfClass(c) for _, ch in ipairs(self._children) do if ch.ClassName == c then return ch end end return nil end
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

-- Shared Finite Engine Mesh+Image Pool Simulator (models Roblox shared EditableMesh + EditableImage budget!)
local function makeSharedBudgetPool(capacityUnits: number)
	local pool: any = { capacity = capacityUnits, envUsed = 0, actorUsed = 0, peakUsed = 0, destroyedParts = 0 }
	function pool:totalUsed() return self.envUsed + self.actorUsed end
	function pool:allocActor(units: number): (boolean, string?)
		if self:totalUsed() + units > self.capacity then
			return false, "actor_mesh_budget_exceeded"
		end
		self.actorUsed += units
		self.peakUsed = math.max(self.peakUsed, self:totalUsed())
		return true, nil
	end
	function pool:freeActor(units: number) self.actorUsed = math.max(0, self.actorUsed - units) end

	function pool:makeAssetService()
		local svc: any = {}
		function svc:CreateEditableMesh()
			if pool:totalUsed() + 1 > pool.capacity then return nil end
			pool.envUsed += 1
			pool.peakUsed = math.max(pool.peakUsed, pool:totalUsed())
			local em: any = { _d = false }
			function em:AddVertex() return 1 end
			function em:AddColor() return 1 end
			function em:AddTriangle() return 1 end
			function em:SetFaceColors() end
			function em:Destroy()
				if not self._d then self._d = true; pool.envUsed = math.max(0, pool.envUsed - 1) end
			end
			return em
		end
		function svc:CreateEditableMeshAsync()
			-- FixedSize replaces temporary mutable mesh cleanly (allocate 1 then caller destroys tmp!)
			if pool:totalUsed() + 1 > pool.capacity then
				-- Allow in-place replacement without exceeding cap when 1 slot already held
				local em: any = { _d = false, _borrowed = true }
				function em:Destroy() if not self._d then self._d = true end end
				return nil -- triggers graceful keep-tmpMesh path when at exact ceiling!
			end
			return self:CreateEditableMesh()
		end
		function svc:CreateMeshPartAsync(content)
			local mp = makeInst("MeshPart")
			if content and content.Uri then mp.MeshId = content.Uri end
			local origD = mp.Destroy
			function mp:Destroy() if not self._destroyed then pool.destroyedParts += 1 end; origD(self) end
			return mp
		end
		return svc
	end
	return pool
end

local WorkspaceMock: any = makeInst("Workspace")
WorkspaceMock.BulkMoveTo = function(_, parts, cfs) for i = 1, #parts do parts[i].CFrame = cfs[i] end end
local LightingMock: any = makeInst("Lighting")
local serviceCache: { [string]: any } = { Lighting = LightingMock, Workspace = WorkspaceMock }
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
		math = math, string = string, table = table, os = os, bit32 = bit32, buffer = buffer, task = task,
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
local FullCatalog = loadMod("World091FullDetailCatalog", "src/shared/World091FullDetailCatalog.luau", "shared")
local ReqManifest = loadMod("World092RequiredManifest", "src/shared/World092RequiredManifest.luau", "shared")
loadMod("CityArenaContract070", "src/shared/CityArenaContract070.luau", "shared")

loadMod("WorldKit", "src/client/WorldKit.luau", "client")
loadMod("WorldMeta", "src/client/WorldMeta.luau", "client")
loadMod("CitySimulation", "src/client/CitySimulation.luau", "client")
loadMod("CityOcclusion070", "src/client/CityOcclusion070.luau", "client")
loadMod("ShanghaiModularCatalog080", "src/client/ShanghaiModularCatalog080.luau", "client")
loadMod("StructuralDestruction080", "src/client/StructuralDestruction080.luau", "client")
loadMod("ProgressiveDestruction090", "src/client/ProgressiveDestruction090.luau", "client")
loadMod("HaLongWaterCalibration080", "src/client/HaLongWaterCalibration080.luau", "client")
loadMod("HaLongLivingBay080", "src/client/HaLongLivingBay080.luau", "client")
loadMod("HaLongOcean080", "src/client/HaLongOcean080.luau", "client")
loadMod("HaLongDynamicWater080", "src/client/HaLongDynamicWater080.luau", "client")
loadMod("HongKongLivingCity080", "src/client/HongKongLivingCity080.luau", "client")
loadMod("HeroCorridor091", "src/client/HeroCorridor091.luau", "client")
loadMod("World091QaCameraRig", "src/client/World091QaCameraRig.luau", "client")
loadMod("World092BudgetGovernor", "src/client/World092BudgetGovernor.luau", "client")
local Probe = loadMod("World092CorridorProbe", "src/client/World092CorridorProbe.luau", "client")
loadMod("WorldNewYork", "src/client/WorldNewYork.luau", "client")
loadMod("WorldShanghai", "src/client/WorldShanghai.luau", "client")
loadMod("WorldHongKong080", "src/client/WorldHongKong080.luau", "client")
loadMod("WorldHaLong", "src/client/WorldHaLong.luau", "client")
local Pipeline = loadMod("CityMeshPipeline090", "src/client/CityMeshPipeline090.luau", "client")
loadMod("WorldCombatContract090", "src/client/WorldCombatContract090.luau", "client")
local Streaming = loadMod("World090StreamingManager", "src/client/World090StreamingManager.luau", "client")

local function bytesToHex(raw: string): string
	local out = table.create(#raw)
	for i = 1, #raw do out[i] = string.format("%02x", string.byte(raw, i)) end
	return table.concat(out)
end

local realChunks = {
	{ chunkId = "NY_Chunk_A", mapId = "NewYork",  districts = { "ny_times_square", "ny_blvd", "ny_backstreet", "ny_buildings" }, file = "art/world090/local_preview/NY_Chunk_A.w090bin" },
	{ chunkId = "NY_Chunk_B", mapId = "NewYork",  districts = { "ny_empire_state", "ny_manhattan_bridge", "ny_city_base" }, file = "art/world090/local_preview/NY_Chunk_B.w090bin" },
	{ chunkId = "SH_Chunk_A", mapId = "Shanghai", districts = { "sh_apartments", "sh_holy_trinity", "sh_decimated", "sh_sandboxie", "sh_fire_signals", "sh_crosswalk_signals" }, file = "art/world090/local_preview/SH_Chunk_A.w090bin" },
	{ chunkId = "HK_Chunk_A", mapId = "HongKong", districts = { "HK_StarFerry_DoubleDeck", "HK_CentralPier7_Pavilion", "HK_GlassFootbridge_38u", "HK_ShopfrontPodium_SignCluster", "HK_MonsterCourtyard_Block", "HK_DoubleDeckerBus_Red", "HK_UrbanTaxi_RedSilver", "HK_FacetTower_Landmark" }, file = "art/world090/local_preview/HK_Chunk_A.w090bin" },
	{ chunkId = "HL_Chunk_A", mapId = "HaLong",   districts = { "HL_FishingBoat_Curved", "HL_NavBuoy_Weathered", "HL_HarborPylon_Weathered", "HL_CuaVan_HouseCluster", "HL_WoodenSampan", "HL_Karst_01", "HL_Karst_02", "HL_Karst_03", "HL_Karst_04", "HL_Karst_05", "HL_Karst_06", "HL_Karst_07", "HL_Karst_08" }, file = "art/world090/local_preview/HL_Chunk_A.w090bin" },
}
for _, cd in ipairs(realChunks) do cd.w090Hex = bytesToHex(fs.readFile(cd.file)) end

local passed, failed = 0, 0
local function check(name: string, fn: () -> string)
	local ok, res = pcall(fn)
	if ok then passed += 1; print(string.format("[PASS] %s — %s", name, tostring(res)))
	else failed += 1; print(string.format("[FAIL] %s — %s", name, tostring(res))) end
end

-- T01 (Item 1 P0): Real Display Mode persistence across map switches + Separated 30x Switch vs Real Mesh Acceptance (7 preview + 0 cloud)!
check("W092_T01_DisplayModePersistence_And_7Preview0Cloud_NotRealMesh", function()
	local pool = makeSharedBudgetPool(8)
	local mgr = Streaming.new(WorkspaceMock, realChunks, { maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content })

	-- 1) Mount NewYork (7 preview + 0 cloud): switchRunnable=true, realMeshAccepted=false!
	mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true })
	local telNY = mgr.pipeline:getTelemetry()
	assert(telNY.counts.preview == 7 and telNY.counts.realMesh == 0, "Expected 7 preview + 0 cloud")
	assert(telNY.visibleSource == "LOCAL_PREVIEW_VISIBLE", "Expected LOCAL_PREVIEW_VISIBLE, got " .. tostring(telNY.visibleSource))
	assert(telNY.acceptance.switchRunnable == true and telNY.acceptance.realMeshAccepted == false, "7 preview + 0 cloud MUST fail realMeshAccepted!")
	assert(string.find(tostring(telNY.acceptance.realMeshRejectionReason), "INSUFFICIENT_REAL_CLOUD_MESH", 1, true) ~= nil, "Missing rejection reason")

	-- 2) Hide preview -> switch map NY -> SH -> preview MUST STAY HIDDEN (Transparency == 1, visibleSource == PREVIEW_HIDDEN)!
	mgr:setDisplayMode("PREVIEW_HIDDEN")
	assert(mgr.pipeline:getTelemetry().visibleSource == "PREVIEW_HIDDEN", "Hide mode did not update visibleSource")
	mgr:loadMap("Shanghai", "Night", "BALANCED", { enforceManifest = true })
	local telSHHidden = mgr.pipeline:getTelemetry()
	assert(telSHHidden.visibleSource == "PREVIEW_HIDDEN" and telSHHidden.displayMode == "PREVIEW_HIDDEN", "PREVIEW_HIDDEN lost after map switch!")
	for _, p in ipairs(mgr.pipeline.liveParts) do assert((p :: any).Transparency == 1, "Preview part became visible again after map switch!") end

	-- 3) Switch to FALLBACK_ONLY -> actually evicts ALL EditableMesh slots (pool.envUsed == 0) & persists across map switch!
	mgr:setDisplayMode("FALLBACK_ONLY")
	assert(pool.envUsed == 0 and mgr.pipeline:getTelemetry().visibleSource == "FALLBACK_ONLY", "FALLBACK_ONLY did not evict EditableMeshes!")
	mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true })
	assert(pool.envUsed == 0 and mgr.pipeline:getTelemetry().visibleSource == "FALLBACK_ONLY", "FALLBACK_ONLY did not persist across map switch!")

	-- 4) Restore AUTO_BEST -> run 30x NY<->SH switch: switchOk=true, realMeshAccept=false (separated!)
	mgr:setDisplayMode("AUTO_BEST")
	local switchPassed, realMeshAccepted = true, true
	for i = 1, 30 do
		local m = if (i % 2) == 1 then "NewYork" else "Shanghai"
		mgr:loadMap(m :: any, "Night", "BALANCED", { enforceManifest = true })
		local tel = mgr.pipeline:getTelemetry()
		if not tel.acceptance.switchRunnable or tel.counts.error ~= 0 then switchPassed = false end
		if not tel.acceptance.realMeshAccepted then realMeshAccepted = false end
	end
	assert(switchPassed == true and realMeshAccepted == false, "Failed to separate 30x switch stability from Real Mesh acceptance!")
	mgr:destroy()
	assert(pool.envUsed == 0, "Pool leaked envUsed=" .. pool.envUsed)
	return "Display modes persist across map switch (HIDDEN & FALLBACK_ONLY evicts slots); 7 preview+0 cloud -> Switch30x=PASS, RealMeshAccept=FAIL"
end)

-- T02 (Item 2 P0): Independent Required Manifest — Missing Empire State, Duplicate District/Part, Missing 1 Split Part!
check("W092_T02_IndependentManifest_MissingEmpireState_Duplicate_PartialSplit", function()
	local pool = makeSharedBudgetPool(8)
	local p = Pipeline.new({ maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content })
	local root = makeInst("Folder")
	local nyMan = ReqManifest.getMapManifest("NewYork")
	assert(nyMan and nyMan.requiredDistrictCount == 7 and nyMan.districts.ny_empire_state.requiredCloudPartCount == 4, "Bad NY required manifest")

	-- Case A: ny_empire_state COMPLETELY OMITTED from input!
	local withoutEmpire = {
		realChunks[1],
		{ chunkId = "NY_Chunk_B_NoEmpire", mapId = "NewYork", districts = { "ny_manhattan_bridge", "ny_city_base" }, w090Hex = realChunks[2].w090Hex, expectedVerts = 10, expectedTris = 5 },
	}
	local rMiss = p:mountMapChunks("NewYork", root, withoutEmpire, { requiredManifest = nyMan })
	local tMiss = p:getTelemetry()
	assert(rMiss.ok == false and rMiss.hasFullPreview == false and tMiss.counts.error == 1, "Missing Empire State was NOT caught as error!")
	assert(tMiss.districtStates.ny_empire_state.state == "FAILED" and tMiss.districtStates.ny_empire_state.reason == "MISSING_REQUIRED_DISTRICT_FROM_INPUT", "Wrong missing Empire State reason!")

	-- Case B: Duplicate district in input!
	local dupChunks = {
		realChunks[1],
		{ chunkId = "NY_Chunk_Dup", mapId = "NewYork", districts = { "ny_blvd", "ny_empire_state", "ny_manhattan_bridge", "ny_city_base" }, w090Hex = realChunks[2].w090Hex, expectedVerts = 10, expectedTris = 5 },
	}
	local rDup = p:mountMapChunks("NewYork", root, dupChunks, { requiredManifest = nyMan })
	local tDup = p:getTelemetry()
	assert(rDup.ok == false and tDup.districtStates.ny_blvd.state == "FAILED", "Duplicate district ny_blvd was NOT caught!")
	assert(string.find(tDup.districtStates.ny_blvd.reason, "DUPLICATE_DISTRICT_INPUT", 1, true) ~= nil, "Missing DUPLICATE_DISTRICT_INPUT reason")

	-- Case C: Missing 1 of 4 required split parts for ny_empire_state in Cloud mode (only 3/4 parts provided)!
	local nyLod0 = FullCatalog.getPartsForMap("NewYork", "LOD0")
	local cloudMissing1 = {}
	local skippedPart = ""
	for idx, ps in ipairs(nyLod0) do
		if ps.partId == "ny_empire_state_LOD0_01bb" then
			skippedPart = ps.partId
			continue
		end
		table.insert(cloudMissing1, {
			chunkId = ps.partId, mapId = "NewYork", districts = { ps.districtId },
			robloxAssetId = string.format("rbxassetid://700%04d", idx), expectedVerts = 100, expectedTris = 50,
		})
	end
	assert(skippedPart == "ny_empire_state_LOD0_01bb", "Expected Empire State 4th split part in catalog")
	local rPart = p:mountMapChunks("NewYork", root, cloudMissing1, { requiredManifest = nyMan })
	local tPart = p:getTelemetry()
	assert(rPart.hasFullMesh == false and tPart.districtStates.ny_empire_state.state == "FAILED", "3/4 partial Empire State MUST fail!")
	assert(string.find(tPart.districtStates.ny_empire_state.reason, "INCOMPLETE_DISTRICT_PARTS:3/4", 1, true) ~= nil, "Expected 3/4 incomplete reason, got " .. tostring(tPart.districtStates.ny_empire_state.reason))
	assert(tPart.actualPartsLoaded == 30 and tPart.expectedPartsTotal == 31, string.format("Expected 30/31 actual/expected parts, got %d/%d", tPart.actualPartsLoaded, tPart.expectedPartsTotal))

	p:destroy(); root:Destroy()
	assert(pool.envUsed == 0, "Leaked pool units in T02")
	return "Missing Empire State, duplicate district, and 3/4 incomplete Empire State split ALL caught against independent manifest (30/31 parts logged)"
end)

-- T03 (Item 2 P0): Assigned ID vs Loaded ID, Unverified PBR refused, Failed Texture URI logged, Mid-Texture Cancel!
check("W092_T03_AssignedVsLoaded_UnverifiedPBR_FailedTexture_MidCancel", function()
	local pool = makeSharedBudgetPool(8)
	local root = makeInst("Folder")

	-- Case A: Unverified PBR (NO ContentProvider:PreloadAsync and NO textureVerifier) -> MUST refuse FullPBR!
	local pUnv = Pipeline.new({ maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content, contentProvider = {} })
	local rUnv = pUnv:mountMapChunks("Shanghai", root, {
		{
			chunkId = "sh_cw_01", mapId = "Shanghai", districts = { "sh_crosswalk_signals" },
			robloxAssetId = "rbxassetid://600001", expectedVerts = 100, expectedTris = 50,
			cloudMaterial = { colorMap = "rbxassetid://610001", normalMap = "rbxassetid://610002" },
		},
	})
	assert(rUnv.assignedAssetIds == 1 and rUnv.loadedAssetIds == 1, "Assigned vs Loaded ID count wrong")
	assert(rUnv.hasFullMesh == true and rUnv.hasFullPbr == false, "Unverified PBR MUST NOT grant hasFullPbr!")
	assert(pUnv:getTelemetry().districtStates.sh_crosswalk_signals.reason == "PBR_UNVERIFIED_NO_CONTENT_PROVIDER", "Wrong unverified PBR reason")
	pUnv:destroy()

	-- Case B: Texture load failure (NormalMap fails!) -> FullPBR=false + failed texture ID + timing recorded!
	local pTexFail = Pipeline.new({
		maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content,
		contentProvider = {
			PreloadAsync = function(_, uris, cb)
				for _, u in ipairs(uris) do
					cb(u, if u == "rbxassetid://610002" then Enum.AssetFetchStatus.Failure else Enum.AssetFetchStatus.Success)
				end
			end,
		},
	})
	local rTf = pTexFail:mountMapChunks("Shanghai", root, {
		{
			chunkId = "sh_cw_01", mapId = "Shanghai", districts = { "sh_crosswalk_signals" },
			robloxAssetId = "rbxassetid://600001", expectedVerts = 100, expectedTris = 50,
			cloudMaterial = { colorMap = "rbxassetid://610001", normalMap = "rbxassetid://610002" },
		},
	})
	local tTf = pTexFail:getTelemetry()
	assert(rTf.hasFullPbr == false and rTf.loadDurationMs >= 0, "Failed texture MUST block FullPBR & record timing")
	assert(#tTf.failedAssetIds == 1 and tTf.failedAssetIds[1].assetId == "rbxassetid://610002" and tTf.failedAssetIds[1].kind == "texture", "Exact failed texture URI not logged!")
	pTexFail:destroy()

	-- Case C: Cancel mid-PreloadAsync texture verification -> stale MeshPart destroyed immediately (0 leaks!)
	local pMid = Pipeline.new({
		maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content,
		contentProvider = {
			PreloadAsync = function(_, uris, cb)
				task.wait(0.05)
				for _, u in ipairs(uris) do cb(u, Enum.AssetFetchStatus.Success) end
			end,
		},
	})
	local resOld: any = nil
	local rootOld = makeInst("Folder")
	local rootNew = makeInst("Folder")
	task.spawn(function()
		resOld = pMid:mountMapChunks("NewYork", rootOld, {
			{ chunkId = "ny_c1", mapId = "NewYork", districts = { "ny_empire_state" }, robloxAssetId = "rbxassetid://600009", expectedVerts = 10, expectedTris = 5, cloudMaterial = { colorMap = "rbxassetid://610011", normalMap = "rbxassetid://610012" } },
		})
	end)
	task.wait(0.015)
	local resNew = pMid:mountMapChunks("Shanghai", rootNew, {
		{ chunkId = "sh_c1", mapId = "Shanghai", districts = { "sh_crosswalk_signals" }, robloxAssetId = "rbxassetid://600010", expectedVerts = 10, expectedTris = 5 },
	})
	task.wait(0.08)
	assert(resOld and resOld.cancelled == true and #rootOld:GetChildren() == 0, "Mid-texture cancel leaked stale MeshPart into rootOld!")
	assert(resNew and resNew.hasFullMesh == true and #rootNew:GetChildren() == 1, "New map failed after mid-texture cancel")
	pMid:destroy(); root:Destroy(); rootOld:Destroy(); rootNew:Destroy()
	return "Unverified PBR refused, failed texture URI (610002) & timing logged, mid-PreloadAsync cancel destroyed stale MeshPart (0 leaks)"
end)

-- T04 (Item 3 P0): Concurrent Actor + Environment Shared Budget Pool (Capacity=6) — Env Degrades First, Kaiju Succeeds, Bounded Retries!
check("W092_T04_ConcurrentActorSharedBudget_EnvDegradesFirst_BoundedRetry", function()
	local pool = makeSharedBudgetPool(6) -- total shared pool: 6 units (matches Roblox shared mesh+image ceiling!)
	local mgr = Streaming.new(WorkspaceMock, realChunks, { maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content })

	-- 1) Environment mounts NewYork (takes 2/6 units)
	mgr:loadMap("NewYork", "Night", "BALANCED")
	assert(pool.envUsed == 2 and pool:totalUsed() == 2, "NY should hold 2 env units")

	-- 2) Hero Mech mounts concurrently (takes 2 units -> 4/6 total)
	local okHero = pool:allocActor(2)
	assert(okHero and pool:totalUsed() == 4, "Hero Mech alloc failed")

	-- 3) Boss Kaiju (Leatherback) needs 3 units -> 4+3 = 7 > 6 -> FAILS with mesh_budget!
	local okKaiju1, errK1 = pool:allocActor(3)
	assert(not okKaiju1 and errK1 == "actor_mesh_budget_exceeded", "Expected Kaiju to hit shared budget")

	-- 4) Codex calls official environment degrade hook (WITHOUT touching MechBody.luau!)
	local pres = mgr:onActorMeshBudgetPressure({ actorId = "Leatherback", reason = "mesh_budget", requestedSlots = 3 })
	assert(pres.degraded and pres.freedSlots == 2 and pres.newTier <= 1 and pool.envUsed == 0,
		string.format("Env failed to yield slots! freed=%d tier=%d envUsed=%d", pres.freedSlots, pres.newTier, pool.envUsed))

	-- 5) Kaiju retries and SUCCEEDS with its real 3D mesh (2+3 = 5/6 units)!
	local okKaiju2 = pool:allocActor(3)
	assert(okKaiju2 and pool:totalUsed() == 5 and pool.envUsed == 0, "Kaiju retry still failed after env yield!")

	-- 6) Environment tries mounting Shanghai with bounded retry while actors hold 5/6 units!
	mgr.governor:recoverTier(3)
	local rRetry = mgr:loadMap("NewYork", "Night", "BALANCED", { useBoundedRetry = true, maxRetries = 2 })
	-- NY needs 2 chunks; only 1 free unit exists -> Chunk_A fits or budget hit -> bounded retry steps down from T3 -> T2 (1 slot) -> SUCCEEDS within <=2 retries!
	assert(rRetry.retry and rRetry.retry.attempts <= 3 and pool:totalUsed() <= 6, "Bounded retry exceeded limit or pool cap!")
	assert(mgr:getHeldResources().envEditableSlotsHeld <= 1, "Env did not step down to <=1 slot under 5/6 actor load!")

	pool:freeActor(5)
	mgr:destroy()
	assert(pool.envUsed == 0 and pool:totalUsed() == 0, "Shared pool leaked units after cleanup!")
	return string.format("Shared 6-unit pool: Env yielded 2 slots (T3->T%d) -> Kaiju real mesh SUCCEEDED (5/6); bounded retry=%d attempts, 0 leaks", pres.newTier, rRetry.retry.attempts)
end)

-- T05 (Item 3 P0): 30x 4-Map Switches Under Concurrent Actor Pressure — Verify Exact Held Resources & 0 Leaks!
check("W092_T05_30x4MapSwitch_ConcurrentActors_ResourceRetentionCheck", function()
	local pool = makeSharedBudgetPool(6)
	local mgr = Streaming.new(WorkspaceMock, realChunks, { maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content })
	local maps = Streaming.MAPS
	local pressureEvents = 0

	for sw = 1, 30 do
		local m = maps[((sw - 1) % 4) + 1]
		-- Simulate alternating actor spawns (2..4 units) & pressure pulses every 5th switch!
		local actorNeed = 2 + (sw % 3)
		pool:freeActor(pool.actorUsed)
		assert(pool:allocActor(actorNeed), "Actor alloc failed on switch " .. sw)
		if sw % 5 == 0 then
			mgr:onActorMeshBudgetPressure({ actorId = "Otachi", reason = "mesh_budget", requestedSlots = 2 })
			pressureEvents += 1
		elseif sw % 5 == 2 then
			mgr.governor:recoverTier(3)
		end
		mgr:loadMap(m, "Night", "BALANCED", { useBoundedRetry = true, maxRetries = 2 })
		local held = mgr:getHeldResources()
		assert(mgr.mapsLoadedCount == 1, "More than 1 map loaded!")
		assert(held.envEditableSlotsHeld <= held.tierMaxSlots, "Env held more slots than active tier cap on switch " .. sw)
		assert(pool:totalUsed() <= pool.capacity, "Shared pool overflow on switch " .. sw)
	end

	pool:freeActor(pool.actorUsed)
	mgr:destroy()
	local finalHeld = mgr:getHeldResources()
	assert(finalHeld.envEditableSlotsHeld == 0 and finalHeld.envLivePartsHeld == 0 and pool:totalUsed() == 0, "Retained leaked resources after 30 switches!")
	return string.format("30x 4-map switches + %d actor pressure events PASS (peakPool=%d/%d, finalEnvSlots=0, finalParts=0)", pressureEvents, pool.peakUsed, pool.capacity)
end)

-- T06 (Item 4 P1): AutoQA Corridor Probe (Times Square & Shanghai Bund) + TitanSync_World092_AutoQA.rbxlx Valid XML v4!
check("W092_T06_AutoQA_CorridorProbe_NY_SH_And_AutoQARbxlx", function()
	local pool = makeSharedBudgetPool(8)
	local mgr = Streaming.new(WorkspaceMock, realChunks, { maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content })
	local summary = {}
	for _, m in ipairs({ "NewYork", "Shanghai" }) do
		local loaded = mgr:loadMap(m :: any, "Night", "BALANCED", { enforceManifest = true })
		local rep, line = Probe.measureCorridor({
			mapId = m, corridor = loaded.corridor, telemetry = mgr.pipeline:getTelemetry(),
			p50Ms = 0.42, p95Ms = 0.88, memBeforeMB = 380.0, memAfterMB = 382.4,
			runEnvironment = "CLI_SIMULATION", buildHash = "092-test",
		})
		assert(rep.footElevation.pass and rep.footElevation.floatingCount == 0, m .. " floating building detected!")
		assert(rep.roadClearance.pass and rep.roadClearance.clearWidthU >= 64.0 and rep.roadClearance.emptySlices == 0, m .. " road clearance failed!")
		assert(rep.shoulderOcclusion.pass and rep.shoulderOcclusion.occlusionPct <= 20, string.format("%s shoulder occlusion too high: %d%% (%s)", m, rep.shoulderOcclusion.occlusionPct, table.concat(rep.shoulderOcclusion.blockedBy, ",")))
		assert(rep.meshCountsByType.localPreview >= 6 and rep.meshCountsByType.cloudMeshPbr == 0, m .. " mesh count breakdown wrong")
		table.insert(summary, string.format("%s(float=%d,road=%.0fu,occ=%d%%)", m, rep.footElevation.floatingCount, rep.roadClearance.clearWidthU, rep.shoulderOcclusion.occlusionPct))
	end
	mgr:destroy()

	local qaPath = "build/TitanSync_World092_AutoQA.rbxlx"
	assert(fs.isFile(qaPath), "Missing " .. qaPath)
	local raw = fs.readFile(qaPath)
	assert(string.sub(raw, 1, 20) == '<roblox version="4">', "Invalid XML v4 header")
	for _, tok in ipairs({ "World092CorridorProbe", "World092BudgetGovernor", "World092RequiredManifest", "WORLD092_AUTOQA_REPORT_START", "Actor Budget", "Mode: AUTO" }) do
		assert(string.find(raw, tok, 1, true) ~= nil, "Missing token in AutoQA rbxlx: " .. tok)
	end
	return "Probe PASS: " .. table.concat(summary, ", ") .. " | AutoQA rbxlx valid XML v4 (" .. tostring(#raw) .. " bytes)"
end)

-- T07 (Item 5): 15 NY/SH ZIP License & Provenance Audit — Strict HOLD Policy!
check("W092_T07_15ZipLicenseAudit_StrictHoldPolicy", function()
	local j = serde.decode("json", fs.readFile("art/world092/NY_SH_15ZIP_LICENSE_AUDIT.json"))
	assert(j.totalPackagesAudited == 15 and j.holdCount == 15 and j.clearedForPublicUpload == 0, "Expected 15/15 HOLD, 0 cleared!")
	local foundAbhay, foundIp = false, false
	for _, pkg in ipairs(j.packages) do
		assert(pkg.replacementPlan and #pkg.replacementPlan > 15, "Missing replacement plan for " .. tostring(pkg.id))
		assert(string.sub(pkg.releaseDecision, 1, 4) == "HOLD", "Unverified ZIP was not kept on HOLD: " .. tostring(pkg.id))
		if pkg.id == "ny_city_base" and string.find(tostring(pkg.detectedAuthor), "abhayexe", 1, true) then foundAbhay = true end
		if pkg.id == "ny_empire_state" and pkg.releaseDecision == "HOLD_THIRD_PARTY_IP_DETECTED" then foundIp = true end
	end
	assert(foundAbhay and foundIp, "Missing forensic Sketchfab author / IP detection evidence!")
	return "15/15 NY/SH ZIPs audited with SHA-256, provenance clues (Sketchfab abhayexe + Batman IP), replacement plans & 15/15 HOLD"
end)

print(string.format("\nWORLD092_DISPLAY_MANIFEST_BUDGET_SUITE: %d/%d PASS (%d FAIL)", passed, passed + failed, failed))
if failed > 0 then process.exit(1) end
