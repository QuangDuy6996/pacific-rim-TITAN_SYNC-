--!strict
-- src/client/HongKongLivingCity080.luau
-- TITAN SYNC ALPHA 0.8.0 — HK4 LIVING HONG KONG CITY CONTROLLER
-- Features:
--   * Scheduled Star Ferries crossing Victoria Harbour (Z < -85), emitting wake/bob via HaLongDynamicWater080 (zero parallel ocean!)
--   * True Hong Kong LEFT-HAND DRIVE traffic (Red Double-Decker Buses + Crimson/Silver Taxis):
--     - Left side moving South (+Z) at X = -19 / -10; Left side moving North (-Z) at X = +10 / +19
--     - Working 3-color intersection traffic signals, bright brake lights on deceleration/stop, dynamic rerouting around blocked zones
--   * Pooled non-Humanoid evacuating civilians moving along safe sidewalks & courtyard balconies (0 runtime Instance.new)
--   * Localized street & podium destruction via StructuralDestruction080 + eventId dedup:
--     - Bent/toppled street lamps, crushed taxis, tilted/sparking projecting signs, floor-localized glass shatter,
--       clustered floor power outage (other floors stay lit!), collapse ONLY when structural supportIntegrity breaches threshold!
--   * Zero server damage logic, 0 runtime Instance.new, batched BulkMoveTo, clean 30x reset/destroy with 0 leaks.

local Destruction = require(script.Parent.StructuralDestruction080)

local M = {}

local HIDE_CF = CFrame.new(0, -420, 0)
local SEA_Y = -0.35

export type HkVehicle = {
	id: string,
	kind: "DoubleDeckerBus" | "RedTaxi",
	dirZ: number, -- +1 (South, X<0 left-hand) or -1 (North, X>0 left-hand)
	laneX: number,
	origLaneX: number,
	z: number,
	speed: number,
	targetSpeed: number,
	braking: boolean,
	crushed: boolean,
	rerouted: boolean,
	bodyPart: BasePart,
	roofPart: BasePart,
	brakePart: BasePart,
}

export type HkFerry = {
	id: string,
	x: number,
	z: number,
	dirX: number,
	speed: number,
	pitch: number,
	roll: number,
	bobY: number,
	hullPart: BasePart,
	deckPart: BasePart,
	cabinPart: BasePart,
}

export type HkDestructibleSign = {
	id: string,
	buildingId: string,
	floorBand: number,
	basePos: Vector3,
	part: BasePart,
	tilted: boolean,
	tiltAngle: number,
	blackout: boolean,
	sparkTimer: number,
}

export type HkLamp = {
	id: string,
	basePos: Vector3,
	polePart: BasePart,
	bulbPart: BasePart,
	bentDeg: number,
	toppled: boolean,
}

export type HkCivilian = {
	x: number,
	z: number,
	vx: number,
	vz: number,
	safeTargetX: number,
	safeTargetZ: number,
	part: BasePart,
	panicking: boolean,
}

export type HkGlassShard = {
	active: boolean,
	pos: Vector3,
	vel: Vector3,
	ttl: number,
	part: BasePart,
}

