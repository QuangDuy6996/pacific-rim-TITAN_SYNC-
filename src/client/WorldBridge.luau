--!strict
-- Adapter Tích Hợp Chính Thức Môi Trường <-> Hệ Thống Mech/Kaiju của Claude (Mục 21)
-- Bọc trực tiếp WorldMeta, DestructionController, OceanController, WeatherController, LightingZones & HangarFacility (KHÔNG trùng lặp hệ thống!).
-- KHÔNG chạm RemoteEvent hay logic sát thương server.
local Meta = require(script.Parent.WorldMeta)

local WorldBridge = {}

export type Subsystems = {
    mapId: Meta.MapId,
    destruction: any?,
    ocean: any?,
    weather: any?,
    lighting: any?,
    hangar: any?,
    citySim: any?,
    envAudio: any?,
    worldHandle: any?,
}

function WorldBridge.create(subs: Subsystems)
    local mapId: Meta.MapId = subs.mapId or "Shanghai"

    local function setMap(newId: Meta.MapId, newWorldHandle: any?)
        mapId = newId
        subs.mapId = newId
        if newWorldHandle then
            subs.worldHandle = newWorldHandle
        end
        if subs.ocean and subs.ocean.SetMap then
            subs.ocean.SetMap(newId)
        end
    end

    local function findMarker(name: string): Meta.Marker?
        for _, m in ipairs(Meta.get(mapId).markers) do
            if m.name == name then return m end
        end
        return nil
    end

    -- 1. GetSpawnPoint()
    local function getSpawnPoint(): { x: number, y: number, z: number, yaw: number }
        return Meta.get(mapId).spawn
    end

    -- 2. GetDeploymentPoint()
    local function getDeploymentPoint(): Meta.Marker?
        local target = if mapId == "Shanghai" then "SH_DeployPad" elseif mapId == "NewYork" then "NY_DeployPier" else "HL_FloatingDock"
        return findMarker(target)
    end

    -- 3. GetBossRevealPoint()
    local function getBossRevealPoint(): Meta.Marker?
        local target = if mapId == "HaLong" then "HL_BossWaveReveal" elseif mapId == "NewYork" then "NY_WaterfrontBoss" else "SH_BossArena"
        return findMarker(target)
    end

    -- 4. GetCameraMarker(name)
    local function getCameraMarker(name: string): Meta.Marker?
        return findMarker(name)
    end

    -- 5. GetSurfaceType(x, z, flooded?)
    local function getSurfaceType(x: number, z: number, flooded: boolean?): Meta.SurfaceKind
        local _, kind = Meta.sampleSurface(mapId, x, z, flooded)
        return kind
    end

    -- 6. GetGroundHeight(x, z)
    local function getGroundHeight(x: number, z: number): number
        local y, _ = Meta.sampleSurface(mapId, x, z, false)
        return y
    end

    -- 7. GetWaterLevel(x, z, t?)
    local function getWaterLevel(x: number, z: number, t: number?): number
        if subs.ocean and subs.ocean.GetWaterHeight then
            return subs.ocean.GetWaterHeight(x, z, t or 0)
        end
        return Meta.get(mapId).waterY
    end

    -- 8. GetWeatherState()
    local function getWeatherState()
        if subs.weather and subs.weather.GetState then
            return subs.weather.GetState()
        end
        return { weather = "HeavyRain", windSpeed = 16, wetness = 0.8, waveAmp = 1.4, lightningFlash = 0 }
    end

    -- 9. GetDestructionState()
    local function getDestructionState()
        if subs.destruction and subs.destruction.GetCityDamageReport then
            return subs.destruction.GetCityDamageReport()
        end
        return { totalStructures = 0, intact = 0, damaged = 0, collapsed = 0, damagePercent = 0, eventsLogged = 0 }
    end

    -- 10. ApplyVisualImpact(position, direction, strength, radius) — trình diễn thuần client, không tính sát thương gameplay!
    local function applyVisualImpact(position: Vector3, direction: Vector3, strength: number, radius: number, camPos: Vector3?, preset: string?)
        local hits = {}
        if subs.destruction and subs.destruction.ApplyImpact then
            hits = subs.destruction.ApplyImpact(position, direction, strength, radius, camPos, preset)
        end
        local surfKind = getSurfaceType(position.X, position.Z, false)
        if (surfKind == "channel" or surfKind == "open_water" or surfKind == "flood_edge") and subs.ocean and subs.ocean.SpawnWaterImpact then
            subs.ocean.SpawnWaterImpact(position.X, position.Z, math.clamp(strength / 60, 0.4, 2.5), preset)
        end
        if #hits > 0 then
            if subs.citySim and subs.citySim.NotifyHazard then
                subs.citySim.NotifyHazard(position.X, position.Z)
            end
            if subs.envAudio and subs.envAudio.PlayOneShot then
                local dist = if camPos then (position - camPos).Magnitude else 60
                subs.envAudio.PlayOneShot("BuildingCollapse", dist, 280)
            end
        end
        return hits
    end

    -- 11. SetBlackout(zone, active)
    local function setBlackout(zone: string, active: boolean)
        if subs.lighting and subs.lighting.SetZonePower then
            subs.lighting.SetZonePower(zone, not active)
        end
        if subs.worldHandle and subs.worldHandle.setZonePower then
            subs.worldHandle.setZonePower(zone, not active)
        end
    end

    -- 12. SetAlarm(active)
    local function setAlarm(active: boolean)
        if subs.hangar and subs.hangar.SetAlarm then
            subs.hangar.SetAlarm(active)
        end
        if subs.citySim and subs.citySim.SetAlertState then
            subs.citySim.SetAlertState(if active then "Evacuating" else "Normal")
        end
        if active and subs.envAudio and subs.envAudio.PlayOneShot then
            subs.envAudio.PlayOneShot("EvacSiren", 0, 320)
        end
    end

    -- 13. ResetWorld()
    local function resetWorld()
        if subs.destruction and subs.destruction.ResetDestruction then subs.destruction.ResetDestruction() end
        if subs.ocean and subs.ocean.Reset then subs.ocean.Reset() end
        if subs.weather and subs.weather.Reset then subs.weather.Reset() end
        if subs.lighting and subs.lighting.Reset then subs.lighting.Reset() end
        if subs.hangar and subs.hangar.ResetHangar then subs.hangar.ResetHangar() end
        if subs.citySim and subs.citySim.Reset then subs.citySim.Reset() end
        if subs.envAudio and subs.envAudio.Reset then subs.envAudio.Reset() end
        if subs.worldHandle and subs.worldHandle.reset then subs.worldHandle.reset() end
    end

    return {
        SetMap = setMap,
        GetMapId = function(): Meta.MapId return mapId end,
        GetSpawnPoint = getSpawnPoint,
        GetDeploymentPoint = getDeploymentPoint,
        GetBossRevealPoint = getBossRevealPoint,
        GetCameraMarker = getCameraMarker,
        GetSurfaceType = getSurfaceType,
        GetGroundHeight = getGroundHeight,
        GetWaterLevel = getWaterLevel,
        GetWeatherState = getWeatherState,
        GetDestructionState = getDestructionState,
        ApplyVisualImpact = applyVisualImpact,
        SetBlackout = setBlackout,
        SetAlarm = setAlarm,
        ResetWorld = resetWorld,
    }
end

return WorldBridge
