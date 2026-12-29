--!strict
-- WorldCombatAdapter060.luau
-- TITAN SYNC Alpha 0.6.0 — G20 & G21:
--   Independent World <-> Combat Event Contract Adapter (19 Events + 14 Abstract Fields)
--   Unified orchestration across LocalizedDestruction060, StreetProps060, VehicleCrush060,
--   SurfaceDamage060, CivilianDirector060, and HollywoodVFX060.
--   Zero dependency on Claude's internal combat/rig modules — cleanly consumes abstract payloads
--   and includes a deterministic MockEventEmitter for standalone QA & DestructionLab060.

local LocalizedDestruction060 = require(script.Parent.LocalizedDestruction060)
local StreetProps060 = require(script.Parent.StreetProps060)
local VehicleCrush060 = require(script.Parent.VehicleCrush060)
local SurfaceDamage060 = require(script.Parent.SurfaceDamage060)
local CivilianDirector060 = require(script.Parent.CivilianDirector060)
local HollywoodVFX060 = require(script.Parent.HollywoodVFX060)

export type QualityTier = "Lite" | "Balanced" | "Cinema"

export type CombatWorldEventType =
	"FootPlant"
	| "HeavyStep"
	| "SprintStep"
	| "JumpLaunch"
	| "LandingImpact"
	| "BodySlide"
	| "BodyRoll"
	| "WallSlam"
	| "BuildingImpact"
	| "PunchShockwave"
	| "SwordSlash"
	| "TailSweep"
	| "EnergyBeam"
	| "PlasmaBlast"
	| "VehicleContact"
	| "WaterEntry"
	| "WaterExit"
	| "KaijuRoar"
	| "DetachedPartImpact"

-- All 14 Abstract Contract Fields (G20)
export type CombatWorldEventPayload = {
	EventType: CombatWorldEventType,
	EntityId: string,
	EntityClass: string, -- "LightMech" | "HeavyMech" | "SuperHeavyMech" | "KaijuMedium" | "KaijuBoss" | "Projectile" | "Debris"
	Position: Vector3,
	Direction: Vector3,
	Velocity: Vector3,
	MassClass: string, -- "Light" | "Medium" | "Heavy" | "Colossal"
	Energy: number, -- Abstract gameplay energy (10..500)
	Radius: number, -- Effective influence radius in studs
	ContactArea: number, -- Contact patch area (studs^2)
	ThermalLevel: number, -- 0..1 (can ignite selective fire when >= 0.75)
	ElectricLevel: number, -- 0..1 (can arc / trip transformers when >= 0.6)
	WaterInteraction: boolean,
	Timestamp: number,
	-- Optional sweep destination for BodySlide / TailSweep / SwordSlash / EnergyBeam
	EndPosition: Vector3?,
	SurfaceMaterial: string?,
}

export type AdapterStats = {
	eventsProcessed: number,
	byEventType: { [string]: number },
	lastFrameMs: number,
	peakFrameMs: number,
	adaptiveDowngrades: number,
	spatialQueries: number,
	waterEvents: number,
	blackoutsTriggered: number,
}

local ALL_19_EVENTS: { CombatWorldEventType } = {
	"FootPlant",
	"HeavyStep",
	"SprintStep",
	"JumpLaunch",
	"LandingImpact",
	"BodySlide",
	"BodyRoll",
	"WallSlam",
	"BuildingImpact",
	"PunchShockwave",
	"SwordSlash",
	"TailSweep",
	"EnergyBeam",
	"PlasmaBlast",
	"VehicleContact",
	"WaterEntry",
	"WaterExit",
	"KaijuRoar",
	"DetachedPartImpact",
}

local MASS_MULTIPLIER: { [string]: number } = {
	Light = 0.72,
	Medium = 1.00,
	Heavy = 1.38,
	Colossal = 1.85,
}

local function toVec3(v: Vector3): { X: number, Y: number, Z: number }
	return { X = v.X, Y = v.Y, Z = v.Z }
end

local function isValidSurface(mat: string?): any
	if mat == "Asphalt" or mat == "Concrete" or mat == "Metal" or mat == "Sand"
		or mat == "Mud" or mat == "Grass" or mat == "Rock" or mat == "ShallowWater" then
		return mat
	end
	return "Asphalt"
