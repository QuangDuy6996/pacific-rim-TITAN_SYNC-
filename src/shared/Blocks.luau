--!strict
-- What stands solid in the three places, for the server's rules and for every client's picture of them. Plain Luau, no clock, no random numbers.
-- A block is an upright box, a body is a circle on the ground. The server sweeps the whole way of a thrown body, so nothing flies through a wall between two steps.
-- A wall is cut into bays ("W2" = second bay of the west side, counted from the lower coordinate). Each bay wears on its own. A bay that gives way leaves a
-- pocket as wide as the body that made it: whoever fits may stand in there, the rest of the wall stays solid. tests/clash070.luau
local B = {}
B.version = "0.7.0"
-- what one bay bears, in full throws of a Razorback: when it cracks, when it gives way; fall: what the whole house bears once two bays are open
B.walls = {
    Glass = { crack = 0.25, breach = 0.65, fall = 2.2 },
    Brick = { crack = 0.4, breach = 1, fall = 2.8 },
    Office = { crack = 0.45, breach = 1.15, fall = 3.1 },
    Stone = { crack = 0.6, breach = 1.5, fall = 3.8 },
    Steel = { crack = 1e9, breach = 1e9, fall = 1e9 },
    Rock = { crack = 1e9, breach = 1e9, fall = 1e9 },
} :: { [string]: any }
B.LIGHT = 0.12 -- weaker than this is a touch: no mark at all
-- id, x, z, wide (x), deep (z), high, wall. The houses are those of CityDress, the gate is Dock's, the rocks are WorldMeta's; the test compares them.
-- The gate is 12 deep; here it reaches back past the edge of the field, so nobody is caught in the gap behind it.
local GATE = { { "HangarGate_W", -50, 149, 56, 42, 46, "Steel" }, { "HangarGate_E", 50, 149, 56, 42, 46, "Steel" } }
B.maps = {
    Shanghai = { -- lane houses and banks on the west side of the yard, offices on the east: the same street of 158 as New York, lower to the west
        GATE[1], GATE[2],
        { "SH_Lane_NW", -110, 16, 62, 56, 44, "Brick" }, { "SH_Office_NE", 110, 16, 62, 56, 92, "Glass" },
        { "SH_Bank_NW2", -108, -52, 56, 58, 58, "Stone" }, { "SH_Office_NE2", 108, -52, 56, 58, 68, "Office" },
        { "SH_Lane_NW3", -108, -122, 56, 60, 40, "Brick" }, { "SH_Office_NE3", 108, -122, 56, 60, 84, "Glass" },
        { "SH_Alley_W1", -110, -17.5, 60, 11, 36, "Rock" }, { "SH_Alley_E1", 110, -17.5, 60, 11, 36, "Rock" },
        { "SH_Alley_W2", -109, -86.5, 56, 11, 36, "Rock" }, { "SH_Alley_E2", 109, -86.5, 56, 11, 36, "Rock" },
    },
    NewYork = {
        GATE[1], GATE[2],
        { "NY_Block_SW", -106, 142, 56, 42, 62, "Brick" }, { "NY_Block_SE", 106, 142, 56, 42, 84, "Stone" },
        { "NY_Block_NW", -110, 16, 62, 56, 92, "Stone" }, { "NY_Block_NE", 110, 16, 62, 56, 118, "Glass" },
        { "NY_Block_NW2", -108, -52, 56, 58, 58, "Brick" }, { "NY_Block_NE2", 108, -52, 56, 58, 78, "Office" },
        { "NY_Block_NW3", -108, -122, 56, 60, 98, "Office" }, { "NY_Block_NE3", 108, -122, 56, 60, 66, "Brick" },
        -- the alleys between them are 11 studs wide: no machine fits, so none is wedged in there
        { "NY_Alley_W1", -110, -17.5, 60, 11, 40, "Rock" }, { "NY_Alley_E1", 110, -17.5, 60, 11, 40, "Rock" },
        { "NY_Alley_W2", -109, -86.5, 56, 11, 40, "Rock" }, { "NY_Alley_E2", 109, -86.5, 56, 11, 40, "Rock" },
    },
    HaLong = {
        GATE[1], GATE[2],
        { "HL_KarstGateW", -108, -44, 54, 46, 72, "Rock" }, { "HL_KarstGateE", 108, -44, 54, 46, 80, "Rock" },
        { "HL_KarstSouthW", -118, 64, 46, 44, 60, "Rock" }, { "HL_KarstSouthE", 118, 64, 46, 44, 64, "Rock" },
    },
} :: { [string]: { any } }
B.known = {} :: { [string]: boolean } -- every house the server keeps; the others are scenery of the client
for _, map in pairs(B.maps) do
    for _, b in ipairs(map) do B.known[b[1]] = true end
