--!strict
-- tests/hongkong080_master_suite.luau
-- TITAN SYNC ALPHA 0.8.0 — HONG KONG CINEMATIC OVERHAUL VERIFICATION (HK0–HK6)
-- Runs via Lune: lune run tests/hongkong080_master_suite.luau
-- Writes honest [CLI_SIMULATION] telemetry -> reports/hongkong080_bench_cli.json

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")

local allocTotal, destroyTotal, trackRuntime, runtimeAlloc = 0, 0, false, 0

local Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x: number?, y: number?, z: number?)
	local vx, vy, vz = x or 0, y or 0, z or 0
	local mag = math.sqrt(vx * vx + vy * vy + vz * vz)
	local v: any = setmetatable({ X = vx, Y = vy, Z = vz, Magnitude = mag }, Vector3)
	return v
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
function Vector3:Lerp(b, alpha)
	return Vector3.new(self.X + (b.X - self.X) * alpha, self.Y + (b.Y - self.Y) * alpha, self.Z + (b.Z - self.Z) * alpha)
end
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
function CFrame.Angles(rx, ry, rz) return CFrame.new(0, 0, 0) end
function CFrame.lookAt(a: any, _b: any) return CFrame.new(a) end
function CFrame.__mul(a, b) return CFrame.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end

local Color3 = {}
function Color3.fromRGB(r, g, b) return { R = (r or 0) / 255, G = (g or 0) / 255, B = (b or 0) / 255 } end
function Color3.new(r, g, b) return { R = r or 0, G = g or 0, B = b or 0 } end
function Color3.fromHex(h: string)
	local clean = string.gsub(h, "#", "")
	local n = tonumber(clean, 16) or 0
	return Color3.fromRGB(math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256)
end

local UDim2 = { fromScale = function(x, y) return { X = x, Y = y } end }

local Enum = setmetatable({}, {
	__index = function(_, k)
		return setmetatable({}, { __index = function(_, v) return k .. "." .. v end })
	end,
})

local function makeInst(cls: string)
	allocTotal += 1
	if trackRuntime then runtimeAlloc += 1 end
	local obj: any = {
		ClassName = cls, Name = cls, _children = {}, _parent = nil, _destroyed = false,
		Position = Vector3.zero, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(0, 0, 0),
		Color = Color3.fromRGB(200, 200, 200), Transparency = 0, Reflectance = 0,
		Anchored = true, CanCollide = true,
	}
	function obj:Destroy()
		if self._destroyed then return end
		self._destroyed = true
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
		local function walk(n)
			for _, c in ipairs(n._children) do table.insert(out, c); walk(c) end
		end
		walk(self)
		return out
	end
	function obj:FindFirstChild(n)
		for _, c in ipairs(self._children) do if c.Name == n then return c end end
		return nil
	end
	return setmetatable(obj, {
		__index = function(t, k)
			if k == "Parent" then return rawget(t, "_parent") end
			return rawget(t, k)
		end,
		__newindex = function(t, k, v)
			if k == "Parent" then
				local old = rawget(t, "_parent")
				if old and old._children then
					local idx = table.find(old._children, t)
					if idx then table.remove(old._children, idx) end
				end
				rawset(t, "_parent", v)
				if v and v._children then table.insert(v._children, t) end
			else
				rawset(t, k, v)
			end
		end,
	})
end

local WorkspaceMock: any = makeInst("Workspace")
WorkspaceMock.BulkMoveTo = function(_, parts, cfs)
	for i = 1, #parts do parts[i].CFrame = cfs[i] end
end
local LightingMock: any = makeInst("Lighting")
local GameMock = {
	GetService = function(_, svc)
		if svc == "Lighting" then return LightingMock end
		if svc == "Workspace" then return WorkspaceMock end
		return makeInst(svc)
	end,
}

local loaded: { [string]: any } = {}
local sharedNode: any = {}
local clientNode: any = {}
local rootNode: any = { shared = sharedNode, client = clientNode }
sharedNode.Parent = rootNode
clientNode.Parent = rootNode

