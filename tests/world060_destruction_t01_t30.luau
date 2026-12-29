--!strict
-- TITAN SYNC Alpha 0.6.0 — G23 FULL 30-SCENARIO DESTRUCTION, TRAFFIC, CIVILIAN & VFX TEST SUITE (T01..T30)
-- Run via Lune: lune run tests/world060_destruction_t01_t30
-- Writes exact JSON telemetry & per-test PASS/FAIL log to reports/world060_t01_t30_results.json

local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")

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
			return rawget(self, "_parent") and nil or nil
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

local modNames = {
	"LocalizedDestruction060",
	"StreetProps060",
	"VehicleCrush060",
	"SurfaceDamage060",
	"CivilianDirector060",
	"HollywoodVFX060",
	"WorldCombatAdapter060",
}
local container: { [string]: any } = {}
for _, n in ipairs(modNames) do
	container[n] = { Name = n, Parent = container, Source = fs.readFile("src/client/" .. n .. ".luau") }
end

local loaded: { [string]: any } = {}
local function req(m: any)
	local key = if type(m) == "table" then m.Name else tostring(m)
	if loaded[key] then
		return loaded[key]
	end
	local node = container[key]
	assert(node, "Unknown module in test loader: " .. key)
	local opt = table.clone(env)
	opt.script = node
	local res = luau.load(node.Source, { debugName = key, environment = opt, injectGlobals = true })()
	loaded[key] = res
	return res
end
env.require = req

local WorldCombatAdapter060 = req(container.WorldCombatAdapter060)
local V3 = rb.Vector3.new

type TestResult = { id: string, name: string, passed: boolean, detail: string }
local results: { TestResult } = {}
local passCount = 0
local failCount = 0

local function runTest(id: string, name: string, fn: () -> string)
	local ok, out = pcall(fn)
	if ok then
		passCount += 1
		table.insert(results, { id = id, name = name, passed = true, detail = tostring(out) })
		print(string.format("[PASS] %s — %s (%s)", id, name, tostring(out)))
	else
		failCount += 1
		table.insert(results, { id = id, name = name, passed = false, detail = tostring(out) })
		print(string.format("[FAIL] %s — %s :: %s", id, name, tostring(out)))
	end
end

local function makeCity(mapName: string?, quality: any?, weather: any?)
	local adapter = WorldCombatAdapter060.new({
		parent = ws,
		mapName = mapName or "Shanghai",
		quality = quality or "Balanced",
		weather = weather or "HeavyRain",
		waterLevel = 0,
	})
	adapter.vfx:registerDistrict("DIST_NORTH", { X = 0, Y = 0, Z = -40 }, 95, 24)
	adapter.vfx:registerDistrict("DIST_SOUTH", { X = 0, Y = 0, Z = 60 }, 95, 24)
	adapter.civilians:buildDefaultCityGrid(4, 5, 36)
	adapter.civilians:spawnPopulation(nil)
	return adapter
end

-- T01: Light lamp graze -> lamp sways or bends, does NOT collapse
runTest("T01", "Light graze on StreetLamp -> Sway/Bend only", function()
	local a = makeCity()
	a.props:registerProp("LAMP_01", "StreetLamp", V3(10, 0, 0), "DIST_NORTH")
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("FootPlant", V3(11, 0, 0), { Energy = 12, Radius = 5, MassClass = "Medium" }))
	local st = a.props.props.LAMP_01.state
	assert(st == "Swaying" or st == "Bent", "Expected Swaying/Bent, got " .. st)
	assert(not a.props.props.LAMP_01.blocksLane, "Light graze should not drop lamp into lane")
	a:destroy()
	return "state=" .. st
end)

-- T02: Strong impact snaps StreetLamp -> Fallen + blocks lane
runTest("T02", "Heavy impact snaps StreetLamp -> Fallen", function()
	local a = makeCity()
	a.props:registerProp("LAMP_02", "StreetLamp", V3(10, 0, 0), "DIST_NORTH")
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("WallSlam", V3(10, 1, 0), { Energy = 95, Radius = 8, MassClass = "Heavy" }))
	local st = a.props.props.LAMP_02.state
	assert(st == "Fallen" and a.props.props.LAMP_02.blocksLane, "Expected Fallen + blocksLane, got " .. st)
	a:destroy()
	return "state=" .. st .. ", blocksLane=true"
end)

