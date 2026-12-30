--!strict
-- The room in the head during a fight, while the pilot looks through the window. It hangs on the lens, over the pilots' shoulders, small enough
-- to stay clear of the foe. It only shows: what the machine does comes from its body on this client (MechActor) and from the server's state.
local Room = require(script.Parent.CockpitSet) :: any
local Pilot = require(script.Parent.PilotActor) :: any
local Titan = game:GetService("ReplicatedStorage"):WaitForChild("Titan")
local Contact = (require(Titan.Impact) :: any)(require(Titan.Config)) -- the line the server writes for every blow
local Parts = require(Titan.MechParts) :: any
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local L = {}
L.__index = L
local DARK, CYAN, AMBER, RED, GREEN = C3(20, 34, 50), C3(44, 230, 255), C3(255, 180, 71), C3(255, 59, 79), C3(73, 240, 160)

-- What the pilots do when the machine does this. Order matters: the first word that fits. nil: they only ride it out.
local WORDS = {
    { "PlasmaStow", nil }, { "PlasmaRecharge", nil }, { "PlasmaFinisher", "Cannon" }, { "Finish", "Finish" }, { "Execution", "Finish" }, { "WallSlam", "Finish" },
    { "PlasmaVent", "Lever" }, { "Vent", "Lever" }, { "Overdrive", "Lever" }, { "Plasma", "Cannon" }, { "Barrage", "Cannon" }, { "Missiles", "Cannon" }, { "Shot", "Cannon" }, { "PointBlank", "Cannon" },
    { "Slash", "Slash" }, { "Thrust", "Slash" }, { "BladeDraw", "Slash" }, { "Throw", "Throw" }, { "RamDrive", "Throw" }, { "ShoveOff", "Throw" }, { "LiftFail", "Throw" }, { "Slam", "Throw" }, { "Reversal", "Throw" }, { "BreakFree", "Throw" }, { "Tackle", "Throw" },
    { "Grab", "Grab" }, { "JawLock", "Grab" }, { "CatchClaw", "Grab" }, { "Land", "Land" }, { "Kick", nil }, { "Knee", nil }, { "Stomp", nil },
} :: { { any } }
local LOSES = { "Fall", "Launch", "Thrown", "Dragged", "Slide", "Collapse", "Buckle", "KneesDrop", "KneeDrop", "KneeBroken", "WallImpact", "Lifted" } -- the ground is gone
function L.kind(name: string, contact: number?): string?
    if not contact then
        if string.find(name, "GetUp", 1, true) or string.find(name, "Recovery", 1, true) or name == "KneeLockRise" then return "Rise" end
        for _, w in LOSES do
            if string.find(name, w, 1, true) then return "Brace" end
        end
    end
    for _, w in WORDS do
        if string.find(name, w[1], 1, true) then return w[2] end
    end
    return if contact then "Punch" else nil -- whatever lands is a blow
end
-- Where the machine has its feet, as steps of a pilot: out, up and ahead of where each one stands, scaled by the length of the leg. The lower foot is the ground,
-- so it holds for walking, backing, turning, a kick and a fall alike.
function L.feet(loco: any): any
    if not (loco and loco.limbs and loco.pose and loco.at and loco.leg) then return nil end
    local out, low = {}, math.huge
    for _, q in loco.limbs do
        local cf = loco.pose[q.foot]
        if not cf or q.front then return nil end
        local p = A(0, -loco.yaw, 0):VectorToWorldSpace(cf.Position - loco.at) - q.spot
        out[if q.side > 0 then "R" else "L"] = V(p.X, cf.Position.Y, -p.Z)
        low = math.min(low, cf.Position.Y)
    end
    for n, p in out do out[n] = V(p.X, p.Y - low, p.Z) * (0.83 / loco.leg) end
    return if out.L and out.R then out else nil
end
function L.new(): any
    return setmetatable({ on = false, act = nil, blow = nil, mode = "", sync = 0 }, L)
end
function L:close()
    if self.room then
        self.room:Destroy()
        self.room = nil
    end
    self.on = false
