--!strict
-- HaLongLivingBay.luau
-- TITAN SYNC — Ha Long Bay Environment & Ocean Overhaul (Stages VII & VIII)
-- Living Bay Ecosystem (proportional to 27u Titan):
--   * Floating Fishing Village houses, aquaculture fish cages, multi-deck cruise ships, wooden trawlers,
--     kayaks, pontoon docks, maritime beacons, flocking seabirds, evacuating villagers & rescue patrol craft.
-- Graduated Non-Explosive Maritime & Karst Destruction (Stage VIII):
--   * Light impact (<25): vessel/raft rocks & sways cleanly (ZERO spontaneous explosions!)
--   * Medium impact (25..64): railing & hull damage (DAMAGED), raft mooring lines loosen
--   * Heavy impact (>=65): ship lists / breaks / sinks; floating house uncouples; pontoon bridge snaps at hinge
--   * Karst cliff reaction: Kaiju impact triggers immediate small rockfall; major landslide ONLY after cumulative stress >= 100
--   * Material-aware debris buoyancy: Wood/Foam/Plastic FLOAT on waves, Rock/Steel SINK cleanly!

export type QualityTier = "Lite" | "Balanced" | "Cinema"
export type VesselKind = "CruiseShip" | "FishingBoat" | "Kayak" | "RescueBoat" | "FloatingHouse" | "FishCage" | "PontoonBridge"
export type VesselState = "INTACT" | "ROCKING" | "DAMAGED" | "LISTING" | "UNCOUPLED" | "BROKEN_HINGE" | "SINKING" | "SUNK"

export type VesselRecord = {
	id: string,
	kind: VesselKind,
	position: Vector3,
	homePos: Vector3,
	yaw: number,
	roll: number,
	pitch: number,
	rollVel: number,
	pitchVel: number,
	hp: number,
	maxHp: number,
	state: VesselState,
	sinkingDepth: number,
	railingDamaged: boolean,
	exploded: boolean,
	part: BasePart?,
}

export type CliffZone = {
	id: string,
	position: Vector3,
	radius: number,
	cumulativeStress: number,
	landslideThreshold: number,
	smallRockfalls: number,
	landslideTriggered: boolean,
}

export type DebrisPiece = {
	active: boolean,
	material: "Wood" | "PlasticBuoy" | "Limestone" | "Steel",
	buoyancy: "Float" | "Sink",
	pos: Vector3,
	vel: Vector3,
	age: number,
	maxAge: number,
	part: BasePart?,
}

export type SeaBird = {
	angle: number,
	radius: number,
	altitude: number,
	speed: number,
	centerX: number,
	centerZ: number,
	fleeBoost: number,
}

export type CoastalCivilian = {
	id: string,
	pos: Vector3,
	shelterPos: Vector3,
	state: "ROUTINE" | "EVACUATING" | "SAFE",
	speed: number,
}

local HaLongLivingBay = {}
HaLongLivingBay.__index = HaLongLivingBay