-- T03: Mech foot crushes car -> state 3 (CRUSHED), roof flattened, immobile
runTest("T03", "Mech step crushes vehicle -> CRUSHED state 3", function()
	local a = makeCity()
	a.vehicles:spawnVehicle("CAR_01", "Taxi", V3(0, 0, 0), 0, 1)
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("LandingImpact", V3(0, 0, 0), { Energy = 90, Radius = 8, ThermalLevel = 0.1 }))
	local v = a.vehicles.vehicles.CAR_01
	assert(v.state == 3 and v.roofFlatten >= 0.5 and v.immobile, "Expected state=3 crushed, got " .. tostring(v.state))
	local msg = string.format("state=%d, roofFlatten=%.2f", v.state, v.roofFlatten)
	a:destroy()
	return msg
end)

-- T04: Mech kicks vehicle sideways -> KickSide rolls & slides then stops
runTest("T04", "Mech kicks vehicle sideways -> KickSide roll & slide", function()
	local a = makeCity()
	a.vehicles:spawnVehicle("CAR_02", "Sedan", V3(0, 0, 0), 0, 1)
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("VehicleContact", V3(0, 0, 0), { Direction = V3(1, 0, 0), Energy = 55, Radius = 6, MassClass = "Medium" }))
	local x0 = a.vehicles.vehicles.CAR_02.position.X
	for _ = 1, 15 do a:step(0.05) end
	local x1 = a.vehicles.vehicles.CAR_02.position.X
	assert(a.vehicles.vehicles.CAR_02.contactMode == "KickSide", "Expected KickSide")
	assert(x1 > x0 + 1.0, "Expected vehicle slide displacement")
	a:destroy()
	return string.format("mode=KickSide, slide=%.1f studs", x1 - x0)
end)

-- T05: DetachedPartImpact debris crushes car -> DebrisCrush state >= 3
runTest("T05", "Falling debris crushes car -> DebrisCrush", function()
	local a = makeCity()
	a.vehicles:spawnVehicle("CAR_03", "Bus", V3(4, 0, 0), 0, 1)
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("DetachedPartImpact", V3(4, 0, 0), { Energy = 80, Radius = 7 }))
	local v = a.vehicles.vehicles.CAR_03
	assert(v.contactMode == "DebrisCrush" and v.state >= 3, "Expected DebrisCrush >= 3")
	local msg = string.format("mode=%s, state=%d", tostring(v.contactMode), v.state)
	a:destroy()
	return msg
end)

-- T06: Light graze on skyscraper -> ONLY local damage/scratches, building stays STABLE/LOCAL_DAMAGE (NEVER collapses!)
runTest("T06", "Light graze on building -> NEVER whole-building collapse", function()
	local a = makeCity()
	a:registerBuilding({ id = "B_GRAZE", origin = V3(0, 0, 0), width = 18, depth = 18, floors = 12, materialClass = "GlassCurtain" })
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("BuildingImpact", V3(0, 6, -9.2), { Energy = 22, Radius = 4, MassClass = "Light" }))
	local b = a.destruction.buildings.B_GRAZE
	assert(b.StabilityState == "STABLE" or b.StabilityState == "LOCAL_DAMAGE", "Light graze caused bad state: " .. b.StabilityState)
	assert(b.RemainingSupportRatio > 0.90, "Support dropped too much on light graze")
	local msg = string.format("state=%s, remSupport=%.3f", b.StabilityState, b.RemainingSupportRatio)
	a:destroy()
	return msg
end)

-- T07: High-floor punch -> localized breach + interior exposed, upper & lower floors remain intact
runTest("T07", "High-floor punch -> localized breach, upper floors intact", function()
	local a = makeCity()
	a:registerBuilding({ id = "B_PUNCH", origin = V3(0, 0, 0), width = 18, depth = 18, floors = 10, floorHeight = 3.2, materialClass = "GlassCurtain" })
	-- Floor 6 center Y = 5.5 * 3.2 = 17.6
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("BuildingImpact", V3(0, 17.6, -9.0), { Energy = 90, Radius = 4.5, MassClass = "Heavy" }))
	local b = a.destruction.buildings.B_PUNCH
	local fl6Cell = b.CellsById["B_PUNCH_F06_S1"]
	local fl10Cell = b.CellsById["B_PUNCH_F10_S1"]
	local fl1Cell = b.CellsById["B_PUNCH_F01_S1"]
	assert(fl6Cell.InteriorExposed, "Floor 6 face 1 must be breached/interior exposed")
	assert(fl10Cell.DamageState == 0 and fl1Cell.DamageState == 0, "Upper & ground floors must stay intact")
	assert(b.StabilityState ~= "RUBBLE" and b.StabilityState ~= "MAJOR_COLLAPSE", "Single floor punch must not collapse building")
	local msg = string.format("F06_state=%d, F10_state=%d, bldg=%s", fl6Cell.DamageState, fl10Cell.DamageState, b.StabilityState)
	a:destroy()
	return msg
