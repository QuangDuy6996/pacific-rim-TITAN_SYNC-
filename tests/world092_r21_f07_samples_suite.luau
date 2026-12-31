--!strict
-- tests/world092_r21_f07_samples_suite.luau
-- TITAN SYNC ALPHA 0.9.2-R2.1 — F07 PERFORMANCE SAMPLE-COUNT RELIABILITY SUITE
-- Uses REAL Probe.newFrameSampler (warmupDropFrames=2), real @lune/roblox strict Enum,
-- and inspects ACTUAL console textLine, HUD hudSummary, and QaRig.formatHudSnapshot.perfMemLine!
--   * F07_T01: 2 input frames (drop 2 -> N=0) MUST report INSUFFICIENT_SAMPLES, p50=N/A, p95=N/A across report/HUD/console (NEVER p50=0/p95=0).
--   * F07_T02: 3 input frames (drop 2 -> N=1 with 7068.46ms slow frame) MUST report INSUFFICIENT_SAMPLES, p50=N/A, p95=N/A, while preserving raw sample, max=7068.46ms, dur, RAM, callback max.
--   * F07_T03: 12 input frames (drop 2 -> N=10 incl. 120ms slow spike) MUST report OK with exact current nearest-rank p50/p95, NEVER dropping slow frames, synced across report/HUD/console.
--   * F07_T04: 4-map isolation (NY N=10 -> SH N=1 -> HK N=0 -> HL N=10) verifies zero sample mixing across maps under strict Enum.
--   * F07_T05: HUD 1066x634 viewport scaling & AutoQA rbxlx F07 token/format check.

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

-- Strict Roblox Enum backed by @lune/roblox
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
	function svc:CreateEditableMeshAsync() return self:CreateEditableMesh() end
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
local QaRig = loadMod("World091QaCameraRig", "src/client/World091QaCameraRig.luau", "client")
loadMod("World092BudgetGovernor", "src/client/World092BudgetGovernor.luau", "client")
local Probe = loadMod("World092CorridorProbe", "src/client/World092CorridorProbe.luau", "client")
loadMod("WorldNewYork", "src/client/WorldNewYork.luau", "client")
loadMod("WorldShanghai", "src/client/WorldShanghai.luau", "client")
loadMod("WorldHongKong080", "src/client/WorldHongKong080.luau", "client")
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

local function has(str: string, sub: string): boolean
	return string.find(str, sub, 1, true) ~= nil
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

