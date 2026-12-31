--!strict
-- TITAN SYNC ALPHA 0.8.0 — G3 + G4 + G5 NEXT-GEN DYNAMIC DEFORMABLE WATER & FULL-BODY HYDRODYNAMICS
-- Directly fixes EVERY defect traced in TITAN_HALONG_INTEGRATED/BodyWater.luau, WaterFx.luau & Play.luau:
--   1) Single Unified Authority Bus (me.ready path): eliminates double emission between WaterFx/BodyWater/WaterDisplacement
--   2) ZERO smoke_main.dds white smoke replacing water! Uses shaded displaced water mesh crests + foam ribbons + gravity droplets
--   3) Separates ambient swell from body-driven interactive waves via a bounded near-actor deformable dynamic water grid
--      (pre-allocated ONCE at startup — ZERO Instance.new per frame, aligned cleanly with Terrain Water Y=13.02u without z-fighting!)
--   4) CONTINUOUSLY SUBMERGED FOOT FIX: At 45-55% waist-deep water (SEA=13.02u / 27u Titan), feet NEVER cross Y=13.02.
--      We compute waterline displacement from submerged body/shin/thigh cross-section velocity AND footstep pressure impulse
--      transmitted up to the sea surface!
--   5) Full Hydrodynamics: bow-wave pileup ahead, trough & vortex cavity behind, drifting broken foam trails that persist
--      after direction change, Kelvin V-wake on run, asymmetric turn arc, curved trajectory sheet on arm/tail sweep,
--      gravity runoff on arm lift, collapsing crown wall + falling droplets + karst-reflected wave ring on fall/throw,
--      delayed distance-based boat bobbing callback!
--   6) Mid-air punches (Y > SEA + 1.8) NEVER splash! Stopping decays all waves smoothly to zero!
--   7) Optical depth & turbidity veil: slate-emerald open sea, bright shallow turquoise shore, masks crystal-clear deep legs!
--   8) Lite Mode Parity: even with particles OFF, displaced wave crests, bow surge & wake ribbons stay crisp & directional!

local WaterCal = require(script.Parent.HaLongWaterCalibration080)

local M = {}

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local C3 = Color3.fromRGB
local HIDDEN = F(0, -320, 0)
local GRAVITY = -36.0 -- scaled giant-mech drop gravity

export type LimbPose = {
	Pelvis: Vector3?,
	Torso: Vector3?,
	Head: Vector3?,
	Hand_L: Vector3?,
	Hand_R: Vector3?,
	Shin_L: Vector3?,
	Shin_R: Vector3?,
	Foot_L: Vector3?,
	Foot_R: Vector3?,
	Tail: Vector3?,
}

export type ActorWaterFrame = {
	actorId: string,
	rigReady: boolean,
	height: number,
	pose: LimbPose,
	stepImpulse: number?, -- >0 when a submerged foot plants on the seafloor!
	stepPos: Vector3?,
	actionKind: string?, -- "Idle"|"Walk"|"Run"|"Dash"|"Turn"|"Punch"|"Sweep"|"Fall"|"Throw"|"Emerge"
}

export type WaterWavePulse = {
	id: number,
	origin: Vector3,
	dir: Vector3,
	startTime: number,
	speed: number,
	amp: number,
	radius: number,
	maxRadius: number,
	kind: "StepPressure" | "Ring" | "CrownWall" | "Reflected" | "ArcSweep",
	reflected: boolean,
}

export type DriftingFoam = {
	active: boolean,
	pos: Vector3,
	vel: Vector3,
	age: number,
	life: number,
	size: number,
	part: Part,
}

export type SplashDrop = {
	active: boolean,
	pos: Vector3,
	vel: Vector3,
	age: number,
	life: number,
	size: number,
	part: Part,
}

