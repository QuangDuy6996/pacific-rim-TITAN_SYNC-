--!strict
-- MAP 2: NEW YORK — LAST EVACUATION (B01–B10)
-- Lower Manhattan & Financial District: One WTC trọn đỉnh, Cầu Brooklyn đúng bờ Đông East River,
-- 4 phong cách kiến trúc, lối Subway/biển báo/bốt kỹ thuật, đủ 4 loại xe (taxi, xe buýt, cứu thương, cứu hỏa),
-- 3 trạng thái thành phố (pre_alert / evacuation / post_battle) & qua đủ 6 kiểm tra không gian (quay 90°/180°, vung tay 24u, camera, đoàn xe, tầm nhìn Boss).
local Kit = require(script.Parent.WorldKit)
local Dress = require(script.Parent.CityDress) :: any
local Meta = require(script.Parent.WorldMeta)
local Occlusion = require(script.Parent.CityOcclusion070)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local concrete = Kit.mat.concrete
local slate = Kit.mat.slate

local WorldNewYork = {}

export type CityPhase = "pre_alert" | "evacuation" | "post_battle"

function WorldNewYork.applyLighting(blackout: boolean, lite: boolean, phase: CityPhase?)
    local L = game:GetService("Lighting")
    local p = phase or "evacuation"
    if p == "pre_alert" then
        L.ClockTime = 16.5
        L.Brightness = if blackout then 0.95 else 2.55
        L.EnvironmentDiffuseScale = 0.65
        L.EnvironmentSpecularScale = 0.68
        L.Ambient = rgb("838088")
        L.OutdoorAmbient = rgb("b4a69c")
        L.FogColor = rgb("74727d")
        L.FogStart = 195
        L.FogEnd = if lite then 960 else 880
    elseif p == "post_battle" then
        L.ClockTime = 18.65
        L.Brightness = if blackout then 0.70 else 1.65
        L.EnvironmentDiffuseScale = 0.50
        L.EnvironmentSpecularScale = 0.60
        L.Ambient = rgb("5c4f54")
        L.OutdoorAmbient = rgb("80655d")
        L.FogColor = rgb("4a3d42")
        L.FogStart = 135
        L.FogEnd = if lite then 740 else 620
    else
        L.ClockTime = 17.62
        L.Brightness = if blackout then 0.85 else 2.35
        L.EnvironmentDiffuseScale = 0.62
        L.EnvironmentSpecularScale = 0.70
        L.Ambient = rgb("8a8488")
        L.OutdoorAmbient = rgb("b8a698")
        L.FogColor = rgb("8a8080")
        L.FogStart = 180
        L.FogEnd = if blackout then 480 elseif lite then 920 else 840
    end
    Kit.applyAtmosphereFX({
        density = if p == "post_battle" then 0.42 elseif p == "pre_alert" then 0.28 else 0.4,
        offset = 0.18,
        color = if p == "post_battle" then rgb("6b565c") elseif p == "pre_alert" then rgb("8490a6") else rgb("b59a86"),
        decay = if p == "post_battle" then rgb("38292e") else rgb("27334a"),
        glare = if p == "evacuation" then 0.24 else 0.15,
        haze = if p == "post_battle" then 2.4 elseif p == "evacuation" then 2.6 else 1.7,
        bloomIntensity = 0.20,
        contrast = 0.10,
        saturation = 0.06,
        sunRays = if p == "pre_alert" or p == "evacuation" then 0.10 else 0,
        cloudCover = if p == "post_battle" then 0.78 else 0.66,
        cloudColor = if p == "post_battle" then rgb("5c5259") else rgb("8c99ad"),
        lite = lite,
    })
end

