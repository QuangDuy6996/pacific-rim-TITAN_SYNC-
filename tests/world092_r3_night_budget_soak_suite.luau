--!strict
-- tests/world092_r3_night_budget_soak_suite.luau
-- TITAN SYNC ALPHA 0.9.2-R3 (GEMINI-NIGHT-01) — W1, W2 & W3 VERIFICATION SUITE
--   * W1_T01: Root ownership negative control (pre-existing & concurrent non-builder World_* objects preserved when builder throws)
--   * W1_T02: Measured 4-map resource inventory (districts, chunks, physical MeshParts, env slots, unload-to-zero)
--   * W2_T01: Shared mesh+image budget pool boundaries (exact fit, short by 1, exhausted 0 free + bounded retry cap, release)
--   * W2_T02: Concurrent actor edge cases (2nd actor, duplicate pressure, FALLBACK_ONLY, PREVIEW_HIDDEN, post-unload, no auto-bounce)
--   * W2_T03: Mid-load async map switch cancel under pressure (stale load cancelled, 0 cross-map writes, single-release cleanup)
--   * W3_T01: 36-switch 4-map soak (NY->SH->HK->HL->NY x9) with mode/profile/day-night/pressure/injected-error recovery
--   * W3_T02: F07 N=0 -> 1 -> 2 -> 10 HUD/console self-recovery on same sampler + slow spike preservation + map reset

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