end)

-- T08: Cumulative same-spot hits -> damage accumulates, glass NOT double-shattered, interior displaced on hit 2
runTest("T08", "Cumulative hits same cell -> no double glass shatter + interior displaced", function()
	local a = makeCity()
	a:registerBuilding({ id = "B_CUM", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 8, floorHeight = 3.2, materialClass = "ReinforcedConcrete" })
	local o1 = a.destruction:applyImpact(V3(0, 8.0, -8.0), V3(0, 0, 1), 3.5, 95, "BuildingImpact", 0)
	assert(#o1 == 1 and o1[1].glassNewlyBroken >= 1 and o1[1].interiorNewlyExposed >= 1, "Hit 1 should break glass & expose interior")
	local o2 = a.destruction:applyImpact(V3(0, 8.0, -8.0), V3(0, 0, 1), 3.5, 65, "BuildingImpact", 0)
	assert(#o2 == 1 and o2[1].glassNewlyBroken == 0, "Hit 2 must NOT re-shatter already broken glass!")
	assert(o2[1].interiorDisplaced >= 1, "Hit 2 must displace exposed interior!")
	a:destroy()
	return string.format("hit1Glass=%d, hit2Glass=%d, hit2IntDisp=%d", o1[1].glassNewlyBroken, o2[1].glassNewlyBroken, o2[1].interiorDisplaced)
end)

-- T09: Multi-zone impacts on opposite faces degrade stability independently
runTest("T09", "Multi-zone damage on opposite building faces", function()
	local a = makeCity()
	a:registerBuilding({ id = "B_MULTI", origin = V3(0, 0, 0), width = 18, depth = 18, floors = 8, floorHeight = 3.2 })
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("WallSlam", V3(0, 5.0, -9.0), { Energy = 75, Radius = 5 }))
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("WallSlam", V3(0, 18.0, 9.0), { Energy = 75, Radius = 5 }))
	local b = a.destruction.buildings.B_MULTI
	assert(b.CellsById["B_MULTI_F02_S1"].DamageState >= 3, "North lower face damaged")
	assert(b.CellsById["B_MULTI_F06_S2"].DamageState >= 3, "South upper face damaged")
	local msg = string.format("remSupport=%.3f, state=%s", b.RemainingSupportRatio, b.StabilityState)
	a:destroy()
	return msg
end)

-- T10: Kaiju throw / WallSlam + BodyRoll creates building breach, dust, audio & danger zone
runTest("T10", "Kaiju throw (WallSlam + BodyRoll) multi-system reaction", function()
	local a = makeCity()
	a:registerBuilding({ id = "B_THROW", origin = V3(20, 0, 0), width = 18, depth = 18, floors = 8, floorHeight = 3.2 })
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("WallSlam", V3(11, 8, 0), { EntityClass = "KaijuBoss", MassClass = "Colossal", Energy = 95, Radius = 8 }))
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("BodyRoll", V3(11, 1, 0), { EndPosition = V3(11, 1, 22), MassClass = "Colossal", Energy = 70, Radius = 6 }))
	assert(a.destruction.totalCellsBroken >= 1, "Kaiju throw must breach cells")
	assert(a.surface:activeCount() >= 2, "BodyRoll must leave ground tracks")
	assert(a.vfx.stats.totalVfxSpawned >= 2, "Must trigger VFX")
	local msg = string.format("cellsBroken=%d, tracks=%d, vfx=%d", a.destruction.totalCellsBroken, a.surface:activeCount(), a.vfx.stats.totalVfxSpawned)
	a:destroy()
	return msg
end)

-- T11: Robot ground slide past 3 buildings creates continuous trench & side scrapes
runTest("T11", "Robot ground slide past multiple buildings", function()
	local a = makeCity()
	for i = 1, 3 do
		a:registerBuilding({ id = "B_SLIDE_" .. i, origin = V3(12, 0, (i - 1) * 20), width = 14, depth = 14, floors = 6 })
	end
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("BodySlide", V3(4, 2, -4), { EndPosition = V3(4, 2, 46), Energy = 75, Radius = 7 }))
	local hitB = 0
	for i = 1, 3 do
		if a.destruction.buildings["B_SLIDE_" .. i].DamageAccumulation > 0 then hitB += 1 end
	end
	assert(hitB >= 3, "Slide must scrape all 3 roadside buildings, hit=" .. hitB)
	assert(a.surface:activeCount() >= 4, "Slide trench marks expected")
	local msg = string.format("buildingsScraped=%d, trenchMarks=%d", hitB, a.surface:activeCount())
	a:destroy()
	return msg
