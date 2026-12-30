--!strict
-- One blow in, one reaction out. Everything is taken from the line the server wrote (shared/Impact): where, which way, how hard, and whether the feet still hold.
-- Pure, no engine types. The motions are in ReactMoves; most are written for a push to the machine's right, side "L" is the mirror image.
local A = {}

-- the part that was met -> zone of the engine's springs
local ZONE = {
    Head = "Head", Eyes = "Head", Jaw = "Head", Neck = "Neck", Chest = "Torso", Reactor = "Torso", Back = "Torso", Pelvis = "Hips", Tail = "Tail", Wing = "Torso",
    Shoulder = "Arm", Arm = "Arm", Forearm = "Arm", Hand = "Arm", Claw = "Arm", Leg = "Leg", Knee = "Leg", Foot = "Leg",
} :: { [string]: string }
function A.split(part: string): (string, string)
    if string.sub(part, 1, 4) == "Left" then return string.sub(part, 5), "L" end
    if string.sub(part, 1, 5) == "Right" then return string.sub(part, 6), "R" end
    return part, ""
end
function A.zone(part: string): string
    local name, side = A.split(part)
    local z = ZONE[name] or "Torso"
    return if z == "Arm" or z == "Leg" then z .. (if side == "" then "R" else side) else z
end
-- Eight ways a body can be pushed, seen from itself.
function A.way(b: any): string
    local x, z = b.px, b.pz
    local d = math.sqrt(x * x + z * z)
    if d < 0.05 then return "Back" end
    x, z = x / d, z / d
    local fore = if z > 0.38 then "Fore" elseif z < -0.38 then "Back" else ""
    local side = if x > 0.38 then "Right" elseif x < -0.38 then "Left" else ""
    return fore .. side
end

-- How a body lies after each fall: what the way up has to begin from.
A.lies = {
    FallBackward = "Back", BackwardLaunch = "Back", BackFirstFall = "Back", UncontrolledFall = "Back", GroundSlide = "Back", ThrownIntoWater = "Back", GroundRoll = "Back", ThrownIntoBuilding = "Sit",
    FallForward = "Front", ChestFirstFall = "Front", FaceDownFall = "Front", DraggedAcrossRoad = "Front", FallRight = "Side", FallLeft = "Side", SideLaunch = "Side", TailSweepFall = "Side", ShoulderFirstFall = "Side", KneeCollapse = "Sit",
} :: { [string]: string }

