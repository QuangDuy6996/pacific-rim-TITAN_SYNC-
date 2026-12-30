--!strict
-- CivilianDirector060.luau
-- TITAN SYNC Alpha 0.6.0 — G12 & G13: Living Civilian Evacuation, Shelter Routing & Emergency Response
-- Strict evacuation focus (non-graphic, zero injury/gore depiction).
-- Architecture: CivilianDirector, EvacuationGraph, DangerField, ShelterRegistry, CrowdSimulation, EmergencyRouting.
-- Supports headless simulation (Lune / Luau CLI) and Roblox Workspace pooled visualization.

export type QualityTier = "Lite" | "Balanced" | "Cinema"
export type CivilianState = "PRE_BATTLE_ROUTINE" | "ALERTED" | "FLEEING" | "REROUTING" | "SHELTERED"
export type RoleKind = "Commuter" | "Shopper" | "DockWorker" | "Tourist" | "HarborStaff" | "FirstResponder"

export type Vec3 = {
	X: number,
	Y: number,
	Z: number,
}

export type GraphNode = {
	id: string,
	pos: Vec3,
	isShelter: boolean,
	shelterCapacity: number,
	shelterOccupancy: number,
	blocked: boolean,
	blockedReason: string?,
	neighbors: { string },
}

export type DangerSource = {
	id: string,
	pos: Vec3,
	radius: number,
	intensity: number,
	ttl: number,
}

export type BlockedZone = {
	id: string,
	pos: Vec3,
	radius: number,
	reason: string,
}

export type CivilianAgent = {
	id: string,
	role: RoleKind,
	state: CivilianState,
	pos: Vec3,
	vel: Vec3,
	homeNodeId: string,
	currentNodeId: string,
	targetNodeId: string?,
	targetShelterId: string?,
	path: { string },
	pathCursor: number,
	speed: number,
	reactionDelay: number,
	alertTimer: number,
	rerouteCount: number,
	walkedThroughRubble: boolean,
	visualPart: any?,
}

export type RescueUnit = {
	id: string,
	kind: "Ambulance" | "FireTruck" | "PoliceEscort" | "CoastGuardBoat",
	pos: Vec3,
	targetPos: Vec3,
	speed: number,
	arrived: boolean,
	status: "STANDBY" | "DISPATCHED" | "ARRIVED",
}

export type CivilianEvent = {
	kind: "CivilianEvacuated" | "ShelterReached" | "EvacuationRouteBlocked" | "RescueVehicleArrived",
	time: number,
	entityId: string,
	location: Vec3,
	detail: string,
}

local QUALITY_BUDGETS: { [QualityTier]: { maxCivilians: number, maxRescueUnits: number, updateHz: number } } = {
	Lite = { maxCivilians = 32, maxRescueUnits = 4, updateHz = 10 },
	Balanced = { maxCivilians = 90, maxRescueUnits = 8, updateHz = 20 },
	Cinema = { maxCivilians = 180, maxRescueUnits = 14, updateHz = 30 },
}

local ROLE_LIST: { RoleKind } = {
	"Commuter",
	"Shopper",
	"DockWorker",
	"Tourist",
	"HarborStaff",
	"FirstResponder",
}

local function makeVec3(x: number, y: number, z: number): Vec3
	return { X = x, Y = y, Z = z }
end

local function distXZ(a: Vec3, b: Vec3): number
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function deterministicRand(seed: number): number
	local x = math.sin(seed * 12.9898 + 78.233) * 43758.5453
	return x - math.floor(x)
end

local CivilianDirector060 = {}
CivilianDirector060.__index = CivilianDirector060

