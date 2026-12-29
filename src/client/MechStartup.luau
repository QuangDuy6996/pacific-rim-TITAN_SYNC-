--!strict
-- How each machine wakes. Four bodies, four habits: the order of what comes alive, the time it takes and what is tested are their own.
-- Keys as in MechMaintenance; only parts that the model really has are moved. Full, Short, Emergency, AfterRepair, and two ways of standing.
local Maint = require(script.Parent.MechMaintenance) :: any
local V = Vector3.new
local S = { profiles = {} :: { [string]: any } }
local add, OFF, ON = Maint.add, Maint.OFF, Maint.ON
local function at(t: number, v: { number }): { number }
    local r = { t }
    for i, x in v do r[i + 1] = x end
    return r
end
local NONE, CLENCH = { 0, 0, 0, 0, 0 }, { 1.05, 1.05, 1.05, 1.05, 0.95 }
local function cam(name: string, joint: string, from: Vector3, aim: Vector3, fov: number, drift: Vector3, follow: number?)
    Maint.cameras[name] = { joint, from, aim, fov, drift, follow }
end
cam("CoreRings", "Turbine", V(1.6, -0.9, -6.2), V(0, 0.1, 0), 34, V(-0.7, 0.4, 0.9))
cam("EnergyLow", "Pelvis", V(5.5, -10.5, -15), V(0, 3.5, 0), 62, V(-2.4, 0.5, -1))
cam("EyesFront", "Head", V(1.4, -0.7, -6.2), V(0, 0.35, 0), 34, V(-1.8, 0.3, 0.4))
cam("FistRight", "Hand_R", V(-3.2, 1.6, -7.5), V(-0.5, 0.2, 0), 36, V(1.4, 0.5, 1.4), 1)
cam("ShoulderRoll", "Torso", V(-9, 1.6, -13), V(0, 1.6, 0), 42, V(2.4, -0.3, -5))
cam("PullBack", "Spine", V(-7, -11.5, -26), V(0, 1.5, 0), 56, V(-3, 0.6, -14))
cam("SideStep", "Pelvis", V(9.5, -7, -19), V(0, 0.5, -2), 50, V(-3, 0.4, -2))
cam("FistsClash", "Torso", V(2.5, -3.4, -15), V(0, -1.6, -3), 44, V(-1.2, 0.8, 1.5))
cam("SensorSweep", "Head", V(4.2, 1.2, -7.5), V(0, 0.2, 0), 36, V(-7.4, -0.4, 0.6))
cam("CannonLock", "Shoulder_R", V(6.5, 3.4, -9), V(-1, 0.8, 0), 40, V(-3.2, 0.4, 0.4))
cam("KneeLoad", "Shin_L", V(-6.5, -2.4, -9.5), V(1, 1.4, 0), 46, V(1.4, 0.4, 1))