function HaLongLivingBay.new(opts: { parent: Instance?, ocean: any, quality: QualityTier? })
	local tier: QualityTier = opts.quality or "Balanced"
	local self = setmetatable({}, HaLongLivingBay)
	self.parent = opts.parent
	self.ocean = opts.ocean
	self.quality = tier
	self.simTime = 0.0
	self.farSleepDist = 155.0
	self.cameraPos = Vector3.new(0, 15, 50)
	self.folder = nil :: Folder?

	if opts.parent then
		local f = Instance.new("Folder")
		f.Name = "HaLong070_LivingBay"
		f.Parent = opts.parent
		self.folder = f
	end

	self.vessels = {} :: { [string]: VesselRecord }
	self.vesselOrder = {} :: { string }
	self.cliffs = {} :: { [string]: CliffZone }
	self.cliffOrder = {} :: { string }
	self.birds = {} :: { SeaBird }
	self.civilians = {} :: { CoastalCivilian }

	-- Pre-allocate fixed buoyancy debris pool (0 runtime Instance.new!)
	local debCap = if tier == "Lite" then 16 elseif tier == "Cinema" then 48 else 28
	self.debrisPool = table.create(debCap) :: { DebrisPiece }
	self.debrisCursor = 0
	for i = 1, debCap do
		local p: BasePart? = nil
		if self.folder then
			local pt = Instance.new("Part")
			pt.Name = "BayDebris_" .. i
			pt.Anchored = true
			pt.CanCollide = false
			pt.Transparency = 1
			pt.Size = Vector3.new(1.4, 0.5, 1.8)
			pt.CFrame = CFrame.new(0, -500, 0)
			pt.Parent = self.folder
			p = pt
		end
		self.debrisPool[i] = {
			active = false, material = "Wood", buoyancy = "Float",
			pos = Vector3.zero, vel = Vector3.zero, age = 0, maxAge = 8, part = p,
		}
	end

	self.stats = {
		vesselsRocked = 0,
		vesselsDamaged = 0,
		vesselsSunk = 0,
		raftsUncoupled = 0,
		pontoonsBroken = 0,
		smallRockfalls = 0,
		landslides = 0,
		floatingDebrisSpawned = 0,
		sinkingDebrisSpawned = 0,
		spontaneousExplosions = 0,
		civiliansEvacuated = 0,
		civiliansSafe = 0,
		sleepingVessels = 0,
	}

	-- Subscribe to ocean engine wave impulses so waves physically rock nearby boats!
	if opts.ocean and opts.ocean.onWaveImpulse then
		opts.ocean:onWaveImpulse(function(imp: any)
			self:applyWaveImpulse(imp.originX, imp.originZ, imp.amplitude, imp.radius)
		end)
	end

	return self
end

function HaLongLivingBay:registerVessel(id: string, kind: VesselKind, pos: Vector3, yaw: number): VesselRecord
	local maxHp = if kind == "CruiseShip" then 140
		elseif kind == "RescueBoat" then 110
		elseif kind == "FloatingHouse" then 85
		elseif kind == "FishingBoat" then 75
		elseif kind == "PontoonBridge" then 60
		elseif kind == "FishCage" then 50
		else 30 -- Kayak
	local part: BasePart? = nil
	if self.folder then
		local sz = if kind == "CruiseShip" then Vector3.new(4.6, 5.2, 18.0)
			elseif kind == "RescueBoat" then Vector3.new(3.4, 3.2, 11.5)
			elseif kind == "FloatingHouse" then Vector3.new(6.0, 3.2, 4.8)
			elseif kind == "FishingBoat" then Vector3.new(2.1, 1.8, 7.2)
			elseif kind == "PontoonBridge" then Vector3.new(6.0, 0.5, 1.6)
			elseif kind == "FishCage" then Vector3.new(4.2, 0.8, 4.2)
			else Vector3.new(0.7, 0.4, 2.4)
		local pt = Instance.new("Part")
		pt.Name = id
		pt.Anchored = true
		pt.CanCollide = true
		pt.Size = sz
		pt.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
		pt.Material = if kind == "CruiseShip" or kind == "RescueBoat" then Enum.Material.SmoothPlastic else Enum.Material.Wood
		pt.Parent = self.folder
		part = pt
	end
	local v: VesselRecord = {
		id = id, kind = kind, position = pos, homePos = pos, yaw = yaw,
		roll = 0, pitch = 0, rollVel = 0, pitchVel = 0,
		hp = maxHp, maxHp = maxHp, state = "INTACT",
		sinkingDepth = 0, railingDamaged = false, exploded = false, part = part,
	}
	self.vessels[id] = v
	table.insert(self.vesselOrder, id)
	return v
end

