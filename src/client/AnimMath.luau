--!strict
-- Thư viện toán học chuyển động thuần Luau (zero-allocation, không phụ thuộc Engine):
-- IK chân 2 đoạn, khóa bàn chân, giảm chấn lò xo, trọng lượng khung máy,
-- đường cong chiến đấu 4 pha, rung camera giới hạn và phân bậc LOD.
local AnimMath = {}

export type FrameProfile = {
    mass: number, -- hệ số khối lượng (0.8 nhẹ .. 1.35 nặng)
    strideLen: number, -- biên độ bước chân (studs)
    liftHeight: number, -- độ nhấc bàn chân (studs)
    dipDepth: number, -- độ nhún trọng tâm khi tiếp đất (studs)
    torsoLag: number, -- tốc độ theo sau của thân trên (rad/s hiệu dụng)
    stiffness: number, -- độ cứng giảm chấn cơ khí
    damping: number, -- hệ số tắt dần giảm chấn
}

export type SpringState = {
    value: number,
    velocity: number,
}

export type FootState = {
    planted: boolean,
    lockX: number,
    lockZ: number,
    groundY: number,
    blend: number,
}

export type TraumaState = {
    trauma: number,
    clock: number,
}

export type StrikeSample = {
    phase: number, -- 1: lấy đà, 2: bùng lực, 3: theo đà, 4: hồi thế, 0: nghỉ
    extension: number, -- [-0.75 .. 1.05] vị trí vươn tay
    torsoTwist: number, -- độ vặn thân trên
    hipLead: number, -- hông đi trước vai
    weightDrop: number, -- hạ trọng tâm khi lấy đà / va chạm
    recoil: number, -- độ giật lùi (pháo / burst)
}

local PROFILES: { FrameProfile } = {
    -- 1: Vanguard (Cân bằng)
    { mass = 1.00, strideLen = 4.2, liftHeight = 2.1, dipDepth = 0.72, torsoLag = 9.0, stiffness = 95, damping = 14 },
    -- 2: Striker (Nhẹ, linh hoạt)
    { mass = 0.80, strideLen = 4.9, liftHeight = 2.6, dipDepth = 0.45, torsoLag = 14.0, stiffness = 130, damping = 16 },
    -- 3: Bastion (Rất nặng, đầm chắc)
    { mass = 1.35, strideLen = 3.4, liftHeight = 1.6, dipDepth = 1.05, torsoLag = 6.2, stiffness = 72, damping = 13.5 },
    -- 4: Meridian (Pháo kích, vững chãi)
    { mass = 1.12, strideLen = 3.8, liftHeight = 1.85, dipDepth = 0.82, torsoLag = 7.8, stiffness = 86, damping = 14.5 },
    -- 5: Halo (Cơ động hỗ trợ)
    { mass = 0.90, strideLen = 4.5, liftHeight = 2.35, dipDepth = 0.56, torsoLag = 11.5, stiffness = 112, damping = 15.5 },
    -- 6: Anchor (Khống chế hạng nặng)
    { mass = 1.22, strideLen = 3.6, liftHeight = 1.75, dipDepth = 0.92, torsoLag = 7.0, stiffness = 78, damping = 14.0 },
}

function AnimMath.profile(frameId: number): FrameProfile
    return PROFILES[frameId] or PROFILES[1]
end

function AnimMath.clamp(x: number, lo: number, hi: number): number
    if x ~= x then
        return lo
    end
    if x == math.huge or x > hi then
        return hi
    end
    if x == -math.huge or x < lo then
        return lo
    end
    return x
end

function AnimMath.lerp(a: number, b: number, alpha: number): number
    return a + (b - a) * AnimMath.clamp(alpha, 0, 1)
end

function AnimMath.wrapAngle(rad: number): number
    return math.atan2(math.sin(rad), math.cos(rad))
end

-- Hệ cơ sở chuẩn khớp với CFrame.Angles(0, -yaw, 0) của Rig/Battle:
-- Trả về (forwardX, forwardZ, rightX, rightZ) với yaw = 0 hướng về -Z và right hướng +X.
function AnimMath.yawBasis(yaw: number): (number, number, number, number)
    local s = math.sin(yaw)
    local c = math.cos(yaw)
    return s, -c, c, s
end