end

local WorldCombatAdapter060 = {}
WorldCombatAdapter060.__index = WorldCombatAdapter060
WorldCombatAdapter060.CONTRACT_VERSION = "0.6.0"
WorldCombatAdapter060.SUPPORTED_EVENTS = ALL_19_EVENTS

function WorldCombatAdapter060.new(opts: {
	parent: Instance?,
	mapName: string?,
	quality: QualityTier?,
	weather: HollywoodVFX060.WeatherPreset?,
	waterLevel: number?,
}?)
	local cfg = opts or {}
	local tier: QualityTier = cfg.quality or "Balanced"
	local mapName = cfg.mapName or "Shanghai"

	local self = setmetatable({}, WorldCombatAdapter060)
	self.mapName = mapName
	self.quality = tier
	self.adaptiveQualityEnabled = true
	self.waterLevel = cfg.waterLevel or 0.0
	self.simTime = 0.0
	self.eventSeq = 0
	self.spatialCellSize = 40.0
	self.spatialGrid = {} :: { [string]: { string } }

	self.destruction = LocalizedDestruction060.new(cfg.parent, tier)
	self.props = StreetProps060.new(cfg.parent)
	self.vehicles = VehicleCrush060.new(cfg.parent)
	self.surface = SurfaceDamage060.new(cfg.parent, tier)
	self.civilians = CivilianDirector060.new(mapName, tier, cfg.parent)
	self.vfx = HollywoodVFX060.new(tier, cfg.weather or "HeavyRain", self.waterLevel)

	self.stats = {
		eventsProcessed = 0,
		byEventType = {},
		lastFrameMs = 0,
		peakFrameMs = 0,
		adaptiveDowngrades = 0,
		spatialQueries = 0,
		waterEvents = 0,
		blackoutsTriggered = 0,
	} :: AdapterStats

	self.eventHistory = {} :: { CombatWorldEventPayload }
	return self
end

-- === Spatial Partitioning Index (for rapid district / building queries) ===
function WorldCombatAdapter060:_cellKey(x: number, z: number): string
	local cx = math.floor(x / self.spatialCellSize)
	local cz = math.floor(z / self.spatialCellSize)
	return tostring(cx) .. ":" .. tostring(cz)
end

function WorldCombatAdapter060:indexBuildingSpatial(buildingId: string, origin: Vector3)
	local key = self:_cellKey(origin.X, origin.Z)
	local bucket = self.spatialGrid[key]
	if not bucket then
		bucket = {}
		self.spatialGrid[key] = bucket
	end
	table.insert(bucket, buildingId)
end

function WorldCombatAdapter060:queryNearbyBuildingIds(pos: Vector3, radius: number): { string }
	self.stats.spatialQueries += 1
	local span = math.max(1, math.ceil(radius / self.spatialCellSize))
	local cx0 = math.floor(pos.X / self.spatialCellSize)
	local cz0 = math.floor(pos.Z / self.spatialCellSize)
	local found: { string } = {}
	for dx = -span, span do
		for dz = -span, span do
			local bucket = self.spatialGrid[tostring(cx0 + dx) .. ":" .. tostring(cz0 + dz)]
			if bucket then
				for _, bid in ipairs(bucket) do
					table.insert(found, bid)
				end
			end
		end
	end
	return found
end

function WorldCombatAdapter060:registerBuilding(spec: any)
	local rec = self.destruction:registerBuilding(spec)
	self:indexBuildingSpatial(spec.id, spec.origin)
	return rec
end

local function isFinite(n: any): boolean
	return type(n) == "number" and n == n and math.abs(n) < 1e300
end

local function isFiniteVec3(v: any): boolean
	return v ~= nil and isFinite(v.X) and isFinite(v.Y) and isFinite(v.Z)
end

