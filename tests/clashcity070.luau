-- What the clients make of the server's word about throws and walls: every number once, the same city for everybody, holes one can walk into, all whole again for the next match.
-- lune run tests/clashcity070 [folder of Gemini's WorldCombatAdapter070.luau]     Logic only. How it looks is seen in Studio.
local Stage, process, fs = require("./rc_stage"), require("@lune/process"), require("@lune/fs")
local V = Stage.rb.Vector3.new
local Blocks = require("../src/shared/Blocks")
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 20 then print("FAIL", what) end
    end
end
local W = Stage.new()
local Dress, Clash, World, Meta = W.load("CityDress"), W.load("Clash"), W.load("CombatWorld"), W.load("WorldMeta")
local life = Dress.newYork(W.node and W.node("Folder") or { ClassName = "Folder" })

-- ---- the server's boxes are the houses one sees -----------------------------------------------------------------------------------------------------------
local n = 0
for _, b in Blocks.new("NewYork").list do
    local h = life.houses[b.id]
    if string.sub(b.id, 1, 9) == "NY_Block_" then
        n += 1
        check(h and h.x == b.x and h.z == b.z and h.w == b.w and h.d == b.d and h.h == b.h and h.kind == b.kind, `{b.id} is not where the server has it`)
    end
end
check(n == 8, `{n} houses`)
for id in life.houses do check(Blocks.known[id], `{id} is unknown to the server`) end
do -- the same for Shanghai: six houses in the yard, and none that only one side knows of
    local shanghai, seen = Dress.shanghai(W.node and W.node("Folder") or { ClassName = "Folder" }, function(_, p) return p end), 0
    for _, b in Blocks.new("Shanghai").list do
        local h = shanghai.houses[b.id]
        if h then
            seen += 1
            check(h.x == b.x and h.z == b.z and h.w == b.w and h.d == b.d and h.h == b.h and h.kind == b.kind, `{b.id} is not where the server has it`)
        else
            check(b.kind == "Rock" or string.find(b.id, "Gate"), `{b.id} stops machines and is not seen`)
        end
    end
    check(seen == 6, `{seen} houses in Shanghai`)
    for id, h in shanghai.houses do -- what stands within the walk of a machine has to be solid
        check(Blocks.known[id] or math.abs(h.x) - h.w / 2 > 138 or math.abs(h.z) - h.d / 2 > 147, `{id} is seen in the arena and stops nobody`)
    end
end
local rocks = 0
for _, c in Meta.get("HaLong").colliders do
    for _, b in Blocks.new("HaLong").list do
        if b.id == c.name then
            rocks += 1
            check(b.x == c.cx and b.z == c.cz and b.w == c.sx and b.d == c.sz, `{b.id} is not where the server has it`)
        end
    end
end
check(rocks == 4, `{rocks} rocks`)

-- ---- numbers -----------------------------------------------------------------------------------------------------------------------------------------------
local told, hits = {}, 0
local body = { size = 1, name = "Gipsy", crash = function() hits += 1 end }
local clash = Clash.new({ town = function() return life end, body = function() return body end, tell = function(kind, d) table.insert(told, World.tell(kind, d)) end, epoch = function() return 7 end })
local city = Blocks.new("NewYork")
local function scene(t) return { t = t, city = Blocks.text(city), clash = Blocks.lines(city, t) } end
local function tell(kind, t, more)
    local e = { type = kind, who = "E", by = "M1", x = 79, z = 16, nx = -1, nz = 0, vx = 50, vz = 0, work = 0.9, air = 0.5, house = "", bay = "", state = "" }
    for k, v in more or {} do e[k] = v end
    Blocks.tell(city, e, t)
end
tell("GrappleLock", 1)
clash.step(scene(1), true, V(0, 0, 0))
check(#told == 0, "who has just come hears of what is over")
tell("GrappleThrow", 1.5)
for _ = 1, 5 do clash.step(scene(1.5), true, V(0, 0, 0)) end
check(#told == 1 and told[1].type == "GrappleThrow" and told[1].eventId == "c7:2", "a number is told more or less than once")
local hole = { block = nil, side = "W", along = 0, nx = -1, nz = 0 }
for _, b in city.list do if b.id == "NY_Block_NE" then hole.block = b end end
local result, _, bay = Blocks.strike(hole, 0.9, 9)
check(result == "BREACH", result)
tell("FacadeBreach", 2, { house = "NY_Block_NE", bay = bay, state = "2" })
local shake = clash.step(scene(2), true, V(40, 0, 16))
local e = told[#told]
check(e.type == "FacadeBreach" and e.buildingId == "NY_Block_NE" and e.zoneId == bay and e.confirmed and e.sourceId == "mech1" and e.targetId == "foe" and hits == 1 and shake > 0.3, "the breach lost something on its way")

-- ---- the hole ----------------------------------------------------------------------------------------------------------------------------------------------
local h = life.houses.NY_Block_NE
local pocket = hole.block.bays[bay]
local function solidAt(x, y, z) -- the big boxes of the house that fill a place; what lies about inside does not count
    for _, p in h.lower do
        local s, c = p.Size, p.CFrame.Position
        if p.Parent and math.min(s.X, s.Y, s.Z) > 6 and math.abs(x - c.X) < s.X / 2 and math.abs(y - c.Y) < s.Y / 2 and math.abs(z - c.Z) < s.Z / 2 then return true end
    end
    return false
end
check(h.state == 2 and h.open[bay] ~= nil, "no hole in the picture")
local face = h.x - h.w / 2
for y = 6, 20, 3 do
    for z = -pocket.half + 1, pocket.half - 1, 2 do
        for d = 1, pocket.deep - 1, 2 do check(not solidAt(face + d, y, h.z + pocket.c + z), `a wall stands in the hole at {d} {y} {z}`) end
        check(solidAt(face + pocket.deep + 3, y, h.z + pocket.c + z), "the house has no back")
    end
    check(solidAt(face + 3, y, h.z + pocket.c + pocket.half + 2) and solidAt(face + 3, y, h.z + pocket.c - pocket.half - 2), "the wall beside the hole is gone")
end
check(solidAt(face + 3, h.split - 1.5, h.z + pocket.c), "nothing over the hole")
do -- the pieces fill exactly what the wall filled, less the hole
    local volume, whole = 0, 0
    for _, p in h.lower do
        local s = p.Size
        if p.Parent and s.Y > 6 and math.min(s.X, s.Y, s.Z) > 1 and table.find(h.wounds, p) and p.CFrame.Position.Y > 5 then volume += s.X * s.Y * s.Z end
    end
    for _, g in h.gone do if g[1].Size.Y > 20 then whole = g[1].Size.X * g[1].Size.Y * g[1].Size.Z end end
    local tall = math.min(h.split - 2.5, pocket.half * 2.5) - 4.2
    check(whole > 0 and math.abs(volume - (whole - pocket.deep * pocket.half * 2 * tall)) < whole * 0.02, `volume {volume} of {whole}`)
end
-- ---- nothing this client sees breaks a house of the server
for _ = 1, 40 do
    life:hit(V(face, 8, 16), V(1, 0, 0), 2, 12)
    life:step(0.5, { { id = "m1", x = face + (_ % 2) * 9, z = 16, r = 6 } })
end
check(h.state == 2, "a blow in the picture broke a house of the server")

-- ---- a replay shows it again and tells nobody; the next match finds all whole; who comes late sees the city as it is ---------------------------------------
local parts = #W.parts
local before = #told
clash.step({ t = 1.4, city = "", clash = "" }, false, nil)
check(h.state == 0 and next(h.open) == nil and #h.gone == 0 and solidAt(face + 3, 10, h.z), "the replay begins in ruins")
clash.step(scene(2), false, nil)
check(h.state == 2 and hits == 2, "the replay does not show it")
check(#told == before, "a replay is told as if it happened")
clash.step(scene(2.1), true, nil)
check(#told == before, "after the replay old numbers are told again")
for _ = 1, 30 do -- thirty rematches: nothing is left over
    clash.step({ t = 0, city = "", clash = "" }, true, nil)
    clash.step(scene(2), true, nil)
end
clash.step({ t = 0, city = "", clash = "" }, true, nil)
local alive, lost = 0, 0
for _, p in W.parts do if p.Parent then alive += 1 end end
for _, x in life.houses do
    lost += #x.gone + #x.wounds
    for p, cf in x.base do check(p.Parent and (p.CFrame.Position - cf.Position).Magnitude < 1e-3, "a part did not come home") end
end
check(lost == 0, `{lost} pieces left over`)
hole.block.state = 4
local late = Clash.new({ town = function() return life end, body = function() return nil end, tell = function() check(false, "who comes late is told of old blows") end, epoch = function() return 7 end })
late.step(scene(30), true, nil)
for _ = 1, 30 do life:step(1 / 30, {}) end
check(h.state == 4 and h.fall == 1, "who comes late sees it fall again")
life:reset()

-- ---- Gemini's side: 15 fields; a throw that begins breaks nothing --------------------------------------------------------------------------------------------
local FIELDS = { "eventId", "timestamp", "sourceId", "targetId", "position", "normal", "velocity", "direction", "massClass", "energyClass", "radius", "material", "confirmed" }
local got = {}
local folder = process.args[1]
local real
if folder then
    local luau, cache, rb = require("@lune/luau"), {}, Stage.rb
    local function node(kind) return { ClassName = kind, Name = kind, Destroy = function() end, FindFirstChild = function() end, GetChildren = function() return {} end, GetDescendants = function() return {} end, Emit = function() end } end
    local env = { game = { GetService = function() return {} end }, workspace = node("Workspace"), Instance = { new = node }, script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) } }
    for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum" } do env[k] = rb[k] end
    env.require = function(name)
        if cache[name] == nil then cache[name] = luau.load(fs.readFile(`{folder}/{name}.luau`), { debugName = name, environment = env, injectGlobals = true })() end
        return cache[name]
    end
    real = env.require("WorldCombatAdapter070").new({ mapName = "NewYork" })
end
local off = World.attach({ dispatch = function(_, kind, p)
    table.insert(got, { kind, p })
    if real then
        local r = real:dispatch(kind, p)
        check(r.ok or r.reason == "awaiting_confirmed_impact" or r.error == nil and r.reason ~= nil and not string.find(r.reason, "invalid") and not string.find(r.reason, "missing"), `{kind}: {r.error or r.reason}`)
    end
end, dispatchEvent = function() end })
for _, x in told do World.tell(x.type, x) end
off()
check(#got >= 2, "nothing arrived")
for _, g in got do
    for _, f in FIELDS do check(g[2][f] ~= nil, `{g[1]} without {f}`) end
    check(g[2].confirmed == (g[1] ~= "GrappleThrow"), `{g[1]}: confirmed {g[2].confirmed}`)
end
-- ---- the adapter of 080 with real events: takes each once, and what is not confirmed breaks nothing. It keeps books of its own and draws nothing, so the match does not attach it
do
    local new = W.load("WorldCombatAdapter080").new({ mapId = "NewYork" })
    for _, b in Blocks.new("NewYork").list do
        new.destruction:registerBuilding(b.id, V(b.x, b.h / 2, b.z), V(b.w, b.h, b.d), "Glass", true)
    end
    local broke, met = 0, {}
    for _, g in got do
        local r = new:dispatch(g[1], g[2])
        check(r.accepted == not met[g[2].eventId], `080 {g[1]}: {r.reason or "taken a second time"}`)
        met[g[2].eventId] = true
        if r.buildingResult and r.buildingResult.accepted then
            broke += 1
            check(g[2].confirmed, `080: {g[1]} breaks a house and nobody confirmed it`)
        end
        check(new:dispatch(g[1], g[2]).reason == "duplicate_event_id", `080 counts {g[1]} twice`)
    end
    check(broke > 0, "080: no house was touched")
end
print(`{if fails == 0 then "PASS" else "FAIL"} clashcity070 {count - fails}/{count}, {parts} parts, adapter{if folder then " (the real one)" else ""} took {#got}`)
if fails > 0 then process.exit(1) end
