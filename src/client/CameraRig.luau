--!strict
-- Hệ thống Camera Gameplay 7 chế độ + Khung Buồng lái 3D cục bộ (Mục IX Visual Target Update):
-- 1. Standard (Third Person chuẩn sau vai)
-- 2. Heavy (Góc thấp tôn chiều cao khổng lồ, nhún nhẹ theo bước chân)
-- 3. Wide (Quan sát toàn thân, mặt nước & quy mô môi trường)
-- 4. Combat (Tự bám robot + đối thủ theo khoảng cách, giữ hướng điều khiển ổn định)
-- 6, 7. ShoulderR, ShoulderL (sát sau một vai, thân máy chiếm một phần ba khung, tự lùi khi đối thủ áp sát)
-- 5. Cockpit (Bên trong buồng lái có bảng điều khiển 3D theo dữ liệu thật, khóa roll ±0.008 rad chống chóng mặt)
local CameraRig = {}

export type Mode = "Standard" | "Heavy" | "Wide" | "Combat" | "ShoulderR" | "ShoulderL" | "Cockpit"

export type PoseOut = {
    pos: { number }, -- {x, y, z}
    look: { number }, -- {x, y, z}
    fov: number,
    snap: boolean,
    roll: number,
}

local MODES: { Mode } = { "Standard", "Heavy", "Wide", "Combat", "ShoulderR", "ShoulderL", "Cockpit" }

function CameraRig.modes(): { Mode }
    return MODES
end

