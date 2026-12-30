--!strict
-- TITAN SYNC ALPHA 0.8.0 — M17 UNIFIED WORLD COMBAT ADAPTER (CLAUDE CombatWorld v0.7.0 + M17 SCHEMA)
-- Reconciles:
--   * M17 Official 15 Events: FootImpact, HeavyStep, PunchImpact, KickImpact, BodySlam,
--     GrappleStart, GrappleThrow, WallImpact, BuildingImpact, KaijuFall, MechFall,
--     WaterEntry, WaterExit, DeploymentDrop, Explosion
--   * Claude TITAN_MASTER060 CombatWorld.luau v0.7.0 (attach/dispatch(eventType, payload070) — 26 events!)
--   * Server authority confirmation gate (`confirmed`), strict `eventId` deduplication,
--     and built-in 8-scenario physical combat harness!

local WaterCal = require(script.Parent.HaLongWaterCalibration080)
local Destruction = require(script.Parent.StructuralDestruction080)
local PropPhys = require(script.Parent.PropPhysics080)
local Ocean = require(script.Parent.HaLongOcean080)
local LivingBay = require(script.Parent.HaLongLivingBay080)
local TimedVFX = require(script.Parent.TimedVFX080)
local Traffic = require(script.Parent.TrafficDirector080)
local Crowd = require(script.Parent.CivilianCrowd080)

local M = {}

export type CombatEvent080 = {
	eventId: string,
	eventType: string,
	actorId: string?,
	sourceId: string?, -- Claude payload070 alias
	targetId: string?,
	buildingId: string?,
	propId: string?,
	position: Vector3,
	direction: Vector3?,
	normal: Vector3?,
	velocity: number?,
	massClass: ("Light" | "Medium" | "Heavy" | "Colossal" | string)?,
	radius: number?,
	impulse: number?,
	timestamp: number?,
	confirmed: boolean?,
}

M.SUPPORTED_EVENTS_M17 = {
	"FootImpact", "HeavyStep", "PunchImpact", "KickImpact", "BodySlam",
	"GrappleStart", "GrappleThrow", "WallImpact", "BuildingImpact",
	"KaijuFall", "MechFall", "WaterEntry", "WaterExit", "DeploymentDrop", "Explosion",
}

-- Maps Claude CombatWorld v0.7.0 event names onto canonical M17 handlers seamlessly!
local CLAUDE_EVENT_MAP: { [string]: string } = {
	FootPlant = "FootImpact",
	FootLift = "FootImpact",
	HeavyStomp = "HeavyStep",
	RocketPunchImpact = "PunchImpact",
	BladeImpact = "PunchImpact",
	PlasmaImpact = "Explosion",
	MissileImpact = "Explosion",
	BodyCollision = "BodySlam",
	ShoulderCollision = "BodySlam",
	TailSweep = "KickImpact",
	GroundSlide = "HeavyStep",
	ReactorBurst = "Explosion",
	DetachedPartImpact = "WallImpact",
	GrappleLock = "GrappleStart",
	GrappleRelease = "GrappleThrow",
	FacadeBreach = "BuildingImpact",
	HeavyLanding = "DeploymentDrop",
	StructuralImpact = "BuildingImpact",
}

local MASS_TO_IMPULSE: { [string]: number } = {
	Light = 30,
	Medium = 95,
	Heavy = 195,
	Colossal = 360,
}

local MASS_TO_TONS: { [string]: number } = {
	Light = 120,
	Medium = 650,
	Heavy = 1980,
	Colossal = 3200,
}