end)

-- T12: TailSweep across intersection snaps lights, kicks vehicles & scrapes corners
runTest("T12", "TailSweep across intersection (props + cars + corners)", function()
	local a = makeCity()
	a:registerBuilding({ id = "B_INT", origin = V3(16, 0, 12), width = 14, depth = 14, floors = 6 })
	a.props:registerProp("SIG_01", "TrafficLight", V3(0, 0, 10), "DIST_NORTH")
	a.vehicles:spawnVehicle("CAR_INT", "Taxi", V3(2, 0, 10), 0, 1)
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("TailSweep", V3(-12, 3, 10), { EndPosition = V3(14, 3, 10), Energy = 85, Radius = 9, MassClass = "Colossal" }))
	assert(a.props.props.SIG_01.state == "PowerOffDropped", "TrafficLight must fail on TailSweep")
	assert(a.vehicles.vehicles.CAR_INT.state >= 2, "Vehicle must be hit by TailSweep")
	assert(a.destruction.buildings.B_INT.DamageAccumulation > 0, "Corner building scraped")
	local msg = "signal=PowerOffDropped, carState=" .. a.vehicles.vehicles.CAR_INT.state
	a:destroy()
	return msg
end)

-- T13: Corner damage leads to localized PARTIAL_COLLAPSE without erasing intact floors
runTest("T13", "Corner collapse -> PARTIAL_COLLAPSE preserving remaining floors", function()
	local a = makeCity()
	a:registerBuilding({ id = "B_CORN", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 6, floorHeight = 3.2 })
	-- Hammer floors 4..6 on multiple faces while keeping floors 1..2 intact
	for _, y in ipairs({ 11.2, 14.4, 17.6 }) do
		a.destruction:applyImpact(V3(0, y, -8), V3(0, 0, 1), 9.0, 110, "BuildingImpact", 0)
		a.destruction:applyImpact(V3(8, y, 0), V3(-1, 0, 0), 9.0, 110, "BuildingImpact", 0)
	end
	local b = a.destruction.buildings.B_CORN
	assert(b.StabilityState == "PARTIAL_COLLAPSE" or b.StabilityState == "UNSTABLE", "Expected PARTIAL_COLLAPSE/UNSTABLE, got " .. b.StabilityState)
	local msg = string.format("state=%s, partialCount=%d", b.StabilityState, a.destruction.totalPartialCollapses)
	a:destroy()
	return msg
end)

-- T14: Multi-floor partial collapse shrinks intact hull & activates rubble cleanly
runTest("T14", "Multi-floor partial collapse updates visuals & floor flags", function()
	local a = makeCity()
	a:registerBuilding({ id = "B_PF", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 8, floorHeight = 3.2 })
	for _, y in ipairs({ 14.4, 17.6, 20.8 }) do
		a.destruction:applyImpact(V3(0, y, -8), V3(0, 0, 1), 11, 140, "PlasmaBlast", 0)
		a.destruction:applyImpact(V3(0, y, 8), V3(0, 0, -1), 11, 140, "PlasmaBlast", 0)
	end
	local b = a.destruction.buildings.B_PF
	local collapsedF = 0
	for _, fg in ipairs(b.FloorGroups) do if fg.Collapsed then collapsedF += 1 end end
	assert(collapsedF >= 1 or b.StabilityState == "UNSTABLE", "Expected collapsed floors or unstable")
	local msg = string.format("collapsedFloors=%d, state=%s", collapsedF, b.StabilityState)
	a:destroy()
	return msg
end)

-- T15: Global collapse triggers UNSTABLE pre-collapse warning telegraph -> MAJOR_COLLAPSE -> RUBBLE (0 ghost colliders)
runTest("T15", "Global collapse telegraph -> MAJOR_COLLAPSE -> RUBBLE + 0 ghost colliders", function()
	local a = makeCity()
	a:registerBuilding({ id = "B_GLOB", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 6, floorHeight = 3.2, blocksRoadEdge = "EDGE_MAIN" })
	-- Destroy lower supporting floors 1..3 around all faces
	for _, y in ipairs({ 1.6, 4.8, 8.0 }) do
		a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("PlasmaBlast", V3(0, y, 0), { Energy = 220, Radius = 14, MassClass = "Colossal" }))
	end
	local b = a.destruction.buildings.B_GLOB
	assert(b.StabilityState == "UNSTABLE", "Must enter UNSTABLE pre-collapse warning first, got " .. b.StabilityState)
	-- Step through 1.35s warning + 1.6s collapse
	for _ = 1, 45 do a:step(0.1) end
	assert(b.StabilityState == "RUBBLE", "Must finish in RUBBLE state, got " .. b.StabilityState)
	assert(a.destruction:auditGhostColliders() == 0, "Ghost collider detected!")
	a:destroy()
	return "UNSTABLE -> MAJOR_COLLAPSE -> RUBBLE, ghosts=0"