end

function B.new(map: string): any
    local list = {}
    for _, b in ipairs(B.maps[map] or {}) do
        table.insert(list, { id = b[1], x = b[2], z = b[3], w = b[4], d = b[5], h = b[6], kind = b[7], state = 0, wear = 0, open = 0, bays = {} })
    end
    return { map = map, list = list, flights = {}, lines = {}, n = 0 }
end
-- Houses of another place (CityArenaContract070 of the city side): { id, cx, cz, sx, sz, sy, materialClass, destructible }.
local CLASS = { GlassCurtain = "Glass", ReinforcedConcrete = "Office", NYCBrick = "Brick" } :: { [string]: string }
function B.from(buildings: { any }): { any }
    local out = {}
    for _, b in ipairs(buildings) do table.insert(out, { b.id, b.cx, b.cz, b.sx, b.sz, b.sy, if b.destructible == false then "Rock" else CLASS[b.materialClass] or "Office" }) end
    return out
end

-- ---- bays and pockets --------------------------------------------------------------------------------------------------------------------------------------
-- side: "N" (-z), "S" (+z), "W" (-x), "E" (+x). along: the place on that side, from the middle of the house.
local function sideOf(nx: number, nz: number): string
    return if math.abs(nx) > math.abs(nz) then (if nx < 0 then "W" else "E") else (if nz < 0 then "N" else "S")
end
local function long(b: any, side: string): number
    return if side == "N" or side == "S" then b.w else b.d
end
function B.bay(b: any, side: string, along: number): string
    local l = long(b, side)
    local n = math.max(1, math.floor(l / 20 + 0.5))
    return side .. math.clamp(math.floor((along + l / 2) / l * n) + 1, 1, n)
end
-- In the frame of one side: along it, and how deep inside (0 = the face, negative = in the street).
local function toSide(b: any, side: string, x: number, z: number): (number, number)
    local lx, lz = x - b.x, z - b.z
    if side == "N" then return lx, lz + b.d / 2 elseif side == "S" then return lx, b.d / 2 - lz elseif side == "W" then return lz, lx + b.w / 2 end
    return lz, b.w / 2 - lx
end
local function outward(side: string): (number, number)
    return if side == "W" then -1 elseif side == "E" then 1 else 0, if side == "N" then -1 elseif side == "S" then 1 else 0
end
-- The pocket this body stands in or before, if it fits.
local function pocket(b: any, x: number, z: number, r: number, loose: number): (any, number, number)
    for _, bay in pairs(b.bays) do
        if bay.deep then
            local along, depth = toSide(b, bay.side, x, z)
            if bay.half >= r and math.abs(along - bay.c) <= bay.half - r + loose and depth > -r - 0.01 and depth <= bay.deep - r + loose then return bay, along, depth end
        end
    end
    return nil, 0, 0
end

