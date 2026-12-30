--!strict
-- src/client/RescueEvacuation080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 5: Large-Scale Rescue & Evacuation System
-- Implements all 9 Rescue Zones + 8 Distinct NPC Roles + 3-Tier Crowd LOD (Near/Mid/Far).
-- Zero graphic injury; reroutes cleanly around blocked roads/collapses; stops safely at shelter/vehicles.

local RescueEvacuation080 = {}
RescueEvacuation080.__index = RescueEvacuation080
RescueEvacuation080.VERSION = "0.8.0"

export type RescueZoneKind =
	"AssemblyPoint"
	| "ReliefCenter"
	| "FieldHospital"
	| "Helipad"
	| "FireStation"
	| "UndergroundShelter"
	| "RescuePier"
	| "EmergencyExit"
	| "PriorityRescueLane"

export type NpcRole080 =
	"Civilian"
	| "OfficeWorker"
	| "FactoryWorker"
	| "RescueOperative"
	| "Firefighter"
	| "Medic"
	| "Coordinator"
	| "AmbulanceDriver"

export type NpcState080 =
	"ROUTINE"
	| "ALERT_CHECK"
	| "GROUPING"
	| "MOVING_TO_SHELTER"
	| "REROUTING"
	| "BOARDING_RESCUE"
	| "SHELTERED"

export type RescueZone = {
	id: string,
	kind: RescueZoneKind,
	x: number, z: number,
	capacity: number,
	occupants: number,
	blocked: boolean,
}

export type RescueNpc = {
	id: string,
	role: NpcRole080,
	x: number, z: number,
	homeX: number, homeZ: number,
	state: NpcState080,
	targetZoneIdx: number,
	speed: number,
	lodTier: "Near" | "Mid" | "Far",
	animPhase: number,
}

RescueEvacuation080.ZONE_KINDS = {
	"AssemblyPoint", "ReliefCenter", "FieldHospital", "Helipad", "FireStation",
	"UndergroundShelter", "RescuePier", "EmergencyExit", "PriorityRescueLane",
} :: { RescueZoneKind }

RescueEvacuation080.NPC_ROLES = {
	"Civilian", "OfficeWorker", "FactoryWorker", "RescueOperative",
	"Firefighter", "Medic", "Coordinator", "AmbulanceDriver",
} :: { NpcRole080 }

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function RescueEvacuation080.new(npcCount: number?)
	local self: any = setmetatable({}, RescueEvacuation080)
	self.simTime = 0.0
	self.tickCounter = 0
	self.alertActive = false
	self.evacOrdered = false
	self.blockedAreas = {} :: { { x: number, z: number, radius: number } }
	self.zones = {
		{ id = "RZ_01_Assembly",   kind = "AssemblyPoint",      x = -104, z =  104, capacity = 60, occupants = 0, blocked = false },
		{ id = "RZ_02_Relief",     kind = "ReliefCenter",       x =  106, z =  108, capacity = 70, occupants = 0, blocked = false },
		{ id = "RZ_03_Hospital",   kind = "FieldHospital",      x =  116, z =   86, capacity = 45, occupants = 0, blocked = false },
		{ id = "RZ_04_Helipad",    kind = "Helipad",            x = -114, z =   96, capacity = 30, occupants = 0, blocked = false },
		{ id = "RZ_05_Fire",       kind = "FireStation",        x =  104, z =  -96, capacity = 35, occupants = 0, blocked = false },
		{ id = "RZ_06_SubwaySh",   kind = "UndergroundShelter", x =  -98, z =  -92, capacity = 90, occupants = 0, blocked = false },
		{ id = "RZ_07_Pier",       kind = "RescuePier",         x =   18, z = -142, capacity = 50, occupants = 0, blocked = false },
		{ id = "RZ_08_ExitS",      kind = "EmergencyExit",      x =    0, z =  124, capacity = 80, occupants = 0, blocked = false },
		{ id = "RZ_09_LaneW",      kind = "PriorityRescueLane", x =  -96, z =   12, capacity = 40, occupants = 0, blocked = false },
	} :: { RescueZone }

	self.npcs = {} :: { RescueNpc }
	self.stats = {
		totalNpcs = 0,
		sheltered = 0,
		rerouted = 0,
		nearLod = 0,
		midLod = 0,
		farLod = 0,
	}
	self:populate(npcCount or 48)
	return self
end

