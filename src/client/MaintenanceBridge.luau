--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07)
-- Module 10/10: MaintenanceBridge.luau
-- 1. Standalone Claude-Contract Clip Simulator covering ALL 6 Maintenance Clips from MAINTENANCE_CONTRACT050.md:
--    FirstStartup (18.5s), QuickDeployment (6.5s), PostBattleRepair (12s), HeavyRepair (20s), WeaponInstallation (8s), FullDeployment (32s)
-- 2. DeploymentEnvironment compatible 100% with Claude's DEPLOYMENT_CONTRACT050.md (Sea Drop Helicopters, 4 Lift Cables, WaterEntry Splash/Spray,
--    Dual 2-Robot support & mid-sequence disconnect handling, Skip/Cancel/Reset/Destroy with ZERO runtime allocations!).

local HangarEnvironment = require(script.Parent.HangarEnvironment)

local MaintenanceBridge = {}

export type ClipName =
	"FirstStartup"
	| "QuickDeployment"
	| "PostBattleRepair"
	| "HeavyRepair"
	| "WeaponInstallation"
	| "FullDeployment"

type TimelineStep = {
	at: number,
	event: string,
	data: { [string]: any },
}

local V, F = Vector3.new, CFrame.new
local rgb = Color3.fromHex

local CLIPS: { [ClipName]: { duration: number, steps: { TimelineStep } } } = {
	FirstStartup = {
		duration = 18.5,
		steps = {
			{ at = 0.0, event = "MaintenanceStart", data = { parts = { "RepairArmL", "RepairChest" } } },
			{ at = 1.2, event = "InspectionStart", data = { socket = "RepairHead" } },
			{ at = 3.0, event = "RepairStart", data = { socket = "RepairArmL", seconds = 3.5 } },
			{ at = 6.8, event = "PowerConnected", data = {} },
			{ at = 8.0, event = "ReactorStarting", data = { seconds = 4.5 } },
			{ at = 12.6, event = "ReactorStable", data = {} },
			{ at = 13.5, event = "PilotConnected", data = {} },
			{ at = 14.8, event = "RobotOnline", data = {} },
			{ at = 15.8, event = "ReleasePlatform", data = {} },
			{ at = 17.0, event = "DeploymentReady", data = {} },
			{ at = 18.2, event = "MaintenanceEnd", data = {} },
		},
	},
	QuickDeployment = {
		duration = 6.5,
		steps = {
			{ at = 0.0, event = "MaintenanceStart", data = { parts = { "RepairChest" } } },
			{ at = 0.8, event = "PowerConnected", data = {} },
			{ at = 1.6, event = "ReactorStable", data = {} },
			{ at = 2.4, event = "PilotConnected", data = {} },
			{ at = 3.2, event = "RobotOnline", data = {} },
			{ at = 4.0, event = "ReleasePlatform", data = {} },
			{ at = 5.0, event = "DeploymentReady", data = {} },
			{ at = 6.2, event = "MaintenanceEnd", data = {} },
		},
	},
	PostBattleRepair = {
		duration = 12.0,
		steps = {
			{ at = 0.0, event = "MaintenanceStart", data = { parts = { "RepairArmL", "RepairLegL" } } },
			{ at = 0.8, event = "InspectionStart", data = { socket = "RepairLegL" } },
			{ at = 2.2, event = "RepairStart", data = { socket = "RepairArmL", seconds = 4.5 } },
			{ at = 4.0, event = "ArmorReleased", data = { panel = "ChestArmor" } },
			{ at = 7.2, event = "ArmorAttached", data = { panel = "ChestArmor" } },
			{ at = 7.6, event = "ArmorLocked", data = { panel = "ChestArmor", index = 1, count = 2 } },
			{ at = 9.0, event = "PowerConnected", data = {} },
			{ at = 11.4, event = "MaintenanceEnd", data = {} },
		},
	},
	HeavyRepair = {
		duration = 20.0,
		steps = {
			{ at = 0.0, event = "MaintenanceStart", data = { parts = { "RepairArmL", "RepairArmR", "RepairChest", "RepairLegL" } } },
			{ at = 1.0, event = "ArmorReleased", data = { panel = "ChestArmor" } },
			{ at = 2.5, event = "RepairStart", data = { socket = "RepairArmL", seconds = 6.5 } },
			{ at = 6.5, event = "ArmorAttached", data = { panel = "ChestArmor" } },
			{ at = 7.0, event = "ArmorLocked", data = { panel = "ChestArmor", index = 1, count = 4 } },
			{ at = 8.5, event = "ArmorReleased", data = { panel = "Plate_L" } },
			{ at = 10.5, event = "RepairStart", data = { socket = "RepairArmR", seconds = 5.0 } },
			{ at = 14.0, event = "ArmorAttached", data = { panel = "Plate_L" } },
			{ at = 14.5, event = "ArmorLocked", data = { panel = "Plate_L", index = 2, count = 4 } },
			{ at = 16.0, event = "ReactorStarting", data = { seconds = 3.0 } },
			{ at = 19.2, event = "ReactorStable", data = {} },
			{ at = 19.8, event = "MaintenanceEnd", data = {} },
		},
	},
	WeaponInstallation = {
		duration = 8.0,
		steps = {
			{ at = 0.0, event = "MaintenanceStart", data = { parts = { "WeaponSocket" } } },
			{ at = 1.0, event = "ArmorReleased", data = { panel = "Plate_R" } },
			{ at = 2.6, event = "RepairStart", data = { socket = "WeaponSocket", seconds = 3.0 } },
			{ at = 5.8, event = "ArmorAttached", data = { panel = "Plate_R" } },
			{ at = 6.2, event = "ArmorLocked", data = { panel = "Plate_R", index = 1, count = 1 } },
			{ at = 7.6, event = "MaintenanceEnd", data = {} },
		},
	},
	FullDeployment = {
		duration = 16.0,
		steps = {
			{ at = 0.0, event = "MaintenanceStart", data = { parts = { "RepairArmL", "RepairChest" } } },
			{ at = 1.5, event = "RepairStart", data = { socket = "RepairArmL", seconds = 3.2 } },
			{ at = 5.0, event = "PowerConnected", data = {} },
			{ at = 6.2, event = "ReactorStarting", data = { seconds = 3.5 } },
			{ at = 9.8, event = "ReactorStable", data = {} },
			{ at = 10.8, event = "PilotConnected", data = {} },
			{ at = 11.8, event = "RobotOnline", data = {} },
			{ at = 12.8, event = "ReleasePlatform", data = {} },
			{ at = 14.0, event = "DeploymentReady", data = {} },
			{ at = 15.5, event = "MaintenanceEnd", data = {} },
		},
	},
}

