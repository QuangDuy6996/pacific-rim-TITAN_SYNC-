--!strict
-- Hệ thống Đại dương & Tương tác Mặt nước độc lập (Nhóm G — G01–G10)
-- Object pooling 100% (zero runtime Instance.new), sóng nhiều lớp, thủy triều trình diễn, bọt ven bờ, phản ứng thời tiết & tối ưu Mobile/Lite.
-- API chuẩn bàn giao Claude: GetWaterHeight, GetWaterDepth, SampleSurface, SpawnRipple, SpawnWake, SpawnWaterImpact.
local Kit = require(script.Parent.WorldKit)
local Meta = require(script.Parent.WorldMeta)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb
local glow = Kit.mat.glow

local OceanController = {}

type RippleSlot = {
    part: Part,
    active: boolean,
    x: number,
    z: number,
    baseR: number,
    maxR: number,
    life: number,
    maxLife: number,
}

type WakeSlot = {
    part: Part,
    active: boolean,
    x: number,
    z: number,
    dx: number,
    dz: number,
    speed: number,
    life: number,
    maxLife: number,
}

local MAX_RIPPLES = 16
local MAX_WAKES = 12

function OceanController.new(parent: Instance, mapId: Meta.MapId)
    local folder = Instance.new("Folder")
    folder.Name = "World_OceanFX"
    folder.Parent = parent

    local ripples: { RippleSlot } = {}
    local wakes: { WakeSlot } = {}
    local foamWhite = rgb("eef8fc")
    local wakeCyan = rgb("74e7f5")

    for i = 1, MAX_RIPPLES do
        local p = Kit.box(folder, V(0.14, 4, 4), F(0, -120, 0) * A(0, 0, math.pi / 2), foamWhite, glow, "Tube", 1, false)
        p.Name = "OceanRipple_" .. i
        table.insert(ripples, { part = p, active = false, x = 0, z = 0, baseR = 4, maxR = 24, life = 0, maxLife = 1.4 })
    end
    for i = 1, MAX_WAKES do
        local p = Kit.box(folder, V(3.0, 0.25, 14.0), F(0, -120, 0), wakeCyan, glow, nil, 1, false)
        p.Name = "OceanWake_" .. i
        table.insert(wakes, { part = p, active = false, x = 0, z = 0, dx = 0, dz = 1, speed = 8, life = 0, maxLife = 2.0 })
    end

    local currentMap: Meta.MapId = mapId
    local tideOffset = 0.0
    local weatherAmp = 1.0 -- 0.6 calm, 1.0 normal, 2.2 storm
    local rCursor = 0
    local wCursor = 0

    local function setMap(id: Meta.MapId)
        currentMap = id
    end

    local function setTide(offsetStuds: number)
        tideOffset = math.clamp(offsetStuds, -1.2, 1.4)
    end

    local function setWeatherIntensity(mult: number)
        weatherAmp = math.clamp(mult, 0.4, 2.6)
    end

    -- G02 & G08: Sóng biển nhiều lớp + thủy triều trình diễn (hàm toán học xác định, an toàn NaN/inf)
    local function getWaterHeight(x: number, z: number, t: number?): number
        local tm = if t and t == t and t < math.huge then t else 0
        local baseY = Meta.get(currentMap).waterY + tideOffset
        local wave1 = math.sin(x * 0.045 + tm * 1.4) * 0.34
        local wave2 = math.cos(z * 0.062 - tm * 1.1) * 0.22
        local chop = math.sin((x + z) * 0.11 + tm * 2.3) * 0.10
        return baseY + (wave1 + wave2 + chop) * weatherAmp
    end

    -- G01: Độ sâu nước theo vị trí địa lý từng bản đồ (studs dưới mặt nước)
    local function getWaterDepth(x: number, z: number): number
        local ax, az = math.abs(x), math.abs(z)
        if currentMap == "HaLong" then
            if z >= 124 and ax <= 44 then return 2.5 end -- vùng cạn ven bến nổi & làng nổi
            if ax < 70 and az < 150 then return 9.0 end  -- luồng trung bình
            return 28.0                                   -- vịnh sâu
        elseif currentMap == "NewYork" then
            if x <= -144 or x >= 175 then return 22.0 end
            return 0.0
        else
            if ax > 150 or az > 158 then return 18.0 end
            return 0.0
        end
    end

    local function sampleSurface(x: number, z: number, flooded: boolean?): (number, Meta.SurfaceKind, number)
        local y, kind = Meta.sampleSurface(currentMap, x, z, flooded)
        return y + (if kind == "open_water" or kind == "channel" then tideOffset else 0), kind, getWaterDepth(x, z)
    end

    local function maxBudget(preset: string?): (number, number)
        if preset == "Lite" then return 6, 4 elseif preset == "Balanced" then return 10, 8 end
        return MAX_RIPPLES, MAX_WAKES
    end

    -- G05: Sóng lan tỏa tại điểm tiếp xúc (bước chân robot / vật rơi)
    local function spawnRipple(x: number, z: number, radius: number?, preset: string?)
        local maxR = maxBudget(preset)
        rCursor = (rCursor % maxR) + 1
        local slot = ripples[rCursor]
        local rad = math.clamp(radius or 14, 4, 48)
        slot.active = true
        slot.x, slot.z = x, z
        slot.baseR = rad * 0.35
        slot.maxR = rad
        slot.life = 0
        slot.maxLife = 1.2 + rad * 0.03
        slot.part.Transparency = 0.22
    end

    -- G06 & G07: Vệt sóng phía sau tàu hoặc Boss di chuyển dưới mặt nước
    local function spawnWake(x: number, z: number, dirX: number, dirZ: number, speed: number?, preset: string?)
        local _, maxW = maxBudget(preset)
        wCursor = (wCursor % maxW) + 1
        local slot = wakes[wCursor]
        local mag = math.sqrt(dirX * dirX + dirZ * dirZ)
        local ndx, ndz = if mag > 0.001 then dirX / mag else 0, if mag > 0.001 then dirZ / mag else 1
        slot.active = true
        slot.x, slot.z = x, z
        slot.dx, slot.dz = ndx, ndz
        slot.speed = math.clamp(speed or 10, 2, 40)
        slot.life = 0
        slot.maxLife = 1.8
        slot.part.Transparency = 0.28
    end

    -- G05 & G07: Tác động mạnh lên mặt nước (Boss trồi lên / robot ngã / đòn hạng nặng)
    local function spawnWaterImpact(x: number, z: number, strength: number?, preset: string?)
        local s = math.clamp(strength or 1.0, 0.3, 3.0)
        spawnRipple(x, z, 18 * s, preset)
        spawnRipple(x + 3, z - 3, 28 * s, preset)
        spawnWake(x, z, 0.5, 0.86, 12 * s, preset)
        spawnWake(x, z, -0.5, 0.86, 12 * s, preset)
    end

    local function step(dt: number, t: number?)
        local safeDt = math.clamp(if dt == dt and dt < math.huge then dt else 0, 0, 0.1)
        local tm = if t and t == t and t < math.huge then t else 0
        for _, r in ipairs(ripples) do
            if r.active then
                r.life += safeDt
                if r.life >= r.maxLife then
                    r.active = false
                    r.part.Transparency = 1
                    r.part.CFrame = F(0, -120, 0)
                else
                    local u = r.life / r.maxLife
                    local d = (r.baseR + (r.maxR - r.baseR) * u) * 2
                    local wy = getWaterHeight(r.x, r.z, tm) + 0.22
                    r.part.Size = V(0.14, d, d)
                    r.part.Transparency = 0.22 + u * 0.76
                    r.part.CFrame = F(r.x, wy, r.z) * A(0, 0, math.pi / 2)
                end
            end
        end
        for _, w in ipairs(wakes) do
            if w.active then
                w.life += safeDt
                if w.life >= w.maxLife then
                    w.active = false
                    w.part.Transparency = 1
                    w.part.CFrame = F(0, -120, 0)
                else
                    local u = w.life / w.maxLife
                    w.x += w.dx * w.speed * safeDt * 0.35
                    w.z += w.dz * w.speed * safeDt * 0.35
                    local wy = getWaterHeight(w.x, w.z, tm) + 0.18
                    local yaw = math.atan2(w.dx, w.dz)
                    w.part.Size = V(3.0 + u * 8.0, 0.24, 12.0 + u * 10.0)
                    w.part.Transparency = 0.28 + u * 0.70
                    w.part.CFrame = F(w.x, wy, w.z) * A(0, yaw, 0)
                end
            end
        end
    end

    local function reset()
        tideOffset = 0
        weatherAmp = 1.0
        for _, r in ipairs(ripples) do
            r.active = false
            r.part.Transparency = 1
            r.part.CFrame = F(0, -120, 0)
        end
        for _, w in ipairs(wakes) do
            w.active = false
            w.part.Transparency = 1
            w.part.CFrame = F(0, -120, 0)
        end
    end

    return {
        folder = folder,
        SetMap = setMap,
        SetTide = setTide,
        SetWeatherIntensity = setWeatherIntensity,
        GetWaterHeight = getWaterHeight,
        GetWaterDepth = getWaterDepth,
        SampleSurface = sampleSurface,
        SpawnRipple = spawnRipple,
        SpawnWake = spawnWake,
        SpawnWaterImpact = spawnWaterImpact,
        Step = step,
        Reset = reset,
        PoolSize = function(): number return MAX_RIPPLES + MAX_WAKES end,
    }
end

return OceanController
