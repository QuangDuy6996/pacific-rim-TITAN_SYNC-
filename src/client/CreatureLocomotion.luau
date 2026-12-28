--!strict
-- The body of a four-legged foe over the feet that HeavyLocomotion plans. Arms that carry weight, a back that bends so the
-- shoulders stay over the hands, a tail that arrives late, wings that fold and open. Used through a style's solve and tick.
local Loco = require(script.Parent.HeavyLocomotion) :: any
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local spring, smooth, yawed, sole, basis = Loco.spring, Loco.smooth, Loco.yawed, Loco.sole, Loco.basis
local TAU = math.pi * 2
local C = {}

local function clamp(x: number, a: number, b: number): number
    return if x < a then a elseif x > b then b else x
end
local function lerp(a: number, b: number, t: number): number
    return a + (b - a) * t
end

-- Slow parts of the body. input.fly: wings open and off the ground. input.high: how high, in studs.
function C.tick(self: any, h: number, input: any)
    local s = self.style
    local front, hind, fw, hw, fl, fr, fz = 0, 0, 0, 0, 0, 0, 0
    for _, q in ipairs(self.limbs) do
        if q.front then
            front += q.pos.Y
            fw += 1
            fz += q.spot.Z / 2
            if q.side < 0 then fl += q.load else fr += q.load end
        else
            hind += q.pos.Y
            fz -= q.spot.Z / 2
            hw += 1
        end
    end
    local slope = math.atan2(front / fw - hind / hw, math.max(1, math.abs(fz)))
    spring(self.nose, slope, 1.5, 0.9, h)
    spring(self.haunch, (fr - fl) * s.shoulderRoll, 1.7, 0.62, h) -- the shoulder over the carrying arm stays up, the other one drops
    self.fly = clamp(self.fly + (if input.fly then h / s.rise else -h / (s.rise * 0.9)), 0, 1)
    spring(self.high, if input.fly then (input.high or 16) * smooth(self.fly) else 0, 0.55, 1, h)
    if not input.fly and self.high.x < 0.05 then
        self.high.x = math.max(0, self.high.x)
    end
    self.beat = ((self.beat or 0) + h * lerp(1.15, 0.85, smooth(self.fly))) % 1
    self.crawl = (self.crawl or 0) + h * lerp(0.35, 1.1, clamp(self.vel.Magnitude / s.fast, 0, 1)) -- phase of the tail's wave
    self.tailTurn = self.tailTurn or {}
    for i = 1, 4 do -- each piece follows the one before it, later
        local t = self.tailTurn[i] or { x = 0, v = 0 }
        self.tailTurn[i] = t
        spring(t, if i == 1 then clamp(-self.turn * 0.4, -0.5, 0.5) else self.tailTurn[i - 1].x, 1.5, 0.6, h)
    end
end

