--!strict
-- MAP 2: NEW YORK — LAST EVACUATION (B01–B10)
-- Lower Manhattan & Financial District: One WTC trọn đỉnh, Cầu Brooklyn đúng bờ Đông East River,
-- 4 phong cách kiến trúc, lối Subway/biển báo/bốt kỹ thuật, đủ 4 loại xe (taxi, xe buýt, cứu thương, cứu hỏa),
-- 3 trạng thái thành phố (pre_alert / evacuation / post_battle) & qua đủ 6 kiểm tra không gian (quay 90°/180°, vung tay 24u, camera, đoàn xe, tầm nhìn Boss).
local Kit = require(script.Parent.WorldKit)
local Dress = require(script.Parent.CityDress) :: any
local Meta = require(script.Parent.WorldMeta)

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
    -- 2. B04 & B06 CÁC BLOCK CAO TẦNG ĐA PHONG CÁCH + LỐI SUBWAY, BIỂN BÁO, BỐT KỸ THUẬT
    -- -------------------------------------------------------------------------
    local blackoutLamps: { Part } = {}
    local destructibles: { { id: string, kind: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, parts: { Part } } } = {}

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
        hasSubway: boolean
    )
        local m = Instance.new("Model")
        m.Name = "Manhattan_Building"
        m.Parent = root
        local bParts: { Part } = {}
        Kit.box(m, V(w + 8, 0.6, d + 8), F(cx, 0.3, cz), sidewalk, concrete)
        table.insert(bParts, Kit.box(m, V(w, h, d), F(cx, h * 0.5, cz), wallCol, concrete, nil, nil, true))
        local setH = h * 0.28
        table.insert(bParts, Kit.box(m, V(w * 0.74, setH, d * 0.74), F(cx, h + setH * 0.5, cz), rgb("4c5664"), steel))
        table.insert(bParts, Kit.box(m, V(w * 0.42, setH * 0.6, d * 0.42), F(cx, h + setH + setH * 0.3, cz), darkSteel))
        if hasTank then
            -- Tháp nước gỗ đặc trưng mái nhà NYC trên khung chân thép + mái nón
            local tx, ty, tz = cx + facingSign * 8, h + setH, cz - 6
            table.insert(bParts, Kit.box(m, V(3.6, 3.0, 3.6), F(tx, ty + 1.5, tz), darkSteel, steel))
            table.insert(bParts, Kit.box(m, V(4.8, 4.6, 4.6), F(tx, ty + 4.8, tz) * A(0, 0, math.pi / 2), woodTank, Enum.Material.Wood, "Tube"))
            table.insert(bParts, Kit.box(m, V(5.2, 1.8, 5.2), F(tx, ty + 7.6, tz), darkSteel, steel, "Ball"))
        end
        -- Dàn máy lạnh HVAC & hộp kỹ thuật thang máy trên mái
        table.insert(bParts, Kit.box(m, V(6.5, 3.0, 5.0), F(cx - facingSign * 8, h + setH + 1.5, cz + 8), rgb("434e5c"), steel))

        local frontX = cx + facingSign * (w * 0.5 + 0.3)
        -- Cửa sổ văn phòng ngẫu nhiên nhiều ô (LOẠI BỎ hoàn toàn thanh ngang phát sáng đồng đều!)
        local winSeed = math.abs(math.floor(cx * 3 + cz * 7))
        local createdWins = Kit.addVariedWindows(m, cx, 6.5, cz, w, h - 8, d, "X", facingSign, winSeed, warmWin, glassBright, blackoutLamps)
        for _, wp in ipairs(createdWins) do
            table.insert(bParts, wp)
        end
        -- Cầu thang thoát hiểm sắt zic-zac đặc trưng New York cho các tòa gạch đỏ!
        if wallCol == brick then
            local fex = frontX + facingSign * 0.95
            for fl = 1, math.min(7, math.floor((h - 10) / 8)) do
                local fy = 9.5 + fl * 7.8
                table.insert(bParts, Kit.box(m, V(1.8, 0.32, 8.0), F(fex, fy, cz - d * 0.16), darkSteel, steel))
                table.insert(bParts, Kit.box(m, V(0.22, 1.4, 8.0), F(fex + facingSign * 0.8, fy + 0.8, cz - d * 0.16), darkSteel, steel))
                local dirS = if fl % 2 == 0 then 1 else -1
                table.insert(bParts, Kit.box(m, V(0.32, 0.32, 9.8), F(fex + facingSign * 0.35, fy + 3.9, cz - d * 0.16) * A(dirS * 0.72, 0, 0), darkSteel, steel))
            end
        end
        -- Mặt tiền trệt: cửa hàng + mái hiên gọn 2.4u + cửa giao hàng + bốt kỹ thuật vỉa hè
        Kit.box(m, V(0.8, 3.4, d * 0.88), F(frontX, 2.1, cz), darkSteel)
        Kit.box(m, V(2.4, 0.45, d * 0.62), F(frontX + facingSign * 1.1, 4.0, cz), if facingSign > 0 then rgb("8f2929") else rgb("1e5178"))
        Kit.box(m, V(0.6, 2.6, 4.8), F(frontX + facingSign * 0.2, 1.5, cz + d * 0.28), warmWin, glow)
        -- Bốt kỹ thuật & biển báo đường phố (cách vỉa hè 3 studs, không cản robot)
        Kit.box(m, V(1.6, 2.6, 2.2), F(frontX + facingSign * 3.0, 1.3, cz + d * 0.34), rgb("45505c"), steel)
        Kit.box(m, V(0.3, 4.6, 0.3), F(frontX + facingSign * 3.8, 2.3, cz + d * 0.42), darkSteel, steel)
        Kit.box(m, V(0.4, 1.2, 2.8), F(frontX + facingSign * 3.8, 4.4, cz + d * 0.42), subwayGreen, steel)

        if hasSubway then
            local sx = frontX + facingSign * 4.6
            local sz = cz - d * 0.36
            Kit.box(m, V(3.2, 2.2, 6.4), F(sx, 1.1, sz), subwayGreen, steel)
            Kit.box(m, V(2.4, 1.6, 4.8), F(sx, 0.9, sz), rgb("10151c"))
            Kit.box(m, V(0.4, 3.2, 0.4), F(sx + facingSign * 1.4, 1.6, sz - 3.0), subwayGreen)
            Kit.box(m, V(0.95, 0.95, 0.95), F(sx + facingSign * 1.4, 3.4, sz - 3.0), rgb("4eff9a"), glow, "Ball")
        end
        table.insert(destructibles, { id = id, kind = "building", x = cx, y = h * 0.5, z = cz, sx = w, sy = h, sz = d, parts = bParts })
    end

    if not real then
    buildManhattanBlock("NY_Block_SW", -106, 142, 56, 78, 42, brick, 1, true, true)
    buildManhattanBlock("NY_Block_SW2", -156, 146, 36, 98, 48, limestone, 1, false, false)
    buildManhattanBlock("NY_Block_SE", 106, 142, 56, 92, 42, limestone, -1, true, false)
    buildManhattanBlock("NY_Block_SE2", 158, 146, 40, 114, 46, glass, -1, false, false)
    buildManhattanBlock("NY_Block_NW", -110, 16, 62, 102, 56, limestone, 1, true, false)
    buildManhattanBlock("NY_Block_NE", 110, 16, 62, 118, 56, glass, -1, false, true)
    buildManhattanBlock("NY_Block_W3", -174, 18, 42, 86, 52, brick, 1, true, false)
    buildManhattanBlock("NY_Block_E3", 174, 18, 44, 134, 52, rgb("32465c"), -1, false, false)
    buildManhattanBlock("NY_Block_E4", 162, -78, 46, 106, 54, limestone, -1, true, false)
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

    local function resetForRematch()
        last = -1
        if life then life:reset() end
        for _, p in ipairs(pins) do p.Parent = root end
        for _, p in ipairs(floods) do p.Transparency = 1 end
        for _, p in ipairs(blackoutLamps) do p.Transparency = 0 end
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

    WorldNewYork.applyLighting(false, false, phase)
    return {
        root = root,
        update = update,
        reset = resetForRematch,
        setCityPhase = setCityPhase,
        destructibles = destructibles,
        life = life,
    }
end

return WorldNewYork
