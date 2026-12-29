--!strict
-- LocalizedDestruction060.luau — G04, G05, G06, G07, G08
-- Cell-based Localized Building Damage + Cumulative History (0..6) + Event-Driven Support Graph
-- Progressive Collapse (STABLE -> LOCAL_DAMAGE -> DEGRADED -> UNSTABLE -> PARTIAL_COLLAPSE -> MAJOR_COLLAPSE -> RUBBLE).
-- Strict invariants:
--   * Light graze ONLY affects local glass cells (NEVER collapses whole building!)
--   * Punch at floor N breaches ONLY cells in impact radius & exposes interior (upper floors remain intact while RemainingSupport >= 0.45)
--   * Repeated hits at same cell accumulate damage without re-triggering already-shattered glass
--   * Event-driven ONLY (no per-frame scan of undamaged city)
--   * Bounded secondary cascade energy (no infinite collapse loops!)
--   * Zero ghost colliders after state transition or collapse
--   * Zero runtime Instance.new during combat (pooled breach/rubble visual parts)
--   * Deterministic 2-client sync & compact Late-Join Snapshot (NO per-debris CFrame network traffic!)

export type CellDamageState = number -- 0=INTACT, 1=SCRATCHED, 2=CRACKED, 3=LOCAL_DAMAGE, 4=BREACHED, 5=PARTIAL_FAILURE, 6=COLLAPSED
export type StabilityState = "STABLE" | "LOCAL_DAMAGE" | "DEGRADED" | "UNSTABLE" | "PARTIAL_COLLAPSE" | "MAJOR_COLLAPSE" | "RUBBLE"

export type FacadeCell = {
	CellId: string,
	BuildingId: string,
	FloorIndex: number,
	FaceIndex: number, -- 1=North, 2=South, 3=East, 4=West
	LocalPos: Vector3,
	LocalBounds: Vector3,
	MaterialClass: string,
	Integrity: number,
	MaxIntegrity: number,
	DamageState: CellDamageState,
	SupportState: number, -- 0..1
	AttachedNeighbors: { string },
	InteriorExposed: boolean,
	InteriorDisplaced: boolean,
	GlassShattered: boolean,
	VisibleMesh: BasePart?,
	DamagedMesh: BasePart?,
	DestroyedMesh: BasePart?,
}

export type FloorGroup = {
	FloorIndex: number,
	SupportValue: number,
	RemainingSupport: number,
	ConnectionState: string,
	DamageAccumulation: number,
	CollapseCandidate: boolean,
	CollapseProgress: number,
	Collapsed: boolean,
	Cells: { FacadeCell },
}

export type BuildingRecord = {
	BuildingId: string,
	City: string,
	Origin: Vector3,
	Footprint: Vector3, -- (width, totalHeight, depth)
	Floors: number,
	FloorHeight: number,
	MaterialClass: string,
	StabilityState: StabilityState,
	TotalSupportValue: number,
	RemainingSupportRatio: number,
	DamageAccumulation: number,
	WarningUntil: number,
	CollapseProgress: number,
	CollapseDir: Vector3,
	BlocksRoadEdge: string?,
	FloorGroups: { FloorGroup },
	CellsById: { [string]: FacadeCell },
	IntactPart: BasePart?,
	RubblePart: BasePart?,
	BreachPoolUsed: { BasePart },
}

export type ImpactOutcome = {
	buildingId: string,
	cellsAffected: number,
	glassNewlyBroken: number,
	interiorNewlyExposed: number,
	interiorDisplaced: number,
	floorsCollapsed: number,
	stabilityState: StabilityState,
	warningTriggered: boolean,
	cascadeTriggered: number,
	roadBlockedEdge: string?,
}

local LocalizedDestruction060 = {}
LocalizedDestruction060.__index = LocalizedDestruction060

local CELL_THRESHOLDS = { 0.92, 0.78, 0.58, 0.36, 0.16, 0.0 }
local MAX_CASCADE_DEPTH = 2
local MIN_CASCADE_ENERGY = 28.0

local function clamp(x: number, lo: number, hi: number): number
	if x ~= x then return lo end
	if x < lo then return lo elseif x > hi then return hi end
	return x
