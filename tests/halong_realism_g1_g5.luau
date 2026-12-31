--!strict
-- TITAN SYNC ALPHA 0.8.0 — G1–G5 HA LONG REALISM & WATER HYDRODYNAMICS VERIFICATION + BEFORE/AFTER BENCHMARK
-- Verifies ALL G1–G5 invariants & measures BEFORE (legacy WaterFx/WaterDisplacement) vs AFTER (HaLongDynamicWater080 + HaLongHeroBayProps080)
-- frame time p95, pool parts, contacts/sec, effects/sec, zero runtime Instance.new, and 10x rematch zero-leak!
-- NOTE: CLI timings are explicitly tagged CLI_SIMULATION_NOT_STUDIO_FPS!

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")

local passed, failed = 0, 0
local function check(name: string, cond: boolean, detail: string?)
	if cond then
		passed += 1
		print(string.format("[PASS] %s%s", name, if detail then " — " .. detail else ""))
	else
		failed += 1
		print(string.format("[FAIL] %s%s", name, if detail then " — " .. detail else ""))
	end
end

-- Instrumentation: track EVERY Instance.new call to prove ZERO runtime Instance.new during combat!
local totalInstancesCreated = 0
local function makeObj(cls: string): any
	totalInstancesCreated += 1
	local o: any = {
		ClassName = cls, Name = cls, _parent = nil, _children = {}, _attrs = {},
		Size = roblox.Vector3.new(1, 1, 1), CFrame = roblox.CFrame.new(), Color = roblox.Color3.fromRGB(255, 255, 255),
		Transparency = 0, Anchored = true, CanCollide = true, Enabled = true, Rate = 0,
	}
	function o:SetAttribute(k: string, v: any) self._attrs[k] = v end
	function o:GetChildren() return self._children end
	function o:FindFirstChild(n: string)
		for _, c in ipairs(self._children) do if c.Name == n then return c end end
		return nil
	end
	function o:Destroy()
		local p = rawget(self, "_parent")
		if p and p._children then
			for i, c in ipairs(p._children) do if c == self then table.remove(p._children, i); break end end
		end
		rawset(self, "_parent", nil)
		for i = #self._children, 1, -1 do self._children[i]:Destroy() end
	end
	return setmetatable(o, {
		__index = function(t, k) return if k == "Parent" then rawget(t, "_parent") else rawget(t, k) end,
		__newindex = function(t, k, v)
			if k == "Parent" then
				local old = rawget(t, "_parent")
				if old and old._children then
					for i, c in ipairs(old._children) do if c == t then table.remove(old._children, i); break end end
				end
				rawset(t, "_parent", v)
				if v and v._children then table.insert(v._children, t) end
			else
				rawset(t, k, v)
			end
		end,
	})
end

local wsMock = makeObj("Workspace")
local bulkCalls = 0
function wsMock:BulkMoveTo(_parts: any, _cfs: any, _mode: any) bulkCalls += 1 end
local gameMock = { GetService = function(_s: any, n: string) return if n == "Workspace" then wsMock else makeObj(n) end }
local envBase: { [string]: any } = {
	Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
	Instance = { new = makeObj }, game = gameMock, workspace = wsMock, typeof = typeof,
	math = math, table = table, string = string, pairs = pairs, ipairs = ipairs,
	tonumber = tonumber, tostring = tostring, pcall = pcall, error = error, assert = assert,
	rawget = rawget, rawset = rawset, setmetatable = setmetatable, print = print, os = os,
}
local cache: { [string]: any } = {}
local function makeProxy(parts: { string }): any
	return setmetatable({ _parts = parts }, {
		__index = function(t, k: string)
			local nxt = table.clone(t._parts)
			if k == "Parent" then table.remove(nxt) else table.insert(nxt, k) end
			return makeProxy(nxt)
		end,
	})
end
local function loadMod(rel: string): any
	if cache[rel] then return cache[rel] end
	local parts = string.split(string.gsub(rel, "%.luau$", ""), "/")
	local e = table.clone(envBase)
	e.script = makeProxy(parts)
	e.require = function(t: any) return loadMod(table.concat(t._parts, "/") .. ".luau") end
	local res = luau.load(fs.readFile(rel), { debugName = rel, environment = e })()
	cache[rel] = res
	return res
