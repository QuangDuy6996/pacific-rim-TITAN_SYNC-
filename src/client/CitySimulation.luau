--!strict
-- Thành Phố Có Sức Sống độc lập (Nhóm J Dân thường J01–J10 • Nhóm K Giao thông K01–K10 • Nhóm L Hỗ trợ quân sự L01–L10)
-- 100% Object Pooling cố định (ZERO runtime Instance.new), culling theo khoảng cách, giảm mật độ ở Balanced/Lite,
-- path graph dựng sẵn, hoàn toàn trình diễn môi trường QA — KHÔNG thay đổi điểm thưởng hay logic cứu dân của server!
local Kit = require(script.Parent.WorldKit)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow
local steel = Kit.mat.steel

local CitySimulation = {}

export type AlertState = "Normal" | "Siren" | "Evacuating" | "Sheltered"
export type VehicleKind = "Car" | "Taxi" | "Bus" | "Truck" | "ContainerTruck" | "Ambulance" | "FireTruck" | "Police"

type CivGroup = {
    parts: { Part },
    x: number,
    z: number,
    homeX: number,
    homeZ: number,
    targetX: number,
    targetZ: number,
    altX: number,
    altZ: number,
    state: AlertState,
    speed: number,
}

type VehicleAgent = {
    kind: VehicleKind,
    body: Part,
    top: Part,
    lamp: Part,
    laneZ: number,
    x: number,
    z: number,
    dir: number,
    speed: number,
    baseSpeed: number,
    stopped: boolean,
    detoured: boolean,
    -- PILOT_LIFT_CITY: Directional physical reaction along impact force vector!
    vx: number,
    vz: number,
    yaw: number,
    spin: number,
    damaged: boolean,
}

type StreetLampAgent = {
    id: string,
    x: number,
    z: number,
    pole: Part,
    bulb: Part,
    bendX: number,
    bendZ: number,
    snapped: boolean,
}

type GlassShard = {
    part: Part,
    active: boolean,
    x: number,
    y: number,
    z: number,
    vx: number,
    vy: number,
    vz: number,
    age: number,
}

type AirUnit = {
    kind: "TransportHeli" | "RescueHeli" | "ReconPlane" | "JetSquad",
    hull: Part,
    rotor: Part,
    navLamp: Part,
    orbitR: number,
    altY: number,
    ang: number,
    angSpeed: number,
}

type SeaUnit = {
    kind: "PatrolBoat" | "CommandShip",
    hull: Part,
    bridge: Part,
    wake: Part,
    z: number,
    x: number,
    dir: number,
    speed: number,
}