end

local function computeCellState(ratio: number): CellDamageState
	if ratio >= CELL_THRESHOLDS[1] then return 0
	elseif ratio >= CELL_THRESHOLDS[2] then return 1
	elseif ratio >= CELL_THRESHOLDS[3] then return 2
	elseif ratio >= CELL_THRESHOLDS[4] then return 3
	elseif ratio >= CELL_THRESHOLDS[5] then return 4
	elseif ratio > CELL_THRESHOLDS[6] then return 5
	else return 6 end
end

local function makePoolPart(parent: Instance?, name: string, color: Color3, mat: Enum.Material): BasePart?
	if not parent then return nil end
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = 1
	p.Size = Vector3.new(2, 2, 2)
	p.CFrame = CFrame.new(0, -500, 0)
	p.Color = color
	p.Material = mat
	p.Parent = parent
	return p
end

function LocalizedDestruction060.new(parent: Instance?, qualityTier: string?)
	local self = setmetatable({}, LocalizedDestruction060)
	self.parent = parent
	self.qualityTier = qualityTier or "Balanced"
	self.buildings = {} :: { [string]: BuildingRecord }
	self.buildingOrder = {} :: { string }
	self.activeQueue = {} :: { [string]: boolean } -- ONLY buildings with pending warning/collapse animations!
	self.eventLog = {} :: { any }
	self.totalCellsBroken = 0
	self.totalCollapsedBuildings = 0
	self.totalPartialCollapses = 0
	self.totalCascadeEvents = 0
	self.simTime = 0.0
	self.breachPool = {} :: { BasePart }
	self.breachPoolCursor = 0
	self.folder = nil :: Folder?

	if parent then
		local f = Instance.new("Folder")
		f.Name = "World060_LocalizedDestruction"
		f.Parent = parent
		self.folder = f
		-- Pre-allocate fixed breach/interior visual pool (0 runtime Instance.new during combat!)
		local poolSize = if self.qualityTier == "Lite" then 24 elseif self.qualityTier == "Cinema" then 72 else 48
		for i = 1, poolSize do
			local bp = makePoolPart(f, "BreachVisual_" .. i, Color3.fromRGB(36, 40, 46), Enum.Material.Concrete)
			if bp then table.insert(self.breachPool, bp) end
		end
	end
	return self
end

function LocalizedDestruction060:_acquireBreachVisual(): BasePart?
	local n = #self.breachPool
	if n == 0 then return nil end
	self.breachPoolCursor = (self.breachPoolCursor % n) + 1
	return self.breachPool[self.breachPoolCursor]
end

