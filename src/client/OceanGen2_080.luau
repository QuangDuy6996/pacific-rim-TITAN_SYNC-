--!strict
-- src/client/OceanGen2_080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 9: Next-Gen Multi-Layer Ocean & Combat Water Interaction
-- Upgrades Ha Long / coastal water with:
--   * Multi-layer directional waves + wind angle + shoreline wave reflection + coastal overtopping
--   * Depth-dependent emerald color + harbor turbidity gradient + shore foam accumulation
--   * Cinematic deployment rotor downwash & water-entry shockwaves
--   * Robot vs Kaiju grapple water push, slam wave interference, floating object impulse & backwash drain
--   * Zero dynamic physics spam (fixed ring/foam pools, 0 runtime Instance.new!)

local OceanGen2_080 = {}
OceanGen2_080.__index = OceanGen2_080
OceanGen2_080.VERSION = "0.8.0"

export type InterferenceRing = {
	active: boolean,
	ox: number, oz: number,
	radius: number, maxRadius: number,
	amp: number, speed: number,
	age: number, maxAge: number,
	reflected: boolean,
}

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function OceanGen2_080.new(opts: { waterY: number?, shoreZ: number?, harborX: number? }?)
	local cfg: any = opts or {}
	local self: any = setmetatable({}, OceanGen2_080)
	self.waterY = finite(cfg.waterY, 0.0)
	self.shoreZ = finite(cfg.shoreZ, -148.0) -- Coastal seawall / shore reflection line
	self.harborX = finite(cfg.harborX, 80.0)
	self.simTime = 0.0
	self.windDirX = 0.78
	self.windDirZ = 0.62
	self.windSpeed = 12.0
	self.stormGain = 1.0
	self.tideOffset = 0.0
	self.shoreFoamAccum = 0.25
	self.overtoppingSpray = 0.0
	self.backwashRate = 0.0

	self.rings = table.create(32) :: { InterferenceRing }
	for i = 1, 32 do
		self.rings[i] = {
			active = false, ox = 0, oz = 0, radius = 0, maxRadius = 40,
			amp = 0, speed = 16, age = 0, maxAge = 3.5, reflected = false,
		}
	end
	self.ringCursor = 0

	self.stats = {
		activeRings = 0,
		reflectedWaves = 0,
		grapplePushes = 0,
		slamOvertops = 0,
		deploymentDownwashHits = 0,
		vesselImpulses = 0,
	}
	return self
end

function OceanGen2_080.setWindAndTide(self: any, dirX: number, dirZ: number, speed: number, stormGain: number?, tideOffset: number?)
	local dx, dz = finite(dirX, 0.78), finite(dirZ, 0.62)
	local m = math.max(1e-4, math.sqrt(dx * dx + dz * dz))
	self.windDirX = dx / m
	self.windDirZ = dz / m
	self.windSpeed = math.clamp(finite(speed, 12), 1, 48)
	self.stormGain = math.clamp(finite(stormGain, 1.0), 0.4, 3.0)
	self.tideOffset = math.clamp(finite(tideOffset, 0.0), -2.5, 4.5)
end

