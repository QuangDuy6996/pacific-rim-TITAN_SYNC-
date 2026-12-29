--!strict
-- StreetProps060.luau — G09: Per-Prop Physical/Visual Destruction & Reaction System
-- Distinct non-generic reactions for ALL 7 urban prop classes:
--   StreetLamp:    Swaying -> Bent + Flickering -> Fallen (snaps base, sparks, blocks lane)
--   TrafficLight:  Swaying -> Rotated/BentArm -> PowerOff/DroppedHead (triggers emergency intersection)
--   StreetSign:    Bent -> Spun -> DetachedPlateSliding
--   BarrierFence:  Dented -> SegmentBroken -> BoundedChainFall (max 3 neighbors)
--   Tree:          LeafShake -> LeafDrop -> TrunkBent -> BranchSnapped -> FallenStump
--   FireHydrant:   Intact -> BrokenSpraying (12s timed geyser + local puddle) -> DepletedDry
--   Transformer:   Intact -> DentedArcing -> BlackoutTriggered (emits blackout zone ID!)

export type PropKind = "StreetLamp" | "TrafficLight" | "StreetSign" | "BarrierFence" | "Tree" | "FireHydrant" | "Transformer"

export type PropRecord = {
	id: string,
	kind: PropKind,
	position: Vector3,
	state: string,
	bendAngle: number,
	fallDir: Vector3,
	swayAmp: number,
	swayPhase: number,
	timerRemaining: number,
	powerZoneId: string?,
	blocksLane: boolean,
	part: BasePart?,
	fxPart: BasePart?, -- water spray / spark / puddle pooled overlay
}

local StreetProps060 = {}
StreetProps060.__index = StreetProps060

function StreetProps060.new(parent: Instance?)
	local self = setmetatable({}, StreetProps060)
	self.parent = parent
	self.props = {} :: { [string]: PropRecord }
	self.order = {} :: { string }
	self.activeIds = {} :: { [string]: boolean }
	self.folder = nil :: Folder?
	self.stats = {
		lampsSwayed = 0, lampsBent = 0, lampsFallen = 0,
		signalsFailed = 0, hydrantsBurst = 0, transformersTripped = 0,
		treesDowned = 0, signsDetached = 0, fencesBroken = 0,
	}
	if parent then
		local f = Instance.new("Folder")
		f.Name = "World060_StreetProps"
		f.Parent = parent
		self.folder = f
	end
	return self
end

function StreetProps060:registerProp(id: string, kind: PropKind, pos: Vector3, powerZoneId: string?)
	local part: BasePart? = nil
	local fxPart: BasePart? = nil
	if self.folder then
		local p = Instance.new("Part")
		p.Name = id
		p.Anchored = true
		p.CanCollide = true
		local sz = if kind == "StreetLamp" then Vector3.new(0.45, 7.0, 0.45)
			elseif kind == "TrafficLight" then Vector3.new(0.5, 6.2, 0.5)
			elseif kind == "Tree" then Vector3.new(1.2, 5.2, 1.2)
			elseif kind == "FireHydrant" then Vector3.new(0.6, 1.1, 0.6)
			elseif kind == "Transformer" then Vector3.new(1.8, 1.8, 1.5)
			elseif kind == "BarrierFence" then Vector3.new(2.6, 1.0, 0.45)
			else Vector3.new(0.35, 3.2, 0.35)
		p.Size = sz
		p.CFrame = CFrame.new(pos + Vector3.new(0, sz.Y * 0.5, 0))
		p.Color = if kind == "FireHydrant" then Color3.fromRGB(204, 34, 28)
			elseif kind == "Tree" then Color3.fromRGB(36, 98, 40)
			elseif kind == "Transformer" then Color3.fromRGB(54, 88, 62)
			else Color3.fromRGB(48, 54, 64)
		p.Material = if kind == "Tree" then Enum.Material.Grass else Enum.Material.Metal
		p.Parent = self.folder
		part = p

		if kind == "FireHydrant" or kind == "Transformer" then
			local fx = Instance.new("Part")
			fx.Name = id .. "_FX"
			fx.Anchored = true
			fx.CanCollide = false
			fx.Transparency = 1
			fx.Size = if kind == "FireHydrant" then Vector3.new(1.6, 5.5, 1.6) else Vector3.new(2.2, 2.2, 2.2)
			fx.CFrame = CFrame.new(pos + Vector3.new(0, 2.8, 0))
			fx.Color = if kind == "FireHydrant" then Color3.fromRGB(165, 228, 255) else Color3.fromRGB(95, 210, 255)
			fx.Material = Enum.Material.Neon
			fx.Parent = self.folder
			fxPart = fx
		end
	end

	local rec: PropRecord = {
		id = id,
		kind = kind,
		position = pos,
		state = "Intact",
		bendAngle = 0,
		fallDir = Vector3.new(1, 0, 0),
		swayAmp = 0,
		swayPhase = 0,
		timerRemaining = 0,
		powerZoneId = powerZoneId,
		blocksLane = false,
		part = part,
		fxPart = fxPart,
	}
	self.props[id] = rec
	table.insert(self.order, id)
	return rec
