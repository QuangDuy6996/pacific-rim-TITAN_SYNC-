--!strict
-- Lưu trữ trạng thái hình học nguyên bản & áp 6 cấp hư hại lên công trình / container / trụ đèn (F01–F10)
local Fracture = require(script.Parent.FractureLibrary)
local Kit = require(script.Parent.WorldKit)

local V, F, A = Kit.V, Kit.F, Kit.A
local rgb = Kit.rgb

local BuildingDamage = {}

export type SavedPart = {
    part: Part,
    origCF: CFrame,
    origSize: Vector3,
    origColor: Color3,
    origTrans: number,
    isGlow: boolean,
}

export type ManagedBuilding = {
    id: string,
    kind: string,
    baseY: number,
    cx: number,
    cz: number,
    level: number,
    saved: { SavedPart },
}

function BuildingDamage.capture(item: { id: string, kind: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, parts: { Part } }): ManagedBuilding
    local saved: { SavedPart } = {}
    for _, p in ipairs(item.parts) do
        table.insert(saved, {
            part = p,
            origCF = p.CFrame,
            origSize = p.Size,
            origColor = p.Color,
            origTrans = p.Transparency or 0,
            isGlow = p.Material == Enum.Material.Neon,
        })
    end
    return {
        id = item.id,
        kind = item.kind,
        baseY = math.max(0, item.y - item.sy * 0.5),
        cx = item.x,
        cz = item.z,
        level = 0,
        saved = saved,
    }
end

function BuildingDamage.apply(mb: ManagedBuilding, level: number)
    local lv = math.clamp(math.floor(level + 0.5), 0, 5)
    mb.level = lv
    local vis = Fracture.stage(mb.kind, lv)
    local steelCol = rgb("262e38")
    local glowIdx = 0
    for idx, sp in ipairs(mb.saved) do
        if lv == 0 then
            sp.part.CFrame = sp.origCF
            sp.part.Size = sp.origSize
            sp.part.Color = sp.origColor
            sp.part.Transparency = sp.origTrans
        else
            local newYSize = math.max(0.4, sp.origSize.Y * vis.heightScale)
            sp.part.Size = V(sp.origSize.X, newYSize, sp.origSize.Z)
            local relY = sp.origCF.Position.Y - mb.baseY
            local sunkY = mb.baseY + relY * vis.heightScale
            local tiltDir = if (idx % 2 == 0) then 1 else -1
            local basePos = V(sp.origCF.Position.X, sunkY, sp.origCF.Position.Z)
            local rotOnly = sp.origCF - sp.origCF.Position
            sp.part.CFrame = F(basePos) * rotOnly * A(vis.tiltRad * 0.6 * tiltDir, 0, vis.tiltRad * tiltDir)
            if sp.isGlow then
                glowIdx += 1
                -- Kính sáng tắt dần theo tỷ lệ kính vỡ (windowBrokenRatio)
                local broken = ((glowIdx * 37) % 100) / 100 < vis.windowBrokenRatio
                sp.part.Transparency = if broken then 0.96 else sp.origTrans
            else
                -- Lộ khung thép sẫm ở mức Heavy / Collapse (F04–F06)
                local tCol = if vis.exposeSteel and idx == 1 then steelCol else sp.origColor:Lerp(steelCol, vis.darken)
                sp.part.Color = tCol
                sp.part.Transparency = sp.origTrans
            end
        end
    end
end

return BuildingDamage
