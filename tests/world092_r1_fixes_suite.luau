--!strict
-- tests/world092_r1_fixes_suite.luau
-- TITAN SYNC ALPHA 0.9.2-R1 — REGRESSION & AUDIT FIXES SUITE FOR AI_SHARED/GEMINI_WORLD092_R1.md
-- Verifies Codex's 3 Studio Play findings (F01 / R05, F02 / R06, F03 / R07) WITHOUT loosening any baseline test:
--   * R1_T01 (F01 P1 R05): Known `dt` sequence WITH slow unclamped frames (> 50ms & > 100ms), post-mount transition
--                          sample-drop policy, separated callback CPU time, and strict per-map isolation using
--                          `Probe.newFrameSampler` (the EXACT function wired into AutoQA!).
--   * R1_T02 (F02 P1 R06): Codex T06 `BLOCK` (`X=[-36,36], Y=[0,60], Z=[0,24], groundY=0`) & center-pillar (`X=[-6,6]`)
--                          MUST fail `roadClearance.pass` INDEPENDENTLY of `shoulderOcclusion`!
--   * R1_T03 (F02 P1 R06): Side-offset intrusion (`ca lệch bên`), out-of-corridor (`ca ngoài tuyến`), empty/unmarked
--                          road (`đường trống`: `roadClearance=PASS` vs `roadMarkingCoverage=FAIL`), and live Play
--                          scene collider AABB vs proxy AABB (`geometrySource` tag)!
--   * R1_T04 (F03 P2 R07): Shanghai 6 logical districts sharing 1 physical `MeshPart` (`W090_EditablePreview_SH_Chunk_A`)
--                          reports BOTH units accurately on HUD & Probe log (`Districts=6` AND `Chunks=1 / MeshParts=1`),
--                          plus direct scene `MeshPart` reconciliation & orphan detection!
--   * R1_T05 (F03 P2 R07): Scene reconciliation across `PREVIEW_HIDDEN`, `FALLBACK_ONLY`, map switching (`NY 2 -> SH 1`),
--                          Cloud PBR vs Cloud No-PBR breakdown, and mid-load async cancellation (`0` leaked scene MeshParts)!

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local task = require("@lune/task")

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
local roblox = require("@lune/roblox")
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
loadMod("HongKongLivingCity080", "src/client/HongKongLivingCity080.luau", "client")
loadMod("HeroCorridor091", "src/client/HeroCorridor091.luau", "client")
local QaRig = loadMod("World091QaCameraRig", "src/client/World091QaCameraRig.luau", "client")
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

