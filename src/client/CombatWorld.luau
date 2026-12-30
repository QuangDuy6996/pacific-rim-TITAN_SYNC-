--!strict
-- What the fight tells the world: reports/COMBAT_WORLD_CONTRACT060.md. The bodies say what happened, whoever draws streets, houses, traffic or the sea listens.
-- Nothing here changes hit points. confirmed = true: the event was read from the server's snapshot, every client tells it with the same eventId.
-- confirmed = false: a picture of this client (a foot, a fall, water); others may see it a moment earlier or later, so nothing that counts may hang on it.
local V = Vector3.new
local W = {}
W.version = "0.7.0"
W.types = {
    "FootPlant", "FootLift", "HeavyStomp", "PunchImpact", "RocketPunchImpact", "BladeImpact", "PlasmaImpact", "MissileImpact", "BodyCollision", "ShoulderCollision", "TailSweep",
    "GrappleThrow", "MechFall", "KaijuFall", "GroundSlide", "WallImpact", "WaterEntry", "WaterExit", "ReactorBurst", "DetachedPartImpact",
    "GrappleStart", "GrappleLock", "GrappleRelease", "FacadeBreach", "HeavyLanding", "StructuralImpact", -- 0.7.0, from the server's own lines (Clash)
}
W.fields = { "eventId", "timestamp", "sourceId", "targetId", "position", "normal", "velocity", "direction", "massClass", "impactClass", "energyClass", "radius", "material", "attackType", "confirmed" }
W.impact = { "Light", "Medium", "Heavy", "Colossal" }
W.energy = { "Kinetic", "Thermal", "Plasma", "Electric", "Explosive", "Chemical" }
W.now = 0 -- the time of the match as it is drawn; the actors keep it
W.owned = false -- true: a world system of its own answers, the houses of CitySimulation leave these blows alone
W.last = {} :: { any } -- the newest 64, for a panel and for tests
W.counts = {} :: { [string]: number }
local count = 0
local ears = {} :: { (any) -> () }
local KNOWN = {} :: { [string]: boolean }
for _, t in W.types do KNOWN[t] = true end

-- fn(event) for every event. Returns a function that ends it. A listener that breaks is dropped, the fight goes on.
function W.on(fn: (any) -> ()): () -> ()
    table.insert(ears, fn)
    return function()
        local i = table.find(ears, fn)
        if i then table.remove(ears, i) end
    end
end
function W.reset()
    table.clear(W.last)
    table.clear(W.counts)
    count, W.now = 0, 0
end
local ZERO, UP = V(0, 0, 0), V(0, 1, 0)
local function unit(v: Vector3?, other: Vector3): Vector3
    return if v and v.Magnitude > 1e-3 and v.Magnitude < 1e6 then v.Unit else other
end
-- type: one of W.types. d: whatever is known; the rest gets a plain value, so that every field is always there. Returns the event, or nil for nonsense.
function W.tell(type_: string, d: any): any?
    local at = d.position
    if not KNOWN[type_] or not at or at.X ~= at.X or at.Y ~= at.Y or at.Z ~= at.Z then return nil end
    count += 1
    W.counts[type_] = (W.counts[type_] or 0) + 1
    local e = {
        type = type_, eventId = d.eventId or `l{count}`, timestamp = d.timestamp or W.now, sourceId = d.sourceId or "world", targetId = d.targetId or "", position = at,
        normal = unit(d.normal, UP), velocity = d.velocity or ZERO, direction = unit(d.direction or d.velocity, V(0, 0, -1)), massClass = d.massClass or "Heavy", impactClass = d.impactClass or "Medium",
        energyClass = d.energyClass or "Kinetic", radius = math.clamp(d.radius or 6, 0.5, 60), material = d.material or "Metal", attackType = d.attackType or type_, confirmed = d.confirmed == true,
        force = math.clamp(d.force or 0.5, 0, 3), name = d.name, stop = d.stop, -- beyond the contract: 0..3 how hard, the model, the end of a sweep
        buildingId = d.buildingId, zoneId = d.zoneId, -- of the server: which house, which bay of it
    }
    if #W.last >= 64 then table.remove(W.last, 1) end
    table.insert(W.last, e)
    for i = #ears, 1, -1 do
        local ok, why = pcall(ears[i], e)
        if not ok then
            warn(`CombatWorld: a listener was dropped at {type_}: {why}`)
            table.remove(ears, i)
        end
    end
    return e
end

-- ---- who is how heavy ----------------------------------------------------------------------------------------------------------------------------------
W.mass = { Gipsy = "Heavy", Striker = "Medium", Atlas = "Colossal", Hunter = "Heavy", Leatherback = "Heavy", Otachi = "Heavy" } :: { [string]: string }
function W.heavy(name: string?, size: number?): string
    local m = W.mass[name or ""] or "Heavy"
    return if (size or 1) > 1.25 then "Colossal" else m
