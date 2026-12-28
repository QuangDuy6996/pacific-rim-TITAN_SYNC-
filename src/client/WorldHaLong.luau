--!strict
-- MAP 3: VỊNH HẠ LONG • LEVIATHAN GIỮA CÁC ĐẢO ĐÁ VÔI (VIỆT NAM)
-- Đặc trưng địa chất thật: 3 họ đảo karst (vách dài đỉnh gãy, cụm đảo tạo khe nước, trụ đá đơn xa),
-- chân đá bị sóng triều khoét lõm (wave-cut notches), mảng cây xanh bám vách, mốc Hòn Trống Mái,
-- phao/tàu dịch vụ/cầu phao/bến nổi tạo tỷ lệ, điểm lộ vệt sóng Leviathan qua khe đảo & tách lớp sương xa.
local Kit = require(script.Parent.WorldKit)
local Meta = require(script.Parent.WorldMeta)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel
local slate = Kit.mat.slate
local grass = Kit.mat.grass

local WorldHaLong = {}

function WorldHaLong.applyLighting(blackout: boolean, lite: boolean)
    local L = game:GetService("Lighting")
    -- Sương biển Vịnh Hạ Long tách rõ 3 lớp đảo xa ở cả Cinema và Lite (người chơi luôn tìm thấy bến & Boss)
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