-- Strict @lune/roblox Enum guard
local Enum = setmetatable({}, {
	__index = function(_, k)
		local okEnum, realEnum = pcall(function() return (roblox.Enum :: any)[k] end)
		if not okEnum or realEnum == nil then error(tostring(k) .. ' is not a valid member of "Enum"', 2) end
		return setmetatable({}, {
			__index = function(_, v)
				local okVal, realVal = pcall(function() return realEnum[v] end)
				if not okVal or realVal == nil then error(tostring(v) .. ' is not a valid member of "Enum.' .. tostring(k) .. '"', 2) end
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
		local function w(n) for _, c in ipairs(n._children) do table.insert(out, c); w(c) end end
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
				if old and old._children then local i = table.find(old._children, t); if i then table.remove(old._children, i) end end
				rawset(t, "_parent", v)
				if v and v._children then table.insert(v._children, t) end
			else rawset(t, k, v) end
		end,
	})
end

-- Shared mesh + image budget pool with separate mesh/image accounting and single-release tracking
local function makeSharedBudgetPool(totalCap: number)
	local pool: any = {
		capacity = totalCap,
		envMeshUsed = 0,
		actorMeshUsed = 0,
		actorImageUsed = 0,
		peakUsed = 0,
		doubleDestroyDetected = 0,
		destroyCalls = 0,
	}
	function pool:totalUsed(): number
		return self.envMeshUsed + self.actorMeshUsed + self.actorImageUsed
	end
	function pool:allocActorMesh(units: number): (boolean, string?)
		if self:totalUsed() + units > self.capacity then return false, "mesh_budget" end
		self.actorMeshUsed += units
		if self:totalUsed() > self.peakUsed then self.peakUsed = self:totalUsed() end
		return true, nil
	end
	function pool:allocActorImage(units: number): (boolean, string?)
		if self:totalUsed() + units > self.capacity then return false, "picture_budget" end
		self.actorImageUsed += units
		if self:totalUsed() > self.peakUsed then self.peakUsed = self:totalUsed() end
		return true, nil
	end
	function pool:freeActorAll()
		self.actorMeshUsed = 0
		self.actorImageUsed = 0
	end
	function pool:makeAssetService()
		local svc: any = {}
		function svc:CreateEditableMesh()
			if pool:totalUsed() + 1 > pool.capacity then return nil end
			pool.envMeshUsed += 1
			if pool:totalUsed() > pool.peakUsed then pool.peakUsed = pool:totalUsed() end
			local em: any = { _d = false }
			function em:AddVertex() return 1 end
			function em:AddColor() return 1 end
			function em:AddTriangle() return 1 end
			function em:SetFaceColors() end
			function em:Destroy()
				if self._d then
					pool.doubleDestroyDetected += 1
					return
				end
				self._d = true
				pool.destroyCalls += 1
				pool.envMeshUsed = math.max(0, pool.envMeshUsed - 1)
			end
			return em
		end
		function svc:CreateEditableMeshAsync() return self:CreateEditableMesh() end
		function svc:CreateMeshPartAsync(content)
			local mp = makeInst("MeshPart")
			if content and content.Uri then mp.MeshId = content.Uri end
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
local QaRig = loadMod("World091QaCameraRig", "src/client/World091QaCameraRig.luau", "client")
loadMod("World092BudgetGovernor", "src/client/World092BudgetGovernor.luau", "client")
local Probe = loadMod("World092CorridorProbe", "src/client/World092CorridorProbe.luau", "client")
loadMod("WorldNewYork", "src/client/WorldNewYork.luau", "client")
loadMod("WorldShanghai", "src/client/WorldShanghai.luau", "client")
local WorldHK = loadMod("WorldHongKong080", "src/client/WorldHongKong080.luau", "client")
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
local chunks = {}
for _, rc in ipairs(realChunks) do
	local hex = if fs.isFile(rc.file) then bytesToHex(fs.readFile(rc.file)) else nil
	table.insert(chunks, { chunkId = rc.chunkId, mapId = rc.mapId, districts = rc.districts, robloxAssetId = nil, w090Hex = hex, expectedVerts = 0, expectedTris = 0 })
end

local EXPECTED_ROOTS = {
	NewYork  = "World_NewYork_Manhattan",
	Shanghai = "World_Shanghai_Dock07",
	HongKong = "World_HongKong_VictoriaHarbour",
	HaLong   = "World_HaLong_Bay",
}

local function countWorldRoots(parent: any): number
	local n = 0
	for _, ch in ipairs(parent:GetChildren()) do
		if type(ch.Name) == "string" and string.sub(ch.Name, 1, 6) == "World_" then n += 1 end
	end
	return n
end

local function has(s: string, sub: string): boolean
	return string.find(s, sub, 1, true) ~= nil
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

-- W1_T01: Ownership negative control during failed builder
test("W1_T01: Failed build destroys ONLY failing map root; preserves pre-existing & concurrent World_* objects", function()
	local ws = makeInst("Workspace")
	local preHangar = makeInst("Folder"); preHangar.Name = "World_Hangar3D_Facility"; preHangar.Parent = ws
	local preOtherHK = makeInst("Folder"); preOtherHK.Name = "World_HongKong_VictoriaHarbour"; preOtherHK.Parent = ws

	local pool = makeSharedBudgetPool(6)
	local mgr = Streaming.new(ws, chunks, { assetService = pool:makeAssetService(), contentApi = Content })

	local concurrentWeather: any = nil
	local concurrentMech: any = nil
	local partialRoot: any = nil
	local origBuild = WorldHK.build
	WorldHK.build = function(parent: any, _isDay: boolean)
		-- Simulate concurrent unrelated World_* and non-World_* creations in Workspace (ws) during build
		concurrentWeather = makeInst("Folder"); concurrentWeather.Name = "World_WeatherEmitter"; concurrentWeather.Parent = ws
		concurrentMech = makeInst("Model"); concurrentMech.Name = "Mech_Gipsy"; concurrentMech.Parent = ws
		-- Builder creates its own partial root inside its builder parent then fails
		partialRoot = makeInst("Folder"); partialRoot.Name = "World_HongKong_VictoriaHarbour"; partialRoot.Parent = parent
		error("SimulatedBuilderFailure_W1")
	end

	local ok, err = pcall(function()
		mgr:loadMap("HongKong", "Night", "BALANCED")
	end)
	WorldHK.build = origBuild

	assert(not ok and has(tostring(err), "SimulatedBuilderFailure_W1"), "Original builder error must be rethrown")
	assert(partialRoot ~= nil and partialRoot._destroyed == true, "Partial failing root MUST be destroyed")
	assert(preHangar._destroyed == false and preHangar.Parent == ws, "Pre-existing World_Hangar3D_Facility MUST NOT be deleted")
	assert(preOtherHK._destroyed == false and preOtherHK.Parent == ws, "Pre-existing same-name root from another session MUST NOT be deleted")
	assert(concurrentWeather._destroyed == false and concurrentWeather.Parent == ws, "Concurrent non-builder World_WeatherEmitter MUST NOT be deleted!")
	assert(concurrentMech._destroyed == false and concurrentMech.Parent == ws, "Concurrent Mech_Gipsy MUST NOT be deleted")
	assert(mgr.activeMap == nil and mgr.mapsLoadedCount == 0, "Manager state must reset after failed build")
end)

-- W1_T02: Measured 4-map resource inventory & unload-to-zero
test("W1_T02: Measured 4-map resource inventory & clean unload-to-zero", function()
	local ws = makeInst("Workspace")
	local pool = makeSharedBudgetPool(6)
	local mgr = Streaming.new(ws, chunks, { assetService = pool:makeAssetService(), contentApi = Content })

	for _, mapId in ipairs({ "NewYork", "Shanghai", "HongKong", "HaLong" }) do
		local res = mgr:loadMap(mapId, "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
		local tel = mgr.pipeline:getTelemetry(res.handle.root)
		local held = mgr:getHeldResources()
		local ub = tel.unitBreakdown
		assert(res.handle.root.Name == EXPECTED_ROOTS[mapId], "Unexpected root for " .. mapId)
		assert(ub.meshParts.reconciled == true, mapId .. " scene MeshParts not reconciled")
		assert(held.envEditableSlotsHeld == pool.envMeshUsed, mapId .. " slot count mismatch")
		print(string.format("  [W1_INV] %-8s | vis=%-21s | D=%2d C=%d/%d MP(scene=%d held=%d vis=%d) | slots=%d estKB=%d",
			mapId, tostring(tel.visibleSource), ub.districts.total, ub.chunks.mounted, ub.chunks.configured,
			ub.meshParts.sceneTotal, ub.meshParts.heldTotal, ub.meshParts.visibleTotal,
			held.envEditableSlotsHeld, held.envEstimatedMemKB))
	end

	mgr:unloadCurrent()
	local finalHeld = mgr:getHeldResources()
	assert(finalHeld.envEditableSlotsHeld == 0 and finalHeld.envLivePartsHeld == 0 and pool.envMeshUsed == 0 and countWorldRoots(ws) == 0,
		"Unload did not zero all manager-owned resources")
end)

-- W2_T01: Shared pool boundaries (exact fit, short by 1, exhausted + bounded retry cap, release)
test("W2_T01: Shared pool boundaries (exact fit, short by 1, exhausted 0 free, bounded retry <=3, release)", function()
	local ws = makeInst("Workspace")
	local pool = makeSharedBudgetPool(6)
	local mgr = Streaming.new(ws, chunks, { maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content })

	-- 1) Exact fit: NY (2 env) + Actor1 (2 mesh + 2 image = 4) => 6/6
	mgr:loadMap("NewYork", "Night", "BALANCED", { useBoundedRetry = true, maxRetries = 2 })
	assert(pool.envMeshUsed == 2, "NY must hold 2 env slots")
	local okM1 = pool:allocActorMesh(2)
	local okI1 = pool:allocActorImage(2)
	assert(okM1 and okI1 and pool:totalUsed() == 6, "Exact fit 6/6 failed")

	-- 2) Short by 1 (picture_budget): Actor2 needs 1 image -> 7 > 6 -> fails -> env yields 2 slots -> succeeds!
	local okI2, errI2 = pool:allocActorImage(1)
	assert(not okI2 and errI2 == "picture_budget", "Expected picture_budget failure at 6/6")
	local pRes = mgr:onActorMeshBudgetPressure({ actorId = "Otachi", reason = "picture_budget", requestedSlots = 1 })
	assert(pRes.degraded and pRes.freedSlots == 2 and pRes.envSlotsHeld == 0 and pRes.retryRecommended == true and pRes.newTier == 1,
		string.format("Picture budget yield failed: freed=%d tier=%d retry=%s", pRes.freedSlots, pRes.newTier, tostring(pRes.retryRecommended)))
	local okI2Retry = pool:allocActorImage(1)
	assert(okI2Retry and pool:totalUsed() == 5 and pool.envMeshUsed == 0, "Actor2 image retry failed after env yield")

	-- 3) Exhausted pool (6/6 held by actors, 0 free): env tries mount with maxRetries=99 -> clamped <=3, settles T1 FALLBACK_ONLY, 0 leaks
	assert(pool:allocActorMesh(1) and pool:totalUsed() == 6, "Fill pool to 6/6")
	mgr.governor:recoverTier(3)
	local exRes = mgr:loadMap("NewYork", "Night", "BALANCED", { useBoundedRetry = true, maxRetries = 99 })
	assert(exRes.retry ~= nil and exRes.retry.attempts <= 4, "Bounded retry exceeded hard cap: " .. tostring(exRes.retry and exRes.retry.attempts))
	assert(exRes.retry.finalTier == 1 and mgr:getHeldResources().envEditableSlotsHeld == 0 and pool.envMeshUsed == 0,
		"Exhausted pool must settle at T1 with 0 env slots")

	-- 4) Release actors -> explicit recoverTier(3) -> NY mounts 2 slots again
	pool:freeActorAll()
	mgr.governor:recoverTier(3)
	mgr:loadMap("NewYork", "Night", "BALANCED", { useBoundedRetry = true, maxRetries = 2 })
	assert(pool.envMeshUsed == 2 and mgr:getHeldResources().activeTier == 3, "Recovery after actor release failed")
	mgr:unloadCurrent()
	assert(pool:totalUsed() == 0 and pool.doubleDestroyDetected == 0, "Leak or double-destroy detected")