function HaLongLivingBay:registerCliff(id: string, pos: Vector3, radius: number, threshold: number?)
	local c: CliffZone = {
		id = id, position = pos, radius = radius,
		cumulativeStress = 0, landslideThreshold = threshold or 100,
		smallRockfalls = 0, landslideTriggered = false,
	}
	self.cliffs[id] = c
	table.insert(self.cliffOrder, id)
	return c
end

function HaLongLivingBay:populateDefaultBay()
	-- Cua Van Floating Village + Fish Cages + Pontoon Bridges + Cruise Ships + Boats + Kayaks + Rescue Craft
	self:registerVessel("CV_House_01", "FloatingHouse", Vector3.new(-28, 0,  14), 0.2)
	self:registerVessel("CV_House_02", "FloatingHouse", Vector3.new(-20, 0,  11), 0.3)
	self:registerVessel("CV_House_03", "FloatingHouse", Vector3.new(-35, 0,  19), -0.15)
	self:registerVessel("CV_Cage_01",  "FishCage",      Vector3.new(-22, 0,  18), 0.1)
	self:registerVessel("CV_Cage_02",  "FishCage",      Vector3.new(-15, 0,  16), 0.1)
	self:registerVessel("CV_Pontoon1", "PontoonBridge", Vector3.new(-24, 0,  13), 0.25)
	self:registerVessel("HL_Cruise_1", "CruiseShip",    Vector3.new( 28, 0,  10), -0.42)
	self:registerVessel("HL_Cruise_2", "CruiseShip",    Vector3.new(-20, 0, -58),  0.65)
	self:registerVessel("HL_Rescue_1", "RescueBoat",    Vector3.new( 44, 0, -48), -1.10)
	self:registerVessel("HL_Boat_01",  "FishingBoat",   Vector3.new(-16, 0,  24),  0.55)
	self:registerVessel("HL_Boat_02",  "FishingBoat",   Vector3.new( 24, 0,  26), -0.70)
	self:registerVessel("HL_Kayak_01", "Kayak",         Vector3.new(-18, 0,   8),  0.48)
	self:registerVessel("HL_Kayak_02", "Kayak",         Vector3.new( 14, 0,  14), -0.52)

	self:registerCliff("Cliff_LuonArch",  Vector3.new(-58, 0,  -6), 22, 100)
	self:registerCliff("Cliff_SungSot",   Vector3.new( 56, 0, -10), 22, 100)
	self:registerCliff("Cliff_TrongMai",  Vector3.new( 34, 0,  30), 12,  85)

	-- Flocking Seabirds (scaled by quality tier)
	local birdCount = if self.quality == "Lite" then 8 elseif self.quality == "Cinema" then 28 else 16
	table.clear(self.birds)
	for i = 1, birdCount do
		table.insert(self.birds, {
			angle = (i / birdCount) * math.pi * 2,
			radius = 28 + (i % 5) * 14,
			altitude = 22 + (i % 4) * 6,
			speed = 0.35 + (i % 3) * 0.12,
			centerX = if i % 2 == 0 then -35 else 35,
			centerZ = -10,
			fleeBoost = 0,
		})
	end

	-- Coastal Villagers ready to evacuate toward sheltered cove cave/pier
	local civCount = if self.quality == "Lite" then 12 elseif self.quality == "Cinema" then 42 else 24
	table.clear(self.civilians)
	for i = 1, civCount do
		table.insert(self.civilians, {
			id = "BAY_CIV_" .. i,
			pos = Vector3.new(-28 + (i % 6) * 2.5, 0.8, 12 + math.floor(i / 6) * 2.5),
			shelterPos = Vector3.new(-54, 1.2, 26),
			state = "ROUTINE",
			speed = 4.2 + (i % 4) * 0.65,
		})
	end
end

