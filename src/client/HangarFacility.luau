--!strict
-- HANGAR 3D (Nhóm M: M01–M10) & CĂN CỨ NGOÀI TRẬN (Nhóm N: N01–N10)
-- Công trình 3D đa góc nhìn + 7 trạng thái vận hành + 6 API bàn giao cho Claude (PrepareBay, OpenHangarDoors, CloseHangarDoors, ReleasePlatform, SetAlarm, ResetHangar).
-- Chỉ điều khiển kiến trúc/cửa/bệ/đèn — Claude điều khiển robot & camera cinematic!
local Kit = require(script.Parent.WorldKit)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local concrete = Kit.mat.concrete

local HangarFacility = {}

export type HangarState = "Offline" | "Maintenance" | "Ready" | "Alert" | "Deployment" | "Return" | "Damaged"

HangarFacility.STATES = { "Offline", "Maintenance", "Ready", "Alert", "Deployment", "Return", "Damaged" } :: { HangarState }

function HangarFacility.build(parent: Instance, includeBaseWings: boolean?, qaMode: boolean?)
    local root = Instance.new("Folder")
    root.Name = "World_Hangar3D_Facility"
    root.Parent = parent

    local dark = rgb("14202e")
    local slate = rgb("263442")
    local deck = rgb("333b44")
    local pale = rgb("8ea6bc")
    local white = rgb("eef7ff")
    local cyan = rgb("2ce6ff")
    local amber = rgb("ffb447")
    local red = rgb("ff3b45")
    local green = rgb("3ef28a")
    local bioGreen = rgb("58ff8a")

    local function box(p: Instance, x: number, y: number, z: number, w: number, h: number, d: number, col: Color3, lit: boolean?, mat: Enum.Material?, rot: CFrame?): Part
        return Kit.box(p, V(w, h, d), F(x, y, z) * (rot or F()), col, if lit then glow else (mat or steel))
    end

    -- -------------------------------------------------------------------------
    -- NHÓM M (M01–M10): HANGAR 3D CHÍNH (tâm bệ đứng tại 0, 0, 0; hướng xuất kích -Z)
    -- -------------------------------------------------------------------------
    local bay = Instance.new("Model")
    bay.Name = "Hangar_MainBay"
    bay.Parent = root

    -- Sàn Hangar rộng 120×110 + đường dẫn nối trực tiếp ra chiến trường (M10)
    box(bay, 0, -1.5, 0, 130, 3, 120, deck, false, concrete)
    box(bay, 0, -1.4, -84, 58, 3, 56, deck, false, concrete)
    for _, s in ipairs({ -1, 1 }) do
        box(bay, s * 14, 0.08, -42, 0.9, 0.08, 96, amber, true)
    end

    -- M01 Bệ đứng robot khổng lồ + 2 khóa chân thủy lực cơ khí (ReleasePlatform mở khóa!)
    local platformRing = Kit.box(bay, V(0.5, 28, 28), F(0, 0.25, 0) * A(0, 0, math.pi / 2), slate, steel, "Tube")
    local platformRim = Kit.box(bay, V(0.55, 29.6, 29.6), F(0, 0.18, 0) * A(0, 0, math.pi / 2), cyan, glow, "Tube")
    local clampL = box(bay, -7.5, 1.4, 0, 4.2, 2.8, 8.4, amber)
    local clampR = box(bay, 7.5, 1.4, 0, 4.2, 2.8, 8.4, amber)

    -- M02 Cổng triển khai 2 lớp (Lớp trong kín áp suất + Lớp ngoài giáp nặng, đặt tại Z = -46)
    local innerDoorL = box(bay, -13, 21, -44.2, 25, 42, 1.8, slate)
    local innerDoorR = box(bay, 13, 21, -44.2, 25, 42, 1.8, slate)
    local outerDoorL = box(bay, -13, 21, -48.0, 26, 42, 2.4, dark)
    local outerDoorR = box(bay, 13, 21, -48.0, 26, 42, 2.4, dark)

    -- M03 Hệ thống cầu bảo trì 2 tầng + M04 Cánh tay cơ khí bảo dưỡng + M05 Dây cáp & ống nhiên liệu + M07 Thang máy & thang bộ
    local statusBeacons: { Part } = {}
    local armL: Part
    local armR: Part
    for _, s in ipairs({ -1, 1 }) do
        -- Vách kết cấu dầm chữ H chịu lực hai bên khoang Hangar
        box(bay, s * 46, 25, 0, 12, 50, 108, dark)
        box(bay, s * 36, 25, -46, 16, 50, 12, slate)
        -- M03 Cầu bảo trì 2 tầng (Y=12 & Y=24) có lan can phát sáng an toàn
        for _, cy in ipairs({ 12, 24 }) do
            box(bay, s * 29, cy, 4, 14, 0.8, 72, slate)
            table.insert(statusBeacons, box(bay, s * 22.1, cy + 1.1, 4, 0.35, 0.35, 72, amber, true))
        end
        -- M04 Cánh tay cơ khí bảo dưỡng gập mở vào vai robot
        local arm = box(bay, s * 18, 21, 0, 14, 2.4, 2.6, amber, false, steel, A(0, 0, -s * 0.14))
        if s < 0 then armL = arm else armR = arm end
        -- M05 Dây cáp năng lượng & ống dẫn nhiên liệu treo từ mái xuống bệ
        box(bay, s * 15, 34, 12, 1.1, 24, 1.1, rgb("246b7d"), false, steel, A(0.18, 0, s * 0.25))
        box(bay, s * 17, 34, 15, 1.3, 24, 1.3, rgb("9e4d28"), false, steel, A(0.15, 0, s * 0.22))
        -- M07 Thang máy kỹ thuật kính + thang bộ nhiều bậc
        box(bay, s * 37, 15, -24, 5.2, 30, 5.2, rgb("324d63"))
        table.insert(statusBeacons, box(bay, s * 34.3, 15, -24, 0.4, 28, 3.6, cyan, true))
        for st = 0, 7 do
            box(bay, s * 27, 0.7 + st * 1.45, -28 + st * 0.8, 2.2, 0.25, 0.9, pale)
        end
        -- M08 Nhân viên kỹ thuật mô phỏng tỷ lệ thật (cao 1.35u trên sàn & cầu bảo trì!)
        box(bay, s * 19, 0.72, -14, 0.55, 1.35, 0.55, amber)
        box(bay, s * 24, 13.1, -8, 0.55, 1.35, 0.55, white)
        box(bay, s * 24, 25.1, 10, 0.55, 1.35, 0.55, cyan)
    end
    -- Mái vòm dầm thép & giàn đèn công nghiệp phía trên khoang
    box(bay, 0, 50, 0, 108, 5, 112, dark)
    for gz = -30, 30, 20 do
        table.insert(statusBeacons, box(bay, 0, 47.2, gz, 54, 0.8, 2.2, white, true))
    end

    -- M06 Trạm kiểm soát kỹ thuật + M09 Màn hình kỹ thuật & đèn báo trạng thái nhìn thẳng vào robot!
    box(bay, 0, 16, 46, 48, 12, 14, slate)
    local screenMain = box(bay, 0, 16.5, 38.8, 34, 6.2, 0.5, cyan, true)
    table.insert(statusBeacons, screenMain)
    Kit.tag3d(bay, screenMain, "DOCK 07 HANGAR • BAY CONTROL", cyan, 5.0, 220)

    -- -------------------------------------------------------------------------
    -- NHÓM N (N01–N10): CĂN CỨ VÀ 10 KHU VỰC NGOÀI TRẬN (nối liền 2 cánh & hậu phương Hangar)
    -- -------------------------------------------------------------------------
    local baseWings: { string } = {}
    if includeBaseWings ~= false then
        local base = Instance.new("Model")
        base.Name = "Base_OutOfMatch_Complex"
        base.Parent = root
        local rooms = {
            { id = "N01_CommandCenter", label = "N01 • COMMAND CENTER", x = 0, z = 78, w = 44, d = 28, col = cyan },
            { id = "N02_TacticalRoom", label = "N02 • PHÒNG CHIẾN THUẬT", x = -48, z = 78, w = 32, d = 24, col = amber },
            { id = "N03_KaijuLab", label = "N03 • NGHIÊN CỨU KAIJU", x = 48, z = 78, w = 32, d = 24, col = bioGreen },
            { id = "N04_Armory", label = "N04 • KHO VŨ KHÍ", x = -76, z = 34, w = 28, d = 26, col = red },
            { id = "N05_RepairBay", label = "N05 • XƯỞNG SỬA CHỮA", x = 76, z = 34, w = 28, d = 26, col = amber },
            { id = "N06_TrainingGround", label = "N06 • KHU HUẤN LUYỆN", x = -76, z = -12, w = 30, d = 34, col = green },
            { id = "N07_SimulationRoom", label = "N07 • PHÒNG MÔ PHỎNG DRIFT", x = 76, z = -12, w = 28, d = 26, col = cyan },
            { id = "N08_PilotLounge", label = "N08 • PHÒNG CHỜ PILOT", x = -48, z = 112, w = 30, d = 22, col = rgb("ffd688") },
            { id = "N09_MechShowcase", label = "N09 • TRƯNG BÀY ROBOT", x = 0, z = 116, w = 36, d = 26, col = cyan },
            { id = "N10_WorldMissionBoard", label = "N10 • BẢNG NHIỆM VỤ THẾ GIỚI", x = 48, z = 112, w = 30, d = 22, col = amber },
        }
        for _, rm in ipairs(rooms) do
            table.insert(baseWings, rm.id)
            local rmFloor = box(base, rm.x, -0.8, rm.z, rm.w, 1.6, rm.d, deck, false, concrete)
            box(base, rm.x, 5.5, rm.z + rm.d * 0.48, rm.w, 11, 1.4, dark)
            local accent = box(base, rm.x, 2.2, rm.z, rm.w * 0.42, 3.2, rm.d * 0.36, rm.col, true)
            Kit.tag3d(base, rmFloor, rm.label, rm.col, 9.5, 240)
            -- Chi tiết đặc thù nổi bật: bể mẫu Kaiju (N03), sa bàn 3D (N02), bia tập (N06), bục trưng bày (N09)
            if rm.id == "N03_KaijuLab" then
                Kit.box(base, V(6, 9, 6), F(rm.x, 4.8, rm.z), bioGreen, glow, "Tube", 0.35)
            elseif rm.id == "N09_MechShowcase" then
                Kit.box(base, V(0.4, 16, 16), F(rm.x, 0.3, rm.z) * A(0, 0, math.pi / 2), cyan, glow, "Tube")
            end
            letUnused(accent)
        end
    end

    if qaMode then
        Kit.buildDarkRobotProxy(root, 0, 0.5, 0, 0)
    end

    -- -------------------------------------------------------------------------
    -- MÁY TRẠNG THÁI 7 CHẾ ĐỘ & 6 API BÀN GIAO CHO CLAUDE
    -- -------------------------------------------------------------------------
    local curState: HangarState = "Ready"
    local doorsOpen = false
    local platformReleased = false
    local alarmOn = false

    local function syncVisuals()
        local doorX = if doorsOpen then 36 else 13
        innerDoorL.CFrame = F(-doorX, 21, -44.2)
        innerDoorR.CFrame = F(doorX, 21, -44.2)
        outerDoorL.CFrame = F(-doorX - (if doorsOpen then 2 else 0), 21, -48.0)
        outerDoorR.CFrame = F(doorX + (if doorsOpen then 2 else 0), 21, -48.0)

        local clampX = if platformReleased then 14.5 else 7.5
        clampL.CFrame = F(-clampX, 1.4, 0)
        clampR.CFrame = F(clampX, 1.4, 0)

        local armX = if platformReleased or doorsOpen then 25 else 18
        armL.CFrame = F(-armX, 21, 0) * A(0, 0, if platformReleased then 0.35 else 0.14)
        armR.CFrame = F(armX, 21, 0) * A(0, 0, if platformReleased then -0.35 else -0.14)

        local col = if curState == "Offline" then rgb("3a4450")
            elseif curState == "Alert" or alarmOn then red
            elseif curState == "Damaged" then rgb("ff6d2b")
            elseif curState == "Maintenance" then amber
            elseif curState == "Deployment" then green
            else cyan
        platformRim.Color = col
        screenMain.Color = col
        for _, b in ipairs(statusBeacons) do
            b.Transparency = if curState == "Offline" then 0.85 else 0
            if alarmOn or curState == "Alert" then
                b.Color = red
            elseif curState == "Maintenance" then
                b.Color = amber
            else
                b.Color = cyan
            end
        end
    end

    local function setState(st: HangarState)
        curState = st
        alarmOn = (st == "Alert" or st == "Damaged")
        if st == "Deployment" then
            doorsOpen = true
            platformReleased = true
        elseif st == "Offline" or st == "Maintenance" then
            doorsOpen = false
            platformReleased = false
        end
        syncVisuals()
    end

    local function prepareBay()
        curState = "Ready"
        doorsOpen = false
        platformReleased = false
        alarmOn = false
        syncVisuals()
    end

    local function openHangarDoors()
        doorsOpen = true
        if curState == "Ready" or curState == "Alert" then curState = "Deployment" end
        syncVisuals()
    end

    local function closeHangarDoors()
        doorsOpen = false
        syncVisuals()
    end

    local function releasePlatform()
        platformReleased = true
        syncVisuals()
    end

    local function setAlarm(on: boolean)
        alarmOn = on
        if on then curState = "Alert" elseif curState == "Alert" then curState = "Ready" end
        syncVisuals()
    end

    local function resetHangar()
        prepareBay()
    end

    syncVisuals()

    return {
        root = root,
        PrepareBay = prepareBay,
        OpenHangarDoors = openHangarDoors,
        CloseHangarDoors = closeHangarDoors,
        ReleasePlatform = releasePlatform,
        SetAlarm = setAlarm,
        ResetHangar = resetHangar,
        SetState = setState,
        GetState = function()
            return {
                state = curState,
                doorsOpen = doorsOpen,
                platformReleased = platformReleased,
                alarm = alarmOn,
                baseRoomCount = #baseWings,
            }
        end,
    }
end

function letUnused(_: any) end

return HangarFacility