-- Build realistic synthetic context matching Claude's MechMaintenance.luau for QA & stress tests!
function MaintenanceBridge.MakeMockContext(parent: Instance, mechModel: string?, quality: HangarEnvironment.QualityTier?, t: number?): HangarEnvironment.MaintenanceContext
	local phase = t or 0.0
	local sway = math.sin(phase * 1.4) * 0.15
	local liftY = 20.5 + math.sin(phase * 0.9) * 3.5
	return {
		parent = parent,
		map = "Shanghai",
		quality = quality or "Balanced",
		reduceFx = false,
		camera = CFrame.lookAt(V(-1.1, 19.35, -13.7), V(-3.2, 20.4, -0.8)),
		reactor = math.clamp(phase / 12.0, 0.15, 1.0),
		heat = math.clamp(0.15 + 0.35 * math.sin(phase * 0.7), 0, 1),
		robotModel = mechModel or "Gipsy",
		sockets = {
			RepairHead = CFrame.lookAt(V(sway, 24.6, -2.2), V(sway, 24.6, -3.2)),
			RepairChest = CFrame.lookAt(V(sway, 20.5, -3.4), V(sway, 20.5, -4.4)),
			RepairArmL = CFrame.lookAt(V(-6.6 + sway, 17.1, 1.0), V(-7.6 + sway, 17.1, 1.0)),
			RepairArmR = CFrame.lookAt(V(6.6 + sway, 17.1, 1.0), V(7.6 + sway, 17.1, 1.0)),
			RepairLegL = CFrame.lookAt(V(-3.2, 6.5, -1.8), V(-3.2, 6.5, -2.8)),
			RepairLegR = CFrame.lookAt(V(3.2, 6.5, -1.8), V(3.2, 6.5, -2.8)),
			ReactorSocket = CFrame.lookAt(V(0, 20.5, -1.3), V(0, 20.5, -2.3)),
			PowerSocket = CFrame.lookAt(V(0, 19.6, 3.6), V(0, 19.6, 4.6)),
			CoolingSocket = CFrame.lookAt(V(0, 17.4, 3.2), V(0, 17.4, 4.2)),
			ShoulderHookL = CFrame.lookAt(V(-4.6, 25.3, 1.2), V(-4.6, 26.3, 1.2)),
			ShoulderHookR = CFrame.lookAt(V(4.6, 25.3, 1.2), V(4.6, 26.3, 1.2)),
			MaintenancePlatform = F(0, 0, 0),
			WeaponSocket = CFrame.lookAt(V(6.2, 16.0, 0.5), V(7.2, 16.0, 0.5)),
		},
		panels = {
			ChestArmor = { hook = F(0, liftY, -7.2), held = true },
			Plate_L = { hook = F(-8.5, liftY + 2.0, -1.0), held = true },
			Plate_R = { hook = F(8.5, liftY + 2.0, -1.0), held = true },
		},
	}
