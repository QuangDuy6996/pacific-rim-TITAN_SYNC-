--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07)
-- Module 04/10: RepairCrane.luau
-- Double-Girder Overhead Bridge Crane + Trolley + Winch Drum + 4 Steel Wire Ropes + Pulley Hook Block + Clamps!
-- Implements Claude's MAINTENANCE_CONTRACT050.md armor hook contract:
--   - Tracks context.panels[panelName].hook (CFrame) whenever held == true!
--   - Supports 10-step armor replacement cycle + damped pendulum sway on acceleration/deceleration!
--   - Zero runtime Instance.new inside Update().

local RepairCrane = {}

export type CranePhase =
	"Idle"
	| "MoveToPanel"
	| "LowerHook"
	| "ClampPanel"
	| "TrackClaudeHook"
	| "MoveToStorage"
	| "ReleasePanel"
	| "ReturnHome"

export type CraneHandle = {
	phase: CranePhase,
	attachedPanel: string?,
	root: Model,
	AttachPanel: (self: CraneHandle, panelName: string, hookCF: CFrame?) -> (),
	ReleasePanel: (self: CraneHandle, panelName: string?) -> (),
	TrackPanelHook: (self: CraneHandle, hookCF: CFrame) -> (),
	RetractHome: (self: CraneHandle) -> (),
	Update: (self: CraneHandle, dt: number) -> (),
	Reset: (self: CraneHandle) -> (),
	Destroy: (self: CraneHandle) -> (),
	GetState: (self: CraneHandle) -> {
		phase: CranePhase,
		attachedPanel: string?,
		bridgeZ: number,
		trolleyX: number,
		hookY: number,
		swayAngle: number,
	},
}

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromHex

local function makePart(parent: Instance, name: string, size: Vector3, color: Color3, mat: Enum.Material?): Part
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
	p.CFrame = F(0, 39, 0)
	p.Parent = parent
	return p
end