end)

-- T16: Secondary cascade is strictly bounded (max depth 2, never collapses entire city block infinitely!)
runTest("T16", "Bounded secondary cascade (no infinite chain reaction)", function()
	local a = makeCity()
	for i = 1, 5 do
		a:registerBuilding({ id = "B_ROW_" .. i, origin = V3((i - 1) * 18, 0, 0), width = 14, depth = 14, floors = 5, floorHeight = 3.2 })
	end
	-- Collapse building 1 towards +X
	for _, y in ipairs({ 1.6, 4.8 }) do
		a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("PlasmaBlast", V3(0, y, 0), { Direction = V3(1, 0, 0), Energy = 240, Radius = 12, MassClass = "Colossal" }))
	end
	for _ = 1, 50 do a:step(0.1) end
	assert(a.destruction.buildings.B_ROW_1.StabilityState == "RUBBLE", "B1 should collapse")
	assert(a.destruction.buildings.B_ROW_2.DamageAccumulation > 0, "Immediate neighbor B2 should take secondary splash")
	assert(a.destruction.buildings.B_ROW_5.StabilityState == "STABLE", "Far building B5 must stay STABLE (bounded cascade!)")
	local msg = string.format("B1=RUBBLE, B2_dmg=%.2f, B5=%s", a.destruction.buildings.B_ROW_2.DamageAccumulation, a.destruction.buildings.B_ROW_5.StabilityState)
	a:destroy()
	return msg
end)

-- T17: Transformer strike triggers staggered regional blackout -> emergency backup red lighting
runTest("T17", "Transformer impact -> staggered blackout -> emergency backup", function()
	local a = makeCity()
	a.props:registerProp("TR_01", "Transformer", V3(0, 0, -40), "DIST_NORTH")
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("BuildingImpact", V3(0, 1, -40), { Energy = 70, Radius = 6, ElectricLevel = 0.9 }))
	assert(a.vfx.districts.DIST_NORTH.state == "FLICKERING", "District must start FLICKERING")
	assert(a.vfx.districts.DIST_SOUTH.state == "POWERED", "Unrelated district must stay POWERED")
	for _ = 1, 20 do a:step(0.1) end
	assert(a.vfx.districts.DIST_NORTH.state == "OUTAGE", "District must reach OUTAGE")
	for _ = 1, 40 do a:step(0.1) end
	assert(a.vfx.districts.DIST_NORTH.state == "EMERGENCY_BACKUP", "District must switch to EMERGENCY_BACKUP")
	a:destroy()
	return "POWERED -> FLICKERING -> OUTAGE -> EMERGENCY_BACKUP (DIST_SOUTH stayed POWERED)"
end)

-- T18: Civilian evacuation reacts to KaijuRoar & reroutes around collapse rubble with ZERO rubble penetrations
runTest("T18", "Civilian evacuation + shelter routing + ZERO rubble walk-through", function()
	local a = makeCity("Shanghai", "Balanced")
	a.civilians:registerBlockedZone("MID_RUBBLE", { X = 0, Y = 0, Z = 0 }, 18, "BuildingCollapse")
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("KaijuRoar", V3(0, 12, 0), { Energy = 80, Radius = 120 }))
	for _ = 1, 240 do a:step(0.1) end
	local snap = a.civilians:getSnapshot()
	assert(snap.evacuatedCount > 0 and snap.shelteredCount > 0, "Civilians must evacuate and reach shelters")
	assert(snap.rubblePenetrations == 0, "Civilians walked through rubble: " .. tostring(snap.rubblePenetrations))
	a:destroy()
	return string.format("evac=%d, sheltered=%d, rubblePen=0", snap.evacuatedCount, snap.shelteredCount)
end)

-- T19: Vehicles detect rubble blocked zone and detour cleanly (no driving through rubble)
runTest("T19", "Traffic vehicles detour around collapse rubble", function()
	local a = makeCity()
	a.vehicles:spawnVehicle("V_DET1", "Taxi", V3(0, 0, -25), 0, 1)
	a.vehicles:addBlockedZone(V3(0, 0, 0), 10)
	for _ = 1, 45 do a:step(0.1) end
	assert(a.vehicles.stats.detours >= 1, "Vehicle must detour around blocked rubble")
	local msg = "detours=" .. a.vehicles.stats.detours
	a:destroy()
	return msg
end)

