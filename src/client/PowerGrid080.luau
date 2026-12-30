--!strict
-- src/client/PowerGrid080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 6: Dynamic City Power Grid & Cascading Blackout
-- Independent 5-state power zones: POWERED -> UNSTABLE -> BLACKOUT -> EMERGENCY_POWER -> RESTORING -> POWERED.
-- Features:
--   * Cascading blackout wave between adjacent districts under gameplay fault rules
--   * Hospital zone ALWAYS transitions to backup EMERGENCY_POWER (never stays dark!)
--   * Controls window lights, billboard flicker, street lamps, traffic caution blink, rescue high-beam boost
--   * Guarantees minimum gameplay visibility floor (ambient >= 86 RGB & telegraph beacons stay 100% readable!)
--   * Zero runtime Instance.new!

local PowerGrid080 = {}
PowerGrid080.__index = PowerGrid080
PowerGrid080.VERSION = "0.8.0"

export type PowerState080 = "POWERED" | "UNSTABLE" | "BLACKOUT" | "EMERGENCY_POWER" | "RESTORING"

export type PowerZoneSpec = {
	id: string,
	nameVi: string,
	isHospital: boolean?,
	neighbors: { string },
	restoreDuration: number?,
}

export type PowerZoneRuntime = {
	id: string,
	nameVi: string,
	isHospital: boolean,
	neighbors: { string },
	state: PowerState080,
	stability: number,           -- 0..1
	timer: number,
	restoreDuration: number,
	windowBrightness: number,    -- 0..1
	billboardFlicker: number,    -- 0..1
	streetLampOn: boolean,
	trafficWarningMode: boolean,
	emergencyLightsOn: boolean,
	rescueHighBeamBoost: number, -- 1.0 normal, 1.65 blackout
}

PowerGrid080.STATES = { "POWERED", "UNSTABLE", "BLACKOUT", "EMERGENCY_POWER", "RESTORING" } :: { PowerState080 }
PowerGrid080.MIN_AMBIENT_FLOOR_RGB = { 86, 98, 118 } -- Guarantees combat silhouettes NEVER turn pitch black!

local DEFAULT_ZONES: { PowerZoneSpec } = {
	{ id = "Harbor",       nameVi = "Khu Bến Cảng",       neighbors = { "Downtown", "Transit" },            restoreDuration = 22 },
	{ id = "Downtown",     nameVi = "Trung Tâm Đại Lộ",   neighbors = { "Harbor", "Financial", "Hospital" },restoreDuration = 20 },
	{ id = "Financial",    nameVi = "Khu Tài Chính",      neighbors = { "Downtown", "Residential" },        restoreDuration = 24 },
	{ id = "Residential",  nameVi = "Khu Dân Cư",         neighbors = { "Financial", "EvacCorridor" },      restoreDuration = 18 },
	{ id = "Hospital",     nameVi = "Bệnh Viện Trung Tâm",isHospital = true, neighbors = { "Downtown", "EvacCorridor" }, restoreDuration = 10 },
	{ id = "Transit",      nameVi = "Hành Lang Giao Thông",neighbors = { "Harbor", "EvacCorridor" },        restoreDuration = 16 },
	{ id = "EvacCorridor", nameVi = "Tuyến Sơ Tán",       neighbors = { "Residential", "Hospital", "Transit" }, restoreDuration = 14 },
}

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function PowerGrid080.new(customZones: { PowerZoneSpec }?)
	local self = setmetatable({}, PowerGrid080)
	self.zones = {} :: { [string]: PowerZoneRuntime }
	self.zoneOrder = {} :: { string }
	self.pendingCascades = {} :: { { targetId: string, delay: number, severity: number } }
	self.simTime = 0.0
	self.stats = {
		blackoutEvents = 0,
		cascadesTriggered = 0,
		zonesRestored = 0,
		hospitalBackupsEngaged = 0,
	}

	for _, spec in ipairs(customZones or DEFAULT_ZONES) do
		local z: PowerZoneRuntime = {
			id = spec.id,
			nameVi = spec.nameVi,
			isHospital = spec.isHospital == true,
			neighbors = table.clone(spec.neighbors),
			state = "POWERED",
			stability = 1.0,
			timer = 0.0,
			restoreDuration = spec.restoreDuration or 18.0,
			windowBrightness = 1.0,
			billboardFlicker = 0.0,
			streetLampOn = true,
			trafficWarningMode = false,
			emergencyLightsOn = false,
			rescueHighBeamBoost = 1.0,
		}
		self.zones[spec.id] = z
		table.insert(self.zoneOrder, spec.id)
	end
	return self
