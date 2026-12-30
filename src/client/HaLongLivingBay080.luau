--!strict
-- TITAN SYNC ALPHA 0.8.0 — M05 HA LONG LIVING BAY & MARITIME ECOSYSTEM
-- Manages:
-- - Slope/moisture-driven tropical flora distribution descriptors (canopy, shrubs, hanging vines, moss, leaning trees, mangroves)
-- - Cua Van floating village (houses, fish cages, wooden walkways, buoys, anchors, pier, lighthouse, coastal warehouse)
-- - 4 Maritime vessel types (FishingBoat, CruiseYacht, Speedboat, Dinghy) with cabins, railings, antennas, engines
-- - Wave-following buoyancy bobbing, dynamic route navigation, combat danger evasion, progressive tilt & sinking upon damage
-- - Evacuating coastal civilians & wave-reactive floating walkways

local WaterCal = require(script.Parent.HaLongWaterCalibration080)

local M = {}

export type VesselType = "FishingBoat" | "CruiseYacht" | "Speedboat" | "Dinghy"
export type VesselState = "Patrol" | "Evading" | "Damaged" | "Listing" | "Sinking" | "Sunk"

export type Vessel = {
	id: string,
	kind: VesselType,
	position: Vector3,
	heading: number,
	speed: number,
	maxSpeed: number,
	length: number,
	hp: number,
	maxHp: number,
	rollDeg: number,
	pitchDeg: number,
	sinkDepth: number,
	state: VesselState,
	waypointIndex: number,
	hasCabin: boolean,
	hasRailing: boolean,
	hasAntenna: boolean,
	hasEngine: boolean,
}

export type FloatingBridgeSegment = {
	id: string,
	position: Vector3,
	width: number,
	length: number,
	waveLift: number,
	tiltDeg: number,
	integrity: number,
	broken: boolean,
}

export type FloraRule = {
	kind: string,
	minSlopeDeg: number,
	maxSlopeDeg: number,
	minMoisture: number,
	heightBand: { number },
	density: number,
}

local FLORA_RULES: { FloraRule } = {
	{ kind = "TropicalCanopyTree", minSlopeDeg = 0, maxSlopeDeg = 36, minMoisture = 0.45, heightBand = { 18, 160 }, density = 0.85 },
	{ kind = "CliffLeaningPine", minSlopeDeg = 32, maxSlopeDeg = 58, minMoisture = 0.30, heightBand = { 14, 130 }, density = 0.42 },
	{ kind = "TropicalShrub", minSlopeDeg = 0, maxSlopeDeg = 52, minMoisture = 0.35, heightBand = { 8, 145 }, density = 0.72 },
	{ kind = "HangingVineCurtain", minSlopeDeg = 55, maxSlopeDeg = 88, minMoisture = 0.55, heightBand = { 10, 95 }, density = 0.48 },
	{ kind = "LimestoneMossPatch", minSlopeDeg = 12, maxSlopeDeg = 76, minMoisture = 0.62, heightBand = { 3, 60 }, density = 0.66 },
	{ kind = "CoastalMangrove", minSlopeDeg = 0, maxSlopeDeg = 18, minMoisture = 0.88, heightBand = { 0, 5 }, density = 0.58 },
}

local ROUTES: { { Vector3 } } = {
	{ Vector3.new(-92, 13.02, -74), Vector3.new(64, 13.02, -98), Vector3.new(112, 13.02, 46), Vector3.new(-58, 13.02, 96) },
	{ Vector3.new(124, 13.02, -32), Vector3.new(44, 13.02, 118), Vector3.new(-108, 13.02, 62), Vector3.new(-62, 13.02, -104) },
	{ Vector3.new(-132, 13.02, 44), Vector3.new(-40, 13.02, 132), Vector3.new(94, 13.02, 88), Vector3.new(108, 13.02, -62) },
}