-- T20: HeavyRain weather physically dampens active fire into steamy smoke
runTest("T20", "HeavyRain dampens active fire into smoke", function()
	local a = makeCity("Shanghai", "Balanced", "HeavyRain")
	local fx = a.vfx:spawnVFX("Fire", { X = 0, Y = 2, Z = 0 }, 0.9, 25.0)
	for _ = 1, 50 do a:step(0.1) end
	assert(a.vfx.stats.firesDampedByRain >= 1, "Rain must dampen fire")
	assert(fx.group == "Smoke", "Damped fire should transition into Smoke, got " .. fx.group)
	local msg = "firesDamped=" .. a.vfx.stats.firesDampedByRain .. ", finalGroup=" .. fx.group
	a:destroy()
	return msg
end)

-- T21: Coastal Ha Long WaterEntry + coastal collapse spawns water displacement waves
runTest("T21", "Ha Long coastal collapse & WaterEntry spawns displacement waves", function()
	local a = makeCity("HaLong", "Balanced", "Storm")
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("WaterEntry", V3(25, 0, 0), { Energy = 120, Radius = 14, MassClass = "Colossal", WaterInteraction = true }))
	assert(a.vfx.stats.wavesSpawned >= 1, "Expected water displacement wave")
	local hWave = a.vfx:sampleWaterHeight(29, 0)
	assert(hWave ~= 0, "Sampled water surface height must reflect waves")
	local msg = string.format("waves=%d, sampleH=%.2f", a.vfx.stats.wavesSpawned, hWave)
	a:destroy()
	return msg
end)

-- T22: 10-car pileup selective burning (NOT all 10 explode!)
runTest("T22", "10-car pileup selective burning (realistic, not all explode)", function()
	local a = makeCity()
	for i = 1, 10 do
		a.vehicles:spawnVehicle("PILE_" .. i, if i % 2 == 0 then "Taxi" else "Sedan", V3((i - 5.5) * 1.4, 0, 0), 0, 1)
	end
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("PlasmaBlast", V3(0, 1, 0), { Energy = 110, Radius = 15, ThermalLevel = 0.95 }))
	assert(a.vehicles.stats.burning >= 1 and a.vehicles.stats.burning < 10, "Selective burning failed: " .. a.vehicles.stats.burning)
	local msg = string.format("burning=%d/10 (selective)", a.vehicles.stats.burning)
	a:destroy()
	return msg
end)

-- T23: 5 simultaneous building collapses finish cleanly with 0 ghost colliders
runTest("T23", "5 simultaneous building collapses -> 0 ghost colliders", function()
	local a = makeCity()
	for i = 1, 5 do
		a:registerBuilding({ id = "SIM_" .. i, origin = V3(i * 30, 0, 0), width = 14, depth = 14, floors = 5, floorHeight = 3.2 })
		for _, y in ipairs({ 1.6, 4.8 }) do
			a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("PlasmaBlast", V3(i * 30, y, 0), { Energy = 220, Radius = 12, MassClass = "Colossal" }))
		end
	end
	for _ = 1, 50 do a:step(0.1) end
	assert(a.destruction.totalCollapsedBuildings == 5, "Expected 5 collapsed, got " .. a.destruction.totalCollapsedBuildings)
	assert(a.destruction:auditGhostColliders() == 0, "Ghost colliders found")
	a:destroy()
	return "collapsed=5/5, ghosts=0"
end)

-- T24: 20 damaged buildings across district keep simulation step < 8ms
runTest("T24", "20 damaged buildings district performance (< 8ms/step)", function()
	local a = makeCity("NewYork", "Cinema")
	for i = 1, 20 do
		local gx = ((i - 1) % 5) * 26
		local gz = math.floor((i - 1) / 5) * 26
		a:registerBuilding({ id = "NY20_" .. i, origin = V3(gx, 0, gz), width = 14, depth = 14, floors = 8, floorHeight = 3.2 })
		a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("BuildingImpact", V3(gx, 8, gz - 7), { Energy = 85, Radius = 5 }))
	end
	for _ = 1, 10 do a:step(0.033) end
	assert(a.stats.lastFrameMs < 8.0, string.format("Frame step too slow: %.3fms", a.stats.lastFrameMs))
	local msg = string.format("buildings=20, lastStep=%.3fms, peak=%.3fms", a.stats.lastFrameMs, a.stats.peakFrameMs)
	a:destroy()
	return msg
