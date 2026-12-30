--!strict
-- What the last fight says about the machine and about each pilot. Pure: the frame of the server in, rows out. Nothing here changes a reward.
local M = {}
local MIN_SHOWN = 90 -- a part above this is as good as new
-- parts: { [name] = 0..100 } as MechParts.unpack gives them, order: MechParts.list. The worst first, at most most of them.
function M.harm(parts: { [string]: number }?, order: { string }, most: number): { { any } }
    local list = {}
    for i, n in order do
        local v = parts and parts[n]
        if v and v < MIN_SHOWN then table.insert(list, { n, math.floor(v + 0.5), i }) end
    end
    table.sort(list, function(a, b) return if a[2] ~= b[2] then a[2] < b[2] else a[3] < b[3] end)
    while #list > most do table.remove(list) end
    return list
end
-- What a pilot did for the machine, in one number: a seat that only guards is worth as much as one that only strikes.
function M.work(st: any): number
    return (st.damage or 0) / 100 + (st.block or 0) + 2 * (st.parry or 0) + 2 * (st.dodge or 0) + 3 * (st.breaks or 0) + 4 * (st.aid or 0)
end
-- Two pilots in one machine, 0..100: how even the work was, how often they struck together, how often one helped the other.
function M.duo(a: any, b: any, seconds: number): (number, string)
    local x, y = M.work(a), M.work(b)
    if x + y < 1 then return 0, "D" end
    local even = 1 - math.abs(x - y) / (x + y)
    local minutes = math.max(1, seconds / 60)
    local together = math.min(1, math.max(a.combo or 0, b.combo or 0) / minutes / 1.2)
    local help = math.min(1, ((a.aid or 0) + (b.aid or 0)) / 3)
    local n = math.floor(45 * even + 40 * together + 15 * help + 0.5)
    return n, if n >= 85 then "S" elseif n >= 70 then "A" elseif n >= 50 then "B" elseif n >= 30 then "C" else "D"
end
M.rows = { "damage", "rate", "block", "parry", "dodge", "breaks", "combo", "aid" }
function M.value(st: any, row: string, seconds: number): number
    if row == "rate" then return math.floor((st.damage or 0) / math.max(1, seconds / 60) + 0.5) end
    return math.floor((st[row] or 0) + 0.5)
end
return M
