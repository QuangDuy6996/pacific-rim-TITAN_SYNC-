--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07) STRESS & CONTRACT TEST SUITE (Section 18!)
-- Runs headlessly in Lune directly against our 10 modular Hangar V3 Luau modules in src/client/:
--   lune run tests/hangar_v3
-- Verifies ALL mandatory Section 18 stress scenarios:
--   1. 30x Repair cycles (PostBattleRepair / HeavyRepair)
--   2. 30x Startup cycles (FirstStartup / QuickDeployment)
--   3. 30x Deployment Gate open/close cycles
--   4. 30x Skip cycles (including mid-welding & mid-crane!)
--   5. Mid-animation Reset recovery (0 hanging FX, 0 stuck doors/arms/crane)
--   6. Mid-maintenance Mech Swap (Gipsy -> Striker -> Atlas -> Hunter)
--   7. 2-Player Dual observation + mid-flight disconnect (DeploymentEnvironment)
--   8. Cinema / Balanced / Lite + reduceFx hot switching
--   9. ZERO runtime Instance.new leak after Initialize() & 100% Destroy cleanup!
--  10. Strict Claude MAINTENANCE_CONTRACT050.md clearance & marker invariants!

local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

-- Headless Roblox runtime stub with exact Instance lifecycle & leak tracking
local createdTotal = 0
local destroyedTotal = 0
local aliveByClass: { [string]: number } = {}

local function makeNode(kind: string)
	createdTotal += 1
	aliveByClass[kind] = (aliveByClass[kind] or 0) + 1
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
		Brightness = 1,
		Range = 20,
		Shadows = false,
		Volume = 0,
		Looped = false,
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
			aliveByClass[kind] = math.max(0, (aliveByClass[kind] or 1) - 1)
			for _, child in ipairs(self.Children) do
				if child.Destroy then
					child:Destroy()
				end
			end
		end
	end
	function obj:FindFirstChild(n: string)
		for _, child in ipairs(self.Children) do
			if child.Name == n then
				return child
			end
		end
		return nil
	end
	return obj
end

local ws: any = makeNode("Workspace")
ws.Name = "Workspace"
local lighting: any = makeNode("Lighting")
lighting.Name = "Lighting"
lighting.ClockTime = 22
lighting.Brightness = 1.5
lighting.Ambient = rb.Color3.new(0.1, 0.1, 0.15)
lighting.OutdoorAmbient = rb.Color3.new(0.1, 0.1, 0.15)

local gameObj: any = { Lighting = lighting, Workspace = ws }
function gameObj:GetService(svc: string)
	return self[svc] or {}
end

local env: any = {
	game = gameObj,
	workspace = ws,
	Instance = { new = makeNode },
	task = { spawn = function(f, ...) f(...) end },
}
for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum", "UDim", "UDim2" } do
	env[k] = rb[k]
end

-- Build virtual script.Parent container pointing to all 10 Hangar V3 modules in src/client/
local moduleNames = {
	"IndustrialLighting",
	"WeldingFX",
	"IndustrialArm",
	"RepairCrane",
	"ServicePlatform",
	"PowerConnector",
	"HangarDoor",
	"MaintenanceWorkers",
	"HangarEnvironment",
	"MaintenanceBridge",
}
local clientContainer: { [string]: any } = {}
for _, name in ipairs(moduleNames) do
	clientContainer[name] = {
		Name = name,
		Parent = clientContainer,
		Source = fs.readFile("src/client/" .. name .. ".luau"),
	}
end

local loaded: { [string]: any } = {}
local function req(modRef: any)
	local name = modRef.Name
	if loaded[name] then
		return loaded[name]
	end
	local opt = table.clone(env)
	opt.script = modRef
	local mod = luau.load(modRef.Source, { debugName = name, environment = opt, injectGlobals = true })()
	loaded[name] = mod
	return mod
end
env.require = req

local HangarEnvironment = req(clientContainer.HangarEnvironment)
local MaintenanceBridge = req(clientContainer.MaintenanceBridge)
local IndustrialArm = req(clientContainer.IndustrialArm)
local RepairCrane = req(clientContainer.RepairCrane)
local ServicePlatform = req(clientContainer.ServicePlatform)
local WeldingFX = req(clientContainer.WeldingFX)

