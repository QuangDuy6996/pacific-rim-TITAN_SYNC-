--!strict
-- src/client/DestructionGen2_080.luau
-- TITAN SYNC ALPHA 0.8.0 — GIAI ĐOẠN 13: Destruction Gen-2 (Persistent, Directional Tilt & Multi-Collapse Budget)
-- Enhances 0.7.0 destruction with:
--   * Match-long persistent state (surface cracks, zonal glass breaks, partial floor slabs, facade panels, dust, rubble)
--   * Conditional structural lean/tilt physics before full collapse (based on impact direction!)
--   * Strict server-confirmed hit validation (exact face, exact floor, exact direction, exact server force, never instant collapse on throw!)
--   * Multi-building effect budget coordinator (prevents CPU/GPU spikes during simultaneous structural damage)
--   * Automatic AI road-edge blockage & interior breach notifications + clean rematch restoration

local DestructionGen2_080 = {}
DestructionGen2_080.__index = DestructionGen2_080
DestructionGen2_080.VERSION = "0.8.0"

export type BuildingGen2 = {
	id: string,
	cx: number, cz: number,
	sx: number, sy: number, sz: number,
	floors: number,
	material: string,
	blocksRoadEdge: string,
	stage: "Intact" | "SurfaceCracked" | "GlassBreached" | "FloorDamaged" | "FacadeDetached" | "Leaning" | "Collapsing" | "Rubble",
	support: number,             -- 1.0 intact -> 0.0 failed
	tiltDeg: number,             -- 0..22 deg lean toward impact direction before collapse!
	tiltDirX: number,
	tiltDirZ: number,
	warningTimer: number,
	warningAudioTriggered: boolean,
	dustAccumulation: number,
	persistentDebrisCount: number,
	colliderActive: boolean,
	floorDamage: { number },
	hitFace: string,
}

local function finite(v: number?, fb: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) >= 1e12 then return fb end
	return v
end

function DestructionGen2_080.new(opts: { maxConcurrentCollapseFX: number?, interiorSystem: any? }?)
	local cfg: any = opts or {}
	local self: any = setmetatable({}, DestructionGen2_080)
	self.maxConcurrentCollapseFX = math.clamp(math.floor(finite(cfg.maxConcurrentCollapseFX, 2)), 1, 6)
	self.interiorSystem = cfg.interiorSystem
	self.buildings = {} :: { [string]: BuildingGen2 }
	self.order = {} :: { string }
	self.blockedRoadEdges = {} :: { [string]: boolean }
	self.seenEvents = {} :: { [string]: boolean }
	self.activeCollapseFX = 0
	self.stats = {
		confirmedHits = 0,
		unconfirmedRejected = 0,
		duplicatesRejected = 0,
		fxBudgetThrottled = 0,
		buildingsLeaning = 0,
		buildingsCollapsed = 0,
	}
	return self
end

function DestructionGen2_080.registerBuilding(self: any, spec: {
	id: string, cx: number, cz: number, sx: number, sy: number, sz: number,
	material: string?, blocksRoadEdge: string?,
})
	local floors = math.max(3, math.floor(spec.sy / 5.0))
	local b: BuildingGen2 = {
		id = spec.id,
		cx = spec.cx, cz = spec.cz,
		sx = spec.sx, sy = spec.sy, sz = spec.sz,
		floors = floors,
		material = spec.material or "Concrete",
		blocksRoadEdge = spec.blocksRoadEdge or "",
		stage = "Intact",
		support = 1.0,
		tiltDeg = 0.0,
		tiltDirX = 0.0,
		tiltDirZ = 0.0,
		warningTimer = 0.0,
		warningAudioTriggered = false,
		dustAccumulation = 0.0,
		persistentDebrisCount = 0,
		colliderActive = true,
		floorDamage = table.create(floors, 0.0),
		hitFace = "",
	}
	self.buildings[spec.id] = b
	table.insert(self.order, spec.id)
	return b
end