function C.solve(self: any): any
    local s, rest, pose, limbs, leg = self.style, self.rest, self.pose, self.limbs, self.leg
    local ch = self:channels()
    local side = if ch.side == "L" then -1 else 1
    local gait = if self.walking then self.gait else 0
    local still = 1 - gait
    local air = smooth(self.high.x / 6)
    local breath = math.sin(self.sway * 1.5) * (0.35 + 0.65 * still)
    local hip, chest = ch.hip, ch.chest
    local guard = self.guard * (1 - ch.hold)
    local flap = math.sin(self.beat * TAU)
    local wide = clamp(smooth(self.fly) + ch.wing[1], 0, 1)

    local bob = if self.walking then -math.cos(TAU * 2 * (self.phase - 0.06)) * s.bob * leg * gait else 0
    local drop = s.crouch * leg + hip[3] * leg + 0.1 * leg * guard - self.thud.x - bob - breath * 0.006 * leg
    -- a crouch before the leap, a heave of the body against every beat of the wings
    local up = self.high.x - flap * 0.05 * leg * air
    drop += math.sin(math.pi * smooth(self.fly)) * 0.22 * leg * (1 - air)
    local low = yawed(self.yaw, V(self.hipX.x * 0.6 * (1 - air) + hip[4] * side * leg, 0, self.hipZ.x - hip[2] * leg))
    local lean = self.pitch.x * 0.6 + self.hitP.x * 0.3 - air * 0.16
    local yaw = self.facing + self.swing * s.hipYaw + hip[1] * side
    local torsoYaw = self.facing + self.twist.x + self.counter.x + chest[1] * side + self.hitY.x
    local rise = self.nose.x + chest[2] + (if self.walking then math.cos(TAU * 2 * (self.phase + s.pitchPhase)) * s.pitchWave * gait else 0) - guard * 0.06

    local function chain(from: string, name: string, turn: CFrame): CFrame
        local parent = pose[from]
        local cf = turn + parent * (rest[name] - rest[from])
        pose[name] = cf
        return cf
    end
    -- hands that a move lifts off the ground: out, up, forward (arm lengths), pitch
    for _, q in ipairs(limbs) do
        q.lifted = false
        q.paw = nil
        if q.front then
            q.lifted = wide > 0.0005
            local p = if q.side == side then ch.pawN else ch.pawF
            if p[2] > 0.004 or math.abs(p[1]) + math.abs(p[3]) > 0.01 then
                q.paw, q.lifted = p, true
            end
        end
    end
    local function target(q: any): (CFrame, CFrame)
        local foot, flat = sole(self, q, q.tip)
        if q.paw then
            local p, long = q.paw, q.a + q.b
            local home = self.at + yawed(self.yaw, q.spot) -- a blow is aimed from the body, not from where the hand last stood
            local k = smooth(p[2] / 0.12)
            foot = F((home + V(0, q.pos.Y, 0) - q.pos) * k + yawed(self.yaw, V(q.side * p[1], p[2], -p[3])) * long) * foot * A(p[4], 0, 0)
        end
        return foot, flat
    end
    -- the back tips until both hands reach the ground; the hips sink until both feet do
    local goals, flats = {}, {}
    for i, q in ipairs(limbs) do
        goals[i], flats[i] = target(q)
    end
    local torsoTurn, pelvis
    local sink, dip = 0, 0
    for _ = 1, 6 do
        local tip = rise - dip
        local pelvisTurn = A(0, yaw, 0) * A(lean * 0.5 + tip * s.pelvisShare, 0, self.roll.x + self.hitR.x * 0.3 - self.haunch.x * 0.35)
        torsoTurn = A(0, torsoYaw, 0) * A(lean + tip, 0, -self.haunch.x + self.hitR.x + chest[3] * side)
        pelvis = F(self.at + low + V(0, self.floor.x + rest.Pelvis.Y - drop - sink + up, 0) + yawed(self.yaw, V(0, 0, rest.Pelvis.Z))) * pelvisTurn
        pose.Pelvis = pelvis
        local pr = pelvis.Rotation
        local last = "Pelvis"
        if rest.Spine then chain(last, "Spine", pr:Lerp(torsoTurn, 0.3)) last = "Spine" end
        if rest.Waist then chain(last, "Waist", pr:Lerp(torsoTurn, if rest.Spine then 0.65 else 0.5)) last = "Waist" end
        chain(last, "Torso", torsoTurn)
        if air > 0.05 then break end
        local more, bow = 0, 0
        for i, q in ipairs(limbs) do
            if not q.lifted then
                local root = (if q.front then pose.Torso else pelvis) * q.rootOff
                local gap = goals[i] * q.ankle - root
                local far = (q.a + q.b) * (if q.front then 0.985 else 0.99)
                local room = math.sqrt(math.max(1, far * far - gap.X * gap.X - gap.Z * gap.Z))
                local need = -gap.Y - room
                if q.front then bow = math.max(bow, need) else more = math.max(more, need) end
            end
        end
        if more < 0.01 and bow < 0.01 then break end
        sink += math.max(0, more)
        dip += math.max(0, bow) / s.lever / leg * 1.1
    end

    -- the head stays with the prey while the shoulders roll
    local headTurn = A(0, self.yaw + self.headYaw.x + ch.head[1] * side, 0) * A(self.headPitch.x * 0.6 + rise * 0.35 + ch.head[2], 0, self.hitR.x * 0.4)
    if rest.Neck then
        chain("Torso", "Neck", torsoTurn:Lerp(headTurn, 0.35))
        if rest.Neck2 then chain("Neck", "Neck2", torsoTurn:Lerp(headTurn, 0.7)) end
        chain(if rest.Neck2 then "Neck2" else "Neck", "Head", headTurn)
    end
    if rest.Jaw then
        chain("Head", "Jaw", headTurn * A(-(0.05 + 0.03 * breath + ch.jaw[1]), 0, 0))
    end

    for i, q in ipairs(limbs) do
        local parent = if q.front then pose.Torso else pelvis
        local foot, flat = goals[i], flats[i]
        q.shown = q.tip
        if q.front then
            pose[(if q.side < 0 then "Shoulder_L" else "Shoulder_R")] = parent.Rotation + parent * (rest[if q.side < 0 then "Shoulder_L" else "Shoulder_R"] - rest.Torso)
        end
        local root = parent * q.rootOff
        local ankle = foot * q.ankle
        if air > 0 and not q.front then -- in the air the legs trail behind
            ankle = ankle:Lerp(root + parent:VectorToWorldSpace(V(q.side * 0.12, -0.34, 0.72) * (q.a + q.b)) , air)
        end
        local line = ankle - root
        local d = clamp(line.Magnitude, math.abs(q.a - q.b) + 0.05, (q.a + q.b) * 0.998)
        local dir = line.Unit
        local bend: Vector3
        if q.bend then
            bend = parent.RightVector * q.side * q.bend[1] - parent.LookVector * q.bend[2] + parent.UpVector * (q.bend[3] or 0)
        else
            bend = (parent.LookVector + flat.LookVector) * -q.pole
        end
        bend -= dir * bend:Dot(dir)
        bend = if bend.Magnitude > 0.02 then bend.Unit else flat.LookVector
        local along = (q.a * q.a - q.b * q.b + d * d) / (2 * d)
        local knee = root + dir * along + bend * math.sqrt(math.max(0, q.a * q.a - along * along))
        local hinge = dir:Cross(bend) * -q.pole
        local turnA, turnB = (basis(root, knee - root, hinge) * q.undoA).Rotation, (basis(knee, ankle - knee, hinge) * q.undoB).Rotation
        local turnC = foot.Rotation
        if q.set then
            turnC = turnC * A(q.set[1], q.side * q.set[2], q.side * q.set[3])
        end
        if not q.front and air > 0 then
            turnC = turnC:Lerp(parent.Rotation * A(-1.1, 0, 0), air)
        end
        if q.front and s.wings and wide > 0 then -- spread: the pose the model was built in, beating from the shoulder
            local beat = (-flap * 0.42 - 0.05) * air + (1 - air) * 0.12
            local late = -math.sin((self.beat - 0.12) * TAU) * 0.3 * air
            local open = parent.Rotation * A(0, 0, q.side * beat)
            turnA = turnA:Lerp(open, wide)
            turnB = turnB:Lerp(open * A(0, 0, q.side * late), wide)
            turnC = turnC:Lerp(open * A(0, 0, q.side * late * 1.6), wide)
        end
        pose[q.root] = turnA + root
        pose[q.knee] = turnB + pose[q.root] * (rest[q.knee] - rest[q.root])
        pose[q.foot] = turnC + pose[q.knee] * (rest[q.foot] - rest[q.knee])
        q.held = foot.Rotation + pose[q.foot].Position -- the sole itself, without the set of a folded hand
        if q.toe then
            local t = if air > 0 then turnC else (if q.tip < 0 and not q.swing then flat.Rotation else turnC)
            pose[q.toe] = t + pose[q.foot] * (rest[q.toe] - rest[q.foot])
        end
        if q.front then
            local k = if q.side < 0 then "_L" else "_R"
            -- fingers: flat under load, a claw when the hand flies, closed in a grip
            local curl = if q.paw then clamp(q.paw[2] * 2.5, 0, 1) * 0.55 elseif q.swing then 0.35 * math.sin(math.pi * clamp(q.u, 0, 1)) else 0
            for _, name in ipairs({ "Index", "Middle", "Ring", "Thumb" }) do
                local turn, from = turnC, if q.side < 0 then "Hand_L" else "Hand_R"
                for n = 1, 3 do
                    local j = name .. n .. k
                    if not rest[j] then break end
                    turn = turn * A(-curl * (if name == "Thumb" then -0.4 else 1), 0, 0)
                    pose[j] = turn + pose[from] * (rest[j] - rest[from])
                    from = j
                end
            end
            if s.wings then -- the long finger lies along the flank when folded
                local from = q.foot
                for n, name in ipairs({ "WingA", "WingB", "WingC" }) do
                    local j = name .. k
                    local fold = s.wings[n]
                    local closed = parent.Rotation * A(fold[1], q.side * fold[2], q.side * fold[3])
                    local tipLate = -math.sin((self.beat - 0.16 - 0.05 * n) * TAU) * (0.3 + 0.12 * n) * air
                    local open = parent.Rotation * A(0, 0, q.side * tipLate)
                    pose[j] = closed:Lerp(open, wide) + pose[from] * (rest[j] - rest[from])
                    from = j
                end
            end
        end
    end

    if rest.Tail1 then
        local turn = pelvis.Rotation:Lerp(A(0, yaw, 0), 0.5)
        local from = "Pelvis"
        local act = self.action
        for i = 1, 4 do
            local yawAt = self.tailTurn[i].x * 0.4 + math.sin(self.crawl * TAU - i * 0.85) * lerp(0.07, 0.13, gait) * (0.6 + 0.2 * i)
            local pitch = math.sin(self.crawl * TAU * 0.5 - i * 0.7) * 0.03 - air * 0.05
            if act and act.move.tail then -- the blow runs from the root to the tip
                local out = { 0, 0 }
                Loco.read(act.move.tail, act.t - (i - 1) * (act.move.lag or 0.08), out)
                yawAt = lerp(yawAt, 0, ch.hold) + out[1] * side * ch.hold
                pitch += out[2] * ch.hold
            end
            turn = turn * A(-pitch, yawAt, 0)
            pose["Tail" .. i] = turn + pose[from] * (rest["Tail" .. i] - rest[from])
            from = "Tail" .. i
        end
    end
    return pose
end
return C