-- ---- Gipsy: the reactor leads. Red, orange, white, then a breath of blue as it locks; the power runs down to the feet before the head comes up ----
add("Gipsy_Full", 9.8, OFF, ON, {
    settle = 0.7,
    reactor = { { 0, 0.02 }, { 0.25, 0.1 }, { 0.35, 0.03 }, { 0.5, 0.14 }, { 1.1, 0.4 }, { 1.25, 0.28 }, { 1.9, 0.72 }, { 2.4, 1.0 }, { 2.9, 1.3 }, { 3.6, 1.05 }, { 6.9, 1 }, { 7.2, 1.25 }, { 7.6, 1 } },
    blue = { { 0, 0 }, { 2.6, 0 }, { 3.0, 0.9 }, { 4.6, 0.55 }, { 6.2, 0 } },
    spin = { { 0, 0 }, { 0.4, 0.6 }, { 1.2, 5 }, { 2.6, 14 }, { 3.4, 9 }, { 9.8, 2.6 } },
    vent = { { 0, 0 }, { 1.7, 0 }, { 1.85, 1 }, { 2.6, 0 }, { 8.6, 0 }, { 8.7, 1 }, { 9.6, 0 } },
    lamps = { { 0, 0 }, { 2.5, 0 }, { 2.58, 1 }, { 2.66, 0.1 }, { 2.8, 1 } },
    visor = { { 0, 0 }, { 4.05, 0 }, { 4.12, 0.6 }, { 4.2, 0.1 }, { 4.4, 0.8 }, { 4.48, 0.5 }, { 4.8, 1 } },
    -- the weight goes into the feet: the knees give, one foot, the other, then the legs straighten slowly
    hip = { at(2.2, OFF.hip), { 2.75, 0, 0, 0.062, 0 }, { 3.15, 0, 0, 0.05, 0.05 }, { 3.6, 0, 0, 0.045, -0.045 }, { 4.2, 0, 0, 0.012, 0 }, { 7.9, 0, 0, 0.005, 0 }, { 8.6, 0, 0.02, 0.05, 0 }, { 9.2, 0, 0.02, 0.035, 0 } },
    chest = { at(2.9, OFF.chest), { 3.9, 0, -0.02, 0 }, { 7.6, 0, 0.0, 0 }, { 8.0, 0.09, 0.06, 0.02 }, { 8.5, -0.09, 0.05, -0.02 }, { 9.1, 0, -0.03, 0 } },
    -- the head passes its place and comes back: it is heavy
    head = { at(3.9, OFF.head), { 4.75, 0, 0.09 }, { 5.0, 0, -0.03 }, { 5.2, 0, 0 }, { 5.55, 0.24, 0 }, { 5.85, 0.24, 0 }, { 6.25, -0.32, -0.08 }, { 7.7, -0.34, -0.1 }, { 8.4, 0, 0 } },
    near = { at(5.4, OFF.near), { 6.2, 0.62, 0.02, -0.12, 1.2, 0.1 }, { 7.75, 0.64, 0.02, -0.12, 1.24, 0.1 }, { 8.5, 0.12, 0.22, 0, 0.7, 0.9 }, { 9.2, 0.1, 0.16, 0, 0.55, 0.9 } },
    far = { at(7.6, OFF.far), { 8.5, 0.12, 0.22, 0, 0.7, 0.9 }, { 9.2, 0.1, 0.16, 0, 0.55, 0.9 } },
    -- little finger first, then the others, the thumb over them
    tapN = { at(0, NONE), at(6.15, NONE), { 6.32, 0, 0, 0, 1.05, 0 }, { 6.48, 0, 0, 1.05, 1.05, 0 }, { 6.64, 0, 1.05, 1.05, 1.05, 0 }, { 6.8, 1.05, 1.05, 1.05, 1.05, 0 }, at(6.95, CLENCH), at(7.6, CLENCH), at(8.1, NONE) },
    wristN = { { 0, 0, 0 }, { 6.9, 0, 0 }, { 7.15, 0, 0.5 }, { 7.6, 0, -0.35 }, { 8, 0, 0 } },
    shrug = { at(7.5, OFF.shrug), { 7.95, 1.1 }, { 8.3, 0.7 }, { 8.7, -0.2 } },
    panels = { PanelA_R = { { 0, 0, 0, 0, 0 }, { 7.0, 0, 0, 0, 0 }, { 7.25, 0, 0, 0, 0.5 }, { 7.6, 0, 0, 0, 0.5 }, { 7.85, 0, 0, 0, 0 } }, PanelB_R = { { 0, 0, 0, 0, 0 }, { 7.08, 0, 0, 0, 0 }, { 7.3, 0, 0, 0, 0.3 }, { 7.6, 0, 0, 0, 0.3 }, { 7.9, 0, 0, 0, 0 } } },
    tracks = { charge = { { 0, 0 }, { 7.15, 0 }, { 7.45, 0.55 }, { 7.65, 0 } } },
    shakes = { { 2.75, 0.5 }, { 3.15, 0.3 }, { 3.6, 0.25 }, { 6.95, 0.12 }, { 7.85, 0.2 }, { 8.6, 0.35 } },
    states = { { 0, "ReactorStartup" }, { 2.2, "PowerConnected" }, { 3.9, "SystemCheck" }, { 7.6, "PilotSync" }, { 9.1, "CombatReady" } },
    cams = { { 0, "CoreRings" }, { 2.2, "EnergyLow" }, { 3.95, "EyesFront" }, { 5.95, "FistRight" }, { 7.75, "ShoulderRoll" }, { 8.75, "PullBack" } },
    events = { { 0, "ReactorStarting", { seconds = 2.4 } }, { 1.75, "Steam" }, { 2.75, "WeightToFeet" }, { 2.9, "ReactorStable" }, { 4.75, "VisorOnline" }, { 6.95, "FistClosed" }, { 7.45, "PlasmaCheck" }, { 8.6, "ReleasePlatform" }, { 8.7, "Steam" }, { 9.1, "RobotOnline" } },
})
S.profiles.Gipsy = { full = "Gipsy_Full", long = 9.8, says = "Lò phản ứng thức trước, năng lượng xuống chân rồi mới ngẩng đầu" }

