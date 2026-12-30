--!strict
-- The light of a fight. Four lamps travel with the two bodies: two cold ones behind them draw their edges, a warm one before them shows the paint, a low
-- amber one is the burning city. Two more go with a foe that stands apart, or it would come as a black shape. Without them polished metal is black at night. No shadows, no picture, one part each.
local V, F, C3 = Vector3.new, CFrame.new, Color3.fromRGB
local L = {}
L.__index = L
-- back, up, right (in studs, seen from the lens), colour, brightness by night and by day, angle
local LAMPS = {
    { 26, 30, 14, C3(140, 190, 255), 4.6, 2.0, 74 },
    { 24, 24, -20, C3(150, 170, 255), 3.2, 1.2, 74 },
    { -30, 19, -12, C3(255, 232, 206), 4.4, 3.4, 82 },
    { 2, 5, 34, C3(255, 132, 62), 2.8, 0.6, 84 },
} :: { { any } }
local FAR = { { 22, 30, 12, C3(140, 190, 255), 4.2, 1.4, 80 }, { -28, 18, -14, C3(214, 224, 255), 2.6, 0.8, 84 } } :: { { any } }
function L.new(parent: Instance): any
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "FightLight", parent
    local self: any = setmetatable({ folder = folder, list = {}, far = {}, at = nil, way = V(0, 0, -1), on = 0 }, L)
    for i, d in { LAMPS[1], LAMPS[2], LAMPS[3], LAMPS[4], FAR[1], FAR[2] } do
        local p = Instance.new("Part")
        p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size, p.Parent = "Lamp" .. i, true, false, false, false, false, 1, V(1, 1, 1), folder
        local s = Instance.new("SpotLight")
        s.Face, s.Color, s.Range, s.Angle, s.Shadows, s.Brightness, s.Parent = Enum.NormalId.Front, d[4], 60, d[7], false, 0, p
        if i > #LAMPS then self.far[i - #LAMPS] = { part = p, light = s, d = d } else self.list[i] = { part = p, light = s, d = d } end
    end
    return self
end
-- own, foe: where the bodies stand. look: the way of the lens. night: 0..1. eye: the lens, when it looks out of the head: then only the foe is lit and the room stays as dark as it is
function L:step(own: Vector3, foe: Vector3?, look: Vector3, dt: number, night: number, eye: Vector3?)
    local mid = own
    if foe then
        local d = foe - own
        if eye then mid = foe elseif d.Magnitude < 90 then mid = own + (if d.Magnitude > 1 then d.Unit * math.min(d.Magnitude * 0.5, 15) else V(0, 0, 0)) end
    end
    mid = V(mid.X, 13 + math.max(0, own.Y), mid.Z) -- a machine under the helicopters takes its light along
    local flat = V(look.X, 0, look.Z)
    if flat.Magnitude < 0.05 then flat = self.way end
    if not self.at or (self.at - mid).Magnitude > 70 then
        self.at, self.way = mid, flat.Unit
    end
    self.at = self.at:Lerp(mid, 1 - math.exp(-5 * dt))
    local way = self.way:Lerp(flat.Unit, 1 - math.exp(-1.6 * dt)) -- slowly: a turn of the lens does not swing the light
    self.way = if way.Magnitude > 0.1 then way.Unit else flat.Unit
    self.on = math.min(1, self.on + dt * 0.8)
    local right = V(-self.way.Z, 0, self.way.X)
    for _, l in self.list do
        local d = l.d
        local from = self.at + self.way * d[1] + right * d[3] + V(0, d[2], 0)
        local range = 60
        if eye then
            if d[1] < 0 then from = eye + self.way * 7 + right * d[3] + V(0, 9, 0) else range = 38 end -- the warm one stands before the glass, the cold ones do not reach it
        end
        if l.light.Range ~= range then l.light.Range = range end
        l.part.CFrame = CFrame.lookAt(from, self.at)
        local b = (d[6] + (d[5] - d[6]) * night) * self.on
        if math.abs(l.light.Brightness - b) > 0.03 then l.light.Brightness = b end
    end
    local apart = if foe and not eye then math.clamp(((foe - own).Magnitude - 30) / 16, 0, 1) else 0
    for _, l in self.far do
        local d = l.d
        if foe and apart > 0 then
            local at = V(foe.X, 12, foe.Z)
            l.part.CFrame = CFrame.lookAt(at + self.way * d[1] + right * d[3] + V(0, d[2], 0), at)
        end
        local b = (d[6] + (d[5] - d[6]) * night) * apart * self.on
        if math.abs(l.light.Brightness - b) > 0.03 or (b == 0 and l.light.Brightness > 0) then l.light.Brightness = b end
    end
end
function L:off()
    if self.on == 0 then return end
    self.on, self.at = 0, nil
    for _, l in self.list do l.light.Brightness = 0 end
    for _, l in self.far do l.light.Brightness = 0 end
end
return L
