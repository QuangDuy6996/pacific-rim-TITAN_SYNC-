--!strict
-- tests/world070_master_suite.luau
-- TITAN SYNC ALPHA 0.7.0 — COMPREHENSIVE MASTER VERIFICATION, STRESS & CLI BENCHMARK SUITE
-- Run via Lune: lune run tests/world070_master_suite
-- Tests ALL Alpha 0.7.0 PHẦN 6–20 criteria (W70_01..W70_15) + writes reports/world070_benchmark.json

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")

-- === Minimal High-Accuracy Roblox Runtime Mock with Runtime Allocation & Leak Tracking ===
local allocTotal, destroyTotal, trackRuntime, runtimeAlloc = 0, 0, false, 0

local Vector3 = {}
Vector3.__index = Vector3
function Vector3.new(x: number?, y: number?, z: number?)
	local vx, vy, vz = x or 0, y or 0, z or 0
	local mag = math.sqrt(vx * vx + vy * vy + vz * vz)
	local v: any = { X = vx, Y = vy, Z = vz, Magnitude = mag }
	return setmetatable(v, {
		__index = function(t, k)
			if k == "Unit" then
				local m = rawget(t, "Magnitude")
				if m > 1e-6 then return Vector3.new(rawget(t, "X") / m, rawget(t, "Y") / m, rawget(t, "Z") / m) end
				return Vector3.new(0, 0, 0)
			end
			return Vector3[k]
		end,
		__add = Vector3.__add,
		__sub = Vector3.__sub,
		__unm = Vector3.__unm,
		__mul = Vector3.__mul,
	})