end)

-- W2_T02: Concurrent actor edge cases (2nd actor, duplicate pressure, FALLBACK_ONLY, PREVIEW_HIDDEN, post-unload, no auto-bounce)
test("W2_T02: Pressure edge cases (2nd actor, duplicate, FALLBACK_ONLY, PREVIEW_HIDDEN, post-unload, no auto-bounce)", function()
	local ws = makeInst("Workspace")
	local pool = makeSharedBudgetPool(6)
	local mgr = Streaming.new(ws, chunks, { maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content })

	-- A) Pressure while PREVIEW_HIDDEN (2 slots ARE held hidden!) -> MUST free 2 slots & retryRecommended=true
	mgr:loadMap("NewYork", "Night", "BALANCED")
	mgr:setDisplayMode("PREVIEW_HIDDEN")
	assert(pool.envMeshUsed == 2, "PREVIEW_HIDDEN keeps 2 slots held before pressure")
	local pHidden = mgr:onActorMeshBudgetPressure({ actorId = "Leatherback", reason = "mesh_budget", requestedSlots = 2 })
	assert(pHidden.freedSlots == 2 and pHidden.envSlotsHeld == 0 and pHidden.retryRecommended == true and pool.envMeshUsed == 0,
		"Pressure during PREVIEW_HIDDEN must free held slots")

	-- B) Second actor / duplicate pressure right after (0 slots held) -> freed=0, retryRecommended=false!
	local pDup = mgr:onActorMeshBudgetPressure({ actorId = "Knifehead", reason = "mesh_budget", requestedSlots = 2 })
	assert(pDup.freedSlots == 0 and pDup.envSlotsHeld == 0 and pDup.retryRecommended == false,
		"Duplicate pressure with 0 slots held MUST return retryRecommended=false, got " .. tostring(pDup.retryRecommended))

	-- C) No auto-bounce: loading Shanghai while at Tier 0/1 MUST stay at Tier 0/1 (0 slots) without auto-recovering to T3
	mgr:loadMap("Shanghai", "Night", "BALANCED", { useBoundedRetry = true, maxRetries = 2 })
	assert(mgr:getHeldResources().activeTier <= 1 and pool.envMeshUsed == 0, "loadMap must NOT auto-bounce tier while degraded")

	-- D) Pressure while manually in FALLBACK_ONLY at Tier 3 (0 slots held) -> lowers tier, freed=0, retryRecommended=false!
	mgr.governor:recoverTier(3)
	mgr:loadMap("NewYork", "Night", "BALANCED")
	mgr:setDisplayMode("FALLBACK_ONLY")
	assert(pool.envMeshUsed == 0, "FALLBACK_ONLY must hold 0 slots")
	local pFb = mgr:onActorMeshBudgetPressure({ actorId = "Otachi", reason = "mesh_budget", requestedSlots = 2 })
	assert(pFb.freedSlots == 0 and pFb.newTier <= 1 and pFb.retryRecommended == false,
		"Pressure while already FALLBACK_ONLY (0 slots) MUST return retryRecommended=false, got " .. tostring(pFb.retryRecommended))

	-- E) Pressure right after unloadCurrent() (0 slots held) -> freed=0, retryRecommended=false!
	mgr.governor:recoverTier(3)
	mgr:unloadCurrent()
	local pUn = mgr:onActorMeshBudgetPressure({ actorId = "Gipsy", reason = "mesh_budget", requestedSlots = 2 })
	assert(pUn.freedSlots == 0 and pUn.retryRecommended == false,
		"Pressure right after unloadCurrent (0 slots) MUST return retryRecommended=false")

	assert(pool.doubleDestroyDetected == 0, "Double destroy detected: " .. tostring(pool.doubleDestroyDetected))