function WorldNewYork.build(parent: Instance, qaMode: boolean?)
    local root = Instance.new("Folder")
    root.Name = "World_NewYork_Manhattan"
    root.Parent = parent

    local asphalt = rgb("1e2329")
    local sidewalk = rgb("555c66")
    local brick = rgb("6e4034")
    local limestone = rgb("8c8478")
    local darkSteel = rgb("1b2430")
    local glass = rgb("476d8c")
    local glassBright = rgb("79a8cc")
    local yellow = rgb("f5c02e")
    local subwayGreen = rgb("197d4b")
    local busBlue = rgb("1e62b5")
    local fireRed = rgb("c42828")
    local white = rgb("f0f5fa")
    local amber = rgb("ffb447")
    local cyan = rgb("3ee8ff")
    local red = rgb("ff3b45")
    local warmWin = rgb("ffd890")
    local woodTank = rgb("694d36")

    local function box(x: number, y: number, z: number, w: number, h: number, d: number, col: Color3, lit: boolean?, mat: Enum.Material?, rot: CFrame?, collide: boolean?): Part
        return Kit.box(root, V(w, h, d), F(x, y, z) * (rot or F()), col, if lit then glow else (mat or concrete), nil, nil, collide)
    end

    -- -------------------------------------------------------------------------
    -- 1. SÔNG HUDSON (TÂY), EAST RIVER (ĐÔNG) & ĐẠI LỘ GIAO LỘ HỞ SƯỜN MANHATTAN
    -- -------------------------------------------------------------------------
    local real = Dress.ready()
    local life: any = if real then Dress.newYork(root) else nil
    if not real then
    local rivers = Kit.box(root, V(2400, 4, 2000), F(0, -4.8, -100), rgb("12344a"), Enum.Material.SmoothPlastic)
    rivers.Reflectance = 0.28
    box(0, -1.5, 8, 304, 3, 336, asphalt, false, slate)
    box(-1.2, 0.04, 10, 0.6, 0.05, 310, yellow, true)
    box(1.2, 0.04, 10, 0.6, 0.05, 310, yellow, true)
    -- Phố cắt ngang hở sườn (Z=82) rộng 58 studs + vạch sang đường trắng
    box(0, 0.02, 82, 302, 0.05, 58, rgb("22272f"), false, slate)
    for cx = -56, 56, 8 do
        box(cx, 0.06, 54, 4.2, 0.05, 5.5, white)
        box(cx, 0.06, 110, 4.2, 0.05, 5.5, white)
    end
    for cz = 60, 104, 8 do
        box(-66, 0.06, cz, 5.5, 0.05, 4.2, white)
        box(66, 0.06, cz, 5.5, 0.05, 4.2, white)
    end
    for _, ez in ipairs({ 84, 96 }) do
        box(-3, 0.07, ez, 202, 0.06, 0.75, amber, true)
    end
    for cx = -82, 82, 24 do
        box(cx, 0.08, 88.6, 4.2, 0.06, 0.9, amber, true, nil, A(0, -0.58, 0))
        box(cx, 0.08, 91.4, 4.2, 0.06, 0.9, amber, true, nil, A(0, 0.58, 0))
    end
    end
    -- -------------------------------------------------------------------------
    -- 2. B04 & B06 CÁC BLOCK CAO TẦNG ĐA PHONG CÁCH TRONG PHỐ MANHATTAN (PILOT_LIFT_CITY.md):
    --    * Đại lộ trung tâm X=[-38..+38] (rộng 76-80u cho Robot 25.4u + Boss 32u vượt 2 chiều!)
    --    * Giao lộ so le (WestDrop Z=+42 vs EastDrop Z=+31, WestStag Z=-24 vs EastAlley Z=-18!)
    --    * Công viên nhỏ Pocket Park bên Tây (-60, +14) thông lối vòng Tây X=-98
    --    * Hẻm thương mại phía Đông Z=-18 thông lối vòng Đông X=+98
    --    * Taxi vàng, xe buýt, cứu hỏa, cột đèn & Subway ngay dưới chân robot tại điểm đáp (0, 47)!
    -- -------------------------------------------------------------------------
    local blackoutLamps: { Part } = {}
    local destructibles: { { id: string, kind: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, parts: { Part } } } = {}
    local streetFolder = Instance.new("Folder")
    streetFolder.Name = "NewYork_StreetArena"
    streetFolder.Parent = if real then nil else root -- with the engine the houses are those of CityDress, where the server has its walls (Blocks); both would leave walls nobody hits

    -- Nhựa đường Đại lộ + 2 Đường vòng Tây/Đông (X=+-98) + Hẻm Đông (Z=-18) + Giao lộ Bắc (Z=-54, -114)
    Kit.box(streetFolder, V(76, 0.08, 256), F(0, 0.04, -10), asphalt, slate).Reflectance = 0.16
    Kit.box(streetFolder, V(38, 0.08, 230), F(-98, 0.04, -16), asphalt, slate).Reflectance = 0.14
    Kit.box(streetFolder, V(38, 0.08, 230), F( 98, 0.04, -16), asphalt, slate).Reflectance = 0.14
    Kit.box(streetFolder, V(84, 0.08, 44), F(58, 0.04, -24), rgb("232931"), slate)
    Kit.box(streetFolder, V(250, 0.08, 36), F(0, 0.04, -54), asphalt, slate)
    Kit.box(streetFolder, V(254, 0.08, 38), F(0, 0.04, -114), asphalt, slate)
    -- Vạch sang đường giao lộ so le & Bắc
    for _, xwZ in ipairs({ -2, -38, -72, -98 }) do
        for xwX = -30, 30, 7.5 do
            Kit.box(streetFolder, V(3.6, 0.05, 4.8), F(xwX, 0.09, xwZ), white, concrete)
        end
    end

    local streetBuildingHandles: { [string]: { id: string, model: Model, collider: Part, parts: { Part }, baseCFrames: { CFrame }, collapsed: boolean, blocksRoadEdge: string, cx: number, cz: number, sx: number, sy: number, sz: number, matClass: string } } = {}

    local function buildManhattanBlock(
        id: string,
        cx: number,
        cz: number,
        w: number,
        h: number,
        d: number,
        wallCol: Color3,
        facingSign: number,
        hasTank: boolean,
        hasSubway: boolean,
        blocksRoadEdge: string?
    )
        local m = Instance.new("Model")
        m.Name = "Building_" .. id
        m.Parent = streetFolder
        local bParts: { Part } = {}
        local bBase: { CFrame } = {}
        local function addBP(p: Part): Part
            table.insert(bParts, p)
            table.insert(bBase, p.CFrame)
            return p
        end
        Kit.box(m, V(w + 6, 0.5, d + 6), F(cx, 0.25, cz), sidewalk, concrete)
        local hull = addBP(Kit.box(m, V(w, h, d), F(cx, h * 0.5, cz), wallCol, concrete, nil, nil, true))
        hull.Name = id
        local setH = h * 0.24
        addBP(Kit.box(m, V(w * 0.74, setH, d * 0.74), F(cx, h + setH * 0.5, cz), rgb("4c5664"), steel))
        addBP(Kit.box(m, V(w * 0.42, setH * 0.55, d * 0.42), F(cx, h + setH + setH * 0.28, cz), darkSteel))
        if hasTank then
            local tx, ty, tz = cx + facingSign * 6, h + setH, cz - 4
            addBP(Kit.box(m, V(3.2, 3.0, 3.2), F(tx, ty + 1.5, tz), darkSteel, steel))
            addBP(Kit.box(m, V(4.4, 4.2, 4.2), F(tx, ty + 4.6, tz) * A(0, 0, math.pi / 2), woodTank, Enum.Material.Wood, "Tube"))
            addBP(Kit.box(m, V(4.8, 1.6, 4.8), F(tx, ty + 7.2, tz), darkSteel, steel, "Ball"))
        end
        addBP(Kit.box(m, V(5.5, 2.8, 4.5), F(cx - facingSign * 6, h + setH + 1.4, cz + 5), rgb("434e5c"), steel))

        local frontX = cx + facingSign * (w * 0.5 + 0.3)
        local winSeed = math.abs(math.floor(cx * 3 + cz * 7))
        local createdWins = Kit.addVariedWindows(m, cx, 6.5, cz, w, h - 8, d, "X", facingSign, winSeed, warmWin, glassBright, blackoutLamps)
        for _, wp in ipairs(createdWins) do addBP(wp) end
        -- Cầu thang thoát hiểm sắt zic-zac cho các khối gạch đỏ Manhattan!
        if wallCol == brick then
            local fex = frontX + facingSign * 0.9
            for fl = 1, math.min(6, math.floor((h - 10) / 8)) do
                local fy = 9.0 + fl * 7.8
                addBP(Kit.box(m, V(1.6, 0.30, math.min(7.5, d * 0.45)), F(fex, fy, cz - d * 0.14), darkSteel, steel))
                addBP(Kit.box(m, V(0.22, 1.3, math.min(7.5, d * 0.45)), F(fex + facingSign * 0.75, fy + 0.75, cz - d * 0.14), darkSteel, steel))
                local dirS = if fl % 2 == 0 then 1 else -1
                addBP(Kit.box(m, V(0.30, 0.30, 8.8), F(fex + facingSign * 0.35, fy + 3.8, cz - d * 0.14) * A(dirS * 0.70, 0, 0), darkSteel, steel))
            end
        end
        -- Mặt tiền tầng trệt cửa hàng + mái hiên + bảng phố xanh Subway
        addBP(Kit.box(m, V(0.7, 3.4, d * 0.86), F(frontX, 2.1, cz), darkSteel))
        addBP(Kit.box(m, V(2.0, 0.42, d * 0.62), F(frontX + facingSign * 0.95, 3.9, cz), if facingSign > 0 then rgb("8f2929") else rgb("1e5178")))
        addBP(Kit.box(m, V(0.5, 2.5, math.min(6.0, d * 0.38)), F(frontX + facingSign * 0.18, 1.5, cz), warmWin, glow))

        if hasSubway then
            local sx = frontX + facingSign * 3.0
            local sz = cz + d * 0.32
            Kit.box(m, V(2.6, 2.0, 5.4), F(sx, 1.0, sz), subwayGreen, steel)
            Kit.box(m, V(2.0, 1.5, 4.2), F(sx, 0.85, sz), rgb("10151c"))
            Kit.box(m, V(0.35, 3.0, 0.35), F(sx + facingSign * 1.1, 1.5, sz - 2.4), subwayGreen)
            Kit.box(m, V(0.85, 0.85, 0.85), F(sx + facingSign * 1.1, 3.2, sz - 2.4), rgb("4eff9a"), glow, "Ball")
        end

        local matClass = if wallCol == brick then "NYCBrick" elseif wallCol == glass then "GlassCurtain" else "ReinforcedConcrete"
        streetBuildingHandles[id] = {
            id = id, model = m, collider = hull, parts = bParts, baseCFrames = bBase,
            collapsed = false, blocksRoadEdge = blocksRoadEdge or "NY_E_CentralMid",
            cx = cx, cz = cz, sx = w, sy = h, sz = d, matClass = matClass,
        }
        table.insert(destructibles, { id = id, kind = "building", x = cx, y = h * 0.5, z = cz, sx = w, sy = h, sz = d, parts = bParts })
    end

    if not real then
    -- 11 khối cao ốc Manhattan so le khớp 1:1 CityArenaContract070.get("NewYork").buildings!
    buildManhattanBlock("NY_Blk_SouthW",    -62,  136, 44, 72, 32, brick,      1, true,  true,  "NY_E_SouthSW")
    buildManhattanBlock("NY_Blk_SouthE",     62,  136, 44, 84, 32, limestone, -1, true,  false, "NY_E_SouthSE")
    buildManhattanBlock("NY_Blk_EastDrop",   58,   31, 36, 80, 34, glass,     -1, false, true,  "NY_E_CentralMid")
    buildManhattanBlock("NY_Blk_WestDrop",  -58,   42, 36, 64, 18, brick,      1, true,  false, "NY_E_CentralMid")
    buildManhattanBlock("NY_Blk_WestStag",  -58,  -24, 36, 88, 36, limestone,  1, true,  false, "NY_E_CentralStag")
    buildManhattanBlock("NY_Blk_EastNorth",  58,  -82, 36, 96, 32, glass,     -1, false, false, "NY_E_CentralNorth")
    buildManhattanBlock("NY_Blk_WestNorth", -58,  -82, 36, 76, 32, brick,      1, true,  false, "NY_E_CentralNorth")
    buildManhattanBlock("NY_Blk_LoopW1",   -134,   18, 30, 76, 54, brick,      1, true,  false, "NY_E_WestMid")
    buildManhattanBlock("NY_Blk_LoopW2",   -134,  -72, 30, 88, 46, limestone,  1, false, false, "NY_E_WestNorth")
    buildManhattanBlock("NY_Blk_LoopE1",    134,   20, 30, 92, 54, glass,     -1, false, false, "NY_E_EastMid")
    buildManhattanBlock("NY_Blk_LoopE2",    134,  -72, 30, 100,46, rgb("32465c"), -1, false, false, "NY_E_EastNorth")

    -- CÔNG VIÊN NHỎ MANHATTAN (NY_PocketPark_West tại X=-60, Z=+14 — thoáng lối vòng, có đài phun nước, cây xanh & đèn ấm!)
    local parkModel = Instance.new("Model")
    parkModel.Name = "NY_PocketPark_West"
    parkModel.Parent = streetFolder
    Kit.box(parkModel, V(38, 0.24, 32), F(-60, 0.12, 14), rgb("5c6266"), concrete)
    Kit.box(parkModel, V(32, 0.28, 26), F(-60, 0.16, 14), rgb("295432"), Enum.Material.Grass)
    -- Đường lát đá chữ thập xuyên công viên (cho robot lách vòng mượt qua (-60, 18)!)
    Kit.box(parkModel, V(38, 0.30, 12), F(-60, 0.18, 16), rgb("7c7870"), concrete)
    Kit.box(parkModel, V(10, 0.30, 32), F(-60, 0.18, 14), rgb("7c7870"), concrete)
    -- Đài phun nước tròn phát sáng nhẹ ở góc Tây-Nam công viên + cây xanh & ghế đá dọc viền
    Kit.box(parkModel, V(0.9, 6.2, 6.2), F(-70, 0.55, 6) * A(0, 0, math.pi / 2), limestone, concrete, "Tube")
    Kit.box(parkModel, V(0.4, 4.8, 4.8), F(-70, 0.95, 6) * A(0, 0, math.pi / 2), cyan, glow, "Tube")
    for _, pt in ipairs({ { -74, 24 }, { -46, 25 }, { -74, 3 }, { -46, 4 } }) do
        Kit.addOrganicTree(parkModel, pt[1], 0.3, pt[2], 9.2, rgb("21572e"), rgb("327542"))
        table.insert(blackoutLamps, Kit.box(parkModel, V(0.45, 5.2, 0.45), F(pt[1] + 2.5, 2.6, pt[2]), darkSteel, steel))
        table.insert(blackoutLamps, Kit.box(parkModel, V(0.85, 0.85, 0.85), F(pt[1] + 2.5, 5.4, pt[2]), warmWin, glow, "Ball"))
    end

    -- TAXI VÀNG, XE BUÝT, TRỤ CỨU HỎA & CỘT ĐÈN NGAY DƯỚI CHÂN ROBOT TẠI ĐIỂM ĐÁP (0, 0, 47)!
    local nyDropProps = Instance.new("Folder")
    nyDropProps.Name = "NY_DropZoneProps"
    nyDropProps.Parent = streetFolder
    local nyCars = {
        { x = -29, z = 45, len = 2.4, h = 1.6, d = 5.0, col = yellow, top = yellow },
        { x =  29, z = 43, len = 2.4, h = 1.6, d = 5.0, col = yellow, top = yellow },
        { x =  30, z = 31, len = 3.0, h = 3.2, d = 11.2, col = white, top = busBlue },
        { x = -28, z = 36, len = 2.4, h = 1.5, d = 4.9, col = rgb("1e2c3e"), top = white }, -- NYPD
        { x = -29, z = -18, len = 2.4, h = 1.6, d = 5.0, col = yellow, top = yellow },
        { x =  29, z = -22, len = 2.4, h = 1.5, d = 4.9, col = rgb("4e5d6c"), top = rgb("2d3742") },
    }
    for ci, dc in ipairs(nyCars) do
        local cp: { Part } = {}
        table.insert(cp, Kit.box(nyDropProps, V(dc.len, dc.h, dc.d), F(dc.x, dc.h * 0.5 + 0.1, dc.z), dc.col, steel))
        table.insert(cp, Kit.box(nyDropProps, V(dc.len * 0.85, dc.h * 0.45, dc.d * 0.55), F(dc.x, dc.h * 1.12, dc.z), dc.top, steel))
        table.insert(cp, Kit.box(nyDropProps, V(dc.len * 0.72, 0.35, 0.3), F(dc.x, dc.h * 0.55, dc.z - dc.d * 0.5), warmWin, glow))
        table.insert(destructibles, { id = "NY_DropCar_" .. ci, kind = "vehicle", x = dc.x, y = dc.h * 0.5, z = dc.z, sx = dc.len, sy = dc.h, sz = dc.d, parts = cp })
    end
    for _, sl in ipairs({ { -35, 48 }, { 35, 48 }, { -35, 34 }, { 35, 34 }, { -35, -18 }, { 35, -18 }, { -35, -72 }, { 35, -72 } }) do
        local lp: { Part } = {}
        local dirIn = if sl[1] < 0 then 1 else -1
        table.insert(lp, Kit.box(nyDropProps, V(0.5, 9.0, 0.5), F(sl[1], 4.5, sl[2]), darkSteel, steel))
        table.insert(lp, Kit.box(nyDropProps, V(2.6, 0.35, 0.35), F(sl[1] + dirIn * 1.2, 8.8, sl[2]), darkSteel, steel))
        table.insert(lp, Kit.box(nyDropProps, V(1.2, 0.4, 0.7), F(sl[1] + dirIn * 2.2, 8.55, sl[2]), warmWin, glow))
        table.insert(blackoutLamps, lp[3])
        table.insert(destructibles, { id = string.format("NY_Lamp_%d_%d", sl[1], sl[2]), kind = "lamp", x = sl[1], y = 4.5, z = sl[2], sx = 2.6, sy = 9.0, sz = 0.8, parts = lp })
    end
    -- Trụ nước cứu hỏa đỏ NYC, quầy báo vỉa hè (tầm dưới gối 3.6u) & lỗ thông hơi bốc khói ngay góc điểm đáp
    Kit.box(nyDropProps, V(0.7, 1.3, 0.7), F(-36, 0.8, 42), fireRed, steel, "Tube")
    Kit.box(nyDropProps, V(0.7, 1.3, 0.7), F( 36, 0.8, -14), fireRed, steel, "Tube")
    Kit.box(nyDropProps, V(2.8, 3.4, 5.2), F(36.2, 1.7, 39), subwayGreen, steel) -- Quầy báo NYC dưới gối
    Kit.box(nyDropProps, V(0.35, 1.6, 3.8), F(34.7, 1.9, 39), warmWin, glow)
    Kit.box(nyDropProps, V(2.2, 0.14, 2.2), F(-32, 0.12, 26), darkSteel, steel) -- Lưới hầm hơi nước Manhattan

    -- PHẦN 5 BỔ SUNG ĐẶC TRƯNG MANHATTAN:
    -- (A) Giàn giáo vỉa hè Local Law 11 xanh lá dọc mặt tiền khối NY_Blk_WestStag (X=-38.2, Z=-24)
    local scaffModel = Instance.new("Model")
    scaffModel.Name = "NY_LocalLaw11_Scaffolding"
    scaffModel.Parent = streetFolder
    Kit.box(scaffModel, V(3.8, 1.6, 34), F(-38.0, 5.4, -24), rgb("1f5434"), Enum.Material.Wood)
    Kit.box(scaffModel, V(4.0, 0.35, 34.4), F(-38.0, 4.5, -24), darkSteel, steel)
    for scZ = -39, -9, 6 do
        Kit.box(scaffModel, V(0.35, 4.5, 0.35), F(-36.4, 2.25, scZ), darkSteel, steel)
        Kit.box(scaffModel, V(0.35, 4.5, 0.35), F(-39.4, 2.25, scZ), darkSteel, steel)
        table.insert(blackoutLamps, Kit.box(scaffModel, V(0.6, 0.25, 0.6), F(-38.0, 4.2, scZ), warmWin, glow))
    end

    -- (B) Biển quảng cáo Midtown khung thép có thể chớp tắt / rơi (gắn trên NY_Blk_EastDrop & NY_Blk_WestNorth)
    local bbFolder = Instance.new("Model")
    bbFolder.Name = "NY_MidtownBillboards"
    bbFolder.Parent = streetFolder
    local bb1Parts: { Part } = {}
    table.insert(bb1Parts, Kit.box(bbFolder, V(0.6, 12, 20), F(39.4, 22, 31), darkSteel, steel))
    table.insert(bb1Parts, Kit.box(bbFolder, V(0.45, 10.6, 18.4), F(39.0, 22, 31), cyan, glow))
    table.insert(blackoutLamps, bb1Parts[2])
    table.insert(destructibles, { id = "NY_Billboard_EastDrop", kind = "billboard", x = 39.4, y = 22, z = 31, sx = 1.2, sy = 12, sz = 20, parts = bb1Parts })
    local bb2Parts: { Part } = {}
    table.insert(bb2Parts, Kit.box(bbFolder, V(0.6, 11, 18), F(-39.4, 24, -82), darkSteel, steel))
    table.insert(bb2Parts, Kit.box(bbFolder, V(0.45, 9.6, 16.4), F(-39.0, 24, -82), yellow, glow))
    table.insert(blackoutLamps, bb2Parts[2])
    table.insert(destructibles, { id = "NY_Billboard_WestNorth", kind = "billboard", x = -39.4, y = 24, z = -82, sx = 1.2, sy = 11, sz = 18, parts = bb2Parts })

    -- (C) Khối nhà gạch tầm vai robot (26u — tầng giữa trong phân cấp 3 tầng chiều cao: >64u / 26u / <5u)
    local loftModel = Instance.new("Model")
    loftModel.Name = "NY_BrownstoneLoft_MidScale"
    loftModel.Parent = streetFolder
    Kit.box(loftModel, V(26, 26, 22), F(134, 13, 66), brick, concrete)
    Kit.box(loftModel, V(27, 1.4, 23), F(134, 26.7, 66), limestone, concrete)
    for lfl = 1, 3 do
        table.insert(blackoutLamps, Kit.box(loftModel, V(0.4, 2.2, 16), F(120.8, 5 + lfl * 6.0, 66), warmWin, glow))
    end

    end
    -- -------------------------------------------------------------------------
    -- 3. B07 ĐẦY ĐỦ 4 LOẠI PHƯƠNG TIỆN (TAXI VÀNG, XE BUÝT, CỨU THƯƠNG, CỨU HỎA) + ĐÈN GIAO THÔNG
    -- -------------------------------------------------------------------------
    local emergLights: { Part } = {}
    if not real then
    for _, s in ipairs({ -1, 1 }) do
        for _, gz in ipairs({ 49, 115 }) do
            box(s * 73, 4.4, gz, 0.7, 8.8, 0.7, darkSteel, false, steel)
            box(s * 69, 8.2, gz, 8.0, 0.6, 0.6, darkSteel, false, steel)
            box(s * 66, 7.6, gz, 1.1, 2.2, 0.9, yellow)
            box(s * 66, 8.1, gz - 0.5, 0.6, 0.6, 0.25, red, true)
            box(s * 66, 7.2, gz - 0.5, 0.6, 0.6, 0.25, rgb("42ff8a"), true)
            table.insert(blackoutLamps, box(s * 71, 8.9, gz, 1.8, 0.45, 0.9, warmWin, true))
        end
        -- Xe buýt NYC & Taxi vàng
        box(s * 66, 1.8, 22, 3.2, 3.2, 11.8, white, false, steel)
        box(s * 66, 1.2, 22, 3.3, 1.1, 11.6, busBlue, false, steel)
        box(s * 68, 1.0, 128, 2.4, 1.8, 5.2, yellow, false, steel)
        box(s * 68, 2.0, 128, 1.4, 0.5, 0.6, warmWin, true)
    end
    -- Xe buýt, Taxi góc phố + Xe cứu thương (trắng/đỏ) + Xe cứu hỏa (đỏ có thang trắng) tại giao lộ sơ tán!
    box(-64, 1.8, 44, 3.4, 3.4, 12.2, white, false, steel)
    box(-64, 1.2, 44, 3.5, 1.1, 12.0, busBlue, false, steel)
    box(64, 1.0, 56, 2.6, 1.9, 5.4, yellow, false, steel)
    -- Xe cứu thương (bên Tây-Nam giao lộ X=-58, Z=106)
    box(-58, 1.5, 106, 2.8, 2.6, 6.8, white, false, steel)
    box(-58, 1.4, 106, 2.9, 0.6, 6.6, fireRed, false, steel)
    table.insert(emergLights, box(-58, 3.0, 103.8, 1.6, 0.45, 0.5, red, true))
    table.insert(emergLights, box(-58, 3.0, 104.5, 1.6, 0.45, 0.5, cyan, true))
    -- Xe cứu hỏa FDNY có thang rút (bên Đông giao lộ X=+60, Z=104)
    box(60, 1.8, 104, 3.2, 3.2, 10.6, fireRed, false, steel)
    box(60, 3.7, 105.5, 1.6, 0.6, 8.2, white, false, steel)
    table.insert(emergLights, box(60, 3.6, 99.6, 2.0, 0.5, 0.6, red, true))
    end
    -- B10 Dấu vết sau trận chiến (mặc định ẩn ở pre_alert/evacuation, hiện rõ ở post_battle!)
    local postBattleProps: { Part } = {}
    for _, dp in ipairs({ { -26, 0.6, 58, 6, 1.2, 4 }, { 34, 0.8, 66, 5, 1.6, 5 }, { -42, 0.5, 98, 7, 1.0, 4 }, { 18, 0.6, 40, 5, 1.2, 6 } }) do
        local rubble = box(dp[1], dp[2], dp[3], dp[4], dp[5], dp[6], rgb("3c3f45"), false, concrete, A(0.1, 0.4, -0.1))
        rubble.Transparency = 1
        table.insert(postBattleProps, rubble)
    end

    box(0, 0.14, 148, 28, 0.25, 22, darkSteel, false, steel)
    box(0, 0.18, 148, 30, 0.12, 1.2, cyan, true)

    -- -------------------------------------------------------------------------
    -- 4. B02 ONE WORLD TRADE CENTER & B03 CẦU BROOKLYN (ĐÚNG ĐỊA LÝ BỜ ĐÔNG)
    -- -------------------------------------------------------------------------
    local landmarks = Instance.new("Model")
    landmarks.Name = "NYC_Landmarks"
    landmarks.Parent = root

    if not real then
    Kit.box(landmarks, V(340, 6.2, 220), F(18, -2.6, -385), rgb("3a4048"), concrete)
    for kx = -130, 160, 32 do
        Kit.box(landmarks, V(16, 1.0, 1.4), F(kx, 1.2, -276), warmWin, glow)
    end

    local owX, owZ = -18, -360
    Kit.box(landmarks, V(42, 36, 42), F(owX, 18, owZ), rgb("283e54"), steel)
    for lv = 0, 3 do
        local w = 39 - lv * 3.8
        local h = 30
        local y = 51 + lv * 29
        Kit.box(landmarks, V(w, h, w), F(owX, y, owZ), glassBright, steel)
        Kit.box(landmarks, V(w - 1.5, h - 1, w - 1.5), F(owX, y, owZ) * A(0, math.pi / 4, 0), glass, steel)
        Kit.box(landmarks, V(w + 0.6, 1.2, w + 0.6), F(owX, y + 8, owZ), white, glow)
    end
    Kit.box(landmarks, V(24, 6.5, 24), F(owX, 156, owZ), white, glow)
    Kit.box(landmarks, V(11, 9, 11), F(owX, 163, owZ), rgb("9ab3c7"), steel)
    Kit.box(landmarks, V(2.4, 36, 2.4), F(owX, 184, owZ), white, glow)
    Kit.box(landmarks, V(3.6, 3.6, 3.6), F(owX, 203, owZ), red, glow, "Ball")

    for idx, ft in ipairs({
        { -168, -356, 38, 108, 36, rgb("2d4257") },
        { -118, -372, 40, 128, 36, rgb("324d69") },
        { -68,  -378, 36, 118, 34, rgb("3a5269") },
        { 46,   -370, 38, 138, 36, rgb("3a5670") },
        { 104,  -356, 36, 122, 34, rgb("2b3e52") },
        { 156,  -342, 38, 104, 36, rgb("424b57") },
        { -142, -432, 42, 146, 38, rgb("273a4d") },
        { -78,  -440, 40, 136, 38, rgb("2f455c") },
        { 24,   -438, 42, 152, 38, rgb("334c66") },
        { 92,   -432, 40, 138, 38, rgb("2c4054") },
        { 154,  -424, 42, 120, 38, rgb("344659") },
    }) do
        Kit.box(landmarks, V(ft[3], ft[4], ft[5]), F(ft[1], ft[4] * 0.5, ft[2]), ft[6], steel)
        Kit.box(landmarks, V(ft[3] * 0.72, ft[4] * 0.16, ft[5] * 0.72), F(ft[1], ft[4] * 1.08, ft[2]), darkSteel, steel)
        Kit.addVariedWindows(landmarks, ft[1], 8, ft[2], ft[3], ft[4] - 12, ft[5], "Z", 1, idx * 23 + 9, warmWin, glassBright)
    end
    end
    -- Cầu Brooklyn bên bờ Đông (East River, X = +215..+390, Z = -75)
    local brZ = -75
    Kit.box(landmarks, V(220, 4.5, 22), F(300, 22, brZ), darkSteel, steel)
    Kit.box(landmarks, V(220, 1.0, 1.2), F(300, 25, brZ - 10), warmWin, glow)
    for _, tx in ipairs({ 242, 358 }) do
        Kit.box(landmarks, V(14, 78, 6.5), F(tx, 34, brZ - 9), limestone, concrete)
        Kit.box(landmarks, V(14, 78, 6.5), F(tx, 34, brZ + 9), limestone, concrete)
        Kit.box(landmarks, V(14, 78, 5.5), F(tx, 34, brZ), limestone, concrete)
        Kit.box(landmarks, V(16, 12, 26), F(tx, 68, brZ), limestone, concrete)
        Kit.box(landmarks, V(12, 2.0, 24), F(tx, 75, brZ), warmWin, glow)
        for _, dirS in ipairs({ -1, 1 }) do
            Kit.box(landmarks, V(54, 1.1, 1.1), F(tx + dirS * 26, 46, brZ - 9) * A(0, 0, -dirS * 0.72), rgb("8fa0b0"), steel)
            Kit.box(landmarks, V(54, 1.1, 1.1), F(tx + dirS * 26, 46, brZ + 9) * A(0, 0, -dirS * 0.72), rgb("8fa0b0"), steel)
            Kit.box(landmarks, V(38, 0.8, 0.8), F(tx + dirS * 16, 40, brZ - 9) * A(0, 0, -dirS * 0.96), rgb("8fa0b0"), steel)
        end
    end

    -- -------------------------------------------------------------------------
    -- 5. THÀNH PHẦN GAMEPLAY & MARKER CHO CLAUDE
    -- -------------------------------------------------------------------------
    local pins = Kit.buildPylons(root, amber, "■ TRỤ CẢN / PYLON +75")
    local cart = Kit.buildConvoy(root, "■ ĐOÀN XE / CONVOY →")
    local floods: { Part } = {}
    for _, s in ipairs({ -1, 1 }) do
        local fl = box(s * 110, 1, -45, 76, 2, 210, rgb("169fc3"), false, Enum.Material.SmoothPlastic)
        fl.Transparency = 1
        table.insert(floods, fl)
    end
    local evac = Kit.ring(root, cyan, 18)
    local pump = Kit.ring(root, cyan, 17)
    local alert = Kit.ring(root, amber, 23)
    local acid = Kit.ring(root, rgb("c1ff37"), 23)
    local tele = Kit.ring(root, rgb("ff334f"), 1)
    local inner = Kit.ring(root, amber, 1)

    local markerFolder = Instance.new("Folder")
    markerFolder.Name = "WorldMarkers"
    markerFolder.Parent = root
    for _, mk in ipairs(Meta.get("NewYork").markers) do
        Kit.addMarker(markerFolder, mk.name, mk.x, mk.y, mk.z, mk.dirX, mk.dirY, mk.dirZ)
    end

    if qaMode then
        Kit.buildDarkRobotProxy(root, -10, 0, 74, -0.06)
        cart.setPos(26, 2.0, 90)
    end

    local phase: CityPhase = "evacuation"
    local last = -1

    local function setCityPhase(newPhase: CityPhase, lite: boolean)
        phase = newPhase
        for _, rp in ipairs(postBattleProps) do
            rp.Transparency = if newPhase == "post_battle" then 0 else 1
        end
        for _, el in ipairs(emergLights) do
            el.Transparency = if newPhase == "pre_alert" then 0.85 else 0
        end
        WorldNewYork.applyLighting(false, lite, newPhase)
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
                p.CFrame = F(bcf.Position.X, dropY, bcf.Position.Z) * A(0.16, idx * 0.13, 0.14)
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
                materialClass = bh.matClass,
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
        for _, p in ipairs(blackoutLamps) do p.Transparency = 0 end
        for id in pairs(streetBuildingHandles) do
            setBuildingState(id, 0, false)
        end
        occlusion:reset()
        cart.setPos(-40, 2.0, 90)
        setCityPhase("evacuation", false)
    end

    local function update(s: any?, lite: boolean, now: number?)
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
        for _, p in ipairs(blackoutLamps) do p.Transparency = if darkNow then 0.85 else 0 end
        WorldNewYork.applyLighting(darkNow, lite, phase)
        cart.setPos(s.cart or -40, 2.0, 90)
        Kit.placeRing(evac, s.rescue and s.rescue.x or 0, s.rescue and s.rescue.z or 0, if (s.saved or 0) < 3 then 2.1 else -40)
        Kit.placeRing(pump, -87, 95, if s.branch == "Pump" then 0.22 else -30)
        Kit.placeRing(alert, 80, -85, if (s.crisis or 0) > t then 2.1 else -30)
        local h = s.hazard
        Kit.placeRing(acid, if h then h.x else 0, if h then h.z else 0, if h and (h.expire or 0) > t then 2.13 else -30)
    end

    -- M09 Upgrade: Times Square original billboards, rooftop water towers, iron fire escapes, pocket park & burst water main
    local nyDetail080 = Instance.new("Folder")
    nyDetail080.Name = "NewYork080_MidtownAndStreetDetails"
    nyDetail080.Parent = if real then nil else root -- made for the walls of the street blocks above
    -- Original Times Square multi-tier LED towers (TITAN SYNC brand only)
    for i = 1, 4 do
        local sx = if i <= 2 then -54 else 54
        local sz = if i % 2 == 1 then -36 else 36
        Kit.box(nyDetail080, V(1.2, 16, 14), F(sx, 26, sz), if i % 2 == 1 then cyan else amber, glow)
        -- Rooftop cedar water tower + iron frame
        Kit.box(nyDetail080, V(6.5, 8.5, 6.5), F(sx + (if sx < 0 then -12 else 12), 54, sz), woodTank, Enum.Material.WoodPlanks)
        -- Zig-zag iron fire escapes on brick flank
        for fl = 1, 4 do
            Kit.box(nyDetail080, V(1.6, 0.4, 7.5), F(sx + (if sx < 0 then 2.2 else -2.2), 6 + fl * 5.2, sz), darkSteel, steel)
        end
    end
    -- Pocket Park greenery & kiosks
    Kit.box(nyDetail080, V(22, 0.5, 18), F(-76, 0.35, 82), rgb("3a6e44"), Enum.Material.Grass)
    Kit.box(nyDetail080, V(5, 3.8, 3.5), F(-68, 2.2, 74), subwayGreen, steel)
    -- Burst water main emitter marker (toggleable during combat shock)
    local burstWaterPart = Kit.box(nyDetail080, V(4, 14, 4), F(18, 7, -14), cyan, Enum.Material.Water, nil, 0.85, false)
    burstWaterPart.Transparency = 1
    local function triggerWaterMainBurst(active: boolean)
        burstWaterPart.Transparency = if active then 0.28 else 1
    end
    if root.SetAttribute then
        root:SetAttribute("NewYork080Upgraded", true)
    end

    WorldNewYork.applyLighting(false, false, phase)
    return {
        root = root,
        update = update,
        reset = resetForRematch,
        setCityPhase = setCityPhase,
        triggerWaterMainBurst = triggerWaterMainBurst,
        destructibles = destructibles,
        life = life,
        buildings = streetBuildingHandles,
        setBuildingState = setBuildingState,
        attachCombatAdapter = attachCombatAdapter,
        occlusion = occlusion,
    }
end

return WorldNewYork