end
function W.class(force: number): string
    return if force < 0.4 then "Light" elseif force < 0.85 then "Medium" elseif force < 1.4 then "Heavy" else "Colossal"
end

-- ---- a blow of the server ------------------------------------------------------------------------------------------------------------------------------
-- What Contact.read gives, and who took it. b.kind is the command or the attack, b.weapon what struck.
local GUN = { Gipsy = "PlasmaImpact", Striker = "MissileImpact", Atlas = "RocketPunchImpact", Hunter = "PlasmaImpact" } :: { [string]: string }
local ENERGY = { PlasmaImpact = "Plasma", MissileImpact = "Explosive", ReactorBurst = "Explosive" } :: { [string]: string }
function W.kindOf(b: any, by: string?): (string, string)
    local w = b.weapon
    if b.kind == "Burst" then return "ReactorBurst", "Explosive" end
    if b.kind == "Pull" then return "GrappleStart", "Kinetic" end -- a hook that bites; who really flies, and into what, the server tells by itself
    if w == "Gun" then
        local t = GUN[by or ""] or "PlasmaImpact"
        return t, if by == "Hunter" then "Kinetic" else ENERGY[t] or "Kinetic"
    end
    if w == "Rail" then return "PlasmaImpact", "Electric" end
    if w == "Blade" or (w == "Fist" and by == "Striker") then return "BladeImpact", "Kinetic" end
    if w == "Tail" then return "TailSweep", "Kinetic" end
    if w == "Wave" then return "ReactorBurst", "Electric" end
    if w == "Acid" then return "PlasmaImpact", "Chemical" end
    if w == "Horn" or w == "Jaw" or w == "Grip" then return "BodyCollision", "Kinetic" end
    if w == "Wall" then return "WallImpact", "Kinetic" end
    return "PunchImpact", "Kinetic" -- a fist, a claw
end
-- way: where it pushes (world). from, to: { id, name, size }. lost: the arm the striker has lost, its shoulder does the work then.
function W.blow(b: any, way: Vector3, from: any, to: any, lost: string?): any?
    local t, energy = W.kindOf(b, from.name)
    if t == "PunchImpact" and ((lost == "ArmL" and b.kind == "Left") or (lost == "ArmR" and b.kind == "Right")) then t = "ShoulderCollision" end
    local at = V(b.x, b.y, b.z)
    local force = math.clamp(b.force / 46, 0.1, 2.4)
    local flat = V(way.X, 0, way.Z)
    return W.tell(t, {
        eventId = `b{from.id}>{to.id}:{b.id}`, sourceId = from.id, targetId = to.id, position = at, normal = -way, direction = way, velocity = way * math.min(b.speed, 300), massClass = W.heavy(from.name, from.size),
        impactClass = W.class(force), energyClass = energy, radius = 5 + 7 * force, material = if to.foe then "Flesh" else "Metal", attackType = `{b.kind}{if b.result == "hit" then "" else ":" .. b.result}`,
        confirmed = true, force = force, name = from.name, stop = if t == "TailSweep" and flat.Magnitude > 0.1 then at + flat.Unit * 16 else nil,
    })
end

-- ---- Gemini's world system: WORLD_COMBAT_CONTRACT060.md, 14 fields, 19 names ---------------------------------------------------------------------------
local NAME = {
    FootPlant = "FootPlant", HeavyStomp = "HeavyStep", PunchImpact = "PunchShockwave", RocketPunchImpact = "PunchShockwave", BladeImpact = "SwordSlash", PlasmaImpact = "PlasmaBlast", MissileImpact = "PlasmaBlast",
    BodyCollision = "PunchShockwave", ShoulderCollision = "PunchShockwave", TailSweep = "TailSweep", MechFall = "LandingImpact", KaijuFall = "LandingImpact", GroundSlide = "BodySlide",
    WallImpact = "WallSlam", WaterEntry = "WaterEntry", WaterExit = "WaterExit", ReactorBurst = "PlasmaBlast", DetachedPartImpact = "DetachedPartImpact",
    FacadeBreach = "WallSlam", StructuralImpact = "WallSlam", HeavyLanding = "LandingImpact",
} :: { [string]: string } -- FootLift has no answer there, and neither has a throw that has only begun
local BODY = { Gipsy = "HeavyMech", Striker = "LightMech", Atlas = "SuperHeavyMech", Hunter = "HeavyMech" } :: { [string]: string }
local WORK = { FootPlant = 26, HeavyStomp = 60, WaterEntry = 90, WaterExit = 40, MechFall = 210, KaijuFall = 260, GroundSlide = 90, WallImpact = 190, DetachedPartImpact = 120, ReactorBurst = 260, FacadeBreach = 280, StructuralImpact = 400, HeavyLanding = 200 } :: { [string]: number }
function W.payload(e: any): any?
    local name = NAME[e.type]
    if not name then return nil end
    local hot = if e.energyClass == "Plasma" then 0.9 elseif e.energyClass == "Explosive" then 0.8 elseif e.energyClass == "Thermal" then 0.75 elseif e.energyClass == "Chemical" then 0.3 else 0.05
    local wet = e.material == "Water" or e.type == "WaterEntry" or e.type == "WaterExit"
    local foe = e.sourceId == "foe"
    return {
        EventType = name, EntityId = e.sourceId, EntityClass = if e.type == "DetachedPartImpact" then "Debris" elseif foe then (if e.massClass == "Colossal" then "KaijuBoss" else "KaijuMedium") else BODY[e.name or ""] or "HeavyMech",
        Position = e.position, Direction = e.direction, Velocity = e.velocity, MassClass = e.massClass, Energy = math.clamp((WORK[e.type] or 150) * math.max(0.2, e.force), 10, 500), Radius = e.radius,
        ContactArea = math.clamp(e.radius * e.radius * 0.6, 1, 400), ThermalLevel = hot, ElectricLevel = if e.energyClass == "Electric" then 0.85 elseif e.energyClass == "Plasma" then 0.5 else 0, WaterInteraction = wet,
        Timestamp = e.timestamp, EndPosition = e.stop, SurfaceMaterial = if wet then "ShallowWater" else nil,
    }