-- F07_T01: 2 input frames (drop 2 -> N=0)
test("F07_T01: 2 input frames (N=0) -> INSUFFICIENT_SAMPLES, p50=N/A, p95=N/A across report/HUD/console", function()
	local ws = makeInst("Workspace")
	local mgr = Streaming.new(ws, chunks, { assetService = makeMockAssetService(2) })
	local loaded = mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })

	local sampler = Probe.newFrameSampler({ warmupDropFrames = 2, maxSamples = 4096 })
	sampler:beginMap("NewYork")
	sampler:recordFrame(0.450, 1.20) -- transition 1 (dropped)
	sampler:recordFrame(0.320, 0.85) -- transition 2 (dropped)
	local fs0 = sampler:finishMap()

	assert(fs0.sampleCount == 0, "Expected N=0, got " .. tostring(fs0.sampleCount))
	assert(fs0.droppedTransitionFrames == 2, "Expected drop=2")
	assert(fs0.sampleStatus == "INSUFFICIENT_SAMPLES", "Expected sampleStatus=INSUFFICIENT_SAMPLES, got " .. tostring(fs0.sampleStatus))
	assert(fs0.insufficientSamples == true, "Expected insufficientSamples=true")
	assert(fs0.frameP50Ms == nil and fs0.frameP95Ms == nil, "Expected nil p50/p95 for N=0, got p50=" .. tostring(fs0.frameP50Ms) .. " p95=" .. tostring(fs0.frameP95Ms))
	assert(fs0.callbackP50Ms == nil and fs0.callbackP95Ms == nil, "Expected nil callback p50/p95 for N=0")
	assert(fs0.durationSec == 0 and fs0.frameMaxMs == 0 and fs0.callbackMaxMs == 0, "Expected 0 raw dur/max for N=0")

	local tel = mgr.pipeline:getTelemetry(loaded.handle.root)
	local rep, consoleLine = Probe.measureCorridor({
		mapId = "NewYork", corridor = loaded.corridor, telemetry = tel,
		pipeline = mgr.pipeline, sceneRoot = loaded.handle.root, frameStats = fs0,
		p50Ms = fs0.frameP50Ms, p95Ms = fs0.frameP95Ms,
		memBeforeMB = 1877.2, memAfterMB = 1889.7,
		runEnvironment = "STUDIO_PLAY_AUTOQA", buildHash = "r21-test",
	})
	local hudLine = Probe.hudSummary(rep)
	local snap = QaRig.formatHudSnapshot({
		mapId = "NewYork", buildHash = "r21-test", preset = "Night", profile = "BALANCED",
		camLabel = "ShoulderLocked", telemetry = tel,
		p50Ms = fs0.frameP50Ms, p95Ms = fs0.frameP95Ms, frameStats = fs0,
		memBeforeMB = 1877.2, memAfterMB = 1889.7, modeTag = "QA_DEMO", envTier = 3,
	})

	assert(rep.performance.sampleStatus == "INSUFFICIENT_SAMPLES" and rep.performance.p50Ms == nil and rep.performance.p95Ms == nil, "Report performance mismatch for N=0")
	-- Console line checks
	assert(has(consoleLine, "FrameDt(N=0 dur=0.00s drop=2 status=INSUFFICIENT_SAMPLES p50=N/A p95=N/A max=0.00ms)"), "Console line missing F07 N=0 format: " .. consoleLine)
	assert(has(consoleLine, "Cb(p50=N/A p95=N/A max=0.00ms)"), "Console line missing Cb N/A: " .. consoleLine)
	assert(has(consoleLine, "Mem=1877.2->1889.7MB(d=+12.5)"), "Console line missing RAM: " .. consoleLine)
	assert(not has(consoleLine, "p50=0.00ms") and not has(consoleLine, "p95=0.00ms"), "Console line MUST NOT print fake 0.00ms percentiles!")
	-- HUD summary line checks (also enforces F05 <=150 chars)
	assert(#hudLine <= 150, "HUD summary exceeds F05 150-char limit (" .. tostring(#hudLine) .. "): " .. hudLine)
	assert(has(hudLine, "N=0 0.0s INSUFFICIENT_SAMPLES p50/p95=N/A max=0.0"), "HUD summary missing F07 N=0 format: " .. hudLine)
	assert(has(hudLine, "Mem +12.5MB"), "HUD summary missing RAM: " .. hudLine)
	-- HUD perfMemLine checks
	assert(has(snap.perfMemLine, "FrameDt(N=0 dur=0.00s drop=2 status=INSUFFICIENT_SAMPLES) p50=N/A p95=N/A max=0.00ms"), "HUD perfMemLine missing F07 N=0 format: " .. snap.perfMemLine)
	assert(has(snap.perfMemLine, "Callback p50=N/A p95=N/A max=0.00ms"), "HUD perfMemLine missing Callback N/A: " .. snap.perfMemLine)
	assert(has(snap.perfMemLine, "Mem=1877.2->1889.7MB (Delta=+12.5MB)"), "HUD perfMemLine missing RAM: " .. snap.perfMemLine)

	mgr:unloadCurrent()
end)

