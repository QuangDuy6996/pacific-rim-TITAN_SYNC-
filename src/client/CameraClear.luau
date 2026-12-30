--!strict
-- Keeps the pilot's lens out of the walls. The machine may stand with its back to a house: then the lens looks over it, goes to the other shoulder
-- or comes closer, but never stands inside a building or behind one. Pictures only: nothing here touches the fight.
-- The parts of the map are not CanQuery (nobody else needs rays), so the big ones are asked directly; rock of the bay is terrain and takes a ray.
local V = Vector3.new
local C = {}
C.__index = C
local SKIN = 1.5 -- kept between lens and wall, whatever happens
local EARLY = 7 -- a place this far from every wall is a good one
local WIDE = 22 -- so far from a wall the lens begins to give way, a little more with every stud
local STEPS = 6
local VEIL = 0.86 -- how clear a house becomes that a machine stands in
local GOOD = 0.72 -- so much of the way free: this place will do
local LEAST = 0.52 -- never closer to the machine than this share of the way: a wall of the map turns to glass before that
local BODY = 13 -- the shoulders and arms of a machine reach this far from its chest
local TIGHT = 0.18 -- rock and city houses cannot: there the lens comes as close as this

function C.new(): any
    return setmetatable({ boxes = {}, near = {}, close = {}, look = 0, pick = 1, since = 0, think = 0, share = { 1, 0 }, new = true, root = nil, learned = 0, bad = 0, veils = {}, floor = { TIGHT, 0 }, side = { 0, 0 }, top = { 0, 0 } }, C)