-- ---- Striker: the sensors are awake before the reactor has settled. Everything is short and sharp, blades out and in, one strong step ----------------
add("Striker_Full", 6.8, OFF, ON, {
    settle = 0.5,
    reactor = { { 0, 0.05 }, { 0.3, 0.5 }, { 0.8, 1.15 }, { 1.6, 1 } }, spin = { { 0, 0 }, { 0.6, 12 }, { 2, 5 }, { 6.8, 2.6 } },
    lamps = { { 0, 0 }, { 0.12, 1 }, { 0.2, 0.1 }, { 0.3, 1 } }, visor = { { 0, 0 }, { 0.2, 0 }, { 0.26, 1 }, { 0.32, 0.2 }, { 0.42, 1 } }, vent = { { 0, 0 }, { 2.5, 0 }, { 2.6, 1 }, { 3.1, 0 } },
    head = { at(0.25, OFF.head), { 0.7, 0, 0.05 }, { 0.85, 0, 0 }, { 1.1, 0.42, 0 }, { 1.35, 0.42, 0 }, { 1.7, -0.42, 0 }, { 1.95, -0.42, 0.04 }, { 2.25, 0, 0 } },
    chest = { at(0.6, OFF.chest), { 1.3, 0, 0, 0 }, { 2.3, 0, 0.12, 0 }, { 3.1, 0, 0.1, 0 }, { 3.5, 0.12, -0.02, 0 }, { 5.0, -0.1, -0.04, 0 }, { 5.6, 0, -0.1, 0 } },
    shrug = { at(0.8, OFF.shrug), { 1.3, 0.5 }, { 2.3, 1 }, { 3.2, 0 } },
    near = { at(2.8, OFF.near), { 3.4, 0.85, 0.32, 0.2, 1.1, 1.2 }, { 4.2, 0.9, 0.4, 0.2, 0.9, 1.2 }, { 4.8, 0.2, 0.3, 0, 0.6, 1.1 }, { 5.7, 0.3, 0.2, 0, 1.0, 1.2 } },
    far = { at(2.95, OFF.far), { 3.6, 0.85, 0.32, 0.2, 1.1, 1.2 }, { 4.4, 0.9, 0.4, 0.2, 0.9, 1.2 }, { 4.95, 0.2, 0.3, 0, 0.6, 1.1 }, { 5.7, 0.5, 0.15, 0, 1.4, 1.2 } },
    hip = { at(1.0, OFF.hip), { 1.6, 0, 0, 0.03, 0 }, { 4.9, 0, 0, 0.03, 0.05 }, { 5.35, 0.12, 0.05, 0.05, -0.02 }, { 5.6, 0.12, 0.09, 0.1, 0 }, { 6.1, 0.05, 0.05, 0.05, 0 } },
    legN = { { 0, 0, 0, 0, 0, 0 }, { 4.95, 0, 0, 0, 0, 0 }, { 5.2, 0.2, 0.3, 0.02, 0, 1 }, { 5.45, 0.3, 0.04, 0.02, 0, 0.4 }, { 5.55, 0.3, 0, 0, 0, 0 } },
    tracks = { chest = { { 0, 0 }, { 2.25, 0 }, { 2.55, 1 }, { 3.0, 1 }, { 3.3, 0 } }, rack = { { 0, 0 }, { 2.5, 0 }, { 2.7, 0.6 }, { 2.95, 0.6 }, { 3.1, 0 } } },
    blade = { 3.3, 4.75 }, both = true,
    shakes = { { 0.7, 0.15 }, { 3.35, 0.2 }, { 4.85, 0.2 }, { 5.55, 0.9 } },
    states = { { 0, "SystemCheck" }, { 0.8, "ReactorStartup" }, { 2.2, "SystemCheck" }, { 5, "PilotSync" }, { 6.1, "CombatReady" } },
    cams = { { 0, "EyesFront" }, { 1.05, "SensorSweep" }, { 2.2, "ShoulderRoll" }, { 3.25, "FistRight" }, { 4.85, "SideStep" }, { 5.9, "PullBack" } },
    events = { { 0.26, "VisorOnline" }, { 0.8, "ReactorStable" }, { 2.6, "Steam" }, { 3.4, "BladeCheck" }, { 4.9, "ReleasePlatform" }, { 5.55, "WeightToFeet" }, { 6.1, "RobotOnline" } },
})
S.profiles.Striker = { full = "Striker_Full", long = 6.8, says = "Cảm biến sáng ngay, thử song kiếm rồi bước mạnh" }

