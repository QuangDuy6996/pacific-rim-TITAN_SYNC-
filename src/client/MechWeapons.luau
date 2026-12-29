--!strict
-- The weapons of a mech as machines with states. This is what the pilot sees and hears; energy, hits and damage stay with the server.
-- A weapon is asked for with want(), the server's answer comes in with fired(), impact() and stun(). Plates and barrels are moved by the
-- moves' own tracks (MechMoves) and by Loco.keep, so whatever is broken off closes from where it stands.
--
-- local W = Weapons.new(loco, moves, "Gipsy", function(event, data) ... end)
-- W:step(dt, { energy = 0..1, hurtL = 0..1, hurtR = 0..1 })
local W = {}
W.__index = W

-- What each mech carries. Not every weapon on every machine: strong is where it wins, weak is where it loses.
W.loadout = {
    Gipsy = { arms = { "Rocket", "Plasma", "Blade" }, chest = "Missiles", strong = "tầm nào cũng có vũ khí", weak = "phải mở giáp tay mới bắn được, tay bị thương thì yếu hẳn" },
    Striker = { arms = { "TwinBlades", "Rocket" }, chest = "Missiles", strong = "nhanh, hai kiếm ngắn, loạt tên lửa ngực mạnh nhất", weak = "giáp mỏng, kiếm phải áp sát" },
    Atlas = { arms = { "Hydraulic", "Shield" }, chest = nil, strong = "đấm thủy lực và khiên, đỡ được đòn nặng", weak = "chậm, không có vũ khí tầm xa" },
    Hunter = { arms = { "Hydraulic", "Grapple" }, shoulder = "ShoulderCannon", strong = "pháo vai và dây kéo giữ khoảng cách", weak = "yếu khi bị áp sát, pháo nóng nhanh" },
} :: { [string]: any }

-- energy: taken at the shot. heat: added by the shot. cool: seconds before the next order.
W.kinds = {
    Rocket = { move = "Rocket", energy = 0.18, heat = 0.3, cool = 3.2, arm = true },
    Plasma = { ready = "PlasmaReady", move = "PlasmaShot", stow = "PlasmaStow", single = "Plasma", energy = 0.16, heat = 0.38, cool = 0.4, arm = true },
    Blade = { ready = "BladeDraw", energy = 0.02, heat = 0, cool = 0, arm = true },
    TwinBlades = { ready = "BladeDraw", energy = 0.02, heat = 0, cool = 0, both = true, arm = true },
    Hydraulic = { move = "Hydraulic", energy = 0.08, heat = 0.12, cool = 1.6, arm = true },
    Missiles = { move = "Missiles", energy = 0.22, heat = 0.3, cool = 6 },
    ShoulderCannon = { move = "ShoulderShot", energy = 0.14, heat = 0.4, cool = 2.4 },
    Shield = { move = "GuardSide", energy = 0.05, heat = 0, cool = 0.5, arm = true },
    Grapple = { move = "Grab", energy = 0.1, heat = 0.05, cool = 4, arm = true },
} :: { [string]: any }
-- state: Stowed, Deploy, Charge, Aim, Fire, Recoil, Overheat, Vent, Retract, Interrupted, Failed, and Hold for a drawn blade
local BROKEN = 0.8 -- an arm this badly hurt cannot open its plates

function W.new(loco: any, moves: any, name: string, on: ((string, any) -> ())?): any
    return setmetatable({
        loco = loco, moves = moves, name = name, on = on or function() end, loadout = W.loadout[name] or W.loadout.Gipsy,
        state = "Stowed", kind = nil, side = "R", heat = 0, energy = 1, hurt = { L = 0, R = 0 }, cool = {}, since = 0, shots = 0, wait = 0,
    }, W)
end
function W:go(state: string, more: any?)
    self.state, self.since = state, 0
    self.on("WeaponState", { state = state, weapon = self.kind, side = self.side, more = more })
end
function W:has(kind: string): boolean
    return self.loadout.chest == kind or self.loadout.shoulder == kind or table.find(self.loadout.arms, kind) ~= nil
end
-- Why an order cannot be followed now, or nil.
function W:blocked(kind: string, side: string?): string?
    local k = W.kinds[kind]
    if not k or not self:has(kind) then return "NotFitted" end
    if self.loco.action and self.loco.action.move.stay ~= true and self.kind ~= kind and not self.loco.action.move.defend then return "Busy" end
    if self.state ~= "Stowed" and self.kind ~= kind then return "Busy" end
    if (self.cool[kind] or 0) > 0 then return "Cooldown" end
    if self.energy < k.energy then return "NoEnergy" end
    if self.state == "Overheat" or self.state == "Vent" or self.state == "Interrupted" or self.state == "Failed" then return "Busy" end
    return nil