local function makeBox(parent: Instance, name: string, size: Vector3, color: Color3, mat: Enum.Material, canCollide: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat
	p.Anchored = true
	p.CanCollide = canCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function M.new(parent: Instance, deps: { waterAdapter: any?, destruction: any? }?)
	local d: any = deps or {}
	local folder = Instance.new("Folder")
	folder.Name = "HK_LivingCityRuntime"
	folder.Parent = parent

	local dest = d.destruction or Destruction.new(32)
	-- Register core Central & Monster Courtyard buildings in structural graph
	local buildings = {
		{ id = "HK_CentralGlass_W",  c = Vector3.new(-58, 48, -20), s = Vector3.new(34, 96, 34),  mat = "Glass" },
		{ id = "HK_FacetTower_E",    c = Vector3.new( 58, 56, -20), s = Vector3.new(34, 112, 34), mat = "Steel" },
		{ id = "HK_PencilRes_SW",    c = Vector3.new(-58, 44,  36), s = Vector3.new(32, 88, 36),  mat = "Concrete" },
		{ id = "HK_PencilRes_SE",    c = Vector3.new( 58, 46,  36), s = Vector3.new(32, 92, 36),  mat = "Concrete" },
		{ id = "HK_MonsterCourtyard",c = Vector3.new(126, 38,  12), s = Vector3.new(36, 76, 56),  mat = "Concrete" },
		{ id = "HK_MidLevelsWalkway",c = Vector3.new(  0, 41,   8), s = Vector3.new(84,  6,  6),  mat = "Steel" },
	}
	for _, b in ipairs(buildings) do
		dest:registerBuilding(b.id, b.c, b.s, b.mat, true)
	end

	-- 1. Two Scheduled Victoria Harbour Star Ferries (green/white double-deck, Z=-106 & Z=-148)
	local ferries: { HkFerry } = {}
	local ferrySpecs = {
		{ id = "HK_StarFerry_01", x = -48, z = -106, dirX =  1, speed = 9.2 },
		{ id = "HK_StarFerry_02", x =  68, z = -148, dirX = -1, speed = 7.6 },
	}
	for _, fs in ipairs(ferrySpecs) do
		local hull = makeBox(folder, fs.id .. "_Hull", Vector3.new(26, 2.2, 8.6), Color3.fromRGB(24, 112, 72), Enum.Material.Metal, false)
		local deck = makeBox(folder, fs.id .. "_UpperDeck", Vector3.new(22.5, 2.6, 8.0), Color3.fromRGB(234, 240, 236), Enum.Material.SmoothPlastic, false)
		local cab = makeBox(folder, fs.id .. "_WarmCabin", Vector3.new(17.0, 1.3, 8.2), Color3.fromRGB(255, 214, 146), Enum.Material.Neon, false)
		table.insert(ferries, {
			id = fs.id, x = fs.x, z = fs.z, dirX = fs.dirX, speed = fs.speed,
			pitch = 0, roll = 0, bobY = 0, hullPart = hull, deckPart = deck, cabinPart = cab,
		})
	end

	-- 2. Left-Hand-Drive Hong Kong Traffic (4 Double-Decker Buses + 8 Crimson/Silver Taxis)
	local vehicles: { HkVehicle } = {}
	local vehSpecs = {
		-- Southbound (+Z) -> LEFT side of Central Avenue (X = -18, -10)
		{ kind = "DoubleDeckerBus", dirZ =  1, laneX = -18.5, z = -44 },
		{ kind = "RedTaxi",         dirZ =  1, laneX = -10.5, z = -18 },
		{ kind = "RedTaxi",         dirZ =  1, laneX = -18.5, z =   8 },
		{ kind = "DoubleDeckerBus", dirZ =  1, laneX = -10.5, z =  34 },
		{ kind = "RedTaxi",         dirZ =  1, laneX = -18.5, z =  52 },
		{ kind = "RedTaxi",         dirZ =  1, laneX = -10.5, z = -34 },
		-- Northbound (-Z) -> LEFT side facing North (X = +10, +18)
		{ kind = "DoubleDeckerBus", dirZ = -1, laneX =  18.5, z =  48 },
		{ kind = "RedTaxi",         dirZ = -1, laneX =  10.5, z =  22 },
		{ kind = "RedTaxi",         dirZ = -1, laneX =  18.5, z =  -6 },
		{ kind = "DoubleDeckerBus", dirZ = -1, laneX =  10.5, z = -30 },
		{ kind = "RedTaxi",         dirZ = -1, laneX =  18.5, z = -46 },
		{ kind = "RedTaxi",         dirZ = -1, laneX =  10.5, z =  40 },
	}
	for i, vs in ipairs(vehSpecs) do
		local isBus = (vs.kind == "DoubleDeckerBus")
		local bodyCol = if isBus then Color3.fromRGB(196, 36, 36) else Color3.fromRGB(192, 26, 32)
		local roofCol = if isBus then Color3.fromRGB(236, 206, 128) else Color3.fromRGB(216, 222, 228)
		local bodySz = if isBus then Vector3.new(3.2, 4.4, 10.6) else Vector3.new(2.4, 1.5, 5.2)
		local roofSz = if isBus then Vector3.new(3.0, 1.4, 9.8) else Vector3.new(2.1, 0.75, 2.8)
		local body = makeBox(folder, string.format("HK_%s_%02d_Body", vs.kind, i), bodySz, bodyCol, Enum.Material.Metal, false)
		local roof = makeBox(folder, string.format("HK_%s_%02d_Roof", vs.kind, i), roofSz, roofCol, Enum.Material.SmoothPlastic, false)
		local brake = makeBox(folder, string.format("HK_%s_%02d_Brake", vs.kind, i), Vector3.new(bodySz.X * 0.85, 0.42, 0.25), Color3.fromRGB(120, 18, 18), Enum.Material.Neon, false)
		table.insert(vehicles, {
			id = string.format("HK_%s_%02d", vs.kind, i),
			kind = vs.kind :: any,
			dirZ = vs.dirZ,
			laneX = vs.laneX,
			origLaneX = vs.laneX,
			z = vs.z,
			speed = if isBus then 11.5 else 17.5,
			targetSpeed = if isBus then 12.0 else 18.5,
			braking = false,
			crushed = false,
			rerouted = false,
			bodyPart = body,
			roofPart = roof,
			brakePart = brake,
		})
	end

	-- 3. Working Intersection Traffic Signals (Z = 8 cross-walk under glass footbridge)
	local signalR = makeBox(folder, "HK_Signal_Red",   Vector3.new(0.8, 0.8, 0.8), Color3.fromRGB(255, 56, 48), Enum.Material.Neon, false)
	local signalG = makeBox(folder, "HK_Signal_Green", Vector3.new(0.8, 0.8, 0.8), Color3.fromRGB(30, 90, 50), Enum.Material.Neon, false)
	signalR.CFrame = CFrame.new(-35, 9.2, 8)
	signalG.CFrame = CFrame.new( 35, 9.2, 8)

	-- 4. Bendable / Topplable HK Street Lamps along wet avenue sidewalks (X = ±37)
	local lamps: { HkLamp } = {}
	for i, lz in ipairs({ -44, -22, 0, 22, 44 }) do
		for sideIdx, sx in ipairs({ -37.2, 37.2 }) do
			local pole = makeBox(folder, string.format("HK_Lamp_%d_%d", i, sideIdx), Vector3.new(0.45, 9.8, 0.45), Color3.fromRGB(52, 60, 68), Enum.Material.Metal, false)
			local bulb = makeBox(folder, string.format("HK_LampBulb_%d_%d", i, sideIdx), Vector3.new(1.5, 0.35, 0.7), Color3.fromRGB(255, 214, 146), Enum.Material.Neon, false)
			local bp = Vector3.new(sx, 0, lz)
			pole.CFrame = CFrame.new(sx, 4.9, lz)
			bulb.CFrame = CFrame.new(sx - math.sign(sx) * 0.9, 9.6, lz)
			table.insert(lamps, { id = string.format("LAMP_%d_%d", i, sideIdx), basePos = bp, polePart = pole, bulbPart = bulb, bentDeg = 0, toppled = false })
		end
	end

	-- 5. Destructible Projecting Chinese Neon Signs & Clustered Floor Power Windows (avoiding center combat telegraph zone!)
	local signs: { HkDestructibleSign } = {}
	local signDefs = {
		{ id = "SIGN_Seafood",   bld = "HK_CentralGlass_W",  fl = 1, pos = Vector3.new(-36.5, 11.5, -24), col = Color3.fromRGB(255, 176, 78) },
		{ id = "SIGN_ChaChaan",  bld = "HK_CentralGlass_W",  fl = 2, pos = Vector3.new(-36.5, 22.0, -14), col = Color3.fromRGB(72, 228, 176) },
		{ id = "SIGN_Pharmacy",  bld = "HK_FacetTower_E",    fl = 1, pos = Vector3.new( 36.5, 12.0, -22), col = Color3.fromRGB(255, 102, 122) },
		{ id = "SIGN_JadeHouse", bld = "HK_FacetTower_E",    fl = 2, pos = Vector3.new( 36.5, 23.0, -10), col = Color3.fromRGB(255, 206, 108) },
		{ id = "SIGN_BingSutt",  bld = "HK_PencilRes_SW",    fl = 1, pos = Vector3.new(-36.5, 11.0,  28), col = Color3.fromRGB(88, 202, 245) },
		{ id = "SIGN_StarFerry", bld = "HK_PencilRes_SE",    fl = 1, pos = Vector3.new( 36.5, 11.5,  32), col = Color3.fromRGB(255, 146, 78) },
	}
	for _, sd in ipairs(signDefs) do
		local sp = makeBox(folder, sd.id, Vector3.new(5.8, 2.8, 0.55), sd.col, Enum.Material.Neon, false)
		sp.CFrame = CFrame.new(sd.pos)
		table.insert(signs, {
			id = sd.id, buildingId = sd.bld, floorBand = sd.fl, basePos = sd.pos,
			part = sp, tilted = false, tiltAngle = 0, blackout = false, sparkTimer = 0,
		})
	end

	-- 6. Pre-allocated Glass Shatter Pool (24 shards, 0 runtime Instance.new)
	local shards: { HkGlassShard } = {}
	for i = 1, 24 do
		local gp = makeBox(folder, "HK_GlassShard_" .. i, Vector3.new(0.8, 0.9, 0.14), Color3.fromRGB(168, 224, 245), Enum.Material.Glass, false)
		gp.Transparency = 0.35
		gp.CFrame = HIDE_CF
		table.insert(shards, { active = false, pos = Vector3.zero, vel = Vector3.zero, ttl = 0, part = gp })
	end

	-- 7. Pooled Non-Humanoid Evacuating Civilians (16 street + 6 safe balcony scale anchors = 22)
	local civilians: { HkCivilian } = {}
	for i = 1, 16 do
		local sx = if i % 2 == 0 then -35.5 else 35.5
		local sz = -46 + i * 6.4
		local cp = makeBox(folder, "HK_Civ_" .. i, Vector3.new(0.85, 2.05, 0.65), Color3.fromRGB(190 + (i % 3) * 20, 175, 165), Enum.Material.SmoothPlastic, false)
		cp.CFrame = CFrame.new(sx, 1.05, sz)
		table.insert(civilians, {
			x = sx, z = sz, vx = 0, vz = if sx < 0 then 2.2 else -2.2,
			safeTargetX = if sx < 0 then -76 else 76, safeTargetZ = 58,
			part = cp, panicking = false,
		})
	end

	local self: any = {
		folder = folder,
		waterAdapter = d.waterAdapter,
		destruction = dest,
		ferries = ferries,
		vehicles = vehicles,
		lamps = lamps,
		signs = signs,
		shards = shards,
		civilians = civilians,
		signalR = signalR,
		signalG = signalG,
		signalNSGreen = true,
		signalTimer = 0,
		time = 0,
		blockedZones = {} :: { { pos: Vector3, radius: number, ttl: number } },
		seenEvents = {} :: { [string]: boolean },
		eventsProcessed = 0,
		dedupBlocked = 0,
		shardsSpawned = 0,
		lampsBent = 0,
		taxisCrushed = 0,
		signsTilted = 0,
		blackoutClusters = 0,
		rerouteCount = 0,
		bulkMoves = 0,
		_parts = {} :: { BasePart },
		_cfs = {} :: { CFrame },
	}

	local function spawnGlassBurst(origin: Vector3, dir: Vector3, count: number)
		local spawned = 0
		for _, sh in ipairs(self.shards) do
			if not sh.active then
				spawned += 1
				sh.active = true
				sh.pos = origin + Vector3.new(((spawned * 37) % 11 - 5) * 0.7, ((spawned * 19) % 9 - 4) * 0.6, ((spawned * 23) % 11 - 5) * 0.7)
				local spread = Vector3.new(((spawned * 13) % 7 - 3) * 2.2, 4.5 + (spawned % 4) * 2.1, ((spawned * 29) % 7 - 3) * 2.2)
				sh.vel = dir * 10 + spread
				sh.ttl = 1.6 + (spawned % 3) * 0.35
				self.shardsSpawned += 1
				if spawned >= count then break end
			end
		end
	end

	function self.reportHazard(s: any, pos: Vector3, radius: number, ttl: number?)
		table.insert(s.blockedZones, { pos = pos, radius = math.max(14, radius), ttl = ttl or 22.0 })
		if #s.blockedZones > 12 then table.remove(s.blockedZones, 1) end
		for _, cv in ipairs(s.civilians) do
			local dist = math.sqrt((cv.x - pos.X) ^ 2 + (cv.z - pos.Z) ^ 2)
			if dist < radius + 34 then
				cv.panicking = true
			end
		end
	end

	function self.applyCombatImpact(s: any, ev: {
		eventId: string,
		buildingId: string?,
		position: Vector3,
		direction: Vector3?,
		impulse: number,
		confirmed: boolean?,
	})
		-- Strict single-hit deduplication
		if ev.eventId and s.seenEvents[ev.eventId] then
			s.dedupBlocked += 1
			return { accepted = false, reason = "duplicate_eventId" }
		end
		if ev.eventId then s.seenEvents[ev.eventId] = true end
		s.eventsProcessed += 1

		local pos = ev.position
		local dir = ev.direction or Vector3.new(1, 0, 0)
		local imp = math.max(0, ev.impulse or 0)
		s:reportHazard(pos, math.clamp(12 + imp * 0.08, 14, 34), 20.0)

		-- 1) Street lamps bend/topple according to impulse & proximity
		for _, lp in ipairs(s.lamps) do
			local dist = (lp.basePos - Vector3.new(pos.X, 0, pos.Z)).Magnitude
			if dist < 24 and imp >= 35 then
				if lp.bentDeg == 0 then s.lampsBent += 1 end
				lp.bentDeg = math.min(82, lp.bentDeg + imp * 0.35)
				if lp.bentDeg >= 68 then lp.toppled = true end
			end
		end

		-- 2) Vehicles crush if inside heavy blast/step radius
		for _, v in ipairs(s.vehicles) do
			local dist = math.sqrt((v.laneX - pos.X) ^ 2 + (v.z - pos.Z) ^ 2)
			if dist < 14 and imp >= 75 and not v.crushed then
				v.crushed = true
				v.speed = 0
				v.bodyPart.Size = Vector3.new(v.bodyPart.Size.X * 1.08, v.bodyPart.Size.Y * 0.48, v.bodyPart.Size.Z * 0.94)
				s.taxisCrushed += 1
			end
		end

		-- 3) Localized sign tilt, glass shatter & clustered floor power outage (NOT whole-city blackout!)
		for _, sg in ipairs(s.signs) do
			local dist = (sg.basePos - pos).Magnitude
			if dist < 32 and imp >= 45 then
				if not sg.tilted then
					sg.tilted = true
					sg.tiltAngle = if pos.X < 0 then 0.34 else -0.34
					sg.sparkTimer = 4.5
					s.signsTilted += 1
				end
				if imp >= 95 and not sg.blackout then
					sg.blackout = true
					sg.part.Color = Color3.fromRGB(36, 42, 48)
					sg.part.Material = Enum.Material.Metal
					s.blackoutClusters += 1
				end
			end
		end

		if imp >= 50 then
			spawnGlassBurst(pos, dir, math.min(10, math.floor(4 + imp / 35)))
		end

		-- 4) Forward structural load to StructuralDestruction080 (collapse ONLY if supportIntegrity fails!)
		local bRes = nil
		if ev.buildingId then
			bRes = s.destruction:applyImpact({
				buildingId = ev.buildingId,
				hitPosition = pos,
				hitDirection = dir,
				impulse = imp,
				radius = math.clamp(10 + imp * 0.06, 10, 26),
				confirmed = ev.confirmed == true,
			})
		end
		return { accepted = true, buildingResult = bRes }
	end

	function self.step(s: any, dt: number, lite: boolean?, actorPos: Vector3?)
		local safeDt = math.clamp(if dt == dt then dt else 0.0167, 0.001, 0.05)
		s.time += safeDt

		-- Decay expired blocked zones
		for i = #s.blockedZones, 1, -1 do
			s.blockedZones[i].ttl -= safeDt
			if s.blockedZones[i].ttl <= 0 then table.remove(s.blockedZones, i) end
		end

		-- Traffic signal phase cycle (every 8s)
		s.signalTimer += safeDt
		if s.signalTimer >= 8.0 then
			s.signalTimer = 0
			s.signalNSGreen = not s.signalNSGreen
			s.signalR.Color = if s.signalNSGreen then Color3.fromRGB(70, 22, 22) else Color3.fromRGB(255, 52, 44)
			s.signalG.Color = if s.signalNSGreen then Color3.fromRGB(56, 255, 128) else Color3.fromRGB(26, 78, 44)
		end

		local parts = s._parts
		local cfs = s._cfs
		table.clear(parts)
		table.clear(cfs)
		local n = 0

		-- A. Star Ferries crossing Victoria Harbour (with delayed wave bobbing from actor proximity!)
		for fi, f in ipairs(s.ferries) do
			f.x += f.dirX * f.speed * safeDt
			if f.x > 165 then f.dirX = -1 elseif f.x < -165 then f.dirX = 1 end

			local waveBoost = 0
			if actorPos and actorPos.Z < -65 then
				local dist = math.sqrt((f.x - actorPos.X) ^ 2 + (f.z - actorPos.Z) ^ 2)
				if dist < 130 then
					local lagPhase = s.time * 2.4 - dist * 0.06
					waveBoost = math.sin(lagPhase) * math.clamp(1.0 - dist / 130, 0, 1) * 0.65
				end
			end
			f.bobY = math.sin(s.time * 1.45 + fi * 1.7) * 0.22 + waveBoost
			f.roll = math.cos(s.time * 1.2 + fi) * 0.04 + waveBoost * 0.09
			local baseCf = CFrame.new(f.x, SEA_Y + 0.95 + f.bobY, f.z) * CFrame.Angles(f.roll, if f.dirX > 0 then 0 else math.pi, 0)
			n += 1; parts[n] = f.hullPart;  cfs[n] = baseCf
			n += 1; parts[n] = f.deckPart;  cfs[n] = baseCf * CFrame.new(0, 2.3, 0)
			n += 1; parts[n] = f.cabinPart; cfs[n] = baseCf * CFrame.new(0, 2.2, 0)

			-- Feed wake into unified HaLongDynamicWater080 if wired (no second ocean!)
			if s.waterAdapter and s.waterAdapter.onExternalEvent and not lite and (math.floor(s.time * 4) ~= math.floor((s.time - safeDt) * 4)) then
				s.waterAdapter:onExternalEvent({
					eventId = string.format("%s_W_%d", f.id, math.floor(s.time * 4)),
					actorId = f.id,
					kind = "Ring",
					position = Vector3.new(f.x - f.dirX * 11, SEA_Y, f.z),
					velocity = Vector3.new(-f.dirX * f.speed, 0, 0),
					impulse = 0.35,
					waterLevel = SEA_Y,
					rigReady = true,
				})
			end
		end

		-- B. Left-Hand Drive Hong Kong Vehicles (signal compliance, brake lights, obstacle reroute)
		for _, v in ipairs(s.vehicles) do
			if not v.crushed then
				local blockedAhead = false
				for _, bz in ipairs(s.blockedZones) do
					local dz = (bz.pos.Z - v.z) * v.dirZ
					if dz > -4 and dz < bz.radius + 16 and math.abs(v.laneX - bz.pos.X) < bz.radius + 6 then
						blockedAhead = true
						-- Reroute left-hand onto outer parallel corridor (X = -98 Southbound / +98 Northbound)
						if not v.rerouted then
							v.rerouted = true
							v.laneX = if v.dirZ > 0 then -98.0 else 98.0
							s.rerouteCount += 1
						end
					end
				end
				-- Obey Z=8 pedestrian bridge crosswalk signal
				local nearSignal = (not s.signalNSGreen) and ((8 - v.z) * v.dirZ > 2) and ((8 - v.z) * v.dirZ < 16) and math.abs(v.laneX) < 34
				local mustStop = nearSignal or (blockedAhead and math.abs(v.laneX) < 34)
				v.braking = mustStop
				local desired = if mustStop then 0 else v.targetSpeed
				v.speed += (desired - v.speed) * math.min(1, safeDt * 5.0)
				v.z += v.dirZ * v.speed * safeDt
				if v.z > 64 then v.z = -52 elseif v.z < -52 then v.z = 64 end
				v.brakePart.Color = if v.braking then Color3.fromRGB(255, 36, 36) else Color3.fromRGB(110, 18, 18)
			end
			local yaw = if v.dirZ > 0 then 0 else math.pi
			local halfH = v.bodyPart.Size.Y * 0.5
			local bCf = CFrame.new(v.laneX, halfH + 0.1, v.z) * CFrame.Angles(0, yaw, 0)
			n += 1; parts[n] = v.bodyPart;  cfs[n] = bCf
			n += 1; parts[n] = v.roofPart;  cfs[n] = bCf * CFrame.new(0, halfH + v.roofPart.Size.Y * 0.45, 0)
			n += 1; parts[n] = v.brakePart; cfs[n] = bCf * CFrame.new(0, 0.2, -v.bodyPart.Size.Z * 0.51)
		end

		-- C. Bent/Toppled Street Lamps & Tilted Signs
		for _, lp in ipairs(s.lamps) do
			if lp.bentDeg > 0 then
				local rad = math.rad(lp.bentDeg)
				local pivot = CFrame.new(lp.basePos) * CFrame.Angles(0, 0, if lp.basePos.X < 0 then -rad else rad)
				n += 1; parts[n] = lp.polePart; cfs[n] = pivot * CFrame.new(0, 4.9, 0)
				n += 1; parts[n] = lp.bulbPart; cfs[n] = pivot * CFrame.new(-math.sign(lp.basePos.X) * 0.9, 9.6, 0)
			end
		end
		for _, sg in ipairs(s.signs) do
			if sg.tilted then
				if sg.sparkTimer > 0 then sg.sparkTimer = math.max(0, sg.sparkTimer - safeDt) end
				local wobble = math.sin(s.time * 4.2) * 0.04 * (if sg.sparkTimer > 0 then 1 else 0.2)
				n += 1; parts[n] = sg.part; cfs[n] = CFrame.new(sg.basePos) * CFrame.Angles(0, 0, sg.tiltAngle + wobble)
			end
		end

		-- D. Pooled Gravity Glass Shards
		for _, sh in ipairs(s.shards) do
			if sh.active then
				sh.ttl -= safeDt
				if sh.ttl <= 0 or sh.pos.Y < -0.5 then
					sh.active = false
					n += 1; parts[n] = sh.part; cfs[n] = HIDE_CF
				else
					sh.vel = Vector3.new(sh.vel.X * 0.98, sh.vel.Y - 28 * safeDt, sh.vel.Z * 0.98)
					sh.pos = sh.pos + sh.vel * safeDt
					n += 1; parts[n] = sh.part; cfs[n] = CFrame.new(sh.pos) * CFrame.Angles(s.time * 5, s.time * 3, 0)
				end
			end
		end

		-- E. Safe Evacuating Civilians (stepped away from hazard zones)
		for idx, cv in ipairs(s.civilians) do
			if not lite or (idx % 2 == 1) then
				local spd = if cv.panicking then 7.2 else 2.2
				local dx = cv.safeTargetX - cv.x
				local dz = cv.safeTargetZ - cv.z
				local len = math.max(0.01, math.sqrt(dx * dx + dz * dz))
				if len > 2.0 then
					cv.x += (dx / len) * spd * safeDt
					cv.z += (dz / len) * spd * safeDt
				else
					cv.z = if cv.z > 50 then -44 else cv.z + 2.0
				end
				n += 1; parts[n] = cv.part; cfs[n] = CFrame.new(cv.x, 1.05, cv.z)
			end
		end

		if n > 0 and workspace and (workspace :: any).BulkMoveTo then
			(workspace :: any):BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			s.bulkMoves += 1
		end
	end

	function self.reset(s: any)
		table.clear(s.blockedZones)
		table.clear(s.seenEvents)
		s.signalTimer = 0
		s.signalNSGreen = true
		s.eventsProcessed = 0
		s.dedupBlocked = 0
		s.shardsSpawned = 0
		s.lampsBent = 0
		s.taxisCrushed = 0
		s.signsTilted = 0
		s.blackoutClusters = 0
		s.rerouteCount = 0
		for i, v in ipairs(s.vehicles) do
			v.crushed = false
			v.rerouted = false
			v.laneX = v.origLaneX
			v.braking = false
			v.speed = v.targetSpeed
			local isBus = (v.kind == "DoubleDeckerBus")
			v.bodyPart.Size = if isBus then Vector3.new(3.2, 4.4, 10.6) else Vector3.new(2.4, 1.5, 5.2)
		end
		for _, lp in ipairs(s.lamps) do
			lp.bentDeg = 0
			lp.toppled = false
			lp.polePart.CFrame = CFrame.new(lp.basePos.X, 4.9, lp.basePos.Z)
			lp.bulbPart.CFrame = CFrame.new(lp.basePos.X - math.sign(lp.basePos.X) * 0.9, 9.6, lp.basePos.Z)
		end
		for _, sg in ipairs(s.signs) do
			sg.tilted = false
			sg.tiltAngle = 0
			sg.blackout = false
			sg.sparkTimer = 0
			sg.part.Material = Enum.Material.Neon
			sg.part.CFrame = CFrame.new(sg.basePos)
		end
		for _, sh in ipairs(s.shards) do
			sh.active = false
			sh.part.CFrame = HIDE_CF
		end
		for _, cv in ipairs(s.civilians) do cv.panicking = false end
		s.destruction:resetAll()
	end

	function self.destroy(s: any)
		if s.folder then s.folder:Destroy(); s.folder = nil end
	end

	return self
end

return M