local passed = 0
local failed = 0
local checks: { { id: string, status: string, detail: string } } = {}

local function check(id: string, ok: boolean, detail: string)
	if ok then
		passed += 1
		table.insert(checks, { id = id, status = "PASS", detail = detail })
	else
		failed += 1
		table.insert(checks, { id = id, status = "FAIL", detail = detail })
		print("[FAIL] " .. id .. ": " .. detail)
	end
end

-- ---------------------------------------------------------------------------
-- 1. INITIALIZATION & ZERO RUNTIME ALLOCATION PROOF
-- ---------------------------------------------------------------------------
local hangar = HangarEnvironment.new()
local initBefore = createdTotal
hangar:Initialize(MaintenanceBridge.MakeMockContext(ws, "Gipsy", "Cinema", 0))
local initCreated = createdTotal - initBefore
check("T01_InitializeFast", hangar.initialized and initCreated > 60 and initCreated < 350, "allocated=" .. tostring(initCreated))

local afterInitCreated = createdTotal

-- ---------------------------------------------------------------------------
-- 2. 30x REPAIR CYCLES (PostBattleRepair + HeavyRepair)
-- ---------------------------------------------------------------------------
local repairEvents = 0
for i = 1, 30 do
	hangar:Reset()
	local clip = if i % 2 == 1 then "PostBattleRepair" else "HeavyRepair"
	local res = MaintenanceBridge.RunClip(hangar, ws, clip :: any, 0.1, nil, "Gipsy", "Balanced")
	repairEvents += res.eventsFired
end
local dRepair = hangar:GetDiagnostics()
check("T02_30xRepairCycles", repairEvents >= 240 and not dRepair.weldingActive, "events=" .. tostring(repairEvents))

-- ---------------------------------------------------------------------------
-- 3. 30x STARTUP CYCLES (FirstStartup + QuickDeployment)
-- ---------------------------------------------------------------------------
local startupEvents = 0
for i = 1, 30 do
	hangar:Reset()
	local clip = if i % 2 == 1 then "FirstStartup" else "QuickDeployment"
	local res = MaintenanceBridge.RunClip(hangar, ws, clip :: any, 0.1, nil, "Striker", "Cinema")
	startupEvents += res.eventsFired
end
local dStart = hangar:GetDiagnostics()
check("T03_30xStartupCycles", startupEvents >= 240 and dStart.platformsRetracted and dStart.doorClearWidth > 20, "doorClear=" .. string.format("%.1f", dStart.doorClearWidth))

-- ---------------------------------------------------------------------------
-- 4. 30x DEPLOYMENT GATE OPEN / CLOSE CYCLES
-- ---------------------------------------------------------------------------
local gateOk = true
for _ = 1, 30 do
	hangar:OpenDeploymentGate()
	for _ = 1, 30 do
		hangar:Update(0.1, nil)
	end
	if hangar:GetDiagnostics().doorClearWidth < 33.0 then
		gateOk = false
	end
	hangar:Reset()
	if hangar:GetDiagnostics().doorClearWidth > 0.01 then
		gateOk = false
	end
end
check("T04_30xGateCycles", gateOk, "clearWidth>=33 open & 0 reset across 30 cycles")

-- ---------------------------------------------------------------------------
-- 5. 30x SKIP CYCLES (MID-WELDING, MID-CRANE, MID-REACTOR!)
-- ---------------------------------------------------------------------------
local skipOk = true
for i = 1, 30 do
	hangar:Reset()
	local skipTime = 1.5 + (i % 6) * 1.4
	local res = MaintenanceBridge.RunClip(hangar, ws, "HeavyRepair", 0.1, skipTime, "Atlas", "Balanced")
	local dg = hangar:GetDiagnostics()
	if not res.skipped or dg.weldingActive or dg.activeWeldArms > 0 or not dg.platformsRetracted or dg.doorClearWidth < 34.0 then
		skipOk = false
	end
end
check("T05_30xSkipMidAnim", skipOk, "0 hanging welding/arms, platforms retracted, gate open after 30 mid-clip skips")