-- R1_T01 (F01 P1 R05): True Unclamped Inter-Frame `dt * 1000` vs Separated Callback CPU Time, Warmup Drop & Per-Map Isolation!
check("R1_T01_F01_FrameSampler_UnclampedSlowFrames_SeparatedCallback_PerMapIsolation", function()
	-- Verify AutoQA exporter actually wires `Probe.newFrameSampler({ warmupDropFrames = 2` and `frameSampler:recordFrame(dt, cbMs)`!
	local autoQaSrc = fs.readFile("tools/export_world092_autoqa.luau")
	assert(string.find(autoQaSrc, "Probe.newFrameSampler({ warmupDropFrames = 2", 1, true) ~= nil, "AutoQA does not call Probe.newFrameSampler!")
	assert(string.find(autoQaSrc, "frameSampler:recordFrame(dt, cbMs)", 1, true) ~= nil, "AutoQA does not pass raw unclamped dt to recordFrame!")

	local sampler = Probe.newFrameSampler({ warmupDropFrames = 2, maxSamples = 4096 })

	-- Window 1: NewYork — 2 post-mount transition spikes (240ms, 180ms -> dropped & logged) +
	--           100 steady-state frames: 89 @ 16.0ms, 5 @ 33.0ms, and 6 SLOW UNCLAMPED SPIKE FRAMES @ 125.0ms (> 50ms clamp!)
	--           with separated Lua callback CPU times (94 @ 0.25ms, 6 @ 0.85ms)!
	sampler:beginMap("NewYork")
	sampler:recordFrame(0.240, 1.40) -- transition frame #1 -> dropped!
	sampler:recordFrame(0.180, 0.90) -- transition frame #2 -> dropped!
	for _ = 1, 89 do sampler:recordFrame(0.016, 0.25) end
	for _ = 1, 5 do sampler:recordFrame(0.033, 0.25) end
	for _ = 1, 6 do sampler:recordFrame(0.125, 0.85) end -- 125ms > 50ms! idx95 of 100 MUST land on 125.0ms!

	local ny = sampler:finishMap()
	assert(ny.mapId == "NewYork" and ny.sampleCount == 100, "Expected N=100 samples for NewYork, got " .. tostring(ny.sampleCount))
	assert(ny.droppedTransitionFrames == 2 and math.abs(ny.maxDroppedTransitionMs - 240.0) < 1e-3, "Transition drop accounting wrong")
	-- Exact duration: 89*0.016 + 5*0.033 + 6*0.125 = 1.424 + 0.165 + 0.750 = 2.339s
	assert(math.abs(ny.durationSec - 2.339) < 1e-3, "Expected durationSec=2.339, got " .. tostring(ny.durationSec))
	-- Sorted 1..89 = 16.0ms (idx50 = 50 -> 16.0ms); 90..94 = 33.0ms; 95..100 = 125.0ms (idx95 = 95 -> 125.0ms UNCLAMPED!)
	assert(math.abs(ny.frameP50Ms - 16.0) < 1e-3, "Expected frameP50Ms=16.0, got " .. tostring(ny.frameP50Ms))
	assert(math.abs(ny.frameP95Ms - 125.0) < 1e-3, "Peak clipped! Expected unclamped frameP95Ms=125.0, got " .. tostring(ny.frameP95Ms))
	assert(math.abs(ny.frameMaxMs - 125.0) < 1e-3, "Expected frameMaxMs=125.0, got " .. tostring(ny.frameMaxMs))
	-- Separated callback CPU time: idx50 = 0.25ms, idx95 = 0.85ms (NOT mixed with frameDt!)
	assert(math.abs(ny.callbackP50Ms - 0.25) < 1e-3 and math.abs(ny.callbackP95Ms - 0.85) < 1e-3, "Callback CPU time not separated cleanly!")

	-- Window 2: Shanghai — verify strict per-map isolation (zero bleed from NY's 125ms spikes!)
	sampler:beginMap("Shanghai")
	sampler:recordFrame(0.310, 1.80) -- transition frame #1 -> dropped
	sampler:recordFrame(0.095, 0.70) -- transition frame #2 -> dropped
	for _ = 1, 57 do sampler:recordFrame(0.020, 0.18) end
	for _ = 1, 3 do sampler:recordFrame(0.038, 0.42) end -- idx95 of 60 = ceil(57.0) = 57 -> 20.0ms; idx 58..60 = 38.0ms!
	local sh = sampler:finishMap()
	assert(sh.mapId == "Shanghai" and sh.sampleCount == 60 and sh.droppedTransitionFrames == 2, "Shanghai sample isolation broken")
	assert(math.abs(sh.frameP50Ms - 20.0) < 1e-3 and math.abs(sh.frameP95Ms - 20.0) < 1e-3 and math.abs(sh.frameMaxMs - 38.0) < 1e-3,
		string.format("Shanghai frame stats contaminated by NY: p50=%.2f p95=%.2f max=%.2f", sh.frameP50Ms, sh.frameP95Ms, sh.frameMaxMs))
	assert(math.abs(sampler.completedMaps.NewYork.frameP95Ms - 125.0) < 1e-3, "Completed NY summary mutated after SH switch!")

	return string.format(
		"NY(N=%d dur=%.3fs drop=%d@%.0fms p50=%.1fms p95=%.1fms[UNCLAMPED] cb=%.2f/%.2fms) isolated from SH(N=%d p50=%.1fms max=%.1fms)",
		ny.sampleCount, ny.durationSec, ny.droppedTransitionFrames, ny.maxDroppedTransitionMs,
		ny.frameP50Ms, ny.frameP95Ms, ny.callbackP50Ms, ny.callbackP95Ms,
		sh.sampleCount, sh.frameP50Ms, sh.frameMaxMs
	)
end)

-- R1_T02 (F02 P1 R06): Codex T06 `BLOCK` (`X=[-36,36], Y=[0,60], Z=[0,24]`) & Center Pillar (`X=[-6,6]`) Fail `roadClearance` Independently of `shoulderOcclusion`!
check("R1_T02_F02_CodexT06_CenterBlock_FailsRoadClearance_IndependentOfShoulderOcclusion", function()
	local svc = makeMockAssetService(4)
	local mgr = Streaming.new(WorkspaceMock, realChunks, { maxSlots = 2, assetService = svc, contentApi = Content })

	-- 1) Exact Codex T06 reproduction: `BLOCK` across full road width `X=[-36,36], Y=[0,60], Z=[0,24], groundY=0`
	local loaded1 = mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true })
	table.insert(loaded1.corridor.props, {
		id = "BLOCK", category = "building",
		minX = -36, maxX = 36, minY = 0, maxY = 60, minZ = 0, maxZ = 24, groundY = 0,
	})
	local repBlock, lineBlock = Probe.measureCorridor({
		mapId = "NewYork", corridor = loaded1.corridor, telemetry = mgr.pipeline:getTelemetry(loaded1.handle.root),
		pipeline = mgr.pipeline, sceneRoot = loaded1.handle.root,
		memBeforeMB = 400, memAfterMB = 405, runEnvironment = "CLI_SIMULATION", buildHash = "r1-test",
	})
	assert(repBlock.roadClearance.pass == false, "Codex T06 BLOCK did NOT fail roadClearance.pass!")
	assert(repBlock.roadClearance.minClearWidthU == 0.0 and repBlock.roadClearance.clearWidthU == 0.0,
		"Expected 0.0u clearance for full-width BLOCK, got " .. tostring(repBlock.roadClearance.minClearWidthU))
	assert(table.find(repBlock.roadClearance.narrowestSegment.blockers, "BLOCK") ~= nil, "Narrowest segment missing BLOCK id!")
	assert(repBlock.roadMarkingCoverage.pass == true, "Physical BLOCK should not corrupt roadMarkingCoverage!")
	assert(string.find(lineBlock, "RoadClear=0.0u", 1, true) ~= nil and string.find(lineBlock, "pass=NO", 1, true) ~= nil, "Log line missing RoadClear=0.0u pass=NO")

	-- 2) Independence from `shoulderOcclusion`: Low center median/jersey barrier (`X=[-6,6], Y=[0,9], Z=[-66,-54]`)
	--    Inside NewYork corridor (`zMin=-66..38`), below ShoulderLocked sightline (`eye=(-4,24.5,44) -> target=(8,15.5,-58)` passes at Y~15.9 at Z=-54),
	--    so `shoulderOcclusion == 0% (pass=true)` while splitting `[-36, 36]` into `[-36, -6]=30.0u` and `[6, 36]=30.0u` (< 64u -> `roadClearance.pass=false`)!
	local loaded2 = mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true })
	table.insert(loaded2.corridor.props, {
		id = "CENTER_PILLAR_Z66", category = "building",
		minX = -6, maxX = 6, minY = 0, maxY = 9, minZ = -66, maxZ = -54, groundY = 0,
	})
	local repIndep = Probe.measureCorridor({
		mapId = "NewYork", corridor = loaded2.corridor, telemetry = mgr.pipeline:getTelemetry(loaded2.handle.root),
		pipeline = mgr.pipeline, sceneRoot = loaded2.handle.root,
		memBeforeMB = 400, memAfterMB = 405, runEnvironment = "CLI_SIMULATION", buildHash = "r1-test",
	})
	assert(repIndep.shoulderOcclusion.pass == true and repIndep.shoulderOcclusion.occlusionPct == 0,
		"Expected 0% shoulder occlusion for Z=[-66,-54] low barrier test, got " .. tostring(repIndep.shoulderOcclusion.occlusionPct))
	assert(repIndep.roadClearance.pass == false and math.abs(repIndep.roadClearance.minClearWidthU - 30.0) < 0.2,
		"Center pillar X=[-6,6] MUST yield 30.0u clear width & fail independently of shoulderOcclusion! Got " .. tostring(repIndep.roadClearance.minClearWidthU))
	assert(repIndep.roadClearance.narrowestSegment.z0 == -66 and repIndep.roadClearance.narrowestSegment.z1 == -54,
		"Narrowest segment Z range wrong!")

	mgr:destroy()
	return "Codex T06 BLOCK -> clearWidth=0.0u (pass=false); Center pillar Z[-66..-54] -> ShoulderOcc=0% (pass=true) while RoadClear=30.0u (pass=false)"
