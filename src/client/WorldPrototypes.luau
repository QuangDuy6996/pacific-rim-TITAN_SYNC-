--!strict
-- NHÓM D (D01–D10): 10 CHIẾN TRƯỜNG PROTOTYPE MỞ RỘNG (tách độc lập, chưa nối gameplay chính, khảo sát trực tiếp trong World Lab!)
-- Mỗi prototype có: blockout, 1 điểm nhận diện đặc trưng, tuyến triển khai, vùng Boss, điểm sơ tán, Marker & đánh giá khả năng mở rộng.
local Kit = require(script.Parent.WorldKit)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local concrete = Kit.mat.concrete

local WorldPrototypes = {}

export type PrototypeSpec = {
    id: string,
    cityVi: string,
    landmark: string,
    waterHex: string,
    deckHex: string,
    accentHex: string,
    skyPreset: string,
    scalabilityNote: string,
    deploy: { x: number, y: number, z: number },
    boss: { x: number, y: number, z: number },
    evac: { x: number, y: number, z: number },
}

WorldPrototypes.LIST = {
    {
        id = "D01_Tokyo", cityVi = "Tokyo — Tokyo Bay & Khu Công Nghiệp Ven Biển",
        landmark = "Rainbow Bridge & Tokyo Skytree", waterHex = "0c3047", deckHex = "343a42", accentHex = "3ee8ff", skyPreset = "night_rain",
        scalabilityNote = "Cao — tái sử dụng 80% module E01/E03/E07; tuyến cầu dẫn & bến cảng khớp sẵn Battle.luau.",
        deploy = { x = 0, y = 0, z = 144 }, boss = { x = 0, y = 0, z = -111 }, evac = { x = 86, y = 0, z = 90 },
    },
    {
        id = "D02_HongKong", cityVi = "Hong Kong — Victoria Harbour",
        landmark = "Bank of China Tower (mặt vát tam giác chéo) & IFC2", waterHex = "0b3a4f", deckHex = "323840", accentHex = "ff4da6", skyPreset = "night_rain",
        scalabilityNote = "Cao — đối xứng mặt vịnh giống Thượng Hải; thêm phà Star Ferry & dãy biển neon dày.",
        deploy = { x = 0, y = 0, z = 144 }, boss = { x = 0, y = 0, z = -111 }, evac = { x = 86, y = 0, z = 90 },
    },
    {
        id = "D03_SanFrancisco", cityVi = "San Francisco — Golden Gate & Waterfront",
        landmark = "Cầu Cổng Vàng (Golden Gate Bridge International Orange)", waterHex = "124157", deckHex = "40444a", accentHex = "e8532a", skyPreset = "ny_dusk",
        scalabilityNote = "Rất cao — cầu treo đỏ cam tạo silhouette nhận diện ngay lập tức; sương mù bờ Tây cực hợp OceanController.",
        deploy = { x = 0, y = 0, z = 144 }, boss = { x = 0, y = 0, z = -111 }, evac = { x = 86, y = 0, z = 90 },
    },
    {
        id = "D04_Sydney", cityVi = "Sydney — Sydney Harbour",
        landmark = "Nhà hát Con Sò (Sydney Opera House) & Cầu Cảng", waterHex = "0d4c66", deckHex = "464a50", accentHex = "f5f8fc", skyPreset = "overcast_day",
        scalabilityNote = "Trung bình-Cao — cần mesh cánh buồm Opera House tùy chỉnh từ Blender khi lên bản chính thức.",
        deploy = { x = 0, y = 0, z = 144 }, boss = { x = 0, y = 0, z = -111 }, evac = { x = 86, y = 0, z = 90 },
    },
    {
        id = "D05_Singapore", cityVi = "Singapore — Marina Bay",
        landmark = "Marina Bay Sands (3 tháp + tàu SkyPark trên đỉnh)", waterHex = "0e475c", deckHex = "3a424a", accentHex = "42ffd0", skyPreset = "night_rain",
        scalabilityNote = "Rất cao — hình khối 3 tháp nối đỉnh cực dễ nhận ra ở mọi góc nhìn; mật độ Part thấp.",
        deploy = { x = 0, y = 0, z = 144 }, boss = { x = 0, y = 0, z = -111 }, evac = { x = 86, y = 0, z = 90 },
    },
    {
        id = "D06_Busan", cityVi = "Busan — Cảng Container & Thành Phố Ven Núi",
        landmark = "Cầu dây văng Gwangan + Cảng Container + Dãy núi hậu cảnh", waterHex = "103c52", deckHex = "383d44", accentHex = "ff9f38", skyPreset = "ny_dusk",
        scalabilityNote = "Cao — tận dụng trọn bộ cần cẩu E05 & container E10, thêm lớp địa hình núi phía sau.",
        deploy = { x = 0, y = 0, z = 144 }, boss = { x = 0, y = 0, z = -111 }, evac = { x = 86, y = 0, z = 90 },
    },
    {
        id = "D07_Dubai", cityVi = "Dubai — Đường Chân Trời Giữa Sa Mạc",
        landmark = "Tháp Burj Khalifa giật bậc chóp nhọn giữa cát vàng", waterHex = "b8986b", deckHex = "4a4642", accentHex = "ffd26e", skyPreset = "ny_dusk",
        scalabilityNote = "Cao — khác biệt hoàn toàn vì chiến đấu trên đại lộ sa mạc khô (không có mặt nước; bão cát thay mưa!).",
        deploy = { x = 0, y = 0, z = 144 }, boss = { x = 0, y = 0, z = -111 }, evac = { x = 86, y = 0, z = 90 },
    },
    {
        id = "D08_TPHCM", cityVi = "TP.HCM (Việt Nam) — Landmark 81 & Sông Sài Gòn",
        landmark = "Tháp Landmark 81 bó ống vươn cao & Cầu Thủ Thiêm bên sông Sài Gòn", waterHex = "134954", deckHex = "3c4147", accentHex = "ffca45", skyPreset = "ny_dusk",
        scalabilityNote = "Rất cao — bản sắc Việt Nam hiện đại cực mạnh, kiến trúc bó ống Landmark 81 tối ưu số Part.",
        deploy = { x = 0, y = 0, z = 144 }, boss = { x = 0, y = 0, z = -111 }, evac = { x = 86, y = 0, z = 90 },
    },
    {
        id = "D09_DaNang", cityVi = "Đà Nẵng (Việt Nam) — Cầu Rồng & Sông Hàn",
        landmark = "Cầu Rồng uốn lượn vàng rực bắc qua sông Hàn", waterHex = "0e4a5e", deckHex = "393f46", accentHex = "ffbb2b", skyPreset = "night_rain",
        scalabilityNote = "Rất cao — vòm rồng vàng phát sáng băng ngang sông là điểm nhận diện độc nhất vô nhị.",
        deploy = { x = 0, y = 0, z = 144 }, boss = { x = 0, y = 0, z = -111 }, evac = { x = 86, y = 0, z = 90 },
    },
    {
        id = "D10_PacificBase", cityVi = "Căn Cứ Đại Dương — Giữa Thái Bình Dương",
        landmark = "Giàn khoan pháo đài biển khơi + Khe nứt Breach phát sáng đáy biển", waterHex = "072438", deckHex = "2b3540", accentHex = "3ef2ff", skyPreset = "night_rain",
        scalabilityNote = "Rất cao — đấu trường Boss đại dương tinh khiết 360°, siêu nhẹ (<240 Parts) cho Mobile.",
        deploy = { x = 0, y = 0, z = 144 }, boss = { x = 0, y = 0, z = -111 }, evac = { x = 86, y = 0, z = 90 },
    },
} :: { PrototypeSpec }