end
-- Everything of that map that can hide a machine: big, solid to the eye, higher than the knees.
function C.learn(self: any, root: Instance?)
    self.boxes, self.near, self.look, self.root = {}, {}, 0, root
    if not root then return end
    for _, p in root:GetDescendants() do
        if p:IsA("BasePart") and p.Transparency < 0.6 then
            local s, cf = p.Size, p.CFrame
            local wide = (if s.X >= 7 then 1 else 0) + (if s.Y >= 7 then 1 else 0) + (if s.Z >= 7 then 1 else 0)
            if wide >= 2 then
                local up = (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2
                if cf.Position.Y + up > 11 then table.insert(self.boxes, { p = p, r = s.Magnitude / 2 }) end
            end
        end
    end
end
-- How much of the way from a to b is free of one box: 1 = all of it.
local function way(ax: number, ay: number, az: number, bx: number, by: number, bz: number, hx: number, hy: number, hz: number): number
    local from, to = 0, 1
    for axis = 1, 3 do
        local a = if axis == 1 then ax elseif axis == 2 then ay else az
        local d = (if axis == 1 then bx elseif axis == 2 then by else bz) - a
        local h = if axis == 1 then hx elseif axis == 2 then hy else hz
        if math.abs(d) < 1e-6 then
            if math.abs(a) > h then return 1 end
        else
            local one, two = (-h - a) / d, (h - a) / d
            if one > two then one, two = two, one end
            from, to = math.max(from, one), math.min(to, two)
            if from > to then return 1 end
        end
    end
    return from
end
-- p, q: the way seen from the middle of the box; s: half its size. gentle: a corner far off counts little, one at the lens counts whole,
-- so that nothing jumps when a corner slides into the way.
local function box(p: Vector3, q: Vector3, s: Vector3, skin: number, gentle: boolean?): number
    local gap = math.max(math.abs(p.X) - s.X, math.abs(p.Y) - s.Y, math.abs(p.Z) - s.Z)
    if gap <= 0 then return 1 end -- the machine itself is in there: no place helps
    gap *= 0.9 -- it may stand close to a wall
    local least = 1
    for i = if gentle then STEPS - 1 else 0, 0, -1 do
        local k = math.min(if gentle then SKIN + (WIDE - SKIN) * i / STEPS else skin, gap)
        local f = way(p.X, p.Y, p.Z, q.X, q.Y, q.Z, s.X + k, s.Y + k, s.Z + k)
        if f >= 1 then break end -- a thinner lens is free as well
        least = math.min(least, 1 - (1 - f) * (1 - i / STEPS))
    end
    return least
end
C.maps = nil :: (() -> Instance?)? -- the folder of the map that stands now; Play sets it
C.ray = nil :: ((from: Vector3, to: Vector3) -> number)? -- the share of the way that is free of rock; Play sets it
-- Returns the share of the way that is free, and the same for rock and city houses alone.
function C.free(self: any, a: Vector3, b: Vector3, skin: number?, gentle: boolean?): (number, number)
    local least, firm, k = 1, 1, skin or SKIN
    for _, one in self.near do
        least = math.min(least, box(one.cf:PointToObjectSpace(a), one.cf:PointToObjectSpace(b), one.half, k, gentle))
    end
    for _, h in self.close do
        if (h.state or 0) < 4 then
            local mid = V(h.x, h.h / 2, h.z)
            firm = math.min(firm, box(a - mid, b - mid, V(h.w, h.h, h.d) / 2, k, gentle))
        end
    end
    if C.ray then firm = math.min(firm, C.ray(a, b)) end
    return math.min(least, firm), firm
end
-- The server lets a machine back into a house at the edge of the bay, or stand with its heels to one. When no place of the lens helps, what stands round the machine
-- and between it and the lens turns to glass. shut: the wall is too near for the lens.
C.glass = function(p: any, k: number) p.LocalTransparencyModifier = k end -- on this screen only
function C.veil(self: any, dt: number, center: Vector3?, lens: Vector3?, shut: boolean?): number
    local now = {}
    if center and lens then
        local within = shut == true
        for _, one in self.near do
            local h = one.half
            local a, b = one.cf:PointToObjectSpace(center), one.cf:PointToObjectSpace(lens)
            local inside = math.abs(a.X) < h.X and math.abs(a.Y) < h.Y and math.abs(a.Z) < h.Z
            within = within or inside
            if inside or way(a.X, a.Y, a.Z, b.X, b.Y, b.Z, h.X + 1, h.Y + 1, h.Z + 1) < 1 then now[one.p] = true end
        end
        if not within then now = {} end
    end
    for p in now do self.veils[p] = self.veils[p] or 0 end
    local clear = 1
    for p, k in self.veils do
        k = math.clamp(k + (if now[p] then 4 else -4) * dt, 0, 1)
        self.veils[p] = if k > 0 then k else nil
        C.glass(p, k * VEIL)
        if now[p] then clear = math.min(clear, k) end
    end
    return clear -- how far the walls in the way are gone: 1 = nothing left to see through
end
-- A critically damped pull: the lens glides to the other shoulder, the machine never jumps on the screen.
local function glide(k: { number }, to: number, dt: number, w: number)
    local gap, e = k[1] - to, math.exp(-w * dt)
    local push = (k[2] + w * gap) * dt
    k[1], k[2] = to + (gap + push) * e, (k[2] - w * push) * e
    if math.abs(k[1] - to) < 0.0005 and math.abs(k[2]) < 0.001 then k[1], k[2] = to, 0 end
end
-- center: the chest of the machine; pos: where the lens wants to be; right: its right hand side. Returns where it may be.
function C.step(self: any, dt: number, center: Vector3, pos: Vector3, right: Vector3): Vector3
    self.look -= dt
    if self.look <= 0 then
        self.look = 0.3
        self.learned += 0.3
        local root = C.maps and C.maps()
        if root ~= self.root or self.learned > 6 and self.learned < 7 then -- another map; and once more when its last houses are up
            self.learned = if root ~= self.root then 0 else 8
            self:learn(root)
            self.look = 0.3
        end
        table.clear(self.near)
        for _, one in self.boxes do
            local p = one.p
            if p.Parent and p.Transparency < 0.6 then
                one.cf, one.half = p.CFrame, p.Size / 2
                if (one.cf.Position - center).Magnitude < one.r + 75 then table.insert(self.near, one) end
            end
        end
    end
    if self.look == 0.3 then
        table.clear(self.close)
        if self.houses then
            for _, h in self.houses() do
                if math.abs(h.x - center.X) < h.w / 2 + 75 and math.abs(h.z - center.Z) < h.d / 2 + 75 then table.insert(self.close, h) end
            end
        end
    end
    local off = pos - center
    local flat = V(off.X, 0, off.Z)
    local places = {
        pos,
        pos - right * (2 * off:Dot(right)), -- over the other shoulder
        center + flat * 0.55 + V(0, math.max(off.Y, 0) + 19, 0), -- from above
    }
    self.since += dt
    self.think -= dt
    local ask = self.think <= 0 -- ten times a second is enough to choose a place
    if ask then self.think = 0.1 end
    local free = if ask then self:free(center, places[self.pick], EARLY) else 1
    if ask and self.pick ~= 1 and self.since > 1.2 and self:free(center, pos, EARLY) > 0.97 then
        self.pick, self.since = 1, 0 -- home again
    elseif ask and free >= GOOD then
        self.bad = 0
    elseif ask then
        self.bad += 0.1
    end
    if ask and self.bad > 0.35 and self.since > 0.8 then
        local best = self.pick
        for i, p in ipairs(places) do
            local f = if i == self.pick then free else self:free(center, p, EARLY)
            if f > free + 0.12 then best, free = i, f end
            if f >= GOOD and best == i then break end
        end
        if best ~= self.pick then self.pick, self.since, self.bad = best, 0, 0 end
    end
    glide(self.side, if self.pick == 2 then 1 else 0, dt, 1.5)
    glide(self.top, if self.pick == 3 then 1 else 0, dt, 1.5)
    local at = pos + (places[2] - pos) * self.side[1] + (places[3] - pos) * self.top[1]
    local cross = self.side[1]
    at += V(0, math.max(0, 4 * cross * (1 - cross) * 13) + math.max(0, 1 - self.share[1]) * 12, 0) -- over the shoulders while it changes sides or comes close: else the machine hides its foe
    -- softly before the wall is there, at once when it is
    local soft = self:free(center, at, WIDE, true)
    if self.new then self.share[1], self.new = soft, false end
    glide(self.share, soft, dt, if soft < self.share[1] then 12 else 2.5)
    local hard, firm = 1, 1
    if soft < 1 then hard, firm = self:free(center, at) end
    local share = math.min(self.share[1], hard)
    -- back to its distance only when the wall is glass
    local clear = self:veil(dt, center, center:Lerp(at, math.max(LEAST, share)), hard < LEAST)
    glide(self.floor, if hard >= LEAST or clear > 0.9 then LEAST else TIGHT, dt, 6)
    local to = center:Lerp(at, math.min(math.max(self.floor[1], share), math.max(TIGHT, firm)))
    local gap = (to - center).Magnitude
    return if gap < BODY then to + V(0, math.sqrt(BODY * BODY - gap * gap), 0) else to -- not into the machine itself: up instead
end
return C
