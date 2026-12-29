--!strict
-- Chọn mức chi tiết phá hủy theo khoảng cách camera & preset Cinema / Balanced / Lite (F01–F10)
local DestructionLOD = {}

export type Mode = "Full" | "Simplified" | "Minimal"

function DestructionLOD.evaluate(dist: number, preset: string): Mode
    if preset == "Lite" then
        return "Minimal"
    elseif preset == "Balanced" then
        return if dist <= 180 then "Full" elseif dist <= 320 then "Simplified" else "Minimal"
    else
        return if dist <= 260 then "Full" else "Simplified"
    end
end

return DestructionLOD
