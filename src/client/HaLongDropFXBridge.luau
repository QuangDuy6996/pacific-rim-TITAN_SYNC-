--!strict
-- HaLongDropFXBridge.luau
-- TITAN SYNC — Ha Long Bay Environment & Ocean Overhaul (Stage VI: Helicopter Drop Water Interaction Contract)
-- Implements the unified 8-stage contract agreed in AI_SHARED/NEXT_STEPS.md:
--   DeploymentStart -> RotorDownwash -> CableRelease -> MechFreeFall -> WaterEntry -> HeavyLanding -> MechRecovery -> DeploymentComplete
-- Payload fields: { sequenceId?, stage, time, position, direction, velocity, depth, mass }
-- Strict idempotent deduplication (prevents double-triggering if both Claude's Deployment.luau & external hooks fire).

export type DropStage =
	"DeploymentStart"
	| "RotorDownwash"
	| "CableRelease"
	| "MechFreeFall"
	| "WaterEntry"
	| "HeavyLanding"
	| "UrbanLanding"
	| "MechRecovery"
	| "DeploymentComplete"

export type DropEventPayload = {
	sequenceId: string?,
	stage: DropStage,
	time: number,
	position: Vector3,
	direction: Vector3,
	velocity: Vector3,
	depth: number,
	mass: number, -- 0.85 Hunter, 0.95 Striker, 1.0 Gipsy, 1.3 Atlas
}

local CANONICAL_STAGES: { DropStage } = {
	"DeploymentStart",
	"RotorDownwash",
	"CableRelease",
	"MechFreeFall",
	"WaterEntry",
	"HeavyLanding",
	"MechRecovery",
	"DeploymentComplete",
}

local ALL_STAGES: { DropStage } = {
	"DeploymentStart",
	"RotorDownwash",
	"CableRelease",
	"MechFreeFall",
	"WaterEntry",
	"HeavyLanding",
	"UrbanLanding",
	"MechRecovery",
	"DeploymentComplete",
}

-- Hoisted constant drip offsets (M4: eliminates 6 table allocations per frame during MechRecovery!)
local RECOVERY_DRIP_OFFSETS = {
	{ -5.2, 20.5, 0.0 },
	{  5.2, 20.5, 0.0 },
	{ -7.0, 13.5, 1.5 },
	{  7.0, 13.5, 1.5 },
	{  0.0, 16.5, -2.5 },
}

local function finiteNum(v: number?, fallback: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then
		return fallback
	end
	return v
end

local function finiteVec(v: Vector3?, fx: number, fy: number, fz: number): Vector3
	if not v then
		return Vector3.new(fx, fy, fz)
	end
	local x, y, z = v.X, v.Y, v.Z
	if x ~= x or y ~= y or z ~= z or math.abs(x) >= 1e12 or math.abs(y) >= 1e12 or math.abs(z) >= 1e12 then
		return Vector3.new(fx, fy, fz)
	end
	return v
end

local HaLongDropFXBridge = {}
HaLongDropFXBridge.__index = HaLongDropFXBridge
HaLongDropFXBridge.CONTRACT_STAGES = CANONICAL_STAGES
HaLongDropFXBridge.EXTENDED_STAGES = ALL_STAGES

function HaLongDropFXBridge.new(oceanEngine: any, bathymetry: any)
	local self = setmetatable({}, HaLongDropFXBridge)
	self.ocean = oceanEngine
	self.bathymetry = bathymetry
	self.activeSequenceId = ""
	self.firedKeys = {} :: { [string]: boolean }
	self.currentStage = "Idle" :: string
	self.downwashActive = false
	self.downwashPos = Vector3.zero
	self.downwashPulse = 0.0
	self.recoveryDripRemaining = 0.0
	self.recoveryPos = Vector3.zero
	self.stats = {
		eventsReceived = 0,
		duplicatesIgnored = 0,
		downwashPulses = 0,
		waterEntryColumns = 0,
		heavyLandingSurges = 0,
		armorDripsSpawned = 0,
	}
	return self
end

function HaLongDropFXBridge:onDropEvent(payload: DropEventPayload): (boolean, string)
	if not table.find(ALL_STAGES, payload.stage) then
		return false, "unknown stage: " .. tostring(payload.stage)
	end
	local seqId = payload.sequenceId or "DEFAULT_DROP"
	-- Allow continuous RotorDownwash updates, but strictly deduplicate one-shot stages!
	local key = seqId .. ":" .. payload.stage
	if payload.stage ~= "RotorDownwash" and self.firedKeys[key] then
		self.stats.duplicatesIgnored += 1
		return false, "duplicate_ignored"
	end
	self.firedKeys[key] = true
	self.activeSequenceId = seqId
	self.currentStage = payload.stage
	self.stats.eventsReceived += 1

	local pos = finiteVec(payload.position, 0, self.ocean.waterY, 0)
	local dirVec = finiteVec(payload.direction, 0, 0, -1)
	local velVec = finiteVec(payload.velocity, 0, -38, 0)
	local mass = math.clamp(finiteNum(payload.mass, 1.0), 0.5, 2.0)
	local depthStuds = self.bathymetry:sampleFast(pos.X, pos.Z)
	local rawDepth = finiteNum(payload.depth, 0)
	local effDepth = if rawDepth > 0 then rawDepth else depthStuds
	local depthScale = math.clamp(effDepth / 9.0, 0.55, 1.8)

	if payload.stage == "DeploymentStart" then
		self.downwashActive = true
		self.downwashPos = pos

	elseif payload.stage == "RotorDownwash" then
		-- Near-Water Effect: central water depression bowl + outward radial spray mist + overlapping rings
		self.downwashActive = true
		self.downwashPos = pos
		self:_emitDownwashBurst(pos, mass)

	elseif payload.stage == "CableRelease" or payload.stage == "MechFreeFall" then
		-- Helicopters climb slightly -> downwash weakens as robot drops free
		self.downwashActive = false

	elseif payload.stage == "WaterEntry" then
		-- Stage VI WaterEntry: Dual-leg massive columns + arched splash crown curtain + dense center foam + large droplets + shockwave rocking nearby ships!
		self.downwashActive = false
		local speedFactor = math.clamp(math.abs(velVec.Y) / 38.0, 0.7, 2.2)
		local energy = 95.0 * mass * speedFactor * depthScale
		-- Dual foot offset (+/- 3.8 studs laterally)
		local dir = if dirVec.Magnitude > 0.05 then Vector3.new(dirVec.X, 0, dirVec.Z).Unit else Vector3.new(0, 0, -1)
		local right = Vector3.new(-dir.Z, 0, dir.X)
		local leftFoot = pos - right * 3.8
		local rightFoot = pos + right * 3.8

		-- Twin towering water columns at both legs
		for _, footPos in ipairs({ leftFoot, rightFoot }) do
			self.ocean:spawnFoamNode("ImpactBoil", footPos.X, self.ocean.waterY + 1.2, footPos.Z, 4.2 * mass, 4.8, 0, 24 * speedFactor, 0)
			self.ocean:spawnFoamNode("ImpactBoil", footPos.X, self.ocean.waterY + 4.5, footPos.Z, 3.4 * mass, 4.4, 0, 18 * speedFactor, 0)
			self.stats.waterEntryColumns += 1
		end
		-- Curved crown curtain + dense center whitewater boil + big droplets & fine mist + ship-rocking shockwave
		self.ocean:onRobotImpact(pos, dir, energy, "Fall")
		self.ocean:spawnRing(pos.X, pos.Z, math.min(6.8, 3.8 * mass * speedFactor), 115, 26)
		self.ocean:addWhirlpool(pos.X, pos.Z, 18.0, 4.5, 4.5)

	elseif payload.stage == "HeavyLanding" then
		-- Stage VI HeavyLanding: Second surge wave when Titan kneels & absorbs impact on seabed!
		local surgeAmp = math.min(5.2, 2.8 * mass * depthScale)
		self.ocean:spawnRing(pos.X, pos.Z, surgeAmp, 88, 20)
		self.ocean:onRobotImpact(pos, dirVec, 72.0 * mass * depthScale, "Fall")
		self.stats.heavyLandingSurges += 1

	elseif payload.stage == "UrbanLanding" then
		-- PHẦN 16 UrbanLanding: Forwards dust/crack/paper/tree/vehicle shockwave when landing on city street!
		self.downwashActive = false
		self.stats.heavyLandingSurges += 1
		if self.urbanAdapter and self.urbanAdapter.dispatch then
			self.urbanAdapter:dispatch("UrbanLanding", {
				eventId = seqId .. ":UrbanLanding",
				timestamp = finiteNum(payload.time, 0),
				sourceId = seqId,
				targetId = "",
				position = pos,
				normal = Vector3.new(0, 1, 0),
				velocity = velVec,
				direction = dirVec,
				massClass = if mass >= 1.25 then "Colossal" elseif mass >= 0.98 then "Heavy" else "Medium",
				energyClass = "Kinetic",
				radius = 28.0 * mass,
				material = "Asphalt",
				buildingId = nil,
				zoneId = nil,
				confirmed = true,
			})
		end

	elseif payload.stage == "MechRecovery" then
		-- Stage VI MechRecovery: Water drains off shoulders, arms & chest for 3.2s while sea gradually calms
		self.recoveryDripRemaining = 3.2
		self.recoveryPos = pos

	elseif payload.stage == "DeploymentComplete" then
		self.downwashActive = false
		self.downwashPulse = 0.0
		self.recoveryDripRemaining = 0.0
	end

	return true, payload.stage
end

function HaLongDropFXBridge:_emitDownwashBurst(pos: Vector3, mass: number)
	self.stats.downwashPulses += 1
	-- Concave water depression directly beneath helicopter rotors
	self.ocean:spawnRing(pos.X, pos.Z, 1.65 * mass, 24.0, 12.0, true)
	-- Overlapping outward concentric surface ripples
	self.ocean:spawnRing(pos.X, pos.Z, 0.85 * mass, 44.0, 17.0, false)
	-- Outward radiating mist & spray ring pushed across water surface
	local rays = if self.ocean.quality == "Lite" then 4 else 8
	for i = 1, rays do
		local ang = (i / rays) * math.pi * 2 + self.ocean.simTime
		local rx = pos.X + math.cos(ang) * 9.5
		local rz = pos.Z + math.sin(ang) * 9.5
		self.ocean:spawnFoamNode("DownwashMist", rx, self.ocean.waterY + 0.8, rz, 2.8, 2.1, math.cos(ang) * 14, 1.4, math.sin(ang) * 14)
	end
end

function HaLongDropFXBridge:step(dt: number)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then
		return
	end
	local safeDt = math.min(0.1, dt)
	if self.downwashActive then
		self.downwashPulse += safeDt
		if self.downwashPulse >= 0.45 then
			self.downwashPulse = 0
			self:_emitDownwashBurst(self.downwashPos, 1.0)
		end
	end
	if self.recoveryDripRemaining > 0 then
		self.recoveryDripRemaining = math.max(0, self.recoveryDripRemaining - safeDt)
		-- Streams of water cascading off shoulders (Y=21), arms (Y=14), chest (Y=17) down into bay!
		local pick = RECOVERY_DRIP_OFFSETS[(self.stats.armorDripsSpawned % #RECOVERY_DRIP_OFFSETS) + 1]
		self.ocean:spawnFoamNode(
			"ArmorDrip",
			self.recoveryPos.X + pick[1],
			self.ocean.waterY + pick[2] * 0.55,
			self.recoveryPos.Z + pick[3],
			0.75, 1.3, 0, -9.5, 0
		)
		self.stats.armorDripsSpawned += 1
	end
end

function HaLongDropFXBridge:reset()
	self.activeSequenceId = ""
	table.clear(self.firedKeys)
	self.currentStage = "Idle"
	self.downwashActive = false
	self.downwashPulse = 0
	self.recoveryDripRemaining = 0
	for k in pairs(self.stats) do self.stats[k] = 0 end
end

return HaLongDropFXBridge
