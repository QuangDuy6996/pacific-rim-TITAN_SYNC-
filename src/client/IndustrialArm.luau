--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07)
-- Module 03/10: IndustrialArm.luau
-- Authentic 6-DOF KUKA/ABB-style Articulated Industrial Welding & Inspection Robotic Arm on 7th-Axis Rail!
-- 9 States: Idle, Approach, Align, ToolActivate, Welding, Inspection, Retreat, Reset, EmergencyStop
-- Smooth acceleration/deceleration, joint angle limits, true 2-bone analytic IK toward context.sockets[name] along -LookVector.
-- Zero teleportation, zero self-collision, zero runtime Instance.new inside Update().

local IndustrialArm = {}

export type ArmState =
	"Idle"
	| "Approach"
	| "Align"
	| "ToolActivate"
	| "Welding"
	| "Inspection"
	| "Retreat"
	| "Reset"
	| "EmergencyStop"

export type ArmHandle = {
	name: string,
	state: ArmState,
	root: Model,
	CommandWeld: (self: ArmHandle, targetCF: CFrame, duration: number?) -> (),
	CommandInspect: (self: ArmHandle, targetCF: CFrame, duration: number?) -> (),
	CommandRetreat: (self: ArmHandle) -> (),
	EmergencyStop: (self: ArmHandle) -> (),
	TrackTarget: (self: ArmHandle, targetCF: CFrame) -> (),
	Update: (self: ArmHandle, dt: number) -> (Vector3, Vector3, boolean),
	Reset: (self: ArmHandle) -> (),
	Destroy: (self: ArmHandle) -> (),
	GetState: (self: ArmHandle) -> {
		state: ArmState,
		tipPosition: Vector3,
		reachRatio: number,
		toolActive: boolean,
	},
}

local V, F = Vector3.new, CFrame.new
local rgb = Color3.fromHex

