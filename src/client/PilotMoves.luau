--!strict
-- How a pilot moves inside the head. Pure: joints in, joints out, no engine objects. Metres; the pilot stands on y = 0 and looks along -Z, right is +X.
-- Hands and feet are told where to be and the limbs follow (two-bone solver), so a foot stays on its pedal and a hand on its grip while the body works.
-- A machine's blow and the pilot's meet at the same moment: Moves[...].contact, see P.play.
local Loco = require(script.Parent.HeavyLocomotion) :: any
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local read = Loco.read :: (any, number, { number }) -> ()
local clamp = math.clamp
local P = {}
P.__index = P

-- As the model stands: arms hang half way out (tools/pilot_field060.py).
P.rest = {
    Hip = V(0, 0.98, 0), Spine = V(0, 1.10, 0.005), Chest = V(0, 1.27, 0.01), Neck = V(0, 1.525, 0.02), Head = V(0, 1.615, 0.008),
} :: { [string]: Vector3 }
P.parent = { Spine = "Hip", Chest = "Spine", Neck = "Chest", Head = "Neck" } :: { [string]: string }
local HALF = {
    Clav = { V(0.03, 1.475, 0), "Chest" }, Arm = { V(0.198, 1.462, 0.012), "Clav" }, Fore = { V(0.3836, 1.2393, 0.0178), "Arm" }, Hand = { V(0.5407, 1.0338, -0.0241), "Fore" },
    Leg = { V(0.095, 0.93, 0), "Hip" }, Shin = { V(0.112, 0.505, -0.012), "Leg" }, Foot = { V(0.124, 0.098, 0.022), "Shin" }, Toe = { V(0.13, 0.035, -0.115), "Foot" },
    Index1 = { V(0.5962, 0.9611, -0.0723), "Hand" }, Index2 = { V(0.612, 0.9317, -0.079), "Index1" }, Middle1 = { V(0.6007, 0.9552, -0.0512), "Hand" }, Middle2 = { V(0.6183, 0.9224, -0.0577), "Middle1" },
    Ring1 = { V(0.6011, 0.9547, -0.029), "Hand" }, Ring2 = { V(0.6174, 0.9243, -0.0341), "Ring1" }, Pinky1 = { V(0.5983, 0.9583, -0.007), "Hand" }, Pinky2 = { V(0.6113, 0.9342, -0.0104), "Pinky1" },
    Thumb1 = { V(0.5498, 1.012, -0.0582), "Hand" }, Thumb2 = { V(0.5526, 0.9872, -0.092), "Thumb1" },
} :: { [string]: { any } }
for _, n in { "L", "R" } do
    for j, e in HALF do
        local p = e[1] :: Vector3
        P.rest[j .. n] = if n == "R" then p else V(-p.X, p.Y, p.Z)
        P.parent[j .. n] = if e[2] == "Chest" or e[2] == "Hip" then e[2] else e[2] .. n
    end
end
local R = P.rest
P.travel = { up = 0.17, ahead = 0.30, back = 0.24, out = 0.06, press = 0.05, fast = 4.4 } -- how far a pedal goes from where its foot stands, in metres
local FINGERS = { "Index", "Middle", "Ring", "Pinky" }
local OUT, BACK = V(0.7945, 0.6073, 0), V(0.0971, -0.127, 0.9871) -- of the right hand at rest: away from its back, and towards the little finger

local function smooth(k: number): number
    k = clamp(k, 0, 1)
    return k * k * (3 - 2 * k)
end
local function basis(d: Vector3, p: Vector3): CFrame
    local x = d.Unit
    local y = p - x * p:Dot(x)
    y = if y.Magnitude > 1e-4 then y.Unit else (if math.abs(x.Y) < 0.9 then x:Cross(V(0, 1, 0)).Unit else x:Cross(V(1, 0, 0)).Unit)
    return CFrame.fromMatrix(V(0, 0, 0), x, y, x:Cross(y))
end
-- from a to b over a joint that points towards pole: where the joint is, and how the two bones are turned against the way they rest
local LIMB = {} :: { [string]: any }
for _, n in { "L", "R" } do
    local s = if n == "R" then 1 else -1
    for up, e in { Arm = { "Fore", "Hand", V(0.46 * s, 0.38, 0.8) }, Leg = { "Shin", "Foot", V(0.1 * s, 0, -1) } } do
        local a, b, c = R[up .. n], R[e[1] .. n], R[e[2] .. n]
        LIMB[up .. n] = { (b - a).Magnitude, (c - b).Magnitude, basis(b - a, e[3]):Inverse(), basis(c - b, e[3]):Inverse() }
    end
end
local function bend(name: string, a: Vector3, b: Vector3, pole: Vector3): (Vector3, Vector3, CFrame, CFrame)
    local l = LIMB[name]
    local l1, l2 = l[1], l[2]
    local way = b - a
    local far = clamp(way.Magnitude, math.abs(l1 - l2) + 0.03, (l1 + l2) * 0.997)
    local dir = if way.Magnitude > 1e-4 then way.Unit else V(0, -1, 0)
    local side = basis(dir, pole).YVector
    local along = (l1 * l1 - l2 * l2 + far * far) / (2 * far)
    local joint = a + dir * along + side * math.sqrt(math.max(0, l1 * l1 - along * along))
    local tip = a + dir * far
    return joint, tip, basis(joint - a, side) * l[3], basis(tip - joint, side) * l[4]
end