end)

-- R1_T03 (F02 P1 R06): Side-Offset (`lệch bên`), Out-of-Route (`ngoài tuyến`), Empty/Unmarked Road (`đường trống`) & Play Scene Collider Source!
check("R1_T03_F02_SideOffset_OutOfRoute_EmptyUnmarkedRoad_And_PlayColliderGeometrySource", function()
	local svc = makeMockAssetService(4)
	local mgr = Streaming.new(WorkspaceMock, realChunks, { maxSlots = 2, assetService = svc, contentApi = Content })

	-- Measure clean NY baseline first (70.9u due to curb signal masts at X=+-35.5)
	local sBase = mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true })
	local rBase = Probe.measureCorridor({
		mapId = "NewYork", corridor = sBase.corridor, telemetry = mgr.pipeline:getTelemetry(sBase.handle.root),
		pipeline = mgr.pipeline, memBeforeMB = 380, memAfterMB = 382, runEnvironment = "CLI_SIMULATION",
	})
	local baseClearNY = rBase.roadClearance.minClearWidthU
	assert(rBase.roadClearance.pass == true and baseClearNY >= 70.0, "Clean NY baseline failed!")

	-- Case A: Side-offset intrusion (`ca lệch bên`: `X=[14, 48], Z=[-42, -30]` -> leaves `[-36, 14] = 50.0u < 64.0u` -> FAIL!)
	local sSide = mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true })
	table.insert(sSide.corridor.props, {
		id = "SIDE_INTRUDER_EAST", category = "building",
		minX = 14, maxX = 48, minY = 0, maxY = 24, minZ = -42, maxZ = -30, groundY = 0,
	})
	local rSide = Probe.measureCorridor({
		mapId = "NewYork", corridor = sSide.corridor, telemetry = mgr.pipeline:getTelemetry(sSide.handle.root),
		pipeline = mgr.pipeline, memBeforeMB = 380, memAfterMB = 382, runEnvironment = "CLI_SIMULATION",
	})
	assert(rSide.roadClearance.pass == false and math.abs(rSide.roadClearance.minClearWidthU - 50.0) < 0.2,
		"Side intrusion X=[14,48] expected 50.0u FAIL, got " .. tostring(rSide.roadClearance.minClearWidthU))
	assert(rSide.roadClearance.geometrySource == "CORRIDOR_PROPS_PROXY_ONLY", "Expected CORRIDOR_PROPS_PROXY_ONLY when sceneRoot omitted")

	-- Case B: Out-of-route obstacles (`ca ngoài tuyến`: sidewalk building `X=[40, 72]` outside `[-36,36]` + building `Z=[50, 80]` beyond `corridorAxisZMax=38` + overhead bridge `Y=[38, 46]`) -> PASS (unchanged from baseline)!
	local sOut = mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true })
	table.insert(sOut.corridor.props, { id = "OUT_X", category = "building", minX = 40, maxX = 72, minY = 0, maxY = 50, minZ = -30, maxZ = 10, groundY = 0 })
	table.insert(sOut.corridor.props, { id = "OUT_Z", category = "building", minX = -36, maxX = 36, minY = 0, maxY = 50, minZ = 50, maxZ = 80, groundY = 0 })
	table.insert(sOut.corridor.props, { id = "OVERHEAD_38U", category = "obstacle", minX = -36, maxX = 36, minY = 38, maxY = 46, minZ = -20, maxZ = -10, groundY = 0 })
	local rOut = Probe.measureCorridor({
		mapId = "NewYork", corridor = sOut.corridor, telemetry = mgr.pipeline:getTelemetry(sOut.handle.root),
		pipeline = mgr.pipeline, memBeforeMB = 380, memAfterMB = 382, runEnvironment = "CLI_SIMULATION",
	})
	assert(rOut.roadClearance.pass == true and math.abs(rOut.roadClearance.minClearWidthU - baseClearNY) < 0.1,
		"Out-of-route obstacles falsely reduced roadClearance: " .. tostring(rOut.roadClearance.minClearWidthU))

	-- Case C1 (F04): the real Shanghai props stay (lamps SH_BundLamp_03/04 narrow it to 67.7u); wiping the markings changes ONLY the coverage!
	local sEmpty = mgr:loadMap("Shanghai", "Night", "BALANCED", { enforceManifest = true })
	local function measureSH()
		return (Probe.measureCorridor({
			mapId = "Shanghai", corridor = sEmpty.corridor, telemetry = mgr.pipeline:getTelemetry(sEmpty.handle.root),
			pipeline = mgr.pipeline, memBeforeMB = 380, memAfterMB = 382, runEnvironment = "CLI_SIMULATION",
		}))
	end
	local propCount = #sEmpty.corridor.props
	local rMarked = measureSH()
	assert(rMarked.roadMarkingCoverage.coveragePct == 100, "Shanghai fixture must start fully marked!")
	sEmpty.corridor.roadMarksZ = {}
	local rUnmarked = measureSH()
	assert(#sEmpty.corridor.props == propCount and table.find(rUnmarked.roadClearance.narrowestSegment.blockers, "SH_BundLamp_03") ~= nil
		and table.find(rUnmarked.roadClearance.narrowestSegment.blockers, "SH_BundLamp_04") ~= nil, "Shanghai lamps must stay in the fixture!")
	assert(rUnmarked.roadClearance.minClearWidthU == rMarked.roadClearance.minClearWidthU,
		string.format("Markings changed the physical width: %.1f -> %.1f", rMarked.roadClearance.minClearWidthU, rUnmarked.roadClearance.minClearWidthU))
	assert(rUnmarked.roadClearance.pass == true and rUnmarked.roadClearance.minClearWidthU >= 64.0, "Shanghai with its lamps must keep the physical 64u!")
	assert(rUnmarked.roadMarkingCoverage.pass == false and rUnmarked.roadMarkingCoverage.coveragePct == 0, "Unmarked Shanghai MUST fail roadMarkingCoverage.pass!")

	-- Case C2 (`đường trống`): a fixture with 0 obstacles and 0 markings -> the whole 72u, coverage 0!
	sEmpty.corridor.props = {} -- this fixture only: the map keeps its lamps
	local rEmpty = measureSH()
	assert(rEmpty.roadClearance.pass == true and rEmpty.roadClearance.minClearWidthU >= 68.0 and rEmpty.roadClearance.minClearWidthU == 72.0,
		"Empty road must give the full 72u, got " .. tostring(rEmpty.roadClearance.minClearWidthU))
	assert(rEmpty.roadMarkingCoverage.pass == false and rEmpty.roadMarkingCoverage.coveragePct == 0 and rEmpty.roadMarkingCoverage.unmarkedSlices > 0,
		"Unmarked road MUST fail roadMarkingCoverage.pass!")

	-- Case C3: the physical limit itself: 64.0u passes, 63.5u does not!
	local function edge(minX: number)
		sEmpty.corridor.props = { { id = "EDGE", category = "obstacle", minX = minX, maxX = 36, minY = 0, maxY = 12, minZ = -60, maxZ = -50, groundY = 0 } }
		return measureSH().roadClearance
	end
	local at64, under64 = edge(28), edge(27.5)
	assert(at64.minClearWidthU == 64.0 and at64.pass == true, "64.0u must pass, got " .. tostring(at64.minClearWidthU))
	assert(under64.minClearWidthU == 63.5 and under64.pass == false, "63.5u must fail, got " .. tostring(under64.minClearWidthU))

	-- Case D: Live Play Scene Collider (`CanCollide = true` Part inside `sceneRoot`, NOT in `corridor.props`!) -> caught & tagged `PLAY_COLLIDERS_AND_CORRIDOR_PROPS`!
	local sPlay = mgr:loadMap("Shanghai", "Night", "BALANCED", { enforceManifest = true })
	local liveWall = makeInst("Part")
	liveWall.Name = "LivePlayColliderWall"
	liveWall.CanCollide = true; liveWall.Transparency = 0
	liveWall.Size = Vector3.new(24, 18, 12) -- spans X=[-12, +12] -> leaves 24.0u on each side!
	liveWall.CFrame = CFrame.new(0, 9, -90)
	liveWall.Parent = sPlay.handle.root
	local rPlay = Probe.measureCorridor({
		mapId = "Shanghai", corridor = sPlay.corridor, telemetry = mgr.pipeline:getTelemetry(sPlay.handle.root),
		pipeline = mgr.pipeline, sceneRoot = sPlay.handle.root,
		memBeforeMB = 380, memAfterMB = 382, runEnvironment = "STUDIO_PLAY_AUTOQA",
	})
	assert(rPlay.roadClearance.geometrySource == "PLAY_COLLIDERS_AND_CORRIDOR_PROPS" and rPlay.roadClearance.sceneCollidersScanned >= 1,
		"Expected PLAY_COLLIDERS_AND_CORRIDOR_PROPS, got " .. tostring(rPlay.roadClearance.geometrySource))
	assert(rPlay.roadClearance.pass == false and math.abs(rPlay.roadClearance.minClearWidthU - 24.0) < 0.2,
		"Live Play scene collider X=[-12,12] was NOT caught! clearWidth=" .. tostring(rPlay.roadClearance.minClearWidthU))

	mgr:destroy()
	return "SideOffset=50.0u(FAIL), OutOfRoute=PASS, " .. string.format("SH marks 100->0%% width %.1fu->%.1fu", rMarked.roadClearance.minClearWidthU, rUnmarked.roadClearance.minClearWidthU)
		.. ", EmptyRoad=72.0u(PASS,Markings=0%/FAIL), 64.0u=PASS 63.5u=FAIL, PlaySceneCollider=24.0u(FAIL, src=PLAY_COLLIDERS_AND_CORRIDOR_PROPS)"
