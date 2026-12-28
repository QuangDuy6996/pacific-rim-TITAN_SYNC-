--!strict
-- Foot planner for the two-legged chassis. Pure Luau: no engine types, nothing allocated per step.
-- A foot on the ground stays exactly where it landed. It lifts, swings to where the hip will need it
-- and lands again, so the stride always covers the ground the chassis really covers.
-- Hips and feet turn towards the way the chassis travels while the torso keeps facing the foe.
-- World axes as in AnimMath.yawBasis: facing is (sin yaw, -cos yaw), right is (cos yaw, sin yaw).
export type Foot = {
    side: number, -- -1 left, 1 right
    planted: boolean,
    x: number, -- world position of the ankle over the sole
    z: number,
    yaw: number, -- world heading of the foot
    lift: number, -- studs above the ground
    pitch: number, -- positive raises the toe
    fromX: number,
    fromZ: number,
    fromYaw: number,
    fromLift: number,
    late: number, -- share of the swing already gone when the foot left the ground
    timer: number, -- progress of a step taken outside the walking rhythm, 0 when there is none
    span: number, -- seconds that step takes
}
export type State = {
    ready: boolean,
    phase: number,
    speed: number,
    pace: number, -- 0 standing, 1 full speed
    moving: boolean,
    air: boolean, -- boosted by a dash, both feet off the ground
    back: boolean, -- legs walk backwards instead of turning past a right angle
    legYaw: number, -- hips relative to the torso
    ahead: number, -- 1 walking forwards, 0 sideways, -1 backwards
    stagger: number, -- standing: how far the foot that took the braking stays ahead of its hip, studs
    brake: number, -- which foot that is
    dirX: number,
    dirZ: number,
    lastX: number,
    lastZ: number,
    falls: number, -- counts landings, for dust, sound, water and shake
    fallX: number,
    fallZ: number,
    fallSide: number,
    fallPower: number,
    feet: { [number]: Foot },
}
export type Setup = {
    top: number, -- full speed, studs per second
    stride: number, -- how far ahead of the hip a foot lands at full speed, studs
    lift: number,
    spread: number, -- sideways distance from the middle to each foot
    duty: number, -- share of the cycle a foot spends on the ground at full speed
    reach: number, -- longest distance a planted foot may trail its hip
    size: number,
}