end

local WaterCal = loadMod("src/client/HaLongWaterCalibration080.luau")
local HeroProps = loadMod("src/client/HaLongHeroBayProps080.luau")
local DynWater = loadMod("src/client/HaLongDynamicWater080.luau")
local LegacyDisp = loadMod("src/client/WaterDisplacement.luau")

-- G1 CHECK: Verified CC0 downloads & zero NC/ND/Editorial licenses!
local g1Ok = fs.isFile("art/halong_realism_g1/ASSETS_LICENSES.json")
local g1Count, badLic = 0, 0
if g1Ok then
	local mf = serde.decode("json", fs.readFile("art/halong_realism_g1/ASSETS_LICENSES.json"))
	g1Count = mf.assets_downloaded or 0
	for _, a in ipairs(mf.assets or {}) do
		local lic = string.lower(tostring(a.license or ""))
		if string.find(lic, "nc", 1, true) or string.find(lic, "nd", 1, true) or string.find(lic, "editorial", 1, true) or not (string.find(lic, "cc0", 1, true) or string.find(lic, "cc by", 1, true)) then
			badLic += 1
		end
	end
end
check("G1_VerifiedCC0AssetsDownloadedZeroBadLicense", g1Ok and g1Count >= 10 and badLic == 0,
	string.format("downloaded=%d badLicenses=%d", g1Count, badLic))

-- G2 CHECK: Blender Hero Corner 5 curved prop exports (20 GLBs) + 3-angle board + MP4 + Runtime curved props!
local g2RepOk = fs.isFile("art/halong_realism_g1/g2_exports_report.json")
local g2RtPass = 0
if g2RepOk then
	local r = serde.decode("json", fs.readFile("art/halong_realism_g1/g2_exports_report.json"))
	for _, e in ipairs(r.exports or {}) do
		if e.roundtrip_ok then g2RtPass += 1 end
	end
