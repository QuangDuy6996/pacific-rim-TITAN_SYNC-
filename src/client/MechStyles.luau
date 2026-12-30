--!strict
-- How each body moves. Lengths marked (leg) are parts of the leg's length, so they fit a model of any size. See HeavyLocomotion.
local Creature = require(script.Parent.CreatureLocomotion) :: any
local Styles: { [string]: any } = {}

local function biped(changes: any): any
    local s: any = {
        limbs = {
            { "Thigh_L", "Shin_L", "Foot_L", "Toe_L", phase = 0 },
            { "Thigh_R", "Shin_R", "Foot_R", "Toe_R", phase = 0.5 },
        },
        slow = 4, fast = 15, go = 1.3, -- studs a second
        stepSlow = 1.3, stepFast = 0.94, -- seconds from one landing to the next
        dutySlow = 0.64, dutyFast = 0.57, runReach = 1.24, dutyRun = 0.43, -- part of a two-step cycle a foot stands
        reach = 0.9, wide = 1.08, -- longest step (leg), width of the stance
        shift = 0.3, adjust = 0.66, -- seconds the weight needs to leave a foot, seconds of a small correcting step
        lift = 0.15, heel = 0.3, toe = 0.62, -- height of a step (leg), heel strike and push-off angles
        stomp = 5.2, thudHertz = 1.7, crouch = 0.03, bob = 0.022, fore = 0.1, -- how the knees take a landing
        shiftHip = 0.44, hipYaw = 0.34, roll = 0.05, torsoRoll = 0.55, -- weight over the standing leg
        counter = 0.42, arms = 0.95, upper = 1.15, -- chest and arms against the legs, and how late (hertz)
        lean = 0.1, give = 1, lunge = 0.2, mass = 1, -- mass: how long a blow runs on, see CARRY in HeavyLocomotion
        hang = { 0.02, 0.07, 0, 0.2, 0.3 }, -- shoulder forward, out, twist, elbow, fingers
        guardPose = { 0.92, -0.05, -0.5, 1.95 },
        follow = { Chest = "Torso", Plate = "Shoulder", Cannon = "Torso", Barrel = "Torso", PanelA = "Forearm", PanelB = "Forearm", PanelC = "Forearm", Caster = "Forearm", EngineA = "Forearm", EngineB = "Forearm", Rack = "Torso",
            Palm1 = "Hand", Palm2 = "Hand", Palm3 = "Hand", Palm4 = "Hand", Palm5 = "Hand", Palm6 = "Hand", Palm7 = "Hand", Palm8 = "Hand" },
        fixed = { ChestArmor = "Torso", ChestCollar = "Torso", ChestBack = "Torso" },
        pistons = { { "PistonA", "Torso", "PistonB", "Chest" }, { "PistonC", "Torso", "PistonD", "Chest" } },
    }
    for k, v in pairs(changes) do
        s[k] = v
    end
    return s
end

