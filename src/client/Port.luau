--!strict
-- Lớp bọc Port.luau bảo toàn 100% chữ ký W.box / W.ring / W.place / W.build() cho Rig, Effects, Play & tests hiện có,
-- đồng thời nối vào WorldSwitch (3 chiến trường Thượng Hải • New York • Vịnh Hạ Long).
local Kit = require(script.Parent.WorldKit)
local Meta = require(script.Parent.WorldMeta)
local Switch = require(script.Parent.WorldSwitch)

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

local function detectInitialMap(requested: Meta.MapId?): Meta.MapId
    if requested then
        return requested
    end
    local marker = workspace:FindFirstChild("World050_DefaultMap")
    if marker and (marker :: any).Value then
        local v = tostring((marker :: any).Value)
        if v == "Shanghai" or v == "NewYork" or v == "HaLong" then
            return v :: Meta.MapId
        end
    end
    return "Shanghai"
end

function W.build(initialMap: Meta.MapId?, qaMode: boolean?)
    local controller = Switch.create(detectInitialMap(initialMap), qaMode)
    W.controller = controller
    return function(s: any, lite: boolean)
        controller.update(s, lite)
    end
end

return W