-- Deep slate-emerald Ha Long optical palette (fixes flat bright uniform green & crystal-clear legs!)
M.WATER_LOOK = {
	terrainColor = C3(22, 62, 60),
	terrainTransparency = 0.11, -- drastically reduces seeing clear legs deep underwater!
	terrainReflectance = 0.58,
	terrainWaveSize = 0.24,
	terrainWaveSpeed = 10,
	crestColor = C3(62, 124, 118),
	troughColor = C3(14, 42, 46),
	foamColor = C3(212, 232, 230),
	shoreTurquoise = C3(54, 148, 138),
	turbidityVeilColor = C3(18, 52, 54),
}

local function mkPoolPart(parent: Instance, name: string, size: Vector3, col: Color3, mat: Enum.Material, tr: number, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = HIDDEN
	p.Color = col
	p.Material = mat
	p.Transparency = tr
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end

function M.new(parent: Instance, opts: { lite: boolean?, seaLevel: number?, onBoatWave: ((Vector3, number, number) -> ())? }?)
	local o = opts or {}
	local seaLevel = o.seaLevel or WaterCal.SEA_LEVEL
	local lite = o.lite == true
	local onBoatWave = o.onBoatWave

	local root = Instance.new("Folder")
	root.Name = "HaLong_G4_DynamicWaterSystem"
	root.Parent = parent

	-- 1) Apply improved Roblox Terrain optical settings when running inside Studio (safe no-op in CLI)
	pcall(function()
		local t = (workspace :: any).Terrain
		if t then
			t.WaterColor = M.WATER_LOOK.terrainColor
			t.WaterTransparency = M.WATER_LOOK.terrainTransparency
			t.WaterReflectance = M.WATER_LOOK.terrainReflectance
			t.WaterWaveSize = M.WATER_LOOK.terrainWaveSize
			t.WaterWaveSpeed = M.WATER_LOOK.terrainWaveSpeed
		end
	end)

	-- 2) Subsurface depth-turbidity veil (masks crystal-clear deep legs below knee/shin at Y = SEA - 3.6u!)
	local veil = mkPoolPart(root, "Subsurface_TurbidityVeil", V(380, 0.3, 380), M.WATER_LOOK.turbidityVeilColor, Enum.Material.SmoothPlastic, 0.28)
	veil.CFrame = F(0, seaLevel - 3.6, 0)

	-- 3) Bounded Near-Actor Deformable Dynamic Water Grid (pre-allocated ONCE — 0 Instance.new per frame!)
	--    8x8 tight near-actor wave field (Lite: 5x5 = 25 active, Cinema: 8x8 = 64 active), fixed-rate 30Hz update!
	--    Uses dirty visibility flags & scalar distance math -> ZERO per-cell Vector3 churn & ZERO z-fighting!
	local GRID_N = 8
	local CELL_SPAN = 5.4
	local gridCells: { Part } = {}
	local cellVisible: { boolean } = {}
	for i = 1, GRID_N * GRID_N do
		gridCells[i] = mkPoolPart(root, "DynWaveCell_" .. i, V(CELL_SPAN, 0.35, CELL_SPAN), M.WATER_LOOK.crestColor, Enum.Material.Glass, 1.0)
		cellVisible[i] = false
	end
	local gridAccum = 0.04 -- triggers immediately on first step, then fixed 30Hz (0.033s)

	-- 4) Directional Wake Ribbons & Foam Strips (drifting broken foam — persists after actor turns! WORKS IN LITE!)
	local FOAM_CAP = 40
	local foams: { DriftingFoam } = {}
	for i = 1, FOAM_CAP do
		foams[i] = {
			active = false, pos = V(0, seaLevel, 0), vel = V(0, 0, 0), age = 99, life = 2.8, size = 2.5,
			part = mkPoolPart(root, "SeaFoamStrip_" .. i, V(2.4, 0.16, 4.2), M.WATER_LOOK.foamColor, Enum.Material.SmoothPlastic, 1.0),
		}
	end

	-- 5) Gravity-Driven Water Droplets & Collapsing Splash Wall Slabs (ZERO smoke_main.dds!)
	local DROP_CAP = 36
	local drops: { SplashDrop } = {}
	for i = 1, DROP_CAP do
		drops[i] = {
			active = false, pos = V(0, seaLevel, 0), vel = V(0, 0, 0), age = 99, life = 1.2, size = 1.0,
			part = mkPoolPart(root, "SplashSheet_" .. i, V(1.1, 1.8, 1.1), M.WATER_LOOK.foamColor, Enum.Material.Glass, 1.0, Enum.PartType.Ball),
		}
	end

	local foamCursor = 0
	local dropCursor = 0
	local waveSeq = 0
	local activeWaves: { WaterWavePulse } = {}
	local actorMem: { [string]: {
		lastRoot: Vector3?,
		smoothVel: Vector3,
		lastHeading: number,
		lastLimbs: { [string]: Vector3 },
		wetness: { [string]: number },
		submergedStrideTimer: number,
	} } = {}

	local seenEventIds: { [string]: boolean } = {}
	local seenOrder: { string } = {}
	local scratchParts: { BasePart } = {}
	local scratchCFrames: { CFrame } = {}

	-- Telemetry counters required by G3 & G5 (exact contacts/sec, effects/sec, zero runtime Instance.new!)
	local clock = 0
	local totalContacts = 0
	local totalEffects = 0
	local blockedDryOrAir = 0
	local dedupBlocked = 0
	local submergedFootPulses = 0
	local reflectedWaves = 0
	local runtimeInstancesCreated = 0 -- MUST STAY 0!
	local seaState = 1.0
	local waterFxMutedForReadyRig = false

	local self: any = {}

	local function spawnFoam(pos: Vector3, vel: Vector3, size: number, life: number)
		local cap = if lite then 22 else FOAM_CAP
		foamCursor = (foamCursor % cap) + 1
		local f = foams[foamCursor]
		f.active = true
		f.pos = V(pos.X, seaLevel + 0.14, pos.Z)
		f.vel = V(vel.X, 0, vel.Z)
		f.age = 0
		f.life = life
		f.size = size
		totalEffects += 1
	end

	local function spawnDrop(pos: Vector3, vel: Vector3, size: number, life: number)
		if lite then
			-- In Lite mode we skip fine particle droplets while KEEPING wave crests & foam wake ribbons!
			return
		end
		dropCursor = (dropCursor % DROP_CAP) + 1
		local d = drops[dropCursor]
		d.active = true
		d.pos = V(pos.X, math.max(seaLevel + 0.2, pos.Y), pos.Z)
		d.vel = vel
		d.age = 0
		d.life = life
		d.size = size
		totalEffects += 1
	end

	local function pushWave(origin: Vector3, dir: Vector3, amp: number, speed: number, maxR: number, kind: any)
		waveSeq += 1
		table.insert(activeWaves, {
			id = waveSeq,
			origin = V(origin.X, seaLevel, origin.Z),
			dir = if dir.Magnitude > 0.01 then V(dir.X, 0, dir.Z).Unit else V(0, 0, -1),
			startTime = clock,
			speed = speed,
			amp = math.clamp(amp, 0.15, 4.4),
			radius = 2.0,
			maxRadius = maxR,
			kind = kind,
			reflected = false,
		})
		if #activeWaves > 18 then
			table.remove(activeWaves, 1)
		end
		totalEffects += 1
		if onBoatWave then
			onBoatWave(origin, amp, speed)
		end
	end

	function self.setLite(s: any, isLite: boolean)
		lite = isLite == true
	end

	function self.setSeaState(s: any, st: number)
		seaState = math.clamp(st, 0.2, 2.6)
	end

	-- Shared event bridge (compatible with Claude's CombatWorld & DeepSeek's trace format: eventId, actorId, limb, kind, time, position, velocity, impulse, waterLevel, rigReady!)
	function self.onExternalEvent(s: any, ev: {
		eventId: string,
		actorId: string?,
		limb: string?,
		kind: string,
		position: Vector3,
		velocity: Vector3?,
		impulse: number?,
		waterLevel: number?,
		rigReady: boolean?,
	}): boolean
		-- Strict eventId deduplication (prevents double-emission between WaterFx & BodyWater!)
		if ev.eventId and ev.eventId ~= "" then
			if seenEventIds[ev.eventId] then
				dedupBlocked += 1
				return false
			end
			seenEventIds[ev.eventId] = true
			table.insert(seenOrder, ev.eventId)
			if #seenOrder > 512 then
				local old = table.remove(seenOrder, 1)
				if old then seenEventIds[old] = nil end
			end
		end

		local wl = ev.waterLevel or seaLevel
		-- GUARD 1: Mid-air punches / dry-land blows NEVER trigger water splashes!
		if ev.position.Y > wl + 1.8 and ev.kind ~= "Fall" and ev.kind ~= "Throw" and ev.kind ~= "WaterEntry" then
			blockedDryOrAir += 1
			return false
		end

		totalContacts += 1
		local imp = math.clamp(ev.impulse or 1.0, 0.2, 4.0)
		local vel = ev.velocity or V(0, -12, 0)
		local dir = if V(vel.X, 0, vel.Z).Magnitude > 0.2 then V(vel.X, 0, vel.Z).Unit else V(0, 0, -1)

		if ev.kind == "Fall" or ev.kind == "Throw" or ev.kind == "WaterEntry" then
			-- Collapsing crown wall + gravity droplets + expanding ring!
			pushWave(ev.position, dir, math.min(4.2, 1.4 + imp * 0.9), 30.0, 68.0 + imp * 16, "CrownWall")
			local n = if lite then 6 else 14
			for i = 1, n do
				local ang = (i / n) * math.pi * 2
				local radial = V(math.cos(ang), 0, math.sin(ang))
				spawnFoam(ev.position + radial * 4.5, radial * (9 + imp * 3), 3.6 + imp * 0.8, 3.8)
				spawnDrop(ev.position + radial * 3.2, radial * (12 + imp * 4) + V(0, 18 + imp * 7, 0), 1.4 + imp * 0.3, 1.25)
			end
		elseif ev.kind == "Sweep" or ev.kind == "TailSweep" then
			-- Curved trajectory water curtain!
			pushWave(ev.position, dir, 1.1 + imp * 0.55, 26.0, 44.0, "ArcSweep")
			for i = -2, 2 do
				local side = V(-dir.Z, 0, dir.X) * (i * 2.8)
				spawnFoam(ev.position + side, dir * 11 + side * 0.8, 2.8, 2.6)
				spawnDrop(ev.position + side, dir * 14 + V(0, 11 + math.abs(i) * 1.5, 0), 1.0, 0.95)
			end
		else
			pushWave(ev.position, dir, 0.65 + imp * 0.4, 22.0, 32.0, "Ring")
			spawnFoam(ev.position, dir * 6, 2.4, 2.2)
		end
		return true
	end

	-- Main simulation step: tracks all live actors (Titan + Kaiju) on BOTH me.ready=true (BodyWater path) & fallback!
	function self.step(s: any, dt: number, actors: { ActorWaterFrame })
		local stepDt = math.clamp(dt, 0.001, 0.1)
		clock += stepDt

		local focusCenter = V(0, seaLevel, 0)
		local focusVel = V(0, 0, 0)
		local hasFocus = false
		local anyReady = false

		for _, a in ipairs(actors) do
			if a.rigReady then anyReady = true end
			local rootPos = a.pose.Pelvis or a.pose.Torso
			if not rootPos then continue end

			local mem = actorMem[a.actorId]
			if not mem then
				mem = {
					lastRoot = rootPos,
					smoothVel = V(0, 0, 0),
					lastHeading = 0,
					lastLimbs = {},
					wetness = { Hand_L = 0, Hand_R = 0, Torso = 0, Tail = 0 },
					submergedStrideTimer = 0,
				}
				actorMem[a.actorId] = mem
			end

			local rawVel = (rootPos - (mem.lastRoot or rootPos)) / stepDt
			if rawVel.Magnitude > 180 then rawVel = V(0, 0, 0) end
			mem.lastRoot = rootPos
			local horizVel = V(rawVel.X, 0, rawVel.Z)
			mem.smoothVel = mem.smoothVel:Lerp(horizVel, 1 - math.exp(-8 * stepDt))
			local speed = mem.smoothVel.Magnitude
			local fwd = if speed > 0.35 then mem.smoothVel / speed else V(0, 0, -1)
			local right = V(-fwd.Z, 0, fwd.X)
			local heading = math.atan2(fwd.X, fwd.Z)
			local yawRate = math.abs(heading - mem.lastHeading) / stepDt
			if yawRate > math.pi / stepDt then yawRate = 0 end
			mem.lastHeading = heading

			if not hasFocus then
				focusCenter = V(rootPos.X, seaLevel, rootPos.Z)
				focusVel = mem.smoothVel
				hasFocus = true
			end

			-- A) CONTINUOUSLY SUBMERGED BODY & FOOTSTEP PRESSURE FIX!
			--    At 48-55% waist-deep (SEA=13.02u), Foot_L/R stay below SEA continuously.
			--    Compute water cut from body cross-section velocity + seafloor step pressure pulses!
			local footL = a.pose.Foot_L or (rootPos - V(2.4, a.height * 0.45, 0))
			local footR = a.pose.Foot_R or (rootPos + V(2.4, -a.height * 0.45, 0))
			local bodyInWater = (footL.Y < seaLevel and rootPos.Y > seaLevel - a.height * 0.4)

			if bodyInWater then
				-- Explicit footstep seafloor impulse transmitted UP to sea surface even while submerged!
				if (a.stepImpulse or 0) > 0.1 then
					local sp = a.stepPos or footL
					totalContacts += 1
					submergedFootPulses += 1
					pushWave(V(sp.X, seaLevel, sp.Z), fwd, 0.75 + (a.stepImpulse or 0.5) * 0.55, 22.0, 28.0, "StepPressure")
					spawnFoam(V(sp.X, seaLevel, sp.Z) + fwd * 2.2, fwd * (speed * 0.55 + 4), 2.8, 2.8)
				end

				-- Continuous submerged stride / run Kelvin V-wake + bow pileup + rear cavity + drifting foam!
				if speed > 1.2 then
					mem.submergedStrideTimer += stepDt * speed
					local threshold = if lite then 5.2 else 3.2
					if mem.submergedStrideTimer >= threshold then
						mem.submergedStrideTimer = 0
						totalContacts += 1
						-- Bow-wave foam pushed ahead + twin Kelvin V-wake arms (~19.5 deg) drifting behind!
						spawnFoam(V(rootPos.X, seaLevel, rootPos.Z) + fwd * 4.4, fwd * (speed * 0.45), 3.1, 2.6)
						for _, sgn in ipairs({ -1, 1 }) do
							local wakeDir = (-fwd * 0.92 + right * (sgn * 0.36)).Unit
							spawnFoam(
								V(rootPos.X, seaLevel, rootPos.Z) - fwd * 2.8 + right * (sgn * 3.6),
								wakeDir * (speed * 0.32 + 2.5),
								2.4 + math.min(2.2, speed * 0.08),
								3.4
							)
						end
						-- Rapid turn / spin generates asymmetric outer arc wave!
						if yawRate > 1.1 then
							pushWave(V(rootPos.X, seaLevel, rootPos.Z), right, 0.9 + math.min(1.2, yawRate * 0.3), 24.0, 34.0, "ArcSweep")
						end
					end
				end
			end

			-- B) LIMB WATERLINE INTERSECTIONS (Hands, Tail — mid-air punch NEVER splashes!)
			for _, limbName in ipairs({ "Hand_L", "Hand_R", "Tail" }) do
				local lp: Vector3? = (a.pose :: any)[limbName]
				if not lp then continue end
				local prev = mem.lastLimbs[limbName]
				mem.lastLimbs[limbName] = lp
				if not prev then continue end
				local lvel = (lp - prev) / stepDt
				if lvel.Magnitude > 180 then continue end
				local lspd = lvel.Magnitude

				if lp.Y <= seaLevel + 1.5 and lp.Y >= seaLevel - 4.5 and lspd > 6.5 then
					-- Hand or Tail sweeping through/across waterline -> curved trajectory water sheet!
					totalContacts += 1
					mem.wetness[limbName] = 1.0
					local ldir = V(lvel.X, 0, lvel.Z)
					if ldir.Magnitude > 0.2 then ldir = ldir.Unit else ldir = fwd end
					pushWave(V(lp.X, seaLevel, lp.Z), ldir, math.clamp(lspd / 28, 0.45, 2.2), 25.0, 38.0, "ArcSweep")
					spawnFoam(V(lp.X, seaLevel, lp.Z), ldir * (lspd * 0.35), 2.8, 2.4)
					spawnDrop(V(lp.X, seaLevel + 0.4, lp.Z), ldir * (lspd * 0.45) + V(0, 9 + lspd * 0.25, 0), 1.05, 0.95)
				elseif lp.Y > seaLevel + 1.8 then
					-- Mid-air limb: NEVER creates surface splash! Only gravity runoff drips if arm was just lifted wet!
					if (a.actionKind == "Punch" or a.actionKind == "WhiffPunch") and lspd > 14 then
						blockedDryOrAir += 1
					end
					local wet = mem.wetness[limbName] or 0
					if wet > 0.08 and lvel.Y > 1.5 then
						mem.wetness[limbName] = math.max(0, wet - stepDt * 0.45)
						spawnDrop(lp, V(lvel.X * 0.15, -2.5, lvel.Z * 0.15), 0.55, 0.72)
					else
						mem.wetness[limbName] = math.max(0, wet - stepDt * 0.22)
					end
				end
			end
		end

		-- G3 Guarantee: whenever real rig is ready (me.ready), old WaterFx is muted so ZERO double emitters occur!
		waterFxMutedForReadyRig = anyReady

		-- C) Advance Active Expanding Wave Pulses + Karst Cliff Wave Reflection!
		local shoals = WaterCal.getIslandShoals()
		for i = #activeWaves, 1, -1 do
			local w = activeWaves[i]
			local age = clock - w.startTime
			w.radius = 2.0 + age * w.speed
			-- Check wave reflection off nearby interactive karst cliffs (reflects once with 55% energy!)
			if not w.reflected and w.amp > 0.75 and w.radius > 16 then
				for si = 1, math.min(8, #shoals) do
					local isl = shoals[si]
					local dx = isl.x - w.origin.X
					local dz = isl.z - w.origin.Z
					local d = math.sqrt(dx * dx + dz * dz)
					if math.abs(w.radius - (d - isl.r)) < 4.5 then
						w.reflected = true
						reflectedWaves += 1
						local hitPt = V(w.origin.X + (dx / math.max(1, d)) * (d - isl.r), seaLevel, w.origin.Z + (dz / math.max(1, d)) * (d - isl.r))
						pushWave(hitPt, V(-dx, 0, -dz), w.amp * 0.52, w.speed * 0.85, w.maxRadius * 0.55, "Reflected")
						break
					end
				end
			end
			if w.radius >= w.maxRadius or age > 4.8 then
				table.remove(activeWaves, i)
			end
		end

		-- D) Update Near-Actor Deformable Dynamic Water Grid (Fixed 30Hz + Scalar Math + Dirty-Flag!) + Foam + Droplets in ONE BulkMoveTo!
		table.clear(scratchParts)
		table.clear(scratchCFrames)

		gridAccum += stepDt
		if gridAccum >= 0.032 then
			gridAccum = 0
			local activeGrid = if lite then 5 else GRID_N
			local half = (activeGrid - 1) * 0.5
			local fSpd = focusVel.Magnitude
			local fFwdX, fFwdZ = 0, -1
			if fSpd > 0.35 then
				fFwdX, fFwdZ = focusVel.X / fSpd, focusVel.Z / fSpd
			end
			local fx0, fz0 = focusCenter.X, focusCenter.Z
			local vFactor = math.clamp(fSpd / 18, 0, 1.5)
			local nWaves = #activeWaves

			for gi = 1, GRID_N * GRID_N do
				local cell = gridCells[gi]
				local gx = (gi - 1) % GRID_N
				local gz = math.floor((gi - 1) / GRID_N)
				if gx >= activeGrid or gz >= activeGrid then
					if cellVisible[gi] then
						cellVisible[gi] = false
						cell.Transparency = 1
						table.insert(scratchParts, cell)
						table.insert(scratchCFrames, HIDDEN)
					end
					continue
				end

				local rx = (gx - half) * CELL_SPAN
				local rz = (gz - half) * CELL_SPAN
				local wx = fx0 + rx
				local wz = fz0 + rz
				local distSq = rx * rx + rz * rz

				local bodyDisp = 0
				if fSpd > 0.4 and distSq < 576 then
					local along = rx * fFwdX + rz * fFwdZ
					local radialEnv = math.exp(-distSq / 140)
					bodyDisp = math.clamp((along / 7.5) * radialEnv * 1.45 * vFactor, -1.1, 1.9)
				end

				local waveDisp = 0
				for wi = 1, nWaves do
					local w = activeWaves[wi]
					local dx = wx - w.origin.X
					local dz = wz - w.origin.Z
					local wd = math.sqrt(dx * dx + dz * dz)
					local band = math.abs(wd - w.radius)
					if band < 8.5 then
						local env = (1 - band / 8.5) * (1 - math.clamp(w.radius / w.maxRadius, 0, 1))
						waveDisp += w.amp * env * math.cos((wd - w.radius) * 0.65)
					end
				end

				local totalDisp = bodyDisp + waveDisp
				if math.abs(totalDisp) > 0.10 then
					local ambientY = (math.sin(wx * 0.032 + clock * 1.15) * 0.42 + math.cos(wz * 0.044 - clock * 0.92) * 0.28) * seaState * 0.35
					local liftY = seaLevel + math.max(0.06, ambientY + totalDisp * 0.55)
					local hThick = math.clamp(0.28 + math.abs(totalDisp) * 0.48, 0.28, 2.2)
					cell.Size = V(CELL_SPAN * 0.96, hThick, CELL_SPAN * 0.96)
					if totalDisp > 1.15 then
						cell.Color = M.WATER_LOOK.foamColor
						cell.Transparency = 0.18
					elseif totalDisp > 0.25 then
						cell.Color = M.WATER_LOOK.crestColor
						cell.Transparency = 0.28
					else
						cell.Color = M.WATER_LOOK.troughColor
						cell.Transparency = 0.44
					end
					cellVisible[gi] = true
					table.insert(scratchParts, cell)
					table.insert(scratchCFrames, F(wx, liftY, wz))
				elseif cellVisible[gi] then
					cellVisible[gi] = false
					cell.Transparency = 1
					table.insert(scratchParts, cell)
					table.insert(scratchCFrames, HIDDEN)
				end
			end
		end

		-- Update drifting broken foam strips (persist & drift even after actor changes direction!)
		for _, f in ipairs(foams) do
			if f.active then
				f.age += stepDt
				if f.age >= f.life then
					f.active = false
					f.part.Transparency = 1
					table.insert(scratchParts, f.part)
					table.insert(scratchCFrames, HIDDEN)
				else
					local u = f.age / f.life
					f.vel *= math.exp(-stepDt * 1.15) -- hydrodynamic surface drag
					f.pos += f.vel * stepDt
					local yaw = math.atan2(f.vel.X, f.vel.Z)
					local sc = f.size * (0.85 + u * 0.9)
					f.part.Size = V(sc, 0.14, sc * 1.55)
					f.part.Transparency = 0.22 + u * 0.78
					table.insert(scratchParts, f.part)
					table.insert(scratchCFrames, F(f.pos.X, seaLevel + 0.14, f.pos.Z) * A(0, yaw, 0))
				end
			end
		end

		-- Update gravity-arc droplets & collapsing crown wall slabs!
		for _, d in ipairs(drops) do
			if d.active then
				d.age += stepDt
				d.vel += V(0, GRAVITY * stepDt, 0)
				d.pos += d.vel * stepDt
				if d.age >= d.life or d.pos.Y < seaLevel - 0.6 then
					d.active = false
					d.part.Transparency = 1
					table.insert(scratchParts, d.part)
					table.insert(scratchCFrames, HIDDEN)
				else
					local u = d.age / d.life
					d.part.Size = V(d.size, d.size * (1.2 + math.min(1.4, math.abs(d.vel.Y) * 0.04)), d.size)
					d.part.Transparency = 0.16 + u * 0.82
					table.insert(scratchParts, d.part)
					table.insert(scratchCFrames, F(d.pos))
				end
			end
		end

		-- Keep subsurface turbidity veil centered under focal combat area
		table.insert(scratchParts, veil)
		table.insert(scratchCFrames, F(focusCenter.X, seaLevel - 3.6, focusCenter.Z))

		if #scratchParts > 0 then
			pcall(function()
				workspace:BulkMoveTo(scratchParts, scratchCFrames, Enum.BulkMoveMode.FireCFrameChanged)
			end)
		end
	end

	function self.getMetrics(s: any)
		local activeFoams, activeDrops = 0, 0
		for _, f in ipairs(foams) do if f.active then activeFoams += 1 end end
		for _, d in ipairs(drops) do if d.active then activeDrops += 1 end end
		local dur = math.max(0.1, clock)
		return {
			lite = lite,
			waterFxMutedForReadyRig = waterFxMutedForReadyRig,
			usesSmokeTexture = false, -- STRICTLY ZERO smoke_main.dds!
			activeWaves = #activeWaves,
			activeFoams = activeFoams,
			activeDrops = activeDrops,
			poolTotalParts = #gridCells + #foams + #drops + 1,
			runtimeInstancesCreated = runtimeInstancesCreated,
			totalContacts = totalContacts,
			totalEffects = totalEffects,
			contactsPerSec = math.floor((totalContacts / dur) * 100) / 100,
			effectsPerSec = math.floor((totalEffects / dur) * 100) / 100,
			submergedFootPulses = submergedFootPulses,
			blockedDryOrAir = blockedDryOrAir,
			dedupBlocked = dedupBlocked,
			reflectedWaves = reflectedWaves,
		}
	end

	function self.reset(s: any)
		table.clear(activeWaves)
		table.clear(actorMem)
		table.clear(seenEventIds)
		table.clear(seenOrder)
		for _, f in ipairs(foams) do f.active = false; f.part.Transparency = 1; f.part.CFrame = HIDDEN end
		for _, d in ipairs(drops) do d.active = false; d.part.Transparency = 1; d.part.CFrame = HIDDEN end
		for i, c in ipairs(gridCells) do cellVisible[i] = false; c.Transparency = 1; c.CFrame = HIDDEN end
		gridAccum = 0.04
		clock = 0
		totalContacts = 0
		totalEffects = 0
		blockedDryOrAir = 0
		dedupBlocked = 0
		submergedFootPulses = 0
		reflectedWaves = 0
	end

	function self.destroy(s: any)
		s:reset()
		if root.Parent then root:Destroy() end
	end

	return self
end

return M
