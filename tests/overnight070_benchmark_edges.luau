--!strict
-- TITAN SYNC Alpha 0.7.0 — MỐC 4: INTEL UHD HOT-LOOP BENCHMARK & CONTRACT EDGE-CASE TEST SUITE
-- Run via Lune: lune run tests/overnight070_benchmark_edges
-- IMPORTANT: Run while Blender is IDLE so CPU contention does not skew [CLI BENCHMARK] timings!
-- Measures:
--   1. Honest [CLI BENCHMARK] p50 / p95 / p99 stepMs across Lite / Balanced / Cinema (300 frames each)
--      for both HaLongBayOverhaul070 and WorldCombatAdapter060 (Shanghai) -> saves reports/overnight070_benchmark.json
--   2. Full cross-check of 8-stage Helicopter Drop contract (NEXT_STEPS.md) & 19-event WorldCombatAdapter060 contract
--   3. Edge-case resilience: NaN, +inf, -inf, dt=0, dt=-0.5, dt=1.0, duplicate calls, abrupt cancel mid-drop
--   4. Zero-table-allocation scalar fast path equivalence (sampleFast, sampleHeightFast, sampleWindXYZ)
--   5. Zero runtime Instance.new during simulation & zero leaked Instances after destroy()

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
		Transparency = 0, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Anchored = true,
		Material = rb.Enum.Material.Metal, Shape = rb.Enum.PartType.Block,
		Size = rb.Vector3.new(1, 1, 1), CFrame = rb.CFrame.new(), Color = rb.Color3.new(1, 1, 1),
	}
	setmetatable(o, {
		__newindex = function(self, k, v)
			if k == "Parent" then
				rawset(self, "_parent", v)
				if v and type(v) == "table" and v.Children then table.insert(v.Children, self) end
			else rawset(self, k, v) end
		end,
		__index = function() return nil end,
	})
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
local env: any = { game = { Workspace = ws, GetService = function() return {} end }, workspace = ws, Instance = { new = makeNode } }
for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum" } do env[k] = rb[k] end

local paths: { [string]: string } = {
	LocalizedDestruction060 = "src/client/LocalizedDestruction060.luau",
	StreetProps060          = "src/client/StreetProps060.luau",
	VehicleCrush060         = "src/client/VehicleCrush060.luau",
	SurfaceDamage060        = "src/client/SurfaceDamage060.luau",
	CivilianDirector060     = "src/client/CivilianDirector060.luau",
	HollywoodVFX060         = "src/client/HollywoodVFX060.luau",
	WorldCombatAdapter060   = "src/client/WorldCombatAdapter060.luau",
	HaLongBathymetry        = "src/client/HaLongBathymetry.luau",
	HaLongOceanEngine       = "src/client/HaLongOceanEngine.luau",
	HaLongDropFXBridge      = "src/client/HaLongDropFXBridge.luau",
	HaLongLivingBay         = "src/client/HaLongLivingBay.luau",
	HaLongLighting070       = "src/client/HaLongLighting070.luau",
	HaLongBayOverhaul070    = "src/client/HaLongBayOverhaul070.luau",
}
local nodes: { [string]: any } = {}
for k, p in pairs(paths) do nodes[k] = { Name = k, Parent = nodes, Source = fs.readFile(p) } end

local cache: { [string]: any } = {}
env.require = function(m: any)
	local key = if type(m) == "table" then m.Name else tostring(m)
	if cache[key] then return cache[key] end
	local node = nodes[key]
	assert(node, "Missing module " .. key)
	local opt = table.clone(env)
	opt.script = node
	local res = luau.load(node.Source, { debugName = key, environment = opt, injectGlobals = true })()
	cache[key] = res
	return res
end
local function loadMod(name: string): any
	return env.require(nodes[name])
end

local V3 = rb.Vector3.new
local HaLongBayOverhaul070 = loadMod("HaLongBayOverhaul070")
local WorldCombatAdapter060 = loadMod("WorldCombatAdapter060")
local HaLongBathymetry = loadMod("HaLongBathymetry")
local HaLongOceanEngine = loadMod("HaLongOceanEngine")
local HollywoodVFX060 = loadMod("HollywoodVFX060")

local function isFinite(n: number): boolean
	return type(n) == "number" and n == n and math.abs(n) < 1e300
end