-- Process server-confirmed robot/Kaiju throw or slam impact into a specific building face & floor!
function DestructionGen2_080.applyConfirmedImpact(self: any, ev: {
	eventId: string,
	confirmed: boolean,
	buildingId: string,
	hitX: number, hitY: number, hitZ: number,
	dirX: number, dirZ: number,
	serverForce: number,
}): { ok: boolean, reason: string?, stage: string?, floor: number?, face: string?, fxAllowed: boolean }
	if type(ev) ~= "table" or type(ev.eventId) ~= "string" then
		return { ok = false, reason = "invalid_event", fxAllowed = false }
	end
	if self.seenEvents[ev.eventId] then
		self.stats.duplicatesRejected += 1
		return { ok = false, reason = "duplicate_eventId", fxAllowed = false }
	end
	if not ev.confirmed then
		self.stats.unconfirmedRejected += 1
		return { ok = false, reason = "unconfirmed_server_hit", fxAllowed = false }
	end
	local b = self.buildings[ev.buildingId]
	if not b or b.stage == "Rubble" then
		return { ok = false, reason = "building_unavailable", fxAllowed = false }
	end

	self.seenEvents[ev.eventId] = true
	self.stats.confirmedHits += 1

	-- Exact face & exact floor localization (NEVER blindly destroys entire building on single throw!)
	local hx, hy, hz = finite(ev.hitX, b.cx), finite(ev.hitY, 10), finite(ev.hitZ, b.cz)
	local dx, dz = finite(ev.dirX, 1), finite(ev.dirZ, 0)
	local dMag = math.max(1e-4, math.sqrt(dx * dx + dz * dz))
	dx /= dMag; dz /= dMag

	local floorIdx = math.clamp(math.floor(math.max(0.1, hy) / (b.sy / b.floors)) + 1, 1, b.floors)
	local face = if math.abs(hx - b.cx) >= math.abs(hz - b.cz)
		then (if hx >= b.cx then "East" else "West")
		else (if hz >= b.cz then "South" else "North")

	local matMult = if b.material == "Glass" then 1.15 elseif b.material == "Brick" then 1.0 else 0.88
	local force = math.clamp(finite(ev.serverForce, 60), 5, 250)
	local dmg = math.clamp(force * 0.0022 * matMult, 0.02, 0.34) -- Single throw caps at 34% support loss -> NEVER instant 1-hit collapse!

	b.hitFace = face
	b.floorDamage[floorIdx] = math.min(1.0, b.floorDamage[floorIdx] + dmg * 1.9)
	b.support = math.max(0.0, b.support - dmg)
	b.dustAccumulation = math.min(1.0, b.dustAccumulation + dmg * 0.75)
	b.persistentDebrisCount = math.min(24, b.persistentDebrisCount + math.floor(force / 30))

	if b.support <= 0.16 then
		if b.stage ~= "Leaning" and b.stage ~= "Collapsing" then
			b.stage = "Leaning"
			b.tiltDirX = dx; b.tiltDirZ = dz
			b.warningTimer = 1.4
			b.warningAudioTriggered = true
			self.stats.buildingsLeaning += 1
		end
	elseif b.support <= 0.35 then
		b.stage = "FacadeDetached"
		b.tiltDirX = dx; b.tiltDirZ = dz
		b.tiltDeg = math.max(b.tiltDeg, 4.5)
		if self.interiorSystem then self.interiorSystem:onBuildingBreached(b.id, floorIdx) end
	elseif b.support <= 0.55 then
		b.stage = "FloorDamaged"
		if self.interiorSystem then self.interiorSystem:onBuildingBreached(b.id, floorIdx) end
	elseif b.support <= 0.76 then
		b.stage = "GlassBreached"
	else
		b.stage = "SurfaceCracked"
	end

	-- Multi-building effect budget throttle
	local fxAllowed = true
	if self.activeCollapseFX >= self.maxConcurrentCollapseFX then
		fxAllowed = false
		self.stats.fxBudgetThrottled += 1
	end
	return { ok = true, stage = b.stage, floor = floorIdx, face = face, fxAllowed = fxAllowed }
end

function DestructionGen2_080.step(self: any, dt: number)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then return end
	local safeDt = math.min(0.1, dt)
	local actFX = 0
	for _, bid in ipairs(self.order) do
		local b = self.buildings[bid]
		if b.stage == "Leaning" then
			actFX += 1
			b.warningTimer -= safeDt
			b.tiltDeg = math.min(18.0, b.tiltDeg + safeDt * 10.0)
			if b.warningTimer <= 0 then
				b.stage = "Collapsing"
			end
		elseif b.stage == "Collapsing" then
			actFX += 1
			b.tiltDeg = math.min(28.0, b.tiltDeg + safeDt * 14.0)
			if b.tiltDeg >= 26.0 then
				b.stage = "Rubble"
				b.colliderActive = false
				self.stats.buildingsCollapsed += 1
				if b.blocksRoadEdge ~= "" then
					self.blockedRoadEdges[b.blocksRoadEdge] = true
				end
			end
		end
	end
	self.activeCollapseFX = actFX
end

function DestructionGen2_080.reset(self: any)
	table.clear(self.blockedRoadEdges)
	table.clear(self.seenEvents)
	self.activeCollapseFX = 0
	for k in pairs(self.stats) do self.stats[k] = 0 end
	for _, bid in ipairs(self.order) do
		local b = self.buildings[bid]
		b.stage = "Intact"; b.support = 1.0; b.tiltDeg = 0; b.tiltDirX = 0; b.tiltDirZ = 0
		b.warningTimer = 0; b.warningAudioTriggered = false; b.dustAccumulation = 0
		b.persistentDebrisCount = 0; b.colliderActive = true; b.hitFace = ""
		for f = 1, b.floors do b.floorDamage[f] = 0 end
	end
end

return DestructionGen2_080