-- ---- Atlas: hydraulics first. The body lifts on its cylinders, the shoulders lock one after the other, the fists meet, one slow step ------------------
add("Atlas_Full", 10.6, OFF, ON, {
    settle = 0.9,
    reactor = { { 0, 0 }, { 1.4, 0.05 }, { 2.4, 0.3 }, { 3.6, 0.7 }, { 4.6, 1.1 }, { 5.4, 1 } }, spin = { { 0, 0 }, { 2, 1 }, { 4.6, 8 }, { 10.6, 2.2 } },
    lamps = { { 0, 0 }, { 2.0, 0 }, { 2.1, 1 }, { 2.3, 0.2 }, { 2.6, 1 } }, visor = { { 0, 0 }, { 4.6, 0 }, { 5.6, 1 } }, vent = { { 0, 0 }, { 0.4, 0 }, { 0.6, 1 }, { 1.8, 0.3 }, { 7.0, 0 }, { 7.1, 1 }, { 7.8, 0 } },
    hip = { at(0.2, { 0, 0, 0.07, 0 }), { 1.0, 0, 0, 0.09, 0 }, { 2.6, 0, 0, 0.0, 0 }, { 2.9, 0, 0, 0.018, 0 }, { 8.0, 0, 0, 0.02, 0.07 }, { 8.6, 0.08, 0.05, 0.04, 0.02 }, { 9.2, 0.08, 0.1, 0.1, 0 }, { 9.7, 0.04, 0.06, 0.05, 0 } },
    chest = { at(1.2, OFF.chest), { 2.6, 0, 0.05, 0 }, { 3.3, 0.1, 0.05, 0.03 }, { 4.1, -0.1, 0.05, -0.03 }, { 5.0, 0, 0, 0 }, { 6.6, 0, 0.06, 0 }, { 7.05, 0, -0.1, 0 }, { 7.7, 0, -0.04, 0 }, { 9.2, 0, -0.1, 0 } },
    shrug = { at(2.4, OFF.shrug), { 3.4, 0.9 }, { 4.3, 0.2 }, { 6.6, 0.6 }, { 7.6, 0 } },
    head = { at(4.4, OFF.head), { 5.8, 0, 0.03 }, { 6.2, 0, 0 } },
    near = { at(4.6, OFF.near), { 6.0, 0.95, 0.5, 0.1, 1.5, 1.35 }, { 6.6, 0.95, 0.55, 0.1, 1.5, 1.35 }, { 7.05, 0.98, 0.06, -0.62, 1.55, 1.35, snap = 1.5 }, { 7.6, 0.96, 0.1, -0.55, 1.55, 1.35 }, { 8.6, 0.15, 0.16, 0, 0.7, 1.2 } },
    far = { at(4.6, OFF.far), { 6.0, 0.95, 0.5, 0.1, 1.5, 1.35 }, { 6.6, 0.95, 0.55, 0.1, 1.5, 1.35 }, { 7.05, 0.98, 0.06, -0.62, 1.55, 1.35, snap = 1.5 }, { 7.6, 0.96, 0.1, -0.55, 1.55, 1.35 }, { 8.6, 0.15, 0.16, 0, 0.7, 1.2 } },
    legN = { { 0, 0, 0, 0, 0, 0 }, { 8.1, 0, 0, 0, 0, 0 }, { 8.6, 0.16, 0.24, 0.02, 0, 1 }, { 9.05, 0.24, 0.03, 0.02, 0, 0.4 }, { 9.15, 0.24, 0, 0, 0, 0 } },
    both = true,
    shakes = { { 1.0, 0.25 }, { 2.6, 0.4 }, { 3.35, 0.35 }, { 4.15, 0.35 }, { 7.05, 0.8 }, { 9.15, 1.2 } },
    states = { { 0, "PowerConnected" }, { 2.4, "ReactorStartup" }, { 5.4, "SystemCheck" }, { 7.8, "PilotSync" }, { 9.8, "CombatReady" } },
    cams = { { 0, "KneeLoad" }, { 2.3, "EnergyLow" }, { 3.2, "ShoulderRoll" }, { 4.6, "EyesFront" }, { 6.0, "FistsClash" }, { 7.9, "SideStep" }, { 9.5, "PullBack" } },
    events = { { 0.6, "Steam" }, { 2.6, "WeightToFeet" }, { 3.35, "ShoulderLock" }, { 4.15, "ShoulderLock" }, { 4.6, "ReactorStable" }, { 5.6, "VisorOnline" }, { 7.05, "FistsMeet" }, { 7.1, "Steam" }, { 8.1, "ReleasePlatform" }, { 9.15, "WeightToFeet" }, { 9.8, "RobotOnline" } },
})
S.profiles.Atlas = { full = "Atlas_Full", long = 10.6, says = "Thủy lực nâng thân, khóa từng vai, chạm hai nắm đấm" }

