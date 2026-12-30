--!strict
-- The bay next door, seen through a shutter in the wall behind: another machine of the fleet with its plates off, at a level of detail for its distance.
-- It costs room for meshes that the pilots and the foe need later, so it is there only while nothing goes on here. The shutter goes down first, the machine
-- leaves behind it: nobody sees anything vanish. If the engine has no room the shutter just stays shut.
local Titan = script.Parent
local Body, Loco, Styles = require(Titan.MechBody) :: any, require(Titan.HeavyLocomotion) :: any, require(Titan.MechStyles) :: any
local Maint, Damage, Actor = require(Titan.MechMaintenance) :: any, require(Titan.MechDamage) :: any, require(Titan.MechActor) :: any
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local N = {}
N.__index = N
N.at = V(41, 1.2, 82) -- where the machine stands
N.door = { x0 = 25, x1 = 55, high = 44 } -- the hole HangarSet leaves in the wall at z 62
N.slats, N.speed = 6, 0.24 -- of the way in a second
local STEEL, DARK, PALE, YELLOW, BLACK = C3(70, 78, 86), C3(34, 38, 43), C3(120, 126, 130), C3(176, 128, 34), C3(18, 20, 22)
-- what is being repaired over there: plates that are off, of those the machine has
N.off = { "PanelC_L", "PanelB_L", "Plate_L", "Chest_L", "PanelC_R" }

function N.build(set: any): any
    local mk = set.make
    local put, box, bar, lamp = mk.put, mk.box, mk.bar, mk.lamp
    local X, Y, Z = N.at.X, N.at.Y, N.at.Z
    box(X, -1.5, 82, 38, 3, 40, C3(56, 58, 60), M.Concrete)
    box(X, 0.6, Z, 15, 1.2, 12, C3(44, 47, 51))
    box(X, 48, 82, 38, 1.2, 40, C3(30, 34, 38))
    box(X, 24, 101.6, 38, 48, 1, C3(40, 46, 52))
    for _, s in { -1, 1 } do
        box(X + s * 18.6, 24, 82, 1, 48, 40, C3(44, 50, 56))
        for k = 0, 2 do box(X + s * 17.8, 24, 70 + k * 12, 0.8, 48, 1.6, DARK) end
        local tube = box(X + s * 17.3, 20, 76, 0.25, 15, 0.35, C3(150, 205, 235), M.Neon)
        tube.CastShadow = false
        -- two towers with three decks, rails, a brace
        for _, dz in { -3, 4 } do box(X + s * 10, 18, Z + dz, 0.5, 36, 0.5, YELLOW:Lerp(DARK, 0.35)) box(X + s * 15, 18, Z + dz, 0.5, 36, 0.5, YELLOW:Lerp(DARK, 0.35)) end
        for k = 1, 3 do
            local y = 13 * k - 6.5
            box(X + s * 12.5, y, Z + 0.5, 5.6, 0.3, 8, C3(32, 34, 37))
            bar(V(X + s * 9.9, y + 1.3, Z - 3.4), V(X + s * 15, y + 1.3, Z - 3.4), 0.13, YELLOW)
            bar(V(X + s * 10, y - 6, Z - 3), V(X + s * 15, y, Z - 3), 0.25, DARK)
        end
    end
    bar(V(X - 15, 36, Z + 4), V(X + 15, 36, Z + 4), 1, YELLOW:Lerp(DARK, 0.35))
    for k = 0, 2 do -- the plates that came off, on their trestles
        put("Part", V(3.4, 0.3, 2.6), F(X - 9 + k * 4.4, 1.7, 68.5) * A(0.5, k * 0.7, 0), C3(66, 78, 92), M.Metal)
        box(X - 9 + k * 4.4, 0.7, 69, 2.4, 1.4, 0.4, DARK)
    end
    lamp(V(X - 9, 45, 66), V(X, 15, Z), C3(255, 236, 208), 3, 60, 60, false, 5)
    lamp(V(X + 9, 45, 66), V(X, 18, Z), C3(176, 206, 255), 2.4, 60, 60, false, 5)
    -- the frame of the hole and the shutter: slats that slide up behind the wall above it, one after the other
    local d = N.door
    for _, x in { d.x0 - 0.4, d.x1 + 0.4 } do box(x, d.high / 2, 60.9, 1.4, d.high, 1.8, YELLOW:Lerp(BLACK, 0.2)) end
    box((d.x0 + d.x1) / 2, d.high + 0.5, 60.9, d.x1 - d.x0 + 2, 1.2, 1.8, YELLOW:Lerp(BLACK, 0.2))
    local each = d.high / N.slats
    for i = 1, N.slats do
        set.mover("Shutter" .. i, {
            { V(d.x1 - d.x0 + 0.6, each + 0.1, 0.35), F(), C3(58 + (i % 2) * 6, 64 + (i % 2) * 6, 70 + (i % 2) * 6), M.DiamondPlate },
            { V(d.x1 - d.x0 + 0.6, 0.5, 0.5), F(0, each / 2 - 0.3, -0.05), if i == 1 then YELLOW else STEEL }, { V(0.4, each - 0.4, 0.5), F(-7.5, 0, -0.05), DARK }, { V(0.4, each - 0.4, 0.5), F(7.5, 0, -0.05), DARK },
        })
    end
    local spark, light = put("Part", V(0.4, 0.4, 0.4), F(X, -8, Z), BLACK, M.Metal), Instance.new("PointLight")
    light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = C3(190, 224, 255), 16, 0, false, spark
    local self: any = setmetatable({ set = set, open = -1, goal = 0, clock = 0, quiet = 0, spark = spark, light = light }, N)
    self:slide(0)
    return self