export type Director = typeof(setmetatable({} :: {
	quality: QualityTier,
	mapName: string,
	simTime: number,
	alertLevel: number, -- 0 = calm, 1 = caution, 2 = full evacuation
	nodes: { [string]: GraphNode },
	nodeOrder: { string },
	shelters: { string },
	dangerField: { DangerSource },
	blockedZones: { BlockedZone },
	civilians: { CivilianAgent },
	rescueUnits: { RescueUnit },
	events: { CivilianEvent },
	eventListeners: { (CivilianEvent) -> () },
	stats: {
		totalSpawned: number,
		evacuatedCount: number,
		shelteredCount: number,
		rerouteEvents: number,
		rubblePenetrations: number,
		rescueArrivals: number,
		lastStepMs: number,
	},
	visualRoot: any?,
	pooledVisuals: { any },
}, CivilianDirector060))

function CivilianDirector060.new(mapName: string?, quality: QualityTier?, visualRoot: any?): Director
	local tier: QualityTier = quality or "Balanced"
	local self = setmetatable({
		quality = tier,
		mapName = mapName or "Shanghai",
		simTime = 0,
		alertLevel = 0,
		nodes = {},
		nodeOrder = {},
		shelters = {},
		dangerField = {},
		blockedZones = {},
		civilians = {},
		rescueUnits = {},
		events = {},
		eventListeners = {},
		stats = {
			totalSpawned = 0,
			evacuatedCount = 0,
			shelteredCount = 0,
			rerouteEvents = 0,
			rubblePenetrations = 0,
			rescueArrivals = 0,
			lastStepMs = 0,
		},
		visualRoot = visualRoot,
		pooledVisuals = {},
	}, CivilianDirector060)
	return self
end

function CivilianDirector060.onEvent(self: Director, callback: (CivilianEvent) -> ())
	table.insert(self.eventListeners, callback)
end

function CivilianDirector060._emit(self: Director, kind: any, entityId: string, pos: Vec3, detail: string)
	local ev: CivilianEvent = {
		kind = kind,
		time = self.simTime,
		entityId = entityId,
		location = makeVec3(pos.X, pos.Y, pos.Z),
		detail = detail,
	}
	table.insert(self.events, ev)
	if #self.events > 256 then
		table.remove(self.events, 1)
	end
	for _, fn in ipairs(self.eventListeners) do
		fn(ev)
	end
end

-- === EvacuationGraph & ShelterRegistry ===
function CivilianDirector060.addNode(
	self: Director,
	id: string,
	x: number,
	y: number,
	z: number,
	isShelter: boolean?,
	shelterCapacity: number?
): GraphNode
	local node: GraphNode = {
		id = id,
		pos = makeVec3(x, y, z),
		isShelter = isShelter == true,
		shelterCapacity = shelterCapacity or (if isShelter then 120 else 0),
		shelterOccupancy = 0,
		blocked = false,
		blockedReason = nil,
		neighbors = {},
	}
	self.nodes[id] = node
	table.insert(self.nodeOrder, id)
	if node.isShelter then
		table.insert(self.shelters, id)
	end
	return node
end

function CivilianDirector060.connectNodes(self: Director, idA: string, idB: string)
	local a = self.nodes[idA]
	local b = self.nodes[idB]
	if not a or not b then
		return
	end
	if not table.find(a.neighbors, idB) then
		table.insert(a.neighbors, idB)
	end
	if not table.find(b.neighbors, idA) then
		table.insert(b.neighbors, idA)
	end
end

function CivilianDirector060.buildDefaultCityGrid(self: Director, rows: number?, cols: number?, spacing: number?)
	local rCount = rows or 4
	local cCount = cols or 5
	local step = spacing or 42
	for r = 1, rCount do
		for c = 1, cCount do
			local id = string.format("N_%d_%d", r, c)
			local x = (c - (cCount + 1) * 0.5) * step
			local z = (r - (rCount + 1) * 0.5) * step
			local isPerimeterShelter = (r == 1 or r == rCount) and (c == 1 or c == cCount)
			self:addNode(id, x, 0, z, isPerimeterShelter, if isPerimeterShelter then 150 else 0)
		end
	end
	for r = 1, rCount do
		for c = 1, cCount do
			local id = string.format("N_%d_%d", r, c)
			if c < cCount then
				self:connectNodes(id, string.format("N_%d_%d", r, c + 1))
			end
			if r < rCount then
				self:connectNodes(id, string.format("N_%d_%d", r + 1, c))
			end
		end
	end
