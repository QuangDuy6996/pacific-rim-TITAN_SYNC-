--!strict
-- TITAN SYNC ALPHA 0.8.0 — M13 GROUP-SIMULATED CIVILIAN EVACUATION & RESCUE CROWD
-- Zero Humanoid overhead! Simulates cohesive pedestrian groups reacting to acoustic shock,
-- fleeing collapse zones toward designated rescue staging shelters & marshals,
-- with strictly non-graphic safety presentation (no gore/graphic injury).

local M = {}

export type CrowdBehavior = "Walking" | "Alerted" | "Fleeing" | "Marshaling" | "EvacuatedSafe"

export type CrowdCluster = {
	id: string,
	headcount: number,
	position: Vector3,
	velocity: Vector3,
	behavior: CrowdBehavior,
	panicLevel: number, -- 0..1
	targetShelter: Vector3,
	hasCoordinator: boolean,
}

local SHELTERS: { Vector3 } = {
	Vector3.new(-195, 0, -165),
	Vector3.new(195, 0, -165),
	Vector3.new(-195, 0, 165),
	Vector3.new(195, 0, 165),
}

function M.new(clusterCount: number?)
	local self: any = {
		clusters = {} :: { CrowdCluster },
		hazards = {} :: { { pos: Vector3, radius: number, ttl: number } },
		humanoidCount = 0, -- STRICT 0 Humanoids for Intel UHD & Mobile performance!
		totalPeople = 0,
		evacuatedPeople = 0,
	}

	local function spawnClusters(s: any, count: number)
		table.clear(s.clusters)
		table.clear(s.hazards)
		s.totalPeople = 0
		s.evacuatedPeople = 0
		for i = 1, count do
			local ang = (i / math.max(1, count)) * math.pi * 2
			local r = 55 + (i % 4) * 28
			local pos = Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r)
			-- Nearest shelter
			local bestShelter = SHELTERS[1]
			local bestD = 1e9
			for _, sh in ipairs(SHELTERS) do
				local d = (sh - pos).Magnitude
				if d < bestD then bestD = d; bestShelter = sh end
			end
			local people = 8 + (i % 5) * 3
			s.totalPeople += people
			table.insert(s.clusters, {
				id = string.format("CIV_GRP_%02d", i),
				headcount = people,
				position = pos,
				velocity = Vector3.zero,
				behavior = "Walking",
				panicLevel = 0,
				targetShelter = bestShelter,
				hasCoordinator = (i % 3 == 0),
			})
		end
	end

	function self.notifyShockOrCollapse(s: any, pos: Vector3, soundRadius: number, hazardRadius: number?)
		local hr = hazardRadius or (soundRadius * 0.45)
		table.insert(s.hazards, { pos = pos, radius = hr, ttl = 18.0 })
		if #s.hazards > 20 then
			table.remove(s.hazards, 1)
		end
		for _, c in ipairs(s.clusters) do
			if c.behavior ~= "EvacuatedSafe" then
				local d = (Vector3.new(c.position.X - pos.X, 0, c.position.Z - pos.Z)).Magnitude
				if d <= soundRadius then
					c.panicLevel = math.clamp(c.panicLevel + (1 - d / soundRadius) * 0.85, 0.25, 1.0)
					c.behavior = if d <= hr * 1.4 then "Fleeing" else "Alerted"
				end
			end
		end
	end

	function self.step(s: any, dt: number)
		local stepDt = math.clamp(dt, 0, 0.25)
		for i = #s.hazards, 1, -1 do
			s.hazards[i].ttl -= stepDt
			if s.hazards[i].ttl <= 0 then
				table.remove(s.hazards, i)
			end
		end

		for _, c in ipairs(s.clusters) do
			if c.behavior == "EvacuatedSafe" then
				continue
			end
			-- Compute combined shelter pull + hazard repulsion
			local toShelter = Vector3.new(c.targetShelter.X - c.position.X, 0, c.targetShelter.Z - c.position.Z)
			if toShelter.Magnitude <= 14 then
				c.behavior = "EvacuatedSafe"
				c.velocity = Vector3.zero
				c.panicLevel = 0
				s.evacuatedPeople += c.headcount
				continue
			end

			local repulse = Vector3.zero
			for _, h in ipairs(s.hazards) do
				local away = Vector3.new(c.position.X - h.pos.X, 0, c.position.Z - h.pos.Z)
				local d = away.Magnitude
				if d < h.radius * 1.8 and d > 0.01 then
					repulse += away.Unit * (1 - d / (h.radius * 1.8)) * 2.2
					c.behavior = "Fleeing"
				end
			end

			local desiredDir = toShelter.Unit + repulse
			if desiredDir.Magnitude < 0.01 then
				desiredDir = toShelter.Unit
			else
				desiredDir = desiredDir.Unit
			end

			local speed = if c.behavior == "Fleeing" then 11.5
				elseif c.behavior == "Marshaling" then 8.5
				elseif c.behavior == "Alerted" then 7.2
				else 3.6
			if c.hasCoordinator and c.behavior == "Fleeing" and repulse.Magnitude < 0.2 then
				c.behavior = "Marshaling"
			end

			c.velocity = desiredDir * speed
			c.position += c.velocity * stepDt
		end
	end

	function self.getMetrics(s: any)
		local fleeing, marshaling, safeClusters = 0, 0, 0
		for _, c in ipairs(s.clusters) do
			if c.behavior == "Fleeing" then fleeing += 1
			elseif c.behavior == "Marshaling" then marshaling += 1
			elseif c.behavior == "EvacuatedSafe" then safeClusters += 1 end
		end
		return {
			clusterCount = #s.clusters,
			humanoidCount = s.humanoidCount,
			totalPeople = s.totalPeople,
			evacuatedPeople = s.evacuatedPeople,
			fleeingClusters = fleeing,
			marshalingClusters = marshaling,
			safeClusters = safeClusters,
		}
	end

	function self.reset(s: any)
		spawnClusters(s, clusterCount or 16)
	end

	function self.destroy(s: any)
		table.clear(s.clusters)
		table.clear(s.hazards)
	end

	spawnClusters(self, clusterCount or 16)
	return self
end

return M