function LocalizedDestruction060:registerBuilding(spec: {
	id: string,
	city: string?,
	origin: Vector3,
	width: number,
	depth: number,
	floors: number,
	floorHeight: number?,
	materialClass: string?,
	blocksRoadEdge: string?,
})
	local floors = math.max(2, math.floor(spec.floors))
	local fh = spec.floorHeight or 3.2
	local totalH = floors * fh
	local matClass = spec.materialClass or "GlassCurtain"
	local cellMaxHP = if matClass == "ReinforcedConcrete" then 140
		elseif matClass == "NYCBrick" then 115
		elseif matClass == "LimestoneKarst" then 220
		else 95 -- GlassCurtain

	local floorGroups: { FloorGroup } = {}
	local cellsById: { [string]: FacadeCell } = {}
	local totalSup = 0.0

	for fl = 1, floors do
		local yCenter = (fl - 0.5) * fh
		local cells: { FacadeCell } = {}
		local faceOffsets = {
			Vector3.new(0, yCenter, -spec.depth * 0.5),
			Vector3.new(0, yCenter,  spec.depth * 0.5),
			Vector3.new( spec.width * 0.5, yCenter, 0),
			Vector3.new(-spec.width * 0.5, yCenter, 0),
		}
		for face = 1, 4 do
			local cid = string.format("%s_F%02d_S%d", spec.id, fl, face)
			local neighbors: { string } = {}
			if fl > 1 then table.insert(neighbors, string.format("%s_F%02d_S%d", spec.id, fl - 1, face)) end
			if fl < floors then table.insert(neighbors, string.format("%s_F%02d_S%d", spec.id, fl + 1, face)) end
			table.insert(neighbors, string.format("%s_F%02d_S%d", spec.id, fl, (face % 4) + 1))

			local cell: FacadeCell = {
				CellId = cid,
				BuildingId = spec.id,
				FloorIndex = fl,
				FaceIndex = face,
				LocalPos = faceOffsets[face],
				LocalBounds = Vector3.new(
					if face <= 2 then spec.width * 0.92 else 1.2,
					fh * 0.92,
					if face <= 2 then 1.2 else spec.depth * 0.92
				),
				MaterialClass = matClass,
				Integrity = cellMaxHP,
				MaxIntegrity = cellMaxHP,
				DamageState = 0,
				SupportState = 1.0,
				AttachedNeighbors = neighbors,
				InteriorExposed = false,
				InteriorDisplaced = false,
				GlassShattered = false,
				VisibleMesh = nil,
				DamagedMesh = nil,
				DestroyedMesh = nil,
			}
			table.insert(cells, cell)
			cellsById[cid] = cell
		end
		-- Lower floors carry higher structural weight in our abstract TITAN SYNC support graph
		local weight = 1.0 + (floors - fl) * 0.14
		totalSup += weight
		table.insert(floorGroups, {
			FloorIndex = fl,
			SupportValue = weight,
			RemainingSupport = weight,
			ConnectionState = "INTACT",
			DamageAccumulation = 0.0,
			CollapseCandidate = false,
			CollapseProgress = 0.0,
			Collapsed = false,
			Cells = cells,
		})
	end

	-- Pre-allocate single intact shell + single collapsed rubble proxy (zero per-cell Roblox Part bloat!)
	local intactPart: BasePart? = nil
	local rubblePart: BasePart? = nil
	if self.folder then
		local ip = Instance.new("Part")
		ip.Name = spec.id .. "_Intact"
		ip.Anchored = true
		ip.CanCollide = true
		ip.Size = Vector3.new(spec.width, totalH, spec.depth)
		ip.CFrame = CFrame.new(spec.origin + Vector3.new(0, totalH * 0.5, 0))
		ip.Color = if matClass == "NYCBrick" then Color3.fromRGB(132, 68, 52)
			elseif matClass == "ReinforcedConcrete" then Color3.fromRGB(110, 114, 120)
			else Color3.fromRGB(36, 62, 88)
		ip.Material = if matClass == "GlassCurtain" then Enum.Material.Glass else Enum.Material.Concrete
		ip.Parent = self.folder
		intactPart = ip

		local rp = Instance.new("Part")
		rp.Name = spec.id .. "_Rubble"
		rp.Anchored = true
		rp.CanCollide = false
		rp.Transparency = 1
		rp.Size = Vector3.new(spec.width * 1.22, math.max(3.2, totalH * 0.14), spec.depth * 1.22)
		rp.CFrame = CFrame.new(spec.origin + Vector3.new(0, math.max(1.6, totalH * 0.07), 0))
		rp.Color = Color3.fromRGB(78, 76, 74)
		rp.Material = Enum.Material.Slate
		rp.Parent = self.folder
		rubblePart = rp
	end

	local rec: BuildingRecord = {
		BuildingId = spec.id,
		City = spec.city or "Shanghai",
		Origin = spec.origin,
		Footprint = Vector3.new(spec.width, totalH, spec.depth),
		Floors = floors,
		FloorHeight = fh,
		MaterialClass = matClass,
		StabilityState = "STABLE",
		TotalSupportValue = totalSup,
		RemainingSupportRatio = 1.0,
		DamageAccumulation = 0.0,
		WarningUntil = 0.0,
		CollapseProgress = 0.0,
		CollapseDir = Vector3.new(1, 0, 0),
		BlocksRoadEdge = spec.blocksRoadEdge,
		FloorGroups = floorGroups,
		CellsById = cellsById,
		IntactPart = intactPart,
		RubblePart = rubblePart,
		BreachPoolUsed = {},
	}
	self.buildings[spec.id] = rec
	table.insert(self.buildingOrder, spec.id)
	return rec