-- === Strict Payload Validation (14 Abstract Fields + M4 NaN/+-inf Guard) ===
function WorldCombatAdapter060.validatePayload(payload: CombatWorldEventPayload): (boolean, string?)
	if type(payload) ~= "table" then return false, "payload must be table" end
	if not table.find(ALL_19_EVENTS, payload.EventType) then
		return false, "unsupported EventType: " .. tostring(payload.EventType)
	end
	if type(payload.EntityId) ~= "string" or payload.EntityId == "" then return false, "missing EntityId" end
	if type(payload.EntityClass) ~= "string" then return false, "missing EntityClass" end
	if not isFiniteVec3(payload.Position) or not isFiniteVec3(payload.Direction) or not isFiniteVec3(payload.Velocity) then
		return false, "missing or non-finite vector fields"
	end
	if payload.EndPosition ~= nil and not isFiniteVec3(payload.EndPosition) then
		return false, "non-finite EndPosition"
	end
	if type(payload.MassClass) ~= "string" then return false, "missing MassClass" end
	if not isFinite(payload.Energy) or payload.Energy < 0 then return false, "invalid Energy" end
	if not isFinite(payload.Radius) or payload.Radius <= 0 then return false, "invalid Radius" end
	if not isFinite(payload.ContactArea) or payload.ContactArea < 0 then return false, "invalid ContactArea" end
	if not isFinite(payload.ThermalLevel) then return false, "invalid ThermalLevel" end
	if not isFinite(payload.ElectricLevel) then return false, "invalid ElectricLevel" end
	if type(payload.WaterInteraction) ~= "boolean" then return false, "invalid WaterInteraction" end
	if not isFinite(payload.Timestamp) then return false, "invalid Timestamp" end
	return true, nil
end