function AnimMath.smoothStep(t: number): number
    local u = AnimMath.clamp(t, 0, 1)
    return u * u * (3 - 2 * u)
end

-- Giảm chấn cơ khí bậc 2 (semi-implicit Euler ổn định với dt kẹp <= 0.05s)
function AnimMath.springNew(initial: number?): SpringState
    return { value = initial or 0, velocity = 0 }
end

function AnimMath.springStep(s: SpringState, target: number, stiffness: number, damping: number, dt: number): number
    local step = AnimMath.clamp(dt, 0, 0.05)
    if step <= 0 then
        return s.value
    end
    local accel = (target - s.value) * stiffness - s.velocity * damping
    s.velocity += accel * step
    s.value += s.velocity * step
    return s.value
end

-- Giải IK chân 2 đoạn trong mặt phẳng dọc (Y hướng lên, Z hướng về sau; phía trước là -Z).
-- Đầu gối gập về phía trước (-Z). Không bao giờ trả NaN kể cả khi khoảng cách vượt tầm.
function AnimMath.solveLeg2D(
    hipY: number,
    hipZ: number,
    footY: number,
    footZ: number,
    upperLen: number,
    lowerLen: number
): (number, number, number, number)
    local dy = footY - hipY
    local dz = footZ - hipZ
    local rawDist = math.sqrt(dy * dy + dz * dz)
    local minDist = math.max(0.25, math.abs(upperLen - lowerLen) + 0.08)
    local maxDist = math.max(minDist + 0.1, upperLen + lowerLen - 0.05)
    local d = AnimMath.clamp(rawDist, minDist, maxDist)

    local uy: number, uz: number
    if rawDist < 0.0001 then
        uy, uz = -1, 0
    else
        uy, uz = dy / rawDist, dz / rawDist
    end

    -- Định lý cos tính khoảng chiếu và độ nhô đầu gối về hướng trước (-Z)
    local cosA = AnimMath.clamp((upperLen * upperLen + d * d - lowerLen * lowerLen) / (2 * upperLen * d), -1, 1)
    local along = upperLen * cosA
    local bend = math.sqrt(math.max(0, upperLen * upperLen - along * along))

    -- Pháp tuyến hướng về phía trước (-Z): với vector xuống (uy=-1, uz=0), pháp tuyến (-uz, uy) = (0, -1) -> -Z!
    local ny, nz = -uz, uy
    if nz > 0 then
        ny, nz = -ny, -nz
    end

    local kneeY = hipY + uy * along + ny * bend
    local kneeZ = hipZ + uz * along + nz * bend

    -- Đảm bảo bàn chân kẹp trong tầm nếu d bị kẹp
    local clampedFootY = hipY + uy * d
    local clampedFootZ = hipZ + uz * d

    -- Góc Pitch cho xương đùi và cẳng chân (tương thích công thức bone(a,b) của Rig: atan2(-dz, -dy))
    local hipPitch = math.atan2(-(kneeZ - hipZ), -(kneeY - hipY))
    local shinPitch = math.atan2(-(clampedFootZ - kneeZ), -(clampedFootY - kneeY))
    return kneeY, kneeZ, hipPitch, shinPitch
end

-- Khóa bàn chân theo pha bước chân (giảm trượt khi trụ lực và đứng yên/tung đòn).
-- Trả về tọa độ thế giới (wx, wz), độ cao nhấc lift, và trạng thái đang trụ (planted).
-- Positive stride is forward in world space, i.e. negative rig-local Z.
function AnimMath.forwardStride(side: number, phase: number, weight: number): number
    return side * math.sin(phase) * weight
end

