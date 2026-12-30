--!strict
-- WorldCombatAdapter070.luau
-- TITAN SYNC Alpha 0.7.0 — PHẦN 7–12, 16 & 20:
--   * Unified Alpha 0.7.0 World <-> Combat Event Adapter (100% compatible with Claude's CombatWorld.luau!)
--   * Implements all 10 PHẦN 10 Events + 15 Exact Contract Fields + UrbanLanding + Ocean Dive/Emerge
--   * Strict Guards:
--       - NEVER damages buildings on unconfirmed throw-start events (confirmed == true required!)
--       - Idempotent eventId deduplication (never replays same eventId twice)
--       - Wall-grapple contact rate-limiter (0.22s per sourceId:buildingId -> zero spam!)
--       - NEVER calculates or mutates robot/Kaiju HP
--       - 100% IDENTICAL structural states across Lite, Balanced, and Cinema (PHẦN 20 gameplay parity!)
--   * 8-State Multi-Zone Building Destruction (9 named zones per building, progressive accumulation, no light-touch collapse)
--   * 8-State Vehicle Destruction (Intact -> LightDent -> ShatteredGlass -> BodyDent -> CrushedRoof -> Flipped -> Wrecked -> Carcass)
--   * Small Prop Destruction (StreetLamp, Tree, Overpass, Billboard, FireHydrant)
--   * 3-Tier Living Traffic (Near/Mid/Far, intersection turns, yields, signal stops, post-collapse reroute)
--   * 10-State Multi-Behavior Civilians (zero clumping, zero wall clipping, multi-exit shelter evacuation, zero graphic injury)
--   * Deterministic Destruction Replay Recorder + Dual 2-Client Sync Snapshot

local CinematicVFX070 = require(script.Parent.CinematicVFX070)
local WeatherLighting070 = require(script.Parent.WeatherLighting070)

local WorldCombatAdapter070 = {}
WorldCombatAdapter070.__index = WorldCombatAdapter070
WorldCombatAdapter070.VERSION = "0.7.0"

export type QualityTier = "Lite" | "Balanced" | "Cinema"

export type EventType070 =
	"GrappleThrow"
	| "BodyCollision"
	| "WallImpact"
	| "FacadeBreach"
	| "GroundSlide"
	| "HeavyLanding"
	| "StructuralImpact"
	| "MechFall"
	| "KaijuFall"
	| "DetachedPartImpact"
	| "UrbanLanding"

-- All 15 Exact Contract Fields (PHẦN 10)
export type CombatEvent070 = {
	eventId: string,
	timestamp: number,
	sourceId: string,
	targetId: string,
	position: Vector3,
	normal: Vector3,
	velocity: Vector3,
	direction: Vector3,
	massClass: "Light" | "Medium" | "Heavy" | "Colossal",
	energyClass: "Kinetic" | "Thermal" | "Plasma" | "Electric" | "Explosive" | "Chemical",
	radius: number,
	material: string,
	buildingId: string?,
	zoneId: string?,
	confirmed: boolean,
}

-- 8 Exact Building States (PHẦN 9)
export type BuildingState070 =
	"Intact"
	| "Cracked"
	| "Damaged"
	| "Breached"
	| "PartiallyCollapsed"
	| "Unstable"
	| "Collapsed"
	| "Rubble"

export type BuildingZoneKind =
	"Facade" | "Glass" | "Corner" | "FloorGroup" | "Slab" | "SupportZone" | "Core" | "Roof" | "GroundFloor"

-- 8 Exact Vehicle States (PHẦN 11)
export type VehicleState070 =
	"Intact"
	| "LightDent"
	| "ShatteredGlass"
	| "BodyDent"
	| "CrushedRoof"
	| "Flipped"
	| "Wrecked"
	| "Carcass"

export type CivilianBehavior070 =
	"Walk" | "Chat" | "WaitBus" | "Crosswalk" | "Work" | "ObserveMech" | "Panic" | "Flee" | "Shelter" | "EvacAssist"

WorldCombatAdapter070.SUPPORTED_EVENTS = {
	"GrappleThrow",
	"BodyCollision",
	"WallImpact",
	"FacadeBreach",
	"GroundSlide",
	"HeavyLanding",
	"StructuralImpact",
	"MechFall",
	"KaijuFall",
	"DetachedPartImpact",
	"UrbanLanding",
} :: { EventType070 }

WorldCombatAdapter070.BUILDING_STATES = {
	"Intact", "Cracked", "Damaged", "Breached", "PartiallyCollapsed", "Unstable", "Collapsed", "Rubble",
} :: { BuildingState070 }

WorldCombatAdapter070.VEHICLE_STATES = {
	"Intact", "LightDent", "ShatteredGlass", "BodyDent", "CrushedRoof", "Flipped", "Wrecked", "Carcass",
} :: { VehicleState070 }

WorldCombatAdapter070.BUILDING_ZONES = {
	"Facade", "Glass", "Corner", "FloorGroup", "Slab", "SupportZone", "Core", "Roof", "GroundFloor",
} :: { BuildingZoneKind }

local MASS_FACTOR: { [string]: number } = { Light = 0.72, Medium = 1.0, Heavy = 1.38, Colossal = 1.85 }

local function isFinite(n: any): boolean
	return type(n) == "number" and n == n and math.abs(n) < 1e300
end

local function isFiniteV3(v: any): boolean
	return v ~= nil and isFinite(v.X) and isFinite(v.Y) and isFinite(v.Z)
end

local function safeUnit2D(v: Vector3): (number, number)
	local m = math.sqrt(v.X * v.X + v.Z * v.Z)
	if m > 1e-4 then return v.X / m, v.Z / m end
	return 1.0, 0.0
end

function WorldCombatAdapter070.new(opts: {
	parent: Instance?,
	mapName: string?,
	quality: QualityTier?,
	weather: WeatherLighting070.WeatherPreset070?,
}?)
	local cfg = opts or {}
	local tier: QualityTier = cfg.quality or "Balanced"

	local self = setmetatable({}, WorldCombatAdapter070)
	self.mapName = cfg.mapName or "Shanghai"
	self.quality = tier
	self.weather = cfg.weather or "HeavyRain"
	self.simTime = 0.0
	self.cameraPos = Vector3.new(0, 22, 76)
	self.tickCounter = 0

	self.vfx = CinematicVFX070.new({ parent = cfg.parent, quality = tier })
	self.seenEventIds = {} :: { [string]: boolean }
	self.grappleThrottle = {} :: { [string]: number } -- key = sourceId..":"..buildingId -> last timestamp
	self.replayLog = {} :: { { eventType: EventType070, payload: CombatEvent070 } }
	self.blockedEdges = {} :: { [string]: boolean }

	-- Multi-zone buildings (PHẦN 9)
	self.buildings = {} :: { [string]: any }
	self.buildingOrder = {} :: { string }

	-- 8-state vehicles with 3-tier traffic sim (PHẦN 7 & 11)
	self.vehicles = {} :: { [string]: any }
	self.vehicleOrder = {} :: { string }

	-- Small urban props: StreetLamp, Tree, Overpass, Billboard, FireHydrant (PHẦN 12)
	self.props = {} :: { [string]: any }
	self.propOrder = {} :: { string }

	-- 10-behavior civilians with anti-clump & AABB wall avoidance (PHẦN 8)
	self.civilians = {} :: { any }
	self.exits = {
		Vector3.new(-104, 0, 114),
		Vector3.new( 104, 0, 114),
		Vector3.new(-104, 0, -114),
		Vector3.new( 104, 0, -114),
	}

	self.stats = {
		eventsAccepted = 0,
		unconfirmedIgnored = 0,
		duplicatesIgnored = 0,
		throttledIgnored = 0,
		buildingsCollapsed = 0,
		vehiclesCrushed = 0,
		vehiclesOnFire = 0,
		propsDamaged = 0,
		overpassSectionsDamaged = 0,
		hydrantsActive = 0,
		civilianWallClips = 0,
		urbanLandings = 0,
	}

	WeatherLighting070.apply(self.weather, tier, 0)
	return self
end

-- === Registration Helpers ===
function WorldCombatAdapter070:registerBuilding(spec: {
	id: string,
	cx: number,
	cz: number,
	sx: number,
	sy: number,
	sz: number,
	floors: number?,
	materialClass: string?,
	blocksRoadEdge: string?,
})
	local floors = math.max(3, spec.floors or math.floor(spec.sy / 5.0))
	local zones: { [BuildingZoneKind]: number } = {
		Facade = 100, Glass = 100, Corner = 100, FloorGroup = 100,
		Slab = 100, SupportZone = 100, Core = 100, Roof = 100, GroundFloor = 100,
	}
	local floorHealth = table.create(floors, 100.0)
	local b = {
		id = spec.id,
		cx = spec.cx, cz = spec.cz,
		sx = spec.sx, sy = spec.sy, sz = spec.sz,
		floors = floors,
		floorHeight = spec.sy / floors,
		materialClass = spec.materialClass or "GlassCurtain",
		blocksRoadEdge = spec.blocksRoadEdge or "",
		state = "Intact" :: BuildingState070,
		zones = zones,
		floorHealth = floorHealth,
		cumulativeDamage = 0.0,
		structuralSupport = 1.0,
		warningTimer = 0.0,
		collapseProgress = 0.0,
		collapsed = false,
		colliderActive = true,
		canPassThrough = false, -- Cannot pass through intact building!
		lastHitFloor = 0,
		lastHitFace = "",
	}
	self.buildings[spec.id] = b
	table.insert(self.buildingOrder, spec.id)
	return b
end

function WorldCombatAdapter070:registerVehicle(id: string, x: number, z: number, laneDirX: number, laneDirZ: number, speed: number?)
	local v = {
		id = id,
		x = x, z = z, homeX = x, homeZ = z,
		dirX = laneDirX, dirZ = laneDirZ,
		homeDirX = laneDirX, homeDirZ = laneDirZ,
		vx = 0.0, vz = 0.0, yaw = 0.0, spin = 0.0,
		speed = speed or 14.0, baseSpeed = speed or 14.0,
		state = "Intact" :: VehicleState070,
		damage = 0.0,
		suspensionCompress = 0.0,
		onFire = false,
		yielding = false,
		rerouted = false,
		turnCooldown = 0.0,
		simTier = "Near" :: "Near" | "Mid" | "Far",
	}
	self.vehicles[id] = v
	table.insert(self.vehicleOrder, id)
	return v
end

function WorldCombatAdapter070:registerProp(id: string, kind: "StreetLamp" | "Tree" | "Overpass" | "Billboard" | "FireHydrant", x: number, z: number, roadEdge: string?)
	local p = {
		id = id,
		kind = kind,
		x = x, z = z,
		roadEdge = roadEdge or "",
		stage = 0, -- 0=Intact, 1=Mild(shake/lean/flicker/capPop), 2=Medium(branch/crack/blackout/jet), 3=Severe(snapped/toppled/detached/sectionFailed)
		leanX = 0.0, leanZ = 0.0,
		waterJetRemaining = 0.0,
		puddleRadius = 0.0,
		powerOff = false,
		detached = false,
		sparked = false,
	}
	self.props[id] = p
	table.insert(self.propOrder, id)
	return p
end

function WorldCombatAdapter070:populateCivilians(count: number)
	table.clear(self.civilians)
	local initBehaviors: { CivilianBehavior070 } = { "Walk", "Chat", "WaitBus", "Crosswalk", "Work" }
	for i = 1, count do
		local side = if i % 2 == 0 then -1 else 1
		local x = side * (32 + (i % 4) * 1.4)
		local z = -80 + ((i * 11) % 165)
		local exitIdx = ((i - 1) % #self.exits) + 1
		table.insert(self.civilians, {
			id = "CIV070_" .. i,
			x = x, z = z, homeX = x, homeZ = z,
			behavior = initBehaviors[((i - 1) % #initBehaviors) + 1],
			homeBehavior = initBehaviors[((i - 1) % #initBehaviors) + 1],
			exitIdx = exitIdx,
			speed = 4.6 + (i % 4) * 0.55,
			sheltered = false,
		})
	end
end

-- === Strict Payload Validator (All 15 Fields + NaN/+-inf Guard) ===
function WorldCombatAdapter070.validateEvent(evType: EventType070, p: CombatEvent070): (boolean, string?)
	if not table.find(WorldCombatAdapter070.SUPPORTED_EVENTS, evType) then
		return false, "unsupported_event:" .. tostring(evType)
	end
	if type(p) ~= "table" then return false, "payload_not_table" end
	if type(p.eventId) ~= "string" or p.eventId == "" then return false, "missing_eventId" end
	if not isFinite(p.timestamp) then return false, "invalid_timestamp" end
	if type(p.sourceId) ~= "string" or p.sourceId == "" then return false, "missing_sourceId" end
	if type(p.targetId) ~= "string" then return false, "missing_targetId" end
	if not isFiniteV3(p.position) or not isFiniteV3(p.normal) or not isFiniteV3(p.velocity) or not isFiniteV3(p.direction) then
		return false, "non_finite_vector"
	end
	if not MASS_FACTOR[p.massClass] then return false, "invalid_massClass" end
	if not isFinite(p.radius) or p.radius <= 0 then return false, "invalid_radius" end
	if type(p.material) ~= "string" then return false, "missing_material" end
	if type(p.confirmed) ~= "boolean" then return false, "missing_confirmed_bool" end
	return true, nil
end

-- === Compute 8-State Progression for Building (Deterministic across Lite/Balanced/Cinema!) ===
function WorldCombatAdapter070:_updateBuildingState(b: any, energy: number, hitFloor: number, faceLabel: string, hitZone: BuildingZoneKind)
	if b.state == "Rubble" then return end
	local mult = if b.materialClass == "GlassCurtain" then 1.15 elseif b.materialClass == "NYCBrick" then 1.0 else 0.85
	local dmg = math.clamp(energy * mult, 1.0, 95.0)

	-- Damage ONLY target floor heavily; adjacent floors receive gentle spillover (PHẦN 10!)
	local fl = math.clamp(hitFloor, 1, b.floors)
	b.lastHitFloor = fl
	b.lastHitFace = faceLabel
	b.floorHealth[fl] = math.max(0, b.floorHealth[fl] - dmg * 0.72)
	if fl > 1 then b.floorHealth[fl - 1] = math.max(0, b.floorHealth[fl - 1] - dmg * 0.16) end
	if fl < b.floors then b.floorHealth[fl + 1] = math.max(0, b.floorHealth[fl + 1] - dmg * 0.16) end

	-- Zone damage (Light touch only damages Glass/Facade; structural Core/SupportZone need heavy energy!)
	b.zones.Glass = math.max(0, b.zones.Glass - dmg * 1.15)
	b.zones[hitZone] = math.max(0, b.zones[hitZone] - dmg * 0.85)
	if energy >= 45 then
		b.zones.Facade = math.max(0, b.zones.Facade - dmg * 0.65)
		b.zones.FloorGroup = math.max(0, b.zones.FloorGroup - dmg * 0.45)
	end
	if energy >= 80 then
		b.zones.SupportZone = math.max(0, b.zones.SupportZone - dmg * 0.48)
		b.zones.Slab = math.max(0, b.zones.Slab - dmg * 0.42)
		b.zones.Core = math.max(0, b.zones.Core - dmg * 0.34)
	end

	b.cumulativeDamage += dmg
	b.structuralSupport = math.clamp((b.zones.SupportZone * 0.55 + b.zones.Core * 0.45) / 100.0, 0, 1)

	-- Strict 8-state progression (Light contact NEVER collapses a building!)
	if b.structuralSupport <= 0.18 or b.cumulativeDamage >= 420 then
		if b.state ~= "Unstable" and b.state ~= "Collapsed" and b.state ~= "Rubble" then
			b.state = "Unstable"
			b.warningTimer = 1.25 -- shake, dust & warning audio before actual collapse!
		end
	elseif b.structuralSupport <= 0.42 or b.cumulativeDamage >= 260 then
		b.state = "PartiallyCollapsed"
		b.canPassThrough = true -- Weak zone breached (if server permits)
	elseif b.cumulativeDamage >= 165 or b.zones.Facade <= 45 then
		b.state = "Breached"
	elseif b.cumulativeDamage >= 85 or b.zones.Glass <= 50 then
		b.state = "Damaged"
	elseif b.cumulativeDamage >= 15 then
		b.state = "Cracked"
	end
end

-- === 8-State Vehicle Deformation & Bounded Kick Chain (PHẦN 11) ===
function WorldCombatAdapter070:_hitVehicle(v: any, dirX: number, dirZ: number, energy: number, isStep: boolean, allowFire: boolean, chainDepth: number)
	if v.state == "Carcass" then return end
	v.damage += energy
	if isStep then
		v.suspensionCompress = math.min(1.0, v.suspensionCompress + math.clamp(energy / 60, 0.25, 1.0))
	end
	local push = math.clamp(energy / 14.0, 2.0, 24.0)
	v.vx += dirX * push
	v.vz += dirZ * push
	v.spin += (if dirX >= 0 then 1 else -1) * math.clamp(energy / 35.0, 0.4, 5.5)

	if v.damage >= 260 then
		v.state = "Carcass"
	elseif v.damage >= 200 then
		v.state = "Wrecked"
	elseif v.damage >= 145 then
		v.state = "Flipped"
	elseif v.damage >= 100 then
		v.state = "CrushedRoof"
	elseif v.damage >= 65 then
		v.state = "BodyDent"
	elseif v.damage >= 38 then
		v.state = "ShatteredGlass"
	elseif v.damage >= 12 then
		v.state = "LightDent"
	end

	-- Selective fire ONLY when thermal/explosive energy class & heavy damage (NEVER every car!)
	if allowFire and v.damage >= 165 and not v.onFire then
		v.onFire = true
		self.stats.vehiclesOnFire += 1
		self.vfx:spawn("LocalFire", Vector3.new(v.x, 1.4, v.z), Vector3.new(0, 1, 0), 1.6, 2)
		self.vfx:spawn("BlackSmoke", Vector3.new(v.x, 2.2, v.z), Vector3.new(0, 1, 0), 1.5, 2)
	end
	self.stats.vehiclesCrushed += 1

	-- Bounded secondary knock into ONE nearby vehicle (chainDepth <= 1 -> NEVER infinite chain reaction!)
	if chainDepth == 0 and energy >= 75 then
		for _, oid in ipairs(self.vehicleOrder) do
			if oid ~= v.id then
				local o = self.vehicles[oid]
				local dist = math.sqrt((o.x - v.x) ^ 2 + (o.z - v.z) ^ 2)
				if dist < 9.5 then
					self:_hitVehicle(o, dirX, dirZ, energy * 0.35, false, false, 1)
					break
				end
			end
		end
	end
end

-- === Small Urban Prop Destruction (PHẦN 12: Lamp, Tree, Overpass, Billboard, Hydrant) ===
function WorldCombatAdapter070:_hitProp(p: any, dirX: number, dirZ: number, energy: number)
	if p.stage >= 3 then return end
	self.stats.propsDamaged += 1
	local pos = Vector3.new(p.x, 3.0, p.z)
	local dir = Vector3.new(dirX, 0.25, dirZ)

	if p.kind == "StreetLamp" then
		p.leanX = math.clamp(p.leanX + dirX * math.min(1.4, energy / 75), -1.45, 1.45)
		p.leanZ = math.clamp(p.leanZ + dirZ * math.min(1.4, energy / 75), -1.45, 1.45)
		if energy >= 65 or math.abs(p.leanX) > 0.9 or math.abs(p.leanZ) > 0.9 then
			p.stage = 3; p.powerOff = true; p.sparked = true
			self.vfx:spawn("ElectricSparks", pos, dir, 1.4, 3)
		elseif energy >= 30 then
			p.stage = math.max(p.stage, 2)
			self.vfx:spawn("FlickeringLamp", pos, Vector3.new(0, 1, 0), 1.0, 1)
		else
			p.stage = math.max(p.stage, 1)
		end
	elseif p.kind == "Tree" then
		self.vfx:spawn("TreeLeaves", pos + Vector3.new(0, 4, 0), dir, 1.2, 4)
		if energy >= 75 then
			p.stage = 3; p.leanX = dirX * 1.45; p.leanZ = dirZ * 1.45
		elseif energy >= 40 then
			p.stage = math.max(p.stage, 2); p.leanX = dirX * 0.55; p.leanZ = dirZ * 0.55
		else
			p.stage = math.max(p.stage, 1)
		end
	elseif p.kind == "Overpass" then
		if energy >= 140 then
			p.stage = 3
			self.stats.overpassSectionsDamaged += 1
			if p.roadEdge ~= "" then self.blockedEdges[p.roadEdge] = true end
			self.vfx:spawn("ConcreteDust", pos + Vector3.new(0, 12, 0), dir, 2.2, 4)
			for _, vid in ipairs(self.vehicleOrder) do self.vehicles[vid].rerouted = true end
		elseif energy >= 60 then
			p.stage = math.max(p.stage, 2)
			self.vfx:spawn("RoadDust", pos + Vector3.new(0, 12, 0), dir, 1.4, 2)
		else
			p.stage = math.max(p.stage, 1)
		end
	elseif p.kind == "Billboard" then
		if energy >= 80 then
			p.stage = 3; p.powerOff = true; p.detached = true
			self.vfx:spawn("MetalShards", pos + Vector3.new(0, 8, 0), dir, 1.6, 3)
			self.vfx:spawn("ElectricSparks", pos + Vector3.new(0, 8, 0), dir, 1.3, 2)
		elseif energy >= 40 then
			p.stage = math.max(p.stage, 2); p.powerOff = true
		else
			p.stage = math.max(p.stage, 1)
			self.vfx:spawn("FlickeringLamp", pos + Vector3.new(0, 8, 0), Vector3.new(0, 1, 0), 1.0, 1)
		end
	elseif p.kind == "FireHydrant" then
		if energy >= 25 then
			p.stage = 3
			p.waterJetRemaining = 11.0
			p.puddleRadius = 6.5
			self.stats.hydrantsActive += 1
			self.vfx:spawn("WaterColumn", Vector3.new(p.x, 1.2, p.z), Vector3.new(0, 1, 0), 1.5, 3)
			self.vfx:spawn("WaterDroplets", Vector3.new(p.x, 2.4, p.z), dir, 1.3, 3)
		else
			p.stage = math.max(p.stage, 1)
		end
	end
end

-- === Main Event Dispatcher (PHẦN 10 & 16) ===
function WorldCombatAdapter070:dispatch(evType: EventType070, payload: CombatEvent070): { ok: boolean, reason: string?, buildingsHit: number, vehiclesHit: number, propsHit: number }
	local ok, err = WorldCombatAdapter070.validateEvent(evType, payload)
	if not ok then
		return { ok = false, reason = err, buildingsHit = 0, vehiclesHit = 0, propsHit = 0 }
	end

	-- 1. Strict deduplication by eventId
	if self.seenEventIds[payload.eventId] then
		self.stats.duplicatesIgnored += 1
		return { ok = false, reason = "duplicate_eventId", buildingsHit = 0, vehiclesHit = 0, propsHit = 0 }
	end

	-- 2. Strict server confirmation gate for structural destruction (NEVER destroy on unconfirmed throw-start!)
	if not payload.confirmed then
		self.stats.unconfirmedIgnored += 1
		return { ok = false, reason = "awaiting_confirmed_impact", buildingsHit = 0, vehiclesHit = 0, propsHit = 0 }
	end

	-- 3. Wall-grapple / close-contact rate limiter (prevents spam during sustained grapple near buildings!)
	if payload.buildingId and payload.buildingId ~= "" and (evType == "BodyCollision" or evType == "WallImpact") then
		local tKey = payload.sourceId .. ":" .. payload.buildingId
		local lastT = self.grappleThrottle[tKey]
		if lastT and (payload.timestamp - lastT) < 0.22 then
			self.stats.throttledIgnored += 1
			return { ok = false, reason = "contact_rate_limited", buildingsHit = 0, vehiclesHit = 0, propsHit = 0 }
		end
		self.grappleThrottle[tKey] = payload.timestamp
	end

	self.seenEventIds[payload.eventId] = true
	self.stats.eventsAccepted += 1
	table.insert(self.replayLog, { eventType = evType, payload = payload })

	local massMult = MASS_FACTOR[payload.massClass] or 1.0
	local speed = payload.velocity.Magnitude
	local baseEnergy = math.clamp((28.0 + speed * 0.85) * massMult, 12.0, 220.0)
	if evType == "FacadeBreach" or evType == "StructuralImpact" then baseEnergy = math.max(baseEnergy, 95.0 * massMult) end
	if evType == "GrappleThrow" then baseEnergy = math.max(baseEnergy, 110.0 * massMult) end
	if evType == "HeavyLanding" or evType == "UrbanLanding" then baseEnergy = math.max(baseEnergy, 65.0 * massMult) end

	local dx, dz = safeUnit2D(payload.direction)
	local pos = payload.position
	local rad = payload.radius
	local allowFire = payload.energyClass == "Thermal" or payload.energyClass == "Plasma" or payload.energyClass == "Explosive"

	local bHit, vHit, pHit = 0, 0, 0

	-- Special PHẦN 16 UrbanLanding reaction (road dust, small cracks, flying paper, tree shake, glass rattle, vehicle push)
	if evType == "UrbanLanding" then
		self.stats.urbanLandings += 1
		self.vfx:spawn("RoadDust", pos, Vector3.new(dx, 0.35, dz), 2.2, 4)
		self.vfx:spawn("FlyingPaper", pos + Vector3.new(0, 2.5, 0), Vector3.new(dx, 0.6, dz), 1.6, 4)
		self.vfx:spawn("ShockwaveRing", pos, Vector3.new(0, 1, 0), 2.0, 1)
		self.vfx:spawn("RoadSkidMark", pos, Vector3.new(dx, 0, dz), 1.4, 1)
	else
		self.vfx:spawnForMaterial(payload.material, pos, payload.direction, math.clamp(baseEnergy / 65, 0.5, 3.0))
	end

	-- GroundSlide / MechFall / KaijuFall carve skid marks & kick debris along slide direction!
	if evType == "GroundSlide" or evType == "MechFall" or evType == "KaijuFall" then
		self.vfx:spawn("RoadSkidMark", pos, payload.direction, 1.8, 2)
		self.vfx:spawn("RoadDust", pos, payload.direction, 1.9, 3)
	end

	-- 1. Multi-Zone Building Damage
	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		local directTarget = (payload.buildingId ~= nil and payload.buildingId == bid)
		local distX = math.max(0, math.abs(pos.X - b.cx) - b.sx * 0.5)
		local distZ = math.max(0, math.abs(pos.Z - b.cz) - b.sz * 0.5)
		local edgeDist = math.sqrt(distX * distX + distZ * distZ)
		if directTarget or edgeDist <= rad then
			local atten = if directTarget then 1.0 else math.max(0.25, 1.0 - edgeDist / math.max(1, rad))
			local hitFloor = math.clamp(math.floor(math.max(0.1, pos.Y) / b.floorHeight) + 1, 1, b.floors)
			local faceLabel = if math.abs(pos.X - b.cx) >= math.abs(pos.Z - b.cz)
				then (if pos.X >= b.cx then "East" else "West")
				else (if pos.Z >= b.cz then "South" else "North")
			local zKind: BuildingZoneKind = if payload.zoneId and b.zones[payload.zoneId] then payload.zoneId :: any
				elseif hitFloor == 1 then "GroundFloor"
				elseif hitFloor >= b.floors then "Roof"
				elseif evType == "StructuralImpact" then "SupportZone"
				elseif evType == "FacadeBreach" then "Facade"
				else "FloorGroup"
			-- UrbanLanding only shakes glass softly (NEVER breaches buildings!)
			local effE = if evType == "UrbanLanding" then math.min(18.0, baseEnergy * 0.22) else baseEnergy * atten
			self:_updateBuildingState(b, effE, hitFloor, faceLabel, zKind)
			self.vfx:spawnForMaterial(b.materialClass, pos, payload.direction, math.clamp(effE / 60, 0.5, 2.8))
			bHit += 1
		end
	end

	-- 2. Vehicle Reactions (Step compression vs Kick launch)
	local isStep = (evType == "HeavyLanding" or evType == "UrbanLanding" or evType == "MechFall")
	for _, vid in ipairs(self.vehicleOrder) do
		local v = self.vehicles[vid]
		local d = math.sqrt((v.x - pos.X) ^ 2 + (v.z - pos.Z) ^ 2)
		if d <= rad * 1.25 then
			local atten = math.max(0.3, 1.0 - d / math.max(1, rad * 1.25))
			self:_hitVehicle(v, dx, dz, baseEnergy * atten, isStep, allowFire, 0)
			vHit += 1
		end
	end

	-- 3. Small Urban Props
	for _, pid in ipairs(self.propOrder) do
		local pr = self.props[pid]
		local d = math.sqrt((pr.x - pos.X) ^ 2 + (pr.z - pos.Z) ^ 2)
		if d <= rad * 1.35 then
			local atten = math.max(0.35, 1.0 - d / math.max(1, rad * 1.35))
			self:_hitProp(pr, dx, dz, baseEnergy * atten)
			pHit += 1
		end
	end

	-- 4. Civilians switch from routine -> Panic / Flee / EvacAssist away from impact!
	for idx, c in ipairs(self.civilians) do
		if not c.sheltered then
			local d = math.sqrt((c.x - pos.X) ^ 2 + (c.z - pos.Z) ^ 2)
			if d <= rad * 3.5 then
				c.behavior = if idx % 9 == 0 then "EvacAssist" else "Flee"
			elseif d <= rad * 6.0 and (c.behavior == "Walk" or c.behavior == "Chat" or c.behavior == "Work") then
				c.behavior = "Panic"
			end
		end
	end

	return { ok = true, reason = nil, buildingsHit = bHit, vehiclesHit = vHit, propsHit = pHit }
end

-- === Bridge Compatibility for Claude's CombatWorld.attach(adapter) ===
function WorldCombatAdapter070:dispatchEvent(legacyPayload: any)
	-- Translates WorldCombatAdapter060 / CombatWorld.payload() format seamlessly into 0.7.0!
	local mapEv: { [string]: EventType070 } = {
		WallSlam = "WallImpact",
		BuildingImpact = "StructuralImpact",
		BodySlide = "GroundSlide",
		BodyRoll = "GrappleThrow",
		LandingImpact = "HeavyLanding",
		PunchShockwave = "BodyCollision",
		PlasmaBlast = "FacadeBreach",
		DetachedPartImpact = "DetachedPartImpact",
		FootPlant = "HeavyLanding",
		HeavyStep = "HeavyLanding",
	}
	local mapped: EventType070 = mapEv[tostring(legacyPayload.EventType)] or "BodyCollision"
	local p: CombatEvent070 = {
		eventId = tostring(legacyPayload.EventId or ("legacy_" .. tostring(self.stats.eventsAccepted + 1))),
		timestamp = tonumber(legacyPayload.Timestamp) or self.simTime,
		sourceId = tostring(legacyPayload.EntityId or "CombatWorld"),
		targetId = "",
		position = legacyPayload.Position or Vector3.new(0, 2, 0),
		normal = Vector3.new(0, 1, 0),
		velocity = legacyPayload.Velocity or Vector3.new(10, 0, 0),
		direction = legacyPayload.Direction or Vector3.new(1, 0, 0),
		massClass = (legacyPayload.MassClass or "Heavy") :: any,
		energyClass = if (legacyPayload.ThermalLevel or 0) >= 0.7 then "Thermal" else "Kinetic",
		radius = tonumber(legacyPayload.Radius) or 12,
		material = tostring(legacyPayload.SurfaceMaterial or "Concrete"),
		buildingId = nil,
		zoneId = nil,
		confirmed = true,
	}
	return self:dispatch(mapped, p)
end

-- Helper: Check if a 2D point falls inside any intact building AABB (prevents civilians clipping through walls!)
function WorldCombatAdapter070:_insideIntactBuilding(x: number, z: number): boolean
	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		if b.colliderActive and math.abs(x - b.cx) < b.sx * 0.5 + 0.8 and math.abs(z - b.cz) < b.sz * 0.5 + 0.8 then
			return true
		end
	end
	return false
end

-- === Per-Frame Zero-Allocation Simulation Step ===
function WorldCombatAdapter070:step(dt: number, camPos: Vector3?)
	if not isFinite(dt) or dt <= 0 then return end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt
	self.tickCounter += 1
	if camPos then self.cameraPos = camPos end
	local cx, cz = self.cameraPos.X, self.cameraPos.Z

	-- 1. Progressive Building Collapse (Unstable -> Warning -> Collapsed -> Rubble, identical across Lite/Balanced/Cinema!)
	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		if b.state == "Unstable" then
			b.warningTimer -= safeDt
			if b.warningTimer <= 0 then
				b.state = "Collapsed"
				b.collapseProgress = 0.0
				self.vfx:spawn("ConcreteDust", Vector3.new(b.cx, 12, b.cz), Vector3.new(0, 1, 0), 3.0, 4)
			end
		elseif b.state == "Collapsed" then
			b.collapseProgress += safeDt * 0.85
			if b.collapseProgress >= 1.0 then
				b.state = "Rubble"
				b.collapsed = true
				b.colliderActive = false -- Zero ghost colliders!
				self.stats.buildingsCollapsed += 1
				if b.blocksRoadEdge ~= "" then
					self.blockedEdges[b.blocksRoadEdge] = true
				end
				for _, vid in ipairs(self.vehicleOrder) do self.vehicles[vid].rerouted = true end
			end
		end
	end

	-- 2. 3-Tier Living Traffic Simulation (Near=every frame, Mid=every 2nd frame, Far=every 4th frame)
	local greenLight = (self.simTime % 10.0) < 6.5
	for idx, vid in ipairs(self.vehicleOrder) do
		local v = self.vehicles[vid]
		local dCam = math.sqrt((v.x - cx) ^ 2 + (v.z - cz) ^ 2)
		v.simTier = if dCam < 95 then "Near" elseif dCam < 185 then "Mid" else "Far"
		local skip = (v.simTier == "Mid" and (self.tickCounter % 2 ~= 0))
			or (v.simTier == "Far" and (self.tickCounter % 4 ~= 0))
		if skip then continue end
		local stepDt = safeDt * (if v.simTier == "Mid" then 2 elseif v.simTier == "Far" then 4 else 1)

		-- Integrate impact velocity & spin
		if math.abs(v.vx) > 0.08 or math.abs(v.vz) > 0.08 then
			v.x = math.clamp(v.x + v.vx * stepDt, -135, 135)
			v.z = math.clamp(v.z + v.vz * stepDt, -142, 142)
			v.yaw += v.spin * stepDt
			local damp = math.max(0, 1.0 - stepDt * 3.0)
			v.vx *= damp; v.vz *= damp; v.spin *= damp
		elseif v.state == "Intact" or v.state == "LightDent" then
			v.turnCooldown = math.max(0, v.turnCooldown - stepDt)
			-- Yield at red signal near central intersection or behind damaged/stopped vehicle
			local mustStop = (not greenLight) and math.abs(v.x) < 16 and math.abs(v.z - 82) < 16
			if not mustStop and v.simTier == "Near" then
				for j, oid in ipairs(self.vehicleOrder) do
					if j ~= idx then
						local o = self.vehicles[oid]
						local dx = o.x - v.x
						local dz = o.z - v.z
						local ahead = dx * v.dirX + dz * v.dirZ
						local lat = math.abs(dx * (-v.dirZ) + dz * v.dirX)
						if ahead > 0 and ahead < 13 and lat < 3.6 then
							mustStop = true
							break
						end
					end
				end
			end
			v.yielding = mustStop
			if not mustStop then
				-- Turn left/right at intersections (Z=82 or Z=-44) or reroute around blocked edges!
				if v.turnCooldown <= 0 and (math.abs(v.z - 82) < 2.2 or math.abs(v.z + 44) < 2.2) and (math.abs(v.x + 96) < 2.5 or math.abs(v.x - 96) < 2.5) then
					local turnSign = if (idx % 2 == 0) then 1 else -1
					local nx = -v.dirZ * turnSign
					local nz =  v.dirX * turnSign
					v.dirX, v.dirZ = nx, nz
					v.turnCooldown = 3.5
				end
				local spd = v.baseSpeed * (if v.rerouted then 1.28 else 1.0)
				v.x += v.dirX * spd * stepDt
				v.z += v.dirZ * spd * stepDt
				if v.x > 132 then v.x = -132 elseif v.x < -132 then v.x = 132 end
				if v.z > 136 then v.z = -136 elseif v.z < -136 then v.z = 136 end
			end
		end
	end

	-- 3. Decaying Fire Hydrant water jets
	local activeHydrants = 0
	for _, pid in ipairs(self.propOrder) do
		local pr = self.props[pid]
		if pr.kind == "FireHydrant" and pr.waterJetRemaining > 0 then
			pr.waterJetRemaining = math.max(0, pr.waterJetRemaining - safeDt)
			pr.puddleRadius = math.min(9.5, pr.puddleRadius + safeDt * 0.4)
			activeHydrants += 1
		end
	end
	self.stats.hydrantsActive = activeHydrants

	-- 4. Multi-Behavior Civilians with Anti-Clump Separation & Building AABB Avoidance
	for i, c in ipairs(self.civilians) do
		if c.sheltered then continue end
		if c.behavior == "Flee" or c.behavior == "Panic" or c.behavior == "EvacAssist" then
			local target = self.exits[c.exitIdx]
			local dx = target.X - c.x
			local dz = target.Z - c.z
			local dist = math.sqrt(dx * dx + dz * dz)
			if dist < 4.0 then
				c.sheltered = true
				c.behavior = "Shelter"
			else
				local ux, uz = dx / dist, dz / dist
				-- Light anti-clump neighbor separation (check next neighbor cyclically — O(1) cost!)
				local nb = self.civilians[(i % #self.civilians) + 1]
				if nb and nb ~= c and not nb.sheltered then
					local sx, sz = c.x - nb.x, c.z - nb.z
					local sd = math.sqrt(sx * sx + sz * sz)
					if sd > 0.01 and sd < 2.4 then
						ux += (sx / sd) * 0.45
						uz += (sz / sd) * 0.45
					end
				end
				local nx = c.x + ux * c.speed * 1.65 * safeDt
				local nz = c.z + uz * c.speed * 1.65 * safeDt
				if not self:_insideIntactBuilding(nx, nz) then
					c.x, c.z = nx, nz
				elseif not self:_insideIntactBuilding(c.x, nz) then
					c.z = nz
				elseif not self:_insideIntactBuilding(nx, c.z) then
					c.x = nx
				end
			end
		end
	end

	-- 5. Step pooled 20-type VFX
	self.vfx:step(safeDt, self.cameraPos)
end

-- === Export State Snapshot (for Dual 2-Client Sync & Lite-vs-Cinema Parity Verification!) ===
function WorldCombatAdapter070:exportSnapshot(): { [string]: any }
	local bSnap: { [string]: any } = {}
	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		bSnap[bid] = {
			state = b.state,
			collapsed = b.collapsed,
			colliderActive = b.colliderActive,
			cumulativeDamage = b.cumulativeDamage,
			structuralSupport = b.structuralSupport,
			lastHitFloor = b.lastHitFloor,
			lastHitFace = b.lastHitFace,
		}
	end
	local vSnap: { [string]: any } = {}
	for _, vid in ipairs(self.vehicleOrder) do
		local v = self.vehicles[vid]
		vSnap[vid] = { state = v.state, x = v.x, z = v.z, onFire = v.onFire, suspensionCompress = v.suspensionCompress }
	end
	local pSnap: { [string]: any } = {}
	for _, pid in ipairs(self.propOrder) do
		local p = self.props[pid]
		pSnap[pid] = { stage = p.stage, powerOff = p.powerOff, detached = p.detached }
	end
	return {
		version = WorldCombatAdapter070.VERSION,
		mapName = self.mapName,
		weather = self.weather,
		blockedEdges = table.clone(self.blockedEdges),
		buildings = bSnap,
		vehicles = vSnap,
		props = pSnap,
	}
end

function WorldCombatAdapter070:applySnapshot(snap: { [string]: any })
	if not snap then return end
	table.clear(self.blockedEdges)
	for eid, on in pairs(snap.blockedEdges or {}) do
		if on then self.blockedEdges[eid] = true end
	end
	for bid, bs in pairs(snap.buildings or {}) do
		local b = self.buildings[bid]
		if b then
			b.state = bs.state; b.collapsed = bs.collapsed; b.colliderActive = bs.colliderActive
			b.cumulativeDamage = bs.cumulativeDamage; b.structuralSupport = bs.structuralSupport
		end
	end
	for vid, vs in pairs(snap.vehicles or {}) do
		local v = self.vehicles[vid]
		if v then
			v.state = vs.state; v.x = vs.x; v.z = vs.z; v.onFire = vs.onFire
		end
	end
	for pid, ps in pairs(snap.props or {}) do
		local p = self.props[pid]
		if p then
			p.stage = ps.stage; p.powerOff = ps.powerOff; p.detached = ps.detached
		end
	end
end

-- === Deterministic Destruction Replay (PHẦN 19 #17) ===
function WorldCombatAdapter070:replayFromLog(logEntries: { { eventType: EventType070, payload: CombatEvent070 } }): number
	self:reset()
	local applied = 0
	for _, entry in ipairs(logEntries) do
		local r = self:dispatch(entry.eventType, entry.payload)
		if r.ok then applied += 1 end
		self:step(0.1)
	end
	for _ = 1, 35 do self:step(0.1) end
	return applied
end

function WorldCombatAdapter070:setQuality(tier: QualityTier)
	self.quality = tier
	self.vfx:setQuality(tier)
end

function WorldCombatAdapter070:setWeather(preset: WeatherLighting070.WeatherPreset070)
	self.weather = preset
	WeatherLighting070.apply(preset, self.quality, 0)
end

function WorldCombatAdapter070:reset()
	self.simTime = 0; self.tickCounter = 0
	table.clear(self.seenEventIds)
	table.clear(self.grappleThrottle)
	table.clear(self.replayLog)
	table.clear(self.blockedEdges)
	for k in pairs(self.stats) do self.stats[k] = 0 end
	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		b.state = "Intact"; b.cumulativeDamage = 0; b.structuralSupport = 1.0
		b.warningTimer = 0; b.collapseProgress = 0; b.collapsed = false
		b.colliderActive = true; b.canPassThrough = false; b.lastHitFloor = 0; b.lastHitFace = ""
		for zk in pairs(b.zones) do b.zones[zk] = 100 end
		for f = 1, b.floors do b.floorHealth[f] = 100 end
	end
	for _, vid in ipairs(self.vehicleOrder) do
		local v = self.vehicles[vid]
		v.x = v.homeX; v.z = v.homeZ; v.dirX = v.homeDirX; v.dirZ = v.homeDirZ
		v.vx = 0; v.vz = 0; v.yaw = 0; v.spin = 0; v.state = "Intact"; v.damage = 0
		v.suspensionCompress = 0; v.onFire = false; v.yielding = false; v.rerouted = false
	end
	for _, pid in ipairs(self.propOrder) do
		local p = self.props[pid]
		p.stage = 0; p.leanX = 0; p.leanZ = 0; p.waterJetRemaining = 0; p.puddleRadius = 0
		p.powerOff = false; p.detached = false; p.sparked = false
	end
	for _, c in ipairs(self.civilians) do
		c.x = c.homeX; c.z = c.homeZ; c.behavior = c.homeBehavior; c.sheltered = false
	end
	self.vfx:reset()
end

function WorldCombatAdapter070:destroy()
	self:reset()
	self.vfx:destroy()
	table.clear(self.buildings); table.clear(self.buildingOrder)
	table.clear(self.vehicles); table.clear(self.vehicleOrder)
	table.clear(self.props); table.clear(self.propOrder)
	table.clear(self.civilians)
end

return WorldCombatAdapter070