-- ---- Hunter: a gun platform calibrates. The sensors sweep, the guns are lined up one after the other, then the wide stance --------------------------
add("Hunter_Full", 8.2, OFF, ON, {
    settle = 0.6,
    reactor = { { 0, 0.05 }, { 0.8, 0.35 }, { 1.8, 0.8 }, { 2.6, 1.05 }, { 3.2, 1 } }, spin = { { 0, 0 }, { 1.8, 7 }, { 8.2, 2.4 } }, lamps = { { 0, 0 }, { 0.5, 1 }, { 0.6, 0.2 }, { 0.75, 1 } },
    visor = { { 0, 0 }, { 0.3, 0.3 }, { 0.9, 0.3 }, { 1.0, 1 } }, vent = { { 0, 0 }, { 5.0, 0 }, { 5.1, 1 }, { 5.7, 0 } },
    head = { at(0.5, OFF.head), { 1.1, -0.5, -0.02 }, { 2.6, 0.5, 0.04 }, { 3.1, 0, 0 }, { 3.6, -0.3, -0.05 }, { 4.6, -0.3, -0.05 }, { 5.2, 0, 0 } },
    chest = { at(0.8, OFF.chest), { 1.8, 0, 0, 0 }, { 3.2, 0.16, 0.03, 0.02 }, { 4.0, 0.16, 0.03, 0.02 }, { 4.5, -0.16, 0.03, -0.02 }, { 5.1, -0.16, 0.03, -0.02 }, { 5.8, 0, -0.03, 0 } },
    shrug = { at(1.6, OFF.shrug), { 3.0, 0.8 }, { 5.0, 0.8 }, { 5.8, 0 } },
    near = { at(2.8, OFF.near), { 3.6, 0.5, 0.25, 0, 1.2, 0.2 }, { 5.4, 0.5, 0.25, 0, 1.2, 0.2 }, { 6.6, 0.18, 0.2, 0, 0.6, 0.6 } }, far = { at(3.6, OFF.far), { 4.4, 0.4, 0.25, 0, 1.0, 0.2 }, { 5.6, 0.4, 0.25, 0, 1.0, 0.2 }, { 6.6, 0.18, 0.2, 0, 0.6, 0.6 } },
    tapN = { at(0, NONE), at(3.8, NONE), at(4.05, CLENCH), at(4.3, NONE), at(4.55, CLENCH), at(4.9, NONE) }, wristN = { { 0, 0, 0 }, { 4.9, 0, 0 }, { 5.15, 0.25, 0.4 }, { 5.5, 0, 0 } },
    hip = { at(1.2, OFF.hip), { 2.2, 0, 0, 0.02, 0 }, { 5.6, 0, 0, 0.02, 0.05 }, { 6.0, 0.06, 0.02, 0.05, -0.03 }, { 6.5, 0.02, 0, 0.1, 0 }, { 7.3, 0, 0, 0.08, 0 } },
    legN = { { 0, 0, 0, 0, 0, 0 }, { 5.7, 0, 0, 0, 0, 0 }, { 6.0, 0.02, 0.2, 0.12, 0, 1 }, { 6.35, 0, 0.03, 0.16, 0, 0.4 }, { 6.45, 0, 0, 0.16, 0, 0 } },
    shakes = { { 3.2, 0.2 }, { 4.5, 0.2 }, { 6.45, 0.7 } },
    states = { { 0, "SystemCheck" }, { 1.8, "ReactorStartup" }, { 3, "SystemCheck" }, { 5.6, "PilotSync" }, { 7.4, "CombatReady" } },
    cams = { { 0, "SensorSweep" }, { 2.7, "CannonLock" }, { 3.75, "FistRight" }, { 5.5, "KneeLoad" }, { 6.6, "PullBack" } },
    events = { { 1.0, "VisorOnline" }, { 2.6, "ReactorStable" }, { 3.2, "CannonAligned" }, { 4.5, "CannonAligned" }, { 5.1, "Steam" }, { 5.7, "ReleasePlatform" }, { 6.45, "WeightToFeet" }, { 7.4, "RobotOnline" } },
})
S.profiles.Hunter = { full = "Hunter_Full", long = 8.2, says = "Quét cảm biến, căn từng nòng pháo vai rồi hạ trọng tâm" }

