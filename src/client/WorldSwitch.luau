--!strict
-- Bộ điều phối 3 chiến trường (Thượng Hải • New York • Vịnh Hạ Long) không phá vỡ giao thức Port.luau.
-- Quản lý 1 cặp hậu kỳ (Bloom + ColorCorrection) duy nhất trong Lighting, hỗ trợ chuyển map & rematch sạch (zero leak).
local Meta = require(script.Parent.WorldMeta)
local Shanghai = require(script.Parent.WorldShanghai)
local NewYork = require(script.Parent.WorldNewYork)
local HaLong = require(script.Parent.WorldHaLong)

local WorldSwitch = {}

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
    local shanghaiLight: Shanghai.LightPreset = "night_rain"

    local function syncPostFX(id: Meta.MapId, lite: boolean)
        cc.Enabled = not lite
        bloom.Intensity = if lite then 0.16 else 0.36
        if id == "NewYork" then
            cc.TintColor = Color3.fromHex("fff2e6")
            cc.Saturation = 0.08
        elseif id == "HaLong" then
            cc.TintColor = Color3.fromHex("e6faf8")
            cc.Saturation = 0.05
        else
            cc.TintColor = if shanghaiLight == "overcast_day" then Color3.fromHex("eef2f6") else Color3.fromHex("e8f4ff")
            cc.Saturation = 0.06
        end
    end

    local function mount(id: Meta.MapId)
        if active and active.root then
            active.root:Destroy()
            active = nil
        end
        currentId = id
        if id == "NewYork" then
            active = NewYork.build(workspace, qaMode)
        elseif id == "HaLong" then
            active = HaLong.build(workspace, qaMode)
        else
            active = Shanghai.build(workspace, qaMode)
            if active.setLighting then
                active.setLighting(shanghaiLight, false)
            end
        end
        syncPostFX(id, false)
    end

    mount(currentId)

    return {
        current = function(): Meta.MapId
            return currentId
        end,
        selectMap = function(id: Meta.MapId)
            if id ~= currentId then
                mount(id)
            elseif active and active.reset then
                active.reset()
            end
        end,
        toggleShanghaiLight = function(lite: boolean): Shanghai.LightPreset
            shanghaiLight = if shanghaiLight == "night_rain" then "overcast_day" else "night_rain"
            if currentId == "Shanghai" and active and active.setLighting then
                active.setLighting(shanghaiLight, lite)
            end
            syncPostFX(currentId, lite)
            return shanghaiLight
        end,
        setShanghaiLight = function(preset: Shanghai.LightPreset, lite: boolean)
            shanghaiLight = preset
            if currentId == "Shanghai" and active and active.setLighting then
                active.setLighting(preset, lite)
            end
            syncPostFX(currentId, lite)
        end,
        reset = function()
            if active and active.reset then
                active.reset()
            end
        end,
        update = function(s: any?, lite: boolean)
            syncPostFX(currentId, lite)
            if active and active.update then
                if currentId == "Shanghai" then
                    active.update(s, lite, shanghaiLight)
                else
                    active.update(s, lite)
                end
            end
        end,
    }
end

return WorldSwitch
