--!strict
-- How a body answers a blow: from which side, on which part, how hard, how heavy and how steady it is.
-- The part that is hit goes first and the rest of the body follows it, so a blow to the head runs down the neck, the back and the legs.
local R = {}
local V = Vector3.new

-- mass: how little it moves, steady: how much balance it has before it must step, armour: what a plated part takes away
R.bodies = {
    Gipsy = { mass = 1, steady = 1, armour = 0.3 }, Striker = { mass = 0.85, steady = 0.9, armour = 0.2 }, Atlas = { mass = 1.25, steady = 1.2, armour = 0.45 }, Hunter = { mass = 1, steady = 1.1, armour = 0.3 },
    Leatherback = { mass = 1.5, steady = 1.35, armour = 0.35, four = true }, Otachi = { mass = 1.05, steady = 0.95, armour = 0.15, four = true },
} :: { [string]: any }
local ZONES = { -- joints that stand for a part of the body
    { "Head", { "Head", "Jaw" } }, { "Neck", { "Neck", "Neck2" } }, { "Torso", { "Torso" } }, { "ArmL", { "UpperArm_L", "Forearm_L" } }, { "ArmR", { "UpperArm_R", "Forearm_R" } },
    { "LegL", { "Thigh_L", "Shin_L" } }, { "LegR", { "Thigh_R", "Shin_R" } }, { "Tail", { "Tail2", "Tail3", "Tail4" } }, { "Hips", { "Pelvis" } },
}
-- The part of the body nearest to a point; big parts count from further away.
function R.zone(loco: any, at: Vector3): string
    local best, name = math.huge, "Torso"
    for _, z in ipairs(ZONES) do
        for _, j in ipairs(z[2]) do
            local cf = loco.pose[j]
            if cf then
                local d = (cf.Position - at).Magnitude - (if z[1] == "Torso" then 5 elseif z[1] == "Hips" then 3.5 elseif z[1] == "Head" then 2.5 else 0)
                if d < best then
                    best, name = d, z[1]
                end
            end
        end
    end
    return name
end

function R.new(loco: any, moves: any, name: string, on: ((string, any) -> ())?): any
    return { loco = loco, moves = moves, name = name, body = R.bodies[name] or R.bodies.Gipsy, balance = 1, down = 0, rest = 9, on = on or function() end }
end
-- balance comes back while nothing hits. Returns nothing; call it every frame.
function R.step(self: any, dt: number)
    if self.down > 0 then
        self.down -= dt
        if self.down <= 0 then
            self.loco:play(self.moves[if self.body.four then "Rise" else "GetUp"])
            self.balance = 1
            self.on("GetUp", {})
        end
    elseif self.rest < 0.8 then -- no time to find the feet
        self.rest += dt
    else
        self.balance = math.min(1, self.balance + dt * 0.25 * self.body.steady)
    end
end
-- push: the way the blow goes (world, unit). what: MechImpact.attacks. Returns what the body does: Flinch, Stagger, StepBack, Knockdown, Guarded.
function R.hit(self: any, e: any, what: any): (string, string)
    local loco, body = self.loco, self.body
    local zone = R.zone(loco, e.ContactPosition)
    local push = -e.ContactNormal.Unit
    if e.RelativeVelocity and e.RelativeVelocity.Magnitude > 1 then
        push = (push + e.RelativeVelocity.Unit * 1.5).Unit
    end
    if what.lift then push = (push + V(0, 0.8 * what.lift, 0)).Unit end
    if what.down then push = (push - V(0, 0.8 * what.down, 0)).Unit end
    local intact = e.ArmorState ~= "Broken" and e.ArmorState ~= "Exposed"
    local force = e.ImpactStrength * (if intact and zone == "Torso" then 1 - body.armour else 1) / body.mass
    if loco.guard > 0.5 or (loco.action and loco.action.move.defend) then
        loco:struck(zone, push, force * 0.45)
        self.on("Guarded", { zone = zone })
        return "Guarded", zone
    end
    loco:struck(zone, push, force)
    if self.down > 0 then
        return "Down", zone
    end
    self.rest = 0
    self.balance -= force * (if zone == "Head" then 0.42 elseif zone == "LegL" or zone == "LegR" then 0.5 else 0.33) / body.steady
    local did = "Flinch"
    local side = if (CFrame.Angles(0, -loco.yaw, 0) * push).X > 0 then "R" else "L"
    if self.balance <= 0 then
        did = "Knockdown"
        loco:play(self.moves[if body.four then "Topple" else "Knockdown"], nil, side)
        self.down = 2.6
    elseif force > 0.75 then
        did = if force > 1 then "StepBack" else "Stagger"
        loco:play(self.moves[if body.four then "Reel" else "Recover"], nil, side)
    elseif force > 0.4 and not loco.action then
        did = "Stagger"
    end
    self.on(did, { zone = zone, force = force, side = side })
    return did, zone
end
return R
