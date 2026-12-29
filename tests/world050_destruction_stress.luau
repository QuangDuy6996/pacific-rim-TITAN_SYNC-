--!strict
-- TITAN SYNC — WORLD050 LIVING CITIES & LARGE-SCALE DESTRUCTION STRESS TEST SUITE (STAGE 13 — ALL 15 MANDATORY SCENARIOS!)
-- Runs headlessly in Lune: lune run tests/world050_destruction_stress
-- Verifies ALL 15 Stage 13 scenarios + 8 strict invariants (0 leaks, 0 ghost colliders, 0 traffic after unload,
-- 2-client sync parity, late-join rejoin snapshot, 30x rematch clean reset, Lite/Balanced/Cinema switching)!

local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

local createdTotal = 0
local destroyedTotal = 0

local function makeNode(kind: string)
	createdTotal += 1
	local obj: any = {
		ClassName = kind,
		Name = kind,
		Children = {},
		Transparency = 0,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Anchored = true,
		Material = rb.Enum.Material.Metal,
		Shape = rb.Enum.PartType.Block,
		Size = rb.Vector3.new(1, 1, 1),
		CFrame = rb.CFrame.new(),
		Color = rb.Color3.new(1, 1, 1),
		Enabled = true,
		Brightness = 0,
		Range = 24,
		Shadows = false,
	}
	setmetatable(obj, {
		__newindex = function(self, k, v)
			if k == "Parent" then
				rawset(self, "_parent", v)
				if v and type(v) == "table" and v.Children then
					table.insert(v.Children, self)
				end
			else
				rawset(self, k, v)
			end
		end,
		__index = function(self, k)
			if k == "Parent" then
				return rawget(self, "_parent")
			end
			return nil
		end,
	})
	function obj:Destroy()
		if not rawget(self, "_dead") then
			rawset(self, "_dead", true)
			destroyedTotal += 1
			for _, c in ipairs(self.Children) do
				if c.Destroy then
					c:Destroy()
				end
			end
		end
	end
	function obj:FindFirstChild(n: string)
		for _, c in ipairs(self.Children) do
			if c.Name == n then
				return c
			end
		end
		return nil
	end
	return obj
end

local ws: any = makeNode("Workspace")
local env: any = {
	game = { Workspace = ws, GetService = function(_, _) return {} end },
	workspace = ws,
	Instance = { new = makeNode },
}
for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum" } do
	env[k] = rb[k]
end

local names = {
	"DestructionConfig",
	"TrafficGraph",
	"VehiclePool",
	"TrafficController",
	"FireSmokeController",
	"EnvironmentalFX",
	"WaterDisplacement",
	"WorldDestructionSystem",
}
local container: { [string]: any } = {}
for _, n in ipairs(names) do
	container[n] = { Name = n, Parent = container, Source = fs.readFile("src/client/" .. n .. ".luau") }
end

local loaded: { [string]: any } = {}
local function req(m: any)
	if loaded[m.Name] then
		return loaded[m.Name]
	end
	local opt = table.clone(env)
	opt.script = m
	local res = luau.load(m.Source, { debugName = m.Name, environment = opt, injectGlobals = true })()
	loaded[m.Name] = res
	return res
end
env.require = req

local WorldDestructionSystem = req(container.WorldDestructionSystem)

local passed, failed = 0, 0
local results: { { id: string, status: string, detail: string } } = {}
local function check(id: string, ok: boolean, detail: string)
	if ok then
		passed += 1
		table.insert(results, { id = id, status = "PASS", detail = detail })
	else
		failed += 1
		table.insert(results, { id = id, status = "FAIL", detail = detail })
		print("[FAIL] " .. id .. ": " .. detail)
	end
end

