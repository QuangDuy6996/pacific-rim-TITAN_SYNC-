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

-- what a body that lies rests on; the limbs, the neck and the tail find their own place on the ground
local REST_ON = { "Pelvis", "Waist", "Spine", "Torso", "Shoulder_L", "Shoulder_R", "Thigh_L", "Thigh_R" }
local ALL = { "Pelvis", "Waist", "Spine", "Torso", "Shoulder_L", "Shoulder_R", "UpperArm_L", "UpperArm_R", "Forearm_L", "Forearm_R", "Hand_L", "Hand_R", "Thigh_L", "Thigh_R", "Shin_L", "Shin_R", "Foot_L", "Foot_R" }
local CHAINS = {
    { "Neck", "Neck2", "Head", "Jaw" }, { "Tail1", "Tail2", "Tail3", "Tail4" }, { "Tail3", "Tail4" },
    { "UpperArm_L", "Forearm_L", "Hand_L" }, { "UpperArm_R", "Forearm_R", "Hand_R" }, { "Forearm_L", "Hand_L" }, { "Forearm_R", "Hand_R" },
    { "Thigh_L", "Shin_L", "Foot_L", "Toe_L" }, { "Thigh_R", "Shin_R", "Foot_R", "Toe_R" },
}
local HANGS = { "WingA", "WingB", "WingC", "Index1", "Index2", "Index3", "Middle1", "Middle2", "Middle3", "Ring1", "Ring2", "Ring3", "Thumb1", "Thumb2", "Thumb3" }
-- A chain of a lying body turns at its root until nothing of it is under the ground; the neck, the tail and the limbs of the upper side also sink down to it.
-- The angle is remembered and changes no faster than a limb falls, so nothing jumps when another part becomes the lowest one.
local function settle(self: any, pose: any, i: number, floor: number, k: number, under: string)
    local chain = CHAINS[i]
    local root = pose[chain[1]]
    if not root then return end
    local tail = string.match(chain[1], "_[LR]$")
    local along = pose.Pelvis.LookVector
    along = V(along.X, 0, along.Z).Unit
    local axis = if tail then along else along:Cross(V(0, 1, 0))
    local limit = if not tail then 0.8 elseif tail == under then 0.7 else 0.9
    local hangs = not tail or (tail ~= under and (i == 4 or i == 5 or i >= 8))
    local function turn(a: number)
        if a == 0 then return end
        local cf = F(root.Position) * CFrame.fromAxisAngle(axis, a) * F(-root.Position)
        for _, n in ipairs(chain) do if pose[n] then pose[n] = cf * pose[n] end end
        if tail and i <= 7 then
            for _, n in ipairs(HANGS) do
                local one = pose[n .. tail]
                if one then pose[n .. tail] = cf * one end
            end
        end
    end
    local was = (self.sag[i] or 0) * k
    turn(was)
    local gap, out = math.huge, 0
    for q, n in ipairs(chain) do
        if pose[n] and (q > 1 or tail) then
            local y = self:lowest(pose, { n }) - floor
            if y < gap then gap, out = y, axis:Cross(pose[n].Position - root.Position).Y end
        end
    end
    local far = math.max(math.abs(out), 0.3 * self.leg) * (if out < 0 then -1 else 1)
    local rate = 5.5 * (self.dt or 0.016)
    local more = clamp(-gap / far, -rate, rate)
    if gap > 0 and not hangs then -- only back towards how the motion has it
        more = if was * more < 0 then clamp(more, -math.abs(was), math.abs(was)) else 0
    end
    local now = clamp(was + more, -limit, limit)
    turn(now - was)
    self.sag[i] = now
end