function AnimMath.updateFootLock(
    f: FootState,
    side: number, -- -1 trái, +1 phải
    stepPhase: number,
    walkRatio: number,
    worldX: number,
    worldZ: number,
    forwardX: number,
    forwardZ: number,
    rightX: number,
    rightZ: number,
    hipSpread: number,
    strideLen: number,
    liftHeight: number,
    braced: boolean,
    dt: number
): (number, number, number, boolean)
    local w = AnimMath.clamp(walkRatio, 0, 1)
    local wave = AnimMath.forwardStride(side, stepPhase, 1)
    local liftRaw = side * math.cos(stepPhase)
    local isSwinging = (not braced) and w > 0.08 and liftRaw > 0.08

    -- Vị trí mục tiêu của bàn chân trong hệ thế giới
    local targetStride = if braced then side * 0.65 else wave * strideLen * w
    local targetX = worldX + rightX * (side * hipSpread) + forwardX * targetStride
    local targetZ = worldZ + rightZ * (side * hipSpread) + forwardZ * targetStride

    if isSwinging then
        f.planted = false
        f.blend = AnimMath.clamp(f.blend + dt * 10, 0, 1)
        f.lockX = AnimMath.lerp(f.lockX, targetX, AnimMath.clamp(dt * 16, 0, 1))
        f.lockZ = AnimMath.lerp(f.lockZ, targetZ, AnimMath.clamp(dt * 16, 0, 1))
    else
        -- Pha trụ: giữ nguyên vị trí khóa miễn là chưa vượt giới hạn bước tối đa
        if not f.planted then
            f.planted = true
            f.lockX = targetX
            f.lockZ = targetZ
        else
            local dx = f.lockX - targetX
            local dz = f.lockZ - targetZ
            local drift = math.sqrt(dx * dx + dz * dz)
            local maxDrift = strideLen * 1.15 + 1.4
            if drift > maxDrift then
                -- Kéo nhẹ chống rách khớp khi bị đẩy/dash đột ngột
                local pull = (drift - maxDrift) / drift
                f.lockX -= dx * pull
                f.lockZ -= dz * pull
            elseif w < 0.05 then
                -- Khi đứng yên, hội tụ êm về tư thế trụ chuẩn
                local snap = AnimMath.clamp(dt * 5, 0, 1)
                f.lockX = AnimMath.lerp(f.lockX, targetX, snap)
                f.lockZ = AnimMath.lerp(f.lockZ, targetZ, snap)
            end
        end
    end

    local lift = if isSwinging then (liftRaw ^ 0.85) * liftHeight * w else 0
    return f.lockX, f.lockZ, lift, f.planted
end