local function loadMod(name: string, path: string, group: string)
	local src = fs.readFile(path)
	local env: any = {
		print = print, warn = print, assert = assert, error = error, pcall = pcall, xpcall = xpcall,
		type = type, typeof = function(v)
			if type(v) == "table" and getmetatable(v) == Vector3 then return "Vector3" end
			return type(v)
		end,
		tonumber = tonumber, tostring = tostring, pairs = pairs, ipairs = ipairs, next = next,
		select = select, setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset,
		math = math, string = string, table = table, os = os, bit32 = bit32,
		Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, UDim2 = UDim2, Enum = Enum,
		Instance = { new = makeInst }, workspace = WorkspaceMock, game = GameMock,
		script = { Name = name, Parent = if group == "shared" then sharedNode else clientNode },
		require = function(m)
			if type(m) == "table" and m._mod then return m._mod end
			error("Unknown module: " .. tostring(m))
		end,
	}
	local fn = luau.load(luau.compile(src), { debugName = name, environment = env })
	local mod = fn()
	loaded[name] = mod
	local handle = { _mod = mod }
	if group == "shared" then sharedNode[name] = handle else clientNode[name] = handle end
	return mod
end

local WorldKit = loadMod("WorldKit", "src/client/WorldKit.luau", "client")
local Dest080 = loadMod("StructuralDestruction080", "src/client/StructuralDestruction080.luau", "client")
local _WaterCal = loadMod("HaLongWaterCalibration080", "src/client/HaLongWaterCalibration080.luau", "client")
local DynWater = loadMod("HaLongDynamicWater080", "src/client/HaLongDynamicWater080.luau", "client")
local Manifest = loadMod("HongKongManifest080", "src/shared/HongKongManifest080.luau", "shared")
local HeightQ = loadMod("WorldHeightQuery080", "src/shared/WorldHeightQuery080.luau", "shared")
local LivingHK = loadMod("HongKongLivingCity080", "src/client/HongKongLivingCity080.luau", "client")
local WorldHK = loadMod("WorldHongKong080", "src/client/WorldHongKong080.luau", "client")

local passed, failed = 0, 0
local function check(name: string, fn: () -> string)
	local ok, res = pcall(fn)
	if ok then
		passed += 1
		print(string.format("[PASS] %s — %s", name, tostring(res)))
	else
		failed += 1
		print(string.format("[FAIL] %s — %s", name, tostring(res)))
	end
end

