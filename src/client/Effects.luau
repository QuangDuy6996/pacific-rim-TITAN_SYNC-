--!strict
-- Hệ thống hiệu ứng chiến đấu dùng Object Pooling cố định + BulkMoveTo 1 lần/frame.
-- Hoàn toàn cục bộ phía client, không tạo/hủy Instance trong trận và không che tín hiệu chiến đấu.
local W = require(script.Parent.Port)
local M = require(script.Parent.AnimMath)
local WaterFx = require(script.Parent.WaterFx)

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromHex

local colSpark = rgb("ffb443")
local colParry = rgb("64f9ef")
local colBreak = rgb("ffe37a")
local colElectric = rgb("78e6ff")
local colSteam = rgb("d8eef7")
local colSmoke = rgb("3c4b59")
local colHeatSmoke = rgb("ff7448")
local colDust = rgb("9bb2bf")
local colSplash = rgb("58cbe8")
local colAcid = rgb("b4f846")
local colPlasma = rgb("6cfef2")
local colShock = rgb("ffde9b")
local colWake = rgb("86d3ec")
local colDive = rgb("38b2d8")
local colHeal = rgb("49f0a0")
local colCrit = rgb("ff6d36")
local colRoar = rgb("ff4f9e")

local HIDDEN = F(0, -120, 0)
local PIN_POS = { { -62, -55 }, { 62, -55 }, { -62, 55 }, { 62, 55 } }

type ParticleSlot = {
    active: boolean,
    prio: number, -- 1 = trang trí/bụi/khói, 2 = chiến đấu quan trọng (Parry/Dodge/Break/Crush/Boss)
    t0: number,
    dur: number,
    ox: number,
    oy: number,
    oz: number,
    vx: number,
    vy: number,
    vz: number,
    grav: number,
    spin: number,
    baseSize: number,
    grow: number,
    minAlpha: number,
    part: Part,
    index: number,
}

