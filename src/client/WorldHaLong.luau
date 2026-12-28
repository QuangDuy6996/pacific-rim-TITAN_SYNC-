--!strict
-- MAP 3: HẠ LONG — ABYSSAL AWAKENING (C01–C10, BẢN SẮC VIỆT NAM)
-- 20 biến thể đảo đá vôi karst khác hình khối (hang vòm xuyên thủy, rãnh đá, vách dựng, đỉnh răng cưa, chân khoét sóng),
-- lớp cây xanh phân bố theo độ dốc & độ cao, mốc Hòn Trống Mái, làng nổi + trạm kỹ thuật + tàu cá/tàu du lịch,
-- 3 tầng màu độ sâu biển và 4 điều kiện khí quyển (dawn_mist, afternoon_sun, moonlight, sea_storm).
local Kit = require(script.Parent.WorldKit)
local Meta = require(script.Parent.WorldMeta)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local slate = Kit.mat.slate
local grass = Kit.mat.grass

local WorldHaLong = {}

export type WeatherMode = "dawn_mist" | "afternoon_sun" | "moonlight" | "sea_storm"

-- 20 hồ sơ hình khối đảo karst khác biệt (C03): khác cấu trúc (arch/cleft/spire/ridge/twin/stepped/overhang/pillar) chứ không đổi màu!
export type KarstProfile = {
    id: string,
    shape: "arch" | "cleft" | "spire" | "ridge" | "twin" | "stepped" | "overhang" | "pillar",
    w: number,
    h: number,
    d: number,
    tiltX: number,
    tiltZ: number,
    foliageDensity: number, -- 0..1 phân bố theo độ dốc
}

WorldHaLong.KARST_VARIANTS = {
    { id = "K01_GateArchW", shape = "arch", w = 52, h = 72, d = 44, tiltX = 0.06, tiltZ = -0.08, foliageDensity = 0.85 },
    { id = "K02_GateOverhangE", shape = "overhang", w = 52, h = 78, d = 44, tiltX = -0.07, tiltZ = 0.10, foliageDensity = 0.80 },
    { id = "K03_CleftSouthW", shape = "cleft", w = 44, h = 58, d = 42, tiltX = 0.08, tiltZ = -0.06, foliageDensity = 0.90 },
    { id = "K04_SteppedSouthE", shape = "stepped", w = 44, h = 62, d = 42, tiltX = -0.06, tiltZ = 0.07, foliageDensity = 0.85 },
    { id = "K05_TwinShoulderW", shape = "twin", w = 44, h = 54, d = 38, tiltX = 0.05, tiltZ = -0.10, foliageDensity = 0.78 },
    { id = "K06_SpireShoulderE", shape = "spire", w = 42, h = 60, d = 36, tiltX = -0.08, tiltZ = 0.09, foliageDensity = 0.72 },
    { id = "K07_LongRidgeNW", shape = "ridge", w = 98, h = 92, d = 46, tiltX = 0.05, tiltZ = -0.09, foliageDensity = 0.92 },
    { id = "K08_SawRidgeFarNW", shape = "ridge", w = 118, h = 102, d = 48, tiltX = -0.04, tiltZ = 0.08, foliageDensity = 0.88 },
    { id = "K09_CleftRidgeNE", shape = "cleft", w = 102, h = 96, d = 48, tiltX = 0.07, tiltZ = 0.08, foliageDensity = 0.84 },
    { id = "K10_SteppedWallFarNE", shape = "stepped", w = 114, h = 88, d = 46, tiltX = -0.06, tiltZ = -0.07, foliageDensity = 0.90 },
    { id = "K11_LoneSpireMidW", shape = "spire", w = 28, h = 78, d = 26, tiltX = 0.09, tiltZ = -0.11, foliageDensity = 0.65 },
    { id = "K12_NeedlePillarFarC", shape = "pillar", w = 34, h = 98, d = 30, tiltX = -0.06, tiltZ = 0.09, foliageDensity = 0.60 },
    { id = "K13_TwinStackFarW", shape = "twin", w = 48, h = 114, d = 40, tiltX = 0.07, tiltZ = -0.08, foliageDensity = 0.75 },
    { id = "K14_ArchMonolithFarE", shape = "arch", w = 46, h = 106, d = 38, tiltX = -0.05, tiltZ = 0.11, foliageDensity = 0.70 },
    { id = "K15_OverhangFarEE", shape = "overhang", w = 52, h = 92, d = 42, tiltX = 0.08, tiltZ = 0.07, foliageDensity = 0.76 },
    { id = "K16_RidgeFarWW", shape = "ridge", w = 56, h = 98, d = 44, tiltX = -0.06, tiltZ = -0.09, foliageDensity = 0.82 },
    { id = "K17_CleftSentinelW", shape = "cleft", w = 38, h = 70, d = 34, tiltX = 0.10, tiltZ = -0.07, foliageDensity = 0.74 },
    { id = "K18_SpireSentinelE", shape = "spire", w = 36, h = 74, d = 32, tiltX = -0.09, tiltZ = 0.10, foliageDensity = 0.68 },
    { id = "K19_PillarBackNW", shape = "pillar", w = 32, h = 84, d = 28, tiltX = 0.07, tiltZ = 0.08, foliageDensity = 0.58 },
    { id = "K20_SteppedBackNE", shape = "stepped", w = 42, h = 88, d = 36, tiltX = -0.05, tiltZ = -0.08, foliageDensity = 0.80 },
} :: { KarstProfile }