-- === Core 19-Event Dispatcher ===
function WorldCombatAdapter060:dispatchEvent(payload: CombatWorldEventPayload): { [string]: any }
	local ok, err = WorldCombatAdapter060.validatePayload(payload)
	if not ok then
		return { ok = false, error = err }
	end

	self.eventSeq += 1
	self.stats.eventsProcessed += 1
	self.stats.byEventType[payload.EventType] = (self.stats.byEventType[payload.EventType] or 0) + 1
	table.insert(self.eventHistory, payload)
	if #self.eventHistory > 128 then
		table.remove(self.eventHistory, 1)
	end

	local massMult = MASS_MULTIPLIER[payload.MassClass] or 1.0
	local effEnergy = payload.Energy * massMult
	local pos = payload.Position
	local dir = payload.Direction
	local rad = payload.Radius
	local p3 = toVec3(pos)
	local surfMat = isValidSurface(payload.SurfaceMaterial)
	local canIgnite = payload.ThermalLevel >= 0.72

	local result: { [string]: any } = {
		ok = true,
		eventType = payload.EventType,
		buildingsHit = 0,
		propsHit = 0,
		vehiclesHit = 0,
		blackouts = 0,
		wavesSpawned = 0,
	}

	local ev = payload.EventType

	-- 1. Foot / Locomotion / Landing Ground Events
	if ev == "FootPlant" or ev == "HeavyStep" or ev == "SprintStep" or ev == "JumpLaunch" or ev == "LandingImpact" then
		local markKind: SurfaceDamage060.MarkKind = if ev == "LandingImpact" then "FallCrater"
			elseif ev == "SprintStep" then "SprintCrack"
			else "Footprint"
		self.surface:stamp(markKind, surfMat, pos, dir, math.max(4, payload.ContactArea), effEnergy)
		self.vfx:spawnVFX(if surfMat == "ShallowWater" or payload.WaterInteraction then "WaterSpray" else "DustCloud", p3, math.min(3.5, effEnergy / 35), 3.0)
		self.vfx:playAudio("HeavyFootstep", p3, math.clamp(effEnergy / 90, 0.35, 1.0), 1.4)

		-- Vehicle foot-crush or shockwave push near footstep
		local vMode: VehicleCrush060.ContactMode = if ev == "LandingImpact" then "StepCenter"
			elseif ev == "HeavyStep" then "StepFront"
			else "ShockwavePush"
		result.vehiclesHit = self.vehicles:applyContact(pos, dir, rad, effEnergy, vMode, canIgnite)

		-- Street props sway/bend/snap
		local propOut = self.props:applyImpact(pos, dir, rad * 1.15, effEnergy * 0.75)
		result.propsHit = propOut.affected
		for _, zoneId in ipairs(propOut.triggeredBlackouts) do
			if self.vfx:tripDistrictPower(zoneId, p3) then
				result.blackouts += 1
				self.stats.blackoutsTriggered += 1
			end
		end

		if ev == "LandingImpact" then
			self.vfx:addWindImpulse(p3, rad * 2.5, math.min(45, effEnergy * 0.35), 2.0)
			self.civilians:addDangerZone("LAND_" .. self.eventSeq, p3, rad * 3.0, 0.85, 25)
			local bOut = self.destruction:applyImpact(pos, dir, rad, effEnergy * 0.6, ev, 0)
			result.buildingsHit = #bOut
		else
			self.civilians:addDangerZone("STEP_" .. payload.EntityId, p3, rad * 2.2, 0.45, 10)
		end

	-- 2. Sweep / Slide / Tail / Blade Events
	elseif ev == "BodySlide" or ev == "BodyRoll" or ev == "TailSweep" or ev == "SwordSlash" or ev == "EnergyBeam" then
		local endPos = payload.EndPosition or (pos + (if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, 1)) * math.max(12, rad * 2.0))
		if ev == "BodySlide" or ev == "BodyRoll" then
			self.surface:stampSlideTrack(pos, endPos, surfMat, effEnergy)
		end
		local bOutcomes = self.destruction:applySweepPath(pos, endPos, rad, effEnergy)
		result.buildingsHit = #bOutcomes

		-- Impact midpoint and end on props & vehicles
		local mid = pos:Lerp(endPos, 0.5)
		local pOut1 = self.props:applyImpact(mid, dir, rad * 1.2, effEnergy)
		local pOut2 = self.props:applyImpact(endPos, dir, rad * 1.1, effEnergy * 0.9)
		result.propsHit = pOut1.affected + pOut2.affected
		for _, zid in ipairs(pOut1.triggeredBlackouts) do
			if self.vfx:tripDistrictPower(zid, toVec3(mid)) then
				result.blackouts += 1
				self.stats.blackoutsTriggered += 1
			end
		end
		for _, zid in ipairs(pOut2.triggeredBlackouts) do
			if self.vfx:tripDistrictPower(zid, toVec3(endPos)) then
				result.blackouts += 1
				self.stats.blackoutsTriggered += 1
			end
		end

		result.vehiclesHit = self.vehicles:applyContact(mid, dir, rad * 1.15, effEnergy, "KickSide", canIgnite)
		self.vfx:spawnVFX(if canIgnite then "Fire" else "Sparks", toVec3(mid), math.min(4.0, effEnergy / 30), if canIgnite then 10 else 3.5)
		self.vfx:spawnVFX("DustCloud", toVec3(endPos), math.min(3.5, effEnergy / 35), 4.5)
		self.vfx:playAudio(if ev == "EnergyBeam" then "TransformerArc" else "ConcreteCrack", toVec3(mid), 0.9, 1.8)
		self.civilians:addDangerZone("SWEEP_" .. self.eventSeq, toVec3(mid), rad * 3.0, 0.9, 20)
		self.vehicles:setEmergencyAlert(true)

	-- 3. Direct Structural & Shockwave Impacts
	elseif ev == "WallSlam" or ev == "BuildingImpact" or ev == "PunchShockwave" or ev == "PlasmaBlast" or ev == "DetachedPartImpact" then
		local bOutcomes = self.destruction:applyImpact(pos, dir, rad, effEnergy, ev, 0)
		result.buildingsHit = #bOutcomes

		for _, o in ipairs(bOutcomes) do
			if o.glassNewlyBroken > 0 then
				self.vfx:spawnVFX("GlassShatter", p3, math.min(3.0, o.glassNewlyBroken * 0.4), 3.0)
				self.vfx:playAudio("GlassShatter", p3, 0.85, 1.4)
			end
			if o.interiorNewlyExposed > 0 or o.floorsCollapsed > 0 then
				self.vfx:spawnVFX("ConcreteDebris", p3, math.min(4.0, effEnergy / 35), 4.5)
				self.vfx:spawnVFX("DustCloud", p3, math.min(4.0, effEnergy / 30), 6.0)
				self.vfx:playAudio(if o.floorsCollapsed > 0 then "ConcreteCollapse" else "ConcreteCrack", p3, 0.95, 2.2)
			end
			if o.roadBlockedEdge then
				self.vehicles:addBlockedZone(pos, rad + 6)
				self.civilians:registerBlockedZone("RUBBLE_" .. o.buildingId, p3, rad + 5, "CollapseRubble")
			end
		end

		local pOut = self.props:applyImpact(pos, dir, rad * 1.25, effEnergy * 0.85)
		result.propsHit = pOut.affected
		for _, zid in ipairs(pOut.triggeredBlackouts) do
			if self.vfx:tripDistrictPower(zid, p3) then
				result.blackouts += 1
				self.stats.blackoutsTriggered += 1
			end
		end

		local vMode: VehicleCrush060.ContactMode = if ev == "DetachedPartImpact" then "DebrisCrush" else "ShockwavePush"
		result.vehiclesHit = self.vehicles:applyContact(pos, dir, rad * 1.1, effEnergy, vMode, canIgnite)

		if ev == "PlasmaBlast" or canIgnite then
			self.vfx:spawnVFX("Explosions", p3, math.min(4.5, effEnergy / 28), 3.2)
			self.vfx:spawnVFX("Fire", p3, math.min(3.8, effEnergy / 35), 14.0)
			self.vfx:spawnVFX("Smoke", p3, 2.6, 12.0)
			self.vfx:addWindImpulse(p3, rad * 3.0, math.min(60, effEnergy * 0.5), 2.5)
		end
		if payload.ElectricLevel >= 0.6 then
			local tripped = self.vfx:tripNearestDistrict(p3)
			if tripped then
				result.blackouts += 1
				self.stats.blackoutsTriggered += 1
			end
		end
		self.civilians:addDangerZone("IMP_" .. self.eventSeq, p3, rad * 3.2, 0.95, 30)
		self.vehicles:setEmergencyAlert(true)

	-- 4. Direct Vehicle Contact
	elseif ev == "VehicleContact" then
		local vMode: VehicleCrush060.ContactMode = if payload.WaterInteraction then "WaterPlunge"
			elseif effEnergy >= 85 then "StepCenter"
			elseif math.abs(dir.X) > 0.6 then "KickSide"
			else "StepFront"
		result.vehiclesHit = self.vehicles:applyContact(pos, dir, rad, effEnergy, vMode, canIgnite)
		self.vfx:spawnVFX("Sparks", p3, 1.8, 2.2)
		if canIgnite and effEnergy >= 75 then
			self.vfx:spawnVFX("Fire", p3, 2.4, 12.0)
		end
		self.vfx:playAudio("CarCrush", p3, 0.95, 1.5)
		self.civilians:addDangerZone("VEH_" .. self.eventSeq, p3, rad * 2.5, 0.65, 15)

	-- 5. Water Entry / Exit
	elseif ev == "WaterEntry" or ev == "WaterExit" then
		local amp = math.clamp(effEnergy / 24.0, 0.8, 10.0)
		self.vfx:spawnWaterDisplacement(p3, amp, rad * 4.5)
		result.wavesSpawned += 1
		self.stats.waterEvents += 1
		self.surface:stamp("Footprint", "ShallowWater", pos, dir, math.max(8, payload.ContactArea), effEnergy)
		self.vehicles:applyContact(pos, dir, rad, effEnergy * 0.6, "WaterPlunge", false)

	-- 6. Kaiju Roar (wide-area pressure wave, window shatter, streetlamp sway, full civilian evacuation)
	elseif ev == "KaijuRoar" then
		self.vfx:addWindImpulse(p3, rad * 2.4, math.min(55, effEnergy * 0.45), 2.8)
		self.civilians:triggerAlert(2, p3, rad * 2.8)
		self.vehicles:setEmergencyAlert(true)
		local pOut = self.props:applyImpact(pos, dir, rad, math.min(22, effEnergy * 0.25))
		result.propsHit = pOut.affected
		-- Low-energy glass rattle only (NEVER collapses buildings!)
		local bOut = self.destruction:applyImpact(pos, dir, rad * 0.7, math.min(22, effEnergy * 0.2), "KaijuRoar", 0)
		result.buildingsHit = #bOut
		self.vfx:playAudio("EmergencySiren", p3, 0.9, 3.0)
	end

	-- Coastal / Water Coupling for ANY event with WaterInteraction=true
	if payload.WaterInteraction and ev ~= "WaterEntry" and ev ~= "WaterExit" then
		local amp = math.clamp(effEnergy / 30.0, 0.6, 8.0)
		self.vfx:spawnWaterDisplacement(p3, amp, rad * 3.8)
		result.wavesSpawned += 1
		self.stats.waterEvents += 1
	end

	return result
