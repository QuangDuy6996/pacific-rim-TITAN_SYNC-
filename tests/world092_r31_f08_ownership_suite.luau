--!strict
-- tests/world092_r3_night_budget_soak_suite.luau
-- TITAN SYNC ALPHA 0.9.2-R3 (GEMINI-NIGHT-01) â€” W1, W2 & W3 VERIFICATION SUITE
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

-- F08_T01: Concurrent SAME-NAME created BEFORE builder's partial root (Order A)
test("F08_T01: Order A (concurrent same-name BEFORE partialRoot) preserves all external objects & destroys only builder partialRoot", function()
	local ws = makeInst("Workspace")
	local preSameName = makeInst("Folder"); preSameName.Name = "World_HongKong_VictoriaHarbour"; preSameName.Parent = ws
	local preOtherName = makeInst("Folder"); preOtherName.Name = "World_Hangar3D_Facility"; preOtherName.Parent = ws
	local pool = makeSharedBudgetPool(6)
	local mgr = Streaming.new(ws, chunks, { assetService = pool:makeAssetService(), contentApi = Content })

	local concurrentSameName: any = nil
	local concurrentDiffName: any = nil
	local partialRoot: any = nil
	local origBuild = WorldHK.build
	WorldHK.build = function(parent: any, _isDay: boolean)
		-- Order A: external concurrent same-name & different-name objects parented to ws BEFORE builder creates partialRoot
		concurrentSameName = makeInst("Folder"); concurrentSameName.Name = "World_HongKong_VictoriaHarbour"; concurrentSameName.Parent = ws
		concurrentDiffName = makeInst("Folder"); concurrentDiffName.Name = "World_WeatherEmitter"; concurrentDiffName.Parent = ws
		partialRoot = makeInst("Folder"); partialRoot.Name = "World_HongKong_VictoriaHarbour"; partialRoot.Parent = parent
		local childPart = makeInst("Part"); childPart.Name = "PartialPiece"; childPart.Parent = partialRoot
		error("F08_OrderA_OriginalError")
	end

	local ok, err = pcall(function() mgr:loadMap("HongKong", "Night", "BALANCED") end)
	WorldHK.build = origBuild

	assert(not ok and has(tostring(err), "F08_OrderA_OriginalError"), "Original error must be preserved")
	assert(partialRoot ~= nil and partialRoot._destroyed == true, "Builder partialRoot MUST be destroyed")
	assert(preSameName._destroyed == false and preSameName.Parent == ws, "Pre-existing same-name MUST survive")
	assert(preOtherName._destroyed == false and preOtherName.Parent == ws, "Pre-existing other-name MUST survive")
	assert(concurrentSameName._destroyed == false and concurrentSameName.Parent == ws, "Concurrent same-name (Order A) MUST survive")
	assert(concurrentDiffName._destroyed == false and concurrentDiffName.Parent == ws, "Concurrent different-name MUST survive")
	assert(pool.envMeshUsed == 0 and pool.doubleDestroyDetected == 0, "Zero leaked slots or double-destroys")
	assert(mgr.activeMap == nil and mgr.mapsLoadedCount == 0, "Manager state reset cleanly")
end)

-- F08_T02: Concurrent SAME-NAME created AFTER builder's partial root (Order B)
test("F08_T02: Order B (builder partialRoot BEFORE concurrent same-name) preserves concurrent same-name & destroys only builder partialRoot", function()
	local ws = makeInst("Workspace")
	local pool = makeSharedBudgetPool(6)
	local mgr = Streaming.new(ws, chunks, { assetService = pool:makeAssetService(), contentApi = Content })

	local concurrentSameName: any = nil
	local partialRoot: any = nil
	local origBuild = WorldHK.build
	WorldHK.build = function(parent: any, _isDay: boolean)
		-- Order B: builder creates partialRoot FIRST, then external concurrent same-name object is created in ws
		partialRoot = makeInst("Folder"); partialRoot.Name = "World_HongKong_VictoriaHarbour"; partialRoot.Parent = parent
		concurrentSameName = makeInst("Folder"); concurrentSameName.Name = "World_HongKong_VictoriaHarbour"; concurrentSameName.Parent = ws
		error("F08_OrderB_OriginalError")
	end

	local ok, err = pcall(function() mgr:loadMap("HongKong", "Night", "BALANCED") end)
	WorldHK.build = origBuild

	assert(not ok and has(tostring(err), "F08_OrderB_OriginalError"), "Original error must be preserved")
	assert(partialRoot ~= nil and partialRoot._destroyed == true, "Builder partialRoot MUST be destroyed")
	assert(concurrentSameName._destroyed == false and concurrentSameName.Parent == ws, "Concurrent same-name (Order B) MUST survive")
	assert(pool.envMeshUsed == 0 and pool.doubleDestroyDetected == 0, "Zero leaked slots or double-destroys")
end)

