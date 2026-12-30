--!strict
-- Who works where in the bay. On the decks of the towers everybody has a place on the metal of the machine that stands there, goes to it over the flap, works,
-- comes back for something, goes again. On the floor there are rounds: carts, crates, cables, the benches. When the bay lets go of the machine they all run
-- to where nothing can fall on them, and watch.
local V = Vector3.new
local P = {}
P.__index = P
P.run = 3 -- studs a second: a person who wants to be away; who has further to go is faster
-- by deck: left beside, left behind, right beside, right behind
local WORK = {
    { { "Hydraulic", "Wrench" }, { "Welder", "Weld" }, { "Hydraulic", "Bolt" }, { "Electric", "Connect" } },
    { { "Welder", "Grind" }, { "Hydraulic", "Bolt" }, { "Hydraulic", "Wrench" }, { "Safety", "Inspect" } },
    { { "Hydraulic", "Wrench" }, { "Electric", "Connect" }, { "Welder", "Weld" }, { "Hydraulic", "Bolt" } },
    { { "Weapons", "Bolt" }, { "Hydraulic", "Wrench" }, { "Weapons", "Wrench" }, { "Welder", "Weld" } },
    { { "Welder", "Weld" }, { "Reactor", "Connect" }, { "Weapons", "Bolt" }, { "Reactor", "Inspect" } },
    { { "Weapons", "Wrench" }, { "Reactor", "Connect" }, { "Welder", "Grind" }, { "Lead", "Inspect" } },
    { { "Hydraulic", "Bolt" }, { "Electric", "Connect" }, { "Hydraulic", "Wrench" }, { "Welder", "Weld" } },
}
local PAUSE = { "Tablet", "Look", "Radio", "Tablet", "Idle", "Point" }
local PI = math.pi

-- ---- the floor: where the towers and the machine stand nobody walks ------------------------------------------------------------------------------------
local BLOCKS = { { -26.6, -4.6, -9.4, 13.4 }, { 9.4, -4.6, 26.6, 13.4 }, { -7, -5.4, 7, 6 }, { -18.6, -13.4, -13.4, -8.6 }, { 13.4, -13.4, 18.6, -8.6 } } -- x, z .. x, z
local function hits(a: Vector3, b: Vector3): boolean
    for _, r in BLOCKS do
        local t0, t1 = 0, 1
        local ok = true
        for _, axis in { { a.X, b.X - a.X, r[1], r[3] }, { a.Z, b.Z - a.Z, r[2], r[4] } } do
            local at, d, low, high = axis[1], axis[2], axis[3], axis[4]
            if math.abs(d) < 1e-6 then
                if at < low or at > high then ok = false end
            else
                local u, v = (low - at) / d, (high - at) / d
                if u > v then u, v = v, u end
                t0, t1 = math.max(t0, u), math.min(t1, v)
            end
        end
        if ok and t0 < t1 - 1e-4 then return true end
    end
    return false
end
local LANES = { -7.0, -15.4, 20.4 }
function P.route(a: Vector3, b: Vector3): { Vector3 }
    if math.max(a.Y, b.Y) > 1 or not hits(a, b) then return { b } end
    local best, long = nil, 1e9
    local function try(list: { Vector3 })
        local at, sum = a, 0
        for _, p in list do
            if hits(at, p) then return end
            sum += (p - at).Magnitude
            at = p
        end
        if sum < long then best, long = list, sum end
    end
    for _, z in LANES do
        try({ V(a.X, 0, z), V(b.X, 0, z), b })
        for _, s in { -29.5, 29.5 } do
            for _, z2 in LANES do try({ V(a.X, 0, z), V(s, 0, z), V(s, 0, z2), V(b.X, 0, z2), b }) end
        end
    end
    return best or { b }
end