function OceanGen2_080._pushRing(self: any, ox: number, oz: number, amp: number, maxRad: number, speed: number, reflected: boolean?)
	self.ringCursor = (self.ringCursor % #self.rings) + 1
	local r = self.rings[self.ringCursor]
	r.active = true
	r.ox = finite(ox, 0); r.oz = finite(oz, 0)
	r.radius = 1.5; r.maxRadius = math.clamp(finite(maxRad, 65), 10, 180)
	r.amp = math.clamp(finite(amp, 1.5), 0.2, 8.0)
	r.speed = math.clamp(finite(speed, 18), 6, 42)
	r.age = 0; r.maxAge = r.maxRadius / r.speed
	r.reflected = reflected == true
end

-- Sample full ocean surface: height, reflection, depth color, harbor turbidity & flow
function OceanGen2_080.samplePoint(self: any, rawX: number, rawZ: number, depthStuds: number?): {
	height: number,
	colorRGB: { number },
	turbidity: number,
	foam: number,
	flowX: number,
	flowZ: number,
}
	local x, z = finite(rawX, 0), finite(rawZ, 0)
	local depth = math.clamp(finite(depthStuds, 9.0), 0.5, 30.0)
	local t = self.simTime
	local p1 = (x * self.windDirX + z * self.windDirZ) * 0.09 + t * (1.2 + self.windSpeed * 0.06)
	local p2 = (x * -self.windDirZ + z * self.windDirX) * 0.16 + t * 2.1
	local h = self.waterY + self.tideOffset
		+ (math.sin(p1) * 0.52 + math.cos(p2) * 0.24 + math.sin(x * 0.28 - z * 0.22 + t * 3.1) * 0.10) * self.stormGain

	-- Add multi-ring wave interference & reflected coastal rebound!
	local ringFoam = 0.0
	for _, r in ipairs(self.rings) do
		if r.active then
			local d = math.sqrt((x - r.ox) ^ 2 + (z - r.oz) ^ 2)
			local band = math.abs(d - r.radius)
			if band < 8.5 then
				local falloff = (1.0 - band / 8.5) * (1.0 - r.age / math.max(0.1, r.maxAge))
				h += math.cos((band / 8.5) * math.pi * 0.5) * r.amp * falloff
				ringFoam = math.max(ringFoam, falloff * 0.85)
			end
		end
	end

	-- Depth-graded emerald color + harbor turbidity near docks
	local harborDist = math.abs(x - self.harborX) + math.abs(z - self.shoreZ)
	local turbidity = math.clamp(1.0 - harborDist / 95.0, 0.0, 0.85)
	local dNorm = math.clamp(depth / 22.0, 0.0, 1.0)
	local rCol = math.floor(26 + (1 - dNorm) * 28 + turbidity * 34)
	local gCol = math.floor(156 - dNorm * 88 - turbidity * 28)
	local bCol = math.floor(148 - dNorm * 46 - turbidity * 48)
	local shoreDist = math.abs(z - self.shoreZ)
	local shoreFoam = if shoreDist < 12.0 then self.shoreFoamAccum * (1.0 - shoreDist / 12.0) else 0.0

	return {
		height = h,
		colorRGB = { rCol, gCol, bCol },
		turbidity = turbidity,
		foam = math.clamp(shoreFoam + ringFoam, 0, 1),
		flowX = self.windDirX * (1.2 + self.windSpeed * 0.08),
		flowZ = self.windDirZ * (1.2 + self.windSpeed * 0.08),
	}
end

-- Deployment water interaction (rotor downwash depression -> multi-layer entry waves)
function OceanGen2_080.onDeploymentWaterAction(self: any, stage: "RotorDownwash" | "WaterEntry" | "HeavyLanding", x: number, z: number, mass: number?)
	local m = math.clamp(finite(mass, 1.0), 0.6, 2.0)
	if stage == "RotorDownwash" then
		self.stats.deploymentDownwashHits += 1
		self:_pushRing(x, z, 0.95 * m, 42, 16, false)
	elseif stage == "WaterEntry" then
		self:_pushRing(x, z, 3.8 * m, 110, 26, false)
		self:_pushRing(x, z, 2.2 * m, 85, 19, false)
		self.stats.vesselImpulses += 1
	else
		self:_pushRing(x, z, 3.1 * m, 95, 22, false)
		self.shoreFoamAccum = math.min(1.0, self.shoreFoamAccum + 0.25)
		self.stats.vesselImpulses += 1
	end
end

-- Robot vs Kaiju grapple water push & body-slam interference waves!
function OceanGen2_080.onGrappleWaterPush(self: any, ax: number, az: number, bx: number, bz: number, intensity: number?, isSlam: boolean?)
	local inten = math.clamp(finite(intensity, 1.2), 0.3, 3.0)
	local midX, midZ = (finite(ax, 0) + finite(bx, 0)) * 0.5, (finite(az, 0) + finite(bz, 0)) * 0.5
	self.stats.grapplePushes += 1
	-- Dual rings radiating from both bodies create genuine surface wave interference!
	self:_pushRing(ax, az, 1.8 * inten, 72, 21, false)
	self:_pushRing(bx, bz, 2.1 * inten, 82, 22, false)
	if isSlam then
		self:_pushRing(midX, midZ, 4.4 * inten, 130, 28, false)
		self.overtoppingSpray = math.min(1.0, self.overtoppingSpray + 0.65)
		self.backwashRate = 0.85
		self.stats.slamOvertops += 1
		self.stats.vesselImpulses += 1
	end
end

function OceanGen2_080.step(self: any, dt: number)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt
	self.overtoppingSpray = math.max(0, self.overtoppingSpray - safeDt * 0.22)
	self.backwashRate = math.max(0, self.backwashRate - safeDt * 0.18)
	self.shoreFoamAccum = math.max(0.22, self.shoreFoamAccum - safeDt * 0.04)

	local act = 0
	for _, r in ipairs(self.rings) do
		if r.active then
			r.age += safeDt
			r.radius += r.speed * safeDt
			-- Reflect wave off coastal seawall once!
			if not r.reflected and math.abs(r.oz - self.shoreZ) <= r.radius and r.amp >= 1.2 then
				r.reflected = true
				self:_pushRing(r.ox, self.shoreZ + 2.0, r.amp * 0.48, r.maxRadius * 0.55, r.speed * 0.85, true)
				self.shoreFoamAccum = math.min(1.0, self.shoreFoamAccum + 0.18)
				self.stats.reflectedWaves += 1
			end
			if r.age >= r.maxAge or r.radius >= r.maxRadius then
				r.active = false
			else
				act += 1
			end
		end
	end
	self.stats.activeRings = act
end

function OceanGen2_080.reset(self: any)
	self.simTime = 0; self.tideOffset = 0; self.overtoppingSpray = 0; self.backwashRate = 0; self.shoreFoamAccum = 0.25
	for _, r in ipairs(self.rings) do r.active = false; r.age = 0; r.radius = 0; r.reflected = false end
	for k in pairs(self.stats) do self.stats[k] = 0 end
end

return OceanGen2_080