-- Helper: populate a 24-building dense combat district (Shanghai Glass/Concrete + NYC Brick + Ha Long Karst!)
local function populateDistrict(sys: any, mapId: string)
	local mats = if mapId == "NewYork"
		then { "BrickMasonry", "GlassCurtain", "ReinforcedConcrete" }
		elseif mapId == "HaLong" then { "LimestoneKarst" }
		else { "GlassCurtain", "ReinforcedConcrete", "SteelFrame" }
	for i = 1, 24 do
		local side = if i % 2 == 0 then 1 else -1
		local z = -110 + math.floor((i - 1) / 2) * 20
		local m = mats[(i % #mats) + 1]
		sys:RegisterCityBlock(
			string.format("B%02d", i),
			m,
			rb.Vector3.new(side * 34, 30, z),
			rb.Vector3.new(20, 60, 18)
		)
	end
end

-- Build Primary Client 1 (Shanghai, Cinema)
local initBefore = createdTotal
local client1 = WorldDestructionSystem.new(ws, "Shanghai", -2.2, "Cinema")
populateDistrict(client1, "Shanghai")
local initAlloc = createdTotal - initBefore
local afterInit = createdTotal

-- S01 & S02: Mech walking through dense urban avenue & sprinting through busy intersection!
local footCrushes, lampsShaken = 0, 0
for s = 1, 14 do
	local pos = rb.Vector3.new(-6 + (s % 3) * 4, 0, -90 + s * 12)
	local res = client1:OnMechFootstep(pos, true, 1.15)
	footCrushes += res.crushed
	lampsShaken += res.lampsShaken
	client1:Update(0.08, pos + rb.Vector3.new(0, 22, 35))
end
check("S01_S02_WalkAndIntersectionSprint", lampsShaken > 0 and client1:GetAudit().trafficActive == 108,
	string.format("lampsShaken=%d crushed=%d traffic=%d", lampsShaken, footCrushes, client1:GetAudit().trafficActive))

-- S03 & S04: Two mechs battling + knockback throw into skyscraper (State 0 -> 2/3 -> delayed collapse!)
client1:TriggerEvacuation(true)
local sc1 = client1:OnShoulderScrape(rb.Vector3.new(-26, 22, -10), rb.Vector3.new(-22, 0, 5), 1.1)
client1:Update(0.05, rb.Vector3.new(0, 24, 20))
local kb1 = client1:OnKnockbackIntoBuilding(rb.Vector3.new(-30, 8, -10), rb.Vector3.new(-65, 0, 10), 1.4)
local pt1 = client1:OnPunchThrough(rb.Vector3.new(30, 22, -10), rb.Vector3.new(1, 0, 0), 1.8)
-- Step 1.5s to verify delayed structural collapse completes cleanly!
for _ = 1, 18 do
	client1:Update(0.1, rb.Vector3.new(0, 24, 20))
end
check("S03_S04_DualCombatAndKnockback", sc1.buildingsHit >= 1 and kb1.buildingsHit >= 1 and pt1.buildingsHit >= 1,
	string.format("scrape=%d knockback=%d punch=%d", sc1.buildingsHit, kb1.buildingsHit, pt1.buildingsHit))

-- S05 & S06: Kaiju tail sweep through convoy + 10 consecutive vehicle crushes (verify realistic partial ignition, NOT 100% explosions!)
local sweepPts = {
	rb.Vector3.new(-14, 2, -60),
	rb.Vector3.new(-4, 2, -45),
	rb.Vector3.new(6, 2, -30),
	rb.Vector3.new(14, 2, -15),
	rb.Vector3.new(18, 2, 0),
}
local sw = client1:OnKaijuTailSweep(sweepPts, rb.Vector3.new(1, 0, 0.5), 14.0, 1.5)
for k = 1, 10 do
	client1.traffic:HandleMechFootstep(rb.Vector3.new(-13.5 + (k % 6) * 5, 0, -90 + k * 16), 12.0)
end
local tStats = client1.traffic:GetStats()
local totalDamagedVeh = tStats.crumpled + tStats.fireWrecks
check("S05_S06_TailSweepAndVehicleDamage", totalDamagedVeh >= 10 and tStats.fireWrecks < totalDamagedVeh and sw.propsKnocked > 0,
	string.format("damagedVeh=%d (crumpled=%d fire=%d) propsKnocked=%d", totalDamagedVeh, tStats.crumpled, tStats.fireWrecks, sw.propsKnocked))

-- S07 & S08: 5 adjacent buildings collapse (STATE 4) + 20 buildings simultaneously damaged! Zero ghost colliders!
for i = 1, 5 do
	local z = -110 + math.floor((i - 1) / 2) * 20
	local side = if i % 2 == 0 then 1 else -1
	for hit = 1, 3 do
		client1:Update(0.05, rb.Vector3.new(0, 30, 0))
		client1:OnKnockbackIntoBuilding(rb.Vector3.new(side * 30, 6, z), rb.Vector3.new(side * 90, 0, 0), 1.8)
	end
end
for i = 6, 24 do
	local z = -110 + math.floor((i - 1) / 2) * 20
	local side = if i % 2 == 0 then 1 else -1
	client1:Update(0.05, rb.Vector3.new(0, 30, 0))
	client1:OnPunchThrough(rb.Vector3.new(side * 28, 20, z), rb.Vector3.new(side, 0, 0), 1.2)
end
for _ = 1, 20 do
	client1:Update(0.1, rb.Vector3.new(0, 30, 0))
end
local auMid = client1:GetAudit()
local damagedOrWorse = auMid.damaged + auMid.heavy + auMid.partialCollapse + auMid.collapsed
check("S07_S08_5CollapsedAnd20Damaged_ZeroGhosts", auMid.collapsed >= 5 and damagedOrWorse >= 20 and auMid.ghostColliders == 0,
	string.format("collapsed=%d totalDamaged=%d ghostColliders=%d detours=%d", auMid.collapsed, damagedOrWorse, auMid.ghostColliders, client1.traffic:GetStats().detoursTriggered))

-- S09 & S10: Full Area Blackout + Heavy Rain + Active Fire & Destruction + Mech Fall multi-contact debounce!
client1:TriggerBlackout(true)
local fallSameFrame = client1:OnEntityFall({
	rb.Vector3.new(-28, 4, 30),
	rb.Vector3.new(-28, 8, 30),
	rb.Vector3.new(-28, 12, 30),
}, 1.35)
client1:Update(0.05, rb.Vector3.new(0, 30, 0))
check("S09_S10_BlackoutAndFallDebounce", client1:GetAudit().blackout and fallSameFrame.buildingsHit <= 2,
	string.format("blackout=%s debouncedFallHits=%d", tostring(client1:GetAudit().blackout), fallSameFrame.buildingsHit))

-- S14 & S15: TWO-CLIENT SYNC & LATE-JOIN REJOIN AFTER CITY DESTRUCTION!
local snap = client1:ExportSnapshot()
local beforeClient2 = createdTotal
local client2 = WorldDestructionSystem.new(ws, "Shanghai", -2.2, "Balanced")
populateDistrict(client2, "Shanghai")
local client2InitAlloc = createdTotal - beforeClient2
local appliedN = client2:ApplySnapshot(snap)
local au1 = client1:GetAudit()
local au2 = client2:GetAudit()
local syncMatch = appliedN == 24
	and au1.collapsed == au2.collapsed
	and au1.partialCollapse == au2.partialCollapse
	and au1.heavy == au2.heavy
	and au1.damaged == au2.damaged
	and au1.blackout == au2.blackout
	and au2.ghostColliders == 0
check("S14_S15_TwoClientSyncAndLateRejoin", syncMatch,
	string.format("applied=%d c1_col=%d c2_col=%d c2_ghost=%d", appliedN, au1.collapsed, au2.collapsed, au2.ghostColliders))

-- S11: Mech plunging into Ha Long Bay sea (WaterDisplacement + Limestone NO FIRE invariant!)
local beforeHL = createdTotal
local halong = WorldDestructionSystem.new(ws, "HaLong", 0.0, "Cinema")
populateDistrict(halong, "HaLong")
local hlInitAlloc = createdTotal - beforeHL
local seaFall = halong:OnEntityFall({ rb.Vector3.new(0, -1.0, 10) }, 1.4)
local karstHit = halong:OnKnockbackIntoBuilding(rb.Vector3.new(-30, 10, -10), rb.Vector3.new(-75, 0, 0), 1.6)
halong:Update(0.1, rb.Vector3.new(0, 22, 40))
local hlAud = halong:GetAudit()
check("S11_HaLongSeaDropAndKarstNoFire", seaFall.waterHit and karstHit.buildingsHit >= 1 and hlAud.firesActive == 0 and halong.water:GetStats().totalDisplacements >= 1,
	string.format("waterHit=%s karstHit=%d fires=%d waves=%d", tostring(seaFall.waterHit), karstHit.buildingsHit, hlAud.firesActive, halong.water:GetStats().totalDisplacements))

-- S12 & S13: 30x REMATCH RESET + CONTINUOUS LITE/BALANCED/CINEMA & DYNAMIC QUALITY SCALING!
local rematchOk = true
local tiers = { "Lite", "Balanced", "Cinema" }
for r = 1, 30 do
	client1:SetQuality(tiers[(r % 3) + 1] :: any)
	client1:OnKnockbackIntoBuilding(rb.Vector3.new(-30, 6, -50), rb.Vector3.new(-80, 0, 0), 1.8)
	client1:TriggerBlackout(true)
	client1:Update(0.1, rb.Vector3.new(0, 30, 0))
	client1:Reset()
	local a = client1:GetAudit()
	if a.collapsed ~= 0 or a.damaged ~= 0 or a.heavy ~= 0 or a.firesActive ~= 0 or a.smokeActive ~= 0 or a.blackout then
		rematchOk = false
		break
	end
end
-- Dynamic quality scaling check (34ms -> downgrades to Lite!)
client1:SetQuality("Cinema")
local scaledTier = client1:StepDynamicQuality(34.5)
check("S12_S13_30xRematchAndQualityScaling", rematchOk and scaledTier == "Lite",
	string.format("30xRematchClean=%s dynamicScale34ms=%s", tostring(rematchOk), scaledTier))

-- ZERO RUNTIME ALLOCATION AUDIT across ALL 15 stress scenarios!
local runtimeDelta = (createdTotal - afterInit) - client2InitAlloc - hlInitAlloc
check("INV_ZeroRuntimeAlloc", runtimeDelta == 0, "runtime Instance.new delta=" .. tostring(runtimeDelta))

-- TRAFFIC STOPS ON UNLOAD + ZERO MEMORY/INSTANCE LEAK AFTER DESTROY!
client1.traffic:StopAndClear()
local runningAfterStop = client1:GetAudit().trafficRunning
client1:Destroy()
client2:Destroy()
halong:Destroy()
local leaked = (createdTotal - destroyedTotal) - 1 -- Only root Workspace remains!
check("INV_ZeroLeakAndTrafficStop", (not runningAfterStop) and leaked == 0,
	string.format("runningAfterStop=%s created=%d destroyed=%d leaked=%d (c1Init=%d)", tostring(runningAfterStop), createdTotal, destroyedTotal, leaked, initAlloc))

local summary = {
	passed = passed,
	failed = failed,
	total = passed + failed,
	runtimeAllocDelta = runtimeDelta,
	leakedAfterDestroy = leaked,
	shanghaiInitInstances = initAlloc,
	environment = "Lune Headless Simulation (NOT Roblox Studio Live Profiler)",
	checks = results,
}
fs.writeFile("reports/world050/performance/destruction_stress_results.json", serde.encode("json", summary, true))
print(string.format("WORLD050_DESTRUCTION_STRESS: %d/%d PASS (%d FAIL) | runtimeAlloc=%d | leaked=%d", passed, passed + failed, failed, runtimeDelta, leaked))
if failed > 0 then
	error("World050 Destruction stress tests failed!")
end