-- ---- everybody ------------------------------------------------------------------------------------------------------------------------------------------
function P.new(crew: any, gantry: any, Crew: any): any
    local self: any = setmetatable({ crew = crew, gantry = gantry, spot = Crew.spot, hands = {}, posts = {}, clock = 0, mode = "work" }, P)
    local G = gantry
    local n = 0
    for k, y in G.levels do
        for i = 1, 4 do
            local side, half = if i < 3 then "L" else "R", if i % 2 == 1 then 1 else 2
            local s = if side == "L" then -1 else 1
            n += 1
            local idle = V(s * (G.inner + 3.2 + (n * 7 % 5) * 0.55), y, if half == 1 then -1.5 else 2.6)
            local w = crew:add(WORK[k][i][1], idle, s * PI / 2, "Tablet")
            table.insert(self.hands, { w = w, k = k, i = i, side = side, half = half, s = s, act = WORK[k][i][2], idle = idle, rest = idle, state = "rest", wait = 0, n = n, slow = (n * 0.37) % 0.45 })
        end
    end
    -- people with a post, and people on a round. Each stop: where, which way, what, how long. safe: where to when the machine leaves
    local function post(prio: number, trade: string, stops: { any }, speed: number, more: any?)
        local a = stops[1]
        local w = crew:add(trade, a[1], a[2], a[3])
        local r: any = { w = w, stops = stops, i = 1, wait = a[4], speed = speed, prio = prio }
        for key, v in more or {} do r[key] = v end
        table.insert(self.posts, r)
    end
    post(2, "Lead", { { V(-4, 0, -17), PI, "Tablet", 9 }, { V(4.5, 0, -16), PI, "Look", 7 }, { V(-9, 0, -14.6), PI * 1.2, "Point", 5 } }, 0.9, { safe = V(-16, 0, -23) })
    post(4, "Safety", { { V(9, 0, -20), 2.7, "Signal", 8 }, { V(12, 0, -30), 0, "Radio", 6 } }, 0.95, { safe = V(13.8, 0, -17.5), shows = "Signal" })
    post(5, "Loader", { { V(-43, 0, -18), PI / 2, "Idle", 3 }, { V(-11, 0, -17.5), PI, "Kneel", 8 }, { V(-34, 0, -34), 0, "Idle", 2 } }, 0.8, { carry = "Push", safe = V(-24, 0, -30) })
    post(8, "Loader", { { V(34, 0, 9.5), 0, "Idle", 2 }, { V(11.5, 0, -16.5), PI, "Kneel", 5 } }, 0.75, { carry = "Carry", safe = V(22, 0, -24) })
    post(11, "Loader", { { V(-31, 0, -21), 0, "Idle", 3 }, { V(-13, 0, -24), PI, "Idle", 2 }, { V(-26, 0, -38), 0, "Tablet", 5 } }, 0.7, { carry = "Roll", safe = V(-27, 0, -25) })
    post(6, "Hydraulic", { { V(-5.6, 0, -6.6), PI, "Kneel", 13 }, { V(-10, 0, -7), -PI / 2, "Tablet", 6 } }, 0.9, { safe = V(-18.5, 0, -19) })
    post(9, "Electric", { { V(5.8, 0, -6.8), PI, "Kneel", 11 }, { V(19.6, 0, -22), PI * 1.25, "Type", 9 } }, 0.9, { safe = V(19.8, 0, -22), shows = "Type" })
    post(7, "Safety", { { V(8.2, 0, -12.6), PI * 0.86, "Wash", 12 }, { V(4.6, 0, -11.8), PI * 1.06, "Wash", 9 } }, 0.7, { carry = "Wash", safe = V(18, 0, -28) })
    post(10, "Loader", { { V(-24, 0, -34), 0, "Idle", 3 }, { V(-8, 0, -13), PI, "Kneel", 7 } }, 0.7, { carry = "Haul", safe = V(-22, 0, -33) })
    post(12, "Electric", { { V(-20.2, 0, -21.9), PI * 0.75, "Type", 15 }, { V(-22.6, 0, -23.4), PI * 0.75, "Look", 5 } }, 0.8)
    post(16, "Rescue", { { V(27, 0, -27), PI * 1.2, "Look", 12 }, { V(23, 0, -30), PI * 1.2, "Tablet", 6 } }, 0.8, { carry = "Bring" })
    -- the benches: spare forearm, reactor core, cannon, blade
    post(13, "Welder", { { V(31, 0, 30.6), PI, "Weld", 14, V(31, 0.7, 31.4) }, { V(27.4, 0, 31), -PI / 2, "Look", 5 } }, 0.7)
    post(22, "Hydraulic", { { V(34.4, 0, 31), PI, "Wrench", 12 }, { V(35.6, 0, 27.4), PI, "Tablet", 5 } }, 0.7)
    post(14, "Reactor", { { V(-28.6, 0, 31.9), PI, "Type", 14 }, { V(-31.8, 0, 32.2), PI, "Inspect", 8 } }, 0.7)
    post(21, "Reactor", { { V(-34.6, 0, 33), PI, "Tablet", 9 }, { V(-34.8, 0, 38), -PI / 2, "Connect", 11 } }, 0.7)
    post(15, "Weapons", { { V(26.9, 0, 20), -PI / 2, "Bolt", 12 }, { V(26.9, 0, 23), -PI / 2, "Inspect", 7 } }, 0.7)
    post(23, "Weapons", { { V(31.2, 0, 21.6), PI / 2, "Wrench", 12 }, { V(30, 0, 16.6), PI, "Tablet", 6 } }, 0.7)
    post(18, "Weapons", { { V(-27.6, 0, 20.8), PI / 2, "Wipe", 11 }, { V(-27.6, 0, 18.4), PI / 2, "Inspect", 7 } }, 0.7)
    -- galleries, control room, the bridge to the head
    post(17, "Crane", { { V(-44.5, 13.25, -8), -PI / 2, "Radio", 14 }, { V(-44.5, 13.25, 8), -PI / 2, "Lever", 12 } }, 0.8)
    post(24, "Lead", { { V(44.6, 13.25, -20), PI / 2, "Look", 6 }, { V(44.6, 13.25, 26), PI / 2, "Tablet", 9 } }, 0.9)
    post(26, "Hydraulic", { { V(44.6, 24.75, 14), PI / 2, "Wrench", 10 }, { V(44.6, 24.75, -14), PI / 2, "Look", 6 } }, 0.9)
    post(27, "Electric", { { V(-44.6, 24.75, 2), -PI / 2, "Type", 12 }, { V(-44.6, 24.75, 24), -PI / 2, "Radio", 5 } }, 0.9)
    post(25, "Loader", { { V(-49, 0, -24), PI / 2, "Lift", 9 }, { V(-48.6, 0, 6), PI / 2, "Tablet", 6 } }, 0.8, { carry = "Carry" })
    post(28, "Reactor", { { V(-5, 23.1, 53.2), 0, "Type", 40 } }, 1)
    post(20, "Lead", { { V(3, 23.1, 53.2), 0, "Look", 14 }, { V(9, 23.1, 53.2), 0, "Tablet", 14 } }, 0.8)
    -- the bay next door (HangarNext): one on the middle deck, one on the floor between the trestles
    post(29, "Welder", { { V(31.4, 19.65, 80.5), -PI / 2, "Weld", 16 }, { V(29.2, 19.65, 84), -PI / 2, "Tablet", 6 } }, 0.7)
    post(30, "Hydraulic", { { V(36, 0, 71), 0, "Wrench", 12 }, { V(46.5, 0, 70), PI * 0.8, "Tablet", 9 } }, 0.8)
    local by = G.bridge
    post(3, "Lead", { { V(0.55, by, 6.4), 0, "Look", 12 }, { V(0.5, by, 15), 0, "Tablet", 9 } }, 0.8, { bridge = true })
    post(19, "Safety", { { V(-0.6, by, 8.6), 0, "Radio", 10 }, { V(-0.55, by, 18), PI, "Look", 7 } }, 0.8, { bridge = true })
    return self
