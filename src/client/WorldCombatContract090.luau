--!strict
-- src/client/WorldCombatContract090.luau
-- TITAN SYNC ALPHA 0.9.0 — SECTION 16: BACKWARD-COMPATIBLE CLAUDE -> ENVIRONMENT INTERFACE (13 EVENTS, 12 FIELDS)
-- ZERO RemoteEvent changes, ZERO Claude damage formula edits, strict eventId deduplication, 0 runtime Instance.new.

local ProgDest = require(script.Parent.ProgressiveDestruction090)

local M = {}
M.VERSION = "0.9.0"

export type EventName090 =
	"OnFootContact"
	| "OnWaterDisplacement"
	| "OnBodyImpact"
	| "OnHeavyLanding"
	| "OnStructureImpact"
	| "OnVehicleImpact"
	| "OnGroundSlam"
	| "OnGrappleThrow"
	| "OnRotorWash"
	| "OnProjectileImpact"
	| "OnBuildingCollapse"
	| "OnActorEnterWater"
	| "OnActorExitWater"

export type EnvEventPayload090 = {
	eventId: string,
	timestamp: number,
	position: Vector3,
	normal: Vector3,
	direction: Vector3,
	speed: number,
	effectiveMass: number,
	radius: number,
	magnitude: number,
	material: string,
	actorId: string,
	targetId: string?,
	confirmed: boolean?,
}

M.EVENT_NAMES = {
	"OnFootContact", "OnWaterDisplacement", "OnBodyImpact", "OnHeavyLanding",
	"OnStructureImpact", "OnVehicleImpact", "OnGroundSlam", "OnGrappleThrow",
	"OnRotorWash", "OnProjectileImpact", "OnBuildingCollapse",
	"OnActorEnterWater", "OnActorExitWater",
}

-- Backward-compatible aliases from Alpha 0.7.0 / 0.8.0 CombatWorld events
local LEGACY_ALIAS: { [string]: EventName090 } = {
	FootPlant = "OnFootContact",
	FootImpact = "OnFootContact",
	HeavyStep = "OnFootContact",
	HeavyLanding = "OnHeavyLanding",
	DeploymentDrop = "OnHeavyLanding",
	BuildingImpact = "OnStructureImpact",
	FacadeBreach = "OnStructureImpact",
	BodySlam = "OnBodyImpact",
	GrappleThrow = "OnGrappleThrow",
	WaterEntry = "OnActorEnterWater",
	WaterExit = "OnActorExitWater",
	RotorDownwash = "OnRotorWash",
	Explosion = "OnProjectileImpact",
}

