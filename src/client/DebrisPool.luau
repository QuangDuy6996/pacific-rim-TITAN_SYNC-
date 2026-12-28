--!strict
-- Object Pooling cố định cho mảnh vụn & khói bụi phá hủy (F07): ZERO runtime Instance.new, không dùng physics nặng!
local Kit = require(script.Parent.WorldKit)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb

local DebrisPool = {}

export type PoolSlot = {
    part: Part,
    active: boolean,
    isSmoke: boolean,
    px: number,
    py: number,
    pz: number,
    vx: number,
    vy: number,
    vz: number,
    rot: number,
    life: number,
    maxLife: number,
}

local MAX_DEBRIS = 40
local MAX_SMOKE = 14

function DebrisPool.new(parent: Instance)
    local folder = Instance.new("Folder")
    folder.Name = "World_DebrisPool"
    folder.Parent = parent

    local slots: { PoolSlot } = {}
    local debrisCol = rgb("494f56")
    local smokeCol = rgb("7d868f")

    for i = 1, MAX_DEBRIS do
        local p = Kit.box(folder, V(2.2, 1.4, 2.0), F(0, -120, 0), debrisCol, Kit.mat.concrete, nil, 1, false)
        p.Name = "Debris_" .. i
        table.insert(slots, {
            part = p, active = false, isSmoke = false,
            px = 0, py = -120, pz = 0, vx = 0, vy = 0, vz = 0, rot = 0, life = 0, maxLife = 1,
        })
    end
    for i = 1, MAX_SMOKE do
        local p = Kit.box(folder, V(6, 6, 6), F(0, -120, 0), smokeCol, Enum.Material.SmoothPlastic, "Ball", 1, false)
        p.Name = "DustPlume_" .. i
        table.insert(slots, {
            part = p, active = false, isSmoke = true,
            px = 0, py = -120, pz = 0, vx = 0, vy = 0, vz = 0, rot = 0, life = 0, maxLife = 1,
        })
    end

    local cursorDebris = 0
    local cursorSmoke = 0
    local activeCount = 0

    local function budgetForPreset(preset: string): (number, number)
        if preset == "Lite" then
            return 8, 3
        elseif preset == "Balanced" then
            return 22, 8
        end
        return MAX_DEBRIS, MAX_SMOKE
    end

    local function spawnBurst(x: number, y: number, z: number, dirX: number, dirZ: number, count: number, smokeCount: number, preset: string)
        local maxD, maxS = budgetForPreset(preset)
        local nD = math.min(count, maxD)
        local nS = math.min(smokeCount, maxS)
        for i = 1, nD do
            cursorDebris = (cursorDebris % maxD) + 1
            local s = slots[cursorDebris]
            local ang = (i / math.max(1, nD)) * math.pi * 2 + cursorDebris * 0.37
            local spd = 14 + (i % 5) * 6
            s.active = true
            s.px, s.py, s.pz = x + math.cos(ang) * 4, math.max(2, y), z + math.sin(ang) * 4
            s.vx = math.cos(ang) * spd + dirX * 12
            s.vy = 14 + (i % 4) * 5
            s.vz = math.sin(ang) * spd + dirZ * 12
            s.rot = ang
            s.life = 0
            s.maxLife = 1.6 + (i % 3) * 0.45
            s.part.Transparency = 0
        end
        for i = 1, nS do
            cursorSmoke = (cursorSmoke % maxS) + 1
            local s = slots[MAX_DEBRIS + cursorSmoke]
            local ang = (i / math.max(1, nS)) * math.pi * 2
            s.active = true
            s.px, s.py, s.pz = x + math.cos(ang) * 6, math.max(2, y * 0.5), z + math.sin(ang) * 6
            s.vx = math.cos(ang) * 4
            s.vy = 5.5 + (i % 3) * 2
            s.vz = math.sin(ang) * 4
            s.rot = 0
            s.life = 0
            s.maxLife = 2.4 + (i % 2) * 0.8
            s.part.Transparency = 0.42
        end
    end

    local function step(dt: number)
        local safeDt = math.clamp(if dt == dt and dt < math.huge then dt else 0, 0, 0.1)
        activeCount = 0
        for _, s in ipairs(slots) do
            if s.active then
                s.life += safeDt
                if s.life >= s.maxLife then
                    s.active = false
                    s.part.Transparency = 1
                    s.part.CFrame = F(0, -120, 0)
                else
                    activeCount += 1
                    if s.isSmoke then
                        s.px += s.vx * safeDt
                        s.py += s.vy * safeDt
                        s.pz += s.vz * safeDt
                        local u = s.life / s.maxLife
                        local sz = 5 + u * 16
                        s.part.Size = V(sz, sz * 0.8, sz)
                        s.part.Transparency = 0.42 + u * 0.56
                        s.part.CFrame = F(s.px, s.py, s.pz)
                    else
                        s.vy -= 42 * safeDt
                        s.px += s.vx * safeDt
                        s.py = math.max(0.7, s.py + s.vy * safeDt)
                        if s.py <= 0.72 then
                            s.vx *= 0.65
                            s.vz *= 0.65
                            s.vy = 0
                        end
                        s.pz += s.vz * safeDt
                        s.rot += safeDt * 3.5
                        local u = s.life / s.maxLife
                        s.part.Transparency = if u > 0.75 then (u - 0.75) * 4 else 0
                        s.part.CFrame = F(s.px, s.py, s.pz) * A(s.rot, s.rot * 0.7, 0)
                    end
                end
            end
        end
    end

    local function reset()
        activeCount = 0
        for _, s in ipairs(slots) do
            s.active = false
            s.life = 0
            s.part.Transparency = 1
            s.part.CFrame = F(0, -120, 0)
        end
    end

    return {
        folder = folder,
        spawnBurst = spawnBurst,
        step = step,
        reset = reset,
        poolSize = function(): number return #slots end,
        activeCount = function(): number return activeCount end,
    }
end

return DebrisPool