end

-- === DangerField & Blocked Zones (Rubble / Collapse / Fire) ===
function CivilianDirector060.addDangerZone(self: Director, id: string, pos: Vec3, radius: number, intensity: number, ttl: number?)
	for _, d in ipairs(self.dangerField) do
		if d.id == id then
			d.pos = makeVec3(pos.X, pos.Y, pos.Z)
			d.radius = math.max(d.radius, radius)
			d.intensity = math.max(d.intensity, intensity)
			d.ttl = math.max(d.ttl, ttl or 20)
			return
		end
	end
	table.insert(self.dangerField, {
		id = id,
		pos = makeVec3(pos.X, pos.Y, pos.Z),
		radius = radius,
		intensity = intensity,
		ttl = ttl or 20,
	})
	if intensity >= 0.4 then
		self:triggerAlert(2, pos, radius * 1.8)
	elseif self.alertLevel < 1 then
		self:triggerAlert(1, pos, radius * 1.4)
	end
end

function CivilianDirector060.sampleDanger(self: Director, pos: Vec3): number
	local total = 0
	for _, d in ipairs(self.dangerField) do
		local dist = distXZ(pos, d.pos)
		if dist < d.radius then
			local falloff = 1 - (dist / math.max(d.radius, 0.01))
			total += d.intensity * falloff
		end
	end
	return total
end

function CivilianDirector060.isInsideBlockedZone(self: Director, pos: Vec3): boolean
	for _, bz in ipairs(self.blockedZones) do
		if distXZ(pos, bz.pos) < bz.radius then
			return true
		end
	end
	return false
end

function CivilianDirector060.registerBlockedZone(self: Director, id: string, pos: Vec3, radius: number, reason: string?)
	local bz: BlockedZone = {
		id = id,
		pos = makeVec3(pos.X, pos.Y, pos.Z),
		radius = math.max(4, radius),
		reason = reason or "Rubble",
	}
	table.insert(self.blockedZones, bz)

	local blockedNodeCount = 0
	for _, nodeId in ipairs(self.nodeOrder) do
		local node = self.nodes[nodeId]
		if not node.isShelter and distXZ(node.pos, bz.pos) <= bz.radius + 3.0 then
			if not node.blocked then
				node.blocked = true
				node.blockedReason = bz.reason
				blockedNodeCount += 1
			end
		end
	end

	-- Push any civilian currently right inside the newly created zone safely to its perimeter (evacuation push-out)
	for _, civ in ipairs(self.civilians) do
		if civ.state ~= "SHELTERED" then
			local d = distXZ(civ.pos, bz.pos)
			if d < bz.radius + 1.5 then
				local dx = civ.pos.X - bz.pos.X
				local dz = civ.pos.Z - bz.pos.Z
				local len = math.sqrt(dx * dx + dz * dz)
				if len < 0.001 then
					dx = 1
					dz = 0
					len = 1
				end
				civ.pos.X = bz.pos.X + (dx / len) * (bz.radius + 2.5)
				civ.pos.Z = bz.pos.Z + (dz / len) * (bz.radius + 2.5)
				civ.path = {}
				civ.state = "REROUTING"
				civ.rerouteCount += 1
				self.stats.rerouteEvents += 1
			end
		end
	end

	if blockedNodeCount > 0 then
		self:_emit("EvacuationRouteBlocked", id, pos, string.format("%s blocked %d nodes", bz.reason, blockedNodeCount))
	end
	-- Force immediate reroute for anyone whose remaining path crosses the blocked zone
	for _, civ in ipairs(self.civilians) do
		if civ.state == "FLEEING" or civ.state == "REROUTING" then
			local needsReroute = false
			for i = civ.pathCursor, #civ.path do
				local n = self.nodes[civ.path[i]]
				if n and (n.blocked or distXZ(n.pos, bz.pos) < bz.radius) then
					needsReroute = true
					break
				end
			end
			if needsReroute then
				self:_assignShelterRoute(civ)
			end
		end
	end
