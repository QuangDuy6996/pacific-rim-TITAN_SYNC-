--!strict
-- The people of the bay. Each has a trade, a clock of its own and hands that go where the work is: a tool ends on the metal, not in the air before it.
-- HangarLive says where a person is and what they do; the way from here to there, the steps, the turn, the start and the stop are made here.
local Body = require(script.Parent.WorkerBody) :: any
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local R = Body.rest :: { [string]: Vector3 }
local sin, cos, clamp = math.sin, math.cos, math.clamp
local C = {}
C.__index = C
C.trades = Body.trades

local function wrap(a: number): number
    return math.atan2(sin(a), cos(a))
end
local function smooth(x: number): number
    x = clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end

-- ---- what is in the hands: pieces in metres, seen from the grip, -Z is where it points. reach: from the grip to the end that touches ------------------
local STEEL, BLACK, YELLOW, RED = C3(150, 154, 158), C3(26, 27, 30), C3(206, 158, 36), C3(168, 44, 34)
local PROPS = {
    Torch = { reach = 0.30, list = { { V(0.045, 0.12, 0.06), F(0, -0.02, 0), BLACK }, { V(0.035, 0.035, 0.2), F(0, 0.05, -0.1), C3(150, 90, 40), M.Metal }, { V(0.022, 0.022, 0.12), F(0, 0.03, -0.24) * A(-0.35, 0, 0), STEEL, M.Metal } } },
    Spanner = { reach = 0.34, list = { { V(0.03, 0.045, 0.36), F(0, 0, -0.14), STEEL, M.Metal }, { V(0.035, 0.1, 0.08), F(0, 0, -0.31), STEEL, M.Metal } } },
    Driver = { reach = 0.32, list = { { V(0.06, 0.16, 0.07), F(0, -0.05, 0), BLACK }, { V(0.08, 0.1, 0.24), F(0, 0.06, -0.08), RED }, { V(0.04, 0.04, 0.14), F(0, 0.06, -0.25), STEEL, M.Metal } } },
    Grinder = { reach = 0.26, list = { { V(0.08, 0.08, 0.3), F(0, 0, -0.04), C3(36, 92, 96) }, { V(0.03, 0.18, 0.18), F(0, -0.02, -0.2) * A(0, math.pi / 2, 0), STEEL, M.Metal } } },
    Tablet = { left = true, reach = 0, list = { { V(0.27, 0.02, 0.2), F(0, 0.02, -0.1) * A(0.5, 0, 0), BLACK }, { V(0.24, 0.022, 0.17), F(0, 0.025, -0.1) * A(0.5, 0, 0), C3(90, 200, 225), M.Neon } } },
    Radio = { reach = 0, list = { { V(0.06, 0.17, 0.045), F(0, 0.04, -0.05), BLACK }, { V(0.014, 0.16, 0.014), F(0.02, 0.18, -0.05), BLACK } } },
    Batons = { both = true, reach = 0, list = { { V(0.045, 0.045, 0.34), F(0, 0, -0.2), C3(255, 92, 34), M.Neon } } },
    Lamp = { reach = 0.1, list = { { V(0.05, 0.05, 0.2), F(0, 0, -0.04), BLACK }, { V(0.06, 0.06, 0.02), F(0, 0, -0.15), C3(255, 246, 220), M.Neon } } },
    Lance = { reach = 0.7, list = { { V(0.04, 0.04, 0.9), F(0, 0, -0.34), STEEL, M.Metal }, { V(0.05, 0.14, 0.07), F(0, -0.05, 0), BLACK }, { V(0.045, 0.045, 0.7), F(0, -0.1, 0.36) * A(0.35, 0, 0), C3(170, 60, 36) } } },
    Plug = { reach = 0.16, list = { { V(0.13, 0.13, 0.2), F(0, 0, -0.06), YELLOW }, { V(0.08, 0.08, 0.5), F(0, -0.05, 0.26) * A(0.3, 0, 0), BLACK } } },
    Rag = { reach = 0.05, list = { { V(0.16, 0.03, 0.14), F(0, 0, -0.08), C3(190, 186, 172) } } },
    -- held before the body by both hands
    Crate = { front = true, reach = 0, list = { { V(0.5, 0.32, 0.36), F(0, 0.02, -0.08), C3(92, 98, 74) }, { V(0.52, 0.05, 0.38), F(0, 0.1, -0.08), BLACK } } },
    Drum = { front = true, reach = 0, list = { { V(0.44, 0.24, 0.24), F(0, 0.02, -0.04), C3(44, 88, 112), M.Metal, true } } },
    Panel = { front = true, reach = 0, list = { { V(0.9, 0.62, 0.05), F(0, 0.12, -0.1), C3(86, 94, 104), M.Metal }, { V(0.78, 0.05, 0.07), F(0, 0.3, -0.1), YELLOW, M.Metal } } },
    Coil = { front = true, reach = 0, list = { { V(0.12, 0.6, 0.6), F(0.16, 0.42, 0.24), BLACK, M.Rubber, true }, { V(0.07, 0.07, 0.8), F(0.16, 0.1, -0.02) * A(0.9, 0, 0), BLACK, M.Rubber } } },
    Cart = { front = true, reach = 0, list = { { V(0.62, 0.05, 1.0), F(0, -0.62, -0.62), RED, M.Metal }, { V(0.56, 0.05, 0.9), F(0, -0.2, -0.62), RED, M.Metal }, { V(0.03, 0.9, 0.03), F(0.29, -0.34, -0.14), STEEL, M.Metal }, { V(0.03, 0.9, 0.03), F(-0.29, -0.34, -0.14), STEEL, M.Metal },
        { V(0.6, 0.035, 0.035), F(0, 0.02, -0.1), BLACK }, { V(0.4, 0.26, 0.5), F(0.02, -0.04, -0.66), C3(70, 78, 88), M.Metal }, { V(0.05, 0.16, 0.16), F(0.28, -0.98, -0.3), BLACK, M.Rubber, true }, { V(0.05, 0.16, 0.16), F(-0.28, -0.98, -0.3), BLACK, M.Rubber, true }, { V(0.05, 0.16, 0.16), F(0.28, -0.98, -1.0), BLACK, M.Rubber, true }, { V(0.05, 0.16, 0.16), F(-0.28, -0.98, -1.0), BLACK, M.Rubber, true } } },
    Bag = { front = true, reach = 0, list = { { V(0.46, 0.34, 0.22), F(0, 0.1, 0.52), C3(196, 40, 34) }, { V(0.2, 0.06, 0.23), F(0, 0.12, 0.53), C3(240, 240, 238) }, { V(0.06, 0.2, 0.23), F(0, 0.12, 0.53), C3(240, 240, 238) } } },
} :: { [string]: any }
C.props = PROPS