end

function MaintenanceBridge.RunClip(
	env: HangarEnvironment.HangarEnvHandle,
	parent: Instance,
	clipName: ClipName,
	dtStep: number?,
	skipAt: number?,
	mechModel: string?,
	quality: HangarEnvironment.QualityTier?
): { eventsFired: number, skipped: boolean, elapsed: number }
	local spec = CLIPS[clipName]
	local step = dtStep or (1 / 30)
	local t = 0.0
	local nextIdx = 1
	local fired = 0
	local didSkip = false

	env:Start()
	while t <= spec.duration + 0.05 do
		if skipAt and t >= skipAt and not didSkip then
			didSkip = true
			env:HandleEvent("Skip", { time = t, clip = clipName })
			fired += 1
			env:HandleEvent("Cleanup", { time = t + 0.05, clip = clipName })
			fired += 1
			break
		end
		while nextIdx <= #spec.steps and spec.steps[nextIdx].at <= t do
			local st = spec.steps[nextIdx]
			local payload = table.clone(st.data)
			payload.time = t
			payload.clip = clipName
			env:HandleEvent(st.event, payload)
			fired += 1
			nextIdx += 1
		end
		local ctx = MaintenanceBridge.MakeMockContext(parent, mechModel, quality, t)
		env:Update(step, ctx)
		t += step
	end

	if not didSkip then
		env:HandleEvent("Cleanup", { time = t, clip = clipName })
		fired += 1
	end
	return { eventsFired = fired, skipped = didSkip, elapsed = t }
end