end

-- === Deterministic MockEventEmitter (G20 — allows QA without Claude Combat) ===
function WorldCombatAdapter060.makeMockEvent(
	eventType: CombatWorldEventType,
	pos: Vector3,
	overrides: { [string]: any }?
): CombatWorldEventPayload
	local ov = overrides or {}
	return {
		EventType = eventType,
		EntityId = ov.EntityId or "MOCK_TITAN_01",
		EntityClass = ov.EntityClass or "HeavyMech",
		Position = pos,
		Direction = ov.Direction or Vector3.new(1, 0, 0),
		Velocity = ov.Velocity or Vector3.new(10, 0, 0),
		MassClass = ov.MassClass or "Heavy",
		Energy = ov.Energy or 65,
		Radius = ov.Radius or 10,
		ContactArea = ov.ContactArea or 16,
		ThermalLevel = ov.ThermalLevel or 0.15,
		ElectricLevel = ov.ElectricLevel or 0.10,
		WaterInteraction = ov.WaterInteraction == true,
		Timestamp = ov.Timestamp or 0,
		EndPosition = ov.EndPosition,
		SurfaceMaterial = ov.SurfaceMaterial or "Asphalt",
	}
end

-- === Simulation Step + Adaptive Quality Scaling (G21 + M4 dt Sanitization) ===
function WorldCombatAdapter060:step(dt: number)
	if not isFinite(dt) or dt <= 0 then
		return
	end
	local safeDt = math.min(0.1, dt)
	local t0 = os.clock()
	self.simTime += safeDt

	local newlyBlockedRoads = self.destruction:step(safeDt)
	for _, roadEdge in ipairs(newlyBlockedRoads) do
		-- Register collapse rubble into traffic + civilian detour systems
		for _, bid in ipairs(self.destruction.buildingOrder) do
			local b = self.destruction.buildings[bid]
			if b.BlocksRoadEdge == roadEdge and b.StabilityState == "RUBBLE" then
				local rad = math.max(b.Footprint.X, b.Footprint.Z) * 0.72
				self.vehicles:addBlockedZone(b.Origin, rad)
				self.civilians:registerBlockedZone("COLLAPSE_" .. bid, toVec3(b.Origin), rad, "BuildingCollapse")
				self.vfx:spawnVFX("DustCloud", toVec3(b.Origin), 4.0, 9.0)
				self.vfx:playAudio("ConcreteCollapse", toVec3(b.Origin), 1.0, 3.0)
				if b.Origin.Y <= self.waterLevel + 4.0 and self.mapName == "HaLong" then
					self.vfx:spawnWaterDisplacement(toVec3(b.Origin), 5.5, 110)
					self.stats.waterEvents += 1
				end
			end
		end
	end

	self.props:step(safeDt)
	self.vehicles:step(safeDt)
	self.surface:step(safeDt)
	self.civilians:step(safeDt)
	self.vfx:step(safeDt)

	local elapsedMs = (os.clock() - t0) * 1000
	self.stats.lastFrameMs = elapsedMs
	if elapsedMs > self.stats.peakFrameMs then
		self.stats.peakFrameMs = elapsedMs
	end

	-- Adaptive quality guard if simulation frame exceeds 12ms spike
	if self.adaptiveQualityEnabled and elapsedMs > 12.0 then
		if self.quality == "Cinema" then
			self:setQuality("Balanced")
			self.stats.adaptiveDowngrades += 1
		elseif self.quality == "Balanced" then
			self:setQuality("Lite")
			self.stats.adaptiveDowngrades += 1
		end
	end