function WorldHaLong.applyLighting(mode: WeatherMode, blackout: boolean, lite: boolean)
    local L = game:GetService("Lighting")
    if mode == "afternoon_sun" then
        L.ClockTime = 16.6
        L.Brightness = if blackout then 1.1 else 2.75
        L.EnvironmentDiffuseScale = 0.66
        L.EnvironmentSpecularScale = 0.70
        L.Ambient = rgb("8c8676")
        L.OutdoorAmbient = rgb("c4a882")
        L.FogColor = rgb("8ea6a0")
        L.FogStart = 180
        L.FogEnd = if lite then 940 else 840
    elseif mode == "moonlight" then
        L.ClockTime = 22.8
        L.Brightness = if blackout then 0.65 else 1.45
        L.EnvironmentDiffuseScale = 0.45
        L.EnvironmentSpecularScale = 0.78
        L.Ambient = rgb("405b70")
        L.OutdoorAmbient = rgb("5b7d94")
        L.FogColor = rgb("1e3547")
        L.FogStart = 140
        L.FogEnd = if lite then 800 else 680
    elseif mode == "sea_storm" then
        L.ClockTime = 11.2
        L.Brightness = if blackout then 0.70 else 1.35
        L.EnvironmentDiffuseScale = 0.50
        L.EnvironmentSpecularScale = 0.64
        L.Ambient = rgb("42585e")
        L.OutdoorAmbient = rgb("566e75")
        L.FogColor = rgb("3b5259")
        L.FogStart = 115
        L.FogEnd = if lite then 720 else 560
    else
        -- dawn_mist (mặc định: bình minh có sương biển tách 3 lớp đảo)
        L.ClockTime = 8.4
        L.Brightness = if blackout then 1.05 else 2.45
        L.EnvironmentDiffuseScale = 0.68
        L.EnvironmentSpecularScale = 0.60
        L.Ambient = rgb("6c8d8e")
        L.OutdoorAmbient = rgb("8eb0b0")
        L.FogColor = if lite then rgb("75a1a6") else rgb("679399")
        L.FogStart = if lite then 190 else 155
        L.FogEnd = if blackout then 460 elseif lite then 860 else 740
    end
end