function WorldPrototypes.get(id: string): PrototypeSpec
    for _, sp in ipairs(WorldPrototypes.LIST) do
        if sp.id == id then return sp end
    end
    return WorldPrototypes.LIST[1]
end

function WorldPrototypes.build(parent: Instance, id: string, qaMode: boolean?)
    local spec = WorldPrototypes.get(id)
    local root = Instance.new("Folder")
    root.Name = "Prototype_" .. spec.id
    root.Parent = parent

    local accent = rgb(spec.accentHex)
    local white = rgb("eef7ff")
    local dark = rgb("1b2735")
    local amber = rgb("ffb447")
    local warmWin = rgb("ffd88a")

    -- Mặt nước / sa mạc nền + sàn chiến đấu chuẩn [-138..138] x [-147..147] + tuyến sơ tán Z=90
    Kit.box(root, V(2200, 4, 2000), F(0, -4.4, -140), rgb(spec.waterHex), Enum.Material.SmoothPlastic)
    Kit.box(root, V(286, 3, 304), F(0, -1.5, 0), rgb(spec.deckHex), concrete)
    Kit.box(root, V(190, 0.1, 1.0), F(0, 0.08, 84), amber, glow)
    Kit.box(root, V(190, 0.1, 1.0), F(0, 0.08, 96), amber, glow)
    -- Đế triển khai & bệ Boss
    Kit.box(root, V(28, 0.3, 22), F(spec.deploy.x, 0.15, spec.deploy.z), dark, steel)
    Kit.box(root, V(30, 0.14, 1.2), F(spec.deploy.x, 0.22, spec.deploy.z - 11), accent, glow)
    Kit.box(root, V(0.18, 44, 44), F(spec.boss.x, 0.14, spec.boss.z) * A(0, 0, math.pi / 2), accent, glow, "Tube", 0.55)

    -- Dựng ĐIỂM NHẬN DIỆN ĐẶC THÙ CỦA TỪNG THÀNH PHỐ (tại hậu cảnh Z=-330..-380 nhìn thẳng từ spawn!)
    local lm = Instance.new("Model")
    lm.Name = "Prototype_Landmark"
    lm.Parent = root

    if spec.id == "D01_Tokyo" then
        -- Cầu Rainbow Bridge + Tháp Tokyo Skytree (cao 215u)
        Kit.box(lm, V(360, 5, 18), F(0, 26, -270), white, steel)
        for _, tx in ipairs({ -95, 95 }) do
            Kit.box(lm, V(10, 74, 18), F(tx, 37, -270), white, steel)
            Kit.box(lm, V(12, 3, 20), F(tx, 70, -270), accent, glow)
        end
        Kit.box(lm, V(22, 145, 22), F(45, 72, -370), rgb("4a6178"), steel)
        Kit.box(lm, V(14, 65, 14), F(45, 165, -370), rgb("607d96"), steel)
        Kit.box(lm, V(26, 8, 26), F(45, 138, -370), accent, glow, "Tube")
        Kit.box(lm, V(2.5, 42, 2.5), F(45, 212, -370), white, glow)
    elseif spec.id == "D02_HongKong" then
        -- Bank of China Tower (4 khối lăng trụ vát chéo tam giác sáng viền trắng/hồng!) + IFC2
        Kit.box(lm, V(36, 158, 36), F(-36, 79, -355), rgb("284057"), steel)
        Kit.box(lm, V(38, 1.8, 38), F(-36, 54, -355) * A(0, 0, 0.65), white, glow)
        Kit.box(lm, V(38, 1.8, 38), F(-36, 108, -355) * A(0, 0, -0.65), white, glow)
        Kit.box(lm, V(2.4, 38, 2.4), F(-24, 175, -355), accent, glow)
        Kit.box(lm, V(2.4, 38, 2.4), F(-48, 175, -355), accent, glow)
        Kit.box(lm, V(42, 182, 42), F(58, 91, -365), rgb("3a5b78"), steel)
        Kit.box(lm, V(44, 6, 44), F(58, 182, -365), accent, glow)
    elseif spec.id == "D03_SanFrancisco" then
        -- Cầu Cổng Vàng Golden Gate màu đỏ cam rực rỡ bắc ngang toàn khung hình!
        local ggCol = rgb("d94521")
        Kit.box(lm, V(520, 6, 22), F(0, 32, -310), ggCol, steel)
        for _, tx in ipairs({ -110, 110 }) do
            Kit.box(lm, V(10, 138, 8), F(tx, 68, -320), ggCol, steel)
            Kit.box(lm, V(10, 138, 8), F(tx, 68, -300), ggCol, steel)
            for _, cy in ipairs({ 60, 92, 124 }) do
                Kit.box(lm, V(12, 7, 26), F(tx, cy, -310), ggCol, steel)
            end
            for _, ds in ipairs({ -1, 1 }) do
                Kit.box(lm, V(120, 2.2, 2.2), F(tx + ds * 56, 84, -310) * A(0, 0, -ds * 0.68), ggCol, steel)
            end
        end
    elseif spec.id == "D04_Sydney" then
        -- Nhà hát Con Sò Sydney Opera House (3 cụm vỏ sò vát nghiêng trắng sáng) + Vòm Cầu Cảng Sydney!
        Kit.box(lm, V(130, 8, 70), F(-48, 4, -310), rgb("6e6860"), concrete)
        for idx, ox in ipairs({ -84, -50, -16 }) do
            local h = if idx == 2 then 48 else 36
            Kit.box(lm, V(26, h, 36), F(ox, 8 + h * 0.45, -310) * A(0, 0, -0.34), white, steel)
            Kit.box(lm, V(18, h * 0.72, 28), F(ox + 12, 8 + h * 0.34, -310) * A(0, 0, 0.30), rgb("dce6f0"), steel)
        end
        -- Vòm thép Cầu Cảng Sydney bên phải
        Kit.box(lm, V(240, 5, 22), F(92, 28, -365), rgb("3a4652"), steel)
        Kit.box(lm, V(165, 58, 16), F(92, 54, -365), rgb("4c5b6b"), steel, "Tube")
    elseif spec.id == "D05_Singapore" then
        -- Marina Bay Sands: 3 tháp nghiêng nâng con tàu SkyPark khổng lồ nằm ngang trên đỉnh!
        for _, tx in ipairs({ -56, 0, 56 }) do
            Kit.box(lm, V(24, 142, 28), F(tx, 71, -355), rgb("354f68"), steel)
            Kit.box(lm, V(25, 2.0, 29), F(tx, 95, -355), warmWin, glow)
        end
        -- Con tàu SkyPark vươn dài vát mũi trên đỉnh 3 tháp!
        Kit.box(lm, V(196, 14, 34), F(8, 148, -355), rgb("d8e4ed"), steel)
        Kit.box(lm, V(198, 2.6, 36), F(8, 155, -355), accent, glow)
    elseif spec.id == "D06_Busan" then
        -- Cầu dây văng Gwangan + Cụm container + Dãy núi xanh đậm ven biển
        Kit.box(lm, V(420, 5, 18), F(0, 28, -295), rgb("32465a"), steel)
        for _, tx in ipairs({ -90, 90 }) do
            Kit.box(lm, V(10, 92, 16), F(tx, 46, -295), white, steel)
            Kit.box(lm, V(12, 2.5, 18), F(tx, 86, -295), accent, glow)
        end
        Kit.box(lm, V(460, 125, 120), F(0, 58, -455) * A(0.12, 0, 0.04), rgb("233834"), Kit.mat.slate)
    elseif spec.id == "D07_Dubai" then
        -- Tháp Burj Khalifa giật 9 bậc thuôn kim vươn cao 232u giữa sa mạc!
        for tier = 0, 8 do
            local w = 44 - tier * 4.4
            local h = 24
            local y = 12 + tier * 22
            Kit.box(lm, V(w, h, w), F(0, y, -365) * A(0, tier * 0.42, 0), rgb("7c95ad"), steel)
            Kit.box(lm, V(w + 0.8, 1.2, w + 0.8), F(0, y + 8, -365) * A(0, tier * 0.42, 0), accent, glow)
        end
        Kit.box(lm, V(2.4, 42, 2.4), F(0, 218, -365), white, glow)
    elseif spec.id == "D08_TPHCM" then
        -- LANDMARK 81 (TP.HCM): bó 25 ống vuông giật bậc cao dần chụm về lõi đỉnh 212u bên bờ sông Sài Gòn!
        local pipes = {
            { 0, 0, 14, 188 }, { -12, 0, 12, 158 }, { 12, 0, 12, 164 },
            { 0, -12, 12, 148 }, { 0, 12, 12, 152 }, { -22, 0, 11, 118 },
            { 22, 0, 11, 126 }, { -12, 12, 11, 134 }, { 12, -12, 11, 138 },
        }
        for _, p in ipairs(pipes) do
            Kit.box(lm, V(p[3], p[4], p[3]), F(p[1], p[4] * 0.5, -355 + p[2]), rgb("3c6687"), steel)
            Kit.box(lm, V(p[3] + 0.6, 2.2, p[3] + 0.6), F(p[1], p[4] - 2, -355 + p[2]), accent, glow)
        end
        Kit.box(lm, V(2.4, 34, 2.4), F(0, 204, -355), white, glow)
        -- Cầu dây văng Thủ Thiêm bên phải
        Kit.box(lm, V(180, 4.5, 18), F(135, 22, -295), rgb("455666"), steel)
        Kit.box(lm, V(10, 88, 10), F(145, 44, -295) * A(0, 0, -0.22), white, steel)
    elseif spec.id == "D09_DaNang" then
        -- CẦU RỒNG SÔNG HÀN (Đà Nẵng): thân rồng vòm vàng uốn lượn 4 nhịp + đầu rồng phun lửa vàng cam!
        Kit.box(lm, V(380, 5.5, 24), F(0, 22, -285), rgb("3a4754"), steel)
        for seg = -2, 1 do
            local sx = seg * 66 + 33
            Kit.box(lm, V(58, 36, 8), F(sx, 34, -285), accent, glow, "Tube")
        end
        -- Đầu rồng hướng Đông (+X) phát sáng vàng rực & ngọn lửa cam!
        Kit.box(lm, V(24, 18, 14), F(162, 42, -285) * A(0, 0, 0.25), accent, glow)
        Kit.box(lm, V(32, 9, 9), F(190, 46, -285), rgb("ff591f"), glow, "Ball")
    else
        -- D10 Pacific Ocean Base: Giàn pháo đài giữa đại dương + vết nứt Breach cyan đáy biển
        Kit.box(lm, V(190, 12, 120), F(0, 14, -340), dark, steel)
        for _, lx in ipairs({ -70, 0, 70 }) do
            Kit.box(lm, V(14, 30, 14), F(lx, -2, -340), rgb("2f3f50"), steel)
        end
        Kit.box(lm, V(16, 48, 16), F(0, 42, -340), rgb("3a4d61"), steel)
        Kit.box(lm, V(120, 0.5, 16), F(0, -1.8, -225) * A(0, 0.18, 0), accent, glow)
    end

    -- Gắn đầy đủ Marker cho prototype
    local mk = Instance.new("Folder")
    mk.Name = "WorldMarkers"
    mk.Parent = root
    Kit.addMarker(mk, spec.id .. "_Deploy", spec.deploy.x, spec.deploy.y, spec.deploy.z, 0, 0, -1)
    Kit.addMarker(mk, spec.id .. "_Boss", spec.boss.x, spec.boss.y, spec.boss.z, 0, 0, 1)
    Kit.addMarker(mk, spec.id .. "_Evac", spec.evac.x, spec.evac.y, spec.evac.z, 1, 0, 0)

    if qaMode then
        Kit.buildDarkRobotProxy(root, -12, 0, 78, 0.08)
    end

    return { root = root, spec = spec }
end

return WorldPrototypes
