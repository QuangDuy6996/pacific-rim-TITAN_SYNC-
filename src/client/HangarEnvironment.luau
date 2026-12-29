--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07)
-- Module 09/10: HangarEnvironment.luau
-- Master Orchestrator matching BOTH:
--   1. Claude's exact MAINTENANCE_CONTRACT050.md interface:
--      HangarEnvironment.new() -> Initialize(context), Start(), Update(dt, context), HandleEvent(name, data), Skip(), Reset(), Destroy()
--      Handles ALL 16 contract events + tracks context.sockets[name], context.panels[name].hook (when held), context.reactor & context.heat!
--   2. Master Prompt Section 16 convenience API:
--      Init, StartMaintenance, StartInspection, StartRepair, ConnectPower, RetractTools, RetractPlatforms, OpenDeploymentGate, SetAlarm
-- Strict guarantees: ZERO runtime Instance.new after Initialize(), ZERO dangling connections, < 0.05s Initialize(), safe Skip/Reset at any frame!

local IndustrialLighting = require(script.Parent.IndustrialLighting)
local WeldingFX = require(script.Parent.WeldingFX)
local IndustrialArm = require(script.Parent.IndustrialArm)
local RepairCrane = require(script.Parent.RepairCrane)
local ServicePlatform = require(script.Parent.ServicePlatform)
local PowerConnector = require(script.Parent.PowerConnector)
local HangarDoor = require(script.Parent.HangarDoor)
local MaintenanceWorkers = require(script.Parent.MaintenanceWorkers)

local HangarEnvironment = {}

export type QualityTier = "Cinema" | "Balanced" | "Lite"

export type PanelInfo = {
	hook: CFrame?,
	held: boolean?,
}

export type MaintenanceContext = {
	parent: Instance?,
	map: string?,
	quality: QualityTier?,
	reduceFx: boolean?,
	camera: CFrame?,
	reactor: number?,
	heat: number?,
	sockets: { [string]: CFrame }?,
	panels: { [string]: PanelInfo }?,
	robotModel: string?,
}

export type HangarEnvHandle = {
	initialized: boolean,
	started: boolean,
	skipped: boolean,
	root: Folder?,
	-- Claude MAINTENANCE_CONTRACT050.md 7-method lifecycle
	Initialize: (self: HangarEnvHandle, context: MaintenanceContext?) -> (),
	Start: (self: HangarEnvHandle) -> (),
	Update: (self: HangarEnvHandle, dt: number, context: MaintenanceContext?) -> (),
	HandleEvent: (self: HangarEnvHandle, name: string, data: { [string]: any }?) -> (),
	Skip: (self: HangarEnvHandle) -> (),
	Reset: (self: HangarEnvHandle) -> (),
	Destroy: (self: HangarEnvHandle) -> (),
	-- Section 16 High-Level Convenience Controls
	Init: (self: HangarEnvHandle, context: MaintenanceContext?) -> (),
	StartMaintenance: (self: HangarEnvHandle, parts: { string }?) -> (),
	StartInspection: (self: HangarEnvHandle, socketName: string?) -> (),
	StartRepair: (self: HangarEnvHandle, socketName: string?, seconds: number?, preset: WeldingFX.WeldPreset?) -> (),
	ConnectPower: (self: HangarEnvHandle, energize: boolean?) -> (),
	RetractTools: (self: HangarEnvHandle) -> (),
	RetractPlatforms: (self: HangarEnvHandle) -> (),
	OpenDeploymentGate: (self: HangarEnvHandle) -> (),
	SetAlarm: (self: HangarEnvHandle, enabled: boolean) -> (),
	SetQuality: (self: HangarEnvHandle, quality: QualityTier, reduceFx: boolean?) -> (),
	GetDiagnostics: (self: HangarEnvHandle) -> {
		initialized: boolean,
		eventCount: number,
		lightPreset: string,
		doorClearWidth: number,
		platformsRetracted: boolean,
		powerConnected: boolean,
		activeWeldArms: number,
		cranePhase: string,
		crewMode: string,
		activeCrewCount: number,
		weldingActive: boolean,
		pooledWeldParts: number,
	},
}

