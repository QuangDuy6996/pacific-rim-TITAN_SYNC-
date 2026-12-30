-- What the fight tells the world, with the names and fields of reports/COMBAT_WORLD_CONTRACT060.md and the check Gemini's adapter makes (WORLD_COMBAT_CONTRACT060.md).
-- lune run tests/world060 [path of WorldCombatAdapter060.luau's folder]     With a path the real adapter answers instead of the copy of its rules.
local Stage, Lib, process, fs = require("./rc_stage"), require("../tools/mech_run050"), require("@lune/process"), require("@lune/fs")
local V = Stage.rb.Vector3.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 30 then print("FAIL", if type(what) == "function" then what() else what) end
    end
end
local W = Lib.load("CombatWorld")
local C = require("../src/shared/Config")
local I = require("../src/shared/Impact")(C)
-- ---- their rules, word for word from WorldCombatAdapter060.validatePayload
local THEIRS = { "FootPlant", "HeavyStep", "SprintStep", "JumpLaunch", "LandingImpact", "BodySlide", "BodyRoll", "WallSlam", "BuildingImpact", "PunchShockwave", "SwordSlash", "TailSweep", "EnergyBeam", "PlasmaBlast", "VehicleContact",
    "WaterEntry", "WaterExit", "KaijuRoar", "DetachedPartImpact" }
local function accept(p)
    if type(p) ~= "table" then return false, "not a table" end
    if not table.find(THEIRS, p.EventType) then return false, "name " .. tostring(p.EventType) end
    if type(p.EntityId) ~= "string" or p.EntityId == "" then return false, "EntityId" end
    if not table.find({ "LightMech", "HeavyMech", "SuperHeavyMech", "KaijuMedium", "KaijuBoss", "Projectile", "Debris" }, p.EntityClass) then return false, "EntityClass" end
    if not p.Position or not p.Direction or not p.Velocity then return false, "vectors" end
    if math.abs(p.Direction.Magnitude - 1) > 1e-3 then return false, "Direction is no unit" end
    if not table.find({ "Light", "Medium", "Heavy", "Colossal" }, p.MassClass) then return false, "MassClass" end
    if not (p.Energy >= 10 and p.Energy <= 500) then return false, "Energy " .. p.Energy end
    if not (p.Radius > 0) or not (p.ContactArea >= 0) then return false, "Radius" end
    if not (p.ThermalLevel >= 0 and p.ThermalLevel <= 1 and p.ElectricLevel >= 0 and p.ElectricLevel <= 1) then return false, "levels" end
    if type(p.WaterInteraction) ~= "boolean" or type(p.Timestamp) ~= "number" then return false, "types" end
    return true
end
local seen, got = {}, {}
local stop = W.on(function(e)
    seen[e.type] = (seen[e.type] or 0) + 1
    table.insert(got, e)
    for _, f in W.fields do check(e[f] ~= nil, function() return `{e.type} without {f}` end) end
    check(math.abs(e.direction.Magnitude - 1) < 1e-3 and math.abs(e.normal.Magnitude - 1) < 1e-3, function() return `{e.type}: direction {e.direction}, normal {e.normal}` end)
    check(table.find(W.impact, e.impactClass) and table.find(W.impact, e.massClass) and table.find(W.energy, e.energyClass), function() return `{e.type}: {e.impactClass} {e.massClass} {e.energyClass}` end)
    local p = W.payload(e)
    if e.type == "FootLift" or string.sub(e.type, 1, 7) == "Grapple" then check(p == nil, `{e.type} goes to nobody`) else -- a throw that begins breaks nothing
        local ok, why = accept(p)
        check(ok, function() return `{e.type} is refused: {why}` end)
    end
end)
-- ---- every attack and every blow of the server, by every machine, as the client reads it
for _, list in { I.attacks, I.blows } do
    for kind, a in list do
        for _, by in { "Gipsy", "Striker", "Atlas", "Hunter", "Leatherback", "Otachi" } do
            for _, result in { "hit", "block" } do
                local text = I.text({ id = 7, by = 1, to = 1, kind = kind, weapon = a.weapon, part = "Chest", class = "HEAVY", stand = "STABLE", armor = "Whole", result = result, force = a.force, speed = a.speed, x = 3, y = 18, z = -4, lx = 0, ly = 18, lz = 2, px = 0.6, py = 0, pz = 0.8 })
                local b = I.read(text)
                check(b ~= nil, `{kind}: the line cannot be read`)
                local foe = list == I.attacks
                local e = W.blow(b, V(0.6, 0, -0.8), { id = if foe then "foe" else "mech1", name = by, size = if by == "Otachi" then 1.38 else 1 }, { id = if foe then "mech1" else "foe", foe = not foe }, nil)
                check(e and e.confirmed and e.eventId == (if foe then "bfoe>mech1:7" else "bmech1>foe:7"), function() return `{kind}: {e and e.eventId}` end)
            end
        end
    end
end
local e = W.blow(I.read(I.text({ id = 8, by = 1, to = 1, kind = "Left", weapon = "Fist", part = "Chest", class = "LIGHT", stand = "STABLE", armor = "Whole", result = "hit", force = 30, speed = 46, x = 0, y = 18, z = 0, lx = 0, ly = 18, lz = 2, px = 0, py = 0, pz = 1 })), V(0, 0, -1), { id = "mech1", name = "Gipsy" }, { id = "foe", foe = true }, "ArmL")
check(e.type == "ShoulderCollision", "without its left arm the left blow is a shoulder")
-- ---- everything else
for _, t in W.types do
    if not seen[t] then W.tell(t, { sourceId = "mech1", position = V(1, 0, 2), name = "Atlas", material = if string.sub(t, 1, 5) == "Water" then "Water" else nil }) end
end
for _, t in W.types do check(seen[t], `{t} was never told`) end
-- ---- nonsense and broken listeners
check(W.tell("Nothing", { position = V(0, 0, 0) }) == nil and W.tell("FootPlant", {}) == nil and W.tell("FootPlant", { position = V(0 / 0, 0, 0) }) == nil, "nonsense is told")
local n = #got
W.on(function() error("broken on purpose") end)
W.tell("FootPlant", { position = V(0, 0, 0) })
W.tell("FootPlant", { position = V(0, 0, 0) })
check(#got == n + 2, "a broken listener takes the others with it")
stop()
W.tell("FootPlant", { position = V(0, 0, 0) })
check(#got == n + 2, "who left still hears")
check(#W.last == 64, `the list holds {#W.last}`)
-- ---- the adapter: the houses change hands and come back
local folder = process.args[1]
local answers = { ok = 0, no = 0 }
local adapter
if folder then
    local rb, luau, cache = require("@lune/roblox"), require("@lune/luau"), {}
    local function node(kind)
        return { ClassName = kind, Name = kind, Destroy = function() end, FindFirstChild = function() end, GetChildren = function() return {} end, Color = rb.Color3.new(1, 1, 1), CFrame = rb.CFrame.new(), Size = rb.Vector3.new(1, 1, 1) }
    end
    local names = setmetatable({}, { __index = function(_, k) return k end })
    local env = { game = { GetService = function() return {} end }, workspace = node("Workspace"), Instance = { new = node }, script = { Parent = names } }
    for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum" } do env[k] = rb[k] end
    local function module(name)
        if cache[name] == nil then cache[name] = luau.load(fs.readFile(`{folder}/{name}.luau`), { debugName = name, environment = env, injectGlobals = true })() end
        return cache[name]
    end
    env.require = module
    adapter = module("WorldCombatAdapter060").new({ mapName = "Shanghai" })
    local ask = adapter.dispatchEvent
    adapter = setmetatable({ dispatchEvent = function(_, p) local r = ask(adapter.real, p) if r.ok then answers.ok += 1 else answers.no += 1 print("refused", p.EventType, r.error) end return r end, real = adapter }, nil)
else
    adapter = { dispatchEvent = function(_, p) if accept(p) then answers.ok += 1 else answers.no += 1 end end }
end
local off = W.attach(adapter)
check(W.owned, "the houses belong to the adapter")
for _, x in got do W.tell(x.type, x) end
check(answers.no == 0 and answers.ok > 100, `the adapter: {answers.ok} taken, {answers.no} refused`)
off()
check(not W.owned, "and come back")
print(string.format("%s world060 %d/%d, %d events, adapter%s took %d", if fails == 0 then "PASS" else "FAIL", count - fails, count, #got, if folder then " (the real one)" else "", answers.ok))
if fails > 0 then process.exit(1) end