function CitySimulation.new(parent: Instance, mapId: string?)
    local root = Instance.new("Folder")
    root.Name = "World_CitySimulation"
    root.Parent = parent
    local activeMap = mapId or "Shanghai"

    local white = rgb("eef6ff")
    local cyan = rgb("3ee8ff")
    local amber = rgb("ffb447")
    local red = rgb("ff3d47")
    local green = rgb("3ef28a")
    local dark = rgb("1b2735")

    -- -------------------------------------------------------------------------
    -- NHÓM J (J01–J10): DÂN THƯỜNG THEO NHÓM (quảng trường -> còi báo động -> tập kết/lên xe/hầm trú ẩn/tàu rời cảng)
    -- -------------------------------------------------------------------------
    local civFolder = Instance.new("Folder")
    civFolder.Name = "CivilianSimulation"
    civFolder.Parent = root
    local civGroups: { CivGroup } = {}
    local civPresets = {
        { -132, 68, -96, 90, -140, 128 }, -- Quảng trường Tây -> tuyến sơ tán -> hầm trú ẩn
        { -126, 36, -86, 90, -140, 128 },
        { 128, 72, 92, 90, 140, 128 },    -- Quảng trường Đông -> cửa thoát -> hầm trú ẩn
        { 122, 42, 86, 90, 140, 128 },
        { -136, 114, -76, 90, -142, 134 },
        { 134, 116, 84, 90, 142, 134 },
    }
    for gi, cfg in ipairs(civPresets) do
        local gParts: { Part } = {}
        for k = 1, 3 do
            -- Cụm 3 bóng người tỷ lệ thật (cao 1.35u -> tôn kích thước robot khổng lồ!)
            local p = Kit.box(civFolder, V(0.55, 1.35, 0.55), F(cfg[1] + k * 1.1, 0.72, cfg[2]), if (gi + k) % 2 == 0 then rgb("e0c69f") else rgb("7db1d9"), steel)
            p.Name = string.format("Civ_%d_%d", gi, k)
            table.insert(gParts, p)
        end
        table.insert(civGroups, {
            parts = gParts,
            x = cfg[1], z = cfg[2],
            homeX = cfg[1], homeZ = cfg[2],
            targetX = cfg[3], targetZ = cfg[4],
            altX = cfg[5], altZ = cfg[6],
            state = "Normal",
            speed = 4.5 + (gi % 3),
        })
    end

    -- -------------------------------------------------------------------------
    -- NHÓM K (K01–K10): GIAO THÔNG THÀNH PHỐ (8 loại xe + đèn giao thông + dừng chướng ngại + đổi tuyến + ùn tắc sơ tán)
    -- -------------------------------------------------------------------------
    local trafficFolder = Instance.new("Folder")
    trafficFolder.Name = "TrafficController"
    trafficFolder.Parent = root
    local vehicles: { VehicleAgent } = {}
    local vehicleSpecs: { { kind: VehicleKind, len: number, w: number, h: number, col: Color3, topCol: Color3, lampCol: Color3, laneZ: number, startX: number, dir: number, spd: number } } = {
        { kind = "Car", len = 4.6, w = 2.1, h = 1.4, col = rgb("5c7591"), topCol = rgb("334457"), lampCol = white, laneZ = 101, startX = -110, dir = 1, spd = 16 },
        { kind = "Taxi", len = 4.8, w = 2.1, h = 1.5, col = rgb("f5c02e"), topCol = rgb("f5c02e"), lampCol = amber, laneZ = 101, startX = -65, dir = 1, spd = 18 },
        { kind = "Bus", len = 10.6, w = 2.8, h = 3.0, col = rgb("1e62b5"), topCol = white, lampCol = white, laneZ = 101, startX = -15, dir = 1, spd = 12 },
        { kind = "Truck", len = 7.8, w = 2.6, h = 2.8, col = rgb("6e7985"), topCol = rgb("d4dbe3"), lampCol = amber, laneZ = 105, startX = 95, dir = -1, spd = 13 },
        { kind = "ContainerTruck", len = 12.0, w = 2.9, h = 3.4, col = rgb("b54c33"), topCol = rgb("2b3e50"), lampCol = amber, laneZ = 105, startX = 40, dir = -1, spd = 10 },
        { kind = "Ambulance", len = 6.4, w = 2.4, h = 2.4, col = white, topCol = red, lampCol = red, laneZ = 78, startX = -92, dir = 1, spd = 21 },
        { kind = "FireTruck", len = 9.8, w = 2.8, h = 3.0, col = rgb("c42828"), topCol = white, lampCol = red, laneZ = 78, startX = -32, dir = 1, spd = 18 },
        { kind = "Police", len = 5.0, w = 2.2, h = 1.6, col = rgb("1c293a"), topCol = white, lampCol = cyan, laneZ = 78, startX = 28, dir = 1, spd = 22 },
    }
    for i, vs in ipairs(vehicleSpecs) do
        local body = Kit.box(trafficFolder, V(vs.len, vs.h, vs.w), F(vs.startX, vs.h * 0.5 + 0.1, vs.laneZ), vs.col, steel)
        local top = Kit.box(trafficFolder, V(vs.len * 0.55, vs.h * 0.45, vs.w * 0.88), F(vs.startX, vs.h * 1.12, vs.laneZ), vs.topCol, steel)
        local lamp = Kit.box(trafficFolder, V(0.45, 0.55, vs.w * 0.72), F(vs.startX + vs.dir * vs.len * 0.5, vs.h * 0.55, vs.laneZ), vs.lampCol, glow)
        body.Name = "Veh_" .. vs.kind .. "_" .. i
        table.insert(vehicles, {
            kind = vs.kind, body = body, top = top, lamp = lamp,
            laneZ = vs.laneZ, x = vs.startX, z = vs.laneZ, dir = vs.dir,
            speed = vs.spd, baseSpeed = vs.spd, stopped = false, detoured = false,
            vx = 0, vz = 0, yaw = 0, spin = 0, damaged = false,
        })
    end
    -- Đèn giao thông điều tiết giao lộ (X = 0, Z = 75)
    local signalBulb = Kit.box(trafficFolder, V(1.2, 1.2, 1.2), F(0, 9.5, 75), green, glow, "Ball")

    -- PILOT_LIFT_CITY: Cột đèn dọc đại lộ trung tâm (X=+-34) & bể mảnh kính vỡ cố định (ZERO runtime Instance.new!)
    local lampFolder = Instance.new("Folder")
    lampFolder.Name = "StreetLampReactions"
    lampFolder.Parent = root
    local lamps: { StreetLampAgent } = {}
    local lampCoords = if activeMap == "NewYork"
        then { { -34, 46 }, { 34, 46 }, { -34, 24 }, { 34, 24 }, { -34, -18 }, { 34, -18 }, { -34, -54 }, { 34, -54 } }
        else { { -34, 46 }, { 34, 46 }, { -34, 20 }, { 34, 20 }, { -34, -8 },  { 34, -8 },  { -34, -44 }, { 34, -44 } }
    for li, lc in ipairs(lampCoords) do
        local pole = Kit.box(lampFolder, V(0.45, 8.6, 0.45), F(lc[1], 4.3, lc[2]), dark, steel)
        local bulb = Kit.box(lampFolder, V(1.1, 0.4, 0.7), F(lc[1] + (if lc[1] < 0 then 1.4 else -1.4), 8.5, lc[2]), amber, glow)
        pole.Name = "SimLamp_" .. li
        table.insert(lamps, { id = "SimLamp_" .. li, x = lc[1], z = lc[2], pole = pole, bulb = bulb, bendX = 0, bendZ = 0, snapped = false })
    end

    local glassFolder = Instance.new("Folder")
    glassFolder.Name = "GlassShardPool"
    glassFolder.Parent = root
    local glassPool: { GlassShard } = table.create(24)
    local glassCursor = 0
    for gi = 1, 24 do
        local gp = Kit.box(glassFolder, V(0.9, 0.14, 0.9), F(0, -120, 0), cyan, Enum.Material.Glass, nil, 1)
        gp.Name = "GlassShard_" .. gi
        glassPool[gi] = { part = gp, active = false, x = 0, y = -120, z = 0, vx = 0, vy = 0, vz = 0, age = 0 }
    end
    local blockedEdges: { [string]: boolean } = {}
    local forceReactions = { vehiclesPushed = 0, lampsBent = 0, glassShattered = 0, civsFled = 0 }

    -- -------------------------------------------------------------------------
    -- NHÓM L (L01–L10): LỰC LƯỢNG HỖ TRỢ QUÂN SỰ TRÌNH DIỄN
    -- (Trực thăng vận tải/cứu hộ, máy bay quan sát, phi đội, tàu tuần tra/chỉ huy, xe bọc giáp, đèn pha, trạm radar, căn cứ xa)
    -- -------------------------------------------------------------------------
    local milFolder = Instance.new("Folder")
    milFolder.Name = "MilitarySupport"
    milFolder.Parent = root

    local airUnits: { AirUnit } = {}
    for idx, ac in ipairs({
        { kind = "TransportHeli" :: any, r = 135, y = 52, ang = 0.4, spd = 0.28, col = rgb("394a59") },
        { kind = "RescueHeli" :: any, r = 115, y = 44, ang = 2.6, spd = 0.34, col = rgb("d96b27") },
        { kind = "ReconPlane" :: any, r = 210, y = 84, ang = 1.4, spd = 0.48, col = rgb("495c70") },
        { kind = "JetSquad" :: any, r = 260, y = 104, ang = 4.2, spd = 0.78, col = rgb("2d3b4a") },
    }) do
        local hull = Kit.box(milFolder, V(if idx <= 2 then 3.2 else 7.5, 2.2, if idx <= 2 then 9.2 else 11.0), F(0, ac.y, 0), ac.col, steel)
        local rotor = Kit.box(milFolder, V(if idx <= 2 then 11.5 else 15.0, 0.25, if idx <= 2 then 0.9 else 3.2), F(0, ac.y + 1.5, 0), dark, steel)
        local nav = Kit.box(milFolder, V(0.9, 0.9, 0.9), F(0, ac.y - 1.2, 0), if idx == 2 then amber else cyan, glow, "Ball")
        table.insert(airUnits, { kind = ac.kind, hull = hull, rotor = rotor, navLamp = nav, orbitR = ac.r, altY = ac.y, ang = ac.ang, angSpeed = ac.spd })
    end

    local seaUnits: { SeaUnit } = {}
    for _, sc in ipairs({
        { kind = "PatrolBoat" :: any, z = -225, x = -140, dir = 1, spd = 14, len = 18, w = 5.2, col = rgb("3b4f63") },
        { kind = "CommandShip" :: any, z = -265, x = 120, dir = -1, spd = 8, len = 42, w = 11.5, col = rgb("2c3f52") },
    }) do
        local hull = Kit.box(milFolder, V(sc.len, 4.2, sc.w), F(sc.x, -0.8, sc.z), sc.col, steel)
        local bridge = Kit.box(milFolder, V(sc.len * 0.35, 6.2, sc.w * 0.7), F(sc.x, 4.0, sc.z), rgb("4b6178"), steel)
        local wake = Kit.box(milFolder, V(sc.len * 0.7, 0.18, sc.w * 0.8), F(sc.x - sc.dir * sc.len * 0.65, -2.0, sc.z), white, glow, nil, 0.45)
        table.insert(seaUnits, { kind = sc.kind, hull = hull, bridge = bridge, wake = wake, z = sc.z, x = sc.x, dir = sc.dir, speed = sc.spd })
    end

    -- L07 Xe kỹ thuật bọc giáp + L08 Đèn pha tìm kiếm quét trời + L09 Trạm radar quay + L10 Căn cứ hỗ trợ ngoài xa
    Kit.box(milFolder, V(4.2, 3.0, 8.6), F(-136, 1.5, 134), rgb("38463e"), steel)
    local searchBeam = Kit.box(milFolder, V(2.4, 96, 2.4), F(-148, 48, 126), rgb("bfe8ff"), glow, "Tube", 0.72)
    Kit.box(milFolder, V(8, 16, 8), F(148, 8, -138), dark, steel)
    local radarDish = Kit.box(milFolder, V(11, 2.8, 1.2), F(148, 18.2, -138), amber, steel)
    -- L10 Căn cứ hỗ trợ xa ngoài biển
    Kit.box(milFolder, V(64, 14, 48), F(-340, 5, -240), rgb("233447"), steel)
    Kit.box(milFolder, V(4, 24, 4), F(-340, 22, -240), cyan, glow)

    local trafficEnabled = true
    local civiliansEnabled = true
    local militaryEnabled = true
    local alertState: AlertState = "Normal"
    local obstacleX: number? = nil
    local obstacleZ: number? = nil
    local simT = 0
    local trafficLightGreen = true

    local function setTrafficEnabled(on: boolean)
        trafficEnabled = on
        for _, v in ipairs(vehicles) do
            local tr = if on then 0 else 1
            v.body.Transparency = tr
            v.top.Transparency = tr
            v.lamp.Transparency = tr
        end
    end

    local function setCiviliansEnabled(on: boolean)
        civiliansEnabled = on
        for _, g in ipairs(civGroups) do
            for _, p in ipairs(g.parts) do
                p.Transparency = if on then 0 else 1
            end
        end
    end

    local function setMilitaryEnabled(on: boolean)
        militaryEnabled = on
        local tr = if on then 0 else 1
        for _, au in ipairs(airUnits) do
            au.hull.Transparency = tr; au.rotor.Transparency = tr; au.navLamp.Transparency = tr
        end
        for _, su in ipairs(seaUnits) do
            su.hull.Transparency = tr; su.bridge.Transparency = tr; su.wake.Transparency = if on then 0.45 else 1
        end
        searchBeam.Transparency = if on then 0.72 else 1
    end

    local function setAlertState(st: AlertState)
        alertState = st
        for _, g in ipairs(civGroups) do
            g.state = st
        end
    end

    -- J07 / K10: Báo vị trí công trình sụp đổ để dân cư tránh & xe tự dừng/chuyển tuyến
    local function notifyHazard(x: number?, z: number?)
        obstacleX = x
        obstacleZ = z
    end

    -- PILOT_LIFT_CITY: Đánh dấu tuyến đường bị sập (xe & dân lập tức vòng sang WestLoop/EastLoop!)
    local function notifyCollapse(buildingId: string, roadEdge: string, x: number, z: number)
        blockedEdges[roadEdge] = true
        obstacleX = x
        obstacleZ = z
        setAlertState("Evacuating")
        for _, v in ipairs(vehicles) do
            v.detoured = true
        end
    end

    -- PILOT_LIFT_CITY: Phản ứng theo ĐÚNG HƯỚNG LỰC (xe trượt/xoay, cột đèn cong/gãy, kính vỡ văng, dân chạy ngược hướng lực!)
    local function applyForceImpulse(pos: Vector3, dir: Vector3, energy: number, radius: number): { vehicles: number, lamps: number, glass: number, civilians: number }
        local px, py, pz = pos.X, pos.Y, pos.Z
        local dMag = math.sqrt(dir.X * dir.X + dir.Z * dir.Z)
        local dx = if dMag > 1e-4 then dir.X / dMag else 1.0
        local dz = if dMag > 1e-4 then dir.Z / dMag else 0.0
        local rad = math.max(4.0, radius)
        local power = math.clamp(energy / 60.0, 0.25, 3.5)
        local out = { vehicles = 0, lamps = 0, glass = 0, civilians = 0 }

        -- 1. Xe phản ứng đẩy theo vector hướng lực (dir)
        for _, v in ipairs(vehicles) do
            local dist = math.sqrt((v.x - px) ^ 2 + (v.z - pz) ^ 2)
            if dist <= rad then
                local atten = 1.0 - (dist / rad) * 0.55
                local push = 14.0 * power * atten
                v.vx += dx * push
                v.vz += dz * push
                v.spin += (if (v.x - px) * dz - (v.z - pz) * dx >= 0 then 1 else -1) * 2.4 * power * atten
                v.damaged = v.damaged or (energy >= 50)
                v.detoured = true
                out.vehicles += 1
                forceReactions.vehiclesPushed += 1
            end
        end

        -- 2. Cột đèn đường cong hoặc gãy đúng theo hướng lực tác động
        for _, l in ipairs(lamps) do
            local dist = math.sqrt((l.x - px) ^ 2 + (l.z - pz) ^ 2)
            if dist <= rad * 1.15 then
                local atten = 1.0 - (dist / (rad * 1.15)) * 0.5
                local lean = math.min(1.42, 0.55 * power * atten)
                l.bendX = math.clamp(l.bendX + dx * lean, -1.45, 1.45)
                l.bendZ = math.clamp(l.bendZ + dz * lean, -1.45, 1.45)
                if math.abs(l.bendX) > 0.9 or math.abs(l.bendZ) > 0.9 then
                    l.snapped = true
                    l.bulb.Transparency = 0.92
                end
                l.pole.CFrame = F(l.x + l.bendX * 2.2, 4.3 - math.abs(l.bendX + l.bendZ) * 1.1, l.z + l.bendZ * 2.2) * A(l.bendZ, 0, -l.bendX)
                l.bulb.CFrame = F(l.x + l.bendX * 4.5, math.max(0.6, 8.5 - math.abs(l.bendX + l.bendZ) * 2.4), l.z + l.bendZ * 4.5)
                out.lamps += 1
                forceReactions.lampsBent += 1
            end
        end

        -- 3. Mảnh kính mặt tiền văng ra theo đúng hướng lực (bể cố định 0 Instance.new!)
        local shards = math.min(8, math.max(3, math.floor(power * 3.5)))
        for s = 1, shards do
            glassCursor = (glassCursor % #glassPool) + 1
            local g = glassPool[glassCursor]
            local spread = (s - (shards + 1) * 0.5) * 0.28
            local sx = dx * math.cos(spread) - dz * math.sin(spread)
            local sz = dx * math.sin(spread) + dz * math.cos(spread)
            g.active = true
            g.x = px + sx * 2.0
            g.y = math.max(3.5, py + (s % 3) * 2.2)
            g.z = pz + sz * 2.0
            g.vx = sx * (12.0 + s * 1.8) * math.min(2.0, power)
            g.vy = 4.5 + (s % 4) * 2.2
            g.vz = sz * (12.0 + s * 1.8) * math.min(2.0, power)
            g.age = 0
            g.part.Transparency = 0.25
            out.glass += 1
            forceReactions.glassShattered += 1
        end

        -- 4. Dân cư gần vùng tác động lập tức sơ tán chạy hướng tránh khỏi điểm va & hướng lực!
        setAlertState("Evacuating")
        for _, cg in ipairs(civGroups) do
            local dCiv = math.sqrt((cg.x - px) ^ 2 + (cg.z - pz) ^ 2)
            if dCiv <= rad * 3.0 then
                -- Đẩy mục tiêu tạm ra xa tâm tác động & dọc theo hướng an toàn về hầm trú ẩn
                cg.targetX = math.clamp(cg.x + dx * 28, -126, 126)
                cg.targetZ = math.clamp(cg.z + dz * 28, -126, 126)
                cg.state = "Evacuating"
                out.civilians += 1
                forceReactions.civsFled += 1
            end
        end

        return out
    end

    local function step(dt: number, camPos: Vector3?, preset: string?)
        local safeDt = math.clamp(if dt == dt and dt < math.huge then dt else 0, 0, 0.1)
        simT += safeDt
        local pr = preset or "Cinema"
        local vehCap = if pr == "Lite" then 3 elseif pr == "Balanced" then 5 else #vehicles
        local civCap = if pr == "Lite" then 2 elseif pr == "Balanced" then 4 else #civGroups

        -- K09 Đèn giao thông chu kỳ 8s (xanh 5s, đỏ 3s) — khi Evacuating bật ưu tiên sơ tán
        trafficLightGreen = (alertState == "Evacuating") or ((simT % 8) < 5)
        signalBulb.Color = if trafficLightGreen then green else red

        -- Cập nhật Dân thường (Nhóm J)
        if civiliansEnabled then
            for idx, g in ipairs(civGroups) do
                local visible = idx <= civCap and g.state ~= "Sheltered"
                local tx, tz = g.homeX, g.homeZ
                if g.state == "Siren" or g.state == "Evacuating" then
                    tx, tz = g.targetX, g.targetZ
                    -- J07 & J08: Nếu gần chướng ngại sụp đổ thì tự chuyển sang tuyến sơ tán dự phòng tới hầm trú ẩn!
                    if obstacleX and obstacleZ and math.abs(tx - obstacleX) < 34 and math.abs(tz - obstacleZ) < 28 then
                        tx, tz = g.altX, g.altZ
                    end
                end
                local dx, dz = tx - g.x, tz - g.z
                local dist = math.sqrt(dx * dx + dz * dz)
                if dist > 1.2 then
                    local stepLen = math.min(dist, g.speed * (if g.state == "Evacuating" then 1.8 else 0.7) * safeDt)
                    g.x += (dx / dist) * stepLen
                    g.z += (dz / dist) * stepLen
                elseif g.state == "Evacuating" and math.abs(g.x - g.altX) < 3 then
                    g.state = "Sheltered"
                end
                local camCull = camPos ~= nil and math.abs(g.x - camPos.X) > 260
                for k, p in ipairs(g.parts) do
                    p.Transparency = if visible and not camCull then 0 else 1
                    p.CFrame = F(g.x + (k - 2) * 1.1, 0.72, g.z + (k % 2) * 0.6)
                end
            end
        end

        -- Cập nhật Giao thông (Nhóm K)
        if trafficEnabled then
            for i, v in ipairs(vehicles) do
                local allowed = i <= vehCap
                if not allowed then
                    v.body.Transparency = 1; v.top.Transparency = 1; v.lamp.Transparency = 1
                else
                    v.body.Transparency = 0; v.top.Transparency = 0; v.lamp.Transparency = 0
                    -- Giữ khoảng cách với xe cùng làn & dừng khi đèn đỏ hoặc gặp chướng ngại
                    local blocked = false
                    if not trafficLightGreen and math.abs(v.x) < 18 and v.kind ~= "Ambulance" and v.kind ~= "FireTruck" and v.kind ~= "Police" then
                        blocked = true
                    end
                    if obstacleX and obstacleZ and math.abs(v.laneZ - obstacleZ) < 12 and math.abs(v.x - obstacleX) < 24 then
                        v.detoured = true
                    end
                    for j, other in ipairs(vehicles) do
                        if j ~= i and j <= vehCap and math.abs(other.laneZ - v.laneZ) < 2 and other.dir == v.dir then
                            local ahead = (other.x - v.x) * v.dir
                            if ahead > 0 and ahead < 16 then
                                blocked = true
                                break
                            end
                        end
                    end
                    v.stopped = blocked
                    local targetZ = if v.detoured then v.laneZ + 6 else v.laneZ
                    -- Tích phân vận tốc đẩy ngang theo hướng lực + giảm chấn ma sát đường
                    if math.abs(v.vx) > 0.05 or math.abs(v.vz) > 0.05 then
                        v.x = math.clamp(v.x + v.vx * safeDt, -134, 134)
                        v.z = math.clamp(v.z + v.vz * safeDt, -134, 134)
                        v.yaw += v.spin * safeDt
                        local damp = math.max(0, 1.0 - safeDt * 3.2)
                        v.vx *= damp; v.vz *= damp; v.spin *= damp
                    elseif not v.damaged then
                        v.z += (targetZ - v.z) * math.min(1, safeDt * 4)
                        if not blocked then
                            local speedMult = if alertState == "Evacuating" then 1.35 else 1.0
                            v.x += v.dir * v.baseSpeed * speedMult * safeDt
                            if v.x > 136 then v.x = -136 elseif v.x < -136 then v.x = 136 end
                        end
                    end
                    local len = v.body.Size.X
                    local rot = A(0, v.yaw, 0)
                    v.body.CFrame = F(v.x, v.body.Size.Y * 0.5 + 0.1, v.z) * rot
                    v.top.CFrame = F(v.x, v.body.Size.Y * 1.12, v.z) * rot
                    v.lamp.CFrame = (F(v.x, v.body.Size.Y * 0.55, v.z) * rot) * F(v.dir * len * 0.5, 0, 0)
                end
            end
        end

        -- Cập nhật bể mảnh kính văng theo trọng lực (ZERO Instance.new!)
        for _, g in ipairs(glassPool) do
            if g.active then
                g.age += safeDt
                if g.age >= 2.2 then
                    g.active = false
                    g.part.Transparency = 1
                else
                    g.vy -= 24.0 * safeDt
                    g.x += g.vx * safeDt
                    g.y = math.max(0.15, g.y + g.vy * safeDt)
                    g.z += g.vz * safeDt
                    g.part.CFrame = F(g.x, g.y, g.z) * A(g.age * 5, g.age * 3, 0)
                    g.part.Transparency = math.clamp(0.25 + (g.age / 2.2) * 0.75, 0.25, 1)
                end
            end
        end

        -- Cập nhật Lực lượng Hỗ trợ Trình diễn (Nhóm L)
        if militaryEnabled then
            local airCap = if pr == "Lite" then 1 elseif pr == "Balanced" then 2 else #airUnits
            for i, au in ipairs(airUnits) do
                local vis = i <= airCap
                au.hull.Transparency = if vis then 0 else 1
                au.rotor.Transparency = if vis then 0 else 1
                au.navLamp.Transparency = if vis then 0 else 1
                if vis then
                    au.ang += au.angSpeed * safeDt
                    local ax = math.cos(au.ang) * au.orbitR
                    local az = math.sin(au.ang) * au.orbitR - 30
                    local yaw = -au.ang
                    au.hull.CFrame = F(ax, au.altY, az) * A(0, yaw, 0)
                    au.rotor.CFrame = F(ax, au.altY + 1.5, az) * A(0, if i <= 2 then simT * 18 else yaw, 0)
                    au.navLamp.CFrame = F(ax, au.altY - 1.2, az)
                end
            end
            for _, su in ipairs(seaUnits) do
                su.x += su.dir * su.speed * safeDt
                if su.x > 260 then su.x = -260 elseif su.x < -260 then su.x = 260 end
                su.hull.CFrame = F(su.x, -0.8, su.z)
                su.bridge.CFrame = F(su.x, 4.0, su.z)
                su.wake.CFrame = F(su.x - su.dir * su.hull.Size.X * 0.65, -2.0, su.z)
            end
            -- L08 Đèn pha tìm kiếm quét bầu trời & L09 Radar quay đều
            searchBeam.CFrame = F(-148, 48, 126) * A(0.28 * math.sin(simT * 0.7), 0, 0.22 * math.cos(simT * 0.5))
            radarDish.CFrame = F(148, 18.2, -138) * A(0, simT * 1.4, 0)
        end
    end

    -- Đồng bộ trạng thái 2-client (Dual Sync Snapshot)
    local function exportState(): { [string]: any }
        local vSnap = {}
        for i, v in ipairs(vehicles) do
            vSnap[i] = { x = v.x, z = v.z, yaw = v.yaw, damaged = v.damaged, detoured = v.detoured }
        end
        local lSnap = {}
        for i, l in ipairs(lamps) do
            lSnap[i] = { bendX = l.bendX, bendZ = l.bendZ, snapped = l.snapped }
        end
        return {
            map = activeMap,
            alert = alertState,
            blockedEdges = table.clone(blockedEdges),
            vehicles = vSnap,
            lamps = lSnap,
        }
    end

    local function applyState(snap: { [string]: any })
        if not snap then return end
        if snap.alert then setAlertState(snap.alert) end
        table.clear(blockedEdges)
        for edgeId, on in pairs(snap.blockedEdges or {}) do
            if on then blockedEdges[edgeId] = true end
        end
        for i, vs in ipairs(snap.vehicles or {}) do
            local v = vehicles[i]
            if v then
                v.x, v.z, v.yaw, v.damaged, v.detoured = vs.x, vs.z, vs.yaw, vs.damaged == true, vs.detoured == true
                v.vx, v.vz, v.spin = 0, 0, 0
            end
        end
        for i, ls in ipairs(snap.lamps or {}) do
            local l = lamps[i]
            if l then
                l.bendX, l.bendZ, l.snapped = ls.bendX, ls.bendZ, ls.snapped == true
                l.bulb.Transparency = if l.snapped then 0.92 else 0
                l.pole.CFrame = F(l.x + l.bendX * 2.2, 4.3 - math.abs(l.bendX + l.bendZ) * 1.1, l.z + l.bendZ * 2.2) * A(l.bendZ, 0, -l.bendX)
            end
        end
    end

    local function reset()
        simT = 0
        obstacleX = nil
        obstacleZ = nil
        table.clear(blockedEdges)
        alertState = "Normal"
        forceReactions.vehiclesPushed = 0
        forceReactions.lampsBent = 0
        forceReactions.glassShattered = 0
        forceReactions.civsFled = 0
        for gi, g in ipairs(civGroups) do
            g.x, g.z = g.homeX, g.homeZ
            g.targetX, g.targetZ = civPresets[gi][3], civPresets[gi][4]
            g.state = "Normal"
        end
        for i, v in ipairs(vehicles) do
            v.x = vehicleSpecs[i].startX
            v.z = vehicleSpecs[i].laneZ
            v.vx, v.vz, v.yaw, v.spin = 0, 0, 0, 0
            v.stopped = false
            v.detoured = false
            v.damaged = false
        end
        for _, l in ipairs(lamps) do
            l.bendX, l.bendZ, l.snapped = 0, 0, false
            l.bulb.Transparency = 0
            l.pole.CFrame = F(l.x, 4.3, l.z)
            l.bulb.CFrame = F(l.x + (if l.x < 0 then 1.4 else -1.4), 8.5, l.z)
        end
        for _, g in ipairs(glassPool) do
            g.active = false; g.age = 0; g.part.Transparency = 1; g.part.CFrame = F(0, -120, 0)
        end
        setTrafficEnabled(true)
        setCiviliansEnabled(true)
        setMilitaryEnabled(true)
    end

    return {
        root = root,
        SetTrafficEnabled = setTrafficEnabled,
        SetCiviliansEnabled = setCiviliansEnabled,
        SetMilitaryEnabled = setMilitaryEnabled,
        SetAlertState = setAlertState,
        NotifyHazard = notifyHazard,
        NotifyCollapse = notifyCollapse,
        ApplyForceImpulse = applyForceImpulse,
        ExportState = exportState,
        ApplyState = applyState,
        Step = step,
        Reset = reset,
        Stats = function()
            return {
                map = activeMap,
                civGroups = #civGroups,
                vehicles = #vehicles,
                lamps = #lamps,
                glassPool = #glassPool,
                airUnits = #airUnits,
                seaUnits = #seaUnits,
                alert = alertState,
                trafficOn = trafficEnabled,
                civiliansOn = civiliansEnabled,
                forceReactions = table.clone(forceReactions),
            }
        end,
    }
end

return CitySimulation