function M.new(deps: {
	destruction: any?,
	water: any?,
	hkLiving: any?,
	corridor: any?,
	vfx: any?,
	traffic: any?,
	crowd: any?,
}?)
	local d: any = deps or {}
	local self: any = {
		destruction = d.destruction or ProgDest.new(120),
		water = d.water,
		hkLiving = d.hkLiving,
		corridor = d.corridor,
		vfx = d.vfx,
		traffic = d.traffic,
		crowd = d.crowd,
		seenIds = {} :: { [string]: boolean },
		seenRing = {} :: { string },
		processed = 0,
		dedupDropped = 0,
		countsByEvent = {} :: { [string]: number },
	}

	local function recordDedup(s: any, eid: string): boolean
		if eid == "" then return true end
		if s.seenIds[eid] then
			s.dedupDropped += 1
			return false
		end
		s.seenIds[eid] = true
		table.insert(s.seenRing, eid)
		if #s.seenRing > 512 then
			local old = table.remove(s.seenRing, 1)
			if old then s.seenIds[old] = nil end
		end
		return true
	end

	local function dispatchCanonical(s: any, name: EventName090, p: EnvEventPayload090)
		if not recordDedup(s, p.eventId) then
			return { accepted = false, reason = "duplicate_eventId", event = name }
		end
		s.processed += 1
		s.countsByEvent[name] = (s.countsByEvent[name] or 0) + 1

		local impulse = math.max(0, p.magnitude * (0.5 + math.min(3.0, p.effectiveMass / 1000)))
		local out: any = { accepted = true, event = name, impulse = impulse }

		if name == "OnFootContact" or name == "OnGroundSlam" or name == "OnHeavyLanding" then
			out.crater = s.destruction:applyRoadImpact(p.position, impulse)
			if s.water and s.water.onExternalEvent and (p.material == "Water" or p.position.Y <= 14.5) then
				s.water:onExternalEvent({
					eventId = p.eventId, actorId = p.actorId,
					kind = if name == "OnHeavyLanding" then "WaterEntry" else "Ring",
					position = p.position, velocity = p.direction * p.speed,
					impulse = math.clamp(impulse / 120, 0.3, 2.8), rigReady = true,
				})
			end
		elseif name == "OnWaterDisplacement" or name == "OnActorEnterWater" or name == "OnActorExitWater" or name == "OnRotorWash" then
			if s.water and s.water.onExternalEvent then
				s.water:onExternalEvent({
					eventId = p.eventId, actorId = p.actorId,
					kind = if name == "OnActorEnterWater" then "Fall" elseif name == "OnRotorWash" then "Sweep" else "Ring",
					position = p.position, velocity = p.direction * p.speed,
					impulse = math.clamp(impulse / 100, 0.35, 3.2), rigReady = true,
				})
			end
		elseif name == "OnStructureImpact" or name == "OnGrappleThrow" or name == "OnBodyImpact" or name == "OnProjectileImpact" or name == "OnBuildingCollapse" then
			if p.targetId and p.targetId ~= "" then
				if s.destruction.props and s.destruction.props[p.targetId] then
					out.prop = s.destruction:applyPropImpact(p.targetId, impulse)
					if out.prop and s.corridor and s.corridor.applyPropVisualDamage then
						out.corridorVisual = s.corridor.applyPropVisualDamage(out.prop.id, out.prop.state, out.prop.bendDeg)
					end
				else
					out.building = s.destruction:applyBuildingImpact({
						eventId = p.eventId .. "_B",
						buildingId = p.targetId,
						hitPosition = p.position,
						hitDirection = p.direction,
						impulse = if name == "OnBuildingCollapse" then math.max(impulse, 360) else impulse,
						confirmed = p.confirmed == true,
					})
					if out.building and out.building.accepted and s.corridor and s.corridor.applyBuildingVisualDamage then
						out.corridorVisual = s.corridor.applyBuildingVisualDamage(out.building.buildingId, out.building.hitFloor, out.building.state)
					end
				end
			end
			if s.hkLiving and s.hkLiving.applyCombatImpact then
				s.hkLiving:applyCombatImpact({
					eventId = p.eventId .. "_HK",
					buildingId = p.targetId,
					position = p.position,
					direction = p.direction,
					impulse = impulse,
					confirmed = p.confirmed == true,
				})
			end
		elseif name == "OnVehicleImpact" then
			if p.targetId and p.targetId ~= "" then
				out.prop = s.destruction:applyPropImpact(p.targetId, impulse)
				if out.prop and s.corridor and s.corridor.applyPropVisualDamage then
					out.corridorVisual = s.corridor.applyPropVisualDamage(out.prop.id, out.prop.state, out.prop.bendDeg)
				end
			end
		end

		-- Notify traffic & crowd evacuation on any major event
		if impulse >= 55 then
			if s.traffic and s.traffic.reportBlockedArea then
				s.traffic:reportBlockedArea(p.position, math.max(16, p.radius), name, 20)
			end
			if s.crowd and s.crowd.triggerEvacuation then
				s.crowd:triggerEvacuation(p.position, math.max(24, p.radius * 2))
			end
		end
		return out
	end

	-- Expose all 13 typed methods directly on the contract object!
	for _, evName in ipairs(M.EVENT_NAMES) do
		self[evName] = function(s: any, payload: EnvEventPayload090)
			return dispatchCanonical(s, evName :: any, payload)
		end
	end

	-- Backward-compatible generic dispatch(name, payload) matching Claude CombatWorld.attach()
	function self.dispatch(s: any, rawName: string, payload: any)
		local mapped: EventName090 = (LEGACY_ALIAS[rawName] or rawName) :: any
		local ev: EnvEventPayload090 = {
			eventId = tostring(payload.eventId or (rawName .. "_" .. tostring(s.processed + 1))),
			timestamp = tonumber(payload.timestamp) or 0,
			position = payload.position or Vector3.zero,
			normal = payload.normal or Vector3.new(0, 1, 0),
			direction = payload.direction or Vector3.new(0, 0, -1),
			speed = tonumber(payload.speed) or 18,
			effectiveMass = tonumber(payload.effectiveMass) or 1800,
			radius = tonumber(payload.radius) or 14,
			magnitude = tonumber(payload.magnitude or payload.impulse) or 120,
			material = tostring(payload.material or "Concrete"),
			actorId = tostring(payload.actorId or payload.sourceId or "Titan"),
			targetId = payload.targetId or payload.buildingId,
			confirmed = payload.confirmed == true,
		}
		return dispatchCanonical(s, mapped, ev)
	end

	function self.reset(s: any)
		table.clear(s.seenIds)
		table.clear(s.seenRing)
		table.clear(s.countsByEvent)
		s.processed = 0
		s.dedupDropped = 0
		s.destruction:resetAll()
	end

	return self
end

return M