-- Đường cong chiến đấu 4 pha ghi trực tiếp vào buffer có sẵn (zero-allocation mỗi khung hình):
-- Pha 1: Lấy đà (Anticipation) | Pha 2: Bùng lực (Impact) | Pha 3: Theo đà (Follow-through) | Pha 4: Hồi thế (Recovery)
function AnimMath.strikeCurveInto(
    out: StrikeSample,
    action: string,
    t: number,
    startAt: number,
    whenAt: number,
    readyAt: number,
    mass: number
): StrikeSample
    out.phase = 0
    out.extension = 0
    out.torsoTwist = 0
    out.hipLead = 0
    out.weightDrop = 0
    out.recoil = 0
    if action == "" or whenAt <= startAt then
        return out
    end

    local heavy = AnimMath.clamp(mass, 0.75, 1.4)
    local windDur = math.max(0.05, whenAt - startAt)
    local postDur = math.max(0.12, readyAt - whenAt)

    if t < whenAt then
        local u = AnimMath.clamp((t - startAt) / windDur, 0, 1)
        if action == "Gun" or action == "Burst" then
            -- Nhắm & nạp áp suất trước khi khai hỏa
            local aimCurve = AnimMath.smoothStep(u)
            out.phase = 1
            out.extension = 0.72 * aimCurve
            out.torsoTwist = 0.16 * aimCurve
            out.hipLead = 0.08 * aimCurve
            out.weightDrop = 0.45 * heavy * aimCurve
            return out
        end
        if u < 0.62 then
            -- Pha 1: Lấy đà kéo ngược vai & hạ trọng tâm
            local a = AnimMath.smoothStep(u / 0.62)
            out.phase = 1
            out.extension = -0.62 * a
            out.torsoTwist = -0.34 * a
            out.hipLead = -0.18 * a
            out.weightDrop = 0.75 * heavy * a
        else
            -- Pha 2: Hông bung xoay trước (ease-out nhanh), vai/thân trên theo sau một nhịp, tay đạt đỉnh đúng whenAt
            local b = (u - 0.62) / 0.38
            local hipU = math.min(1, b * 1.45)
            local hipB = 1 - (1 - hipU) * (1 - hipU)
            local torsoB = AnimMath.smoothStep(AnimMath.clamp((b - 0.12) / 0.88, 0, 1))
            local armB = 1 - (1 - b) * (1 - b)
            out.phase = 2
            out.extension = AnimMath.lerp(-0.62, 1.05, armB)
            out.torsoTwist = AnimMath.lerp(-0.34, 0.54, torsoB)
            out.hipLead = AnimMath.lerp(-0.18, 0.42, hipB)
            out.weightDrop = (0.75 - 0.25 * armB) * heavy
        end
        return out
    end

    local v = AnimMath.clamp((t - whenAt) / postDur, 0, 1)
    if v >= 1 then
        return out
    end

    if action == "Gun" or action == "Burst" then
        -- Giật lùi mạnh tức khắc ngay sau khi bắn rồi hồi nòng có độ trễ
        local peak = if action == "Burst" then 1.0 else 0.72
        if v < 0.28 then
            local k = 1 - (1 - v / 0.28) * (1 - v / 0.28)
            out.phase = 3
            out.extension = 0.72 - 0.30 * k
            out.recoil = peak * k
            out.weightDrop = 0.65 * heavy * k
            out.torsoTwist = 0.16 - 0.26 * k
        else
            local k = AnimMath.smoothStep((v - 0.28) / 0.72)
            out.phase = 4
            out.extension = AnimMath.lerp(0.42, 0, k)
            out.recoil = AnimMath.lerp(peak, 0, k)
            out.weightDrop = AnimMath.lerp(0.65 * heavy, 0, k)
            out.torsoTwist = AnimMath.lerp(-0.10, 0, k)
        end
        return out
    end

    if v < 0.32 then
        -- Pha 3: Theo đà & giữ thế nặng ngay sau va chạm
        local f = v / 0.32
        out.phase = 3
        out.extension = AnimMath.lerp(1.05, 0.88, f)
        out.torsoTwist = AnimMath.lerp(0.54, 0.46, f)
        out.hipLead = AnimMath.lerp(0.42, 0.30, f)
        out.weightDrop = AnimMath.lerp(0.50, 0.65, f) * heavy
    else
        -- Pha 4: Thu tay và lấy lại thăng bằng
        local r = AnimMath.smoothStep((v - 0.32) / 0.68)
        out.phase = 4
        out.extension = AnimMath.lerp(0.88, 0, r)
        out.torsoTwist = AnimMath.lerp(0.46, 0, r)
        out.hipLead = AnimMath.lerp(0.30, 0, r)
        out.weightDrop = AnimMath.lerp(0.65 * heavy, 0, r)
    end
    return out
end

function AnimMath.strikeCurve(
    action: string,
    t: number,
    startAt: number,
    whenAt: number,
    readyAt: number,
    mass: number
): StrikeSample
    local out: StrikeSample = {
        phase = 0,
        extension = 0,
        torsoTwist = 0,
        hipLead = 0,
        weightDrop = 0,
        recoil = 0,
    }
    return AnimMath.strikeCurveInto(out, action, t, startAt, whenAt, readyAt, mass)
end

-- Rung camera theo mô hình Trauma có giới hạn chống chóng mặt & tùy chọn tắt hoàn toàn.
-- Trả về (offsetX, offsetY, rollRad).
function AnimMath.traumaNew(): TraumaState
    return { trauma = 0, clock = 0 }
end

function AnimMath.traumaAdd(s: TraumaState, amount: number)
    if amount <= 0 then
        return
    end
    s.trauma = AnimMath.clamp(s.trauma + amount, 0, 1)
end

function AnimMath.traumaStep(s: TraumaState, dt: number, disabled: boolean): (number, number, number)
    local step = AnimMath.clamp(dt, 0, 0.1)
    s.clock += step
    if disabled then
        s.trauma = 0
        return 0, 0, 0
    end
    if s.trauma <= 0.001 then
        s.trauma = 0
        return 0, 0, 0
    end
    local shake = s.trauma * s.trauma
    local c = s.clock
    -- Biên độ khóa chặt: <= 1.15 studs vị trí, <= 0.022 rad (~1.26 độ) nghiêng
    local ox = (math.sin(c * 37.3) * 0.65 + math.cos(c * 23.1) * 0.35) * 1.05 * shake
    local oy = (math.cos(c * 41.7) * 0.60 + math.sin(c * 19.4) * 0.40) * 1.15 * shake
    local roll = math.sin(c * 29.8) * 0.022 * shake
    s.trauma = math.max(0, s.trauma - step * 1.85)
    return ox, oy, roll