end
Vector3.zero = Vector3.new(0, 0, 0)
function Vector3.__add(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
function Vector3.__sub(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
function Vector3.__unm(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
function Vector3.__mul(a, b)
	if type(a) == "number" then return Vector3.new(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end

local CFrame = {}
CFrame.__index = CFrame
function CFrame.new(x: any, y: any, z: any)
	if type(x) == "table" and x.X then
		return setmetatable({ Position = Vector3.new(x.X, x.Y, x.Z), X = x.X, Y = x.Y, Z = x.Z }, CFrame)
	end
	return setmetatable({ Position = Vector3.new(x or 0, y or 0, z or 0), X = x or 0, Y = y or 0, Z = z or 0 }, CFrame)
end
function CFrame.Angles(rx, ry, rz) return CFrame.new(0, 0, 0) end
function CFrame.__mul(a, b) return CFrame.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end

local Color3 = {}
function Color3.fromRGB(r, g, b) return { R = (r or 0) / 255, G = (g or 0) / 255, B = (b or 0) / 255 } end
function Color3.new(r, g, b) return { R = r or 0, G = g or 0, B = b or 0 } end

local Enum = setmetatable({}, {
	__index = function(_, k)
		return setmetatable({}, { __index = function(_, v) return k .. "." .. v end })
	end,
})

local function makeInst(cls: string)
	allocTotal += 1
	if trackRuntime then runtimeAlloc += 1 end
	local obj: any = {
		ClassName = cls,
		Name = cls,
		_children = {},
		_parent = nil,
		_destroyed = false,
		Position = Vector3.zero,
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(0, 0, 0),
		Color = Color3.fromRGB(200, 200, 200),
		Transparency = 0,
		LocalTransparencyModifier = 0,
		Anchored = true,
		CanCollide = true,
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

local Instance = { new = makeInst }
local LightingMock: any = makeInst("Lighting")
local WorkspaceMock: any = makeInst("Workspace")
local gameMock: any = {
	GetService = function(_, name)
		if name == "Lighting" then return LightingMock end
		return WorkspaceMock
	end,
}

-- Dynamic sandbox module loader supporting script.Parent sibling require()
local loadedCache: { [string]: any } = {}
local function loadModule(path: string, parentDir: string): any
	if loadedCache[path] then return loadedCache[path] end
	local src = fs.readFile(path)
	local env: any = setmetatable({
		Vector3 = Vector3,
		CFrame = CFrame,
		Color3 = Color3,
		Enum = Enum,
		Instance = Instance,
		game = gameMock,
		workspace = WorkspaceMock,
		script = {
			Parent = setmetatable({}, {
				__index = function(_, childName)
					return { __modPath = parentDir .. "/" .. childName .. ".luau", __parentDir = parentDir }
				end,
			}),
		},
		require = function(target: any)
			if type(target) == "table" and target.__modPath then
				return loadModule(target.__modPath, target.__parentDir)
			end
			error("Unsupported require target: " .. tostring(target))
		end,
	}, { __index = _G })
	local fn = luau.load(luau.compile(src), { debugName = path, environment = env })
	local res = fn()
	loadedCache[path] = res
	return res
end

local StreetCatalog = loadModule("src/shared/StreetAssetCatalog070.luau", "src/shared")
local Contract070   = loadModule("src/shared/CityArenaContract070.luau", "src/shared")
local WorldTools    = loadModule("src/shared/WorldTools070.luau", "src/shared")
local Weather070    = loadModule("src/client/WeatherLighting070.luau", "src/client")
local VFX070        = loadModule("src/client/CinematicVFX070.luau", "src/client")
local Adapter070    = loadModule("src/client/WorldCombatAdapter070.luau", "src/client")
local Bathy         = loadModule("src/client/HaLongBathymetry.luau", "src/client")
local OceanEngine   = loadModule("src/client/HaLongOceanEngine.luau", "src/client")
local DropBridge    = loadModule("src/client/HaLongDropFXBridge.luau", "src/client")

-- === Test Harness ===
local passed, failed = 0, 0
local function check(id: string, fn: () -> string)
	local ok, res = pcall(fn)
	if ok then
		passed += 1
		print(string.format("[PASS] %s — %s", id, tostring(res)))
	else
		failed += 1
		print(string.format("[FAIL] %s — %s", id, tostring(res)))
	end
end

local function makeEvent(id: string, pos: any, opts: { [string]: any }?): any
	local o = opts or {}
	return {
		eventId = id,
		timestamp = o.timestamp or 1.0,
		sourceId = o.sourceId or "GipsyDanger",
		targetId = o.targetId or "OtachiBoss",
		position = pos,
		normal = o.normal or Vector3.new(1, 0, 0),
		velocity = o.velocity or Vector3.new(-55, 0, 0),
		direction = o.direction or Vector3.new(-1, 0, 0),
		massClass = o.massClass or "Heavy",
		energyClass = o.energyClass or "Kinetic",
		radius = o.radius or 16,
		material = o.material or "Glass",
		buildingId = o.buildingId,
		zoneId = o.zoneId,
		confirmed = if o.confirmed ~= nil then o.confirmed else true,
	}
end

local function populateStandardShanghai(ad: any)
	local spec = Contract070.get("Shanghai")
	for _, b in ipairs(spec.buildings) do
		ad:registerBuilding({
			id = b.id, cx = b.cx, cz = b.cz, sx = b.sx, sy = b.sy, sz = b.sz,
			materialClass = "GlassCurtain", blocksRoadEdge = b.blocksRoadEdge,
		})
	end
	for i = 1, 18 do
		local x = if i <= 6 then -29 elseif i <= 12 then 29 else -96
		ad:registerVehicle("SH_Veh_" .. i, x, -90 + i * 11, 0, if i % 2 == 0 then 1 else -1, 14)
	end
	ad:registerProp("SH_Lamp_1", "StreetLamp", -35, 28)
	ad:registerProp("SH_Tree_1", "Tree", -34, 34)
	ad:registerProp("SH_Overpass_1", "Overpass", 0, -14, "SH_E_CentralMid")
	ad:registerProp("SH_Bill_1", "Billboard", -39, 28)
	ad:registerProp("SH_Hydrant_1", "FireHydrant", -35, 31)
	ad:populateCivilians(36)
end

-- === W70_01: 40-Group StreetAssetCatalog070 Budget & LOD Monotonicity ===
check("W70_01_StreetCatalog40Groups", function()
	local aud = WorldTools.auditStreetCatalog(StreetCatalog)
	assert(aud.ok and aud.assetCount == 40, "Catalog audit failed: count=" .. tostring(aud.assetCount))
	assert(aud.maxLod0 <= 10000, "LOD0 exceeded 10k: " .. tostring(aud.maxLod0))
	return string.format("40/40 street groups valid, maxLOD0=%d tris (<=10k), monotonic LOD0>=LOD1>=LOD2", aud.maxLod0)
end)

-- === W70_02: Seeded Procedural City Generator Determinism & 0 Overlaps ===
check("W70_02_SeededCityGenerator", function()
	local s1 = WorldTools.generateCityBySeed(7001, "Shanghai")
	local s1b = WorldTools.generateCityBySeed(7001, "Shanghai")
	assert(#s1.blocks == #s1b.blocks and s1.blocks[1].sy == s1b.blocks[1].sy, "Seed generator not deterministic!")
	for _, seed in ipairs({ 7001, 7002, 7003, 7004, 7005 }) do
		for _, city in ipairs({ "Shanghai", "NewYork" }) do
			local g = WorldTools.generateCityBySeed(seed, city :: any)
			local ov = WorldTools.checkBuildingOverlaps(g.blocks)
			assert(#ov == 0, "Seed overlap in " .. city .. ":" .. tostring(seed))
			assert(g.avenueWidth == 76 and g.loopWidth == 38, "Road width invariant broken")
		end
	end
	return "5 seeds x 2 cities deterministic, 0 AABB overlaps, 76u avenue & 38u loops preserved"
end)

-- === W70_03: WorldTools070 Boss Path, Open-Sky Drops, Overlaps, Occlusion & 4x4 Density Map ===
check("W70_03_WorldToolsAuditsAll3Maps", function()
	local summary = {}
	for _, m in ipairs({ "Shanghai", "NewYork", "HaLong" }) do
		local bNav = WorldTools.auditBossNavigation(Contract070, m :: any)
		assert(bNav.ok, m .. " boss nav failed: " .. table.concat(bNav.failedChecks, ","))
		local sp = WorldTools.auditSpawnsAndDrops(Contract070, m :: any)
		assert(sp.ok, m .. " drops failed: " .. table.concat(sp.errors, ","))
		local ov = WorldTools.checkBuildingOverlaps(Contract070.get(m :: any).buildings)
		assert(#ov == 0, m .. " building overlaps: " .. table.concat(ov, ","))
		local dens = WorldTools.computeDensityAndDestructionMap(Contract070, m :: any, nil)
		assert(#dens.sectors == 16, "Expected 4x4=16 sectors")
		table.insert(summary, string.format("%s(drops=%d,intact=%d,detour=%d,bldgs=%d,dens=%.1f%%)",
			m, sp.checked, bNav.intactPathLen, bNav.detourPathLen, dens.totalBuildings, dens.densityRatio * 100))
	end
	local occ = WorldTools.checkCameraOcclusionRisk(Contract070, "Shanghai", -72, 34, 0, 28)
	assert(occ.occluded and #occ.blockers >= 1, "Occlusion checker failed to detect wall-pin blocker")
	return table.concat(summary, " | ") .. " | wallPinRiskDetected=" .. occ.blockers[1]
end)

-- === W70_04: WeatherLighting070 All 10 Presets Verified (Never Black Blobs, Fog Capped) ===
check("W70_04_Weather10PresetsReadability", function()
	assert(#Weather070.PRESET_ORDER == 10, "Expected 10 presets")
	local minAmb, maxFog, minCon = 999, 0, 999
	for _, id in ipairs(Weather070.PRESET_ORDER) do
		local cfg = Weather070.apply(id, "Cinema", 0)
		local avgAmb = (cfg.ambient[1] + cfg.ambient[2] + cfg.ambient[3]) / 3
		minAmb = math.min(minAmb, avgAmb)
		maxFog = math.max(maxFog, cfg.atmosphereDensity)
		minCon = math.min(minCon, cfg.silhouetteContrastRatio)
		assert(avgAmb >= 85, id .. " ambient too dark (black blob risk)")
		assert(cfg.atmosphereDensity <= 0.44, id .. " fog too dense")
		assert(cfg.silhouetteContrastRatio >= 4.2, id .. " silhouette contrast too low")
	end
	return string.format("10/10 presets PASS (minAmbient=%.1f>=85, maxFog=%.2f<=0.44, minContrast=%.1f>=4.2)", minAmb, maxFog, minCon)
end)

-- === W70_05: CinematicVFX070 All 20 Types + Material-Specific Routing + 0 Runtime Alloc ===
check("W70_05_CinematicVFX20TypesMaterialRouting", function()
	assert(#VFX070.ALL_20_TYPES == 20, "Expected 20 VFX types")
	local vfx = VFX070.new({ parent = WorkspaceMock, quality = "Cinema" })
	trackRuntime = true; runtimeAlloc = 0
	for i, kind in ipairs(VFX070.ALL_20_TYPES) do
		vfx:spawn(kind, Vector3.new(i * 4, 3, 10), Vector3.new(0, 1, 0), 1.2, 1)
	end
	for _, mat in ipairs({ "Glass", "Brick", "Metal", "Water", "Asphalt", "Rock", "Wood", "Concrete" }) do
		vfx:spawnForMaterial(mat, Vector3.new(0, 4, 20), Vector3.new(1, 0.3, 0), 1.4)
	end
	assert((vfx.stats.byType.GlassShards or 0) > 0 and (vfx.stats.byType.BrickShards or 0) > 0
		and (vfx.stats.byType.ElectricSparks or 0) > 0 and (vfx.stats.byType.WaterColumn or 0) > 0
		and (vfx.stats.byType.RoadSkidMark or 0) > 0 and (vfx.stats.byType.FallingRock or 0) > 0,
		"Material routing missed specific VFX types")
	vfx:step(0.05, Vector3.new(0, 20, 60))
	local rtAlloc = runtimeAlloc; trackRuntime = false
	local spawned = vfx.stats.spawned
	vfx:destroy()
	assert(rtAlloc == 0, "Runtime Instance.new leaked in VFX: " .. tostring(rtAlloc))
	return string.format("20/20 types + 8 materials routed, spawned=%d, runtimeAlloc=0", spawned)
end)

-- === W70_06: WorldCombatAdapter070 Contract Guards (11 Events, confirmed==false, dedup, throttle, NaN) ===
check("W70_06_Adapter070StrictGuardsAndAllEvents", function()
	local ad = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = "Balanced" })
	populateStandardShanghai(ad)
	-- 1. Unconfirmed throw-start MUST NOT damage building!
	local rUnconf = ad:dispatch("GrappleThrow", makeEvent("EV_UNCONF", Vector3.new(-40, 14, 28), { buildingId = "SH_Blk_CanyonSW", confirmed = false }))
	assert(not rUnconf.ok and rUnconf.reason == "awaiting_confirmed_impact", "Unconfirmed event was not rejected!")
	assert(ad.buildings.SH_Blk_CanyonSW.state == "Intact", "Building damaged on unconfirmed throw-start!")
	-- 2. NaN payload MUST be cleanly rejected!
	local rNaN = ad:dispatch("WallImpact", makeEvent("EV_NAN", Vector3.new(0/0, 10, 28), { buildingId = "SH_Blk_CanyonSW" }))
	assert(not rNaN.ok, "NaN payload was not rejected!")
	-- 3. Confirmed event + duplicate eventId ignored!
	local r1 = ad:dispatch("WallImpact", makeEvent("EV_DUP_1", Vector3.new(-40, 14, 28), { buildingId = "SH_Blk_CanyonSW", timestamp = 1.0 }))
	assert(r1.ok, "Confirmed WallImpact failed")
	local rDup = ad:dispatch("WallImpact", makeEvent("EV_DUP_1", Vector3.new(-40, 14, 28), { buildingId = "SH_Blk_CanyonSW", timestamp = 2.0 }))
	assert(not rDup.ok and rDup.reason == "duplicate_eventId", "Duplicate eventId not rejected: " .. tostring(rDup.reason))
	-- 4. Wall grapple spam rate-limited (< 0.22s)!
	local rSpam = ad:dispatch("WallImpact", makeEvent("EV_SPAM_1", Vector3.new(-40, 14, 28), { buildingId = "SH_Blk_CanyonSW", timestamp = 1.08 }))
	assert(not rSpam.ok and rSpam.reason == "contact_rate_limited", "Rapid wall grapple spam not throttled!")
	-- 5. All 11 supported event types accepted cleanly!
	for idx, evT in ipairs(Adapter070.SUPPORTED_EVENTS) do
		local r = ad:dispatch(evT, makeEvent("EV_ALL_" .. idx, Vector3.new(0, 8, 45), { timestamp = 5.0 + idx * 0.5 }))
		assert(r.ok, "Supported event failed: " .. evT)
	end
	-- 6. Claude CombatWorld.attach legacy bridge dispatchEvent!
	local rLeg = ad:dispatchEvent({ EventType = "WallSlam", EventId = "CLAUDE_BRIDGE_1", Position = Vector3.new(-40, 14, 28), Direction = Vector3.new(-1, 0, 0), Velocity = Vector3.new(-40, 0, 0), Radius = 14 })
	assert(rLeg.ok, "Legacy CombatWorld dispatchEvent bridge failed")
	local acc, unc, dup, thr = ad.stats.eventsAccepted, ad.stats.unconfirmedIgnored, ad.stats.duplicatesIgnored, ad.stats.throttledIgnored
	ad:destroy()
	return string.format("11/11 events + CombatWorld bridge OK (acc=%d, unconfBlk=%d, dupBlk=%d, throttled=%d)", acc, unc, dup, thr)
end)

-- === W70_07: 8-State Multi-Zone Building Progression (No Light-Touch Collapse, Floor Localization) ===
check("W70_07_Building8StateMultiZoneProgression", function()
	local ad = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = "Cinema" })
	populateStandardShanghai(ad)
	local b = ad.buildings.SH_Blk_CanyonSW
	-- Light graze MUST NOT collapse!
	ad:dispatch("BodyCollision", makeEvent("B_LIGHT", Vector3.new(-40, 14, 28), {
		buildingId = "SH_Blk_CanyonSW", massClass = "Light", velocity = Vector3.new(-10, 0, 0), timestamp = 1.0,
	}))
	assert(b.state == "Cracked" and not b.collapsed and b.colliderActive, "Light graze over-damaged building: " .. b.state)
	assert(b.floorHealth[b.floors] == 100, "Top floor damaged by low floor-3 graze!")
	local seenStates: { [string]: boolean } = { Intact = true, [b.state] = true }
	-- Progressive heavy strikes -> Damaged -> Breached -> PartiallyCollapsed -> Unstable -> Collapsed -> Rubble
	for k = 1, 6 do
		ad:dispatch("StructuralImpact", makeEvent("B_HVY_" .. k, Vector3.new(-40, 14, 28), {
			buildingId = "SH_Blk_CanyonSW", massClass = "Colossal", velocity = Vector3.new(-75, 0, 0),
			zoneId = "SupportZone", timestamp = 2.0 + k * 0.5,
		}))
		seenStates[b.state] = true
	end
	assert(b.state == "Unstable", "Expected Unstable before collapse warning, got " .. b.state)
	for _ = 1, 16 do ad:step(0.1); seenStates[b.state] = true end
	assert(seenStates.Collapsed, "Never entered Collapsed transition state!")
	for _ = 1, 20 do ad:step(0.1); seenStates[b.state] = true end
	assert(b.state == "Rubble" and b.collapsed and not b.colliderActive, "Did not reach Rubble w/ collider cleared!")
	assert(ad.blockedEdges.SH_E_CentralMid == true, "Collapsed building did not mark blocked road edge!")
	ad:destroy()
	return "Intact->Cracked->...->Unstable(warning)->Collapsed->Rubble, colliderOff=true, roadEdgeBlocked=true"
end)

-- === W70_08: 8-State Vehicle Deformation, Step Suspension, Selective Fire & Bounded Chain ===
check("W70_08_Vehicle8StateSuspensionSelectiveFire", function()
	local ad = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = "Cinema" })
	local v1 = ad:registerVehicle("V1", 0, 44, 0, 1, 12)
	local v2 = ad:registerVehicle("V2", 4, 44, 0, 1, 12) -- 4u away (depth 1)
	local v3 = ad:registerVehicle("V3", 9, 44, 0, 1, 12) -- 5u from v2 (outside direct hit rad=6; depth 2 MUST stay intact!)
	-- Kinetic footstep compresses suspension, NEVER ignites fire!
	ad:dispatch("HeavyLanding", makeEvent("V_STEP", Vector3.new(0, 0.5, 44), {
		massClass = "Medium", energyClass = "Kinetic", velocity = Vector3.new(0, -25, 0), radius = 3.5, timestamp = 1.0,
	}))
	assert(v1.suspensionCompress > 0 and not v1.onFire, "Step did not compress suspension or wrongly ignited!")
	-- Kinetic heavy kick hits V1 -> bounces into V2 (depth=1), NEVER V3!
	ad:dispatch("GrappleThrow", makeEvent("V_KICK", Vector3.new(0, 1, 44), {
		massClass = "Heavy", energyClass = "Kinetic", velocity = Vector3.new(65, 0, 0), direction = Vector3.new(1, 0, 0), radius = 3.5, timestamp = 2.0,
	}))
	assert(not v1.onFire, "Non-thermal kinetic kick wrongly set car on fire!")
	assert(v2.damage > 0 and v3.damage == 0, string.format("Chain bound failed: v2=%.1f v3=%.1f", v2.damage, v3.damage))
	-- Thermal blast pushes V1 to Wrecked/Carcass & ignites fire selectively!
	ad:dispatch("FacadeBreach", makeEvent("V_THERM", Vector3.new(v1.x, 1, v1.z), {
		massClass = "Colossal", energyClass = "Thermal", velocity = Vector3.new(80, 0, 0), radius = 4.0, timestamp = 3.0,
	}))
	assert(v1.onFire and (v1.state == "Wrecked" or v1.state == "Carcass"), "Thermal heavy hit failed: " .. v1.state)
	local sComp, v2Dmg, fState = v1.suspensionCompress, v2.damage, v1.state
	ad:destroy()
	return string.format("suspension=%.2f, boundedChain(v2=%.0f,v3=0), selectiveFire=true, finalState=%s", sComp, v2Dmg, fState)
end)

-- === W70_09: All 5 Small Prop Types (Lamp, Tree, Overpass, Billboard, FireHydrant) ===
check("W70_09_SmallProps5Types", function()
	local ad = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = "Cinema" })
	populateStandardShanghai(ad)
	-- Hit Lamp, Tree, Billboard, Hydrant near (-35, 30)
	ad:dispatch("WallImpact", makeEvent("P_HIT1", Vector3.new(-35, 4, 30), {
		massClass = "Heavy", velocity = Vector3.new(-65, 0, 0), radius = 12, timestamp = 1.0,
	}))
	-- Heavy structural slam on Overpass (0, -14)
	ad:dispatch("StructuralImpact", makeEvent("P_OVER", Vector3.new(0, 39, -14), {
		massClass = "Colossal", velocity = Vector3.new(0, -90, 0), radius = 14, timestamp = 2.0,
	}))
	ad:step(0.5)
	local lp, tr, bb, hy, ov = ad.props.SH_Lamp_1, ad.props.SH_Tree_1, ad.props.SH_Bill_1, ad.props.SH_Hydrant_1, ad.props.SH_Overpass_1
	assert(lp.stage >= 2 and tr.stage >= 2 and bb.stage >= 2 and hy.waterJetRemaining > 0 and hy.puddleRadius > 0,
		string.format("Prop reaction missing: lamp=%d tree=%d bill=%d hydJet=%.1f", lp.stage, tr.stage, bb.stage, hy.waterJetRemaining))
	assert(ov.stage >= 2, "Overpass failed to react to colossal structural strike: stage=" .. ov.stage)
	local lpS, trS, bbS, ovStage, hydPud = lp.stage, tr.stage, bb.stage, ov.stage, hy.puddleRadius
	ad:destroy()
	return string.format("Lamp(st=%d) Tree(st=%d) Billboard(st=%d) Hydrant(puddle=%.2fu) Overpass(st=%d)", lpS, trS, bbS, hydPud, ovStage)
end)

-- === W70_10: 3-Tier Living Traffic & 10-Behavior Anti-Clump Civilians ===
check("W70_10_Traffic3TierAndCiviliansZeroClip", function()
	local ad = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = "Balanced" })
	populateStandardShanghai(ad)
	-- Add one Far vehicle at Z=-210 so all 3 tiers (Near/Mid/Far) are exercised
	ad:registerVehicle("SH_FarCar", 0, -210, 0, 1, 14)
	ad:dispatch("UrbanLanding", makeEvent("CIV_TRIG", Vector3.new(0, 1, 40), {
		massClass = "Heavy", radius = 24, timestamp = 1.0,
	}))
	local tiers: { [string]: number } = { Near = 0, Mid = 0, Far = 0 }
	local clips = 0
	for _ = 1, 80 do
		ad:step(0.1, Vector3.new(0, 20, 70))
		for _, c in ipairs(ad.civilians) do
			if not c.sheltered and ad:_insideIntactBuilding(c.x, c.z) then clips += 1 end
		end
	end
	for _, vid in ipairs(ad.vehicleOrder) do
		local t = ad.vehicles[vid].simTier
		tiers[t] = (tiers[t] or 0) + 1
	end
	local evacuated = 0
	for _, c in ipairs(ad.civilians) do
		if c.sheltered or c.behavior == "Flee" or c.behavior == "EvacAssist" or c.behavior == "Panic" then evacuated += 1 end
	end
	assert(tiers.Near > 0 and tiers.Mid > 0 and tiers.Far > 0, string.format("Missing traffic tier N=%d M=%d F=%d", tiers.Near, tiers.Mid, tiers.Far))
	assert(clips == 0, "Civilians clipped inside intact buildings: " .. clips)
	assert(evacuated >= 20, "Civilians failed to panic/evacuate: " .. evacuated)
	ad:destroy()
	return string.format("Traffic(Near=%d Mid=%d Far=%d), Civilians(evac/flee=%d/36, wallClips=0)", tiers.Near, tiers.Mid, tiers.Far, evacuated)
end)

-- === W70_11: Ha Long Ocean Dive/Emerge/MechWaterFall & DropBridge UrbanLanding ===
check("W70_11_HaLongDiveEmergeAndUrbanLanding", function()
	local b = Bathy.new()
	local oc = OceanEngine.new({ parent = WorkspaceMock, bathymetry = b, quality = "Balanced" })
	local br = DropBridge.new(oc, b)
	assert(#DropBridge.CONTRACT_STAGES == 8, "Canonical maritime contract stages must stay 8!")
	oc:onMechWaterFall(Vector3.new(0, 0, -40), Vector3.new(0, 0, -1), 1.3)
	oc:onKaijuDive(Vector3.new(12, 0, -85), Vector3.new(0, 0, 1), 24)
	oc:onKaijuEmerge(Vector3.new(-10, 0, -80), Vector3.new(0, 0, 1), 1.5)
	local okU, whyU = br:onDropEvent({
		sequenceId = "URBAN_070", stage = "UrbanLanding", time = 1.0,
		position = Vector3.new(0, 0, 47), direction = Vector3.new(0, 0, -1),
		velocity = Vector3.new(0, -34, 0), depth = 0, mass = 1.0,
	})
	assert(okU, "UrbanLanding stage failed in DropBridge: " .. tostring(whyU))
	oc:step(0.05)
	local plumes, rings, foam, imp = oc.stats.impactPlumes or 0, oc.stats.activeRings or 0, oc.stats.activeFoam or 0, oc.stats.vesselImpulsesSent or 0
	oc:destroy()
	assert(plumes >= 2 and rings >= 2 and foam >= 6 and imp >= 2, "Ocean reactions did not spawn expected plumes/rings/foam/impulses")
	return string.format("CONTRACT_STAGES=8 intact, UrbanLanding=OK, Ocean(plumes=%d, rings=%d, foam=%d, vesselImpulses=%d)", plumes, rings, foam, imp)
end)

-- === W70_12: Lite vs Cinema 100% Structural Gameplay Parity (PHẦN 20) ===
check("W70_12_LiteVsCinemaGameplayParity", function()
	local adLite = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = "Lite" })
	local adCin  = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = "Cinema" })
	populateStandardShanghai(adLite)
	populateStandardShanghai(adCin)
	for k = 1, 6 do
		local ev = makeEvent("PAR_" .. k, Vector3.new(-40, 14, 28), {
			buildingId = "SH_Blk_CanyonSW", massClass = "Colossal", velocity = Vector3.new(-72, 0, 0), timestamp = k * 0.5,
		})
		adLite:dispatch("StructuralImpact", ev)
		adCin:dispatch("StructuralImpact", ev)
	end
	for _ = 1, 35 do adLite:step(0.1); adCin:step(0.1) end
	local okP, diffs = WorldTools.verifyQualityParity(adLite:exportSnapshot(), adCin:exportSnapshot())
	assert(okP, "Lite vs Cinema parity mismatch: " .. table.concat(diffs, ", "))
	adLite:destroy(); adCin:destroy()
	return "Lite === Cinema 100% identical building states & collapse flags across all 8 blocks"