-- ---- what a body does. o: lean, side, twist, nod, look, drop, shift | right hand x y z | left hand x y z | right foot x z | left foot x z, all in metres
-- and radians. Hands as if the trunk stood straight. The feet of somebody who walks are set by the walk.
local function put(o: { number }, i: number, x: number, y: number, z: number)
    o[i], o[i + 1], o[i + 2] = x, y, z
end
local function stance(o: { number }, rx: number, rz: number, lx: number, lz: number)
    o[14], o[15], o[16], o[17] = rx, rz, lx, lz
end
local ACTS: { [string]: any } = {}
ACTS.Idle = { nil, function(t, o)
    o[5], o[4], o[3], o[7] = 0.35 * sin(t * 0.33), 0.05 * sin(t * 0.5), 0.05 * sin(t * 0.27), 0.03 * sin(t * 0.21)
    if sin(t * 0.21) > 0.4 then put(o, 8, 0.1, 1.22, -0.2) put(o, 11, -0.08, 1.16, -0.24) end -- arms folded
end }
ACTS.Tablet = { "Tablet", function(t, o)
    put(o, 11, -0.12, 1.16, -0.26)
    put(o, 8, 0.06 + 0.05 * sin(t * 2.1), 1.19 + 0.02 * sin(t * 7.3), -0.3)
    o[4], o[5] = 0.42 + 0.34 * math.min(0, sin(t * 0.43)), 0.25 * sin(t * 0.31)
end }
local function work(o: { number }, t: number)
    put(o, 11, -0.12, 1.26, -0.4)
    put(o, 8, 0.12, 1.3, -0.44)
    o[1], o[4] = 0.12, 0.2
    stance(o, 0.14, 0.14, -0.12, -0.16)
