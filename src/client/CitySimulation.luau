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
    dir: number,
    speed: number,
    baseSpeed: number,
    stopped: boolean,
    detoured: boolean,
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

function CitySimulation.new(parent: Instance)
    local root = Instance.new("Folder")
    root.Name = "World_CitySimulation"
    root.Parent = parent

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
            laneZ = vs.laneZ, x = vs.startX, dir = vs.dir,
            speed = vs.spd, baseSpeed = vs.spd, stopped = false, detoured = false,
        })
    end
    -- Đèn giao thông điều tiết giao lộ (X = 0, Z = 75)
    local signalBulb = Kit.box(trafficFolder, V(1.2, 1.2, 1.2), F(0, 9.5, 75), green, glow, "Ball")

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
                    local curZ = if v.detoured then v.laneZ + 6 else v.laneZ
                    if not blocked then
                        local speedMult = if alertState == "Evacuating" then 1.35 else 1.0
                        v.x += v.dir * v.baseSpeed * speedMult * safeDt
                        if v.x > 136 then v.x = -136 elseif v.x < -136 then v.x = 136 end
                    end
                    local len = v.body.Size.X
                    v.body.CFrame = F(v.x, v.body.Size.Y * 0.5 + 0.1, curZ)
                    v.top.CFrame = F(v.x, v.body.Size.Y * 1.12, curZ)
                    v.lamp.CFrame = F(v.x + v.dir * len * 0.5, v.body.Size.Y * 0.55, curZ)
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

    local function reset()
        simT = 0
        obstacleX = nil
        obstacleZ = nil
        alertState = "Normal"
        for _, g in ipairs(civGroups) do
            g.x, g.z = g.homeX, g.homeZ
            g.state = "Normal"
        end
        for i, v in ipairs(vehicles) do
            v.x = vehicleSpecs[i].startX
            v.stopped = false
            v.detoured = false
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
        Step = step,
        Reset = reset,
        Stats = function()
            return {
                civGroups = #civGroups,
                vehicles = #vehicles,
                airUnits = #airUnits,
                seaUnits = #seaUnits,
                alert = alertState,
                trafficOn = trafficEnabled,
                civiliansOn = civiliansEnabled,
            }
        end,
    }
end

return CitySimulation