local function percentile(sorted: { number }, p: number): number
	local idx = math.clamp(math.ceil(#sorted * p), 1, #sorted)
	return sorted[idx]
end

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

-- === PART 1: ZERO-ALLOCATION FAST PATH EQUIVALENCE ===
do
	local b = HaLongBathymetry.new(0, 27)
	b:registerDefaultArchipelago()
	local sFull = b:sample(14, -22)
	local dStuds, dRatio, sfY = b:sampleFast(14, -22)
	check("E01_BathyFastEquiv",
		math.abs(sFull.depthStuds - dStuds) < 1e-6 and math.abs(sFull.depthRatio - dRatio) < 1e-6 and math.abs(sFull.seafloorY - sfY) < 1e-6,
		string.format("sampleFast matches sample (depth=%.3fu, ratio=%.3f)", dStuds, dRatio))

	local oc = HaLongOceanEngine.new({ bathymetry = b, quality = "Cinema", waterY = 0 })
	oc:spawnRing(5, -10, 2.5, 40, 16)
	oc:step(0.25)
	local hFull, nFull = oc:sampleSurface(12, -14)
	local hFast, nxFast, nzFast = oc:sampleHeightFast(12, -14)
	check("E02_OceanFastEquiv",
		math.abs(hFull - hFast) < 1e-6 and math.abs(nFull.X - nxFast) < 1e-4 and math.abs(nFull.Z - nzFast) < 1e-4,
		string.format("sampleHeightFast matches sampleSurface (h=%.4f, nx=%.4f)", hFast, nxFast))
	oc:destroy()

	local vfx = HollywoodVFX060.new("Cinema", "Storm", 0)
	vfx:addWindImpulse({ X = 10, Y = 5, Z = -8 }, 40, 25, 2.0)
	local wFull = vfx:sampleWind({ X = 18, Y = 6, Z = -3 })
	local wx, wy, wz = vfx:sampleWindXYZ(18, 6, -3)
	check("E03_WindXYZFastEquiv",
		math.abs(wFull.X - wx) < 1e-6 and math.abs(wFull.Y - wy) < 1e-6 and math.abs(wFull.Z - wz) < 1e-6,
		string.format("sampleWindXYZ matches sampleWind (%.3f, %.3f, %.3f)", wx, wy, wz))
	vfx:destroy()
end

-- === PART 2: EDGE-CASE HARDENING (NaN, +-inf, dt=0, dt=1.0, duplicate, abrupt cancel mid-drop) ===
do
	local NaN = 0 / 0
	local Inf = math.huge
	local hl = HaLongBayOverhaul070.new({ parent = ws, quality = "Balanced", preset = "ClearDay" })

	-- Bathymetry & Ocean NaN / inf safety
	local bs = hl.bathymetry:sample(NaN, Inf)
	local df1, df2, df3 = hl.bathymetry:sampleFast(-Inf, NaN)
	local oh, on, oc = hl.ocean:sampleSurface(NaN, -Inf)
	local fh, fnx, fnz = hl.ocean:sampleHeightFast(Inf, NaN)
	check("E04_NaNInfQuerySafe",
		isFinite(bs.depthStuds) and isFinite(df1) and isFinite(df2) and isFinite(df3)
			and isFinite(oh) and isFinite(on.Y) and isFinite(oc.X)
			and isFinite(fh) and isFinite(fnx) and isFinite(fnz),
		"Bathymetry & Ocean sanitize NaN/+-inf to finite values")

	-- Extreme dt resilience (dt=0, negative, NaN, huge dt=1.0)
	hl:step(0)
	hl:step(-0.5)
	hl:step(NaN)
	hl:step(Inf)
	hl:step(1.0)
	hl.ocean:onRobotStep(V3(NaN, 0, Inf), V3(NaN, 0, 0), false)
	hl.ocean:onRobotSprint(V3(0, 0, 0), V3(NaN, 0, 0), Inf)
	hl.ocean:onRobotImpact(V3(Inf, 0, 0), V3(0, NaN, 0), NaN, "Punch")
	check("E05_ExtremeDtAndInputSafe",
		isFinite(hl.ocean.simTime) and hl.ocean.simTime <= 0.15 and isFinite(hl.livingBay.simTime),
		string.format("simTime stayed finite & clamped (%.4fs after dt=0,-0.5,NaN,inf,1.0)", hl.ocean.simTime))

	-- Drop contract: abrupt cancel mid-drop + duplicate rejection + NaN payload fields + retry
	local ok1 = hl.dropFX:onDropEvent({
		sequenceId = "DROP_ABORT_01", stage = "DeploymentStart", time = 0,
		position = V3(0, 60, -10), direction = V3(0, 0, -1), velocity = V3(0, 0, 0), depth = 9.0, mass = 1.0,
	})
	local ok2 = hl.dropFX:onDropEvent({
		sequenceId = "DROP_ABORT_01", stage = "RotorDownwash", time = 1.5,
		position = V3(NaN, 20, Inf), direction = V3(0, 0, -1), velocity = V3(0, -10, 0), depth = NaN, mass = Inf,
	})
	-- Abrupt cancel via DeploymentComplete mid-drop (skipping WaterEntry!)
	local okCancel = hl.dropFX:onDropEvent({
		sequenceId = "DROP_ABORT_01", stage = "DeploymentComplete", time = 2.0,
		position = V3(0, 20, -10), direction = V3(0, 0, -1), velocity = V3(0, 0, 0), depth = 9.0, mass = 1.0,
	})
	-- Duplicate DeploymentComplete MUST be ignored
	local okDup, dupReason = hl.dropFX:onDropEvent({
		sequenceId = "DROP_ABORT_01", stage = "DeploymentComplete", time = 2.1,
		position = V3(0, 20, -10), direction = V3(0, 0, -1), velocity = V3(0, 0, 0), depth = 9.0, mass = 1.0,
	})
	-- Fresh retry sequence runs all 8 canonical NEXT_STEPS.md stages cleanly
	local all8Ok = true
	for i, st in ipairs(hl.dropFX.CONTRACT_STAGES) do
		local okS = hl.dropFX:onDropEvent({
			sequenceId = "DROP_RETRY_02", stage = st, time = i * 1.2,
			position = V3(4, 0, -8), direction = V3(0, 0, -1), velocity = V3(0, -40, 0), depth = 9.5, mass = 1.0,
		})
		if not okS then all8Ok = false end
		hl:step(0.05)
	end
	check("E06_DropContractAbruptCancelAndAll8",
		ok1 and ok2 and okCancel and (not okDup) and dupReason == "duplicate_ignored"
			and (not hl.dropFX.downwashActive) and all8Ok and hl.dropFX.stats.waterEntryColumns == 2,
		string.format("Abrupt cancel cleared downwash, dup rejected, all 8 retry stages PASS (cols=%d)", hl.dropFX.stats.waterEntryColumns))
	hl:destroy()

	-- WorldCombatAdapter060 NaN/inf rejection & all 19 events verification
	local wca = WorldCombatAdapter060.new({ parent = ws, mapName = "Shanghai", quality = "Balanced", weather = "HeavyRain" })
	wca:registerBuilding({
		id = "EDGE_B01", origin = V3(20, 0, 0), width = 14, depth = 14,
		floors = 6, floorHeight = 3.5, materialClass = "GlassCurtain", blocksRoadEdge = "E1",
	})
	local badNaN = wca:dispatchEvent(WorldCombatAdapter060.makeMockEvent("PunchShockwave", V3(NaN, 0, 0), { Energy = 80 }))
	local badInf = wca:dispatchEvent(WorldCombatAdapter060.makeMockEvent("BuildingImpact", V3(20, 4, 0), { Energy = Inf }))
	local badRad = wca:dispatchEvent(WorldCombatAdapter060.makeMockEvent("WallSlam", V3(20, 4, 0), { Radius = NaN }))
	local badEv  = wca:dispatchEvent(WorldCombatAdapter060.makeMockEvent("NonExistentEvent" :: any, V3(0, 0, 0)))
	wca:step(0); wca:step(-1); wca:step(NaN); wca:step(Inf); wca:step(1.0)
	local all19Ok = true
	for i, evName in ipairs(WorldCombatAdapter060.SUPPORTED_EVENTS) do
		local r = wca:dispatchEvent(WorldCombatAdapter060.makeMockEvent(evName, V3(10 + i, 2, -5), { Energy = 45, Timestamp = i * 0.1 }))
		if not r.ok then all19Ok = false end
	end
	check("E07_CombatContract19AndNaNReject",
		(not badNaN.ok) and (not badInf.ok) and (not badRad.ok) and (not badEv.ok)
			and all19Ok and isFinite(wca.simTime) and wca.simTime <= 0.15,
		string.format("4 corrupt payloads cleanly rejected, all 19 contract events PASS (simTime=%.3fs)", wca.simTime))
	wca:destroy()
end

-- === PART 3: HONEST [CLI BENCHMARK] p50 / p95 / p99 (300 FRAMES PER TIER) ===
local benchReport: { [string]: any } = {
	tag = "CLI_BENCHMARK_LUNE_NOT_STUDIO",
	framesPerTier = 300,
	tiers = {},
}
local runtimeAllocsTotal = 0

for _, tier in ipairs({ "Lite", "Balanced", "Cinema" }) do
	-- A. Ha Long Bay Overhaul 070 benchmark (active ripples, waves, impact plumes, vessels, birds, villagers, debris)
	local hl = HaLongBayOverhaul070.new({ parent = ws, quality = tier :: any, preset = "Thunderstorm" })
	hl.ocean:onRobotImpact(V3(6, 0, -12), V3(0, 0, -1), 95, "KaijuBreach")
	hl.ocean:onRobotSprint(V3(-8, 0, 10), V3(0.7, 0, -0.7), 22)
	hl.livingBay:applyDirectImpact(V3(-24, 0, 14), 16, 70)
	local beforeAllocHL = created
	local hlTimes: { number } = table.create(300)
	local hlSum = 0.0
	for f = 1, 300 do
		if f % 30 == 0 then
			hl.ocean:onRobotStep(V3((f % 60) - 30, 0, -10), V3(4, 0, -8), f % 60 == 0)
		end
		local t0 = os.clock()
		hl:step(1 / 60)
		local ms = (os.clock() - t0) * 1000
		hlTimes[f] = ms
		hlSum += ms
	end
	runtimeAllocsTotal += (created - beforeAllocHL)
	table.sort(hlTimes)
	hl:destroy()

	-- B. Urban WorldCombatAdapter060 (Shanghai) benchmark (10 buildings, vehicles, props, civilians, multi-phase VFX)
	local sh = WorldCombatAdapter060.new({ parent = ws, mapName = "Shanghai", quality = tier :: any, weather = "HeavyRain" })
	sh.adaptiveQualityEnabled = false -- measure true un-downgraded cost of each tier!
	for b = 1, 10 do
		sh:registerBuilding({
			id = "BM_SH_" .. b, origin = V3((b - 5) * 18, 0, -20),
			width = 14, depth = 14, floors = 6, floorHeight = 3.5, materialClass = "GlassCurtain", blocksRoadEdge = "R" .. b,
		})
	end
	sh.vfx:registerDistrict("D_CENT", { X = 0, Y = 0, Z = -20 }, 120, 24)
	sh:dispatchEvent(WorldCombatAdapter060.makeMockEvent("PlasmaBlast", V3(0, 6, -20), { Energy = 115, Radius = 24, ThermalLevel = 0.9, ElectricLevel = 0.8 }))
	sh:dispatchEvent(WorldCombatAdapter060.makeMockEvent("KaijuRoar", V3(10, 12, -10), { Energy = 90, Radius = 55 }))
	local beforeAllocSH = created
	local shTimes: { number } = table.create(300)
	local shSum = 0.0
	for f = 1, 300 do
		local t0 = os.clock()
		sh:step(1 / 60)
		local ms = (os.clock() - t0) * 1000
		shTimes[f] = ms
		shSum += ms
	end
	runtimeAllocsTotal += (created - beforeAllocSH)
	table.sort(shTimes)
	sh:destroy()

	benchReport.tiers[tier] = {
		halong = {
			meanMs = tonumber(string.format("%.4f", hlSum / 300)),
			p50Ms  = tonumber(string.format("%.4f", percentile(hlTimes, 0.50))),
			p95Ms  = tonumber(string.format("%.4f", percentile(hlTimes, 0.95))),
			p99Ms  = tonumber(string.format("%.4f", percentile(hlTimes, 0.99))),
		},
		shanghai = {
			meanMs = tonumber(string.format("%.4f", shSum / 300)),
			p50Ms  = tonumber(string.format("%.4f", percentile(shTimes, 0.50))),
			p95Ms  = tonumber(string.format("%.4f", percentile(shTimes, 0.95))),
			p99Ms  = tonumber(string.format("%.4f", percentile(shTimes, 0.99))),
		},
	}
	print(string.format(
		"[CLI BENCHMARK] %-8s | HaLong p50=%.3f p95=%.3f p99=%.3fms | Shanghai p50=%.3f p95=%.3f p99=%.3fms",
		tier,
		benchReport.tiers[tier].halong.p50Ms, benchReport.tiers[tier].halong.p95Ms, benchReport.tiers[tier].halong.p99Ms,
		benchReport.tiers[tier].shanghai.p50Ms, benchReport.tiers[tier].shanghai.p95Ms, benchReport.tiers[tier].shanghai.p99Ms
	))
end

local leaked = created - destroyed - 1 -- minus root workspace mock
check("E08_ZeroRuntimeAllocAndLeak",
	runtimeAllocsTotal == 0 and leaked == 0,
	string.format("runtimeAlloc=%d, leaked=%d (alloc=%d/%d)", runtimeAllocsTotal, leaked, created - 1, destroyed))

benchReport.runtimeAlloc = runtimeAllocsTotal
benchReport.leaked = leaked
benchReport.passed = passed
benchReport.failed = failed
fs.writeFile("reports/overnight070_benchmark.json", serde.encode("json", benchReport, true))

print(string.format("OVERNIGHT070_M4_SUMMARY: %d/%d PASSED (%d FAIL)", passed, passed + failed, failed))
if failed > 0 then process.exit(1) end
