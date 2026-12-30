--!strict
-- One blow, one event. The server decides that and where something was hit; this passes the same event on to everything that shows it:
-- the attacker's arm, the body that is hit, camera, sparks, sound, HUD, damage and the world. Nothing here changes health.
--
-- Event = { EventId, AttackerId, TargetId, AttackType, ContactPosition: Vector3, ContactNormal: Vector3 (out of the target),
--           RelativeVelocity: Vector3, ImpactStrength: 0..2, MaterialType, ArmorState, ServerTimestamp }
-- A hit is shown once, however often it arrives; one that comes too late is dropped, because the fight has gone on.
local I = {}
I.__index = I
local LATE, KEEP = 1.2, 256

-- shake: camera, stop: how long the picture of the fist stands, cut: leaves a line instead of a dent, burn: leaves heat
I.attacks = {
    Jab = { strength = 0.35 }, Straight = { strength = 0.6 }, Heavy = { strength = 0.95 }, Hook = { strength = 0.75 }, Uppercut = { strength = 0.85, lift = 1 }, Overhand = { strength = 0.9, down = 1 },
    HammerFist = { strength = 1, down = 1 }, Smash = { strength = 1.3, down = 1 }, Rocket = { strength = 1.5, burn = 0.4, world = "RocketPunchImpact" }, Hydraulic = { strength = 1.1 }, RunningPunch = { strength = 1.1 },
    Counter = { strength = 0.95 }, GroundPunch = { strength = 1.2, world = "GroundSlam" }, Finisher = { strength = 1.6 }, Elbow = { strength = 0.7 }, Shoulder = { strength = 0.9, world = "BodyCollision" },
    Knee = { strength = 0.8, lift = 0.6 }, FrontKick = { strength = 1 }, SideKick = { strength = 1 }, Push = { strength = 0.7, world = "BodyCollision" }, Stomp = { strength = 1.1, down = 1 }, Backhand = { strength = 0.65 }, BodyCheck = { strength = 0.9, world = "BodyCollision" }, GuardBreak = { strength = 0.8 },
    Grab = { strength = 0.25 }, GrabThrow = { strength = 0.9 }, BodySlam = { strength = 1.7, down = 1, world = "GroundSlam" }, GroundPound = { strength = 0.9, down = 1 }, WallSlam = { strength = 1.2, world = "BodyCollision" },
    Tackle = { strength = 1.2, world = "BodyCollision" }, Execution = { strength = 1.8 },
    Slash = { strength = 0.8, cut = true }, SlashFlat = { strength = 0.75, cut = true }, SlashHeavy = { strength = 1.2, cut = true }, Thrust = { strength = 0.95, cut = true }, SlashReverse = { strength = 0.7, cut = true },
    SlashCross = { strength = 1.1, cut = true }, BladeFinisher = { strength = 1.6, cut = true },
    Plasma = { strength = 0.7, burn = 1, world = "PlasmaImpact" }, PlasmaShot = { strength = 0.7, burn = 1, world = "PlasmaImpact" }, Missiles = { strength = 0.5, burn = 0.6, world = "MissileImpact" }, ChestBarrage = { strength = 0.5, burn = 0.6, world = "MissileImpact" },
    -- the foes
    Slam = { strength = 1.5, down = 1, world = "GroundSlam" }, Swipe = { strength = 1 }, Charge = { strength = 1.3, world = "BodyCollision" }, Throw = { strength = 1.1, world = "BodyCollision" }, Pulse = { strength = 0.7, burn = 0.3, world = "ReactorBurst" },
    Bite = { strength = 0.9 }, TailStrike = { strength = 1.1 }, TailGrab = { strength = 0.8, down = 1 }, Acid = { strength = 0.4, burn = 1 }, WingBeat = { strength = 0.45, lift = 0.5 }, SweepBack = { strength = 1 }, Roar = { strength = 0 },
    ShoulderShot = { strength = 0.8, burn = 0.4, world = "MissileImpact" },
} :: { [string]: any }

local ORDER = { "attacker", "target", "camera", "effects", "sound", "hud", "damage", "world" }

-- to: one function (event, what) for each name in ORDER; missing ones are skipped.
function I.new(to: { [string]: (any, any) -> () }): any
    return setmetatable({ to = to, seen = {}, ring = table.create(KEEP, false), at = 0, shown = 0, twice = 0, late = 0, bad = 0 }, I)
end
local function finite(v: any): boolean
    return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end
-- now: the server's time as this client knows it. Returns whether the event was shown.
function I:receive(e: any, now: number): boolean
    if type(e) ~= "table" or type(e.EventId) ~= "number" or type(e.AttackType) ~= "string" or not finite(e.ContactPosition) or not finite(e.ContactNormal)
        or type(e.ImpactStrength) ~= "number" or e.ImpactStrength ~= e.ImpactStrength then
        self.bad += 1
        return false
    end
    if self.seen[e.EventId] then
        self.twice += 1
        return false
    end
    self.at = self.at % KEEP + 1
    local old = self.ring[self.at]
    if old then
        self.seen[old] = nil
    end
    self.ring[self.at], self.seen[e.EventId] = e.EventId, true
    if type(e.ServerTimestamp) == "number" and now - e.ServerTimestamp > LATE then
        self.late += 1
        return false
    end
    local what = I.attacks[e.AttackType] or { strength = 0.6 }
    e.ImpactStrength = math.clamp(e.ImpactStrength, 0, 2)
    for _, name in ORDER do
        local f = self.to[name]
        if f then
            f(e, what)
        end
    end
    self.shown += 1
    return true
end
function I:Destroy()
    table.clear(self.seen)
    table.clear(self.to)
end

-- What the world is told: the contract with the environment, reports/MECH_WORLD_IMPACT_CONTRACT050.md
function I.world(e: any, what: any): string
    return what.world or (if what.cut then "BladeContact" else "PunchImpact")
end
return I