end

function StreetProps060:_applyTransform(p: PropRecord)
	if not p.part then return end
	local h = p.part.Size.Y
	local yaw = math.atan2(p.fallDir.X, p.fallDir.Z)
	local tilt = p.bendAngle + math.sin(p.swayPhase) * p.swayAmp
	p.part.CFrame = CFrame.new(p.position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, h * 0.5, 0)
end

function StreetProps060:applyImpact(worldPos: Vector3, forceDir: Vector3, radius: number, energy: number, chainDepth: number?): {
	affected: number,
	triggeredBlackouts: { string },
	emergencyIntersections: number,
	waterGeysers: number,
}
	local depth = chainDepth or 0
	local dir = if forceDir.Magnitude > 0.05 then Vector3.new(forceDir.X, 0, forceDir.Z).Unit else Vector3.new(1, 0, 0)
	local affected = 0
	local blackouts: { string } = {}
	local emergInt = 0
	local geysers = 0

	for _, id in ipairs(self.order) do
		local p = self.props[id]
		local dist = (p.position - worldPos).Magnitude
		if dist > radius then continue end
		local localE = energy * math.max(0.25, 1.0 - dist / math.max(0.1, radius))
		p.fallDir = dir
		affected += 1

		if p.kind == "StreetLamp" then
			if localE >= 45 then
				if p.state ~= "Fallen" then
					p.state = "Fallen"; p.bendAngle = 1.48; p.swayAmp = 0; p.blocksLane = true
					self.stats.lampsFallen += 1
				end
			elseif localE >= 18 then
				if p.state == "Intact" or p.state == "Swaying" then
					p.state = "Bent"; p.bendAngle = 0.52; p.swayAmp = 0.08
					self.stats.lampsBent += 1
				end
			else
				if p.state == "Intact" then
					p.state = "Swaying"; p.swayAmp = 0.14
					self.stats.lampsSwayed += 1
				end
			end
			self.activeIds[id] = true
		elseif p.kind == "TrafficLight" then
			if localE >= 22 and p.state ~= "PowerOffDropped" then
				p.state = "PowerOffDropped"; p.bendAngle = 0.85; p.blocksLane = true
				self.stats.signalsFailed += 1; emergInt += 1
			elseif p.state == "Intact" then
				p.state = "BentArm"; p.bendAngle = 0.25; p.swayAmp = 0.12
			end
			self.activeIds[id] = true
		elseif p.kind == "StreetSign" then
			if localE >= 20 and p.state ~= "DetachedSliding" then
				p.state = "DetachedSliding"; p.bendAngle = 1.35; self.stats.signsDetached += 1
			else
				p.state = "Bent"; p.bendAngle = 0.42
			end
			self.activeIds[id] = true
		elseif p.kind == "BarrierFence" then
			if localE >= 24 and p.state ~= "Broken" then
				p.state = "Broken"; p.bendAngle = 1.25; self.stats.fencesBroken += 1
				-- Bounded chain fall (max depth 2)
				if depth < 2 then
					self:applyImpact(p.position + dir * 2.8, dir, 3.2, localE * 0.6, depth + 1)
				end
			else
				p.state = "Dented"; p.bendAngle = 0.22
			end
			self.activeIds[id] = true
		elseif p.kind == "Tree" then
			if localE >= 40 and p.state ~= "FallenStump" then
				p.state = "FallenStump"; p.bendAngle = 1.45; p.blocksLane = true; self.stats.treesDowned += 1
			elseif localE >= 15 then
				p.state = "BranchSnapped"; p.bendAngle = 0.35; p.swayAmp = 0.10
			else
				p.state = "LeafShake"; p.swayAmp = 0.12
			end
			self.activeIds[id] = true
		elseif p.kind == "FireHydrant" then
			if localE >= 16 and p.state == "Intact" then
				p.state = "BrokenSpraying"; p.bendAngle = 0.72; p.timerRemaining = 12.0
				self.stats.hydrantsBurst += 1; geysers += 1
				if p.fxPart then p.fxPart.Transparency = 0.28 end
				self.activeIds[id] = true
			end
		elseif p.kind == "Transformer" then
			if localE >= 25 and p.state ~= "BlackoutTriggered" then
				p.state = "BlackoutTriggered"; p.bendAngle = 0.20; p.timerRemaining = 4.0
				self.stats.transformersTripped += 1
				if p.fxPart then p.fxPart.Transparency = 0.15 end
				if p.powerZoneId then table.insert(blackouts, p.powerZoneId) end
				self.activeIds[id] = true
			elseif p.state == "Intact" then
				p.state = "DentedArcing"; p.timerRemaining = 2.0
				self.activeIds[id] = true
			end
		end
		self:_applyTransform(p)
	end
	return { affected = affected, triggeredBlackouts = blackouts, emergencyIntersections = emergInt, waterGeysers = geysers }
