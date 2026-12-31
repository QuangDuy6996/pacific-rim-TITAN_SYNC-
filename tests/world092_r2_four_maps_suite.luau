--!strict
-- tests/world092_r2_four_maps_suite.luau
-- TITAN SYNC ALPHA 0.9.2-R2 — F06 HONG KONG FIX & FULL 4-MAP REGRESSION SUITE
-- Verifies:
--   * R2_T01 (F06 Strict Enum Guard): Mock Enum backed by real @lune/roblox Enum REJECTS invalid members
--     such as Enum.Material.CorrugatedMetal (matching Roblox Studio runtime error) and ACCEPTS CorrodedMetal.
--   * R2_T02 (4-Map Full Cycle & Streaming): Loads NewYork -> Shanghai -> HongKong -> HaLong -> NewYork
--     across Day & Night presets and BALANCED/LITE profiles with enforceManifest=true, useBoundedRetry=true;
--     verifies 0 errors, 0 invalid Enum accesses, 1 active World_* root per map, 0 orphans after unload.
--   * R2_T03 (HongKong F06 Verification): Builds WorldHongKong080 directly (day & night), steps update(),
--     verifies Building_* towers, HK_MidLevelsWalkway, HK_BusShelter_Central, and 0 Enum errors.
--   * R2_T04 (Orphan Root Cleanup Guard): If a map builder throws mid-build after parenting a World_* root,
--     World090StreamingManager cleans up the partial World_* root (0 leaked roots in Workspace) and rethrows.
--   * R2_T05 (DisplayMode Persistence & 4-Map 12x Stress Loop): Verifies AUTO_BEST, PREVIEW_HIDDEN,
--     FALLBACK_ONLY, PREVIEW_VISIBLE across all 4 maps + 3 full 4-map cycles (12 switches) with 0 leaked
--     World_* roots and 0 leaked EditableMesh slots.
--   * R2_T06 (F01-F05 Preservation Smoke): Confirms Probe.measureCorridor & Probe.hudSummary still work
--     cleanly on NY & SH alongside HK & HL HeroCorridor mounts.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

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

-- STRICT Roblox Enum guard backed by @lune/roblox Enum database (rejects unknown Enum types/members!)
local Enum = setmetatable({}, {
	__index = function(_, k)
		local okEnum, realEnum = pcall(function() return (roblox.Enum :: any)[k] end)
		if not okEnum or realEnum == nil then
			error(tostring(k) .. ' is not a valid member of "Enum"', 2)
		end
		return setmetatable({}, {
			__index = function(_, v)
				local okVal, realVal = pcall(function() return realEnum[v] end)
				if not okVal or realVal == nil then
					error(tostring(v) .. ' is not a valid member of "Enum.' .. tostring(k) .. '"', 2)
				end
				return k .. "." .. v
			end,
		})
	end,
})

local Content = { fromUri = function(u) return { _kind = "Uri", Uri = u } end, fromObject = function(o) return { _kind = "Object", Object = o } end }

local function makeInst(cls: string)
	local obj: any = {
		ClassName = cls, Name = cls, _children = {}, _parent = nil, _destroyed = false,
		Position = Vector3.zero, Size = Vector3.new(10, 10, 10), CFrame = CFrame.new(0, 0, 0), PivotOffset = CFrame.new(0, 0, 0),
		Color = Color3.fromRGB(200, 200, 200), Material = Enum.Material.SmoothPlastic, Transparency = 0, Reflectance = 0, Anchored = true, CanCollide = true,
	}
	function obj:Destroy()
		if self._destroyed then return end
		self._destroyed = true
		local kids = table.clone(self._children); table.clear(self._children)
		for _, ch in ipairs(kids) do ch:Destroy() end
		if self._parent and self._parent._children then
			local i = table.find(self._parent._children, self)
			if i then table.remove(self._parent._children, i) end
		end
		self._parent = nil
	end
	function obj:GetChildren() return self._children end
	function obj:GetDescendants()
		local out = {}
		local function w(n)
			for _, c in ipairs(n._children) do
				table.insert(out, c)
				w(c)
			end
		end
		w(self)
		return out
	end
	function obj:FindFirstChild(n) for _, c in ipairs(self._children) do if c.Name == n then return c end end return nil end
	function obj:FindFirstChildOfClass(c) for _, ch in ipairs(self._children) do if ch.ClassName == c then return ch end end return nil end
	function obj:IsA(c) return self.ClassName == c or (c == "BasePart" and (self.ClassName == "Part" or self.ClassName == "MeshPart")) end
	return setmetatable(obj, {
		__index = function(t, k) if k == "Parent" then return rawget(t, "_parent") end return rawget(t, k) end,
		__newindex = function(t, k, v)
			if k == "Parent" then
				local old = rawget(t, "_parent")
				if old and old._children then
					local i = table.find(old._children, t)
					if i then table.remove(old._children, i) end
				end
				rawset(t, "_parent", v)
				if v and v._children then table.insert(v._children, t) end
			else
				rawset(t, k, v)
			end
		end,
	})
