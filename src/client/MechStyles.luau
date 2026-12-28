--!strict
-- How each body moves. Lengths marked (leg) are parts of the leg's length, so they fit a model of any size. See HeavyLocomotion.
local Styles: { [string]: any } = {}

local function biped(changes: any): any
    local s: any = {
        limbs = {
            { "Thigh_L", "Shin_L", "Foot_L", "Toe_L", phase = 0 },
            { "Thigh_R", "Shin_R", "Foot_R", "Toe_R", phase = 0.5 },
        },
        slow = 4, fast = 15, go = 1.3, -- studs a second
        stepSlow = 1.2, stepFast = 0.74, -- seconds from one landing to the next
        dutySlow = 0.64, dutyFast = 0.57, -- part of a two-step cycle a foot stands
        reach = 0.86, wide = 1.08, -- longest step (leg), width of the stance
        shift = 0.3, adjust = 0.66, -- seconds the weight needs to leave a foot, seconds of a small correcting step
        lift = 0.15, heel = 0.3, toe = 0.62, -- height of a step (leg), heel strike and push-off angles
        stomp = 5.2, thudHertz = 1.7, crouch = 0.03, bob = 0.022, fore = 0.1, -- how the knees take a landing
        shiftHip = 0.44, hipYaw = 0.34, roll = 0.05, torsoRoll = 0.55, -- weight over the standing leg
        counter = 0.42, arms = 0.95, upper = 1.15, -- chest and arms against the legs, and how late (hertz)
        lean = 0.1, give = 1, lunge = 0.2,
        hang = { 0.02, 0.07, 0, 0.2, 0.3 }, -- shoulder forward, out, twist, elbow, fingers
        guardPose = { 0.92, -0.05, -0.5, 1.95 },
        follow = { Chest = "Torso", Plate = "Shoulder", Cannon = "Torso", Barrel = "Torso" },
    }
    for k, v in pairs(changes) do
        s[k] = v
    end
    return s
end

-- balanced, weight in the chest, a firm step
Styles.Gipsy = biped({})
-- quicker rhythm, leans into it, long steps, turns fast
Styles.Striker = biped({
    fast = 18, stepSlow = 1.02, stepFast = 0.6, dutySlow = 0.62, dutyFast = 0.55, shift = 0.2, adjust = 0.52, reach = 0.94, lift = 0.17, toe = 0.72,
    stomp = 4.4, thudHertz = 2.1, crouch = 0.055, lean = 0.17, counter = 0.5, arms = 1.1, upper = 1.4, give = 0.8, lunge = 0.24, hang = { 0.1, 0.12, 0, 0.42, 0.45 },
})
-- easy to read: every phase a little longer and larger
Styles.Atlas = biped({
    fast = 13, stepSlow = 1.34, stepFast = 0.86, dutySlow = 0.66, dutyFast = 0.6, shift = 0.4, adjust = 0.78, lift = 0.19, heel = 0.36,
    stomp = 6.2, thudHertz = 1.45, shiftHip = 0.52, roll = 0.065, counter = 0.5, arms = 1.15, upper = 0.95, give = 1.25, hang = { 0, 0.1, 0, 0.16, 0.2 },
})
-- a gun platform: wide, level, little swing, so the cannons stay on target
Styles.Hunter = biped({
    fast = 14, stepSlow = 1.14, stepFast = 0.76, wide = 1.3, lift = 0.13, heel = 0.24, toe = 0.5, stomp = 4.6, crouch = 0.07, bob = 0.012,
    shiftHip = 0.4, hipYaw = 0.24, roll = 0.03, counter = 0.24, arms = 0.62, upper = 1.3, lean = 0.06, lunge = 0.26, hang = { 0.05, 0.14, 0, 0.34, 0.35 },
})
return Styles
