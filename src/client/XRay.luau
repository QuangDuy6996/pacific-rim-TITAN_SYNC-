--!strict
-- The bay looks through the armour: the plates turn to glass, the frame and every part whose state is told stand out in the colour of that state.
local X = {}
X.__index = X
local F, V = CFrame.new, Vector3.new
-- from joint, to joint
X.bones = {
    { "Pelvis", "Spine" }, { "Spine", "Torso" }, { "Torso", "Neck" }, { "Neck", "Head" }, { "Pelvis", "Torso" }, { "Torso", "Head" },
    { "Torso", "UpperArm_L" }, { "UpperArm_L", "Forearm_L" }, { "Forearm_L", "Hand_L" }, { "Torso", "UpperArm_R" }, { "UpperArm_R", "Forearm_R" }, { "Forearm_R", "Hand_R" },
    { "Pelvis", "Thigh_L" }, { "Thigh_L", "Shin_L" }, { "Shin_L", "Foot_L" }, { "Pelvis", "Thigh_R" }, { "Thigh_R", "Shin_R" }, { "Shin_R", "Foot_R" },
} :: { { string } }
X.colors = { Color3.fromRGB(70, 214, 190), Color3.fromRGB(120, 200, 230), Color3.fromRGB(240, 196, 70), Color3.fromRGB(244, 128, 48), Color3.fromRGB(238, 58, 52), Color3.fromRGB(150, 30, 60) }
-- 1 as new .. 6 out of service, by the part of its strength that is left: MechParts.level
function X.color(level: number): Color3
    return X.colors[math.clamp(level, 1, 6)]
end
function X.new(parent: Instance): any
    local origin = Instance.new("Part")
    origin.Name, origin.Anchored, origin.CanCollide, origin.CanQuery, origin.CanTouch, origin.Transparency = "XRay", true, false, false, false, 1
    origin.Size, origin.CFrame, origin.Parent = V(0.2, 0.2, 0.2), F(), parent
    return setmetatable({ origin = origin, rods = {}, marks = {}, k = 0 }, X)
end
local function lamp(self: any, class: string): any
    local a = Instance.new(class) :: any
    a.Adornee, a.AlwaysOnTop, a.ZIndex, a.Parent = self.origin, true, 1, self.origin
    return a
end
-- on: wanted. actor: a machine that stands there (MechActor).
function X.step(self: any, on: boolean, actor: any, dt: number)
    local was = self.k
    self.k = if actor.ready then math.clamp(self.k + (if on then 3 else -3) * dt, 0, 1) else 0
    if not actor.ready then
        if was > 0 then X.hide(self) end
        return
    elseif self.k == 0 and was == 0 then
        return
    end
    actor.body:ghost(self.k * 0.82)
    local pose, scale = actor.loco.pose, actor.size
    local at = actor.loco.at
    self.origin.CFrame = F(at)
    for i, b in X.bones do
        local p, q = pose[b[1]], pose[b[2]]
        if not p or not q or (i == 5 or i == 6) and pose[if i == 5 then "Spine" else "Neck"] then continue end -- the short way only where the long one is missing
        local rod = self.rods[i]
        if not rod then
            rod = lamp(self, "CylinderHandleAdornment")
            self.rods[i] = rod
        end
        local a, c = p.Position - at, q.Position - at
        rod.Height, rod.Radius = math.max(0.1, (c - a).Magnitude), 0.34 * scale
        rod.CFrame = CFrame.lookAt((a + c) / 2, if (c - a).Magnitude > 0.01 then c else a + V(0, 1, 0))
        rod.Color3, rod.Transparency = X.colors[1], 1 - 0.55 * self.k
    end
    for part, sites in actor.damage.sites do
        local s = sites[1]
        local cf = s and pose[s.joint]
        if not cf then continue end
        local ball = self.marks[part]
        if not ball then
            ball = lamp(self, "SphereHandleAdornment")
            self.marks[part] = ball
        end
        local level = actor.damage.level[part] or 1
        ball.CFrame = F((cf * s.off).Position - at)
        ball.Radius = (0.45 + 0.13 * level) * scale
        ball.Color3, ball.Transparency = X.color(level), 1 - (if level > 1 then 0.85 else 0.4) * self.k
    end
end
-- At once, and the armour is metal again. actor: who had it.
function X.hide(self: any, actor: any?)
    self.k = 0
    for _, list in { self.rods, self.marks } do
        for _, a in list do a.Transparency = 1 end
    end
    if actor and actor.ready then actor.body:ghost(0) end
end
return X