export type LivingBay = {
	vessels: { Vessel },
	bridges: { FloatingBridgeSegment },
	villageProps: { { id: string, kind: string, position: Vector3, intact: boolean } },
	evacuatingCivilians: number,
	evacuatedSafely: number,
	time: number,
	seaState: number,
	dangerPoints: { { pos: Vector3, radius: number, ttl: number } },
	step: (self: any, dt: number) -> (),
	reportDanger: (self: any, pos: Vector3, radius: number, duration: number?) -> (),
	applyImpact: (self: any, pos: Vector3, radius: number, force: number) -> { damagedVessels: number, brokenBridges: number },
	classifyFlora: (self: any, slopeDeg: number, moisture: number, heightAboveWater: number) -> { string },
	getSummary: (self: any) -> { [string]: any },
	reset: (self: any) -> (),
	destroy: (self: any) -> (),
}

local VESSEL_SPECS: { [VesselType]: { speed: number, length: number, hp: number, cabin: boolean, rail: boolean, ant: boolean, eng: boolean } } = {
	FishingBoat = { speed = 11.5, length = 12.0, hp = 140, cabin = true, rail = true, ant = true, eng = true },
	CruiseYacht = { speed = 8.2, length = 24.0, hp = 320, cabin = true, rail = true, ant = true, eng = true },
	Speedboat = { speed = 22.0, length = 8.0, hp = 80, cabin = false, rail = true, ant = false, eng = true },
	Dinghy = { speed = 6.5, length = 5.2, hp = 45, cabin = false, rail = false, ant = false, eng = false },
}