end
-- show: is the lens in the head. cam: the lens. actor: the own body. m: its state. dual: does somebody else steer too. less: fewer things.
-- True when the room is what the picture shows (its people are there).
function L:step(show: boolean, dt: number, cam: CFrame, actor: any, m: any, dual: boolean, t: number, less: boolean, frame: number): boolean
    local room = self.room
    if not show or not m or not actor then
        if room and self.on then room.root.Parent = nil end
        self.on = false
        return false
    end
    if room and (room.two ~= dual or room.less ~= less) then
        self:close()
        room = nil
    end
    local name = actor.name or ""
    if not room then
        room = Room.new(cam, dual, less, { unit = 1, fight = true, paint = Pilot.paint[Pilot.crew[name] or "Slate"] })
        self.room = room
        self.act, self.blow, self.mode, self.sync = nil, m.blow, m.mode or "", m.sync or 0
    end
    if not self.on then
        self.on = true
        self.blow = m.blow
        room.root.Parent = workspace
    end
    -- ---- what it does
    local loco = actor.loco
    local act = if actor.ready and loco then loco.action else nil
    if act ~= self.act then
        self.act = act
        if act then
            local move = act.move
            local what = L.kind(move.name or "", move.contact)
            if what then room:act(what, act.side, if move.contact then (move.contact - act.t) / math.max(0.2, act.rate) else 0.3) end
            self.gun = if what == "Cannon" then move.contact else nil
        end
    end
    if self.gun and (not act or act.t >= self.gun) then
        if act then room:flash(if string.find(act.move.name or "", "Plasma") then C3(120, 210, 255) else C3(255, 196, 120), 1) end
        self.gun = nil
    end
    self.calm = if act or (m.guard or 0) > t or m.blow ~= self.blow or m.hp <= 0 then 0 else (self.calm or 0) + dt
    if self.calm > 7 then
        self.calm, self.rests = 0, (self.rests or 0) + 1
        room:rest(self.rests)
    end
    local mode = m.mode or ""
    if mode ~= self.mode then
        if mode == "Critical" or mode == "Lock" then room:act("Lever", "R") room:flash(C3(255, 120, 60), 0.6) end
        self.mode = mode
    end
    local sync = m.sync or 0
    if self.sync - sync > 30 and not (act and act.move.finish) then room:act("Desync", "L") end -- the link slips; a finisher spends it on purpose
    self.sync = sync
    if m.blow ~= self.blow then
        self.blow = m.blow
        local b = Contact.read(m.blow)
        if b then room:hit(V(b.px, 0, -b.pz), math.clamp(b.force / 60, 0.2, 1.2)) end -- the server tells x to the right and z ahead of the body
    end
    -- ---- how it stands
    local leanX, leanZ = 0, 0
    if loco and loco.pose and loco.pose.Torso then
        local up = A(0, -loco.yaw, 0):VectorToWorldSpace(loco.pose.Torso.UpVector)
        leanX, leanZ = math.clamp(-up.Z, -0.5, 0.5), math.clamp(-up.X, -0.5, 0.5)
    end
    local gait = actor.gait or {}
    local share = math.clamp(m.hp / math.max(1, m.max or m.hp), 0, 1)
    local held = act ~= nil and (string.find(act.move.name or "", "Held") ~= nil or act.move.stay == true and act.move.name ~= "PlasmaReady")
    local energy, heat = m.energy or 100, m.heat or 0
    local worst = math.min(m.arm or 100, m.leg or 100, m.chest or 100)
    if m.dmg ~= self.dmg then self.dmg, self.parts = m.dmg, (Parts.unpack(m.dmg) or {}).parts end
    room:live(dt, cam * A(room.sway.z * 0.10, 0, room.sway.x * 0.10) * F(-(if dual then Room.eye else Room.eye + V(-0.14, 0, 0))), {
        awake = 1, guard = if (m.guard or 0) > t and m.hp > 0 then 1 else 0, walk = if gait.moving then math.clamp(0.35 + (gait.pace or 0), 0, 1) else 0, run = gait.pace or 0, step = gait.phase or 0, feet = L.feet(loco),
        strain = if held then 1 else 0, tired = 1 - share, tiltX = leanX, tiltZ = leanZ, heat = heat / 100, fear = if share < 0.3 or mode == "Critical" then 1 elseif share < 0.5 then 0.35 else 0,
        parts = self.parts, lost = m.lost or "", dials = { energy / 100, heat / 100, share },
        lamps = {
            if energy < 20 then RED elseif energy < 35 then AMBER else CYAN,
            if heat >= 80 or mode == "Hot" or mode == "Lock" then RED elseif heat >= 50 then AMBER else CYAN,
            if sync >= 100 then GREEN elseif sync >= 70 then CYAN else DARK,
            if mode == "Critical" then AMBER elseif mode == "Lock" then RED elseif (m.od or 0) > t then CYAN else GREEN,
            if worst < 30 then RED elseif worst < 60 then AMBER else GREEN,
            if dual then GREEN else DARK,
        },
    })
    return room.people[1] ~= nil and room.people[1].ready
end
return L