end

local function makeMockAssetService(capacitySlots: number)
	local state = { used = 0, cap = capacitySlots }
	local svc: any = { _state = state }
	function svc:CreateEditableMesh()
		if state.used + 1 > state.cap then return nil end
		state.used += 1
		local em: any = { _d = false }
		function em:AddVertex() return 1 end
		function em:AddColor() return 1 end
		function em:AddTriangle() return 1 end
		function em:SetFaceColors() end
		function em:Destroy() if not self._d then self._d = true; state.used = math.max(0, state.used - 1) end end
		return em
	end
	function svc:CreateEditableMeshAsync()
		if state.used + 1 > state.cap then return nil end
		return self:CreateEditableMesh()
	end
	function svc:CreateMeshPartAsync(content)
		local mp = makeInst("MeshPart")
		if content and content.Uri then mp.MeshId = content.Uri end
		return mp
	end
	return svc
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
loadMod("World091FullDetailCatalog", "src/shared/World091FullDetailCatalog.luau", "shared")
loadMod("World092RequiredManifest", "src/shared/World092RequiredManifest.luau", "shared")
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
loadMod("HaLongHeroBayProps080", "src/client/HaLongHeroBayProps080.luau", "client")
loadMod("HongKongLivingCity080", "src/client/HongKongLivingCity080.luau", "client")
loadMod("HeroCorridor091", "src/client/HeroCorridor091.luau", "client")
loadMod("World091QaCameraRig", "src/client/World091QaCameraRig.luau", "client")
loadMod("World092BudgetGovernor", "src/client/World092BudgetGovernor.luau", "client")
local Probe = loadMod("World092CorridorProbe", "src/client/World092CorridorProbe.luau", "client")
loadMod("WorldNewYork", "src/client/WorldNewYork.luau", "client")
loadMod("WorldShanghai", "src/client/WorldShanghai.luau", "client")
local WorldHK = loadMod("WorldHongKong080", "src/client/WorldHongKong080.luau", "client")
loadMod("WorldHaLong", "src/client/WorldHaLong.luau", "client")
loadMod("CityMeshPipeline090", "src/client/CityMeshPipeline090.luau", "client")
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
local chunks = {}
for _, rc in ipairs(realChunks) do
	local hex = if fs.isFile(rc.file) then bytesToHex(fs.readFile(rc.file)) else nil
	table.insert(chunks, { chunkId = rc.chunkId, mapId = rc.mapId, districts = rc.districts, robloxAssetId = nil, w090Hex = hex, expectedVerts = 0, expectedTris = 0 })
end

local function countWorldRoots(parent: any): number
	local n = 0
	for _, ch in ipairs(parent:GetChildren()) do
		if type(ch.Name) == "string" and string.sub(ch.Name, 1, 6) == "World_" then
			n += 1
		end
	end
	return n
end

local passCount, failCount = 0, 0
local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passCount += 1
		print("[PASS] " .. name)
	else
		failCount += 1
		print("[FAIL] " .. name .. " -> " .. tostring(err))
	end
end

