--!strict
-- VehicleCrush060.luau — G10 & G14: 5-State Car Deformation & Crushing + Urban Traffic Chaos
-- States: 0=NORMAL, 1=LIGHT_DAMAGE, 2=HEAVY_DAMAGE, 3=CRUSHED, 4=BURNING (selective, NOT every car explodes!)
-- Contact modes: StepFront, StepCenter, KickSide, ShockwavePush, DebrisCrush, WaterPlunge

export type VehicleState = number -- 0..4
export type ContactMode = "StepFront" | "StepCenter" | "KickSide" | "ShockwavePush" | "DebrisCrush" | "WaterPlunge"

export type VehicleRecord = {
	id: string,
	kind: string, -- Sedan, Taxi, Bus, FireTruck, Ambulance, Police
	position: Vector3,
	velocity: Vector3,
	baseSize: Vector3,
	yaw: number,
	roll: number,
	pitch: number,
	state: VehicleState,
	contactMode: ContactMode?,
	suspensionCompression: number, -- 0..1
	roofFlatten: number, -- 0..0.65
	braking: boolean,
	detourCount: number,
	immobile: boolean,
	laneId: number,
	part: BasePart?,
	brakeLightPart: BasePart?,
}

local VehicleCrush060 = {}
VehicleCrush060.__index = VehicleCrush060

function VehicleCrush060.new(parent: Instance?)
	local self = setmetatable({}, VehicleCrush060)
	self.parent = parent
	self.vehicles = {} :: { [string]: VehicleRecord }
	self.order = {} :: { string }
	self.blockedZones = {} :: { { pos: Vector3, radius: number } }
	self.alertActive = false
	self.folder = nil :: Folder?
	self.stats = { light = 0, heavy = 0, crushed = 0, burning = 0, detours = 0, emergencyActive = 0 }
	if parent then
		local f = Instance.new("Folder")
		f.Name = "World060_Vehicles"
		f.Parent = parent
		self.folder = f
	end
	return self
end

function VehicleCrush060:spawnVehicle(id: string, kind: string, pos: Vector3, yaw: number, laneId: number)
	local sz = if kind == "Bus" or kind == "FireTruck" then Vector3.new(2.55, 2.7, 9.6)
		elseif kind == "Ambulance" then Vector3.new(2.35, 2.4, 6.8)
		else Vector3.new(1.88, 1.48, 4.55)
	local part: BasePart? = nil
	if self.folder then
		local p = Instance.new("Part")
		p.Name = id
		p.Anchored = true
		p.CanCollide = true
		p.Size = sz
		p.CFrame = CFrame.new(pos + Vector3.new(0, sz.Y * 0.5, 0)) * CFrame.Angles(0, yaw, 0)
		p.Color = if kind == "Taxi" then Color3.fromRGB(244, 184, 18)
			elseif kind == "FireTruck" then Color3.fromRGB(206, 26, 22)
			elseif kind == "Police" then Color3.fromRGB(28, 50, 96)
			elseif kind == "Ambulance" then Color3.fromRGB(232, 236, 240)
			else Color3.fromRGB(165, 174, 184)
		p.Material = Enum.Material.Metal
		p.Parent = self.folder
		part = p
	end

	local v: VehicleRecord = {
		id = id, kind = kind, position = pos,
		velocity = Vector3.new(math.sin(yaw), 0, math.cos(yaw)) * 12.0,
		baseSize = sz, yaw = yaw, roll = 0, pitch = 0,
		state = 0, contactMode = nil,
		suspensionCompression = 0, roofFlatten = 0,
		braking = false, detourCount = 0, immobile = false,
		laneId = laneId, part = part, brakeLightPart = nil,
	}
	self.vehicles[id] = v
	table.insert(self.order, id)
	return v
end

function VehicleCrush060:addBlockedZone(pos: Vector3, radius: number)
	table.insert(self.blockedZones, { pos = pos, radius = radius })
end

function VehicleCrush060:setEmergencyAlert(active: boolean)
	self.alertActive = active
	if active then
		local em = 0
		for _, id in ipairs(self.order) do
			local v = self.vehicles[id]
			if v.kind == "FireTruck" or v.kind == "Ambulance" or v.kind == "Police" then
				em += 1
			elseif v.state == 0 then
				v.braking = true
			end
		end
		self.stats.emergencyActive = em
	end
end

function VehicleCrush060:_syncPart(v: VehicleRecord)
	if not v.part then return end
	local h = math.max(0.45, v.baseSize.Y * (1.0 - v.roofFlatten))
	local w = v.baseSize.X * (1.0 + v.roofFlatten * 0.25)
	v.part.Size = Vector3.new(w, h, v.baseSize.Z)
	v.part.CFrame = CFrame.new(v.position + Vector3.new(0, h * 0.5, 0)) * CFrame.Angles(v.pitch, v.yaw, v.roll)
	if v.state == 4 then
		v.part.Color = Color3.fromRGB(32, 30, 30)
		v.part.Material = Enum.Material.CorrodedMetal
	elseif v.state == 3 then
		v.part.Material = Enum.Material.CorrodedMetal
	end