function RepairCrane.new(parent: Instance, railY: number?): CraneHandle
	local model = Instance.new("Model")
	model.Name = "HangarV3_DoubleGirderCrane"
	model.Parent = parent

	local yRail = railY or 39.2
	local homeX, homeZ, homeHookY = 8.0, 8.5, 31.0

	local yellow = rgb("d4981e")
	local dark = rgb("1e2630")
	local steel = rgb("7c8b99")
	local amber = rgb("ff981a")

	-- Twin parallel box girders spanning the 53-stud bay
	local girderFront = makePart(model, "BridgeGirder_Front", V(52.8, 2.2, 1.15), yellow)
	local girderBack = makePart(model, "BridgeGirder_Back", V(52.8, 2.2, 1.15), yellow)
	local endTruckL = makePart(model, "EndTruck_L", V(1.3, 1.2, 6.0), dark)
	local endTruckR = makePart(model, "EndTruck_R", V(1.3, 1.2, 6.0), dark)
	local trolley = makePart(model, "TrolleyCarriage", V(5.0, 0.9, 4.4), dark)
	local winchDrum = makePart(model, "WinchDrum", V(1.5, 1.5, 3.0), steel)
	local beacon = makePart(model, "CraneWarningBeacon", V(0.6, 0.5, 0.6), amber, Enum.Material.Neon)

	-- 4 Steel Wire Ropes + Heavy Sheave Pulley Block + Twin Armor Clamp Jaws
	local ropes: { Part } = {}
	for i = 1, 4 do
		table.insert(ropes, makePart(model, "WireRope_" .. tostring(i), V(0.09, 8.0, 0.09), steel))
	end
	local hookBlock = makePart(model, "PulleyHookBlock", V(2.2, 1.5, 1.3), yellow)
	local clampL = makePart(model, "ArmorClamp_L", V(0.35, 1.6, 0.45), dark)
	local clampR = makePart(model, "ArmorClamp_R", V(0.35, 1.6, 0.45), dark)

	local curX, curZ, curHookY = homeX, homeZ, homeHookY
	local targetX, targetZ, targetHookY = homeX, homeZ, homeHookY
	local velX, velZ = 0.0, 0.0
	local swayX, swayVelX = 0.0, 0.0
	local clampClosed = false
	local phase: CranePhase = "Idle"
	local attachedPanel: string? = nil
	local destroyed = false
	local beaconClock = 0.0

	local function layoutCrane()
		girderFront.CFrame = F(0, yRail + 2.0, curZ - 1.65)
		girderBack.CFrame = F(0, yRail + 2.0, curZ + 1.65)
		endTruckL.CFrame = F(-26.2, yRail + 0.7, curZ)
		endTruckR.CFrame = F(26.2, yRail + 0.7, curZ)
		trolley.CFrame = F(curX, yRail + 3.45, curZ)
		winchDrum.CFrame = F(curX, yRail + 4.25, curZ)
		beacon.CFrame = F(curX, yRail + 0.55, curZ - 2.3)

		local cableLen = math.max(1.2, (yRail + 3.8) - (curHookY + 1.4))
		local swayOffX = math.sin(swayX) * math.min(2.2, cableLen * 0.14)
		local hX = curX + swayOffX
		local hY = curHookY + 1.35

		local ropeOffsets = {
			V(-0.8, 0, -0.42),
			V(0.8, 0, -0.42),
			V(-0.8, 0, 0.42),
			V(0.8, 0, 0.42),
		}
		for i, off in ipairs(ropeOffsets) do
			local topP = V(curX + off.X, yRail + 3.9, curZ + off.Z)
			local botP = V(hX + off.X * 0.7, hY + 0.65, curZ + off.Z * 0.7)
			local diff = botP - topP
			ropes[i].Size = V(0.085, 0.085, math.max(0.2, diff.Magnitude))
			ropes[i].CFrame = CFrame.lookAt((topP + botP) * 0.5, botP)
		end

		local hookCF = F(hX, hY, curZ) * A(0, 0, -swayX)
		hookBlock.CFrame = hookCF
		local jawSpread = if clampClosed then 1.05 else 1.75
		clampL.CFrame = hookCF * F(-jawSpread, -1.25, 0) * A(0, 0, if clampClosed then 0.16 else -0.18)
		clampR.CFrame = hookCF * F(jawSpread, -1.25, 0) * A(0, 0, if clampClosed then -0.16 else 0.18)
	end

	local handle: CraneHandle = {
		phase = phase,
		attachedPanel = attachedPanel,
		root = model,
		AttachPanel = function(self, panelName, hookCF)
			if destroyed then
				return
			end
			attachedPanel = panelName
			self.attachedPanel = panelName
			clampClosed = true
			phase = "TrackClaudeHook"
			self.phase = phase
			if hookCF then
				targetX = math.clamp(hookCF.Position.X, -22, 22)
				targetZ = math.clamp(hookCF.Position.Z, -26, 26)
				targetHookY = math.clamp(hookCF.Position.Y, 6.0, yRail - 3.0)
			end
		end,
		ReleasePanel = function(self, panelName)
			if destroyed then
				return
			end
			if panelName == nil or attachedPanel == panelName then
				attachedPanel = nil
				self.attachedPanel = nil
				clampClosed = false
				phase = "ReturnHome"
				self.phase = phase
				targetX, targetZ, targetHookY = homeX, homeZ, homeHookY
			end
		end,
		TrackPanelHook = function(_, hookCF)
			if destroyed or phase ~= "TrackClaudeHook" then
				return
			end
			targetX = math.clamp(hookCF.Position.X, -22, 22)
			targetZ = math.clamp(hookCF.Position.Z, -26, 26)
			targetHookY = math.clamp(hookCF.Position.Y, 6.0, yRail - 3.0)
		end,
		RetractHome = function(self)
			attachedPanel = nil
			self.attachedPanel = nil
			clampClosed = false
			phase = "ReturnHome"
			self.phase = phase
			targetX, targetZ, targetHookY = homeX, homeZ, homeHookY
		end,
		Update = function(self, dt)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			beaconClock += step

			-- Smooth mechanical gantry & trolley velocity (never teleports; tracks Claude hook tightly when held!)
			local speedXZ = if phase == "TrackClaudeHook" then 18.0 else 9.5
			local speedY = if phase == "TrackClaudeHook" then 14.0 else 6.5

			local prevVelX = velX
			local dx = targetX - curX
			local dz = targetZ - curZ
			local dy = targetHookY - curHookY

			local moveX = math.clamp(dx, -speedXZ * step, speedXZ * step)
			local moveZ = math.clamp(dz, -speedXZ * step, speedXZ * step)
			local moveY = math.clamp(dy, -speedY * step, speedY * step)

			curX += moveX
			curZ += moveZ
			curHookY += moveY

			velX = if step > 0.0001 then (moveX / step) else 0
			velZ = if step > 0.0001 then (moveZ / step) else 0
			local accX = if step > 0.0001 then ((velX - prevVelX) / step) else 0

			-- Damped physical pendulum sway on horizontal trolley acceleration
			local springK = 14.0
			local dampC = 3.8
			local swayAcc = -springK * swayX - dampC * swayVelX - math.clamp(accX * 0.004, -0.35, 0.35)
			swayVelX += swayAcc * step
			swayX = math.clamp(swayX + swayVelX * step, -0.18, 0.18)

			if phase == "ReturnHome" and math.abs(dx) < 0.15 and math.abs(dz) < 0.15 and math.abs(dy) < 0.15 then
				phase = "Idle"
				self.phase = phase
			end

			local moving = math.abs(velX) + math.abs(velZ) > 0.25
			beacon.Transparency = if moving then (0.05 + 0.35 * (0.5 + 0.5 * math.sin(beaconClock * 8.0))) else 0.55
			layoutCrane()
		end,
		Reset = function(self)
			attachedPanel = nil
			self.attachedPanel = nil
			clampClosed = false
			phase = "Idle"
			self.phase = phase
			curX, curZ, curHookY = homeX, homeZ, homeHookY
			targetX, targetZ, targetHookY = homeX, homeZ, homeHookY
			velX, velZ, swayX, swayVelX = 0, 0, 0, 0
			layoutCrane()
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
				phase = phase,
				attachedPanel = attachedPanel,
				bridgeZ = curZ,
				trolleyX = curX,
				hookY = curHookY,
				swayAngle = swayX,
			}
		end,
	}

	layoutCrane()
	return handle
end

return RepairCrane