end
ACTS.Weld = { "Torch", function(t, o) work(o, t) o[1], o[4], o[3] = 0.16, 0.24, 0.05 * sin(t * 0.6) end, 0.02 }
ACTS.Grind = { "Grinder", function(t, o) work(o, t) o[1], o[7] = 0.2, 0.03 * sin(t * 1.7) end, 0.03 }
ACTS.Wrench = { "Spanner", function(t, o) work(o, t) local p = sin(t * 2.6) o[1], o[3] = 0.14 + 0.05 * p, 0.16 * p end, 0.1 }
ACTS.Bolt = { "Driver", function(t, o) work(o, t) o[1] = 0.14 + 0.012 * sin(t * 47) * (if sin(t * 1.1) > 0 then 1 else 0) end, 0.05 }
ACTS.Connect = { "Plug", function(t, o) work(o, t) local p = sin(t * 1.4) o[1], o[2] = 0.12 + 0.08 * math.max(0, p), 0.05 * p end, 0.03 }
ACTS.Wipe = { "Rag", function(t, o) work(o, t) put(o, 11, -0.24, 1.0, -0.1) o[7] = 0.05 * sin(t * 1.1) end, 0.22 }
ACTS.Inspect = { "Lamp", function(t, o) work(o, t) put(o, 11, -0.26, 0.98, -0.02) o[5], o[4] = 0.2 * sin(t * 0.7), 0.05 + 0.15 * sin(t * 0.5) end, 0.3 }
ACTS.Wash = { "Lance", function(t, o)
    put(o, 8, 0.2 + 0.03 * sin(t * 0.9), 1.0, -0.16)
    put(o, 11, 0.02, 1.08 + 0.03 * sin(t * 1.3), -0.42)
    o[1], o[3] = 0.12 + 0.03 * sin(t * 1.9), 0.12 * sin(t * 0.8)
    stance(o, 0.16, 0.22, -0.12, -0.2)
end }
ACTS.Signal = { "Batons", function(t, o)
    local k = sin(t * 3.4)
    put(o, 8, 0.42 + 0.14 * k, 1.78 - 0.1 * k, -0.2)
    put(o, 11, -0.42 - 0.14 * k, 1.78 - 0.1 * k, -0.2)
    o[4] = -0.2
end }
ACTS.Radio = { "Radio", function(t, o)
    put(o, 8, 0.12, 1.56, -0.18)
    put(o, 11, -0.2, 1.02, -0.02)
    o[4], o[5] = -0.1, 0.4 * sin(t * 0.5)
end }
ACTS.Lever = { nil, function(t, o)
    put(o, 8, 0.2, 1.1, -0.42 - 0.1 * sin(t * 0.7))
    put(o, 11, -0.2, 1.1, -0.42 + 0.1 * sin(t * 0.9))
    o[1], o[4] = 0.06, -0.16
end }
ACTS.Kneel = { "Spanner", function(t, o)
    work(o, t)
    o[6], o[1], o[4] = 0.46, 0.2, 0.22
    put(o, 8, 0.12, 1.12 + 0.02 * sin(t * 3.1), -0.42)
    put(o, 11, -0.1, 1.08, -0.38)
    stance(o, 0.12, 0.36, -0.12, -0.2)
end, 0.06 }
ACTS.Type = { nil, function(t, o)
    put(o, 8, 0.13 + 0.03 * sin(t * 2.1), 1.05 + 0.015 * sin(t * 11), -0.4)
    put(o, 11, -0.13, 1.05 + 0.015 * sin(t * 9.1), -0.4)
    o[4], o[5] = 0.14, 0.2 * sin(t * 0.4)
end }
ACTS.Look = { nil, function(t, o)
    put(o, 8, 0.23, 1.02, 0.02)
    put(o, 11, -0.23, 1.02, 0.02)
    o[4], o[5] = -0.42 + 0.08 * sin(t * 0.6), 0.3 * sin(t * 0.37)
end }
ACTS.Point = { nil, function(t, o)
    put(o, 8, 0.24, 1.6 + 0.05 * sin(t * 1.9), -0.52)
    put(o, 11, -0.22, 1.02, 0)
    o[4] = -0.22
end }
ACTS.Lift = { "Panel", function(t, o) -- up, held against its place, down again
    local k = smooth(0.5 + 1.2 * sin(t * 0.5))
    put(o, 8, 0.3, 0.86 + 0.62 * k, -0.34 - 0.08 * k)
    put(o, 11, -0.3, 0.86 + 0.62 * k, -0.34 - 0.08 * k)
    o[6], o[1], o[4] = 0.16 * (1 - k), 0.12 * (1 - k), -0.2 * k
    stance(o, 0.16, 0.12, -0.16, -0.12)
end }
ACTS.Care = { "Bag", function(t, o) -- somebody of the rescue team beside somebody who sits
    o[6], o[1], o[4] = 0.46, 0.24, 0.3
    put(o, 8, 0.1, 1.0 + 0.03 * sin(t * 1.7), -0.4)
    put(o, 11, -0.12, 1.02, -0.4)
    stance(o, 0.12, 0.36, -0.12, -0.2)
end }
ACTS.Walk = { nil, function(_, o, w)
    local p, k = w.phase * math.pi * 2, clamp(w.pace / 1.1, 0.25, 1.6)
    put(o, 8, 0.27, 0.92 + 0.03 * k, -0.06 - 0.2 * k * sin(p))
    put(o, 11, -0.27, 0.92 + 0.03 * k, -0.06 + 0.2 * k * sin(p))
    o[1], o[3] = 0.03 + 0.03 * k, -0.08 * k * sin(p)
end }
ACTS.Run = { nil, function(_, o, w)
    local p = w.phase * math.pi * 2
    put(o, 8, 0.24, 1.14 + 0.08 * sin(p), -0.14 - 0.24 * sin(p))
    put(o, 11, -0.24, 1.14 - 0.08 * sin(p), -0.14 + 0.24 * sin(p))
    o[1], o[3], o[4] = 0.24, -0.16 * sin(p), -0.1
end }
local function hold(y: number, z: number, wide: number, lean: number): any
    return function(_, o)
        put(o, 8, wide, y, z)
        put(o, 11, -wide, y, z)
        o[1] = lean
    end
