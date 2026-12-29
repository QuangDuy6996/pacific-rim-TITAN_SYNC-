--!strict
-- Bộ điều khiển Phá hủy Thành phố độc lập (Nhóm F — F01–F10)
-- API chuẩn bàn giao cho Codex & Claude: ApplyImpact, SetBuildingDamage, CollapseBuilding, ResetDestruction.
local Structural = require(script.Parent.StructuralState)
local Fracture = require(script.Parent.FractureLibrary)
local Debris = require(script.Parent.DebrisPool)
local LOD = require(script.Parent.DestructionLOD)
local BDamage = require(script.Parent.BuildingDamage)

local DestructionController = {}

function DestructionController.new(parent: Instance)
    local state = Structural.new()
    local pool = Debris.new(parent)
    local managed: { [string]: BDamage.ManagedBuilding } = {}
    local simClock = 0

    local function registerList(items: { { id: string, kind: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, parts: { Part } } }?)
        if not items then return end
        for _, item in ipairs(items) do
            state.register(item.id, item.kind, item.x, item.y, item.z, item.sx, item.sy, item.sz)
            managed[item.id] = BDamage.capture(item)
        end
    end

    local function setBuildingDamage(id: string, level: number, camPos: Vector3?, preset: string?): boolean
        local ok = state.setLevel(id, level, simClock)
        local mb = managed[id]
        if ok and mb then
            BDamage.apply(mb, level)
            local rec = state.get(id)
            if rec and level > 0 then
                local dist = if camPos then math.sqrt((rec.x - camPos.X) ^ 2 + (rec.z - camPos.Z) ^ 2) else 80
                local mode = LOD.evaluate(dist, preset or "Cinema")
                if mode ~= "Minimal" then
                    local st = Fracture.stage(rec.kind, level)
                    local scale = if mode == "Simplified" then 0.5 else 1.0
                    pool.spawnBurst(rec.x, rec.y, rec.z, 0, 0, math.floor(st.debrisCount * scale), math.floor(st.smokeCount * scale), preset or "Cinema")
                end
            end
        end
        return ok
    end

    local function collapseBuilding(id: string, camPos: Vector3?, preset: string?): boolean
        return setBuildingDamage(id, 5, camPos, preset)
    end

    local function applyImpact(position: Vector3, direction: Vector3, strength: number, radius: number, camPos: Vector3?, preset: string?)
        local hits = state.applyImpact(position.X, position.Y, position.Z, strength, radius, simClock)
        local dx, dz = direction.X, direction.Z
        local mag = math.sqrt(dx * dx + dz * dz)
        if mag > 0.001 then dx /= mag; dz /= mag end
        for _, h in ipairs(hits) do
            local mb = managed[h.id]
            local rec = state.get(h.id)
            if mb and rec then
                BDamage.apply(mb, h.newLevel)
                if h.newLevel > h.prevLevel then
                    local dist = if camPos then math.sqrt((rec.x - camPos.X) ^ 2 + (rec.z - camPos.Z) ^ 2) else 80
                    local mode = LOD.evaluate(dist, preset or "Cinema")
                    if mode ~= "Minimal" then
                        local st = Fracture.stage(rec.kind, h.newLevel)
                        local scale = if mode == "Simplified" then 0.5 else 1.0
                        pool.spawnBurst(rec.x, rec.y, rec.z, dx, dz, math.floor(st.debrisCount * scale), math.floor(st.smokeCount * scale), preset or "Cinema")
                    end
                end
            end
        end
        return hits
    end

    local function resetDestruction()
        state.reset()
        pool.reset()
        for _, mb in pairs(managed) do
            BDamage.apply(mb, 0)
        end
    end

    local function step(dt: number)
        local safeDt = math.clamp(if dt == dt and dt < math.huge then dt else 0, 0, 0.1)
        simClock += safeDt
        pool.step(safeDt)
    end

    return {
        Register = registerList,
        ApplyImpact = applyImpact,
        SetBuildingDamage = setBuildingDamage,
        CollapseBuilding = collapseBuilding,
        ResetDestruction = resetDestruction,
        GetCityDamageReport = state.summary,
        GetBuilding = state.get,
        Ids = state.ids,
        Step = step,
        PoolStats = function() return { size = pool.poolSize(), active = pool.activeCount() } end,
    }
end

return DestructionController