-- ---- the way of a body --------------------------------------------------------------------------------------------------------------------------------------
-- From x, z by dx, dz. Returns the share of the way that is free, and at its end the wall: normal, block, side, place along it. 1 and nothing: all free.
local function meet(b: any, x: number, z: number, dx: number, dz: number, r: number): (number, number, number, string?, number)
    local hx, hz = b.w / 2, b.d / 2
    local lx, lz = x - b.x, z - b.z
    if math.abs(lx) > hx + r + math.abs(dx) or math.abs(lz) > hz + r + math.abs(dz) then return 1, 0, 0, nil, 0 end
    local function inPocket(bay: any, along: number, depth: number, t0: number): (number, number, number, string?, number)
        local nx, nz = outward(bay.side)
        local flat = bay.side == "N" or bay.side == "S"
        local va, vd = if flat then dx else dz, -(dx * nx + dz * nz)
        local t, hx2, hz2 = 1, 0, 0
        local free = bay.half - r
        if vd > 1e-9 then
            local k = t0 + math.max(0, bay.deep - r - depth) / vd
            if k < t then t, hx2, hz2 = k, nx, nz end
        end
        if depth + vd * (1 - t0) > 0.5 - r and math.abs(va) > 1e-9 then -- the cheeks of the hole
            local s = if va > 0 then 1 else -1
            local k = t0 + math.max(0, free - s * (along - bay.c)) / math.abs(va)
            if k < t then t, hx2, hz2 = k, if flat then -s else 0, if flat then 0 else -s end
        end
        if t >= 1 then return 1, 0, 0, nil, 0 end
        return t, hx2, hz2, bay.side, along + va * (t - t0)
    end
    local bay, along, depth = pocket(b, x, z, r, 0.05)
    if bay and depth > 0.3 - r then return inPocket(bay, along, depth, 0) end
    -- the box grown by the body, with round corners
    local from, to, nx, nz = -math.huge, math.huge, 0, 0
    for axis = 1, 2 do
        local p, v, h = if axis == 1 then lx else lz, if axis == 1 then dx else dz, (if axis == 1 then hx else hz) + r
        if math.abs(v) < 1e-9 then
            if math.abs(p) >= h then return 1, 0, 0, nil, 0 end
        else
            local a, c = (-h - p) / v, (h - p) / v
            if a > c then a, c = c, a end
            if a > from then
                from = a
                if axis == 1 then nx, nz = if v > 0 then -1 else 1, 0 else nx, nz = 0, if v > 0 then -1 else 1 end
            end
            to = math.min(to, c)
        end
    end
    if from > to or to <= 0 or from > 1 then return 1, 0, 0, nil, 0 end
    if from < 0 then -- it touches already: only a push against the wall counts
        if math.abs(lx) <= hx or math.abs(lz) <= hz then -- at a face; the corners are judged below
            if hx + r - math.abs(lx) < hz + r - math.abs(lz) then nx, nz = if lx < 0 then -1 else 1, 0 else nx, nz = 0, if lz < 0 then -1 else 1 end
            if dx * nx + dz * nz >= -1e-9 then return 1, 0, 0, nil, 0 end
        end
        from = 0
    end
    local px, pz = lx + dx * from, lz + dz * from
    if math.abs(px) > hx and math.abs(pz) > hz then -- a corner
        local cx, cz = if px > 0 then hx else -hx, if pz > 0 then hz else -hz
        local ox, oz = lx - cx, lz - cz
        local a, h, c = dx * dx + dz * dz, ox * dx + oz * dz, ox * ox + oz * oz - r * r
        local root = h * h - a * c
        if a < 1e-12 or root < 0 then return 1, 0, 0, nil, 0 end
        local t = (-h - math.sqrt(root)) / a
        if t > 1 or (t < 0 and (c > 0 or h >= 0)) then return 1, 0, 0, nil, 0 end
        t = math.max(0, t)
        nx, nz = (ox + dx * t) / r, (oz + dz * t) / r
        local l = math.sqrt(nx * nx + nz * nz)
        if l > 1e-6 then nx, nz = nx / l, nz / l end
        local side = sideOf(nx, nz)
        return t, nx, nz, side, if side == "N" or side == "S" then cx else cz
    end
    local side = sideOf(nx, nz)
    local at = if side == "N" or side == "S" then px else pz
    local hole, a2, d2 = pocket(b, b.x + px - nx * 0.02, b.z + pz - nz * 0.02, r, 0)
    if hole and hole.side == side then return inPocket(hole, a2, d2, from) end
    return from, nx, nz, side, at