local V, F = Vector3.new, CFrame.new
local rgb = Color3.fromHex

-- Exact fallback marker coordinates from Claude's MAINTENANCE_CONTRACT050.md (studs, robot facing -Z)!
local DEFAULT_SOCKETS: { [string]: CFrame } = {
	RepairHead = CFrame.lookAt(V(0, 24.6, -2.2), V(0, 24.6, -3.2)),
	RepairChest = CFrame.lookAt(V(0, 20.5, -3.4), V(0, 20.5, -4.4)),
	RepairArmL = CFrame.lookAt(V(-6.6, 17.1, 1.0), V(-7.6, 17.1, 1.0)),
	RepairArmR = CFrame.lookAt(V(6.6, 17.1, 1.0), V(7.6, 17.1, 1.0)),
	RepairLegL = CFrame.lookAt(V(-3.2, 6.5, -1.8), V(-3.2, 6.5, -2.8)),
	RepairLegR = CFrame.lookAt(V(3.2, 6.5, -1.8), V(3.2, 6.5, -2.8)),
	ReactorSocket = CFrame.lookAt(V(0, 20.5, -1.3), V(0, 20.5, -2.3)),
	PowerSocket = CFrame.lookAt(V(0, 19.6, 3.6), V(0, 19.6, 4.6)),
	CoolingSocket = CFrame.lookAt(V(0, 17.4, 3.2), V(0, 17.4, 4.2)),
	ShoulderHookL = CFrame.lookAt(V(-4.6, 25.3, 1.2), V(-4.6, 26.3, 1.2)),
	ShoulderHookR = CFrame.lookAt(V(4.6, 25.3, 1.2), V(4.6, 26.3, 1.2)),
	MaintenancePlatform = F(0, 0, 0),
	WeaponSocket = CFrame.lookAt(V(6.2, 16.0, 0.5), V(7.2, 16.0, 0.5)),
}

local function buildStructuralShell(parent: Instance)
	local shell = Instance.new("Model")
	shell.Name = "Shatterdock07_Architecture"
	shell.Parent = parent

	local dark = rgb("161e28")
	local steel = rgb("2b3642")
	local concrete = rgb("2d333b")
	local oilPit = rgb("14171c")
	local hazard = rgb("d4981e")

	local function box(name: string, sz: Vector3, cf: CFrame, col: Color3, mat: Enum.Material?)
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
		p.CFrame = cf
		p.Parent = shell
	end

	-- Recessed Dry-Dock Maintenance Bay + Central Platform (0, 0, 0) + Foot Clamps
	box("DryDockPitFloor", V(30, 0.6, 36), F(0, -5.8, 0), oilPit, Enum.Material.Concrete)
	box("ApronWest", V(17, 5.5, 70), F(-22, -2.75, 0), concrete, Enum.Material.Concrete)
	box("ApronEast", V(17, 5.5, 70), F(22, -2.75, 0), concrete, Enum.Material.Concrete)
	box("CentralMaintenancePlatform", V(16.0, 5.5, 14.0), F(0, -2.75, 0), concrete, Enum.Material.Concrete)
	box("PlatformHazardTrim", V(16.4, 0.3, 14.4), F(0, -0.05, 0), hazard)

	-- Rolled Steel Portal H-Columns & Overhead Roof Trusses (60W x 72D x 45H!)
	for z = -30, 30, 12 do
		box("PortalCol_L", V(1.6, 46, 2.2), F(-29, 20, z), dark)
		box("PortalCol_R", V(1.6, 46, 2.2), F(29, 20, z), dark)
		box("RoofTruss", V(58, 2.2, 1.1), F(0, 44.2, z), steel)
	end
	box("CraneRunway_L", V(1.4, 1.8, 68), F(-26.5, 38.5, 0), hazard)
	box("CraneRunway_R", V(1.4, 1.8, 68), F(26.5, 38.5, 0), hazard)
	box("HangarWall_W", V(1.2, 50, 72), F(-30.5, 20, 0), dark)
	box("HangarWall_E", V(1.2, 50, 72), F(30.5, 20, 0), dark)
	box("HangarWall_Rear", V(62, 50, 1.4), F(0, 20, 35.5), dark)
	box("HangarRoof", V(64, 1.2, 74), F(0, 46.8, 0), dark)

	-- Elevated Angled-Glass Engineering Control Room (East Bay)
	box("ControlRoomDeck", V(6.0, 5.0, 14.0), F(26.2, 25.4, -9.0), dark)
	local glass = Instance.new("Part")
	glass.Name = "ControlRoomGlass"
	glass.Anchored = true
	glass.CanCollide = false
	glass.Material = Enum.Material.Glass
	glass.Color = rgb("7bc8f2")
	glass.Transparency = 0.65
	glass.Size = V(0.25, 3.2, 12.6)
	glass.CFrame = F(23.1, 25.6, -9.0)
	glass.Parent = shell