end)

-- R1_T04 (F03 P2 R07): Shanghai 6 Districts Sharing 1 Physical `MeshPart` Reconciled Directly Against Scene on Both HUD & Log!
check("R1_T04_F03_Shanghai6Districts_1Chunk_1SceneMeshPart_HudAndLogReconciled", function()
	local svc = makeMockAssetService(4)
	local mgr = Streaming.new(WorkspaceMock, realChunks, { maxSlots = 2, assetService = svc, contentApi = Content })

	local shLoaded = mgr:loadMap("Shanghai", "Night", "BALANCED", { enforceManifest = true })
	local shRoot = shLoaded.handle.root
	local tel = mgr.pipeline:getTelemetry(shRoot)
	local rep, logLine = Probe.measureCorridor({
		mapId = "Shanghai", corridor = shLoaded.corridor, telemetry = tel,
		pipeline = mgr.pipeline, sceneRoot = shRoot,
		memBeforeMB = 390, memAfterMB = 394, runEnvironment = "STUDIO_PLAY_AUTOQA", buildHash = "r1-f03",
	})
	-- F05: the panel is 944px wide with Code 10 (under 6px a letter): one line each, the full detail stays in the log
	local short = Probe.hudSummary(rep)
	assert(#short <= 150 and not string.find(short, "\n") and string.find(short, "D=6 C=1 MP=1/1 sync OK", 1, true), "HUD summary wrong or too long: " .. short)
	assert(#logLine > #short and string.find(logLine, "min@Z[", 1, true), "Log lost its detail!")
	local hud = QaRig.formatHudSnapshot({
		mapId = "Shanghai", buildHash = "r1-f03", preset = "Night", profile = "BALANCED",
		camLabel = "Shoulder", telemetry = tel, p50Ms = 16.6, p95Ms = 22.0,
		memBeforeMB = 390, memAfterMB = 394, modeTag = "QA_DEMO", envTier = 3,
	})

	-- Verify exact 3-unit separation: 6 logical districts vs 1 chunk vs 1 physical scene MeshPart!
	assert(rep.districts.total == 6 and rep.districts.preview == 6, "Expected 6 preview districts in Shanghai")
	assert(rep.chunks.configured == 1 and rep.chunks.mounted == 1 and rep.chunks.editableSlotsHeld == 1, "Expected 1 mounted chunk & 1 editable slot in Shanghai")
	assert(rep.meshParts.sceneVerified == true and rep.meshParts.reconciled == true, "Scene reconciliation not verified!")
	assert(rep.meshParts.sceneTotal == 1 and rep.meshParts.heldTotal == 1 and rep.meshParts.visibleTotal == 1 and rep.meshParts.hiddenTotal == 0,
		string.format("Expected 1 physical MeshPart in Shanghai, got scene=%d held=%d vis=%d", rep.meshParts.sceneTotal, rep.meshParts.heldTotal, rep.meshParts.visibleTotal))
	assert(rep.meshParts.previewHeld == 1 and rep.meshParts.previewVisible == 1 and rep.meshParts.cloudPbrHeld == 0, "Preview MeshPart breakdown wrong")
	assert(rep.meshParts.sceneMeshNames[1] == "W090_EditablePreview_SH_Chunk_A", "Unexpected scene MeshPart name: " .. tostring(rep.meshParts.sceneMeshNames[1]))

	-- Verify BOTH HUD and Probe log string explicitly show Districts=6 AND Chunks=1/1 AND MeshParts=1!
	assert(string.find(logLine, "Districts(6: CloudPBR=0 CloudNoPBR=0 Prev=6", 1, true) ~= nil, "Log missing Districts(6:...)")
	assert(string.find(logLine, "Chunks(mnt=1/1 slots=1/2)", 1, true) ~= nil, "Log missing Chunks(mnt=1/1...)")
	assert(string.find(logLine, "MeshParts(scene=1 held=1 vis=1 hid=0 sync=OK | CloudPBR=0/0 CloudNoPBR=0/0 Prev=1/1)", 1, true) ~= nil, "Log missing MeshParts(scene=1...)")
	assert(string.find(hud.assetCountLine, "DISTRICTS(6):", 1, true) ~= nil and string.find(hud.assetCountLine, "CHUNKS=1/1", 1, true) ~= nil and string.find(hud.assetCountLine, "MESHPARTS(Scene=1 Held=1 Vis=1 Hid=0", 1, true) ~= nil,
		"HUD assetCountLine missing separated units: " .. hud.assetCountLine)

	-- Inject an orphan untracked MeshPart directly into shRoot -> scene reconciliation MUST flag `reconciled == false` (`sync=MISMATCH`)!
	local orphan = makeInst("MeshPart")
	orphan.Name = "Orphan_Stale_MeshPart"
	orphan.Parent = shRoot
	local repMismatch, lineMismatch = Probe.measureCorridor({
		mapId = "Shanghai", corridor = shLoaded.corridor, telemetry = mgr.pipeline:getTelemetry(shRoot),
		pipeline = mgr.pipeline, sceneRoot = shRoot,
		memBeforeMB = 390, memAfterMB = 394, runEnvironment = "STUDIO_PLAY_AUTOQA",
	})
	assert(repMismatch.meshParts.sceneTotal == 2 and repMismatch.meshParts.heldTotal == 1 and repMismatch.meshParts.externalOrOrphanInScene == 1 and repMismatch.meshParts.reconciled == false,
		"Orphan MeshPart in scene was NOT flagged as mismatch!")
	assert(string.find(lineMismatch, "sync=MISMATCH", 1, true) ~= nil, "Log line did not print sync=MISMATCH on orphan MeshPart!")
	orphan:Destroy()

	mgr:destroy()
	return "Shanghai reports Districts=6, Chunks=1/1, MeshParts=1 (W090_EditablePreview_SH_Chunk_A, sync=OK) on HUD & log; orphan detection flags sync=MISMATCH"
end)

-- R1_T05 (F03 P2 R07): Hidden (`PREVIEW_HIDDEN`), Fallback (`FALLBACK_ONLY`), Map Switch (`NY 2 -> SH 1`), Cloud PBR vs No-PBR & Mid-Load Cancel!
check("R1_T05_F03_Hidden_Fallback_MapSwitch_CloudPbrSplit_And_MidLoadCancel", function()
	local svc = makeMockAssetService(6)
	local mgr = Streaming.new(WorkspaceMock, realChunks, { maxSlots = 2, assetService = svc, contentApi = Content })

	-- 1) NewYork AUTO_BEST: 7 districts, 2 chunks, 2 visible MeshParts in scene
	local ny = mgr:loadMap("NewYork", "Night", "BALANCED", { enforceManifest = true })
	local uNy = mgr.pipeline:reconcileSceneMeshParts(ny.handle.root)
	assert(uNy.districts.total == 7 and uNy.chunks.mounted == 2 and uNy.meshParts.sceneTotal == 2 and uNy.meshParts.visibleTotal == 2 and uNy.meshParts.reconciled == true,
		"NY expected 7 districts, 2 chunks, 2 visible MeshParts")

	-- 2) PREVIEW_HIDDEN: still holds 2 MeshParts in scene, but `visibleTotal == 0, hiddenTotal == 2, previewVisible == 0, previewHeld == 2`!
	mgr:setDisplayMode("PREVIEW_HIDDEN")
	local uHid = mgr.pipeline:reconcileSceneMeshParts(ny.handle.root)
	assert(uHid.meshParts.sceneTotal == 2 and uHid.meshParts.heldTotal == 2 and uHid.meshParts.visibleTotal == 0 and uHid.meshParts.hiddenTotal == 2 and uHid.meshParts.previewVisible == 0 and uHid.meshParts.previewHeld == 2 and uHid.meshParts.reconciled == true,
		"PREVIEW_HIDDEN MeshPart held/visible reconciliation failed!")

	-- 3) Map switch NY -> SH while PREVIEW_HIDDEN: scene MeshParts drop `2 -> 1`, hidden (`vis=0, hid=1`), 0 remaining in Workspace from NY!
	local shHid = mgr:loadMap("Shanghai", "Night", "BALANCED", { enforceManifest = true })
	local uShHid = mgr.pipeline:reconcileSceneMeshParts(shHid.handle.root)
	assert(uShHid.districts.total == 6 and uShHid.meshParts.sceneTotal == 1 and uShHid.meshParts.visibleTotal == 0 and uShHid.meshParts.hiddenTotal == 1 and uShHid.meshParts.reconciled == true,
		"NY->SH switch in PREVIEW_HIDDEN failed reconciliation!")

	-- 4) FALLBACK_ONLY: evicts all MeshParts -> `districts.fallback == 6, chunks.mounted == 0, meshParts.sceneTotal == 0, heldTotal == 0, visibleTotal == 0`!
	mgr:setDisplayMode("FALLBACK_ONLY")
	local uFb = mgr.pipeline:reconcileSceneMeshParts(shHid.handle.root)
	assert(uFb.districts.fallback == 6 and uFb.chunks.mounted == 0 and uFb.chunks.editableSlotsHeld == 0 and uFb.meshParts.sceneTotal == 0 and uFb.meshParts.heldTotal == 0 and uFb.meshParts.visibleTotal == 0 and uFb.meshParts.reconciled == true,
		"FALLBACK_ONLY did not reconcile to 0 scene MeshParts!")
	mgr:destroy()

	-- 5) Cloud PBR vs Cloud No-PBR MeshPart breakdown + Mid-Load Async Cancellation (`0` stale scene MeshParts)!
	local pCloud = Pipeline.new({
		maxSlots = 2, assetService = svc, contentApi = Content,
		contentProvider = {
			PreloadAsync = function(_, uris, cb)
				task.wait(0.03)
				for _, u in ipairs(uris) do
					cb(u, if u == "rbxassetid://910004" then Enum.AssetFetchStatus.Failure else Enum.AssetFetchStatus.Success)
				end
			end,
		},
	})
	local rootCancel = makeInst("Folder")
	local rootActive = makeInst("Folder")
	local cancelRes: any = nil
	task.spawn(function()
		cancelRes = pCloud:mountMapChunks("NewYork", rootCancel, {
			{ chunkId = "ny_c1", mapId = "NewYork", districts = { "ny_empire_state" }, robloxAssetId = "rbxassetid://900001", expectedVerts = 20, expectedTris = 10, cloudMaterial = { colorMap = "rbxassetid://910001", normalMap = "rbxassetid://910002" } },
		})
	end)
	task.wait(0.01) -- cancel NY mid-PreloadAsync by starting SH with 2 Cloud MeshParts (1 verified PBR + 1 failed texture -> NoPBR)!
	pCloud:mountMapChunks("Shanghai", rootActive, {
		{ chunkId = "sh_pbr_ok", mapId = "Shanghai", districts = { "sh_holy_trinity" }, robloxAssetId = "rbxassetid://900002", expectedVerts = 20, expectedTris = 10, cloudMaterial = { colorMap = "rbxassetid://910001", normalMap = "rbxassetid://910002" } },
		{ chunkId = "sh_pbr_fail", mapId = "Shanghai", districts = { "sh_apartments" }, robloxAssetId = "rbxassetid://900003", expectedVerts = 20, expectedTris = 10, cloudMaterial = { colorMap = "rbxassetid://910003", normalMap = "rbxassetid://910004" } },
	})
	task.wait(0.05)

	assert(cancelRes and cancelRes.cancelled == true and #rootCancel:GetDescendants() == 0, "Cancelled load left stale MeshPart in rootCancel!")
	local uCloud = pCloud:reconcileSceneMeshParts(rootActive)
	assert(uCloud.meshParts.sceneTotal == 2 and uCloud.meshParts.heldTotal == 2 and uCloud.meshParts.visibleTotal == 2 and uCloud.meshParts.reconciled == true,
		"Active Cloud scene MeshPart count mismatch after cancellation!")
	assert(uCloud.meshParts.cloudPbrHeld == 1 and uCloud.meshParts.cloudPbrVisible == 1 and uCloud.meshParts.cloudNoPbrHeld == 1 and uCloud.meshParts.cloudNoPbrVisible == 1 and uCloud.meshParts.previewHeld == 0,
		"CloudPBR vs CloudNoPBR MeshPart split wrong!")

	pCloud:destroy(); rootCancel:Destroy(); rootActive:Destroy()
	assert(svc._state.used == 0, "Leaked EditableMesh slots!")
	return "NY(7d/2mp)->Hidden(2held/0vis)->SH(6d/1held/0vis)->Fallback(6fb/0mp)->MidCancel(0 stale)+Cloud(1 PBR + 1 NoPBR, sync=OK)"
end)

print(string.format("\nWORLD092_R1_FIXES_SUITE: %d/%d PASS (%d FAIL)", passed, passed + failed, failed))
if failed > 0 then process.exit(1) end