end

function WorldCombatAdapter060:setQuality(tier: QualityTier)
	self.quality = tier
	self.destruction.qualityTier = tier
	self.civilians:setQuality(tier)
	self.vfx:setQuality(tier)
end

-- === State-Compressed Snapshot for 2-Client & Late-Join Sync (G23 T25–T26) ===
function WorldCombatAdapter060:exportSnapshot(): { [string]: any }
	local propStates: { [string]: string } = {}
	for _, id in ipairs(self.props.order) do
		local p = self.props.props[id]
		if p.state ~= "Intact" then
			propStates[id] = p.state
		end
	end
	local vehStates: { [string]: number } = {}
	for _, id in ipairs(self.vehicles.order) do
		local v = self.vehicles.vehicles[id]
		if v.state > 0 then
			vehStates[id] = v.state
		end
	end
	local districtStates: { [string]: string } = {}
	for _, id in ipairs(self.vfx.districtOrder) do
		districtStates[id] = self.vfx.districts[id].state
	end
	return {
		version = WorldCombatAdapter060.CONTRACT_VERSION,
		mapName = self.mapName,
		simTime = self.simTime,
		weather = self.vfx.weather,
		destruction = self.destruction:exportSnapshot(),
		props = propStates,
		vehicles = vehStates,
		districts = districtStates,
		civilians = self.civilians:getSnapshot(),
	}
