--!strict
-- Hệ thống Tối ưu Hiệu năng Môi trường & 3 Preset Đồ họa (Nhóm Q — Q01–Q10)
-- Thuần Luau (luau-analyze safe): Spatial partitioning 64u, Distance culling, LOD hysteresis, Budget Particle/Light/Debris/Traffic/NPC, Streaming & Memory cleanup.
local WorldOptimizer = {}

export type Preset = "Cinema" | "Balanced" | "Lite"

export type BudgetSpec = {
    preset: Preset,
    cullDistance: number,
    lodNear: number,
    lodMid: number,
    debrisCap: number,
    smokeCap: number,
    rippleCap: number,
    wakeCap: number,
    particleMult: number,
    maxShadowLights: number,
    maxDynamicLights: number,
    trafficCap: number,
    civGroupCap: number,
    airUnitCap: number,
    audioLoopsCap: number,
    targetFpsNote: string,
}

local BUDGETS: { [Preset]: BudgetSpec } = {
    Cinema = {
        preset = "Cinema", cullDistance = 620, lodNear = 180, lodMid = 340,
        debrisCap = 40, smokeCap = 14, rippleCap = 16, wakeCap = 12,
        particleMult = 1.0, maxShadowLights = 0, maxDynamicLights = 4,
        trafficCap = 8, civGroupCap = 6, airUnitCap = 4, audioLoopsCap = 4,
        targetFpsNote = "PC target 60 FPS (pending Studio measurement)",
    },
    Balanced = {
        preset = "Balanced", cullDistance = 440, lodNear = 135, lodMid = 260,
        debrisCap = 22, smokeCap = 8, rippleCap = 10, wakeCap = 8,
        particleMult = 0.55, maxShadowLights = 0, maxDynamicLights = 2,
        trafficCap = 5, civGroupCap = 4, airUnitCap = 2, audioLoopsCap = 3,
        targetFpsNote = "Mid-range PC / Tablet target 45-60 FPS (pending Studio measurement)",
    },
    Lite = {
        preset = "Lite", cullDistance = 300, lodNear = 95, lodMid = 190,
        debrisCap = 8, smokeCap = 3, rippleCap = 6, wakeCap = 4,
        particleMult = 0.0, maxShadowLights = 0, maxDynamicLights = 0,
        trafficCap = 3, civGroupCap = 2, airUnitCap = 1, audioLoopsCap = 2,
        targetFpsNote = "Mobile / Low-end target 30 FPS (pending Studio measurement)",
    },
}

WorldOptimizer.CELL_SIZE = 64
WorldOptimizer.PRESETS = { "Cinema", "Balanced", "Lite" } :: { Preset }

function WorldOptimizer.getBudget(preset: Preset): BudgetSpec
    return BUDGETS[preset] or BUDGETS.Balanced
end

-- Q01: Spatial partitioning (băm tọa độ thành khóa ô lưới 64×64 studs)
function WorldOptimizer.cellCoords(x: number, z: number): (number, number)
    return math.floor(x / WorldOptimizer.CELL_SIZE), math.floor(z / WorldOptimizer.CELL_SIZE)
end

function WorldOptimizer.cellKey(cx: number, cz: number): string
    return tostring(cx) .. ":" .. tostring(cz)
end

-- Q02 & Q03: LOD 3 bậc (0=Full, 1=Mid, 2=Far, 3=Culled) có hysteresis ±18u chống giật nhấp nháy ranh giới!
function WorldOptimizer.evaluateLOD(dist: number, prevTier: number?, preset: Preset, criticalGameplay: boolean?): number
    if criticalGameplay then
        return 0
    end
    local b = WorldOptimizer.getBudget(preset)
    local h = 18
    local p = prevTier or 0
    if p == 0 then
        if dist > b.cullDistance then return 3
        elseif dist > b.lodMid + h then return 2
        elseif dist > b.lodNear + h then return 1
        else return 0 end
    elseif p == 1 then
        if dist < b.lodNear - h then return 0
        elseif dist > b.cullDistance then return 3
        elseif dist > b.lodMid + h then return 2
        else return 1 end
    elseif p == 2 then
        if dist < b.lodNear - h then return 0
        elseif dist < b.lodMid - h then return 1
        elseif dist > b.cullDistance + h then return 3
        else return 2 end
    else
        if dist < b.cullDistance - h then
            return if dist < b.lodNear then 0 elseif dist < b.lodMid then 1 else 2
        end
        return 3
    end
end

function WorldOptimizer.newGrid()
    local cells: { [string]: { { id: string, x: number, z: number, critical: boolean } } } = {}
    local itemCount = 0

    local function insert(id: string, x: number, z: number, critical: boolean?)
        local cx, cz = WorldOptimizer.cellCoords(x, z)
        local k = WorldOptimizer.cellKey(cx, cz)
        if not cells[k] then
            cells[k] = {}
        end
        table.insert(cells[k], { id = id, x = x, z = z, critical = critical == true })
        itemCount += 1
    end

    local function queryRadius(x: number, z: number, radius: number): { string }
        local minCx, minCz = WorldOptimizer.cellCoords(x - radius, z - radius)
        local maxCx, maxCz = WorldOptimizer.cellCoords(x + radius, z + radius)
        local r2 = radius * radius
        local found: { string } = {}
        for cx = minCx, maxCx do
            for cz = minCz, maxCz do
                local bucket = cells[WorldOptimizer.cellKey(cx, cz)]
                if bucket then
                    for _, item in ipairs(bucket) do
                        local dx = item.x - x
                        local dz = item.z - z
                        if dx * dx + dz * dz <= r2 or item.critical then
                            table.insert(found, item.id)
                        end
                    end
                end
            end
        end
        return found
    end

    -- Q10: Dọn bộ nhớ sạch khi đổi map / rematch
    local function cleanup()
        table.clear(cells)
        itemCount = 0
    end

    return {
        insert = insert,
        queryRadius = queryRadius,
        cleanup = cleanup,
        count = function(): number return itemCount end,
    }
end

return WorldOptimizer