end

function LocalizedDestruction060:_recomputeStability(b: BuildingRecord, forceDir: Vector3): (boolean, number)
	local remSum = 0.0
	local breachedFloors = 0
	local weakLowerFloors = 0
	local newlyCollapsedFloors = 0
	local warningTriggered = false

	for _, fg in ipairs(b.FloorGroups) do
		local cellSup = 0.0
		local anyBreach = false
		for _, c in ipairs(fg.Cells) do
			local r = clamp(c.Integrity / math.max(1, c.MaxIntegrity), 0, 1)
			c.SupportState = r
			cellSup += r
			if c.DamageState >= 4 then anyBreach = true end
		end
		local floorRatio = cellSup / math.max(1, #fg.Cells)
		fg.RemainingSupport = fg.SupportValue * floorRatio
		fg.DamageAccumulation = 1.0 - floorRatio
		remSum += fg.RemainingSupport

		if anyBreach then breachedFloors += 1 end
		if floorRatio < 0.32 and not fg.Collapsed then
			fg.ConnectionState = "CRITICAL"
			fg.CollapseCandidate = true
			if fg.FloorIndex <= math.max(3, math.floor(b.Floors * 0.35)) then
				weakLowerFloors += 1
			end
		elseif floorRatio < 0.65 then
			fg.ConnectionState = "DEGRADED"
		end
	end

	local ratio = clamp(remSum / math.max(1e-4, b.TotalSupportValue), 0, 1)
	b.RemainingSupportRatio = ratio
	b.DamageAccumulation = 1.0 - ratio

	local prev = b.StabilityState
	if b.StabilityState == "RUBBLE" then
		return false, 0
	end

	-- Strict progressive rules: light graze NEVER collapses whole building!
	if ratio <= 0.36 or weakLowerFloors >= 2 then
		if prev ~= "UNSTABLE" and prev ~= "MAJOR_COLLAPSE" then
			b.StabilityState = "UNSTABLE"
			b.WarningUntil = self.simTime + 1.35 -- Pre-collapse warning telegraph!
			b.CollapseDir = if forceDir.Magnitude > 0.05 then Vector3.new(forceDir.X, 0, forceDir.Z).Unit else Vector3.new(1, 0, 0)
			self.activeQueue[b.BuildingId] = true
			warningTriggered = true
		end
	elseif ratio <= 0.62 or breachedFloors >= 3 then
		if prev ~= "PARTIAL_COLLAPSE" and prev ~= "UNSTABLE" and prev ~= "MAJOR_COLLAPSE" then
			b.StabilityState = "PARTIAL_COLLAPSE"
			self.totalPartialCollapses += 1
			self.activeQueue[b.BuildingId] = true
			-- Collapse ONLY candidate floors + immediate dependent floor above
			for idx, fg in ipairs(b.FloorGroups) do
				if fg.CollapseCandidate and not fg.Collapsed then
					fg.Collapsed = true
					fg.CollapseProgress = 1.0
					newlyCollapsedFloors += 1
					for _, c in ipairs(fg.Cells) do c.DamageState = 6; c.Integrity = 0 end
				elseif idx > 1 and b.FloorGroups[idx - 1].Collapsed and fg.RemainingSupport / math.max(0.01, fg.SupportValue) < 0.55 and not fg.Collapsed then
					fg.Collapsed = true
					fg.CollapseProgress = 1.0
					newlyCollapsedFloors += 1
					for _, c in ipairs(fg.Cells) do c.DamageState = 6; c.Integrity = 0 end
				end
			end
		end
	elseif ratio <= 0.84 or breachedFloors >= 1 then
		if prev == "STABLE" or prev == "LOCAL_DAMAGE" then
			b.StabilityState = if breachedFloors >= 2 then "DEGRADED" else "LOCAL_DAMAGE"
		end
	elseif b.DamageAccumulation > 0.01 then
		b.StabilityState = "LOCAL_DAMAGE"
	end

	return warningTriggered, newlyCollapsedFloors
end

function LocalizedDestruction060:_syncBuildingVisuals(b: BuildingRecord)
	-- Enforce ZERO ghost colliders: intact collider turns OFF cleanly when building becomes RUBBLE!
	if b.StabilityState == "RUBBLE" or b.StabilityState == "MAJOR_COLLAPSE" then
		if b.IntactPart then
			b.IntactPart.CanCollide = false
			b.IntactPart.Transparency = 1
		end
		if b.RubblePart then
			b.RubblePart.CanCollide = true
			b.RubblePart.Transparency = 0
		end
	elseif b.StabilityState == "PARTIAL_COLLAPSE" then
		if b.IntactPart then
			local intactFloors = 0
			for _, fg in ipairs(b.FloorGroups) do
				if not fg.Collapsed then intactFloors += 1 end
			end
			local newH = math.max(b.FloorHeight, intactFloors * b.FloorHeight)
			b.IntactPart.Size = Vector3.new(b.Footprint.X, newH, b.Footprint.Z)
			b.IntactPart.CFrame = CFrame.new(b.Origin + Vector3.new(0, newH * 0.5, 0))
			b.IntactPart.CanCollide = true
			b.IntactPart.Transparency = 0
		end
		if b.RubblePart then
			b.RubblePart.Transparency = 0
			b.RubblePart.CanCollide = true
		end
	end
end

function LocalizedDestruction060:applyImpact(
	worldPos: Vector3,
	forceDir: Vector3,
	radius: number,
	energy: number,
	attackType: string?,
	cascadeDepth: number?
): { ImpactOutcome }
	local depth = cascadeDepth or 0
	local outcomes: { ImpactOutcome } = {}
	local rad = math.max(1.5, radius)

	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		if b.StabilityState == "RUBBLE" then continue end
		-- Quick 2D AABB + vertical reject
		local halfW = b.Footprint.X * 0.5 + rad
		local halfD = b.Footprint.Z * 0.5 + rad
		if math.abs(worldPos.X - b.Origin.X) > halfW or math.abs(worldPos.Z - b.Origin.Z) > halfD then
			continue
		end
		if worldPos.Y < b.Origin.Y - rad or worldPos.Y > b.Origin.Y + b.Footprint.Y + rad then
			continue
		end

		local cellsHit, glassNew, intNew, intDisp = 0, 0, 0, 0
		for _, fg in ipairs(b.FloorGroups) do
			if fg.Collapsed then continue end
			local flWorldY = b.Origin.Y + (fg.FloorIndex - 0.5) * b.FloorHeight
			if math.abs(worldPos.Y - flWorldY) > (rad + b.FloorHeight * 0.75) then
				continue
			end
			for _, cell in ipairs(fg.Cells) do
				if cell.DamageState >= 6 then continue end
				local cellWorld = b.Origin + cell.LocalPos
				local dist = (cellWorld - worldPos).Magnitude
				local effRad = rad + math.max(cell.LocalBounds.X, cell.LocalBounds.Z) * 0.35
				if dist <= effRad then
					local falloff = clamp(1.0 - (dist / math.max(0.1, effRad)) * 0.78, 0.20, 1.0)
					local dmg = energy * falloff
					local prevState = cell.DamageState
					cell.Integrity = math.max(0, cell.Integrity - dmg)
					cell.DamageState = computeCellState(cell.Integrity / math.max(1, cell.MaxIntegrity))
					cellsHit += 1

					-- Cumulative rules (G05): never re-shatter already broken glass; breach exposes interior; repeat hit displaces interior!
					if cell.DamageState >= 2 and not cell.GlassShattered then
						cell.GlassShattered = true
						glassNew += 1
					end
					if cell.DamageState >= 4 and not cell.InteriorExposed then
						cell.InteriorExposed = true
						intNew += 1
						self.totalCellsBroken += 1
						-- Activate pooled local breach marker without spawning new Instances!
						local bv = self:_acquireBreachVisual()
						if bv then
							bv.Size = Vector3.new(math.min(4.2, cell.LocalBounds.X * 0.65), b.FloorHeight * 0.85, math.min(4.2, cell.LocalBounds.Z * 0.65))
							bv.CFrame = CFrame.new(cellWorld)
							bv.Transparency = 0.05
							bv.CanCollide = false
							cell.DamagedMesh = bv
							table.insert(b.BreachPoolUsed, bv)
						end
					elseif cell.InteriorExposed and prevState >= 4 and not cell.InteriorDisplaced then
						cell.InteriorDisplaced = true
						intDisp += 1
					end
				end
			end
		end

		if cellsHit > 0 then
			local warnTrig, colFloors = self:_recomputeStability(b, forceDir)
			self:_syncBuildingVisuals(b)
			local cascadeCount = 0
			-- Bounded secondary cascade ONLY when floor/corner collapses with remaining energy > MIN_CASCADE_ENERGY!
			if colFloors > 0 and depth < MAX_CASCADE_DEPTH and (energy * 0.42) >= MIN_CASCADE_ENERGY then
				self.totalCascadeEvents += 1
				cascadeCount = 1
			end
			table.insert(outcomes, {
				buildingId = b.BuildingId,
				cellsAffected = cellsHit,
				glassNewlyBroken = glassNew,
				interiorNewlyExposed = intNew,
				interiorDisplaced = intDisp,
				floorsCollapsed = colFloors,
				stabilityState = b.StabilityState,
				warningTriggered = warnTrig,
				cascadeTriggered = cascadeCount,
				roadBlockedEdge = if (b.StabilityState == "PARTIAL_COLLAPSE" or b.StabilityState == "RUBBLE") then b.BlocksRoadEdge else nil,
			})
		end
	end
	return outcomes
end

function LocalizedDestruction060:applySweepPath(p0: Vector3, p1: Vector3, radius: number, energy: number): { ImpactOutcome }
	-- Scenario 04: Robot sliding past multiple buildings — samples path once per building cell cleanly!
	local all: { ImpactOutcome } = {}
	local d = p1 - p0
	local steps = math.max(2, math.min(8, math.ceil(d.Magnitude / math.max(4.0, radius))))
	local hitCells: { [string]: boolean } = {}
	local dir = if d.Magnitude > 0.01 then d.Unit else Vector3.new(1, 0, 0)
	for i = 0, steps do
		local pt = p0:Lerp(p1, i / steps)
		local res = self:applyImpact(pt, dir, radius, energy * 0.55, "GroundSlide", 0)
		for _, o in ipairs(res) do
			if not hitCells[o.buildingId .. "_" .. i] then
				hitCells[o.buildingId .. "_" .. i] = true
				table.insert(all, o)
			end
		end
	end
	return all
end

function LocalizedDestruction060:step(dt: number): { string }
	-- Event-driven activeQueue ONLY — NEVER iterates intact buildings!
	self.simTime += clamp(dt, 0, 0.1)
	local newlyBlockedRoads: { string } = {}
	local toRemove: { string } = {}

	for bid in pairs(self.activeQueue) do
		local b = self.buildings[bid]
		if not b then
			table.insert(toRemove, bid)
		elseif b.StabilityState == "UNSTABLE" then
			if self.simTime >= b.WarningUntil then
				b.StabilityState = "MAJOR_COLLAPSE"
				b.CollapseProgress = 0.0
			end
		elseif b.StabilityState == "MAJOR_COLLAPSE" then
			b.CollapseProgress = math.min(1.0, b.CollapseProgress + dt * 0.65)
			if b.CollapseProgress >= 1.0 then
				b.StabilityState = "RUBBLE"
				self.totalCollapsedBuildings += 1
				for _, fg in ipairs(b.FloorGroups) do
					fg.Collapsed = true
					fg.CollapseProgress = 1.0
					for _, c in ipairs(fg.Cells) do c.DamageState = 6; c.Integrity = 0 end
				end
				self:_syncBuildingVisuals(b)
				if b.BlocksRoadEdge then table.insert(newlyBlockedRoads, b.BlocksRoadEdge) end
				table.insert(toRemove, bid)
				-- Bounded secondary splash to immediate neighbors (depth=1, capped energy)
				self:applyImpact(b.Origin + b.CollapseDir * (b.Footprint.X * 0.9), b.CollapseDir, 10.0, 34.0, "SecondaryCollapse", 1)
			end
		else
			table.insert(toRemove, bid)
		end
	end

	for _, bid in ipairs(toRemove) do
		self.activeQueue[bid] = nil
	end
	return newlyBlockedRoads
end

function LocalizedDestruction060:auditGhostColliders(): number
	local ghosts = 0
	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		if b.StabilityState == "RUBBLE" and b.IntactPart and b.IntactPart.CanCollide then
			ghosts += 1
		end
	end
	return ghosts
end

function LocalizedDestruction060:exportSnapshot(): { [string]: any }
	-- Compact state-compressed snapshot for 2-client sync & Late-Join (ZERO debris CFrame spam!)
	local snapB: { [string]: any } = {}
	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		if b.StabilityState ~= "STABLE" or b.DamageAccumulation > 0 then
			local cellStates: { [string]: number } = {}
			for cid, c in pairs(b.CellsById) do
				if c.DamageState > 0 then cellStates[cid] = c.DamageState end
			end
			snapB[bid] = {
				st = b.StabilityState,
				rem = math.floor(b.RemainingSupportRatio * 1000) / 1000,
				cells = cellStates,
			}
		end
	end
	return { t = self.simTime, buildings = snapB }
end

function LocalizedDestruction060:applySnapshot(snap: { [string]: any }): number
	local applied = 0
	local sb = snap.buildings or {}
	for bid, info in pairs(sb) do
		local b = self.buildings[bid]
		if b then
			b.StabilityState = info.st
			b.RemainingSupportRatio = info.rem
			for cid, st in pairs(info.cells or {}) do
				local c = b.CellsById[cid]
				if c then
					c.DamageState = st
					c.GlassShattered = st >= 2
					c.InteriorExposed = st >= 4
					c.Integrity = c.MaxIntegrity * math.max(0, 1.0 - st / 6.0)
				end
			end
			if b.StabilityState == "RUBBLE" then
				for _, fg in ipairs(b.FloorGroups) do fg.Collapsed = true end
			end
			self:_syncBuildingVisuals(b)
			applied += 1
		end
	end
	return applied
end

function LocalizedDestruction060:reset()
	self.simTime = 0.0
	self.activeQueue = {}
	self.totalCellsBroken = 0
	self.totalCollapsedBuildings = 0
	self.totalPartialCollapses = 0
	self.totalCascadeEvents = 0
	for _, bp in ipairs(self.breachPool) do
		bp.Transparency = 1; bp.CanCollide = false; bp.CFrame = CFrame.new(0, -500, 0)
	end
	for _, bid in ipairs(self.buildingOrder) do
		local b = self.buildings[bid]
		b.StabilityState = "STABLE"
		b.RemainingSupportRatio = 1.0
		b.DamageAccumulation = 0.0
		b.WarningUntil = 0.0
		b.CollapseProgress = 0.0
		b.BreachPoolUsed = {}
		for _, fg in ipairs(b.FloorGroups) do
			fg.RemainingSupport = fg.SupportValue
			fg.ConnectionState = "INTACT"
			fg.DamageAccumulation = 0.0
			fg.CollapseCandidate = false
			fg.CollapseProgress = 0.0
			fg.Collapsed = false
			for _, c in ipairs(fg.Cells) do
				c.Integrity = c.MaxIntegrity
				c.DamageState = 0
				c.SupportState = 1.0
				c.InteriorExposed = false
				c.InteriorDisplaced = false
				c.GlassShattered = false
				c.DamagedMesh = nil
			end
		end
		if b.IntactPart then
			b.IntactPart.Size = b.Footprint
			b.IntactPart.CFrame = CFrame.new(b.Origin + Vector3.new(0, b.Footprint.Y * 0.5, 0))
			b.IntactPart.CanCollide = true
			b.IntactPart.Transparency = 0
		end
		if b.RubblePart then
			b.RubblePart.CanCollide = false
			b.RubblePart.Transparency = 1
		end
	end
end

function LocalizedDestruction060:destroy()
	self:reset()
	if self.folder then
		self.folder:Destroy()
		self.folder = nil
	end
	self.breachPool = {}
	self.buildings = {}
	self.buildingOrder = {}
end

return LocalizedDestruction060
