--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07)
-- Module 08/10: MaintenanceWorkers.luau
-- 7 Distinct Industrial PPE Crew Roles (height ~1.08 studs = 1.8m human scale anchor beside 27u Hero Mech!):
--   1. LeadEngineer (Hero foreground tablet)  2. ReactorTech  3. WeldingSupervisor
--   4. CraneOperator (Control Room)           5. HydraulicTech (Pit floor)
--   6. DiagnosticAnalyst                      7. SafetyMarshall (Evac/Clearance)
-- Automatically evacuates catwalks safely when RobotOnline / ReleasePlatform fires!
-- Quality LOD throttling (Cinema = all 7 animated, Balanced = 5, Lite = 3). Zero runtime Instance.new!

local MaintenanceWorkers = {}

export type CrewMode = "Standby" | "Working" | "Evacuating" | "Cleared"
export type QualityTier = "Cinema" | "Balanced" | "Lite"

export type WorkersHandle = {
	mode: CrewMode,
	root: Model,
	SetMode: (self: WorkersHandle, mode: CrewMode) -> (),
	SetQuality: (self: WorkersHandle, quality: QualityTier) -> (),
	Update: (self: WorkersHandle, dt: number) -> (),
	Reset: (self: WorkersHandle) -> (),
	Destroy: (self: WorkersHandle) -> (),
	GetActiveCount: (self: WorkersHandle) -> number,
}

type WorkerRig = {
	role: string,
	workPos: Vector3,
	safePos: Vector3,
	curPos: Vector3,
	yaw: number,
	phase: number,
	minTier: number, -- 1 = always, 2 = Balanced+, 3 = Cinema only
	body: Part,
	vest: Part,
	helmet: Part,
	tablet: Part?,
}

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromHex

local function makeP(parent: Instance, name: string, size: Vector3, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.CFrame = F(0, 0, 0)
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

function MaintenanceWorkers.new(parent: Instance, quality: QualityTier?): WorkersHandle
	local model = Instance.new("Model")
	model.Name = "HangarV3_MaintenanceCrew"
	model.Parent = parent

	local tier: QualityTier = quality or "Balanced"
	local mode: CrewMode = "Standby"
	local clock = 0.0
	local destroyed = false

	local suit = rgb("111b2a")
	local vestOrange = rgb("e0580a")
	local helmYellow = rgb("e8bc18")
	local helmWhite = rgb("e6edf5")
	local cyanUi = rgb("2ee4ff")

	local specs = {
		{ role = "LeadEngineer", work = V(-2.5, 18.2, -11.2), safe = V(-10.5, 18.2, -15.5), yaw = 0.35, minTier = 1, tablet = true, white = true },
		{ role = "WeldingSupervisor", work = V(-6.2, 18.2, -11.3), safe = V(-12.0, 18.2, -15.5), yaw = 0.55, minTier = 1, tablet = false, white = false },
		{ role = "HydraulicTech", work = V(-5.4, 0.0, -5.8), safe = V(-17.5, 0.0, -10.0), yaw = 0.40, minTier = 1, tablet = true, white = false },
		{ role = "ReactorTech", work = V(11.4, 18.2, -4.5), safe = V(19.0, 18.2, -4.5), yaw = -1.45, minTier = 2, tablet = true, white = false },
		{ role = "CraneOperator", work = V(24.5, 22.8, -8.0), safe = V(25.0, 22.8, -8.0), yaw = -1.57, minTier = 2, tablet = true, white = true },
		{ role = "DiagnosticAnalyst", work = V(-12.2, 13.6, -4.0), safe = V(-19.5, 13.6, -4.0), yaw = 1.45, minTier = 3, tablet = true, white = false },
		{ role = "SafetyMarshall", work = V(5.2, 0.0, -5.4), safe = V(17.5, 0.0, -9.5), yaw = -0.45, minTier = 3, tablet = false, white = true },
	}

	local workers: { WorkerRig } = {}
	for i, sp in ipairs(specs) do
		local body = makeP(model, sp.role .. "_Body", V(0.32, 0.62, 0.22), suit)
		local vest = makeP(model, sp.role .. "_Vest", V(0.35, 0.32, 0.24), vestOrange)
		local helm = makeP(model, sp.role .. "_Helmet", V(0.22, 0.20, 0.22), if sp.white then helmWhite else helmYellow, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		local tab: Part? = nil
		if sp.tablet then
			tab = makeP(model, sp.role .. "_Tablet", V(0.22, 0.15, 0.04), cyanUi, Enum.Material.Neon)
		end
		table.insert(workers, {
			role = sp.role,
			workPos = sp.work,
			safePos = sp.safe,
			curPos = sp.work,
			yaw = sp.yaw,
			phase = i * 1.17,
			minTier = sp.minTier,
			body = body,
			vest = vest,
			helmet = helm,
			tablet = tab,
		})
	end

	local function tierLevel(): number
		if tier == "Cinema" then
			return 3
		elseif tier == "Balanced" then
			return 2
		end
		return 1
	end

	local function poseWorker(w: WorkerRig, visible: boolean, bob: number)
		local alphaT = if visible then 0 else 1
		w.body.Transparency = alphaT
		w.vest.Transparency = alphaT
		w.helmet.Transparency = alphaT
		if w.tablet then
			w.tablet.Transparency = if visible then 0.1 else 1
		end
		if not visible then
			return
		end
		local baseCF = F(w.curPos + V(0, bob, 0)) * A(0, w.yaw, 0)
		w.body.CFrame = baseCF * F(0, 0.45, 0)
		w.vest.CFrame = baseCF * F(0, 0.72, 0)
		w.helmet.CFrame = baseCF * F(0, 1.01, 0)
		if w.tablet then
			w.tablet.CFrame = baseCF * F(0, 0.72, -0.26) * A(-0.45, 0, 0)
		end
	end

	local handle: WorkersHandle = {
		mode = mode,
		root = model,
		SetMode = function(self, nextMode)
			mode = nextMode
			self.mode = nextMode
		end,
		SetQuality = function(_, nextQuality)
			tier = nextQuality
		end,
		Update = function(self, dt)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			clock += step
			local lvl = tierLevel()
			local allCleared = true

			for _, w in ipairs(workers) do
				local vis = w.minTier <= lvl
				local goal = if (mode == "Evacuating" or mode == "Cleared") then w.safePos else w.workPos
				local diff = goal - w.curPos
				local dist = diff.Magnitude
				local spd = if mode == "Evacuating" then 5.5 else 2.2
				if dist > 0.05 then
					w.curPos += diff.Unit * math.min(dist, spd * step)
					allCleared = false
				else
					w.curPos = goal
				end
				local bob = if dist > 0.08 then math.abs(math.sin(clock * 9.0 + w.phase)) * 0.06 else math.sin(clock * 1.8 + w.phase) * 0.015
				poseWorker(w, vis, bob)
			end

			if mode == "Evacuating" and allCleared then
				mode = "Cleared"
				self.mode = mode
			end
		end,
		Reset = function(self)
			clock = 0
			mode = "Standby"
			self.mode = mode
			local lvl = tierLevel()
			for _, w in ipairs(workers) do
				w.curPos = w.workPos
				poseWorker(w, w.minTier <= lvl, 0)
			end
		end,
		Destroy = function(_)
			if destroyed then
				return
			end
			destroyed = true
			model:Destroy()
		end,
		GetActiveCount = function(_)
			local lvl = tierLevel()
			local n = 0
			for _, w in ipairs(workers) do
				if w.minTier <= lvl then
					n += 1
				end
			end
			return n
		end,
	}

	handle:Reset()
	return handle
end

return MaintenanceWorkers
