--!strict
-- MAP 3: HẠ LONG — ABYSSAL AWAKENING (C01–C10, BẢN SẮC VIỆT NAM)
-- 20 biến thể đảo đá vôi karst khác hình khối (hang vòm xuyên thủy, rãnh đá, vách dựng, đỉnh răng cưa, chân khoét sóng),
-- lớp cây xanh phân bố theo độ dốc & độ cao, mốc Hòn Trống Mái, làng nổi + trạm kỹ thuật + tàu cá/tàu du lịch,
-- 3 tầng màu độ sâu biển và 4 điều kiện khí quyển (dawn_mist, afternoon_sun, moonlight, sea_storm).
local Kit = require(script.Parent.WorldKit)
local Meta = require(script.Parent.WorldMeta)
local WaterCal080 = require(script.Parent.HaLongWaterCalibration080)
local LivingBay080 = require(script.Parent.HaLongLivingBay080)
local Ocean080 = require(script.Parent.HaLongOcean080)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local slate = Kit.mat.slate
local grass = Kit.mat.grass

local Land = require(script.Parent.WorldTerrain) :: any
local SEA = 13 -- in the game; with no engine the water stays at 0, as Gemini laid the bay out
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
        L.ClockTime = 7.3
        L.Brightness = if blackout then 1.3 else 2.6
        L.EnvironmentDiffuseScale = 0.5
        L.EnvironmentSpecularScale = 0.8
        L.Ambient = rgb("8a9392")
        L.OutdoorAmbient = rgb("aab4b2") -- the back of a machine against the bright sea was black in Studio
        L.FogColor = rgb("a9b6b5")
        L.FogStart = if lite then 190 else 155
        L.FogEnd = if blackout then 460 elseif lite then 860 else 740
    end
    Kit.applyAtmosphereFX({
        density = if mode == "sea_storm" then 0.48 elseif mode == "moonlight" then 0.34 elseif mode == "afternoon_sun" then 0.28 else 0.42,
        offset = 0.1,
        color = if mode == "afternoon_sun" then rgb("c4b49a") elseif mode == "moonlight" then rgb("254259") elseif mode == "sea_storm" then rgb("455e66") else rgb("b9c4c2"),
        decay = if mode == "afternoon_sun" then rgb("8c7056") elseif mode == "moonlight" then rgb("122230") else rgb("7f8f8f"),
        glare = if mode == "dawn_mist" or mode == "afternoon_sun" then 0.32 else 0.08,
        haze = if mode == "dawn_mist" then 2.6 elseif mode == "sea_storm" then 2.8 else 1.4,
        bloomIntensity = 0.18,
        contrast = 0.08,
        saturation = 0.10,
        sunRays = if mode == "dawn_mist" or mode == "afternoon_sun" then 0.16 else 0,
        cloudCover = if mode == "sea_storm" then 0.88 elseif mode == "dawn_mist" then 0.74 else 0.38,
        cloudColor = if mode == "sea_storm" then rgb("55666e") elseif mode == "dawn_mist" then rgb("f0e2ce") else rgb("dce6ed"),
        lite = lite,
    })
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
    local up = if Land.ready() then SEA else 0 -- everything that floats or stands above the water was laid out for a sea at 0
    local real = Land.ready() -- the engine's own water and rock; the solid shapes below are for tests without an engine
    if real then
        Land.tint({ [Enum.Material.Limestone] = rgb("a7a392"), [Enum.Material.Slate] = rgb("6a6d66"), [Enum.Material.Basalt] = rgb("3b3d38"), [Enum.Material.LeafyGrass] = rgb("48663a"), [Enum.Material.Grass] = rgb("5d7446"), [Enum.Material.Sand] = rgb("8c8a6c"), [Enum.Material.Mud] = rgb("4a5648") })
        Land.water({ color = rgb("24524c"), clear = 0.22, mirror = 0.34, wave = 0.22, speed = 9 })
        Land.fill(V(0, -5, -20), V(2040, 10, 1400), Enum.Material.Water)
        Land.fill(V(0, -5.2, 0), V(300, 8, 320), Enum.Material.Sand) -- the bank the machines stand on
        Land.fill(V(0, (SEA - 2) / 2, -20), V(2040, SEA + 2, 1400), Enum.Material.Water)
        Land.sea = SEA -- to the hips of a machine of 27: measured in Studio 13.02
    end
    local bayWater = Kit.box(root, V(2600, 4, 2400), F(0, if real then -40 else -2.0, -180), deepBayWater, Enum.Material.SmoothPlastic)
    bayWater.Reflectance = 0.30
    local channelStrip = Kit.box(root, V(136, 0.32, 304), F(0, if real then -40 else -0.06, 0), midChannelWater, Enum.Material.SmoothPlastic, nil, 0.18)
    channelStrip.Reflectance = 0.20
    -- Vùng nước cạn trong sáng quanh bến nổi & làng nổi phía Nam
    local shallowStrip = Kit.box(root, V(164, 0.24, 68), F(-12, if real then -40 else -0.02, 128), shallowLagoon, Enum.Material.SmoothPlastic, nil, 0.26)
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
    local floats: { any } = {} -- what rides the swell: { x, z, parts, off }
    local function afloat(x: number, z: number, parts: { any })
        table.insert(floats, { x = x, z = z, parts = parts, off = {}, dx = 0, dz = 0, y = 0, v = 0, a = 0, b = 0 })
    end
    for i, d in destructibles do afloat(d.x, d.z, d.parts) end
    for idx, boat in ipairs({ { -26, 46, 0.32, true }, { 56, 62, -0.35, true }, { -58, 92, 0.25, false }, { -64, -14, 0.15, false } }) do
        local bx, bz, rotY, hasSail = boat[1], boat[2], boat[3], boat[4]
        local hull: { Part } = {}
        local function add(...) table.insert(hull, (Kit.box(root, ...))) end
        local bcf = F(bx, 1.1, bz) * A(0, rotY, 0)
        add( V(4.6, 2.0, 14.2), bcf, dockWood, Enum.Material.Wood)
        add( V(3.8, 2.2, 7.6), bcf * F(0, 1.8, 0.5), white, steel)
        add( V(2.4, 0.6, 2.2), bcf * F(0, 3.2, -1.2), amber, glow)
        if hasSail then
            -- Cánh buồm nâu cánh gián đặc trưng thuyền gỗ Hạ Long!
            add( V(0.35, 8.8, 0.35), bcf * F(0, 6.2, -1.0), dockWood, Enum.Material.Wood)
            add( V(0.25, 6.2, 5.2), bcf * F(0, 6.8, 1.4) * A(0, 0.22, 0), rgb("9e4e2a"), Enum.Material.Fabric)
        end
        if idx == 1 then
            add( V(0.14, 16, 6), bcf * F(0, -0.85, 8.5) * A(0, 0, math.pi / 2), white, glow, "Tube", 0.65)
        end
        afloat(bx, bz, hull)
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
        -- V2 NATIVE ORGANIC KARST: KHÔNG DÙNG HỘP CHỮ NHẬT HAY TẤM CÂY PHẲNG!
        -- Dùng cụm khối cầu/trụ đá vôi chồng lệch bất đối xứng, chân đá khoét sóng tối màu & tán cây cầu đa tầng bám đỉnh/hốc đá!
        local w, h, d = prof.w, prof.h, prof.d
        local cf = F(cx, 0, cz) * A(0, yaw, 0)
        local baseCol = rgb("253236")
        local leafAlt = rgb("2d663c")
        local tx, tz = prof.tiltX, prof.tiltZ

        local function organicRock(ox: number, oy: number, oz: number, rw: number, rh: number, rd: number, rot: CFrame, col: Color3, colFlag: boolean?)
            Kit.box(islands, V(rw, rh, rd), cf * F(ox, oy, oz) * rot, col, slate, "Ball", nil, colFlag)
        end
        local function foliageCluster(ox: number, oy: number, oz: number, rad: number)
            Kit.box(islands, V(rad * 1.25, rad * 0.82, rad * 1.15), cf * F(ox, oy, oz), leafCol, grass, "Ball")
            Kit.box(islands, V(rad * 0.90, rad * 0.72, rad * 0.95), cf * F(ox - rad * 0.36, oy - rad * 0.14, oz + rad * 0.24), leafAlt, grass, "Ball")
            Kit.box(islands, V(rad * 0.86, rad * 0.70, rad * 0.92), cf * F(ox + rad * 0.34, oy - rad * 0.16, oz - rad * 0.22), leafCol, grass, "Ball")
        end

        if prof.shape == "arch" then
            -- Hang vòm xuyên thủy tự nhiên: 2 trụ đá khoét chân sóng + vòm đá nối hữu cơ trên cao + bụi cây bám vòm!
            Kit.box(islands, V(22, w * 0.30, d * 0.56), cf * F(-w * 0.28, 9, 0) * A(0, 0, math.pi / 2), baseCol, slate, "Tube", nil, collide)
            Kit.box(islands, V(22, w * 0.30, d * 0.56), cf * F(w * 0.28, 9, 0) * A(0, 0, math.pi / 2), baseCol, slate, "Tube", nil, collide)
            organicRock(-w * 0.26, 22 + h * 0.22, 0, w * 0.46, h * 0.52, d * 0.78, A(tx, 0.2, -0.15), rockCol, collide)
            organicRock(w * 0.26, 22 + h * 0.18, 0, w * 0.44, h * 0.48, d * 0.74, A(-tx, -0.2, 0.16), rockCol, collide)
            organicRock(0, 22 + h * 0.38, 0, w * 0.96, h * 0.38, d * 0.78, A(tx, 0.12, tz), rockCol)
            organicRock(-w * 0.10, 22 + h * 0.58, 0, w * 0.58, h * 0.36, d * 0.62, A(-tx, -0.24, -tz), rockCol)
            foliageCluster(-w * 0.10, 22 + h * 0.74, 0, w * 0.28)
            foliageCluster(w * 0.22, 22 + h * 0.50, d * 0.12, w * 0.22)
        elseif prof.shape == "cleft" or prof.shape == "twin" then
            -- Cụm song sinh / rãnh đá xẻ sâu 2 đỉnh nhọn hữu cơ trên chân khoét sóng thu hẹp!
            Kit.box(islands, V(10, w * 0.58, d * 0.58), cf * F(0, 3.8, 0) * A(0, 0, math.pi / 2), baseCol, slate, "Tube", nil, collide)
            organicRock(-w * 0.22, h * 0.38, 0, w * 0.56, h * 0.76, d * 0.80, A(tx, 0.24, -0.14), rockCol, collide)
            organicRock(-w * 0.26, h * 0.72, -d * 0.05, w * 0.34, h * 0.46, d * 0.52, A(-tx, 0.4, -0.18), rockCol)
            organicRock(w * 0.24, h * 0.32, d * 0.06, w * 0.50, h * 0.64, d * 0.74, A(-tx, -0.28, 0.14), rockCol)
            organicRock(w * 0.28, h * 0.60, d * 0.04, w * 0.30, h * 0.38, d * 0.46, A(tx, -0.35, 0.16), rockCol)
            foliageCluster(-w * 0.25, h * 0.90, -d * 0.04, w * 0.24)
            foliageCluster(w * 0.26, h * 0.76, d * 0.05, w * 0.22)
        elseif prof.shape == "spire" or prof.shape == "pillar" then
            -- Tháp đá vôi mảnh cao vút (Fenglin) có chân khoét lõm + đỉnh đá sắc nhọn
            Kit.box(islands, V(10, w * 0.52, d * 0.52), cf * F(0, 3.8, 0) * A(0, 0, math.pi / 2), baseCol, slate, "Tube", nil, collide)
            organicRock(0, h * 0.34, 0, w * 0.88, h * 0.62, d * 0.82, A(tx, 0.35, tz), rockCol, collide)
            organicRock(w * 0.06, h * 0.66, 0, w * 0.58, h * 0.54, d * 0.56, A(-tx, 0.70, -tz), rockCol)
            organicRock(w * 0.08, h * 0.88, 0, w * 0.30, h * 0.36, d * 0.30, A(tx, 1.05, tz), rockCol)
            foliageCluster(w * 0.06, h * 0.96, 0, w * 0.24)
        else
            -- Ridge / Overhang / Stepped: Dãy vách đá dài 3 chóp răng cưa bất đối xứng (Fengcong) + chân khoét sóng rõ rệt!
            Kit.box(islands, V(10, w * 0.62, d * 0.56), cf * F(0, 3.8, 0) * A(0, 0, math.pi / 2), baseCol, slate, "Tube", nil, collide)
            organicRock(-w * 0.26, h * 0.38, -d * 0.06, w * 0.54, h * 0.74, d * 0.78, A(tx, 0.18, -0.14), rockCol, collide)
            organicRock(0.0, h * 0.48, d * 0.04, w * 0.56, h * 0.90, d * 0.82, A(-tx, -0.22, tz), rockCol, collide)
            organicRock(w * 0.28, h * 0.34, -d * 0.04, w * 0.46, h * 0.64, d * 0.72, A(tx, 0.30, 0.16), rockCol)
            organicRock(0.02, h * 0.78, 0, w * 0.34, h * 0.44, d * 0.48, A(-tx, 0.45, -tz), rockCol)
            foliageCluster(-w * 0.25, h * 0.72, -d * 0.05, w * 0.22)
            foliageCluster(0.0, h * 0.94, d * 0.02, w * 0.25)
            foliageCluster(w * 0.28, h * 0.63, -d * 0.04, w * 0.20)
        end
        if prof.foliageDensity >= 0.75 then
            foliageCluster(-w * 0.12, h * 0.42, d * 0.34, w * 0.18)
        end
        -- Vòng bọt sóng mảnh ôm sát chân đảo (tròn hữu cơ thay vì hình vuông!)
        Kit.box(islands, V(0.20, w * 0.74, d * 0.74), cf * F(0, 0.12, 0) * A(0, 0, math.pi / 2), white, glow, "Tube", 0.70)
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
    if real then
        local groups: { any } = {}
        for i, pl in ipairs(placements) do
            if i <= 6 then pl[2] += math.sign(pl[2]) * 66 end -- the machines walk as far as 138: no rock may stand in their way
            local prof = WorldHaLong.KARST_VARIANTS[pl[1]]
            local far = math.sqrt(pl[2] ^ 2 + pl[3] ^ 2)
            local r, h = math.max(prof.w, prof.d) * 0.4, prof.h * (if far > 240 then 1.25 else 1.05)
            local g = { { x = pl[2], z = pl[3], r = r * 0.8, h = h, seed = i * 3.7, wide = 1.15 } }
            for k = 1, if i % 3 == 0 then 3 elseif i % 3 == 1 then 2 else 1 do -- lower towers lean against the great one, away from the arena
                local a = i * 1.9 + k * 2.2
                local out = V(pl[2], 0, pl[3]).Unit * r * 0.7 + V(math.cos(a), 0, math.sin(a)) * r * 0.75
                table.insert(g, { x = pl[2] + out.X, z = pl[3] + out.Z, r = r * (0.62 - k * 0.09), h = h * (0.78 - k * 0.14), seed = i * 3.7 + k })
            end
            table.insert(groups, g)
        end
        table.insert(groups, { { x = 44, z = -205, r = 9, h = 34, seed = 91 }, { x = 62, z = -207, r = 8, h = 29, seed = 92 } })
        for i = 1, 16 do -- the horizon: row behind row, as the bay is
            local a = -math.pi / 2 + (i - 8.5) * 0.33
            local d = 440 + (i * 37 % 5) * 38
            local x, z = math.cos(a) * d, math.sin(a) * d
            table.insert(groups, { { x = x, z = z, r = 30 + i * 7 % 16, h = 70 + i * 31 % 58, seed = i * 5.3 }, { x = x + 34, z = z - 12, r = 22, h = 48 + i * 17 % 30, seed = i * 5.3 + 2 } })
        end
        table.sort(groups, function(a: any, b: any) return a[1].x ^ 2 + a[1].z ^ 2 < b[1].x ^ 2 + b[1].z ^ 2 end)
        Land.islands(groups, SEA) -- Gemini's twelve modelled islands wait for uploaded meshes: made on the client they take the room of the Kaiju (seen in Studio)
    end
    for _, pl in ipairs(if real then {} else placements) do
        buildKarstVariant(WorldHaLong.KARST_VARIANTS[pl[1]], pl[2], pl[3], pl[4], pl[5], pl[6], pl[7])
    end

    -- C02 MỐC ĐỊA DANH HÒN TRỐNG MÁI (X=+50, Z=-142) — Hình khối đá hữu cơ uốn cong, cổ thắt & tán bụi bonsai tròn!
    local htm = Instance.new("Model")
    htm.Name = "Landmark_HonTrongMai"
    htm.Parent = islands
    local hcf = F(50, 0, -142) * A(0, -0.32, 0)
    Kit.box(htm, V(9.0, 5.2, 5.2), hcf * F(-11.2, 3.8, 0) * A(0, 0, math.pi / 2), rgb("253236"), slate, "Tube")
    Kit.box(htm, V(17.5, 20.5, 13.0), hcf * F(-11.5, 16.5, 0) * A(0, 0, -0.26), limestoneNear, slate, "Ball")
    Kit.box(htm, V(11.0, 10.5, 9.5), hcf * F(-5.6, 26.8, 0) * A(0, 0, -0.44), limestoneNear, slate, "Ball")
    Kit.box(htm, V(6.2, 4.6, 4.8), hcf * F(-1.4, 27.6, 0) * A(0, 0, -0.58), limestoneNear, slate, "Ball")
    Kit.box(htm, V(7.5, 5.2, 6.8), hcf * F(-9.2, 30.8, 0), foliageNear, grass, "Ball")
    Kit.box(htm, V(8.6, 4.8, 4.8), hcf * F(11.2, 3.8, 0) * A(0, 0, math.pi / 2), rgb("253236"), slate, "Tube")
    Kit.box(htm, V(16.0, 18.8, 12.0), hcf * F(11.4, 15.8, 0) * A(0, 0, 0.28), limestoneNear, slate, "Ball")
    Kit.box(htm, V(9.8, 9.2, 8.6), hcf * F(5.6, 25.0, 0) * A(0, 0, 0.45), limestoneNear, slate, "Ball")
    Kit.box(htm, V(5.4, 4.2, 4.4), hcf * F(1.8, 25.8, 0) * A(0, 0, 0.56), limestoneNear, slate, "Ball")
    Kit.box(htm, V(6.8, 4.8, 6.2), hcf * F(9.0, 29.0, 0), foliageNear, grass, "Ball")
    if real then -- the two rocks are part of the voxels now
        for _, p in htm:GetChildren() do p:Destroy() end
        hcf = F(53, 0, -205)
    end
    local htmTagPart = Kit.box(htm, V(0.22, 32, 18), hcf * F(0, 0.14, 0) * A(0, 0, math.pi / 2), white, glow, "Tube", 0.68)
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
        local base = F(x, up, z)
        for _, item in ipairs(wakePieces) do
            item.part.CFrame = base * item.off
        end
    end

    local rainLayers = Kit.buildRain3Layers(root)
    for _, pe in ipairs(rainLayers) do pe.Enabled = false end

    local pins = Kit.buildPylons(root, amber, "■ CỌC NEO ĐÁ / PYLON +75")
    local cart = Kit.buildConvoy(root, "■ TÀU SƠ TÁN / CONVOY →")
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
        cart.setPos(-36, up + 1.6 + (if Land.swell then Land.swell(-36, 90) else 0), 90)
    end

    local weatherMode: WeatherMode = "dawn_mist"
    local livingBay080 = LivingBay080.new()
    local ocean080 = Ocean080.new(64)
    if root.SetAttribute then
        root:SetAttribute("SeaLevel080", WaterCal080.SEA_LEVEL)
        root:SetAttribute("KarstAssetCount080", 24)
        root:SetAttribute("SubmersionTarget", "45-55pct_WaistDeep")
    end

    if real then -- up to the sea of the match, once, when everything is built
        for _, p in root:GetDescendants() do
            if p:IsA("BasePart") and p.Position.Y > -10 then p.CFrame += V(0, SEA, 0) end
        end
        root:SetAttribute("SeaLevel", SEA)
        for _, f in floats do
            for i, p in f.parts do f.off[i] = F(f.x, SEA, f.z):Inverse() * p.CFrame end
        end
    end
    -- Houses and boats ride the waves of the fight: a heavy thing on a spring, so it comes late and goes on after the wave.
    local rode = nil :: number?
    local function ride(now: number, s: any?)
        local dt = math.clamp(now - (rode or now), 0, 0.05)
        rode = now
        local swell = Land.swell
        local bodies = {}
        if s then
            for _, m in s.mechs or {} do table.insert(bodies, m) end
            if s.enemy and s.enemy.hp > 0 then table.insert(bodies, s.enemy) end
        end
        for n, f in floats do
            local touched = false
            for _, b in bodies do -- a hull gives way to a machine that wades into it, and drifts home after
                local x, z = f.x + f.dx - b.x, f.z + f.dz - b.z
                local far = math.sqrt(x * x + z * z)
                if far < 13 then
                    touched = true
                    if far < 0.1 then x, z, far = 1, 0, 1 end
                    local push = (13 - far) * math.min(1, 7 * dt)
                    f.dx += x / far * push
                    f.dz += z / far * push
                    f.b -= x / far * push * 0.12
                    f.a += z / far * push * 0.12
                end
            end
            if not touched then
                f.dx *= math.exp(-0.1 * dt)
                f.dz *= math.exp(-0.1 * dt)
            end
            local here, ax, az = 0.12 * math.sin(now * 0.9 + n * 1.7), 0.012 * math.sin(now * 0.7 + n), 0.018 * math.sin(now * 0.8 + n * 2.3)
            if swell then
                here += swell(f.x + f.dx, f.z + f.dz)
                ax += (swell(f.x, f.z + 4) - swell(f.x, f.z - 4)) * -0.1
                az += (swell(f.x + 4, f.z) - swell(f.x - 4, f.z)) * 0.1
            end
            f.v += ((here - f.y) * 7 - f.v * 1.7) * dt
            f.y += f.v * dt
            local k = 1 - math.exp(-2.4 * dt)
            f.a += (ax - f.a) * k
            f.b += (az - f.b) * k
            local at = F(f.x + f.dx, SEA + f.y, f.z + f.dz) * A(math.clamp(f.a, -0.25, 0.25), 0, math.clamp(f.b, -0.25, 0.25))
            for i, p in f.parts do p.CFrame = at * f.off[i] end
        end
    end

    local last = -1
    local function resetForRematch()
        last = -1
        for _, p in ipairs(pins) do p.Parent = root end
        cart.setPos(-40, up + 1.6 + (if Land.swell then Land.swell(-40, 90) else 0), 90)
        setWakeCenter(0, -88)
        livingBay080:reset()
        ocean080:reset()
        for _, pe in ipairs(rainLayers) do pe.Enabled = (weatherMode == "sea_storm") end
        WorldHaLong.applyLighting(weatherMode, false, false)
    end

    local function setWeather(mode: WeatherMode, lite: boolean)
        weatherMode = mode
        ocean080:setSeaState(if mode == "sea_storm" then 2.35 elseif mode == "moonlight" then 1.05 else 0.80)
        for _, pe in ipairs(rainLayers) do pe.Enabled = (not lite and mode == "sea_storm") end
        WorldHaLong.applyLighting(mode, false, lite)
    end

    local function update(s: any?, lite: boolean, now: number?)
        for _, pe in ipairs(rainLayers) do pe.Enabled = (not lite and weatherMode == "sea_storm") end
        if not real then -- numbers only, nothing on the screen reads them; the water in the game is Terrain and BodyWater
            livingBay080:step(0.05)
            ocean080:step(0.05)
        end
        if real then ride(os.clock(), s) end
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
        if s.enemy and s.enemy.hp > 0 and (s.enemy.state == "Wind" or s.enemy.state == "Dive") then
            local e = s.enemy
            local r = (e.radius or 18) * 2
            local ringY = if real then Land.sea + 0.9 else math.max(2.35, WaterCal080.getWarningRingY(e.tx or e.x, e.tz or e.z, t, ocean080.seaState) - WaterCal080.SEA_LEVEL + 2.0)
            tele.Size = V(0.15, r, r)
            Kit.placeRing(tele, e.tx or e.x, e.tz or e.z, ringY)
            local v = math.clamp(((e.untilAt or t) - (now or t)) / math.max(0.1, e.duration or 1.5), 0.02, 1) * r
            inner.Size = V(0.2, v, v)
            Kit.placeRing(inner, e.tx or e.x, e.tz or e.z, ringY + 0.17)
        else
            Kit.placeRing(tele, 0, 0, -30)
            Kit.placeRing(inner, 0, 0, -30)
        end
        if t > last and t - last < 0.16 then return end
        last = t
        local darkNow = (s.blackout or 0) > t
        for i, p in ipairs(pins) do p.Parent = if not s.pins or s.pins[i] then root else nil end
        WorldHaLong.applyLighting(weatherMode, darkNow, lite)
        cart.setPos(s.cart or -40, up + 1.6 + (if Land.swell then Land.swell(s.cart or -40, 90) else 0), 90)
        Kit.placeRing(evac, s.rescue and s.rescue.x or 0, s.rescue and s.rescue.z or 0, if (s.saved or 0) < 3 then up + 2.7 else -40)
        Kit.placeRing(pump, -87, 95, if s.branch == "Pump" then up + 0.22 else -30)
        Kit.placeRing(alert, 80, -85, if (s.crisis or 0) > t then up + 2.7 else -30)
        local h = s.hazard
        Kit.placeRing(acid, if h then h.x else 0, if h then h.z else 0, if h and (h.expire or 0) > t then up + 2.8 else -30)
    end

    WorldHaLong.applyLighting(weatherMode, false, false)
    return {
        root = root,
        update = update,
        reset = resetForRematch,
        setWeather = setWeather,
        destructibles = destructibles,
        waterCal080 = WaterCal080,
        livingBay080 = livingBay080,
        ocean080 = ocean080,
    }
end

return WorldHaLong
