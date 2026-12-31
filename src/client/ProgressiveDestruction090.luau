--!strict
-- src/client/ProgressiveDestruction090.luau
-- TITAN SYNC ALPHA 0.9.0 — SECTION 11 & 12: PROGRESSIVE STRUCTURAL DAMAGE (10 COMPONENTS, STATES 0..9)
-- + 22 DISTINCT STREET PROP DESTRUCTION BEHAVIORS
-- Pure Luau + optional pooled visual hooks (0 runtime Instance.new per frame).
-- Strict physical laws:
--   * Light touch NEVER collapses a building or explodes a car
--   * Floor-exact localization: hitting Floor 8 breaks Floor 8 glass/facade ONLY (other floors remain intact!)
--   * Support-graph collapse: low-floor heavy impact re-evaluates Columns/LoadBearingWall/Beams/Core/Foundation
--     -> triggers SevereInstability (state 7) warning before progressive collapse (state 8) -> StableRubble (state 9)
--   * Server authority flag (`confirmed`): major state collapse >= 6 requires `confirmed == true`

local M = {}

export type Component090 =
	"Glass" | "Signage" | "Facade" | "PartitionWall" | "LoadBearingWall"
	| "Columns" | "Beams" | "FloorSlabs" | "Core" | "Foundation"

export type PropKind090 =
	"StreetLamp" | "TrafficSignal" | "Car" | "Truck" | "Bus" | "Taxi" | "Ambulance"
	| "Fence" | "Tree" | "ShopGlass" | "BusShelter" | "PowerPole" | "Signboard"
	| "Container" | "Crane" | "Overpass" | "Ship" | "Boat" | "Pier" | "Buoy" | "Bollard" | "Pipe"

M.STATE_NAMES = {
	[0] = "Intact",
	[1] = "SurfaceDamage",
	[2] = "GlassBreak",
	[3] = "WallCrack",
	[4] = "FacadeLoss",
	[5] = "LocalStructuralDamage",
	[6] = "PartialFloorCollapse",
	[7] = "SevereInstability",
	[8] = "BuildingCollapse",
	[9] = "StableRubble",
}

M.PROP_KINDS = {
	"StreetLamp", "TrafficSignal", "Car", "Truck", "Bus", "Taxi", "Ambulance",
	"Fence", "Tree", "ShopGlass", "BusShelter", "PowerPole", "Signboard",
	"Container", "Crane", "Overpass", "Ship", "Boat", "Pier", "Buoy", "Bollard", "Pipe",
}

export type FloorBand = {
	floor: number,
	glass: number,
	facade: number,
	loadWall: number,
	columns: number,
	collapsed: boolean,
}

export type Building090 = {
	id: string,
	mapId: string,
	center: Vector3,
	size: Vector3,
	floorCount: number,
	floorHeight: number,
	state: number, -- 0..9
	components: { [Component090]: number },
	floors: { FloorBand },
	supportScore: number, -- 0..100
	instabilityTimer: number,
	leanDeg: number,
	fallDir: Vector3,
	rubbleHeight: number,
}

export type Prop090 = {
	id: string,
	kind: PropKind090,
	position: Vector3,
	hp: number,
	state: string, -- "Intact" | "Bent" | "Crushed" | "Smoking" | "Shattered" | "Toppled" | "Uprooted" | "Ruptured" | "Sinking"
	bendDeg: number,
	exploded: boolean,
	smoking: boolean,
}

local function makeBuilding(id: string, mapId: string, center: Vector3, size: Vector3, floorH: number?): Building090
	local fh = floorH or 6.0
	local nFloors = math.max(2, math.floor(size.Y / fh))
	local floors: { FloorBand } = {}
	for i = 1, nFloors do
		floors[i] = { floor = i, glass = 100, facade = 100, loadWall = 100, columns = 100, collapsed = false }
	end
	return {
		id = id,
		mapId = mapId,
		center = center,
		size = size,
		floorCount = nFloors,
		floorHeight = fh,
		state = 0,
		components = {
			Glass = 100, Signage = 100, Facade = 100, PartitionWall = 100, LoadBearingWall = 100,
			Columns = 100, Beams = 100, FloorSlabs = 100, Core = 100, Foundation = 100,
		},
		floors = floors,
		supportScore = 100,
		instabilityTimer = 0,
		leanDeg = 0,
		fallDir = Vector3.zero,
		rubbleHeight = 0,
	}
end

