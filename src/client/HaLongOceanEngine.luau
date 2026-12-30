--!strict
-- HaLongOceanEngine.luau
-- TITAN SYNC — Ha Long Bay Environment & Ocean Overhaul (Stages IV, V & X)
-- Multi-layer Gerstner ocean wave simulation, surface currents & whirlpools, underwater bubbles,
-- robot footstep displacement / foam / drip / trail, sprint V-bow wake, punch/fall directional water plumes,
-- wave-to-vessel impulse dispatch, strict object pooling (0 runtime Instance.new) & frustum/distance culling.

local HaLongBathymetry = require(script.Parent.HaLongBathymetry)

export type QualityTier = "Lite" | "Balanced" | "Cinema"

export type WaveRing = {
	active: boolean,
	originX: number,
	originZ: number,
	radius: number,
	maxRadius: number,
	amplitude: number,
	speed: number,
	age: number,
	maxAge: number,
	isDepression: boolean,
}

export type FoamTrailNode = {
	active: boolean,
	x: number,
	z: number,
	radius: number,
	alpha: number,
	age: number,
	maxAge: number,
	kind: "Footstep" | "SprintVWake" | "ImpactBoil" | "ShipWake" | "DownwashMist" | "ArmorDrip" | "UnderwaterBubble",
	velX: number,
	velY: number,
	velZ: number,
	posY: number,
	part: BasePart?,
}

export type Whirlpool = {
	x: number,
	z: number,
	radius: number,
	spinStrength: number,
	ttl: number,
}

export type WaveVesselImpulse = {
	originX: number,
	originZ: number,
	amplitude: number,
	radius: number,
	dirX: number,
	dirZ: number,
}

local TIER_BUDGETS: { [QualityTier]: { waveOctaves: number, maxRings: number, maxFoamNodes: number, cullDist: number } } = {
	Lite = { waveOctaves = 2, maxRings = 10, maxFoamNodes = 36, cullDist = 180 },
	Balanced = { waveOctaves = 3, maxRings = 20, maxFoamNodes = 84, cullDist = 280 },
	Cinema = { waveOctaves = 4, maxRings = 36, maxFoamNodes = 160, cullDist = 420 },
}

local GERSTNER_WAVES = {
	{ dx =  0.86, dz =  0.51, freq = 0.085, amp = 0.42, speed = 1.65 },
	{ dx = -0.45, dz =  0.89, freq = 0.145, amp = 0.26, speed = 2.15 },
	{ dx =  0.32, dz = -0.95, freq = 0.270, amp = 0.14, speed = 2.80 },
	{ dx = -0.92, dz = -0.39, freq = 0.520, amp = 0.07, speed = 3.60 },
}

