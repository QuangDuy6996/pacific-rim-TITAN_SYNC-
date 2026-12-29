--!strict
-- TITAN SYNC — WORLD050 LIVING CITIES (M15 & M22)
-- TrafficController.luau: Full Living Traffic System built on TrafficGraph + VehiclePool!
-- Supports:
--   - 60..108 visible vehicles on Cinema, scaled cleanly to Balanced (56) and Lite (24)
--   - Safe following distance, red-light stopping, obstacle slowdown, rubble detouring (anti-gridlock)
--   - Emergency Evacuation mode (vehicles accelerate out of danger, rescue vehicles activate, boats leave channel)
--   - Step/Sweep/Collision crush response & 100% clean Stop/Cleanup when map unloads!
-- ZERO runtime Instance.new inside Update()!

local DestructionConfig = require(script.Parent.DestructionConfig)
local TrafficGraph = require(script.Parent.TrafficGraph)
local VehiclePool = require(script.Parent.VehiclePool)

local TrafficController = {}

export type TrafficMode = "Normal" | "Evacuating" | "Stopped"

export type TrafficHandle = {
	mode: TrafficMode,
	quality: DestructionConfig.QualityTier,
	graph: TrafficGraph.GraphHandle,
	pool: VehiclePool.PoolHandle,
	SetQuality: (self: TrafficHandle, quality: DestructionConfig.QualityTier) -> (),
	SetMode: (self: TrafficHandle, mode: TrafficMode) -> (),
	BlockRoadAt: (self: TrafficHandle, x: number, z: number, radius: number) -> (),
	HandleMechFootstep: (self: TrafficHandle, pos: Vector3, radius: number?) -> { crushed: number, ignited: number, shaken: number },
	HandleSweepImpact: (self: TrafficHandle, pos: Vector3, dir: Vector3, radius: number, strength: number) -> { crushed: number, ignited: number },
	Update: (self: TrafficHandle, dt: number, cameraPos: Vector3?, waterWaveAmp: number?) -> (),
	Reset: (self: TrafficHandle) -> (),
	StopAndClear: (self: TrafficHandle) -> (),
	Destroy: (self: TrafficHandle) -> (),
	GetStats: (self: TrafficHandle) -> {
		activeVehicles: number,
		detailedCount: number,
		intact: number,
		crumpled: number,
		fireWrecks: number,
		detoursTriggered: number,
		running: boolean,
	},
}