-- balanced, weight in the chest, a firm step
Styles.Gipsy = biped({ runReach = 1.30 })
-- quicker rhythm, leans into it, long steps, turns fast
Styles.Striker = biped({
    mass = 0.85,
    fast = 18, stepSlow = 1.15, stepFast = 0.86, runReach = 1.4, dutyRun = 0.39, dutySlow = 0.62, dutyFast = 0.55, shift = 0.2, adjust = 0.52, reach = 1, lift = 0.17, toe = 0.72,
    stomp = 4.4, thudHertz = 2.1, crouch = 0.055, lean = 0.17, counter = 0.5, arms = 1.1, upper = 1.4, give = 0.8, lunge = 0.24, hang = { 0.1, 0.12, 0, 0.42, 0.45 },
})
-- easy to read: every phase a little longer and larger
Styles.Atlas = biped({
    mass = 1.25,
    fast = 13, stepSlow = 1.5, stepFast = 1.08, dutySlow = 0.66, dutyFast = 0.6, shift = 0.4, adjust = 0.78, lift = 0.19, heel = 0.36,
    stomp = 6.2, thudHertz = 1.45, shiftHip = 0.52, roll = 0.065, counter = 0.5, arms = 1.15, upper = 0.95, give = 1.25, hang = { 0, 0.1, 0, 0.16, 0.2 },
})
-- a gun platform: wide, level, little swing, so the cannons stay on target
Styles.Hunter = biped({
    mass = 1.05,
    fast = 14, stepSlow = 1.25, stepFast = 0.98, wide = 1.3, lift = 0.13, heel = 0.24, toe = 0.5, stomp = 4.6, crouch = 0.07, bob = 0.012,
    shiftHip = 0.4, hipYaw = 0.24, roll = 0.03, counter = 0.24, arms = 0.62, upper = 1.3, lean = 0.06, lunge = 0.26, hang = { 0.05, 0.14, 0, 0.34, 0.35 },
})
local function beast(changes: any): any
    local s = biped({
        solve = Creature.solve, tick = Creature.tick,
        slow = 5, fast = 20, go = 1.3, dutySlow = 0.68, dutyFast = 0.55, shift = 0.12, adjust = 0.5, reach = 0.6,
        shoulderRoll = 0.3, pelvisShare = 0.45, lever = 1.4, pitchWave = 0.03, pitchPhase = 0.1, rise = 1.1,
        hipYaw = 0.25, counter = 0.12, lift = 0.16, heel = 0.12, toe = 0.4,
    })
    for k, v in pairs(changes) do
        s[k] = v
    end
    return s
end
-- walks on its knuckles: a hand lands just before the hind foot across from it; the shoulders roll over the arm that carries
Styles.Leatherback = beast({
    limbs = {
        { "Thigh_L", "Shin_L", "Foot_L", "Toe_L", phase = 0, ahead = -11 },
        { "Thigh_R", "Shin_R", "Foot_R", "Toe_R", phase = 0.5, ahead = -11 },
        { "UpperArm_L", "Forearm_L", "Hand_L", phase = 0.62, front = true, pole = 1, heel = 7, ball = 0.5, ahead = 5, bend = { 0.93, 0.36 } },
        { "UpperArm_R", "Forearm_R", "Hand_R", phase = 0.12, front = true, pole = 1, heel = 7, ball = 0.5, ahead = 5, bend = { 0.93, 0.36 } },
    },
    stepSlow = 0.92, stepFast = 0.5, crouch = 0.05, bob = 0.03, stomp = 7, thudHertz = 1.5, liftFront = 1.3, wide = 1.15,
})
-- low and quick, on its hind legs and the folded wing arms
Styles.Otachi = beast({
    limbs = {
        { "Thigh_L", "Shin_L", "Foot_L", "Toe_L", phase = 0 },
        { "Thigh_R", "Shin_R", "Foot_R", "Toe_R", phase = 0.5 },
        { "UpperArm_L", "Forearm_L", "Hand_L", phase = 0.62, front = true, pole = 1, heel = 2, ball = -2, tall = 12.7, at = { 27, -46 }, bend = { 0.55, 0.6, 0.6 }, set = { 0, -0.6, -0.45 } },
        { "UpperArm_R", "Forearm_R", "Hand_R", phase = 0.12, front = true, pole = 1, heel = 2, ball = -2, tall = 12.7, at = { 27, -46 }, bend = { 0.55, 0.6, 0.6 }, set = { 0, -0.6, -0.45 } },
    },
    wings = { { 0, -1.25, 0.25 }, { 0, -1.35, 0.35 }, { 0, -1.3, 0.35 } }, fast = 24,
    stepSlow = 0.8, stepFast = 0.42, crouch = 0.04, bob = 0.02, stomp = 4.5, thudHertz = 2, shoulderRoll = 0.2, liftFront = 1.5, lift = 0.2, lever = 1.2,
})
return Styles
