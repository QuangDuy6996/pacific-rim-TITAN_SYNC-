--!strict
-- Hệ thống Ánh sáng Điện ảnh & Phân vùng Nguồn điện độc lập (Nhóm I — I01–I10)
-- 10 kịch bản ánh sáng + 6 vùng điện (Hangar, Docks, Residential, FinancialDistrict, Bridge, EvacuationRoute) tắt/bật/phục hồi độc lập.
local Kit = require(script.Parent.WorldKit)
local rgb = Kit.rgb

local LightingZones = {}

export type TimePreset = "Dawn" | "Day" | "Sunset" | "Dusk" | "CityNight" | "IndustrialPort" | "RedAlert" | "ZoneBlackout" | "Emergency" | "PowerRestore"
export type PowerZone = "Hangar" | "Docks" | "Residential" | "FinancialDistrict" | "Bridge" | "EvacuationRoute"

LightingZones.TIME_PRESETS = {
    "Dawn", "Day", "Sunset", "Dusk", "CityNight", "IndustrialPort", "RedAlert", "ZoneBlackout", "Emergency", "PowerRestore",
} :: { TimePreset }

LightingZones.ZONES = {
    "Hangar", "Docks", "Residential", "FinancialDistrict", "Bridge", "EvacuationRoute",
} :: { PowerZone }

local LIGHTING_TABLE: { [TimePreset]: { clock: number, bright: number, amb: Color3, outAmb: Color3, fog: Color3 } } = {
    Dawn = { clock = 6.35, bright = 2.05, amb = rgb("7d8fa6"), outAmb = rgb("b89f8e"), fog = rgb("6c7c91") },
    Day = { clock = 13.5, bright = 2.65, amb = rgb("94a3b2"), outAmb = rgb("b4c2d0"), fog = rgb("8ca0b5") },
    Sunset = { clock = 17.85, bright = 2.35, amb = rgb("80656a"), outAmb = rgb("bd8668"), fog = rgb("70525c") },
    Dusk = { clock = 18.6, bright = 1.75, amb = rgb("5c5c72"), outAmb = rgb("7d6f7e"), fog = rgb("434459") },
    CityNight = { clock = 22.5, bright = 1.35, amb = rgb("4c637a"), outAmb = rgb("627b94"), fog = rgb("22354a") },
    IndustrialPort = { clock = 5.95, bright = 2.15, amb = rgb("7891aa"), outAmb = rgb("90a8bf"), fog = rgb("334c69") },
    RedAlert = { clock = 21.5, bright = 1.45, amb = rgb("70383e"), outAmb = rgb("8a4548"), fog = rgb("422229") },
    ZoneBlackout = { clock = 23.2, bright = 0.78, amb = rgb("3b4e63"), outAmb = rgb("4f647a"), fog = rgb("1a2838") },
    Emergency = { clock = 22.8, bright = 1.05, amb = rgb("634e3e"), outAmb = rgb("7c624b"), fog = rgb("2d2b36") },
    PowerRestore = { clock = 21.0, bright = 2.10, amb = rgb("6f8aa3"), outAmb = rgb("8aa6c0"), fog = rgb("354f6b") },
}

function LightingZones.new()
    local curTime: TimePreset = "IndustrialPort"
    local zones: { [string]: boolean } = {}
    local zoneCallbacks: { (PowerZone, boolean) -> () } = {}
    local restoring = false
    local restoreTimer = 0
    local restoreStep = 0

    for _, z in ipairs(LightingZones.ZONES) do
        zones[z] = true
    end

    local function applyTime(preset: TimePreset)
        curTime = preset
        local cfg = LIGHTING_TABLE[preset] or LIGHTING_TABLE.IndustrialPort
        local L = game:GetService("Lighting")
        L.ClockTime = cfg.clock
        L.Brightness = cfg.bright
        L.Ambient = cfg.amb
        L.OutdoorAmbient = cfg.outAmb
        L.FogColor = cfg.fog
    end

    local function setZonePower(zone: PowerZone, active: boolean)
        zones[zone] = active
        for _, cb in ipairs(zoneCallbacks) do
            cb(zone, active)
        end
    end

    local function bindZoneHandler(cb: (PowerZone, boolean) -> ())
        table.insert(zoneCallbacks, cb)
    end

    -- I08: Tắt nguồn độc lập theo từng khu vực (giữ EvacuationRoute luôn có đèn khẩn cấp trừ khi ép tắt riêng)
    local function blackoutZone(zone: PowerZone)
        setZonePower(zone, false)
        applyTime("ZoneBlackout")
    end

    -- I10: Khôi phục điện tuần tự từng phân vùng (tạo cảm giác lưới điện bật sáng lại từng cụm!)
    local function startPowerRestore()
        restoring = true
        restoreTimer = 0
        restoreStep = 0
        applyTime("PowerRestore")
    end

    local function step(dt: number)
        if not restoring then return end
        local safeDt = math.clamp(if dt == dt and dt < math.huge then dt else 0, 0, 0.1)
        restoreTimer += safeDt
        local targetStep = math.min(#LightingZones.ZONES, math.floor(restoreTimer / 0.45) + 1)
        while restoreStep < targetStep do
            restoreStep += 1
            local z = LightingZones.ZONES[restoreStep]
            setZonePower(z, true)
        end
        if restoreStep >= #LightingZones.ZONES then
            restoring = false
        end
    end

    local function reset()
        restoring = false
        restoreTimer = 0
        restoreStep = 0
        for _, z in ipairs(LightingZones.ZONES) do
            setZonePower(z, true)
        end
        applyTime("IndustrialPort")
    end

    return {
        ApplyTime = applyTime,
        SetZonePower = setZonePower,
        BindZoneHandler = bindZoneHandler,
        BlackoutZone = blackoutZone,
        StartPowerRestore = startPowerRestore,
        Step = step,
        Reset = reset,
        GetState = function()
            return { preset = curTime, zones = table.clone(zones), restoring = restoring }
        end,
    }
end

return LightingZones