function RescueEvacuation080.populate(self: any, count: number)
	table.clear(self.npcs)
	local roles = RescueEvacuation080.NPC_ROLES
	local safeCount = math.clamp(math.floor(finite(count, 48)), 8, 240)
	for i = 1, safeCount do
		local side = if i % 2 == 0 then -1 else 1
		local x = side * (32 + (i % 5) * 1.5)
		local z = -88 + ((i * 13) % 176)
		local role = roles[((i - 1) % #roles) + 1]
		local zIdx = ((i - 1) % #self.zones) + 1
		local npc: RescueNpc = {
			id = string.format("RNPC_%03d_%s", i, role),
			role = role,
			x = x, z = z, homeX = x, homeZ = z,
			state = "ROUTINE",
			targetZoneIdx = zIdx,
			speed = if role == "RescueOperative" or role == "Firefighter" then 6.8 else 5.2 + (i % 3) * 0.45,
			lodTier = "Near",
			animPhase = (i * 0.37) % 6.28,
		}
		table.insert(self.npcs, npc)
	end
	self.stats.totalNpcs = #self.npcs
end

function RescueEvacuation080.issueEvacuationAlert(self: any, fullEvac: boolean)
	self.alertActive = true
	self.evacOrdered = fullEvac
	for _, n in ipairs(self.npcs) do
		if n.state == "ROUTINE" or n.state == "ALERT_CHECK" then
			n.state = if fullEvac then "MOVING_TO_SHELTER" else "GROUPING"
		end
	end
end

function RescueEvacuation080.addBlockedHazard(self: any, x: number, z: number, radius: number)
	local bx, bz, br = finite(x, 0), finite(z, 0), math.clamp(finite(radius, 22), 6, 80)
	table.insert(self.blockedAreas, { x = bx, z = bz, radius = br })
	-- Mark any rescue zone inside hazard as blocked and reroute its assigned NPCs!
	for zIdx, zn in ipairs(self.zones) do
		local d = math.sqrt((zn.x - bx) ^ 2 + (zn.z - bz) ^ 2)
		if d < br then zn.blocked = true end
		if zn.blocked then
			for _, n in ipairs(self.npcs) do
				if n.targetZoneIdx == zIdx and n.state ~= "SHELTERED" then
					n.targetZoneIdx = (zIdx % #self.zones) + 1
					n.state = "REROUTING"
					self.stats.rerouted += 1
				end
			end
		end
	end
end

function RescueEvacuation080.getEvacuationProgress(self: any): number
	if #self.npcs == 0 then return 1.0 end
	return self.stats.sheltered / #self.npcs
end

function RescueEvacuation080.step(self: any, dt: number, camX: number?, camZ: number?)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt
	self.tickCounter += 1
	local cx, cz = finite(camX, 0), finite(camZ, 70)

	local nearN, midN, farN, sheltN = 0, 0, 0, 0
	for _, n in ipairs(self.npcs) do
		if n.state == "SHELTERED" then
			sheltN += 1
			continue
		end
		local dCam = math.sqrt((n.x - cx) ^ 2 + (n.z - cz) ^ 2)
		if dCam < 85 then
			n.lodTier = "Near"; nearN += 1
		elseif dCam < 165 then
			n.lodTier = "Mid"; midN += 1
		else
			n.lodTier = "Far"; farN += 1
		end
		-- Crowd LOD cadence: Far updates every 4th frame, Mid every 2nd, Near every frame
		if (n.lodTier == "Mid" and self.tickCounter % 2 ~= 0) or (n.lodTier == "Far" and self.tickCounter % 4 ~= 0) then
			continue
		end
		local effDt = safeDt * (if n.lodTier == "Far" then 4 elseif n.lodTier == "Mid" then 2 else 1)
		n.animPhase += effDt * 4.5

		if n.state == "GROUPING" or n.state == "MOVING_TO_SHELTER" or n.state == "REROUTING" or n.state == "BOARDING_RESCUE" then
			local zn = self.zones[n.targetZoneIdx]
			if zn.blocked then
				n.targetZoneIdx = (n.targetZoneIdx % #self.zones) + 1
				zn = self.zones[n.targetZoneIdx]
				n.state = "REROUTING"
			end
			local dx, dz = zn.x - n.x, zn.z - n.z
			local dist = math.sqrt(dx * dx + dz * dz)
			if dist < 4.5 then
				n.state = "SHELTERED"
				zn.occupants += 1
				sheltN += 1
			else
				local ux, uz = dx / dist, dz / dist
				-- Gently steer around active collapse hazards
				for _, hz in ipairs(self.blockedAreas) do
					local hx, hdz = n.x - hz.x, n.z - hz.z
					local hd = math.sqrt(hx * hx + hdz * hdz)
					if hd > 0.1 and hd < hz.radius + 4.0 then
						ux += (hx / hd) * 1.1
						uz += (hdz / hd) * 1.1
						n.state = "REROUTING"
					end
				end
				local mag = math.max(0.01, math.sqrt(ux * ux + uz * uz))
				n.x += (ux / mag) * n.speed * 1.55 * effDt
				n.z += (uz / mag) * n.speed * 1.55 * effDt
				if dist < 12.0 then n.state = "BOARDING_RESCUE" end
			end
		end
	end
	self.stats.sheltered = sheltN
	self.stats.nearLod = nearN
	self.stats.midLod = midN
	self.stats.farLod = farN
end

function RescueEvacuation080.reset(self: any)
	self.simTime = 0; self.tickCounter = 0; self.alertActive = false; self.evacOrdered = false
	table.clear(self.blockedAreas)
	for _, zn in ipairs(self.zones) do zn.occupants = 0; zn.blocked = false end
	for i, n in ipairs(self.npcs) do
		n.x = n.homeX; n.z = n.homeZ; n.state = "ROUTINE"; n.targetZoneIdx = ((i - 1) % #self.zones) + 1
	end
	self.stats.sheltered = 0; self.stats.rerouted = 0
end

return RescueEvacuation080
