--!strict
-- Keep one rolling window and one winning clip per match.
local function points(st: any): number
    if not st then return 0 end
    return st.damage + 100 * st.block + 250 * st.breaks + 400 * st.combo + 500 * st.aid
end

return function()
    local recent: {any} = {}
    local best: {any} = {}
    local peak = 0
    local function record(d: any)
        local t = d.s.t
        table.insert(recent, d)
        while t - recent[1].s.t > 8 do
            table.remove(recent, 1)
        end
        local first = recent[1]
        if t - first.s.t < 6 then return end
        local score = points(d.stat) - points(first.stat) + 500 * (d.s.saved - first.s.saved)
        if d.other and first.other then
            score += points(d.other) - points(first.other)
        end
        if score > peak then
            peak = score
            best = table.clone(recent)
        end
    end
    local function clip(): {any}
        return table.clone(if peak > 0 then best else recent)
    end
    return { record = record, clip = clip }
end
