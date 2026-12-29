--!strict
-- Hợp đồng môi trường 3 chiến trường (Thượng Hải • New York • Vịnh Hạ Long) và bảng Marker bàn giao cho Claude.
-- Thuần Luau (zero Roblox globals) để chạy luau-analyze & kiểm thử hình học tự động (clearance/tầm nhìn).
local WorldMeta = {}

export type MapId = "Shanghai" | "NewYork" | "HaLong" | "NightHarbor"
export type SurfaceKind = "dry" | "wet_dock" | "flood_edge" | "channel" | "open_water"

export type Marker = {
    name: string,
    map: MapId,
    x: number,
    y: number,
    z: number,
    dirX: number,
    dirY: number,
    dirZ: number,
    note: string,
}

export type BoxCollider = {
    name: string,
    cx: number,
    cy: number,
    cz: number,
    sx: number,
    sy: number,
    sz: number,
}

export type MapSpec = {
    id: MapId,
    nameVi: string,
    nameEn: string,
    decisionVi: string,
    spawn: { x: number, y: number, z: number, yaw: number },
    waterY: number,
    convoyZ: number,
    bossSpawn: { x: number, y: number, z: number },
    markers: { Marker },
    colliders: { BoxCollider },
}

-- Kích thước robot thử nghiệm đọc từ src/client/Rig.luau (1 stud ≈ 3m công trình)
WorldMeta.ROBOT_DIMS = {
    height = 25.5,
    shoulderWidth = 18.0,
    armReach = 24.0,
    footRadius = 5.5,
    turnRadius = 14.0,
}

