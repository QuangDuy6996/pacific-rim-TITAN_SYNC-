--!strict
local W = require(script.Parent.Port)
local C = require(game.ReplicatedStorage.Titan.Config)
local M = require(script.Parent.AnimMath)
local Gait = require(script.Parent.Gait)(M)
local Hero = require(script.Parent.HeroRig)

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local dark = Color3.fromHex("142135")
local trim = Color3.fromHex("688299")
local white = Color3.fromHex("e0e8ec")
local amber = Color3.fromHex("ffb447")
local colCritical = Color3.fromHex("ff6b2b")
local colOverdrive = Color3.fromHex("8cfaff")
local colHot = Color3.fromHex("ff334b")
local colVent = Color3.fromHex("a8f2ff")
local colDead = Color3.fromHex("263440")
local colLowPower = Color3.fromHex("3c5e6e")
local colCoreOpen = Color3.fromHex("ffef66")
local colWarnRush = Color3.fromHex("ff6b3d")
local colWarnShock = Color3.fromHex("e04dff")
local colWarnAcid = Color3.fromHex("baff3b")
local colRoar = Color3.fromHex("ff5296")
local neon = Enum.Material.Neon
local SIDES = { -1, 1 }

local HIP = { [-1] = "hip-1", [1] = "hip1" }
local SHIN = { [-1] = "shin-1", [1] = "shin1" }
local FOOT = { [-1] = "foot-1", [1] = "foot1" }
local PISTON = { [-1] = "piston-1", [1] = "piston1" }
local ARM = { [-1] = "arm-1", [1] = "arm1" }
local HAND = { [-1] = "hand-1", [1] = "hand1" }
local colLamp = Color3.fromHex("ffffff")
local colBeam = Color3.fromHex("bceeff")
local colPort = Color3.fromHex("ff334b")
local colStar = Color3.fromHex("46ff96")

-- Height of the lowest corner of a shin when the hip is hipY high. Same numbers as the blocks themselves: the shin is
-- 3.8 x 4.1 x 3.5 with its middle 2.75 below the knee, the guard reaches 2.95 out in front of the knee.
local function shinLow(hipY: number, side: number, footY: number, footZ: number): number
    local down = hipY - footY
    local drop = math.sqrt(side * side + down * down)
    local kneeY, _, _, pitch = M.solveLeg2D(drop, 0, 0, footZ, 6.4, 6.4)
    local c, s = math.cos(pitch), math.abs(math.sin(pitch))
    local corner = math.min(math.min(-4.8 * c, -0.7 * c) - 1.8 * s, -1.6 * c - 2.95 * s)
    local roll = math.atan2(side, down)
    return hipY + (kneeY - drop + corner) * math.cos(roll) - 1.9 * math.abs(math.sin(roll))
end

