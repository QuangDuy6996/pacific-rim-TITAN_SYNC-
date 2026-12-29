--!strict
-- Thuần Luau (luau-analyze safe): Máy trạng thái phá hủy công trình 6 bậc (F01–F06, F09–F10)
-- 0=Intact, 1=Light(kính vỡ/nứt), 2=Moderate(bong mặt tiền), 3=Heavy(lộ khung thép), 4=PartialCollapse, 5=Collapsed
local StructuralState = {}

export type DamageLevel = number -- 0..5

export type BuildingRecord = {
    id: string,
    kind: string,
    x: number,
    y: number,
    z: number,
    sx: number,
    sy: number,
    sz: number,
    hp: number,
    maxHp: number,
    level: DamageLevel,
    hitCount: number,
}

export type CityDamageSummary = {
    totalStructures: number,
    intact: number,
    damaged: number,
    collapsed: number,
    damagePercent: number,
    eventsLogged: number,
}

local LEVEL_NAMES = {
    [0] = "Intact",
    [1] = "Light",
    [2] = "Moderate",
    [3] = "Heavy",
    [4] = "PartialCollapse",
    [5] = "Collapsed",
}

function StructuralState.levelName(level: number): string
    local clamped = math.clamp(math.floor(level + 0.5), 0, 5)
    return LEVEL_NAMES[clamped] or "Intact"
end

function StructuralState.levelFromRatio(hpRatio: number): DamageLevel
    if hpRatio >= 0.99 then
        return 0
    elseif hpRatio >= 0.78 then
        return 1
    elseif hpRatio >= 0.56 then
        return 2
    elseif hpRatio >= 0.34 then
        return 3
    elseif hpRatio >= 0.12 then
        return 4
    else
        return 5
    end
end

function StructuralState.new()
    local records: { [string]: BuildingRecord } = {}
    local order: { string } = {}
    local history: { { id: string, level: number, t: number } } = {}

    local function register(id: string, kind: string, x: number, y: number, z: number, sx: number, sy: number, sz: number)
        local maxHp = if kind == "prop" then 40 elseif kind == "container" then 80 else 200
        if not records[id] then
            table.insert(order, id)
        end
        records[id] = {
            id = id,
            kind = kind,
            x = x,
            y = y,
            z = z,
            sx = sx,
            sy = sy,
            sz = sz,
            hp = maxHp,
            maxHp = maxHp,
            level = 0,
            hitCount = 0,
        }
    end

    local function setLevel(id: string, level: number, t: number?): boolean
        local r = records[id]
        if not r then
            return false
        end
        local lv = math.clamp(math.floor(level + 0.5), 0, 5)
        r.level = lv
        local hpScale = ({ [0] = 1.0, [1] = 0.82, [2] = 0.62, [3] = 0.40, [4] = 0.18, [5] = 0.0 })[lv] or 0
        r.hp = r.maxHp * hpScale
        table.insert(history, { id = id, level = lv, t = t or 0 })
        return true
    end

    local function applyImpact(px: number, py: number, pz: number, strength: number, radius: number, t: number?): { { id: string, prevLevel: number, newLevel: number, dist: number } }
        local affected: { { id: string, prevLevel: number, newLevel: number, dist: number } } = {}
        local safeStr = math.max(0, if strength == strength and strength < math.huge then strength else 0)
        local safeRad = math.max(1, if radius == radius and radius < math.huge then radius else 1)
        for _, id in ipairs(order) do
            local r = records[id]
            local dx = r.x - px
            local dy = (r.y - py) * 0.35
            local dz = r.z - pz
            local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
            local reach = safeRad + math.max(r.sx, r.sz) * 0.5
            if dist <= reach then
                local falloff = math.clamp(1 - dist / reach, 0.15, 1)
                local prev = r.level
                r.hp = math.max(0, r.hp - safeStr * falloff)
                r.hitCount += 1
                r.level = StructuralState.levelFromRatio(r.hp / math.max(1, r.maxHp))
                if r.level ~= prev then
                    table.insert(history, { id = id, level = r.level, t = t or 0 })
                end
                table.insert(affected, { id = id, prevLevel = prev, newLevel = r.level, dist = dist })
            end
        end
        return affected
    end

    local function collapse(id: string, t: number?): boolean
        return setLevel(id, 5, t)
    end

    local function reset()
        for _, id in ipairs(order) do
            local r = records[id]
            r.hp = r.maxHp
            r.level = 0
            r.hitCount = 0
        end
        table.clear(history)
    end

    local function summary(): CityDamageSummary
        local total = #order
        local intact, damaged, collapsed = 0, 0, 0
        local sumDamage = 0
        for _, id in ipairs(order) do
            local r = records[id]
            if r.level == 0 then
                intact += 1
            elseif r.level >= 5 then
                collapsed += 1
                sumDamage += 1
            else
                damaged += 1
                sumDamage += r.level / 5
            end
        end
        return {
            totalStructures = total,
            intact = intact,
            damaged = damaged,
            collapsed = collapsed,
            damagePercent = if total > 0 then math.floor((sumDamage / total) * 100 + 0.5) else 0,
            eventsLogged = #history,
        }
    end

    return {
        register = register,
        setLevel = setLevel,
        applyImpact = applyImpact,
        collapse = collapse,
        reset = reset,
        summary = summary,
        get = function(id: string): BuildingRecord? return records[id] end,
        ids = function(): { string } return order end,
        historyCount = function(): number return #history end,
    }
end

return StructuralState
