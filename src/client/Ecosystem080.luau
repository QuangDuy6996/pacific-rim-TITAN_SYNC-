--!strict
-- src/client/Ecosystem080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 10: Living World Ambient Ecosystem (Maritime & Urban)
-- Distance-updated micro-details (0 runtime Instance.new!):
--   * Ha Long: fish schools, seabirds, island bird flocks startling on combat, fishing/tour boats,
--              fishermen, nets, floating buoys, swaying trees, falling leaves, clear shoal seaweed
--   * Cities: rooftop birds scattering on tremors, wind paper/leaves, sewer steam, spinning HVAC fans,
--             animated original billboards, emergency shop shutters closing on evac, apartment window cycles

local Ecosystem080 = {}
Ecosystem080.__index = Ecosystem080
Ecosystem080.VERSION = "0.8.0"

export type EcoBiome = "Maritime" | "Urban"

export type EcoAgent = {
	id: string,
	kind: string,
	x: number, y: number, z: number,
	phase: number,
	startled: boolean,
	activeNearCam: boolean,
}

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function Ecosystem080.new(biome: EcoBiome?)
	local self: any = setmetatable({}, Ecosystem080)
	self.biome = (biome or "Urban") :: EcoBiome
	self.simTime = 0.0
	self.windSpeed = 8.0
	self.shuttersClosedRatio = 0.0 -- 0 = shops open, 1 = emergency rolling shutters closed during evac
	self.litApartmentRatio = 0.68
	self.agents = {} :: { EcoAgent }
	self.stats = {
		totalAgents = 0,
		updatedNearCam = 0,
		culledFar = 0,
		startledFlocks = 0,
		shuttersClosed = false,
	}
	self:populate(self.biome)
	return self
end

function Ecosystem080.populate(self: any, biome: EcoBiome)
	self.biome = biome
	table.clear(self.agents)
	local kinds = if biome == "Maritime"
		then { "FishSchool", "SeabirdFlock", "FishingBoat", "TourBoat", "Fisherman", "FishingNet", "FloatingBuoy", "SwayingTree", "FallingLeaves", "ShallowSeaweed" }
		else { "RooftopBirds", "WindPaperLeaves", "SewerSteamVent", "RooftopHVACFan", "OriginalBillboard", "ShopShutter", "ApartmentLightGroup", "StreetTreeSway" }
	for i, k in ipairs(kinds) do
		for copy = 1, 3 do
			local idx = (i - 1) * 3 + copy
			table.insert(self.agents, {
				id = string.format("ECO_%s_%02d", k, copy),
				kind = k,
				x = -105 + ((idx * 23) % 210),
				y = if string.find(k, "Bird") then 34 else 2,
				z = -110 + ((idx * 31) % 220),
				phase = idx * 0.55,
				startled = false,
				activeNearCam = true,
			})
		end
	end
	self.stats.totalAgents = #self.agents
end

function Ecosystem080.onTremorOrExplosion(self: any, x: number, z: number, radius: number?)
	local ox, oz, rad = finite(x, 0), finite(z, 0), math.clamp(finite(radius, 90), 20, 220)
	for _, ag in ipairs(self.agents) do
		if ag.kind == "SeabirdFlock" or ag.kind == "RooftopBirds" then
			local d = math.sqrt((ag.x - ox) ^ 2 + (ag.z - oz) ^ 2)
			if d <= rad and not ag.startled then
				ag.startled = true
				self.stats.startledFlocks += 1
			end
		end
	end
end

function Ecosystem080.setEvacuationShutters(self: any, close: boolean)
	self.shuttersClosedRatio = if close then 1.0 else 0.0
	self.stats.shuttersClosed = close
end

function Ecosystem080.step(self: any, dt: number, camX: number?, camZ: number?, cullDist: number?)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	self.simTime += safeDt
	local cx, cz = finite(camX, 0), finite(camZ, 60)
	local maxD = math.clamp(finite(cullDist, 185), 60, 400)

	local upd, cul = 0, 0
	for _, ag in ipairs(self.agents) do
		local d = math.sqrt((ag.x - cx) ^ 2 + (ag.z - cz) ^ 2)
		if d > maxD then
			ag.activeNearCam = false
			cul += 1
		else
			ag.activeNearCam = true
			upd += 1
			ag.phase += safeDt * (1.2 + self.windSpeed * 0.08)
			if ag.startled then
				ag.y = math.min(110, ag.y + safeDt * 18.0)
				ag.x += math.cos(ag.phase) * 14.0 * safeDt
			elseif ag.kind == "FishSchool" or ag.kind == "SeabirdFlock" then
				ag.x += math.cos(ag.phase * 0.5) * 4.5 * safeDt
				ag.z += math.sin(ag.phase * 0.5) * 4.5 * safeDt
			end
		end
	end
	self.litApartmentRatio = 0.55 + 0.15 * math.sin(self.simTime * 0.15)
	self.stats.updatedNearCam = upd
	self.stats.culledFar = cul
end

function Ecosystem080.reset(self: any)
	self.simTime = 0; self.shuttersClosedRatio = 0
	self.stats.startledFlocks = 0; self.stats.shuttersClosed = false
	self:populate(self.biome)
end

return Ecosystem080