end)

-- W2_T03: Mid-load async cancel when switching maps before cloud preload completes
test("W2_T03: Mid-load async map switch cancels stale mount with 0 cross-map writes & single-release", function()
	local pool = makeSharedBudgetPool(6)
	local slowContentProv = {
		PreloadAsync = function(_, _list)
			task.wait(0.05)
		end,
	}
	local pipe = Pipeline.new({
		maxSlots = 2,
		assetService = pool:makeAssetService(),
		contentProvider = slowContentProv,
		contentApi = Content,
	})
	local rootNY = makeInst("Folder"); rootNY.Name = "World_NewYork_Manhattan"
	local rootSH = makeInst("Folder"); rootSH.Name = "World_Shanghai_Dock07"

	local resOld: any = nil
	task.spawn(function()
		resOld = pipe:mountMapChunks("NewYork", rootNY, {
			{
				chunkId = "ny_c1",
				mapId = "NewYork",
				districts = { "ny_empire_state" },
				robloxAssetId = "rbxassetid://910001",
				cloudMaterial = { colorMap = "rbxassetid://910099", normalMap = "rbxassetid://910098" },
				expectedVerts = 10,
				expectedTris = 5,
			},
		})
	end)
	task.wait(0.015)
	local resNew = pipe:mountMapChunks("Shanghai", rootSH, {
		{ chunkId = "sh_c1", mapId = "Shanghai", districts = { "sh_crosswalk_signals" }, robloxAssetId = "rbxassetid://910002", expectedVerts = 10, expectedTris = 5 },
	})
	task.wait(0.07)

	assert(resOld ~= nil and resOld.cancelled == true, "Stale NY mount must be cancelled")
	assert(#rootNY:GetChildren() == 0, "Stale NY mount leaked MeshPart into rootNY")
	assert(resNew ~= nil and resNew.ok == true and #rootSH:GetChildren() == 1, "New SH mount failed")
	pipe:unloadAll()
	assert(pool.envMeshUsed == 0 and pool.doubleDestroyDetected == 0, "Cleanup leaked or double-destroyed")
end)

-- W3_T01: 36-switch 4-map soak (9 full NY->SH->HK->HL cycles) with modes, day/night, profiles, pressure & injected error recovery
test("W3_T01: 36-switch 4-map soak with modes, profiles, day/night, actor pressure & error recovery", function()
	local ws = makeInst("Workspace")
	local pool = makeSharedBudgetPool(6)
	local mgr = Streaming.new(ws, chunks, { maxSlots = 2, assetService = pool:makeAssetService(), contentApi = Content })
	local order = { "NewYork", "Shanghai", "HongKong", "HaLong" }

	local minSlots, peakSlots, peakParts = 999, 0, 0
	local actualSwitches = 0
	local errorRecovered = false

	for sw = 1, 36 do
		local mapId = order[((sw - 1) % 4) + 1]
		local preset = if (sw % 3 == 0) then "ClearMorning" else "Night"
		local profile = if (sw % 4 == 0) then "LITE" else "BALANCED"

		-- Inject a mid-build error on switch 19 (HongKong), then immediately recover with real HongKong load!
		if sw == 19 then
			local origBuild = WorldHK.build
			WorldHK.build = function(parent: any, _isDay: boolean)
				local p = makeInst("Folder"); p.Name = "World_HongKong_VictoriaHarbour"; p.Parent = parent
				error("InjectedSoakError_Sw19")
			end
			local okErr = pcall(function() mgr:loadMap("HongKong", preset, profile, { enforceManifest = true, useBoundedRetry = true }) end)
			WorldHK.build = origBuild
			assert(not okErr and countWorldRoots(ws) == 0, "Injected error must fail cleanly with 0 orphan roots")
			errorRecovered = true
		end

		-- Interleave actor pressure & recovery
		if sw % 6 == 0 then
			pool:allocActorMesh(2)
			mgr:onActorMeshBudgetPressure({ actorId = "Leatherback", reason = "mesh_budget", requestedSlots = 2 })
		elseif sw % 6 == 2 then
			pool:freeActorAll()
			mgr.governor:recoverTier(3)
		end

		-- Interleave unload + reload
		if sw % 9 == 0 then
			mgr:unloadCurrent()
			assert(countWorldRoots(ws) == 0 and pool.envMeshUsed == 0, "Mid-soak unload must zero resources")
		end

		local res = mgr:loadMap(mapId, preset, profile, { enforceManifest = true, useBoundedRetry = true, maxRetries = 2 })
		actualSwitches += 1

		-- Interleave display modes
		if sw % 5 == 1 then mgr:setDisplayMode("PREVIEW_HIDDEN")
		elseif sw % 5 == 2 then mgr:setDisplayMode("FALLBACK_ONLY")
		elseif sw % 5 == 3 then mgr:setDisplayMode("PREVIEW_VISIBLE")
		else mgr:setDisplayMode("AUTO_BEST") end

		assert(res.handle.root.Name == EXPECTED_ROOTS[mapId], "Wrong root on switch " .. sw)
		assert(countWorldRoots(ws) == 1, "Orphan root count=" .. tostring(countWorldRoots(ws)) .. " on switch " .. sw)
		local cam = QaRig.getCameraForMap(mapId, "ShoulderLocked")
		assert(cam ~= nil and cam.mapId == mapId, "Invalid camera on switch " .. sw)

		local held = mgr:getHeldResources()
		if held.envEditableSlotsHeld < minSlots then minSlots = held.envEditableSlotsHeld end
		if held.envEditableSlotsHeld > peakSlots then peakSlots = held.envEditableSlotsHeld end
		if held.envLivePartsHeld > peakParts then peakParts = held.envLivePartsHeld end
		assert(pool:totalUsed() <= pool.capacity, "Pool overflow on switch " .. sw)
	end

	pool:freeActorAll()
	mgr:unloadCurrent()
	local finalHeld = mgr:getHeldResources()
	assert(actualSwitches == 36 and errorRecovered == true, "Expected 36 switches + error recovery")
	assert(finalHeld.envEditableSlotsHeld == 0 and finalHeld.envLivePartsHeld == 0 and pool:totalUsed() == 0 and countWorldRoots(ws) == 0,
		"Post-soak unload did not return to 0")
	assert(pool.doubleDestroyDetected == 0, "Double-destroy detected in soak")
	print(string.format("  [W3_SOAK] switches=%d | envSlots(min=%d peak=%d final=%d) | peakParts=%d | poolPeak=%d/%d | errRecovered=%s",
		actualSwitches, minSlots, peakSlots, finalHeld.envEditableSlotsHeld, peakParts, pool.peakUsed, pool.capacity, tostring(errorRecovered)))
end)

-- W3_T02: F07 N=0 -> 1 -> 2 -> 10 HUD/console self-recovery on same sampler + spike preservation + map switch reset
test("W3_T02: Same sampler transitions N=0 -> 1 -> 2 -> 10 (HUD self-recovers, spike kept) & resets cleanly on map switch", function()
	local ws = makeInst("Workspace")
	local mgr = Streaming.new(ws, chunks, { assetService = makeSharedBudgetPool(6):makeAssetService(), contentApi = Content })
	local loaded = mgr:loadMap("Shanghai", "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
	local tel = mgr.pipeline:getTelemetry(loaded.handle.root)

	local sampler = Probe.newFrameSampler({ warmupDropFrames = 2, maxSamples = 4096 })
	sampler:beginMap("Shanghai")
	-- 2 transition frames -> N=0
	sampler:recordFrame(0.30, 0.5); sampler:recordFrame(0.25, 0.4)
	local s0 = sampler:getSummary()
	local h0 = QaRig.formatHudSnapshot({ mapId = "Shanghai", buildHash = "r3", preset = "Night", profile = "BALANCED", camLabel = "Shoulder", telemetry = tel, p50Ms = s0.frameP50Ms, p95Ms = s0.frameP95Ms, frameStats = s0, memBeforeMB = 2100, memAfterMB = 2102 })
	assert(s0.sampleCount == 0 and s0.sampleStatus == "INSUFFICIENT_SAMPLES" and has(h0.perfMemLine, "INSUFFICIENT_SAMPLES") and has(h0.perfMemLine, "p50=N/A p95=N/A"), "N=0 HUD failed")

	-- +1 slow frame 7068.46ms -> N=1
	sampler:recordFrame(7.06846, 0.15)
	local s1 = sampler:getSummary()
	local h1 = QaRig.formatHudSnapshot({ mapId = "Shanghai", buildHash = "r3", preset = "Night", profile = "BALANCED", camLabel = "Shoulder", telemetry = tel, p50Ms = s1.frameP50Ms, p95Ms = s1.frameP95Ms, frameStats = s1, memBeforeMB = 2100, memAfterMB = 2102 })
	assert(s1.sampleCount == 1 and s1.sampleStatus == "INSUFFICIENT_SAMPLES" and has(h1.perfMemLine, "INSUFFICIENT_SAMPLES") and has(h1.perfMemLine, "max=7068.46ms"), "N=1 HUD failed")

	-- +1 normal frame 16.6ms -> N=2 (HUD MUST self-recover to OK while keeping 7068.46ms spike!)
	sampler:recordFrame(0.0166, 0.10)
	local s2 = sampler:getSummary()
	local h2 = QaRig.formatHudSnapshot({ mapId = "Shanghai", buildHash = "r3", preset = "Night", profile = "BALANCED", camLabel = "Shoulder", telemetry = tel, p50Ms = s2.frameP50Ms, p95Ms = s2.frameP95Ms, frameStats = s2, memBeforeMB = 2100, memAfterMB = 2102 })
	assert(s2.sampleCount == 2 and s2.sampleStatus == "OK" and math.abs((s2.frameP50Ms :: number) - 16.6) < 0.01 and math.abs((s2.frameP95Ms :: number) - 7068.46) < 0.01, "N=2 recovery failed")
	assert(not has(h2.perfMemLine, "INSUFFICIENT_SAMPLES") and has(h2.perfMemLine, "p50=16.60ms p95=7068.46ms max=7068.46ms"), "N=2 HUD failed: " .. h2.perfMemLine)

	-- +8 frames -> N=10 (still OK, spike still in p95 & max!)
	for i = 1, 8 do sampler:recordFrame(0.0166, 0.10) end
	local s10 = sampler:finishMap()
	assert(s10.sampleCount == 10 and s10.sampleStatus == "OK" and math.abs((s10.frameP95Ms :: number) - 7068.46) < 0.01, "N=10 spike preservation failed")

	-- Map switch to HongKong -> resets cleanly back to N=0 INSUFFICIENT_SAMPLES (no 7068.46ms leakage!)
	sampler:beginMap("HongKong")
	sampler:recordFrame(0.20, 0.3); sampler:recordFrame(0.20, 0.3)
	local sHK = sampler:getSummary()
	assert(sHK.sampleCount == 0 and sHK.sampleStatus == "INSUFFICIENT_SAMPLES" and sHK.frameMaxMs == 0, "HK leaked SH spike!")

	mgr:unloadCurrent()
end)

print(string.format("\n=== WORLD 0.9.2-R3 NIGHT BUDGET & SOAK SUITE: %d PASS, %d FAIL ===", passCount, failCount))
if failCount > 0 then process.exit(1) end