function M.new(deps: {
	mapId: string?,
	destruction: any?,
	props: any?,
	ocean: any?,
	livingBay: any?,
	vfx: any?,
	traffic: any?,
	crowd: any?,
}?)
	local d: any = deps or {}
	local self: any = {
		mapId = d.mapId or "HaLong",
		destruction = d.destruction or Destruction.new(120),
		props = d.props or PropPhys.new(),
		ocean = d.ocean or Ocean.new(64),
		livingBay = d.livingBay or LivingBay.new(),
		vfx = d.vfx or TimedVFX.new(96),
		traffic = d.traffic or Traffic.new(36),
		crowd = d.crowd or Crowd.new(16),
		seenEventIds = {} :: { [string]: boolean },
		seenOrder = {} :: { string },
		processedCount = 0,
		dedupDropped = 0,
		unconfirmedGated = 0,
	}

	function self.setMap(s: any, mapId: string)
		s.mapId = mapId
		s.traffic:configureForMap(mapId)
	end

	-- Compatible BOTH with M17 `emit(ev)` AND Claude `CombatWorld.attach(adapter)` -> `adapter:dispatch(type, payload070)`!
	function self.dispatch(s: any, eventType: string, payload: any)
		local ev: CombatEvent080 = {
			eventId = tostring(payload.eventId or (eventType .. "_" .. tostring(payload.timestamp or s.processedCount + 1))),
			eventType = eventType,
			actorId = payload.actorId or payload.sourceId,
			sourceId = payload.sourceId,
			targetId = payload.targetId,
			buildingId = payload.buildingId or payload.targetId,
			propId = payload.propId,
			position = payload.position or Vector3.zero,
			direction = payload.direction or payload.normal or Vector3.new(0, 0, -1),
			velocity = if typeof(payload.velocity) == "Vector3" then payload.velocity.Magnitude else (tonumber(payload.velocity) or 18),
			massClass = payload.massClass or "Heavy",
			radius = tonumber(payload.radius) or 14,
			impulse = tonumber(payload.impulse),
			timestamp = tonumber(payload.timestamp) or 0,
			confirmed = payload.confirmed,
		}
		return s:emit(ev)
	end

	function self.emit(s: any, ev: CombatEvent080)
		-- 1) Strict eventId deduplication (bounded LRU ring of 512 IDs)
		local eid = ev.eventId
		if eid and eid ~= "" then
			if s.seenEventIds[eid] then
				s.dedupDropped += 1
				return { accepted = false, reason = "duplicate_event_id" }
			end
			s.seenEventIds[eid] = true
			table.insert(s.seenOrder, eid)
			if #s.seenOrder > 512 then
				local old = table.remove(s.seenOrder, 1)
				if old then s.seenEventIds[old] = nil end
			end
		end

		s.processedCount += 1
		local canon = CLAUDE_EVENT_MAP[ev.eventType] or ev.eventType
		local massKey = tostring(ev.massClass or "Heavy")
		local impulse = ev.impulse or MASS_TO_IMPULSE[massKey] or 160
		local speed = ev.velocity or 18
		local radius = ev.radius or 14
		local pos = ev.position or Vector3.zero
		local dir = ev.direction or Vector3.new(0, 0, -1)
		local massTons = MASS_TO_TONS[massKey] or 1980
		local confirmed = if ev.confirmed == nil then true else ev.confirmed
		if not confirmed then
			s.unconfirmedGated += 1
		end

		local result: { [string]: any } = {
			accepted = true,
			canonicalType = canon,
			waterTriggered = false,
			buildingResult = nil,
			propResult = nil,
			timelineStarted = false,
		}

		-- 2) Ocean / Water reaction (active in Ha Long or whenever impact hits water elevation!)
		local inWater = (s.mapId == "HaLong") or (pos.Y <= WaterCal.SEA_LEVEL + 2.5 and canon == "WaterEntry")
		if inWater or canon == "WaterEntry" or canon == "WaterExit" or canon == "DeploymentDrop" then
			local wAction: Ocean.WaterAction? = nil
			if canon == "FootImpact" then wAction = "WalkPush"
			elseif canon == "HeavyStep" then wAction = "RunVWake"
			elseif canon == "PunchImpact" or canon == "KickImpact" or canon == "Explosion" then wAction = "PunchColumnAndRing"
			elseif canon == "MechFall" or canon == "KaijuFall" or canon == "BodySlam" then wAction = "FallLingeringCurtain"
			elseif canon == "GrappleThrow" then wAction = "ThrowDirectionalWave"
			elseif canon == "DeploymentDrop" then wAction = "HelicopterDropMistAndSurge"
			elseif canon == "WaterEntry" then wAction = "FallLingeringCurtain"
			elseif canon == "WaterExit" then wAction = "KaijuEmergeRunoff"
			end
			if wAction then
				s.ocean:trigger({
					action = wAction,
					position = pos,
					direction = dir,
					speed = speed,
					contactArea = radius * 1.4,
					mass = massTons,
				})
				s.livingBay:applyImpact(pos, radius, impulse * 0.45)
				result.waterTriggered = true
			end
		end

		-- 3) Building Structural Destruction routing
		local bId = ev.buildingId or ev.targetId
		if bId and s.destruction:getBuilding(bId) then
			local bRes = s.destruction:applyImpact({
				buildingId = bId,
				hitPosition = pos,
				hitDirection = dir,
				impulse = impulse,
				radius = radius,
				confirmed = confirmed,
			})
			result.buildingResult = bRes
			if bRes.collapsedNow then
				s.vfx:startCollapseTimeline(bId, pos, math.clamp(radius / 14, 0.7, 2.4))
				s.traffic:reportBlockedArea(pos, radius * 1.6, "BuildingCollapse", 30)
				s.crowd:notifyShockOrCollapse(pos, radius * 5.0, radius * 1.8)
				result.timelineStarted = true
			elseif bRes.accepted then
				s.vfx:spawn("Glass", pos, 0.85, 2.0)
				s.vfx:spawn("ConcreteDust", pos, 0.75, 2.4)
			end
		end

		-- 4) Small/Medium Prop Physics routing
		if ev.propId then
			local pRes = s.props:hitProp(ev.propId, impulse)
			result.propResult = pRes
			if pRes and pRes.emitsVfx ~= "None" then
				s.vfx:spawn(pRes.emitsVfx :: any, pos, 0.8, 2.4)
			end
		end

		-- 5) Shockwave / Acoustic alert to Traffic & Civilians for heavy impacts
		if impulse >= 90 then
			s.crowd:notifyShockOrCollapse(pos, radius * 4.5, radius * 1.5)
			if canon == "Explosion" or canon == "BodySlam" or canon == "KaijuFall" or canon == "MechFall" then
				s.vfx:spawn("Shockwave", pos, math.clamp(radius / 12, 0.8, 2.5), 1.8)
				s.traffic:reportBlockedArea(pos, radius * 1.2, canon, 16)
			end
		end

		return result
	end

	-- Built-in M17 8-scenario physical combat harness!
	function self.run8CombatScenarios(s: any): { passed: number, total: number, details: { string } }
		local details = {}
		local passed = 0
		s.destruction:registerBuilding("H_SkyscraperA", Vector3.new(40, 45, 0), Vector3.new(30, 90, 26), "Glass", true)
		s.destruction:registerBuilding("H_TowerB", Vector3.new(-42, 50, 12), Vector3.new(32, 100, 28), "Concrete", true)
		s.props:registerProp("H_Car01", "Car", Vector3.new(0, 1, 18))
		s.props:registerProp("H_Pole01", "UtilityPole", Vector3.new(12, 1, 8))
		s.props:registerProp("H_Bridge01", "BridgeSpan", Vector3.new(0, 18, -60))
		s.props:registerProp("H_Asphalt01", "Asphalt", Vector3.new(4, 0, -10))

		local function check(name: string, cond: boolean)
			if cond then
				passed += 1
				table.insert(details, "PASS: " .. name)
			else
				table.insert(details, "FAIL: " .. name)
			end
		end

		-- 1) Robot shoves Kaiju through glass building facade
		local r1 = s:emit({ eventId = "SC01", eventType = "BodySlam", buildingId = "H_SkyscraperA", position = Vector3.new(25, 22, 0), direction = Vector3.new(1, 0, 0), impulse = 195, radius = 16, confirmed = true })
		check("1_ShoveThroughFacade", r1.buildingResult ~= nil and r1.buildingResult.newLevel >= 2)

		-- 2) Kaiju throws Robot into skyscraper (high hit -> roof/upper floor, Foundation untouched!)
		local r2 = s:emit({ eventId = "SC02", eventType = "GrappleThrow", buildingId = "H_TowerB", position = Vector3.new(-58, 78, 12), direction = Vector3.new(1, 0, 0), impulse = 260, radius = 18, confirmed = true })
		check("2_ThrowIntoHighrise", r2.buildingResult ~= nil and not r2.buildingResult.foundationDamaged)

		-- 3) Fall onto cars (crushes roof/glass, does NOT randomly explode!)
		local r3 = s:emit({ eventId = "SC03", eventType = "MechFall", propId = "H_Car01", position = Vector3.new(0, 1, 18), impulse = 210, radius = 14, confirmed = true })
		check("3_FallOntoCarNoExplode", r3.propResult ~= nil and not r3.propResult.exploded and r3.propResult.damage >= 80)

		-- 4) Wrestle knocks over utility pole -> sparks
		local r4 = s:emit({ eventId = "SC04", eventType = "GrappleStart", propId = "H_Pole01", position = Vector3.new(12, 1, 8), impulse = 155, radius = 10, confirmed = true })
		check("4_WrestleUtilityPole", r4.propResult ~= nil and r4.propResult.emitsVfx == "ElectricSparks")

		-- 5) Tail sweeps bridge span -> sectional drop
		local r5 = s:dispatch("TailSweep", { eventId = "SC05", propId = "H_Bridge01", position = Vector3.new(0, 18, -60), impulse = 320, radius = 20, confirmed = true })
		check("5_TailSweepsBridge", r5.propResult ~= nil and r5.propResult.reactionTag == "SectionalSpanDrop")

		-- 6) Heavy road slam cracks asphalt
		local r6 = s:emit({ eventId = "SC06", eventType = "HeavyStep", propId = "H_Asphalt01", position = Vector3.new(4, 0, -10), impulse = 180, radius = 12, confirmed = true })
		check("6_RoadSlamCracksAsphalt", r6.propResult ~= nil and r6.propResult.damage >= 70)

		-- 7) Whiffed punch strikes building flank (left-side hit damages Left facade first)
		local r7 = s:emit({ eventId = "SC07", eventType = "PunchImpact", buildingId = "H_SkyscraperA", position = Vector3.new(25, 16, 0), direction = Vector3.new(1, 0, 0), impulse = 280, radius = 15, confirmed = true })
		local bA = s.destruction:getBuilding("H_SkyscraperA")
		check("7_WhiffedPunchLeftFacade", r7.buildingResult ~= nil and bA ~= nil and bA.sideFacade.Left < bA.sideFacade.Right)

		-- 8) Fall off bridge into water -> triggers ocean curtain splash!
		local r8 = s:emit({ eventId = "SC08", eventType = "WaterEntry", position = Vector3.new(0, 13.02, -60), velocity = 34, massClass = "Colossal", radius = 18, confirmed = true })
		check("8_FallOffBridgeIntoWater", r8.waterTriggered == true)

		return { passed = passed, total = 8, details = details }
	end

	function self.reset(s: any)
		table.clear(s.seenEventIds)
		table.clear(s.seenOrder)
		s.processedCount = 0
		s.dedupDropped = 0
		s.unconfirmedGated = 0
		s.destruction:resetAll()
		s.props:resetAll()
		s.ocean:reset()
		s.livingBay:reset()
		s.vfx:reset()
		s.traffic:reset()
		s.crowd:reset()
	end

	return self
end

return M
