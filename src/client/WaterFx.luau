--!strict
-- Hệ thống Tương tác Mặt nước cho Robot khổng lồ (học từ Video 1, 100% Static Object Pooling + BulkMoveTo):
-- Đứng yên (sóng nhỏ quanh chân), Bước chân (sóng lan + bọt + tia nước + giọt rơi), Chạy (wake chữ V),
-- Dash (vệt nước tách sóng), Ngã / Boss trồi lên (sóng xung kích mặt nước).
-- Chỉ kích hoạt trên vùng ngập thực tế: |x| > 70 khi s.flood hoặc nhánh Rail, đúng mép nước của Port và luật chậm
-- của server, hoặc vùng biển ngoài cầu cảng. Sóng bước chân mọc đúng lúc, đúng chỗ bàn chân đặt xuống.
local W = require(script.Parent.Port)
local M = require(script.Parent.AnimMath)

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromHex
local colFoam = rgb("d8f6ff")
local colSpray = rgb("8ee6ff")
local colWake = rgb("58c8eb")
local HIDDEN = F(0, -140, 0)

local WaterFx = {}

-- Xác định độ ngập thực tế tại tọa độ (x, z) từ dữ liệu môi trường của server (không tạo nước trên nền khô!)
function WaterFx.waterDepthAt(s: any?, x: number, z: number): number
    if not s then
        return 0
    end
    local ax = math.abs(x)
    local az = math.abs(z)
    if ax > 148 or az > 156 then
        return 4.5
    end
    if (s.flood == true or s.branch == "Rail") and ax > 70 then
        return 2.0
    end
    return 0
end

type RingSlot = {
    active: boolean,
    t0: number,
    dur: number,
    ox: number,
    oz: number,
    y: number,
    r0: number,
    r1: number,
    part: Part,
}

type DropSlot = {
    active: boolean,
    t0: number,
    dur: number,
    ox: number,
    oy: number,
    oz: number,
    vx: number,
    vy: number,
    vz: number,
    grav: number,
    sz: number,
    part: Part,
}

