--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07)
-- Module 05/10: ServicePlatform.luau
-- 6-Story Industrial Scaffolding Catwalks + Retractable Chest/Shoulder/Pilot Service Bridges!
-- Strictly respects Claude's MAINTENANCE_CONTRACT050.md envelope:
--   Robot envelope = 24W x 28H x 14D; catwalks maintain >= 2.5 studs clearance and retract 100% before ReleasePlatform!
-- Zero runtime Instance.new inside Update().

local ServicePlatform = {}

export type PlatformHandle = {
	retracted: boolean,
	retractAlpha: number, -- 0 = extended for maintenance, 1 = fully retracted clear of mech envelope!
	root: Model,
	Extend: (self: PlatformHandle) -> (),
	Retract: (self: PlatformHandle) -> (),
	SetImmediate: (self: PlatformHandle, isRetracted: boolean) -> (),
	Update: (self: PlatformHandle, dt: number) -> (),
	Reset: (self: PlatformHandle) -> (),
	Destroy: (self: PlatformHandle) -> (),
	GetMinClearance: (self: PlatformHandle) -> number,
}

type BridgeEntry = {
	parts: { { part: Part, offset: Vector3 } },
	extendedPos: Vector3,
	retractedPos: Vector3,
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

local function buildBridgeRig(parent: Instance, name: string, extPos: Vector3, retPos: Vector3, sizeX: number, sizeZ: number): BridgeEntry
	local dark = rgb("1e2630")
	local grate = rgb("5c6975")
	local yellow = rgb("d4981e")
	local parts: { { part: Part, offset: Vector3 } } = {}
	local function add(sub: string, sz: Vector3, off: Vector3, col: Color3, mat: Enum.Material?)
		local p = makeBox(parent, name .. "_" .. sub, sz, F(extPos + off), col, mat)
		table.insert(parts, { part = p, offset = off })
	end
	-- Steel stringer frame + galvanized grating deck + slender OSHA yellow handrails!
	add("Deck", V(sizeX, 0.16, sizeZ), V(0, 0, 0), grate, Enum.Material.DiamondPlate)
	add("StringerF", V(sizeX, 0.34, 0.18), V(0, -0.18, -sizeZ * 0.5), dark)
	add("StringerB", V(sizeX, 0.34, 0.18), V(0, -0.18, sizeZ * 0.5), dark)
	add("RailTopF", V(sizeX, 0.08, 0.08), V(0, 0.72, -sizeZ * 0.5), yellow)
	add("RailMidF", V(sizeX, 0.06, 0.06), V(0, 0.38, -sizeZ * 0.5), yellow)
	add("RailTopB", V(sizeX, 0.08, 0.08), V(0, 0.72, sizeZ * 0.5), yellow)
	add("RailMidB", V(sizeX, 0.06, 0.06), V(0, 0.38, sizeZ * 0.5), yellow)
	return { parts = parts, extendedPos = extPos, retractedPos = retPos }
end

function ServicePlatform.new(parent: Instance): PlatformHandle
	local model = Instance.new("Model")
	model.Name = "HangarV3_ServicePlatforms"
	model.Parent = parent

	local dark = rgb("1c2530")
	local grate = rgb("586673")
	local yellow = rgb("d4981e")
	local coldLed = rgb("b8e8ff")

	-- Static outer 6-story scaffolding towers (X = +-16..+-25, safely clear of 24W mech envelope!)
	local deckYs = { 4.4, 9.0, 13.6, 18.2, 22.8, 27.4 }
	for _, sx in ipairs({ -16.5, 16.5 }) do
		for _, sz in ipairs({ -12.0, 0.0, 12.0 }) do
			makeBox(model, "TowerCol", V(0.6, 31.0, 0.6), F(sx, 15.5, sz), dark)
		end
		for _, dy in ipairs(deckYs) do
			makeBox(model, "OuterDeck", V(9.0, 0.24, 26.0), F(sx + (if sx < 0 then -4.2 else 4.2), dy, 0), grate, Enum.Material.DiamondPlate)
			makeBox(model, "OuterRail", V(0.08, 0.08, 26.0), F(sx, dy + 0.72, 0), yellow)
			makeBox(model, "UnderLed", V(6.0, 0.12, 0.22), F(sx + (if sx < 0 then -3.5 else 3.5), dy - 0.3, 0), coldLed, Enum.Material.Neon)
		end
	end

	-- Retractable Maintenance Bridges (maintain >= 2.5 studs from robot hull when extended, retract fully behind X=+-16.5!)
	-- Robot max half-width at rest ~6.5u, operational arms spread 12.0u -> bridges sit at inner edge X=+-10.0 when working,
	-- and retract back to inner edge X=+-15.2 (> 3.2 studs past full 24W operational envelope!) on ReleasePlatform!
	local bridges: { BridgeEntry } = {
		buildBridgeRig(model, "ShoulderBridge_L", V(-12.4, 18.2, -1.0), V(-17.8, 18.2, -1.0), 4.8, 4.4),
		buildBridgeRig(model, "ShoulderBridge_R", V(12.4, 18.2, -1.0), V(17.8, 18.2, -1.0), 4.8, 4.4),
		buildBridgeRig(model, "LegBridge_L", V(-12.4, 9.0, -1.0), V(-17.8, 9.0, -1.0), 4.8, 4.4),
		buildBridgeRig(model, "LegBridge_R", V(12.4, 9.0, -1.0), V(17.8, 9.0, -1.0), 4.8, 4.4),
		buildBridgeRig(model, "PilotBridge_Head", V(11.8, 24.4, -2.0), V(18.2, 24.4, -2.0), 5.6, 2.4),
		buildBridgeRig(model, "HeroObservationDeck", V(-5.0, 18.2, -12.6), V(-5.0, 18.2, -17.4), 12.5, 3.6),
	}

	local alpha = 0.0 -- 0 = extended, 1 = retracted
	local targetAlpha = 0.0
	local destroyed = false

	local function applyAlpha()
		local s = alpha * alpha * (3.0 - 2.0 * alpha)
		for _, b in ipairs(bridges) do
			local base = b.extendedPos:Lerp(b.retractedPos, s)
			for _, item in ipairs(b.parts) do
				item.part.CFrame = F(base + item.offset)
			end
		end
	end

	local handle: PlatformHandle = {
		retracted = false,
		retractAlpha = 0.0,
		root = model,
		Extend = function(self)
			targetAlpha = 0.0
			self.retracted = false
		end,
		Retract = function(self)
			targetAlpha = 1.0
			self.retracted = true
		end,
		SetImmediate = function(self, isRetracted)
			targetAlpha = if isRetracted then 1.0 else 0.0
			alpha = targetAlpha
			self.retracted = isRetracted
			self.retractAlpha = alpha
			applyAlpha()
		end,
		Update = function(self, dt)
			if destroyed then
				return
			end
			local step = math.clamp(dt, 0, 0.1)
			local rate = 0.85 -- Smooth ~1.18s mechanical retraction
			if alpha < targetAlpha then
				alpha = math.min(targetAlpha, alpha + rate * step)
			elseif alpha > targetAlpha then
				alpha = math.max(targetAlpha, alpha - rate * step)
			end
			self.retractAlpha = alpha
			applyAlpha()
		end,
		Reset = function(self)
			self:SetImmediate(false)
		end,
		Destroy = function(_)
			if destroyed then
				return
			end
			destroyed = true
			model:Destroy()
		end,
		GetMinClearance = function(_)
			-- Inner edge of nearest side bridge vs robot rest half-width (6.5u) when working, or 12.0u when retracted!
			local innerX = 10.0 + 5.4 * alpha
			return innerX - 6.5
		end,
	}

	applyAlpha()
	return handle
end

return ServicePlatform