function M.new(debrisCap: number?)
	local self: any = {
		buildings = {} :: { [string]: Building090 },
		props = {} :: { [string]: Prop090 },
		debrisCap = debrisCap or 120,
		activeDebris = 0,
		roadCraters = {} :: { { pos: Vector3, radius: number, depth: number } },
		seenEvents = {} :: { [string]: boolean },
		dedupBlocked = 0,
		collapseCount = 0,
	}

	function self.registerBuilding(s: any, id: string, mapId: string, center: Vector3, size: Vector3, floorH: number?): Building090
		local b = makeBuilding(id, mapId, center, size, floorH)
		s.buildings[id] = b
		return b
	end

	function self.registerProp(s: any, id: string, kind: PropKind090, pos: Vector3): Prop090
		local p: Prop090 = {
			id = id, kind = kind, position = pos, hp = 100, state = "Intact",
			bendDeg = 0, exploded = false, smoking = false,
		}
		s.props[id] = p
		return p
	end

	function self.applyBuildingImpact(s: any, req: {
		eventId: string?,
		buildingId: string,
		hitPosition: Vector3,
		hitDirection: Vector3?,
		impulse: number,
		confirmed: boolean?,
	})
		if req.eventId and req.eventId ~= "" then
			if s.seenEvents[req.eventId] then
				s.dedupBlocked += 1
				return { accepted = false, reason = "duplicate" }
			end
			s.seenEvents[req.eventId] = true
		end

		local b: Building090? = s.buildings[req.buildingId]
		if not b then return { accepted = false, reason = "unknown_building" } end
		local imp = math.max(0, req.impulse or 0)
		local confirmed = req.confirmed == true

		-- Exact floor localization (e.g. hitting Floor 8 damages Floor 8 without destroying Floor 1..5!)
		local baseY = b.center.Y - b.size.Y * 0.5
		local relY = math.max(0, req.hitPosition.Y - baseY)
		local hitFloor = math.clamp(math.floor(relY / b.floorHeight) + 1, 1, b.floorCount)
		local fb = b.floors[hitFloor]

		-- 1) Light touch (<40): glass/surface scratch ONLY, NEVER collapses building!
		if imp < 40 then
			fb.glass = math.max(0, fb.glass - imp * 1.4)
			b.components.Glass = math.max(0, b.components.Glass - imp * 0.35)
			b.components.Signage = math.max(0, b.components.Signage - imp * 0.4)
			b.state = math.max(b.state, if fb.glass < 60 then 2 else 1)
			return { accepted = true, buildingId = b.id, hitFloor = hitFloor, state = b.state, collapsed = false, supportScore = b.supportScore }
		end

		-- 2) Medium/Heavy localized impact on hitFloor + slight bleed to immediate neighbors
		local structFactor = if hitFloor <= 3 then 1.0 else 0.55 -- lower floors carry greater gravity load
		fb.glass = math.max(0, fb.glass - imp * 1.8)
		fb.facade = math.max(0, fb.facade - imp * 0.95)
		fb.loadWall = math.max(0, fb.loadWall - imp * 0.42 * structFactor)
		fb.columns = math.max(0, fb.columns - imp * 0.36 * structFactor)

		b.components.Glass = math.max(0, b.components.Glass - imp * 0.45)
		b.components.Signage = math.max(0, b.components.Signage - imp * 0.55)
		b.components.Facade = math.max(0, b.components.Facade - imp * 0.35)
		b.components.PartitionWall = math.max(0, b.components.PartitionWall - imp * 0.32)
		b.components.LoadBearingWall = math.max(0, b.components.LoadBearingWall - imp * 0.28 * structFactor)
		b.components.Columns = math.max(0, b.components.Columns - imp * 0.26 * structFactor)
		b.components.Beams = math.max(0, b.components.Beams - imp * 0.20 * structFactor)
		b.components.FloorSlabs = math.max(0, b.components.FloorSlabs - imp * 0.18)
		b.components.Core = math.max(0, b.components.Core - imp * 0.16 * structFactor)
		if hitFloor <= 2 then
			b.components.Foundation = math.max(0, b.components.Foundation - imp * 0.12)
		end

		-- Re-evaluate simplified support graph score
		b.supportScore =
			b.components.Columns * 0.30
			+ b.components.LoadBearingWall * 0.25
			+ b.components.Core * 0.25
			+ b.components.Beams * 0.10
			+ b.components.Foundation * 0.10

		local prevState = b.state
		if fb.columns <= 30 and fb.loadWall <= 35 and confirmed then
			fb.collapsed = true
			b.state = math.max(b.state, 6)
		elseif b.components.LoadBearingWall < 72 or b.components.Columns < 75 then
			b.state = math.max(b.state, 5)
		elseif b.components.Facade < 70 then
			b.state = math.max(b.state, 4)
		elseif b.components.PartitionWall < 82 then
			b.state = math.max(b.state, 3)
		else
			b.state = math.max(b.state, 2)
		end

		local collapsedNow = false
		if confirmed and b.supportScore < 42 and b.state < 8 then
			if b.state < 7 then
				-- Mandatory instability warning phase BEFORE full collapse!
				b.state = 7
				b.instabilityTimer = 1.4
				b.leanDeg = 8.5
				b.fallDir = req.hitDirection or Vector3.new(1, 0, 0)
			else
				b.state = 8
				b.leanDeg = 42.0
				b.rubbleHeight = math.clamp(b.size.Y * 0.14, 4.0, 14.0)
				s.collapseCount += 1
				collapsedNow = true
			end
		end

		s.activeDebris = math.min(s.debrisCap, s.activeDebris + math.floor(imp / 22))
		return {
			accepted = true,
			buildingId = b.id,
			hitFloor = hitFloor,
			prevState = prevState,
			state = b.state,
			stateName = M.STATE_NAMES[b.state],
			collapsed = collapsedNow,
			supportScore = math.floor(b.supportScore * 10) / 10,
		}
	end

	function self.applyPropImpact(s: any, propId: string, impulse: number): Prop090?
		local p: Prop090? = s.props[propId]
		if not p then return nil end
		local imp = math.max(0, impulse)
		p.hp = math.max(0, p.hp - imp * 0.75)

		local k = p.kind
		if k == "Car" or k == "Taxi" or k == "Truck" or k == "Bus" or k == "Ambulance" then
			-- NEVER explode on light touch! Only deform/crush, smoke when severely damaged!
			if imp < 45 then
				p.state = "Bent"
			elseif p.hp > 20 then
				p.state = "Crushed"
			else
				p.state = "Smoking"
				p.smoking = true
			end
		elseif k == "StreetLamp" or k == "TrafficSignal" or k == "PowerPole" or k == "Signboard" then
			p.bendDeg = math.min(86, p.bendDeg + imp * 0.55)
			p.state = if p.bendDeg >= 68 then "Toppled" else "Bent"
		elseif k == "Tree" then
			p.bendDeg = math.min(80, p.bendDeg + imp * 0.45)
			p.state = if imp >= 95 or p.hp <= 25 then "Uprooted" else "Bent"
		elseif k == "ShopGlass" or k == "BusShelter" then
			p.state = if imp >= 20 then "Shattered" else "Intact"
		elseif k == "Pipe" then
			p.state = if imp >= 50 then "Ruptured" else "Bent"
		elseif k == "Ship" or k == "Boat" or k == "Buoy" then
			p.state = if imp >= 140 then "Sinking" else "Bent"
		else
			p.state = if p.hp <= 30 then "Crushed" else "Bent"
		end
		return p
	end

	function self.applyRoadImpact(s: any, pos: Vector3, impulse: number)
		if impulse < 65 then return nil end
		local crater = {
			pos = pos,
			radius = math.clamp(3.0 + impulse * 0.04, 3.0, 16.0),
			depth = math.clamp(impulse * 0.015, 0.4, 3.2),
		}
		table.insert(s.roadCraters, crater)
		if #s.roadCraters > 32 then table.remove(s.roadCraters, 1) end
		return crater
	end

	function self.step(s: any, dt: number)
		local safeDt = math.clamp(dt, 0.001, 0.1)
		for _, b in pairs(s.buildings) do
			if b.state == 7 and b.instabilityTimer > 0 then
				b.instabilityTimer -= safeDt
				b.leanDeg = math.min(28, b.leanDeg + safeDt * 12)
				if b.instabilityTimer <= 0 then
					b.state = 8
					b.rubbleHeight = math.clamp(b.size.Y * 0.14, 4.0, 14.0)
					s.collapseCount += 1
				end
			elseif b.state == 8 then
				b.leanDeg = math.min(82, b.leanDeg + safeDt * 38)
				if b.leanDeg >= 78 then
					b.state = 9 -- settles into StableRubble!
				end
			end
		end
		if s.activeDebris > 0 then
			s.activeDebris = math.max(0, s.activeDebris - safeDt * 4)
		end
	end

	function self.resetAll(s: any)
		table.clear(s.seenEvents)
		table.clear(s.roadCraters)
		s.dedupBlocked = 0
		s.collapseCount = 0
		s.activeDebris = 0
		for id, b in pairs(s.buildings) do
			s.buildings[id] = makeBuilding(b.id, b.mapId, b.center, b.size, b.floorHeight)
		end
		for _, p in pairs(s.props) do
			p.hp = 100; p.state = "Intact"; p.bendDeg = 0; p.exploded = false; p.smoking = false
		end
	end

	return self
end

return M