function HaLongLivingBay:spawnDebris(material: "Wood" | "PlasticBuoy" | "Limestone" | "Steel", pos: Vector3, vel: Vector3)
	local n = #self.debrisPool
	self.debrisCursor = (self.debrisCursor % n) + 1
	local d = self.debrisPool[self.debrisCursor]
	d.active = true
	d.material = material
	d.buoyancy = if material == "Wood" or material == "PlasticBuoy" then "Float" else "Sink"
	d.pos = pos
	d.vel = vel
	d.age = 0
	d.maxAge = 9.0
	if d.buoyancy == "Float" then
		self.stats.floatingDebrisSpawned += 1
	else
		self.stats.sinkingDebrisSpawned += 1
	end
end

-- === Wave Impulse from Ocean -> Rocks Ships & Rafts Physically ===
function HaLongLivingBay:applyWaveImpulse(ox: number, oz: number, amplitude: number, radius: number): number
	local rocked = 0
	for _, id in ipairs(self.vesselOrder) do
		local v = self.vessels[id]
		if v.state == "SUNK" then continue end
		local dx = v.position.X - ox
		local dz = v.position.Z - oz
		local dist = math.sqrt(dx * dx + dz * dz)
		if dist <= radius then
			local atten = (1.0 - dist / math.max(1, radius)) * amplitude
			local massFactor = if v.kind == "CruiseShip" then 0.55 elseif v.kind == "Kayak" then 1.8 else 1.0
			v.rollVel += atten * 0.42 * massFactor * (if dx >= 0 then 1 else -1)
			v.pitchVel += atten * 0.28 * massFactor
			if v.state == "INTACT" then
				v.state = "ROCKING"
			end
			rocked += 1
			self.stats.vesselsRocked += 1
		end
	end
	if amplitude >= 2.2 then
		self:triggerBayEvacuation()
	end
	return rocked
end

-- === Graduated Physical Impact on Vessels, Floating Village & Karst Cliffs (Stage VIII) ===
function HaLongLivingBay:applyDirectImpact(worldPos: Vector3, radius: number, energy: number): { vesselsHit: number, cliffsHit: number }
	local vHit = 0
	local cHit = 0

	for _, id in ipairs(self.vesselOrder) do
		local v = self.vessels[id]
		if v.state == "SUNK" then continue end
		local dist = (v.position - worldPos).Magnitude
		if dist > radius then continue end
		local localE = energy * math.max(0.25, 1.0 - dist / math.max(1, radius))
		vHit += 1

		-- STRICT STAGE VIII RULE: NEVER explode everything on light contact!
		if localE < 25 then
			-- Light contact -> rocks/sways cleanly only
			v.rollVel += localE * 0.035
			if v.state == "INTACT" then v.state = "ROCKING" end
			self.stats.vesselsRocked += 1
		elseif localE < 65 then
			-- Medium contact -> railing/hull damaged, spawns floating wood/buoy debris
			v.hp = math.max(0, v.hp - localE * 0.7)
			v.railingDamaged = true
			v.rollVel += localE * 0.045
			if v.state == "INTACT" or v.state == "ROCKING" then
				v.state = "DAMAGED"
				self.stats.vesselsDamaged += 1
			end
			self:spawnDebris("Wood", v.position + Vector3.new(0, 1.5, 0), Vector3.new(2, 3, -1))
		else
			-- Heavy impact -> ship lists/sinks, floating house uncouples, pontoon breaks at hinge!
			v.hp = math.max(0, v.hp - localE * 1.35)
			v.railingDamaged = true
			if v.kind == "FloatingHouse" or v.kind == "FishCage" then
				if v.state ~= "UNCOUPLED" then
					v.state = "UNCOUPLED"
					self.stats.raftsUncoupled += 1
					self:spawnDebris("PlasticBuoy", v.position + Vector3.new(1, 0.8, 0), Vector3.new(3, 2, 1))
					self:spawnDebris("Wood", v.position + Vector3.new(-1, 1.0, 0), Vector3.new(-2, 2.5, 1))
				end
			elseif v.kind == "PontoonBridge" then
				if v.state ~= "BROKEN_HINGE" then
					v.state = "BROKEN_HINGE"
					self.stats.pontoonsBroken += 1
					self:spawnDebris("Wood", v.position + Vector3.new(0, 0.6, 0), Vector3.new(0, 2, 2))
				end
			else
				if v.hp <= 0 then
					v.state = "SINKING"
					v.roll = 0.58
					self:spawnDebris("Steel", v.position + Vector3.new(0, 1.2, 0), Vector3.new(1, 1, 0))
					self:spawnDebris("Wood", v.position + Vector3.new(1, 1.6, 0), Vector3.new(3, 3, -2))
				else
					v.state = "LISTING"
					v.roll = 0.34
					self.stats.vesselsDamaged += 1
				end
			end
		end
	end

	-- Karst Cliffs: small scree rocks drop on any Kaiju strike; landslide ONLY after cumulative stress >= threshold!
	for _, cid in ipairs(self.cliffOrder) do
		local c = self.cliffs[cid]
		local d = (c.position - worldPos).Magnitude - c.radius
		if d <= radius then
			cHit += 1
			c.smallRockfalls += 1
			self.stats.smallRockfalls += 1
			self:spawnDebris("Limestone", worldPos + Vector3.new(0, 6, 0), Vector3.new(2, -1, 3))
			c.cumulativeStress += energy
			if not c.landslideTriggered and c.cumulativeStress >= c.landslideThreshold then
				c.landslideTriggered = true
				self.stats.landslides += 1
				for k = 1, 4 do
					self:spawnDebris("Limestone", c.position + Vector3.new(k * 2, 10, 0), Vector3.new(k - 2, -2, 4))
				end
			end
		end
	end

	if vHit > 0 or cHit > 0 then
		self:triggerBayEvacuation()
	end
	return { vesselsHit = vHit, cliffsHit = cHit }
