--!strict
-- TITAN SYNC ALPHA 0.8.0 — M10 STRUCTURAL DESTRUCTION GRAPH (8 PARTS, LEVELS 0..7)
-- Strict structural realism laws:
--   1) Every building models 8 explicit structural sub-components:
--      Foundation, Core, Columns (Left/Right/Front/Back), FloorSlabs, Facade (Left/Right/Front/Back),
--      Glass, SimpleInterior, Roof
--   2) Levels 0..7:
--      0=Intact, 1=ScratchCrack, 2=GlassBreak, 3=StructuralDamage,
--      4=PartialCollapse, 5=Unstable, 6=ChainCollapse, 7=Rubble
--   3) Light touches NEVER collapse a building
--   4) Directional localization: left-side hit breaks left facade/columns first
--   5) Vertical localization: upper-floor hit NEVER breaks Foundation
--   6) Conditional collapse: ONLY collapses when supportIntegrity falls below collapseThreshold,
--      can arrest mid-collapse (Level 4/5 stable partial ruin), falls along impact direction + weak side
--   7) Server-confirmation gate: major state collapse requires confirmed=true (matches Claude CombatWorld.payload070),
--      while client spawns pooled small debris strictly capped!

local M = {}

export type StructuralPart =
	"Foundation"
	| "Core"
	| "Columns"
	| "FloorSlabs"
	| "Facade"
	| "Glass"
	| "SimpleInterior"
	| "Roof"

export type SideKey = "Left" | "Right" | "Front" | "Back"

export type DestructionLevel = number -- 0..7
M.LEVEL_NAMES = {
	[0] = "Intact",
	[1] = "ScratchCrack",
	[2] = "GlassBreak",
	[3] = "StructuralDamage",
	[4] = "PartialCollapse",
	[5] = "Unstable",
	[6] = "ChainCollapse",
	[7] = "Rubble",
}

export type BuildingNode = {
	id: string,
	center: Vector3,
	size: Vector3, -- (sx, sy, sz)
	materialClass: string,
	destructible: boolean,
	level: DestructionLevel,
	parts: { [StructuralPart]: number }, -- 0..100 integrity
	sideColumns: { [SideKey]: number }, -- 0..100 directional columns
	sideFacade: { [SideKey]: number }, -- 0..100 directional facade
	supportIntegrity: number, -- weighted Foundation + Core + Columns
	leanVector: Vector3,
	leanDeg: number,
	collapseArrested: boolean,
	collapseDirection: Vector3,
	rubbleHeight: number,
	pendingServerCollapse: boolean,
}

export type ImpactRequest = {
	buildingId: string,
	hitPosition: Vector3,
	hitDirection: Vector3,
	impulse: number, -- physical impact impulse (light < 45, med 45..140, heavy 140..320, colossal > 320)
	radius: number,
	confirmed: boolean?, -- server authority flag (false -> glass/scratches/client debris only; major collapse waits!)
}

export type ImpactResult = {
	accepted: boolean,
	buildingId: string,
	prevLevel: number,
	newLevel: number,
	hitSide: SideKey,
	hitHeightNorm: number,
	foundationDamaged: boolean,
	collapsedNow: boolean,
	arrestedMidCollapse: boolean,
	debrisSpawned: number,
	fallDirection: Vector3,
}

local MATERIAL_RESIST: { [string]: number } = {
	Glass = 0.55,
	Brick = 0.80,
	Office = 0.90,
	Concrete = 1.00,
	Stone = 1.15,
	Steel = 1.35,
	Rock = 1.80,
}

local function makeFreshNode(id: string, center: Vector3, size: Vector3, matClass: string?, destructible: boolean?): BuildingNode
	return {
		id = id,
		center = center,
		size = size,
		materialClass = matClass or "Concrete",
		destructible = if destructible == nil then true else destructible,
		level = 0,
		parts = {
			Foundation = 100,
			Core = 100,
			Columns = 100,
			FloorSlabs = 100,
			Facade = 100,
			Glass = 100,
			SimpleInterior = 100,
			Roof = 100,
		},
		sideColumns = { Left = 100, Right = 100, Front = 100, Back = 100 },
		sideFacade = { Left = 100, Right = 100, Front = 100, Back = 100 },
		supportIntegrity = 100,
		leanVector = Vector3.zero,
		leanDeg = 0,
		collapseArrested = false,
		collapseDirection = Vector3.zero,
		rubbleHeight = 0,
		pendingServerCollapse = false,
	}
end

local function computeSide(center: Vector3, hitPos: Vector3): SideKey
	local dx = hitPos.X - center.X
	local dz = hitPos.Z - center.Z
	if math.abs(dx) >= math.abs(dz) then
		return if dx < 0 then "Left" else "Right"
	else
		return if dz < 0 then "Front" else "Back"
	end
end

local function sideUnitVector(side: SideKey): Vector3
	if side == "Left" then return Vector3.new(-1, 0, 0) end
	if side == "Right" then return Vector3.new(1, 0, 0) end
	if side == "Front" then return Vector3.new(0, 0, -1) end
	return Vector3.new(0, 0, 1)
end