end
function B.sweep(city: any, x: number, z: number, dx: number, dz: number, r: number): (number, any?)
    local best, hit = 1, nil :: any
    for _, b in ipairs(city.list) do
        if b.state < 4 then
            local t, nx, nz, side, along = meet(b, x, z, dx, dz, r)
            if side and t < best then best, hit = t, { block = b, nx = nx, nz = nz, side = side, along = along } end
        end
    end
    return best, hit
end
-- Whoever walks or was shoved into a wall is set before it. Returns where it stands now, and the wall that pushed.
function B.clear(city: any, x: number, z: number, r: number): (number, number, any?)
    local wall = nil :: any
    for pass = 1, 3 do
        local before = wall
        wall = nil
        for _, b in ipairs(city.list) do
            local lx, lz = x - b.x, z - b.z
            local hx, hz = b.w / 2, b.d / 2
            if b.state < 4 and math.abs(lx) < hx + r and math.abs(lz) < hz + r then
                local bay, along, depth = pocket(b, x, z, r, 1.6)
                if bay then
                    local free = bay.half - r
                    local a2, d2 = math.clamp(along, bay.c - free, bay.c + free), math.min(depth, bay.deep - r)
                    if depth < 0.5 - r then a2 = along end -- still in the street
                    local nx, nz = outward(bay.side)
                    if a2 ~= along or d2 ~= depth then
                        if bay.side == "N" or bay.side == "S" then x += a2 - along else z += a2 - along end
                        x += nx * (depth - d2)
                        z += nz * (depth - d2)
                        wall = { block = b, nx = nx, nz = nz, side = bay.side, along = a2 }
                    end
                else
                    local ox, oz = hx + r - math.abs(lx), hz + r - math.abs(lz)
                    local nx, nz, out = 0, 0, 0
                    if math.abs(lx) > hx and math.abs(lz) > hz then
                        local cx, cz = math.abs(lx) - hx, math.abs(lz) - hz
                        local far = math.sqrt(cx * cx + cz * cz)
                        if far >= r then continue end
                        nx, nz, out = (if lx < 0 then -1 else 1) * cx / math.max(far, 1e-6), (if lz < 0 then -1 else 1) * cz / math.max(far, 1e-6), r - far
                    else
                        local sx, sz = if lx < 0 then -1 else 1, if lz < 0 then -1 else 1
                        if math.abs(b.x + sx * (hx + r)) > 138 then ox = 1e9 end -- that face looks out of the arena: nobody can stand there
                        if math.abs(b.z + sz * (hz + r)) > 147 then oz = 1e9 end
                        if pass > 1 or ox == oz then -- between two houses with no room for it: out into the street, or away from the gate
                            sx, sz = if b.x > 0 then -1 else 1, if b.z > 0 then -1 else 1
                            ox, oz = if math.abs(b.x) > 70 then hx + r - sx * lx else 1e9, hz + r - sz * lz
                            if ox < 1e9 then oz = 1e9 end
                        end
                        if ox < oz then nx, out = sx, ox else nz, out = sz, oz end
                    end
                    x += nx * out
                    z += nz * out
                    local side = sideOf(nx, nz)
                    wall = { block = b, nx = nx, nz = nz, side = side, along = if side == "N" or side == "S" then math.clamp(lx, -hx, hx) else math.clamp(lz, -hz, hz) }
                end
            end
        end
        if not wall then return x, z, before end
    end
    return x, z, wall
end
-- The nearest wall somebody could be thrown at: the way to it and how far. Only walls that can be marked, unless any.
function B.near(city: any, x: number, z: number, far: number, any: boolean?): (number?, number, number, any)
    local best, nx, nz, block = far, 0, 0, nil :: any
    for _, b in ipairs(city.list) do
        if b.state < 4 and (any or b.kind ~= "Rock") then
            local px, pz = math.clamp(x, b.x - b.w / 2, b.x + b.w / 2) - x, math.clamp(z, b.z - b.d / 2, b.z + b.d / 2) - z
            local d = math.sqrt(px * px + pz * pz)
            if d > 0.01 and d < best then best, nx, nz, block = d, px / d, pz / d, b end
        end
    end
    return if block then best else nil, nx, nz, block
end