end

-- Mẫu dáng đi Giant Mech theo pha bước chân (học từ Video 2):
-- Trả về (heelLift, toePitch, hipRoll, armSwing) phân biệt rõ robot nặng vs nhẹ, 0 cấp phát bộ nhớ.
function AnimMath.gaitSample(stepPhase: number, walk: number, mass: number): (number, number, number, number)
    local w = AnimMath.clamp(walk, 0, 1)
    if w <= 0.01 then
        return 0, 0, 0, 0
    end
    local heavy = AnimMath.clamp(mass, 0.75, 1.4)
    local s = math.sin(stepPhase)
    local c = math.cos(stepPhase)
    -- Nhấc gót cuối pha trụ, miết mũi chân trước khi chạm đất
    local heelLift = math.max(0, -c) * 0.24 * w * (1.15 / heavy)
    local toePitch = s * 0.22 * w
    -- Nghiêng hông ngang dồn trọng lượng sang chân trụ (robot nặng nghiêng đầm hơn)
    local hipRoll = -s * 0.085 * w * (0.75 + 0.28 * heavy)
    -- Tay vung ngược pha chân với biên độ có kiểm soát (không cứng đơ, không vung quá lố)
    local armSwing = -s * 0.36 * w * (1.12 / heavy)
    return heelLift, toePitch, hipRoll, armSwing
end

-- Đường cong nhát chém thứ hai của Striker song đao (đồng bộ độ trễ 0.14s của C.arms[2].delay)
function AnimMath.bladeEchoCurve(t: number, whenAt: number, delay: number): number
    if whenAt <= 0 or delay <= 0 then
        return 0
    end
    local dt = t - whenAt
    if dt < 0 or dt > delay + 0.16 then
        return 0
    end
    if dt <= delay then
        local u = AnimMath.clamp(dt / delay, 0, 1)
        return 1 - (1 - u) * (1 - u)
    end
    local v = AnimMath.clamp((dt - delay) / 0.16, 0, 1)
    return 1 - AnimMath.smoothStep(v)
end

-- Phân bậc LOD theo khoảng cách & chế độ đồ họa:
-- 0 = Cao (Cinema gần), 1 = Trung bình (xa vừa hoặc đồng đội xa), 2 = Thấp (Lite hoặc rất xa)
function AnimMath.lodTier(distance: number, lite: boolean, isLocalPlayer: boolean): number
    if lite or distance ~= distance or distance == math.huge then
        return 2
    end
    local d = if distance < 0 then 0 else distance
    if isLocalPlayer and d < 110 then
        return 0
    end
    if d < 95 then
        return 0
    elseif d < 185 then
        return 1
    end
    return 2
end

-- LOD có vùng trễ (hysteresis ±12 studs) tránh nhấp nháy chuyển bậc liên tục tại ranh giới khoảng cách.
function AnimMath.lodTierHysteresis(distance: number, prevLod: number?, lite: boolean, isLocalPlayer: boolean): number
    if lite or distance ~= distance or distance == math.huge then
        return 2
    end
    if prevLod == nil then
        return AnimMath.lodTier(distance, false, isLocalPlayer)
    end
    local d = if distance < 0 then 0 else distance
    local band01 = if isLocalPlayer then 110 else 95
    local band12 = 185
    local margin = 12
    if prevLod <= 0 then
        if d > band12 + margin then
            return 2
        elseif d > band01 + margin then
            return 1
        end
        return 0
    elseif prevLod == 1 then
        if d < band01 - margin then
            return 0
        elseif d > band12 + margin then
            return 2
        end
        return 1
    else
        if d < band01 - margin then
            return 0
        elseif d < band12 - margin then
            return 1
        end
        return 2
    end
end

