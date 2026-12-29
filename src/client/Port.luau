--!strict
-- Lớp bọc Port.luau bảo toàn 100% chữ ký W.box / W.ring / W.place / W.build() cho Rig, Effects, Play & tests hiện có,
-- đồng thời nối vào WorldSwitch (3 chiến trường Thượng Hải • New York • Vịnh Hạ Long).
local Kit = require(script.Parent.WorldKit)
local Meta = require(script.Parent.WorldMeta)
local Switch = require(script.Parent.WorldSwitch)

local rgb = Color3.fromHex
local W: any = {}

function W.box(
    parent: Instance,
    size: Vector3,
    cf: CFrame,
    col: Color3,
    mat: Enum.Material?,
    shape: string?
): Part
    return Kit.box(parent, size, cf, col, mat, shape)
end

function W.ring(parent: Instance, color: Color3, r: number): Part
    return Kit.ring(parent, color, r)
end

function W.place(p: Part, x: number, z: number, h: number)
    Kit.placeRing(p, x, z, h)
end

-- The one real light of a chassis, without shadows. Nil where the engine has no lights.
function W.spot(host: Part): any
    local ok, spot = pcall(function()
        local s = Instance.new("SpotLight")
        s.Face = Enum.NormalId.Front
        s.Color = rgb("dff6ff")
        s.Brightness = 2.6
        s.Range = 60
        s.Angle = 54
        s.Shadows = false
        s.Parent = host
        return s
    end)
    return if ok then spot else nil
end
-- Preset ánh sáng cho 3 bối cảnh (NightHarbor mặc định gameplay; CoastalSunset & UrbanBreach là concept độc lập)
function W.applyPreset(name: string)
    local L = game:GetService("Lighting")
    if name == "CoastalSunset" then
        L.ClockTime = 17.6
        L.Brightness = 2.6
        L.Ambient = rgb("8c6854")
        L.OutdoorAmbient = rgb("c48a62")
        L.FogColor = rgb("a87458")
        L.FogStart = 180
        L.FogEnd = 780
    elseif name == "UrbanBreach" then
        L.ClockTime = 20.8
        L.Brightness = 2.1
        L.Ambient = rgb("6a7890")
        L.OutdoorAmbient = rgb("8496ad")
        L.FogColor = rgb("354258")
        L.FogStart = 140
        L.FogEnd = 560
    else
        L.ClockTime = 5.95
        L.Brightness = 2.25
        L.Ambient = rgb("8ba3ba")
        L.OutdoorAmbient = rgb("a4b8ca")
        L.FogColor = rgb("445f7e")
        L.FogStart = 145
        L.FogEnd = 620
    end
end

local function detectInitialMap(requested: Meta.MapId?): Meta.MapId
    if requested then
        return requested
    end
    local marker = workspace:FindFirstChild("World050_DefaultMap")
    if marker and (marker :: any).Value then
        local v = tostring((marker :: any).Value)
        if v == "Shanghai" or v == "NewYork" or v == "HaLong" or v == "NightHarbor" then
            return v :: Meta.MapId
        end
    end
    return "Shanghai"
end

function W.build(initialMap: Meta.MapId?, qaMode: boolean?)
    local controller = Switch.create(detectInitialMap(initialMap), qaMode)
    W.controller = controller
    return function(s: any, lite: boolean, now: number?)
        controller.update(s, lite, now)
    end
end

return W