function CameraRig.nextMode(current: Mode): Mode
    for i, m in ipairs(MODES) do
        if m == current then
            return MODES[i % #MODES + 1]
        end
    end
    return "Standard"
end

function CameraRig.label(mode: Mode, lang: string): string
    local isEn = lang == "en"
    if mode == "Heavy" then
        return if isEn then "CAM: HEAVY LOW" else "CAM: GÓC THẤP KHỔNG LỒ"
    elseif mode == "Wide" then
        return if isEn then "CAM: WIDE SCALE" else "CAM: TOÀN CẢNH QUY MÔ"
    elseif mode == "Combat" then
        return if isEn then "CAM: COMBAT LOCK" else "CAM: CHIẾN ĐẤU BÁM ĐÍCH"
    elseif mode == "ShoulderR" then
        return if isEn then "CAM: RIGHT SHOULDER" else "CAM: SÁT VAI PHẢI"
    elseif mode == "ShoulderL" then
        return if isEn then "CAM: LEFT SHOULDER" else "CAM: SÁT VAI TRÁI"
    elseif mode == "Cockpit" then
        return if isEn then "CAM: 3D COCKPIT" else "CAM: BUỒNG LÁI 3D"
    end
    return if isEn then "CAM: STANDARD" else "CAM: CHUẨN SAU VAI"
end

-- Hàm tính góc camera thuần toán học (zero dependency -> chạy được unit test thuần Luau!)
function CameraRig.compute(
    mode: Mode,
    cx: number,
    cy: number,
    cz: number,
    fx: number,
    fz: number,
    rx: number,
    rz: number,
    tx: number,
    ty: number,
    tz: number,
    dist: number,
    seat: string,
    aim: number,
    stepPhase: number,
    walk: number,
    dashActive: boolean,
    surgeActive: boolean,
    sx: number,
    sy: number,
    sroll: number,
    watch: boolean,
    noMotion: boolean
): PoseOut
    local shX = if noMotion then 0 else sx
    local shY = if noMotion then 0 else sy
    local shRoll = if noMotion then 0 else sroll
    local aimOff = if seat == "Right" then 5 * aim else 0

    if watch then
        local radius = math.clamp(dist * 0.36, 16, 39)
        return {
            pos = { cx - fx * 29 - rx * 41, cy + 12, cz - fz * 29 - rz * 41 },
            look = { cx + fx * radius + rx * 4, cy, cz + fz * radius + rz * 4 },
            fov = 54,
            snap = false,
            roll = 0,
        }
    end

    if mode == "Cockpit" then
        local eyeX = cx + fx * 6 + rx * shX * 0.25
        local eyeY = cy + 8 + shY * 0.25
        local eyeZ = cz + fz * 6 + rz * shX * 0.25
        local baseLookX = eyeX + fx * 42
        local baseLookY = eyeY - 3.2
        local baseLookZ = eyeZ + fz * 42
        local lookX = baseLookX + (tx - baseLookX) * 0.32
        local lookY = baseLookY + ((ty + 2) - baseLookY) * 0.32
        local lookZ = baseLookZ + (tz - baseLookZ) * 0.32
        -- Khóa chặt góc nghiêng buồng lái <= 0.008 rad (~0.46 độ) chống chóng mặt (khắc phục video 3)
        local cockRoll = math.clamp(shRoll * 0.28, -0.008, 0.008)
        return {
            pos = { eyeX, eyeY, eyeZ },
            look = { lookX, lookY, lookZ },
            fov = 76,
            snap = true,
            roll = cockRoll,
        }
    end

    local radius = math.clamp(dist * 0.36, 16, 39)
    local side = math.clamp(41 - dist * 0.2, 16, 39)
    local back = 29
    local height = 24
    local lookY = cy
    local baseFov = 61
    local bobY = 0
    local aside = 4 -- how far beside the foe the lens looks

    if mode == "Heavy" then
        -- Góc thấp hơn để tôn chiều cao robot khổng lồ, phản ứng nhẹ theo nhịp bước chân
        back = 31
        side = math.clamp(30 - dist * 0.14, 15, 29)
        height = 11.5
        lookY = cy + 3.2
        baseFov = 58
        if not noMotion and walk > 0.1 then
            bobY = math.abs(math.sin(stepPhase)) * -0.52 * math.min(1, walk)
        end
    elseif mode == "Wide" then
        -- Quan sát toàn thân, mặt nước & mốc công trình quy mô xung quanh
        back = 45
        side = math.clamp(48 - dist * 0.16, 28, 48)
        height = 22
        lookY = cy + 1.0
        baseFov = 64
    elseif mode == "Combat" then
        -- Tự co giãn theo cự ly chiến đấu để giữ cả Mech & Boss trong khung mà không xoay đột ngột
        local farFactor = math.clamp((dist - 40) / 110, 0, 1)
        back = 26 + farFactor * 12
        side = 28 + farFactor * 10
        height = 20 + farFactor * 6
        radius = math.clamp(dist * 0.44, 18, 52)
        lookY = cy + (ty - cy) * 0.22
        baseFov = 62
    elseif mode == "ShoulderR" or mode == "ShoulderL" then
        local hand = if mode == "ShoulderL" then -1 else 1
        local close = math.clamp((36 - dist) / 20, 0, 1) -- a foe that stands close or is large needs room
        back = 25 + 9 * close
        side = (17 + 9 * close) * hand
        height = 15 + 3 * close
        radius = math.clamp(dist * 0.55, 14, 60)
        lookY = cy + 2
        baseFov = 64
        aside = 5 * hand
    end

    local fov = if noMotion
        then baseFov
        elseif dashActive then baseFov + 3.5
        elseif surgeActive then baseFov + 2.0
        else baseFov

    return {
        pos = {
            cx - fx * back + rx * (side + shX),
            math.max(4.5, cy + height + bobY + shY),
            cz - fz * back + rz * (side + shX),
        },
        look = {
            cx + fx * radius + rx * (aside + aimOff),
            lookY + shY * 0.45,
            cz + fz * radius + rz * (aside + aimOff),
        },
        fov = fov,
        snap = false,
        roll = shRoll,
    }
end

-- Khung Buồng lái 3D tối giản gắn theo camera ở chế độ Cockpit (tạo 1 lần, 0 runtime Instance.new,
-- đồng bộ trực tiếp Pin / Nhiệt / Sync / Lò phản ứng / Hư hại bộ phận / Dual từ dữ liệu server thật).
function CameraRig.makeCockpitOverlay()
    local folder = Instance.new("Folder")
    folder.Name = "Cockpit3DOverlay"
    folder.Parent = workspace

    local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
    local dark = Color3.fromHex("0f1a28")
    local cyan = Color3.fromHex("2ce6ff")
    local amber = Color3.fromHex("ffb447")
    local red = Color3.fromHex("ff3b4f")
    local green = Color3.fromHex("49f0a0")
    local HIDDEN = F(0, -160, 0)

    local function part(sz: Vector3, col: Color3, lit: boolean?, alpha: number?): Part
        local p = Instance.new("Part")
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.CastShadow = false
        p.TopSurface = Enum.SurfaceType.Smooth
        p.BottomSurface = Enum.SurfaceType.Smooth
        p.Material = if lit then Enum.Material.Neon else Enum.Material.Metal
        p.Color = col
        p.Size = sz
        p.Transparency = alpha or 0
        p.CFrame = HIDDEN
        p.Parent = folder
        return p
    end

    -- 2 thanh khung kính nghiêng ngoài rìa + táp-lô đáy + 6 đèn trạng thái thời gian thực.
    -- Táp-lô là kính mờ, nằm dưới 35 độ so với tâm nhìn (mép màn hình là 38), khung kính ngoài 50 độ,
    -- để vòng báo đòn và thân quái vẫn thấy được ở cự ly cận chiến.
    local strutL = part(V(0.14, 2.4, 0.14), dark)
    local strutR = part(V(0.14, 2.4, 0.14), dark)
    local dash = part(V(4.6, 0.24, 0.42), dark, false, 0.5)
    local glassRim = part(V(4.3, 0.03, 0.06), cyan, true, 0.35)
    local indPower = part(V(0.38, 0.09, 0.08), cyan, true)
    local indHeat = part(V(0.38, 0.09, 0.08), amber, true)
    local indSync = part(V(0.38, 0.09, 0.08), cyan, true)
    local indReactor = part(V(0.46, 0.11, 0.08), green, true)
    local indParts = part(V(0.34, 0.09, 0.08), green, true)
    local indDual = part(V(0.34, 0.09, 0.08), cyan, true)

    local list: { BasePart } = { strutL, strutR, dash, glassRim, indPower, indHeat, indSync, indReactor, indParts, indDual }
    local offsets: { CFrame } = {
        F(-2.55, 0.10, -2.05) * A(0, 0, -0.14),
        F(2.55, 0.10, -2.05) * A(0, 0, 0.14),
        F(0, -1.71, -2.18) * A(0.26, 0, 0),
        F(0, -1.51, -2.14),
        F(-1.02, -1.48, -2.04),
        F(-0.56, -1.48, -2.04),
        F(-0.10, -1.48, -2.04),
        F(0.36, -1.48, -2.04),
        F(0.80, -1.48, -2.04),
        F(1.18, -1.48, -2.04),
    }
    local frames: { CFrame } = table.create(#list, HIDDEN)
    local shown = false

    return function(active: boolean, camCf: CFrame, m: any?, d: any?, t: number)
        if not active or not m then
            if shown then
                shown = false
                for i = 1, #list do
                    frames[i] = HIDDEN
                end
                workspace:BulkMoveTo(list, frames, Enum.BulkMoveMode.FireCFrameChanged)
            end
            return
        end
        shown = true
        -- Đồng bộ màu đèn 3D với dữ liệu server thực
        local energy = m.energy or 100
        local heat = m.heat or 0
        local sync = m.sync or 0
        local minPart = math.min(m.arm or 100, m.leg or 100, m.chest or 100)
        indPower.Color = if energy < 20 then red elseif energy < 35 then amber else cyan
        indHeat.Color = if heat >= 80 or m.mode == "Hot" or m.mode == "Lock" then red elseif heat >= 50 then amber else cyan
        indSync.Color = if sync >= 100 then green elseif sync >= 70 then cyan else dark
        indReactor.Color = if m.mode == "Critical" then amber elseif m.mode == "Lock" then red elseif (m.od or 0) > t then cyan else green
        indParts.Color = if minPart < 30 then red elseif minPart < 60 then amber else green
        indDual.Color = if d and d.dual then green elseif d and d.other then amber else cyan

        for i = 1, #list do
            frames[i] = camCf * offsets[i]
        end
        workspace:BulkMoveTo(list, frames, Enum.BulkMoveMode.FireCFrameChanged)
    end
end

return CameraRig