local function rig(foe: boolean, id: number, tint: number?)
    local root = Instance.new("Model")
    root.Name = if foe then C.foes[id].name else C.frames[id].name
    root.Parent = workspace

    local accent = Color3.fromHex(string.format("%06x", if foe then C.foes[id].color else C.frames[id].color))
    if not foe and tint and tint > 0 then
        accent = Color3.fromHex(({ "f4ffff", "40b7ff", "be72ff", "ffbb30", "ff4379", "58ff9b" })[tint])
    end

    local parts: { BasePart } = {}
    local offsets: { CFrame } = {}
    local joints: { string } = {}
    local frames: { CFrame } = {}
    local lit: { BasePart } = {}
    local chestCoreLit: { BasePart } = {}
    local headlightBeams: { BasePart } = {}
    local headLamps: { BasePart } = {}
    local navLamps: { BasePart } = {}
    local emergencyLamps: { BasePart } = {}
    local sleeves: { any } = {} -- the pilot's own arms, with how clear they normally are
    local headlightSpot: any = nil
    local foePlateParts: { { BasePart } } = { {}, {}, {} }

    local function add(
        j: string,
        x: number,
        y: number,
        z: number,
        a: number,
        b: number,
        c: number,
        col: Color3,
        angle: CFrame?,
        light: boolean?,
        shape: string?,
        plateGroup: number?
    ): Part
        local p = W.box(root, V(a, b, c), F(0, -100, 0), col, if light then neon else nil, shape)
        if light then
            table.insert(lit, p)
        end
        if plateGroup and foePlateParts[plateGroup] then
            table.insert(foePlateParts[plateGroup], p)
        end
        table.insert(parts, p)
        table.insert(offsets, F(x, y, z) * (angle or F()))
        table.insert(joints, j)
        table.insert(frames, F(0, -100, 0))
        return p
    end

    -- Lamps with a colour of their own. They stay out of the lit list, which follows the reactor.
    local function lamp(
        list: { BasePart },
        j: string,
        x: number,
        y: number,
        z: number,
        a: number,
        b: number,
        c: number,
        col: Color3,
        angle: CFrame?
    ): Part
        local p = add(j, x, y, z, a, b, c, col, angle)
        p.Material = neon
        table.insert(list, p)
        return p
    end

    local S = if foe then ({ 1, 1.15, 1.75 })[id] else ({ 1, 0.92, 1.07, 1.02, 0.95, 1.04 })[id]
    local profile = M.profile(id)

    local fit = if foe then nil else Hero.find(id)
    if fit then
        -- Imported meshes on the same joints. Their lamps join the same lists, so they dim and blink alike.
        Hero.dress(fit, root, function(p: any, offset: CFrame, joint: string, role: string)
            table.insert(parts, p)
            table.insert(offsets, offset)
            table.insert(joints, joint)
            table.insert(frames, F(0, -100, 0))
            if role == "Energy" then
                table.insert(lit, p)
            elseif role == "Lamp" then
                table.insert(headLamps, p)
            elseif role == "Port" then
                table.insert(navLamps, 1, p)
            elseif role == "Starboard" then
                table.insert(navLamps, p)
            elseif role == "Warning" then
                table.insert(emergencyLamps, p)
            end
        end)
        local host = add("Torso", 0, 4.5, -4.8, 4.8, 0.65, 0.55, colLamp)
        host.Transparency = 1
        headlightSpot = W.spot(host)
        for _, side in ipairs(SIDES) do
            local beam = lamp(headlightBeams, "Torso", side * 3.6, 2.3, -14.5, 2.4, 2.0, 20.0, colBeam, A(-0.22, side * 0.08, 0))
            beam.Transparency = 1
        end
    elseif not foe then
        local armor = if id == 1
            then white
            elseif id == 2 then Color3.fromHex("a73329")
            elseif id == 3 then Color3.fromHex("bf8534")
            elseif id == 4 then trim
            elseif id == 5 then white
            else Color3.fromHex("655080")

        -- Hông / khung chậu tách riêng khỏi thân trên (pelvis dẫn chuyển động trước torso)
        add("pelvis", 0, 0, 0, 8.2, 3.1, 5.2, dark)
        add("pelvis", 0, 1.7, 0, 6.0, 2.8, 4.1, trim)

        -- Thân trên (torso xoay trễ có quán tính sau pelvis)
        add("body", 0, 0, 0, 9, 7.5, 6, dark)
        add("body", 0, 2, -0.3, 12, 4, 6, armor, A(0.1, 0, 0))
        add("body", 0, 0.2, -3.4, 4.2, 4.2, 1, dark, A(0, 0, 0.78))
        table.insert(chestCoreLit, add("body", 0, 0.2, -4, 2.6, 2.6, 0.55, accent, A(0, 0, 0.78), true))
        table.insert(chestCoreLit, add("body", 0, 0.2, -4.3, 1.2, 1.2, 0.36, white, A(0, 0, 0.78), true))
        add("body", 0, 0, 3.1, 4, 6, 2, dark)
        for i = -1, 1 do
            add("body", 0, i * 1.4, 4.2, 3.2, 0.46, 0.26, accent, nil, true)
        end
        -- Đèn pha ngực (Headlights) + SpotLight chính không đổ bóng + chùm sáng xuyên mưa sương (tắt ở Lite/LOD 2)
        headlightSpot = W.spot(lamp(headLamps, "body", 0, 2.3, -3.5, 4.8, 0.65, 0.55, colLamp))
        for _, side in ipairs({ -1, 1 }) do
            lamp(headLamps, "body", side * 4.4, 2.7, -3.3, 1.35, 0.55, 0.45, colLamp)
            local beam = lamp(headlightBeams, "body", side * 2.4, 1.1, -13.5, 2.4, 2.0, 20.0, colBeam, A(-0.22, side * 0.08, 0))
            beam.Transparency = 1
            lamp(navLamps, "body", side * 4.6, 5.1, 2.6, 0.48, 0.48, 0.48, if side < 0 then colPort else colStar)
            lamp(emergencyLamps, "body", side * 2.5, 3.3, 3.6, 0.9, 0.38, 0.35, amber)
        end

        -- Đầu buồng lái
        add("head", 0, 0, 0, 3.8, 3.2, 3.5, dark)
        add("head", 0, 1, 0, 4, 1.45, 3.8, armor)
        add("head", 0, 0.08, -1.85, 3.7, 0.54, 0.42, accent, nil, true)
        add("head", 0, -1, -1.4, 1.6, 1.3, 1.3, trim)

        for _, i in ipairs({ -1, 1 }) do
            local leg = "hip" .. i
            local shin = "shin" .. i
            local piston = "piston" .. i
            local arm = "arm" .. i
            local hand = "hand" .. i
            add("head", i * 1.95, 1.2, 0, 0.48, 3.7, 0.68, armor, A(0.18, 0, -i * 0.14))
            add("body", i * 4, 1, -3.3, 3.4, 0.4, 0.35, accent, A(0, 0, i * 0.24), true)
            add("body", i * 4, 2, 3, 2.3, 7, 2.5, trim, A(-0.21, 0, 0))
            add("body", i * 4, 5.3, 2.3, 1.7, 0.5, 2, accent, nil, true)

            -- Đùi & cẳng chân
            add(leg, 0, -2.7, 0, 3.5, 5.6, 4, trim)
            add(leg, i * 0.4, -2.5, -0.4, 3.65, 4, 4, armor, A(0, 0, 0.08 * i))
            add(shin, 0, 0, 0, 4, 3.5, 4.2, dark)
            add(shin, 0, -0.2, -2, 3.4, 2.9, 1.2, armor, A(-0.26, 0, 0))
            add(shin, 0, -2.75, 0.05, 3.8, 4.1, 3.5, armor)
            add(shin, i * 1.9, -2.5, 0.5, 0.76, 4, 0.76, dark)
            -- Piston cơ khí tách khớp riêng để co giãn theo góc gập gối
            add(piston, 0, 0, 0, 0.56, 2.3, 0.56, white)

            -- Bàn chân
            add("foot" .. i, 0, 0.95, -1.1, 4.7, 2.1, 7, dark)
            add("foot" .. i, 0, 1.7, -2.2, 4.3, 1.6, 4.2, armor, A(-0.16, 0, 0))

            -- Vai, cánh tay & bàn tay
            add(arm, 0, -2.3, 0, 3.9, 7, 4, dark)
            add(arm, i * 0.25, 0.35, 0, if id == 3 then 6.5 else 5, 4.3, 6.4, armor, A(0, 0, -i * 0.19))
            add(arm, 0, 0.6, -3.24, 3, 0.57, 0.36, accent, nil, true)
            add(arm, i * 2, -2.3, 0.1, 0.68, 3.2, 2, trim)
            add(hand, 0, -2.5, 0, 4.2, 5, 4.5, armor, A(0, 0, 0.09 * i))
            add(hand, 0, -2.7, -2.33, 1, 3, 0.5, accent, nil, true)
            add(hand, 0, -6, 0, 4.1, 3.6, 4.4, dark)
            for j = -1, 1 do
                add(hand, j * 1.2, -6.8, -2, 1, 1.65, 1, trim)
            end

            -- Vũ khí / trang bị đặc trưng 6 khung máy
            if id == 4 then
                add("body", i * 4.8, 5.2, -3, 2.8, 2.8, 15, dark, A(0.12, 0, 0))
                add("body", i * 4.8, 6.1, -10.5, 1.4, 1.4, 0.5, accent, nil, true)
            elseif id == 5 then
                add("body", i * 8, 5, 4, 11, 1.8, 3, white, A(0, 0, i * 0.52))
                add("body", i * 10, 6, 2, 7, 0.62, 0.68, accent, A(0, 0, i * 0.52), true)
            elseif id == 6 then
                for k = -1, 1, 2 do
                    add(hand, i * 2, -6, k * 2, 1, 6, 1.25, accent, A(k * 0.19, 0, 0), true)
                end
            elseif id == 2 then
                add(hand, i * 2.1, -6, -0.4, 0.64, 12, 2, trim, A(0.12, 0, 0))
                add(hand, i * 2.2, -6, -1.4, 0.42, 12, 0.38, accent, A(0.12, 0, 0), true)
            elseif id == 3 and i < 0 then
                add(hand, -2, -3, 0, 2, 11, 8, dark)
                add(hand, -3.1, -3, 0, 0.38, 9, 6, armor)
                add(hand, -3.45, -3, 0, 0.4, 8, 1, accent, nil, true)
            elseif id == 3 then
                for j = -1, 1 do
                    add(arm, j * 1.6, 3.2, 0, 1.2, 1.5, 6, dark)
                    add(arm, j * 1.6, 3.2, -3, 0.96, 1, 0.3, amber, nil, true)
                end
            end
        end
    else
        local shell = if id == 2
            then Color3.fromHex("327e65")
            elseif id == 1 then Color3.fromHex("654355")
            else Color3.fromHex("492450")
        add("body", 0, 0, 0, 13, 11, 22, dark, nil, false, "Ball")
        -- Lõi ngực quái (sáng rực khi vỡ giáp ngực / lộ lõi)
        table.insert(chestCoreLit, add("body", 0, -1.5, -9.2, 5.2, 4.4, 2.2, accent, nil, true, "Ball"))
        for j = -2, 2 do
            add("body", 0, 3, j * 3.6, 13 - math.abs(j) * 1.5, 5, 5, shell, A(0.23, 0, 0), false, nil, 1)
            add("body", 0, 6, j * 3.6, 1.5, if id == 3 then 8 else 5, 2, accent, A(0.54, 0, 0), true)
        end
        add("head", 0, 0, -2, 9, 6, 10, shell, A(0.14, 0, 0))
        add("head", 0, -1.8, -5, 8, 2, 6, dark)
        add("jaw", 0, -0.6, -4, 7, 1.5, 8, trim)
        add("jaw", 0, 0.24, -4, 5, 0.4, 6, accent, nil, true)
        for j = -2, 2 do
            add("head", j * 1.55, -2.8, -7, 0.7, 2.2, 0.7, white, A(0.17, 0, 0))
        end
        for _, i in ipairs({ -1, 1 }) do
            add("head", i * 2.7, 0.7, -7.2, 2.5, 0.85, 0.58, accent, A(0, 0, i * 0.23), true)
            add("head", i * 4, 2, -3, 1.5, 7, 2, white, A(0.8, 0, -i * 0.42))
            for j = -2, 2 do
                add("body", i * 5.3, 0.4, j * 3.4, 2.1, 6, 2.4, shell, A(0.34, 0, i * 0.36), false, nil, 1)
                add("body", i * 6.35, 0.5, j * 3.4, 0.68, 4, 1, accent, A(0.35, 0, i * 0.38), true)
            end
            if id == 2 then
                add("head", i * 4, -1, -0.5, 4, 5, 5, accent, nil, true, "Ball")
            end
            for _, k in ipairs({ -1, 1 }) do
                local name = "paw" .. i .. k
                add(name, 0, -2, 0, 4.1, 6, 5, shell, A(-0.4, 0, i * 0.27), false, nil, 2)
                add(name, i, -5, 0.6, 3.4, 5, 3.8, dark, A(0.44, 0, 0))
                for n = -1, 1 do
                    add(name, i + n, -7.4, -1.4, 0.75, 1, 4, white, A(-0.26, 0, 0))
                end
            end
        end
        for j = 1, 6 do
            add("tail" .. j, 0, 0, 2, 6 - j * 0.65, 5 - j * 0.55, 5, shell, nil, false, nil, 3)
            add("tail" .. j, 0, 2, 2, 1, 3, 1.7, accent, A(0.48, 0, 0), true)
        end
    end

    -- Trạng thái hoạt ảnh cấp phát sẵn (zero-allocation trong draw)
    local pose: { [string]: CFrame } = {}
    local track = M.trackNew()
    local trail = M.trailNew()
    local gait = Gait.new()
    local plan: any = if foe then nil else Gait.setup(profile, C.frames[id].speed, S)
    local shoes: any = nil -- footprints as the hero meshes need them
    if fit then
        plan.spread += Hero.spread * S
        plan.lift *= 0.6 -- shorter shins fold too far at the height the built-in legs step
        shoes = { [-1] = {}, [1] = {} }
    end
    local dipSpring = M.springNew(0)
    local torsoYawSpring = M.springNew(0)
    local pitchSpring = M.springNew(0)
    local lagSpring = M.springNew(0)
    local lastForward = 0
    local lastHitAt = 0
    local lastLightKey = ""
    local lastLampKey = -1
    local lastPlateState = 0
    local lastPhase = 1
    local lastFoeT = -1
    local roarUntil = 0
    local ankleX: { [number]: number } = { [-1] = -2.58, [1] = 2.58 }
    local ankleY: { [number]: number } = { [-1] = 0, [1] = 0 }
    local ankleZ: { [number]: number } = { [-1] = 0, [1] = 0 }
    -- Read by Play: where the chassis is drawn, its footfalls, and whether the camera sits inside it.
    local self: any = { root = root, key = id, lights = lit, gait = gait, x = 0, z = 0, yaw = 0, inside = false, hero = fit ~= nil, size = S }
    local strikeYaw = 0
    local strikeBuf: M.StrikeSample = {
        phase = 0,
        extension = 0,
        torsoTwist = 0,
        hipLead = 0,
        weightDrop = 0,
        recoil = 0,
    }

    local function applyLights(col: Color3, key: string)
        if lastLightKey == key then
            return
        end
        lastLightKey = key
        for _, p in ipairs(lit) do
            p.Color = col
        end
    end

    -- stamp is the match time m belongs to. Left out, m is taken as current.
    local function draw(m: any, t: number, dt: number, lod: number?, stamp: number?)
        local detail = lod or 0
        local safeDt = M.clamp(dt, 0.001, 0.1)
        if foe then
            M.trailStep(trail, m.x, m.z, m.yaw, m.step or 0, stamp or t, t, safeDt)
        else
            M.trackStep(track, m.x, m.z, m.yaw, m.step or 0, stamp or t, t, safeDt, 16 - profile.mass * 3.5, m.vx, m.vz)
        end
        local place = if foe then trail else track
        local base = F(place.x, 0, place.z) * A(0, -place.yaw, 0)
        self.x, self.z, self.yaw = place.x, place.z, place.yaw
        local hit = if (m.hit or 0) > 0 then M.clamp(1 - (t - m.hit) / 0.38, 0, 1) else 0

        if not foe then
            local fall = if m.hp <= 0 then 1 else 0
            local dashing = (m.dash or 0) > t
            local guarding = (m.guard or 0) > t
            local venting = m.mode == "Vent"
            local locked = m.mode == "Hot" or m.mode == "Lock"
            local overdrive = (m.od or 0) > t
            local critical = m.mode == "Critical"

            -- 1. Phản ứng đèn năng lượng theo trạng thái lò phản ứng & hư hại ngực
            local lightCol = accent
            local lightKey = "Base"
            if fall > 0 then
                lightCol = colDead
                lightKey = "Dead"
            elseif critical then
                lightCol = if math.sin(t * 14) > 0 then colCritical else amber
                lightKey = if math.sin(t * 14) > 0 then "CritA" else "CritB"
            elseif overdrive then
                lightCol = colOverdrive
                lightKey = "OD"
            elseif locked then
                lightCol = colHot
                lightKey = "Hot"
            elseif venting then
                lightCol = colVent
                lightKey = "Vent"
            elseif (m.energy or 100) < 10 then
                lightCol = colLowPower
                lightKey = "LowPwr"
            elseif (m.chest or 100) < 30 and math.sin(t * 19) > 0.65 then
                lightCol = colDead
                lightKey = "ChestFlicker"
            end
            applyLights(lightCol, lightKey)

            -- 2. Trúng đòn: thân lún xuống một lần cho mỗi đòn, không phụ thuộc tốc độ khung hình
            if (m.hit or 0) ~= lastHitAt then
                lastHitAt = m.hit or 0
                if hit > 0 then
                    dipSpring.velocity -= 20 * profile.mass
                end
            end

            -- 3. Đường cong chiến đấu 4 pha + Chuỗi 3 đòn + Song đao Striker nhát chém thứ 2
            local act = m.action or ""
            local chainStep = m.chain or 0
            local finisherMult = if (act == "Left" or act == "Right") and chainStep >= 3 then 1.24 else 1.0
            local strike = M.strikeCurveInto(strikeBuf, act, t, m.start or 0, m.when or 0, m.ready or 0, profile.mass * finisherMult)
            local lead = if act == "Left" or act == "Pin" then -1 else 1
            local reelAmt = if (m.reel or 0) > t then M.clamp((m.reel - t) / 0.3, 0, 1) else 0
            local bladeEcho = if id == 2 and (act == "Left" or act == "Right") and not guarding
                then M.bladeEchoCurve(t, m.when or 0, 0.14)
                else 0
            local braced = guarding or act == "Pin" or act == "Gun" or act == "Burst" or act == "Pull"

            -- 4. Bước chân: chân đã đặt xuống thì đứng yên, hông và chân quay theo hướng đi
            local legDamaged = (m.leg or 100) < 25
            local armDamaged = (m.arm or 100) < 30
            local falls = gait.falls
            Gait.step(
                gait,
                plan,
                track.x,
                track.z,
                track.yaw,
                track.vx,
                track.vz,
                (if guarding then 0.45 elseif braced then 0.3 else 0) * S,
                dashing,
                if legDamaged then 0.55 else 1,
                fall > 0,
                safeDt
            )
            if gait.falls ~= falls and fall == 0 then
                dipSpring.velocity -= profile.dipDepth * 12 * gait.fallPower
            end
            local walk, step = gait.pace, gait.phase

            -- Đèn pha, chùm sáng, đèn khẩn cấp: tắt khi máy gục, cạn pin, đồ họa nhẹ, hoặc camera ở trong buồng lái
            local powered = fall == 0 and (m.energy or 100) >= 8
            local warnMode = critical or locked or armDamaged or (m.leg or 100) < 30 or (m.chest or 100) < 30
            local blink = warnMode and math.sin(t * 7) > 0
            local lampKey = (if powered then 1 else 0)
                + (if detail == 0 then 2 elseif detail == 1 then 4 else 0)
                + (if self.inside then 8 else 0)
                + (if fall > 0 then 16 elseif blink then 32 elseif warnMode then 64 else 0)
            if lampKey ~= lastLampKey then
                lastLampKey = lampKey
                if headlightSpot then
                    headlightSpot.Enabled = powered and detail == 0
                end
                for _, p in ipairs(headLamps) do
                    p.Color = if powered then colLamp else colDead
                end
                for _, p in ipairs(headlightBeams) do
                    p.Transparency = if not powered or detail >= 2 or self.inside then 1 elseif detail == 0 then 0.87 else 0.92
                end
                for i, p in ipairs(navLamps) do
                    p.Color = if fall > 0 then colDead elseif i == 1 then colPort else colStar
                end
                for _, p in ipairs(emergencyLamps) do
                    p.Color = if fall > 0 then colDead elseif blink then colCritical elseif warnMode then colHot else accent
                end
                -- From the cockpit a fist can cover a third of an attack ring, so the arms turn half clear there.
                for _, a in ipairs(sleeves) do
                    a.part.Transparency = if self.inside then math.max(0.5, a.clear) else a.clear
                end
            end

            -- 5. Hông theo chân, thân trên theo sau với quán tính và luôn hướng về đối thủ
            local fX, fZ, rX, rZ = M.yawBasis(track.yaw)
            local forward = track.vx * fX + track.vz * fZ
            local fwdVel = M.clamp(forward / 30, -1, 1.4)
            local latVel = M.clamp((track.vx * rX + track.vz * rZ) / 30, -1.2, 1.2)
            local _, _, gaitHipRoll, gaitArmSwing = M.gaitSample(step, walk, profile.mass)
            -- Tăng tốc thì thân trễ lại phía sau, hãm lại thì thân lao tới
            local pull = M.clamp((forward - lastForward) / safeDt * 0.0012, -0.16, 0.16) * profile.mass
            lastForward = forward
            local lag = M.springStep(lagSpring, pull, profile.stiffness * 0.75, profile.damping * 0.95, safeDt)

            local hipCos, hipSin = math.cos(gait.legYaw), math.sin(gait.legYaw)
            local hipFX, hipFZ, hipRX, hipRZ = M.yawBasis(track.yaw + gait.legYaw)
            local sway = -math.cos(step) * 0.42 * walk * (if gait.air then 0 else 1)
            local swayRoll = gaitHipRoll
                - latVel * (if dashing then 0.24 else 0.11)
                + (if legDamaged then 0.11 else 0)
            local tilt = 2.58 * math.sin(swayRoll) * hipCos -- how far the roll lifts the right hip and drops the left
            local reach = math.huge
            for _, i in ipairs(SIDES) do
                local f = gait.feet[i]
                local dx, dz = (f.x - track.x) / S, (f.z - track.z) / S
                local out = dx * hipRX + dz * hipRZ - sway
                local ahead = dx * hipFX + dz * hipFZ
                if f.pitch < 0 then
                    ahead += 4.6 * (1 - math.cos(f.pitch)) -- a sole tipped forward turns about its toe
                end
                local rise = f.lift / S + Gait.clearance(f.pitch)
                ankleX[i], ankleY[i], ankleZ[i] = out, rise, -ahead
                local flat = (out - i * 2.58) ^ 2 + ahead * ahead
                reach = math.min(reach, rise + math.sqrt(math.max(9, 12.7 * 12.7 - flat)) - i * tilt)
            end

            local targetDip = -strike.weightDrop
                - (if venting then 1.05 elseif guarding then 0.78 elseif dashing then 0.92 else 0)
                - (if legDamaged then 0.55 else 0)
                - fall * 6.2
                - walk * 0.8
            local dynDip = M.springStep(dipSpring, targetDip, profile.stiffness, profile.damping, safeDt)
            local idleBreath = math.sin(t * (2.2 / profile.mass)) * 0.16 * (1 - fall)
            local pelvisY = math.min(12.1 + dynDip + idleBreath, reach)
            if fall > 0 then
                -- A wreck comes to rest on its knees, not in the ground.
                for _, i in ipairs(SIDES) do
                    for _ = 1, 20 do
                        if shinLow(pelvisY + i * tilt, ankleX[i] - i * 2.58, ankleY[i], ankleZ[i]) >= -0.35 then
                            break
                        end
                        pelvisY += 0.3
                    end
                end
                pelvisY = math.min(pelvisY, reach)
            end

            local hipYaw = lead * strike.hipLead + (m.aim or 0) * 0.12 + walk * math.sin(step) * 0.06
            local pelvisPitch = -0.09 * fwdVel + lag * 0.5 - (if dashing then 0.18 else 0) + hit * 0.14 - fall * 0.42
            local spine = F(sway * hipCos, pelvisY, sway * hipSin) * A(pelvisPitch, 0, swayRoll)
            pose.pelvis = spine * A(0, hipYaw - gait.legYaw, 0)

            -- The blow's own curve already lets the chest follow the hips. Through the soft spring as well it came a
            -- third of a second after the hit, so it only gets enough smoothing to survive a blow that is broken off.
            strikeYaw += (lead * (strike.torsoTwist * finisherMult - bladeEcho * 0.52) - strikeYaw) * (1 - math.exp(-40 * safeDt))
            local targetTorsoYaw = (m.aim or 0) * 0.34 - walk * math.sin(step) * 0.04 * gait.ahead
            local torsoYaw = M.springStep(torsoYawSpring, targetTorsoYaw, profile.torsoLag * 9, profile.damping, safeDt) + strikeYaw
            local targetTorsoPitch = -0.10 * fwdVel
                + lag * 1.25
                - (if dashing then 0.18 elseif venting then 0.20 elseif act == "Pull" then -0.18 else 0)
                + hit * (if guarding then 0.16 else 0.24)
                + reelAmt * 0.28
                + strike.recoil * 0.20
                - fall * 0.35
            local torsoPitch = M.springStep(pitchSpring, targetTorsoPitch, profile.stiffness * 0.9, profile.damping, safeDt)
            local torso = spine * F(0, 4.9, 0) * A(torsoPitch, torsoYaw, -swayRoll * 0.32 - latVel * 0.06)
            pose.body = torso

            local headPitch = (if venting then 0.18 else 0) + (if fall > 0 then -0.45 else 0) + hit * 0.15 + reelAmt * 0.18
            pose.head = torso * F(0, 5.4, -0.25) * A(headPitch, (m.aim or 0) * 0.32 + reelAmt * math.sin(t * 28) * 0.12, 0)

            -- 6. Giải IK chân 2 đoạn trong mặt phẳng đi qua hông và bàn chân, kể cả khi chân dang ngang
            local hips = F(sway * hipCos, 0, sway * hipSin) * A(0, -gait.legYaw, 0)
            for _, i in ipairs(SIDES) do
                local hipY = pelvisY + i * tilt
                local out, footY, footZ = ankleX[i], ankleY[i], ankleZ[i]
                local side, down = out - i * 2.58, hipY - footY
                local drop = math.sqrt(side * side + down * down)
                local kneeY, kneeZ, hipPitch, shinPitch = M.solveLeg2D(drop, 0, 0, footZ, 6.4, 6.4)
                local plane = hips * F(i * 2.58, hipY, 0) * A(0, 0, math.atan2(side, down))
                pose[HIP[i]] = plane * A(hipPitch, 0, 0)
                local shin = plane * F(0, kneeY - drop, kneeZ) * A(shinPitch, 0, 0)
                pose[SHIN[i]] = shin
                local f = gait.feet[i]
                pose[FOOT[i]] = hips * F(out, footY, footZ) * A(0, track.yaw + gait.legYaw - f.yaw, 0) * A(f.pitch, 0, 0)

                local bendRatio = M.clamp((hipPitch - shinPitch) * 0.7, -0.45, 0.85)
                pose[PISTON[i]] = shin * F(i * 1.94, -1.15 - bendRatio * 0.75, 0.52)
            end

            -- 7. Hoạt ảnh vai & cánh tay: vung ngược chân có độ trễ vai, phản lực va chạm & hấp thụ lực Guard
            local guardAmt = if guarding then 1 else 0
            local ventAmt = if venting then 1 else 0
            local dashAmt = if dashing then 1 else 0
            local counterReady = if (m.counter or 0) > t then 1 else 0
            local impactKick = if (m.impact or 0) > 0 and t - m.impact < 0.14
                then (1 - (t - m.impact) / 0.14) * 0.28
                else 0
            local guardPush = if guarding and hit > 0 then hit * 0.34 else 0

            for _, i in ipairs(SIDES) do
                local isStrikeArm = (i == lead) or act == "Pin" or act == "Pull" or act == "Burst" or act == "Finish"
                local echoArm = if i == -lead then bladeEcho else 0
                local armExt = if isStrikeArm
                    then strike.extension * finisherMult
                    elseif echoArm > 0 then echoArm * 1.15
                    else -strike.extension * 0.28
                local recoilPull = if (i == 1 or act == "Burst") then strike.recoil else 0
                local dmgDroop = if armDamaged and i == 1 and not isStrikeArm
                    then -0.34 + math.sin(t * 16) * 0.05
                    else 0

                local shPitch = 0.10
                    + i * gaitArmSwing * gait.ahead
                    + 1.32 * armExt
                    - (if isStrikeArm then impactKick else 0)
                    - 0.42 * recoilPull
                    + 0.88 * guardAmt
                    - guardPush
                    - 0.52 * dashAmt
                    - 0.25 * ventAmt
                    - 0.35 * reelAmt
                    + (if act == "Pin" then 0.25 elseif act == "Pull" then -0.20 * armExt else 0)
                    + dmgDroop

                local shRoll = i
                    * (
                        0.15
                        + 0.22 * guardAmt
                        + 0.36 * ventAmt
                        + 0.34 * reelAmt
                        - 0.48 * echoArm
                        + (if act == "Burst" then 0.42 * math.max(0, 1 - armExt) else 0)
                        - (if act == "Pin" then 0.24 else 0)
                        + (if armDamaged and i == 1 then 0.18 else 0)
                    )

                local armCf = torso * F(i * 7, 2, 0) * A(shPitch, 0, shRoll)
                pose[ARM[i]] = armCf

                local elPitch = 0.52
                    - 0.46 * armExt
                    + 0.55 * recoilPull
                    + 1.32 * guardAmt
                    + 0.45 * dashAmt
                    + 0.30 * counterReady * (if i == 1 then 1 else 0)
                    - (if act == "Gun" and i == 1 then 0.48 else 0)
                    - (if armDamaged and i == 1 then 0.28 else 0)

                local elRoll = -i * (0.35 * guardAmt + (if act == "Pin" then 0.25 else 0))
                pose[HAND[i]] = armCf * F(0, -5.1, 0) * A(elPitch, 0, elRoll)
            end

            if fit then
                for _, i in ipairs(SIDES) do
                    local f, at = gait.feet[i], shoes[i]
                    local dx, dz = (f.x - track.x) / S, (f.z - track.z) / S
                    at.x, at.z = dx * rX + dz * rZ, -(dx * fX + dz * fZ)
                    at.lift, at.turn, at.pitch = f.lift / S, track.yaw - f.yaw, f.pitch
                    at.down = if f.planted then 1 else M.clamp(1 - f.lift / (0.8 * S), 0, 1)
                end
                Hero.solve(pose, shoes)
            end
        else
            local step = trail.step
            -- QUÁI VẬT & BOSS (Razorback, Venomjaw, Leviathan): quán tính, báo đòn, Crush, chuyển pha gầm, trượt đà, nhảy né, giáp vỡ & lộ lõi
            local wind = if m.state == "Wind" then 1 else 0
            local isCrush = wind > 0 and m.attack == "Crush"
            local dive = m.state == "Dive"
            local airborne = (m.air or 0) > t
            local stunned = (m.stun or 0) > t
            local limp = (m.limp or 0) > t
            local tailBroken = (m.tail or 0) > t
            local coreOpened = (m.opened or 0) > t or (isCrush and m.exposed == true)
            local skidding = (m.skidUntil or 0) > t
            local hopping = (m.hopUntil or 0) > t
            local poiseHigh = (m.poiseMax or 0) > 0 and ((m.poise or 0) / math.max(1, m.poiseMax)) >= 0.75

            -- Phát hiện chuyển pha Leviathan để kích hoạt hoạt ảnh gầm 1.4s (tự reset nếu t nhảy ngược khi Replay)
            local curPhase = m.phase or 1
            if t < lastFoeT or roarUntil - t > 2.0 then
                roarUntil = 0
                lastPhase = curPhase
            elseif id == 3 and curPhase > lastPhase then
                roarUntil = t + 1.4
            end
            lastFoeT = t
            lastPhase = curPhase
            local roaring = roarUntil > t

            -- Báo loại đòn trực tiếp qua đèn sống lưng/mắt quái vật (đồng bộ 100% e.unblockable & Crush)
            local foeCol = accent
            local foeKey = "FoeBase"
            if m.hp <= 0 then
                foeCol = colDead
                foeKey = "FoeDead"
            elseif roaring then
                foeCol = colRoar
                foeKey = "FoeRoar"
            elseif isCrush then
                if m.struck then
                    foeCol = colOverdrive
                    foeKey = "FoeCrushStruck"
                elseif m.exposed then
                    foeCol = colCoreOpen
                    foeKey = "FoeCrushExp"
                else
                    foeCol = colWarnShock
                    foeKey = "FoeCrush"
                end
            elseif wind > 0 then
                if m.attack == "Shock" or m.unblockable == true then
                    foeCol = colWarnShock
                    foeKey = "FoeShock"
                elseif m.attack == "Acid" then
                    foeCol = colWarnAcid
                    foeKey = "FoeAcid"
                else
                    foeCol = colWarnRush
                    foeKey = "FoeRush"
                end
            end
            applyLights(foeCol, foeKey)

            -- Phản ánh vỡ giáp từng bộ phận (plates[1..3]) & lõi Crush/opened trực tiếp lên mô hình 3D
            local plates = m.plates
            local plateMask = (if plates and (plates[1] or 1) <= 0 then 1 else 0)
                + (if plates and (plates[2] or 1) <= 0 then 2 else 0)
                + (if plates and (plates[3] or 1) <= 0 then 4 else 0)
                + (if coreOpened then 8 else 0)
                + (if isCrush and m.struck then 16 else 0)
            if plateMask ~= lastPlateState then
                lastPlateState = plateMask
                for g = 1, 3 do
                    local broken = plates ~= nil and (plates[g] or 1) <= 0
                    for _, p in ipairs(foePlateParts[g]) do
                        p.Transparency = if broken then 0.72 else 0
                    end
                end
                for _, p in ipairs(chestCoreLit) do
                    p.Color = if isCrush and m.struck then colOverdrive elseif coreOpened then colCoreOpen else accent
                end
            end

            local hopArc = if hopping then math.sin(M.clamp((m.hopUntil - t) / 0.2, 0, 1) * math.pi) * 3.4 else 0
            local crushLift = if isCrush then 3.2 else 0
            local roarLift = if roaring then 2.4 else 0
            local height = if dive
                then -21
                elseif m.hp <= 0 then 1.2
                elseif airborne then 16.5 + math.sin(t * 9) * 1.1
                else 8.0 + math.sin(t * 3) * 0.28 + hopArc + crushLift + roarLift - (if isCrush then 0 else wind * 1.35) - (if limp then 0.8 else 0) - (if skidding then 1.1 else 0)

            local spineTwist = hit * 0.42 * (if math.sin(t * 17) >= 0 then 1 else -1)
                + (if skidding then 0.26 else 0)
            local bodyPitch = hit * 0.34
                + (if isCrush then 0.36 elseif roaring then 0.32 else -0.22 * wind)
                + (if skidding then -0.28 else 0)
                + (if airborne then 0.48 elseif dive then -0.55 elseif stunned then -0.25 else 0)
            local bodyRoll = if stunned
                then math.sin(t * 11) * 0.28
                elseif skidding then 0.26
                elseif roaring then math.sin(t * 22) * 0.08
                elseif limp then 0.14 + math.sin(step) * 0.12
                else math.sin(step) * 0.068

            local body = F(0, height, 0) * A(bodyPitch, spineTwist, bodyRoll)
            pose.body = body
            local headShake = if poiseHigh then math.sin(t * 14) * 0.18 else 0
            pose.head = body
                * F(0, 1, -9)
                * A(
                    (if roaring then 0.55 elseif isCrush then 0.35 else 0.42 * wind) + 0.24 * hit - (if stunned then 0.32 else 0),
                    0.14 * math.sin(t) - spineTwist * 0.5 + headShake,
                    0
                )
            pose.jaw = pose.head * F(0, -2, 0) * A(-0.24 - (if roaring then 0.85 else 0.62 * wind) - 0.2 * hit, 0, 0)

            local pawSwing = if limp then 0.32 else 0.55
            for _, i in ipairs(SIDES) do
                for _, k in ipairs(SIDES) do
                    local flail = if airborne
                        then math.sin(t * 15 + i + k) * 0.75
                        elseif isCrush and k == -1 then 1.15 -- Hai chi trước giơ cao chuẩn bị Nghiền
                        elseif skidding then -0.55
                        else i * k * pawSwing * math.sin(step)
                    pose["paw" .. i .. k] = body * F(i * 5, 0, k * 5.6) * A(flail, 0, 0)
                end
            end

            local tailAmp = if tailBroken then 0.09 else 0.25
            local tail = body * F(0, 0, 8)
            for j = 1, 6 do
                tail = tail
                    * A(
                        if j < 3 then 0.22 else -0.13,
                        tailAmp * math.sin(t * 2.2 - j * 0.42) + wind * (if tailBroken then 0.08 else 0.32),
                        0
                    )
                pose["tail" .. j] = tail
                tail = tail * F(0, 0, 4)
            end
        end

        for i, j in ipairs(joints) do
            local cf = pose[j] * offsets[i]
            frames[i] = base * (cf.Rotation + cf.Position * S)
        end
        workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    end

    for i, p in ipairs(parts) do
        p.Size *= S
        local j = joints[i]
        if not foe and (j:find("^[Aa]rm") or j:find("^[Hh]and") or j:find("^UpperArm") or j:find("^Forearm") or j:find("^Elbow")) then
            table.insert(sleeves, { part = p, clear = p.Transparency })
        end
    end

    local function destroy()
        root:Destroy()
        table.clear(parts)
        table.clear(offsets)
        table.clear(joints)
        table.clear(frames)
        table.clear(lit)
        table.clear(chestCoreLit)
        table.clear(headLamps)
        table.clear(headlightBeams)
        table.clear(navLamps)
        table.clear(emergencyLamps)
        table.clear(sleeves)
        table.clear(pose)
        for g = 1, 3 do
            table.clear(foePlateParts[g])
        end
    end

    self.draw, self.destroy = draw, destroy
    return self
end

return rig