local MAPS: { [MapId]: MapSpec } = {
    Shanghai = {
        id = "Shanghai",
        nameVi = "THƯỢNG HẢI • DOCK 07 SÔNG HOÀNG PHỐ",
        nameEn = "SHANGHAI • DOCK 07 HUANGPU RIVER",
        decisionVi = "Bảo vệ đoàn xe dọc bến sông Hoàng Phố trước mặt Lục Gia Chủy",
        spawn = { x = 0, y = 0, z = 47, yaw = 0 },
        waterY = -2.2,
        convoyZ = 90,
        bossSpawn = { x = 0, y = 0, z = -111 },
        markers = {
            { name = "SH_HangarDoor_PivotL", map = "Shanghai", x = -22, y = 20.5, z = 132, dirX = -1, dirY = 0, dirZ = 0, note = "Trục trượt cánh cửa Hangar trái (mở về X=-36, hành trình 22 studs)" },
            { name = "SH_HangarDoor_PivotR", map = "Shanghai", x = 22, y = 20.5, z = 132, dirX = 1, dirY = 0, dirZ = 0, note = "Trục trượt cánh cửa Hangar phải (mở về X=+36, hành trình 22 studs)" },
            { name = "SH_DeployPad", map = "Shanghai", x = 0, y = 0.2, z = 148, dirX = 0, dirY = 0, dirZ = -1, note = "Điểm đứng robot trong sàn Hangar nhìn thẳng qua cổng Z=132 ra sông Hoàng Phố & Lục Gia Chủy" },
            { name = "SH_MechSpawn", map = "Shanghai", x = 0, y = 0, z = 47, dirX = 0, dirY = 0, dirZ = -1, note = "Tọa độ spawn chiến đấu khớp Battle.luau" },
            { name = "SH_ConvoyChoke", map = "Shanghai", x = 22, y = 0, z = 90, dirX = 1, dirY = 0, dirZ = 0, note = "Điểm đoàn xe bị chặn; tầm nhìn thoáng thấy xe, hướng quái (-Z) và đường né" },
            { name = "SH_HuangpuWater", map = "Shanghai", x = 0, y = -2.2, z = -190, dirX = 1, dirY = 0, dirZ = 0, note = "Mặt sông Hoàng Phố (luồng chảy từ phải sang trái khi nhìn về Lục Gia Chủy)" },
            { name = "SH_BossArena", map = "Shanghai", x = 0, y = 0, z = -111, dirX = 0, dirY = 0, dirZ = 1, note = "Bến hàng mở đấu trường Boss khớp Battle.luau" },
            { name = "SH_SafeCam_Hangar", map = "Shanghai", x = 0, y = 16, z = 152, dirX = 0, dirY = 0, dirZ = -1, note = "Vùng camera an toàn ngưỡng cửa hangar" },
            { name = "SH_SafeCam_Convoy", map = "Shanghai", x = -28, y = 22, z = 122, dirX = 0.65, dirY = -0.12, dirZ = -0.75, note = "Vùng camera sau vai an toàn tại điểm đoàn xe" },
        },
        colliders = {
            -- 2 trụ cổng Hangar ngoài làn xuất kích (cửa mở rộng 44 studs ở giữa [-22..+22] tại Z=132)
            { name = "SH_HangarWallL", cx = -50, cy = 23, cz = 134, sx = 56, sy = 46, sz = 12 },
            { name = "SH_HangarWallR", cx = 50, cy = 23, cz = 134, sx = 56, sy = 46, sz = 12 },
            -- Kho cảng sát mép ngoài (|x| >= 156, hoàn toàn ngoài biên chiến đấu [-138..138])
            { name = "SH_WarehouseW", cx = -168, cy = 18, cz = 20, sx = 24, sy = 36, sz = 120 },
            { name = "SH_WarehouseE", cx = 168, cy = 18, cz = 20, sx = 24, sy = 36, sz = 120 },
        },
    },
    NewYork = {
        id = "NewYork",
        nameVi = "NEW YORK • HỘ TỐNG LOWER MANHATTAN",
        nameEn = "NEW YORK • LOWER MANHATTAN ESCORT",
        decisionVi = "Quan sát hai bên sườn khi đoàn xe vượt giao lộ phố cao ốc",
        spawn = { x = 0, y = 0, z = 47, yaw = 0 },
        waterY = -2.8,
        convoyZ = 90,
        bossSpawn = { x = 0, y = 0, z = -111 },
        markers = {
            { name = "NY_DeployPier", map = "NewYork", x = 0, y = 0.2, z = 148, dirX = 0, dirY = 0, dirZ = -1, note = "Bến triển khai phía Nam Lower Manhattan nhìn thẳng trục One WTC" },
            { name = "NY_MechSpawn", map = "NewYork", x = 0, y = 0, z = 47, dirX = 0, dirY = 0, dirZ = -1, note = "Điểm đặt chân robot trên đại lộ chính" },
            { name = "NY_IntersectionFlank", map = "NewYork", x = 0, y = 0, z = 82, dirX = 0, dirY = 0, dirZ = -1, note = "Giao lộ hở sườn (rộng 140x58 studs): thấy rủi ro từ 2 phố cắt ngang Đông/Tây, đủ vòng quay đoàn xe" },
            { name = "NY_FlankThreatW", map = "NewYork", x = -118, y = 0, z = 82, dirX = 1, dirY = 0, dirZ = 0, note = "Hướng quái áp sườn từ phố nhánh phía Tây (hướng sông Hudson)" },
            { name = "NY_FlankThreatE", map = "NewYork", x = 118, y = 0, z = 82, dirX = -1, dirY = 0, dirZ = 0, note = "Hướng quái áp sườn từ phố nhánh phía Đông (hướng East River)" },
            { name = "NY_WaterfrontBoss", map = "NewYork", x = 0, y = 0, z = -111, dirX = 0, dirY = 0, dirZ = 1, note = "Quảng trường ven sông Hudson đủ rộng cho giao chiến Boss" },
            { name = "NY_HudsonWater", map = "NewYork", x = -190, y = -2.8, z = -60, dirX = 0, dirY = 0, dirZ = 1, note = "Mặt sông Hudson phía Tây Lower Manhattan" },
            { name = "NY_SafeCam_Corridor", map = "NewYork", x = 12, y = 22, z = 108, dirX = -0.07, dirY = 0.02, dirZ = -0.99, note = "Vùng camera an toàn dọc phố hướng One WTC (không bị mái hiên che)" },
            { name = "NY_SafeCam_Turn90", map = "NewYork", x = -42, y = 22, z = 14, dirX = 0.88, dirY = -0.08, dirZ = -0.46, note = "Vùng camera kiểm chứng quay 90 độ qua góc phố" },
        },
        colliders = {
            -- 4 khối nhà cao ốc định hình phố Lower Manhattan, chừa giao lộ hở sườn rộng Z=[48..116] và lòng đường X=[-76..+76]
            { name = "NY_BlockSW", cx = -112, cy = 44, cz = 142, sx = 68, sy = 88, sz = 44 },
            { name = "NY_BlockSE", cx = 112, cy = 48, cz = 142, sx = 68, sy = 96, sz = 44 },
            { name = "NY_BlockNW", cx = -114, cy = 54, cz = 12, sx = 66, sy = 108, sz = 62 },
            { name = "NY_BlockNE", cx = 114, cy = 58, cz = 12, sx = 66, sy = 116, sz = 62 },
        },
    },
    HaLong = {
        id = "HaLong",
        nameVi = "VỊNH HẠ LONG • LEVIATHAN GIỮA ĐẢO ĐÁ VÔI",
        nameEn = "HA LONG BAY • LEVIATHAN KARST CHANNEL",
        decisionVi = "Theo dõi dấu sóng qua khe đảo đá vôi để đoán hướng Leviathan trồi lên",
        spawn = { x = 0, y = 0, z = 47, yaw = 0 },
        waterY = 0.0,
        convoyZ = 90,
        bossSpawn = { x = 0, y = 0, z = -111 },
        markers = {
            { name = "HL_FloatingDock", map = "HaLong", x = 0, y = 1.0, z = 144, dirX = 0, dirY = 0, dirZ = -1, note = "Bến triển khai nổi có đèn beacon dẫn hướng về bến trên cả Lite và Cinema" },
            { name = "HL_MechSpawn", map = "HaLong", x = 0, y = 0, z = 47, dirX = 0, dirY = 0, dirZ = -1, note = "Vùng nước nông hành lang giữa hai cụm đảo" },
            { name = "HL_ChannelGap", map = "HaLong", x = 0, y = 0, z = -42, dirX = 0, dirY = 0, dirZ = -1, note = "Khe luồng hẹp giữa 2 đảo karst (-78,-44) và (+78,-44), tầm nhìn thẳng tới sóng Boss" },
            { name = "HL_BossWaveReveal", map = "HaLong", x = 0, y = 0.4, z = -88, dirX = 0.25, dirY = 0, dirZ = 0.96, note = "Điểm lộ vệt sóng Leviathan qua khe đảo (nhìn thấy trước 2.4-3.2s trước khi lộ toàn thân ở Z=-111)" },
            { name = "HL_BossArenaBay", map = "HaLong", x = 0, y = 0, z = -111, dirX = 0, dirY = 0, dirZ = 1, note = "Vịnh mở rộng cho trận Boss Leviathan" },
            { name = "HL_HonTrongMai", map = "HaLong", x = 50, y = 0, z = -142, dirX = -0.31, dirY = 0, dirZ = 0.95, note = "Mốc địa danh Hòn Trống Mái lộ toàn thân rõ nét qua khe đảo từ hướng Tây-Nam -> Đông-Bắc" },
            { name = "HL_DeepWaterEdgeW", map = "HaLong", x = -70, y = 0, z = 0, dirX = 1, dirY = 0, dirZ = 0, note = "Ranh giới nước sâu/nguy hiểm bờ Tây khớp |x|>=70 của gameplay" },
            { name = "HL_DeepWaterEdgeE", map = "HaLong", x = 70, y = 0, z = 0, dirX = -1, dirY = 0, dirZ = 0, note = "Ranh giới nước sâu/nguy hiểm bờ Đông khớp |x|>=70 của gameplay" },
            { name = "HL_SafeCam_Reveal", map = "HaLong", x = 18, y = 18, z = 52, dirX = -0.18, dirY = -0.06, dirZ = -0.98, note = "Vị trí nhìn thấy vệt sóng đi qua khe đảo trước khi thấy toàn thân Leviathan" },
        },
        colliders = {
            -- 2 cụm đảo tạo khe luồng hẹp nhưng giữ thông thoáng hành lang chiến đấu X=[-66..+66]
            { name = "HL_KarstGateW", cx = -108, cy = 36, cz = -44, sx = 54, sy = 72, sz = 46 },
            { name = "HL_KarstGateE", cx = 108, cy = 40, cz = -44, sx = 54, sy = 80, sz = 46 },
            { name = "HL_KarstSouthW", cx = -118, cy = 30, cz = 64, sx = 46, sy = 60, sz = 44 },
            { name = "HL_KarstSouthE", cx = 118, cy = 32, cz = 64, sx = 46, sy = 64, sz = 44 },
        },
    },
}