function TrafficController.new(parent: Instance, mapId: string, initialQuality: DestructionConfig.QualityTier?): TrafficHandle
	local tier: DestructionConfig.QualityTier = initialQuality or "Balanced"
	local graph = TrafficGraph.new(mapId)
	local pool = VehiclePool.new(parent, 108, mapId)
	local mode: TrafficMode = "Normal"
	local destroyed = false
	local clock = 0.0
	local detoursTriggered = 0
	local lastDetailedCount = 0

	local function assignInitialLanes()
		local budget = DestructionConfig.TIER_BUDGETS[tier].maxVehicles
		local landLanes: { TrafficGraph.LaneDef } = {}
		local seaLanes: { TrafficGraph.LaneDef } = {}
		for _, l in ipairs(graph.lanes) do
			if l.kind == "SeaChannel" then
				table.insert(seaLanes, l)
			else
				table.insert(landLanes, l)
			end
		end

		for i, slot in ipairs(pool.slots) do
			slot.active = i <= budget
			if not slot.active then
				VehiclePool.PoseSlot(slot)
				continue
			end
			if slot.kind == "RescueHeli" then
				slot.laneId = "AIR_ORBIT"
				slot.x = if i % 2 == 0 then 72 else -72
				slot.y = 54 + (i % 3) * 6
				slot.z = 0
				slot.speed = 24
				slot.maxSpeed = 28
			else
				local isBoat = slot.kind == "CargoShip" or slot.kind == "CruiseBoat" or slot.kind == "Speedboat" or slot.kind == "FishingBoat"
				local bucket = if isBoat and #seaLanes > 0 then seaLanes else (if #landLanes > 0 then landLanes else graph.lanes)
				local lane = bucket[((i - 1) % #bucket) + 1]
				slot.laneId = lane.id
				local span = lane.maxSpan - lane.minSpan
				slot.posAlong = lane.minSpan + ((i * 23.7) % span)
				slot.maxSpeed = lane.speedLimit * (0.85 + (i % 5) * 0.07)
				slot.speed = slot.maxSpeed
				slot.y = lane.y
				if lane.axis == "Z" then
					slot.x = lane.fixedCoord
					slot.z = slot.posAlong
					slot.yaw = if lane.dir > 0 then math.pi else 0
				else
					slot.x = slot.posAlong
					slot.z = lane.fixedCoord
					slot.yaw = if lane.dir > 0 then -math.pi * 0.5 else math.pi * 0.5
				end
			end
			VehiclePool.PoseSlot(slot)
		end
	end

	assignInitialLanes()

	local handle: TrafficHandle = {
		mode = mode,
		quality = tier,
		graph = graph,
		pool = pool,
		SetQuality = function(self, nextQuality)
			tier = nextQuality
			self.quality = nextQuality
			local budget = DestructionConfig.TIER_BUDGETS[tier].maxVehicles
			for i, slot in ipairs(pool.slots) do
				slot.active = (mode ~= "Stopped") and (i <= budget)
				if not slot.active then
					VehiclePool.PoseSlot(slot)
				end
			end
		end,
		SetMode = function(self, nextMode)
			mode = nextMode
			self.mode = nextMode
			if nextMode == "Stopped" then
				for _, slot in ipairs(pool.slots) do
					slot.active = false
					VehiclePool.PoseSlot(slot)
				end
			else
				self:SetQuality(tier)
			end
		end,
		BlockRoadAt = function(_, x, z, radius)
			graph:AddBlockZone(x, z, radius)
		end,
		HandleMechFootstep = function(_, pos, radius)
			local footR = radius or 5.8
			local crushed, ignited = 0, 0
			for _, s in ipairs(pool.slots) do
				if s.active and s.damage == "Intact" and s.kind ~= "RescueHeli" then
					local dx = s.x - pos.X
					local dz = s.z - pos.Z
					local d2 = dx * dx + dz * dz
					if d2 <= footR * footR then
						local mag = math.max(0.1, math.sqrt(d2))
						local fire = pool:ApplyCrush(s, 1.35, dx / mag, dz / mag)
						crushed += 1
						if fire then
							ignited += 1
						end
					end
				end
			end
			local shaken = pool:ApplyVibration(pos.X, pos.Z, footR * 4.2)
			return { crushed = crushed, ignited = ignited, shaken = shaken }
		end,
		HandleSweepImpact = function(_, pos, dir, radius, strength)
			local crushed, ignited = 0, 0
			local r2 = radius * radius
			local mag = math.max(0.01, math.sqrt(dir.X * dir.X + dir.Z * dir.Z))
			local nx, nz = dir.X / mag, dir.Z / mag
			for _, s in ipairs(pool.slots) do
				if s.active and s.damage == "Intact" and s.kind ~= "RescueHeli" then
					local dx = s.x - pos.X
					local dz = s.z - pos.Z
					if (dx * dx + dz * dz) <= r2 then
						local fire = pool:ApplyCrush(s, strength, nx, nz)
						crushed += 1
						if fire then
							ignited += 1
						end
					end
				end
			end
			return { crushed = crushed, ignited = ignited }
		end,
		Update = function(_, dt, cameraPos, waterWaveAmp)
			if destroyed or mode == "Stopped" then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			clock += step
			local emergency = mode == "Evacuating"
			graph:UpdateSignals(step, emergency)

			local budgetCfg = DestructionConfig.TIER_BUDGETS[tier]
			local detailDist2 = budgetCfg.detailedTrafficDist * budgetCfg.detailedTrafficDist
			local waveAmp = waterWaveAmp or 0.18
			local detailed = 0

			for _, slot in ipairs(pool.slots) do
				if not slot.active then
					continue
				end
				slot.bobPhase += step
				if slot.shakenTimer > 0 then
					slot.shakenTimer = math.max(0, slot.shakenTimer - step)
				end

				-- Wrecked vehicles slide briefly from impact momentum then settle cleanly!
				if slot.damage ~= "Intact" then
					if math.abs(slot.velX) + math.abs(slot.velZ) > 0.1 then
						slot.x += slot.velX * step
						slot.z += slot.velZ * step
						local drag = math.max(0, 1.0 - 4.2 * step)
						slot.velX *= drag
						slot.velZ *= drag
						VehiclePool.PoseSlot(slot)
					end
					continue
				end

				if slot.kind == "RescueHeli" then
					local ang = clock * (if emergency then 0.42 else 0.25) + slot.id * 2.1
					local rad = 88
					slot.x = math.cos(ang) * rad
					slot.z = math.sin(ang) * rad
					slot.yaw = -ang
					VehiclePool.PoseSlot(slot)
					detailed += 1
					continue
				end

				local lane = graph.laneById[slot.laneId]
				if not lane then
					continue
				end

				local isDetailed = true
				if cameraPos then
					local ddx = slot.x - cameraPos.X
					local ddz = slot.z - cameraPos.Z
					isDetailed = (ddx * ddx + ddz * ddz) <= detailDist2
				end
				if isDetailed then
					detailed += 1
				end

				-- Target speed: evacuate faster during Kaiju alarm; obey red lights & safe following distance when detailed!
				local targetSpd = slot.maxSpeed * (if emergency then 1.38 else 1.0)
				if isDetailed and not emergency and graph:IsRedLight(lane, slot.posAlong) then
					targetSpd = 0
				end

				-- Check rubble block ahead -> dynamically switch to detour lane (anti-gridlock!)
				local lookAhead = slot.posAlong + lane.dir * (slot.baseLen + 7.0)
				local aheadX = if lane.axis == "Z" then lane.fixedCoord else lookAhead
				local aheadZ = if lane.axis == "Z" then lookAhead else lane.fixedCoord
				if graph:IsBlockedAt(aheadX, aheadZ) then
					local alt = graph:GetDetourLane(lane)
					if alt then
						slot.laneId = alt.id
						lane = alt
						detoursTriggered += 1
					else
						targetSpd = 0
					end
				end

				-- Safe following distance on same lane (detailed nearby vehicles only for O(1) distant perf!)
				if isDetailed and targetSpd > 0 then
					for _, other in ipairs(pool.slots) do
						if other ~= slot and other.active and other.laneId == slot.laneId then
							local gap = (other.posAlong - slot.posAlong) * lane.dir
							local minGap = (slot.baseLen + other.baseLen) * 0.5 + 3.2
							if gap > 0 and gap < minGap then
								targetSpd = math.min(targetSpd, other.speed * 0.85)
								if gap < minGap * 0.65 then
									targetSpd = 0
								end
								break
							end
						end
					end
				end

				-- Smooth acceleration / braking
				local accel = if targetSpd < slot.speed then 24.0 else 12.0
				local diff = targetSpd - slot.speed
				slot.speed += math.clamp(diff, -accel * step, accel * step)
				slot.posAlong += lane.dir * slot.speed * step

				-- Seamless loop wrap along lane span
				if lane.dir > 0 and slot.posAlong > lane.maxSpan then
					slot.posAlong = lane.minSpan
				elseif lane.dir < 0 and slot.posAlong < lane.minSpan then
					slot.posAlong = lane.maxSpan
				end

				if lane.axis == "Z" then
					slot.x = lane.fixedCoord
					slot.z = slot.posAlong
					slot.yaw = if lane.dir > 0 then math.pi else 0
				else
					slot.x = slot.posAlong
					slot.z = lane.fixedCoord
					slot.yaw = if lane.dir > 0 then -math.pi * 0.5 else math.pi * 0.5
				end

				-- Boats bob naturally on ocean waves (especially Ha Long Bay!)
				if lane.kind == "SeaChannel" then
					slot.y = lane.y + math.sin(clock * 2.2 + slot.bobPhase) * waveAmp
				else
					slot.y = lane.y
				end
				VehiclePool.PoseSlot(slot)
			end
			lastDetailedCount = detailed
		end,
		Reset = function(self)
			clock = 0
			detoursTriggered = 0
			mode = "Normal"
			self.mode = mode
			graph:ClearBlockZones()
			pool:ResetAll()
			assignInitialLanes()
		end,
		StopAndClear = function(self)
			self:SetMode("Stopped")
			graph:ClearBlockZones()
		end,
		Destroy = function(self)
			if destroyed then
				return
			end
			destroyed = true
			mode = "Stopped"
			self.mode = mode
			pool:Destroy()
		end,
		GetStats = function(_)
			local dmg = pool:GetDamageStats()
			return {
				activeVehicles = dmg.intact + dmg.crumpled + dmg.fireWrecks,
				detailedCount = lastDetailedCount,
				intact = dmg.intact,
				crumpled = dmg.crumpled,
				fireWrecks = dmg.fireWrecks,
				detoursTriggered = detoursTriggered,
				running = mode ~= "Stopped" and not destroyed,
			}
		end,
	}

	return handle
end

return TrafficController
