--!strict
-- What happens between "match found" and the first second of the match. The server owns the length, the client draws the same plan. Pure.
-- Full 35 to 40 s, Short 9 to 12, Rematch 3 to 5, Skip none. Nobody fights earlier than the others: the match starts for all at the same moment.
local P = {}
P.kinds = { "Rematch", "Short", "Full" } -- value of the Join command; 0 or none = Skip
P.clips = { Full = { 9.8, 6.8, 10.6, 8.2, 9.8, 8.2 }, Short = { 4.4, 3.4, 5.2, 4.4, 4.4, 4.4 }, Rematch = { 2.8, 2.8, 2.8, 2.8, 2.8, 2.8 } } :: { [string]: { number } } -- by frame, same as MechStartup
P.rows = {
    Full = { { "Found", 1.1 }, { "Clear", 5.1 }, { "Sync", 4.4 }, { "Startup", 0 }, { "Launch", 8.4 }, { "Drop", 10.35 } }, -- Drop: Deployment.RELEASE + fall + AFTER.GameplayStart - P.CARRY
    Short = { { "Found", 1 }, { "Clear", 1.4 }, { "Startup", 0 }, { "Launch", 4.4 } },
    Rematch = { { "Found", 0.7 }, { "Startup", 0 }, { "Launch", 1 } },
} :: { [string]: { { any } } }
P.CARRY = 3.2 -- the flight is already on its way when the picture leaves the bay
-- How the machine leaves the bay: through the roof, straight up. Seconds from the start of "Launch", before it when negative. Nothing here may change its order:
-- the leaves are open before a cable comes down, the cables carry before the clamps let go, the clamps are out of the way before it moves.
P.sky = {
    Full = { roof = { -2, 1.8 }, cable = { 1, 2.6 }, lock = 2.7, load = { 2.8, 3.7 }, free = 3.7, lift = { 4.4, 8.4 }, high = 66 },
    Short = { roof = { -4.4, -0.9 }, cable = { -1.3, 0.2 }, lock = 0.25, load = { 0.3, 0.8 }, free = 0.8, lift = { 1.3, 4.4 }, high = 66 },
} :: { [string]: any }
P.CLEAR = 61 -- studs: the feet are over the roof
P.states = { "HangarIdle", "MatchFound", "CrewClear", "PilotLock", "SystemBoot", "RoofOpening", "CableLowering", "CableAttached", "LoadTransfer", "VerticalLift", "RoofClear", "Transport", "Release", "Landing", "Recovery", "CombatReady" }
local function smooth(x: number): number
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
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
-- When a phase begins.
function P.from(kind: string, frame: number, name: string): number
    local sum = 0
    for _, r in P.rows[kind] or {} do
        if r[1] == name then return sum end
        sum += span(kind, frame, r)
    end
    return sum
end
-- s: seconds since Launch began. How far the leaves are open, how much of the weight hangs on the cables (0..1 each), how high the feet are.
function P.roof(kind: string, s: number): number
    local a = P.sky[kind].roof
    return smooth((s - a[1]) / (a[2] - a[1]))
end
function P.weight(kind: string, s: number): number
    local a = P.sky[kind].load
    return smooth((s - a[1]) / (a[2] - a[1]))
end
function P.high(kind: string, s: number): number
    local a = P.sky[kind]
    local u = math.clamp((s - a.lift[1]) / (a.lift[2] - a.lift[1]), 0, 1)
    return a.high * u * u * (1.6 - 0.6 * u) -- heavy at first, still climbing when the picture goes over to the flight
end
-- The state of the way out, for everybody who has to know it (picture, sound, HUD). One clock, the server's: two pilots see the same.
function P.state(kind: string, frame: number, at: number): string
    local name, _, sec = P.at(kind, frame, at)
    if name == "Found" then return "MatchFound" elseif name == "Clear" then return "CrewClear" elseif name == "Sync" then return "PilotLock" elseif name == "Done" then return "CombatReady" end
    if name == "Drop" then
        local t = sec + P.CARRY -- as in Deployment
        return if t < 6.4 then "Transport" elseif t < 7.15 then "Release" elseif t < 8.1 then "Landing" else "Recovery"
    end
    local sky = P.sky[kind]
    if not sky then return "SystemBoot" end
    local s = at - P.from(kind, frame, "Launch")
    if s < sky.roof[1] then return "SystemBoot" elseif s < sky.cable[1] then return "RoofOpening" elseif s < sky.lock then return "CableLowering" elseif s < sky.load[1] then return "CableAttached" end
    if s < sky.lift[1] then return "LoadTransfer" end
    return if P.high(kind, s) < P.CLEAR then "VerticalLift" else "RoofClear"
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