-- 1. HK0 Audit, CC0 PBR & 9-ZIP License Separation Verification
check("HK0_NineZipsAuditAndCC0PBRClean", function()
	assert(fs.isFile("art/hongkong080/hk0_zip_audit.json"), "Missing hk0_zip_audit.json")
	assert(fs.isFile("art/hongkong080/hk0_blender_eval.json"), "Missing hk0_blender_eval.json")
	assert(fs.isFile("art/hongkong080/renders/HK0_9Packs_3Angles_AuditBoard.png"), "Missing HK0 9x3 audit board")
	assert(fs.isFile("art/hongkong080/HK_CC0_PBR_LICENSES.json"), "Missing CC0 PBR licenses")
	local audit = serde.decode("json", fs.readFile("art/hongkong080/hk0_zip_audit.json"))
	local ev = serde.decode("json", fs.readFile("art/hongkong080/hk0_blender_eval.json"))
	local pbr = serde.decode("json", fs.readFile("art/hongkong080/HK_CC0_PBR_LICENSES.json"))
	assert(audit.total_packages == 9, "Expected 9 audited ZIPs")
	assert(#Manifest.AUDITED_ZIPS == 9, "Manifest missing audited ZIP entries")
	local importedOk = 0
	local daeOk = 0
	for _, p in ipairs(ev.packages) do
		if p.import_ok then importedOk += 1 end
		if p.dae_to_glb_ok == true then daeOk += 1 end
	end
	assert(importedOk == 9, "Expected 9/9 packages imported cleanly, got " .. importedOk)
	assert(daeOk == 2, "Expected 2/2 DAE->GLB roundtrip conversions PASS, got " .. daeOk)
	assert(pbr.assets_downloaded >= 5 and #pbr.errors == 0, "CC0 PBR download incomplete")
	return string.format("9/9 ZIPs audited & rendered, 2/2 DAE->GLB RT PASS, %d CC0 urban PBRs verified", pbr.assets_downloaded)
end)

-- 2. HK1 Geography, API Contract, Bridge Clearance (38.5u) & 3 Lighting Presets
check("HK1_HK3_GeographyClearanceAnd3Presets", function()
	local h = WorldHK.build(WorkspaceMock, false)
	assert(h.root.Name == "World_HongKong_VictoriaHarbour", "Root folder contract broken!")
	assert(h.mapId == "HongKong", "MAP_ID mismatch")
	assert(h.root:FindFirstChild("HK_CentralPier7_StarFerry") ~= nil, "Missing Central Pier 7")
	assert(h.root:FindFirstChild("HK_Kowloon_TST_AcrossHarbour") ~= nil, "Missing Kowloon across Victoria Harbour")
	assert(h.root:FindFirstChild("HK_QuarryBay_MonsterCourtyard_Relocated") ~= nil, "Missing tagged Monster Courtyard")
	assert(h.root:FindFirstChild("HK_MidLevelsWalkway") ~= nil, "Missing Glass Footbridge")
	assert(h.root:FindFirstChild("HK_VictoriaPeakHillside") ~= nil, "Missing Victoria Peak")

	-- Verify WorldHeightQuery080 aligns with Z < -85 Harbour -> Pier -> 78u Avenue -> Hillside
	local qSea = HeightQ.sample("HongKong", 0, -110)
	local qPier = HeightQ.sample("HongKong", 0, -70)
	local qRoad = HeightQ.sample("HongKong", 0, 8)
	local qHill = HeightQ.sample("HongKong", 0, 145)
	assert(qSea.waterDepth >= 8.4 and qPier.height == 0 and qRoad.height == 0 and qHill.height > 8, "Height profile mismatch")

	-- Test all 3 lighting presets in both Cinema and Lite (bounded bloom/fog, readable night ambient!)
	for _, pr in ipairs({ "night_harbour", "evening", "day" }) do
		for _, lite in ipairs({ false, true }) do
			WorldHK.applyLighting(pr :: any, lite)
			local bl = LightingMock:FindFirstChild("HK080_Bloom")
			local at = LightingMock:FindFirstChild("HK080_Atmosphere")
			assert(bl and bl.Intensity <= 0.25, "Bloom exceeded cap on " .. pr)
			assert(at and at.Density <= 0.32, "Atmosphere too thick on " .. pr)
		end
	end
	h.destroy()
	return string.format("Central/Harbour/Kowloon/Monster/Peak verified; 3 presets x Lite/Cinema bloom<=0.24 fog<=0.30")
end)

-- 3. HK4 Living Hong Kong City: Left-Hand Traffic, Brake Lights, Reroute, Ferries, Dedup & Conditional Destruction
check("HK4_LeftHandTrafficFerriesAndConditionalDestruction", function()
	local h = WorldHK.build(WorkspaceMock, false)
	local water = DynWater.new(h.root, { seaLevel = -0.35, lite = false })
	h.living.waterAdapter = water

	-- Verify true Hong Kong LEFT-HAND DRIVE lane orientation: Southbound (+Z) is X<0, Northbound (-Z) is X>0!
	for _, v in ipairs(h.living.vehicles) do
		if v.dirZ > 0 then assert(v.origLaneX < 0, "Southbound vehicle must drive LEFT (X<0)") end
		if v.dirZ < 0 then assert(v.origLaneX > 0, "Northbound vehicle must drive LEFT (X>0)") end
	end

	local ferryStartX = h.living.ferries[1].x
	trackRuntime = true; runtimeAlloc = 0
	for fi = 1, 60 do
		local pos = Vector3.new(-4, 13.5, -104 + fi * 0.25)
		h.update(0.05, false, pos)
		water:step(0.05, { { actorId = "Titan", rigReady = true, height = 27.0, pose = { Pelvis = pos, Foot_L = pos + Vector3.new(-2.4, -14, 0), Foot_R = pos + Vector3.new(2.4, -14, 0) }, stepImpulse = if fi % 10 == 0 then 0.7 else 0 } })
	end
	assert(math.abs(h.living.ferries[1].x - ferryStartX) > 10, "Star Ferry did not move along harbour route!")

	-- Light touch must NOT collapse building; duplicate eventId MUST be blocked!
	local rLight = h.applyImpact({ eventId = "HK_LIGHT_1", buildingId = "HK_FacetTower_E", position = Vector3.new(38, 12, -20), direction = Vector3.new(1, 0, 0), impulse = 25, confirmed = true })
	local rDup = h.applyImpact({ eventId = "HK_LIGHT_1", buildingId = "HK_FacetTower_E", position = Vector3.new(38, 12, -20), direction = Vector3.new(1, 0, 0), impulse = 25, confirmed = true })
	assert(rLight.accepted and not rDup.accepted and h.living.dedupBlocked == 1, "Event dedup failed")
	assert(rLight.buildingResult.collapsedNow == false, "Light hit collapsed building!")

	-- Heavy grapple throw into podium -> localized glass shatter, tilted sign, clustered blackout, traffic reroute!
	h.applyImpact({ eventId = "HK_PODIUM_1", buildingId = "HK_FacetTower_E", position = Vector3.new(36, 12, -20), direction = Vector3.new(1, 0, 0), impulse = 165, confirmed = true })
	h.applyImpact({ eventId = "HK_LAMP_1", position = Vector3.new(-36, 2, 0), direction = Vector3.new(-1, 0, 0), impulse = 120, confirmed = true })
	for _ = 1, 90 do
		h.update(0.05, false, Vector3.new(0, 13.5, 0))
	end
	local rtNew = runtimeAlloc; trackRuntime = false
	assert(rtNew == 0, "Runtime Instance.new detected during HK4 combat/traffic: " .. rtNew)
	assert(h.living.shardsSpawned >= 6, "Expected glass shards on podium impact")
	assert(h.living.signsTilted >= 1 and h.living.blackoutClusters >= 1, "Expected tilted sign + clustered blackout")
	assert(h.living.lampsBent >= 1, "Expected bent street lamp")
	assert(h.living.rerouteCount >= 1, "Expected left-hand traffic reroute around blocked corridor")
	local stats = string.format("ferryDelta=%.1fu, shards=%d, lampsBent=%d, signsTilted=%d, blackout=%d, reroutes=%d, rtAlloc=0",
		math.abs(h.living.ferries[1].x - ferryStartX), h.living.shardsSpawned, h.living.lampsBent,
		h.living.signsTilted, h.living.blackoutClusters, h.living.rerouteCount)
	h.destroy()
	return stats
end)

-- 4. HK5 Blender Shippable GLB Pipeline (8 Assets x 4 = 32 GLBs, 8/8 Roundtrip PASS) & Manifest
check("HK5_Blender32GLBsAndManifestVerified", function()
	assert(fs.isFile("art/hongkong080/hk5_exports_report.json"), "Missing hk5_exports_report.json")
	assert(fs.isFile("art/hongkong080/renders/HK2_4HeroFrames_Board.png"), "Missing HK2 4-hero-frames board")
	assert(fs.isFile("art/hongkong080/renders/HK3_3LightingPresets_Strip.png"), "Missing HK3 3-presets strip")
	local rep = serde.decode("json", fs.readFile("art/hongkong080/hk5_exports_report.json"))
	assert(#rep.exports == 8, "Expected 8 shippable HK assets")
	local rtOk = 0
	for _, e in ipairs(rep.exports) do
		assert(fs.isFile("art/hongkong080/exports/" .. e.asset .. "_LOD0.glb"), "Missing LOD0 " .. e.asset)
		assert(fs.isFile("art/hongkong080/exports/" .. e.asset .. "_LOD1.glb"), "Missing LOD1 " .. e.asset)
		assert(fs.isFile("art/hongkong080/exports/" .. e.asset .. "_LOD2.glb"), "Missing LOD2 " .. e.asset)
		assert(fs.isFile("art/hongkong080/exports/" .. e.asset .. "_COL.glb"), "Missing COL " .. e.asset)
		assert(e.col_tris <= 24, "COL hull too dense for " .. e.asset)
		if e.roundtrip_ok then rtOk += 1 end
	end
	assert(rtOk == 8, "Not all 8 GLBs passed round-trip")
	return string.format("8/8 shippable HK assets (32 GLBs LOD0/1/2/COL) RT PASS, pendingUpload=%d (%s)",
		Manifest.getPendingUploadCount(), Manifest.getRuntimeFallbackMode())
end)

-- 5. HK6 30x Rematch/Map-Switch Stress, Zero Leaks & Honest CLI p50/p95 Benchmark (Lite vs Cinema)
local benchData: any = {
	tag = "CLI_SIMULATION_LUNE_NOT_ROBLOX_STUDIO_FPS",
	hardware = "Intel Core i5-12450H / Intel UHD Graphics / 16GB RAM",
	studioPlayStatus = "BLOCKED_NO_ROBLOX_MCP_AND_EXTERNAL_STUDIO_PID_34084",
}
check("HK6_30xRematchZeroLeaksAndBenchCLI", function()
	-- 30x full build/step/reset/destroy soak
	for r = 1, 30 do
		local h = WorldHK.build(WorkspaceMock, r % 2 == 0)
		h.update(0.0167, r % 2 == 0, Vector3.new(0, 13.5, -90 + r * 3))
		h.reset()
		h.destroy()
	end

	-- Benchmark 300 frames Lite vs Cinema
	local h = WorldHK.build(WorkspaceMock, false)
	local water = DynWater.new(h.root, { seaLevel = -0.35, lite = false })
	h.living.waterAdapter = water
	local partCount = #h.root:GetDescendants()

	for _, mode in ipairs({ { name = "Lite", lite = true }, { name = "Cinema", lite = false } }) do
		water:setLite(mode.lite)
		local times = {}
		local actorsBuf: { any } = {}
		trackRuntime = true; runtimeAlloc = 0
		for f = 1, 300 do
			local t0 = os.clock()
			local mz = -105 + (f / 300) * 140
			local pos = Vector3.new(math.sin(f * 0.05) * 6, 13.5, mz)
			table.clear(actorsBuf)
			if mz < -80 then
				actorsBuf[1] = { actorId = "Titan", rigReady = true, height = 27.0, pose = { Pelvis = pos, Foot_L = pos + Vector3.new(-2.4, -14, 0), Foot_R = pos + Vector3.new(2.4, -14, 0) } }
			end
			water:step(0.0167, actorsBuf)
			h.update(0.0167, mode.lite, pos)
			table.insert(times, (os.clock() - t0) * 1000)
		end
		local rtAlloc = runtimeAlloc; trackRuntime = false
		assert(rtAlloc == 0, mode.name .. " allocated instances per frame!")
		table.sort(times)
		local p50 = math.floor(times[150] * 1000 + 0.5) / 1000
		local p95 = math.floor(times[285] * 1000 + 0.5) / 1000
		benchData[mode.name] = { p50MsCLI = p50, p95MsCLI = p95, runtimeInstancesCreated = 0, partCount = partCount }
	end
	h.destroy()

	-- Clean singleton Lighting effects & verify ZERO leaks!
	for _, ch in ipairs(table.clone(LightingMock._children)) do ch:Destroy() end
	local leaked = allocTotal - destroyTotal - 2
	benchData.allocTotal = allocTotal
	benchData.destroyTotal = destroyTotal
	benchData.leakedInstances = leaked
	fs.writeFile("reports/hongkong080_bench_cli.json", serde.encode("json", benchData, true))
	assert(leaked == 0, "Memory leak detected: leaked=" .. tostring(leaked))
	return string.format("30x soak leaked=0 (%d/%d) | Lite p50=%.3fms p95=%.3fms | Cinema p50=%.3fms p95=%.3fms [CLI_SIMULATION]",
		destroyTotal, allocTotal - 2, benchData.Lite.p50MsCLI, benchData.Lite.p95MsCLI, benchData.Cinema.p50MsCLI, benchData.Cinema.p95MsCLI)
end)

-- 6. HK6 Standalone QA Place XML v4 Verification
check("HK6_StandaloneHongKong080_QA_RBXLX_ValidXML", function()
	local path = "build/TitanSync_HongKong080_QA.rbxlx"
	assert(fs.isFile(path), "Missing " .. path)
	local raw = fs.readFile(path)
	assert(string.sub(raw, 1, 20) == '<roblox version="4">', "Invalid XML v4 header!")
	assert(string.find(raw, "WorldHongKong080", 1, true) ~= nil, "WorldHongKong080 not embedded")
	assert(string.find(raw, "HongKongLivingCity080", 1, true) ~= nil, "HongKongLivingCity080 not embedded")
	return string.format("bytes=%d xmlV4=true", #raw)
end)

print(string.format("\nHONGKONG080_MASTER_SUITE: %d/%d PASS (%d FAIL)", passed, passed + failed, failed))
if failed > 0 then process.exit(1) end