return function(M: any)
    local Gait = {}
    local PI = math.pi
    local SIDES = { -1, 1 }

    -- Stride and rhythm by weight. Longer legs in the profile step further, heavy frames keep feet down longer.
    function Gait.setup(profile: any, top: number, size: number): Setup
        local stride = (3 + profile.strideLen * 0.65) * size
        return {
            top = top,
            stride = stride,
            lift = profile.liftHeight * size,
            spread = 2.58 * size,
            duty = M.clamp(0.38 + (profile.mass - 1) * 0.15, 0.34, 0.45),
            reach = stride * 1.2 + 0.9 * size,
            size = size,
        }
    end

    local function foot(side: number): Foot
        return {
            side = side, planted = true, x = 0, z = 0, yaw = 0, lift = 0, pitch = 0,
            fromX = 0, fromZ = 0, fromYaw = 0, fromLift = 0, late = 0, timer = 0, span = 0.3,
        }
    end

    function Gait.new(): State
        return {
            ready = false, phase = 0, speed = 0, pace = 0, moving = false, air = false, back = false,
            legYaw = 0, ahead = 1, stagger = 0, brake = 1, dirX = 0, dirZ = -1, lastX = 0, lastZ = 0,
            falls = 0, fallX = 0, fallZ = 0, fallSide = 1, fallPower = 0,
            feet = { [-1] = foot(-1), [1] = foot(1) },
        }
    end

    -- Where one foot is in the cycle: swinging or not, and how far through that part (0..1).
    -- The right foot is halfway through its swing at phase 0, the left one half a cycle later.
    function Gait.cycle(side: number, phase: number, duty: number): (boolean, number)
        local q = M.wrapAngle(phase + (if side > 0 then 0 else PI))
        local half = PI * (1 - duty)
        if math.abs(q) < half then
            return true, (q + half) / (2 * half)
        end
        if q < 0 then
            q += 2 * PI
        end
        return false, M.clamp((q - half) / (2 * PI - 2 * half), 0, 1)
    end

    -- The phase at which a foot that carries the weight stands `ahead` of its hip, along the travel.
    local function stancePhase(side: number, ahead: number, stride: number, duty: number): number
        local done = M.clamp((stride - ahead) / (2 * stride), 0, 1)
        return PI * (1 - duty) + 2 * PI * duty * done + (if side > 0 then 0 else PI)
    end

    local function leave(f: Foot, late: number)
        f.planted = false
        f.fromX, f.fromZ, f.fromYaw, f.fromLift = f.x, f.z, f.yaw, f.lift
        f.late = late
    end
    local function startTimer(f: Foot, span: number)
        leave(f, 0)
        f.timer = 1e-4
        f.span = span
    end
    local function land(g: State, f: Foot, power: number)
        f.planted = true
        f.lift = 0
        f.timer = 0
        g.falls += 1
        g.fallX, g.fallZ, g.fallSide, g.fallPower = f.x, f.z, f.side, power
    end
    -- Carries a lifted foot from where it left to (x, z). k runs 0..1.
    local function carry(f: Foot, x: number, z: number, heading: number, k: number, height: number)
        local e = M.smoothStep(k)
        f.x = f.fromX + (x - f.fromX) * e
        f.z = f.fromZ + (z - f.fromZ) * e
        f.yaw = f.fromYaw + M.wrapAngle(heading - f.fromYaw) * e
        f.lift = f.fromLift * (1 - e) + math.sin(PI * k) * height
    end

    -- Drops every plan and stands both feet under the hips, as after a teleport.
    function Gait.reset(g: State, set: Setup, x: number, z: number, yaw: number)
        g.ready = true
        g.moving, g.air, g.back = false, false, false
        g.speed, g.pace, g.legYaw, g.ahead = 0, 0, 0, 1
        g.stagger = 0
        g.lastX, g.lastZ = x, z
        for _, side in ipairs(SIDES) do
            local f = g.feet[side]
            f.x = x + math.cos(yaw) * side * set.spread
            f.z = z + math.sin(yaw) * side * set.spread
            f.yaw = yaw
            f.planted, f.lift, f.pitch, f.timer = true, 0, 0, 0
        end
    end

    -- x, z, yaw and vx, vz describe the chassis as drawn. wide spreads the stance when bracing,
    -- boosted is a dash, limp shortens the right leg's stride when it is broken, hold freezes a wreck.
    function Gait.step(
        g: State,
        set: Setup,
        x: number,
        z: number,
        yaw: number,
        vx: number,
        vz: number,
        wide: number,
        boosted: boolean,
        limp: number,
        hold: boolean,
        dt: number
    )
        if x ~= x or z ~= z or yaw ~= yaw then
            return
        end
        if vx ~= vx or vz ~= vz then
            vx, vz = 0, 0
        end
        local step = M.clamp(dt, 0, 0.1)
        local jx, jz = x - g.lastX, z - g.lastZ
        if not g.ready or jx * jx + jz * jz > 16 * 16 then
            Gait.reset(g, set, x, z, yaw)
        end
        g.lastX, g.lastZ = x, z

        local speed = math.sqrt(vx * vx + vz * vz)
        local was, flew = g.moving, g.air
        g.speed = speed
        g.pace = M.clamp(speed / set.top, 0, 1)
        g.moving = not hold and speed > (if was then 1.4 else 2.4)
        g.air = not hold and (boosted or speed > set.top * 1.6)
        if speed > 0.6 then
            g.dirX, g.dirZ = vx / speed, vz / speed
        end

        -- Hips follow the travel. Past a right angle the legs step backwards instead.
        local turn = 0
        if g.moving and not g.air then
            local rel = M.wrapAngle(math.atan2(g.dirX, -g.dirZ) - yaw)
            g.ahead = math.cos(rel)
            if g.back then
                g.back = math.abs(rel) > 1.25
            else
                g.back = math.abs(rel) > 1.95
            end
            turn = M.clamp(if g.back then M.wrapAngle(rel - PI) else rel, -1.75, 1.75)
        elseif g.air then
            turn = g.legYaw
        else
            g.back = false
        end
        local gap = turn - g.legYaw
        g.legYaw += M.clamp(gap * (1 - math.exp(-9 * step)), -5 * step, 5 * step)
        local heading = yaw + g.legYaw
        local rx, rz = math.cos(heading), math.sin(heading)
        local fx, fz = math.sin(heading), -math.cos(heading)

        local stride = set.stride * M.clamp(speed / (set.top * 0.5), 0.3, 1)
        local duty = M.lerp(0.56, set.duty, g.pace)
        local spread = set.spread + wide
        local left, right = g.feet[-1], g.feet[1]
        -- A foot already in the air comes down in good time even while the chassis slows to a stop.
        local flow = if left.planted and right.planted then speed else math.max(speed, set.top * 0.3)
        -- How far the chassis travels while a foot is down. In the air it travels (1 - duty) / duty times as far.
        local travel = 2 * stride * (if flow > 0 then speed / flow else 0)

        if g.moving and not g.air then
            if not was or flew then
                -- The foot further behind goes first, at once. The other one already carries the weight, so the
                -- cycle starts as far into its stance as it stands behind the best spot for landing.
                local bl = (left.x - x) * g.dirX + (left.z - z) * g.dirZ
                local br = (right.x - x) * g.dirX + (right.z - z) * g.dirZ
                local side = if br <= bl then -1 else 1
                g.phase = stancePhase(side, math.max(0, bl, br), set.stride, set.duty) - 0.02
            else
                g.phase = (g.phase + PI * flow * duty / stride * step) % (2 * PI)
            end
        end

        if g.moving or g.air or hold then
            g.stagger = 0
        elseif was and g.ahead > 0.7 then
            -- Coming to a stop: the leading foot has taken the weight and stays, the other one closes up behind it.
            local bl = (left.x - x) * fx + (left.z - z) * fz
            local br = (right.x - x) * fx + (right.z - z) * fz
            g.brake = if br > bl then 1 else -1
            g.stagger = M.clamp(math.max(bl, br), 0, 4.4 * set.size)
        end
        for _, side in ipairs(SIDES) do
            local f = g.feet[side]
            local stand = side * wide * 1.4 + g.stagger * (if side == g.brake then 1 else -0.45)
            local other = if side < 0 then right else left
            local hipX = x + rx * side * spread
            local hipZ = z + rz * side * spread
            local own = if side > 0 then stride * limp else stride
            local tilt = 0
            if g.air then
                -- Boosted: feet skim above the ground and trail the hips.
                f.planted, f.timer = false, 0
                local k = 1 - math.exp(-16 * step)
                f.x += (hipX - f.x) * k
                f.z += (hipZ - f.z) * k
                local dx, dz = f.x - hipX, f.z - hipZ
                local d = math.sqrt(dx * dx + dz * dz)
                if d > set.stride then
                    f.x = hipX + dx / d * set.stride
                    f.z = hipZ + dz / d * set.stride
                end
                f.yaw += M.wrapAngle(heading - f.yaw) * k
                f.lift += (0.9 * set.size - f.lift) * k
                tilt = -0.16
            else
                if flew and f.timer <= 0 and not f.planted then
                    startTimer(f, if side < 0 then 0.16 else 0.3)
                end
                local swinging, u = Gait.cycle(side, g.phase, duty)
                if f.timer > 0 then
                    -- A step of its own: settling after a stop, turning on the spot, catching up.
                    local due = f.timer + step / f.span
                    f.timer = math.min(1, due)
                    local lead = if g.moving then own * 0.7 + speed * f.span * (1 - due) else stand
                    local ax = if g.moving then g.dirX else fx
                    local az = if g.moving then g.dirZ else fz
                    carry(f, hipX + ax * lead, hipZ + az * lead, heading, f.timer, set.lift * (if g.moving then 0.7 else 0.42))
                    if f.timer >= 1 then
                        land(g, f, math.max(0.3, g.pace))
                        if g.moving and other.planted then
                            -- The cycle goes on from this landing. Otherwise the foot could miss its turn to lift
                            -- and trail far behind.
                            local ahead = (f.x - hipX) * g.dirX + (f.z - hipZ) * g.dirZ
                            g.phase = stancePhase(side, ahead, stride, duty) % (2 * PI)
                        end
                    end
                elseif g.moving then
                    if f.planted then
                        local dx, dz = f.x - hipX, f.z - hipZ
                        if swinging and u < 0.5 then
                            leave(f, u)
                        elseif dx * dx + dz * dz > set.reach * set.reach then
                            startTimer(f, 0.2)
                        elseif not swinging then
                            -- Heel lifts at the end of the stance, the sole settles just after landing.
                            tilt = if u > 0.76 then -0.34 * ((u - 0.76) / 0.24) ^ 2 elseif u < 0.12 then 0.12 * (1 - u / 0.12) else 0
                        end
                    end
                    if not f.planted and f.timer <= 0 then
                        local k = if swinging then M.clamp((u - f.late) / math.max(0.05, 1 - f.late), 0, 1) else 1
                        -- Aim at where the hip will be, or was a part of a frame ago, when the foot comes down:
                        -- it is at rest over its spot by then.
                        local lead = own + travel * (if swinging then (1 - u) * (1 - duty) / duty else -u)
                        carry(f, hipX + g.dirX * lead, hipZ + g.dirZ * lead, heading, k, set.lift * M.lerp(0.5, 1, g.pace) * (if side > 0 then limp else 1))
                        tilt = if k < 0.45 then -0.34 * (1 - M.smoothStep(k / 0.45)) else 0.12 * M.smoothStep((k - 0.45) / 0.55)
                        if k >= 1 then
                            land(g, f, g.pace)
                        end
                    end
                elseif not f.planted then
                    startTimer(f, 0.24)
                elseif not hold and other.planted then
                    -- Standing: step into place only when the stance is really off, one foot at a time.
                    local ex, ez = hipX + fx * stand - f.x, hipZ + fz * stand - f.z
                    local off = math.sqrt(ex * ex + ez * ez)
                    local twist = math.abs(M.wrapAngle(heading - f.yaw))
                    if twist > 0.34 then
                        g.stagger = 0 -- turning on the spot brings the feet back under the hips
                    end
                    if off > 0.7 * set.size or twist > 0.34 then
                        -- Quicker steps when the chassis swings round, so the legs never tangle.
                        startTimer(f, M.clamp(0.34 - twist * 0.16, 0.16, 0.3))
                    end
                end
                if g.back then
                    tilt = -tilt * 0.6
                end
                tilt *= M.clamp(stride / set.stride, 0, 1)
            end
            f.pitch += (tilt - f.pitch) * (1 - math.exp(-26 * step))
        end
    end

    -- How far the ankle must rise so that no edge of a tilted sole sinks: toe is 4.6 ahead, heel 2.4 behind.
    function Gait.clearance(pitch: number): number
        local s = math.sin(pitch)
        return if s < 0 then -s * 4.6 else s * 2.4
    end

    return Gait
end
