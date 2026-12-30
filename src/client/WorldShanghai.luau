--!strict
-- MAP 1: SHANGHAI — IRON WATERFRONT (A01–A10)
-- Bờ Tây Puxi (Hangar Dock 07 + dãy lịch sử Bến Thượng Hải The Bund + cầu vượt/cảng container + tàu hàng)
-- nhìn sang bờ Đông qua sông Hoàng Phố tới Lục Gia Chủy (Trái->Phải: Đông Phương Minh Châu, Kim Mậu, SWFC, Shanghai Tower).
-- Hỗ trợ đủ 3 ánh sáng (overcast_day, sunset, night_rain), phân vùng nguồn điện blackout 6 khu vực & đăng ký công trình phá hủy.
local Kit = require(script.Parent.WorldKit)
local Dress = require(script.Parent.CityDress) :: any
local Meta = require(script.Parent.WorldMeta)
local Occlusion = require(script.Parent.CityOcclusion070)
local ShanghaiCatalog080 = require(script.Parent.ShanghaiModularCatalog080)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local concrete = Kit.mat.concrete

local WorldShanghai = {}

export type LightPreset = "night_rain" | "overcast_day" | "sunset"
export type PowerZone = "Hangar" | "Docks" | "FinancialDistrict" | "EvacuationRoute" | "Bridge" | "Residential"

function WorldShanghai.applyLighting(preset: LightPreset, blackout: boolean, lite: boolean)
    local L = game:GetService("Lighting")
    if preset == "overcast_day" then
        L.ClockTime = 15.8
        L.Brightness = if blackout then 1.15 else 2.55
        L.EnvironmentDiffuseScale = 0.68
        L.EnvironmentSpecularScale = 0.52
        L.Ambient = rgb("8c9aa8")
        L.OutdoorAmbient = rgb("a8b6c4")
        L.FogColor = rgb("7d8fa0")
        L.FogStart = 190
        L.FogEnd = if lite then 940 else 860
    elseif preset == "sunset" then
        L.ClockTime = 17.85
        L.Brightness = if blackout then 0.95 else 2.40
        L.EnvironmentDiffuseScale = 0.62
        L.EnvironmentSpecularScale = 0.72
        L.Ambient = rgb("7e666a")
        L.OutdoorAmbient = rgb("b88368")
        L.FogColor = rgb("6e525c")
        L.FogStart = 175
        L.FogEnd = if lite then 900 else 820
    else
        L.ClockTime = 5.95
        L.Brightness = if blackout then 0.72 else 2.20
        L.EnvironmentDiffuseScale = 0.1 -- the night sky gives nothing; what is seen comes from the ambient and the lamps
        L.EnvironmentSpecularScale = 1
        L.Ambient = rgb("949ba6")
        L.OutdoorAmbient = rgb("a2abb8")
        L.FogColor = rgb("3d4957")
        L.FogStart = 165
        L.FogEnd = if blackout then 460 elseif lite then 880 else 800
    end
    Kit.applyAtmosphereFX({
        density = if blackout then 0.44 elseif preset == "overcast_day" then 0.28 elseif preset == "sunset" then 0.30 else 0.34,
        offset = 0.18,
        color = if preset == "sunset" then rgb("b58272") elseif preset == "overcast_day" then rgb("8ea1b5") else rgb("46525f"),
        decay = if preset == "sunset" then rgb("5c3d48") else rgb("252b33"),
        glare = if preset == "sunset" then 0.35 else 0.12,
        haze = if preset == "night_rain" then 2.1 else 1.5,
        bloomIntensity = if preset == "night_rain" then 0.24 else 0.16,
        contrast = 0.10,
        saturation = 0.08,
        sunRays = if preset == "sunset" then 0.12 else 0,
        cloudCover = if preset == "night_rain" then 0.72 else 0.56,
        cloudColor = if preset == "sunset" then rgb("cc9684") elseif preset == "overcast_day" then rgb("b4c2cf") else rgb("3a516e"),
        lite = lite,
    })
end