-- Which way to walk to get there: straight on, or to the corner that leads round the first house in between.
function B.way(city: any, x: number, z: number, tx: number, tz: number, r: number): (number, number)
    tx, tz = B.clear(city, tx, tz, r + 0.2) -- a slim one leans on a wall where the wide one cannot stand: next to it, then
    local dx, dz = tx - x, tz - z
    local far = math.sqrt(dx * dx + dz * dz)
    local free, hit = B.sweep(city, x, z, dx, dz, r)
    if not hit or far * (1 - free) < r + 16 then return dx, dz end -- the last steps: whoever stands at a wall or in a hole is reached from here
    local b, best = hit.block, math.huge
    local corners: { any } = {}
    for i, c in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do -- round the house, one after the other
        local cx, cz = b.x + c[1] * (b.w / 2 + r + 2), b.z + c[2] * (b.d / 2 + r + 2)
        local _, _, _, wall = meet(b, cx, cz, tx - cx, tz - cz, r)
        corners[i] = { x = cx, z = cz, out = math.abs(cx) > 137 or math.abs(cz) > 146, rest = if wall then math.huge else math.sqrt((tx - cx) ^ 2 + (tz - cz) ^ 2) }
    end
    for i, c in ipairs(corners) do
        local gx, gz = c.x - x, c.z - z
        local near = math.sqrt(gx * gx + gz * gz)
        local rest = c.rest
        for k = 1, 3, 2 do -- from there the house may still be in the way: on to the next corner
            local o = corners[(i + k - 1) % 4 + 1]
            if not o.out then rest = math.min(rest, math.sqrt((o.x - c.x) ^ 2 + (o.z - c.z) ^ 2) + o.rest) end
        end
        if not c.out and near > 1.5 then
            local _, wall = B.sweep(city, x, z, gx, gz, r)
            local long = near + rest + (if wall then 400 else 0)
            if long < best then best, dx, dz = long, gx, gz end
        end
    end
    return dx, dz
end

-- ---- what a wall does with a body ---------------------------------------------------------------------------------------------------------------------------
-- q: the work of the blow square to the wall, 1 = a full throw of a Razorback. Returns LIGHT, CRACK, BREACH or COLLAPSE, the share of the speed that is left, the bay.
function B.strike(hit: any, q: number, r: number): (string, number, string)
    local b = hit.block
    local wall = B.walls[b.kind] or B.walls.Office
    local name = B.bay(b, hit.side, hit.along)
    if q < B.LIGHT then return "LIGHT", 0, name end
    if wall.breach > 1e6 then return "CRACK", 0, name end -- rock and steel: it hurts, but nothing gives
    local bay = b.bays[name]
    if not bay then
        bay = { side = hit.side, wear = 0, stage = 0 }
        b.bays[name] = bay
    end
    local before = bay.wear
    bay.wear += q
    b.wear += q
    local need = if bay.deep then wall.breach * 0.7 else wall.breach -- behind the front there are floors and pillars
    local since = if bay.deep then bay.wear - bay.at else bay.wear
    local result, left = "CRACK", 0
    if since >= need and q >= wall.breach * 0.35 then -- the last push has to be a real one: no wall falls to a shoulder that leans on it
        result = "BREACH"
        left = 0.75 * math.sqrt(math.clamp(1 - math.max(0, need - (since - q)) / q, 0, 1))
        local l = long(b, hit.side) / 2
        local half = math.min(r + 1.5, l)
        if bay.deep then
            bay.half = math.max(bay.half, half)
            bay.deep = math.min(bay.deep + 5, (if hit.side == "N" or hit.side == "S" then b.d else b.w) * 0.6)
        else
            bay.half, bay.deep = half, r * 1.15 + 3
            b.open += 1
        end
        bay.c = math.clamp(hit.along, -l + bay.half, l - bay.half)
        bay.at, bay.stage = bay.wear, 2
        bay.times = (bay.times or 0) + 1
    elseif bay.wear < wall.crack then
        result = if before == 0 and q < wall.crack * 0.5 then "LIGHT" else "CRACK"
    else
        bay.stage = math.max(bay.stage, 1)
    end
    local deep = 0
    for _, x in pairs(b.bays) do deep += math.max(0, (x.times or 0) - 1) end
    b.state = math.max(b.state, if b.open + deep >= 2 and b.wear >= wall.fall then 4 elseif b.open + deep >= 2 and b.wear >= wall.fall * 0.62 then 3 elseif b.open > 0 then 2 elseif bay.stage > 0 then 1 else 0)
    if b.state == 4 then return "COLLAPSE", left, name end
    return result, left, name