end

function PowerGrid080:_applyOutputs(z: PowerZoneRuntime)
	if z.state == "POWERED" then
		z.windowBrightness = 1.0
		z.billboardFlicker = 0.0
		z.streetLampOn = true
		z.trafficWarningMode = false
		z.emergencyLightsOn = false
		z.rescueHighBeamBoost = 1.0
	elseif z.state == "UNSTABLE" then
		z.windowBrightness = 0.55 + 0.35 * math.abs(math.sin(self.simTime * 19.0))
		z.billboardFlicker = 0.85
		z.streetLampOn = math.sin(self.simTime * 14.0) > -0.35
		z.trafficWarningMode = true
		z.emergencyLightsOn = true
		z.rescueHighBeamBoost = 1.25
	elseif z.state == "BLACKOUT" then
		z.windowBrightness = 0.0
		z.billboardFlicker = 0.0
		z.streetLampOn = false
		z.trafficWarningMode = true
		z.emergencyLightsOn = true
		z.rescueHighBeamBoost = 1.65
	elseif z.state == "EMERGENCY_POWER" then
		z.windowBrightness = if z.isHospital then 0.72 else 0.24
		z.billboardFlicker = 0.15
		z.streetLampOn = z.isHospital
		z.trafficWarningMode = true
		z.emergencyLightsOn = true
		z.rescueHighBeamBoost = 1.50
	elseif z.state == "RESTORING" then
		local prog = math.clamp(z.timer / 3.5, 0.2, 0.95)
		z.windowBrightness = prog
		z.billboardFlicker = (1.0 - prog) * 0.5
		z.streetLampOn = prog > 0.45
		z.trafficWarningMode = prog < 0.7
		z.emergencyLightsOn = prog < 0.7
		z.rescueHighBeamBoost = 1.0 + (1.0 - prog) * 0.4
	end
end

-- Trigger fault on a district; cascadeDepth controls propagation to neighbors!
function PowerGrid080:triggerFault(zoneId: string, severity: number?, cascadeDepth: number?): boolean
	local z = self.zones[zoneId]
	if not z then return false end
	local sev = math.clamp(finite(severity, 0.75), 0.1, 1.0)
	local depth = math.clamp(math.floor(finite(cascadeDepth, 1)), 0, 2)

	z.stability = math.max(0.0, z.stability - sev)
	if z.isHospital then
		-- Hospital ALWAYS switches immediately onto backup EMERGENCY_POWER (never dark!)
		z.state = "EMERGENCY_POWER"
		z.timer = 0.0
		self.stats.hospitalBackupsEngaged += 1
	elseif z.stability <= 0.25 then
		z.state = "BLACKOUT"
		z.timer = 0.0
		self.stats.blackoutEvents += 1
	else
		z.state = "UNSTABLE"
		z.timer = 0.0
	end
	self:_applyOutputs(z)

	-- Schedule cascading wave to neighboring zones with realistic propagation delay (0.8s..1.8s)
	if depth > 0 and (z.state == "BLACKOUT" or z.state == "EMERGENCY_POWER") then
		for idx, nbId in ipairs(z.neighbors) do
			local nb = self.zones[nbId]
			if nb and nb.state == "POWERED" then
				table.insert(self.pendingCascades, {
					targetId = nbId,
					delay = 0.75 + idx * 0.55,
					severity = math.max(0.35, sev * 0.72),
				})
				self.stats.cascadesTriggered += 1
			end
		end
	end
	return true