end

-- === Safe Pathfinding (Dijkstra avoiding blocked nodes + weighting DangerField) ===
function CivilianDirector060._segmentHitsBlocked(self: Director, a: Vec3, b: Vec3): boolean
	local dx = b.X - a.X
	local dz = b.Z - a.Z
	local segLenSq = dx * dx + dz * dz
	if segLenSq < 0.0001 then
		return self:isInsideBlockedZone(a)
	end
	for _, bz in ipairs(self.blockedZones) do
		local t = ((bz.pos.X - a.X) * dx + (bz.pos.Z - a.Z) * dz) / segLenSq
		t = math.clamp(t, 0, 1)
		local cx = a.X + dx * t
		local cz = a.Z + dz * t
		local ddx = bz.pos.X - cx
		local ddz = bz.pos.Z - cz
		if (ddx * ddx + ddz * ddz) < (bz.radius * bz.radius) then
			return true
		end
	end
	return false
end

function CivilianDirector060.findNearestUnblockedNode(self: Director, pos: Vec3): string?
	local bestId: string? = nil
	local bestDist = math.huge
	for _, id in ipairs(self.nodeOrder) do
		local n = self.nodes[id]
		if not n.blocked then
			local d = distXZ(pos, n.pos)
			if d < bestDist then
				bestDist = d
				bestId = id
			end
		end
	end
	return bestId
end

function CivilianDirector060.findSafestShelterPath(self: Director, startPos: Vec3): (string?, { string })
	local startId = self:findNearestUnblockedNode(startPos)
	if not startId then
		return nil, {}
	end

	local distMap: { [string]: number } = {}
	local prevMap: { [string]: string } = {}
	local visited: { [string]: boolean } = {}
	for _, id in ipairs(self.nodeOrder) do
		distMap[id] = math.huge
	end
	distMap[startId] = 0

	for _ = 1, #self.nodeOrder do
		local u: string? = nil
		local uDist = math.huge
		for _, id in ipairs(self.nodeOrder) do
			if not visited[id] and distMap[id] < uDist then
				uDist = distMap[id]
				u = id
			end
		end
		if not u or uDist == math.huge then
			break
		end
		visited[u] = true
		local uNode = self.nodes[u]
		for _, v in ipairs(uNode.neighbors) do
			local vNode = self.nodes[v]
			if vNode and not vNode.blocked and not visited[v] then
				if not self:_segmentHitsBlocked(uNode.pos, vNode.pos) then
					local edgeLen = distXZ(uNode.pos, vNode.pos)
					local dangerPenalty = self:sampleDanger(vNode.pos) * 55.0
					local alt = uDist + edgeLen + dangerPenalty
					if alt < distMap[v] then
						distMap[v] = alt
						prevMap[v] = u
					end
				end
			end
		end
	end

	-- Pick best shelter with remaining capacity
	local bestShelter: string? = nil
	local bestScore = math.huge
	for _, sid in ipairs(self.shelters) do
		local sNode = self.nodes[sid]
		if sNode and distMap[sid] < math.huge then
			local loadPenalty = (sNode.shelterOccupancy / math.max(sNode.shelterCapacity, 1)) * 25.0
			local score = distMap[sid] + loadPenalty
			if score < bestScore then
				bestScore = score
				bestShelter = sid
			end
		end
	end
	if not bestShelter then
		return nil, {}
	end

	local rev: { string } = {}
	local cur: string? = bestShelter
	while cur do
		table.insert(rev, cur)
		cur = prevMap[cur]
	end
	local path: { string } = {}
	for i = #rev, 1, -1 do
		table.insert(path, rev[i])
	end
	return bestShelter, path
end