end

-- ---- one line for every client -------------------------------------------------------------------------------------------------------------------------------
local function n1(v: number): string
    return tostring(math.floor(v * 10 + 0.5) / 10)
end
-- The state of every house that is no longer whole: "NY_Block_NE:2:W1/1,W2/2/-6.4/11.5/14.5|…". Somebody who comes back reads the city as it is now.
function B.text(city: any): string
    local out = {}
    for _, b in ipairs(city.list) do
        local bays = {}
        for name, bay in pairs(b.bays) do
            if bay.stage > 0 then table.insert(bays, if bay.deep then `{name}/2/{n1(bay.c)}/{n1(bay.half)}/{n1(bay.deep)}` else `{name}/1`) end
        end
        table.sort(bays)
        if b.state > 0 or #bays > 0 then table.insert(out, `{b.id}:{b.state}:{table.concat(bays, ",")}`) end
    end
    return table.concat(out, "|")
end
function B.read(text: string?): { [string]: any }
    local out = {}
    for id, state, bays in string.gmatch(if type(text) == "string" then text else "", "([%w_]+):(%d):([^|]*)") do
        local list = {}
        for word in string.gmatch(bays :: string, "[^,]+") do
            local name, stage = string.match(word :: string, "^([NSEW]%d+)/(%d)")
            local c, half, deep = string.match(word :: string, "/(%-?[%d%.]+)/([%d%.]+)/([%d%.]+)$")
            if name then list[name] = { side = string.sub(name, 1, 1), stage = tonumber(stage), c = tonumber(c), half = tonumber(half), deep = tonumber(deep) } end
        end
        out[id] = { state = tonumber(state), bays = list }
    end
    return out
end
-- What happened, one line each, the newest last: number;time;type;who;by;x;z;nx;nz;vx;vz;work;air;house;bay;state
-- who, by: "E" the foe, "M1" the first machine. air: seconds off the ground (a throw). Lines leave after LIFE seconds.
B.LIFE = 2.5
B.FIELDS = { "n", "t", "type", "who", "by", "x", "z", "nx", "nz", "vx", "vz", "work", "air", "house", "bay", "state" }
local WORDS = { type = true, who = true, by = true, house = true, bay = true, state = true } :: { [string]: boolean }
function B.tell(city: any, e: any, t: number): string
    city.n += 1
    e.n, e.t = city.n, t
    local row = {}
    for i, f in ipairs(B.FIELDS) do
        local v = e[f]
        row[i] = if WORDS[f] then (if v == nil or v == "" then "-" else tostring(v)) elseif f == "n" then tostring(v) else tostring(math.floor((v or 0) * 100 + 0.5) / 100)
    end
    table.insert(city.lines, { t = t, text = table.concat(row, ";") })
    return B.lines(city, t)
end
function B.lines(city: any, t: number): string
    local out = {}
    while #city.lines > 8 or (city.lines[1] and t - city.lines[1].t > B.LIFE) do table.remove(city.lines, 1) end
    for i, l in ipairs(city.lines) do out[i] = l.text end
    return table.concat(out, "|")
end
function B.heard(text: string?): { any }
    local out = {}
    for line in string.gmatch(if type(text) == "string" then text else "", "[^|]+") do
        local e, i = {} :: any, 0
        for v in string.gmatch(line, "[^;]+") do
            i += 1
            local f = B.FIELDS[i]
            if f then e[f] = if WORDS[f] then (if v == "-" then "" else v) else tonumber(v) end
        end
        if i == #B.FIELDS and e.n and e.x and e.z then table.insert(out, e) end
    end
    return out
end
return B