function WorldHaLong.build(parent: Instance, qaMode: boolean?)
    local root = Instance.new("Folder")
    root.Name = "World_HaLong_Bay"
    root.Parent = parent

    local emeraldWater = rgb("0e5a63")
    local shallowChannel = rgb("167c82")
    local limestoneNear = rgb("4c5658")
    local limestoneMid = rgb("5c6e73")
    local limestoneFar = rgb("6c8890")
    local foliageNear = rgb("265936")
    local foliageMid = rgb("37694b")
    local foliageFar = rgb("4e7c6c")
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
    -- 1. MẶT NƯỚC VỊNH XANH NGỌC & LUỒNG NÔNG AN TOÀN KHỚP RANH GIỚI |X| = 70
    -- -------------------------------------------------------------------------
    local bayWater = Kit.box(root, V(2400, 4, 2200), F(0, -2.0, -160), emeraldWater, Enum.Material.SmoothPlastic)
    bayWater.Reflectance = 0.30
    -- Dải nước luồng tàu trung tâm (|X| < 70) sáng màu ngọc lam hơn giúp người chơi phân biệt vùng an toàn vs vùng sâu/nguy hiểm!
    local channelStrip = Kit.box(root, V(136, 0.3, 300), F(0, -0.05, 0), shallowChannel, Enum.Material.SmoothPlastic)
    channelStrip.Reflectance = 0.18

    -- Hai dãy phao dẫn luồng phát sáng đỏ/xanh lá đánh dấu ranh giới vùng nước nguy hiểm |X| = 70 (đọc rõ trên cả Lite!)
    for _, s in ipairs({ -1, 1 }) do
        local buoyCol = if s < 0 then red else green
        for bz = -135, 115, 36 do
            box(s * 70, 1.0, bz, 3.0, 2.2, 3.0, buoyCol, false, steel)
            box(s * 70, 3.0, bz, 1.2, 1.8, 1.2, white, false, steel)
            box(s * 70, 4.4, bz, 1.4, 1.2, 1.4, buoyCol, true)
            -- Vòng bọt trắng nhỏ quanh phao
            Kit.box(root, V(0.14, 5.4, 5.4), F(s * 70, 0.16, bz) * A(0, 0, math.pi / 2), white, glow, "Tube", 0.55)
        end
    end

    -- -------------------------------------------------------------------------
    -- 2. BẾN TRIỂN KHAI NỔI, CẦU PHAO, TRẠM NỔI & TÀU DỊCH VỤ (TỶ LỆ KHỔNG LỒ)
    -- -------------------------------------------------------------------------
    local dockModel = Instance.new("Model")
    dockModel.Name = "HaLong_FloatingDock"
    dockModel.Parent = root
    -- Bến nổi phía Nam (Z = 126..164)
    Kit.box(dockModel, V(84, 2.4, 38), F(0, 0.2, 146), dockSteel, steel, nil, nil, true)
    Kit.box(dockModel, V(72, 0.4, 30), F(0, 1.5, 146), dockWood, Enum.Material.Wood)
    for _, s in ipairs({ -1, 1 }) do
        -- Phao nổi thép 2 bên & tháp đèn beacon chỉ đường về bến (sáng rõ kể cả ở Lite!)
        Kit.box(dockModel, V(8, 3.2, 42), F(s * 44, 0.6, 146), rgb("c74626"), steel)
        Kit.box(dockModel, V(4, 22, 4), F(s * 38, 11, 134), dockSteel, steel)
        local beacon = Kit.box(dockModel, V(4.8, 2.8, 4.8), F(s * 38, 22.8, 134), cyan, glow)
        if s == 1 then
            Kit.tag3d(dockModel, beacon, "⚓ BẾN NỔI / FLOATING DOCK", cyan, 4.5, 320)
        end
        -- Cầu phao nhỏ & trạm bảo trì nổi ở rìa bến (tỷ lệ con người)
        Kit.box(dockModel, V(16, 0.9, 6), F(s * 54, 0.5, 122), dockWood, Enum.Material.Wood)
        Kit.box(dockModel, V(10, 4.2, 8), F(s * 58, 2.8, 116), white, steel)
        Kit.box(dockModel, V(10.6, 0.8, 8.6), F(s * 58, 5.2, 116), rgb("1f698a"), steel)
    end
    -- Hai tàu dịch vụ vịnh gỗ/trắng đặc trưng Hạ Long neo bên ngoài luồng tạo mốc kích thước cực mạnh!
    for _, boat in ipairs({ { -62, 114, 0.25 }, { 58, 66, -0.35 }, { -66, -12, 0.15 } }) do
        local bx, bz, rotY = boat[1], boat[2], boat[3]
        local bcf = F(bx, 1.2, bz) * A(0, rotY, 0)
        Kit.box(root, V(4.6, 2.0, 14.0), bcf, dockWood, Enum.Material.Wood)
        Kit.box(root, V(3.8, 2.2, 7.6), bcf * F(0, 1.8, 0.5), white, steel)
        Kit.box(root, V(2.4, 0.6, 2.2), bcf * F(0, 3.2, -1.2), amber, glow)
    end

    -- -------------------------------------------------------------------------
    -- 3. BA HỌ HÌNH KHỐI ĐẢO ĐÁ VÔI KARST (CHÂN KHOÉT LÕM + CÂY BÁM VÁCH + 3 LỚP SƯƠNG)
    -- -------------------------------------------------------------------------
    local islands = Instance.new("Model")
    islands.Name = "HaLong_Karst_Islands"
    islands.Parent = root

    -- Helper dựng 1 khối đảo đá vôi có chân đá bị nước khoét lõm (wave-cut notch) & tán cây xanh bám đỉnh/vách
    local function buildKarstMonolith(
        cx: number,
        cz: number,
        w: number,
        h: number,
        d: number,
        rockCol: Color3,
        leafCol: Color3,
        yaw: number,
        collide: boolean
    )
        local cf = F(cx, 0, cz) * A(0, yaw, 0)
        -- Chân đá thắt cổ chai bị sóng khoét lõm sát mực nước (hẹp hơn thân trên 22%!)
        Kit.box(islands, V(w * 0.78, 8, d * 0.78), cf * F(0, 3.5, 0), rgb("374042"), slate, nil, nil, collide)
        -- Thân vách đá vôi vươn phình lên trên mặt nước
        Kit.box(islands, V(w, h * 0.58, d), cf * F(0, 7 + h * 0.29, 0), rockCol, slate, nil, nil, collide)
        -- Đỉnh gãy lệch tạo đường mái karst tự nhiên + mảng cây xanh phủ đỉnh & bám sườn vách
        Kit.box(islands, V(w * 0.74, h * 0.34, d * 0.72), cf * F(-w * 0.08, 7 + h * 0.66, d * 0.06), rockCol, slate)
        Kit.box(islands, V(w * 0.44, h * 0.24, d * 0.46), cf * F(w * 0.16, 7 + h * 0.74, -d * 0.08), rockCol, slate)
        -- Thảm cây xanh bám đỉnh và gờ vách đá
        Kit.box(islands, V(w * 0.78, 4.5, d * 0.76), cf * F(-w * 0.08, 7 + h * 0.84, d * 0.06), leafCol, grass)
        Kit.box(islands, V(w * 0.48, 3.8, d * 0.50), cf * F(w * 0.16, 7 + h * 0.87, -d * 0.08), leafCol, grass)
        Kit.box(islands, V(w * 0.52, 3.0, d * 0.28), cf * F(0, 7 + h * 0.42, d * 0.42), leafCol, grass)
        -- Vành bọt sóng trắng rất mảnh quanh chân đá khoét lõm
        Kit.box(islands, V(w * 0.86, 0.25, d * 0.86), cf * F(0, 0.12, 0), white, glow, nil, 0.72)
    end

    -- HỌ 1: Cụm đảo đôi tạo KHE NƯỚC HẸP (khớp collider WorldMeta tại X=±108, Z=-44 & X=±118, Z=+64)
    buildKarstMonolith(-108, -44, 52, 72, 44, limestoneNear, foliageNear, 0.22, true)
    buildKarstMonolith(-146, -54, 42, 54, 38, limestoneNear, foliageNear, -0.35, false)
    buildKarstMonolith(108, -44, 52, 80, 44, limestoneNear, foliageNear, -0.18, true)
    buildKarstMonolith(148, -50, 40, 58, 36, limestoneNear, foliageNear, 0.40, false)
    buildKarstMonolith(-118, 64, 44, 58, 42, limestoneNear, foliageNear, 0.30, true)
    buildKarstMonolith(118, 64, 44, 62, 42, limestoneNear, foliageNear, -0.28, true)

    -- HỌ 2: Vách đảo dài với đường đỉnh gãy (bao quanh vịnh mở trận Boss ở tầng trung cảnh)
    buildKarstMonolith(-225, -145, 92, 96, 48, limestoneMid, foliageMid, 0.42, false)
    buildKarstMonolith(-165, -245, 110, 108, 52, limestoneMid, foliageMid, 0.12, false)
    buildKarstMonolith(220, -175, 96, 102, 50, limestoneMid, foliageMid, -0.36, false)
    buildKarstMonolith(168, -268, 108, 92, 48, limestoneMid, foliageMid, -0.14, false)

    -- HỌ 3: Trụ đá đơn ở xa (3 lớp chiều sâu sương mờ tách biệt đường chân trời!)
    for _, pillar in ipairs({
        { -68, -265, 28, 86, 26, limestoneMid, foliageMid },
        { 18, -310, 34, 112, 30, limestoneFar, foliageFar },
        { -135, -355, 48, 126, 42, limestoneFar, foliageFar },
        { 112, -365, 44, 118, 38, limestoneFar, foliageFar },
        { 265, -310, 52, 98, 44, limestoneFar, foliageFar },
        { -275, -295, 56, 106, 46, limestoneFar, foliageFar },
    }) do
        buildKarstMonolith(pillar[1], pillar[2], pillar[3], pillar[4], pillar[5], pillar[6], pillar[7], 0.25, false)
    end

    -- MỐC ĐỊA DANH ĐẶC TRƯNG: HÒN TRỐNG MÁI (X = +104, Z = -82) — 2 khối đá đối đầu trên chân thắt cổ chai!
    local htm = Instance.new("Model")
    htm.Name = "Landmark_HonTrongMai"
    htm.Parent = islands
    local hcf = F(104, 0, -82) * A(0, -0.52, 0)
    -- Hòn Trống (trái, lớn hơn, nghiêng đầu sang phải)
    Kit.box(htm, V(5.5, 7, 5.5), hcf * F(-7.5, 3.2, 0), rgb("384346"), slate)
    Kit.box(htm, V(13.5, 16, 9.5), hcf * F(-8.0, 14.5, 0) * A(0, 0, -0.22), limestoneNear, slate)
    Kit.box(htm, V(7.5, 6.5, 7.0), hcf * F(-4.2, 23.0, 0) * A(0, 0, -0.35), limestoneNear, slate)
    Kit.box(htm, V(6.5, 2.2, 6.0), hcf * F(-6.8, 25.4, 0), foliageNear, grass)
    -- Hòn Mái (phải, thanh hơn, nghiêng đầu đối diện Hòn Trống tạo khe chữ V ở giữa!)
    Kit.box(htm, V(5.0, 7, 5.0), hcf * F(7.5, 3.2, 0), rgb("384346"), slate)
    Kit.box(htm, V(12.0, 14.5, 8.8), hcf * F(8.0, 13.8, 0) * A(0, 0, 0.24), limestoneNear, slate)
    Kit.box(htm, V(6.5, 5.8, 6.4), hcf * F(4.5, 21.5, 0) * A(0, 0, 0.36), limestoneNear, slate)
    Kit.box(htm, V(5.8, 2.0, 5.5), hcf * F(6.8, 23.8, 0), foliageNear, grass)
    local htmTagPart = Kit.box(htm, V(26, 0.25, 16), hcf * F(0, 0.14, 0), white, glow, nil, 0.65)
    Kit.tag3d(htm, htmTagPart, "◈ HÒN TRỐNG MÁI", amber, 28, 280)

    -- -------------------------------------------------------------------------
    -- 4. VỆT SÓNG LỘ HƯỚNG LEVIATHAN QUA KHE ĐẢO (Z = -88, nhìn thấy rõ từ Z=+52 trước khi thấy Boss!)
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
    -- Sóng chữ V sáng bọt trắng-cyan lướt chéo qua khe giữa 2 đảo (-108,-44) và (+108,-44)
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

    -- -------------------------------------------------------------------------
    -- 5. THÀNH PHẦN GAMEPLAY & MARKER BÀN GIAO CHO CLAUDE
    -- -------------------------------------------------------------------------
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
        -- Đặt khối robot tối màu nhìn qua khe đảo & 1 khối vây lưng Leviathan đại diện ở phía sau dấu sóng!
        Kit.buildDarkRobotProxy(root, 4, 0, 72, -0.15)
        Kit.box(root, V(14, 10, 26), F(0, 4.5, -114), rgb("1c2938"), slate)
        Kit.box(root, V(2.4, 5.0, 16), F(0, 10.5, -114), rgb("ff5296"), glow)
        cart.setPos(-36, 1.6, 90)
    end

    local last = -1
    local function resetForRematch()
        last = -1
        for _, p in ipairs(pins) do p.Parent = root end
        cart.setPos(-40, 1.6, 90)
        setWakeCenter(0, -88)
        WorldHaLong.applyLighting(false, false)
    end

    local function update(s: any?, lite: boolean)
        if not s then
            if last ~= -1 then resetForRematch() end
            return
        end
        local t = s.t or 0
        -- Nếu Boss đang Dive (lặn), dịch chuyển vệt sóng theo vị trí mục tiêu Boss trồi lên!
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
        WorldHaLong.applyLighting(darkNow, lite)
        cart.setPos(s.cart or -40, 1.6, 90)
        Kit.placeRing(evac, s.rescue and s.rescue.x or 0, s.rescue and s.rescue.z or 0, if (s.saved or 0) < 3 then 2.1 else -40)
        Kit.placeRing(pump, -87, 95, if s.branch == "Pump" then 0.22 else -30)
        Kit.placeRing(alert, 80, -85, if (s.crisis or 0) > t then 2.1 else -30)
        local h = s.hazard
        Kit.placeRing(acid, if h then h.x else 0, if h then h.z else 0, if h and (h.expire or 0) > t then 2.13 else -30)
    end

    WorldHaLong.applyLighting(false, false)
    return { root = root, update = update, reset = resetForRematch }
end

return WorldHaLong