WaterFx.sea = nil :: (() -> number?)? -- as in MechFx
function WaterFx.new()
    local folder = Instance.new("Folder")
    folder.Name = "WaterInteractionPool"
    folder.Parent = workspace

    local RING_COUNT = 8
    local DROP_COUNT = 24
    local rings: { RingSlot } = {}
    local drops: { DropSlot } = {}
    local moveParts: { BasePart } = {}
    local moveFrames: { CFrame } = {}

    for i = 1, RING_COUNT do
        local p = W.box(folder, V(0.16, 4, 4), HIDDEN, colFoam, Enum.Material.Neon, "Tube")
        p.Transparency = 1
        rings[i] = { active = false, t0 = -10, dur = 0.7, ox = 0, oz = 0, y = 2.05, r0 = 3, r1 = 14, part = p }
    end
    for i = 1, DROP_COUNT do
        local p = W.box(folder, V(0.65, 0.65, 1.4), HIDDEN, colSpray, Enum.Material.Neon, "Ball")
        p.Transparency = 1
        drops[i] = { active = false, t0 = -10, dur = 0.55, ox = 0, oy = 2, oz = 0, vx = 0, vy = 0, vz = 0, grav = 28, sz = 0.9, part = p }
    end

    local ringCur = 1
    local dropCur = 1
    local lastIdleRipple = -5
    local lastWakeEmit = -5
    local lastFalls = -1
    local lastDashAt = -5
    local lastDive = false
    local lastDown = false

    local function spawnRing(now: number, ox: number, oz: number, y: number, r0: number, r1: number, dur: number, color: Color3)
        local sea = WaterFx.sea and WaterFx.sea()
        if sea then y = math.max(y, sea + 0.12) end
        local slot = rings[ringCur]
        ringCur = ringCur % RING_COUNT + 1
        slot.active = true
        slot.t0 = now
        slot.dur = dur
        slot.ox, slot.oz, slot.y = ox, oz, y
        slot.r0, slot.r1 = r0, r1
        slot.part.Color = color
    end

    local function spawnDrop(
        now: number,
        ox: number,
        oy: number,
        oz: number,
        vx: number,
        vy: number,
        vz: number,
        dur: number,
        grav: number,
        sz: number,
        color: Color3
    )
        local slot = drops[dropCur]
        dropCur = dropCur % DROP_COUNT + 1
        slot.active = true
        slot.t0 = now
        slot.dur = dur
        slot.ox, slot.oy, slot.oz = ox, oy, oz
        slot.vx, slot.vy, slot.vz = vx, vy, vz
        slot.grav = grav
        slot.sz = sz
        slot.part.Color = color
    end

    local function burstRadial(now: number, x: number, y: number, z: number, count: number, speed: number, upSpeed: number, dur: number, sz: number)
        for i = 1, count do
            local ang = (i / count) * math.pi * 2 + now * 2.1
            spawnDrop(
                now,
                x + math.cos(ang) * 2.2,
                y,
                z + math.sin(ang) * 2.2,
                math.cos(ang) * speed,
                upSpeed + (i % 3) * 3.5,
                math.sin(ang) * speed,
                dur,
                32,
                sz,
                if i % 2 == 0 then colFoam else colSpray
            )
        end
    end

    -- body: thân máy như đang vẽ (vị trí, hướng, nhịp chân). t: giờ trận đang vẽ.
    return function(s: any?, m: any?, now: number, lite: boolean, reduceFx: boolean?, body: any?, t: number?)
        local lowFx = lite or reduceFx == true
        if not s or not m or not body then
            lastFalls = -1
            lastDive = false
            lastDown = false
            table.clear(moveParts)
            table.clear(moveFrames)
            for i = 1, RING_COUNT do
                if rings[i].active then
                    rings[i].active = false
                    rings[i].part.Transparency = 1
                    table.insert(moveParts, rings[i].part)
                    table.insert(moveFrames, HIDDEN)
                end
            end
            for i = 1, DROP_COUNT do
                if drops[i].active then
                    drops[i].active = false
                    drops[i].part.Transparency = 1
                    table.insert(moveParts, drops[i].part)
                    table.insert(moveFrames, HIDDEN)
                end
            end
            if #moveParts > 0 then
                workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
            end
            return
        end

        local simNow = t or s.t
        local feet = body.gait
        local bx, bz = body.x, body.z
        local depth = WaterFx.waterDepthAt(s, bx, bz)
        local waterY = if depth >= 4 then 0.25 else 2.08
        -- Nước rẽ theo hướng thân máy thật sự đi, kể cả khi đi ngang hay lùi
        local walk = feet.pace
        local fwdX, fwdZ = feet.dirX, feet.dirZ
        local rightX, rightZ = -fwdZ, fwdX

        -- 2. Bước chân trong nước: đẩy nước 2 bên, vòng sóng lan, bọt & giọt rơi khi nhấc chân
        if feet.falls ~= lastFalls then
            local first = lastFalls < 0
            lastFalls = feet.falls
            local fx, fz = feet.fallX, feet.fallZ
            local footDepth = WaterFx.waterDepthAt(s, fx, fz)
            if not first and footDepth > 0 and (m.hp or 1) > 0 then
                local footY = if footDepth >= 4 then 0.25 else 2.08
                spawnRing(now, fx, fz, footY, 3.6, 9 + walk * 6.5, 0.72, colFoam)
                local dropN = if lowFx or feet.fallPower < 0.5 then 2 else 6
                for k = 1, dropN do
                    local sgn = if k % 2 == 0 then 1 else -1
                    spawnDrop(
                        now,
                        fx + rightX * sgn * 1.4,
                        footY + 0.5,
                        fz + rightZ * sgn * 1.4,
                        fwdX * (8 + walk * 10) + rightX * sgn * (9 + k * 1.8),
                        8.5 + (k % 3) * 3.2,
                        fwdZ * (8 + walk * 10) + rightZ * sgn * (9 + k * 1.8),
                        0.55,
                        28,
                        0.95,
                        if k % 2 == 0 then colFoam else colSpray
                    )
                end
                -- Giọt nước chảy xuống từ chân kia đang nhấc lên
                local other = feet.feet[-feet.fallSide]
                if not lowFx and not other.planted then
                    spawnDrop(now, other.x, footY + 1 + other.lift, other.z, 0, -2.5, 0, 0.42, 24, 0.62, colFoam)
                end
            end
        end

        if depth > 0 then
            -- 1. Đứng yên trong nước: vòng sóng nhỏ quanh từng bàn chân
            if not feet.moving and not feet.air and now - lastIdleRipple >= (if lowFx then 1.35 else 0.72) then
                lastIdleRipple = now
                local f = feet.feet[if (math.floor(now * 2) % 2) == 0 then -1 else 1]
                spawnRing(now, f.x, f.z, waterY, 2.8, 7.6, 0.85, colWake)
            end

            -- 3. Chạy nhanh & Dash: wake chữ V phía sau + vệt nước kéo dài tách sóng 2 bên
            local dashing = (m.dash or 0) > simNow
            if dashing and now - lastDashAt >= (if lowFx then 0.18 else 0.08) then
                lastDashAt = now
                spawnRing(now, bx - fwdX * 3.2, bz - fwdZ * 3.2, waterY, 5.2, 22.0, 0.55, colFoam)
                local sprayN = if lowFx then 2 else 4
                for k = 1, sprayN do
                    local sgn = if k % 2 == 0 then 1 else -1
                    spawnDrop(
                        now,
                        bx + rightX * sgn * 4.0 - fwdX * 2.5,
                        waterY + 0.8,
                        bz + rightZ * sgn * 4.0 - fwdZ * 2.5,
                        rightX * sgn * 20 - fwdX * 14,
                        10 + (k % 2) * 5,
                        rightZ * sgn * 20 - fwdZ * 14,
                        0.52,
                        30,
                        1.15,
                        colFoam
                    )
                end
            elseif walk >= 0.45 and not lowFx and now - lastWakeEmit >= 0.16 then
                lastWakeEmit = now
                for _, sgn in ipairs({ -1, 1 }) do
                    spawnDrop(
                        now,
                        bx - fwdX * 4.2 + rightX * sgn * 3.4,
                        waterY + 0.3,
                        bz - fwdZ * 4.2 + rightZ * sgn * 3.4,
                        rightX * sgn * (6 + walk * 6) - fwdX * (5 + walk * 6),
                        4.2 + walk * 3.0,
                        rightZ * sgn * (6 + walk * 6) - fwdZ * (5 + walk * 6),
                        0.48,
                        20,
                        0.85,
                        colWake
                    )
                end
            end

            -- 4. Robot bị đánh ngã trong nước -> sóng xung kích mặt nước + tia nước bán kính
            local isDown = (m.hp or 1) <= 0
            if isDown and not lastDown then
                spawnRing(now, bx, bz, waterY, 6.0, 28.0, 0.95, colFoam)
                burstRadial(now, bx, waterY + 0.6, bz, if lowFx then 4 else 10, 18, 12, 0.65, 1.2)
            end
            lastDown = isDown
        else
            lastDown = (m.hp or 1) <= 0
        end

        -- 5. Boss Leviathan lặn / trồi trong vùng ngập. Trên sàn khô Effects vẽ đất đá, không có nước.
        local e = s.enemy
        local isDive = e ~= nil and e.state == "Dive"
        local diveDepth = if e then WaterFx.waterDepthAt(s, e.x, e.z) else 0
        if e and diveDepth > 0 and ((isDive and not lastDive) or (not isDive and lastDive and e.hp > 0)) then
            local eY = if diveDepth >= 4 then 0.27 else 2.1
            spawnRing(now, e.x, e.z, eY, 8.0, 44.0, 1.05, colFoam)
            burstRadial(now, e.x, eY + 1.0, e.z, if lowFx then 6 else 14, 26, 18, 0.78, 1.45)
        end
        lastDive = isDive

        -- Cập nhật vị trí toàn bộ bể nước bằng 1 lệnh BulkMoveTo duy nhất (zero runtime allocation)
        table.clear(moveParts)
        table.clear(moveFrames)
        for i = 1, RING_COUNT do
            local r = rings[i]
            if r.active then
                local u = (now - r.t0) / r.dur
                if u >= 1 then
                    r.active = false
                    r.part.Transparency = 1
                    table.insert(moveParts, r.part)
                    table.insert(moveFrames, HIDDEN)
                else
                    local rad = M.lerp(r.r0, r.r1, 1 - (1 - u) * (1 - u))
                    r.part.Size = V(0.14, rad * 2, rad * 2)
                    r.part.Transparency = 0.25 + u * 0.75
                    table.insert(moveParts, r.part)
                    table.insert(moveFrames, F(r.ox, r.y, r.oz) * A(0, 0, math.pi / 2))
                end
            end
        end
        for i = 1, DROP_COUNT do
            local d = drops[i]
            if d.active then
                local dtA = now - d.t0
                local u = dtA / d.dur
                if u >= 1 then
                    d.active = false
                    d.part.Transparency = 1
                    table.insert(moveParts, d.part)
                    table.insert(moveFrames, HIDDEN)
                else
                    local px = d.ox + d.vx * dtA
                    local py = math.max(0.2, d.oy + d.vy * dtA - 0.5 * d.grav * dtA * dtA)
                    local pz = d.oz + d.vz * dtA
                    local sc = d.sz * (1 + u * 0.65)
                    d.part.Size = V(sc, sc, sc * 1.25)
                    d.part.Transparency = 0.18 + u * 0.82
                    table.insert(moveParts, d.part)
                    table.insert(moveFrames, F(px, py, pz))
                end
            end
        end
        if #moveParts > 0 then
            workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
        end
    end
end

return WaterFx