end

-- The first ones stay when the device cannot draw them all: a mix of floor, decks and platforms. lead: who of the platforms counts first.
function P:rank(cradles: { any })
    local order = {}
    for _, r in self.posts do table.insert(order, { r.prio * 2, r.w }) end
    for i, c in cradles do for k, w in c.team do table.insert(order, { if k == 1 then 3 + i * 5 else 36 + i, w }) end end
    local first = { [15] = 1, [21] = 2, [25] = 3, [7] = 4, [9] = 5, [1] = 6, [13] = 7, [19] = 8, [27] = 9, [17] = 10, [5] = 11, [23] = 12, [11] = 13 } -- beside before behind, both sides, all heights
    for _, h in self.hands do table.insert(order, { (if first[h.n] then first[h.n] * 3.1 else 44 + h.n) + (if h.place then 0 else 60), h.w }) end
    table.sort(order, function(a, b) return if a[1] == b[1] then a[2].n < b[2].n else a[1] < b[1] end)
    for i, o in order do o[2].rank = i end
end

-- places: what HangarGantry:fit found, each with joint, off (seen from the joint). Everybody is at work at once, as if they had been there all day.
function P:fit(places: { any }, cradles: { any })
    local have = {}
    for _, p in places do have[`{p.k}{p.side}{p.half}`] = p end
    for _, h in self.hands do
        local p = have[`{h.k}{h.side}{h.half}`]
        h.place = p
        if p then
            local at, yaw = self.spot(p.at, p.out, self.gantry.levels[h.k], h.act)
            h.spot, h.yaw, h.rest = at, yaw, p.rest
            h.gate = V(h.s * (self.gantry.inner + 0.4), at.Y, if p.half == 1 then p.rest.Z else math.max(at.Z, p.rest.Z - 0.7))
            h.turn = V(at.X, at.Y, h.gate.Z)
        else
            h.rest = h.idle
        end
    end
    self:rank(cradles)
    local open = self.gantry.open
    if open.L < 0.01 and open.R < 0.01 then
        self:reset(self.mode, true)
        return
    end
    for _, h in self.hands do -- the towers are still on their way: nobody stands at the metal yet, they walk to where they will wait
        self.crew:go(h.w, { h.rest + self.gantry:shift(h.side) }, 0.85, "Look", h.s * PI / 2)
        h.state = "back"
    end