function M.new(debrisCap: number?)
	local self: any = {
		buildings = {} :: { [string]: BuildingNode },
		initialSpecs = {} :: { { id: string, center: Vector3, size: Vector3, materialClass: string, destructible: boolean } },
		debrisCap = debrisCap or 120,
		activeDebris = 0,
		totalImpacts = 0,
	}

	function self.registerBuilding(s: any, id: string, center: Vector3, size: Vector3, matClass: string?, destructible: boolean?): BuildingNode
		local node = makeFreshNode(id, center, size, matClass, destructible)
		s.buildings[id] = node
		table.insert(s.initialSpecs, {
			id = id,
			center = center,
			size = size,
			materialClass = node.materialClass,
			destructible = node.destructible,
		})
		return node
	end

	function self.getBuilding(s: any, id: string): BuildingNode?
		return s.buildings[id]
	end

	function self.applyImpact(s: any, req: ImpactRequest): ImpactResult
		local b = s.buildings[req.buildingId]
		if not b or not b.destructible then
			return {
				accepted = false,
				buildingId = req.buildingId,
				prevLevel = if b then b.level else 0,
				newLevel = if b then b.level else 0,
				hitSide = "Front",
				hitHeightNorm = 0.5,
				foundationDamaged = false,
				collapsedNow = false,
				arrestedMidCollapse = false,
				debrisSpawned = 0,
				fallDirection = Vector3.zero,
			}
		end

		s.totalImpacts += 1
		local prevLevel = b.level
		local resist = MATERIAL_RESIST[b.materialClass] or 1.0
		local effectiveImpulse = math.max(0, req.impulse) / resist

		local hitSide = computeSide(b.center, req.hitPosition)
		local baseY = b.center.Y - b.size.Y * 0.5
		local hitHeightNorm = math.clamp((req.hitPosition.Y - baseY) / math.max(1, b.size.Y), 0, 1)
		local isConfirmed = if req.confirmed == nil then true else req.confirmed

		-- LAW 1: Light touches (< 45 effective impulse) ONLY cause cosmetic scratches / minor glass cracks, NEVER collapse!
		if effectiveImpulse < 45 then
			b.parts.Facade = math.max(85, b.parts.Facade - effectiveImpulse * 0.12)
			b.sideFacade[hitSide] = math.max(78, b.sideFacade[hitSide] - effectiveImpulse * 0.25)
			b.parts.Glass = math.max(72, b.parts.Glass - effectiveImpulse * 0.35)
			if b.level < 1 and effectiveImpulse >= 12 then
				b.level = 1
			end
			local debris = math.min(3, math.max(0, s.debrisCap - s.activeDebris))
			s.activeDebris += debris
			return {
				accepted = true,
				buildingId = b.id,
				prevLevel = prevLevel,
				newLevel = b.level,
				hitSide = hitSide,
				hitHeightNorm = hitHeightNorm,
				foundationDamaged = false,
				collapsedNow = false,
				arrestedMidCollapse = false,
				debrisSpawned = debris,
				fallDirection = Vector3.zero,
			}
		end

		-- LAW 2 & 3: Directional (hitSide first) + Vertical localization (high hits NEVER damage Foundation!)
		local glassDmg = math.min(100, effectiveImpulse * 0.55)
		local facadeDmg = math.min(100, effectiveImpulse * 0.34)
		local colDmg = math.min(100, math.max(0, effectiveImpulse - 55) * 0.28)
		local coreDmg = math.min(100, math.max(0, effectiveImpulse - 110) * 0.22)

		b.parts.Glass = math.max(0, b.parts.Glass - glassDmg)
		b.sideFacade[hitSide] = math.max(0, b.sideFacade[hitSide] - facadeDmg * 1.35)
		b.parts.Facade = (b.sideFacade.Left + b.sideFacade.Right + b.sideFacade.Front + b.sideFacade.Back) * 0.25

		if hitHeightNorm > 0.72 then
			-- Upper-floor / roof impact: damages Roof & upper FloorSlabs & upper sideFacade, NEVER Foundation!
			b.parts.Roof = math.max(0, b.parts.Roof - facadeDmg * 1.1)
			b.parts.FloorSlabs = math.max(0, b.parts.FloorSlabs - colDmg * 0.85)
			b.parts.SimpleInterior = math.max(0, b.parts.SimpleInterior - facadeDmg * 0.65)
			b.sideColumns[hitSide] = math.max(0, b.sideColumns[hitSide] - colDmg * 0.45)
		elseif hitHeightNorm >= 0.22 then
			-- Mid-story impact: breaches facade + interior + local side columns, Foundation stays untouched!
			b.sideColumns[hitSide] = math.max(0, b.sideColumns[hitSide] - colDmg * 1.25)
			b.parts.FloorSlabs = math.max(0, b.parts.FloorSlabs - colDmg * 0.70)
			b.parts.SimpleInterior = math.max(0, b.parts.SimpleInterior - facadeDmg * 0.85)
			b.parts.Core = math.max(0, b.parts.Core - coreDmg * 0.75)
		else
			-- Low base impact: directly loads side columns, core, and Foundation (when strong enough)
			b.sideColumns[hitSide] = math.max(0, b.sideColumns[hitSide] - colDmg * 1.45)
			b.parts.Core = math.max(0, b.parts.Core - coreDmg * 1.05)
			if effectiveImpulse >= 120 then
				b.parts.Foundation = math.max(0, b.parts.Foundation - (effectiveImpulse - 110) * 0.30)
			end
		end

		local foundationDamaged = (hitHeightNorm < 0.22 and effectiveImpulse >= 120)
		b.parts.Columns = (b.sideColumns.Left + b.sideColumns.Right + b.sideColumns.Front + b.sideColumns.Back) * 0.25
		b.supportIntegrity = b.parts.Foundation * 0.35 + b.parts.Core * 0.35 + b.parts.Columns * 0.30

		-- Compute natural lean & fall vector along impact direction + weakest column side
		local weakestSide: SideKey = hitSide
		local weakestVal = b.sideColumns[hitSide]
		for _, sk in ipairs({ "Left", "Right", "Front", "Back" } :: { SideKey }) do
			if b.sideColumns[sk] < weakestVal then
				weakestVal = b.sideColumns[sk]
				weakestSide = sk
			end
		end
		local horizImpact = Vector3.new(req.hitDirection.X, 0, req.hitDirection.Z)
		local impactUnit = if horizImpact.Magnitude > 0.01 then horizImpact.Unit else sideUnitVector(weakestSide)
		local fallDir = (impactUnit * 0.65 + sideUnitVector(weakestSide) * 0.35)
		if fallDir.Magnitude > 0.01 then
			fallDir = fallDir.Unit
		end

		-- Determine progressive level 0..7
		local targetLevel = b.level
		if b.supportIntegrity <= 14 then
			targetLevel = 7 -- Rubble
		elseif b.supportIntegrity <= 28 then
			targetLevel = 6 -- ChainCollapse
		elseif b.supportIntegrity <= 44 then
			targetLevel = 5 -- Unstable
		elseif b.supportIntegrity <= 62 or b.sideColumns[hitSide] <= 22 then
			targetLevel = 4 -- PartialCollapse (can arrest here!)
		elseif b.parts.Columns < 85 or b.parts.Facade < 70 then
			targetLevel = math.max(targetLevel, 3) -- StructuralDamage
		elseif b.parts.Glass < 65 then
			targetLevel = math.max(targetLevel, 2) -- GlassBreak
		else
			targetLevel = math.max(targetLevel, 1) -- ScratchCrack
		end

		-- Server authority gate: unconfirmed events cap at Level 3 (visual glass/facade/debris only)
		local collapsedNow = false
		local arrestedMid = false
		if not isConfirmed and targetLevel >= 4 then
			b.pendingServerCollapse = true
			targetLevel = math.min(targetLevel, 3)
		else
			b.pendingServerCollapse = false
			if targetLevel >= 4 and prevLevel < 4 then
				collapsedNow = true
				b.collapseDirection = fallDir
				if targetLevel == 4 or targetLevel == 5 then
					-- Arrested partial collapse when core & opposite columns still hold!
					b.collapseArrested = true
					arrestedMid = true
					b.leanVector = fallDir
					b.leanDeg = if targetLevel == 4 then 8.5 else 18.0
				else
					b.collapseArrested = false
					b.leanVector = fallDir
					b.leanDeg = if targetLevel == 6 then 46.0 else 84.0
					b.rubbleHeight = math.max(4.0, b.size.Y * 0.14)
				end
			elseif targetLevel >= 6 then
				b.collapseArrested = false
				b.collapseDirection = fallDir
				b.leanDeg = if targetLevel == 6 then 48.0 else 86.0
				b.rubbleHeight = math.max(4.0, b.size.Y * 0.15)
			end
		end

		b.level = math.max(b.level, targetLevel)
		local wantDebris = math.min(18, math.floor(effectiveImpulse / 22) + (if collapsedNow then 8 else 2))
		local debrisSpawned = math.min(wantDebris, math.max(0, s.debrisCap - s.activeDebris))
		s.activeDebris += debrisSpawned

		return {
			accepted = true,
			buildingId = b.id,
			prevLevel = prevLevel,
			newLevel = b.level,
			hitSide = hitSide,
			hitHeightNorm = hitHeightNorm,
			foundationDamaged = foundationDamaged,
			collapsedNow = collapsedNow,
			arrestedMidCollapse = arrestedMid,
			debrisSpawned = debrisSpawned,
			fallDirection = b.collapseDirection,
		}
	end

	function self.recycleDebris(s: any, count: number)
		s.activeDebris = math.max(0, s.activeDebris - math.max(0, count))
	end

	function self.resetAll(s: any)
		s.activeDebris = 0
		s.totalImpacts = 0
		for _, spec in ipairs(s.initialSpecs) do
			s.buildings[spec.id] = makeFreshNode(spec.id, spec.center, spec.size, spec.materialClass, spec.destructible)
		end
	end

	function self.destroy(s: any)
		table.clear(s.buildings)
		table.clear(s.initialSpecs)
		s.activeDebris = 0
	end

	return self
end

return M