function WorldShanghai.build(parent: Instance, qaMode: boolean?)
    local root = Instance.new("Folder")
    root.Name = "World_Shanghai_Dock07"
    root.Parent = parent

    local dark = rgb("162230")
    local slate = rgb("2a3440")
    local deckCol = rgb("3b4046")
    local pale = rgb("8ba3ba")
    local white = rgb("eef7ff")
    local cyan = rgb("2ce6ff")
    local amber = rgb("ffb447")
    local pearlPink = rgb("f24b96")
    local pearlPurp = rgb("8b45d9")
    local warmWin = rgb("ffd688")
    local glassBlue = rgb("325a7a")
    local bundStone = rgb("968268")
    local bundRoof = rgb("2d5952")
    local rustRed = rgb("a83f2e")
    local red = rgb("ff3b3b")

    local zoneLights: { [string]: { Part } } = {
        Hangar = {},
        Docks = {},
        FinancialDistrict = {},
        EvacuationRoute = {},
        Bridge = {},
        Residential = {},
    }
    local destructibles: { { id: string, kind: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, parts: { Part } } } = {}

    local function regLight(zone: PowerZone, p: Part): Part
        table.insert(zoneLights[zone], p)
        return p
    end

    local function box(x: number, y: number, z: number, w: number, h: number, d: number, col: Color3, lit: boolean?, rot: CFrame?, collide: boolean?): Part
        return Kit.box(root, V(w, h, d), F(x, y, z) * (rot or F()), col, if lit then glow else steel, nil, nil, collide)
    end

    -- -------------------------------------------------------------------------
    -- 1. MẶT SÔNG HOÀNG PHỐ & SÀN BẾN DOCK 07 (giữ biên chiến đấu [-138..138] x [-147..147])
    -- -------------------------------------------------------------------------
    local real = Dress.ready()
    local life: any = if real then Dress.shanghai(root, function(zone: string, p: Part): Part return regLight(zone :: PowerZone, p) end) else nil
    if not real then
    local river = Kit.box(root, V(2400, 4, 2000), F(0, -4.2, -160), rgb("0d3147"), Enum.Material.SmoothPlastic)
    river.Reflectance = 0.34
    local mainDeck = Kit.box(root, V(302, 3, 316), F(0, -1.5, 0), deckCol, concrete)
    mainDeck.Reflectance = 0.14
    end
    local hangarFloor = Kit.box(root, V(156, 3, 50), F(0, -1.3, 166), slate, concrete)
    hangarFloor.Reflectance = 0.12

    if not real then
    for i = -6, 6 do
        box(i * 23, 0.02, 0, 0.18, 0.04, 312, dark)
        box(0, 0.02, i * 24, 298, 0.04, 0.16, dark)
    end
    end
    -- -------------------------------------------------------------------------
    -- 1B. ĐẤU TRƯỜNG THẬT TRONG PHỐ THƯỢNG HẢI (PILOT_LIFT_CITY.md):
    --     * Đại lộ thương mại trung tâm X=[-38..+38] (rộng 76-80u cho Robot 25.4u + Boss 32u vượt 2 chiều!)
    --     * 8 khối cao ốc thương mại đặt THẬT trong bản đồ (mặt tiền X=+-40 sát ngay điểm đáp (0, 47)!)
    --     * Cầu vượt cao tốc Z=-14 (gầm thoáng 38u > Boss 34.4u, không che điểm đáp thông trời!)
    --     * Ngõ thương mại Z=-8, Giao lộ giữa Z=-44, Đường ven sông Hoàng Phố Z=-114 & 2 đường vòng X=+-96!
    --     * Ô tô, taxi, xe buýt & cột đèn sáng sát chân robot tại điểm đáp (X=+-29..+-35, Z=28..50)!
    -- -------------------------------------------------------------------------
    local streetFolder = Instance.new("Folder")
    streetFolder.Name = "Shanghai_StreetArena"
    streetFolder.Parent = root
    local streetBuildingHandles: { [string]: { id: string, model: Model, collider: Part, parts: { Part }, baseCFrames: { CFrame }, collapsed: boolean, blocksRoadEdge: string, cx: number, cz: number, sx: number, sy: number, sz: number } } = {}
    -- With the engine the houses are those of CityDress, which stand where the server has its walls (Blocks). These blocks stand elsewhere: with both there would be walls nobody hits.
    if not real then
    local asphaltWet = rgb("1a2029")
    local sidewalkCol = rgb("4c545e")
    local neonPink = rgb("ff3377")
    local glassDark = rgb("233b52")

    -- Mặt đường nhựa ướt đại lộ trung tâm + 2 đường vòng Tây/Đông + ngõ thương mại + vạch kẻ & vạch sang đường
    local aveRoad = Kit.box(streetFolder, V(76, 0.10, 250), F(0, 0.05, -10), asphaltWet, Enum.Material.Slate)
    aveRoad.Reflectance = 0.22
    Kit.box(streetFolder, V(38, 0.10, 228), F(-96, 0.05, -16), asphaltWet, Enum.Material.Slate).Reflectance = 0.18
    Kit.box(streetFolder, V(38, 0.10, 228), F( 96, 0.05, -16), asphaltWet, Enum.Material.Slate).Reflectance = 0.18
    Kit.box(streetFolder, V(232, 0.09, 36), F(0, 0.045, -8), rgb("232a34"), concrete)
    Kit.box(streetFolder, V(248, 0.10, 40), F(0, 0.05, -44), asphaltWet, Enum.Material.Slate)
    Kit.box(streetFolder, V(264, 0.10, 38), F(0, 0.05, -118), rgb("2b323b"), concrete)
    -- Vạch tim đường kép vàng + vạch sang đường giao lộ Nam (Z=54), Ngõ (Z=-8) & Giao lộ Bắc (Z=-44)
    Kit.box(streetFolder, V(0.55, 0.06, 244), F(-1.1, 0.11, -10), amber, glow)
    Kit.box(streetFolder, V(0.55, 0.06, 244), F( 1.1, 0.11, -10), amber, glow)
    for _, xwZ in ipairs({ 56, 6, -24, -62, -98 }) do
        for xwX = -30, 30, 7.5 do
            Kit.box(streetFolder, V(3.6, 0.05, 5.2), F(xwX, 0.11, xwZ), white, concrete)
        end
    end

    -- Bảng 8 khối nhà cao tầng thương mại trong phố khớp 1:1 với CityArenaContract070.get("Shanghai").buildings
    local shBlocks = {
        { id = "SH_Blk_CanyonSW", cx = -58, cz =  28, sx = 36, sy = 68, sz = 36, col = glassDark,    face =  1, edge = "SH_E_CentralMid",   neon = cyan },
        { id = "SH_Blk_CanyonSE", cx =  58, cz =  28, sx = 36, sy = 76, sz = 36, col = rgb("263d54"), face = -1, edge = "SH_E_CentralMid",   neon = amber },
        { id = "SH_Blk_NorthW",   cx = -58, cz = -82, sx = 36, sy = 84, sz = 34, col = rgb("2d3744"), face =  1, edge = "SH_E_CentralNorth", neon = neonPink },
        { id = "SH_Blk_NorthE",   cx =  58, cz = -82, sx = 36, sy = 92, sz = 34, col = glassBlue,    face = -1, edge = "SH_E_CentralNorth", neon = cyan },
        { id = "SH_Blk_OuterSW",  cx = -132, cz =  26, sx = 30, sy = 60, sz = 52, col = rgb("2a3440"), face =  1, edge = "SH_E_WestMid",     neon = amber },
        { id = "SH_Blk_OuterNW",  cx = -132, cz = -78, sx = 30, sy = 68, sz = 44, col = rgb("243242"), face =  1, edge = "SH_E_WestNorth",   neon = cyan },
        { id = "SH_Blk_OuterSE",  cx =  132, cz =  26, sx = 30, sy = 72, sz = 52, col = glassDark,     face = -1, edge = "SH_E_EastMid",     neon = neonPink },
        { id = "SH_Blk_OuterNE",  cx =  132, cz = -78, sx = 30, sy = 80, sz = 44, col = rgb("21384f"), face = -1, edge = "SH_E_EastNorth",   neon = amber },
    }
    local coolWinSH = rgb("bfe8ff")
    for idx, sb in ipairs(shBlocks) do
        local bm = Instance.new("Model")
        bm.Name = "Building_" .. sb.id
        bm.Parent = streetFolder
        local bParts: { Part } = {}
        local bBase: { CFrame } = {}
        local function addBP(p: Part)
            table.insert(bParts, p)
            table.insert(bBase, p.CFrame)
            return p
        end
        -- Vỉa hè nâng 0.5u bao quanh chân khối thương mại
        Kit.box(bm, V(sb.sx + 4, 0.5, sb.sz + 4), F(sb.cx, 0.25, sb.cz), sidewalkCol, concrete)
        -- Thân tòa nhà có va chạm thật CanCollide=true khớp 1:1 collider bàn giao cho Claude!
        local hull = addBP(Kit.box(bm, V(sb.sx, sb.sy, sb.sz), F(sb.cx, sb.sy * 0.5, sb.cz), sb.col, steel, nil, nil, true))
        hull.Name = sb.id
        -- Khối giật tầng mái + thiết bị HVAC + đèn hàng không đỏ trên đỉnh cao ốc Thượng Hải (PHẦN 4)
        addBP(Kit.box(bm, V(sb.sx * 0.72, 10, sb.sz * 0.72), F(sb.cx, sb.sy + 5, sb.cz), slate, steel))
        addBP(Kit.box(bm, V(6, 3.2, 5), F(sb.cx - sb.face * 5, sb.sy + 11.5, sb.cz), dark, steel))
        addBP(Kit.box(bm, V(0.5, 4.8, 0.5), F(sb.cx + sb.face * 6, sb.sy + 12.4, sb.cz), pale, steel))
        addBP(regLight("FinancialDistrict", Kit.box(bm, V(1.1, 1.1, 1.1), F(sb.cx + sb.face * 6, sb.sy + 15.1, sb.cz), red, glow, "Ball")))
        -- Tầng trệt thương mại kính sáng ấm + biển hiệu neon dọc đặc trưng phố Thượng Hải
        local fx = sb.cx + sb.face * (sb.sx * 0.5 + 0.35)
        addBP(regLight("Residential", Kit.box(bm, V(0.5, 3.8, sb.sz * 0.84), F(fx, 2.4, sb.cz), warmWin, glow)))
        addBP(regLight("FinancialDistrict", Kit.box(bm, V(0.6, 1.2, sb.sz * 0.82), F(fx + sb.face * 0.2, 5.2, sb.cz), sb.neon, glow)))
        addBP(regLight("FinancialDistrict", Kit.box(bm, V(0.65, 16, 1.6), F(fx + sb.face * 0.55, 22, sb.cz + sb.sz * 0.26), sb.neon, glow)))
        addBP(regLight("FinancialDistrict", Kit.box(bm, V(0.65, 14, 1.6), F(fx + sb.face * 0.55, 38, sb.cz - sb.sz * 0.24), if sb.neon == cyan then neonPink else cyan, glow)))
        -- Cửa sổ phân tầng ngẫu nhiên hướng mặt đường chính
        local wins = Kit.addVariedWindows(bm, sb.cx, 7.5, sb.cz, sb.sx, sb.sy - 10, sb.sz, "X", sb.face, idx * 31 + 7, warmWin, coolWinSH, zoneLights.FinancialDistrict)
        for _, wp in ipairs(wins) do addBP(wp) end

        streetBuildingHandles[sb.id] = {
            id = sb.id, model = bm, collider = hull, parts = bParts, baseCFrames = bBase,
            collapsed = false, blocksRoadEdge = sb.edge, cx = sb.cx, cz = sb.cz, sx = sb.sx, sy = sb.sy, sz = sb.sz,
        }
        table.insert(destructibles, { id = sb.id, kind = "building", x = sb.cx, y = sb.sy * 0.5, z = sb.cz, sx = sb.sx, sy = sb.sy, sz = sb.sz, parts = bParts })
    end

    -- CẦU VƯỢT CAO TỐC THƯỢNG HẢI (Z=-14, mặt cầu Y=39.5, gầm thoáng 38.0u > Boss 34.43u, KHÔNG che điểm đáp (0,47) hay (0,-111)!)
    local overpassModel = Instance.new("Model")
    overpassModel.Name = "SH_Overpass_MainSpan"
    overpassModel.Parent = streetFolder
    Kit.box(overpassModel, V(248, 3.0, 12), F(0, 39.5, -14), rgb("2f3640"), concrete, nil, nil, true)
    Kit.box(overpassModel, V(248, 1.6, 0.8), F(0, 41.6, -20.6), pale, concrete)
    Kit.box(overpassModel, V(248, 1.6, 0.8), F(0, 41.6,  -7.4), pale, concrete)
    regLight("Bridge", Kit.box(overpassModel, V(244, 0.55, 0.55), F(0, 38.0, -20.8), cyan, glow))
    regLight("Bridge", Kit.box(overpassModel, V(244, 0.55, 0.55), F(0, 38.0,  -7.2), cyan, glow))
    for _, px in ipairs({ -115, -42, 42, 115 }) do
        Kit.box(overpassModel, V(3.6, 38.0, 5.2), F(px, 19.0, -14), rgb("3a414c"), concrete, nil, nil, true)
        regLight("Bridge", Kit.box(overpassModel, V(1.6, 0.5, 1.4), F(px, 44.5, -14), amber, glow))
    end

    -- Ô TÔ, XE BUÝT & CỘT ĐÈN NGAY CHÂN ROBOT TẠI ĐIỂM ĐÁP (0, 0, 47) VÀ DỌC ĐẠI LỘ THƯƠNG MẠI!
    local dropPropsFolder = Instance.new("Folder")
    dropPropsFolder.Name = "SH_DropZoneProps"
    dropPropsFolder.Parent = streetFolder
    local shDropCars = {
        { x = -29, z = 44, len = 2.3, h = 1.5, d = 4.8, col = rgb("496682"), top = rgb("283847") },
        { x =  29, z = 49, len = 2.3, h = 1.6, d = 4.9, col = rgb("28a898"), top = rgb("e8f4f2") }, -- Taxi Thượng Hải xanh ngọc
        { x = -30, z = 34, len = 2.9, h = 3.1, d = 10.6, col = rgb("1e5d94"), top = white },       -- Xe buýt phố
        { x =  30, z = 38, len = 2.3, h = 1.5, d = 4.8, col = rgb("b84437"), top = rgb("2a323b") },
        { x = -29, z = -34, len = 2.3, h = 1.5, d = 4.8, col = rgb("5c728a"), top = rgb("263240") },
        { x =  29, z = -40, len = 2.3, h = 1.6, d = 4.9, col = rgb("28a898"), top = white },
    }
    for ci, dc in ipairs(shDropCars) do
        local cp: { Part } = {}
        table.insert(cp, Kit.box(dropPropsFolder, V(dc.len, dc.h, dc.d), F(dc.x, dc.h * 0.5 + 0.1, dc.z), dc.col, steel))
        table.insert(cp, Kit.box(dropPropsFolder, V(dc.len * 0.85, dc.h * 0.45, dc.d * 0.55), F(dc.x, dc.h * 1.12, dc.z), dc.top, steel))
        table.insert(cp, Kit.box(dropPropsFolder, V(dc.len * 0.72, 0.35, 0.3), F(dc.x, dc.h * 0.55, dc.z - dc.d * 0.5), warmWin, glow))
        table.insert(destructibles, { id = "SH_DropCar_" .. ci, kind = "vehicle", x = dc.x, y = dc.h * 0.5, z = dc.z, sx = dc.len, sy = dc.h, sz = dc.d, parts = cp })
    end
    for _, sl in ipairs({
        { -35, 47 }, { 35, 47 }, { -35, 28 }, { 35, 28 }, { -35, -34 }, { 35, -34 }, { -35, -76 }, { 35, -76 },
    }) do
        local lp: { Part } = {}
        local dirIn = if sl[1] < 0 then 1 else -1
        table.insert(lp, Kit.box(dropPropsFolder, V(0.5, 9.2, 0.5), F(sl[1], 4.6, sl[2]), dark, steel))
        table.insert(lp, Kit.box(dropPropsFolder, V(2.8, 0.35, 0.35), F(sl[1] + dirIn * 1.3, 9.0, sl[2]), dark, steel))
        table.insert(lp, regLight("EvacuationRoute", Kit.box(dropPropsFolder, V(1.3, 0.4, 0.7), F(sl[1] + dirIn * 2.3, 8.75, sl[2]), warmWin, glow)))
        table.insert(destructibles, { id = string.format("SH_Lamp_%d_%d", sl[1], sl[2]), kind = "lamp", x = sl[1], y = 4.6, z = sl[2], sx = 2.8, sy = 9.2, sz = 0.8, parts = lp })
    end

    -- PHẦN 4 BỔ SUNG KIẾN TRÚC PHỐ THƯỢNG HẢI (KHÔNG ĐỤNG ĐIỂM ĐÁP / PYLON / ĐOÀN XE Z=90):
    -- (A) Cầu đi bộ kính trên cao bắc qua Đường Vòng Đông (Y=39.5 -> gầm thoáng 38.0u > Boss 34.43u!)
    local skybridge = Instance.new("Model")
    skybridge.Name = "SH_PedestrianSkybridge_East"
    skybridge.Parent = streetFolder
    Kit.box(skybridge, V(42, 0.9, 5.4), F(96, 39.2, 26), slate, steel)
    Kit.box(skybridge, V(42, 0.7, 5.8), F(96, 43.8, 26), dark, steel)
    local sbGlassN = Kit.box(skybridge, V(40, 3.8, 0.35), F(96, 41.5, 23.4), glassBlue, Enum.Material.Glass)
    sbGlassN.Transparency = 0.42
    local sbGlassS = Kit.box(skybridge, V(40, 3.8, 0.35), F(96, 41.5, 28.6), glassBlue, Enum.Material.Glass)
    sbGlassS.Transparency = 0.42
    regLight("FinancialDistrict", Kit.box(skybridge, V(40, 0.35, 0.35), F(96, 38.6, 23.2), cyan, glow))
    regLight("FinancialDistrict", Kit.box(skybridge, V(40, 0.35, 0.35), F(96, 38.6, 28.8), cyan, glow))

    -- (B) Cao ốc đang xây dựng khung thép + Cần trục tháp công trường vàng (góc Tây-Nam ngoài lộ trình X=-142, Z=+110)
    local constrModel = Instance.new("Model")
    constrModel.Name = "SH_ConstructionTower_Crane"
    constrModel.Parent = streetFolder
    local cxC, czC = -142, 110
    Kit.box(constrModel, V(26, 0.8, 24), F(cxC, 0.4, czC), rgb("4d555e"), concrete)
    for fl = 1, 6 do
        Kit.box(constrModel, V(22, 0.7, 20), F(cxC, fl * 7.5, czC), rgb("5c6570"), concrete)
    end
    for _, sxOff in ipairs({ -10, 0, 10 }) do
        for _, szOff in ipairs({ -9, 9 }) do
            Kit.box(constrModel, V(1.1, 49, 1.1), F(cxC + sxOff, 24.5, czC + szOff), rgb("78442a"), steel)
        end
    end
    -- Cần trục tháp vàng công trường cao 74u + cần vươn 34u + đèn báo đỏ
    local craneYellow = rgb("e0a922")
    Kit.box(constrModel, V(2.4, 74, 2.4), F(cxC + 12, 37, czC - 8), craneYellow, steel)
    Kit.box(constrModel, V(38, 2.2, 2.2), F(cxC + 24, 73, czC - 8), craneYellow, steel)
    Kit.box(constrModel, V(14, 2.2, 2.2), F(cxC + 2, 73, czC - 8), craneYellow, steel)
    Kit.box(constrModel, V(4.2, 3.0, 3.2), F(cxC - 3, 72.5, czC - 8), rgb("454c54"), concrete) -- Đối trọng bê tông
    regLight("FinancialDistrict", Kit.box(constrModel, V(1.4, 1.4, 1.4), F(cxC + 12, 76.2, czC - 8), red, glow, "Ball"))
    regLight("FinancialDistrict", Kit.box(constrModel, V(1.1, 1.1, 1.1), F(cxC + 42, 74.5, czC - 8), red, glow, "Ball"))

    -- (C) Nhà xe nhiều tầng & khối dân cư tầm vai robot (24u, ngoài trục đoàn xe Z=90 tại X=+138, Z=+110)
    local parkStruct = Instance.new("Model")
    parkStruct.Name = "SH_ParkingDeck_Midrise"
    parkStruct.Parent = streetFolder
    Kit.box(parkStruct, V(28, 24, 22), F(138, 12, 110), rgb("3a424d"), concrete)
    for pf = 1, 4 do
        Kit.box(parkStruct, V(28.6, 1.2, 22.6), F(138, pf * 5.2, 110), pale, concrete)
        regLight("Residential", Kit.box(parkStruct, V(0.5, 0.9, 18), F(123.7, pf * 5.2 + 1.5, 110), warmWin, glow))
    end
    -- Trạm chờ xe buýt & trụ chắn vỉa hè tầm dưới gối (tăng cảm nhận kích thước 27u ngay tại điểm đáp!)
    Kit.box(dropPropsFolder, V(2.2, 3.2, 8.0), F(-36.5, 1.6, 36), rgb("232c38"), steel)
    regLight("EvacuationRoute", Kit.box(dropPropsFolder, V(0.3, 2.2, 5.2), F(-35.3, 1.7, 36), cyan, glow))
    for bz = 40, 52, 4 do
        Kit.box(dropPropsFolder, V(0.35, 1.1, 0.35), F(-35.8, 0.55, bz), pale, steel)
        Kit.box(dropPropsFolder, V(0.35, 1.1, 0.35), F( 35.8, 0.55, bz), pale, steel)
    end
    end

    -- -------------------------------------------------------------------------
    -- 2. HANGAR DOCK 07 PHÍA NAM (Z = 128..184) — Cửa trượt cơ khí, cửa công nhân 1.45u,
    --    thang xuống bến, cầu bảo trì & đệm chống va tàu dọc bờ kè!
    -- -------------------------------------------------------------------------
    local hangarGroup = Instance.new("Model")
    hangarGroup.Name = "Dock07_Hangar"
    hangarGroup.Parent = root

    for _, s in ipairs({ -1, 1 }) do
        Kit.box(hangarGroup, V(56, 46, 12), F(s * 50, 23, 134), dark, steel, nil, nil, true)
        Kit.box(hangarGroup, V(4.4, 44, 14), F(s * 23.5, 22, 132), slate)
        regLight("Hangar", Kit.box(hangarGroup, V(0.9, 36, 0.9), F(s * 21.1, 19, 138.8), cyan, glow))
        regLight("Hangar", Kit.box(hangarGroup, V(0.9, 36, 0.9), F(s * 21.1, 19, 125.2), cyan, glow))
        regLight("Hangar", Kit.box(hangarGroup, V(2.2, 2.2, 2.2), F(s * 23.5, 39, 139.2), amber, glow))
        -- Cửa công nhân 1.45u + thang + cầu bảo trì
        Kit.box(hangarGroup, V(1.5, 1.9, 0.5), F(s * 20.5, 0.95, 139.2), pale)
        regLight("Hangar", Kit.box(hangarGroup, V(1.05, 1.45, 0.6), F(s * 20.5, 0.80, 139.5), warmWin, glow))
        Kit.box(hangarGroup, V(11, 0.65, 3.6), F(s * 17.5, 9.8, 137.2), slate)
        regLight("Hangar", Kit.box(hangarGroup, V(11, 0.28, 0.28), F(s * 17.5, 10.9, 139.0), amber, glow))
        for stepI = 0, 6 do
            Kit.box(hangarGroup, V(1.8, 0.24, 0.75), F(s * 19.2, 0.6 + stepI * 1.45, 141.4 - stepI * 0.52), pale)
        end
        Kit.box(hangarGroup, V(0.8, 0.08, 38), F(s * 12, 0.24, 142), amber, glow)
        Kit.box(hangarGroup, V(3.0, 32, 44), F(s * 38, 16, 158), dark)
        regLight("Hangar", Kit.box(hangarGroup, V(0.7, 18, 1.4), F(s * 36.2, 16, 148), cyan, glow))
        regLight("Hangar", Kit.box(hangarGroup, V(0.7, 18, 1.4), F(s * 36.2, 16, 166), warmWin, glow))
    end
    Kit.box(hangarGroup, V(156, 7.5, 14), F(0, 46.5, 134), dark)
    regLight("Hangar", Kit.box(hangarGroup, V(44, 1.2, 1.2), F(0, 42.4, 139.2), amber, glow))
    regLight("Hangar", Kit.box(hangarGroup, V(44, 1.2, 1.2), F(0, 42.4, 126.8), amber, glow))
    local signBoard = Kit.box(hangarGroup, V(26, 3.6, 0.8), F(0, 46.5, 126.5), slate)
    Kit.tag3d(hangarGroup, signBoard, "DOCK 07  •  HUANGPU WEST", cyan, 0, 260)

    local doorL = Kit.box(hangarGroup, V(22.5, 41, 2.2), F(-36, 20.5, 132.0), slate)
    doorL.Name = "HangarDoor_L"
    local doorR = Kit.box(hangarGroup, V(22.5, 41, 2.2), F(36, 20.5, 132.0), slate)
    doorR.Name = "HangarDoor_R"
    Kit.box(hangarGroup, V(0.25, 22, 22), F(0, 0.16, 148) * A(0, 0, math.pi / 2), slate, steel, "Tube")
    Kit.box(hangarGroup, V(0.28, 23.5, 23.5), F(0, 0.12, 148) * A(0, 0, math.pi / 2), amber, glow, "Tube")

    if real then -- the front of the hangar as steel and thin lamps instead of blue blocks with bright bars
        for i, p in hangarGroup:GetChildren() do
            if p:IsA("BasePart") then
                if p.Material == glow then
                    local v = p.Size
                    p.Size = V(if v.X < 3 then v.X * 0.3 else v.X, if v.Y < 3 then v.Y * 0.3 else v.Y, if v.Z < 3 then v.Z * 0.5 else v.Z)
                    p.Color = if p.Color.B > p.Color.R then rgb("8fa6b0") else rgb("b98a4c")
                elseif p.Size.Y > 30 then
                    p.Color, p.Material = if i % 2 == 0 then rgb("50575a") else rgb("464d50"), Enum.Material.DiamondPlate
                else
                    p.Color, p.Material = rgb("565b5d"), Enum.Material.Metal
                end
            end
        end
    end
    -- Đệm chống va tàu dọc bờ kè sông Hoàng Phố (Z=-158)
    for fx = -132, 132, 22 do
        box(fx, -0.4, -158.6, 5.2, 2.8, 1.8, rgb("0f151d"))
        box(fx, 0.4, -157.8, 3.0, 0.35, 0.5, amber, true)
    end

    -- -------------------------------------------------------------------------
    -- 3. A07 BẾN THƯỢNG HẢI (THE BUND — Bờ Tây X=-172..-152) + A08 CẢNG CONTAINER & TÀU HÀNG (Bờ Đông X=+162..+225)
    --    + A09 CẦU VƯỢT & ĐÈN GIAO THÔNG TUYẾN SƠ TÁN (giữ hoàn toàn sạch 3 tín hiệu đoàn xe Z=90!)
    -- -------------------------------------------------------------------------
    local bundModel = Instance.new("Model")
    bundModel.Name = "Shanghai_TheBund_West"
    bundModel.Parent = root
    -- Lối đi bộ ven sông có lan can đá & quảng trường lịch sử Bến Thượng Hải
    if not real then
    Kit.box(bundModel, V(14, 1.4, 210), F(-158, 0.7, 10), rgb("6a6258"), concrete)
    Kit.box(bundModel, V(0.9, 1.6, 210), F(-151.5, 2.0, 10), pale, steel)
    -- Tòa nhà Hải Quan Thượng Hải (Customs House với tháp đồng hồ phát sáng vàng ấm đặc trưng Bến Thượng Hải!)
    local chParts: { Part } = {}
    table.insert(chParts, Kit.box(bundModel, V(30, 32, 48), F(-182, 16, 48), bundStone, concrete))
    table.insert(chParts, Kit.box(bundModel, V(14, 26, 14), F(-178, 44, 48), bundStone, concrete))
    table.insert(chParts, Kit.box(bundModel, V(16, 6, 16), F(-178, 59, 48), bundRoof, steel))
    table.insert(chParts, regLight("Residential", Kit.box(bundModel, V(0.6, 5.4, 5.4), F(-170.8, 46, 48), warmWin, glow)))
    for fl = 1, 4 do
        table.insert(chParts, regLight("Residential", Kit.box(bundModel, V(0.5, 2.0, 38), F(-166.8, 4 + fl * 6.2, 48), warmWin, glow)))
    end
    table.insert(destructibles, { id = "SH_Bund_CustomsHouse", kind = "building", x = -182, y = 16, z = 48, sx = 30, sy = 56, sz = 48, parts = chParts })
    -- Tòa nhà ngân hàng mái vòm cổ điển (HSBC style) & dãy nhà lịch sử dọc Bến Thượng Hải
    local hsbcParts: { Part } = {}
    table.insert(hsbcParts, Kit.box(bundModel, V(32, 26, 52), F(-182, 13, -12), bundStone, concrete))
    table.insert(hsbcParts, Kit.box(bundModel, V(18, 12, 18), F(-180, 30, -12), bundRoof, steel, "Ball"))
    for fl = 1, 3 do
        table.insert(hsbcParts, regLight("Residential", Kit.box(bundModel, V(0.5, 2.2, 42), F(-165.8, 4 + fl * 6.5, -12), warmWin, glow)))
    end
    table.insert(destructibles, { id = "SH_Bund_DomeHall", kind = "building", x = -182, y = 13, z = -12, sx = 32, sy = 36, sz = 52, parts = hsbcParts })
    end
    -- Cầu vượt công nghiệp & đường dẫn sơ tán cao dọc mép Tây-Nam (Z=72..124, X=-156) + hàng cây xanh Bến Thượng Hải
    Kit.box(bundModel, V(12, 1.8, 92), F(-156, 12.5, 92), slate, concrete)
    for _, pz in ipairs({ 54, 86, 118 }) do
        Kit.box(bundModel, V(3.0, 12.5, 3.0), F(-156, 6.2, pz), dark, concrete)
        regLight("Bridge", Kit.box(bundModel, V(1.6, 0.5, 1.6), F(-150.2, 14.5, pz), warmWin, glow))
    end
    for tz = -80, 72, 26 do
        Kit.addOrganicTree(bundModel, -149, 0.8, tz, 10.5, rgb("1d4a2b"), rgb("2a613a"))
    end

    -- A08 TÀU HÀNG CONTAINER KHỔNG LỒ NEO SÁT BẾN ĐÔNG (X=+184, Z=-18) — Tạo mốc quy mô cảng biển cực rõ!
    local shipModel = Instance.new("Model")
    shipModel.Name = "Shanghai_ContainerShip"
    shipModel.Parent = root
    Kit.box(shipModel, V(26, 10, 118), F(186, 2.2, -18), rustRed, steel)
    Kit.box(shipModel, V(28, 3.5, 122), F(186, 7.6, -18), dark, steel)
    Kit.box(shipModel, V(22, 16, 16), F(186, 16.5, 28), white, steel)
    regLight("Docks", Kit.box(shipModel, V(18, 1.8, 0.8), F(186, 21.5, 19.6), cyan, glow))
    -- Các chồng container màu công nghiệp trên boong tàu
    for ci = -3, 1 do
        local c1 = if (ci % 2 == 0) then rgb("14687a") else rgb("c4542f")
        local c2 = if (ci % 2 == 0) then rgb("d98c2b") else rgb("2e475e")
        Kit.box(shipModel, V(18, 5.5, 16), F(186, 12.0, ci * 19 - 8), c1, steel)
        Kit.box(shipModel, V(16, 5.5, 16), F(186, 17.6, ci * 19 - 8), c2, steel)
    end

    -- A09 Hành lang đường xe sơ tán dọc Z=90 + Cổng thoát X=+96 + Đèn giao thông góc tuyến
    if not real then
    for _, edgeZ in ipairs({ 83.6, 96.4 }) do
        regLight("EvacuationRoute", box(-3, 0.08, edgeZ, 202, 0.08, 0.9, amber, true))
        box(-3, 0.07, edgeZ + (if edgeZ < 90 then -1.1 else 1.1), 202, 0.06, 0.55, white)
    end
    for cx = -86, 82, 24 do
        regLight("EvacuationRoute", box(cx, 0.08, 88.6, 4.4, 0.08, 1.0, amber, true, A(0, -0.58, 0)))
        regLight("EvacuationRoute", box(cx, 0.08, 91.4, 4.4, 0.08, 1.0, amber, true, A(0, 0.58, 0)))
    end
    end
    -- Đèn giao thông tuyến sơ tán (2 cột 2 đầu giao cắt X=±88, Z=79)
    for _, sx in ipairs({ -88, 88 }) do
        local poleParts: { Part } = {}
        table.insert(poleParts, box(sx, 5.2, 79, 0.8, 10.4, 0.8, dark))
        table.insert(poleParts, box(sx, 9.8, 82.5, 0.7, 0.7, 7.2, dark))
        table.insert(poleParts, regLight("EvacuationRoute", box(sx, 9.2, 84.8, 1.2, 2.2, 0.9, amber, true)))
        table.insert(destructibles, { id = "SH_TrafficPole_" .. tostring(sx), kind = "prop", x = sx, y = 5.2, z = 79, sx = 2, sy = 10.4, sz = 7.2, parts = poleParts })
    end

    local exitGate = Instance.new("Model")
    exitGate.Name = "ConvoyExitGate"
    exitGate.Parent = root
    for _, gz in ipairs({ 80.5, 99.5 }) do
        Kit.box(exitGate, V(3.6, 14, 3.6), F(96, 7, gz), dark)
        regLight("EvacuationRoute", Kit.box(exitGate, V(4.1, 1.6, 4.1), F(96, 12.2, gz), cyan, glow))
        regLight("EvacuationRoute", Kit.box(exitGate, V(4.0, 1.0, 4.0), F(96, 4.0, gz), amber, glow))
    end
    local exitBeam = Kit.box(exitGate, V(2.4, 1.8, 22), F(96, 14.5, 90), dark)
    regLight("EvacuationRoute", Kit.box(exitGate, V(2.7, 0.6, 18), F(96, 14.5, 90), cyan, glow))
    Kit.tag3d(exitGate, exitBeam, "› CỬA THOÁT / EXIT", cyan, 3.2, 220)

    local floods: { Part } = {}
    local floodEdges: { Part } = {}
    local emergencyLamps: { Part } = {}
    local bridge: { Part } = {}

    for _, sign in ipairs({ -1, 1 }) do
        for _, x in ipairs(if real then {} else { 70, 139 }) do
            box(sign * x, 0.04, 0, 0.6, 0.08, 308, if x == 70 then pale else amber)
            for i = -6, 6 do
                local strip = box(sign * (x + 1), 0.06, 24 * i, 1.5, 0.09, 8, if x == 70 then amber else cyan, true)
                if x == 70 then
                    table.insert(floodEdges, strip)
                end
            end
        end
        for _, ez in ipairs(if real then {} else { -56, 56 }) do
            local emg = box(sign * 24, 0.09, ez, 2.2, 0.1, 12, amber, true)
            emg.Transparency = 0.85
            table.insert(emergencyLamps, emg)
        end
        local water = box(sign * 110, 1, 0, 80, 2, 314, rgb("169fc3"))
        water.Transparency = 1
        table.insert(floods, water)
        table.insert(bridge, box(sign * 108, -1, -205, 35, 4, 100, dark))

        -- Cần cẩu giàn công nghiệp khung chữ A đặt chuẩn trên ray bê tông mép bến (X=±138, Z=-104)
        local cx = sign * (if real then 147 else 138) -- behind the houses of the yard
        box(cx - 4, 22, -110, 2.6, 46, 2.6, dark)
        box(cx + 4, 22, -110, 2.6, 46, 2.6, dark)
        box(cx - 4, 22, -98, 2.6, 46, 2.6, dark)
        box(cx + 4, 22, -98, 2.6, 46, 2.6, dark)
        box(cx, 16, -104, 10, 1.8, 14, slate)
        box(cx, 32, -104, 10, 1.8, 14, slate)
        box(cx, 46, -104, 14, 7.5, 15, rgb("cf5c23"))
        box(cx, 59, -104, 3.0, 22, 11, rgb("cf5c23"))
        box(cx - sign * 18, 52, -104, 84, 3.4, 4.4, rgb("e47833"), false, A(0, 0, -sign * 0.14))
        box(cx - sign * 24, 62, -104, 52, 0.7, 0.7, pale, false, A(0, 0, -sign * 0.34))
        regLight("Docks", box(cx - sign * 12, 48, -104, 14, 1.1, 5.2, white, true))
        for _, lz in ipairs({ -125, -45, 35, 115 }) do
            box(sign * 156, 13, lz, 0.9, 26, 0.9, dark)
            regLight("Docks", box(sign * 154, 25.5, lz, 4.8, 0.7, 1.2, white, true))
        end
        -- Cụm container bến có thể phá hủy (mép ngoài X=±164, Z=-78..-32)
        for ci = -2, if real then -3 else 0 do
            local cParts: { Part } = {}
            local cz = ci * 26 - 24
            local ccol = if (ci % 2 == 0) then rgb("b54c33") else rgb("126173")
            table.insert(cParts, box(sign * 164, 3.6, cz, 10, 6.8, 22, ccol))
            table.insert(cParts, box(sign * 164, 10.6, cz, 10, 6.8, 22, rgb("32465b")))
            table.insert(destructibles, { id = string.format("SH_Container_%d_%d", sign, ci), kind = "container", x = sign * 164, y = 7, z = cz, sx = 10, sy = 14, sz = 22, parts = cParts })
        end
    end

    -- -------------------------------------------------------------------------
    -- 4. A02–A06 ĐƯỜNG CHÂN TRỜI LỤC GIA CHỦY NÂNG CẤP CHI TIẾT (Z = -402 .. -460)
    --    Thứ tự chuẩn địa lý Trái -> Phải từ Bến Thượng Hải nhìn sang Đông (-Z):
    --    (1) Oriental Pearl (-136) -> (2) Jin Mao (-26) -> (3) SWFC (+42) -> (4) Shanghai Tower (+128)
    -- -------------------------------------------------------------------------
    local pudong = Instance.new("Model")
    pudong.Name = "Lujiazui_Skyline"
    pudong.Parent = root
    local waterReflections: { Part } = {}

    if not real then
    Kit.box(pudong, V(1360, 10, 145), F(0, 1, -445), rgb("182738"))
    for lx = -380, 380, 44 do
        local col = if (lx % 88 == 0) then cyan else warmWin
        regLight("FinancialDistrict", Kit.box(pudong, V(28, 1.5, 2.0), F(lx, 6.4, -375), col, glow))
        local ref = Kit.box(pudong, V(7.5, 0.12, 42), F(lx, -2.08, -335), col, glow, nil, 0.66)
        table.insert(waterReflections, ref)
    end
    for _, rc in ipairs({
        { -136, -315, 11, 76, pearlPink },
        { -26, -322, 9, 68, warmWin },
        { 42, -318, 10, 72, cyan },
        { 128, -312, 12, 84, cyan },
    }) do
        local ref = Kit.box(pudong, V(rc[3], 0.14, rc[4]), F(rc[1], -2.05, rc[2]), rc[5], glow, nil, 0.58)
        table.insert(waterReflections, ref)
    end
    end
    -- (A03) ORIENTAL PEARL TOWER — 3 chân chống nghiêng + 3 trụ đứng song song + 3 cầu hồng/tím + đài ngắm cảnh
    local opX, opZ = -136, -402
    for _, ang in ipairs({ 0, 2.094, 4.188 }) do
        local lx = opX + math.cos(ang) * 16
        local lz = opZ + math.sin(ang) * 16
        Kit.box(pudong, V(4.2, 56, 4.2), CFrame.lookAt(V((opX + lx) * 0.5, 26, (opZ + lz) * 0.5), V(opX, 58, opZ)) * A(math.pi / 2, 0, 0), pale)
        Kit.box(pudong, V(3.0, 128, 3.0), F(opX + math.cos(ang) * 5.2, 68, opZ + math.sin(ang) * 5.2), rgb("536c85"))
    end
    Kit.box(pudong, V(6.5, 136, 6.5), F(opX, 68, opZ), rgb("455c73"))
    regLight("FinancialDistrict", Kit.box(pudong, V(31, 31, 31), F(opX, 54, opZ), if real then rgb("6d4152") else pearlPink, if real then steel else glow, "Ball"))
    regLight("FinancialDistrict", Kit.box(pudong, V(35, 2.4, 35), F(opX, 54, opZ), white, glow, "Tube"))
    regLight("FinancialDistrict", Kit.box(pudong, V(23, 23, 23), F(opX, 112, opZ), if real then rgb("6d4152") else pearlPurp, if real then steel else glow, "Ball"))
    regLight("FinancialDistrict", Kit.box(pudong, V(27, 2.0, 27), F(opX, 112, opZ), pearlPink, glow, "Tube"))
    regLight("FinancialDistrict", Kit.box(pudong, V(11.5, 11.5, 11.5), F(opX, 144, opZ), if real then rgb("6d4152") else pearlPink, if real then steel else glow, "Ball"))
    regLight("FinancialDistrict", Kit.box(pudong, V(2.4, 44, 2.4), F(opX, 170, opZ), white, glow))
    Kit.box(pudong, V(3.2, 3.2, 3.2), F(opX, 193, opZ), rgb("ff3d52"), glow, "Ball")

    -- (A06) JIN MAO TOWER — 8 tầng giật cấp bảo tháp chi tiết
    if not real then
    local jmX, jmZ = -26, -430
    for tier = 0, 7 do
        local w = 34 - tier * 3.4
        local h = 18
        local y = 9 + tier * 17.2
        Kit.box(pudong, V(w, h, w), F(jmX, y, jmZ), rgb("3a4f66"))
        regLight("FinancialDistrict", Kit.box(pudong, V(w + 0.8, 1.2, w + 0.8), F(jmX, y + h * 0.44, jmZ), warmWin, glow))
    end
    regLight("FinancialDistrict", Kit.box(pudong, V(3.0, 22, 3.0), F(jmX, 154, jmZ), warmWin, glow))

    -- (A05) SHANGHAI WORLD FINANCIAL CENTER — Vát đỉnh đôi + ô mở chai xuyên trời có viền sáng kép
    local swX, swZ = 42, -414
    Kit.box(pudong, V(38, 126, 32), F(swX, 63, swZ), glassBlue)
    Kit.box(pudong, V(9, 38, 22), F(swX - 14, 145, swZ), glassBlue)
    Kit.box(pudong, V(9, 38, 22), F(swX + 14, 145, swZ), glassBlue)
    Kit.box(pudong, V(36, 12, 18), F(swX, 170, swZ), rgb("426f96"))
    regLight("FinancialDistrict", Kit.box(pudong, V(20, 1.6, 23), F(swX, 127, swZ), cyan, glow))
    regLight("FinancialDistrict", Kit.box(pudong, V(20, 1.6, 23), F(swX, 163, swZ), cyan, glow))
    for row = 1, 6 do
        regLight("FinancialDistrict", Kit.box(pudong, V(32, 1.2, 33), F(swX, row * 19, swZ), warmWin, glow))
    end

    -- (A04) SHANGHAI TOWER — 9 tầng xoắn bậc thuôn dần + dải mặt đứng kính đứng + đỉnh sáng (cao 202 studs)
    local stX, stZ = 128, -418
    for seg = 0, 8 do
        local w = 44 - seg * 3.2
        local h = 22
        local y = 11 + seg * 20.4
        local twist = seg * 0.15
        Kit.box(pudong, V(w, h, w), F(stX, y, stZ) * A(0, twist, 0), rgb("3a6282"))
        regLight("FinancialDistrict", Kit.box(pudong, V(w + 1.0, 1.3, 2.0), F(stX, y + 7, stZ) * A(0, twist, 0), cyan, glow))
    end
    regLight("FinancialDistrict", Kit.box(pudong, V(17, 10, 17), F(stX, 196, stZ) * A(0, 1.35, 0), white, glow))

    -- Công viên cây xanh ven bờ Đông Lục Gia Chủy + Cụm 18 cao ốc tài chính đa kiểu dáng có cửa sổ ngẫu nhiên (KHÔNG sọc ngang đều!)
    for tx = -340, 340, 34 do
        Kit.addOrganicTree(pudong, tx, 4.2, -378, 9.5, rgb("1a4a2d"), rgb("26633d"))
    end
    local coolWin = rgb("bfe8ff")
    local fillers = {
        { -345, -408, 38, 98,  34, 1, rgb("1c3046") },
        { -292, -424, 42, 126, 36, 2, rgb("21384f") },
        { -238, -412, 36, 114, 34, 0, rgb("1a2d40") },
        { -192, -438, 34, 96,  34, 1, rgb("243b52") },
        { -88,  -414, 34, 118, 34, 2, rgb("1e354c") },
        { -64,  -458, 38, 134, 36, 0, rgb("192c40") },
        { 8,    -416, 30, 102, 32, 1, rgb("223952") },
        { 14,   -464, 38, 128, 36, 2, rgb("1b2f45") },
        { 84,   -412, 34, 116, 34, 0, rgb("233b54") },
        { 184,  -414, 38, 132, 36, 2, rgb("1d3247") },
        { 238,  -426, 40, 110, 38, 1, rgb("263a4f") },
        { 294,  -418, 42, 96,  36, 0, rgb("1e3145") },
        { 346,  -425, 38, 86,  34, 1, rgb("223447") },
        { -268, -472, 44, 142, 38, 0, rgb("18293b") },
        { -154, -474, 40, 138, 36, 2, rgb("1a2c3f") },
        { 118,  -476, 42, 146, 38, 1, rgb("192a3d") },
        { 216,  -472, 42, 130, 38, 0, rgb("1b2e42") },
        { 312,  -468, 40, 108, 36, 2, rgb("1d2f42") },
    }
    for idx, fb in ipairs(fillers) do
        local bx, bz, bw, bh, bd, style, col = fb[1], fb[2], fb[3], fb[4], fb[5], fb[6], fb[7]
        if style == 2 then
            -- Tháp trụ tròn kính tài chính + vòng đèn nóc
            Kit.box(pudong, V(bw, bh, bw), F(bx, bh * 0.5, bz), col, steel, "Tube")
            regLight("FinancialDistrict", Kit.box(pudong, V(bw * 0.92, 1.6, bw * 0.92), F(bx, bh + 0.8, bz), if idx % 2 == 0 then cyan else warmWin, glow, "Tube"))
        elseif style == 1 then
            -- Tháp giật cấp bậc thang + mái chóp ăng-ten
            Kit.box(pudong, V(bw, bh * 0.72, bd), F(bx, bh * 0.36, bz), col, steel)
            Kit.box(pudong, V(bw * 0.74, bh * 0.28, bd * 0.74), F(bx, bh * 0.86, bz), rgb("29435e"), steel)
            regLight("FinancialDistrict", Kit.box(pudong, V(1.4, 14, 1.4), F(bx, bh + 7, bz), warmWin, glow))
        else
            -- Tháp hiện đại vát mái nghiêng + viền sáng đỉnh
            Kit.box(pudong, V(bw, bh, bd), F(bx, bh * 0.5, bz), col, steel)
            Kit.box(pudong, V(bw * 0.84, 9, bd * 0.84), F(bx, bh + 3.5, bz) * A(0, 0, 0.22), slate, steel)
            regLight("FinancialDistrict", Kit.box(pudong, V(bw * 0.86, 1.2, 1.0), F(bx, bh - 1.2, bz + bd * 0.5 + 0.3), if idx % 3 == 0 then cyan else warmWin, glow))
        end
        Kit.addVariedWindows(pudong, bx, 6, bz, bw, bh - 10, bd, "Z", 1, idx * 17 + 5, warmWin, coolWin, zoneLights.FinancialDistrict)
    end
    end
    -- -------------------------------------------------------------------------
    -- 5. THÀNH PHẦN GAMEPLAY TƯƠNG TÁC + MARKER CHO CLAUDE
    -- -------------------------------------------------------------------------
    local pins = Kit.buildPylons(root, amber, "■ TRỤ NEO / PYLON +75")
    local cart = Kit.buildConvoy(root, "■ ĐOÀN XE / CONVOY →")
    local rainLayers = Kit.buildRain3Layers(root)

    local evac = Kit.ring(root, cyan, 18)
    local pump = Kit.ring(root, cyan, 17)
    local alert = Kit.ring(root, amber, 23)
    local acid = Kit.ring(root, rgb("c1ff37"), 23)
    local tele = Kit.ring(root, rgb("ff334f"), 1)
    local inner = Kit.ring(root, amber, 1)

    local markerFolder = Instance.new("Folder")
    markerFolder.Name = "WorldMarkers"
    markerFolder.Parent = root
    for _, mk in ipairs(Meta.get("Shanghai").markers) do
        Kit.addMarker(markerFolder, mk.name, mk.x, mk.y, mk.z, mk.dirX, mk.dirY, mk.dirZ)
    end

    if qaMode then
        Kit.buildDarkRobotProxy(root, -8, 0, 102, -0.18)
        cart.setPos(22, 2.0, 90)
    end

    local preset: LightPreset = "night_rain"
    local zoneState: { [string]: boolean } = {
        Hangar = true,
        Docks = true,
        FinancialDistrict = true,
        EvacuationRoute = true,
        Bridge = true,
        Residential = true,
    }
    local last = -1

    local function syncReflections(p: LightPreset, lite: boolean)
        local alpha = if p == "overcast_day" then 0.88 elseif p == "sunset" then 0.62 elseif lite then 0.66 else 0.48
        for _, r in ipairs(waterReflections) do
            r.Transparency = alpha
        end
    end

    local function setZonePower(zone: PowerZone, on: boolean)
        zoneState[zone] = on
        local list = zoneLights[zone]
        if list then
            for _, lp in ipairs(list) do
                lp.Transparency = if on then 0 else 1
            end
        end
    end

    local occlusion = Occlusion.new({ maxFade = 0.80, fadeSpeed = 8.0, margin = 1.8 })
    occlusion:bindWorldRoot(streetFolder)

    local function setBuildingState(id: string, damageRatio: number, collapsed: boolean)
        local bh = streetBuildingHandles[id]
        if not bh then return end
        bh.collapsed = collapsed
        local clamped = math.clamp(damageRatio, 0, 1)
        if collapsed then
            bh.collider.CanCollide = false -- ZERO ghost colliders after collapse!
            for idx, p in ipairs(bh.parts) do
                local bcf = bh.baseCFrames[idx]
                local dropY = math.max(0.8, bcf.Position.Y * 0.18)
                p.CFrame = F(bcf.Position.X, dropY, bcf.Position.Z) * A(0.18, idx * 0.11, -0.14)
            end
        else
            bh.collider.CanCollide = true
            local tilt = clamped * 0.06
            for idx, p in ipairs(bh.parts) do
                p.CFrame = bh.baseCFrames[idx] * A(0, 0, tilt)
            end
        end
    end

    local function attachCombatAdapter(adapter: any): number
        if not adapter or not adapter.registerBuilding then return 0 end
        local n = 0
        for _, bh in pairs(streetBuildingHandles) do
            adapter:registerBuilding({
                id = bh.id,
                origin = V(bh.cx, 0, bh.cz),
                width = bh.sx,
                depth = bh.sz,
                floors = math.max(6, math.floor(bh.sy / 5.0)),
                floorHeight = 5.0,
                materialClass = "GlassCurtain",
                blocksRoadEdge = bh.blocksRoadEdge,
            })
            n += 1
        end
        return n
    end

    local function resetForRematch()
        last = -1
        if life then life:reset() end
        for _, p in ipairs(pins) do p.Parent = root end
        for _, p in ipairs(floods) do p.Transparency = 1 end
        for _, p in ipairs(floodEdges) do p.Color = amber end
        for _, p in ipairs(bridge) do p.Transparency = 0 end
        for _, z in ipairs({ "Hangar", "Docks", "FinancialDistrict", "EvacuationRoute", "Bridge", "Residential" } :: { PowerZone }) do
            setZonePower(z, true)
        end
        for _, p in ipairs(emergencyLamps) do p.Transparency = 0.85 end
        for id in pairs(streetBuildingHandles) do
            setBuildingState(id, 0, false)
        end
        occlusion:reset()
        doorL.CFrame = F(-36, 20.5, 132.0)
        doorR.CFrame = F(36, 20.5, 132.0)
        cart.setPos(-40, 2.0, 90)
        syncReflections(preset, false)
        WorldShanghai.applyLighting(preset, false, false)
    end

    local function update(s: any?, lite: boolean, lightOverride: LightPreset?, now: number?)
        if lightOverride and lightOverride ~= preset then
            preset = lightOverride
            last = -1
        end
        local rainOn = not lite and preset == "night_rain"
        for _, pe in ipairs(rainLayers) do
            pe.Enabled = rainOn
        end
        if not s then
            if last ~= -1 then resetForRematch() end
            return
        end

        local t = s.t or 0
        if s.enemy and s.enemy.hp > 0 and (s.enemy.state == "Wind" or s.enemy.state == "Dive") then
            local e = s.enemy
            local r = (e.radius or 18) * 2
            tele.Size = V(0.15, r, r)
            Kit.placeRing(tele, e.tx or e.x, e.tz or e.z, 2.35)
            local v = math.clamp(((e.untilAt or t) - (now or t)) / math.max(0.1, e.duration or 1.5), 0.02, 1) * r
            inner.Size = V(0.2, v, v)
            Kit.placeRing(inner, e.tx or e.x, e.tz or e.z, 2.52)
            tele.Color = if e.attack == "Crush" and e.exposed
                then cyan
                elseif e.attack == "Shock" or e.unblockable == true then rgb("d74fff")
                else rgb("f82746")
            inner.Color = if e.attack == "Crush" and e.struck then rgb("49f0a0") else amber
        else
            Kit.placeRing(tele, 0, 0, -30)
            Kit.placeRing(inner, 0, 0, -30)
        end

        if t > last and t - last < 0.16 then return end
        last = t

        local flooded = s.flood == true or s.branch == "Rail"
        local darkNow = (s.blackout or 0) > t
        for i, p in ipairs(pins) do p.Parent = if not s.pins or s.pins[i] then root else nil end
        for _, p in ipairs(floods) do p.Transparency = if flooded then 0.34 else 1 end
        for _, p in ipairs(floodEdges) do p.Color = if flooded then cyan else amber end
        for _, p in ipairs(bridge) do p.Transparency = if s.branch == "Rail" then 1 else 0 end
        -- Blackout chỉ tắt cụm Docks & Bridge, giữ đèn khẩn cấp mặt sàn, tuyến sơ tán & Lục Gia Chủy!
        setZonePower("Docks", not darkNow)
        setZonePower("Bridge", not darkNow)
        for _, p in ipairs(emergencyLamps) do p.Transparency = if darkNow then 0.06 else 0.85 end
        syncReflections(preset, lite)
        WorldShanghai.applyLighting(preset, darkNow, lite)
        cart.setPos(s.cart or -40, 2.0, 90)
        Kit.placeRing(evac, s.rescue and s.rescue.x or 0, s.rescue and s.rescue.z or 0, if (s.saved or 0) < 3 then 2.1 else -40)
        Kit.placeRing(pump, -87, 95, if s.branch == "Pump" then 0.22 else -30)
        Kit.placeRing(alert, 80, -85, if (s.crisis or 0) > t then 2.1 else -30)
        local h = s.hazard
        Kit.placeRing(acid, if h then h.x else 0, if h then h.z else 0, if h and (h.expire or 0) > t then 2.13 else -30)
    end

    -- M08 Upgrade: Nanpu Bridge Spiral Interchange landmark + Rooftop HVAC & TITAN SYNC original billboards
    local nanpuFolder = Instance.new("Folder")
    nanpuFolder.Name = "Shanghai080_NanpuAndModularDetails"
    nanpuFolder.Parent = root
    for seg = 0, 11 do
        local ang = (seg / 12) * math.pi * 2
        local rad = 34
        local yStep = 6 + seg * 2.1
        local sx = -158 + math.cos(ang) * rad
        local sz = 148 + math.sin(ang) * rad
        Kit.box(nanpuFolder, V(12, 1.6, 16), F(sx, yStep, sz) * A(0, -ang, 0), deckCol, concrete)
        if seg % 2 == 0 then
            Kit.box(nanpuFolder, V(2.4, yStep, 2.4), F(sx, yStep * 0.5, sz), slate, concrete)
            Kit.box(nanpuFolder, V(11.5, 0.5, 1.2), F(sx, yStep - 0.9, sz) * A(0, -ang, 0), cyan, glow)
        end
    end
    -- Original TITAN SYNC holo-signage along commercial corridor (no real trademark clones!)
    Kit.box(nanpuFolder, V(1.4, 18, 8), F(-68, 22, -48), cyan, glow)
    Kit.box(nanpuFolder, V(1.4, 16, 7), F(68, 24, 34), amber, glow)
    if root.SetAttribute then
        root:SetAttribute("ModularCatalogCount080", ShanghaiCatalog080.count())
    end

    WorldShanghai.applyLighting(preset, false, false)
    return {
        root = root,
        update = update,
        reset = resetForRematch,
        setLighting = function(p: LightPreset, lite: boolean)
            preset = p
            syncReflections(p, lite)
            WorldShanghai.applyLighting(p, false, lite)
        end,
        setZonePower = setZonePower,
        zoneLights = zoneLights,
        destructibles = destructibles,
        life = life,
        buildings = streetBuildingHandles,
        setBuildingState = setBuildingState,
        attachCombatAdapter = attachCombatAdapter,
        occlusion = occlusion,
        catalog080 = ShanghaiCatalog080,
        doors = { left = doorL, right = doorR },
    }
end

return WorldShanghai
