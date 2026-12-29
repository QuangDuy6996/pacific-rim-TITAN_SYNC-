--!strict
-- Giao diện Ngoài Trận Độc Lập (Nhóm O — O01–O10)
-- Thuần Luau (luau-analyze PASS 0 lỗi): chọn bản đồ thế giới, xem trước địa điểm, thông tin thành phố, thời tiết/thời gian,
-- màn hình tải theo địa điểm, tình trạng điện/sơ tán, chọn Preset (Cinema/Balanced/Lite), tổng kết thiệt hại thành phố.
-- Hỗ trợ VI/EN, PC/Mobile/Tablet/Gamepad, High Contrast, Reduced Motion. KHÔNG chỉnh sửa combat HUD của Claude!
local WorldMapUI = {}

export type Lang = "vi" | "en"
export type Preset = "Cinema" | "Balanced" | "Lite"

export type LocationCard = {
    id: string,
    tier: "Core" | "Prototype",
    titleVi: string,
    titleEn: string,
    subtitleVi: string,
    subtitleEn: string,
    landmarkVi: string,
    landmarkEn: string,
    tacticVi: string,
    tacticEn: string,
    accentHex: string,
    defaultWeather: string,
    defaultTime: string,
}

export type LocaleStrings = {
    selectorTitle: string,
    cityInfo: string,
    weatherTime: string,
    cityStatus: string,
    evacStatus: string,
    qualityTitle: string,
    previewTitle: string,
    damageReport: string,
    loadingPrefix: string,
    deployBtn: string,
    intact: string,
    damaged: string,
    collapsed: string,
}

export type DamageSummaryInput = {
    totalStructures: number,
    intact: number,
    damaged: number,
    collapsed: number,
    damagePercent: number,
}

export type ViewOpts = {
    weather: string?,
    timePreset: string?,
    highContrast: boolean?,
    reducedMotion: boolean?,
    device: string?,
    damageSummary: DamageSummaryInput?,
    evacAlert: string?,
    poweredZones: number?,
}

WorldMapUI.LOCATIONS = {
    {
        id = "Shanghai", tier = "Core",
        titleVi = "THƯỢNG HẢI • IRON WATERFRONT", titleEn = "SHANGHAI • IRON WATERFRONT",
        subtitleVi = "Dock 07 Sông Hoàng Phố đối diện Lục Gia Chủy", subtitleEn = "Dock 07 Huangpu River facing Lujiazui",
        landmarkVi = "Đông Phương Minh Châu · Kim Mậu · SWFC · Shanghai Tower · Bến Thượng Hải",
        landmarkEn = "Oriental Pearl · Jin Mao · SWFC · Shanghai Tower · The Bund",
        tacticVi = "Giữ tuyến đoàn xe dọc Z=90 và quan sát 3 tín hiệu cùng lúc trong mưa đêm.",
        tacticEn = "Escort convoy along Z=90 while tracking threat direction and dodge lane.",
        accentHex = "2ce6ff", defaultWeather = "HeavyRain", defaultTime = "IndustrialPort",
    },
    {
        id = "NewYork", tier = "Core",
        titleVi = "NEW YORK • LAST EVACUATION", titleEn = "NEW YORK • LAST EVACUATION",
        subtitleVi = "Hộ tống qua Lower Manhattan & Financial District", subtitleEn = "Lower Manhattan & Financial District Escort",
        landmarkVi = "One World Trade Center · Cầu Brooklyn · Subway Lower Manhattan",
        landmarkEn = "One World Trade Center · Brooklyn Bridge · Lower Manhattan Subway",
        tacticVi = "Quan sát hai bên sườn tại giao lộ hở khi đoàn xe vượt ngã tư cao ốc.",
        tacticEn = "Watch both cross-street flanks as the evacuation convoy clears the intersection.",
        accentHex = "ffb447", defaultWeather = "Cloudy", defaultTime = "Sunset",
    },
    {
        id = "HaLong", tier = "Core",
        titleVi = "VỊNH HẠ LONG • ABYSSAL AWAKENING", titleEn = "HA LONG BAY • ABYSSAL AWAKENING",
        subtitleVi = "Việt Nam — Trận chiến Leviathan giữa các đảo đá vôi", subtitleEn = "Vietnam — Leviathan Hunt among Karst Islands",
        landmarkVi = "Hòn Trống Mái · 20 Đảo Đá Vôi Karst · Làng Nổi Hạ Long",
        landmarkEn = "Fighting Cocks Islet · 20 Karst Monoliths · Floating Village",
        tacticVi = "Theo dõi vệt sóng chữ V lướt qua khe đảo để đón hướng Leviathan trồi lên.",
        tacticEn = "Track the V-wake through the karst channel to predict Leviathan breach.",
        accentHex = "3ef28a", defaultWeather = "MorningMist", defaultTime = "Dawn",
    },
} :: { LocationCard }