end
ACTS.Carry = { "Crate", hold(1.06, -0.34, 0.25, -0.05) }
ACTS.Roll = { "Drum", hold(1.04, -0.32, 0.2, -0.06) }
ACTS.Push = { "Cart", hold(1.02, -0.4, 0.24, 0.16) }
ACTS.Haul = { "Coil", hold(1.24, -0.2, 0.12, 0.14) }
ACTS.Bring = { "Bag", hold(0.94, -0.06, 0.27, 0.05) }
local LADEN = { Carry = true, Roll = true, Push = true, Haul = true, Bring = true } -- keeps what it holds while it walks
C.acts = ACTS

function C.new(parent: Instance, home: CFrame): any
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "HangarCrew", parent
    return setmetatable({ folder = folder, home = home, list = {}, parts = {}, frames = {}, clock = 0, tick = 0, most = 99 }, C)
end
-- The shapes are only there while the bay is open.
function C:wake()
    local list = {}
    for name in Body.trades do table.insert(list, name) end
    table.sort(list)
    Body.prepare(list)
    if Body.failed == "no engine" then self:all() end
end
function C:rest()
    for _, w in self.list do
        w.body:forget()
        w.drawn = nil
    end
    Body.release()
end
-- rank: who leaves first when the device cannot draw everybody (small numbers stay). Without one, the order of arrival.
function C:add(trade: string, at: Vector3, yaw: number, act: string, rank: number?): any
    local n = #self.list + 1
    local w: any = { n = n, rank = rank or n, trade = trade, at = at, yaw = yaw, face = yaw, act = act, after = act, pace = 0, phase = n * 0.37 % 1, seed = n * 2.39, rate = 0.86 + 0.07 * (n * 5 % 5), mix = {}, late = 0, hold = 0, held = {}, path = nil,
        body = Body.new(trade, self.folder), scale = Body.scale * Body.trades[trade][8] }
    self.list[n] = w
    return w