-- Match clock for drawing. Frames arrive about twelve times a second, not always evenly. The clock runs on
-- between them, never falls behind the newest frame, never turns back, and slows down for a moment when a late
-- frame shows it ran ahead.
export type MatchClock = { t: number, stamp: number, owed: number, ready: boolean }
-- A lost packet holds up everything behind it for about one and a half round trips. The clock runs on over such a
-- gap, so an attack ring closes on time, and a chassis keeps walking for most of it.
AnimMath.lead = 0.45 -- furthest the clock may run past the newest frame, seconds
AnimMath.reach = 0.3 -- furthest a chassis is drawn ahead of the newest frame, seconds

function AnimMath.clockNew(): MatchClock
    return { t = 0, stamp = 0, owed = 0, ready = false }
end

function AnimMath.clockTick(c: MatchClock, dt: number, rate: number): number
    if c.ready then
        local run = AnimMath.clamp(dt, 0, 1) * rate
        local back = math.min(c.owed, run * 0.5)
        c.owed -= back
        c.t = math.max(c.t, math.min(c.t + run - back, c.stamp + AnimMath.lead))
    end
    return c.t
end

function AnimMath.clockFrame(c: MatchClock, stamp: number)
    local ahead = c.t - stamp
    if not c.ready or ahead < 0 or ahead > 0.5 then
        -- First frame, a frame newer than the clock, or a new match or replay.
        c.t = stamp
        c.owed = 0
    else
        c.owed = ahead * 0.12
    end
    c.stamp = stamp
    c.ready = true
end

-- Smooth position of a chassis. Between frames it keeps the speed seen between the last two, never more than
-- the server says it has, so walls, shoves and sudden stops do not overshoot.
export type Track = {
    ready: boolean,
    x: number,
    z: number,
    yaw: number,
    step: number,
    vx: number, -- speed as drawn
    vz: number,
    stamp: number,
    sx: number,
    sz: number,
    syaw: number,
    sstep: number,
    gx: number,
    gz: number,
    gyaw: number,
    gstep: number,
}

function AnimMath.trackNew(): Track
    return {
        ready = false, x = 0, z = 0, yaw = 0, step = 0, vx = 0, vz = 0, stamp = 0,
        sx = 0, sz = 0, syaw = 0, sstep = 0, gx = 0, gz = 0, gyaw = 0, gstep = 0,
    }
end

local function limited(seen: number, told: number?): number
    if told == nil or told ~= told or seen * told <= 0 then
        return 0
    end
    return if math.abs(told) < math.abs(seen) then told else seen
end

-- stamp is the match time of the state given, t the time being drawn. Returns true when it had to jump.
function AnimMath.trackStep(
    k: Track,
    x: number,
    z: number,
    yaw: number,
    step: number,
    stamp: number,
    t: number,
    dt: number,
    rate: number,
    toldX: number?,
    toldZ: number?
): boolean
    if x ~= x or z ~= z or yaw ~= yaw then
        return false
    end
    if stamp ~= k.stamp then
        local gap = stamp - k.stamp
        if k.ready and gap > 0 and gap < 0.6 then
            k.gx = limited((x - k.sx) / gap, toldX)
            k.gz = limited((z - k.sz) / gap, toldZ)
            k.gyaw = AnimMath.clamp(AnimMath.wrapAngle(yaw - k.syaw) / gap, -4, 4)
            k.gstep = AnimMath.clamp((step - k.sstep) / gap, 0, 12)
        else
            k.gx, k.gz, k.gyaw, k.gstep = 0, 0, 0, 0
        end
        k.stamp, k.sx, k.sz, k.syaw, k.sstep = stamp, x, z, yaw, step
    end
    local lead = AnimMath.clamp(t - stamp, 0, AnimMath.reach)
    local px, pz = x + k.gx * lead, z + k.gz * lead
    local pyaw, pstep = yaw + k.gyaw * lead, step + k.gstep * lead
    local far = (px - k.x) ^ 2 + (pz - k.z) ^ 2 > 45 * 45
    if not k.ready or far then
        k.ready = true
        k.x, k.z, k.yaw, k.step = px, pz, pyaw, pstep
        k.vx, k.vz = 0, 0
        return true
    end
    local slice = AnimMath.clamp(dt, 0, 0.1)
    if slice <= 0 then
        return false
    end
    local ease = 1 - math.exp(-rate * slice)
    local dx, dz = (px - k.x) * ease, (pz - k.z) * ease
    k.x += dx
    k.z += dz
    k.yaw += AnimMath.wrapAngle(pyaw - k.yaw) * ease
    k.step = if math.abs(pstep - k.step) > 6 then pstep else k.step + (pstep - k.step) * ease
    local blend = 1 - math.exp(-14 * slice)
    k.vx += (dx / slice - k.vx) * blend
    k.vz += (dz / slice - k.vz) * blend
    return false