local STRINGS_VI: LocaleStrings = {
    selectorTitle = "CHỌN CHIẾN TRƯỜNG THẾ GIỚI",
    cityInfo = "THÔNG TIN THÀNH PHỐ",
    weatherTime = "THỜI TIẾT & THỜI GIAN",
    cityStatus = "TÌNH TRẠNG LƯỚI ĐIỆN",
    evacStatus = "THÔNG TIN SƠ TÁN",
    qualityTitle = "CHẤT LƯỢNG HÌNH ẢNH",
    previewTitle = "XEM TRƯỚC MÔI TRƯỜNG",
    damageReport = "TỔNG KẾT THIỆT HẠI THÀNH PHỐ",
    loadingPrefix = "ĐANG TRIỂN KHAI TỚI: ",
    deployBtn = "XUẤT KÍCH / DEPLOY",
    intact = "Nguyên vẹn",
    damaged = "Hư hại",
    collapsed = "Sụp đổ",
}

local STRINGS_EN: LocaleStrings = {
    selectorTitle = "WORLD MISSION SELECTOR",
    cityInfo = "CITY INTEL",
    weatherTime = "WEATHER & TIME",
    cityStatus = "POWER GRID STATUS",
    evacStatus = "EVACUATION STATUS",
    qualityTitle = "GRAPHICS PRESET",
    previewTitle = "ENVIRONMENT PREVIEW",
    damageReport = "POST-BATTLE CITY DAMAGE",
    loadingPrefix = "DEPLOYING TO: ",
    deployBtn = "DEPLOY",
    intact = "Intact",
    damaged = "Damaged",
    collapsed = "Collapsed",
}

function WorldMapUI.getStrings(lang: Lang): LocaleStrings
    return if lang == "en" then STRINGS_EN else STRINGS_VI
end

function WorldMapUI.getLocation(id: string): LocationCard
    for _, loc in ipairs(WorldMapUI.LOCATIONS) do
        if loc.id == id then return loc end
    end
    return WorldMapUI.LOCATIONS[1]
end

function WorldMapUI.buildViewModel(selectedId: string, lang: Lang, preset: Preset, opts: ViewOpts?)
    local loc = WorldMapUI.getLocation(selectedId)
    local tr = WorldMapUI.getStrings(lang)
    local o: ViewOpts = opts or ({} :: ViewOpts)
    local dmg: DamageSummaryInput = o.damageSummary or { totalStructures = 10, intact = 10, damaged = 0, collapsed = 0, damagePercent = 0 }
    local title: string = if lang == "en" then loc.titleEn else loc.titleVi
    local sub: string = if lang == "en" then loc.subtitleEn else loc.subtitleVi
    local lm: string = if lang == "en" then loc.landmarkEn else loc.landmarkVi
    local tactic: string = if lang == "en" then loc.tacticEn else loc.tacticVi
    local dev: string = o.device or "PC"
    local buttonHint: string = if dev == "Gamepad" then "[A] " elseif dev == "Mobile" or dev == "Tablet" then "> " else "[Enter] "

    return {
        selectedId = loc.id,
        lang = lang,
        preset = preset,
        highContrast = o.highContrast == true,
        reducedMotion = o.reducedMotion == true,
        device = dev,
        bgHex = if o.highContrast then "000000" else "09131f",
        accentHex = if o.highContrast then "ffffff" else loc.accentHex,
        panels = {
            O01_Selector = { header = tr.selectorTitle, count = #WorldMapUI.LOCATIONS, active = loc.id },
            O02_Preview = { title = title, subtitle = sub, deployLabel = buttonHint .. tr.deployBtn },
            O03_CityInfo = { header = tr.cityInfo, landmarks = lm, tactic = tactic },
            O04_WeatherTime = { header = tr.weatherTime, weather = o.weather or loc.defaultWeather, time = o.timePreset or loc.defaultTime },
            O05_Loading = { banner = tr.loadingPrefix .. title, tip = tactic, accentHex = loc.accentHex },
            O06_CityStatus = { header = tr.cityStatus, activeZones = o.poweredZones or 6, totalZones = 6 },
            O07_Evacuation = { header = tr.evacStatus, alert = o.evacAlert or "Normal" },
            O08_Quality = { header = tr.qualityTitle, active = preset, options = { "Cinema", "Balanced", "Lite" } },
            O09_EnvPreview = { header = tr.previewTitle, cameras = { "Hangar", "Shoulder", "Intersection", "BossArena" } },
            O10_DamageSummary = {
                header = tr.damageReport,
                percent = dmg.damagePercent,
                line = string.format("%s: %d | %s: %d | %s: %d", tr.intact, dmg.intact, tr.damaged, dmg.damaged, tr.collapsed, dmg.collapsed),
            },
        },
    }
end

return WorldMapUI