-- Slow parts of the body. input.fly: wings open and off the ground. input.high: how high, in studs.
function C.tick(self: any, h: number, input: any)
    local s = self.style
    local act = self.action
    local free = act and act.move.hands
    if free and act.t >= free[1] and act.t < free[2] then -- both hands are off the ground while the body turns: they come down under the shoulders, wherever these are then
        for _, q in ipairs(self.limbs) do
            if q.front then
                local p = self.at + CFrame.Angles(0, self.yaw, 0) * q.spot
                local y, n = self.ground(p.X, p.Z)
                q.pos, q.facing, q.flat, q.swing, q.u, q.up, q.tip = V(p.X, y, p.Z), self.yaw, n, false, 0, 0, 0
            end
        end
    end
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
    -- A foreleg that is gone carries nothing: that shoulder hangs, and each time its turn to carry comes the body falls into the gap.
    local lost = self.missing
    local trip = 0
    if lost and next(lost) then
        for _, q in ipairs(self.limbs) do
            if q.front and lost[if q.side < 0 then "ArmL" else "ArmR"] then
                trip = math.max(trip, 0.35 + (if self.walking then q.load * self.gait else 0))
                if q.side < 0 then fl, fr = 0, 1 else fl, fr = 1, 0 end
            end
        end
    end
    self.trip = self.trip or { x = 0, v = 0 }
    spring(self.trip, trip, 2.1, 0.5, h)
    local slope = math.atan2(front / fw - hind / hw, math.max(1, math.abs(fz)))
    spring(self.nose, slope, 1.5, 0.9, h)
    spring(self.haunch, (fr - fl) * s.shoulderRoll, 1.7, 0.62, h) -- the shoulder over the carrying arm stays up, the other one drops
    self.fly = clamp(self.fly + (if input.fly then h / s.rise else -h / (s.rise * 0.9)), 0, 1)
    spring(self.high, if input.fly then (input.high or 16) * smooth(self.fly) else 0, 0.55, 1, h)
    if not input.fly and self.high.x < 0.05 then
        self.high.x = math.max(0, self.high.x)
    end
    self.beat = (self.beat + h * lerp(1.15, 0.85, smooth(self.fly))) % 1
    self.crawl = self.crawl + h * lerp(0.35, 1.1, clamp(self.vel.Magnitude / s.fast, 0, 1)) -- phase of the tail's wave
    for i = 1, 4 do -- each piece follows the one before it, later
        spring(self.tailTurn[i], if i == 1 then clamp(-self.turn * 0.4, -0.5, 0.5) else self.tailTurn[i - 1].x, 1.5, 0.6, h)
    end
end

