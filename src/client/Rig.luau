--!strict
local W = require(script.Parent.Port)
local C = require(game.ReplicatedStorage.Titan.Config)
local M = require(script.Parent.AnimMath)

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

-- Kiểm tra khả năng Raycast một lần khi tải module (an toàn tuyệt đối trong Lune headless)
local canRaycast = false
local rayParams: any = nil
do
    local ok, rp = pcall(function()
        if (workspace :: any).Raycast == nil then
            return nil
        end
        local params = RaycastParams.new()
        local mapFolder = workspace:FindFirstChild("Bến 07  •  Đông Hải")
        if mapFolder then
            params.FilterType = Enum.RaycastFilterType.Include
            params.FilterDescendantsInstances = { mapFolder }
        else
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {}
        end
        return params
    end)
    if ok and rp ~= nil then
        canRaycast = true
        rayParams = rp
    end
end

local function sampleGround(x: number, z: number): number
    if not canRaycast or not rayParams then
        return 0
    end
    local hit = (workspace :: any):Raycast(V(x, 12, z), V(0, -18, 0), rayParams)
    if hit and hit.Position then
        return M.clamp(hit.Position.Y, -1.2, 3.8)
    end
    return 0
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
    local emergencyLamps: { BasePart } = {}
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

    local S = if foe then ({ 1, 1.15, 1.75 })[id] else ({ 1, 0.92, 1.07, 1.02, 0.95, 1.04 })[id]
    local profile = M.profile(id)

    if not foe then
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
        local headLampHost = add("body", 0, 2.3, -3.5, 4.8, 0.65, 0.55, white, nil, true)
        pcall(function()
            local spot = Instance.new("SpotLight")
            spot.Face = Enum.NormalId.Front
            spot.Color = Color3.fromHex("dff6ff")
            spot.Brightness = 2.6
            spot.Range = 60
            spot.Angle = 54
            spot.Shadows = false
            spot.Parent = headLampHost
            headlightSpot = spot
        end)
        for _, side in ipairs({ -1, 1 }) do
            add("body", side * 4.4, 2.7, -3.3, 1.35, 0.55, 0.45, white, nil, true)
            local beam = add("body", side * 2.4, 1.1, -13.5, 2.4, 2.0, 20.0, Color3.fromHex("bceeff"), A(-0.22, side * 0.08, 0), true)
            beam.Transparency = 0.88
            table.insert(headlightBeams, beam)
            add("body", side * 4.6, 5.1, 2.6, 0.48, 0.48, 0.48, if side < 0 then colHot else Color3.fromHex("46ff96"), nil, true)
            table.insert(emergencyLamps, add("body", side * 2.5, 3.3, 3.6, 0.9, 0.38, 0.35, amber, nil, true))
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
            add(shin, 0, -3.1, 0.35, 3.8, 4.8, 4.1, armor)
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
    local pos: CFrame? = nil
    local dipSpring = M.springNew(0)
    local torsoYawSpring = M.springNew(0)
    local pitchSpring = M.springNew(0)
    local decelSpring = M.springNew(0)
    local prevWalk = 0
    local lastBeat = -1
    local lastLightKey = ""
    local lastPlateState = 0
    local lastPhase = 1
    local lastFoeT = -1
    local roarUntil = 0
    local rayTimer = 0

    local feet: { [number]: M.FootState } = {
        [-1] = { planted = false, lockX = 0, lockZ = 0, groundY = 0, blend = 0 },
        [1] = { planted = false, lockX = 0, lockZ = 0, groundY = 0, blend = 0 },
    }
    local footLocalX: { [number]: number } = { [-1] = -2.58, [1] = 2.58 }
    local footLocalY: { [number]: number } = { [-1] = 0, [1] = 0 }
    local footLocalZ: { [number]: number } = { [-1] = 0, [1] = 0 }
    local footLifted: { [number]: number } = { [-1] = 0, [1] = 0 }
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

    local function draw(m: any, t: number, dt: number, lod: number?)
        local detail = lod or 0
        local safeDt = M.clamp(dt, 0.001, 0.05)
        local aim = F(m.x, 0, m.z) * A(0, -m.yaw, 0)
        if not pos or (pos.Position - aim.Position).Magnitude > 45 then
            pos = aim
            feet[-1].planted = false
            feet[1].planted = false
        end
        local followRate = if foe then 14 else (16 - profile.mass * 3.5)
        local base = (pos :: CFrame):Lerp(aim, math.min(safeDt * followRate, 1))
        pos = base

        local step = m.step or 0
        local hit = if (m.hit or 0) > 0 then M.clamp(1 - (t - m.hit) / 0.38, 0, 1) else 0

        if not foe then
            local walk = math.min((m.walk or 0) / 24, 1)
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

            -- 2. Nhịp bước chân nặng & xung giảm chấn cơ khí khi bàn chân tiếp đất
            local beat = math.floor(step / math.pi)
            if beat ~= lastBeat and walk > 0.15 and fall == 0 then
                lastBeat = beat
                dipSpring.velocity -= profile.dipDepth * 15 * walk
            end
            if hit > 0.85 then
                dipSpring.velocity -= 6 * profile.mass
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

            -- 4. Khóa bàn chân + Raycast địa hình (chỉ ở LOD 0)
            local legDamaged = (m.leg or 100) < 25
            local armDamaged = (m.arm or 100) < 30
            local basePos = base.Position
            local fwd = base.LookVector
            local rgt = base.RightVector
            local fX, fZ = fwd.X, fwd.Z
            local rX, rZ = rgt.X, rgt.Z

            rayTimer += safeDt
            local doRay = canRaycast and detail == 0 and rayTimer >= 0.065
            if doRay then
                rayTimer = 0
            end

            local minGroundLocal = 0

            for _, i in ipairs(SIDES) do
                local limpScale = if legDamaged and i == 1 then 0.55 else 1
                if detail >= 2 then
                    -- LOD 2: bỏ foot-lock & Raycast để tiết kiệm CPU nhưng giữ nhịp bước rõ ràng
                    local swing = -M.forwardStride(i, step, walk) * limpScale
                    local lift = math.max(0, i * math.cos(step)) * walk * profile.liftHeight * limpScale
                    footLocalX[i] = i * 2.58
                    footLocalZ[i] = M.clamp(swing * profile.strideLen, -5.2, 5.2)
                    footLocalY[i] = lift
                    footLifted[i] = lift
                else
                    local wx, wz, lift, _ = M.updateFootLock(
                        feet[i],
                        i,
                        step,
                        walk,
                        basePos.X,
                        basePos.Z,
                        fX,
                        fZ,
                        rX,
                        rZ,
                        2.58 * S,
                        profile.strideLen * S * limpScale,
                        profile.liftHeight * limpScale,
                        braced or fall > 0,
                        safeDt
                    )
                    if doRay then
                        feet[i].groundY = sampleGround(wx, wz)
                    elseif detail > 0 then
                        feet[i].groundY = 0
                    end
                    local gyLocal = feet[i].groundY / S
                    if gyLocal < minGroundLocal then
                        minGroundLocal = gyLocal
                    end
                    local dx = wx - basePos.X
                    local dz = wz - basePos.Z
                    footLocalX[i] = M.clamp((dx * rX + dz * rZ) / S, i * 2.58 - 1.2, i * 2.58 + 1.2)
                    footLocalZ[i] = M.clamp(-(dx * fX + dz * fZ) / S, -5.2, 5.2)
                    footLocalY[i] = gyLocal + lift
                    footLifted[i] = lift
                end
            end

            -- Cập nhật hệ thống đèn pha, chùm sáng trong mưa & đèn khẩn cấp (tự tắt/giảm trên Lite/LOD 2)
            local beamsOn = detail < 2 and not dead and (m.energy or 100) >= 8
            if headlightSpot then
                headlightSpot.Enabled = detail == 0 and not dead and (m.energy or 100) >= 8
            end
            for _, bp in ipairs(headlightBeams) do
                bp.Transparency = if beamsOn then (if detail == 0 then 0.87 else 0.92) else 1
            end
            local warnMode = critical or overheated or locked or (m.arm or 100) < 30 or (m.leg or 100) < 30 or (m.chest or 100) < 30
            local emgColor = if warnMode
                then (if math.sin(t * 7) > 0 then colCritical else colHot)
                else accent
            for _, ep in ipairs(emergencyLamps) do
                ep.Color = emgColor
            end

            -- 5. Tính trọng tâm Hông (pelvis) & Thân trên (torso trễ quán tính + giảm tốc mượt không dừng đột ngột)
            local vx, vz = m.vx or 0, m.vz or 0
            local fwdVel = M.clamp((vx * fX + vz * fZ) / 30, -1, 1.4)
            local latVel = M.clamp((vx * rX + vz * rZ) / 30, -1.2, 1.2)
            local heelLift, gaitToe, gaitHipRoll, gaitArmSwing = M.gaitSample(step, walk, profile.mass)
            local decelImpulse = if prevWalk > 0.25 and walk < 0.08 then prevWalk * 0.28 * profile.mass else 0
            if decelImpulse > 0 then
                decelSpring.velocity += decelImpulse * 12
            end
            prevWalk = walk
            local decelLean = M.springStep(decelSpring, 0, profile.stiffness * 0.75, profile.damping * 0.95, safeDt)

            local targetDip = -strike.weightDrop
                - (if venting then 1.05 elseif guarding then 0.78 elseif dashing then 0.92 else 0)
                - (if legDamaged then 0.55 else 0)
                - fall * 6.2
                + minGroundLocal
            local dynDip = M.springStep(dipSpring, targetDip, profile.stiffness, profile.damping, safeDt)
            local idleBreath = math.sin(t * (2.2 / profile.mass)) * 0.16 * (1 - fall)
            local stepBob = -math.abs(math.cos(step)) * walk * profile.dipDepth
            local pelvisY = 12.1 + dynDip + idleBreath + stepBob

            local hipYaw = lead * strike.hipLead + (m.aim or 0) * 0.12 + walk * math.sin(step) * 0.06
            local swayRoll = gaitHipRoll
                - latVel * (if dashing then 0.24 else 0.11)
                + (if legDamaged then 0.11 else 0)
            local pelvisPitch = -0.09 * fwdVel - decelLean - (if dashing then 0.18 else 0) + hit * 0.14 - fall * 0.42
            local pelvis = F(0, pelvisY, 0) * A(pelvisPitch, hipYaw, swayRoll)
            pose.pelvis = pelvis

            local targetTorsoYaw = lead * (strike.torsoTwist * finisherMult - bladeEcho * 0.52) + (m.aim or 0) * 0.34 - walk * math.sin(step) * 0.04
            local torsoYaw = M.springStep(torsoYawSpring, targetTorsoYaw, profile.torsoLag * 9, profile.damping, safeDt)
            local targetTorsoPitch = -0.10 * fwdVel
                - decelLean * 1.25
                - (if dashing then 0.18 elseif venting then 0.20 elseif act == "Pull" then -0.18 else 0)
                + hit * (if guarding then 0.16 else 0.24)
                + reelAmt * 0.28
                + strike.recoil * 0.20
                - fall * 0.35
            local torsoPitch = M.springStep(pitchSpring, targetTorsoPitch, profile.stiffness * 0.9, profile.damping, safeDt)
            local torso = pelvis * F(0, 4.9, 0) * A(torsoPitch, torsoYaw - hipYaw, -swayRoll * 0.32 - latVel * 0.06)
            pose.body = torso

            local headPitch = (if venting then 0.18 else 0) + (if fall > 0 then -0.45 else 0) + hit * 0.15 + reelAmt * 0.18
            pose.head = torso * F(0, 5.4, -0.25) * A(headPitch, (m.aim or 0) * 0.32 + reelAmt * math.sin(t * 28) * 0.12, 0)

            -- 6. Giải IK chân 2 đoạn + nhấc gót/miết mũi chân + stance trụ rộng khi Guard + Piston cơ khí co giãn
            for _, i in ipairs(SIDES) do
                local guardSpread = if guarding then i * 0.45 else 0
                local hipPos = V(i * 2.58, pelvisY, 0)
                local footPos = V(footLocalX[i] + guardSpread, footLocalY[i], footLocalZ[i])
                local ky, kz, hipPitch, shinPitch = M.solveLeg2D(hipPos.Y, hipPos.Z, footPos.Y, footPos.Z, 6.4, 6.4)
                local kneePos = V(i * 2.58, ky, kz)
                pose["hip" .. i] = F(hipPos) * A(hipPitch, 0, 0)
                pose["shin" .. i] = F(kneePos) * A(shinPitch, 0, 0)
                local toePitch = if footLifted[i] > 0.08
                    then (-i * gaitToe - heelLift) * M.clamp(footLifted[i] / 1.4, 0.25, 1)
                    else heelLift * 0.4
                pose["foot" .. i] = F(footPos) * A(toePitch, 0, 0)

                local bendRatio = M.clamp((hipPitch - shinPitch) * 0.7, -0.45, 0.85)
                pose["piston" .. i] = pose["shin" .. i] * F(i * 1.94, -1.15 - bendRatio * 0.75, 0.52)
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
                    + i * gaitArmSwing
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
                pose["arm" .. i] = armCf

                local elPitch = 0.52
                    - 0.46 * armExt
                    + 0.55 * recoilPull
                    + 1.32 * guardAmt
                    + 0.45 * dashAmt
                    + 0.30 * counterReady * (if i == 1 then 1 else 0)
                    - (if act == "Gun" and i == 1 then 0.48 else 0)
                    - (if armDamaged and i == 1 then 0.28 else 0)

                local elRoll = -i * (0.35 * guardAmt + (if act == "Pin" then 0.25 else 0))
                pose["hand" .. i] = armCf * F(0, -5.1, 0) * A(elPitch, 0, elRoll)
            end
        else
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

    for _, p in ipairs(parts) do
        p.Size *= S
    end

    local function destroy()
        root:Destroy()
        table.clear(parts)
        table.clear(offsets)
        table.clear(joints)
        table.clear(frames)
        table.clear(lit)
        table.clear(chestCoreLit)
        table.clear(pose)
        for g = 1, 3 do
            table.clear(foePlateParts[g])
        end
    end

    return { root = root, draw = draw, destroy = destroy, key = id, lights = lit }
end

return rig
