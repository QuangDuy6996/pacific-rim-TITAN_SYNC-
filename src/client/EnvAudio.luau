--!strict
-- Hệ thống Âm thanh Môi trường Không gian theo Vùng độc lập (Nhóm P — P01–P10)
-- Ambient loops (gió cao ốc, mưa kim loại, sóng biển, cảng công nghiệp, giao thông, Hangar) + One-shot pooled (còi sơ tán, trực thăng, công trình sụp đổ),
-- distance attenuation, chuyển vùng mượt & giới hạn số kênh đồng thời (không đụng tiếng robot/Kaiju/combat của Claude!).
local EnvAudio = {}

export type ZoneId = "Hangar" | "Harbor" | "CityCanyon" | "OpenOcean"
export type OneShotKind = "EvacSiren" | "HeliPass" | "ShipHorn" | "BuildingCollapse" | "Thunder"

local MAX_ACTIVE_SOUNDS = 4

local ZONE_MIX: { [ZoneId]: { wind: number, rain: number, ocean: number, port: number, traffic: number, hangar: number } } = {
    Hangar = { wind = 0.05, rain = 0.15, ocean = 0.05, port = 0.20, traffic = 0.00, hangar = 0.65 },
    Harbor = { wind = 0.25, rain = 0.45, ocean = 0.40, port = 0.55, traffic = 0.15, hangar = 0.05 },
    CityCanyon = { wind = 0.45, rain = 0.35, ocean = 0.10, port = 0.10, traffic = 0.55, hangar = 0.00 },
    OpenOcean = { wind = 0.40, rain = 0.30, ocean = 0.70, port = 0.05, traffic = 0.00, hangar = 0.00 },
}

function EnvAudio.zoneForPosition(mapId: string, x: number, z: number): ZoneId
    if mapId == "Shanghai" and z >= 126 then
        return "Hangar"
    elseif mapId == "HaLong" then
        return "OpenOcean"
    elseif mapId == "NewYork" and z > -40 then
        return "CityCanyon"
    end
    return "Harbor"
end

function EnvAudio.attenuate(dist: number, maxDist: number): number
    if dist <= 0 then return 1 end
    if dist >= maxDist then return 0 end
    local u = 1 - dist / maxDist
    return u * u
end

function EnvAudio.new(parent: Instance)
    local folder = Instance.new("Folder")
    folder.Name = "World_EnvAudio"
    folder.Parent = parent

    local masterVol = 0.7
    local muted = false
    local curZone: ZoneId = "Harbor"
    local curMix = table.clone(ZONE_MIX.Harbor)
    local activeChannels = 0
    local oneShotPool: { { kind: OneShotKind, vol: number, life: number, maxLife: number, sound: any } } = {}

    local function makeSound(name: string, looped: boolean)
        local ok, s = pcall(function()
            local snd = Instance.new("Sound")
            snd.Name = name
            snd.Looped = looped
            snd.Volume = 0
            snd.Parent = folder
            return snd
        end)
        return if ok then s else { Volume = 0, Playing = false }
    end

    -- 6 kênh ambient nhẹ (chỉ bật tối đa 4 kênh lớn nhất đồng thời để tránh lẫn âm!)
    local loops = {
        wind = makeSound("Amb_Wind", true),
        rain = makeSound("Amb_RainMetal", true),
        ocean = makeSound("Amb_OceanWaves", true),
        port = makeSound("Amb_IndustrialPort", true),
        traffic = makeSound("Amb_CityTraffic", true),
        hangar = makeSound("Amb_HangarHum", true),
    }

    -- Pool 4 one-shot không cấp phát mới khi có sự kiện
    for i = 1, 4 do
        table.insert(oneShotPool, {
            kind = "EvacSiren",
            vol = 0,
            life = 0,
            maxLife = 0,
            sound = makeSound("EnvOneShot_" .. i, false),
        })
    end
    local shotCursor = 0

    local function playOneShot(kind: OneShotKind, distFromListener: number?, maxDist: number?)
        if muted then return end
        local atten = EnvAudio.attenuate(distFromListener or 0, maxDist or 260)
        if atten <= 0.02 then return end
        shotCursor = (shotCursor % #oneShotPool) + 1
        local slot = oneShotPool[shotCursor]
        slot.kind = kind
        slot.vol = atten * masterVol
        slot.life = 0
        slot.maxLife = if kind == "BuildingCollapse" then 3.2 elseif kind == "EvacSiren" then 4.0 else 2.2
        slot.sound.Volume = slot.vol
    end

    local function step(dt: number, mapId: string, listenerPos: Vector3?, rainStrength: number?, isLite: boolean?)
        local safeDt = math.clamp(if dt == dt and dt < math.huge then dt else 0, 0, 0.1)
        local lx = if listenerPos then listenerPos.X else 0
        local lz = if listenerPos then listenerPos.Z else 47
        curZone = EnvAudio.zoneForPosition(mapId, lx, lz)
        local target = ZONE_MIX[curZone]
        local rainMul = math.clamp(rainStrength or 0.5, 0, 1.5)
        local alpha = math.min(1, safeDt * 2.5)
        local scale = if muted then 0 elseif isLite then masterVol * 0.65 else masterVol

        local ranked: { { key: string, val: number } } = {}
        for k, v in pairs(target) do
            local goal = if k == "rain" then v * rainMul else v
            curMix[k] = curMix[k] + (goal - curMix[k]) * alpha
            table.insert(ranked, { key = k, val = curMix[k] * scale })
        end
        table.sort(ranked, function(a, b) return a.val > b.val end)
        activeChannels = 0
        for i, item in ipairs(ranked) do
            local snd = (loops :: any)[item.key]
            if i <= MAX_ACTIVE_SOUNDS and item.val > 0.02 then
                snd.Volume = item.val
                activeChannels += 1
            else
                snd.Volume = 0
            end
        end
        for _, slot in ipairs(oneShotPool) do
            if slot.maxLife > 0 then
                slot.life += safeDt
                if slot.life >= slot.maxLife then
                    slot.maxLife = 0
                    slot.sound.Volume = 0
                else
                    slot.sound.Volume = slot.vol * (1 - slot.life / slot.maxLife)
                end
            end
        end
    end

    local function reset()
        for _, slot in ipairs(oneShotPool) do
            slot.maxLife = 0
            slot.sound.Volume = 0
        end
    end

    return {
        folder = folder,
        SetVolume = function(v: number) masterVol = math.clamp(v, 0, 1) end,
        SetMuted = function(m: boolean) muted = m end,
        PlayOneShot = playOneShot,
        Step = step,
        Reset = reset,
        GetState = function()
            return { zone = curZone, activeLoops = activeChannels, muted = muted, volume = masterVol }
        end,
    }
end

return EnvAudio