-- The tail runs straight to the side of somebody and then round behind: each piece is laid along that line.
function C.wrap(self: any, pose: any, coil: any)
    local rest, root, mid = self.rest, pose.Tail1.Position, coil.at
    local function flat(v: Vector3): Vector3 return V(v.X, 0, v.Z) end
    local long, most = {}, 0
    for i = 1, 4 do
        local off = if i < 4 then rest["Tail" .. i + 1] - rest["Tail" .. i] else V(0, -0.1, 1) * (rest.Tail4 - rest.Tail3).Magnitude
        long[i] = off
        if i > 2 then most = math.max(most, off.Magnitude) end
    end
    local r = math.sqrt((most / 2) ^ 2 + coil.clear ^ 2) -- the middle of a piece still lies outside the body
    local to = flat(mid - root)
    local d = math.max(to.Magnitude, r + 0.5)
    local free = math.sqrt(d * d - r * r)
    local open = math.asin(r / d) * coil.turn
    local dir = CFrame.Angles(0, open, 0):VectorToWorldSpace(to.Unit)
    local touch = flat(root) + dir * free
    local arm = touch - flat(mid)
    local function at(s: number): Vector3
        local y = lerp(root.Y, mid.Y, clamp(s / free, 0, 1)) + math.max(0, s - free) * 0.1
        if s <= free then return flat(root) + dir * s + V(0, y, 0) end
        return flat(mid) + CFrame.Angles(0, -coil.turn * (s - free) / r, 0):VectorToWorldSpace(arm) + V(0, y, 0)
    end
    local s, from = 0, root
    for i = 1, 4 do
        local want = long[i].Magnitude
        local lo, hi = s, s + want * 1.7
        for _ = 1, 12 do -- so far along that the next joint is exactly one piece away
            local m = (lo + hi) / 2
            if (at(m) - from).Magnitude < want then lo = m else hi = m end
        end
        s = hi
        local name = "Tail" .. i
        local cf = pose[name]
        local is, wish = cf:VectorToWorldSpace(long[i]).Unit, (at(s) - from).Unit
        -- round the outside, never the short way through the body: the further along the tail, the further round
        local way = -coil.turn
        local yaw = ((math.atan2(wish.X, wish.Z) - math.atan2(is.X, is.Z)) * way + 0.6) % TAU - 0.6
        local lift = (math.asin(clamp(wish.Y, -1, 1)) - math.asin(clamp(is.Y, -1, 1))) * coil.w
        local across = A(0, way * yaw * coil.w, 0) * V(is.Z, 0, -is.X)
        cf = (CFrame.fromAxisAngle(if across.Magnitude > 1e-3 then -across.Unit else V(1, 0, 0), lift) * A(0, way * yaw * coil.w, 0) * cf.Rotation) + cf.Position
        pose[name] = cf
        if i < 4 then
            local nextAt = cf * long[i]
            pose["Tail" .. i + 1] = pose["Tail" .. i + 1].Rotation + nextAt
            from = nextAt
        end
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
    local lay = ch.lay
    local down = clamp(lay[3], 0, 1) -- the ground has the weight, the limbs hang on the body
    local guard = self.guard * (1 - ch.hold)
    local flap = math.sin(self.beat * TAU)
    local wide = clamp(smooth(self.fly) + ch.wing[1], 0, 1)

    local bob = if self.walking then -math.cos(TAU * 2 * (self.phase - 0.06)) * s.bob * leg * gait else 0
    local trip = if self.trip then self.trip.x else 0
    local drop = 0.07 * trip * leg * (1 - down) + s.crouch * leg + hip[3] * leg + 0.1 * leg * guard - self.thud.x - bob - breath * 0.006 * leg
    -- a crouch before the leap, a heave of the body against every beat of the wings
    local up = self.high.x - flap * 0.05 * leg * air
    drop += math.sin(math.pi * smooth(self.fly)) * 0.22 * leg * (1 - air)
    local low = yawed(self.yaw, V(self.hipX.x * 0.6 * (1 - air) + hip[4] * side * leg, 0, self.hipZ.x - hip[2] * leg))
    local lean = self.pitch.x * 0.6 + self.hitP.x * 0.3 - air * 0.16
    local yaw = self.facing + self.swing * s.hipYaw + hip[1] * side
    local torsoYaw = self.facing + self.twist.x + self.counter.x + chest[1] * side + self.hitY.x
    local rise = self.nose.x + chest[2] + (if self.walking then math.cos(TAU * 2 * (self.phase + s.pitchPhase)) * s.pitchWave * gait else 0) - guard * 0.06 - trip * 0.11 * (1 - down)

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
            local grip = self.grips[if q.side < 0 then "L" else "R"]
            if grip and grip.w > 0.002 then q.lifted = true end
            if self.missing and self.missing[if q.side < 0 then "ArmL" else "ArmR"] then -- the stump is held close and jerks with the steps
                q.paw, q.lifted = { 0.04, 0.4 + 0.1 * trip * math.sin(self.phase * TAU), 0.2, 0 }, true
            end
        end
    end
    local under = if lay[2] * side < 0 then 1 else -1 -- the side it lies on
    local lies = smooth(down)
    local function target(q: any): (CFrame, CFrame)
        local foot, flat = sole(self, q, q.tip)
        if q.paw then
            local p, long = q.paw, q.a + q.b
            local home = self.at + yawed(self.yaw, q.spot) -- a blow is aimed from the body, not from where the hand last stood
            local k = math.max(smooth(p[2] / 0.12), down)
            local go = (home + V(0, q.pos.Y, 0) - q.pos) * k + yawed(self.yaw, V(q.side * p[1], p[2], -p[3])) * long
            if lies > 0 then -- the lower arm folded before the breast, the upper one over it with the hand on the ground
                local r, low = rest[q.root], q.side == under
                local to = V(under * math.abs(r.X) * (if low then 0.55 else 1), r.Y - (if low then 0.42 else 0.74) * long + p[2] * 0.4 * long, r.Z - ((if low then 0.3 else 0.12) + p[3] * 0.5) * long)
                go = go:Lerp(self.at + yawed(self.yaw, to) + V(0, self.floor.x, 0) - foot.Position, lies)
            end
            foot = F(go) * foot * A(p[4], 0, 0)
        elseif down > 0 then
            local g = if q.front then nil elseif q.side == side then ch.legN else ch.legF
            local home = self.at + yawed(self.yaw, q.spot)
            foot = F((home + V(0, q.pos.Y, 0) - q.pos) * down + (if g then yawed(self.yaw, V(q.side * g[3], g[2], -g[1])) * (leg * g[5]) else V(0, 0, 0))) * foot * A(if g then g[4] * g[5] else 0, 0, 0)
        end
        local grip = q.front and self.grips[if q.side < 0 then "L" else "R"]
        if grip and grip.w > 0 and not (self.missing and self.missing[if q.side < 0 then "ArmL" else "ArmR"]) then -- the paw lies on the other body
            foot = foot + (grip.at - foot.Position) * grip.w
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
        sink += math.max(0, more) * (1 - down)
        dip += math.max(0, bow) / s.lever / leg * 1.1 * (1 - down)
    end

    -- the head stays with the prey while the shoulders roll
    local headTurn = A(0, self.yaw + self.headYaw.x + ch.head[1] * side + self.snapY.x, 0) * A(self.headPitch.x * 0.6 + rise * 0.35 + ch.head[2] + self.snapP.x, 0, self.hitR.x * 0.4 + self.snapR.x)
    local bite = self.bite
    if bite and bite.w > 0.001 and rest.Neck then -- the neck bends until the jaws are there, as far as a neck goes
        self:mouth()
        for _ = 1, 3 do
            local neck = torsoTurn:Lerp(headTurn, 0.35)
            local from = pose.Torso * (rest.Neck - rest.Torso)
            local jaws = from + neck:VectorToWorldSpace(rest.Head - rest.Neck) + headTurn:VectorToWorldSpace(self.mouthAt)
            local a, b = (jaws - from).Unit, (bite.at - from).Unit
            local axis = a:Cross(b)
            if axis.Magnitude < 1e-3 then break end
            headTurn = CFrame.fromAxisAngle(axis.Unit, clamp(math.atan2(axis.Magnitude, a:Dot(b)), 0, 0.5) * bite.w) * headTurn
        end
    end
    if rest.Neck then
        chain("Torso", "Neck", torsoTurn:Lerp(headTurn, 0.35))
        if rest.Neck2 then chain("Neck", "Neck2", torsoTurn:Lerp(headTurn, 0.7)) end
        chain(if rest.Neck2 then "Neck2" else "Neck", "Head", headTurn)
    end
    if rest.Jaw then
        chain("Head", "Jaw", headTurn * A(-(0.05 + 0.03 * breath + clamp(ch.jaw[1] + math.max(0, self.slack.x), 0, 1)), 0, 0))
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
        local plain = bend
        if q.front and lies > 0 and q.side == under then bend = parent.LookVector - parent.UpVector * 0.4 - parent.RightVector * under * 0.55 end -- the lower elbow goes forward, not into the ground
        bend -= dir * bend:Dot(dir)
        bend = if bend.Magnitude > 0.02 then bend.Unit else flat.LookVector
        if q.front and (lies > 0 or q.elbow) then -- it swings there about the line of the arm, it does not jump
            local old = if q.elbow then parent:VectorToWorldSpace(q.elbow) else plain
            old -= dir * old:Dot(dir)
            if old.Magnitude > 0.05 then
                old = old.Unit
                local a = math.atan2(old:Cross(bend):Dot(dir), old:Dot(bend))
                local go = clamp(a * 0.3, -8 * (self.dt or 0.016), 8 * (self.dt or 0.016))
                bend = CFrame.fromAxisAngle(dir, go) * old
                q.elbow = if lies == 0 and math.abs(a) < 0.03 then nil else parent:VectorToObjectSpace(bend)
            else
                q.elbow = parent:VectorToObjectSpace(bend)
            end
        end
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
        self.lash = self.lash or { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
        local turn = pelvis.Rotation:Lerp(A(0, yaw, 0), 0.5)
        local from = "Pelvis"
        local act = self.action
        for i = 1, 4 do
            local yawAt = self.tailTurn[i].x * 0.4 + math.sin(self.crawl * TAU - i * 0.85) * lerp(0.07, 0.13, gait) * (0.6 + 0.2 * i)
            local pitch = math.sin(self.crawl * TAU * 0.5 - i * 0.7) * 0.03 - air * 0.05
            local own = self.lash[i] -- the blow runs from the root to the tip; what one move leaves there the next one takes over, a tail has too much mass to jump
            local t1, t2, t3 = 0, 0, 0
            if act and act.move.tail then
                local out = { 0, 0 }
                Loco.read(act.move.tail, act.t - (i - 1) * (act.move.lag or 0.08), out)
                t1, t2, t3 = out[1] * side * ch.hold, out[2] * ch.hold, ch.hold
            end
            local k = 1 - math.exp(-26 * (self.dt or 0.016))
            own[1] += (t1 - own[1]) * k
            own[2] += (t2 - own[2]) * k
            own[3] += (t3 - own[3]) * k
            yawAt = lerp(yawAt, 0, own[3]) + own[1]
            pitch += own[2]
            turn = turn * A(-pitch, yawAt, 0)
            pose["Tail" .. i] = turn + pose[from] * (rest["Tail" .. i] - rest[from])
            from = "Tail" .. i
        end
        local coil = self.coil
        if coil and coil.w > 0.001 then C.wrap(self, pose, coil) end
    end
    if math.abs(lay[1]) + math.abs(lay[2]) + down > 0.001 then -- over it goes; whatever is lowest then touches the ground
        -- a thrown body turns about its chest, not its feet, so it stays on the path the server gives it; eased, so it never jumps
        local want = if self.action and self.action.move.lands and pose.Torso then pose.Torso.Position.Y - self.at.Y else self.floor.x
        self.mid = (self.mid or want) + (want - (self.mid or want)) * (1 - math.exp(-5 * (self.dt or 1 / 60)))
        local mid = self.mid
        local pivot = F(self.at + V(0, mid, 0)) * A(0, self.facing, 0)
        local turn = pivot * A(lay[1], 0, 0) * A(0, 0, lay[2] * side) * A(0, lay[5] * side, 0) * pivot:Inverse()
        for name, cf in pose do pose[name] = turn * cf end
        local up = V(0, (self.ground(self.at.X, self.at.Z) + lay[4] * leg - lerp(self:lowest(pose, ALL), self:lowest(pose, REST_ON), smooth(down * 1.4 - 0.4))) * smooth((math.abs(lay[1]) + math.abs(lay[2])) / 0.25), 0)
        for name, cf in pose do pose[name] = cf + up end
        for _, q in ipairs(limbs) do q.held = turn * q.held + up end
        if down > 0 then
            local floor = self.ground(self.at.X, self.at.Z)
            self.sag = self.sag or {}
            for i = 1, #CHAINS do settle(self, pose, i, floor, smooth(down * 1.4), if under > 0 then "_R" else "_L") end
        elseif self.sag then
            self.sag = nil
        end
    end
    return pose
end
return C
