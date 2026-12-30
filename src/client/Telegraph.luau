--!strict
-- The warning on the ground: a thin broken circle where the blow will land and a second one that closes on it. Nothing is filled, the street and the feet stay in the picture.
-- The maps still own discs of their own for this. `hide` gives them the same match with a blow of no size, so no map has to be changed.
local V, F = Vector3.new, CFrame.new
local T = {}
T.__index = T
local N = 28 -- dashes of one circle
local RED, VIOLET, CYAN, GREEN, AMBER, WHITE = Color3.fromRGB(255, 58, 60), Color3.fromRGB(196, 92, 255), Color3.fromRGB(66, 230, 255), Color3.fromRGB(73, 240, 160), Color3.fromRGB(255, 176, 72), Color3.fromRGB(255, 244, 226)
local AWAY = F(0, -190, 0)

local calm: any, seen: any = nil, nil
local quiet: any = setmetatable({ radius = 0.01 }, { __index = function(_, k: any) return calm and calm[k] end })
local match: any = setmetatable({ enemy = quiet }, { __index = function(_, k: any) return seen and seen[k] end })
function T.hide(s: any): any
    if not s or not s.enemy then return s end
    seen, calm = s, s.enemy
    return match
end

function T.new(parent: Instance): any
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "Telegraph", parent
    local parts: { BasePart }, at: { CFrame } = {}, table.create(2 * N, AWAY)
    for i = 1, 2 * N do
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Color = true, false, false, false, false, Enum.Material.Neon, RED
        p.Transparency, p.Size, p.CFrame, p.Parent = if i > N then 0.15 else 0.3, V(1, 0.08, if i > N then 0.34 else 0.6), AWAY, folder
        parts[i] = p
    end
    return setmetatable({ parts = parts, at = at, on = false, r = 0, long = 0, tint = nil, inner = nil }, T)
end

-- s: the match, t: its time as drawn, y: height of the ground or of the water there
function T:step(s: any, t: number, y: number)
    local e = s and s.enemy
    if not e or e.hp <= 0 or (e.state ~= "Wind" and e.state ~= "Dive") then
        if self.on then
            self.on, self.r = false, 0
            table.clear(self.at)
            for i = 1, 2 * N do self.at[i] = AWAY end
            workspace:BulkMoveTo(self.parts, self.at, Enum.BulkMoveMode.FireCFrameChanged)
        end
        return
    end
    self.on = true
    local r, left = e.radius or 18, (e.untilAt or t) - t
    local x, z = e.tx or e.x, e.tz or e.z
    local open = r * math.clamp(left / math.max(0.1, e.duration or 1.5), 0, 1)
    local tint = if e.attack == "Crush" and e.exposed then CYAN elseif e.attack == "Shock" or e.unblockable == true then VIOLET else RED
    local inner = if e.attack == "Crush" and e.struck then GREEN elseif left < 0.35 then WHITE else AMBER -- white: now
    if self.tint ~= tint or self.inner ~= inner then
        self.tint, self.inner = tint, inner
        for i, p in self.parts do p.Color = if i > N then inner else tint end
    end
    if self.r ~= r then
        self.r = r
        for i = 1, N do self.parts[i].Size = V(2 * math.pi * r / N * 0.62, 0.08, 0.6) end
    end
    local long = 2 * math.pi * open / N * 0.9
    if math.abs(long - self.long) > 0.06 then
        self.long = long
        for i = N + 1, 2 * N do self.parts[i].Size = V(math.max(0.1, long), 0.08, 0.34) end
    end
    for i = 1, N do
        local turn = CFrame.Angles(0, i / N * 2 * math.pi, 0)
        self.at[i] = F(x, y, z) * turn * F(0, 0, r)
        self.at[N + i] = F(x, y + 0.05, z) * turn * F(0, 0, open)
    end
    workspace:BulkMoveTo(self.parts, self.at, Enum.BulkMoveMode.FireCFrameChanged)
end
return T