end
-- The pilot's order. contact: seconds until the server's blow lands, when it is known. Returns false and why when nothing happens.
function W:want(kind: string, side: string?, contact: number?): (boolean, string?)
    local why = self:blocked(kind, side)
    if why then
        self.on("WeaponRefused", { weapon = kind, why = why })
        return false, why
    end
    local k = W.kinds[kind]
    self.kind, self.side = kind, side or "R"
    if k.arm and self.hurt[self.side] >= BROKEN and kind ~= "Shield" then
        -- the plates start, jam, and fall back
        self.loco:play(self.moves.WeaponJam, nil, self.side)
        self:go("Failed")
        return false, "ArmBroken"
    end
    if kind == "Blade" or kind == "TwinBlades" then
        local out = self.state == "Stowed"
        for _, s in ipairs({ "L", "R" }) do
            if k.both or s == self.side then
                self.loco.keep[s].blade = out or nil
            end
        end
        self.loco:play(self.moves.BladeDraw, nil, self.side)
        self:go(if out then "Deploy" else "Retract")
    elseif k.ready then
        self.loco:play(self.moves[k.ready], nil, self.side)
        self:go("Deploy")
    else
        self.loco:play(self.moves[k.move], contact, self.side)
        self:go("Deploy")
        self.cool[kind] = k.cool
        self:spend(k)
    end
    return true
end
function W:spend(k: any)
    self.heat = math.min(1.2, self.heat + k.heat)
    self.energy = math.max(0, self.energy - k.energy)
    self.shots += 1
end
-- How strong the machine looks: a hurt arm charges less.
function W:power(): number
    return math.clamp(1 - 0.6 * (self.hurt[self.side] or 0), 0.2, 1)
end
-- The held cannon fires. The server decides what it hits.
function W:fire(): boolean
    if self.kind ~= "Plasma" or self.state ~= "Aim" or self.energy < W.kinds.Plasma.energy then
        return false
    end
    self.loco:play(self.moves.PlasmaShot, nil, self.side)
    self:go("Fire", { power = self:power() })
    self:spend(W.kinds.Plasma)
    return true
end
function W:stow()
    if self.kind == "Plasma" and self.state ~= "Retract" and self.state ~= "Stowed" then
        self.loco:play(self.moves.PlasmaStow, nil, self.side)
        self:go("Retract")
    elseif (self.kind == "Blade" or self.kind == "TwinBlades") and self.state == "Hold" then
        self.cool[self.kind] = 0
        self:want(self.kind, self.side)
    end
end
-- Hit hard while a weapon is open: the charge is lost and the plates shut from where they stand.
function W:stun(strength: number)
    if self.state == "Stowed" or self.state == "Interrupted" or self.state == "Failed" then
        return
    end
    if strength < 0.5 and (self.state == "Hold" or self.state == "Recoil") then
        return
    end
    local held = self.state == "Hold" -- a drawn blade is part of the arm and stays out
    if not held then
        self.loco:stop()
        self:go("Interrupted")
    end
end

function W:step(dt: number, now: any?)
    if now then
        self.energy, self.hurt.L, self.hurt.R = now.energy or self.energy, now.hurtL or 0, now.hurtR or 0
    end
    self.since += dt
    self.heat = math.max(0, self.heat - dt * (if self.state == "Vent" then 0.55 elseif self.state == "Stowed" then 0.08 else 0.02)) -- an open, charged arm hardly cools
    for k, v in pairs(self.cool) do
        self.cool[k] = math.max(0, v - dt)
    end
    local gear, act = self.loco.gear[self.side], self.loco.action
    local state = self.state
    if state == "Deploy" then
        if self.kind == "Blade" or self.kind == "TwinBlades" then
            if self.loco.deploy[self.side] >= 1 then self:go("Hold") end
        elseif self.kind == "Plasma" then
            if gear.ring > 0.6 then self:go("Charge") elseif not act then self:go("Interrupted") end
        elseif not act or act.move.name ~= W.kinds[self.kind].move then
            self:go(if self.heat >= 1 then "Overheat" else "Stowed")
        elseif act.hit then
            self:go("Fire")
        end
    elseif state == "Charge" then
        if gear.charge >= 0.98 then self:go("Aim") elseif not act then self:go("Interrupted") end
    elseif state == "Aim" then
        if not act then self:go("Interrupted") elseif self.since > 6 then self:stow() end -- nobody holds a charged arm up for ever
    elseif state == "Fire" then
        if self.kind == "Plasma" then
            if gear.beam <= 0 and self.since > 0.3 then self:go("Recoil") elseif not act then self:go("Interrupted") end
        elseif not act then
            self:go(if self.heat >= 1 then "Overheat" else "Stowed")
        end
    elseif state == "Recoil" then
        if self.heat >= 1 then
            self:go("Overheat")
        elseif self.since > 0.7 then
            self.loco:play(self.moves.PlasmaRecharge, nil, self.side)
            self:go("Charge")
        end
    elseif state == "Overheat" then
        if self.since > 0.35 then
            self.loco:play(self.moves[if self.kind == "Plasma" then "PlasmaVent" else "Vent"], nil, self.side)
            self:go("Vent")
        end
    elseif state == "Vent" then
        if self.heat < 0.25 then
            if self.kind == "Plasma" then self:stow() else self:go("Stowed") end
        end
    elseif state == "Retract" then
        local open = if self.kind == "Plasma" then gear.caster else math.max(self.loco.deploy.L, self.loco.deploy.R)
        if open <= 0 then self:go("Stowed") end
    elseif state == "Interrupted" or state == "Failed" then
        if gear.caster <= 0 and gear.rocket <= 0 and self.loco.gear.chest <= 0 and self.since > 0.5 then self:go("Stowed") end
    end
    if self.state == "Stowed" then
        self.kind = nil
    end
end
function W:reset()
    self.loco.keep.L, self.loco.keep.R = {}, {}
    self.state, self.kind, self.heat, self.cool, self.since = "Stowed", nil, 0, {}, 0
end
return W
