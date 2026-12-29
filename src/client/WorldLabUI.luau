--!strict
-- Công cụ Phát triển World Lab (Nhóm R — R01–R10)
-- CHỈ kích hoạt trong bản QA `build/TitanSync_WorldLab050.rbxlx` (khi có cờ Workspace.WorldLab_Enabled).
-- Tích hợp đủ 10 menu/công cụ: đổi Map, Thời tiết, Thời gian, Mức phá hủy, Giao thông, Dân cư, Preset, Thước đo tỷ lệ, Collision overlay & Dashboard hiệu năng!
local Meta = require(script.Parent.WorldMeta)
local Weather = require(script.Parent.WeatherController)
local LightingZ = require(script.Parent.LightingZones)
local Optimizer = require(script.Parent.WorldOptimizer)
local Kit = require(script.Parent.WorldKit)

local V, F = Kit.V, Kit.F
local rgb = Kit.rgb

local WorldLabUI = {}

export type LabCallbacks = {
    selectMap: (string) -> (),
    setWeather: (Weather.WeatherState) -> (),
    setTime: (LightingZ.TimePreset) -> (),
    setDamageLevel: (number) -> (),
    triggerExplosion: () -> (),
    toggleTraffic: () -> boolean,
    toggleCivilians: () -> boolean,
    setPreset: (Optimizer.Preset) -> (),
    getMetrics: () -> { map: string, preset: string, weather: string, time: string, parts: number, debrisActive: number, damagePct: number, connections: number },
}

function WorldLabUI.create(parent: Instance, cb: LabCallbacks)
    local mapIds = { "Shanghai", "NewYork", "HaLong", "D01_Tokyo", "D02_HongKong", "D03_SanFrancisco", "D04_Sydney", "D05_Singapore", "D06_Busan", "D07_Dubai", "D08_TPHCM", "D09_DaNang", "D10_PacificBase" }
    local mapIdx = 1
    local weatherIdx = 4 -- HeavyRain
    local timeIdx = 6    -- IndustrialPort
    local presetIdx = 1  -- Cinema
    local damageLv = 0
    local rulerVisible = false
    local collisionVisible = false

    -- R08 Thước đo khoảng cách & tỷ lệ robot 25.5u + R09 Lớp hiển thị hộp Collision QA (tạo sẵn 1 lần, toggle Transparency!)
    local overlayFolder = Instance.new("Folder")
    overlayFolder.Name = "WorldLab_Overlays"
    overlayFolder.Parent = parent

    local rulerParts: { Part } = {}
    -- Cột đo chiều cao chuẩn robot 25.5u (vạch mỗi 5 studs) & thước ngang 50 studs
    table.insert(rulerParts, Kit.box(overlayFolder, V(0.8, 25.5, 0.8), F(16, 12.75, 76), rgb("42ffd0"), Kit.mat.glow, nil, 1))
    table.insert(rulerParts, Kit.box(overlayFolder, V(50, 0.4, 0.8), F(0, 0.35, 76), rgb("ffb447"), Kit.mat.glow, nil, 1))

    local colParts: { Part } = {}
    local function rebuildCollisionOverlay(mapId: string)
        for _, p in ipairs(colParts) do p:Destroy() end
        table.clear(colParts)
        if mapId == "Shanghai" or mapId == "NewYork" or mapId == "HaLong" then
            for _, box in ipairs(Meta.get(mapId :: Meta.MapId).colliders) do
                local p = Kit.box(overlayFolder, V(box.sx, box.sy, box.sz), F(box.cx, box.cy, box.cz), rgb("ff3d52"), Kit.mat.glow, nil, if collisionVisible then 0.72 else 1)
                p.Name = "ColDebug_" .. box.name
                table.insert(colParts, p)
            end
        end
    end
    rebuildCollisionOverlay("Shanghai")

    local function setRulerVisible(on: boolean)
        rulerVisible = on
        for _, p in ipairs(rulerParts) do
            p.Transparency = if on then 0.15 else 1
        end
    end

    local function setCollisionVisible(on: boolean)
        collisionVisible = on
        for _, p in ipairs(colParts) do
            p.Transparency = if on then 0.72 else 1
        end
    end

    -- R01–R10 Bộ lệnh điều khiển (hoạt động cả bằng nút GUI trong Studio lẫn gọi trực tiếp trong test tự động!)
    local actions = {
        R01_NextMap = function(): string
            mapIdx = (mapIdx % #mapIds) + 1
            local id = mapIds[mapIdx]
            cb.selectMap(id)
            rebuildCollisionOverlay(id)
            return id
        end,
        R02_NextWeather = function(): Weather.WeatherState
            weatherIdx = (weatherIdx % #Weather.STATES) + 1
            local w = Weather.STATES[weatherIdx]
            cb.setWeather(w)
            return w
        end,
        R03_NextTime = function(): LightingZ.TimePreset
            timeIdx = (timeIdx % #LightingZ.TIME_PRESETS) + 1
            local tm = LightingZ.TIME_PRESETS[timeIdx]
            cb.setTime(tm)
            return tm
        end,
        R04_CycleDestruction = function(): number
            damageLv = (damageLv + 1) % 6
            cb.setDamageLevel(damageLv)
            return damageLv
        end,
        R04_Explode = function()
            cb.triggerExplosion()
        end,
        R05_ToggleTraffic = function(): boolean
            return cb.toggleTraffic()
        end,
        R06_ToggleCivilians = function(): boolean
            return cb.toggleCivilians()
        end,
        R07_NextPreset = function(): Optimizer.Preset
            presetIdx = (presetIdx % #Optimizer.PRESETS) + 1
            local p = Optimizer.PRESETS[presetIdx]
            cb.setPreset(p)
            return p
        end,
        R08_ToggleRuler = function(): boolean
            setRulerVisible(not rulerVisible)
            return rulerVisible
        end,
        R09_ToggleCollision = function(): boolean
            setCollisionVisible(not collisionVisible)
            return collisionVisible
        end,
        R10_DashboardText = function(): string
            local m = cb.getMetrics()
            return string.format(
                "WORLD LAB • Map: %s | Preset: %s | Weather: %s | Time: %s | Parts: %d | Debris: %d | CityDmg: %d%% | Conns: %d",
                m.map, m.preset, m.weather, m.time, m.parts, m.debrisActive, m.damagePct, m.connections
            )
        end,
    }

    return {
        overlayFolder = overlayFolder,
        actions = actions,
        state = function()
            return {
                map = mapIds[mapIdx],
                weather = Weather.STATES[weatherIdx],
                time = LightingZ.TIME_PRESETS[timeIdx],
                preset = Optimizer.PRESETS[presetIdx],
                damageLevel = damageLv,
                ruler = rulerVisible,
                collision = collisionVisible,
            }
        end,
    }
end

return WorldLabUI