-- ---------------------------------------------------------------------------
-- 6. MID-ANIMATION RESET + MECH SWAP (Gipsy -> Striker -> Atlas -> Hunter)
-- ---------------------------------------------------------------------------
local swapOk = true
local mechs = { "Gipsy", "Striker", "Atlas", "Hunter" }
for _, mName in ipairs(mechs) do
	hangar:StartMaintenance({ "RepairArmL", "RepairChest" })
	hangar:StartRepair("RepairArmL", 5.0, "HeavyRepair")
	hangar:HandleEvent("ArmorReleased", { panel = "ChestArmor", time = 1.0 })
	for s = 1, 15 do
		hangar:Update(0.1, MaintenanceBridge.MakeMockContext(ws, mName, "Cinema", s * 0.1))
	end
	-- Abrupt mid-animation Reset & swap mech!
	hangar:Reset()
	local dg = hangar:GetDiagnostics()
	if dg.weldingActive or dg.activeWeldArms ~= 0 or dg.cranePhase ~= "Idle" or dg.doorClearWidth ~= 0 then
		swapOk = false
	end
end
check("T06_MidAnimResetAndMechSwap", swapOk, "4 mechs swapped & reset mid-weld/mid-crane cleanly")

-- ---------------------------------------------------------------------------
-- 7. QUALITY TIER HOT-SWITCHING (Cinema / Balanced / Lite + reduceFx)
-- ---------------------------------------------------------------------------
hangar:Reset()
hangar:SetQuality("Cinema", false)
local cCrew = hangar:GetDiagnostics().activeCrewCount
hangar:SetQuality("Balanced", false)
local bCrew = hangar:GetDiagnostics().activeCrewCount
hangar:SetQuality("Lite", true)
local lCrew = hangar:GetDiagnostics().activeCrewCount
check("T07_QualityTierScaling", cCrew == 7 and bCrew == 5 and lCrew == 3, string.format("crew Cinema=%d Balanced=%d Lite=%d", cCrew, bCrew, lCrew))

-- ---------------------------------------------------------------------------
-- 8. ZERO RUNTIME INSTANCE ALLOCATION AUDIT (CRITICAL PERFORMANCE GATE!)
-- ---------------------------------------------------------------------------
local runtimeAllocDelta = createdTotal - afterInitCreated
check("T08_ZeroRuntimeAlloc", runtimeAllocDelta == 0, "runtime Instance.new delta=" .. tostring(runtimeAllocDelta))

-- ---------------------------------------------------------------------------
-- 9. 2-PLAYER DUAL SEA DEPLOYMENT + MID-FLIGHT PLAYER DISCONNECT!
-- ---------------------------------------------------------------------------
local dropEnv = MaintenanceBridge.NewDeploymentEnvironment()
local dropBefore = createdTotal
dropEnv:Initialize({ parent = ws, map = "Shanghai", quality = "Cinema", waterY = -2.2 })
local dropAlloc = createdTotal - dropBefore
local dropAfterInit = createdTotal

local function makeDropRobot(id: number, model: string, x: number, y: number)
	return {
		id = id,
		model = model,
		root = rb.CFrame.new(x, y, 0),
		velocity = rb.Vector3.new(0, -18, 0),
		lift = {
			rb.CFrame.new(x - 3.4, y + 24, -0.9),
			rb.CFrame.new(x + 3.4, y + 24, -0.9),
			rb.CFrame.new(x - 3.4, y + 24, 2.6),
			rb.CFrame.new(x + 3.4, y + 24, 2.6),
		},
		feet = { rb.Vector3.new(x - 2, y, 0), rb.Vector3.new(x + 2, y, 0) },
		mass = 1.1,
	}
end

dropEnv:Start()
dropEnv:HandleEvent("TransportStart", { time = 0 })
dropEnv:Update(0.1, {
	waterY = -2.2,
	robots = { makeDropRobot(1, "Gipsy", -14, 42), makeDropRobot(2, "Striker", 14, 44) },
})
local dualChoppers = dropEnv.activeHelicopters
-- Player 2 disconnects mid-drop!
dropEnv:Update(0.1, {
	waterY = -2.2,
	robots = { makeDropRobot(1, "Gipsy", -14, 26) },
})
local soloAfterDrop = dropEnv.activeHelicopters
dropEnv:HandleEvent("Release", { time = 6.4, robot = 1 })
dropEnv:HandleEvent("WaterEntry", { time = 7.1, robot = 1, at = rb.Vector3.new(-14, -2.2, 0), strength = 0.92 })
dropEnv:Update(0.2, { waterY = -2.2, robots = { makeDropRobot(1, "Gipsy", -14, -2.2) } })
local dropRuntimeDelta = createdTotal - dropAfterInit
check("T09_DualDropAndDisconnect", dualChoppers == 8 and soloAfterDrop == 4 and dropEnv.waterSplashes == 1 and dropRuntimeDelta == 0,
	string.format("dual=%d afterDC=%d splashes=%d allocDelta=%d", dualChoppers, soloAfterDrop, dropEnv.waterSplashes, dropRuntimeDelta))