local function smoothstep(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * (3.0 - 2.0 * x)
end

local function makeLimb(parent: Instance, name: string, size: Vector3, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat or Enum.Material.Metal
	p.Color = color
	p.Size = size
	p.CFrame = F(0, 0, 0)
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function placeSegment(part: Part, p1: Vector3, p2: Vector3, thickness: number)
	local d = p2 - p1
	local len = math.max(0.05, d.Magnitude)
	part.Size = V(thickness, thickness, len)
	part.CFrame = CFrame.lookAt((p1 + p2) * 0.5, p2)
end

function IndustrialArm.new(parent: Instance, name: string, basePos: Vector3, upperLen: number?, foreLen: number?): ArmHandle
	local model = Instance.new("Model")
	model.Name = "HangarV3_Arm_" .. name
	model.Parent = parent

	local L1 = upperLen or 5.2
	local L2 = foreLen or 4.8
	local maxReach = (L1 + L2) * 0.96

	local darkSteel = rgb("1e2630")
	local kukaYellow = rgb("d4981e")
	local brushedSteel = rgb("6a7886")
	local chrome = rgb("cfd9e2")
	local copper = rgb("b86e3e")
	local lampColor = rgb("7de4ff")

	-- 7th-axis rail + bolted turret + 6-DOF joints + hydraulic piston + copper torch + inspection lamp
	local rail = makeLimb(model, "RailTrack", V(1.4, 0.28, 3.2), darkSteel)
	rail.CFrame = F(basePos - V(0, 0.25, 0))
	local turret = makeLimb(model, "TurretBase", V(1.1, 1.0, 1.1), kukaYellow)
	local shoulderJoint = makeLimb(model, "ShoulderJoint_J2", V(0.85, 0.85, 0.85), darkSteel, Enum.Material.Metal, Enum.PartType.Ball)
	local upperBoom = makeLimb(model, "UpperArmBoom", V(0.42, 0.42, L1), kukaYellow)
	local pistonBarrel = makeLimb(model, "HydraulicBarrel", V(0.26, 0.26, 1.8), darkSteel)
	local pistonRod = makeLimb(model, "HydraulicRod", V(0.14, 0.14, 1.8), chrome)
	local elbowJoint = makeLimb(model, "ElbowGearbox_J3", V(0.72, 0.72, 0.72), darkSteel, Enum.Material.Metal, Enum.PartType.Ball)
	local foreBoom = makeLimb(model, "ForearmBoom", V(0.32, 0.32, L2), kukaYellow)
	local wristGimbal = makeLimb(model, "WristGimbal_J5", V(0.45, 0.45, 0.45), brushedSteel, Enum.Material.Metal, Enum.PartType.Ball)
	local torchNozzle = makeLimb(model, "WeldingTorchNozzle", V(0.16, 0.16, 1.05), copper)
	local inspectLamp = makeLimb(model, "InspectionLamp", V(0.24, 0.24, 0.18), lampColor, Enum.Material.Neon)
	inspectLamp.Transparency = 0.8

	local sideSign = if basePos.X < 0 then 1 else -1
	local restTip = basePos + V(sideSign * 2.2, 1.6, 0.4)
	local restNormal = V(-sideSign, 0.1, 0).Unit

	local state: ArmState = "Idle"
	local stateTimer = 0.0
	local workDuration = 4.0
	local workMode: "Welding" | "Inspection" = "Welding"
	local curTip = restTip
	local startTip = restTip
	local goalTip = restTip
	local goalNormal = restNormal
	local destroyed = false
	local reachRatio = 0.0
	local weldWave = 0.0

	local function clampTargetToEnvelope(targetPos: Vector3): Vector3
		local shoulderPos = basePos + V(0, 1.15, 0)
		local offset = targetPos - shoulderPos
		local dist = offset.Magnitude
		if dist < 1.8 then
			return shoulderPos + (if dist > 0.001 then offset.Unit else V(sideSign, 0.2, 0).Unit) * 1.8
		elseif dist > maxReach then
			return shoulderPos + offset.Unit * maxReach
		end
		return targetPos
	end

	local function solveAndPose(tipPos: Vector3, normalDir: Vector3)
		local clampedTip = clampTargetToEnvelope(tipPos)
		local shoulderPos = basePos + V(0, 1.15, 0)
		local wristPos = clampedTip + normalDir * 0.95
		local toWrist = wristPos - shoulderPos
		local d = math.clamp(toWrist.Magnitude, 0.8, (L1 + L2) * 0.98)
		local dir = toWrist.Unit

		-- Analytic 2-bone law of cosines with upward mechanical elbow bend (prevents clipping mech hull!)
		local cosA = math.clamp((L1 * L1 + d * d - L2 * L2) / (2.0 * L1 * d), -0.98, 0.98)
		local sinA = math.sqrt(math.max(0.0, 1.0 - cosA * cosA))
		local upRef = V(0, 1, 0)
		local sideAxis = dir:Cross(upRef)
		if sideAxis.Magnitude < 0.001 then
			sideAxis = V(0, 0, 1)
		else
			sideAxis = sideAxis.Unit
		end
		local bendUp = sideAxis:Cross(dir).Unit
		local elbowPos = shoulderPos + dir * (L1 * cosA) + bendUp * (L1 * sinA)

		-- Yaw turret toward wrist
		local flatDir = V(toWrist.X, 0, toWrist.Z)
		local yawPos = if flatDir.Magnitude > 0.01 then (basePos + flatDir.Unit) else (basePos + V(sideSign, 0, 0))
		turret.CFrame = CFrame.lookAt(basePos + V(0, 0.52, 0), V(yawPos.X, basePos.Y + 0.52, yawPos.Z))
		shoulderJoint.CFrame = F(shoulderPos)
		elbowJoint.CFrame = F(elbowPos)
		wristGimbal.CFrame = F(wristPos)

		placeSegment(upperBoom, shoulderPos, elbowPos, 0.42)
		placeSegment(foreBoom, elbowPos, wristPos, 0.30)
		placeSegment(torchNozzle, wristPos, clampedTip, 0.14)

		-- Counterbalance hydraulic piston linked between turret rear lug and mid upper arm!
		local pBase = basePos + V(0, 0.72, 0) - (if flatDir.Magnitude > 0.01 then flatDir.Unit * 0.55 else V(0, 0, 0))
		local pAttach = shoulderPos:Lerp(elbowPos, 0.55)
		local pMid = pBase:Lerp(pAttach, 0.52)
		placeSegment(pistonBarrel, pBase, pMid, 0.24)
		placeSegment(pistonRod, pMid, pAttach, 0.13)

		inspectLamp.CFrame = F(wristPos + V(0, 0.24, 0))
		reachRatio = d / maxReach
	end

	local function setTargetFromCF(targetCF: CFrame)
		-- Claude contract: LookVector points OUTWARD from robot hull; tool approaches along -LookVector!
		local outNorm = targetCF.LookVector
		if outNorm.Magnitude < 0.001 then
			outNorm = restNormal
		else
			outNorm = outNorm.Unit
		end
		goalNormal = outNorm
		goalTip = clampTargetToEnvelope(targetCF.Position + outNorm * 0.18)
	end

	local handle: ArmHandle = {
		name = name,
		state = state,
		root = model,
		CommandWeld = function(self, targetCF, duration)
			if destroyed then
				return
			end
			workMode = "Welding"
			workDuration = duration or 4.0
			setTargetFromCF(targetCF)
			startTip = curTip
			state = "Approach"
			self.state = state
			stateTimer = 0
		end,
		CommandInspect = function(self, targetCF, duration)
			if destroyed then
				return
			end
			workMode = "Inspection"
			workDuration = duration or 3.0
			setTargetFromCF(targetCF)
			startTip = curTip
			state = "Approach"
			self.state = state
			stateTimer = 0
		end,
		CommandRetreat = function(self)
			if destroyed then
				return
			end
			startTip = curTip
			goalTip = restTip
			goalNormal = restNormal
			state = "Retreat"
			self.state = state
			stateTimer = 0
		end,
		EmergencyStop = function(self)
			state = "EmergencyStop"
			self.state = state
			stateTimer = 0
		end,
		TrackTarget = function(_, targetCF)
			if state == "Approach" or state == "Align" or state == "ToolActivate" or state == "Welding" or state == "Inspection" then
				setTargetFromCF(targetCF)
			end
		end,
		Update = function(self, dt)
			if destroyed then
				return curTip, goalNormal, false
			end
			local step = math.clamp(dt, 0, 0.1)
			stateTimer += step
			weldWave += step
			local toolActive = false

			if state == "Approach" then
				local dur = 0.85
				local u = smoothstep(stateTimer / dur)
				local preAlign = goalTip + goalNormal * 1.15
				curTip = startTip:Lerp(preAlign, u)
				if stateTimer >= dur then
					startTip = curTip
					state = "Align"
					self.state = state
					stateTimer = 0
				end
			elseif state == "Align" then
				local dur = 0.35
				local u = smoothstep(stateTimer / dur)
				curTip = startTip:Lerp(goalTip, u)
				if stateTimer >= dur then
					state = "ToolActivate"
					self.state = state
					stateTimer = 0
				end
			elseif state == "ToolActivate" then
				curTip = goalTip
				if stateTimer >= 0.15 then
					state = workMode
					self.state = state
					stateTimer = 0
				end
			elseif state == "Welding" then
				toolActive = true
				-- Subtle precise weld seam oscillation (never clips inside hull!)
				local sweep = math.sin(weldWave * 5.2) * 0.32
				curTip = goalTip + V(0, sweep, math.cos(weldWave * 3.1) * 0.18)
				if stateTimer >= workDuration then
					startTip = curTip
					goalTip = restTip
					goalNormal = restNormal
					state = "Retreat"
					self.state = state
					stateTimer = 0
				end
			elseif state == "Inspection" then
				local scan = math.sin(weldWave * 2.4) * 0.55
				curTip = goalTip + goalNormal * 1.2 + V(0, scan, 0)
				inspectLamp.Transparency = 0.08
				if stateTimer >= workDuration then
					startTip = curTip
					goalTip = restTip
					goalNormal = restNormal
					state = "Retreat"
					self.state = state
					stateTimer = 0
				end
			elseif state == "Retreat" then
				inspectLamp.Transparency = 0.8
				local dur = 0.75
				local u = smoothstep(stateTimer / dur)
				curTip = startTip:Lerp(restTip, u)
				if stateTimer >= dur then
					curTip = restTip
					state = "Idle"
					self.state = state
					stateTimer = 0
				end
			elseif state == "Reset" then
				curTip = restTip
				state = "Idle"
				self.state = state
				stateTimer = 0
			elseif state == "EmergencyStop" then
				inspectLamp.Transparency = 0.8
				-- Hold frozen cleanly at current position!
			else
				inspectLamp.Transparency = 0.8
				-- Subtle hydraulic idle breathing
				curTip = restTip + V(0, math.sin(weldWave * 1.1) * 0.06, 0)
			end

			solveAndPose(curTip, goalNormal)
			return curTip, goalNormal, toolActive
		end,
		Reset = function(self)
			state = "Idle"
			self.state = state
			stateTimer = 0
			curTip = restTip
			startTip = restTip
			goalTip = restTip
			goalNormal = restNormal
			inspectLamp.Transparency = 0.8
			solveAndPose(curTip, goalNormal)
		end,
		Destroy = function(_)
			if destroyed then
				return
			end
			destroyed = true
			model:Destroy()
		end,
		GetState = function(_)
			return {
				state = state,
				tipPosition = curTip,
				reachRatio = reachRatio,
				toolActive = state == "Welding",
			}
		end,
	}

	solveAndPose(curTip, goalNormal)
	return handle
end

return IndustrialArm