function WorldMeta.get(id: MapId): MapSpec
    return MAPS[id] or MAPS.Shanghai
end

function WorldMeta.list(): { MapId }
    return { "Shanghai", "NewYork", "HaLong" }
end

-- Ánh xạ mặc định chế độ chơi -> bản đồ (vẫn cho phép QA override chọn trực tiếp 1 trong 3 map)
function WorldMeta.mapForMode(mode: number?, override: MapId?): MapId
    if override and MAPS[override] then
        return override
    end
    if mode == 6 then
        return "NewYork"
    elseif mode == 3 or mode == 7 then
        return "HaLong"
    end
    return "Shanghai"
end

-- Hợp đồng cung cấp cao độ mặt nước & loại bề mặt cho Claude (hiệu ứng bước chân nước / Boss trồi lên)
function WorldMeta.sampleSurface(id: MapId, x: number, z: number, flooded: boolean?): (number, SurfaceKind)
    local ax = math.abs(x)
    local az = math.abs(z)
    if id == "HaLong" then
        if z >= 126 and ax <= 36 then
            return 1.0, "wet_dock"
        elseif ax >= 70 or az >= 150 then
            return 0.0, "open_water"
        end
        return 0.0, "channel"
    elseif id == "NewYork" then
        if x <= -144 or x >= 175 then
            return -2.8, "open_water"
        elseif flooded and ax >= 70 then
            return 2.0, "flood_edge"
        end
        return 0.0, "dry"
    else
        -- Shanghai Dock 07
        if ax > 150 or az > 158 then
            return -2.2, "open_water"
        elseif flooded and ax >= 70 then
            return 2.0, "flood_edge"
        elseif z >= 142 then
            return 0.2, "wet_dock"
        end
        return 0.0, "dry"
    end