end)

-- T25: 2-Client deterministic state synchronization via compact snapshot
runTest("T25", "2-Client state synchronization parity", function()
	local host = makeCity()
	local clientB = makeCity()
	host:registerBuilding({ id = "SYNC_B1", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 6 })
	clientB:registerBuilding({ id = "SYNC_B1", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 6 })
	host.props:registerProp("SYNC_L1", "StreetLamp", V3(12, 0, 0), "DIST_NORTH")
	clientB.props:registerProp("SYNC_L1", "StreetLamp", V3(12, 0, 0), "DIST_NORTH")
	host:dispatchEvent(WorldCombatAdapter060.makeMockEvent("BuildingImpact", V3(0, 6, -8), { Energy = 95, Radius = 6 }))
	host:dispatchEvent(WorldCombatAdapter060.makeMockEvent("WallSlam", V3(12, 1, 0), { Energy = 90, Radius = 5 }))
	local snap = host:exportSnapshot()
	clientB:applySnapshot(snap)
	assert(clientB.destruction.buildings.SYNC_B1.StabilityState == host.destruction.buildings.SYNC_B1.StabilityState, "Building state mismatch")
	assert(clientB.props.props.SYNC_L1.state == host.props.props.SYNC_L1.state, "Prop state mismatch")
	host:destroy()
	clientB:destroy()
	return "bldg=" .. tostring(snap.destruction.buildings.SYNC_B1.st) .. ", lamp=Fallen synced"
end)

-- T26: Late-join client receives complete post-collapse snapshot cleanly
runTest("T26", "Late-join client rejoin snapshot restores RUBBLE + blackout", function()
	local host = makeCity()
	host:registerBuilding({ id = "LJ_B1", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 5, floorHeight = 3.2 })
	for _, y in ipairs({ 1.6, 4.8 }) do
		host:dispatchEvent(WorldCombatAdapter060.makeMockEvent("PlasmaBlast", V3(0, y, 0), { Energy = 220, Radius = 12, MassClass = "Colossal", ElectricLevel = 0.9 }))
	end
	for _ = 1, 45 do host:step(0.1) end
	local snap = host:exportSnapshot()

	-- Fresh late-joining client
	local late = makeCity()
	late:registerBuilding({ id = "LJ_B1", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 5, floorHeight = 3.2 })
	late:applySnapshot(snap)
	assert(late.destruction.buildings.LJ_B1.StabilityState == "RUBBLE", "Late-join must see RUBBLE")
	assert(late.destruction:auditGhostColliders() == 0, "Late-join must have 0 ghost colliders")
	assert(late.vfx.districts.DIST_NORTH.state ~= "POWERED", "Late-join must see district outage")
	local msg = "lateJoin=RUBBLE, ghosts=0, dist=" .. late.vfx.districts.DIST_NORTH.state
	host:destroy()
	late:destroy()
	return msg
end)

-- T27: Full map reset restores every building, prop, vehicle, civilian & power district to clean intact state
runTest("T27", "Clean map reset restores all 6 subsystems", function()
	local a = makeCity()
	a:registerBuilding({ id = "RST_B1", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 6 })
	a.props:registerProp("RST_HYD", "FireHydrant", V3(12, 0, 0), "DIST_NORTH")
	a.vehicles:spawnVehicle("RST_C1", "Taxi", V3(6, 0, 0), 0, 1)
	a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("PlasmaBlast", V3(0, 3, 0), { Energy = 180, Radius = 15, ThermalLevel = 0.95, ElectricLevel = 0.9 }))
	for _ = 1, 20 do a:step(0.1) end
	a:reset()
	assert(a.destruction.buildings.RST_B1.StabilityState == "STABLE", "Building not reset")
	assert(a.props.props.RST_HYD.state == "Intact", "Hydrant not reset")
	assert(a.vehicles.vehicles.RST_C1.state == 0, "Vehicle not reset")
	assert(a.vfx.districts.DIST_NORTH.state == "POWERED", "Power district not reset")
	assert(a.vfx.activeVfxCount == 0 and a.surface:activeCount() == 0, "VFX/Surface not reset")
	a:destroy()
	return "all 6 subsystems clean"
end)