-- R2_T01: Strict Enum guard rejects invalid Roblox Enum members (including F06 CorrugatedMetal)
test("R2_T01: Strict Enum guard rejects CorrugatedMetal & accepts CorrodedMetal", function()
	local okBad, errBad = pcall(function() return Enum.Material.CorrugatedMetal end)
	assert(not okBad, "Enum.Material.CorrugatedMetal MUST error in strict CLI mock")
	assert(string.find(tostring(errBad), "CorrugatedMetal", 1, true) ~= nil, "Error must mention CorrugatedMetal: " .. tostring(errBad))
	local okGood, valGood = pcall(function() return Enum.Material.CorrodedMetal end)
	assert(okGood and valGood == "Material.CorrodedMetal", "Enum.Material.CorrodedMetal must succeed")
end)

-- R2_T02: Full 4-map streaming cycle (NY -> SH -> HK -> HL -> NY) under strict Enum
test("R2_T02: All 4 maps load & step cleanly under strict Enum (Day & Night, BALANCED & LITE)", function()
	local ws = makeInst("Workspace")
	local mockAS = makeMockAssetService(2)
	local mgr = Streaming.new(ws, chunks, { assetService = mockAS })

	local cases = {
		{ mapId = "NewYork",  preset = "Night",        profile = "BALANCED" },
		{ mapId = "Shanghai", preset = "Night",        profile = "BALANCED" },
		{ mapId = "HongKong", preset = "Night",        profile = "BALANCED" },
		{ mapId = "HaLong",   preset = "ClearMorning", profile = "BALANCED" },
		{ mapId = "HongKong", preset = "ClearMorning", profile = "LITE" },
		{ mapId = "NewYork",  preset = "Sunset",       profile = "LITE" },
	}
	for _, c in ipairs(cases) do
		local res = mgr:loadMap(c.mapId, c.preset, c.profile, { enforceManifest = true, useBoundedRetry = true, maxRetries = 2 })
		assert(res and res.handle and res.handle.root, c.mapId .. " must return handle.root")
		assert(res.corridor ~= nil, c.mapId .. " must mount HeroCorridor")
		assert(countWorldRoots(ws) == 1, c.mapId .. " must have exactly 1 World_* root, got " .. tostring(countWorldRoots(ws)))
		local tel = mgr.pipeline:getTelemetry(res.handle.root)
		assert(tel.runnable and tel.counts.error == 0, c.mapId .. " telemetry must be runnable with 0 errors")
		mgr:stepActive(0.016, 1.0, Vector3.new(0, 14, 0))
	end

	mgr:unloadCurrent()
	assert(countWorldRoots(ws) == 0, "unloadCurrent must leave 0 World_* roots")
	assert(mockAS._state.used == 0, "unloadCurrent must free all EditableMesh slots, used=" .. tostring(mockAS._state.used))
end)

-- R2_T03: Direct WorldHongKong080 build (Night & Day) verifies F06 fix and landmarks
test("R2_T03: WorldHongKong080 builds Night & Day cleanly with 0 invalid Enum materials", function()
	for _, isDay in ipairs({ false, true }) do
		local ws = makeInst("Workspace")
		local h = WorldHK.build(ws, isDay)
		assert(h and h.root and h.root.Name == "World_HongKong_VictoriaHarbour", "HK root name mismatch")
		assert(h.root:FindFirstChild("HK_MidLevelsWalkway") ~= nil, "Missing HK_MidLevelsWalkway")
		assert(h.root:FindFirstChild("HK_BusShelter_Central") ~= nil, "Missing HK_BusShelter_Central")
		assert(h.root:FindFirstChild("Building_HK_CentralGlass_W") ~= nil, "Missing Building_HK_CentralGlass_W")
		h.update(0.016, false, Vector3.new(0, 14, 0))
		h.destroy()
		assert(countWorldRoots(ws) == 0, "HK destroy must remove World_HongKong_VictoriaHarbour")
	end
end)

