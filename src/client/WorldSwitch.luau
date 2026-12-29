--!strict
-- Bộ điều phối 3 chiến trường chính (Thượng Hải • New York • Vịnh Hạ Long) + hỗ trợ chuyển chế độ ánh sáng/thời tiết/trạng thái thành phố.
local Land = require(script.Parent.WorldTerrain) :: any
local Life = require(script.Parent.CityLife) :: any
local Meta = require(script.Parent.WorldMeta)
local Shanghai = require(script.Parent.WorldShanghai)
local NewYork = require(script.Parent.WorldNewYork)
local HaLong = require(script.Parent.WorldHaLong)
local Harbor = require(script.Parent.WorldHarbor)

local WorldSwitch = {}

local SHANGHAI_LIGHTS: { Shanghai.LightPreset } = { "night_rain", "sunset", "overcast_day" }
local HALONG_MODES: { HaLong.WeatherMode } = { "dawn_mist", "afternoon_sun", "moonlight", "sea_storm" }
local NY_PHASES: { NewYork.CityPhase } = { "pre_alert", "evacuation", "post_battle" }

function WorldSwitch.create(initialMap: Meta.MapId?, qaMode: boolean?)
    local L = game:GetService("Lighting")
    local bloom = Instance.new("BloomEffect")
    bloom.Intensity = 0.36
    bloom.Size = 18
    bloom.Threshold = 1.25
    bloom.Parent = L

    local cc = Instance.new("ColorCorrectionEffect")
    cc.Brightness = 0.03
    cc.Contrast = 0.07
    cc.Saturation = 0.06
    cc.TintColor = Color3.fromHex("edf7ff")
    cc.Parent = L

    local currentId: Meta.MapId = initialMap or "Shanghai"
    local active: any = nil
    local shIdx = 1
    local hlIdx = 1
    local nyIdx = 2 -- mặc định evacuation

    local function syncPostFX(id: Meta.MapId, lite: boolean)
        cc.Enabled = not lite
        bloom.Intensity = if lite then 0.16 else 0.36
        if id == "NewYork" then
            cc.TintColor = Color3.fromHex("fff2e6")
            cc.Saturation = 0.08
        elseif id == "HaLong" then
            local m = HALONG_MODES[hlIdx]
            cc.TintColor = if m == "afternoon_sun" then Color3.fromHex("fff3dc") elseif m == "moonlight" then Color3.fromHex("d8ebff") else Color3.fromHex("fbfaf4")
            cc.Saturation = 0.05
        else
            local sh = SHANGHAI_LIGHTS[shIdx]
            cc.TintColor = if sh == "sunset" then Color3.fromHex("ffe8d4") elseif sh == "overcast_day" then Color3.fromHex("eef2f6") else Color3.fromHex("e8f4ff")
            cc.Saturation = 0.06
        end
    end

    local function mount(id: Meta.MapId)
        if active and active.root then
            active.root:Destroy()
            active = nil
        end
        currentId = id
        Land.clear()
        if Life.active then
            Life.active:Destroy()
            Life.active = nil
        end
        if id == "NewYork" then
            active = NewYork.build(workspace, qaMode)
            if active.setCityPhase then active.setCityPhase(NY_PHASES[nyIdx], false) end
        elseif id == "HaLong" then
            active = HaLong.build(workspace, qaMode)
            if active.setWeather then active.setWeather(HALONG_MODES[hlIdx], false) end
        elseif id == "NightHarbor" then
            active = Harbor.mount(workspace)
        else
            active = Shanghai.build(workspace, qaMode)
            if active.setLighting then active.setLighting(SHANGHAI_LIGHTS[shIdx], false) end
        end
        Life.active = active and active.life
        if id ~= "NightHarbor" then syncPostFX(id, false) end
        bloom.Enabled, cc.Enabled = id ~= "NightHarbor", id ~= "NightHarbor" -- the harbour brings its own
    end

    mount(currentId)

    return {
        current = function(): Meta.MapId return currentId end,
        activeHandle = function(): any return active end,
        selectMap = function(id: Meta.MapId)
            if id ~= currentId then
                mount(id)
            elseif active and active.reset then
                active.reset()
            end
        end,
        toggleShanghaiLight = function(lite: boolean): string
            if currentId == "Shanghai" then
                shIdx = (shIdx % #SHANGHAI_LIGHTS) + 1
                if active and active.setLighting then active.setLighting(SHANGHAI_LIGHTS[shIdx], lite) end
                syncPostFX(currentId, lite)
                return SHANGHAI_LIGHTS[shIdx]
            elseif currentId == "HaLong" then
                hlIdx = (hlIdx % #HALONG_MODES) + 1
                if active and active.setWeather then active.setWeather(HALONG_MODES[hlIdx], lite) end
                syncPostFX(currentId, lite)
                return HALONG_MODES[hlIdx]
            else
                nyIdx = (nyIdx % #NY_PHASES) + 1
                if active and active.setCityPhase then active.setCityPhase(NY_PHASES[nyIdx], lite) end
                syncPostFX(currentId, lite)
                return NY_PHASES[nyIdx]
            end
        end,
        setShanghaiLight = function(preset: Shanghai.LightPreset, lite: boolean)
            for i, p in ipairs(SHANGHAI_LIGHTS) do
                if p == preset then shIdx = i end
            end
            if currentId == "Shanghai" and active and active.setLighting then
                active.setLighting(preset, lite)
            end
            syncPostFX(currentId, lite)
        end,
        reset = function()
            if active and active.reset then active.reset() end
        end,
        update = function(s: any?, lite: boolean, now: number?) -- now: smooth time between two packets
            if currentId ~= "NightHarbor" then syncPostFX(currentId, lite) end
            if active and active.update then
                if currentId == "Shanghai" then
                    active.update(s, lite, SHANGHAI_LIGHTS[shIdx], now)
                else
                    active.update(s, lite, now)
                end
            end
        end,
    }
end

return WorldSwitch