end

function VehicleCrush060:applyContact(
	worldPos: Vector3,
	forceDir: Vector3,
	radius: number,
	energy: number,
	mode: ContactMode,
	canIgnite: boolean?
): number
	local dir = if forceDir.Magnitude > 0.05 then forceDir.Unit else Vector3.new(1, 0, 0)
	local hitCount = 0
	for _, id in ipairs(self.order) do
		local v = self.vehicles[id]
		if (v.position - worldPos).Magnitude > radius then continue end
		hitCount += 1
		v.contactMode = mode
		local prev = v.state

		if mode == "StepCenter" or mode == "DebrisCrush" then
			v.state = math.max(v.state, 3)
			v.suspensionCompression = 1.0
			v.roofFlatten = 0.58
			v.immobile = true
			v.velocity = Vector3.zero
		elseif mode == "StepFront" then
			v.state = math.max(v.state, 3)
			v.pitch = 0.28
			v.roofFlatten = 0.38
			v.immobile = true
			v.velocity = Vector3.zero
		elseif mode == "KickSide" then
			v.state = math.max(v.state, 2)
			v.roll = 0.52
			v.velocity = Vector3.new(dir.X, 0, dir.Z) * math.min(28, energy * 0.45)
			v.immobile = true
		elseif mode == "ShockwavePush" then
			v.state = math.max(v.state, if energy > 50 then 2 else 1)
			v.velocity = Vector3.new(dir.X, 0, dir.Z) * math.min(16, energy * 0.25)
		elseif mode == "WaterPlunge" then
			v.state = math.max(v.state, 2)
			v.position = Vector3.new(v.position.X, -1.5, v.position.Z)
			v.immobile = true
		end

		-- Selective burning (G10): ONLY when high thermal/explosion energy AND allowed (never all cars explode!)
		if canIgnite and energy >= 75 and v.state >= 2 and (hitCount % 3 == 1) then
			v.state = 4
		end

		if v.state ~= prev then
			if v.state == 1 then self.stats.light += 1
			elseif v.state == 2 then self.stats.heavy += 1
			elseif v.state == 3 then self.stats.crushed += 1
			elseif v.state == 4 then self.stats.burning += 1 end
		end
		self:_syncPart(v)
	end
	return hitCount
end

function VehicleCrush060:step(dt: number)
	local safeDt = math.min(0.1, math.max(0, dt))
	for _, id in ipairs(self.order) do
		local v = self.vehicles[id]
		if v.immobile then
			-- Slide decay after KickSide
			if v.velocity.Magnitude > 0.2 then
				v.position += v.velocity * safeDt
				v.velocity *= math.max(0, 1.0 - safeDt * 3.5)
				self:_syncPart(v)
			end
			continue
		end

		-- Check blocked rubble zones: detour cleanly, NEVER drive through rubble or pop out of existence!
		local nextPos = v.position + v.velocity * safeDt
		local blocked = false
		for _, bz in ipairs(self.blockedZones) do
			if (Vector3.new(nextPos.X, 0, nextPos.Z) - Vector3.new(bz.pos.X, 0, bz.pos.Z)).Magnitude < (bz.radius + 3.5) then
				blocked = true
				break
			end
		end
		if blocked then
			-- Smooth 90-degree detour turn + lane shift
			v.yaw += math.pi * 0.5
			v.velocity = Vector3.new(math.sin(v.yaw), 0, math.cos(v.yaw)) * (if self.alertActive then 15.0 else 9.0)
			v.detourCount += 1
			self.stats.detours += 1
		else
			local spdScale = if v.braking then 0.45 elseif v.state == 1 then 0.6 else 1.0
			v.position += v.velocity * (safeDt * spdScale)
			if v.braking then v.braking = false end
		end
		-- Keep vehicles within city loop bounds cleanly (no disappearing in front of camera)
		if math.abs(v.position.Z) > 180 then
			v.position = Vector3.new(v.position.X, v.position.Y, -math.sign(v.position.Z) * 175)
		end
		self:_syncPart(v)
	end
end

function VehicleCrush060:reset()
	self.blockedZones = {}
	self.alertActive = false
	for k in pairs(self.stats) do self.stats[k] = 0 end
	for i, id in ipairs(self.order) do
		local v = self.vehicles[id]
		v.state = 0; v.contactMode = nil; v.roll = 0; v.pitch = 0
		v.suspensionCompression = 0; v.roofFlatten = 0; v.immobile = false; v.braking = false
		v.detourCount = 0; v.position = Vector3.new(((i % 4) - 1.5) * 6.0, 0, -60 + i * 8.0)
		v.velocity = Vector3.new(0, 0, 12.0)
		self:_syncPart(v)
	end
end

function VehicleCrush060:destroy()
	if self.folder then self.folder:Destroy(); self.folder = nil end
	self.vehicles = {}; self.order = {}; self.blockedZones = {}
end

return VehicleCrush060