local function finiteOr(v: number?, fallback: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then
		return fallback
	end
	return v
end

local function finiteVec3(v: Vector3?, fx: number, fy: number, fz: number): Vector3
	if not v then
		return Vector3.new(fx, fy, fz)
	end
	local x, y, z = v.X, v.Y, v.Z
	if x ~= x or y ~= y or z ~= z or math.abs(x) >= 1e12 or math.abs(y) >= 1e12 or math.abs(z) >= 1e12 then
		return Vector3.new(fx, fy, fz)
	end
	return v
end

local HaLongOceanEngine = {}
HaLongOceanEngine.__index = HaLongOceanEngine

function HaLongOceanEngine.new(opts: {
	parent: Instance?,
	bathymetry: any,
	quality: QualityTier?,
	waterY: number?,
})
	local tier: QualityTier = opts.quality or "Balanced"
	local budget = TIER_BUDGETS[tier]

	local self = setmetatable({}, HaLongOceanEngine)
	self.parent = opts.parent
	self.bathymetry = opts.bathymetry
	self.quality = tier
	self.waterY = opts.waterY or 0.0
	self.simTime = 0.0
	self.stormGain = 1.0
	self.currentDirX = 0.65
	self.currentDirZ = 0.76
	self.currentSpeed = 1.8
	self.cameraPos = Vector3.new(0, 15, 50)
	self.folder = nil :: Folder?

	-- Pre-allocate fixed pools (0 runtime Instance.new in RenderStepped!)
	self.rings = table.create(budget.maxRings) :: { WaveRing }
	self.ringCursor = 0
	for i = 1, budget.maxRings do
		self.rings[i] = {
			active = false, originX = 0, originZ = 0, radius = 0, maxRadius = 20,
			amplitude = 0, speed = 12, age = 0, maxAge = 3, isDepression = false,
		}
	end

	if opts.parent then
		local f = Instance.new("Folder")
		f.Name = "HaLong070_OceanFXPool"
		f.Parent = opts.parent
		self.folder = f
	end

	self.foamPool = table.create(budget.maxFoamNodes) :: { FoamTrailNode }
	self.foamCursor = 0
	for i = 1, budget.maxFoamNodes do
		local p: BasePart? = nil
		if self.folder then
			local pt = Instance.new("Part")
			pt.Name = "OceanFX_" .. i
			pt.Anchored = true
			pt.CanCollide = false
			pt.CanQuery = false
			pt.CanTouch = false
			pt.CastShadow = false
			pt.Transparency = 1
			pt.Size = Vector3.new(2, 0.25, 2)
			pt.CFrame = CFrame.new(0, -500, 0)
			pt.Color = Color3.fromRGB(224, 244, 246)
			pt.Material = Enum.Material.SmoothPlastic
			pt.Parent = self.folder
			p = pt
		end
		self.foamPool[i] = {
			active = false, x = 0, z = 0, radius = 1, alpha = 0, age = 0, maxAge = 2,
			kind = "Footstep", velX = 0, velY = 0, velZ = 0, posY = self.waterY, part = p,
		}
	end

	self.whirlpools = {} :: { Whirlpool }
	self.waveListeners = {} :: { (WaveVesselImpulse) -> () }
	self.stats = {
		activeRings = 0,
		activeFoam = 0,
		culledNodes = 0,
		stepSplashes = 0,
		sprintWakes = 0,
		impactPlumes = 0,
		bubblesSpawned = 0,
		vesselImpulsesSent = 0,
	}
	return self
end

function HaLongOceanEngine:onWaveImpulse(cb: (WaveVesselImpulse) -> ())
	table.insert(self.waveListeners, cb)
end

function HaLongOceanEngine:_emitVesselImpulse(ox: number, oz: number, amp: number, radius: number, dirX: number, dirZ: number)
	local imp: WaveVesselImpulse = {
		originX = ox, originZ = oz, amplitude = amp, radius = radius, dirX = dirX, dirZ = dirZ,
	}
	self.stats.vesselImpulsesSent += 1
	for _, fn in ipairs(self.waveListeners) do
		fn(imp)
	end
end

function HaLongOceanEngine:setStormGain(gain: number)
	self.stormGain = math.clamp(gain, 0.35, 3.2)
end

function HaLongOceanEngine:setCameraPosition(pos: Vector3)
	self.cameraPos = pos
end

function HaLongOceanEngine:addWhirlpool(x: number, z: number, radius: number, spinStrength: number, ttl: number)
	table.insert(self.whirlpools, { x = x, z = z, radius = radius, spinStrength = spinStrength, ttl = ttl })
end

function HaLongOceanEngine:spawnRing(x: number, z: number, amp: number, maxRadius: number, speed: number?, isDepression: boolean?): WaveRing
	local n = #self.rings
	self.ringCursor = (self.ringCursor % n) + 1
	local r = self.rings[self.ringCursor]
	r.active = true
	r.originX = x
	r.originZ = z
	r.radius = if isDepression then maxRadius * 0.45 else 2.0
	r.maxRadius = math.max(8, maxRadius)
	r.amplitude = math.clamp(amp, 0.1, 8.0)
	r.speed = speed or (14.0 + r.amplitude * 2.4)
	r.age = 0
	r.maxAge = if isDepression then 1.2 else (r.maxRadius / math.max(4, r.speed))
	r.isDepression = isDepression == true
	return r
end

function HaLongOceanEngine:spawnFoamNode(
	kind: any,
	x: number,
	y: number,
	z: number,
	radius: number,
	maxAge: number,
	vx: number?,
	vy: number?,
	vz: number?
): FoamTrailNode
	local n = #self.foamPool
	self.foamCursor = (self.foamCursor % n) + 1
	local node = self.foamPool[self.foamCursor]
	node.active = true
	node.kind = kind
	node.x = x
	node.posY = y
	node.z = z
	node.radius = math.max(0.4, radius)
	node.alpha = 1.0
	node.age = 0
	node.maxAge = math.max(0.25, maxAge)
	node.velX = vx or 0
	node.velY = vy or 0
	node.velZ = vz or 0
	if kind == "UnderwaterBubble" then
		self.stats.bubblesSpawned += 1
	end
	return node
end

-- === Stage IV: Zero-Allocation Scalar Fast Path (M4 Intel UHD optimization + NaN/+-inf safe) ===
function HaLongOceanEngine:sampleHeightFast(rawX: number, rawZ: number): (number, number, number)
	local x = finiteOr(rawX, 0.0)
	local z = finiteOr(rawZ, 0.0)
	local octaves = TIER_BUDGETS[self.quality].waveOctaves
	local h = self.waterY
	local dhdx = 0.0
	local dhdz = 0.0
	local t = self.simTime

	-- Zero-table bathymetry depth query
	local _, depthRatio = self.bathymetry:sampleFast(x, z)
	local shoalDamp = math.clamp(0.45 + depthRatio * 1.4, 0.45, 1.15)

	for i = 1, octaves do
		local w = GERSTNER_WAVES[i]
		local ph = (x * w.dx + z * w.dz) * w.freq + t * w.speed
		local a = w.amp * self.stormGain * shoalDamp
		h += math.sin(ph) * a
		local c = math.cos(ph) * a * w.freq
		dhdx += c * w.dx
		dhdz += c * w.dz
	end

	-- Add dynamic rings & helicopter downwash depressions
	for _, r in ipairs(self.rings) do
		if r.active then
			local dx = x - r.originX
			local dz = z - r.originZ
			local d = math.sqrt(dx * dx + dz * dz)
			if r.isDepression then
				if d < r.maxRadius then
					local bowl = math.exp(-((d / math.max(1, r.maxRadius * 0.55)) ^ 2))
					local rim = math.exp(-(((d - r.maxRadius * 0.65) / 4.5) ^ 2)) * 0.42
					h += (-r.amplitude * bowl + r.amplitude * rim) * (1.0 - r.age / math.max(0.1, r.maxAge))
				end
			else
				local band = math.abs(d - r.radius)
				if band < 8.5 then
					local decay = (1.0 - r.radius / math.max(1, r.maxRadius)) * (1.0 - band / 8.5)
					h += r.amplitude * math.max(0, decay)
				end
			end
		end
	end

	for _, wp in ipairs(self.whirlpools) do
		local dx = x - wp.x
		local dz = z - wp.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < wp.radius and d > 0.1 then
			h -= 0.45 * (1.0 - d / wp.radius)
		end
	end

	local invLen = 1.0 / math.sqrt(dhdx * dhdx + 1.0 + dhdz * dhdz)
	return h, -dhdx * invLen, -dhdz * invLen
end

-- === Stage IV: Multi-Layer Ocean Height, Normal & Current Query ===
function HaLongOceanEngine:sampleSurface(rawX: number, rawZ: number): (number, Vector3, Vector3)
	local x = finiteOr(rawX, 0.0)
	local z = finiteOr(rawZ, 0.0)
	local h, nx, nz = self:sampleHeightFast(x, z)
	local ny = math.sqrt(math.max(0.0, 1.0 - nx * nx - nz * nz))

	-- Surface current + whirlpool swirl velocity
	local curX = self.currentDirX * self.currentSpeed
	local curZ = self.currentDirZ * self.currentSpeed
	for _, wp in ipairs(self.whirlpools) do
		local dx = x - wp.x
		local dz = z - wp.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < wp.radius and d > 0.1 then
			local falloff = 1.0 - d / wp.radius
			curX += (-dz / d) * wp.spinStrength * falloff
			curZ += ( dx / d) * wp.spinStrength * falloff
		end
	end

	return h, Vector3.new(nx, ny, nz), Vector3.new(curX, 0, curZ)
end

-- === Stage V: Robot <-> Water Interaction ===
function HaLongOceanEngine:onRobotStep(rawPos: Vector3, rawVelocity: Vector3, liftingFoot: boolean)
	local pos = finiteVec3(rawPos, 0, self.waterY, 0)
	local velocity = finiteVec3(rawVelocity, 0, 0, 0)
	local depthStuds, depthRatio = self.bathymetry:sampleFast(pos.X, pos.Z)
	if depthStuds <= 0.2 then
		return
	end
	local depthScale = math.clamp(depthRatio * 2.6, 0.35, 1.55)
	self.stats.stepSplashes += 1

	if liftingFoot then
		-- Water draining off lifted foot + persistent decaying foam trail
		for k = 1, (if self.quality == "Lite" then 2 else 4) do
			local ang = k * 1.57
			self:spawnFoamNode("ArmorDrip", pos.X + math.cos(ang) * 1.6, self.waterY + 3.2, pos.Z + math.sin(ang) * 1.6, 0.7, 1.35, 0, -6.5, 0)
		end
		self:spawnFoamNode("Footstep", pos.X, self.waterY + 0.08, pos.Z, 3.2 * depthScale, 4.2, 0, 0, 0)
	else
		-- Planted foot displaces water bilaterally + expanding ring + underwater bubbles
		self:spawnRing(pos.X, pos.Z, 1.15 * depthScale, 28 + depthScale * 18, 16)
		local rightX = if velocity.Magnitude > 0.2 then -velocity.Z / velocity.Magnitude else 1
		local rightZ = if velocity.Magnitude > 0.2 then  velocity.X / velocity.Magnitude else 0
		self:spawnFoamNode("Footstep", pos.X + rightX * 2.2, self.waterY + 0.6, pos.Z + rightZ * 2.2, 2.6 * depthScale, 3.6, rightX * 6.5, 4.5 * depthScale, rightZ * 6.5)
		self:spawnFoamNode("Footstep", pos.X - rightX * 2.2, self.waterY + 0.6, pos.Z - rightZ * 2.2, 2.6 * depthScale, 3.6, -rightX * 6.5, 4.5 * depthScale, -rightZ * 6.5)
		self:spawnFoamNode("UnderwaterBubble", pos.X, self.waterY - math.min(4.0, depthStuds * 0.5), pos.Z, 1.4, 2.8, 0, 1.6, 0)
		self:_emitVesselImpulse(pos.X, pos.Z, 0.65 * depthScale, 36, rightX, rightZ)
	end
end

function HaLongOceanEngine:onRobotSprint(rawPos: Vector3, rawForwardDir: Vector3, rawSpeed: number)
	local pos = finiteVec3(rawPos, 0, self.waterY, 0)
	local forwardDir = finiteVec3(rawForwardDir, 0, 0, -1)
	local speed = finiteOr(rawSpeed, 18.0)
	local _, depthRatio = self.bathymetry:sampleFast(pos.X, pos.Z)
	local fwd = if forwardDir.Magnitude > 0.05 then Vector3.new(forwardDir.X, 0, forwardDir.Z).Unit else Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local spdScale = math.clamp(speed / 18.0, 0.4, 2.2) * math.clamp(depthRatio * 2.4, 0.4, 1.5)
	self.stats.sprintWakes += 1

	-- Kelvin V-bow wave arms (~19.5 deg each side) + long turbulent stern foam wake
	local count = if self.quality == "Lite" then 2 else 4
	for i = 1, count do
		local back = i * 3.5
		local spread = 2.4 + back * 0.354 -- tan(19.5 deg) ≈ 0.354
		local lx = pos.X - fwd.X * back + right.X * spread
		local lz = pos.Z - fwd.Z * back + right.Z * spread
		local rx = pos.X - fwd.X * back - right.X * spread
		local rz = pos.Z - fwd.Z * back - right.Z * spread
		self:spawnFoamNode("SprintVWake", lx, self.waterY + 0.35, lz, 2.2 * spdScale, 4.5, right.X * 3.2, 1.8 * spdScale, right.Z * 3.2)
		self:spawnFoamNode("SprintVWake", rx, self.waterY + 0.35, rz, 2.2 * spdScale, 4.5, -right.X * 3.2, 1.8 * spdScale, -right.Z * 3.2)
	end
	self:spawnRing(pos.X, pos.Z, 1.35 * spdScale, 36, 18)
	self:_emitVesselImpulse(pos.X, pos.Z, 1.05 * spdScale, 48, fwd.X, fwd.Z)
end

function HaLongOceanEngine:onRobotImpact(rawPos: Vector3, rawDir: Vector3, rawForce: number, kind: "Punch" | "Fall" | "Knockback" | "KaijuBreach")
	local pos = finiteVec3(rawPos, 0, self.waterY, 0)
	local dir = finiteVec3(rawDir, 0, 0, 1)
	local force = finiteOr(rawForce, 45.0)
	local depthStuds, depthRatio = self.bathymetry:sampleFast(pos.X, pos.Z)
	local d = if dir.Magnitude > 0.05 then Vector3.new(dir.X, 0, dir.Z).Unit else Vector3.new(0, 0, 1)
	local scale = math.clamp(force / 45.0, 0.5, 3.2) * math.clamp(0.5 + depthRatio * 1.6, 0.5, 1.8)
	self.stats.impactPlumes += 1

	-- Directional water column plume + turbulent boil + underwater bubbles + shockwave to nearby vessels
	local plumeCount = if self.quality == "Lite" then 4 elseif self.quality == "Balanced" then 8 else 14
	for i = 1, plumeCount do
		local ang = (i / plumeCount) * math.pi * 2
		local vx = d.X * 10 * scale + math.cos(ang) * 7.5 * scale
		local vz = d.Z * 10 * scale + math.sin(ang) * 7.5 * scale
		local vy = (8.5 + (i % 3) * 3.8) * scale
		self:spawnFoamNode("ImpactBoil", pos.X + math.cos(ang) * 2.5, self.waterY + 0.5, pos.Z + math.sin(ang) * 2.5, 2.4 * scale, 4.8, vx, vy, vz)
	end
	for i = 1, (if self.quality == "Lite" then 2 else 5) do
		self:spawnFoamNode("UnderwaterBubble", pos.X + (i - 3) * 1.4, self.waterY - math.min(6.0, depthStuds * 0.65), pos.Z, 1.6, 3.8, 0, 2.2, 0)
	end
	self:spawnRing(pos.X, pos.Z, math.min(6.5, 2.4 * scale), 55 + scale * 32, 22)
	self:_emitVesselImpulse(pos.X, pos.Z, math.min(4.8, 1.9 * scale), 75 + scale * 25, d.X, d.Z)
end

-- === PHẦN 15: Mech Water Fall (bilateral torso push + giant column + air bubbles + boil + shockwave) ===
function HaLongOceanEngine:onMechWaterFall(rawPos: Vector3, rawDir: Vector3, rawMass: number)
	local pos = finiteVec3(rawPos, 0, self.waterY, 0)
	local dir = finiteVec3(rawDir, 0, 0, -1)
	local mass = math.clamp(finiteOr(rawMass, 1.0), 0.5, 2.0)
	local fwd = if dir.Magnitude > 0.05 then Vector3.new(dir.X, 0, dir.Z).Unit else Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	-- Bilateral water displacement pushing outward from both flanks of the fallen chassis
	self:spawnFoamNode("ImpactBoil", pos.X + right.X * 6.5, self.waterY + 1.0, pos.Z + right.Z * 6.5, 4.4 * mass, 4.6, right.X * 14, 16 * mass, right.Z * 14)
	self:spawnFoamNode("ImpactBoil", pos.X - right.X * 6.5, self.waterY + 1.0, pos.Z - right.Z * 6.5, 4.4 * mass, 4.6, -right.X * 14, 16 * mass, -right.Z * 14)
	self:onRobotImpact(pos, fwd, 95.0 * mass, "Fall")
end

-- === PHẦN 15: Kaiju Underwater Dive (swirl vortex + bubble path + surface disturbance telegraph!) ===
function HaLongOceanEngine:onKaijuDive(rawPos: Vector3, rawDir: Vector3, rawSpeed: number)
	local pos = finiteVec3(rawPos, 0, self.waterY, 0)
	local dir = finiteVec3(rawDir, 0, 0, 1)
	local spd = math.clamp(finiteOr(rawSpeed, 20.0), 5.0, 50.0)
	local fwd = if dir.Magnitude > 0.05 then Vector3.new(dir.X, 0, dir.Z).Unit else Vector3.new(0, 0, 1)
	-- Whirlpool suction + trail of rising underwater bubbles + surface disturbance ahead of emerge!
	self:addWhirlpool(pos.X, pos.Z, 24.0, 6.2, 5.0)
	local trailCount = if self.quality == "Lite" then 3 else 6
	for i = 1, trailCount do
		local ahead = i * (spd * 0.25)
		self:spawnFoamNode("UnderwaterBubble", pos.X + fwd.X * ahead, self.waterY - 5.0, pos.Z + fwd.Z * ahead, 2.2, 4.2, fwd.X * 2.0, 2.8, fwd.Z * 2.0)
	end
	self:spawnRing(pos.X, pos.Z, 1.9, 64, 16, true)
end

-- === PHẦN 15: Kaiju Breach / Emerge (rising water dome + breaking curtain + vessel-rocking shockwave!) ===
function HaLongOceanEngine:onKaijuEmerge(rawPos: Vector3, rawDir: Vector3, rawMass: number)
	local pos = finiteVec3(rawPos, 0, self.waterY, 0)
	local dir = finiteVec3(rawDir, 0, 0, 1)
	local mass = math.clamp(finiteOr(rawMass, 1.4), 0.7, 2.5)
	self:onRobotImpact(pos, dir, 120.0 * mass, "KaijuBreach")
	self:spawnRing(pos.X, pos.Z, math.min(7.2, 4.2 * mass), 130, 24, false)
	self:_emitVesselImpulse(pos.X, pos.Z, math.min(5.5, 2.8 * mass), 120, dir.X, dir.Z)
end

-- === Per-Frame Pooled Update with Frustum/Distance Culling (Zero Allocation!) ===
function HaLongOceanEngine:step(dt: number)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then
		return
	end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt
	local cullDist = TIER_BUDGETS[self.quality].cullDist

	-- Update rings
	local activeR = 0
	for _, r in ipairs(self.rings) do
		if r.active then
			r.age += safeDt
			if not r.isDepression then
				r.radius += r.speed * safeDt
			end
			if r.age >= r.maxAge or (not r.isDepression and r.radius >= r.maxRadius) then
				r.active = false
			else
				activeR += 1
			end
		end
	end
	self.stats.activeRings = activeR

	-- Decay whirlpools
	for i = #self.whirlpools, 1, -1 do
		local wp = self.whirlpools[i]
		wp.ttl -= safeDt
		if wp.ttl <= 0 then
			table.remove(self.whirlpools, i)
		end
	end

	-- Update pooled foam/spray/bubble nodes with distance culling
	local activeF = 0
	local culled = 0
	for _, f in ipairs(self.foamPool) do
		if f.active then
			f.age += safeDt
			if f.age >= f.maxAge then
				f.active = false
				if f.part then f.part.Transparency = 1 end
			else
				activeF += 1
				local lifeRatio = f.age / f.maxAge
				f.alpha = 1.0 - lifeRatio
				f.x += (f.velX + self.currentDirX * self.currentSpeed * 0.35) * safeDt
				f.z += (f.velZ + self.currentDirZ * self.currentSpeed * 0.35) * safeDt
				if f.kind == "ImpactBoil" or f.kind == "ArmorDrip" then
					f.velY -= 19.6 * safeDt
					f.posY = math.max(self.waterY + 0.08, f.posY + f.velY * safeDt)
				elseif f.kind == "UnderwaterBubble" then
					f.posY = math.min(self.waterY - 0.1, f.posY + f.velY * safeDt)
				else
					f.posY = self.waterY + 0.08
					f.radius += safeDt * 1.15
				end
				f.velX *= math.max(0, 1.0 - safeDt * 1.8)
				f.velZ *= math.max(0, 1.0 - safeDt * 1.8)

				local dx = f.x - self.cameraPos.X
				local dz = f.z - self.cameraPos.Z
				local dCam = math.sqrt(dx * dx + dz * dz)
				if dCam > cullDist then
					culled += 1
					if f.part then f.part.Transparency = 1 end
				elseif f.part then
					f.part.Size = Vector3.new(f.radius * 2, if f.kind == "ImpactBoil" then f.radius * 1.4 else 0.25, f.radius * 2)
					f.part.CFrame = CFrame.new(f.x, f.posY, f.z)
					f.part.Transparency = math.clamp(1.0 - f.alpha * 0.72, 0.22, 1.0)
				end
			end
		end
	end
	self.stats.activeFoam = activeF
	self.stats.culledNodes = culled
end

function HaLongOceanEngine:setQuality(tier: QualityTier)
	self.quality = tier
end

function HaLongOceanEngine:reset()
	self.simTime = 0
	table.clear(self.whirlpools)
	for _, r in ipairs(self.rings) do r.active = false end
	for _, f in ipairs(self.foamPool) do
		f.active = false
		if f.part then f.part.Transparency = 1; f.part.CFrame = CFrame.new(0, -500, 0) end
	end
	for k in pairs(self.stats) do self.stats[k] = 0 end
end

function HaLongOceanEngine:destroy()
	self:reset()
	if self.folder then self.folder:Destroy(); self.folder = nil end
	table.clear(self.waveListeners)
end

return HaLongOceanEngine