end
-- from where he is now to the deck: nobody turns round for a corner he has passed
local function out(h: any): { Vector3 }
    local x = math.abs(h.w.at.X)
    if x > math.abs(h.gate.X) then return { h.rest } end
    return if x > math.abs(h.turn.X) + 0.05 then { h.gate, h.rest } else { h.turn, h.gate, h.rest }
end
-- Everybody where the mode wants them, at once. hands: only those on the towers.
function P:reset(mode: string, hands: boolean?)
    self.mode = mode
    for _, h in self.hands do
        h.late = nil
        if h.place and self.mode == "work" then
            self.crew:stand(h.w, h.spot, h.yaw, h.act)
            h.state, h.wait = "work", 6 + (h.n * 5.3) % 17
        else
            self.crew:stand(h.w, h.rest, h.s * PI / 2, PAUSE[h.n % #PAUSE + 1])
            h.state, h.wait = "rest", 0
        end
        h.w.yaw = h.w.face
    end
    if hands then return end
    for i, r in self.posts do
        local a = r.stops[1]
        r.i, r.late = 1, nil
        if mode == "clear" and (r.safe or r.bridge) then
            local at = r.safe or V(a[1].X, self.gantry.bridge - 0.22, 40 + 2 * a[1].X)
            self.crew:stand(r.w, at, if r.safe then math.atan2(at.X, at.Z) else 0, r.shows or "Look")
            r.away, r.w.touch = true, nil
        else
            self.crew:stand(r.w, a[1], a[2], a[3])
            r.wait, r.away, r.w.touch = a[4] * (0.4 + (i * 0.31) % 0.6), nil, a[5]
        end
        r.w.yaw = r.w.face
    end
end
-- There is no machine, or another one: nobody has a place any more.
function P:empty()
    for _, h in self.hands do h.place, h.rest = nil, h.idle end
    self:reset(self.mode, true)
end

-- mode: "work", or "clear" when everybody has to be away. seat(joint) -> frame of a joint in the bay. crowded(flap) -> something hangs where that flap is.
function P:step(dt: number, mode: string, seat: (string) -> CFrame?, crowded: (any) -> boolean)
    self.clock += dt
    if mode ~= self.mode then
        self.mode = mode
        for _, h in self.hands do h.late = h.slow end
        for i, r in self.posts do r.late = (i * 0.29) % 0.5 end
    end
    local crew, G = self.crew, self.gantry
    for _, h in self.hands do
        local w, p = h.w, h.place
        local flap = G.flaps[`Flap{h.side}{h.k}{h.half}`]
        local busy = crew:busy(w)
        h.wait -= dt
        if h.late then h.late -= dt end
        local jam = p ~= nil and crowded(flap)
        local now = G:shift(h.side)
        if h.moved ~= now then -- the tower carries whoever is on it, also on the way
            if h.moved and busy then
                local d = now - h.moved
                w.at += d
                for i, at in w.path do w.path[i] = at + d end
            end
            h.moved = now
        end
        if mode == "clear" and busy and h.state == "back" and (h.late or 0) <= 0 then w.speed = math.max(w.speed, P.run) end
        local down = G.open[h.side] < 0.01 and G.fold < 0.03 and flap.up < 0.03 and not jam and mode == "work"
        if mode == "clear" and (h.late or 0) > 0 and h.state ~= "rest" and h.state ~= "back" then down = true end -- has not understood yet
        local function place(cf: CFrame): Vector3
            local at = self.spot(cf * p.off, p.out, G.levels[h.k], h.act)
            return V(h.s * math.max(math.abs(at.X), G.inner - flap.long), at.Y, at.Z) -- not past the edge
        end
        if h.state == "work" or h.state == "going" then
            if not down then -- away from the flap, now
                crew:go(w, out(h), P.run + math.clamp((G.inner - math.abs(w.at.X)) * 0.06, 0, 0.6), "Look", h.s * PI / 2)
                h.state = "back"
            elseif h.state == "going" and not busy then
                h.state, h.wait = "work", 8 + (h.n * 7.7 + self.clock) % 16
            elseif h.state == "work" and h.wait <= 0 then
                crew:go(w, out(h), 0.85, PAUSE[(h.n + math.floor(self.clock)) % #PAUSE + 1], h.s * PI / 2)
                h.state = "back"
            end
        elseif not busy then
            if h.state == "back" then h.state, h.wait = "rest", 2 + (h.n * 3.1) % 5 end
            if p and down and mode == "work" and h.wait <= 0 then
                local cf = seat(p.joint)
                if cf then -- where the metal is now: a machine that stands at ease has moved since it was measured
                    h.spot = place(cf)
                end
                crew:go(w, { h.gate, h.turn, h.spot }, 0.85, h.act, h.yaw)
                h.state = "going"
            end
        end
        w.touch = nil
        if h.state == "work" then
            local cf = seat(p.joint)
            w.touch = if cf then cf * p.off else p.at
            local at = if cf and down then place(cf) else w.at
            if (at - w.at).Magnitude > 0.35 then -- the metal has moved away: after it
                h.spot = at
                crew:go(w, { at }, 0.6, h.act, h.yaw)
                h.state = "going"
            end
        elseif h.state == "rest" then
            if not crew:busy(w) then w.at = h.rest + now end
        end
        flap.load = math.abs(w.at.X) - math.abs(now.X) < G.inner + 0.05 or nil
        flap.block = jam or nil
    end
    for _, r in self.posts do
        local w = r.w
        if r.late then r.late -= dt end
        if mode == "clear" then
            if (r.safe or r.bridge) and not r.away and (r.late or 0) <= 0 then
                r.away = true
                w.touch = nil
                if r.bridge then
                    local x = w.at.X
                    crew:go(w, { V(x, G.bridge, 21), V(x, G.bridge - 0.22, 21.8), V(x, G.bridge - 0.22, 40 + 2 * x) }, P.run, "Look", 0)
                else
                    crew:go(w, P.route(w.at, r.safe), P.run + math.clamp((r.safe - w.at).Magnitude * 0.04 - 0.4, 0, 0.6), r.shows or "Look", math.atan2(r.safe.X, r.safe.Z))
                end
            elseif not r.safe and not r.bridge and not crew:busy(w) and w.at.Y > 1 then
                w.after = "Look"
            end
        elseif not crew:busy(w) then
            local s = r.stops[r.i]
            r.wait -= dt
            if (r.wait <= 0 and #r.stops > 1) or r.away then
                r.i = r.i % #r.stops + 1
                s = r.stops[r.i]
                w.touch = nil
                if r.bridge and r.away then
                    crew:go(w, { V(w.at.X, G.bridge - 0.22, 21.8), V(w.at.X, G.bridge, 21), s[1] }, r.speed, s[3], s[2])
                else
                    crew:go(w, P.route(w.at, s[1]), r.speed, r.carry or s[3], s[2])
                end
                r.away, r.wait = nil, s[4]
            elseif w.after ~= s[3] or w.act ~= s[3] then
                w.act, w.after, w.touch = s[3], s[3], s[5]
            end
        end
    end
end
-- those who weld or grind on the machine now: { at, out }
function P:burning(list: { any })
    table.clear(list)
    for _, h in self.hands do
        if h.state == "work" and h.w.touch and (h.act == "Weld" or h.act == "Grind") and not h.w.gone and h.w.hold > 0.9 then table.insert(list, { h.w.touch, h.place.out, h.act }) end
    end
end
P.hits = hits
return P
