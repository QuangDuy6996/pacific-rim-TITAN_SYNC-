--!strict
-- TITAN SYNC ALPHA 0.8.0 — M12 DYNAMIC TRAFFIC & MARITIME LANE DIRECTOR
-- Simulates city lanes, signalized intersections, braking distances, dynamic rerouting around
-- blocked/collapsed corridors, traffic jams, weather-reactive headlights/taillights,
-- safe rescue convoy arrival, and maritime boat lane rerouting.

local M = {}

export type VehicleRole = "Sedan" | "Taxi" | "Bus" | "Truck" | "Ambulance" | "FireTruck" | "Police" | "PatrolBoat"
export type VehicleStatus = "Cruising" | "Braking" | "StoppedAtSignal" | "Jammed" | "Rerouting" | "RescueInbound" | "Yielded"

export type TrafficAgent = {
	id: string,
	role: VehicleRole,
	laneId: string,
	position: Vector3,
	heading: number,
	speed: number,
	targetSpeed: number,
	braking: boolean,
	headlightsOn: boolean,
	taillightsBright: boolean,
	sirenActive: boolean,
	status: VehicleStatus,
	isMaritime: boolean,
	rerouteCount: number,
}

export type BlockedZone = {
	position: Vector3,
	radius: number,
	reason: string,
	ttl: number,
}