function WorldHaLong.build(parent: Instance, qaMode: boolean?)
    local root = Instance.new("Folder")
    root.Name = "World_HaLong_Bay"
    root.Parent = parent

    -- C09: 3 tầng màu độ sâu biển rõ rệt (sâu thẫm ngoài vịnh -> ngọc lam trung bình luồng tàu -> ngọc sáng vùng cạn ven làng nổi)
    local deepBayWater = rgb("093f4a")
    local midChannelWater = rgb("14757c")
    local shallowLagoon = rgb("229c98")
    local limestoneNear = rgb("465154")
    local limestoneMid = rgb("5c757d")
    local limestoneFar = rgb("7fa1ab")
    local foliageNear = rgb("1f5230")
    local foliageMid = rgb("2f6647")
    local foliageFar = rgb("4e8074")
    local dockSteel = rgb("253645")
    local dockWood = rgb("7d5c3e")
    local white = rgb("eef7fa")
    local cyan = rgb("3ee8ff")
    local amber = rgb("ffb447")
    local red = rgb("ff424c")
    local green = rgb("3ff28e")

    local function box(x: number, y: number, z: number, w: number, h: number, d: number, col: Color3, lit: boolean?, mat: Enum.Material?, rot: CFrame?, collide: boolean?): Part
        return Kit.box(root, V(w, h, d), F(x, y, z) * (rot or F()), col, if lit then glow else (mat or slate), nil, nil, collide)
    end

    -- -------------------------------------------------------------------------
    -- 1. C09 MẶT NƯỚC 3 TẦNG ĐỘ SÂU & PHAO RANH GIỚI |X| = 70
    -- -------------------------------------------------------------------------
    local bayWater = Kit.box(root, V(2600, 4, 2400), F(0, -2.0, -180), deepBayWater, Enum.Material.SmoothPlastic)
    bayWater.Reflectance = 0.30
    local channelStrip = Kit.box(root, V(136, 0.32, 304), F(0, -0.06, 0), midChannelWater, Enum.Material.SmoothPlastic, nil, 0.18)
    channelStrip.Reflectance = 0.20
    -- Vùng nước cạn trong sáng quanh bến nổi & làng nổi phía Nam
    local shallowStrip = Kit.box(root, V(164, 0.24, 68), F(-12, -0.02, 128), shallowLagoon, Enum.Material.SmoothPlastic, nil, 0.26)
    shallowStrip.Reflectance = 0.16

    for _, s in ipairs({ -1, 1 }) do
        local buoyCol = if s < 0 then red else green
        for bz = -135, 115, 36 do
            box(s * 70, 1.0, bz, 3.0, 2.2, 3.0, buoyCol, false, steel)
            box(s * 70, 3.0, bz, 1.2, 1.8, 1.2, white, false, steel)
            box(s * 70, 4.4, bz, 1.4, 1.2, 1.4, buoyCol, true)
            Kit.box(root, V(0.14, 5.4, 5.4), F(s * 70, 0.16, bz) * A(0, 0, math.pi / 2), white, glow, "Tube", 0.55)
        end
    end

    -- -------------------------------------------------------------------------
    -- 2. C06–C07 BẾN NỔI, LÀNG NỔI HẠ LONG, TRẠM KỸ THUẬT, TÀU CÁ & TÀU DU LỊCH BUỒM GỖ
    -- -------------------------------------------------------------------------
    local dockModel = Instance.new("Model")
    dockModel.Name = "HaLong_FloatingDock"
    dockModel.Parent = root
    Kit.box(dockModel, V(84, 2.4, 38), F(0, 0.2, 146), dockSteel, steel, nil, nil, true)
    Kit.box(dockModel, V(72, 0.4, 30), F(0, 1.5, 146), dockWood, Enum.Material.Wood)
    for _, s in ipairs({ -1, 1 }) do
        Kit.box(dockModel, V(8, 3.2, 42), F(s * 44, 0.6, 146), rgb("c74626"), steel)
        Kit.box(dockModel, V(4, 22, 4), F(s * 38, 11, 134), dockSteel, steel)
        local beacon = Kit.box(dockModel, V(4.8, 2.8, 4.8), F(s * 38, 22.8, 134), cyan, glow)
        if s == 1 then
            Kit.tag3d(dockModel, beacon, "⚓ BẾN NỔI / FLOATING DOCK", cyan, 4.5, 320)
        end
    end

    -- C06 Làng nổi Hạ Long (cụm 5 nhà bè nối cầu gỗ & phao thùng ven bờ Tây-Nam X=-66..-102, Z=96..136)
    local village = Instance.new("Model")
    village.Name = "HaLong_FloatingVillage"
    village.Parent = root
    local destructibles: { { id: string, kind: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, parts: { Part } } } = {}
    for hi, hv in ipairs({
        { -72, 126, 10, 7, rgb("1f6f8b") },
        { -86, 120, 9, 7, rgb("b84432") },
        { -76, 108, 11, 8, rgb("277865") },
        { -92, 102, 9, 7, rgb("1f6f8b") },
        { 62, 118, 12, 9, rgb("2b5a7a") }, -- Trạm kỹ thuật nổi phía Đông
    }) do
        local hp: { Part } = {}
        local hx, hz, hw, hd, roofCol = hv[1], hv[2], hv[3], hv[4], hv[5]
        table.insert(hp, Kit.box(village, V(hw + 3.2, 0.8, hd + 3.2), F(hx, 0.45, hz), dockWood, Enum.Material.Wood))
        table.insert(hp, Kit.box(village, V(hw, 3.6, hd), F(hx, 2.6, hz), rgb("e3dfd5"), steel))
        table.insert(hp, Kit.box(village, V(hw + 1.2, 0.9, hd + 1.2), F(hx, 4.8, hz), roofCol, steel))
        table.insert(hp, Kit.box(village, V(1.6, 1.2, 0.4), F(hx, 2.6, hz - hd * 0.5 - 0.1), rgb("ffe094"), glow))
        table.insert(destructibles, { id = "HL_FloatingHouse_" .. hi, kind = "prop", x = hx, y = 2.6, z = hz, sx = hw, sy = 5, sz = hd, parts = hp })
    end
    Kit.box(village, V(26, 0.6, 3.2), F(-80, 0.35, 117), dockWood, Enum.Material.Wood)

    -- C07 Tàu cá gỗ & tàu du lịch buồm truyền thống Hạ Long tạo mốc tỷ lệ khổng lồ sát chân robot!
    for idx, boat in ipairs({ { -26, 46, 0.32, true }, { 56, 62, -0.35, true }, { -58, 92, 0.25, false }, { -64, -14, 0.15, false } }) do
        local bx, bz, rotY, hasSail = boat[1], boat[2], boat[3], boat[4]
        local bcf = F(bx, 1.1, bz) * A(0, rotY, 0)
        Kit.box(root, V(4.6, 2.0, 14.2), bcf, dockWood, Enum.Material.Wood)
        Kit.box(root, V(3.8, 2.2, 7.6), bcf * F(0, 1.8, 0.5), white, steel)
        Kit.box(root, V(2.4, 0.6, 2.2), bcf * F(0, 3.2, -1.2), amber, glow)
        if hasSail then
            -- Cánh buồm nâu cánh gián đặc trưng thuyền gỗ Hạ Long!
            Kit.box(root, V(0.35, 8.8, 0.35), bcf * F(0, 6.2, -1.0), dockWood, Enum.Material.Wood)
            Kit.box(root, V(0.25, 6.2, 5.2), bcf * F(0, 6.8, 1.4) * A(0, 0.22, 0), rgb("9e4e2a"), Enum.Material.Fabric)
        end
        if idx == 1 then
            Kit.box(root, V(0.14, 16, 6), bcf * F(0, -0.85, 8.5) * A(0, 0, math.pi / 2), white, glow, "Tube", 0.65)
        end
    end

    -- -------------------------------------------------------------------------
    -- 3. C03–C05 20 BIẾN THỂ ĐẢO ĐÁ VÔI KARST ĐA HÌNH KHỐI + CHÂN KHOÉT SÓNG + CÂY THEO ĐỘ DỐC
    -- -------------------------------------------------------------------------
    local islands = Instance.new("Model")
    islands.Name = "HaLong_Karst_Islands"
    islands.Parent = root

    local function buildKarstVariant(
        prof: KarstProfile,
        cx: number,
        cz: number,
        rockCol: Color3,
        leafCol: Color3,
        yaw: number,
        collide: boolean
    )
        local w, h, d = prof.w, prof.h, prof.d
        local cf = F(cx, 0, cz) * A(0, yaw, 0)
        local baseCol = rgb("2d373a")
        local tx, tz = prof.tiltX, prof.tiltZ

        if prof.shape == "arch" then
            -- Đảo có HANG VÒM XUYÊN THỦY: hai chân đá khoét sóng ở hai bên, vòm đá nối trên cao Y=20..h!
            Kit.box(islands, V(w * 0.34, 22, d * 0.72), cf * F(-w * 0.26, 10, 0), baseCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.34, 22, d * 0.72), cf * F(w * 0.26, 10, 0), baseCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 1.02, h * 0.44, d * 0.88), cf * F(0, 20 + h * 0.22, 0) * A(tx, 0.16, tz), rockCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.68, h * 0.28, d * 0.66), cf * F(-w * 0.08, 20 + h * 0.56, 0) * A(-tx, -0.24, -tz), rockCol, slate)
            Kit.box(islands, V(w * 0.74, 5.8, d * 0.70), cf * F(-w * 0.08, 20 + h * 0.71, 0) * A(tx * 0.5, 0.12, tz * 0.5), leafCol, grass)
        elseif prof.shape == "cleft" then
            -- Đảo RÃNH ĐÁ XẺ SÂU (2 khối vách đứng tách rãnh ở giữa)
            Kit.box(islands, V(w * 0.66, 9, d * 0.68), cf * F(0, 4.0, 0), baseCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.46, h * 0.76, d * 0.86), cf * F(-w * 0.24, 8 + h * 0.36, 0) * A(tx, 0.14, -0.11), rockCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.44, h * 0.64, d * 0.80), cf * F(w * 0.25, 8 + h * 0.30, d * 0.05) * A(-tx, -0.22, 0.12), rockCol, slate)
            Kit.box(islands, V(w * 0.50, 5.5, d * 0.82), cf * F(-w * 0.24, 8 + h * 0.75, 0), leafCol, grass)
            Kit.box(islands, V(w * 0.48, 5.0, d * 0.76), cf * F(w * 0.25, 8 + h * 0.63, d * 0.05), leafCol, grass)
        elseif prof.shape == "overhang" then
            -- Vách đá phình loe mạnh phía trên (wave-cut notch sâu!)
            Kit.box(islands, V(w * 0.60, 11, d * 0.60), cf * F(0, 4.8, 0), baseCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 1.06, h * 0.52, d * 0.94), cf * F(w * 0.06, 10 + h * 0.26, 0) * A(tx, 0.24, tz), rockCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.72, h * 0.34, d * 0.70), cf * F(-w * 0.06, 10 + h * 0.64, 0) * A(-tx, -0.32, -tz), rockCol, slate)
            Kit.box(islands, V(w * 0.76, 6.2, d * 0.72), cf * F(-w * 0.06, 10 + h * 0.82, 0), leafCol, grass)
        elseif prof.shape == "spire" or prof.shape == "pillar" then
            -- Tháp/trụ đá nhọn vươn thẳng (độ dốc lớn -> cây chỉ bám đỉnh & gờ ngang hẹp!)
            Kit.box(islands, V(w * 0.68, 9, d * 0.68), cf * F(0, 4.0, 0), baseCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.90, h * 0.46, d * 0.86), cf * F(0, 8 + h * 0.23, 0) * A(tx, 0.35, tz), rockCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.58, h * 0.36, d * 0.56), cf * F(0, 8 + h * 0.58, 0) * A(-tx, 0.65, -tz), rockCol, slate)
            Kit.box(islands, V(w * 0.32, h * 0.24, d * 0.32), cf * F(w * 0.04, 8 + h * 0.82, 0) * A(tx, 0.95, tz), rockCol, slate)
            Kit.box(islands, V(w * 0.42, 4.8, d * 0.40), cf * F(w * 0.04, 8 + h * 0.93, 0), leafCol, grass)
        elseif prof.shape == "twin" then
            -- Cụm song sinh 2 chóp lệch độ cao
            Kit.box(islands, V(w * 0.74, 9, d * 0.70), cf * F(0, 4.0, 0), baseCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.56, h * 0.72, d * 0.76), cf * F(-w * 0.18, 8 + h * 0.35, 0) * A(tx, 0.28, -0.10), rockCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.48, h * 0.52, d * 0.68), cf * F(w * 0.24, 8 + h * 0.25, -d * 0.06) * A(-tx, -0.34, 0.12), rockCol, slate)
            Kit.box(islands, V(w * 0.58, 5.4, d * 0.76), cf * F(-w * 0.18, 8 + h * 0.72, 0), leafCol, grass)
            Kit.box(islands, V(w * 0.50, 4.6, d * 0.68), cf * F(w * 0.24, 8 + h * 0.52, -d * 0.06), leafCol, grass)
        elseif prof.shape == "stepped" then
            -- Đảo bậc thang nhiều tầng phẳng -> nhiều mảng cây xanh theo bậc cao độ
            Kit.box(islands, V(w * 0.72, 9, d * 0.72), cf * F(0, 4.0, 0), baseCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.96, h * 0.38, d * 0.90), cf * F(0, 8 + h * 0.19, 0) * A(0, 0.18, 0), rockCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.72, h * 0.34, d * 0.72), cf * F(-w * 0.10, 8 + h * 0.50, 0) * A(tx, -0.22, tz), rockCol, slate)
            Kit.box(islands, V(w * 0.44, h * 0.28, d * 0.46), cf * F(-w * 0.16, 8 + h * 0.74, 0) * A(-tx, 0.30, -tz), rockCol, slate)
            Kit.box(islands, V(w * 0.46, 4.5, d * 0.62), cf * F(w * 0.24, 8 + h * 0.39, 0), leafCol, grass)
            Kit.box(islands, V(w * 0.50, 5.2, d * 0.52), cf * F(-w * 0.16, 8 + h * 0.89, 0), leafCol, grass)
        else
            -- ridge: vách dài đỉnh răng cưa 3 chóp
            Kit.box(islands, V(w * 0.74, 9.5, d * 0.70), cf * F(0, 4.2, 0), baseCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.98, h * 0.46, d * 0.88), cf * F(0, 8 + h * 0.23, 0) * A(tx, 0.14, tz), rockCol, slate, nil, nil, collide)
            Kit.box(islands, V(w * 0.44, h * 0.44, d * 0.64), cf * F(-w * 0.24, 8 + h * 0.62, 0) * A(tx, 0.22, -0.14), rockCol, slate)
            Kit.box(islands, V(w * 0.40, h * 0.50, d * 0.58), cf * F(w * 0.04, 8 + h * 0.66, 0) * A(-tx, -0.26, 0.12), rockCol, slate)
            Kit.box(islands, V(w * 0.34, h * 0.34, d * 0.52), cf * F(w * 0.28, 8 + h * 0.56, 0) * A(tx, 0.30, 0.16), rockCol, slate)
            Kit.box(islands, V(w * 0.48, 5.8, d * 0.66), cf * F(-w * 0.24, 8 + h * 0.84, 0), leafCol, grass)
            Kit.box(islands, V(w * 0.44, 6.2, d * 0.60), cf * F(w * 0.04, 8 + h * 0.91, 0), leafCol, grass)
        end
        if prof.foliageDensity >= 0.75 then
            Kit.box(islands, V(w * 0.38, 4.6, d * 0.30), cf * F(-w * 0.12, 10 + h * 0.36, d * 0.38) * A(0.16, 0.25, -0.18), leafCol, grass)
        end
        Kit.box(islands, V(w * 0.78, 0.22, d * 0.78), cf * F(0, 0.12, 0), white, glow, nil, 0.74)
    end

    -- Bố trí đủ 20 biến thể đảo karst khác nhau theo 3 lớp chiều sâu sương biển (Near / Mid / Far)
    local placements = {
        { 1, -108, -44, limestoneNear, foliageNear, 0.22, true },
        { 2, 108, -44, limestoneNear, foliageNear, -0.18, true },
        { 3, -118, 64, limestoneNear, foliageNear, 0.30, true },
        { 4, 118, 64, limestoneNear, foliageNear, -0.28, true },
        { 5, -152, -58, limestoneNear, foliageNear, -0.35, false },
        { 6, 154, -52, limestoneNear, foliageNear, 0.40, false },
        { 7, -225, -150, limestoneMid, foliageMid, 0.42, false },
        { 8, -155, -255, limestoneMid, foliageMid, 0.14, false },
        { 9, 228, -182, limestoneMid, foliageMid, -0.36, false },
        { 10, 168, -278, limestoneMid, foliageMid, -0.16, false },
        { 11, -62, -268, limestoneMid, foliageMid, 0.25, false },
        { 12, 14, -325, limestoneFar, foliageFar, -0.20, false },
        { 13, -138, -370, limestoneFar, foliageFar, 0.18, false },
        { 14, 108, -380, limestoneFar, foliageFar, -0.26, false },
        { 15, 268, -320, limestoneFar, foliageFar, 0.32, false },
        { 16, -275, -305, limestoneFar, foliageFar, -0.18, false },
        { 17, -186, 18, limestoneMid, foliageMid, 0.28, false },
        { 18, 186, 12, limestoneMid, foliageMid, -0.32, false },
        { 19, -76, -390, limestoneFar, foliageFar, 0.15, false },
        { 20, 198, -365, limestoneFar, foliageFar, -0.22, false },
    }
    for _, pl in ipairs(placements) do
        buildKarstVariant(WorldHaLong.KARST_VARIANTS[pl[1]], pl[2], pl[3], pl[4], pl[5], pl[6], pl[7])
    end

    -- C02 MỐC ĐỊA DANH HÒN TRỐNG MÁI (X=+50, Z=-142) — Nâng cấp chi tiết 2 mỏ đá chọi nhau & rãnh sóng chân đá!
    local htm = Instance.new("Model")
    htm.Name = "Landmark_HonTrongMai"
    htm.Parent = islands
    local hcf = F(50, 0, -142) * A(0, -0.32, 0)
    Kit.box(htm, V(5.0, 8.6, 5.0), hcf * F(-10.5, 3.8, 0), rgb("2d373a"), slate)
    Kit.box(htm, V(15.5, 18.0, 10.5), hcf * F(-11.0, 16.5, 0) * A(0, 0, -0.26), limestoneNear, slate)
    Kit.box(htm, V(9.2, 8.0, 8.2), hcf * F(-5.2, 26.8, 0) * A(0, 0, -0.44), limestoneNear, slate)
    Kit.box(htm, V(4.2, 3.2, 3.6), hcf * F(-1.4, 27.6, 0) * A(0, 0, -0.58), limestoneNear, slate) -- Mỏ Hòn Trống
    Kit.box(htm, V(8.5, 3.2, 7.2), hcf * F(-9.2, 29.8, 0) * A(0, 0, -0.18), foliageNear, grass)
    Kit.box(htm, V(4.6, 8.6, 4.6), hcf * F(10.5, 3.8, 0), rgb("2d373a"), slate)
    Kit.box(htm, V(14.0, 16.5, 9.6), hcf * F(11.0, 15.8, 0) * A(0, 0, 0.28), limestoneNear, slate)
    Kit.box(htm, V(8.2, 7.2, 7.6), hcf * F(5.4, 25.0, 0) * A(0, 0, 0.45), limestoneNear, slate)
    Kit.box(htm, V(3.8, 2.8, 3.4), hcf * F(1.8, 25.8, 0) * A(0, 0, 0.56), limestoneNear, slate) -- Mỏ Hòn Mái
    Kit.box(htm, V(7.6, 3.0, 6.6), hcf * F(9.0, 28.0, 0) * A(0, 0, 0.20), foliageNear, grass)
    local htmTagPart = Kit.box(htm, V(30, 0.22, 16), hcf * F(0, 0.14, 0), white, glow, nil, 0.68)
    Kit.tag3d(htm, htmTagPart, "◈ HÒN TRỐNG MÁI", amber, 32, 300)

    -- -------------------------------------------------------------------------
    -- 4. VỆT SÓNG LỘ HƯỚNG LEVIATHAN QUA KHE ĐẢO (Z = -88) + THÀNH PHẦN GAMEPLAY
    -- -------------------------------------------------------------------------
    local wakeGroup = Instance.new("Model")
    wakeGroup.Name = "Leviathan_WaveReveal"
    wakeGroup.Parent = root
    local wakePieces: { { part: Part, off: CFrame } } = {}
    local function addWake(size: Vector3, off: CFrame, col: Color3, alpha: number): Part
        local p = Kit.box(wakeGroup, size, F(0, 0, -88) * off, col, glow, nil, alpha)
        table.insert(wakePieces, { part = p, off = off })
        return p
    end
    addWake(V(4.2, 0.45, 34), F(-10, 0.35, 0) * A(0, -0.46, 0), white, 0.15)
    addWake(V(4.2, 0.45, 34), F(10, 0.35, 0) * A(0, 0.46, 0), white, 0.15)
    addWake(V(2.4, 0.38, 26), F(-17, 0.30, -8) * A(0, -0.52, 0), cyan, 0.28)
    addWake(V(2.4, 0.38, 26), F(17, 0.30, -8) * A(0, 0.52, 0), cyan, 0.28)
    local wakeCrest = addWake(V(14, 2.2, 6), F(0, 1.0, 10), white, 0.20)
    Kit.tag3d(wakeGroup, wakeCrest, "⚠ DẤU SÓNG LEVIATHAN", amber, 5.5, 280)
    local function setWakeCenter(x: number, z: number)
        local base = F(x, 0, z)
        for _, item in ipairs(wakePieces) do
            item.part.CFrame = base * item.off
        end
    end

    local rainLayers = Kit.buildRain3Layers(root)
    for _, pe in ipairs(rainLayers) do pe.Enabled = false end

    local pins = Kit.buildPylons(root, amber, "■ CỌC NEO ĐÁ / PYLON +75")
    local cart = Kit.buildConvoy(root, "▰ TÀU SƠ TÁN / CONVOY →")
    local evac = Kit.ring(root, cyan, 18)
    local pump = Kit.ring(root, cyan, 17)
    local alert = Kit.ring(root, amber, 23)
    local acid = Kit.ring(root, rgb("c1ff37"), 23)
    local tele = Kit.ring(root, rgb("ff334f"), 1)
    local inner = Kit.ring(root, amber, 1)

    local markerFolder = Instance.new("Folder")
    markerFolder.Name = "WorldMarkers"
    markerFolder.Parent = root
    for _, mk in ipairs(Meta.get("HaLong").markers) do
        Kit.addMarker(markerFolder, mk.name, mk.x, mk.y, mk.z, mk.dirX, mk.dirY, mk.dirZ)
    end

    if qaMode then
        Kit.buildDarkRobotProxy(root, -11, 0, 70, 0.10)
        Kit.box(root, V(14, 9, 24), F(0, 4.2, -122), rgb("1c2938"), slate)
        Kit.box(root, V(2.4, 4.8, 16), F(0, 10.2, -122), rgb("ff5296"), glow)
        cart.setPos(-36, 1.6, 90)
    end

    local weatherMode: WeatherMode = "dawn_mist"
    local last = -1
    local function resetForRematch()
        last = -1
        for _, p in ipairs(pins) do p.Parent = root end
        cart.setPos(-40, 1.6, 90)
        setWakeCenter(0, -88)
        for _, pe in ipairs(rainLayers) do pe.Enabled = (weatherMode == "sea_storm") end
        WorldHaLong.applyLighting(weatherMode, false, false)
    end

    local function setWeather(mode: WeatherMode, lite: boolean)
        weatherMode = mode
        for _, pe in ipairs(rainLayers) do pe.Enabled = (not lite and mode == "sea_storm") end
        WorldHaLong.applyLighting(mode, false, lite)
    end

    local function update(s: any?, lite: boolean)
        for _, pe in ipairs(rainLayers) do pe.Enabled = (not lite and weatherMode == "sea_storm") end
        if not s then
            if last ~= -1 then resetForRematch() end
            return
        end
        local t = s.t or 0
        if s.enemy and s.enemy.state == "Dive" then
            setWakeCenter(s.enemy.tx or s.enemy.x, s.enemy.tz or s.enemy.z)
        else
            setWakeCenter(0, -88)
        end
        if s.enemy and (s.enemy.state == "Wind" or s.enemy.state == "Dive") then
            local e = s.enemy
            local r = (e.radius or 18) * 2
            tele.Size = V(0.15, r, r)
            Kit.placeRing(tele, e.tx or e.x, e.tz or e.z, 2.35)
            local v = math.clamp(((e.untilAt or t) - t) / math.max(0.1, e.duration or 1.5), 0.02, 1) * r
            inner.Size = V(0.2, v, v)
            Kit.placeRing(inner, e.tx or e.x, e.tz or e.z, 2.52)
        else
            Kit.placeRing(tele, 0, 0, -30)
            Kit.placeRing(inner, 0, 0, -30)
        end
        if t > last and t - last < 0.16 then return end
        last = t
        local darkNow = (s.blackout or 0) > t
        for i, p in ipairs(pins) do p.Parent = if not s.pins or s.pins[i] then root else nil end
        WorldHaLong.applyLighting(weatherMode, darkNow, lite)
        cart.setPos(s.cart or -40, 1.6, 90)
        Kit.placeRing(evac, s.rescue and s.rescue.x or 0, s.rescue and s.rescue.z or 0, if (s.saved or 0) < 3 then 2.1 else -40)
        Kit.placeRing(pump, -87, 95, if s.branch == "Pump" then 0.22 else -30)
        Kit.placeRing(alert, 80, -85, if (s.crisis or 0) > t then 2.1 else -30)
        local h = s.hazard
        Kit.placeRing(acid, if h then h.x else 0, if h then h.z else 0, if h and (h.expire or 0) > t then 2.13 else -30)
    end

    WorldHaLong.applyLighting(weatherMode, false, false)
    return {
        root = root,
        update = update,
        reset = resetForRematch,
        setWeather = setWeather,
        destructibles = destructibles,
    }
end

return WorldHaLong