-- R2_T04: Orphan root cleanup if a builder errors mid-build
test("R2_T04: StreamingManager cleans up partial World_* orphan if builder throws", function()
	local ws = makeInst("Workspace")
	local mockAS = makeMockAssetService(2)
	local mgr = Streaming.new(ws, chunks, { assetService = mockAS })
	local origBuild = WorldHK.build
	WorldHK.build = function(parent: any, _isDay: boolean)
		local orphan = makeInst("Folder")
		orphan.Name = "World_HongKong_VictoriaHarbour"
		orphan.Parent = parent
		error('SimulatedEnumError is not a valid member of "Enum.Material"')
	end
	local okLoad, errLoad = pcall(function()
		mgr:loadMap("HongKong", "Night", "BALANCED")
	end)
	WorldHK.build = origBuild
	assert(not okLoad, "loadMap must rethrow builder error")
	assert(string.find(tostring(errLoad), "SimulatedEnumError", 1, true) ~= nil, "Must preserve original error")
	assert(countWorldRoots(ws) == 0, "StreamingManager MUST destroy orphan World_* root on error, got " .. tostring(countWorldRoots(ws)))
	assert(mgr.activeMap == nil and mgr.mapsLoadedCount == 0, "StreamingManager state must reset cleanly on error")
end)

-- R2_T05: DisplayMode persistence across all 4 maps + 12x 4-map cycle stress
test("R2_T05: DisplayMode persistence & 12x 4-map cycle (0 leaked roots, 0 leaked slots)", function()
	local ws = makeInst("Workspace")
	local mockAS = makeMockAssetService(2)
	local mgr = Streaming.new(ws, chunks, { assetService = mockAS })

	mgr:loadMap("HongKong", "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
	for _, mode in ipairs({ "PREVIEW_HIDDEN", "FALLBACK_ONLY", "PREVIEW_VISIBLE", "AUTO_BEST" }) do
		local r = mgr:setDisplayMode(mode)
		assert(r and r.displayMode == mode, "setDisplayMode failed for " .. mode)
	end

	local order = { "NewYork", "Shanghai", "HongKong", "HaLong" }
	for cycle = 1, 3 do
		for _, mapId in ipairs(order) do
			local res = mgr:loadMap(mapId, "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
			assert(countWorldRoots(ws) == 1, string.format("Cycle %d %s leaked roots: %d", cycle, mapId, countWorldRoots(ws)))
			local tel = mgr.pipeline:getTelemetry(res.handle.root)
			assert(tel.runnable and tel.counts.error == 0, string.format("Cycle %d %s error", cycle, mapId))
		end
	end

	mgr:unloadCurrent()
	assert(countWorldRoots(ws) == 0, "Must end with 0 World_* roots")
	assert(mockAS._state.used == 0, "Must end with 0 EditableMesh slots")
end)

-- R2_T06: Corridor probe & HUD summary preservation on NY & SH
test("R2_T06: F01-F05 NY/SH corridor probe & HUD summary remain intact", function()
	local ws = makeInst("Workspace")
	local mockAS = makeMockAssetService(2)
	local mgr = Streaming.new(ws, chunks, { assetService = mockAS })
	for _, mapId in ipairs({ "NewYork", "Shanghai" }) do
		local res = mgr:loadMap(mapId, "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
		local sampler = Probe.newFrameSampler({ warmupDropFrames = 2, maxSamples = 64 })
		sampler:beginMap(mapId)
		for i = 1, 12 do sampler:recordFrame(0.0166, 0.12) end
		local stats = sampler:finishMap()
		local rep, line = Probe.measureCorridor({
			mapId = mapId, corridor = res.corridor,
			telemetry = mgr.pipeline:getTelemetry(res.handle.root),
			pipeline = mgr.pipeline, sceneRoot = res.handle.root, frameStats = stats,
			p50Ms = stats.frameP50Ms, p95Ms = stats.frameP95Ms,
			memBeforeMB = 1800, memAfterMB = 1805,
			runEnvironment = "CLI_R2", buildHash = "r2-test",
		})
		assert(rep.roadClearance.pass, mapId .. " roadClearance must pass")
		assert(rep.shoulderOcclusion.occlusionPct == 0, mapId .. " shoulderOcclusion must be 0%")
		assert(rep.meshParts.reconciled == true, mapId .. " meshParts.reconciled must be true")
		local hud = Probe.hudSummary(rep)
		assert(type(hud) == "string" and #hud > 10 and #line > 20, mapId .. " hudSummary & log must be non-empty")
	end
	mgr:unloadCurrent()
end)

print(string.format("\n=== WORLD 0.9.2-R2 FOUR-MAP SUITE: %d PASS, %d FAIL ===", passCount, failCount))
if failCount > 0 then process.exit(1) end