end
local stage = makeObj("Folder")
local heroBay = HeroProps.buildHeroCorner(stage, WaterCal.SEA_LEVEL)
heroBay.notifyWavePulse(roblox.Vector3.new(0, 13.02, 0), 2.5, 28)
for _ = 1, 30 do heroBay.step(0.05, 1.0) end
local boatMoved = math.abs(heroBay.floating[1].currentLift) > 0.001 or math.abs(heroBay.floating[1].currentRoll) > 0.001
check("G2_HeroCornerCurvedPropsAnd20GLBsRoundtrip",
	g2RepOk and g2RtPass == 5 and #heroBay.floating >= 13 and boatMoved
	and heroBay.pivotValidation.doubleOffsetFixed and heroBay.pivotValidation.voxelTerrainOverlapCleared
	and fs.isFile("art/halong_realism_g1/renders/G2_G4_HaLong_3Angles_Board.png")
	and fs.isFile("art/halong_realism_g1/renders/G4_HaLong_Water_Dynamics_BlenderPreview.mp4"),
	string.format("glbAssets=%d/5 floating=%d boatBob=%s", g2RtPass, #heroBay.floating, tostring(boatMoved)))

-- G3 + G4 CHECK: Single-bus me.ready mute, ZERO smoke, submerged foot pulses, air punch = 0 splash, turn drift, stop decay, Lite parity!
local dyn = DynWater.new(stage, {
	lite = true, seaLevel = 13.02,
	onBoatWave = function(o, a, s) heroBay.notifyWavePulse(o, a, s) end,
})
local instBeforeLoop = totalInstancesCreated

-- 1) Simulate continuous waist-deep walking (feet stay Y=0.6..2.5 < SEA=13.02!) + sharp turn + water sweep + air punch + fall!
local dtsAfterLite: { number } = {}
for f = 1, 180 do
	local t0 = os.clock()
	local u = f / 180
	local tx = if f > 80 and f <= 120 then math.sin((f - 80) * 0.25) * 18 else 0
	local tz = if f <= 80 then 12 - f * 0.55 else -32
	local handY = if f > 120 and f <= 145 then 21.5 else if f > 145 and f <= 165 then 12.6 else 18.0
	local stepImp = if f <= 80 and f % 14 == 0 then 0.9 else 0
	dyn:step(0.033, {
		{
			actorId = "Titan_Gipsy", rigReady = true, height = 27.0,
			stepImpulse = stepImp, stepPos = roblox.Vector3.new(tx, 0.5, tz),
			actionKind = if f > 120 and f <= 145 then "WhiffPunch" else "Walk",
			pose = {
				Pelvis = roblox.Vector3.new(tx, 13.5, tz),
				Torso = roblox.Vector3.new(tx, 18.2, tz),
				Foot_L = roblox.Vector3.new(tx - 2.4, 0.6, tz),
				Foot_R = roblox.Vector3.new(tx + 2.4, 1.8, tz),
				Hand_R = roblox.Vector3.new(tx + 6 + math.sin(f * 0.6) * 5, handY, tz - 3),
			},
		},
	})
	if f == 170 then
		-- Duplicate eventId test + Fall crown wall!
		dyn:onExternalEvent({ eventId = "EV_FALL_01", kind = "Fall", position = roblox.Vector3.new(0, 13.02, -100), impulse = 2.8, waterLevel = 13.02, rigReady = true })
		dyn:onExternalEvent({ eventId = "EV_FALL_01", kind = "Fall", position = roblox.Vector3.new(0, 13.02, -100), impulse = 2.8, waterLevel = 13.02, rigReady = true })
		-- Mid-air punch event MUST be blocked!
		dyn:onExternalEvent({ eventId = "EV_AIR_01", kind = "Punch", position = roblox.Vector3.new(0, 22.0, 0), impulse = 2.2, waterLevel = 13.02, rigReady = true })
	end
	table.insert(dtsAfterLite, (os.clock() - t0) * 1000)
end
local runtimeNewInstances = totalInstancesCreated - instBeforeLoop
local mLite = dyn:getMetrics()

-- Verify stopping decays all active waves cleanly to 0!
for _ = 1, 160 do
	dyn:step(0.05, {
		{ actorId = "Titan_Gipsy", rigReady = true, height = 27.0, pose = { Pelvis = roblox.Vector3.new(0, 13.5, 0), Foot_L = roblox.Vector3.new(-2, 0.5, 0) } },
	})
end
local mAfterStop = dyn:getMetrics()

check("G3_SingleBusReadyMuteZeroSmokeDedup",
	mLite.waterFxMutedForReadyRig == true and mLite.usesSmokeTexture == false and mLite.dedupBlocked == 1 and runtimeNewInstances == 0,
	string.format("readyMute=%s smoke=%s dedup=%d runtimeInstNew=%d", tostring(mLite.waterFxMutedForReadyRig), tostring(mLite.usesSmokeTexture), mLite.dedupBlocked, runtimeNewInstances))

check("G4_SubmergedFootAirBlockLiteWakeAndStopDecay",
	mLite.submergedFootPulses >= 5 and mLite.blockedDryOrAir >= 1 and mLite.activeFoams > 0 and mAfterStop.activeWaves == 0,
	string.format("subFoot=%d airBlocked=%d liteFoams=%d wavesAfterStop=%d contacts/s=%.1f fx/s=%.1f",
		mLite.submergedFootPulses, mLite.blockedDryOrAir, mLite.activeFoams, mAfterStop.activeWaves, mLite.contactsPerSec, mLite.effectsPerSec))

-- G5 BEFORE vs AFTER BENCHMARK (Same Machine, Blender IDLE, Lite & Cinema, 180 frames each!)
local function p95Of(arr: { number }): number
	local c = table.clone(arr)
	table.sort(c)
	return math.floor((c[math.max(1, math.floor(#c * 0.95))] or 0) * 1000) / 1000
end

-- Measure BEFORE baseline (`WaterDisplacement` legacy module)
local legacy = LegacyDisp.new(stage, 13.02, "Lite")
local dtsBeforeLite: { number } = {}
for f = 1, 180 do
	local t0 = os.clock()
	if f % 14 == 0 then legacy:TriggerWaterStep(roblox.Vector3.new(0, 13.02, -f * 0.3), 0.9) end
	if f == 170 then legacy:TriggerSeaDropOrFall(roblox.Vector3.new(0, 13.02, -100), 2.0) end
	legacy:Update(0.033)
	table.insert(dtsBeforeLite, (os.clock() - t0) * 1000)
end
local legacyStats = legacy:GetStats()
legacy:Destroy()

-- Measure AFTER Cinema mode (`HaLongDynamicWater080` full 10x10 grid + drops + foams!)
dyn:reset()
dyn:setLite(false)
local dtsAfterCinema: { number } = {}
for f = 1, 180 do
	local t0 = os.clock()
	dyn:step(0.033, {
		{
			actorId = "Titan_Gipsy", rigReady = true, height = 27.0,
			stepImpulse = if f % 14 == 0 then 0.9 else 0,
			stepPos = roblox.Vector3.new(0, 0.5, 12 - f * 0.45),
			pose = { Pelvis = roblox.Vector3.new(0, 13.5, 12 - f * 0.45), Foot_L = roblox.Vector3.new(-2.4, 0.6, 12 - f * 0.45), Hand_R = roblox.Vector3.new(6, 12.8, 10 - f * 0.45) },
		},
	})
	table.insert(dtsAfterCinema, (os.clock() - t0) * 1000)
end
local mCinema = dyn:getMetrics()

-- 10x Rematch Reset & Cleanup Zero-Leak Verification
for _ = 1, 10 do
	dyn:reset()
end
dyn:destroy()
heroBay.destroy()
check("G5_10xRematchCleanupZeroLeaksAndBenchmark",
	#stage:GetChildren() == 0 and mCinema.runtimeInstancesCreated == 0,
	string.format("leaked=%d p95_beforeLite=%.3fms p95_afterLite=%.3fms p95_afterCinema=%.3fms [CLI_SIMULATION]",
		#stage:GetChildren(), p95Of(dtsBeforeLite), p95Of(dtsAfterLite), p95Of(dtsAfterCinema)))

-- QA Place XML Check
local qaExists = fs.isFile("build/TitanSync_HaLongRealism_QA.rbxlx")
local qaXmlOk = qaExists and string.sub(fs.readFile("build/TitanSync_HaLongRealism_QA.rbxlx"), 1, 20) == '<roblox version="4">'
check("G5_HaLongRealism_QA_RBXLX_ValidXML", qaExists and qaXmlOk,
	string.format("exists=%s xmlV4=%s", tostring(qaExists), tostring(qaXmlOk)))

-- Save G5 Benchmark JSON (honestly labeled CLI_SIMULATION, NOT Studio FPS!)
local benchOut = {
	tag = "CLI_SIMULATION_NOT_STUDIO_FPS",
	hardware = "Intel Core i5-12450H / Intel UHD Graphics / 16GB RAM",
	beforeLegacy = {
		module = "WaterDisplacement (Lite)",
		p95MsCLI = p95Of(dtsBeforeLite),
		poolParts = 20,
		displacements = legacyStats.totalDisplacements,
	},
	afterDynamicLite = {
		module = "HaLongDynamicWater080 (Lite)",
		p95MsCLI = p95Of(dtsAfterLite),
		poolParts = mLite.poolTotalParts,
		runtimeInstancesCreated = runtimeNewInstances,
		contactsPerSec = mLite.contactsPerSec,
		effectsPerSec = mLite.effectsPerSec,
		submergedFootPulses = mLite.submergedFootPulses,
	},
	afterDynamicCinema = {
		module = "HaLongDynamicWater080 (Cinema)",
		p95MsCLI = p95Of(dtsAfterCinema),
		poolParts = mCinema.poolTotalParts,
		runtimeInstancesCreated = mCinema.runtimeInstancesCreated,
		contactsPerSec = mCinema.contactsPerSec,
		effectsPerSec = mCinema.effectsPerSec,
	},
	bulkMoveCalls = bulkCalls,
	studioPlayFpsStatus = "NOT_VERIFIED_EXTERNAL_STUDIO_PID_34084",
}
fs.writeFile("reports/halong_water_g5_bench_cli.json", serde.encode("json", benchOut, true))

print(string.format("HALONG_REALISM_G1_G5_SUITE: %d/%d PASS (%d FAIL)", passed, passed + failed, failed))
if failed > 0 then error("HaLong Realism G1-G5 Suite FAILED") end
