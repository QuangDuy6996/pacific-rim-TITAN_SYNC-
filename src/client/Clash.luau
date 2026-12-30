--!strict
-- What the server says about throws, walls and falls (shared/Blocks), for whoever draws them. Nothing is decided here.
-- Every line has its own number. A client that comes later, or a replay, takes the city as it is written and lets the old numbers be.
local Blocks = require(game:GetService("ReplicatedStorage"):WaitForChild("Titan").Blocks) :: any
local V = Vector3.new
local M: any = {}
local text, list = "", {} :: { any }
function M.list(match: any): { any }
    local now = (match and match.clash) or ""
    if now ~= text then text, list = now, Blocks.heard(now) end
    return list
end
-- The last line of one kind about one body ("E", "M1") that is not older than `long` seconds.
function M.last(match: any, who: string, kind: string, t: number, long: number): any?
    local l = M.list(match)
    for i = #l, 1, -1 do
        local e = l[i]
        if e.who == who and e.type == kind and t >= e.t - 0.05 and t < e.t + long then return e end
    end
    return nil
end
-- Did the server itself tell that this body came down just now?
function M.fell(match: any, who: string, t: number): boolean
    for _, kind in { "KaijuFall", "MechFall", "WaterEntry" } do
        if M.last(match, who, kind, t + 0.4, 1.6) then return true end
    end
    return false
end

-- One per fight on the screen. ctx: { town() -> CityLife?, body(who) -> actor?, tell(type, data), epoch() -> number }
function M.new(ctx: any): any
    local self: any = { seen = nil :: number?, city = "", live = true, t = 0, town = nil }
    -- live: this is the fight itself. A replay shows the same blows again, but nobody else hears of them a second time. Returns how much the ground shook, 0..1.
    function self.step(match: any, live: boolean, ear: Vector3?): number
        if not match or match.city == nil then return 0 end
        if live ~= self.live or match.t < self.t - 0.5 then self.seen = nil end -- a replay, its end, or the next match: old numbers are not told again
        self.live, self.t = live, match.t
        local town, first, fresh = ctx.town(), self.seen == nil, false
        if match.city ~= self.city or first then
            self.city = match.city
            fresh = true
        end
        if town and (fresh or town ~= self.town) then town:serve(Blocks.read(match.city), Blocks.known, first or town ~= self.town) end
        self.town = town
        local shake = 0
        local newest = self.seen or 0
        for _, e in M.list(match) do
            if e.n > (self.seen or 0) then
                newest = math.max(newest, e.n)
                if not first then
                    local body = ctx.body(e.who)
                    local low = if body then body.size or 1 else 1
                    local at = V(e.x, if e.house ~= "" then 11 * low else 1, e.z)
                    local normal = if e.nx ~= 0 or e.nz ~= 0 then V(e.nx, 0, e.nz) else V(0, 1, 0)
                    local way = V(e.vx, 0, e.vz)
                    local force = math.clamp(e.work, 0.1, 2.4)
                    if live then ctx.tell(e.type, {
                        eventId = `c{ctx.epoch()}:{e.n}`, timestamp = e.t, sourceId = if e.by == "E" then "foe" else "mech" .. string.sub(e.by, 2), targetId = if e.who == "E" then "foe" else "mech" .. string.sub(e.who, 2),
                        position = at, normal = normal, velocity = way, direction = if way.Magnitude > 0.1 then way else -normal, force = force, radius = 5 + 7 * math.min(force, 1.6), material = if e.type == "WaterEntry" then "Water" elseif e.house ~= "" then "Concrete" else "Metal",
                        attackType = if e.state ~= "" then `{e.type}:{e.state}` else e.type, buildingId = if e.house ~= "" then e.house else nil, zoneId = if e.bay ~= "" then e.bay else nil, confirmed = true, name = if body then body.name else nil,
                    }) end
                    if e.house ~= "" and e.work > 0 then
                        if town and town.met then town:met(e.house, at, normal, e.work) end
                        if body and body.crash then body.crash(at, normal, force) end
                    end
                    local far = if ear then (at - ear).Magnitude else 0
                    local heavy = if e.house ~= "" and e.work > 0 then 0.5 * math.min(1.3, force ^ 0.5) elseif e.type == "KaijuFall" or e.type == "MechFall" or e.type == "WaterEntry" then 0.28 else 0
                    shake = math.max(shake, heavy * math.clamp(1 - (far - 40) / 160, 0, 1))
                end
            end
        end
        self.seen = newest
        return shake
    end
    return self
end
return M