function CivilianDirector060._assignShelterRoute(self: Director, civ: CivilianAgent)
	local shelterId, path = self:findSafestShelterPath(civ.pos)
	if shelterId and #path > 0 then
		civ.targetShelterId = shelterId
		civ.path = path
		civ.pathCursor = 1
		civ.state = "FLEEING"
	else
		-- Direct flee away from nearest danger source while avoiding blocked zones
		civ.targetShelterId = nil
		civ.path = {}
		civ.state = "REROUTING"
	end
end

-- === CrowdSimulation & Spawning ===
function CivilianDirector060.spawnPopulation(self: Director, countOverride: number?): number
	local budget = QUALITY_BUDGETS[self.quality]
	local targetCount = math.min(countOverride or budget.maxCivilians, budget.maxCivilians)
	local usableNodes: { string } = {}
	for _, id in ipairs(self.nodeOrder) do
		local n = self.nodes[id]
		if not n.blocked and not n.isShelter then
			table.insert(usableNodes, id)
		end
	end
	if #usableNodes == 0 then
		usableNodes = self.nodeOrder
	end
	if #usableNodes == 0 then
		return 0
	end

	local spawned = 0
	for i = 1, targetCount do
		local idx = ((i - 1) % #usableNodes) + 1
		local nodeId = usableNodes[idx]
		local node = self.nodes[nodeId]
		local r1 = deterministicRand(i * 3.17)
		local r2 = deterministicRand(i * 7.31)
		local r3 = deterministicRand(i * 11.43)
		local ox = (r1 - 0.5) * 14
		local oz = (r2 - 0.5) * 14
		local pos = makeVec3(node.pos.X + ox, node.pos.Y, node.pos.Z + oz)
		if not self:isInsideBlockedZone(pos) then
			local role = ROLE_LIST[((i - 1) % #ROLE_LIST) + 1]
			local civ: CivilianAgent = {
				id = string.format("CIV_%03d", i),
				role = role,
				state = "PRE_BATTLE_ROUTINE",
				pos = pos,
				vel = makeVec3(0, 0, 0),
				homeNodeId = nodeId,
				currentNodeId = nodeId,
				targetNodeId = node.neighbors[1],
				targetShelterId = nil,
				path = {},
				pathCursor = 1,
				speed = 3.2 + r3 * 2.4, -- heterogeneous speed 3.2..5.6 studs/s
				reactionDelay = 0.15 + r1 * 1.1, -- staggered natural reaction
				alertTimer = 0,
				rerouteCount = 0,
				walkedThroughRubble = false,
				visualPart = nil,
			}
			table.insert(self.civilians, civ)
			spawned += 1
		end
	end
	self.stats.totalSpawned = #self.civilians
	return spawned
end

function CivilianDirector060.triggerAlert(self: Director, level: number, epicenter: Vec3?, alertRadius: number?)
	self.alertLevel = math.max(self.alertLevel, level)
	local rad = alertRadius or 240
	for _, civ in ipairs(self.civilians) do
		if civ.state == "PRE_BATTLE_ROUTINE" then
			local inRange = true
			if epicenter then
				inRange = distXZ(civ.pos, epicenter) <= rad
			end
			if inRange or level >= 2 then
				civ.state = "ALERTED"
				civ.alertTimer = civ.reactionDelay
			end
		end
	end
end

-- === EmergencyRouting (Ambulance / FireTruck / PoliceEscort / CoastGuardBoat) ===
function CivilianDirector060.dispatchRescueUnit(
	self: Director,
	kind: "Ambulance" | "FireTruck" | "PoliceEscort" | "CoastGuardBoat",
	startPos: Vec3,
	targetPos: Vec3
): RescueUnit?
	local budget = QUALITY_BUDGETS[self.quality]
	if #self.rescueUnits >= budget.maxRescueUnits then
		return nil
	end
	local unit: RescueUnit = {
		id = string.format("RESCUE_%02d", #self.rescueUnits + 1),
		kind = kind,
		pos = makeVec3(startPos.X, startPos.Y, startPos.Z),
		targetPos = makeVec3(targetPos.X, targetPos.Y, targetPos.Z),
		speed = if kind == "PoliceEscort" then 26 else 20,
		arrived = false,
		status = "DISPATCHED",
	}
	table.insert(self.rescueUnits, unit)
	return unit
end

function CivilianDirector060.step(self: Director, dt: number)
	local t0 = os.clock()
	self.simTime += dt

	-- Decay danger sources
	for i = #self.dangerField, 1, -1 do
		local d = self.dangerField[i]
		d.ttl -= dt
		if d.ttl <= 0 then
			table.remove(self.dangerField, i)
		end
	end

	-- Step civilians
	for _, civ in ipairs(self.civilians) do
		if civ.state == "PRE_BATTLE_ROUTINE" then
			local targetId = civ.targetNodeId
			local targetNode = if targetId then self.nodes[targetId] else nil
			if targetNode and not targetNode.blocked then
				local dx = targetNode.pos.X - civ.pos.X
				local dz = targetNode.pos.Z - civ.pos.Z
				local dist = math.sqrt(dx * dx + dz * dz)
				local stepDist = (civ.speed * 0.45) * dt
				if dist <= stepDist + 0.5 then
					civ.currentNodeId = targetNode.id
					if #targetNode.neighbors > 0 then
						local nextIdx = ((math.floor(self.simTime * 10 + #civ.id)) % #targetNode.neighbors) + 1
						civ.targetNodeId = targetNode.neighbors[nextIdx]
					end
				elseif dist > 0.01 then
					local nx = civ.pos.X + (dx / dist) * stepDist
					local nz = civ.pos.Z + (dz / dist) * stepDist
					local candidate = makeVec3(nx, civ.pos.Y, nz)
					if not self:isInsideBlockedZone(candidate) then
						civ.pos = candidate
					else
						civ.state = "REROUTING"
						civ.rerouteCount += 1
						self.stats.rerouteEvents += 1
					end
				end
			end
		elseif civ.state == "ALERTED" then
			civ.alertTimer -= dt
			if civ.alertTimer <= 0 then
				self:_assignShelterRoute(civ)
				self.stats.evacuatedCount += 1
				self:_emit("CivilianEvacuated", civ.id, civ.pos, civ.role .. " heading to shelter")
			end
		elseif civ.state == "FLEEING" or civ.state == "REROUTING" then
			if #civ.path == 0 then
				self:_assignShelterRoute(civ)
			end
			local wpId = civ.path[civ.pathCursor]
			local wp = if wpId then self.nodes[wpId] else nil
			if not wp or wp.blocked then
				civ.rerouteCount += 1
				self.stats.rerouteEvents += 1
				self:_assignShelterRoute(civ)
			else
				local dx = wp.pos.X - civ.pos.X
				local dz = wp.pos.Z - civ.pos.Z
				local dist = math.sqrt(dx * dx + dz * dz)
				local runSpeed = civ.speed * 1.45
				local move = runSpeed * dt
				if dist <= move + 1.0 then
					civ.pos = makeVec3(wp.pos.X, wp.pos.Y, wp.pos.Z)
					civ.currentNodeId = wp.id
					civ.pathCursor += 1
					if civ.pathCursor > #civ.path then
						if wp.isShelter then
							civ.state = "SHELTERED"
							wp.shelterOccupancy += 1
							self.stats.shelteredCount += 1
							self:_emit("ShelterReached", civ.id, wp.pos, "Reached " .. wp.id)
						else
							self:_assignShelterRoute(civ)
						end
					end
				elseif dist > 0.01 then
					local nx = civ.pos.X + (dx / dist) * move
					local nz = civ.pos.Z + (dz / dist) * move
					local candidate = makeVec3(nx, civ.pos.Y, nz)
					if self:isInsideBlockedZone(candidate) then
						-- Never step into rubble: deflect tangentially & reroute
						civ.rerouteCount += 1
						self.stats.rerouteEvents += 1
						self:_assignShelterRoute(civ)
					else
						civ.pos = candidate
						civ.vel = makeVec3((dx / dist) * runSpeed, 0, (dz / dist) * runSpeed)
					end
				end
			end
			-- Strict safety invariant check: ensure zero penetration into any blocked rubble zone
			if self:isInsideBlockedZone(civ.pos) then
				civ.walkedThroughRubble = true
				self.stats.rubblePenetrations += 1
			end
		end
	end

	-- Step emergency rescue units
	for _, unit in ipairs(self.rescueUnits) do
		if unit.status == "DISPATCHED" then
			local dx = unit.targetPos.X - unit.pos.X
			local dz = unit.targetPos.Z - unit.pos.Z
			local dist = math.sqrt(dx * dx + dz * dz)
			local stepDist = unit.speed * dt
			if dist <= stepDist + 2.0 then
				unit.pos = makeVec3(unit.targetPos.X, unit.targetPos.Y, unit.targetPos.Z)
				unit.arrived = true
				unit.status = "ARRIVED"
				self.stats.rescueArrivals += 1
				self:_emit("RescueVehicleArrived", unit.id, unit.pos, unit.kind .. " on scene")
			elseif dist > 0.01 then
				local cand = makeVec3(unit.pos.X + (dx / dist) * stepDist, unit.pos.Y, unit.pos.Z + (dz / dist) * stepDist)
				if self:isInsideBlockedZone(cand) then
					-- Stop safely at perimeter of rubble staging area
					unit.arrived = true
					unit.status = "ARRIVED"
					self.stats.rescueArrivals += 1
					self:_emit("RescueVehicleArrived", unit.id, unit.pos, unit.kind .. " staged at perimeter")
				else
					unit.pos = cand
				end
			end
		end
	end

	self.stats.lastStepMs = (os.clock() - t0) * 1000
end

function CivilianDirector060.setQuality(self: Director, tier: QualityTier)
	self.quality = tier
	local maxCiv = QUALITY_BUDGETS[tier].maxCivilians
	while #self.civilians > maxCiv do
		table.remove(self.civilians)
	end
	self.stats.totalSpawned = #self.civilians
end

function CivilianDirector060.getActiveCount(self: Director): number
	local active = 0
	for _, c in ipairs(self.civilians) do
		if c.state ~= "SHELTERED" then
			active += 1
		end
	end
	return active
end

function CivilianDirector060.getSnapshot(self: Director): { [string]: any }
	return {
		mapName = self.mapName,
		quality = self.quality,
		alertLevel = self.alertLevel,
		simTime = self.simTime,
		totalCivilians = #self.civilians,
		activeCivilians = self:getActiveCount(),
		shelteredCount = self.stats.shelteredCount,
		evacuatedCount = self.stats.evacuatedCount,
		rerouteEvents = self.stats.rerouteEvents,
		rubblePenetrations = self.stats.rubblePenetrations,
		rescueArrivals = self.stats.rescueArrivals,
		blockedZoneCount = #self.blockedZones,
	}
end

function CivilianDirector060.reset(self: Director)
	self.simTime = 0
	self.alertLevel = 0
	table.clear(self.dangerField)
	table.clear(self.blockedZones)
	table.clear(self.events)
	table.clear(self.rescueUnits)
	for _, id in ipairs(self.nodeOrder) do
		local n = self.nodes[id]
		n.blocked = false
		n.blockedReason = nil
		n.shelterOccupancy = 0
	end
	table.clear(self.civilians)
	self.stats.totalSpawned = 0
	self.stats.evacuatedCount = 0
	self.stats.shelteredCount = 0
	self.stats.rerouteEvents = 0
	self.stats.rubblePenetrations = 0
	self.stats.rescueArrivals = 0
	self.stats.lastStepMs = 0
end

function CivilianDirector060.destroy(self: Director)
	self:reset()
	table.clear(self.eventListeners)
	table.clear(self.nodes)
	table.clear(self.nodeOrder)
	table.clear(self.shelters)
end

return CivilianDirector060