end)

-- === W70_13: Destruction Replay Determinism & Dual 2-Client Sync ===
check("W70_13_ReplayDeterminismAndDualSync", function()
	local host = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = "Cinema" })
	local peer = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = "Lite" })
	populateStandardShanghai(host); populateStandardShanghai(peer)
	for k = 1, 4 do
		host:dispatch("WallImpact", makeEvent("REP_" .. k, Vector3.new(40, 16, 28), {
			buildingId = "SH_Blk_CanyonSE", massClass = "Heavy", velocity = Vector3.new(60, 0, 0), timestamp = k * 0.5,
		}))
		host:step(0.1)
	end
	for _ = 1, 35 do host:step(0.1) end
	local snapA = host:exportSnapshot()
	local savedLog = table.clone(host.replayLog)
	-- Sync peer from snapshot
	peer:applySnapshot(snapA)
	local okSync = WorldTools.verifyQualityParity(peer:exportSnapshot(), snapA)
	assert(okSync, "Dual 2-client snapshot sync diverged!")
	-- Deterministic replay on host
	local applied = host:replayFromLog(savedLog)
	assert(applied == #savedLog, "Replay dropped events")
	local okRep, rDiffs = WorldTools.verifyQualityParity(host:exportSnapshot(), snapA)
	assert(okRep, "Replay diverged: " .. table.concat(rDiffs, ", "))
	-- Rematch reset restores everything cleanly
	host:reset()
	assert(host.buildings.SH_Blk_CanyonSE.state == "Intact" and host.buildings.SH_Blk_CanyonSE.colliderActive, "Rematch reset incomplete!")
	host:destroy(); peer:destroy()
	return string.format("Dual sync=100%%, Replay(%d events)=100%% identical, Rematch reset=CLEAN", applied)
end)