local function initBayData(self: any)
	self.vessels = {}
	self.bridges = {}
	self.villageProps = {}
	self.dangerPoints = {}
	self.evacuatingCivilians = 28
	self.evacuatedSafely = 0
	self.evacAccum = 0
	self.time = 0

	local fleetPlan: { VesselType } = {
		"CruiseYacht", "CruiseYacht", "FishingBoat", "FishingBoat", "FishingBoat",
		"Speedboat", "Speedboat", "Dinghy", "Dinghy", "FishingBoat",
	}
	for i, kind in ipairs(fleetPlan) do
		local spec = VESSEL_SPECS[kind]
		local route = ROUTES[((i - 1) % #ROUTES) + 1]
		local start = route[((i - 1) % #route) + 1]
		table.insert(self.vessels, {
			id = string.format("HL_Vessel_%02d", i),
			kind = kind,
			position = start + Vector3.new((i % 3 - 1) * 14, 0, ((i + 1) % 3 - 1) * 12),
			heading = (i * 0.7) % (math.pi * 2),
			speed = spec.speed * 0.75,
			maxSpeed = spec.speed,
			length = spec.length,
			hp = spec.hp,
			maxHp = spec.hp,
			rollDeg = 0,
			pitchDeg = 0,
			sinkDepth = 0,
			state = "Patrol",
			waypointIndex = ((i) % #route) + 1,
			hasCabin = spec.cabin,
			hasRailing = spec.rail,
			hasAntenna = spec.ant,
			hasEngine = spec.eng,
		})
	end

	-- Cua Van floating village props: houses, fish cages, buoys, anchors, pier, lighthouse, coastal warehouse
	local propList = {
		{ kind = "FloatingHouse", x = -112, z = -88 },
		{ kind = "FloatingHouse", x = -98, z = -94 },
		{ kind = "FloatingHouse", x = -104, z = -76 },
		{ kind = "FloatingHouse", x = -88, z = -82 },
		{ kind = "FishCage", x = -118, z = -72 },
		{ kind = "FishCage", x = -82, z = -96 },
		{ kind = "MooringBuoy", x = -72, z = -66 },
		{ kind = "AnchorPost", x = -124, z = -86 },
		{ kind = "WoodenPier", x = 140, z = -84 },
		{ kind = "HarborLighthouse", x = 158, z = -108 },
		{ kind = "CoastalWarehouse", x = 148, z = -72 },
	}
	for i, p in ipairs(propList) do
		table.insert(self.villageProps, {
			id = string.format("HL_BayProp_%02d", i),
			kind = p.kind,
			position = Vector3.new(p.x, WaterCal.SEA_LEVEL, p.z),
			intact = true,
		})
	end

	-- Wave-reactive floating walkways linking Cua Van houses
	for i = 1, 6 do
		table.insert(self.bridges, {
			id = string.format("HL_FloatBridge_%02d", i),
			position = Vector3.new(-112 + (i - 1) * 8, WaterCal.SEA_LEVEL + 0.25, -85 + (i % 2) * 5),
			width = 3.2,
			length = 8.0,
			waveLift = 0,
			tiltDeg = 0,
			integrity = 100,
			broken = false,
		})
	end
end

function M.new(): LivingBay
	local self: any = {
		seaState = 1.0,
	}
	initBayData(self)

	function self.classifyFlora(_self: any, slopeDeg: number, moisture: number, heightAboveWater: number): { string }
		local matched = {}
		for _, rule in ipairs(FLORA_RULES) do
			if slopeDeg >= rule.minSlopeDeg
				and slopeDeg <= rule.maxSlopeDeg
				and moisture >= rule.minMoisture
				and heightAboveWater >= rule.heightBand[1]
				and heightAboveWater <= rule.heightBand[2] then
				table.insert(matched, rule.kind)
			end
		end
		return matched
	end

	function self.reportDanger(s: any, pos: Vector3, radius: number, duration: number?)
		table.insert(s.dangerPoints, {
			pos = pos,
			radius = math.max(12, radius),
			ttl = duration or 8.0,
		})
		if #s.dangerPoints > 24 then
			table.remove(s.dangerPoints, 1)
		end
	end

	function self.applyImpact(s: any, pos: Vector3, radius: number, force: number)
		local damagedVessels = 0
		local brokenBridges = 0
		s:reportDanger(pos, radius * 2.4, 10.0)

		for _, v in ipairs(s.vessels) do
			if v.state ~= "Sunk" then
				local d = (Vector3.new(v.position.X, 0, v.position.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
				if d <= radius + v.length * 0.6 then
					local falloff = 1 - math.clamp(d / math.max(1, radius + v.length), 0, 0.92)
					local dmg = force * falloff
					if dmg > 12 then
						v.hp = math.max(0, v.hp - dmg)
						damagedVessels += 1
						v.rollDeg = math.clamp(v.rollDeg + (dmg / v.maxHp) * 38, -55, 55)
						if v.hp <= 0 then
							v.state = "Sinking"
						elseif v.hp < v.maxHp * 0.45 then
							v.state = "Listing"
						else
							v.state = "Damaged"
						end
					end
				end
			end
		end

		for _, br in ipairs(s.bridges) do
			if not br.broken then
				local d = (Vector3.new(br.position.X, 0, br.position.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
				if d <= radius + 6 then
					local dmg = force * (1 - math.clamp(d / (radius + 6), 0, 0.9))
					br.integrity = math.max(0, br.integrity - dmg)
					if br.integrity <= 0 then
						br.broken = true
						brokenBridges += 1
					end
				end
			end
		end

		return { damagedVessels = damagedVessels, brokenBridges = brokenBridges }
	end

	function self.step(s: any, dt: number)
		local stepDt = math.clamp(dt, 0, 0.25)
		s.time += stepDt

		-- Decay active combat danger zones
		for i = #s.dangerPoints, 1, -1 do
			s.dangerPoints[i].ttl -= stepDt
			if s.dangerPoints[i].ttl <= 0 then
				table.remove(s.dangerPoints, i)
			end
		end

		-- Update vessels (buoyancy bobbing, evasion, progressive tilt & sinking)
		for idx, v in ipairs(s.vessels) do
			local waveY = WaterCal.SEA_LEVEL + WaterCal.getWaveHeight(v.position.X, v.position.Z, s.time, s.seaState)
			local waveSlopeX = WaterCal.getWaveHeight(v.position.X + 2, v.position.Z, s.time, s.seaState)
				- WaterCal.getWaveHeight(v.position.X - 2, v.position.Z, s.time, s.seaState)

			if v.state == "Sinking" then
				v.sinkDepth += stepDt * 1.45
				v.rollDeg = math.min(68, v.rollDeg + stepDt * 16)
				v.pitchDeg = math.min(35, v.pitchDeg + stepDt * 9)
				v.position = Vector3.new(v.position.X, waveY - v.sinkDepth, v.position.Z)
				if v.sinkDepth >= 9.5 then
					v.state = "Sunk"
				end
			elseif v.state ~= "Sunk" then
				-- Check danger evasion
				local evadeVec = Vector3.zero
				for _, dg in ipairs(s.dangerPoints) do
					local diff = Vector3.new(v.position.X - dg.pos.X, 0, v.position.Z - dg.pos.Z)
					local d = diff.Magnitude
					if d < dg.radius and d > 0.01 then
						evadeVec += diff.Unit * (1 - d / dg.radius)
					end
				end

				local dir: Vector3
				if evadeVec.Magnitude > 0.05 then
					dir = evadeVec.Unit
					if v.state == "Patrol" then
						v.state = "Evading"
					end
					v.speed = v.maxSpeed * (if v.state == "Listing" then 0.35 else 1.15)
				else
					if v.state == "Evading" then
						v.state = "Patrol"
					end
					local route = ROUTES[((idx - 1) % #ROUTES) + 1]
					local wp = route[v.waypointIndex]
					local toWp = Vector3.new(wp.X - v.position.X, 0, wp.Z - v.position.Z)
					if toWp.Magnitude < 12 then
						v.waypointIndex = (v.waypointIndex % #route) + 1
						wp = route[v.waypointIndex]
						toWp = Vector3.new(wp.X - v.position.X, 0, wp.Z - v.position.Z)
					end
					dir = if toWp.Magnitude > 0.01 then toWp.Unit else Vector3.new(1, 0, 0)
					v.speed = v.maxSpeed * (if v.state == "Listing" then 0.42 else 0.78)
				end

				v.heading = math.atan2(dir.X, dir.Z)
				local nx = v.position.X + dir.X * v.speed * stepDt
				local nz = v.position.Z + dir.Z * v.speed * stepDt
				local listPenalty = if v.state == "Listing" then 1.25 else 0
				v.position = Vector3.new(nx, waveY - listPenalty, nz)
				local targetRoll = waveSlopeX * 14 + (if v.state == "Listing" then 24 else 0)
				v.rollDeg += (targetRoll - v.rollDeg) * math.min(1, stepDt * 4)
				v.pitchDeg = math.sin(s.time * 1.8 + idx) * (3.5 * s.seaState)
			end
		end

		-- Wave-reactive floating walkways
		for i, br in ipairs(s.bridges) do
			local wy = WaterCal.getWaveHeight(br.position.X, br.position.Z, s.time, s.seaState)
			br.waveLift = wy
			br.tiltDeg = math.sin(s.time * 2.1 + i) * 6.5 * s.seaState + (if br.broken then 28 else 0)
			br.position = Vector3.new(br.position.X, WaterCal.SEA_LEVEL + 0.25 + wy - (if br.broken then 0.9 else 0), br.position.Z)
		end

		-- Evacuate civilians smoothly when danger is active (frame-rate independent accumulator!)
		if #s.dangerPoints > 0 and s.evacuatingCivilians > 0 then
			s.evacAccum += stepDt * 3.5
			local moved = math.min(s.evacuatingCivilians, math.floor(s.evacAccum))
			if moved > 0 then
				s.evacAccum -= moved
				s.evacuatingCivilians -= moved
				s.evacuatedSafely += moved
			end
		end
	end

	function self.getSummary(s: any)
		local active, evading, sinking = 0, 0, 0
		for _, v in ipairs(s.vessels) do
			if v.state ~= "Sunk" then active += 1 end
			if v.state == "Evading" then evading += 1 end
			if v.state == "Sinking" or v.state == "Sunk" then sinking += 1 end
		end
		return {
			vesselsTotal = #s.vessels,
			vesselsActive = active,
			vesselsEvading = evading,
			vesselsSinkingOrSunk = sinking,
			villageProps = #s.villageProps,
			bridges = #s.bridges,
			floraRules = #FLORA_RULES,
			evacuatingCivilians = s.evacuatingCivilians,
			evacuatedSafely = s.evacuatedSafely,
		}
	end

	function self.reset(s: any)
		initBayData(s)
	end

	function self.destroy(s: any)
		table.clear(s.vessels)
		table.clear(s.bridges)
		table.clear(s.villageProps)
		table.clear(s.dangerPoints)
	end

	return self
end

M.FLORA_RULES = FLORA_RULES

return M
