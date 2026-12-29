--!strict
-- TITAN SYNC — WORLD050 INTEGRATED LIVING CITY & LARGE-SCALE DESTRUCTION SYSTEM (M15-M26)
-- WorldDestructionSystem.luau: Authoritative Orchestrator uniting:
--   - 5-State Pre-Fractured Building Destruction (STATE 0..4, 6 Hit Zones, Delayed Structural Collapse, ZERO ghost collisions!)
--   - Multiplayer Sync & Late-Join Compact Snapshot (ExportSnapshot / ApplySnapshot — NEVER sends debris CFrames over network!)
--   - 7 Robot/Kaiju Interaction Hooks (Footstep, VehicleCrush, ShoulderScrape, KnockbackIntoBuilding, PunchThrough, TailSweep, MechFall w/ debounce!)
--   - TrafficController + FireSmokeController + EnvironmentalFX + WaterDisplacement + Dynamic Quality Scaling (Lite/Balanced/Cinema)!
-- ZERO runtime Instance.new after new()! Clean 100% Reset for 30+ rematches!

local DestructionConfig = require(script.Parent.DestructionConfig)
local TrafficController = require(script.Parent.TrafficController)
local FireSmokeController = require(script.Parent.FireSmokeController)
local EnvironmentalFX = require(script.Parent.EnvironmentalFX)
local WaterDisplacement = require(script.Parent.WaterDisplacement)

local WorldDestructionSystem = {}

export type BuildingRecord = {
	id: string,
	material: DestructionConfig.MaterialKind,
	center: Vector3,
	size: Vector3,
	part: Part,
	rubblePart: Part,
	damage: number, -- 0..100
	state: DestructionConfig.DestructionState,
	leanDirX: number,
	leanDirZ: number,
	delayedCollapseAt: number?,
	lastHitFrame: number,
	zoneHits: { [string]: number },
}

export type BuildingSnapshotEntry = {
	id: string,
	state: DestructionConfig.DestructionState,
	damage: number,
	leanDirX: number,
	leanDirZ: number,
}

export type WorldSnapshot = {
	mapId: string,
	blackout: boolean,
	evacuating: boolean,
	buildings: { BuildingSnapshotEntry },
}

export type SystemHandle = {
	mapId: string,
	quality: DestructionConfig.QualityTier,
	traffic: TrafficController.TrafficHandle,
	fireSmoke: FireSmokeController.FireSmokeHandle,
	envFX: EnvironmentalFX.EnvFXHandle,
	water: WaterDisplacement.WaterHandle,
	buildings: { [string]: BuildingRecord },
	root: Folder,
	RegisterCityBlock: (self: SystemHandle, id: string, material: DestructionConfig.MaterialKind, center: Vector3, size: Vector3) -> BuildingRecord,
	SetQuality: (self: SystemHandle, quality: DestructionConfig.QualityTier) -> (),
	StepDynamicQuality: (self: SystemHandle, avgFrameMs: number) -> DestructionConfig.QualityTier,
	TriggerEvacuation: (self: SystemHandle, active: boolean) -> (),
	TriggerBlackout: (self: SystemHandle, active: boolean) -> (),
	-- 7 Official Robot & Kaiju World Interaction Hooks (see reports/WORLD_MECH_CONTRACT050.md!)
	OnMechFootstep: (self: SystemHandle, pos: Vector3, isWet: boolean, mass: number?) -> { crushed: number, waterHit: boolean, lampsShaken: number },
	OnShoulderScrape: (self: SystemHandle, pos: Vector3, vel: Vector3, mass: number?) -> { buildingsHit: number },
	OnKnockbackIntoBuilding: (self: SystemHandle, pos: Vector3, vel: Vector3, mass: number?) -> { buildingsHit: number, collapsed: number },
	OnPunchThrough: (self: SystemHandle, pos: Vector3, dir: Vector3, strength: number) -> { buildingsHit: number },
	OnKaijuTailSweep: (self: SystemHandle, points: { Vector3 }, dir: Vector3, radius: number, strength: number) -> { buildingsHit: number, vehiclesCrushed: number, propsKnocked: number },
	OnEntityFall: (self: SystemHandle, contactPoints: { Vector3 }, mass: number) -> { buildingsHit: number, waterHit: boolean },
	-- Multiplayer / Late-Join Compact State Replication (NO debris CFrame spam!)
	ExportSnapshot: (self: SystemHandle) -> WorldSnapshot,
	ApplySnapshot: (self: SystemHandle, snap: WorldSnapshot) -> number,
	Update: (self: SystemHandle, dt: number, cameraPos: Vector3?) -> (),
	Reset: (self: SystemHandle) -> (),
	Destroy: (self: SystemHandle) -> (),
	GetAudit: (self: SystemHandle) -> {
		buildingCount: number,
		intact: number,
		damaged: number,
		heavy: number,
		partialCollapse: number,
		collapsed: number,
		ghostColliders: number,
		trafficActive: number,
		trafficRunning: boolean,
		firesActive: number,
		smokeActive: number,
		blackout: boolean,
	},
}

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromHex

local function makeBldgPart(parent: Instance, name: string, sz: Vector3, cf: CFrame, col: Color3, mat: Enum.Material, collide: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat
	p.Color = col
	p.Size = sz
	p.CFrame = cf
	p.Parent = parent
	return p
end

function WorldDestructionSystem.new(parent: Instance, mapId: string, waterY: number?, initialQuality: DestructionConfig.QualityTier?): SystemHandle
	local folder = Instance.new("Folder")
	folder.Name = "World050_LivingDestruction_" .. mapId
	folder.Parent = parent

	local tier: DestructionConfig.QualityTier = initialQuality or "Balanced"
	local wY = waterY or (if mapId == "HaLong" then 0.0 elseif mapId == "NewYork" then -2.8 else -2.2)

	local bldgFolder = Instance.new("Folder")
	bldgFolder.Name = "DestructibleBuildings"
	bldgFolder.Parent = folder

	local traffic = TrafficController.new(folder, mapId, tier)
	local fireSmoke = FireSmokeController.new(folder, tier)
	local envFX = EnvironmentalFX.new(folder, tier)
	local water = WaterDisplacement.new(folder, wY, tier)

	local buildings: { [string]: BuildingRecord } = {}
	local bldgList: { BuildingRecord } = {}
	local simClock = 0.0
	local frameId = 0
	local destroyed = false

	local function applyVisualAndCollision(b: BuildingRecord)
		local spec = DestructionConfig.STATES[b.state]
		local prof = DestructionConfig.MATERIALS[b.material]
		local baseY = b.center.Y - b.size.Y * 0.5

		if b.state == 4 then
			-- STATE 4 COLLAPSED: CRITICAL — disable old skyscraper collider completely so NO ghost walls trap mechs!
			b.part.Transparency = 1
			b.part.CanCollide = false
			b.part.CanQuery = false
			b.rubblePart.Transparency = 0
			b.rubblePart.CanCollide = false -- Low visual rubble pass-through so giant mechs never snag!
			b.rubblePart.Size = V(b.size.X * 1.18, math.max(3.0, b.size.Y * 0.14), b.size.Z * 1.18)
			b.rubblePart.CFrame = F(b.center.X + b.leanDirX * 2.5, baseY + b.rubblePart.Size.Y * 0.5, b.center.Z + b.leanDirZ * 2.5)
			traffic:BlockRoadAt(b.center.X + b.leanDirX * 6.0, b.center.Z + b.leanDirZ * 6.0, math.max(b.size.X, b.size.Z) * 0.6)
		else
			local hEff = b.size.Y * spec.heightScale
			local tiltRad = math.rad(spec.tiltDeg)
			b.part.Transparency = 0
			b.part.CanCollide = spec.collisionActive
			b.part.CanQuery = spec.collisionActive
			b.part.Size = V(b.size.X, hEff, b.size.Z)
			b.part.CFrame = F(b.center.X, baseY + hEff * 0.5, b.center.Z) * A(b.leanDirZ * tiltRad, 0, -b.leanDirX * tiltRad)
			b.part.Color = if b.state == 0 then rgb("3a4d63") elseif b.state == 1 then rgb("4b5764") else rgb(prof.debrisColorHex)
			if b.state >= 2 then
				b.rubblePart.Transparency = 0
				b.rubblePart.Size = V(b.size.X * 1.08, 2.2 + b.state * 0.8, b.size.Z * 1.08)
				b.rubblePart.CFrame = F(b.center.X, baseY + b.rubblePart.Size.Y * 0.5, b.center.Z)
			else
				b.rubblePart.Transparency = 1
			end
		end
	end

	local function damageBuilding(b: BuildingRecord, hitPos: Vector3, dir: Vector3, relSpeed: number, mass: number): boolean
		-- Per-frame debounce: prevent the same fall/sweep from multi-firing 60x in 1 frame!
		if b.lastHitFrame == frameId or b.state == 4 then
			return false
		end
		b.lastHitFrame = frameId

		local zone = DestructionConfig.InferZone(hitPos, b.center, b.size)
		b.zoneHits[zone] = (b.zoneHits[zone] or 0) + 1
		local delta = DestructionConfig.ComputeDamage(relSpeed, mass, zone, b.material)
		if delta <= 0.5 then
			return false
		end

		local mag = math.max(0.01, math.sqrt(dir.X * dir.X + dir.Z * dir.Z))
		b.leanDirX = dir.X / mag
		b.leanDirZ = dir.Z / mag

		local prevState = b.state
		b.damage = math.min(100, b.damage + delta)
		b.state = DestructionConfig.DamageToState(b.damage)

		-- Delayed structural collapse if severely weakened at Base/Corner (State 3 -> collapses 1.2s later!)
		if b.state == 3 and (zone == "Base" or zone == "Corner") and b.delayedCollapseAt == nil then
			b.delayedCollapseAt = simClock + 1.2
		end

		if b.state > prevState then
			applyVisualAndCollision(b)
			local prof = DestructionConfig.MATERIALS[b.material]
			local stSpec = DestructionConfig.STATES[b.state]
			fireSmoke:SpawnSmokeBurst(hitPos, prof.dustColorHex, if b.state >= 3 then 4 else 2, 4.5 + b.state * 1.8)
			if prof.fireAllowed and stSpec.fireChance >= 0.35 then
				fireSmoke:SpawnFire(hitPos + V(0, 1.5, 0), 3.2 + b.state * 0.8, 12.0)
			end
			if prof.waterSplashOnFall and b.state >= 2 then
				water:TriggerSeaDropOrFall(V(b.center.X, wY, b.center.Z), 0.9)
			end
		end
		return true
	end

	local function queryAndDamage(pos: Vector3, dir: Vector3, radius: number, relSpeed: number, mass: number): (number, number)
		local hitCount, collapsedCount = 0, 0
		for _, b in ipairs(bldgList) do
			if b.state < 4 then
				local halfR = math.max(b.size.X, b.size.Z) * 0.5 + radius
				local dx = b.center.X - pos.X
				local dz = b.center.Z - pos.Z
				if (dx * dx + dz * dz) <= halfR * halfR then
					local was = b.state
					if damageBuilding(b, pos, dir, relSpeed, mass) then
						hitCount += 1
						if b.state == 4 and was < 4 then
							collapsedCount += 1
						end
					end
				end
			end
		end
		return hitCount, collapsedCount
	end

	local handle: SystemHandle = {
		mapId = mapId,
		quality = tier,
		traffic = traffic,
		fireSmoke = fireSmoke,
		envFX = envFX,
		water = water,
		buildings = buildings,
		root = folder,
		RegisterCityBlock = function(_, id, material, center, size)
			local prof = DestructionConfig.MATERIALS[material]
			local matEnum = if material == "BrickMasonry" then Enum.Material.Brick elseif material == "LimestoneKarst" then Enum.Material.Slate else Enum.Material.Metal
			local p = makeBldgPart(bldgFolder, "Bldg_" .. id, size, F(center), rgb("3a4d63"), matEnum, true)
			local r = makeBldgPart(bldgFolder, "Rubble_" .. id, V(size.X, 3.0, size.Z), F(center.X, -400, center.Z), rgb(prof.debrisColorHex), Enum.Material.Concrete, false)
			r.Transparency = 1
			local rec: BuildingRecord = {
				id = id,
				material = material,
				center = center,
				size = size,
				part = p,
				rubblePart = r,
				damage = 0,
				state = 0,
				leanDirX = 1,
				leanDirZ = 0,
				delayedCollapseAt = nil,
				lastHitFrame = -1,
				zoneHits = {},
			}
			buildings[id] = rec
			table.insert(bldgList, rec)
			return rec
		end,
		SetQuality = function(self, nextQuality)
			tier = nextQuality
			self.quality = nextQuality
			traffic:SetQuality(nextQuality)
			fireSmoke:SetQuality(nextQuality)
			envFX:SetQuality(nextQuality)
			water:SetQuality(nextQuality)
		end,
		StepDynamicQuality = function(self, avgFrameMs)
			-- Dynamic quality scaling: downgrade smoothly if sustained frame time exceeds budget!
			if avgFrameMs > 30.0 and tier ~= "Lite" then
				self:SetQuality("Lite")
			elseif avgFrameMs > 20.0 and tier == "Cinema" then
				self:SetQuality("Balanced")
			elseif avgFrameMs < 13.0 and tier == "Lite" then
				self:SetQuality("Balanced")
			end
			return tier
		end,
		TriggerEvacuation = function(_, active)
			traffic:SetMode(if active then "Evacuating" else "Normal")
		end,
		TriggerBlackout = function(_, active)
			envFX:SetBlackout(active)
		end,
		OnMechFootstep = function(_, pos, isWet, mass)
			local wHit = water:TriggerWaterStep(pos, mass or 1.0)
			local tr = traffic:HandleMechFootstep(pos, 6.0)
			local ef = envFX:TriggerFootprint(pos, isWet and not wHit)
			if tr.ignited > 0 then
				fireSmoke:SpawnExplosionFlash(pos, 3.8)
			elseif not wHit then
				fireSmoke:SpawnSmokeBurst(pos, "7d8084", 1, 3.2)
			end
			return { crushed = tr.crushed, waterHit = wHit, lampsShaken = ef.lampsShaken }
		end,
		OnShoulderScrape = function(_, pos, vel, mass)
			local spd = math.max(12.0, vel.Magnitude)
			local dir = if spd > 0.1 then vel.Unit else V(1, 0, 0)
			local h, _ = queryAndDamage(pos, dir, 6.5, spd * 0.75, mass or 1.0)
			return { buildingsHit = h }
		end,
		OnKnockbackIntoBuilding = function(_, pos, vel, mass)
			local spd = math.max(38.0, vel.Magnitude)
			local dir = if spd > 0.1 then vel.Unit else V(1, 0, 0)
			local h, c = queryAndDamage(pos, dir, 12.0, spd * 1.45, mass or 1.35)
			return { buildingsHit = h, collapsed = c }
		end,
		OnPunchThrough = function(_, pos, dir, strength)
			local h, _ = queryAndDamage(pos, dir, 9.5, 42.0 * math.clamp(strength, 0.4, 2.5), 1.25)
			return { buildingsHit = h }
		end,
		OnKaijuTailSweep = function(_, points, dir, radius, strength)
			local bHits, vCrush, pKnock = 0, 0, 0
			for _, pt in ipairs(points) do
				local h, _ = queryAndDamage(pt, dir, radius, 45.0 * strength, 1.3)
				bHits += h
				local tr = traffic:HandleSweepImpact(pt, dir, radius, strength)
				vCrush += tr.crushed
				if tr.ignited > 0 then
					fireSmoke:SpawnExplosionFlash(pt, 4.2)
				end
				pKnock += envFX:TriggerStreetPropSweep(pt, dir, radius)
			end
			return { buildingsHit = bHits, vehiclesCrushed = vCrush, propsKnocked = pKnock }
		end,
		OnEntityFall = function(_, contactPoints, mass)
			local bHits = 0
			local anyWater = false
			for _, pt in ipairs(contactPoints) do
				local h, _ = queryAndDamage(pt, V(0, 0, 1), 10.0, 52.0, mass)
				bHits += h
				if water:TriggerSeaDropOrFall(pt, mass) then
					anyWater = true
				else
					fireSmoke:SpawnSmokeBurst(pt, "86847e", 2, 5.5)
				end
			end
			return { buildingsHit = bHits, waterHit = anyWater }
		end,
		ExportSnapshot = function(_)
			local list: { BuildingSnapshotEntry } = {}
			for _, b in ipairs(bldgList) do
				table.insert(list, {
					id = b.id,
					state = b.state,
					damage = b.damage,
					leanDirX = b.leanDirX,
					leanDirZ = b.leanDirZ,
				})
			end
			return {
				mapId = mapId,
				blackout = envFX.blackoutActive,
				evacuating = traffic.mode == "Evacuating",
				buildings = list,
			}
		end,
		ApplySnapshot = function(self, snap)
			self:TriggerBlackout(snap.blackout)
			self:TriggerEvacuation(snap.evacuating)
			local applied = 0
			for _, entry in ipairs(snap.buildings) do
				local b = buildings[entry.id]
				if b then
					b.damage = entry.damage
					b.state = entry.state
					b.leanDirX = entry.leanDirX
					b.leanDirZ = entry.leanDirZ
					b.delayedCollapseAt = nil
					applyVisualAndCollision(b)
					applied += 1
				end
			end
			return applied
		end,
		Update = function(_, dt, cameraPos)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			simClock += step
			frameId += 1

			-- Process delayed progressive structural collapses!
			for _, b in ipairs(bldgList) do
				if b.delayedCollapseAt and simClock >= b.delayedCollapseAt and b.state < 4 then
					b.delayedCollapseAt = nil
					b.damage = 100
					b.state = 4
					applyVisualAndCollision(b)
					local prof = DestructionConfig.MATERIALS[b.material]
					fireSmoke:SpawnSmokeBurst(b.center, prof.dustColorHex, 4, 8.0)
				end
			end

			water:Update(step)
			traffic:Update(step, cameraPos, water:GetBoatWaveAmplitude())
			fireSmoke:Update(step, 1.8, 0.9)
			envFX:Update(step)
		end,
		Reset = function(_)
			simClock = 0
			frameId = 0
			for _, b in ipairs(bldgList) do
				b.damage = 0
				b.state = 0
				b.delayedCollapseAt = nil
				b.lastHitFrame = -1
				table.clear(b.zoneHits)
				applyVisualAndCollision(b)
			end
			traffic:Reset()
			fireSmoke:Reset()
			envFX:Reset()
			water:Reset()
		end,
		Destroy = function(_)
			if destroyed then
				return
			end
			destroyed = true
			traffic:Destroy()
			fireSmoke:Destroy()
			envFX:Destroy()
			water:Destroy()
			folder:Destroy()
		end,
		GetAudit = function(_)
			local s0, s1, s2, s3, s4, ghosts = 0, 0, 0, 0, 0, 0
			for _, b in ipairs(bldgList) do
				if b.state == 0 then s0 += 1
				elseif b.state == 1 then s1 += 1
				elseif b.state == 2 then s2 += 1
				elseif b.state == 3 then s3 += 1
				else
					s4 += 1
					if b.part.CanCollide or b.rubblePart.CanCollide then
						ghosts += 1
					end
				end
			end
			local tSt = traffic:GetStats()
			local fSt = fireSmoke:GetStats()
			return {
				buildingCount = #bldgList,
				intact = s0,
				damaged = s1,
				heavy = s2,
				partialCollapse = s3,
				collapsed = s4,
				ghostColliders = ghosts,
				trafficActive = tSt.activeVehicles,
				trafficRunning = tSt.running,
				firesActive = fSt.activeFires,
				smokeActive = fSt.activeSmoke,
				blackout = envFX.blackoutActive,
			}
		end,
	}

	return handle
end

return WorldDestructionSystem
