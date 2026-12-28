--!strict
-- Hệ thống Thời tiết & Khí quyển độc lập (Nhóm H — H01–H10)
-- 9 trạng thái khí hậu + chuyển mượt H10, tối ưu mưa quanh camera, giới hạn chớp sáng (>=7s) + công tắc tắt chớp, tôn trọng Lite/ReduceFX.
local Kit = require(script.Parent.WorldKit)

local V, F = Kit.V, Kit.F
local rgb = Kit.rgb

local WeatherController = {}

export type WeatherState =
    "Clear"
    | "Cloudy"
    | "LightRain"
    | "HeavyRain"
    | "SeaStorm"
    | "MorningMist"
    | "NightFog"
    | "HighWind"
    | "Thunderstorm"

export type WeatherProfile = {
    rainRate: number,
    windSpeed: number,
    fogStart: number,
    fogEnd: number,
    fogColor: Color3,
    wetness: number,
    waveAmp: number,
    canLightning: boolean,
}

local PROFILES: { [WeatherState]: WeatherProfile } = {
    Clear = { rainRate = 0, windSpeed = 4, fogStart = 280, fogEnd = 1200, fogColor = rgb("8ba9c4"), wetness = 0.05, waveAmp = 0.7, canLightning = false },
    Cloudy = { rainRate = 0, windSpeed = 10, fogStart = 210, fogEnd = 900, fogColor = rgb("7d8fa0"), wetness = 0.15, waveAmp = 0.9, canLightning = false },
    LightRain = { rainRate = 90, windSpeed = 14, fogStart = 175, fogEnd = 780, fogColor = rgb("51677d"), wetness = 0.55, waveAmp = 1.15, canLightning = false },
    HeavyRain = { rainRate = 210, windSpeed = 24, fogStart = 145, fogEnd = 640, fogColor = rgb("334c69"), wetness = 0.90, waveAmp = 1.65, canLightning = false },
    SeaStorm = { rainRate = 240, windSpeed = 36, fogStart = 115, fogEnd = 520, fogColor = rgb("2b434d"), wetness = 1.00, waveAmp = 2.30, canLightning = true },
    MorningMist = { rainRate = 0, windSpeed = 5, fogStart = 140, fogEnd = 720, fogColor = rgb("789ea3"), wetness = 0.35, waveAmp = 0.65, canLightning = false },
    NightFog = { rainRate = 0, windSpeed = 7, fogStart = 120, fogEnd = 560, fogColor = rgb("233447"), wetness = 0.45, waveAmp = 0.80, canLightning = false },
    HighWind = { rainRate = 25, windSpeed = 42, fogStart = 185, fogEnd = 820, fogColor = rgb("64798c"), wetness = 0.30, waveAmp = 1.95, canLightning = false },
    Thunderstorm = { rainRate = 260, windSpeed = 34, fogStart = 125, fogEnd = 560, fogColor = rgb("24364a"), wetness = 1.00, waveAmp = 2.10, canLightning = true },
}

WeatherController.STATES = {
    "Clear", "Cloudy", "LightRain", "HeavyRain", "SeaStorm", "MorningMist", "NightFog", "HighWind", "Thunderstorm",
} :: { WeatherState }

function WeatherController.getProfile(state: WeatherState): WeatherProfile
    return PROFILES[state] or PROFILES.Clear
end

