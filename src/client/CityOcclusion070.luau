--!strict
-- CityOcclusion070.luau
-- TITAN SYNC — PILOT_LIFT_CITY.md Client-Side Temporary Occluder Fade
-- Keeps rear third-person camera clearly seeing BOTH the player Mech AND the opponent even when pinned
-- right against an urban building wall!
--   * Strictly client-only (sets LocalTransparencyModifier only, NEVER touches server collision or gameplay!)
--   * Scans building facade parts inside "World_*" folders (matching Claude's CameraClear.luau convention)
--   * Smooth fade-in / fade-out with ZERO runtime Instance.new and ZERO per-frame table thrashing
--   * Clean reset() restores LocalTransparencyModifier = 0 on all faded parts for map switch / rematch

local CityOcclusion070 = {}
CityOcclusion070.__index = CityOcclusion070

export type OccluderEntry = {
	part: BasePart,
	halfX: number,
	halfY: number,
	halfZ: number,
	posX: number,
	posY: number,
	posZ: number,
	radius: number,
	fade: number,
	hitThisFrame: boolean,
}

export type Controller = typeof(setmetatable({} :: {
	root: Instance?,
	entries: { OccluderEntry },
	fadedCount: number,
	maxFade: number,
	fadeSpeed: number,
	margin: number,
}, CityOcclusion070))

-- Exact slab test: does line segment A -> B intersect AABB centered at (cx,cy,cz) with half-extents (hx,hy,hz)?
local function segmentHitsBox(
	ax: number, ay: number, az: number,
	bx: number, by: number, bz: number,
	cx: number, cy: number, cz: number,
	hx: number, hy: number, hz: number
): boolean
	local tMin = 0.0
	local tMax = 1.0

	-- X slab
	local dx = bx - ax
	if math.abs(dx) < 1e-6 then
		if math.abs(ax - cx) > hx then return false end
	else
		local inv = 1.0 / dx
		local t1 = (cx - hx - ax) * inv
		local t2 = (cx + hx - ax) * inv
		if t1 > t2 then t1, t2 = t2, t1 end
		tMin = math.max(tMin, t1)
		tMax = math.min(tMax, t2)
		if tMin > tMax then return false end
	end

	-- Y slab
	local dy = by - ay
	if math.abs(dy) < 1e-6 then
		if math.abs(ay - cy) > hy then return false end
	else
		local inv = 1.0 / dy
		local t1 = (cy - hy - ay) * inv
		local t2 = (cy + hy - ay) * inv
		if t1 > t2 then t1, t2 = t2, t1 end
		tMin = math.max(tMin, t1)
		tMax = math.min(tMax, t2)
		if tMin > tMax then return false end
	end

	-- Z slab
	local dz = bz - az
	if math.abs(dz) < 1e-6 then
		if math.abs(az - cz) > hz then return false end
	else
		local inv = 1.0 / dz
		local t1 = (cz - hz - az) * inv
		local t2 = (cz + hz - az) * inv
		if t1 > t2 then t1, t2 = t2, t1 end
		tMin = math.max(tMin, t1)
		tMax = math.min(tMax, t2)
		if tMin > tMax then return false end
	end

	return tMax >= 0.0 and tMin <= 1.0
end

function CityOcclusion070.new(opts: { maxFade: number?, fadeSpeed: number?, margin: number? }?): Controller
	local cfg = opts or {}
	local self = setmetatable({
		root = nil :: Instance?,
		entries = {} :: { OccluderEntry },
		fadedCount = 0,
		maxFade = math.clamp(cfg.maxFade or 0.80, 0.35, 0.92),
		fadeSpeed = math.max(1.0, cfg.fadeSpeed or 7.5),
		margin = math.max(0.5, cfg.margin or 1.8),
	}, CityOcclusion070)
	return self
end

-- Register a single building/facade part explicitly (works cleanly in both Studio & Lune mocks!)
function CityOcclusion070.registerPart(self: Controller, p: BasePart)
	local sz = p.Size
	local cf = p.CFrame
	local pos = cf.Position
	-- Only large structural walls/hulls/overpasses (skip flat roads and tiny 1-2u window quads for Intel UHD speed!)
	local horiz = math.max(sz.X, sz.Z)
	if sz.Y < 4.5 or horiz < 3.2 then
		return
	end
	table.insert(self.entries, {
		part = p,
		halfX = sz.X * 0.5,
		halfY = sz.Y * 0.5,
		halfZ = sz.Z * 0.5,
		posX = pos.X,
		posY = pos.Y,
		posZ = pos.Z,
		radius = sz.Magnitude * 0.5,
		fade = 0.0,
		hitThisFrame = false,
	})
end

-- Index all building parts under a World_* folder
function CityOcclusion070.bindWorldRoot(self: Controller, worldRoot: Instance?)
	self:reset()
	table.clear(self.entries)
	self.root = worldRoot
	if not worldRoot then return end
	local descendants = if (worldRoot :: any).GetDescendants then worldRoot:GetDescendants() else {}
	for _, d in ipairs(descendants) do
		if d.IsA and d:IsA("BasePart") and (d.Transparency or 0) < 0.65 then
			self:registerPart(d)
		end
	end
end

-- Per-frame zero-allocation camera sightline fade check:
-- Checks BOTH (camPos -> mechPos) AND (camPos -> opponentPos) so pinned wall fights NEVER hide opponent!
function CityOcclusion070.step(
	self: Controller,
	dt: number,
	camPos: Vector3,
	mechPos: Vector3,
	opponentPos: Vector3?
): (number, boolean)
	if type(dt) ~= "number" or dt ~= dt or dt <= 0 or math.abs(dt) >= 1e9 then
		return self.fadedCount, true
	end
	local safeDt = math.min(0.1, dt)
	local cx, cy, cz = camPos.X, camPos.Y, camPos.Z
	local mx, my, mz = mechPos.X, mechPos.Y, mechPos.Z
	local hasOpp = opponentPos ~= nil
	local ox = if opponentPos then opponentPos.X else mx
	local oy = if opponentPos then opponentPos.Y else my
	local oz = if opponentPos then opponentPos.Z else mz
	local m = self.margin

	local fadedNow = 0
	local oppClear = true

	for _, e in ipairs(self.entries) do
		local p: any = e.part
		if not p or (p.Parent == nil and self.root ~= nil) then
			e.hitThisFrame = false
			continue
		end
		local hitMech = segmentHitsBox(cx, cy, cz, mx, my, mz, e.posX, e.posY, e.posZ, e.halfX + m, e.halfY + m, e.halfZ + m)
		local hitOpp = hasOpp and segmentHitsBox(cx, cy, cz, ox, oy, oz, e.posX, e.posY, e.posZ, e.halfX + m, e.halfY + m, e.halfZ + m)
		local blocked = hitMech or hitOpp
		e.hitThisFrame = blocked

		if blocked then
			e.fade = math.min(1.0, e.fade + self.fadeSpeed * safeDt)
			if hitOpp and e.fade < 0.72 then
				oppClear = false
			end
		else
			e.fade = math.max(0.0, e.fade - self.fadeSpeed * safeDt)
		end

		local mod = e.fade * self.maxFade
		p.LocalTransparencyModifier = mod
		if e.fade > 0.05 then
			fadedNow += 1
		end
	end

	self.fadedCount = fadedNow
	return fadedNow, oppClear
end

function CityOcclusion070.reset(self: Controller)
	for _, e in ipairs(self.entries) do
		e.fade = 0.0
		e.hitThisFrame = false
		local p: any = e.part
		if p then
			p.LocalTransparencyModifier = 0.0
		end
	end
	self.fadedCount = 0
end

function CityOcclusion070.destroy(self: Controller)
	self:reset()
	table.clear(self.entries)
	self.root = nil
end

return CityOcclusion070