end

function HaLongLivingBay:triggerBayEvacuation()
	for _, b in ipairs(self.birds) do
		b.fleeBoost = 2.2
	end
	for _, civ in ipairs(self.civilians) do
		if civ.state == "ROUTINE" then
			civ.state = "EVACUATING"
			self.stats.civiliansEvacuated += 1
		end
	end
end

function HaLongLivingBay:step(dt: number)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then
		return
	end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt

	-- Step vessels with far-object physics sleep optimization (Stage X!)
	local sleeping = 0
	for _, id in ipairs(self.vesselOrder) do
		local v = self.vessels[id]
		local dCam = (v.position - self.cameraPos).Magnitude
		if dCam > self.farSleepDist and v.state == "INTACT" then
			sleeping += 1
			continue
		end

		-- Wave buoyancy + damped roll/pitch spring (zero-table fast scalar path!)
		local surfY, surfNX, surfNZ = self.ocean:sampleHeightFast(v.position.X, v.position.Z)
		local targetRoll = surfNX * 0.45 + (if v.state == "LISTING" then 0.34 elseif v.state == "SINKING" then 0.62 else 0)
		local targetPitch = surfNZ * 0.35
		v.rollVel += ((targetRoll - v.roll) * 14.0 - v.rollVel * 2.6) * safeDt
		v.pitchVel += ((targetPitch - v.pitch) * 14.0 - v.pitchVel * 2.6) * safeDt
		v.roll = math.clamp(v.roll + v.rollVel * safeDt, -0.95, 0.95)
		v.pitch = math.clamp(v.pitch + v.pitchVel * safeDt, -0.75, 0.75)

		if v.state == "UNCOUPLED" then
			-- Drifts gently with surface current after mooring uncouples
			v.position += Vector3.new(0.9, 0, 0.6) * safeDt
		elseif v.state == "SINKING" then
			v.sinkingDepth += safeDt * 1.35
			if v.sinkingDepth >= 5.5 then
				v.state = "SUNK"
				self.stats.vesselsSunk += 1
			end
		end

		v.position = Vector3.new(v.position.X, surfY - v.sinkingDepth, v.position.Z)
		if v.part then
			v.part.CFrame = CFrame.new(v.position) * CFrame.Angles(v.pitch, v.yaw, v.roll)
		end
	end
	self.stats.sleepingVessels = sleeping

	-- Step flocking seabirds
	for _, b in ipairs(self.birds) do
		b.fleeBoost = math.max(0, b.fleeBoost - safeDt * 0.35)
		b.angle += b.speed * (1.0 + b.fleeBoost) * safeDt
	end

	-- Step coastal civilians evacuating to shelter
	for _, civ in ipairs(self.civilians) do
		if civ.state == "EVACUATING" then
			local delta = civ.shelterPos - civ.pos
			local dist = delta.Magnitude
			local move = civ.speed * safeDt
			if dist <= move + 1.0 then
				civ.pos = civ.shelterPos
				civ.state = "SAFE"
				self.stats.civiliansSafe += 1
			elseif dist > 0.01 then
				civ.pos += delta.Unit * move
			end
		end
	end

	-- Step pooled debris (Wood/Plastic FLOAT on waves; Limestone/Steel SINK cleanly!)
	for _, d in ipairs(self.debrisPool) do
		if d.active then
			d.age += safeDt
			if d.age >= d.maxAge then
				d.active = false
				if d.part then d.part.Transparency = 1 end
			else
				local surfY = self.ocean:sampleHeightFast(d.pos.X, d.pos.Z)
				if d.buoyancy == "Float" then
					if d.pos.Y > surfY + 0.15 then
						d.vel += Vector3.new(0, -18 * safeDt, 0)
					else
						d.pos = Vector3.new(d.pos.X, surfY + 0.08, d.pos.Z)
						d.vel = Vector3.new(d.vel.X * (1 - safeDt * 1.5), 0, d.vel.Z * (1 - safeDt * 1.5))
					end
				else
					-- Limestone / Steel sink steadily down to seafloor
					d.vel = Vector3.new(d.vel.X * (1 - safeDt * 2.5), math.max(-6.5, d.vel.Y - 14 * safeDt), d.vel.Z * (1 - safeDt * 2.5))
				end
				d.pos += d.vel * safeDt
				if d.part then
					d.part.CFrame = CFrame.new(d.pos)
					d.part.Transparency = 0
				end
			end
		end
	end