-- === W70_14: Stress Tests (PHẦN 19 #11–15: Multi-Collapse, 60 Cars, 120 Civs, 20 Waves, Heavy Fire/Smoke, 0 Alloc) ===
check("W70_14_StressTestsAndZeroRuntimeAlloc", function()
	local ad = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = "Cinema" })
	populateStandardShanghai(ad)
	for i = 19, 60 do
		ad:registerVehicle("STRESS_V_" .. i, -110 + (i % 10) * 24, -120 + (i % 12) * 20, 0, 1, 14)
	end
	ad:populateCivilians(120)
	local b = Bathy.new()
	local oc = OceanEngine.new({ parent = WorkspaceMock, bathymetry = b, quality = "Cinema" })

	trackRuntime = true; runtimeAlloc = 0
	-- 6 buildings simultaneous collapse + heavy thermal fire/smoke
	local bIds = { "SH_Blk_CanyonSW", "SH_Blk_CanyonSE", "SH_Blk_NorthW", "SH_Blk_NorthE", "SH_Blk_OuterSW", "SH_Blk_OuterSE" }
	for bi, bid in ipairs(bIds) do
		local bObj = ad.buildings[bid]
		for hit = 1, 5 do
			ad:dispatch("StructuralImpact", makeEvent("STR_" .. bi .. "_" .. hit, Vector3.new(bObj.cx, 12, bObj.cz), {
				buildingId = bid, massClass = "Colossal", energyClass = "Thermal", velocity = Vector3.new(85, 0, 0), radius = 18, timestamp = bi + hit * 0.3,
			}))
		end
	end
	-- 20 ocean impact waves
	for w = 1, 20 do
		oc:onKaijuEmerge(Vector3.new(-60 + w * 6, 0, -40 - w * 2), Vector3.new(0, 0, 1), 1.3)
	end
	for _ = 1, 45 do
		ad:step(0.08, Vector3.new(0, 24, 65))
		oc:step(0.08)
	end
	local rtAlloc = runtimeAlloc; trackRuntime = false
	local collapsed = ad.stats.buildingsCollapsed
	ad:destroy(); oc:destroy()
	assert(rtAlloc == 0, "Runtime Instance.new during stress test: " .. tostring(rtAlloc))
	assert(collapsed >= 6, "Expected >=6 simultaneous collapses, got " .. tostring(collapsed))
	return string.format("6-bldg collapse(%d), 60 cars, 120 civs, 20 ocean waves, heavy fire/smoke -> runtimeAlloc=0!", collapsed)