end
-- WorldCombatAdapter070: 15 fields, and only what the server has confirmed may break a house. A throw that begins is told without that word: nothing falls because of it.
local SEVENTY = { GrappleThrow = true, BodyCollision = true, WallImpact = true, FacadeBreach = true, GroundSlide = true, HeavyLanding = true, StructuralImpact = true, MechFall = true, KaijuFall = true, DetachedPartImpact = true } :: { [string]: boolean }
function W.payload070(e: any): any?
    if not SEVENTY[e.type] then return nil end
    return {
        eventId = e.eventId, timestamp = e.timestamp, sourceId = e.sourceId, targetId = e.targetId, position = e.position, normal = e.normal, velocity = e.velocity, direction = e.direction,
        massClass = e.massClass, energyClass = e.energyClass, radius = e.radius, material = e.material, buildingId = e.buildingId, zoneId = e.zoneId, confirmed = e.confirmed and e.type ~= "GrappleThrow",
    }
end
-- WorldCombatContract090: thirteen names. It takes older names too, but not most of these, and guesses every speed and mass it is not told.
local NINETY = {
    FootPlant = "OnFootContact", HeavyStomp = "OnGroundSlam", GroundSlide = "OnBodyImpact", BodyCollision = "OnBodyImpact", TailSweep = "OnBodyImpact", WallImpact = "OnStructureImpact",
    FacadeBreach = "OnStructureImpact", StructuralImpact = "OnStructureImpact", HeavyLanding = "OnHeavyLanding", MechFall = "OnHeavyLanding", KaijuFall = "OnHeavyLanding",
    GrappleThrow = "OnGrappleThrow", WaterEntry = "OnActorEnterWater", WaterExit = "OnActorExitWater", PlasmaImpact = "OnProjectileImpact", MissileImpact = "OnProjectileImpact", ReactorBurst = "OnProjectileImpact",
} :: { [string]: string }
local TONS = { Light = 700, Medium = 1500, Heavy = 1980, Colossal = 2900 } :: { [string]: number }
function W.payload090(e: any): (string?, any)
    local name = NINETY[e.type]
    if not name then return nil, nil end
    return name, {
        eventId = e.eventId, timestamp = e.timestamp, position = e.position, normal = e.normal, direction = e.direction, speed = if e.velocity then e.velocity.Magnitude else 0,
        effectiveMass = TONS[e.massClass] or 1980, radius = e.radius, magnitude = 120 * math.max(0.2, e.force or 1), material = e.material, actorId = e.sourceId,
        targetId = e.buildingId, confirmed = e.confirmed and e.type ~= "GrappleThrow", -- a target is a house, never the body that was hit
    }
end
-- adapter: WorldCombatContract090.new(...), WorldCombatAdapter070.new(...) or 060. From now on the houses belong to it. Returns what ends it.
function W.attach(adapter: any): () -> ()
    W.owned = true
    local off = W.on(function(e)
        if adapter.OnStructureImpact then
            local name, told = W.payload090(e)
            if name then adapter:dispatch(name, told) end
            return
        end
        local new = if adapter.dispatch then W.payload070(e) else nil
        local p = if new then nil else W.payload(e)
        if new then adapter:dispatch(e.type, new) elseif p and adapter.dispatchEvent then adapter:dispatchEvent(p) end
    end)
    return function()
        W.owned = false
        off()
    end
end
return W