-- b: the contact (Impact.read). body: { leg = 0..100, wet = boolean, wall = boolean, busy = its own blow is on the way, last = name, before = name }
-- Returns the motion, its side, and how much of the push the springs of the body take in addition (0..1.4). No motion: only the springs.
function A.pick(b: any, body: any): (string?, string, number)
    local part, side = A.split(b.part)
    local x, z = b.px, b.pz
    local right = if math.abs(x) > 0.12 then x > 0 elseif side ~= "" then side == "L" else b.id % 2 == 0 -- which way it goes over
    local to = if right then "R" else "L"
    local across, behind = math.abs(x) > math.abs(z) * 1.05, z > 0.4
    local high = part == "Head" or part == "Eyes" or part == "Jaw" or part == "Neck"
    local arm = part == "Shoulder" or part == "Arm" or part == "Forearm" or part == "Hand" or part == "Claw"
    local low = part == "Leg" or part == "Knee" or part == "Foot" or part == "Pelvis"
    local power = math.clamp(b.force / 46, 0.35, 1.6)
    local list: { string } = {}
    local function add(name: string) table.insert(list, name) end
    if b.result == "parry" then -- the forearm that met it throws it aside
        if body.busy then return nil, to, 0.15 end
        return "Parry", if side ~= "" then side else to, 0.15
    end
    if b.result == "block" or b.result == "cover" then
        if body.busy then return nil, to, power * 0.4 end
        if b.class == "HEAVY" or b.class == "FALL" then add("GuardBreak") elseif b.force >= 50 then add("DoubleStepBack") add("GuardImpact") else add("GuardImpact") end
        return list[1], to, power * 0.45
    end
    if b.class == "FALL" then
        if body.wall and not behind then add("ThrownIntoBuilding") end
        if body.wet and not behind and not across then add("ThrownIntoWater") end
        if behind then
            if arm then add("ShoulderFirstFall") elseif high then add("FaceDownFall") end
            if b.force >= 50 or low then add("ChestFirstFall") end
            add("FallForward") add("ChestFirstFall")
        elseif across then
            if b.weapon == "Tail" and (low or b.y < 11) then add("TailSweepFall") end
            if b.force >= 55 then add("SideLaunch") end
            add("FallRight") add("SideLaunch")
        elseif b.py < -0.4 then -- driven down
            if (body.leg or 100) < 45 or low then add("KneeCollapse") end
            if high then add("FaceDownFall") end
            add("KneeCollapse") add("FaceDownFall")
        else
            if low then add("BackFirstFall") end
            if b.force >= 52 or b.py > 0.3 then add("BackwardLaunch") end
            add("FallBackward") add("BackwardLaunch")
        end
    elseif body.busy then
        return nil, to, power -- the fist is on its way and still counts: the body gives, the blow goes on
    elseif b.stand == "KNEEL" then
        if low then add("OneKneeDrop") end
        if b.py < -0.4 then add("BothKneesDrop") add("OneKneeDrop")
        elseif behind then add("HandBrace") add("OneKneeDrop")
        elseif across then
            if not low then add("SpinFromImpact") end
            add("OneKneeDrop") add("HandBrace")
        else
            if body.wall then add("WallImpact") end
            if part == "Chest" or part == "Reactor" or part == "Pelvis" then add("HeavyBodyFold") end
            add("HeavyStagger") add("OneKneeDrop") add("BothKneesDrop")
        end
    elseif b.class == "MEDIUM" or b.class == "HEAVY" then
        if body.wall and not behind and not across then add("WallImpact") end
        if high then
            if math.abs(x) > 0.3 then add("HeadSnap") end
            add("StepBack") add("HeadSnap")
        elseif part == "Shoulder" then add("ShoulderRecoil") add("BodyTwist")
        elseif arm then add("ArmRecoil") add("ShoulderRecoil")
        elseif part == "Knee" or part == "Leg" or part == "Foot" then add("KneeBuckle") add("StaggerRight")
        elseif behind then add("BalanceRecovery") add("HandBrace")
        elseif across then add("StaggerRight") add("BodyTwist")
        elseif b.class == "HEAVY" and b.py > -0.4 then add("HeavyStagger") add("StepBack")
        else add(if math.abs(x) > 0.25 then "BodyTwist" else "StepBack") add("StaggerRight") end
    else
        if behind then add("BackFlinch")
        elseif high then add(if math.abs(x) > 0.35 or across then "LeftHeadFlinch" else "FrontHeadFlinch")
        elseif part == "Shoulder" or arm then add("ShoulderFlinch")
        elseif low then add("LegFlinch")
        else add("ChestFlinch") end
    end
    -- limbs are written for the left one: a blow on the right arm or knee is the mirror image, whichever way it went
    local name = list[1]
    for _, n in ipairs(list) do -- not the same picture twice in a row where there is another fitting one
        if n ~= body.last then name = n break end
    end
    if side ~= "" and (name == "ShoulderRecoil" or name == "ArmRecoil" or name == "KneeBuckle" or name == "ShoulderFlinch" or name == "LegFlinch") then to = if side == "L" then "R" else "L" end
    if side ~= "" and (name == "OneKneeDrop" or name == "KneeCollapse") then to = side end -- that knee is the one that goes
    return name, to, if name and (b.class == "FALL" or b.stand == "KNEEL") then 0.25 else 0.55
end

-- The way up. fell: name of the fall, side: the side it was played with. body: { quick, helped, armL, armR (gone or dead), leg = 0..100, hp = share }
-- Returns the motion, its side and where in it the body already is.
function A.rise(fell: string?, side: string, body: any): (string, string, number)
    local lies = A.lies[fell or ""] or "Back"
    if body.helped then return "AssistedGetUp", if body.armL then "L" else "R", 0 end
    if lies == "Side" then return "GetUpFromRight", side, 0 end
    if lies == "Sit" then return if fell == "ThrownIntoBuilding" then "GetUpFromBack" else "GetUpFromRight", side, if fell == "ThrownIntoBuilding" then 0.8 else 0.75 end
    if lies == "Front" then
        if (body.leg or 100) < 30 then return "DamagedLegGetUp", side, 0 end
        if not body.quick and (body.hp or 1) < 0.25 then return "ExhaustedRecovery", side, 0 end
        return "GetUpFromFront", side, 0
    end
    if body.quick then return "EmergencyGetUp", side, 0 end
    if body.armR or body.armL then return "OneArmGetUp", if body.armR then "R" else "L", 0 end
    return "GetUpFromBack", side, 0
end
-- What a pilot can do from the ground: a kick or a swing, the cannon, both arms between itself and the blow.
local GROUND = { Left = "GroundKick", Right = "GroundKick", Gun = "GroundShot", Guard = "GroundGuard" } :: { [string]: string }
local PRONE = { Left = "ProneSwing", Right = "ProneSwing", Gun = "ProneShot", Guard = "ProneGuard" } :: { [string]: string }
function A.ground(fell: string?, act: string): string?
    return (if A.lies[fell or ""] == "Front" then PRONE else GROUND)[act]
end
return A
