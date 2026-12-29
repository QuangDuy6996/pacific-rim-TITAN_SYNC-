--!strict
-- What happens between "match found" and the first second of the match. The server owns the length, the client draws the same plan. Pure.
-- Full 25 to 40 s, Short 8 to 12, Rematch 3 to 5, Skip none. Nobody fights earlier than the others: the match starts for all at the same moment.
local P = {}
P.kinds = { "Rematch", "Short", "Full" } -- value of the Join command; 0 or none = Skip
P.clips = { Full = { 9.8, 6.8, 10.6, 8.2 }, Short = { 4.4, 3.4, 5.2, 4.4 }, Rematch = { 2.8, 2.8, 2.8, 2.8 } } :: { [string]: { number } } -- by frame, same as MechStartup
P.rows = {
    Full = { { "Found", 1.2 }, { "Clear", 6.1 }, { "Sync", 5 }, { "Startup", 0 }, { "Launch", 3.4 }, { "Drop", 13.6 } }, -- Drop: Deployment.RELEASE + fall + AFTER.GameplayStart
    Short = { { "Found", 1 }, { "Clear", 1.4 }, { "Startup", 0 }, { "Launch", 2.6 } },
    Rematch = { { "Found", 0.7 }, { "Startup", 0 }, { "Launch", 1 } },
} :: { [string]: { { any } } }
local function span(kind: string, frame: number, row: { any }): number
    return if row[1] == "Startup" then (P.clips[kind][frame] or P.clips[kind][1]) else row[2]
end
function P.kind(v: any): string?
    return if type(v) == "number" then P.kinds[v] else nil
end
function P.long(kind: string, frame: number): number
    local sum = 0
    for _, r in P.rows[kind] or {} do sum += span(kind, frame, r) end
    return sum
end
-- Name of the phase at this second, 0..1 of it, seconds in it, its length.
function P.at(kind: string, frame: number, at: number): (string, number, number, number)
    local t = math.max(0, at)
    for _, r in P.rows[kind] or {} do
        local long = span(kind, frame, r)
        if t < long then return r[1], t / long, t, long end
        t -= long
    end
    return "Done", 1, t, 1
end
return P