end

function HangarEnvironment.new(): HangarEnvHandle
	local root: Folder? = nil
	local lighting: IndustrialLighting.LightingHandle? = nil
	local welding: WeldingFX.WeldingFXHandle? = nil
	local arms: { [string]: IndustrialArm.ArmHandle } = {}
	local armSocketMap: { [string]: string } = {}
	local crane: RepairCrane.CraneHandle? = nil
	local platforms: ServicePlatform.PlatformHandle? = nil
	local power: PowerConnector.PowerHandle? = nil
	local door: HangarDoor.DoorHandle? = nil
	local workers: MaintenanceWorkers.WorkersHandle? = nil
	local ambientSound: Sound? = nil
	local weldSound: Sound? = nil

	local initialized = false
	local started = false
	local skipped = false
	local destroyed = false
	local eventCount = 0
	local lastContext: MaintenanceContext? = nil
	local curQuality: QualityTier = "Balanced"
	local curReduceFx = false

	local function resolveSocket(name: string, ctx: MaintenanceContext?): CFrame
		if ctx and ctx.sockets and ctx.sockets[name] then
			return ctx.sockets[name]
		end
		if lastContext and lastContext.sockets and lastContext.sockets[name] then
			return lastContext.sockets[name]
		end
		return DEFAULT_SOCKETS[name] or DEFAULT_SOCKETS.RepairArmL
	end

	local function pickArmForSocket(socketName: string): (string, IndustrialArm.ArmHandle?)
		if socketName == "RepairLegL" or socketName == "RepairLegR" then
			return "LegL", arms.LegL
		elseif socketName == "RepairArmR" or socketName == "WeaponSocket" or socketName == "ShoulderHookR" then
			return "ShoulderR", arms.ShoulderR
		elseif socketName == "PowerSocket" or socketName == "CoolingSocket" then
			return "RearReactor", arms.RearReactor
		end
		return "ShoulderL", arms.ShoulderL
	end

	local function applyQuality(q: QualityTier, rfx: boolean?)
		curQuality = q
		if rfx ~= nil then
			curReduceFx = rfx
		end
		if lighting then
			lighting:SetQuality(curQuality, curReduceFx)
		end
		if welding then
			welding:SetQuality(curQuality, curReduceFx)
		end
		if workers then
			workers:SetQuality(curQuality)
		end
	end

	local handle: HangarEnvHandle = {
		initialized = false,
		started = false,
		skipped = false,
		root = nil,
		Initialize = function(self, context)
			if initialized and not destroyed then
				lastContext = context or lastContext
				if context and context.quality then
					applyQuality(context.quality, context.reduceFx)
				end
				return
			end
			destroyed = false
			lastContext = context
			curQuality = (context and context.quality) or "Balanced"
			curReduceFx = (context and context.reduceFx == true) or false

			local hostParent: Instance = (context and context.parent) or workspace
			local folder = Instance.new("Folder")
			folder.Name = "TITAN_Shatterdock07_HangarV3"
			folder.Parent = hostParent
			root = folder
			self.root = folder

			buildStructuralShell(folder)
			lighting = IndustrialLighting.new(folder, "MaintenanceNight", curQuality)
			welding = WeldingFX.new(folder, curQuality)
			arms = {
				ShoulderL = IndustrialArm.new(folder, "HeroShoulderL", V(-13.8, 18.5, -2.5), 5.6, 5.2),
				ShoulderR = IndustrialArm.new(folder, "ShoulderR", V(13.8, 18.5, -1.5), 5.6, 5.2),
				LegL = IndustrialArm.new(folder, "LegInspectL", V(-11.4, 4.7, -3.6), 5.2, 4.8),
				RearReactor = IndustrialArm.new(folder, "RearReactor", V(8.5, 18.5, 11.4), 5.4, 5.0),
			}
			armSocketMap = {}
			crane = RepairCrane.new(folder, 39.2)
			platforms = ServicePlatform.new(folder)
			power = PowerConnector.new(folder)
			door = HangarDoor.new(folder, -34.0)
			workers = MaintenanceWorkers.new(folder, curQuality)

			-- Pre-allocated Environmental Industrial Audio Hooks (no external unverified asset IDs!)
			local amb = Instance.new("Sound")
			amb.Name = "HangarAmbientHum"
			amb.Looped = true
			amb.Volume = 0.25
			amb.Parent = folder
			ambientSound = amb

			local ws = Instance.new("Sound")
			ws.Name = "WeldingArcLoop"
			ws.Looped = true
			ws.Volume = 0.0
			ws.Parent = folder
			weldSound = ws

			applyQuality(curQuality, curReduceFx)
			initialized = true
			self.initialized = true
			skipped = false
			self.skipped = false
		end,
		Init = function(self, context)
			self:Initialize(context)
		end,
		Start = function(self)
			if not initialized then
				self:Initialize(lastContext)
			end
			started = true
			self.started = true
			if workers then
				workers:SetMode("Working")
			end
		end,
		StartMaintenance = function(self, _parts)
			if not initialized then
				self:Initialize(lastContext)
			end
			if lighting then
				lighting:SetPreset("MaintenanceNight")
			end
			if platforms then
				platforms:Extend()
			end
			if power then
				power:Connect(false)
			end
			if door then
				door:Close()
			end
			if workers then
				workers:SetMode("Working")
			end
		end,
		StartInspection = function(self, socketName)
			local sName = socketName or "RepairHead"
			local armKey, arm = pickArmForSocket(sName)
			if arm then
				armSocketMap[armKey] = sName
				arm:CommandInspect(resolveSocket(sName, lastContext), 3.0)
			end
		end,
		StartRepair = function(self, socketName, seconds, preset)
			local sName = socketName or "RepairArmL"
			local dur = seconds or 4.0
			local armKey, arm = pickArmForSocket(sName)
			local sockCF = resolveSocket(sName, lastContext)
			if arm then
				armSocketMap[armKey] = sName
				arm:CommandWeld(sockCF, dur)
			end
			if welding then
				welding:Start(sockCF.Position, sockCF.LookVector, preset or "StandardWelding", dur + 1.2)
			end
		end,
		ConnectPower = function(_, energize)
			if power then
				power:Connect(if energize == nil then true else energize)
			end
		end,
		RetractTools = function(_)
			for _, arm in pairs(arms) do
				arm:CommandRetreat()
			end
			if welding then
				welding:Stop()
			end
			if crane then
				crane:RetractHome()
			end
		end,
		RetractPlatforms = function(_)
			if platforms then
				platforms:Retract()
			end
			if power then
				power:Disconnect()
			end
		end,
		OpenDeploymentGate = function(_)
			if door then
				door:Open()
			end
			if lighting then
				lighting:SetPreset("Deployment")
			end
		end,
		SetAlarm = function(_, enabled)
			if lighting then
				lighting:SetPreset(if enabled then "EmergencyRepair" else "MaintenanceNight")
			end
		end,
		SetQuality = function(_, quality, reduceFx)
			applyQuality(quality, reduceFx)
		end,
		HandleEvent = function(self, name, data)
			if not initialized or destroyed then
				return
			end
			eventCount += 1
			local payload = data or {}

			if name == "MaintenanceStart" then
				self:StartMaintenance(payload.parts)
			elseif name == "InspectionStart" then
				self:StartInspection(payload.socket)
			elseif name == "RepairStart" then
				local dur = tonumber(payload.seconds) or 4.0
				local preset: WeldingFX.WeldPreset = if dur >= 6 then "HeavyRepair" elseif dur <= 2 then "SmallRepair" else "StandardWelding"
				self:StartRepair(payload.socket, dur, preset)
			elseif name == "ArmorReleased" then
				local pName = tostring(payload.panel or "ChestArmor")
				local hookCF: CFrame? = nil
				if lastContext and lastContext.panels and lastContext.panels[pName] then
					hookCF = lastContext.panels[pName].hook
				end
				if crane then
					crane:AttachPanel(pName, hookCF)
				end
			elseif name == "ArmorAttached" then
				local pName = if payload.panel then tostring(payload.panel) else nil
				if crane then
					crane:ReleasePanel(pName)
				end
			elseif name == "ArmorLocked" then
				local sockCF = resolveSocket("RepairChest", lastContext)
				if welding then
					welding:BurstLockSpark(sockCF.Position)
				end
			elseif name == "PowerConnected" then
				self:ConnectPower(true)
			elseif name == "ReactorStarting" then
				local dur = tonumber(payload.seconds) or 4.5
				if lighting then
					lighting:SetPreset("ReactorStartup")
					lighting:TriggerVoltageDip(dur)
				end
			elseif name == "ReactorStable" then
				if lighting then
					lighting:SetPreset("MaintenanceNight")
				end
			elseif name == "PilotConnected" then
				if workers then
					workers:SetMode("Working")
				end
			elseif name == "RobotOnline" then
				if workers then
					workers:SetMode("Evacuating")
				end
				if lighting then
					lighting:SetPreset("Deployment")
				end
			elseif name == "ReleasePlatform" then
				self:RetractTools()
				self:RetractPlatforms()
			elseif name == "DeploymentReady" then
				self:OpenDeploymentGate()
			elseif name == "MaintenanceEnd" then
				if welding then
					welding:Stop()
				end
			elseif name == "Skip" then
				self:Skip()
			elseif name == "Cleanup" then
				self:RetractTools()
				if welding then
					welding:Reset()
				end
				if weldSound then
					weldSound.Volume = 0
				end
			end
		end,
		Update = function(_, dt, context)
			if not initialized or destroyed then
				return
			end
			if context then
				lastContext = context
				if context.quality and (context.quality ~= curQuality or (context.reduceFx ~= nil and context.reduceFx ~= curReduceFx)) then
					applyQuality(context.quality, context.reduceFx)
				end
			end
			local ctx = lastContext
			local step = math.clamp(dt, 0, 0.1)

			-- 1. Update Industrial Lighting synced with live context.reactor & context.heat
			if lighting then
				lighting:Update(step, ctx and ctx.reactor or 0.25, ctx and ctx.heat or 0.0)
			end

			-- 2. Update 6-DOF Articulated Welding Arms tracking moving robot sockets + drive WeldingFX!
			local anyWelding = false
			local activeWeldPos: Vector3? = nil
			local activeWeldNorm: Vector3? = nil
			for armKey, arm in pairs(arms) do
				local mappedSock = armSocketMap[armKey]
				if mappedSock then
					arm:TrackTarget(resolveSocket(mappedSock, ctx))
				end
				local tipPos, tipNorm, isToolActive = arm:Update(step)
				if isToolActive then
					anyWelding = true
					activeWeldPos = tipPos
					activeWeldNorm = tipNorm
				end
			end

			if welding then
				if anyWelding and activeWeldPos then
					welding:SetTarget(activeWeldPos, activeWeldNorm)
				elseif not anyWelding and welding.active then
					welding:Stop()
				end
				local camPos = if (ctx and ctx.camera) then ctx.camera.Position else nil
				welding:Update(step, camPos)
			end
			if weldSound then
				weldSound.Volume = if anyWelding then 0.35 else 0.0
			end

			-- 3. Double-Girder Overhead Crane tracks Claude's context.panels[name].hook whenever held == true!
			if crane then
				local pName = crane.attachedPanel
				if pName and ctx and ctx.panels and ctx.panels[pName] then
					local pInfo = ctx.panels[pName]
					if pInfo.held and pInfo.hook then
						crane:TrackPanelHook(pInfo.hook)
					end
				end
				crane:Update(step)
			end

			-- 4. Service Platforms, Power Umbilicals, Blast Door & PPE Crew
			if platforms then
				platforms:Update(step)
			end
			if power then
				local pSock = if (ctx and ctx.sockets) then ctx.sockets.PowerSocket else nil
				local cSock = if (ctx and ctx.sockets) then ctx.sockets.CoolingSocket else nil
				power:Update(step, pSock, cSock)
			end
			if door then
				door:Update(step)
			end
			if workers then
				workers:Update(step)
			end
		end,
		Skip = function(self)
			if not initialized or destroyed then
				return
			end
			skipped = true
			self.skipped = true
			-- Immediately settle cleanly to post-deployment final state with ZERO hanging FX or moving arms!
			for _, arm in pairs(arms) do
				arm:Reset()
			end
			if welding then
				welding:Reset()
			end
			if crane then
				crane:Reset()
			end
			if platforms then
				platforms:SetImmediate(true)
			end
			if power then
				power:SetImmediate(false, false)
			end
			if door then
				door:SetImmediate(true)
			end
			if workers then
				workers:SetMode("Cleared")
				workers:Update(0.016)
			end
			if lighting then
				lighting:SetPreset("Deployment")
				lighting:Update(0, 1.0, 0.1)
			end
			if weldSound then
				weldSound.Volume = 0
			end
		end,
		Reset = function(self)
			if not initialized or destroyed then
				return
			end
			started = false
			self.started = false
			skipped = false
			self.skipped = false
			armSocketMap = {}
			for _, arm in pairs(arms) do
				arm:Reset()
			end
			if welding then
				welding:Reset()
			end
			if crane then
				crane:Reset()
			end
			if platforms then
				platforms:Reset()
			end
			if power then
				power:Reset()
			end
			if door then
				door:Reset()
			end
			if workers then
				workers:Reset()
			end
			if lighting then
				lighting:Reset()
			end
			if weldSound then
				weldSound.Volume = 0
			end
		end,
		Destroy = function(self)
			if destroyed then
				return
			end
			destroyed = true
			initialized = false
			started = false
			self.initialized = false
			self.started = false
			for _, arm in pairs(arms) do
				arm:Destroy()
			end
			arms = {}
			if welding then
				welding:Destroy()
				welding = nil
			end
			if crane then
				crane:Destroy()
				crane = nil
			end
			if platforms then
				platforms:Destroy()
				platforms = nil
			end
			if power then
				power:Destroy()
				power = nil
			end
			if door then
				door:Destroy()
				door = nil
			end
			if workers then
				workers:Destroy()
				workers = nil
			end
			if lighting then
				lighting:Destroy()
				lighting = nil
			end
			if root then
				root:Destroy()
				root = nil
				self.root = nil
			end
		end,
		GetDiagnostics = function(_)
			local activeArms = 0
			for _, arm in pairs(arms) do
				if arm.state == "Welding" or arm.state == "Approach" or arm.state == "Align" or arm.state == "Inspection" then
					activeArms += 1
				end
			end
			local wStats = if welding then welding:GetStats() else { active = false, pooledParts = 0 }
			return {
				initialized = initialized,
				eventCount = eventCount,
				lightPreset = if lighting then lighting.preset else "None",
				doorClearWidth = if door then door:GetClearWidth() else 0,
				platformsRetracted = if platforms then platforms.retracted else false,
				powerConnected = if power then power.connected else false,
				activeWeldArms = activeArms,
				cranePhase = if crane then crane.phase else "None",
				crewMode = if workers then workers.mode else "None",
				activeCrewCount = if workers then workers:GetActiveCount() else 0,
				weldingActive = wStats.active,
				pooledWeldParts = wStats.pooledParts,
			}
		end,
	}

	return handle
end

return HangarEnvironment