end

-- Kiểm tra khoảng trống hình học (3 bài thử bắt buộc New York, tầm nhìn Thượng Hải & khe đảo Hạ Long)
function WorldMeta.hasClearance(id: MapId, x: number, z: number, radius: number): (boolean, string?)
    local spec = WorldMeta.get(id)
    for _, box in ipairs(spec.colliders) do
        local hx = box.sx * 0.5 + radius
        local hz = box.sz * 0.5 + radius
        if math.abs(x - box.cx) < hx and math.abs(z - box.cz) < hz then
            return false, box.name
        end
    end
    return true, nil
end

-- Kiểm tra tia tầm nhìn 2D (X, Z) giữa 2 điểm không bị khối collider che khuất
function WorldMeta.hasLineOfSight(id: MapId, x1: number, z1: number, x2: number, z2: number): (boolean, string?)
    local spec = WorldMeta.get(id)
    local steps = 24
    for i = 1, steps - 1 do
        local u = i / steps
        local px = x1 + (x2 - x1) * u
        local pz = z1 + (z2 - z1) * u
        for _, box in ipairs(spec.colliders) do
            if math.abs(px - box.cx) <= box.sx * 0.5 and math.abs(pz - box.cz) <= box.sz * 0.5 then
                return false, box.name
            end
        end
    end
    return true, nil
end

return WorldMeta