end

function HaLongLivingBay:reset()
	self.simTime = 0
	for k in pairs(self.stats) do self.stats[k] = 0 end
	for _, id in ipairs(self.vesselOrder) do
		local v = self.vessels[id]
		v.position = v.homePos
		v.roll, v.pitch, v.rollVel, v.pitchVel = 0, 0, 0, 0
		v.hp = v.maxHp; v.state = "INTACT"; v.sinkingDepth = 0; v.railingDamaged = false; v.exploded = false
		if v.part then v.part.CFrame = CFrame.new(v.homePos) * CFrame.Angles(0, v.yaw, 0) end
	end
	for _, cid in ipairs(self.cliffOrder) do
		local c = self.cliffs[cid]
		c.cumulativeStress = 0; c.smallRockfalls = 0; c.landslideTriggered = false
	end
	for _, d in ipairs(self.debrisPool) do
		d.active = false
		if d.part then d.part.Transparency = 1; d.part.CFrame = CFrame.new(0, -500, 0) end
	end
	for i, civ in ipairs(self.civilians) do
		civ.pos = Vector3.new(-28 + (i % 6) * 2.5, 0.8, 12 + math.floor(i / 6) * 2.5)
		civ.state = "ROUTINE"
	end
end

function HaLongLivingBay:destroy()
	self:reset()
	if self.folder then self.folder:Destroy(); self.folder = nil end
	table.clear(self.vessels); table.clear(self.vesselOrder)
	table.clear(self.cliffs); table.clear(self.cliffOrder)
	table.clear(self.birds); table.clear(self.civilians)
end

return HaLongLivingBay