-- ---- what a pilot can do ------------------------------------------------------------------------------------------------------------------
-- hip: side, down, forward, yaw. chest: yaw, pitch (+ back), roll. head: yaw, pitch. near, far: hand from the chest: out, up, forward, fist 0..1, turned 0..1 (palm down).
-- stepN, stepF: foot out, up, forward of where it stands. "near" is the side the move is played on; everything is written for the right.
P.moves = {
    Punch = {
        contact = 0.4, long = 1.05,
        hip = { { 0, 0, 0, 0, 0 }, { 0.24, 0.02, 0.05, -0.05, -0.22 }, { 0.4, -0.02, 0.07, 0.07, 0.3, snap = 1.7 }, { 0.6, -0.02, 0.06, 0.06, 0.26 }, { 1.05, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.24, -0.5, 0.06, 0.05 }, { 0.4, 0.55, -0.16, -0.05, snap = 1.4 }, { 0.6, 0.44, -0.14, -0.04 }, { 1.05, 0, 0, 0 } },
        near = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.24, 0.27, -0.10, 0.1, 1, 0 }, { 0.4, 0.07, 0.12, 0.55, 1, 1, snap = 1.15 }, { 0.6, 0.08, 0.11, 0.52, 1, 1 }, { 0.82, 0.2, 0, 0.34, 1, 0.5 }, { 1.05, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.24, 0.16, 0.08, 0.38, 1, 0.3 }, { 0.42, 0.15, 0.1, 0.24, 1, 0.2 }, { 1.05, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        stepN = { { 0, 0, 0, 0 }, { 0.22, 0, 0.05, -0.06 }, { 0.4, 0, 0, 0.1 }, { 0.8, 0, 0, 0.1 }, { 0.95, 0, 0.03, 0.03 }, { 1.05, 0, 0, 0 } },
    },
    Cannon = { -- the arm goes out straight, the other hand holds the wrist, the shot pushes both back
        contact = 0.5, long = 1.7,
        hip = { { 0, 0, 0, 0, 0 }, { 0.4, 0, 0.09, 0.02, 0.2 }, { 0.5, 0, 0.09, 0.02, 0.2 }, { 0.6, 0, 0.12, -0.07, 0.24, thrown = 2 }, { 1.2, 0, 0.08, 0, 0.18 }, { 1.7, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.4, 0.45, -0.06, 0 }, { 0.5, 0.45, -0.06, 0 }, { 0.6, 0.38, 0.12, 0.03, thrown = 2 }, { 1.2, 0.4, 0, 0 }, { 1.7, 0, 0, 0 } },
        near = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.36, 0.08, 0.12, 0.5, 0.1, 1 }, { 0.5, 0.07, 0.13, 0.52, 0, 1 }, { 0.6, 0.1, 0.2, 0.42, 0.15, 1, thrown = 2 }, { 1.2, 0.08, 0.12, 0.5, 0.3, 1 }, { 1.7, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.36, 0.0, 0.06, 0.4, 0.8, 0.5 }, { 0.5, -0.02, 0.07, 0.42, 0.8, 0.5 }, { 0.6, 0.01, 0.13, 0.33, 0.8, 0.5, thrown = 2 }, { 1.2, 0, 0.06, 0.4, 0.8, 0.5 }, { 1.7, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Slash = {
        contact = 0.45, long = 1.25,
        hip = { { 0, 0, 0, 0, 0 }, { 0.24, 0.04, 0.03, -0.03, -0.24 }, { 0.45, -0.03, 0.12, 0.04, 0.16, snap = 1.5 }, { 0.72, -0.05, 0.12, 0.04, 0.3 }, { 1.25, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.24, -0.45, 0.12, 0.12 }, { 0.45, 0.25, -0.2, -0.1, snap = 1.5 }, { 0.72, 0.55, -0.22, -0.12 }, { 1.25, 0, 0, 0 } },
        near = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.24, 0.33, 0.34, 0.1, 1, 0.3 }, { 0.45, 0.16, 0.1, 0.52, 1, 0.6, snap = 1.5 }, { 0.72, -0.08, -0.2, 0.42, 1, 0.9 }, { 1.25, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.28, 0.2, 0.06, 0.4, 0.6, 0.3 }, { 0.5, 0.32, 0.0, 0.12, 1, 0 }, { 0.75, 0.34, -0.04, 0.08, 1, 0 }, { 1.25, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Grab = {
        contact = 0.35, long = 1.3,
        hip = { { 0, 0, 0, 0, 0 }, { 0.18, 0, 0.05, -0.04, 0 }, { 0.35, 0, 0.1, 0.08, 0.05, snap = 1.5 }, { 0.95, 0, 0.12, 0.04, -0.08 }, { 1.3, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.18, 0, 0.1, 0 }, { 0.35, 0.08, -0.2, 0, snap = 1.5 }, { 0.95, -0.12, -0.05, 0.05 }, { 1.3, 0, 0, 0 } },
        near = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.18, 0.34, 0.06, 0.24, 0, 0.3 }, { 0.35, 0.14, 0.08, 0.52, 0.5, 0.4, snap = 1.5 }, { 0.5, 0.12, 0.06, 0.48, 1, 0.4 }, { 0.95, 0.14, 0, 0.36, 1, 0.4 }, { 1.3, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.18, 0.34, 0.02, 0.24, 0, 0.3 }, { 0.37, 0.14, 0.0, 0.52, 0.5, 0.4, snap = 1.5 }, { 0.52, 0.12, -0.02, 0.48, 1, 0.4 }, { 0.95, 0.14, -0.06, 0.36, 1, 0.4 }, { 1.3, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Throw = {
        contact = 0.6, long = 1.4,
        hip = { { 0, 0, 0, 0, 0 }, { 0.32, 0.05, 0.14, 0, -0.35 }, { 0.6, -0.04, 0.04, 0.05, 0.5, snap = 1.7 }, { 0.85, -0.04, 0.05, 0.05, 0.6 }, { 1.4, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.32, -0.55, -0.12, 0.12 }, { 0.6, 0.6, 0.05, -0.12, snap = 1.7 }, { 0.85, 0.8, -0.08, -0.1 }, { 1.4, 0, 0, 0 } },
        near = { { 0, 0.14, 0, 0.36, 1, 0.4 }, { 0.32, 0.22, -0.18, 0.25, 1, 0.4 }, { 0.6, 0.06, 0.24, 0.45, 1, 0.5, snap = 1.7 }, { 0.8, 0.0, 0.1, 0.5, 0.1, 0.8 }, { 1.4, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.14, 0, 0.36, 1, 0.4 }, { 0.32, 0.02, -0.14, 0.34, 1, 0.4 }, { 0.6, 0.22, 0.16, 0.36, 1, 0.5, snap = 1.7 }, { 0.8, 0.34, 0.06, 0.24, 0.1, 0.8 }, { 1.4, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Finish = { -- everything into one blow: the whole body goes down, waits, and comes through
        contact = 0.8, long = 1.9,
        hip = { { 0, 0, 0, 0, 0 }, { 0.42, 0.04, 0.16, -0.08, -0.24 }, { 0.55, 0.04, 0.17, -0.09, -0.28 }, { 0.8, -0.04, 0.06, 0.12, 0.3, snap = 1.7 }, { 1.2, -0.04, 0.08, 0.1, 0.26 }, { 1.9, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.42, -0.45, 0.05, 0.1 }, { 0.55, -0.5, 0.07, 0.12 }, { 0.8, 0.5, -0.22, -0.08, snap = 1.7 }, { 1.2, 0.4, -0.18, -0.06 }, { 1.9, 0, 0, 0 } },
        head = { { 0, 0, 0 }, { 0.5, 0, -0.1 }, { 0.8, 0, 0.12 }, { 1.9, 0, 0 } },
        near = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.42, 0.3, -0.08, 0.04, 1, 0 }, { 0.55, 0.31, -0.07, 0.02, 1, 0 }, { 0.8, 0.05, 0.14, 0.55, 1, 1, snap = 1.7 }, { 1.2, 0.06, 0.1, 0.53, 1, 1 }, { 1.5, 0.2, -0.02, 0.36, 1, 0.5 }, { 1.9, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.45, 0.12, 0.14, 0.44, 1, 0.4 }, { 0.6, 0.12, 0.14, 0.44, 1, 0.4 }, { 0.8, 0.24, -0.06, 0.12, 1, 0, snap = 1.4 }, { 1.3, 0.24, -0.06, 0.14, 1, 0 }, { 1.9, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        stepF = { { 0, 0, 0, 0 }, { 0.6, 0, 0.05, 0 }, { 0.8, 0, 0, 0.1, snap = 1.5 }, { 1.5, 0, 0, 0.1 }, { 1.7, 0, 0.03, 0.04 }, { 1.9, 0, 0, 0 } },
    },
    Lever = { -- the reactor runs hot: a look at the board, one hand up to the red handle, down with the whole weight
        contact = 0.75, long = 1.6,
        hip = { { 0, 0, 0, 0, 0 }, { 0.5, 0.03, -0.02, 0, 0.05 }, { 0.75, 0.03, 0.14, 0.02, 0.05, snap = 1.5 }, { 1.1, 0, 0.1, 0, 0 }, { 1.6, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.4, -0.15, 0.08, -0.08 }, { 0.75, 0.05, -0.18, 0.08, snap = 1.5 }, { 1.6, 0, 0, 0 } },
        head = { { 0, 0, 0 }, { 0.25, -0.35, -0.15 }, { 0.5, 0.25, 0.3 }, { 0.75, 0.05, -0.1 }, { 1.6, 0, 0 } },
        near = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.42, 0.22, 0.46, 0.22, 0.1, 0.8 }, { 0.52, 0.22, 0.47, 0.23, 1, 0.8 }, { 0.75, 0.2, 0.1, 0.33, 1, 0.8, snap = 1.5 }, { 1.1, 0.2, 0.08, 0.33, 1, 0.8 }, { 1.6, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Land = { -- the machine meets the ground and so do the knees
        contact = 0.12, long = 1.5,
        hip = { { 0, 0, 0.02, 0, 0 }, { 0.12, 0, 0.26, 0.02, 0, thrown = 1.6 }, { 0.4, 0, 0.3, 0.03, 0 }, { 1.0, 0, 0.1, 0, 0 }, { 1.5, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.12, 0, -0.3, 0, thrown = 1.6 }, { 0.4, 0, -0.36, 0 }, { 1.0, 0, 0.04, 0 }, { 1.5, 0, 0, 0 } },
        head = { { 0, 0, 0 }, { 0.16, 0, -0.3 }, { 0.5, 0, 0.1 }, { 1.5, 0, 0 } },
        near = { { 0, 0.3, 0, 0.3, 0.9, 0.2 }, { 0.14, 0.34, -0.2, 0.3, 1, 0.6 }, { 0.5, 0.32, -0.16, 0.32, 1, 0.6 }, { 1.5, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.3, 0, 0.3, 0.9, 0.2 }, { 0.14, 0.34, -0.2, 0.3, 1, 0.6 }, { 0.5, 0.32, -0.16, 0.32, 1, 0.6 }, { 1.5, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Desync = { -- the link slips: a hand to the helmet, the head goes down, the body finds itself again
        contact = 0.3, long = 1.9,
        hip = { { 0, 0, 0, 0, 0 }, { 0.3, 0.03, 0.08, -0.04, 0.1 }, { 1.1, 0.03, 0.09, -0.03, 0.08 }, { 1.9, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.3, 0.2, -0.2, 0.12 }, { 0.7, 0.1, -0.26, 0.06 }, { 1.1, 0.16, -0.2, 0.1 }, { 1.9, 0, 0, 0 } },
        head = { { 0, 0, 0 }, { 0.3, 0.2, -0.4 }, { 0.6, -0.15, -0.45 }, { 0.9, 0.12, -0.4 }, { 1.9, 0, 0 } },
        near = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.4, 0.21, 0.36, 0.16, 0.2, 0 }, { 1.1, 0.21, 0.35, 0.17, 0.3, 0 }, { 1.9, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.4, 0.3, -0.2, 0.26, 0.4, 0.2 }, { 1.2, 0.3, -0.18, 0.28, 0.6, 0.2 }, { 1.9, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Look = { -- nothing happens for once: a look down at the board, up at the window, back to the foe
        contact = 0.5, long = 1.9,
        hip = { { 0, 0, 0, 0, 0 }, { 0.4, 0.015, 0.01, 0, 0.04 }, { 1.9, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.4, 0.06, -0.05, 0.02 }, { 1.0, 0.05, -0.05, 0.02 }, { 1.4, -0.05, 0.03, 0 }, { 1.9, 0, 0, 0 } },
        head = { { 0, 0, 0 }, { 0.3, 0.16, -0.26 }, { 0.55, 0.05, -0.29 }, { 0.95, 0.14, -0.27 }, { 1.3, -0.22, 0.13 }, { 1.55, -0.16, 0.1 }, { 1.9, 0, 0 } },
        near = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.5, 0.27, -0.09, 0.34, 0.45, 0.3 }, { 1.2, 0.27, -0.09, 0.34, 0.45, 0.3 }, { 1.5, 0.26, -0.05, 0.36, 1, 0.2 }, { 1.9, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Check = { -- the small console on the other forearm: two taps, a nod
        contact = 0.55, long = 2.0,
        chest = { { 0, 0, 0, 0 }, { 0.4, 0.08, -0.07, 0 }, { 1.2, 0.08, -0.07, 0 }, { 2.0, 0, 0, 0 } },
        head = { { 0, 0, 0 }, { 0.35, 0.1, -0.34 }, { 1.1, 0.1, -0.34 }, { 1.35, 0, 0.08 }, { 1.5, 0, -0.1 }, { 1.65, 0, 0.04 }, { 2.0, 0, 0 } },
        near = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.42, 0.01, 0.10, 0.38, 0.35, 0.9 }, { 0.55, -0.01, 0.055, 0.385, 0.35, 0.9 }, { 0.68, 0.01, 0.10, 0.38, 0.35, 0.9 }, { 0.85, -0.01, 0.055, 0.385, 0.35, 0.9 }, { 1.05, 0.02, 0.10, 0.38, 0.4, 0.8 }, { 1.7, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.42, 0.17, -0.07, 0.35, 0.6, 0.9 }, { 1.1, 0.17, -0.07, 0.35, 0.6, 0.9 }, { 1.7, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Brace = { -- the machine loses its feet: down into the knees, both hands hold on to the cuffs, the head goes in
        contact = 0.3, long = 2.2,
        hip = { { 0, 0, 0, 0, 0 }, { 0.3, 0.03, 0.17, -0.05, 0.06, snap = 1.4 }, { 1.2, 0.02, 0.2, -0.04, 0.04 }, { 2.2, 0, 0, 0, 0 } },
        chest = { { 0, 0, 0, 0 }, { 0.3, 0.1, -0.2, 0.08, snap = 1.4 }, { 1.2, 0.05, -0.26, 0.05 }, { 2.2, 0, 0, 0 } },
        head = { { 0, 0, 0 }, { 0.3, 0, -0.2 }, { 1.2, 0, -0.26 }, { 1.7, 0.1, 0.1 }, { 2.2, 0, 0 } },
        near = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.3, 0.36, 0.1, 0.28, 1, 0.6, snap = 1.4 }, { 1.2, 0.35, 0.05, 0.3, 1, 0.6 }, { 2.2, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.26, -0.05, 0.36, 0.9, 0.2 }, { 0.36, 0.37, -0.02, 0.27, 1, 0.6, snap = 1.4 }, { 1.2, 0.35, -0.06, 0.3, 1, 0.6 }, { 2.2, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Rise = { -- and gets up again: they push it off the ground with their own backs
        contact = 1.0, long = 2.1,
        hip = { { 0, 0, 0.12, 0, 0 }, { 0.45, 0.03, 0.22, 0.04, 0.12 }, { 1.0, 0, 0.06, 0.03, 0 }, { 1.4, 0, -0.015, 0, 0 }, { 2.1, 0, 0, 0, 0 } },
        chest = { { 0, 0, -0.2, 0 }, { 0.45, -0.12, -0.34, 0.05 }, { 1.0, 0, -0.02, 0 }, { 1.4, 0, 0.1, 0 }, { 2.1, 0, 0, 0 } },
        head = { { 0, 0, -0.1 }, { 0.45, 0, 0.2 }, { 1.4, 0, 0.05 }, { 2.1, 0, 0 } },
        near = { { 0, 0.3, 0, 0.3, 1, 0.5 }, { 0.45, 0.3, -0.12, 0.36, 1, 0.9 }, { 1.0, 0.31, -0.3, 0.28, 1, 0.9 }, { 1.5, 0.29, -0.2, 0.3, 1, 0.5 }, { 2.1, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.3, 0, 0.3, 1, 0.5 }, { 0.55, 0.3, -0.1, 0.36, 1, 0.9 }, { 1.1, 0.31, -0.3, 0.28, 1, 0.9 }, { 1.6, 0.29, -0.2, 0.3, 1, 0.5 }, { 2.1, 0.26, -0.05, 0.36, 0.9, 0.2 } },
    },
    Enter = { -- one step back onto the plate, the feet lock, the back is taken, the arms go into the cuffs, the helmet closes, fists
        contact = 2.2, long = 3.4, stay = true,
        hip = { { 0, 0, -0.03, 0.2, 0 }, { 0.42, 0, -0.03, 0.02, 0 }, { 0.62, 0, -0.045, 0, 0 }, { 0.7, 0, 0.0, 0.03, 0, snap = 2 }, { 0.95, 0, -0.03, 0, 0 }, { 1.7, 0, 0, 0, 0 }, { 2.15, 0, 0.05, 0.02, 0 }, { 3.4, 0, 0, 0, 0 } },
        chest = { { 0, 0, -0.06, 0 }, { 0.6, 0, 0.03, 0 }, { 0.7, 0, -0.1, 0, snap = 2 }, { 1.0, 0, 0.02, 0 }, { 1.7, 0, 0.05, 0 }, { 2.15, 0.12, -0.1, 0 }, { 3.4, 0, 0, 0 } },
        head = { { 0, 0, -0.25 }, { 0.6, 0, -0.05 }, { 0.72, 0, -0.2 }, { 1.0, -0.15, -0.3 }, { 1.4, 0.12, -0.25 }, { 1.8, 0, 0.16 }, { 2.2, 0, 0 }, { 3.4, 0, 0 } },
        near = { { 0, 0.29, -0.4, 0.03, 0.3, 0 }, { 0.75, 0.3, -0.38, 0.05, 0.3, 0 }, { 1.35, 0.3, -0.12, 0.3, 0.1, 0.2 }, { 1.65, 0.28, -0.05, 0.36, 0.2, 0.2 }, { 1.8, 0.28, 0.0, 0.36, 0.1, 0.4 }, { 2.15, 0.2, 0.1, 0.34, 1.05, 0.1 }, { 2.6, 0.2, 0.09, 0.35, 1.05, 0.1 }, { 3.4, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        far = { { 0, 0.29, -0.4, 0.01, 0.3, 0 }, { 0.8, 0.3, -0.38, 0.03, 0.3, 0 }, { 1.45, 0.3, -0.12, 0.3, 0.1, 0.2 }, { 1.72, 0.28, -0.05, 0.36, 0.2, 0.2 }, { 1.86, 0.28, 0.0, 0.36, 0.1, 0.4 }, { 2.2, 0.2, 0.08, 0.34, 1.05, 0.1 }, { 2.6, 0.2, 0.07, 0.35, 1.05, 0.1 }, { 3.4, 0.26, -0.05, 0.36, 0.9, 0.2 } },
        stepN = { { 0, 0, 0, 0.24 }, { 0.05, 0, 0.02, 0.24 }, { 0.18, 0, 0.09, 0.12 }, { 0.3, 0, 0, 0 }, { 3.4, 0, 0, 0 } },
        stepF = { { 0, 0, 0, 0.24 }, { 0.3, 0, 0, 0.24 }, { 0.42, 0, 0.09, 0.12 }, { 0.55, 0, 0, 0 }, { 3.4, 0, 0, 0 } },
    },
} :: { [string]: any }

-- ---- a pilot ------------------------------------------------------------------------------------------------------------------------------
local BASE = { hip = 4, chest = 3, head = 2, near = 5, far = 5, stepN = 3, stepF = 3 }
local ZERO: { [string]: { number } } = { hip = { 0, 0, 0, 0 }, chest = { 0, 0, 0 }, head = { 0, 0 }, near = { 0.26, -0.05, 0.36, 0.9, 0.2 }, far = { 0.26, -0.05, 0.36, 0.9, 0.2 }, stepN = { 0, 0, 0 }, stepF = { 0, 0, 0 } }
local function spring(k: number, d: number): any
    return { x = 0, v = 0, k = k, d = d }
end
function P.new(): any
    local self: any = setmetatable({ t = 0, act = nil, guard = 0, walk = 0, lean = 0, now = {}, last = {}, fade = 1, pose = {}, pitch = spring(120, 13), roll = spring(110, 12), yaw = spring(100, 12), sink = spring(160, 17), nod = spring(150, 14), press = { L = spring(330, 13), R = spring(330, 13) }, put = { L = V(0, 0, 0), R = V(0, 0, 0) }, load = { L = 0.5, R = 0.5 }, aloft = { L = false, R = false }, face = { lid = 0.1, yaw = 0, pitch = 0, jaw = 0, brow = 0, wait = 1.2, shut = 9, hold = 0.5, toX = 0, toY = 0 } }, P)
    for name, n in BASE do
        self.now[name], self.last[name] = table.clone(ZERO[name]), table.clone(ZERO[name])
    end
    return self
end
-- ---- the face (PilotFace draws it): lid 0 open..1 shut, yaw and pitch of the eyes, jaw 0..1, brow -1 down..1 up. It never asks for a turn of the head, so it cannot disturb the body.
local SHOUT = { Punch = 0.55, Slash = 0.6, Throw = 0.85, Finish = 1, Cannon = 0.35, Rise = 0.7, Brace = 0.5 } :: { [string]: number }
local function odd(n: number): number return (math.sin(n * 12.9898) * 43758.5453) % 1 end
local function feel(self: any, dt: number, input: any)
    local f, act, t = self.face, self.act, self.t
    local function go(from: number, to: number, speed: number): number return from + (to - from) * (1 - math.exp(-speed * dt)) end
    f.wait -= dt
    f.shut += dt
    if f.wait <= 0 then f.wait, f.shut = 1.7 + 3.4 * odd(t), 0 end
    f.hold -= dt
    if f.hold <= 0 then -- small quick looks about while nothing happens; in a fight the eyes stay on the foe
        f.hold = 0.6 + 1.5 * odd(t + 3)
        f.toX, f.toY = (odd(t + 1) - 0.5) * 0.36, (odd(t + 2) - 0.5) * 0.16
    end
    local fear, tired, hurt = input.fear or 0, input.tired or 0, clamp(math.abs(self.nod.v) * 0.18 - 0.25, 0, 1)
    local name = if act then act.name else ""
    local calm = name == "" and self.guard < 0.1
    f.yaw = go(f.yaw, if calm then f.toX else 0, 26)
    f.pitch = go(f.pitch, if name == "Look" or name == "Check" then -0.14 elseif calm then f.toY else 0.02, 26)
    local blink = if f.shut < 0.17 then math.sin(f.shut / 0.17 * math.pi) else 0
    local link = if name == "Enter" then clamp(1 - math.abs(act.t - 1.9) / 0.3, 0, 1) * 2 elseif name == "Desync" then clamp(1 - math.abs(act.t - 0.55) / 0.35, 0, 1) * 1.6 else 0 -- the moment two minds meet
    f.lid = clamp(math.max(blink, hurt, link, 0.10 + 0.34 * tired * (1 - fear) - 0.10 * fear), 0, 1)
    local loud = if act and SHOUT[name] then SHOUT[name] * clamp(1.25 - math.abs(act.t - act.move.contact - 0.05) / 0.24, 0, 1) else 0
    f.jaw = go(f.jaw, clamp(math.max(loud, 0.6 * hurt, 0.18 * fear, tired * (0.24 + 0.2 * math.sin(t * (1.9 + 1.5 * tired)))), 0, 1), 18)
    f.brow = go(f.brow, clamp(0.8 * fear + (if name == "Desync" then 0.6 else 0) - math.max(self.strain or 0, if act and act.move.contact and not calm and name ~= "Look" and name ~= "Check" then 0.8 else 0, 0.6 * self.guard, hurt), -1, 1), 9)
end
-- left: seconds until the machine's own blow lands; the pilot's fist arrives with it.
function P:play(name: string, side: string?, left: number?)
    local m = P.moves[name]
    if not m then return end
    local old = self.now
    local turn = (if side == "L" then -1 else 1) ~= (self.side or 1) -- the other side leads now: the hands and feet keep their places
    self.last = {
        hip = table.clone(old.hip), chest = table.clone(old.chest), head = table.clone(old.head),
        near = table.clone(if turn then old.far else old.near), far = table.clone(if turn then old.near else old.far),
        stepN = table.clone(if turn then old.stepF else old.stepN), stepF = table.clone(if turn then old.stepN else old.stepF),
    }
    if turn then
        for _, e in { { "hip", 1 }, { "hip", 4 }, { "chest", 1 }, { "chest", 3 }, { "head", 1 } } :: { any } do self.last[e[1]][e[2]] *= -1 end
    end
    self.fade = 0
    local rate = if left then clamp(m.contact / math.max(left, 0.05), 0.55, 1.2) else 1
    self.act = { name = name, move = m, t = if left then math.max(0, m.contact - left * rate) else 0, side = side or "R", rate = rate } -- too little time: the wind-up is cut short, the blow is not rushed
end
function P:stop()
    if self.act then
        for k, v in self.now do self.last[k] = table.clone(v) end
        self.fade, self.act = 0, nil
    end
end
-- Something struck the machine: way is where the blow pushes, seen by the pilot (x right, z back); strength 0..1.
function P:hit(way: Vector3, strength: number)
    self.pitch.v += way.Z * 5.2 * strength
    self.roll.v -= way.X * 4.6 * strength
    self.yaw.v -= way.X * 2.6 * strength
    self.sink.v += 1.5 * strength
    self.nod.v -= (0.4 + math.abs(way.Z)) * 6 * strength
    for n, s in self.press do s.v += 0.45 * strength * self.load[n] * 2 end
end
-- input: guard, walk (0..1), run (0..1), feet ({ L, R } = where the machine's own feet are, out, up and ahead of where they stand, in metres of the pilot) or
-- step (where the machine is in its stride, radians; the right foot is up from 0 to pi), strain (0..1, held or pushing), tired (0..1), tiltX, tiltZ (how the floor leans), awake (0..1)
function P:step(dt: number, input: any): any
    dt = math.min(dt, 0.05)
    self.t += dt
    local t = self.t
    for _, s in { self.pitch, self.roll, self.yaw, self.sink, self.nod } do
        for _ = 1, 2 do
            s.v += (-s.k * s.x - s.d * s.v) * dt / 2
            s.x += s.v * dt / 2
        end
    end
    local function go(from: number, to: number, speed: number): number
        return from + (to - from) * (1 - math.exp(-speed * dt))
    end
    self.guard = go(self.guard, input.guard or 0, 13)
    self.walk = go(self.walk, input.walk or 0, 6)
    local awake, strain = input.awake or 1, input.strain or 0
    self.strain = go(self.strain or 0, strain, 7)
    local act = self.act
    if act then
        local was = act.t
        act.t += dt * act.rate
        if act.name == "Land" and was < act.move.contact and act.t >= act.move.contact then -- both pedals take the fall
            for _, p in self.press do p.v += 1.5 end
        end
        if act.t >= act.move.long then
            if act.move.stay then act.t = act.move.long else self:stop() act = nil end
        end
    end
    self.fade = math.min(1, self.fade + dt / 0.19)
    local k = smooth(self.fade)
    for name, n in BASE do
        local out = table.clone(ZERO[name])
        if act and act.move[name] then read(act.move[name], act.t, out) end
        local now = self.now[name]
        for i = 1, n do now[i] = self.last[name][i] + (out[i] - self.last[name][i]) * k end
    end
    local c = self.now
    local s = if act then (if act.side == "L" then -1 else 1) else (self.side or 1)
    self.side = s
    -- ---- the body
    local g, w = self.guard, self.walk
    local busy = if act then 1 else 0
    self.busy = go(self.busy or 0, busy, 12)
    local breath = math.sin(t * (1.9 + 1.5 * (input.tired or 0))) * (0.010 + 0.016 * (input.tired or 0))
    local shake = self.strain * (math.sin(t * 31) + 0.6 * math.sin(t * 47 + 1)) * 0.010
    -- ---- the pedals: they go where the machine's feet go, the one that carries gives way, the one that lands is pressed down and comes back
    local stride, go2 = input.step or 0, 1 - math.exp(-26 * dt)
    local put, load, fall = self.put, self.load, {}
    for _, n in { "L", "R" } do
        local h, want = if n == "R" then 1 else -1, input.feet and input.feet[n]
        if want then
            want = V(want.X, P.travel.up * math.tanh(want.Y / P.travel.up), want.Z)
        else
            local u = stride + (if h > 0 then 0 else math.pi)
            want = V(0, math.max(0, math.sin(u)) * 0.10 * w, -math.cos(u) * 0.12 * w) -- in the air it swings to the front
        end
        local was = put[n]
        local go = (want - was) * go2
        put[n] = was + go * math.min(1, P.travel.fast * dt / math.max(go.Magnitude, 1e-6)) -- a machine thrown on its back must not break its pilots' legs
        fall[n] = (was.Y - put[n].Y) / math.max(dt, 1e-3)
    end
    local airL, airR = clamp(put.L.Y / 0.05, 0, 1), clamp(put.R.Y / 0.05, 0, 1)
    load.R = go(load.R, 0.5 + 0.5 * (airL - airR), 34)
    load.L = 1 - load.R
    for n, p in self.press do
        local y = put[n].Y
        if y > 0.035 then
            self.aloft[n] = true
        elseif self.aloft[n] and y < 0.014 then
            self.aloft[n] = false
            p.v += clamp(fall[n] * 1.3 + 0.25, 0.3, 1.3)
        end
        local goal = 0.018 * (load[n] * 2 - 1) * (1 - clamp(y / 0.05, 0, 1))
        for _ = 1, 2 do
            p.v += (p.k * (goal - p.x) - p.d * p.v) * dt / 2
            p.x += p.v * dt / 2
        end
        if p.x > P.travel.press then p.x, p.v = P.travel.press, math.min(0, p.v) elseif p.x < -0.02 then p.x, p.v = -0.02, math.max(0, p.v) end -- the stops of the piston
    end
    local split = clamp((put.R.Z - put.L.Z) / 0.24, -1, 1) -- the right foot ahead of the left
    local side = (load.R - load.L) -- the weight is over the foot that stands
    local bob = math.max(airL, airR) * 0.03
    local tx, tz = input.tiltX or 0, input.tiltZ or 0
    local drop = 0.055 * awake + c.hip[2] + 0.05 * g + bob + 0.05 * self.strain + math.abs(self.sink.x) * 0.5
    local hip = F(c.hip[1] * s + 0.045 * side, 0.98 - math.min(drop, 0.36), -c.hip[3] - 0.03 * w * (input.run or 0)) * A(0, c.hip[4] * s + 0.09 * split, 0) * A(-0.05 * g + tx * 0.25, 0, tz * 0.25 + 0.05 * side)
    local yaw = c.chest[1] * s - 0.16 * split + self.yaw.x + shake
    local pitch = c.chest[2] - 0.045 * awake - 0.12 * g - 0.09 * w * (input.run or 0) + self.pitch.x + breath - 0.10 * self.strain - tx * 0.6
    local roll = c.chest[3] * s + self.roll.x + shake * 0.6 - tz * 0.6 - 0.05 * side
    local pose = self.pose
    local function on(up: string, j: string): CFrame
        return pose[up] * F(R[j] - R[up])
    end
    pose.Hip = hip
    pose.Spine = on("Hip", "Spine") * A(pitch * 0.4, yaw * 0.35, roll * 0.4)
    pose.Chest = on("Spine", "Chest") * A(pitch * 0.6, yaw * 0.65, roll * 0.6)
    local gaze = -(c.hip[4] * s + yaw) * 0.8 -- the eyes stay on the foe while the body turns
    pose.Neck = on("Chest", "Neck") * A(-pitch * 0.35, gaze * 0.4, -roll * 0.3)
    pose.Head = on("Neck", "Head") * A(-pitch * 0.4 + c.head[2] + self.nod.x * 0.5 - 0.02 - 0.05 * g + breath * 0.5, gaze * 0.6 + c.head[1] * s, -roll * 0.4)
    -- ---- arms
    for _, n in { "L", "R" } do
        local h = if n == "R" then 1 else -1
        local e = if h == s then c.near else c.far
        local free = (1 - self.busy) -- what the pose of a move leaves alone
        local swing = -h * split * 0.075 * free
        local up = g * free
        local out = e[1] + (0.12 - e[1]) * up
        local high = e[2] + ((if h > 0 then 0.17 else 0.2) - e[2]) * up + breath * 0.6
        local far = e[3] + (0.33 - e[3]) * up + swing
        local pull = self.strain * free
        out, high, far = out + 0.05 * pull, high + 0.06 * pull * math.sin(t * 3.1 + h), far - 0.08 * pull * (0.5 + 0.5 * math.sin(t * 3.1 + h * 1.6))
        local want = pose.Chest * V(h * out + shake * h, high + shake, -far)
        local lift = clamp((high + 0.05) / 0.5, -0.3, 1)
        pose["Clav" .. n] = on("Chest", "Clav" .. n) * A(0, h * clamp(far - 0.36, -0.2, 0.2) * 0.7, h * 0.22 * lift)
        local shoulder = on("Clav" .. n, "Arm" .. n)
        local pole = pose.Chest:VectorToWorldSpace(V(h * (0.72 - 0.35 * up), -0.72 - 0.3 * up, 0.34))
        local elbow, wrist, r1, r2 = bend("Arm" .. n, shoulder.Position, want, pole)
        pose["Arm" .. n] = F(shoulder.Position) * r1
        local way = (wrist - elbow).Unit
        local turned = CFrame.fromAxisAngle(way, -h * (e[5] * 1.25 * (1 - up) - 0.35 * up))
        pose["Fore" .. n] = F(elbow) * CFrame.new():Lerp(turned, 0.45) * r2
        local hand = F(wrist) * turned * r2
        pose["Hand" .. n] = hand
        local curl = clamp(e[4] + (1.02 - e[4]) * math.max(up, pull), 0, 1.08)
        local o, b = V(OUT.X * h, OUT.Y, OUT.Z), V(BACK.X * h, BACK.Y, BACK.Z)
        local axis = if h > 0 then b else -b
        for i, f in FINGERS do
            local a = curl * (1.28 + 0.05 * i)
            pose[f .. "1" .. n] = hand * F(R[f .. "1" .. n] - R["Hand" .. n]) * CFrame.fromAxisAngle(axis, -a)
            pose[f .. "2" .. n] = pose[f .. "1" .. n] * F(R[f .. "2" .. n] - R[f .. "1" .. n]) * CFrame.fromAxisAngle(axis, -a * 1.05)
        end
        pose["Thumb1" .. n] = hand * F(R["Thumb1" .. n] - R["Hand" .. n]) * CFrame.fromAxisAngle(o, h * curl * 0.35) * CFrame.fromAxisAngle(axis, -curl * 0.45)
        pose["Thumb2" .. n] = pose["Thumb1" .. n] * F(R["Thumb2" .. n] - R["Thumb1" .. n]) * CFrame.fromAxisAngle(axis, -curl * 0.6)
    end
    -- ---- legs: the boots are locked to the pedals
    self.feet = self.feet or {}
    for _, n in { "L", "R" } do
        local h = if n == "R" then 1 else -1
        local e = if h == s then c.stepN else c.stepF
        local far, stand = P.travel, (if h > 0 then -0.05 else 0.10)
        local lift = clamp(e[2] + put[n].Y, 0, far.up) - self.press[n].x
        local fore = clamp(e[3] + put[n].Z + stand * (awake - 1), -far.back, far.ahead) + stand
        local at = V(h * (0.165 + clamp(e[1] + h * put[n].X, -far.out, far.out)), 0.098 + lift, 0.022 - fore)
        self.feet[n] = V(at.X, lift, at.Z)
        local root = on("Hip", "Leg" .. n)
        local knee, ankle, r1, r2 = bend("Leg" .. n, root.Position, at, V(h * 0.22, 0, -1))
        pose["Leg" .. n] = F(root.Position) * r1
        pose["Shin" .. n] = F(knee) * r2
        local tip = math.max(0, e[2] + put[n].Y) * 1.6
        pose["Foot" .. n] = F(ankle) * A(0, -h * 0.12, 0) * A(-tip, 0, 0)
        pose["Toe" .. n] = pose["Foot" .. n] * F(R["Toe" .. n] - R["Foot" .. n]) * A(tip * 0.6, 0, 0)
    end
    feel(self, dt, input)
    return pose
end
return P