return function()
    local folder = Instance.new("Folder")
    folder.Name = "Wake"
    folder.Parent = workspace

    -- Toàn bộ đối tượng hiệu ứng tạo 1 lần duy nhất và gom vào poolParts/poolFrames
    local poolParts: { BasePart } = {}
    local poolFrames: { CFrame } = {}
    local function reg(p: Part): number
        local idx = #poolParts + 1
        poolParts[idx] = p
        poolFrames[idx] = HIDDEN
        p.Transparency = 1
        return idx
    end

    -- 24 tia lửa / mảnh giáp / tia điện hư hại
    local SPARK_COUNT = 24
    local sparks: { ParticleSlot } = {}
    for i = 1, SPARK_COUNT do
        local p = W.box(folder, V(0.28, 0.28, 1.9), HIDDEN, colSpark, Enum.Material.Neon)
        sparks[i] = {
            active = false,
            prio = 1,
            t0 = -10,
            dur = 0.4,
            ox = 0,
            oy = -120,
            oz = 0,
            vx = 0,
            vy = 0,
            vz = 0,
            grav = 26,
            spin = 7,
            baseSize = 1,
            grow = 0,
            minAlpha = 0.08,
            part = p,
            index = reg(p),
        }
    end
    local sparkCursor = 1

    -- 16 khối khói / hơi nước xả nhiệt / bụi & nước bắn bước chân / bọt axit
    local PUFF_COUNT = 16
    local puffs: { ParticleSlot } = {}
    for i = 1, PUFF_COUNT do
        local p = W.box(folder, V(1.6, 1.6, 1.6), HIDDEN, colSteam, Enum.Material.SmoothPlastic, "Ball")
        puffs[i] = {
            active = false,
            prio = 1,
            t0 = -10,
            dur = 0.6,
            ox = 0,
            oy = -120,
            oz = 0,
            vx = 0,
            vy = 0,
            vz = 0,
            grav = -4,
            spin = 0,
            baseSize = 1.6,
            grow = 2.4,
            minAlpha = 0.5,
            part = p,
            index = reg(p),
        }
    end
    local puffCursor = 1

    -- 3 vòng sóng (va chạm/parry/phá giáp, bước chân, sóng lặn trồi Boss) + 1 lóe đầu nòng Plasma
    local shock = W.ring(folder, colShock, 1)
    local shockIdx = reg(shock)
    local wake = W.ring(folder, colWake, 1)
    local wakeIdx = reg(wake)
    local diveWave = W.ring(folder, colDive, 1)
    local diveIdx = reg(diveWave)
    local muzzle = W.box(folder, V(2.4, 2.4, 2.4), HIDDEN, colPlasma, Enum.Material.Neon, "Ball")
    local muzzleIdx = reg(muzzle)

    local function sound(file: string, pitch: number, volume: number)
        local x = Instance.new("Sound")
        x.SoundId = "rbxasset://sounds/" .. file .. ".mp3"
        x.PlaybackSpeed = pitch
        x.Volume = volume
        x.Parent = folder
        return x
    end
    local boom = sound("action_jump", 0.48, 0.45)
    local clang = sound("action_get_up", 0.58, 0.28)
    local parrySfx = sound("action_jump", 1.18, 0.34)
    local warnSfx = sound("action_get_up", 1.35, 0.24)

    -- Chọn slot theo độ ưu tiên: hiệu ứng trang trí (prio=1) KHÔNG bao giờ ghi đè hiệu ứng chiến đấu (prio=2)
    local function pickSlot(list: { ParticleSlot }, count: number, cursor: number, prio: number): (ParticleSlot?, number)
        for offset = 0, count - 1 do
            local idx = (cursor + offset - 1) % count + 1
            if not list[idx].active then
                return list[idx], idx % count + 1
            end
        end
        for offset = 0, count - 1 do
            local idx = (cursor + offset - 1) % count + 1
            if list[idx].prio <= prio then
                return list[idx], idx % count + 1
            end
        end
        if prio >= 2 then
            local idx = cursor
            return list[idx], idx % count + 1
        end
        return nil, cursor
    end

    -- Hàm phát hạt tái sử dụng slot có ưu tiên (zero-allocation)
    local function emitSpark(
        now: number,
        ox: number,
        oy: number,
        oz: number,
        vx: number,
        vy: number,
        vz: number,
        dur: number,
        grav: number,
        color: Color3,
        sizeW: number,
        sizeL: number,
        prio: number?
    )
        local pLevel = prio or 1
        local slot, nextCur = pickSlot(sparks, SPARK_COUNT, sparkCursor, pLevel)
        sparkCursor = nextCur
        if not slot then
            return
        end
        slot.active = true
        slot.prio = pLevel
        slot.t0 = now
        slot.dur = dur
        slot.ox, slot.oy, slot.oz = ox, oy, oz
        slot.vx, slot.vy, slot.vz = vx, vy, vz
        slot.grav = grav
        slot.spin = 6 + (sparkCursor % 5) * 1.4
        slot.minAlpha = 0.08
        slot.part.Color = color
        slot.part.Size = V(sizeW, sizeW, sizeL)
    end

    local function emitPuff(
        now: number,
        ox: number,
        oy: number,
        oz: number,
        vx: number,
        vy: number,
        vz: number,
        dur: number,
        grav: number,
        color: Color3,
        baseSize: number,
        grow: number,
        minAlpha: number,
        prio: number?
    )
        local pLevel = prio or 1
        local slot, nextCur = pickSlot(puffs, PUFF_COUNT, puffCursor, pLevel)
        puffCursor = nextCur
        if not slot then
            return
        end
        slot.active = true
        slot.prio = pLevel
        slot.t0 = now
        slot.dur = dur
        slot.ox, slot.oy, slot.oz = ox, oy, oz
        slot.vx, slot.vy, slot.vz = vx, vy, vz
        slot.grav = grav
        slot.baseSize = baseSize
        slot.grow = grow
        slot.minAlpha = minAlpha
        slot.part.Color = color
    end

    local function burstSparks(
        now: number,
        ox: number,
        oy: number,
        oz: number,
        count: number,
        speed: number,
        color: Color3,
        dur: number,
        sizeW: number,
        sizeL: number,
        prio: number?
    )
        for i = 1, count do
            local ang = (i / count) * math.pi * 2 + now * 3.7
            local elev = 0.25 + (i % 4) * 0.28
            local sp = speed * (0.65 + (i % 3) * 0.22)
            emitSpark(
                now,
                ox,
                oy,
                oz,
                math.sin(ang) * sp,
                elev * sp,
                math.cos(ang) * sp,
                dur,
                28,
                color,
                sizeW,
                sizeL,
                prio or 2
            )
        end
    end

    -- Theo dõi biến đổi trạng thái từ server (không cần thêm trường mới)
    local lastFalls = -1
    local lastStrike = -1
    local lastHit = -1
    local lastCounter = 0
    local lastBreaks = 0
    local lastDive = false
    local lastDash = 0
    local lastOd = 0
    local lastCrit = false
    local lastAid = 0
    local lastWind = false
    local lastBlackout = false
    local lastFlood = false
    local lastVoting = false
    local lastVent = false
    local lastHot = false
    local lastDodge = -1
    local lastBossPhase = 1
    local lastCrushExposed = false
    local lastCrushStruck = false
    local lastConvoy = ""
    local lastSkidEmit = -5
    local sirenDone = false
    local lastPins = { true, true, true, true }
    local lastVentEmit = -5
    local lastDmgEmit = -5
    local lastAcidEmit = -5

    local shockStart = -5
    local shockDur = 0.5
    local shockMaxR = 30
    local shockOrigin = Vector3.zero
    local wakeStart = -5
    local wakePos = Vector3.zero
    local wakePower = 1
    local diveStart = -5
    local divePos = Vector3.zero
    local anyVisible = false

    local function resetAll()
        if not anyVisible then
            return
        end
        anyVisible = false
        for i = 1, SPARK_COUNT do
            sparks[i].active = false
            sparks[i].part.Transparency = 1
            poolFrames[sparks[i].index] = HIDDEN
        end
        for i = 1, PUFF_COUNT do
            puffs[i].active = false
            puffs[i].part.Transparency = 1
            poolFrames[puffs[i].index] = HIDDEN
        end
        shock.Transparency = 1
        wake.Transparency = 1
        diveWave.Transparency = 1
        muzzle.Transparency = 1
        poolFrames[shockIdx] = HIDDEN
        poolFrames[wakeIdx] = HIDDEN
        poolFrames[diveIdx] = HIDDEN
        poolFrames[muzzleIdx] = HIDDEN
        workspace:BulkMoveTo(poolParts, poolFrames, Enum.BulkMoveMode.FireCFrameChanged)
    end

    -- body: the chassis as drawn (position, heading, footfalls). now: match time as drawn.
    local function update(
        m: any,
        e: any,
        time: number,
        lite: boolean,
        s: any?,
        reduceFx: boolean?,
        body: any?,
        now: number?
    ): (number, string?)
        if not m then
            lastFalls = -1
            lastStrike = -1
            lastHit = -1
            lastCounter = 0
            lastBreaks = 0
            lastDive = false
            lastDash = 0
            lastOd = 0
            lastCrit = false
            lastAid = 0
            lastWind = false
            lastBlackout = false
            lastFlood = false
            lastVoting = false
            lastVent = false
            lastHot = false
            lastDodge = -1
            lastBossPhase = 1
            lastCrushExposed = false
            lastCrushStruck = false
            lastConvoy = ""
            lastSkidEmit = -5
            sirenDone = false
            for i = 1, 4 do
                lastPins[i] = true
            end
            resetAll()
            return 0, nil
        end

        local lightFx = lite or (reduceFx == true)
        local shakeImpulse = 0
        local subKey: string? = nil
        local bx, bz = if body then body.x else m.x, if body then body.z else m.z
        local fX, fZ, rX, rZ = M.yawBasis(if body then body.yaw else m.yaw or 0)
        local simNow = now or (if s then s.t else time)

        -- 0. Phụ đề âm thanh & cảnh báo biến cố địa hình / đòn đánh (Mục 04 & 06.02)
        if s and not sirenDone and s.t < 2.0 and s.mode ~= 9 then
            sirenDone = true
            subKey = "subSiren"
            if warnSfx.Play then
                warnSfx.PlaybackSpeed = 0.85
                warnSfx:Play()
            end
        end
        local isWind = e ~= nil and e.hp > 0 and e.state == "Wind"
        if isWind and not lastWind then
            if e.attack == "Shock" or e.unblockable == true then
                subKey = "subShock"
            elseif e.attack == "Acid" then
                subKey = "subAcid"
            else
                subKey = "subRush"
            end
            if warnSfx.Play then
                warnSfx.PlaybackSpeed = if (e.attack == "Shock" or e.unblockable == true) then 1.55 else 1.25
                warnSfx:Play()
            end
        end
        lastWind = isWind

        -- Boss Leviathan chuyển pha gầm (Roar shockwave) & Crush lõi mở/trúng
        if e and e.kind == 3 then
            local ph = e.phase or 1
            if ph > lastBossPhase then
                subKey = "subBossPhase"
                shockStart = time
                shockDur = 0.72
                shockMaxR = 56
                shock.Color = colRoar
                shockOrigin = V(e.x, 8, e.z)
                shakeImpulse = math.max(shakeImpulse, 0.48)
                burstSparks(time, e.x, 14, e.z, if lightFx then 6 else 14, 34, colRoar, 0.58, 0.4, 2.4, 2)
            end
            lastBossPhase = ph
            local expNow = e.attack == "Crush" and e.exposed == true
            if expNow and not lastCrushExposed then
                burstSparks(time, e.x, 12, e.z, if lightFx then 4 else 10, 26, colBreak, 0.45, 0.35, 2.2, 2)
            end
            lastCrushExposed = expNow
            local strNow = e.attack == "Crush" and e.struck == true
            if strNow and not lastCrushStruck then
                shockStart = time
                shockDur = 0.46
                shockMaxR = 38
                shock.Color = colParry
                shockOrigin = V(e.x, 12, e.z)
                shakeImpulse = math.max(shakeImpulse, 0.44)
                burstSparks(time, e.x, 12, e.z, if lightFx then 6 else 12, 32, colParry, 0.48, 0.35, 2.3, 2)
            end
            lastCrushStruck = strNow
        else
            lastBossPhase = 1
            lastCrushExposed = false
            lastCrushStruck = false
        end

        -- Sự kiện đoàn xe Alpha 0.4.0 xác thực từ s.convoy.state
        local cState = if s and s.convoy then s.convoy.state else ""
        if cState ~= "" and cState ~= lastConvoy then
            if cState == "Come" then
                subKey = "subConvoyCome"
                if warnSfx.Play then
                    warnSfx.PlaybackSpeed = 1.15
                    warnSfx:Play()
                end
            elseif cState == "Threat" then
                subKey = "subConvoyThreat"
                if warnSfx.Play then
                    warnSfx.PlaybackSpeed = 1.45
                    warnSfx:Play()
                end
            elseif cState == "Saved" then
                subKey = "subConvoySaved"
                local healN = if lightFx then 3 else 6
                for i = 1, healN do
                    local ang = i * (math.pi * 2 / healN)
                    emitPuff(time, bx + math.sin(ang) * 5, 8 + (i % 3) * 2, bz + math.cos(ang) * 5, 0, 10, 0, 0.72, -2, colHeal, 1.3, 1.2, 0.45, 2)
                end
            elseif cState == "Hit" then
                subKey = "subConvoyHit"
                local cx = if s and s.cart then s.cart else 0
                burstSparks(time, cx, 5, 90, if lightFx then 5 else 10, 22, colCrit, 0.48, 0.32, 1.8, 2)
            end
            lastConvoy = cState
        end

        -- Đòn né hoàn hảo (Perfect Dodge) & Bụi trượt đà Razorback (skidUntil)
        if (m.dodgeAt or 0) > 0 and m.dodgeAt ~= lastDodge then
            lastDodge = m.dodgeAt
            subKey = "subPerfectDodge"
            shockStart = time
            shockDur = 0.36
            shockMaxR = 24
            shock.Color = colParry
            shockOrigin = V(bx, 3, bz)
            burstSparks(time, bx, 6, bz, if lightFx then 4 else 8, 22, colParry, 0.32, 0.24, 1.9, 2)
        end
        if not lightFx and e and (e.skidUntil or 0) > simNow and time - lastSkidEmit >= 0.16 then
            lastSkidEmit = time
            emitPuff(time, e.x, 1.4, e.z, (time % 2 - 1) * 5, 4.5, ((time * 3) % 2 - 1) * 5, 0.48, 3, colDust, 1.8, 2.4, 0.58, 1)
        end

        local isBlackout = s ~= nil and (s.blackout or 0) > simNow
        if isBlackout and not lastBlackout then
            subKey = "subBlackout"
        end
        lastBlackout = isBlackout

        local isFlood = s ~= nil and s.branch == "Rail"
        if isFlood and not lastFlood then
            subKey = "subFlood"
        end
        lastFlood = isFlood

        local isVoting = s ~= nil and (s.voting or 0) > simNow
        if isVoting and not lastVoting then
            subKey = "subVote"
        end
        lastVoting = isVoting

        -- 1. Bước chân nặng: đúng lúc và đúng chỗ bàn chân chạm đất. Vùng ngập bắn nước, sàn khô tung bụi.
        local feet = if body then body.gait else nil
        if feet and feet.falls ~= lastFalls then
            local first = lastFalls < 0
            lastFalls = feet.falls
            if not first and m.hp > 0 then
                local sx, sz, power = feet.fallX, feet.fallZ, feet.fallPower
                local wet = WaterFx.waterDepthAt(s, sx, sz) > 0
                if clang.Play then
                    clang.PlaybackSpeed = 0.54 + (feet.falls % 3) * 0.04
                    clang.Volume = 0.28 * power
                    clang:Play()
                end
                shakeImpulse = math.max(shakeImpulse, (if wet then 0.08 else 0.11) * power)
                if not wet then
                    -- Trong nước, vòng sóng nằm trên mặt nước và do WaterFx vẽ
                    wakeStart = time
                    wakePos = V(sx, 0.25, sz)
                    wakePower = power
                end
                local puffN = if lightFx or power < 0.5 then 2 else 4
                for i = 1, puffN do
                    local ang = i * (math.pi * 2 / puffN) + feet.falls
                    emitPuff(
                        time,
                        sx,
                        if wet then 2.4 else 0.8,
                        sz,
                        math.sin(ang) * (if wet then 8 else 6),
                        (if wet then 11 else 4.5) * power,
                        math.cos(ang) * (if wet then 8 else 6),
                        if wet then 0.48 else 0.42,
                        if wet then 22 else 4,
                        if wet then colSplash else colDust,
                        if wet then 1.3 else 1.5,
                        (if wet then 1.8 else 2.2) * power,
                        0.56
                    )
                end
            end
        end

        -- 2. Đòn đánh trúng -> Tia lửa kim loại + Sóng xung kích
        if lastStrike ~= (m.impact or 0) and (m.impact or 0) > 0 then
            lastStrike = m.impact
            shockStart = time
            shockDur = 0.50
            shockMaxR = if m.action == "Burst" or m.action == "Finish" then 42 else 30
            shock.Color = if m.action == "Gun" or m.action == "Burst" then colPlasma else colShock
            shockOrigin = V(e.x, 9.5, e.z)
            if boom.Play then
                boom.PlaybackSpeed = 0.45 + ((math.floor(time * 10) % 3) * 0.03)
                boom:Play()
            end
            shakeImpulse = math.max(shakeImpulse, if m.action == "Burst" or m.action == "Finish" then 0.52 else 0.32)
            local sparkN = if lightFx then 6 else 14
            burstSparks(
                time,
                e.x,
                10,
                e.z,
                sparkN,
                if m.action == "Burst" then 34 else 24,
                if m.action == "Gun" or m.action == "Burst" then colPlasma else colSpark,
                0.48,
                0.28,
                2.0
            )
        end

        -- 3. Phá giáp (`s.breaks` tăng) -> Nổ mảnh giáp + Sóng vàng rực
        if s and (s.breaks or 0) > lastBreaks then
            lastBreaks = s.breaks
            subKey = "subBreak"
            shockStart = time
            shockDur = 0.62
            shockMaxR = 46
            shock.Color = colBreak
            shockOrigin = V(e.x, 10, e.z)
            shakeImpulse = math.max(shakeImpulse, 0.56)
            burstSparks(time, e.x, 11, e.z, if lightFx then 8 else 16, 36, colBreak, 0.62, 0.55, 2.2)
            if not lightFx then
                for i = 1, 4 do
                    local ang = i * 1.57 + time
                    emitPuff(time, e.x, 10, e.z, math.sin(ang) * 9, 7, math.cos(ang) * 9, 0.65, 2, colSmoke, 2.2, 3.2, 0.52)
                end
            end
        elseif s and (s.breaks or 0) < lastBreaks then
            lastBreaks = s.breaks or 0
        end

        -- 4. Đỡ chuẩn (Parry) / Phản đòn (`m.counter` mới mở)
        if (m.counter or 0) > lastCounter and (m.counter or 0) > simNow then
            lastCounter = m.counter
            subKey = "subParry"
            shockStart = time
            shockDur = 0.42
            shockMaxR = 34
            shock.Color = colParry
            shockOrigin = V(bx, 11, bz)
            if parrySfx.Play then
                parrySfx:Play()
            end
            shakeImpulse = math.max(shakeImpulse, 0.46)
            burstSparks(time, bx, 12, bz, if lightFx then 6 else 12, 28, colParry, 0.44, 0.30, 2.2)
        elseif (m.counter or 0) < lastCounter then
            lastCounter = m.counter or 0
        end

        -- 5. Robot bị trúng đòn -> Tia lửa giáp + Chấn động camera
        if (m.hit or 0) ~= lastHit and (m.hit or 0) > 0 then
            lastHit = m.hit
            shakeImpulse = math.max(shakeImpulse, 0.42)
            burstSparks(time, bx, 13, bz, if lightFx then 4 else 8, 20, colSpark, 0.38, 0.25, 1.5)
        end

        -- 6. Trụ neo bị đẩy vỡ (`s.pins[j]` chuyển từ true -> false)
        if s and s.pins then
            for j = 1, 4 do
                local alive = s.pins[j] == true
                if lastPins[j] and not alive then
                    local px, pz = PIN_POS[j][1], PIN_POS[j][2]
                    shakeImpulse = math.max(shakeImpulse, 0.45)
                    burstSparks(time, px, 7, pz, if lightFx then 6 else 12, 28, colBreak, 0.58, 0.5, 1.8)
                    emitPuff(time, px, 6, pz, 0, 9, 0, 0.72, -1, colSmoke, 2.8, 3.6, 0.48)
                end
                lastPins[j] = alive
            end
        end

        -- 7. Sóng nước Leviathan lặn / trồi (`e.state == "Dive"`)
        local isDive = e and e.state == "Dive"
        if isDive ~= lastDive then
            lastDive = isDive
            diveStart = time
            -- Trên sàn khô là đất đá vỡ, chỉ vùng ngập mới có sóng nước
            local wet = WaterFx.waterDepthAt(s, e.x, e.z) > 0
            divePos = V(e.x, if wet then 2.12 else 0.35, e.z)
            diveWave.Color = if wet then colDive else colDust
            if isDive then
                subKey = "subDive"
            else
                shakeImpulse = math.max(shakeImpulse, 0.38)
            end
        end

        -- 7b. Phản lực lướt (`Dash`), Bùng sáng `Overdrive` / `Critical`, Hạt hồi máu `Repair`
        if (m.dash or 0) > lastDash and (m.dash or 0) > simNow then
            lastDash = m.dash
            local jetN = if lightFx then 2 else 4
            for i = 1, jetN do
                local spread = (i - (jetN + 1) * 0.5) * 2.4
                emitSpark(
                    time,
                    bx - fX * 4.5 + rX * spread,
                    12.5 + (i % 2) * 2.2,
                    bz - fZ * 4.5 + rZ * spread,
                    -fX * 26 + rX * spread * 1.5,
                    2,
                    -fZ * 26 + rZ * spread * 1.5,
                    0.26,
                    4,
                    colParry,
                    0.35,
                    2.6
                )
            end
        elseif (m.dash or 0) < lastDash then
            lastDash = m.dash or 0
        end

        if (m.od or 0) > lastOd and (m.od or 0) > simNow then
            lastOd = m.od
            shockStart = time
            shockDur = 0.52
            shockMaxR = 38
            shock.Color = colParry
            shockOrigin = V(bx, 12, bz)
            shakeImpulse = math.max(shakeImpulse, 0.40)
            burstSparks(time, bx, 13, bz, if lightFx then 6 else 12, 30, colParry, 0.50, 0.32, 2.4)
        elseif (m.od or 0) < lastOd then
            lastOd = m.od or 0
        end

        local isCrit = m.mode == "Critical"
        if isCrit and not lastCrit then
            subKey = "subCritical"
            shockStart = time
            shockDur = 0.56
            shockMaxR = 42
            shock.Color = colCrit
            shockOrigin = V(bx, 12, bz)
            shakeImpulse = math.max(shakeImpulse, 0.50)
            burstSparks(time, bx, 13, bz, if lightFx then 6 else 14, 34, colCrit, 0.54, 0.38, 2.5)
        end
        lastCrit = isCrit

        if (m.aid or 0) > lastAid and (m.aid or 0) > simNow then
            lastAid = m.aid
            local healN = if lightFx then 2 else 5
            for i = 1, healN do
                local ang = i * (math.pi * 2 / healN)
                emitPuff(
                    time,
                    bx + math.sin(ang) * 5.2,
                    7 + (i % 3) * 2.5,
                    bz + math.cos(ang) * 5.2,
                    0,
                    9,
                    0,
                    0.75,
                    -2,
                    colHeal,
                    1.2,
                    1.0,
                    0.46
                )
            end
        elseif (m.aid or 0) < lastAid then
            lastAid = m.aid or 0
        end

        -- 8. Khói & hơi nước xả nhiệt (`Vent`) hoặc quá nhiệt (`Hot` / `Lock`)
        local isVent = m.mode == "Vent"
        if isVent and not lastVent then
            subKey = "subVent"
        end
        lastVent = isVent
        local isHotState = m.mode == "Hot" or m.mode == "Lock"
        if isHotState and not lastHot then
            subKey = "subOverheat"
        end
        lastHot = isHotState
        local isHot = isHotState or (m.heat or 0) >= 85
        if (isVent or isHot) and m.hp > 0 then
            local interval = if lightFx then 0.28 else 0.13
            if time - lastVentEmit >= interval then
                lastVentEmit = time
                local ang = time * 5.2
                local side = if math.sin(ang) >= 0 then 1 else -1
                emitPuff(
                    time,
                    bx + side * 4.5,
                    16.5,
                    bz + math.cos(ang) * 2.5,
                    side * (if isVent then 11 else 5),
                    if isVent then 8 else 10,
                    math.cos(ang) * 4,
                    0.65,
                    -3,
                    if isVent then colSteam else colHeatSmoke,
                    1.5,
                    2.6,
                    0.54
                )
            end
        end

        -- 9. Hư hại từng bộ phận (`arm < 30`, `leg < 25`, `chest < 30`) — tiết chế để không cản tầm nhìn
        if not lightFx and m.hp > 0 and time - lastDmgEmit >= 0.42 then
            local armBad = (m.arm or 100) < 30
            local legBad = (m.leg or 100) < 25
            local chestBad = (m.chest or 100) < 30
            if armBad or legBad or chestBad then
                lastDmgEmit = time
                local oy = if chestBad then 15 elseif armBad then 13.5 else 6
                local ox = bx + (if armBad then 5.5 elseif legBad then 2.8 else 0)
                emitSpark(time, ox, oy, bz, (time % 2 - 1) * 9, 8, ((time * 3) % 2 - 1) * 9, 0.24, 24, colElectric, 0.18, 1.3)
                emitPuff(time, ox, oy, bz, 0, 6.5, 0, 0.58, -2, colSmoke, 1.1, 1.8, 0.62)
            end
        end

        -- 10. Bọt khí vùng Axit (tắt ở Lite/ReduceFx)
        if not lightFx and s and s.hazard and s.hazard.expire > simNow and time - lastAcidEmit >= 0.25 then
            lastAcidEmit = time
            local a = time * 4.3
            local r = 4 + (time * 7) % 14
            emitPuff(
                time,
                s.hazard.x + math.sin(a) * r,
                1.2,
                s.hazard.z + math.cos(a) * r,
                0,
                5.5,
                0,
                0.68,
                -1,
                colAcid,
                1.1,
                1.6,
                0.6
            )
        end

        -- =====================================================================
        -- CẬP NHẬT TOÀN BỘ POOL & GOM 1 LỆNH BulkMoveTo DUY NHẤT
        -- =====================================================================
        local activeCount = 0

        -- Lóe đầu nòng Plasma khi bắn `Gun` / `Burst` (dùng yawBasis chuẩn trục)
        local firing = (m.action == "Gun" or m.action == "Burst")
            and simNow >= (m.when or 0) - 0.04
            and simNow < (m.when or 0) + 0.16
        if firing then
            local mx = bx + rX * 7 + fX * 8.5
            local mz = bz + rZ * 7 + fZ * 8.5
            local pulse = 1 + math.sin(time * 48) * 0.25
            local sz = if m.action == "Burst" then 4.2 * pulse else 2.8 * pulse
            muzzle.Color = if m.action == "Burst" then colCrit else colPlasma
            muzzle.Size = V(sz, sz, sz)
            muzzle.Transparency = 0.12
            poolFrames[muzzleIdx] = F(mx, 14.5, mz)
            activeCount += 1
        else
            muzzle.Transparency = 1
            poolFrames[muzzleIdx] = HIDDEN
        end

        -- Vòng xung kích va chạm / Parry / Phá giáp
        local u = (time - shockStart) / shockDur
        if u >= 0 and u <= 1 then
            local r = shockMaxR * u + 0.4
            shock.Size = V(0.2, r, r)
            shock.Transparency = 0.45 + 0.55 * u
            poolFrames[shockIdx] = F(shockOrigin.X, 2.4, shockOrigin.Z) * A(0, 0, math.pi / 2)
            activeCount += 1
        else
            shock.Transparency = 1
            poolFrames[shockIdx] = HIDDEN
        end

        -- Vòng sóng bước chân
        local v = (time - wakeStart) / 0.45
        if v >= 0 and v < 1 then
            local r = v * 14 * wakePower + 0.3
            wake.Size = V(0.14, r, r)
            wake.Transparency = 0.56 + 0.44 * v
            poolFrames[wakeIdx] = F(wakePos.X, 0.22, wakePos.Z) * A(0, 0, math.pi / 2)
            activeCount += 1
        else
            wake.Transparency = 1
            poolFrames[wakeIdx] = HIDDEN
        end

        -- Vòng sóng lặn / trồi Leviathan
        local w = (time - diveStart) / 0.85
        if w >= 0 and w < 1 then
            local r = 10 + w * 48
            diveWave.Size = V(0.22, r, r)
            diveWave.Transparency = 0.42 + 0.58 * w
            poolFrames[diveIdx] = F(divePos) * A(0, 0, math.pi / 2)
            activeCount += 1
        else
            diveWave.Transparency = 1
            poolFrames[diveIdx] = HIDDEN
        end

        -- Cập nhật 24 slot tia lửa / mảnh giáp
        for i = 1, SPARK_COUNT do
            local slot = sparks[i]
            if slot.active then
                local age = time - slot.t0
                local frac = age / slot.dur
                if frac >= 1 or frac < 0 then
                    slot.active = false
                    slot.part.Transparency = 1
                    poolFrames[slot.index] = HIDDEN
                else
                    local px = slot.ox + slot.vx * age
                    local py = math.max(0.2, slot.oy + slot.vy * age - 0.5 * slot.grav * age * age)
                    local pz = slot.oz + slot.vz * age
                    poolFrames[slot.index] = F(px, py, pz) * A(frac * slot.spin, i * 1.1, 0)
                    slot.part.Transparency = slot.minAlpha + (1 - slot.minAlpha) * frac
                    activeCount += 1
                end
            end
        end

        -- Cập nhật 16 slot khói / hơi nước / bụi / nước bắn
        for i = 1, PUFF_COUNT do
            local slot = puffs[i]
            if slot.active then
                local age = time - slot.t0
                local frac = age / slot.dur
                if frac >= 1 or frac < 0 then
                    slot.active = false
                    slot.part.Transparency = 1
                    poolFrames[slot.index] = HIDDEN
                else
                    local px = slot.ox + slot.vx * age
                    local py = math.max(0.4, slot.oy + slot.vy * age - 0.5 * slot.grav * age * age)
                    local pz = slot.oz + slot.vz * age
                    local sz = slot.baseSize + slot.grow * frac
                    slot.part.Size = V(sz, sz, sz)
                    slot.part.Transparency = slot.minAlpha + (1 - slot.minAlpha) * frac
                    poolFrames[slot.index] = F(px, py, pz)
                    activeCount += 1
                end
            end
        end

        if activeCount > 0 or anyVisible then
            anyVisible = activeCount > 0
            workspace:BulkMoveTo(poolParts, poolFrames, Enum.BulkMoveMode.FireCFrameChanged)
        end

        return shakeImpulse, subKey
    end

    return update
end