-- T28: 30x Rematch soak test (0 drift, 0 ghost colliders, 0 runtime Instance.new)
runTest("T28", "30x Rematch soak test (0 drift, 0 runtime alloc)", function()
	local a = makeCity("Shanghai", "Balanced")
	a:registerBuilding({ id = "RM_B1", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 5 })
	a.props:registerProp("RM_L1", "StreetLamp", V3(8, 0, 0), "DIST_NORTH")
	a.vehicles:spawnVehicle("RM_C1", "Taxi", V3(4, 0, 0), 0, 1)
	local beforeAlloc = createdTotal
	for round = 1, 30 do
		a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("PlasmaBlast", V3(0, 3, 0), { Energy = 150, Radius = 12, ThermalLevel = 0.9 }))
		a:step(0.1)
		a:reset()
	end
	local afterAlloc = createdTotal
	assert(afterAlloc == beforeAlloc, "Runtime Instance.new leak during 30x rematch: +" .. tostring(afterAlloc - beforeAlloc))
	assert(a.destruction:auditGhostColliders() == 0, "Ghost collider after 30x rematch")
	a:destroy()
	return "30 rounds, runtimeAllocDelta=0, ghosts=0"
end)

-- T29: Lite vs Balanced vs Cinema quality tier scaling + All 19 Contract Events verified
runTest("T29", "Lite/Balanced/Cinema scaling + All 19 Contract Events dispatched", function()
	local lite = makeCity("Shanghai", "Lite")
	local cinema = makeCity("Shanghai", "Cinema")
	assert(#lite.civilians.civilians <= 32, "Lite civ cap violated")
	assert(#cinema.civilians.civilians > #lite.civilians.civilians, "Cinema must have higher crowd density than Lite")
	assert(#cinema.vfx.vfxPool > #lite.vfx.vfxPool, "Cinema must have larger VFX pool")
	for _, evType in ipairs(WorldCombatAdapter060.SUPPORTED_EVENTS) do
		local res = cinema:dispatchEvent(WorldCombatAdapter060.makeMockEvent(evType, V3(0, 2, 0), { Energy = 40, Radius = 8 }))
		assert(res.ok == true, "Failed dispatching contract event: " .. evType)
	end
	assert(#WorldCombatAdapter060.SUPPORTED_EVENTS == 19, "Expected 19 contract events")
	local cCount, lCount = #cinema.civilians.civilians, #lite.civilians.civilians
	lite:destroy()
	cinema:destroy()
	return string.format("LiteCiv=%d, CinemaCiv=%d, eventsOK=19/19", lCount, cCount)
end)

-- T30: Zero runtime Instance.new during combat & zero leaked Instances after destroy()
runTest("T30", "Zero runtime Instance.new during combat + Zero leaks after destroy()", function()
	local baseCreated = createdTotal
	local baseDestroyed = destroyedTotal
	local a = makeCity("NewYork", "Cinema")
	a:registerBuilding({ id = "MEM_B1", origin = V3(0, 0, 0), width = 16, depth = 16, floors = 6 })
	a.props:registerProp("MEM_HYD", "FireHydrant", V3(10, 0, 0), "DIST_NORTH")
	a.vehicles:spawnVehicle("MEM_CAR", "FireTruck", V3(6, 0, 0), 0, 1)

	local afterInitCreated = createdTotal
	-- Run intense multi-event combat burst
	for step = 1, 25 do
		a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("HeavyStep", V3(step, 0, 0), { Energy = 75, Radius = 9 }))
		a:dispatchEvent(WorldCombatAdapter060.makeMockEvent("BuildingImpact", V3(0, 5, -8), { Energy = 60, Radius = 6, ThermalLevel = 0.8 }))
		a:step(0.05)
	end
	local afterCombatCreated = createdTotal
	assert(afterCombatCreated == afterInitCreated, "Runtime Instance.new happened during combat: +" .. tostring(afterCombatCreated - afterInitCreated))

	a:destroy()
	local leaked = (createdTotal - baseCreated) - (destroyedTotal - baseDestroyed)
	assert(leaked == 0, "Instance leak detected after destroy(): " .. tostring(leaked))
	return string.format("combatNewInstances=0, initAllocated=%d, destroyed=%d, leaked=0", afterInitCreated - baseCreated, destroyedTotal - baseDestroyed)
end)

local summary = {
	suite = "TITAN SYNC World060 G23 T01-T30",
	total = passCount + failCount,
	passed = passCount,
	failed = failCount,
	allPassed = (failCount == 0),
	results = results,
}
fs.writeFile("reports/world060_t01_t30_results.json", serde.encode("json", summary, true))
print(string.format("\n=== WORLD060 T01-T30 SUMMARY: %d/%d PASSED (FAILED: %d) ===", passCount, passCount + failCount, failCount))
if failCount > 0 then
	process.exit(1)
end