end
-- Walks along points at speed (studs a second), then does `act` looking along yaw. A lift is only a point above another.
function C:go(w: any, points: { Vector3 }, speed: number, act: string, yaw: number)
    w.path, w.leg, w.speed, w.after, w.face, w.touch = points, 1, speed, act, yaw, nil
end
function C:stand(w: any, at: Vector3, yaw: number, act: string)
    w.path, w.at, w.face, w.after, w.act = nil, at, yaw, act, act
end
function C:busy(w: any): boolean
    return w.path ~= nil
end
-- Where to stand so that the tool of this act ends at `touch`; out: the way the metal looks.
function C.spot(touch: Vector3, out: Vector3, deck: number, act: string): (Vector3, number)
    local a = ACTS[act]
    local tool = a and a[1] and PROPS[a[1]] or nil
    local reach = if tool then tool.reach else 0.05
    -- low or high work: closer, so that the arm is long enough
    local arm, drop = ((R.ForeR - R.ArmR).Magnitude + (R.HandR - R.ForeR).Magnitude + reach) * 0.86, (touch.Y - deck) / Body.scale - R.ArmR.Y + 0.05
    local far = math.min(0.44 + reach, math.max(0.3 + reach * 0.5, math.sqrt(math.max(0, arm * arm - drop * drop)))) * Body.scale
    local flat = V(out.X, 0, out.Z)
    flat = if flat.Magnitude > 0.05 then flat.Unit else V(0, 0, 1)
    local at = touch + flat * far
    return V(at.X, deck, at.Z), math.atan2(flat.X, flat.Z)
end

-- ---- bones ---------------------------------------------------------------------------------------------------------------------------------------
local ZERO = V(0, 0, 0)
local function turn(way: Vector3, pole: Vector3): CFrame
    return CFrame.lookAt(ZERO, way, pole)
end
local REST = {}
for _, s in { "L", "R" } do
    REST["Arm" .. s] = turn(R["Fore" .. s] - R["Arm" .. s], V(0, 0, 1)):Inverse()
    REST["Fore" .. s] = turn(R["Hand" .. s] - R["Fore" .. s], V(0, 0, 1)):Inverse()
    REST["Leg" .. s] = turn(R["Shin" .. s] - R["Leg" .. s], V(0, 0, -1)):Inverse()
    REST["Shin" .. s] = turn(R["Foot" .. s] - R["Shin" .. s], V(0, 0, -1)):Inverse()
end
local ARM_A, ARM_B = (R.ForeR - R.ArmR).Magnitude, (R.HandR - R.ForeR).Magnitude
local LEG_A, LEG_B = (R.ShinR - R.LegR).Magnitude, (R.FootR - R.ShinR).Magnitude
C.lengths = { ARM_A, ARM_B, LEG_A, LEG_B }
-- two bones from `from` to `to`; the joint between them goes towards `pole`. Returns the joint and where the end really is.
local function bend(from: Vector3, to: Vector3, a: number, b: number, pole: Vector3): (Vector3, Vector3, Vector3)
    local d = to - from
    local far = d.Magnitude
    local way = if far > 1e-4 then d / far else V(0, -1, 0)
    far = clamp(far, math.abs(a - b) + 0.02, (a + b) * 0.999)
    local side = pole - way * way:Dot(pole)
    side = if side.Magnitude > 1e-3 then side.Unit else V(way.Y, way.Z, way.X)
    local along = (a * a - b * b + far * far) / (2 * far)
    return from + way * along + side * math.sqrt(math.max(0, a * a - along * along)), from + way * far, side
end