end

function WorldCombatAdapter060:applySnapshot(snap: { [string]: any }): { [string]: number }
	local bApplied = self.destruction:applySnapshot(snap.destruction or {})
	local pApplied, vApplied, dApplied = 0, 0, 0
	for id, st in pairs(snap.props or {}) do
		local p = self.props.props[id]
		if p then
			p.state = st
			pApplied += 1
		end
	end
	for id, st in pairs(snap.vehicles or {}) do
		local v = self.vehicles.vehicles[id]
		if v then
			v.state = st
			v.immobile = st >= 2
			vApplied += 1
		end
	end
	for id, st in pairs(snap.districts or {}) do
		local d = self.vfx.districts[id]
		if d then
			d.state = st
			dApplied += 1
		end
	end
	if snap.weather then
		self.vfx:setWeather(snap.weather)
	end
	return { buildings = bApplied, props = pApplied, vehicles = vApplied, districts = dApplied }
end

function WorldCombatAdapter060:getTelemetry(): { [string]: any }
	return {
		mapName = self.mapName,
		quality = self.quality,
		simTime = self.simTime,
		eventsProcessed = self.stats.eventsProcessed,
		lastFrameMs = self.stats.lastFrameMs,
		peakFrameMs = self.stats.peakFrameMs,
		buildingsTotal = #self.destruction.buildingOrder,
		cellsBroken = self.destruction.totalCellsBroken,
		buildingsCollapsed = self.destruction.totalCollapsedBuildings,
		partialCollapses = self.destruction.totalPartialCollapses,
		ghostColliders = self.destruction:auditGhostColliders(),
		activeCivilians = self.civilians:getActiveCount(),
		shelteredCivilians = self.civilians.stats.shelteredCount,
		rubblePenetrations = self.civilians.stats.rubblePenetrations,
		activeVfx = self.vfx.activeVfxCount,
		activeAudio = self.vfx.activeAudioCount,
		activeWaves = #self.vfx.waves,
		surfaceMarksActive = self.surface:activeCount(),
		blackoutsTriggered = self.stats.blackoutsTriggered,
	}
end

function WorldCombatAdapter060:reset()
	self.simTime = 0
	self.eventSeq = 0
	table.clear(self.eventHistory)
	self.stats.eventsProcessed = 0
	table.clear(self.stats.byEventType)
	self.stats.lastFrameMs = 0
	self.stats.peakFrameMs = 0
	self.stats.adaptiveDowngrades = 0
	self.stats.waterEvents = 0
	self.stats.blackoutsTriggered = 0
	self.destruction:reset()
	self.props:reset()
	self.vehicles:reset()
	self.surface:reset()
	self.civilians:reset()
	self.vfx:reset()
end

function WorldCombatAdapter060:destroy()
	self:reset()
	self.destruction:destroy()
	self.props:destroy()
	self.vehicles:destroy()
	self.surface:destroy()
	self.civilians:destroy()
	self.vfx:destroy()
	table.clear(self.spatialGrid)
end

return WorldCombatAdapter060