function WeatherController.new(parent: Instance)
    local host = Kit.box(parent, V(160, 1, 160), F(0, 62, 0), rgb("101b29"), nil, nil, 1, false)
    host.Name = "World_WeatherEmitter"
    local emitter = Instance.new("ParticleEmitter")
    emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    emitter.Color = ColorSequence.new(rgb("b6d0e6"))
    emitter.Speed = NumberRange.new(88)
    emitter.Size = NumberSequence.new(0.16)
    emitter.Lifetime = NumberRange.new(0.75)
    emitter.Rate = 0
    emitter.EmissionDirection = Enum.NormalId.Bottom
    emitter.Enabled = false
    emitter.Parent = host

    local curState: WeatherState = "HeavyRain"
    local fromProf = PROFILES.HeavyRain
    local toProf = PROFILES.HeavyRain
    local transT = 1.0
    local transDur = 1.0
    local allowLightning = true
    local lastFlashAt = -99
    local flashAlpha = 0
    local simT = 0
    local curWetness = 0.90
    local curWind = 24
    local curWaveAmp = 1.65

    local function applyBlended(u: number, preset: string, reduceFx: boolean)
        local t = math.clamp(u, 0, 1)
        local rainRate = fromProf.rainRate + (toProf.rainRate - fromProf.rainRate) * t
        curWind = fromProf.windSpeed + (toProf.windSpeed - fromProf.windSpeed) * t
        curWetness = fromProf.wetness + (toProf.wetness - fromProf.wetness) * t
        curWaveAmp = fromProf.waveAmp + (toProf.waveAmp - fromProf.waveAmp) * t
        local fogStart = fromProf.fogStart + (toProf.fogStart - fromProf.fogStart) * t
        local fogEnd = fromProf.fogEnd + (toProf.fogEnd - fromProf.fogEnd) * t
        local fogCol = fromProf.fogColor:Lerp(toProf.fogColor, t)

        -- Tôn trọng Lite / ReduceFX: cắt sạch hoặc giảm mạnh hạt mưa và đảm bảo tầm nhìn chiến đấu
        local mult = if preset == "Lite" or reduceFx then 0 elseif preset == "Balanced" then 0.55 else 1.0
        emitter.Rate = rainRate * mult
        emitter.Enabled = emitter.Rate > 1

        local L = game:GetService("Lighting")
        L.FogStart = if preset == "Lite" then math.max(165, fogStart) else fogStart
        L.FogEnd = if preset == "Lite" then math.max(760, fogEnd) else fogEnd
        L.FogColor = fogCol
    end

    local function setWeather(state: WeatherState, preset: string?, reduceFx: boolean?)
        local prof = PROFILES[state] or PROFILES.Clear
        curState = state
        fromProf = prof
        toProf = prof
        transT = 1.0
        transDur = 1.0
        applyBlended(1.0, preset or "Cinema", reduceFx == true)
    end

    -- H10: Chuyển thời tiết mượt theo thời gian
    local function transitionTo(state: WeatherState, durationSec: number?)
        local prof = PROFILES[state] or PROFILES.Clear
        curState = state
        fromProf = toProf
        toProf = prof
        transDur = math.max(0.05, durationSec or 3.0)
        transT = 0.0
    end

    local function setLightningEnabled(enabled: boolean)
        allowLightning = enabled
        if not enabled then flashAlpha = 0 end
    end

    local function step(dt: number, camPos: Vector3?, preset: string?, reduceFx: boolean?)
        local safeDt = math.clamp(if dt == dt and dt < math.huge then dt else 0, 0, 0.1)
        simT += safeDt
        local pr = preset or "Cinema"
        local rfx = reduceFx == true
        if camPos then
            -- Giữ khối hạt mưa bám gọn quanh người quan sát -> tối ưu số hạt!
            host.CFrame = F(camPos.X, math.max(52, camPos.Y + 42), camPos.Z)
        end
        if transT < 1.0 then
            transT = math.min(1.0, transT + safeDt / transDur)
            applyBlended(transT, pr, rfx)
        end
        -- H09: Giới hạn tần suất chớp sáng (>= 7.5s giữa 2 tia), tự tắt khi ReduceFX hoặc allowLightning=false
        if allowLightning and not rfx and pr ~= "Lite" and toProf.canLightning then
            if simT - lastFlashAt >= 7.5 then
                lastFlashAt = simT
                flashAlpha = 0.55
            end
        end
        if flashAlpha > 0 then
            flashAlpha = math.max(0, flashAlpha - safeDt * 2.8)
        end
    end

    local function reset()
        flashAlpha = 0
        lastFlashAt = -99
        setWeather("HeavyRain", "Cinema", false)
    end

    return {
        host = host,
        SetWeather = setWeather,
        TransitionTo = transitionTo,
        SetLightningEnabled = setLightningEnabled,
        Step = step,
        Reset = reset,
        GetState = function()
            return {
                weather = curState,
                windSpeed = curWind,
                wetness = curWetness,
                waveAmp = curWaveAmp,
                lightningFlash = flashAlpha,
                allowLightning = allowLightning,
            }
        end,
    }
end

return WeatherController