end)

-- === W70_15: Honest [CLI BENCHMARK] Lite / Balanced / Cinema (300 frames each) + Zero Memory Leaks ===
local benchOut: { [string]: any } = {
	tag = "CLI_BENCHMARK_LUNE_NOT_STUDIO",
	framesPerTier = 300,
	tiers = {},
}
check("W70_15_CLIBenchmarkAndZeroLeaks", function()
	for _, tier in ipairs({ "Lite", "Balanced", "Cinema" }) do
		local ad = Adapter070.new({ parent = WorkspaceMock, mapName = "Shanghai", quality = tier :: any })
		populateStandardShanghai(ad)
		ad:dispatch("WallImpact", makeEvent("BM_1", Vector3.new(-40, 14, 28), {
			buildingId = "SH_Blk_CanyonSW", massClass = "Heavy", energyClass = "Thermal", velocity = Vector3.new(-65, 0, 0), timestamp = 1.0,
		}))
		local samples = table.create(300)
		trackRuntime = true; runtimeAlloc = 0
		for f = 1, 300 do
			local t0 = os.clock()
			ad:step(0.0167, Vector3.new(math.sin(f * 0.05) * 40, 22, 65))
			samples[f] = (os.clock() - t0) * 1000
		end
		local rtAlloc = runtimeAlloc; trackRuntime = false
		assert(rtAlloc == 0, tier .. " benchmark allocated at runtime: " .. rtAlloc)
		table.sort(samples)
		local sum = 0.0
		for _, v in ipairs(samples) do sum += v end
		local stats = {
			p50Ms = math.floor(samples[150] * 1000 + 0.5) / 1000,
			p95Ms = math.floor(samples[285] * 1000 + 0.5) / 1000,
			p99Ms = math.floor(samples[297] * 1000 + 0.5) / 1000,
			meanMs = math.floor((sum / 300) * 1000 + 0.5) / 1000,
			poolSize = #ad.vfx.pool,
		}
		benchOut.tiers[tier] = stats
		print(string.format("[CLI BENCHMARK] World070 %-8s | p50=%.3fms p95=%.3fms p99=%.3fms (mean=%.3fms, vfxPool=%d)",
			tier, stats.p50Ms, stats.p95Ms, stats.p99Ms, stats.meanMs, stats.poolSize))
		ad:destroy()
	end
	local leaked = allocTotal - destroyTotal - 2 -- LightingMock & WorkspaceMock persist as root mocks
	benchOut.allocTotal = allocTotal
	benchOut.destroyTotal = destroyTotal
	benchOut.leakedInstances = leaked
	fs.writeFile("reports/world070_benchmark.json", serde.encode("json", benchOut, true))
	assert(leaked == 0, "Memory leak detected: leaked=" .. tostring(leaked))
	return string.format("Lite/Balanced/Cinema 300f benchmark saved to reports/world070_benchmark.json, leaked=0 (%d/%d)", destroyTotal, allocTotal - 2)
end)

print(string.format("\nWORLD070_MASTER_SUITE_SUMMARY: %d/%d PASSED (FAILED: %d)", passed, passed + failed, failed))
if failed > 0 then process.exit(1) end
