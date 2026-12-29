--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07)
-- Module 07/10: HangarDoor.luau
-- Colossal 32W x 34H Twin Naval Armored Deployment Blast Doors (at Z = -34 facing sea/battlefield)
-- + Structural Hinge Jambs + Amber Warning Beacons + Smooth Hydraulic Slide + Clean Reset/Skip!
-- Zero runtime Instance.new inside Update().

local HangarDoor = {}

export type DoorHandle = {
	isOpen: boolean,
	openAlpha: number, -- 0 = sealed closed, 1 = fully opened (34+ studs clear width!)
	root: Model,
	Open: (self: DoorHandle) -> (),
	Close: (self: DoorHandle) -> (),
	SetImmediate: (self: DoorHandle, opened: boolean) -> (),
	Update: (self: DoorHandle, dt: number) -> (),
	Reset: (self: DoorHandle) -> (),
	Destroy: (self: DoorHandle) -> (),
	GetClearWidth: (self: DoorHandle) -> number,
}

local V, F = Vector3.new, CFrame.new
local rgb = Color3.fromHex

local function makeBox(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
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
	p.CFrame = cf
	p.Parent = parent
	return p
end

function HangarDoor.new(parent: Instance, gateZ: number?): DoorHandle
	local model = Instance.new("Model")
	model.Name = "HangarV3_DeploymentGate"
	model.Parent = parent

	local zPos = gateZ or -34.0
	local dark = rgb("1b232e")
	local steel = rgb("495866")
	local hazard = rgb("d4981e")
	local amber = rgb("ff961a")

	-- Massive static gate jambs & overhead lintel framing 34W x 34H opening
	makeBox(model, "GateJamb_L", V(14.0, 36.0, 3.2), F(-24.5, 18.0, zPos), dark)
	makeBox(model, "GateJamb_R", V(14.0, 36.0, 3.2), F(24.5, 18.0, zPos), dark)
	makeBox(model, "GateLintel", V(62.0, 5.2, 3.8), F(0, 37.5, zPos), dark)

	-- Twin armored sliding blast leaves (each 17.2W x 34H) + safety edge strips + beacons
	local leafL = makeBox(model, "BlastLeaf_L", V(17.2, 34.0, 2.2), F(-8.6, 17.0, zPos), steel)
	local leafR = makeBox(model, "BlastLeaf_R", V(17.2, 34.0, 2.2), F(8.6, 17.0, zPos), steel)
	local stripL = makeBox(model, "HazardEdge_L", V(0.55, 33.4, 2.4), F(-0.3, 17.0, zPos), hazard)
	local stripR = makeBox(model, "HazardEdge_R", V(0.55, 33.4, 2.4), F(0.3, 17.0, zPos), hazard)

	local beacons: { Part } = {}
	for _, bx in ipairs({ -12, -4, 4, 12 }) do
		table.insert(beacons, makeBox(model, "GateBeacon", V(1.3, 0.75, 0.5), F(bx, 34.6, zPos + 2.0), amber, Enum.Material.Neon))
	end

	-- Explicit Claude/Codex Door Hinge & Travel Markers
	local markerL = makeBox(model, "DoorPivot_L", V(0.8, 0.8, 0.8), F(-17.2, 17.0, zPos), rgb("42f5ff"), Enum.Material.Neon)
	markerL.Transparency = 1
	local markerR = makeBox(model, "DoorPivot_R", V(0.8, 0.8, 0.8), F(17.2, 17.0, zPos), rgb("42f5ff"), Enum.Material.Neon)
	markerR.Transparency = 1

	local alpha = 0.0
	local targetAlpha = 0.0
	local clock = 0.0
	local destroyed = false
	local maxSlide = 17.5 -- Opens 35.0 studs clear width (well past 24W robot envelope!)

	local function layoutDoors()
		local s = alpha * alpha * (3.0 - 2.0 * alpha)
		local slide = maxSlide * s
		leafL.CFrame = F(-8.6 - slide, 17.0, zPos)
		leafR.CFrame = F(8.6 + slide, 17.0, zPos)
		stripL.CFrame = F(-0.3 - slide, 17.0, zPos)
		stripR.CFrame = F(0.3 + slide, 17.0, zPos)
	end

	local handle: DoorHandle = {
		isOpen = false,
		openAlpha = 0.0,
		root = model,
		Open = function(self)
			targetAlpha = 1.0
			self.isOpen = true
		end,
		Close = function(self)
			targetAlpha = 0.0
			self.isOpen = false
		end,
		SetImmediate = function(self, opened)
			targetAlpha = if opened then 1.0 else 0.0
			alpha = targetAlpha
			self.isOpen = opened
			self.openAlpha = alpha
			layoutDoors()
		end,
		Update = function(self, dt)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			clock += step
			local rate = 0.42 -- Massive ~2.4s weighted naval blast-door travel!
			local moving = math.abs(targetAlpha - alpha) > 0.002
			if alpha < targetAlpha then
				alpha = math.min(targetAlpha, alpha + rate * step)
			elseif alpha > targetAlpha then
				alpha = math.max(targetAlpha, alpha - rate * step)
			end
			self.openAlpha = alpha
			layoutDoors()

			local flash = if moving then (0.05 + 0.55 * (0.5 + 0.5 * math.sin(clock * 10.0))) else (if alpha > 0.9 then 0.12 else 0.65)
			for _, b in ipairs(beacons) do
				b.Transparency = flash
			end
		end,
		Reset = function(self)
			clock = 0
			self:SetImmediate(false)
		end,
		Destroy = function(_)
			if destroyed then
				return
			end
			destroyed = true
			model:Destroy()
		end,
		GetClearWidth = function(_)
			return 2.0 * maxSlide * alpha
		end,
	}

	layoutDoors()
	return handle
end

return HangarDoor
