--!strict
-- src/client/MilitarySupport080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 4: Environmental Military & Emergency Support Force
-- 10 distinct ambient/cinematic support unit types (STRICTLY separate from Claude's robot transport helicopters!).
-- Features: route patrol, perimeter approach, danger/collapse retreat, searchlight sweeps,
-- evacuation support, weather reaction & read-only server visual support adapter (NEVER decides gameplay damage!).

local MilitarySupport080 = {}
MilitarySupport080.__index = MilitarySupport080
MilitarySupport080.VERSION = "0.8.0"

export type SupportUnitKind =
	"ArmoredVehicle"
	| "CommandVehicle"
	| "TransportTruck"
	| "RescueVehicle"
	| "ReconHelicopter"
	| "RescueHelicopter"
	| "SupportAircraft"
	| "PatrolBoat"
	| "ObserverDrone"
	| "MobileCommandPost"

export type UnitBehaviorState =
	"PATROL"
	| "APPROACH_PERIMETER"
	| "SEARCHLIGHT_SWEEP"
	| "EVAC_ASSIST"
	| "RETREAT_DANGER"
	| "WEATHER_HOLD"
	| "STATIONED"

export type SupportUnit = {
	id: string,
	kind: SupportUnitKind,
	domain: "GROUND" | "AIR" | "SEA",
	x: number, y: number, z: number,
	homeX: number, homeY: number, homeZ: number,
	vx: number, vz: number,
	yaw: number,
	speed: number,
	state: UnitBehaviorState,
	searchlightActive: boolean,
	searchlightAngle: number,
	warningBeaconActive: boolean,
	rotorWashStrength: number,
	headlightBoost: number,
	engineSmokeRate: number,
}

MilitarySupport080.UNIT_KINDS = {
	"ArmoredVehicle",
	"CommandVehicle",
	"TransportTruck",
	"RescueVehicle",
	"ReconHelicopter",
	"RescueHelicopter",
	"SupportAircraft",
	"PatrolBoat",
	"ObserverDrone",
	"MobileCommandPost",
} :: { SupportUnitKind }

local UNIT_TEMPLATES: { [SupportUnitKind]: { domain: "GROUND" | "AIR" | "SEA", alt: number, speed: number, light: boolean, rotor: number } } = {
	ArmoredVehicle    = { domain = "GROUND", alt = 0.0,  speed = 11.0, light = true,  rotor = 0.0 },
	CommandVehicle    = { domain = "GROUND", alt = 0.0,  speed = 9.5,  light = true,  rotor = 0.0 },
	TransportTruck    = { domain = "GROUND", alt = 0.0,  speed = 10.0, light = true,  rotor = 0.0 },
	RescueVehicle     = { domain = "GROUND", alt = 0.0,  speed = 13.5, light = true,  rotor = 0.0 },
	ReconHelicopter   = { domain = "AIR",    alt = 44.0, speed = 22.0, light = true,  rotor = 1.0 },
	RescueHelicopter  = { domain = "AIR",    alt = 36.0, speed = 18.0, light = true,  rotor = 0.9 },
	SupportAircraft   = { domain = "AIR",    alt = 78.0, speed = 46.0, light = false, rotor = 0.0 },
	PatrolBoat        = { domain = "SEA",    alt = 0.0,  speed = 12.0, light = true,  rotor = 0.0 },
	ObserverDrone     = { domain = "AIR",    alt = 28.0, speed = 20.0, light = true,  rotor = 0.2 },
	MobileCommandPost = { domain = "GROUND", alt = 0.0,  speed = 0.0,  light = true,  rotor = 0.0 },
}

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function MilitarySupport080.new(mapName: string?)
	local self: any = setmetatable({}, MilitarySupport080)
	self.mapName = mapName or "Shanghai"
	self.simTime = 0.0
	self.isNightOrBlackout = true
	self.stormIntensity = 0.0
	self.units = {} :: { SupportUnit }
	self.dangerZones = {} :: { { x: number, z: number, radius: number, ttl: number } }
	self.visualSupportCueCount = 0
	self.stats = {
		unitsActive = 0,
		retreatsTriggered = 0,
		searchlightsOn = 0,
		serverVisualCuesHandled = 0,
	}
	self:spawnDefaultFormation()
	return self
end

function MilitarySupport080.spawnDefaultFormation(self: any)
	table.clear(self.units)
	local placements: { { kind: SupportUnitKind, x: number, z: number } } = {
		{ kind = "ArmoredVehicle",    x = -96, z =  72 },
		{ kind = "CommandVehicle",    x =  96, z =  82 },
		{ kind = "TransportTruck",    x = -96, z =  96 },
		{ kind = "RescueVehicle",     x =  96, z =  56 },
		{ kind = "ReconHelicopter",   x = -58, z = -30 },
		{ kind = "RescueHelicopter",  x =  62, z =  45 },
		{ kind = "SupportAircraft",   x = -140,z = -90 },
		{ kind = "PatrolBoat",        x = -24, z = -148 },
		{ kind = "ObserverDrone",     x =  22, z =  12 },
		{ kind = "MobileCommandPost", x = -112,z = 114 },
	}
	for idx, pl in ipairs(placements) do
		local tpl = UNIT_TEMPLATES[pl.kind]
		local u: SupportUnit = {
			id = string.format("MIL_%02d_%s", idx, pl.kind),
			kind = pl.kind,
			domain = tpl.domain,
			x = pl.x, y = tpl.alt, z = pl.z,
			homeX = pl.x, homeY = tpl.alt, homeZ = pl.z,
			vx = 0, vz = 0, yaw = 0,
			speed = tpl.speed,
			state = if pl.kind == "MobileCommandPost" then "STATIONED" else "PATROL",
			searchlightActive = tpl.light,
			searchlightAngle = idx * 0.7,
			warningBeaconActive = true,
			rotorWashStrength = tpl.rotor,
			headlightBoost = 1.0,
			engineSmokeRate = if tpl.domain == "GROUND" then 0.35 else 0.15,
		}
		table.insert(self.units, u)
	end
	self.stats.unitsActive = #self.units
end

function MilitarySupport080.notifyCollapseOrDanger(self: any, x: number, z: number, radius: number)
	table.insert(self.dangerZones, {
		x = finite(x, 0), z = finite(z, 0),
		radius = math.clamp(finite(radius, 35), 10, 120),
		ttl = 12.0,
	})
end

function MilitarySupport080.setEnvironmentConditions(self: any, isNightOrBlackout: boolean, stormIntensity: number)
	self.isNightOrBlackout = isNightOrBlackout
	self.stormIntensity = math.clamp(finite(stormIntensity, 0), 0, 1)
end

-- Read-only visual adapter if Claude's server emits ambient military support cues (NEVER calculates gameplay damage!)
function MilitarySupport080.onServerSupportVisualEvent(self: any, cue: { kind: string, x: number?, z: number? }): boolean
	if type(cue) ~= "table" or type(cue.kind) ~= "string" then return false end
	self.stats.serverVisualCuesHandled += 1
	self.visualSupportCueCount += 1
	local tx, tz = finite(cue.x, 0), finite(cue.z, 0)
	for _, u in ipairs(self.units) do
		if u.kind == "ReconHelicopter" or u.kind == "ObserverDrone" then
			u.state = "SEARCHLIGHT_SWEEP"
			u.searchlightActive = true
			u.yaw = math.atan2(tx - u.x, tz - u.z)
		elseif u.kind == "RescueVehicle" or u.kind == "RescueHelicopter" then
			u.state = "EVAC_ASSIST"
		end
	end
	return true
end

function MilitarySupport080.step(self: any, dt: number, combatCenterX: number?, combatCenterZ: number?)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt
	local cx, cz = finite(combatCenterX, 0), finite(combatCenterZ, 0)

	for i = #self.dangerZones, 1, -1 do
		self.dangerZones[i].ttl -= safeDt
		if self.dangerZones[i].ttl <= 0 then table.remove(self.dangerZones, i) end
	end

	local lightsOn = 0
	for idx, u in ipairs(self.units) do
		u.headlightBoost = if self.isNightOrBlackout then 1.65 else 0.9
		u.searchlightActive = self.isNightOrBlackout or u.state == "SEARCHLIGHT_SWEEP"
		if u.searchlightActive then
			u.searchlightAngle += safeDt * 1.15
			lightsOn += 1
		end
		if u.kind == "MobileCommandPost" then
			u.state = "STATIONED"
			continue
		end

		-- Check if unit must retreat from collapsing building / danger zone
		local retreating = false
		for _, dz in ipairs(self.dangerZones) do
			local dx, dzDist = u.x - dz.x, u.z - dz.z
			local d = math.sqrt(dx * dx + dzDist * dzDist)
			if d < dz.radius then
				retreating = true
				if u.state ~= "RETREAT_DANGER" then
					u.state = "RETREAT_DANGER"
					self.stats.retreatsTriggered += 1
				end
				local inv = 1 / math.max(0.1, d)
				u.x = math.clamp(u.x + dx * inv * u.speed * 1.25 * safeDt, -155, 155)
				u.z = math.clamp(u.z + dzDist * inv * u.speed * 1.25 * safeDt, -165, 165)
				break
			end
		end
		if retreating then continue end

		-- Severe storm slows light air units into weather hold
		if u.domain == "AIR" and self.stormIntensity >= 0.85 and u.kind == "ObserverDrone" then
			u.state = "WEATHER_HOLD"
			continue
		end

		-- Orbital air patrol / perimeter vehicle patrol / sea patrol
		local spdScale = 1.0 - self.stormIntensity * 0.25
		if u.domain == "AIR" then
			local ang = self.simTime * (0.28 + idx * 0.04) * spdScale + idx
			local rad = if u.kind == "SupportAircraft" then 135 else 68
			u.x = cx + math.cos(ang) * rad
			u.z = cz + math.sin(ang) * rad
			u.yaw = ang + math.pi * 0.5
			if u.state == "RETREAT_DANGER" or u.state == "WEATHER_HOLD" then u.state = "SEARCHLIGHT_SWEEP" end
		elseif u.domain == "SEA" then
			u.x = math.sin(self.simTime * 0.25 + idx) * 88
			u.z = -148 + math.cos(self.simTime * 0.18) * 10
			u.yaw = math.atan2(math.cos(self.simTime * 0.25), 0.1)
			u.state = "PATROL"
		else
			-- Ground units cruise safely on West/East perimeter loops X=+-96
			local dirZ = if idx % 2 == 0 then 1 else -1
			u.z += dirZ * u.speed * spdScale * safeDt
			if u.z > 118 then u.z = -96 elseif u.z < -96 then u.z = 118 end
			u.state = if u.kind == "RescueVehicle" then "EVAC_ASSIST" else "APPROACH_PERIMETER"
		end
	end
	self.stats.searchlightsOn = lightsOn
end

function MilitarySupport080.reset(self: any)
	self.simTime = 0; self.stormIntensity = 0; self.visualSupportCueCount = 0
	table.clear(self.dangerZones)
	for k in pairs(self.stats) do self.stats[k] = 0 end
	self:spawnDefaultFormation()
end

return MilitarySupport080
