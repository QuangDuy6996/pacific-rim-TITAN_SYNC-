--!strict
-- Mẫu hư hại pre-fractured theo cấp độ (F01–F08): kính vỡ, bong mặt tiền, lộ khung thép, sụp đổ có kiểm soát, container & trụ đèn.
local FractureLibrary = {}

export type StageVisual = {
    heightScale: number,
    tiltRad: number,
    darken: number,
    exposeSteel: boolean,
    debrisCount: number,
    smokeCount: number,
    windowBrokenRatio: number,
}

local BUILDING_STAGES: { [number]: StageVisual } = {
    [0] = { heightScale = 1.00, tiltRad = 0.00, darken = 0.00, exposeSteel = false, debrisCount = 0, smokeCount = 0, windowBrokenRatio = 0.0 },
    [1] = { heightScale = 0.99, tiltRad = 0.01, darken = 0.08, exposeSteel = false, debrisCount = 4, smokeCount = 1, windowBrokenRatio = 0.25 },
    [2] = { heightScale = 0.95, tiltRad = 0.03, darken = 0.18, exposeSteel = false, debrisCount = 8, smokeCount = 2, windowBrokenRatio = 0.55 },
    [3] = { heightScale = 0.86, tiltRad = 0.07, darken = 0.30, exposeSteel = true, debrisCount = 12, smokeCount = 3, windowBrokenRatio = 0.85 },
    [4] = { heightScale = 0.56, tiltRad = 0.16, darken = 0.44, exposeSteel = true, debrisCount = 16, smokeCount = 4, windowBrokenRatio = 1.00 },
    [5] = { heightScale = 0.20, tiltRad = 0.28, darken = 0.55, exposeSteel = true, debrisCount = 20, smokeCount = 6, windowBrokenRatio = 1.00 },
}

local PROP_STAGES: { [number]: StageVisual } = {
    [0] = { heightScale = 1.00, tiltRad = 0.00, darken = 0.00, exposeSteel = false, debrisCount = 0, smokeCount = 0, windowBrokenRatio = 0 },
    [1] = { heightScale = 0.98, tiltRad = 0.08, darken = 0.10, exposeSteel = false, debrisCount = 2, smokeCount = 0, windowBrokenRatio = 0.5 },
    [2] = { heightScale = 0.92, tiltRad = 0.22, darken = 0.20, exposeSteel = false, debrisCount = 4, smokeCount = 1, windowBrokenRatio = 1.0 },
    [3] = { heightScale = 0.82, tiltRad = 0.42, darken = 0.30, exposeSteel = true, debrisCount = 5, smokeCount = 1, windowBrokenRatio = 1.0 },
    [4] = { heightScale = 0.65, tiltRad = 0.72, darken = 0.40, exposeSteel = true, debrisCount = 6, smokeCount = 2, windowBrokenRatio = 1.0 },
    [5] = { heightScale = 0.35, tiltRad = 1.25, darken = 0.50, exposeSteel = true, debrisCount = 8, smokeCount = 2, windowBrokenRatio = 1.0 },
}

function FractureLibrary.stage(kind: string, level: number): StageVisual
    local lv = math.clamp(math.floor(level + 0.5), 0, 5)
    if kind == "prop" or kind == "container" then
        return PROP_STAGES[lv] or PROP_STAGES[0]
    end
    return BUILDING_STAGES[lv] or BUILDING_STAGES[0]
end

return FractureLibrary