function M.new(maxAgents: number?)
	local self: any = {
		maxAgents = maxAgents or 48,
		agents = {} :: { TrafficAgent },
		blockedZones = {} :: { BlockedZone },
		signalPhase = 0, -- 0 = NS green, 1 = EW green
		signalTimer = 0,
		weatherSpeedScale = 1.0,
		lampsRequired = false,
		time = 0,
		jamCount = 0,
		rescueArrivals = 0,
	}

	local function seedCityAndMaritime(s: any, mapId: string)
		table.clear(s.agents)
		table.clear(s.blockedZones)
		s.jamCount = 0
		s.rescueArrivals = 0

		local roles: { VehicleRole } = if mapId == "HaLong"
			then { "PatrolBoat", "PatrolBoat", "PatrolBoat", "PatrolBoat", "Ambulance", "FireTruck" }
			elseif mapId == "NewYork"
			then { "Taxi", "Taxi", "Taxi", "Bus", "Sedan", "Sedan", "Ambulance", "FireTruck", "Police", "Truck", "Taxi", "Sedan" }
			else { "Sedan", "Sedan", "Taxi", "Bus", "Truck", "Sedan", "Ambulance", "FireTruck", "Police", "Sedan", "Bus", "Truck" }

		local count = math.min(s.maxAgents, #roles * 2)
		for i = 1, count do
			local role = roles[((i - 1) % #roles) + 1]
			local maritime = (role == "PatrolBoat")
			local isNS = (i % 2 == 0)
			local laneOffset = ((i % 4) - 1.5) * 7.5
			local startPos = if maritime
				then Vector3.new(-140 + i * 28, 13.02, -90 + (i % 3) * 72)
				elseif isNS
				then Vector3.new(laneOffset, 0.8, -160 + (i * 22) % 320)
				else Vector3.new(-160 + (i * 24) % 320, 0.8, laneOffset)
			local isEmergency = (role == "Ambulance" or role == "FireTruck" or role == "Police")
			table.insert(s.agents, {
				id = string.format("TRF_%s_%02d", mapId, i),
				role = role,
				laneId = if maritime then "SeaLane_A" elseif isNS then "Avenue_NS" else "CrossStreet_EW",
				position = startPos,
				heading = if isNS then 0 else math.pi * 0.5,
				speed = if maritime then 10 else 16,
				targetSpeed = if isEmergency then 24 elseif role == "Bus" or role == "Truck" then 13 elseif maritime then 11 else 18,
				braking = false,
				headlightsOn = s.lampsRequired,
				taillightsBright = false,
				sirenActive = false,
				status = "Cruising",
				isMaritime = maritime,
				rerouteCount = 0,
			})
		end
	end

	function self.configureForMap(s: any, mapId: string)
		seedCityAndMaritime(s, mapId)
	end

	function self.setWeatherContext(s: any, speedScale: number, lampsOn: boolean)
		s.weatherSpeedScale = math.clamp(speedScale, 0.35, 1.0)
		s.lampsRequired = lampsOn
	end

	function self.reportBlockedArea(s: any, pos: Vector3, radius: number, reason: string?, duration: number?)
		table.insert(s.blockedZones, {
			position = pos,
			radius = math.max(14, radius),
			reason = reason or "Collapse",
			ttl = duration or 25.0,
		})
		if #s.blockedZones > 24 then
			table.remove(s.blockedZones, 1)
		end
		-- Dispatch emergency vehicles to perimeter safely (stop outside hazard radius!)
		for _, a in ipairs(s.agents) do
			if a.role == "Ambulance" or a.role == "FireTruck" or a.role == "Police" then
				a.sirenActive = true
				a.status = "RescueInbound"
			end
		end
	end

	function self.step(s: any, dt: number)
		local stepDt = math.clamp(dt, 0, 0.25)
		s.time += stepDt
		s.signalTimer += stepDt
		if s.signalTimer >= 7.5 then
			s.signalTimer = 0
			s.signalPhase = 1 - s.signalPhase
		end

		for i = #s.blockedZones, 1, -1 do
			s.blockedZones[i].ttl -= stepDt
			if s.blockedZones[i].ttl <= 0 then
				table.remove(s.blockedZones, i)
			end
		end

		local jams = 0
		for idx, a in ipairs(s.agents) do
			a.headlightsOn = s.lampsRequired or a.sirenActive
			local dir = Vector3.new(math.sin(a.heading), 0, math.cos(a.heading))
			local blockedAhead = false
			local hazardDist = 9999

			for _, bz in ipairs(s.blockedZones) do
				local toHazard = Vector3.new(bz.position.X - a.position.X, 0, bz.position.Z - a.position.Z)
				local d = toHazard.Magnitude
				if d < hazardDist then hazardDist = d end
				if d < bz.radius + 18 and toHazard:Dot(dir) > 0 then
					blockedAhead = true
				end
			end

			-- Signal check near central intersection (|x| < 18, |z| < 18) for non-emergency ground vehicles
			local nearIntersection = (not a.isMaritime) and (math.abs(a.position.X) < 18 and math.abs(a.position.Z) < 18)
			local redLight = nearIntersection
				and (not a.sirenActive)
				and ((a.laneId == "Avenue_NS" and s.signalPhase == 1) or (a.laneId == "CrossStreet_EW" and s.signalPhase == 0))

			-- Headway spacing check against agent ahead on same lane
			local vehicleAhead = false
			for j, other in ipairs(s.agents) do
				if j ~= idx and other.laneId == a.laneId then
					local diff = other.position - a.position
					if diff.Magnitude < 13 and diff:Dot(dir) > 0 then
						vehicleAhead = true
						break
					end
				end
			end

			if a.status == "RescueInbound" and #s.blockedZones > 0 then
				local targetBz = s.blockedZones[1]
				local toT = Vector3.new(targetBz.position.X - a.position.X, 0, targetBz.position.Z - a.position.Z)
				if toT.Magnitude <= targetBz.radius + 16 then
					-- Safe staging perimeter reached! Never drive into falling rubble!
					a.speed = 0
					a.braking = true
					a.taillightsBright = true
					a.status = "Yielded"
					s.rescueArrivals += 1
				else
					local u = toT.Unit
					a.heading = math.atan2(u.X, u.Z)
					a.speed = a.targetSpeed * s.weatherSpeedScale
					a.braking = false
					a.taillightsBright = false
					a.position += u * a.speed * stepDt
				end
			elseif blockedAhead then
				-- Brake & dynamically reroute 90 degrees onto parallel bypass corridor
				a.braking = true
				a.taillightsBright = true
				a.heading = (a.heading + math.pi * 0.5) % (math.pi * 2)
				a.status = "Rerouting"
				a.rerouteCount += 1
				a.speed = math.max(3.5, a.targetSpeed * 0.45 * s.weatherSpeedScale)
				local newDir = Vector3.new(math.sin(a.heading), 0, math.cos(a.heading))
				a.position += newDir * a.speed * stepDt
			elseif redLight then
				a.braking = true
				a.taillightsBright = true
				a.speed = math.max(0, a.speed - 28 * stepDt)
				a.status = "StoppedAtSignal"
			elseif vehicleAhead then
				a.braking = true
				a.taillightsBright = true
				a.speed = math.max(0, a.speed - 24 * stepDt)
				a.status = "Jammed"
				jams += 1
			else
				a.braking = false
				a.taillightsBright = false
				local desired = a.targetSpeed * s.weatherSpeedScale
				a.speed += (desired - a.speed) * math.min(1, stepDt * 3.5)
				a.status = "Cruising"
				a.position += dir * a.speed * stepDt
				-- Wrap smoothly at district perimeter (-220..220)
				if math.abs(a.position.X) > 220 then
					a.position = Vector3.new(-math.sign(a.position.X) * 210, a.position.Y, a.position.Z)
				end
				if math.abs(a.position.Z) > 220 then
					a.position = Vector3.new(a.position.X, a.position.Y, -math.sign(a.position.Z) * 210)
				end
			end
		end
		s.jamCount = jams
	end

	function self.getMetrics(s: any)
		local rerouted, emergency = 0, 0
		for _, a in ipairs(s.agents) do
			if a.rerouteCount > 0 then rerouted += 1 end
			if a.sirenActive then emergency += 1 end
		end
		return {
			totalAgents = #s.agents,
			blockedZones = #s.blockedZones,
			jamCount = s.jamCount,
			reroutedVehicles = rerouted,
			emergencyActive = emergency,
			rescueArrivals = s.rescueArrivals,
		}
	end

	function self.reset(s: any)
		table.clear(s.blockedZones)
		s.jamCount = 0
		s.rescueArrivals = 0
		s.time = 0
	end

	function self.destroy(s: any)
		table.clear(s.agents)
		table.clear(s.blockedZones)
	end

	seedCityAndMaritime(self, "Shanghai")
	return self
end

return M
