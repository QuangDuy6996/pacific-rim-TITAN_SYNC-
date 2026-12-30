-- What the fight tells Gemini's WorldCombatContract090. lune run tests/world090 [folder of WorldCombatContract090.luau] : with a folder the real module answers too.
local Stage, Lib = require("./rc_stage"), require("../tools/mech_run050")
local process, fs, luau = require("@lune/process"), require("@lune/fs"), require("@lune/luau")
local V = Stage.rb.Vector3.new
local W = Lib.load("CombatWorld")
local NAMES = { "OnFootContact", "OnWaterDisplacement", "OnBodyImpact", "OnHeavyLanding", "OnStructureImpact", "OnVehicleImpact", "OnGroundSlam", "OnGrappleThrow", "OnRotorWash", "OnProjectileImpact", "OnBuildingCollapse", "OnActorEnterWater", "OnActorExitWater" }
local function fight()
    for i, type_ in { "FootPlant", "HeavyStomp", "BodyCollision", "FacadeBreach", "StructuralImpact", "KaijuFall", "GrappleThrow", "WaterEntry", "MissileImpact", "PunchImpact" } do
        W.tell(type_, { eventId = "t" .. i, sourceId = "foe", targetId = "mech1", position = V(i, 5, 0), velocity = V(30, 0, 0), massClass = "Colossal", force = 1.5, confirmed = true,
            buildingId = if type_ == "FacadeBreach" or type_ == "StructuralImpact" then "House7" else nil })
    end
end
local got = {}
local stop = W.attach({ OnStructureImpact = true, dispatch = function(_, name, p) got[name] = got[name] or {} table.insert(got[name], p) end })
fight()
stop()
local n = 0
for name, list in got do
    assert(table.find(NAMES, name), name)
    for _, p in list do
        n += 1
        assert(type(p.eventId) == "string" and p.position and p.normal and p.direction and p.speed == 30 and p.effectiveMass == 2900 and p.magnitude == 180 and p.actorId == "foe", name)
        assert(p.targetId == nil or p.targetId == "House7", "a body is no house: " .. tostring(p.targetId))
    end
end
assert(n == 9 and #got.OnStructureImpact == 2 and got.OnStructureImpact[1].confirmed, n)
assert(not got.OnGrappleThrow[1].confirmed, "a throw that begins breaks nothing")
print("PASS world090: 9 of 10 events told, a punch at a body stays between the bodies")
local folder = process.args[1]
if folder then
    local env = { Vector3 = Stage.rb.Vector3, Color3 = Stage.rb.Color3, CFrame = Stage.rb.CFrame, Enum = Stage.rb.Enum }
    local function load(name)
        local own = table.clone(env)
        own.script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) }
        own.require = load
        return luau.load(fs.readFile(folder .. "/" .. name .. ".luau"), { debugName = name, environment = own, injectGlobals = true })()
    end
    local bus = load("WorldCombatContract090").new({})
    local houses = {}
    local real = bus.destruction.applyBuildingImpact
    bus.destruction.applyBuildingImpact = function(self, p) table.insert(houses, p) return real(self, p) end
    local off = W.attach(bus)
    fight()
    fight() -- the same again: every number counts once
    off()
    assert(bus.processed == 9, bus.processed)
    assert(#houses == 2 and houses[1].buildingId == "House7" and houses[1].confirmed, #houses)
    print("PASS world090: Gemini's own module took 9, dropped the 9 that came twice, 2 blows on House7")
end