-- ---- the other ways ------------------------------------------------------------------------------------------------------------------------------------
-- short: the same machine, its own first half left out. emergency: under alarm, the reactor kicked over its limit, no tests, one foot down.
for name, from in { Gipsy = 2.3, Striker = 1.4, Atlas = 2.4, Hunter = 2.4 } do
    local p = S.profiles[name]
    local short = Maint.shorter(p.full, name .. "_Short", from, if name == "Atlas" then 5.2 elseif name == "Striker" then 3.4 else 4.4)
    p.short = short.name
    short.cams = { { 0, "EyesFront" }, { short.long * 0.4, "ShoulderRoll" }, { short.long * 0.7, "PullBack" } }
    if short.blade then short.blade = nil end
    for _, v in { "reactor", "lamps", "visor", "spin" } do
        if short[v][1][2] < 0.5 then short[v][1][2] = 0.5 end
    end
    add(name .. "_Emergency", 2.8, OFF, ON, {
        settle = 0.4, reactor = { { 0, 0.1 }, { 0.15, 1.35 }, { 0.3, 0.4 }, { 0.5, 1.4 }, { 1.4, 1.1 } }, spin = { { 0, 6 }, { 0.5, 16 }, { 2.8, 4 } }, lamps = { { 0, 0 }, { 0.2, 1 } }, visor = { { 0, 0 }, { 0.4, 1 } }, vent = { { 0, 1 }, { 1.2, 0 } },
        head = { at(0.2, OFF.head), { 0.75, 0, 0.1 }, { 1.0, 0, 0 } }, chest = { at(0.15, OFF.chest), { 0.8, 0, 0.05, 0 }, { 1.6, 0, -0.1, 0 } }, shrug = { at(0.1, OFF.shrug), { 0.7, 1 }, { 1.5, 0 } },
        near = { at(0.4, OFF.near), { 1.3, 0.5, 0.2, 0, 1.3, 1.3 }, { 2.2, 0.4, 0.2, 0, 1.1, 1.3 } }, far = { at(0.4, OFF.far), { 1.3, 0.5, 0.2, 0, 1.3, 1.3 }, { 2.2, 0.4, 0.2, 0, 1.1, 1.3 } },
        hip = { at(0.3, OFF.hip), { 1.0, 0, 0, 0.09, 0.03 }, { 1.7, 0, 0.03, 0.06, 0 } }, shakes = { { 0.15, 0.6 }, { 1.0, 0.7 } }, both = true,
        states = { { 0, "Alert" }, { 2.2, "CombatReady" } }, cams = { { 0, "CoreRings" }, { 0.7, "EnergyLow" }, { 1.7, "PullBack" } },
        events = { { 0, "Alarm" }, { 0.15, "ReactorStarting", { seconds = 0.4 } }, { 0.2, "Steam" }, { 0.8, "ReleasePlatform" }, { 1.0, "WeightToFeet" }, { 2.2, "RobotOnline" } },
    })
    p.emergency = name .. "_Emergency"
    -- after repair: only the group that was repaired is moved, slowly, then the machine reports
    p.after = {}
    for group, m in {
        Arm = { near = { { 0.9, 0.7, 0.1, -0.1, 1.3, 0.3 }, { 2.6, 0.7, 0.1, -0.1, 1.3, 0.3 } }, tapN = { at(0, NONE), at(0.9, NONE), at(1.35, CLENCH), at(1.8, NONE), at(2.2, CLENCH), at(2.6, NONE) }, wristN = { { 0, 0, 0 }, { 1.8, 0, 0.5 }, { 2.4, 0, -0.4 }, { 2.8, 0, 0 } }, head = { { 0.9, -0.3, -0.12 }, { 2.6, -0.3, -0.12 } }, cam = "FistRight" },
        Leg = { hip = { { 0.8, 0, 0, 0.08, 0.05 }, { 1.7, 0, 0, 0.1, 0.02 }, { 2.4, 0, 0, 0.02, -0.03 } }, shakes = { { 0.8, 0.4 }, { 1.7, 0.4 } }, cam = "KneeLoad" },
        Core = { reactor = { { 0, 0.3 }, { 0.8, 1.2 }, { 1.4, 0.7 }, { 2.2, 1.15 }, { 3, 1 } }, blue = { { 0, 0 }, { 0.8, 0.8 }, { 1.6, 0.5 }, { 2.6, 0 } }, vent = { { 0, 0 }, { 0.8, 1 }, { 1.5, 0 } }, chest = { { 0.8, 0, 0.06, 0 }, { 2, 0, 0.05, 0 } }, cam = "CoreRings" },
        Head = { visor = { { 0, 0.2 }, { 0.4, 1 }, { 0.5, 0.3 }, { 0.7, 1 } }, head = { { 0.8, 0.35, 0 }, { 1.4, 0.35, 0.05 }, { 2.1, -0.35, 0 }, { 2.6, 0, 0 } }, cam = "EyesFront" },
        Shoulder = { shrug = { { 0.8, 1 }, { 1.4, -0.3 }, { 2.0, 0.6 }, { 2.6, 0 } }, near = { { 1.0, 0.5, 0.4, 0, 0.8, 0.3 }, { 2.2, 0.3, 0.5, 0, 0.6, 0.3 } }, far = { { 1.0, 0.5, 0.4, 0, 0.8, 0.3 }, { 2.2, 0.3, 0.5, 0, 0.6, 0.3 } }, cam = "ShoulderRoll" },
    } do
        local c: any = table.clone(m :: any)
        local lens = c.cam
        c.cam = nil
        c.settle, c.states, c.cams, c.events = 0.6, { { 0, "SystemCheck" }, { 3, "CombatReady" } }, { { 0, lens }, { 2.7, "PullBack" } }, { { 0, "TestStart", { group = group } }, { 3, "SystemReady" } }
        local id = `{name}_After{group}`
        add(id, 3.6, ON, ON, c)
        p.after[group] = id
    end
