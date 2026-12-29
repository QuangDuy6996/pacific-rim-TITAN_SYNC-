--!strict
-- The pilot's buttons become blows that run into each other. A press that comes too early is kept for a moment, so nothing feels lost.
-- Only the look and the order are decided here; whether a blow is allowed and what it hurts stays with the server (allow).
local C = {}
C.__index = C
local KEEP = 0.38 -- seconds a press waits
C.chains = {
    Light = { "Jab", "Straight", "Hook", "Uppercut" },
    Heavy = { "Heavy", "Overhand", "Smash" },
    Leg = { "FrontKick", "Knee", "Stomp" },
    Body = { "Elbow", "Shoulder", "Backhand" },
    Blade = { "Slash", "SlashReverse", "SlashFlat", "Thrust" },
    BladeHeavy = { "SlashHeavy", "SlashCross" },
} :: { [string]: { string } }
C.ends = { Light = { Heavy = "HammerFist", Leg = "Knee", Body = "BodyCheck" }, Heavy = { Light = "Backhand" }, Blade = { BladeHeavy = "SlashCross" } } :: { [string]: any } -- another button after two blows
local LEFT = { Jab = "L", Hook = "L", Knee = "L", Backhand = "L" } :: { [string]: string }

-- allow(name): may this blow start now? contact(name): seconds until the server's hit, or nil.
function C.new(loco: any, moves: any, allow: ((string) -> boolean)?, contact: ((string) -> number?)?): any
    return setmetatable({ loco = loco, moves = moves, allow = allow or function() return true end, contact = contact or function() return nil end, want = nil, age = 0, chain = nil, count = 0, rest = 9, last = nil }, C)
end
-- The moment from which the next blow may start: shortly after the hit. Defence may break in earlier, but never through a hit.
function C.open(move: any): number
    return (move.contact or 0) + math.max(0.14, (move.long - (move.contact or 0)) * 0.3)
end
function C:press(button: string)
    self.want, self.age = button, 0
end
local function pick(self: any, button: string): string?
    local list = C.chains[button]
    if not list then return if self.moves[button] then button else nil end
    if self.chain and self.chain ~= button and self.count >= 2 and C.ends[self.chain] and C.ends[self.chain][button] then
        return C.ends[self.chain][button]
    end
    if self.chain == button then
        return list[self.count % #list + 1]
    end
    return list[1]
end
-- moving: the speed in studs a second; a heavy blow out of a run becomes a running one. Returns the blow that starts, or nil.
function C:step(dt: number, moving: number?): string?
    self.age += dt
    local act = self.loco.action
    if act and self.last == act.move.name then
        self.rest = 0
    else
        self.rest += dt
        if self.rest > 0.55 then
            self.chain, self.count = nil, 0
        end
    end
    if not self.want then return nil end
    if self.age > KEEP then
        self.want = nil
        return nil
    end
    if act and not act.move.defend and act.move.stay ~= true and act.t < C.open(act.move) then
        return nil
    end
    local button = self.want
    local name = pick(self, button)
    if button == "Heavy" and (moving or 0) > 9 then name = "RunningPunch" end
    if act and act.move.defend and act.move.name == "Parry" and (button == "Light" or button == "Heavy") then name = "Counter" end
    if not name or not self.moves[name] or not self.allow(name) then return nil end
    self.want = nil
    if C.chains[button] and table.find(C.chains[button], name) then
        self.count = if self.chain == button then self.count + 1 else 1
        self.chain = button
        if self.count >= #C.chains[button] then self.chain, self.count = nil, 0 end
    else
        self.chain, self.count = nil, 0
    end
    self.last = name
    self.loco:play(self.moves[name], self.contact(name), LEFT[name] or "R")
    return name
end
return C