-- ---------------------------------------------------------------------------
-- 10. DIRECT UNIT CHECKS: CLEARANCE >= 2.5u, WELDING LOD, ARM IK, CRANE SWAY
-- ---------------------------------------------------------------------------
local unitFolder = makeNode("Folder")
unitFolder.Parent = ws
local plat = ServicePlatform.new(unitFolder)
local extClear = plat:GetMinClearance()
plat:SetImmediate(true)
local retClear = plat:GetMinClearance()
local wfx = WeldingFX.new(unitFolder, "Cinema")
wfx:Start(rb.Vector3.new(-6, 20, -1), rb.Vector3.new(-1, 0, 0), "HeavyRepair", 5)
wfx:Update(0.05, rb.Vector3.new(-4, 20, -6)) -- 2m close LOD1
local lodNear = wfx:GetStats().lodTier
wfx:Update(0.05, rb.Vector3.new(-6, 20, -110)) -- 80m+ far LOD4
local lodFar = wfx:GetStats().lodTier
local arm = IndustrialArm.new(unitFolder, "UnitArm", rb.Vector3.new(-13.8, 18.5, -2.5))
arm:CommandWeld(rb.CFrame.lookAt(rb.Vector3.new(-6.6, 17.1, 1.0), rb.Vector3.new(-7.6, 17.1, 1.0)), 2.0)
for _ = 1, 20 do
	arm:Update(0.1)
end
local armWeldState = arm.state
local cr = RepairCrane.new(unitFolder, 39.2)
cr:AttachPanel("ChestArmor", rb.CFrame.new(0, 22, -6))
cr:Update(0.1)
local crState = cr:GetState()
plat:Destroy(); wfx:Destroy(); arm:Destroy(); cr:Destroy(); unitFolder:Destroy()
check("T10_UnitClearanceAndSubsystems", extClear >= 2.5 and retClear >= 8.0 and lodNear == 1 and lodFar == 4 and armWeldState == "Welding" and crState.attachedPanel == "ChestArmor",
	string.format("extClear=%.1f retClear=%.1f lod=%d->%d arm=%s crane=%s", extClear, retClear, lodNear, lodFar, armWeldState, tostring(crState.attachedPanel)))

-- ---------------------------------------------------------------------------
-- 11. FULL CLEANUP & ZERO MEMORY/INSTANCE LEAK VERIFICATION!
-- ---------------------------------------------------------------------------
hangar:Destroy()
dropEnv:Destroy()
local aliveAfterDestroy = (createdTotal - destroyedTotal) - 2 -- Only Workspace & Lighting roots remain!
check("T11_ZeroLeakDestroy", aliveAfterDestroy == 0, string.format("created=%d destroyed=%d leaked=%d (dropInit=%d)", createdTotal, destroyedTotal, aliveAfterDestroy, dropAlloc))

-- Save machine-readable report JSON (untracked artifact or read by reports)
local summary = {
	passed = passed,
	failed = failed,
	total = passed + failed,
	hangarInitInstances = initCreated,
	runtimeAllocDelta = runtimeAllocDelta,
	leakedAfterDestroy = aliveAfterDestroy,
	checks = checks,
	environment = "Lune Headless Simulation (NOT Roblox Studio Live Profiler)",
}
fs.writeFile("reports/hangar_v3_test_results.json", serde.encode("json", summary, true))

print(string.format("HANGAR_V3_STRESS_TEST: %d/%d PASS (%d FAIL) | runtimeAlloc=%d | leaked=%d", passed, passed + failed, failed, runtimeAllocDelta, aliveAfterDestroy))
if failed > 0 then
	error("Hangar V3 stress tests failed!")
end