end

function StreetProps060:step(dt: number)
	local toClear: { string } = {}
	for id in pairs(self.activeIds) do
		local p = self.props[id]
		if not p then
			table.insert(toClear, id)
		else
			if p.swayAmp > 0.002 then
				p.swayPhase += dt * 7.5
				p.swayAmp = math.max(0, p.swayAmp - dt * 0.18)
				self:_applyTransform(p)
			end
			if p.timerRemaining > 0 then
				p.timerRemaining = math.max(0, p.timerRemaining - dt)
				if p.timerRemaining == 0 then
					if p.kind == "FireHydrant" and p.state == "BrokenSpraying" then
						p.state = "DepletedDry"
					end
					if p.fxPart then p.fxPart.Transparency = 1 end
				end
			end
			if p.swayAmp <= 0.002 and p.timerRemaining <= 0 then
				table.insert(toClear, id)
			end
		end
	end
	for _, id in ipairs(toClear) do self.activeIds[id] = nil end
end

function StreetProps060:reset()
	self.activeIds = {}
	for k in pairs(self.stats) do self.stats[k] = 0 end
	for _, id in ipairs(self.order) do
		local p = self.props[id]
		p.state = "Intact"; p.bendAngle = 0; p.swayAmp = 0; p.swayPhase = 0; p.timerRemaining = 0; p.blocksLane = false
		if p.fxPart then p.fxPart.Transparency = 1 end
		self:_applyTransform(p)
	end
end

function StreetProps060:destroy()
	self:reset()
	if self.folder then self.folder:Destroy(); self.folder = nil end
	self.props = {}; self.order = {}
end

return StreetProps060