local now = table.create(17, 0)
-- One person at this moment: fills pose with joint frames in metres seen from between the feet. Returns the grip of the right and left hand.
local function shape(w: any, t: number, dt: number, pose: { [string]: CFrame }): (CFrame, CFrame)
    for i = 1, 17 do now[i] = 0 end
    put(now, 8, 0.29, 0.9, -0.05)
    put(now, 11, -0.29, 0.9, -0.05)
    stance(now, 0.12, 0.02, -0.12, -0.02)
    local act = ACTS[w.act] or ACTS.Idle
    act[2](t, now, w)
    now[1] += sin(t * 1.6) * 0.012
    local mix = w.mix
    local k = if #mix == 0 then 1 else 1 - math.exp(-7.5 * dt)
    local quick = if w.pace > 0.05 then math.min(1, k * 2.2) else k -- swinging arms must not lag behind the legs
    for i = 1, 17 do mix[i] = (mix[i] or 0) + (now[i] - (mix[i] or 0)) * (if #mix < 17 then 1 elseif i >= 8 and i <= 13 then quick elseif i == 6 or i > 13 then k * 0.6 else k) end
    -- ---- feet first: what stands on the floor stays there
    local v = w.pace / w.scale
    w.stepping = (w.stepping or 0) + ((if v > 0.06 then 1 else 0) - (w.stepping or 0)) * (1 - math.exp(-9 * dt))
    local long, duty = clamp(0.62 + 0.38 * v, 0.5, 2.4), if v > 2.6 then 0.44 else 0.62
    w.phase = (w.phase + v * dt / long) % 1
    local feet, high = {}, 9
    for i, s in { "R", "L" } do
        local x, z = mix[12 + i * 2], mix[13 + i * 2]
        local f = (w.phase + (if i == 1 then 0 else 0.5)) % 1
        local y, pitch = 0, 0
        local fz
        if f < duty then
            fz = long * (f - duty / 2)
            pitch = if f < 0.1 then 0.28 * (1 - f / 0.1) elseif f > duty - 0.2 then -0.5 * ((f - duty + 0.2) / 0.2) else 0
            y = if pitch < 0 then -pitch * 0.13 else pitch * 0.05
        else
            local u = (f - duty) / (1 - duty)
            fz = long * duty * (0.5 - smooth(u))
            y = sin(math.pi * u) * (if v > 2.6 then 0.24 else 0.09) + 0.065 * (1 - u)
            pitch = -0.5 * (1 - u) + 0.28 * u
        end
        local m = w.stepping
        x, z, y, pitch = x + ((if i == 1 then 0.09 else -0.09) - x) * m, z + (fz - z) * m, y * m, pitch * m
        if mix[6] > 0.3 and i == 1 and m < 0.1 then y, pitch = 0.05, -0.9 end -- kneeling: up on the toes behind
        local ankle = V(x, R.FootR.Y + y, z)
        feet[s] = { ankle, pitch }
        local reach = (LEG_A + LEG_B) * 0.995
        local hx = x - (if i == 1 then R.LegR.X else -R.LegR.X)
        high = math.min(high, ankle.Y + math.sqrt(math.max(0.05, reach * reach - hx * hx - (z + 0.02) ^ 2)))
    end
    local hipY = math.min(R.Hip.Y - mix[6], high + (R.Hip.Y - R.LegR.Y) + 0.0)
    local hips = F(mix[7], hipY, 0) * A(-mix[1] * 0.35, mix[3] * 0.35, mix[2] * 0.4)
    local chest = hips * F(R.Chest - R.Hip) * A(-mix[1] * 0.65, mix[3] * 0.65, mix[2] * 0.6)
    local head = chest * F(R.Head - R.Chest) * A(-mix[4], mix[5], 0)
    pose.Hip, pose.Chest, pose.Head = hips, chest, head
    for i, s in { "R", "L" } do
        local side = if i == 1 then 1 else -1
        local hip = hips * (R["Leg" .. s] - R.Hip)
        local foot = feet[s]
        local knee, ankle, pole = bend(hip, foot[1], LEG_A, LEG_B, V(side * 0.12, 0.1, -1))
        pose["Leg" .. s] = F(hip) * turn(knee - hip, pole) * REST["Leg" .. s]
        pose["Shin" .. s] = F(knee) * turn(ankle - knee, pole) * REST["Shin" .. s]
        pose["Foot" .. s] = F(ankle) * A(foot[2], -side * 0.12, 0)
    end
    -- ---- hands: where the act wants them, or with the tool on the metal
    local tool = act[1] and PROPS[act[1]]
    local touch = nil
    w.hold += ((if w.touch and act[3] and not w.path then 1 else 0) - w.hold) * (1 - math.exp(-5 * dt))
    if w.touch and w.hold > 0.01 then
        local a = act[3]
        local n = t * (if w.act == "Wrench" or w.act == "Kneel" then 2.6 else 1.3)
        touch = A(0, -w.yaw, 0) * ((w.touch - w.at) / w.scale) + V(a * sin(n), a * 0.6 * cos(n * 0.83), 0)
    end
    local gripR, gripL
    for i, s in { "R", "L" } do
        local side = if i == 1 then 1 else -1
        local shoulder = chest * (R["Arm" .. s] - R.Chest)
        local at = 5 + i * 3
        local want = chest * (V(mix[at], mix[at + 1], mix[at + 2]) - R.Chest)
        local aim = nil
        if touch then
            local way = touch - shoulder
            local dir = if way.Magnitude > 0.05 then way.Unit else V(0, 0, -1)
            aim = dir
            local grip = if i == 1 then touch - dir * (if tool then tool.reach else 0.05) else touch - dir * ((if tool then tool.reach else 0.05) + 0.02) + V(-0.1, -0.09, 0.02)
            if i == 1 or not (w.act == "Wipe" or w.act == "Inspect") then want = want:Lerp(grip, smooth(w.hold)) end
        end
        local elbow, hand, pole = bend(shoulder, want, ARM_A, ARM_B, V(side * 0.55, -0.7, 0.45))
        pose["Arm" .. s] = F(shoulder) * turn(elbow - shoulder, pole) * REST["Arm" .. s]
        local fore = F(elbow) * turn(hand - elbow, pole) * REST["Fore" .. s]
        pose["Fore" .. s] = fore
        pose["Hand" .. s] = F(hand) * fore.Rotation
        local dir = (hand - elbow).Unit
        if aim and w.hold > 0.02 then dir = dir:Lerp(if i == 1 and (touch - hand).Magnitude > 0.03 then (touch - hand).Unit else aim, smooth(w.hold)) end
        local grip = CFrame.lookAt(hand + dir * 0.06, hand + dir, V(0, 1, 0.01))
        if i == 1 then gripR = grip else gripL = grip end
    end
    if touch and tool then w.short = (touch - (gripR * V(0, 0, -(tool.reach - 0.06)))).Magnitude * w.scale end -- how far the tool is from its work, in studs
    return gripR, gripL
end
C.shape = shape

-- The pieces of a prop, made when somebody first needs them.
local function pieces(self: any, w: any, name: string): any
    local mine = w.held[name]
    if not mine then
        local kind = PROPS[name]
        mine = { kind = kind, parts = {} }
        for copy = 1, if kind.both then 2 else 1 do
            for _, d in kind.list do
                local p = Instance.new("Part")
                if d[5] then p.Shape = Enum.PartType.Cylinder end
                p.Size, p.Color, p.Material, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = d[1] * w.scale, d[3], d[4] or M.SmoothPlastic, true, false, false, false, false
                p.CFrame, p.Parent = F(0, -500, 0), self.folder
                table.insert(mine.parts, { p, F(d[2].Position * w.scale) * d[2].Rotation, copy })
            end
        end
        w.held[name] = mine
    end
    return mine
end
-- Bodies and props come one by one, when somebody is first seen with them, and stay. Where parts are counted (a test without an engine) all of them come at once,
-- so that a round more never means a part more.
function C:all()
    for _, w in self.list do
        w.body:level(1)
        for name in PROPS do pieces(self, w, name) end
    end
end
local FAR = F(0, -500, 0)
local function away(self: any, mine: any)
    for _, p in mine.parts do
        table.insert(self.parts, p[1])
        table.insert(self.frames, FAR)
    end
end

local pose: { [string]: CFrame } = {}
-- eye: where the lens is, look: where it looks (both in the world). Who is far away or behind it moves less often; nobody sees the difference.
function C:step(dt: number, eye: Vector3?, look: Vector3?)
    self.clock += dt
    self.tick += 1
    local parts, frames = self.parts, self.frames
    table.clear(parts)
    table.clear(frames)
    local home = self.home
    self.seen = 0
    for _, w in self.list do
        if w.path then
            local goal = w.path[w.leg]
            local d = goal - w.at
            local far = d.Magnitude
            local flat = V(d.X, 0, d.Z)
            local riding = flat.Magnitude < 0.05 and far > 0.05 -- the lift carries, the legs stand
            local last = w.leg == #w.path
            local want = if riding then 5 else w.speed * (if last then clamp(far / 0.6 + 0.2, 0.2, 1) else 1)
            w.pace += (want - w.pace) * (1 - math.exp(-5 * dt))
            local go = w.pace * dt
            if flat.Magnitude > 0.05 then
                local yaw = math.atan2(-flat.X, -flat.Z)
                w.yaw += clamp(wrap(yaw - w.yaw), -7 * dt, 7 * dt)
                w.act = if LADEN[w.after] then w.after elseif w.speed > 1.6 then "Run" else "Walk"
            else
                w.act = "Idle"
            end
            if far <= go + 0.02 then
                w.at = goal
                w.leg += 1
                if w.leg > #w.path then w.path, w.act = nil, w.after end
            else
                w.at += d.Unit * go
            end
            if riding then w.still = true else w.still = false end
        else
            w.pace = math.max(0, w.pace - 6 * dt)
            if w.face then w.yaw += clamp(wrap(w.face - w.yaw), -5 * dt, 5 * dt) end
            if w.act ~= w.after and w.after then w.act = w.after end
        end
        w.late += dt
        if w.rank > self.most then
            if not w.gone then
                w.gone = true
                w.body:hide()
                for _, mine in w.held do away(self, mine) end
            end
            continue
        end
        w.gone = false
        local base = home * F(w.at) * A(0, w.yaw, 0)
        local far, behind = 0, false
        if eye then
            local d = base.Position - eye
            far = d.Magnitude
            behind = look ~= nil and far > 4 and d:Dot(look) < 0.2 * far
        end
        local every = if behind then 8 elseif far > 46 then 4 elseif far > 20 then 2 else 1
        if w.drawn and (self.tick + w.n) % every ~= 0 then continue end
        if not w.body:level(if far < 11 and not behind then 0 else 1) then continue end
        w.drawn = true
        local mine = w.body.shown
        if mine and mine.told ~= w.act then -- what this one is doing, for whoever looks at the bay from outside
            mine.told = w.act
            mine.part:SetAttribute("Act", w.act)
        end
        self.seen += 1
        local late = math.min(w.late, 0.2)
        w.late = 0
        local pace = w.pace
        if w.still then w.pace = 0 end
        local gripR, gripL = shape(w, self.clock * w.rate + w.seed, late, pose)
        w.pace = pace
        local k = w.scale
        for j, cf in pose do pose[j] = F(cf.Position * k) * cf.Rotation end
        w.body:show(base, pose, parts, frames)
        -- what is in the hands
        local act = ACTS[w.act]
        local name = act and act[1]
        for other, mine in w.held do
            if other ~= name and mine.on then
                mine.on = false
                away(self, mine)
            end
        end
        if name then
            local mine = pieces(self, w, name)
            mine.on = true
            local kind = mine.kind
            local first = if kind.left then gripL else gripR
            if kind.front then first = F((gripR.Position + gripL.Position) / 2) * A(0, 0, 0) end
            local one = base * (F(first.Position * k) * first.Rotation)
            local two = if kind.both then base * (F(gripL.Position * k) * gripL.Rotation) else one
            for _, p in mine.parts do
                table.insert(parts, p[1])
                table.insert(frames, (if p[3] == 2 then two else one) * p[2])
            end
            w.tip = one * F(0, 0, -(kind.reach - 0.06) * k)
        end
    end
    if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end
function C:Destroy()
    self.folder:Destroy()
end
return C