end
-- two ways of standing in the bay, held until something else is asked for
for name, m in {
    Gipsy = { head = { { 1.5, 0.05, -0.34 }, { 4, 0.05, -0.34 } } }, Striker = { chest = { { 2, 0.05, -0.06, 0.02 }, { 4, 0.05, -0.06, 0.02 } } },
    Atlas = { hip = { { 2, 0, 0, 0.055, 0 }, { 4, 0, 0, 0.055, 0 } } }, Hunter = { near = { { 2, 0.25, 0.1, 0, 0.7, 0.3 }, { 4, 0.25, 0.1, 0, 0.7, 0.3 } } },
} do
    local c: any = table.clone(m :: any)
    c.reactor, c.spin, c.lamps, c.visor = { { 0, 0.16 } }, { { 0, 0.5 } }, { { 0, 0.12 } }, { { 0, 0.05 } }
    c.states, c.cams, c.events = { { 0, "Maintenance" } }, { { 0, "FullBodyReveal" } }, {}
    add(name .. "_Bay", 6, OFF, OFF, c)
    Maint.clips[name .. "_Bay"].stay = true
    S.profiles[name].bay = name .. "_Bay"
end
-- hanging in the clamps after a lost or costly fight: the body sinks to the hurt side, the head hangs
for tag, k in { Light = 0.35, Heavy = 1 } do
    local limp = { hip = { 0, 0, 0.02 + 0.05 * k, 0.03 * k }, chest = { 0.08 * k, -0.08 - 0.16 * k, 0.07 * k }, near = { 0.1 + 0.15 * k, 0.04, 0, 0.15, 0.4 }, far = { 0.02, 0.05, 0, 0.1, 0.3 }, head = { 0.1 * k, -0.2 - 0.25 * k }, shrug = { -0.4 - 0.5 * k } }
    add("Held" .. tag, 3, limp, limp, {
        reactor = { { 0, if k == 1 then 0.4 else 0.8 } }, spin = { { 0, if k == 1 then 0.8 else 1.6 } }, lamps = { { 0, if k == 1 then 0.5 else 1 } }, visor = { { 0, if k == 1 then 0.25 else 0.7 } }, heat = { { 0, 0.7 * k } },
        states = { { 0, "Damaged" } }, cams = { { 0, "FullBodyReveal" } }, events = {},
    })
    Maint.clips["Held" .. tag].stay = true
end
function S.clip(name: string, kind: string): string
    local p = S.profiles[name] or S.profiles.Gipsy
    return p[kind] or p.full
end
local GROUPS = { Reactor = "Core", CoolingSystem = "Core", Chest = "Core", Back = "Core", Head = "Head", Visor = "Head", LeftShoulder = "Shoulder", RightShoulder = "Shoulder", Pelvis = "Leg", HydraulicSystem = "Leg" }
function S.after(name: string, part: string): (string, string)
    local group = GROUPS[part] or if string.find(part, "Leg") or string.find(part, "Knee") or string.find(part, "Foot") then "Leg" else "Arm"
    return (S.profiles[name] or S.profiles.Gipsy).after[group], if string.find(part, "Left") then "L" else "R"
end
return S