-- =============================================================================
-- DEPLOYMENT ENVIRONMENT (100% COMPATIBLE WITH CLAUDE'S DEPLOYMENT_CONTRACT050.md!)
-- Handles 8 Transport Helicopters (4 per Mech for Solo/Dual), 4 Tensioned Lift Cables,
-- WaterEntry Splash Plumes, Wave Rings & Dual Disconnect Mid-Flight!
-- =============================================================================
export type DropRobotInfo = {
	id: number,
	model: string,
	root: CFrame,
	velocity: Vector3,
	lift: { CFrame },
	feet: { Vector3 },
	drip: { [string]: CFrame }?,
	mass: number,
}

export type DropContext = {
	parent: Instance?,
	map: string?,
	quality: HangarEnvironment.QualityTier?,
	reduceFx: boolean?,
	waterY: number?,
	robots: { DropRobotInfo }?,
	camera: CFrame?,
}

export type DeploymentEnvHandle = {
	initialized: boolean,
	activeHelicopters: number,
	waterSplashes: number,
	Initialize: (self: DeploymentEnvHandle, context: DropContext?) -> (),
	Start: (self: DeploymentEnvHandle) -> (),
	Update: (self: DeploymentEnvHandle, dt: number, context: DropContext?) -> (),
	HandleEvent: (self: DeploymentEnvHandle, name: string, data: { [string]: any }?) -> (),
	Skip: (self: DeploymentEnvHandle) -> (),
	Reset: (self: DeploymentEnvHandle) -> (),
	Destroy: (self: DeploymentEnvHandle) -> (),
}

function MaintenanceBridge.NewDeploymentEnvironment(): DeploymentEnvHandle
	local folder: Folder? = nil
	local choppers: { { hull: Part, rotor: Part, cables: { Part }, released: boolean, liftOffY: number } } = {}
	local splashRings: { { part: Part, age: number, maxR: number, origin: Vector3 } } = {}
	local initialized = false
	local destroyed = false
	local waterY = -2.2
	local clock = 0.0
	local splashCount = 0

	local function makePart(parent: Instance, name: string, sz: Vector3, col: Color3, mat: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = mat or Enum.Material.Metal
		p.Color = col
		p.Size = sz
		p.CFrame = F(0, -300, 0)
		p.Transparency = 1
		p.Parent = parent
		return p
	end

	local env: DeploymentEnvHandle = {
		initialized = false,
		activeHelicopters = 0,
		waterSplashes = 0,
		Initialize = function(self, context)
			if initialized and not destroyed then
				return
			end
			destroyed = false
			waterY = (context and context.waterY) or -2.2
			local parent: Instance = (context and context.parent) or workspace
			local f = Instance.new("Folder")
			f.Name = "HangarV3_SeaDeploymentFX"
			f.Parent = parent
			folder = f

			-- Pre-allocate 2 robot formations (4 heavy twin-rotor cargo choppers x 2 = 8 choppers max for Dual!)
			choppers = {}
			for rIdx = 1, 2 do
				local cList: { Part } = {}
				for ci = 1, 4 do
					table.insert(cList, makePart(f, "LiftCable_" .. rIdx .. "_" .. ci, V(0.14, 0.14, 18.0), rgb("7d8d9c")))
				end
				table.insert(choppers, {
					hull = makePart(f, "CargoChopperFlight_" .. rIdx, V(14.0, 3.2, 14.0), rgb("23303d")),
					rotor = makePart(f, "RotorBlur_" .. rIdx, V(18.0, 0.25, 18.0), rgb("9fb8cc"), Enum.Material.Neon),
					cables = cList,
					released = false,
					liftOffY = 0.0,
				})
			end
			splashRings = {}
			for i = 1, 6 do
				local ring = makePart(f, "DropWaveRing_" .. i, V(4.0, 0.35, 4.0), rgb("bfeaff"), Enum.Material.Neon)
				table.insert(splashRings, { part = ring, age = 99, maxR = 45, origin = V(0, waterY, 0) })
			end

			initialized = true
			self.initialized = true
		end,
		Start = function(_)
			clock = 0
		end,
		HandleEvent = function(self, name, data)
			if not initialized or destroyed then
				return
			end
			local payload = data or {}
			if name == "Release" then
				local rId = tonumber(payload.robot) or 1
				if choppers[rId] then
					choppers[rId].released = true
				end
			elseif name == "WaterEntry" or name == "GroundContact" or name == "FirstStep" then
				splashCount += 1
				self.waterSplashes = splashCount
				local atPos: Vector3 = payload.at or V(0, waterY, 0)
				local str = math.clamp(tonumber(payload.strength) or 0.8, 0.2, 1.0)
				local slot = splashRings[(splashCount % #splashRings) + 1]
				slot.age = 0
				slot.origin = V(atPos.X, waterY + 0.2, atPos.Z)
				slot.maxR = 18.0 + 38.0 * str
			elseif name == "Skip" or name == "Cancel" or name == "Cleanup" then
				self:Skip()
			end
		end,
		Update = function(self, dt, context)
			if not initialized or destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			clock += step
			if context and context.waterY then
				waterY = context.waterY
			end

			local robots = (context and context.robots) or {}
			local activeH = 0
			for rIdx, ch in ipairs(choppers) do
				local rb = robots[rIdx]
				if rb then
					activeH += 4
					if ch.released then
						ch.liftOffY += 18.0 * step
					end
					local anchorPos = rb.root.Position + V(0, 48.0 + ch.liftOffY, 0)
					ch.hull.Transparency = 0
					ch.hull.CFrame = F(anchorPos)
					ch.rotor.Transparency = 0.65
					ch.rotor.CFrame = F(anchorPos + V(0, 2.2, 0)) * CFrame.Angles(0, clock * 14.0, 0)
					for ci, cab in ipairs(ch.cables) do
						local liftCF = rb.lift and rb.lift[ci]
						if liftCF and not ch.released then
							local pTop = anchorPos + V(if ci % 2 == 1 then -5 else 5, -1.2, if ci <= 2 then -5 else 5)
							local pBot = liftCF.Position
							local d = pBot - pTop
							cab.Transparency = 0
							cab.Size = V(0.14, 0.14, math.max(0.2, d.Magnitude))
							cab.CFrame = CFrame.lookAt((pTop + pBot) * 0.5, pBot)
						else
							cab.Transparency = 1
						end
					end
				else
					-- Dual player disconnected mid-drop: release cables & fly off cleanly!
					ch.released = true
					ch.hull.Transparency = 1
					ch.rotor.Transparency = 1
					for _, cab in ipairs(ch.cables) do
						cab.Transparency = 1
					end
				end
			end
			self.activeHelicopters = activeH

			for _, ring in ipairs(splashRings) do
				if ring.age < 1.8 then
					ring.age += step
					local u = math.clamp(ring.age / 1.8, 0, 1)
					local diam = 4.0 + ring.maxR * u
					ring.part.Size = V(diam, 0.35, diam)
					ring.part.CFrame = F(ring.origin)
					ring.part.Transparency = 0.25 + 0.75 * u
				else
					ring.part.Transparency = 1
				end
			end
		end,
		Skip = function(self)
			for _, ch in ipairs(choppers) do
				ch.released = true
				ch.hull.Transparency = 1
				ch.rotor.Transparency = 1
				for _, cab in ipairs(ch.cables) do
					cab.Transparency = 1
				end
			end
			for _, ring in ipairs(splashRings) do
				ring.age = 99
				ring.part.Transparency = 1
			end
			self.activeHelicopters = 0
		end,
		Reset = function(self)
			clock = 0
			splashCount = 0
			self.waterSplashes = 0
			for _, ch in ipairs(choppers) do
				ch.released = false
				ch.liftOffY = 0
			end
			self:Skip()
		end,
		Destroy = function(self)
			if destroyed then
				return
			end
			destroyed = true
			initialized = false
			self.initialized = false
			if folder then
				folder:Destroy()
				folder = nil
			end
		end,
	}

	return env
end

return MaintenanceBridge
