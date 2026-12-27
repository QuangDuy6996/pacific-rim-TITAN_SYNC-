--!strict
-- Pure reducer for a bounded weekly community challenge. No personal data in shared totals.
local S: any = {}
function S.new(week: number): any
    return { week = week, damage = 0, goal = 25000, claims = {}, count = 0 }
end
function S.reduce(old: any, week: number, key: string, damage: number): any
    local p = old or S.new(week)
    if p.week ~= week or p.claims[key] or p.damage >= p.goal or damage <= 0 or damage ~= damage then
        return p
    end
    local contribution = math.clamp(math.floor(damage), 1, 1000)
    p.damage = math.min(p.goal, p.damage + contribution)
    p.claims[key] = true
    p.count += 1
    return p
end
return S
