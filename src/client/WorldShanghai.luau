--!strict
-- MAP 1: THƯỢNG HẢI • DOCK 07 TRÊN SÔNG HOÀNG PHỐ (Bờ Tây Puxi nhìn sang đường chân trời Lục Gia Chủy)
-- Bảo toàn 100% tọa độ gameplay Battle.luau (spawn 0,47; convoy Z=90; 4 trụ ±62,±55; pump -87,95; station 80,-85; Boss 0,-111; flood |x|>=70).
local Kit = require(script.Parent.WorldKit)
local Meta = require(script.Parent.WorldMeta)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local concrete = Kit.mat.concrete

local WorldShanghai = {}

export type LightPreset = "night_rain" | "overcast_day"

function WorldShanghai.applyLighting(preset: LightPreset, blackout: boolean, lite: boolean)
    local L = game:GetService("Lighting")
    if preset == "overcast_day" then
        L.ClockTime = 16.4
        L.Brightness = if blackout then 1.15 else 2.55
        L.EnvironmentDiffuseScale = 0.68
        L.EnvironmentSpecularScale = 0.55
        L.Ambient = rgb("8c9aa8")
        L.OutdoorAmbient = rgb("a6b4c2")
        L.FogColor = rgb("7d8fa0")
        L.FogStart = 185
        L.FogEnd = if lite then 900 else 820
    else
        -- Đêm sau mưa: nền tối đủ sâu để đèn bờ sông phản xuống Hoàng Phố nhưng vẫn tách silhouette robot tối màu
        L.ClockTime = 5.95
        L.Brightness = if blackout then 0.72 else 2.20
        L.EnvironmentDiffuseScale = 0.56
        L.EnvironmentSpecularScale = 0.75
        L.Ambient = rgb("7c94ad")
        L.OutdoorAmbient = rgb("93abc2")
        L.FogColor = rgb("334c69")
        L.FogStart = 165
        L.FogEnd = if blackout then 460 elseif lite then 860 else 780
    end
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

    local function box(x: number, y: number, z: number, w: number, h: number, d: number, col: Color3, lit: boolean?, rot: CFrame?, collide: boolean?): Part
        return Kit.box(root, V(w, h, d), F(x, y, z) * (rot or F()), col, if lit then glow else steel, nil, nil, collide)
    end

    -- -------------------------------------------------------------------------
    -- 1. MẶT SÔNG HOÀNG PHỐ & SÀN BẾN DOCK 07 (giữ biên chiến đấu [-138..138] x [-147..147])
    -- -------------------------------------------------------------------------
    local river = Kit.box(root, V(2200, 4, 1800), F(0, -4.2, -140), rgb("0e334b"), Enum.Material.SmoothPlastic)
    river.Reflectance = 0.34
    -- Sàn bê tông thép ướt Dock 07 (chữ T mở rộng về Hangar phía Nam Z=+144..+182)
    local mainDeck = Kit.box(root, V(302, 3, 316), F(0, -1.5, 0), deckCol, concrete)
    mainDeck.Reflectance = 0.14
    local hangarFloor = Kit.box(root, V(156, 3, 46), F(0, -1.3, 166), slate, concrete)
    hangarFloor.Reflectance = 0.12

    -- Rãnh khe giãn nở sàn bến
    for i = -6, 6 do
        box(i * 23, 0.02, 0, 0.18, 0.04, 312, dark)
        box(0, 0.02, i * 24, 298, 0.04, 0.16, dark)
    end

    -- -------------------------------------------------------------------------
    -- 2. HANGAR DOCK 07 PHÍA NAM (Z = 128..182) — Cổng Hangar tại Z=132 để camera từ sàn Hangar (Z=152)
    --    nhìn qua vai robot thấy trọn: cửa công nhân 1.45 studs, thang xuống bến, cầu bảo trì, mặt sông Hoàng Phố & Lục Gia Chủy!
    -- -------------------------------------------------------------------------
    local hangarGroup = Instance.new("Model")
    hangarGroup.Name = "Dock07_Hangar"
    hangarGroup.Parent = root

    -- Khung vòm cửa Hangar khổng lồ (mở rộng 44 studs ở giữa [-22..+22] tại Z=132 để cam1 Z=152 nhìn thấy TRỌN cửa công nhân, thang & cầu bảo trì 2 bên rìa!)
    for _, s in ipairs({ -1, 1 }) do
        Kit.box(hangarGroup, V(56, 46, 12), F(s * 50, 23, 134), dark, steel, nil, nil, true)
        Kit.box(hangarGroup, V(4.4, 44, 14), F(s * 23.5, 22, 132), slate)
        -- Dải đèn viền cửa Hangar tách silhouette robot màu tối!
        Kit.box(hangarGroup, V(0.9, 36, 0.9), F(s * 21.1, 19, 138.8), cyan, glow)
        Kit.box(hangarGroup, V(0.9, 36, 0.9), F(s * 21.1, 19, 125.2), cyan, glow)
        Kit.box(hangarGroup, V(2.2, 2.2, 2.2), F(s * 23.5, 39, 139.2), amber, glow)
        -- Cửa công nhân nhỏ ngay cạnh trụ cửa (cao 1.45 studs, rộng 1.0 stud -> nhìn rõ ngay trong khung hình cam1!)
        Kit.box(hangarGroup, V(1.5, 1.9, 0.5), F(s * 20.5, 0.95, 139.2), pale)
        Kit.box(hangarGroup, V(1.05, 1.45, 0.6), F(s * 20.5, 0.80, 139.5), warmWin, glow)
        -- Cầu bảo trì trên cao & thang thép đi bộ xuống bến nằm gọn hai bên khung cửa Hangar!
        Kit.box(hangarGroup, V(11, 0.65, 3.6), F(s * 17.5, 9.8, 137.2), slate)
        Kit.box(hangarGroup, V(11, 0.28, 0.28), F(s * 17.5, 10.9, 139.0), amber, glow)
        for stepI = 0, 6 do
            Kit.box(hangarGroup, V(1.8, 0.24, 0.75), F(s * 19.2, 0.6 + stepI * 1.45, 141.4 - stepI * 0.52), pale)
        end
        -- Vạch vàng dẫn hướng chân robot từ sàn Hangar (Z=156) qua ngưỡng cửa (Z=132)
        Kit.box(hangarGroup, V(0.8, 0.08, 38), F(s * 12, 0.24, 142), amber, glow)
        -- Khung sườn vòm Hangar bên trong (Z=146..176)
        Kit.box(hangarGroup, V(3.0, 32, 44), F(s * 38, 16, 158), dark)
        Kit.box(hangarGroup, V(0.7, 18, 1.4), F(s * 36.2, 16, 148), cyan, glow)
        Kit.box(hangarGroup, V(0.7, 18, 1.4), F(s * 36.2, 16, 166), warmWin, glow)
    end
    -- Dầm mái cổng Hangar (cao Y=43..50 -> khung cửa điện ảnh mà không chắn bất kỳ đỉnh tháp Lục Gia Chủy nào!)
    Kit.box(hangarGroup, V(156, 7.5, 14), F(0, 46.5, 134), dark)
    Kit.box(hangarGroup, V(44, 1.2, 1.2), F(0, 42.4, 139.2), amber, glow)
    Kit.box(hangarGroup, V(44, 1.2, 1.2), F(0, 42.4, 126.8), amber, glow)
    local signBoard = Kit.box(hangarGroup, V(26, 3.6, 0.8), F(0, 46.5, 126.5), slate)
    Kit.tag3d(hangarGroup, signBoard, "DOCK 07  •  HUANGPU WEST", cyan, 0, 260)

    -- Hai cánh cửa trượt cơ khí (mở sang 2 bên [-36, +36] tại Z=132, Claude đóng/mở theo trục X!)
    local doorL = Kit.box(hangarGroup, V(22.5, 41, 2.2), F(-36, 20.5, 132.0), slate)
    doorL.Name = "HangarDoor_L"
    local doorR = Kit.box(hangarGroup, V(22.5, 41, 2.2), F(36, 20.5, 132.0), slate)
    doorR.Name = "HangarDoor_R"
    -- Bệ triển khai tròn dưới chân robot trong Hangar
    Kit.box(hangarGroup, V(0.25, 22, 22), F(0, 0.16, 148) * A(0, 0, math.pi / 2), slate, steel, "Tube")
    Kit.box(hangarGroup, V(0.28, 23.5, 23.5), F(0, 0.12, 148) * A(0, 0, math.pi / 2), amber, glow, "Tube")

    -- Đệm cao su chống va tàu (Quay Fenders) dọc bờ kè phía Bắc (giáp sông Hoàng Phố Z=-158) và hai mạn
    for fx = -132, 132, 22 do
        box(fx, -0.4, -158.6, 5.2, 2.8, 1.8, rgb("0f151d"))
        box(fx, 0.4, -157.8, 3.0, 0.35, 0.5, amber, true)
    end
    for fz = -140, 120, 26 do
        for _, s in ipairs({ -1, 1 }) do
            box(s * 151.6, -0.4, fz, 1.8, 2.8, 5.2, rgb("0f151d"))
        end
    end

    -- -------------------------------------------------------------------------
    -- 3. ĐƯỜNG DỊCH VỤ VEN SÔNG & TUYẾN ĐOÀN XE (Z = 90)
    --    Quan trọng: khu vực X ∈ [-90..+96], Z ∈ [50..130] giữ TẦM NHÌN SẠCH 100%
    --    không đặt container hay cần cẩu che tầm nhìn 3 tín hiệu (xe, hướng quái -Z, đường né)!
    -- -------------------------------------------------------------------------
    for _, edgeZ in ipairs({ 83.6, 96.4 }) do
        box(-3, 0.08, edgeZ, 202, 0.08, 0.9, amber, true)
        box(-3, 0.07, edgeZ + (if edgeZ < 90 then -1.1 else 1.1), 202, 0.06, 0.55, white)
    end
    for cx = -86, 82, 24 do
        box(cx, 0.08, 88.6, 4.4, 0.08, 1.0, amber, true, A(0, -0.58, 0))
        box(cx, 0.08, 91.4, 4.4, 0.08, 1.0, amber, true, A(0, 0.58, 0))
    end
    -- Cổng thoát sơ tán tại X=+96, Z=90
    local exitGate = Instance.new("Model")
    exitGate.Name = "ConvoyExitGate"
    exitGate.Parent = root
    for _, gz in ipairs({ 80.5, 99.5 }) do
        Kit.box(exitGate, V(3.6, 14, 3.6), F(96, 7, gz), dark)
        Kit.box(exitGate, V(4.1, 1.6, 4.1), F(96, 12.2, gz), cyan, glow)
        Kit.box(exitGate, V(4.0, 1.0, 4.0), F(96, 4.0, gz), amber, glow)
    end
    local exitBeam = Kit.box(exitGate, V(2.4, 1.8, 22), F(96, 14.5, 90), dark)
    Kit.box(exitGate, V(2.7, 0.6, 18), F(96, 14.5, 90), cyan, glow)
    Kit.tag3d(exitGate, exitBeam, "▸ CỬA THOÁT / EXIT", cyan, 3.2, 220)

    -- Vạch ranh giới ngập nước |X|=70 + Đèn khẩn cấp mặt sàn (khi blackout) + Cần cẩu & kho dời ra ngoài |X|>=160
    local floods: { Part } = {}
    local floodEdges: { Part } = {}
    local emergencyLamps: { Part } = {}
    local blackoutLamps: { Part } = {}
    local bridge: { Part } = {}

    for _, sign in ipairs({ -1, 1 }) do
        for _, x in ipairs({ 70, 139 }) do
            box(sign * x, 0.04, 0, 0.6, 0.08, 308, if x == 70 then pale else amber)
            for i = -6, 6 do
                local strip = box(sign * (x + 1), 0.06, 24 * i, 1.5, 0.09, 8, if x == 70 then amber else cyan, true)
                if x == 70 then
                    table.insert(floodEdges, strip)
                end
            end
        end
        for _, ez in ipairs({ -56, 56 }) do
            local emg = box(sign * 24, 0.09, ez, 2.2, 0.1, 12, amber, true)
            emg.Transparency = 0.85
            table.insert(emergencyLamps, emg)
        end
        -- Vùng ngập 2 mép khớp |X| >= 70
        local water = box(sign * 110, 1, 0, 80, 2, 314, rgb("169fc3"))
        water.Transparency = 1
        table.insert(floods, water)
        table.insert(bridge, box(sign * 108, -1, -205, 35, 4, 100, dark))

        -- Cụm cần cẩu giàn công nghiệp (dời xa ra X=±178, Z=-105 để thoáng tuyệt đối góc nhìn đoàn xe!)
        local cx = sign * 178
        box(cx, 24, -104, 11, 52, 14, dark)
        box(cx, 51, -104, 16, 8, 15, amber)
        box(cx - sign * 22, 60, -104, 92, 5, 5, rgb("e47833"), false, A(0, 0, -sign * 0.18))
        table.insert(blackoutLamps, box(cx - sign * 14, 54, -104, 16, 1.2, 6, white, true))
        -- Cột đèn bến & kho ngoài biên (X=±164, Z∈[-60..+40]) -> chịu tác động blackout
        for _, lz in ipairs({ -125, -45, 35, 115 }) do
            box(sign * 156, 13, lz, 0.9, 26, 0.9, dark)
            table.insert(blackoutLamps, box(sign * 154, 25.5, lz, 4.8, 0.7, 1.2, white, true))
        end
        -- Container xếp tầng ngoài vùng chiến đấu (X=±166, Z∈[-70..+15]) — không cản tuyến đoàn xe Z=90
        for ci = -2, 1 do
            local ccol = if (ci % 2 == 0) then rgb("b54c33") else rgb("126173")
            box(sign * 166, 3.6, ci * 26 - 10, 10, 6.8, 22, ccol)
            box(sign * 166, 10.6, ci * 26 - 10, 10, 6.8, 22, rgb("32465b"))
        end
        -- Xe tải tiếp vận nhỏ dọc mép bến để tôn quy mô robot
        box(sign * 158, 1.9, 64, 4.0, 3.2, 10.5, rgb("364a5e"))
        box(sign * 158, 2.0, 58, 3.8, 2.8, 3.0, amber)
    end

    -- -------------------------------------------------------------------------
    -- 4. ĐƯỜNG CHÂN TRỜI LỤC GIA CHỦY BÊN KIA SÔNG HOÀNG PHỐ (Z = -410 .. -460)
    --    Mở rộng mặt sông Hoàng Phố & cân tỷ lệ chiều cao để TRỌN 4 SIÊU THÁP (kể cả chóp kim
    --    Đông Phương Minh Châu, ô mở chai SWFC & đỉnh xoắn Shanghai Tower) nằm gọn trong khung hình!
    --    Thứ tự ĐÚNG ĐỊA LÝ Trái -> Phải từ Bến Thượng Hải nhìn sang Đông (-Z):
    --    (1) Đông Phương Minh Châu (-136) -> (2) Kim Mậu (-26) -> (3) SWFC mở chai (+42) -> (4) Shanghai Tower (+128)
    -- -------------------------------------------------------------------------
    local pudong = Instance.new("Model")
    pudong.Name = "Lujiazui_Skyline"
    pudong.Parent = root

    -- Đê bờ Đông sông Hoàng Phố + dải đèn phản chiếu mảnh thanh lịch trên mặt sông Hoàng Phố
    Kit.box(pudong, V(1300, 10, 140), F(0, 1, -445), rgb("182738"))
    local waterReflections: { Part } = {}
    for lx = -380, 380, 44 do
        local col = if (lx % 88 == 0) then cyan else warmWin
        Kit.box(pudong, V(28, 1.5, 2.0), F(lx, 6.4, -375), col, glow)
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

    -- (1) THÁP ĐÔNG PHƯƠNG MINH CHÂU (Oriental Pearl Tower) — Bên Trái (X = -136, Z = -402), tổng cao 194 studs!
    local opX, opZ = -136, -402
    for _, ang in ipairs({ 0, 2.094, 4.188 }) do
        local lx = opX + math.cos(ang) * 16
        local lz = opZ + math.sin(ang) * 16
        Kit.box(pudong, V(4.2, 56, 4.2), CFrame.lookAt(V((opX + lx) * 0.5, 26, (opZ + lz) * 0.5), V(opX, 58, opZ)) * A(math.pi / 2, 0, 0), pale)
    end
    Kit.box(pudong, V(10, 134, 10), F(opX, 68, opZ), rgb("4a6178"))
    Kit.box(pudong, V(30, 30, 30), F(opX, 54, opZ), pearlPink, glow, "Ball")
    Kit.box(pudong, V(33, 2.2, 33), F(opX, 54, opZ), white, glow, "Tube")
    Kit.box(pudong, V(22, 22, 22), F(opX, 112, opZ), pearlPurp, glow, "Ball")
    Kit.box(pudong, V(25, 2.0, 25), F(opX, 112, opZ), pearlPink, glow, "Tube")
    Kit.box(pudong, V(11, 11, 11), F(opX, 144, opZ), pearlPink, glow, "Ball")
    Kit.box(pudong, V(2.4, 44, 2.4), F(opX, 170, opZ), white, glow)

    -- (2) THÁP KIM MẬU (Jin Mao Tower) — Giữa-trái (X = -26, Z = -430), giật cấp kiểu bảo tháp, đỉnh 166 studs
    local jmX, jmZ = -26, -430
    for tier = 0, 5 do
        local w = 32 - tier * 4.0
        local h = 23
        local y = 12 + tier * 22
        Kit.box(pudong, V(w, h, w), F(jmX, y, jmZ), rgb("3a4f66"))
        Kit.box(pudong, V(w + 0.8, 1.3, w + 0.8), F(jmX, y + h * 0.44, jmZ), warmWin, glow)
    end
    Kit.box(pudong, V(3.0, 24, 3.0), F(jmX, 154, jmZ), warmWin, glow)

    -- (3) SHANGHAI WORLD FINANCIAL CENTER (SWFC) — Giữa-phải (X = +42, Z = -414), ô mở chai thấy trời xuyên qua ở Y=126..162!
    local swX, swZ = 42, -414
    Kit.box(pudong, V(38, 126, 30), F(swX, 63, swZ), glassBlue)
    Kit.box(pudong, V(9, 38, 24), F(swX - 14, 145, swZ), glassBlue)
    Kit.box(pudong, V(9, 38, 24), F(swX + 14, 145, swZ), glassBlue)
    Kit.box(pudong, V(36, 12, 22), F(swX, 170, swZ), rgb("426f96"))
    Kit.box(pudong, V(20, 1.6, 25), F(swX, 127, swZ), cyan, glow)
    Kit.box(pudong, V(20, 1.6, 25), F(swX, 163, swZ), cyan, glow)
    for row = 1, 6 do
        Kit.box(pudong, V(32, 1.2, 31), F(swX, row * 19, swZ), warmWin, glow)
    end

    -- (4) SHANGHAI TOWER — Bên phải & CAO NHẤT (X = +128, Z = -418), thân xoắn 7 tầng cao 198 studs (trọn đỉnh không cắt!)
    local stX, stZ = 128, -418
    for seg = 0, 6 do
        local w = 42 - seg * 4.0
        local h = 27
        local y = 14 + seg * 25.5
        local twist = seg * 0.17
        Kit.box(pudong, V(w, h, w), F(stX, y, stZ) * A(0, twist, 0), rgb("3a6282"))
        Kit.box(pudong, V(w + 1.0, 1.4, 2.2), F(stX, y + 9, stZ) * A(0, twist, 0), cyan, glow)
    end
    Kit.box(pudong, V(18, 10, 18), F(stX, 193, stZ) * A(0, 1.15, 0), white, glow)

    -- Các cao ốc tài chính phụ hai bên Lục Gia Chủy tạo chiều sâu đường chân trời
    local fillers = {
        { -295, -425, 44, 102, 38 },
        { -225, -440, 40, 122, 40 },
        { -82, -450, 34, 108, 36 },
        { 8, -455, 30, 96, 34 },
        { 86, -452, 34, 110, 36 },
        { 208, -430, 42, 124, 40 },
        { 280, -422, 46, 94, 42 },
    }
    for idx, fb in ipairs(fillers) do
        Kit.box(pudong, V(fb[3], fb[4], fb[5]), F(fb[1], fb[4] * 0.5, fb[2]), rgb("1d3147"))
        for r = 1, 5 do
            Kit.box(pudong, V(fb[3] * 0.82, 1.3, fb[5] + 0.6), F(fb[1], fb[4] * r / 6, fb[2]), if (idx + r) % 3 == 0 then cyan else warmWin, glow)
        end
    end

    -- -------------------------------------------------------------------------
    -- 5. CÁC THÀNH PHẦN GAMEPLAY TƯƠNG TÁC + MARKER CHO CLAUDE
    -- -------------------------------------------------------------------------
    local pins = Kit.buildPylons(root, amber, "■ TRỤ NEO / PYLON +75")
    local cart = Kit.buildConvoy(root, "▰ ĐOÀN XE / CONVOY →")
    local rainLayers = Kit.buildRain3Layers(root)

    local evac = Kit.ring(root, cyan, 18)
    local pump = Kit.ring(root, cyan, 17)
    local alert = Kit.ring(root, amber, 23)
    local acid = Kit.ring(root, rgb("c1ff37"), 23)
    local tele = Kit.ring(root, rgb("ff334f"), 1)
    local inner = Kit.ring(root, amber, 1)

    -- Gắn toàn bộ Marker tọa độ bàn giao cho Claude trong folder WorldMarkers
    local markerFolder = Instance.new("Folder")
    markerFolder.Name = "WorldMarkers"
    markerFolder.Parent = root
    for _, mk in ipairs(Meta.get("Shanghai").markers) do
        Kit.addMarker(markerFolder, mk.name, mk.x, mk.y, mk.z, mk.dirX, mk.dirY, mk.dirZ)
    end

    -- Khi ở chế độ QA snapshot, đặt ĐÚNG 1 ROBOT TỐI MÀU duy nhất tại (-8, 0, 102)
    -- -> cam1 (Z=152) nhìn qua cổng Hangar + cửa công nhân + thang + cầu bảo trì thấy vai robot, đoàn xe & trọn 4 tháp Lục Gia Chủy!
    -- -> cam2_convoy (-28,22,122) nhìn qua vai trái robot thấy trọn 3 tín hiệu (đoàn xe, hướng quái -Z, đường né)!
    if qaMode then
        Kit.buildDarkRobotProxy(root, -8, 0, 102, -0.18)
        cart.setPos(22, 2.0, 90)
    end

    local preset: LightPreset = "night_rain"
    local last = -1

    local function syncReflections(p: LightPreset, lite: boolean)
        local alpha = if p == "overcast_day" then 0.88 elseif lite then 0.66 else 0.48
        for _, r in ipairs(waterReflections) do
            r.Transparency = alpha
        end
    end

    local function resetForRematch()
        last = -1
        for _, p in ipairs(pins) do
            p.Parent = root
        end
        for _, p in ipairs(floods) do
            p.Transparency = 1
        end
        for _, p in ipairs(floodEdges) do
            p.Color = amber
        end
        for _, p in ipairs(bridge) do
            p.Transparency = 0
        end
        for _, p in ipairs(blackoutLamps) do
            p.Transparency = 0
        end
        for _, p in ipairs(emergencyLamps) do
            p.Transparency = 0.85
        end
        doorL.CFrame = F(-36, 20.5, 132.0)
        doorR.CFrame = F(36, 20.5, 132.0)
        cart.setPos(-40, 2.0, 90)
        syncReflections(preset, false)
        WorldShanghai.applyLighting(preset, false, false)
    end

    local function update(s: any?, lite: boolean, lightOverride: LightPreset?)
        if lightOverride and lightOverride ~= preset then
            preset = lightOverride
            last = -1
        end
        local rainOn = not lite and preset == "night_rain"
        for _, pe in ipairs(rainLayers) do
            pe.Enabled = rainOn
        end
        if not s then
            if last ~= -1 then
                resetForRematch()
            end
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
            tele.Color = if e.attack == "Crush" and e.exposed
                then cyan
                elseif e.attack == "Shock" or e.unblockable == true then rgb("d74fff")
                else rgb("f82746")
            inner.Color = if e.attack == "Crush" and e.struck then rgb("49f0a0") else amber
        else
            Kit.placeRing(tele, 0, 0, -30)
            Kit.placeRing(inner, 0, 0, -30)
        end

        if t > last and t - last < 0.16 then
            return
        end
        last = t

        local flooded = s.flood == true or s.branch == "Rail"
        local darkNow = (s.blackout or 0) > t
        for i, p in ipairs(pins) do
            p.Parent = if not s.pins or s.pins[i] then root else nil
        end
        for _, p in ipairs(floods) do
            p.Transparency = if flooded then 0.34 else 1
        end
        for _, p in ipairs(floodEdges) do
            p.Color = if flooded then cyan else amber
        end
        for _, p in ipairs(bridge) do
            p.Transparency = if s.branch == "Rail" then 1 else 0
        end
        -- Blackout tắt cụm đèn bến/cần cẩu nhưng giữ đèn khẩn cấp mặt sàn & đường chân trời Lục Gia Chủy bên kia sông!
        for _, p in ipairs(blackoutLamps) do
            p.Transparency = if darkNow then 1 else 0
        end
        for _, p in ipairs(emergencyLamps) do
            p.Transparency = if darkNow then 0.06 else 0.85
        end
        syncReflections(preset, lite)
        WorldShanghai.applyLighting(preset, darkNow, lite)
        cart.setPos(s.cart or -40, 2.0, 90)
        Kit.placeRing(evac, s.rescue and s.rescue.x or 0, s.rescue and s.rescue.z or 0, if (s.saved or 0) < 3 then 2.1 else -40)
        Kit.placeRing(pump, -87, 95, if s.branch == "Pump" then 0.22 else -30)
        Kit.placeRing(alert, 80, -85, if (s.crisis or 0) > t then 2.1 else -30)
        local h = s.hazard
        Kit.placeRing(acid, if h then h.x else 0, if h then h.z else 0, if h and (h.expire or 0) > t then 2.13 else -30)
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
    }
end

return WorldShanghai
