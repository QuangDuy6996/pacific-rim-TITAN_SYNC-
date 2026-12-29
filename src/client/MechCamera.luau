--!strict
-- The camera of a fight between bodies as tall as houses. It is heavy itself: it arrives late, but the point the pilot aims at never moves by a shake.
-- step() returns the picture and the aim apart. ray(from, to) returns how much of the way is free (0..1), or nil.
local C = {}
C.__index = C
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
C.modes = { "Shoulder", "Low", "Wide", "Fight" }
local M = { -- right, up, back in heights of the body; where it looks: right, up, ahead; opening
    Shoulder = { 0.42, 0.98, 1.05, 0.12, 0.72, -1.4, 58 }, Low = { 0.5, 0.2, 0.95, 0.05, 0.72, -0.9, 66 },
    Wide = { 0.5, 1.15, 2.3, 0, 0.45, -0.8, 54 }, Fight = { 0.75, 0.8, 1.5, 0, 0.6, -1, 56 },
} :: { [string]: { number } }

local function follow(s: any, goal: number, hertz: number, h: number): number -- never overshoots: a picture that swings makes ill
    local w = 6.28 * hertz
    local x, e = s.x - goal, math.exp(-w * h)
    local v = s.v
    s.x = goal + (x + (v + w * x) * h) * e
    s.v = (v - w * (v + w * x) * h) * e
    return s.x
end
local function wrap(a: number): number
    return (a + math.pi) % (2 * math.pi) - math.pi
end
-- options: shake 0..1, lock 0..1 (how much the camera helps to keep the foe in the picture), kick 0..1, less: reduced effects (no shake, no kick, no roll)
function C.new(options: any?): any
    local o = options or {}
    local function s(): any return { x = 0, v = 0 } end
    return setmetatable({ mode = "Shoulder", options = { shake = o.shake or 0.6, lock = o.lock or 0.5, kick = o.kick or 0.6, less = o.less == true },
        at = { s(), s(), s() }, yaw = s(), far = s(), fov = s(), push = s(), free = 1, turn = 0, tip = 0, shake = 0, clock = 0, fresh = true }, C)
end
-- The pilot's own view, radians. It always wins: the lock lets go for a while.
function C:look(yaw: number, pitch: number)
    self.turn = math.clamp(self.turn + yaw, -2.6, 2.6)
    self.tip = math.clamp(self.tip + pitch, -0.5, 0.45)
    self.own = 1.2
end
function C:bump(strength: number)
    if not self.options.less then
        self.shake = math.min(1.4, math.max(self.shake, strength * self.options.shake))
    end
end
function C:kick(strength: number) -- a blow of one's own: the picture goes a little closer and back
    if not self.options.less then
        self.push.v += strength * self.options.kick * 3
    end
end
-- body: { at, yaw, tall }, foe: { at, tall } or nil. danger: the pilot is being hit or must evade; no camera may take over then.
function C:step(dt: number, body: any, foe: any?, ray: any?, danger: boolean?): (CFrame, number, Vector3)
    local m = M[self.mode] or M.Shoulder
    local h = math.min(dt, 0.1)
    self.clock += h
    self.own = math.max(0, (self.own or 0) - h)
    local to = if foe then foe.at - body.at else nil
    local apart = if to then math.max(1, V(to.X, 0, to.Z).Magnitude) else 0
    local want = body.yaw
    if to and foe and self.own <= 0 and apart < body.tall * 6 then
        local aside = wrap(math.atan2(-to.X, -to.Z) - body.yaw)
        -- help fades for a foe behind the back or underfoot, where the direction would flip from one side to the other
        want += aside * math.clamp((2.3 - math.abs(aside)) / 1.1, 0, 1) * math.clamp(apart / body.tall, 0, 1) * self.options.lock * (if self.mode == "Fight" then 1 else 0.6)
    end
    if self.own <= 0 then
        self.turn *= math.exp(-1.6 * h)
        self.tip *= math.exp(-1.6 * h)
    end
    local back = m[3] * body.tall
    if to and foe and self.mode == "Fight" then
        back = math.clamp(back + (apart - body.tall) * 0.45 + (foe.tall - body.tall) * 0.6, body.tall * 1.2, body.tall * 3.2) -- both bodies stay in the picture
    end
    if self.fresh then
        self.fresh = false
        self.yaw.x, self.far.x, self.fov.x = want, back, m[7]
        for i, k in ipairs({ "X", "Y", "Z" }) do self.at[i].x = body.at[k] end
    end
    follow(self.yaw, self.yaw.x + wrap(want - self.yaw.x), if danger then 1.6 else 0.95, h)
    for i, k in ipairs({ "X", "Y", "Z" }) do
        follow(self.at[i], body.at[k], if i == 2 then 1.3 else 2.4, h)
    end
    follow(self.far, back, 0.8, h)
    follow(self.fov, m[7], 1, h)
    follow(self.push, 0, 2.2, h)
    local at = V(self.at[1].x, self.at[2].x, self.at[3].x)
    local turn = A(0, self.yaw.x + self.turn, 0) * A(self.tip, 0, 0)
    local eye = at + V(0, m[2] * body.tall, 0) + turn * V(m[1] * body.tall, 0, self.far.x)
    local aim = at + V(0, m[5] * body.tall, 0) + turn * V(m[4] * body.tall, 0, m[6] * body.tall)
    if eye.Y < at.Y + body.tall * 0.06 then eye = V(eye.X, at.Y + body.tall * 0.06, eye.Z) end
    if ray then
        local from = at + V(0, m[5] * body.tall, 0)
        local free = math.clamp((ray(from, eye) or 1) - 0.04, 0.22, 1)
        self.free += (free - self.free) * (if free < self.free then 1 else 1 - math.exp(-2.5 * h)) -- in at once, out slowly
        eye = from:Lerp(eye, self.free)
    end
    eye += (aim - eye).Unit * math.clamp(self.push.x, 0, 0.25) * body.tall
    local cf = CFrame.lookAt(eye, aim)
    self.shake *= math.exp(-6.5 * h)
    if self.shake > 0.01 and not self.options.less then
        local t, k = self.clock, self.shake * self.shake -- small ones vanish, great ones stay readable
        cf *= A(math.sin(t * 39) * k * 0.008, math.sin(t * 31 + 1) * k * 0.006, math.sin(t * 27 + 2) * k * 0.007)
    end
    return cf, self.fov.x, aim
end
return C
