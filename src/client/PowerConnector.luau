--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07)
-- Module 06/10: PowerConnector.luau
-- Heavy Catenary Hydraulic Cooling Umbilicals + High-Voltage Power Cable linking Shatterdock gantry
-- to Claude's context.sockets.PowerSocket & context.sockets.CoolingSocket!
-- Smooth attach/detach retraction + energized power pulse on PowerConnected + zero runtime Instance.new!

local PowerConnector = {}

export type PowerHandle = {
	connected: boolean,
	energized: boolean,
	attachAlpha: number, -- 1 = docked to robot sockets, 0 = retracted cleanly to gantry!
	root: Model,
	Connect: (self: PowerHandle, energize: boolean?) -> (),
	Disconnect: (self: PowerHandle) -> (),
	SetImmediate: (self: PowerHandle, isConnected: boolean, isEnergized: boolean?) -> (),
	Update: (self: PowerHandle, dt: number, powerSocket: CFrame?, coolingSocket: CFrame?) -> (),
	Reset: (self: PowerHandle) -> (),
	Destroy: (self: PowerHandle) -> (),
}

type CableChain = {
	segments: { Part },
	coupler: Part,
	anchor: Vector3,
	defaultTarget: Vector3,
	sag: number,
	radius: number,
}

local V, F = Vector3.new, CFrame.new
local rgb = Color3.fromHex
local SEG_COUNT = 8

local function makeSeg(parent: Instance, name: string, radius: number, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat or Enum.Material.Rubber
	p.Color = color
	p.Size = V(radius * 2, radius * 2, 1.0)
	p.CFrame = F(0, 20, 12)
	p.Parent = parent
	return p
end

local function createChain(parent: Instance, name: string, anchor: Vector3, defaultTarget: Vector3, sag: number, radius: number, color: Color3, mat: Enum.Material): CableChain
	local segs: { Part } = {}
	for i = 1, SEG_COUNT do
		table.insert(segs, makeSeg(parent, name .. "_Seg" .. tostring(i), radius, color, mat))
	end
	local coupler = makeSeg(parent, name .. "_Coupler", radius * 1.45, rgb("34d6ff"), Enum.Material.Neon)
	coupler.Size = V(radius * 2.8, radius * 2.8, 0.75)
	return {
		segments = segs,
		coupler = coupler,
		anchor = anchor,
		defaultTarget = defaultTarget,
		sag = sag,
		radius = radius,
	}
end

local function updateChain(chain: CableChain, endPos: Vector3, energized: boolean, pulse: number)
	local p1 = chain.anchor
	local p2 = endPos
	local prev = p1
	for i = 1, SEG_COUNT do
		local u = i / SEG_COUNT
		local cur = p1:Lerp(p2, u) - V(0, chain.sag * 4.0 * u * (1.0 - u), 0)
		local diff = cur - prev
		local seg = chain.segments[i]
		seg.Size = V(chain.radius * 2, chain.radius * 2, math.max(0.15, diff.Magnitude))
		seg.CFrame = CFrame.lookAt((prev + cur) * 0.5, cur)
		prev = cur
	end
	chain.coupler.CFrame = F(endPos)
	if energized then
		chain.coupler.Color = Color3.new(0.15 + 0.15 * pulse, 0.78 + 0.2 * pulse, 1.0)
		chain.coupler.Transparency = 0.05
	else
		chain.coupler.Color = rgb("4b5a68")
		chain.coupler.Transparency = 0.45
	end
end

function PowerConnector.new(parent: Instance): PowerHandle
	local model = Instance.new("Model")
	model.Name = "HangarV3_PowerCoolingUmbilicals"
	model.Parent = parent

	-- Anchored at Rear & Side Maintenance Gantries, reaching Claude's PowerSocket (0, 19.6, 3.6) & CoolingSocket (0, 17.4, 3.2)!
	local powerChain = createChain(model, "MainPowerUmbilical", V(0, 22.0, 13.5), V(0, 19.6, 3.6), 2.4, 0.30, rgb("181d24"), Enum.Material.Fabric)
	local coolChainL = createChain(model, "CoolingHose_L", V(-12.5, 19.8, 4.8), V(-2.2, 17.4, 3.2), 2.1, 0.25, rgb("b86e3e"), Enum.Material.Metal)
	local coolChainR = createChain(model, "CoolingHose_R", V(12.5, 19.8, 4.8), V(2.2, 17.4, 3.2), 2.1, 0.25, rgb("242b34"), Enum.Material.Fabric)

	local connected = true
	local energized = false
	local alpha = 1.0
	local targetAlpha = 1.0
	local clock = 0.0
	local destroyed = false

	local function poseAll(powerSock: CFrame?, coolSock: CFrame?)
		local s = alpha * alpha * (3.0 - 2.0 * alpha)
		local pGoal = if powerSock then powerSock.Position else powerChain.defaultTarget
		local cBase = if coolSock then coolSock.Position else V(0, 17.4, 3.2)
		local cGoalL = cBase + V(-1.6, 0, 0)
		local cGoalR = cBase + V(1.6, 0, 0)

		local pulse = 0.5 + 0.5 * math.sin(clock * 6.5)
		local isHot = energized and alpha > 0.85

		updateChain(powerChain, (powerChain.anchor + V(0, -1.5, -1.2)):Lerp(pGoal, s), isHot, pulse)
		updateChain(coolChainL, (coolChainL.anchor + V(1.2, -1.5, 0)):Lerp(cGoalL, s), isHot, pulse)
		updateChain(coolChainR, (coolChainR.anchor + V(-1.2, -1.5, 0)):Lerp(cGoalR, s), isHot, pulse)
	end

	local handle: PowerHandle = {
		connected = connected,
		energized = energized,
		attachAlpha = alpha,
		root = model,
		Connect = function(self, shouldEnergize)
			connected = true
			self.connected = true
			targetAlpha = 1.0
			if shouldEnergize ~= nil then
				energized = shouldEnergize
				self.energized = shouldEnergize
			end
		end,
		Disconnect = function(self)
			connected = false
			energized = false
			self.connected = false
			self.energized = false
			targetAlpha = 0.0
		end,
		SetImmediate = function(self, isConn, isEner)
			connected = isConn
			energized = isEner == true and isConn
			self.connected = connected
			self.energized = energized
			targetAlpha = if isConn then 1.0 else 0.0
			alpha = targetAlpha
			self.attachAlpha = alpha
			poseAll(nil, nil)
		end,
		Update = function(self, dt, powerSocket, coolingSocket)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			clock += step
			local rate = 1.15
			if alpha < targetAlpha then
				alpha = math.min(targetAlpha, alpha + rate * step)
			elseif alpha > targetAlpha then
				alpha = math.max(targetAlpha, alpha - rate * step)
			end
			self.attachAlpha = alpha
			poseAll(powerSocket, coolingSocket)
		end,
		Reset = function(self)
			clock = 0
			self:SetImmediate(true, false)
		end,
		Destroy = function(_)
			if destroyed then
				return
			end
			destroyed = true
			model:Destroy()
		end,
	}

	poseAll(nil, nil)
	return handle
end

return PowerConnector