-- F07_T02: 3 input frames (drop 2 -> N=1 with Codex's exact 7068.46ms Play spike!)
test("F07_T02: 3 input frames (N=1, 7068.46ms) -> INSUFFICIENT_SAMPLES, p50=N/A, p95=N/A, raw max/dur/RAM/cb preserved", function()
	local ws = makeInst("Workspace")
	local mgr = Streaming.new(ws, chunks, { assetService = makeMockAssetService(2) })
	local loaded = mgr:loadMap("Shanghai", "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })

	local sampler = Probe.newFrameSampler({ warmupDropFrames = 2, maxSamples = 4096 })
	sampler:beginMap("Shanghai")
	sampler:recordFrame(0.500, 0.90)     -- transition 1 (dropped)
	sampler:recordFrame(0.250, 0.40)     -- transition 2 (dropped)
	sampler:recordFrame(7.06846, 0.15)   -- single real slow frame (N=1, 7068.46ms!)
	local fs1 = sampler:finishMap()

	assert(fs1.sampleCount == 1, "Expected N=1, got " .. tostring(fs1.sampleCount))
	assert(fs1.sampleStatus == "INSUFFICIENT_SAMPLES" and fs1.insufficientSamples == true, "N=1 MUST be INSUFFICIENT_SAMPLES")
	assert(fs1.frameP50Ms == nil and fs1.frameP95Ms == nil, "N=1 MUST NOT report fake p50/p95=7068.46ms, got p50=" .. tostring(fs1.frameP50Ms))
	assert(fs1.callbackP50Ms == nil and fs1.callbackP95Ms == nil, "N=1 callback p50/p95 MUST be nil")
	-- Raw data & slow frame MUST be preserved!
	assert(math.abs(fs1.frameMaxMs - 7068.46) < 0.01, "Expected raw frameMaxMs=7068.46, got " .. tostring(fs1.frameMaxMs))
	assert(math.abs(fs1.durationSec - 7.068) < 0.01, "Expected raw durationSec=7.068, got " .. tostring(fs1.durationSec))
	assert(math.abs(fs1.callbackMaxMs - 0.15) < 0.001, "Expected raw callbackMaxMs=0.15, got " .. tostring(fs1.callbackMaxMs))
	assert(type(fs1.rawFrameSamplesMs) == "table" and #fs1.rawFrameSamplesMs == 1 and math.abs(fs1.rawFrameSamplesMs[1] - 7068.46) < 0.01, "rawFrameSamplesMs must preserve 7068.46")

	local tel = mgr.pipeline:getTelemetry(loaded.handle.root)
	local rep, consoleLine = Probe.measureCorridor({
		mapId = "Shanghai", corridor = loaded.corridor, telemetry = tel,
		pipeline = mgr.pipeline, sceneRoot = loaded.handle.root, frameStats = fs1,
		p50Ms = fs1.frameP50Ms, p95Ms = fs1.frameP95Ms,
		memBeforeMB = 2138.8, memAfterMB = 2141.6,
		runEnvironment = "STUDIO_PLAY_AUTOQA", buildHash = "r21-test",
	})
	local hudLine = Probe.hudSummary(rep)
	local snap = QaRig.formatHudSnapshot({
		mapId = "Shanghai", buildHash = "r21-test", preset = "Night", profile = "BALANCED",
		camLabel = "ShoulderLocked", telemetry = tel,
		p50Ms = fs1.frameP50Ms, p95Ms = fs1.frameP95Ms, frameStats = fs1,
		memBeforeMB = 2138.8, memAfterMB = 2141.6, modeTag = "QA_DEMO", envTier = 3,
	})

	-- Console checks
	assert(has(consoleLine, "FrameDt(N=1 dur=7.07s drop=2 status=INSUFFICIENT_SAMPLES p50=N/A p95=N/A max=7068.46ms)"), "Console N=1 mismatch: " .. consoleLine)
	assert(has(consoleLine, "Cb(p50=N/A p95=N/A max=0.15ms)"), "Console N=1 callback mismatch: " .. consoleLine)
	assert(has(consoleLine, "Mem=2138.8->2141.6MB(d=+2.8)"), "Console N=1 RAM mismatch: " .. consoleLine)
	assert(not has(consoleLine, "p50=7068.46ms") and not has(consoleLine, "p95=7068.46ms"), "Console MUST NOT report single-frame 7068.46ms as p50/p95!")
	-- HUD summary checks (also enforces F05 <=150 chars)
	assert(#hudLine <= 150, "HUD summary N=1 exceeds F05 150-char limit (" .. tostring(#hudLine) .. "): " .. hudLine)
	assert(has(hudLine, "N=1 7.1s INSUFFICIENT_SAMPLES p50/p95=N/A max=7068.5"), "HUD summary N=1 mismatch: " .. hudLine)
	-- HUD perfMemLine checks
	assert(has(snap.perfMemLine, "FrameDt(N=1 dur=7.07s drop=2 status=INSUFFICIENT_SAMPLES) p50=N/A p95=N/A max=7068.46ms"), "HUD perfMemLine N=1 mismatch: " .. snap.perfMemLine)
	assert(has(snap.perfMemLine, "Callback p50=N/A p95=N/A max=0.15ms"), "HUD perfMemLine N=1 callback mismatch: " .. snap.perfMemLine)

	mgr:unloadCurrent()
end)

-- F07_T03: 12 input frames (drop 2 -> N=10 incl. 120ms slow frame)
test("F07_T03: 12 input frames (N=10, incl. 120ms slow spike) -> OK, exact nearest-rank p50/p95 synced", function()
	local ws = makeInst("Workspace")
	local mgr = Streaming.new(ws, chunks, { assetService = makeMockAssetService(2) })
	local loaded = mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })

	local sampler = Probe.newFrameSampler({ warmupDropFrames = 2, maxSamples = 4096 })
	sampler:beginMap("NewYork")
	-- 2 transition frames (dropped)
	sampler:recordFrame(0.600, 1.50)
	sampler:recordFrame(0.400, 1.10)
	-- 10 real frames: 9x 16.6ms + 1x 120.0ms slow spike (MUST NOT be dropped!)
	for i = 1, 9 do
		sampler:recordFrame(0.0166, 0.10)
	end
	sampler:recordFrame(0.120, 0.80)
	local fs10 = sampler:finishMap()

	assert(fs10.sampleCount == 10, "Expected N=10, got " .. tostring(fs10.sampleCount))
	assert(fs10.sampleStatus == "OK" and fs10.insufficientSamples == false, "N=10 MUST be OK")
	-- Nearest-rank: idx50 = ceil(5)=5 -> 16.6ms; idx95 = ceil(9.5)=10 -> 120.0ms
	assert(fs10.frameP50Ms ~= nil and math.abs(fs10.frameP50Ms - 16.6) < 0.01, "Expected p50=16.6, got " .. tostring(fs10.frameP50Ms))
	assert(fs10.frameP95Ms ~= nil and math.abs(fs10.frameP95Ms - 120.0) < 0.01, "Expected p95=120.0 (slow spike preserved!), got " .. tostring(fs10.frameP95Ms))
	assert(math.abs(fs10.frameMaxMs - 120.0) < 0.01, "Expected max=120.0")
	assert(fs10.callbackP50Ms ~= nil and math.abs(fs10.callbackP50Ms - 0.10) < 0.001, "Expected cb p50=0.10")
	assert(fs10.callbackP95Ms ~= nil and math.abs(fs10.callbackP95Ms - 0.80) < 0.001, "Expected cb p95=0.80")

	local tel = mgr.pipeline:getTelemetry(loaded.handle.root)
	local rep, consoleLine = Probe.measureCorridor({
		mapId = "NewYork", corridor = loaded.corridor, telemetry = tel,
		pipeline = mgr.pipeline, sceneRoot = loaded.handle.root, frameStats = fs10,
		p50Ms = fs10.frameP50Ms, p95Ms = fs10.frameP95Ms,
		memBeforeMB = 1900.0, memAfterMB = 1904.5,
		runEnvironment = "STUDIO_PLAY_AUTOQA", buildHash = "r21-test",
	})
	local hudLine = Probe.hudSummary(rep)
	local snap = QaRig.formatHudSnapshot({
		mapId = "NewYork", buildHash = "r21-test", preset = "Night", profile = "BALANCED",
		camLabel = "ShoulderLocked", telemetry = tel,
		p50Ms = fs10.frameP50Ms, p95Ms = fs10.frameP95Ms, frameStats = fs10,
		memBeforeMB = 1900.0, memAfterMB = 1904.5, modeTag = "QA_DEMO", envTier = 3,
	})

	assert(not has(consoleLine, "INSUFFICIENT_SAMPLES") and not has(consoleLine, "p50=N/A"), "N=10 console must NOT flag insufficient: " .. consoleLine)
	assert(has(consoleLine, "FrameDt(N=10 dur=0.27s drop=2 p50=16.60ms p95=120.00ms max=120.00ms)"), "N=10 console mismatch: " .. consoleLine)
	assert(has(consoleLine, "Cb(p50=0.10ms p95=0.80ms max=0.80ms)"), "N=10 console callback mismatch: " .. consoleLine)
	assert(not has(hudLine, "INSUFFICIENT_SAMPLES") and has(hudLine, "N=10 0.3s p50=16.6 p95=120.0ms"), "N=10 HUD summary mismatch: " .. hudLine)
	assert(not has(snap.perfMemLine, "INSUFFICIENT_SAMPLES") and has(snap.perfMemLine, "FrameDt(N=10 dur=0.27s drop=2) p50=16.60ms p95=120.00ms max=120.00ms"), "N=10 HUD perfMemLine mismatch: " .. snap.perfMemLine)

	mgr:unloadCurrent()
end)

-- F07_T04: Strict per-map sample isolation across all 4 maps (NY N=10 -> SH N=1 -> HK N=0 -> HL N=10)
test("F07_T04: 4-map sample isolation (NY N=10 -> SH N=1 -> HK N=0 -> HL N=10) with zero cross-map leakage", function()
	local ws = makeInst("Workspace")
	local mgr = Streaming.new(ws, chunks, { assetService = makeMockAssetService(2) })
	local sampler = Probe.newFrameSampler({ warmupDropFrames = 2, maxSamples = 4096 })

	-- NY: 12 frames -> N=10 (OK)
	mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
	sampler:beginMap("NewYork")
	for i = 1, 12 do sampler:recordFrame(0.016, 0.10) end
	local sNY = sampler:finishMap()
	assert(sNY.sampleCount == 10 and sNY.sampleStatus == "OK" and sNY.frameP50Ms == 16.0, "NY isolation failed")

	-- SH: 3 frames -> N=1 (INSUFFICIENT_SAMPLES, must NOT inherit NY's 10 samples!)
	mgr:loadMap("Shanghai", "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
	sampler:beginMap("Shanghai")
	sampler:recordFrame(0.20, 0.5); sampler:recordFrame(0.20, 0.5); sampler:recordFrame(0.055, 0.20)
	local sSH = sampler:finishMap()
	assert(sSH.sampleCount == 1 and sSH.sampleStatus == "INSUFFICIENT_SAMPLES" and sSH.frameP50Ms == nil and math.abs(sSH.frameMaxMs - 55.0) < 0.01, "SH contaminated by NY")

	-- HK: 2 frames -> N=0 (INSUFFICIENT_SAMPLES, must NOT inherit SH's 55ms!)
	mgr:loadMap("HongKong", "Night", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
	sampler:beginMap("HongKong")
	sampler:recordFrame(0.10, 0.3); sampler:recordFrame(0.10, 0.3)
	local sHK = sampler:finishMap()
	assert(sHK.sampleCount == 0 and sHK.sampleStatus == "INSUFFICIENT_SAMPLES" and sHK.frameP50Ms == nil and sHK.frameMaxMs == 0, "HK contaminated by SH")

	-- HL: 12 frames -> N=10 (OK, 20ms)
	mgr:loadMap("HaLong", "ClearMorning", "BALANCED", { enforceManifest = true, useBoundedRetry = true })
	sampler:beginMap("HaLong")
	for i = 1, 12 do sampler:recordFrame(0.020, 0.12) end
	local sHL = sampler:finishMap()
	assert(sHL.sampleCount == 10 and sHL.sampleStatus == "OK" and sHL.frameP50Ms == 20.0 and sHL.frameMaxMs == 20.0, "HL isolation failed")

	mgr:unloadCurrent()
end)

-- F07_T05: HUD 1066x634 layout preservation & AutoQA script sync check
test("F07_T05: HUD 1066x634 panel scale & AutoQA script uses shared frameSampler/Probe/QaRig", function()
	local scale1066 = math.clamp(1066.4 / 984, 0.5, 1)
	assert(scale1066 == 1, "Expected 1066.4x634.4 panelScale == 1, got " .. tostring(scale1066))
	local scaleNarrow = math.clamp(687 / 984, 0.5, 1)
	assert(scaleNarrow > 0.69 and scaleNarrow < 0.70, "Expected 687px narrow scale ~0.698")
	local expSrc = fs.readFile("tools/export_world092_autoqa.luau")
	assert(has(expSrc, "Probe.newFrameSampler({ warmupDropFrames = 2"), "AutoQA must use warmupDropFrames=2")
	assert(has(expSrc, "QaRig.formatHudSnapshot"), "AutoQA must use QaRig.formatHudSnapshot")
	assert(has(expSrc, "Probe.hudSummary(rep)"), "AutoQA must use Probe.hudSummary")
	assert(has(expSrc, "l.TextScaled = true"), "AutoQA HUD labels must keep TextScaled=true")
	assert(has(expSrc, "UITextSizeConstraint"), "AutoQA HUD labels must keep UITextSizeConstraint")
end)

print(string.format("\n=== WORLD 0.9.2-R2.1 F07 SAMPLES SUITE: %d PASS, %d FAIL ===", passCount, failCount))
if failCount > 0 then process.exit(1) end