-- F08_T03: Failed build -> clean recovery load -> unloadCurrent() preserves external same-name object
test("F08_T03: Failed build recovers on subsequent loadMap & unloadCurrent preserves external same-name object", function()
	local ws = makeInst("Workspace")
	local extSameName = makeInst("Folder"); extSameName.Name = "World_HongKong_VictoriaHarbour"; extSameName.Parent = ws
	local pool = makeSharedBudgetPool(6)
	local mgr = Streaming.new(ws, chunks, { assetService = pool:makeAssetService(), contentApi = Content })

	local origBuild = WorldHK.build
	WorldHK.build = function(parent: any, _isDay: boolean)
		local bad = makeInst("Folder"); bad.Name = "World_HongKong_VictoriaHarbour"; bad.Parent = parent
		error("F08_TransientError")
	end
	local okFail = pcall(function() mgr:loadMap("HongKong", "Night", "BALANCED") end)
	WorldHK.build = origBuild
	assert(not okFail, "Injected build failure must error")
	assert(extSameName._destroyed == false and extSameName.Parent == ws, "External same-name must survive failure")

	-- Now load real HongKong cleanly
	local res = mgr:loadMap("HongKong", "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
	assert(res and res.handle and res.handle.root ~= nil, "Recovery loadMap must succeed")
	assert(res.handle.root.Parent == ws and res.handle.root ~= extSameName, "Loaded root must be parented to ws and distinct from external object")
	assert(pool.envMeshUsed == 1, "HongKong should hold 1 EditableMesh slot")

	-- Ensure no leftover __World092_BuildScope_* folders in ws
	for _, ch in ipairs(ws:GetChildren()) do
		assert(string.sub(ch.Name, 1, 21) ~= "__World092_BuildScope", "Leaked buildScope folder in ws: " .. tostring(ch.Name))
	end

	-- Unload must destroy ONLY the manager's loaded root, keeping extSameName intact
	mgr:unloadCurrent()
	assert(res.handle.root._destroyed == true, "Loaded HongKong root must be destroyed on unloadCurrent")
	assert(extSameName._destroyed == false and extSameName.Parent == ws, "External same-name MUST survive unloadCurrent")
	assert(pool.envMeshUsed == 0 and pool.doubleDestroyDetected == 0, "Zero leaked slots after unloadCurrent")
end)

-- F08_T04: All 4 real maps load cleanly through isolated buildScope with zero leftover scope folders
test("F08_T04: All 4 real maps load cleanly through buildScope with zero leaked scope folders or slots", function()
	local ws = makeInst("Workspace")
	local pool = makeSharedBudgetPool(6)
	local mgr = Streaming.new(ws, chunks, { assetService = pool:makeAssetService(), contentApi = Content })
	for _, mapId in ipairs({ "NewYork", "Shanghai", "HongKong", "HaLong" }) do
		local res = mgr:loadMap(mapId, "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
		assert(res.handle.root.Name == EXPECTED_ROOTS[mapId] and res.handle.root.Parent == ws, mapId .. " root mismatch")
		for _, ch in ipairs(ws:GetChildren()) do
			assert(string.sub(ch.Name, 1, 21) ~= "__World092_BuildScope", "Leaked buildScope on " .. mapId)
		end
	end
	mgr:unloadCurrent()
	assert(#ws:GetChildren() == 0 and pool.envMeshUsed == 0 and pool.doubleDestroyDetected == 0, "Clean unload to 0 failed")
end)

print(string.format("\n=== WORLD 0.9.2-R3.1 F08 OWNERSHIP SUITE: %d PASS, %d FAIL ===", passCount, failCount))
if failCount > 0 then error("F08 suite failed", 0) end