end

function PowerGrid080:triggerCityWideBlackout(epicenterZoneId: string?): number
	local epic = epicenterZoneId or "Downtown"
	self:triggerFault(epic, 1.0, 2)
	local affected = 0
	for idx, zid in ipairs(self.zoneOrder) do
		if zid ~= epic then
			table.insert(self.pendingCascades, {
				targetId = zid,
				delay = 0.5 + idx * 0.45,
				severity = 0.90,
			})
			affected += 1
		end
	end
	return affected + 1
end

function PowerGrid080:beginRestore(zoneId: string): boolean
	local z = self.zones[zoneId]
	if not z or z.state == "POWERED" then return false end
	z.state = "RESTORING"
	z.timer = 0.0
	self:_applyOutputs(z)
	return true
end

function PowerGrid080:getPoweredCount(): (number, number)
	local powered = 0
	for _, zid in ipairs(self.zoneOrder) do
		local st = self.zones[zid].state
		if st == "POWERED" or st == "EMERGENCY_POWER" then
			powered += 1
		end
	end
	return powered, #self.zoneOrder
end

function PowerGrid080:getLightingReadability(): { ambientRGB: { number }, blackoutRatio: number, readable: boolean }
	local dark = 0
	for _, zid in ipairs(self.zoneOrder) do
		if self.zones[zid].state == "BLACKOUT" then dark += 1 end
	end
	local ratio = dark / math.max(1, #self.zoneOrder)
	local f = PowerGrid080.MIN_AMBIENT_FLOOR_RGB
	local amb = {
		math.max(f[1], math.floor(114 - ratio * 26)),
		math.max(f[2], math.floor(128 - ratio * 28)),
		math.max(f[3], math.floor(148 - ratio * 28)),
	}
	return { ambientRGB = amb, blackoutRatio = ratio, readable = amb[1] >= 86 }
end

function PowerGrid080:step(dt: number)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt

	-- Process delayed cascading blackout waves
	for i = #self.pendingCascades, 1, -1 do
		local c = self.pendingCascades[i]
		c.delay -= safeDt
		if c.delay <= 0 then
			table.remove(self.pendingCascades, i)
			self:triggerFault(c.targetId, c.severity, 0)
		end
	end

	-- Advance each zone's state machine
	for _, zid in ipairs(self.zoneOrder) do
		local z = self.zones[zid]
		z.timer += safeDt
		if z.state == "UNSTABLE" and z.timer >= 3.2 then
			z.state = if z.isHospital then "EMERGENCY_POWER" else "BLACKOUT"
			z.timer = 0.0
		elseif z.state == "BLACKOUT" and z.timer >= 4.5 then
			-- Buildings bring emergency stair/rooftop/lobby lights online automatically
			z.state = "EMERGENCY_POWER"
			z.timer = 0.0
		elseif z.state == "EMERGENCY_POWER" and z.timer >= z.restoreDuration then
			z.state = "RESTORING"
			z.timer = 0.0
		elseif z.state == "RESTORING" and z.timer >= 3.5 then
			z.state = "POWERED"
			z.stability = 1.0
			z.timer = 0.0
			self.stats.zonesRestored += 1
		end
		self:_applyOutputs(z)
	end
end

function PowerGrid080:reset()
	self.simTime = 0
	table.clear(self.pendingCascades)
	for k in pairs(self.stats) do self.stats[k] = 0 end
	for _, zid in ipairs(self.zoneOrder) do
		local z = self.zones[zid]
		z.state = "POWERED"; z.stability = 1.0; z.timer = 0.0
		self:_applyOutputs(z)
	end
end

return PowerGrid080
