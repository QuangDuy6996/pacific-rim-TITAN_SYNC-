--!strict
-- MAP 2: NEW YORK • HỘ TỐNG QUA LOWER MANHATTAN
-- Định hướng địa lý thật: Trục phố Nam->Bắc (-Z) hướng thẳng One World Trade Center (Tây-Bắc),
-- sông Hudson mở rộng phía Tây (trái X<-145), East River & Cầu Brooklyn đặt đúng bờ Đông (phải X>+220).
-- Giao lộ hở sườn rộng Z=[48..116], lòng đường X=[-76..+76] bảo đảm 3 bài thử: quay 90°, lùi sát tường, vung tay 24 studs.
local Kit = require(script.Parent.WorldKit)
local Meta = require(script.Parent.WorldMeta)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local concrete = Kit.mat.concrete
local slate = Kit.mat.slate

local WorldNewYork = {}

function WorldNewYork.applyLighting(blackout: boolean, lite: boolean)
    local L = game:GetService("Lighting")
    -- Chạng vạng đô thị Lower Manhattan: ánh hoàng hôn xiên hắt lên mặt kính One WTC & phố cao ốc
    L.ClockTime = 17.75
    L.Brightness = if blackout then 0.85 else 2.35
    L.EnvironmentDiffuseScale = 0.62
    L.EnvironmentSpecularScale = 0.70
    L.Ambient = rgb("746b75")
    L.OutdoorAmbient = rgb("a68d7a")
    L.FogColor = rgb("5c525e")
    L.FogStart = 180
    L.FogEnd = if blackout then 480 elseif lite then 920 else 840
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
    -- 1. SÔNG HUDSON (TÂY X<-145), SÔNG EAST RIVER (ĐÔNG X>+175) & MẶT PHỐ MANHATTAN
    -- -------------------------------------------------------------------------
    local rivers = Kit.box(root, V(2200, 4, 1800), F(0, -4.8, -80), rgb("12344a"), Enum.Material.SmoothPlastic)
    rivers.Reflectance = 0.28
    -- Đảo bờ sông & đại lộ Lower Manhattan (đủ biên [-138..138] x [-147..147] + bến phía Nam)
    box(0, -1.5, 8, 304, 3, 336, asphalt, false, slate)
    -- Vạch phân làn kép vàng đặc trưng đại lộ NYC & vạch sang đường trắng tại giao lộ hở sườn Z=48..116
    box(-1.2, 0.04, 10, 0.6, 0.05, 310, yellow, true)
    box(1.2, 0.04, 10, 0.6, 0.05, 310, yellow, true)
    -- Phố cắt ngang hở sườn (Đông-Tây dọc Z=82) giúp người chơi thấy rủi ro từ 2 sườn!
    box(0, 0.02, 82, 302, 0.05, 58, rgb("22272f"), false, slate)
    for cx = -56, 56, 8 do
        box(cx, 0.06, 54, 4.2, 0.05, 5.5, white)
        box(cx, 0.06, 110, 4.2, 0.05, 5.5, white)
    end
    for cz = 60, 104, 8 do
        box(-66, 0.06, cz, 5.5, 0.05, 4.2, white)
        box(66, 0.06, cz, 5.5, 0.05, 4.2, white)
    end
    -- Tuyến đường đoàn xe & vòng quay đầu thoáng tại giao lộ (Z=90)
    for _, ez in ipairs({ 84, 96 }) do
        box(-3, 0.07, ez, 202, 0.06, 0.75, amber, true)
    end
    for cx = -82, 82, 24 do
        box(cx, 0.08, 88.6, 4.2, 0.06, 0.9, amber, true, nil, A(0, -0.58, 0))
        box(cx, 0.08, 91.4, 4.2, 0.06, 0.9, amber, true, nil, A(0, 0.58, 0))
    end

    -- -------------------------------------------------------------------------
    -- 2. HAI DÃY CAO ỐC LOWER MANHATTAN (đa dạng bề ngang, khoảng lùi setback, đường mái)
    --    Lòng đại lộ chính rộng 152 studs (X=[-76..+76]), giao lộ hở sườn rộng Z=[48..116],
    --    khu ven sông Hudson phía Bắc (Z=[-45..-147]) mở rộng hoàn toàn cho giao chiến Boss!
    -- -------------------------------------------------------------------------
    local blackoutLamps: { Part } = {}
    local function buildManhattanBlock(
        cx: number,
        cz: number,
        w: number,
        h: number,
        d: number,
        wallCol: Color3,
        facingSign: number, -- +1 mặt tiền hướng về +X (bờ Tây), -1 mặt tiền hướng về -X (bờ Đông)
        hasTank: boolean,
        hasSubway: boolean
    )
        local m = Instance.new("Model")
        m.Name = "Manhattan_Building"
        m.Parent = root
        -- Vỉa hè nâng nhẹ
        Kit.box(m, V(w + 8, 0.6, d + 8), F(cx, 0.3, cz), sidewalk, concrete)
        -- Thân chính (có collision thật cho bài thử lùi sát mặt đứng & quay 90°)
        Kit.box(m, V(w, h, d), F(cx, h * 0.5, cz), wallCol, concrete, nil, nil, true)
        -- Tầng giật lùi (Art-Deco Setback) đổi hình dáng đường mái NYC
        local setH = h * 0.28
        Kit.box(m, V(w * 0.74, setH, d * 0.74), F(cx, h + setH * 0.5, cz), rgb("4c5664"), steel)
        Kit.box(m, V(w * 0.42, setH * 0.6, d * 0.42), F(cx, h + setH + setH * 0.3, cz), darkSteel)
        -- Bồn nước gỗ đặc trưng trên mái nhà New York
        if hasTank then
            Kit.box(m, V(3.8, 4.4, 3.8), F(cx + facingSign * 8, h + setH + 3.2, cz - 6), woodTank, Enum.Material.Wood, "Tube")
        end

        -- CHI TIẾT TẦM VAI (Y=10..30) & TẦM MẶT ĐƯỜNG CẠNH CHÂN ROBOT (Y=0..8)
        local frontX = cx + facingSign * (w * 0.5 + 0.3)
        -- Cửa sổ văn phòng theo tầng (3.4 studs/tầng)
        local floors = math.min(18, math.floor((h - 8) / 5.2))
        for fl = 1, floors do
            local fy = 6.5 + fl * 4.8
            local lit = (fl % 2 == 0)
            local wp = Kit.box(m, V(0.5, 2.2, d * 0.84), F(frontX, fy, cz), if lit then warmWin else glass, if lit then glow else steel)
            if lit then
                table.insert(blackoutLamps, wp)
            end
        end
        -- Mặt tiền trệt: cửa giao hàng công nghiệp + mái hiên cửa hàng GỌN (chỉ nhô 2.4 studs ở Y=3.8, KHÔNG che camera!)
        Kit.box(m, V(0.8, 3.4, d * 0.88), F(frontX, 2.1, cz), darkSteel)
        Kit.box(m, V(2.4, 0.45, d * 0.62), F(frontX + facingSign * 1.1, 4.0, cz), if facingSign > 0 then rgb("8f2929") else rgb("1e5178"))
        -- Cửa giao hàng sáng đèn bên hông
        Kit.box(m, V(0.6, 2.6, 4.8), F(frontX + facingSign * 0.2, 1.5, cz + d * 0.28), warmWin, glow)

        -- Lối xuống tàu điện ngầm NYC Subway (mái vòm xanh lá + quả cầu đèn xanh trắng ngay cạnh vỉa hè!)
        if hasSubway then
            local sx = frontX + facingSign * 4.6
            local sz = cz - d * 0.36
            Kit.box(m, V(3.2, 2.2, 6.4), F(sx, 1.1, sz), subwayGreen, steel)
            Kit.box(m, V(2.4, 1.6, 4.8), F(sx, 0.9, sz), rgb("10151c"))
            Kit.box(m, V(0.4, 3.2, 0.4), F(sx + facingSign * 1.4, 1.6, sz - 3.0), subwayGreen)
            Kit.box(m, V(0.95, 0.95, 0.95), F(sx + facingSign * 1.4, 3.4, sz - 3.0), rgb("4eff9a"), glow, "Ball")
        end
    end

    -- 4 cụm góc chính khớp chặt collider WorldMeta (lòng đại lộ X=[-76..+76], giao lộ hở sườn Z=[48..116]):
    -- Cụm Nam-Tây & Nam-Đông (khác nhau bề ngang, chiều cao, vật liệu gạch/đá vôi/kính!)
    buildManhattanBlock(-106, 142, 56, 78, 42, brick, 1, true, true)
    buildManhattanBlock(-156, 146, 36, 98, 48, limestone, 1, false, false)
    buildManhattanBlock(106, 142, 56, 92, 42, limestone, -1, true, false)
    buildManhattanBlock(158, 146, 40, 114, 46, glass, -1, false, false)

    -- Cụm Bắc-Tây & Bắc-Đông (tạo hẻm phố dẫn thẳng ra khu ven sông & góc quay 90° sạch sẽ!)
    buildManhattanBlock(-110, 16, 62, 102, 56, limestone, 1, true, false)
    buildManhattanBlock(110, 16, 62, 118, 56, glass, -1, false, true)
    -- Cụm sâu dọc hai phố cắt ngang (tạo cảm giác đại đô thị tiếp nối Đông–Tây nhưng không cản giao lộ)
    buildManhattanBlock(-174, 18, 42, 86, 52, brick, 1, true, false)
    buildManhattanBlock(174, 18, 44, 134, 52, rgb("32465c"), -1, false, false)
    buildManhattanBlock(162, -78, 46, 106, 54, limestone, -1, true, false)

    -- -------------------------------------------------------------------------
    -- 3. VẬT THỂ TỶ LỆ ĐƯỜNG PHỐ NYC (Xe buýt, Taxi vàng, Đèn tín hiệu giao thông góc phố)
    --    Đặt gọn sát lề đường/vỉa hè (|X| ≈ 64..74) để tạo tỷ lệ khổng lồ mà không cản đường robot!
    -- -------------------------------------------------------------------------
    for _, s in ipairs({ -1, 1 }) do
        -- Cột đèn tín hiệu giao thông NYC góc giao lộ (cao 8.5 studs — ngang ống chân robot!)
        for _, gz in ipairs({ 49, 115 }) do
            box(s * 73, 4.4, gz, 0.7, 8.8, 0.7, darkSteel, false, steel)
            box(s * 69, 8.2, gz, 8.0, 0.6, 0.6, darkSteel, false, steel)
            box(s * 66, 7.6, gz, 1.1, 2.2, 0.9, yellow)
            box(s * 66, 8.1, gz - 0.5, 0.6, 0.6, 0.25, red, true)
            box(s * 66, 7.2, gz - 0.5, 0.6, 0.6, 0.25, rgb("42ff8a"), true)
            table.insert(blackoutLamps, box(s * 71, 8.9, gz, 1.8, 0.45, 0.9, warmWin, true))
        end
        -- Xe buýt NYC (xanh dương/trắng) & Taxi vàng đỗ dọc lề phố
        box(s * 66, 1.8, 22, 3.2, 3.2, 11.8, white, false, steel)
        box(s * 66, 1.2, 22, 3.3, 1.1, 11.6, busBlue, false, steel)
        box(s * 66, 1.4, 16.0, 2.6, 0.6, 0.3, warmWin, true)
        box(s * 68, 1.0, 128, 2.4, 1.8, 5.2, yellow, false, steel)
        box(s * 68, 2.0, 128, 1.4, 0.5, 0.6, warmWin, true)
    end
    -- Khu triển khai bên bến phía Nam (Z=148)
    box(0, 0.14, 148, 28, 0.25, 22, darkSteel, false, steel)
    box(0, 0.18, 148, 30, 0.12, 1.2, cyan, true)

    -- -------------------------------------------------------------------------
    -- 4. ĐỊA DANH THẬT: ONE WORLD TRADE CENTER (Bắc/Tây-Bắc) & CẦU BROOKLYN (Đông/East River)
    -- -------------------------------------------------------------------------
    local landmarks = Instance.new("Model")
    landmarks.Name = "NYC_Landmarks"
    landmarks.Parent = root

    -- ONE WORLD TRADE CENTER (X = -22, Z = -285) — Luôn nhìn thấy rõ dọc trục đại lộ Lower Manhattan!
    local owX, owZ = -22, -285
    -- Khối đế hình vuông bọc kính sẫm
    Kit.box(landmarks, V(46, 48, 46), F(owX, 24, owZ), rgb("283e54"), steel)
    -- Thân vát bát giác (2 khối giao nhau xoay 45° tạo hình tam giác vát đặc trưng của One WTC!)
    Kit.box(landmarks, V(42, 174, 42), F(owX, 135, owZ), glassBright, steel)
    Kit.box(landmarks, V(40, 172, 40), F(owX, 135, owZ) * A(0, math.pi / 4, 0), glass, steel)
    -- Vành đài quan sát trên đỉnh phát sáng trắng-cyan & chóp kim ăng-ten vươn cao Y=276
    Kit.box(landmarks, V(30, 8, 30), F(owX, 224, owZ), white, glow)
    Kit.box(landmarks, V(14, 12, 14), F(owX, 232, owZ), rgb("9ab3c7"), steel)
    Kit.box(landmarks, V(2.4, 48, 2.4), F(owX, 258, owZ), white, glow)
    Kit.box(landmarks, V(3.4, 3.4, 3.4), F(owX, 283, owZ), red, glow, "Ball")
    -- Các tòa nhà cụm WTC & Financial District bổ trợ hai bên One WTC (4 WTC, 3 WTC, Battery Park)
    Kit.box(landmarks, V(34, 152, 34), F(-82, 76, -305), rgb("304963"), steel)
    Kit.box(landmarks, V(38, 168, 36), F(44, 84, -300), rgb("3a5670"), steel)
    Kit.box(landmarks, V(32, 134, 32), F(108, 67, -285), rgb("26394d"), steel)
    for r = 1, 8 do
        Kit.box(landmarks, V(32, 1.4, 35), F(44, r * 18, -300), warmWin, glow)
        Kit.box(landmarks, V(28, 1.4, 35), F(-82, r * 17, -305), warmWin, glow)
    end

    -- CẦU BROOKLYN — đặt ĐÚNG địa lý bên bờ Đông (East River, X = +235..+390, Z = -75)
    local brZ = -75
    Kit.box(landmarks, V(210, 4.5, 22), F(310, 22, brZ), darkSteel, steel)
    Kit.box(landmarks, V(210, 1.0, 1.2), F(310, 25, brZ - 10), warmWin, glow)
    -- Hai trụ tháp đá Granite vòm đôi Gothic đặc trưng Cầu Brooklyn
    for _, tx in ipairs({ 255, 365 }) do
        Kit.box(landmarks, V(14, 72, 6.5), F(tx, 36, brZ - 9), limestone, concrete)
        Kit.box(landmarks, V(14, 72, 6.5), F(tx, 36, brZ + 9), limestone, concrete)
        Kit.box(landmarks, V(14, 72, 5.5), F(tx, 36, brZ), limestone, concrete)
        Kit.box(landmarks, V(16, 12, 26), F(tx, 68, brZ), limestone, concrete)
        Kit.box(landmarks, V(12, 2.0, 24), F(tx, 75, brZ), warmWin, glow)
        -- Dây cáp treo nghiêng hai bên tháp
        for _, dirS in ipairs({ -1, 1 }) do
            Kit.box(landmarks, V(54, 1.1, 1.1), F(tx + dirS * 26, 46, brZ - 9) * A(0, 0, -dirS * 0.72), rgb("8fa0b0"), steel)
            Kit.box(landmarks, V(54, 1.1, 1.1), F(tx + dirS * 26, 46, brZ + 9) * A(0, 0, -dirS * 0.72), rgb("8fa0b0"), steel)
        end
    end

    -- -------------------------------------------------------------------------
    -- 5. THÀNH PHẦN GAMEPLAY & MARKER BÀN GIAO CHO CLAUDE
    -- -------------------------------------------------------------------------
    local pins = Kit.buildPylons(root, amber, "■ TRỤ CẢN / PYLON +75")
    local cart = Kit.buildConvoy(root, "▰ ĐOÀN XE / CONVOY →")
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
        -- Đặt robot màu tối tại phố hướng One WTC & tại góc giao lộ kiểm tra quay 90° / vung tay!
        Kit.buildDarkRobotProxy(root, 0, 0, 82, 0)
        Kit.buildDarkRobotProxy(root, -16, 0, 18, -0.55)
        cart.setPos(26, 2.0, 90)
    end

    local last = -1
    local function resetForRematch()
        last = -1
        for _, p in ipairs(pins) do p.Parent = root end
        for _, p in ipairs(floods) do p.Transparency = 1 end
        for _, p in ipairs(blackoutLamps) do p.Transparency = 0 end
        cart.setPos(-40, 2.0, 90)
        WorldNewYork.applyLighting(false, false)
    end

    local function update(s: any?, lite: boolean)
        if not s then
            if last ~= -1 then resetForRematch() end
            return
        end
        local t = s.t or 0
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
        local flooded = s.flood == true or s.branch == "Rail"
        local darkNow = (s.blackout or 0) > t
        for i, p in ipairs(pins) do p.Parent = if not s.pins or s.pins[i] then root else nil end
        for _, p in ipairs(floods) do p.Transparency = if flooded then 0.34 else 1 end
        for _, p in ipairs(blackoutLamps) do p.Transparency = if darkNow then 0.85 else 0 end
        WorldNewYork.applyLighting(darkNow, lite)
        cart.setPos(s.cart or -40, 2.0, 90)
        Kit.placeRing(evac, s.rescue and s.rescue.x or 0, s.rescue and s.rescue.z or 0, if (s.saved or 0) < 3 then 2.1 else -40)
        Kit.placeRing(pump, -87, 95, if s.branch == "Pump" then 0.22 else -30)
        Kit.placeRing(alert, 80, -85, if (s.crisis or 0) > t then 2.1 else -30)
        local h = s.hazard
        Kit.placeRing(acid, if h then h.x else 0, if h then h.z else 0, if h and (h.expire or 0) > t then 2.13 else -30)
    end

    WorldNewYork.applyLighting(false, false)
    return { root = root, update = update, reset = resetForRematch }
end

return WorldNewYork