end
-- Middle of a slat at a given opening: it rises until it hangs behind the wall over the hole.
function N.slat(i: number, open: number): Vector3
    local d = N.door
    local each = d.high / N.slats
    return V((d.x0 + d.x1) / 2, math.min((i - 0.5) * each + open * d.high, d.high + each / 2 + 0.6), 62.0 + i * 0.36)
end
function N:slide(open: number)
    if open == self.open then return end
    self.open = open
    for i = 1, N.slats do self.set:put("Shutter" .. i, F(N.slat(i, open))) end
end
function N:load(name: string, data: Instance)
    self.name, self.loading = name, true
    local mine = {}
    self.token = mine
    task.spawn(function()
        local ok, body = pcall(Body.build, data, Actor.scale, 2, function() return self.token ~= mine end, nil, true)
        if self.token ~= mine or not ok or not body then
            if ok and body then body:Destroy() end
            if self.token == mine then self.loading, self.failed = false, true end
            return
        end
        local at = self.set.home * F(N.at)
        local loco = Loco.new(body.spec, Styles[name], Actor.scale, at.X, at.Z, 0)
        local damage, bay = Damage.new(loco), Maint.new(loco, function() end)
        for _, plate in N.off do
            if loco.rest[plate] then damage:drop(plate, true) end
        end
        bay:play("HeldHeavy")
        local pose
        for _ = 1, 100 do
            bay:step(1 / 30)
            pose = loco:step(1 / 30, { x = at.X, z = at.Z, yaw = 0 })
        end
        table.clear(loco.events)
        local up = F(0, at.Y, 0)
        for j, cf in pose do pose[j] = up * cf end
        damage:pose(pose, 1 / 30)
        body:light(0.12, 0, 0.4, 0)
        body:show(pose, at.Position)
        body.model.Name, body.model.Parent = "NextDoor", self.set.root
        self.body, self.loading = body, false
        self.burn = self.set.home:PointToObjectSpace((pose.Forearm_L or pose.Shin_L or pose.Torso).Position)
    end)
end
function N:unload()
    self.token, self.loading, self.name, self.burn = nil, false, nil, nil
    if self.body then
        self.body:Destroy()
        self.body = nil
    end
end
-- calm: nothing goes on in this bay. name: another machine than the one that stands here.
function N:step(dt: number, calm: boolean, name: string?, data: Instance?)
    self.clock += dt
    self.quiet = if calm and name then self.quiet + dt else 0
    if self.name and (self.quiet == 0 or self.name ~= name) then
        self.goal = 0
        if self.open <= 0 then self:unload() end
    elseif not self.name and not self.failed and self.quiet > 3 and name and data then
        self:load(name, data)
    end
    if self.body and self.quiet > 0 and self.name == name then self.goal = 1 end
    if self.open ~= self.goal then self:slide(self.open + math.clamp(self.goal - self.open, -N.speed * dt, N.speed * dt)) end
    local t = self.clock
    local on = self.burn and self.open > 0.1 and math.sin(t * 0.7) > -0.2
    self.light.Brightness = if on then 3 + 5 * math.abs(math.sin(t * 47) * math.sin(t * 31)) else 0
    if on and self.lit ~= self.burn then
        self.lit = self.burn
        self.spark.CFrame = self.set.home * F(self.burn + V(0, 0, -2.2))
        self.spark.Material, self.spark.Color = M.Neon, C3(214, 236, 255)
    end
    self.spark.Transparency = if on then 0 else 1
end
-- The player goes away: no one is there to see it.
function N:leave()
    self:unload()
    self.goal, self.quiet = 0, 0
    self:slide(0)
end
return N