end

-- Smooth position of a foe. The server sends no speed for it and shoves it several studs in one step, so it is
-- drawn a moment late, on the path between frames already received. It never overshoots.
export type Trail = {
    count: number,
    x: number,
    z: number,
    yaw: number,
    step: number,
    at: { number }, -- match time, newest first
    hx: { number },
    hz: { number },
    hyaw: { number },
    hstep: { number },
}
AnimMath.late = 0.09 -- seconds behind the match clock, just over one frame gap

function AnimMath.trailNew(): Trail
    return {
        count = 0, x = 0, z = 0, yaw = 0, step = 0,
        at = { 0, 0, 0, 0 }, hx = { 0, 0, 0, 0 }, hz = { 0, 0, 0, 0 }, hyaw = { 0, 0, 0, 0 }, hstep = { 0, 0, 0, 0 },
    }
end

-- A foe whose snout reaches `need` studs before its middle, `far` studs from the body it looks at: how much further back it is drawn, so that
-- the jaws end at the armour and not behind it. Only the picture moves; where it stands and what it hits is the server's.
function AnimMath.standOff(x: number, z: number, yaw: number, atX: number, atZ: number, need: number): (number, number)
    local dx, dz = x - atX, z - atZ
    local far = math.sqrt(dx * dx + dz * dz)
    if far >= need or far < 0.01 then return 0, 0 end
    local faces = math.clamp(-(math.sin(yaw) * dx - math.cos(yaw) * dz) / far, 0, 1) -- a back or a flank has no snout
    local more = (need - far) * faces
    return dx / far * more, dz / far * more
end
function AnimMath.trailStep(k: Trail, x: number, z: number, yaw: number, step: number, stamp: number, t: number, dt: number)
    if x ~= x or z ~= z or yaw ~= yaw then
        return
    end
    local at, hx, hz, hyaw, hstep = k.at, k.hx, k.hz, k.hyaw, k.hstep
    local fresh = k.count == 0
    if fresh or stamp ~= at[1] then
        if fresh or stamp < at[1] or stamp - at[1] > 0.6 or (x - hx[1]) ^ 2 + (z - hz[1]) ^ 2 > 45 * 45 then
            -- A new foe, a new match, a replay jump or a dive: nothing to glide from.
            fresh = true
            k.count = 0
        end
        for i = math.min(k.count, 3), 1, -1 do
            at[i + 1], hx[i + 1], hz[i + 1], hyaw[i + 1], hstep[i + 1] = at[i], hx[i], hz[i], hyaw[i], hstep[i]
        end
        at[1], hx[1], hz[1], hyaw[1], hstep[1] = stamp, x, z, yaw, step
        k.count = math.min(4, k.count + 1)
    end
    local when, i = t - AnimMath.late, 1
    while i < k.count and at[i + 1] > when do
        i += 1
    end
    local px, pz, pyaw, pstep = hx[i], hz[i], hyaw[i], hstep[i]
    if i < k.count then
        local u = AnimMath.clamp((when - at[i + 1]) / (at[i] - at[i + 1]), 0, 1)
        local j = i + 1
        px = hx[j] + (px - hx[j]) * u
        pz = hz[j] + (pz - hz[j]) * u
        pyaw = hyaw[j] + AnimMath.wrapAngle(pyaw - hyaw[j]) * u
        pstep = hstep[j] + (pstep - hstep[j]) * u
    end
    if fresh then
        k.x, k.z, k.yaw, k.step = px, pz, pyaw, pstep
        return
    end
    -- Only enough smoothing to hide a frame that came late.
    local ease = 1 - math.exp(-30 * AnimMath.clamp(dt, 0, 0.1))
    k.x += (px - k.x) * ease
    k.z += (pz - k.z) * ease
    k.yaw += AnimMath.wrapAngle(pyaw - k.yaw) * ease
    k.step = if math.abs(pstep - k.step) > 6 then pstep else k.step + (pstep - k.step) * ease
end

return AnimMath
