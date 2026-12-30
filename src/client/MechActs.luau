--!strict
-- Which motion belongs to what the server says. Pure: the server's words in, the name of a move and the side out.
local A = {}
-- by frame of the game (Config.frames) and by kind of foe (Config.foes). Where no model stands, the block body stays.
A.mechs = { "Gipsy", "Striker", "Atlas", "Hunter", "Gipsy", "Hunter" } :: { [number]: string }
A.paint = { [5] = Color3.new(0.62, 0.86, 0.5), [6] = Color3.new(0.56, 0.42, 0.76) } :: { [number]: Color3 } -- HALO and ANCHOR have no model of their own yet: another one's, in their colours
A.foes = { "Leatherback", "Otachi", "Otachi" } :: { [number]: string }
A.grow = { 1, 1, 1.38 } -- the boss is the winged kind, a third larger and darker: there is no third model
-- { move, side }, one for each step of a chain of three; every machine fights with its own weapons
A.acts = {
    Gipsy = { Left = { { "Jab", "L" }, { "Hook", "L" }, { "Uppercut", "L" } }, Right = { { "Straight", "R" }, { "Overhand", "R" }, { "Rocket", "R" } }, Pin = { { "Grab", "L" } }, Pull = { { "GrabThrow", "R" } }, Burst = { { "ChestBarrage", "R" } }, Finish = { { "BladeFinisher", "R" } }, Gun = { { "Plasma", "R" } } },
    Striker = { Left = { { "SlashFlat", "L" }, { "Slash", "L" }, { "SlashCross", "L" } }, Right = { { "Slash", "R" }, { "SlashReverse", "R" }, { "SlashHeavy", "R" } }, Pin = { { "Grab", "L" } }, Pull = { { "GrabThrow", "R" } }, Burst = { { "ChestBarrage", "R" } }, Finish = { { "BladeFinisher", "R" } }, Gun = { { "Missiles", "R" } } },
    Atlas = { Left = { { "Hydraulic", "L" }, { "BodyCheck", "L" }, { "HammerFist", "L" } }, Right = { { "Hydraulic", "R" }, { "Hook", "R" }, { "Smash", "R" } }, Pin = { { "Grab", "L" } }, Pull = { { "GrabThrow", "R" } }, Burst = { { "GroundPunch", "R" } }, Finish = { { "Finisher", "R" } }, Gun = { { "Straight", "R" } } },
    Hunter = { Left = { { "Jab", "L" }, { "Elbow", "L" }, { "Hook", "L" } }, Right = { { "Straight", "R" }, { "Backhand", "R" }, { "Uppercut", "R" } }, Pin = { { "Grab", "L" } }, Pull = { { "GrabThrow", "R" } }, Burst = { { "ShoulderShot", "L" } }, Finish = { { "Finisher", "R" } }, Gun = { { "ShoulderShot", "R" } } },
} :: { [string]: { [string]: { { string } } } }
A.blows = {
    Leatherback = { Rush = "Charge", Gore = "Swipe", Slam = "Slam", Shock = "Pulse", Crush = "Slam", Tail = "SweepBack", Lash = "Swipe", Acid = "Roar", Dive = "Slam" },
    Otachi = { Rush = "Bite", Gore = "Bite", Slam = "WingBeat", Shock = "WingBeat", Crush = "TailGrab", Tail = "TailStrike", Lash = "TailStrike", Acid = "Acid", Dive = "TailGrab" },
} :: { [string]: { [string]: string } }
A.beam = { Gipsy = { Gun = true } } :: { [string]: { [string]: boolean } } -- its own barrel draws the beam

-- lost: "ArmL" or "ArmR" when that arm is gone. The shoulder then does the punch, the other arm everything else.
A.oneArm = { BladeFinisher = "Finisher", Missiles = "Missiles", ChestBarrage = "ChestBarrage" } :: { [string]: string }
function A.act(name: string, action: string, chain: number?, lost: string?): (string?, string?)
    local rows = A.acts[name] and A.acts[name][action]
    if not rows then
        return nil, nil
    end
    local r = rows[math.clamp(chain or 1, 1, #rows)]
    if lost and lost == "Arm" .. r[2] then
        if action == "Left" or action == "Right" then
            return if (chain or 1) >= 3 then "BodyCheck" else "Shoulder", r[2]
        end
        return A.oneArm[r[1]] or r[1], if r[2] == "L" then "R" else "L"
    end
    return r[1], r[2]
end
-- How a foe ends: the kind the server found possible (Impact.finisher), else the machine's own.
A.ends = { Plasma = "PlasmaFinisher", Rocket = "RapidFinisher", Ground = "GroundFinisher", Wall = "WallFinisher", Ocean = "OceanFinisher", Aerial = "AerialFinisher", OneArm = "OneArmFinisher", DualPilot = "DualFinisher" } :: { [string]: string }
function A.finish(name: string, kind: string?, lost: string?): (string?, string?)
    local move, side = A.act(name, "Finish", 1, lost)
    if not move then return nil, nil end
    local own = kind and A.ends[kind]
    if not own then return move, side end
    if lost and lost ~= "" then side = if lost == "ArmL" then "R" else "L" end
    return own, side
end
function A.blow(name: string, attack: string): string?
    return A.blows[name] and A.blows[name][attack]
end
-- wind: seconds until the blow lands. contact: when it lands in the move played as drawn.
-- Returns how long to wait before the move begins and the seconds it then has: a move is hurried as far as it must, but slowed only a little.
-- A pilot's own blow starts with the key, so it is drawn out to the moment the server lands it, never early: a jab used to touch 0.15 s before the harm.
function A.lands(left: number, contact: number?): number
    return math.max(0.06, if contact then math.min(left, contact * 1.6) else left)
end
function A.when(wind: number, contact: number): (number, number)
    if wind <= contact * 1.25 then
        return 0, math.max(0.06, wind)
    end
    return wind - contact, contact
end
-- The part of the body that lost most, as the engine names its zones (HeavyLocomotion:struck).
local ZONE = {
    Head = "Head", Visor = "Head", LeftShoulder = "ArmL", LeftArm = "ArmL", LeftForearm = "ArmL", LeftHand = "ArmL", WeaponLeft = "ArmL", RightShoulder = "ArmR", RightArm = "ArmR", RightForearm = "ArmR", RightHand = "ArmR", WeaponRight = "ArmR",
    LeftLeg = "LegL", LeftKnee = "LegL", LeftFoot = "LegL", RightLeg = "LegR", RightKnee = "LegR", RightFoot = "LegR", Pelvis = "Hips", HydraulicSystem = "Hips",
} :: { [string]: string }
function A.zone(fall: { [string]: number }?): (string, string?)
    local worst, part = 0.004, nil :: string?
    for p, v in fall or {} do
        if v > worst or (v == worst and part and p < part) then worst, part = v, p end
    end
    return part and ZONE[part] or "Torso", part
end
return A
