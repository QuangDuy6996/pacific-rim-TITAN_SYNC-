--!strict
-- Optional skin: the hero mech's own meshes on the skeleton that Rig already moves.
-- Nothing is fetched and no asset number is written here. Someone has to import the meshes first, as a model called
-- HeroMech_TS01_RC in ReplicatedStorage. It is used only when every part in HeroParts is there, is the right size and
-- sits in the right place. Otherwise the built-in chassis stays. Hits are decided on the server and never see this.
local List = require(script.Parent.HeroParts)

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local K = List.studs
local SIDES = { -1, 1 }
local SIDE = { [-1] = "_L", [1] = "_R" }

export type Fit = {
    parts: { any }, -- the imported parts, in the order of List.parts
    offsets: { CFrame }, -- from the joint to the part, studs before the frame's own size
    grow: number, -- turns the imported size into studs before the frame's own size
}

local Hero = { frame = 1, model = "HeroMech_TS01_RC" }

local rest: { [string]: Vector3 } = {}
for name, at in pairs(List.joints) do
    rest[name] = V(at[1], at[2], at[3]) * K
end
local function between(a: string, b: string): Vector3
    return rest[b] - rest[a]
end

-- Turns a limb's rest direction into any other one while its hinge stays put. Rest hinges point right.
local function basis(at: Vector3, along: Vector3, hinge: Vector3): CFrame
    local y = -along.Unit
    local x = hinge - y * hinge:Dot(y)
    x = x.Unit
    return CFrame.fromMatrix(at, x, y, x:Cross(y))
end
local function undo(along: Vector3): CFrame
    return basis(V(0, 0, 0), along, V(1, 0, 0)):Inverse()
end

local leg: { [number]: any } = {}
local pistons: { any } = {}
for _, i in ipairs(SIDES) do
    local s = SIDE[i]
    leg[i] = {
        thigh = "Thigh" .. s, shin = "Shin" .. s, foot = "Foot" .. s, toe = "Toe" .. s,
        shoulder = "Shoulder" .. s, upper = "UpperArm" .. s, fore = "Forearm" .. s, hand = "Hand" .. s,
        hip = between("Pelvis", "Thigh" .. s),
        a = between("Thigh" .. s, "Shin" .. s).Magnitude,
        b = between("Shin" .. s, "Foot" .. s).Magnitude,
        undoThigh = undo(between("Thigh" .. s, "Shin" .. s)),
        undoShin = undo(between("Shin" .. s, "Foot" .. s)),
        ankle = rest["Foot" .. s].Y,
        ball = V(0, rest["Toe" .. s].Y, rest["Toe" .. s].Z - rest["Foot" .. s].Z), -- toe joint seen from the point under the ankle
    }
    for _, p in ipairs({ { "Knee", "Thigh", "Shin" }, { "Ankle", "Shin", "Foot" }, { "Elbow", "UpperArm", "Forearm" } }) do
        local sleeve, rod = p[1] .. "Sleeve" .. s, p[1] .. "Rod" .. s
        table.insert(pistons, {
            sleeve = sleeve, rod = rod, mid = if rest[p[1] .. "Mid" .. s] then p[1] .. "Mid" .. s else nil, upper = p[2] .. s, lower = p[3] .. s,
            top = between(p[2] .. s, sleeve), low = between(p[3] .. s, rod), undo = undo(between(sleeve, rod)),
        })
    end
end
local HEEL = V(0, 0, 1.57 * K) -- back edge of the sole
local ELBOW = A(-0.1625, 0, 0) -- the forearm mesh already leans this far forward
Hero.spread = leg[1].hip.X - 2.58 -- how much wider than the built-in chassis the feet stand

-- Is this model the one HeroParts describes? Position, heading and size in the place do not matter.
function Hero.check(model: any): (Fit?, string)
    if not model then
        return nil, "missing"
    end
    local found: { [string]: any } = {}
    for _, p in ipairs(model:GetDescendants()) do
        if p:IsA("LuaSourceContainer") then
            return nil, "contains a script"
        end
        if p:IsA("MeshPart") then
            if found[p.Name] then
                return nil, "two parts called " .. p.Name
            end
            found[p.Name] = p
        end
    end
    local parts: { any } = {}
    local at: { [string]: Vector3 } = {}
    for i, row in ipairs(List.parts) do
        local p = found[row[1]]
        if not p then
            return nil, "no part called " .. row[1]
        end
        if (p.MeshId or "") == "" then
            return nil, "no mesh in " .. row[1]
        end
        parts[i] = p
        at[row[1]] = V(row[4], row[5], row[6])
    end
    -- Two shoes and the head give the model's own axes and size.
    local function seen(name: string): Vector3
        return found[name].CFrame.Position
    end
    local low, low0 = (seen("TS01_Foot_L") + seen("TS01_Foot_R")) / 2, (at.TS01_Foot_L + at.TS01_Foot_R) / 2
    local up, up0 = seen("TS01_Head") - low, at.TS01_Head - low0
    local across = seen("TS01_Foot_R") - seen("TS01_Foot_L")
    local size = up.Magnitude / up0.Magnitude
    if not (size > 1e-3 and size < 1e3) or across.Magnitude < 1e-3 or across:Cross(up).Magnitude < 1e-3 * size then
        return nil, "parts piled on each other"
    end
    local frame = CFrame.fromMatrix(low, across.Unit, (up - across.Unit * up:Dot(across.Unit)).Unit)
        * CFrame.fromMatrix(V(0, 0, 0), V(1, 0, 0), (up0 - V(up0.X, 0, 0)).Unit):Inverse()
    local offsets: { CFrame } = {}
    for i, row in ipairs(List.parts) do
        local here = frame:Inverse() * parts[i].CFrame
        local middle = at[row[1]]
        if (here.Position / size - (middle - low0)).Magnitude > 0.12 then
            return nil, row[1] .. " is out of place"
        end
        -- The importer may turn a part's own box, so compare the box as the model sees it.
        local s, r, u, l = parts[i].Size / size, here.RightVector, here.UpVector, here.LookVector
        local wide = math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z
        local tall = math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z
        local deep = math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z
        if math.max(math.abs(wide - row[7]), math.abs(tall - row[8]), math.abs(deep - row[9])) > 0.12 then
            return nil, row[1] .. " has the wrong size"
        end
        offsets[i] = here.Rotation + (middle * K - rest[row[2]])
    end
    return { parts = parts, offsets = offsets, grow = K / size }, "ok"
end

-- The skin for a frame, or nil. Never raises: a broken model must not keep a pilot out of a match.
function Hero.find(id: number): Fit?
    if id ~= Hero.frame then
        return nil
    end
    local ok, fit = pcall(function()
        local model = (game :: any).ReplicatedStorage:FindFirstChild(Hero.model)
        return (Hero.check(model))
    end)
    return if ok then fit else nil
end

-- Copies the parts into a chassis. place(part, offset, joint, role) decides which lamp list a part belongs to.
function Hero.dress(fit: Fit, root: Instance, place: (any, CFrame, string, string) -> ())
    for i, row in ipairs(List.parts) do
        local p = fit.parts[i]:Clone()
        p.Anchored = true
        p.CanCollide = false
        p.CanTouch = false
        p.CanQuery = false
        p.CastShadow = false
        p.Size = fit.parts[i].Size * fit.grow
        p.CFrame = F(0, -100, 0)
        if row[3] == "Glass" then
            p.Material = Enum.Material.Glass
            p.Transparency = 0.5
        elseif row[3] ~= "Armor" then
            p.Material = Enum.Material.Neon
        end
        p.Parent = root
        place(p, fit.offsets[i], row[2], row[3])
    end
end

-- Fills pose with the hero's joints. pose holds the built-in chassis, feet the planned footprints around it:
-- feet[i] = { x, z, lift, turn, pitch, down }, all seen from the chassis and before the frame's own size.
function Hero.solve(pose: { [string]: CFrame }, feet: { [number]: any })
    -- Feet first. A lifted heel turns about the toe joint and leaves the toe flat, a lifted toe turns about the heel.
    local pelvis = pose.pelvis * F(0, rest.Pelvis.Y - rest.Thigh_L.Y, 0)
    local sink = 0
    for _, i in ipairs(SIDES) do
        local f, q = feet[i], leg[i]
        local flat = F(f.x, f.lift, f.z) * A(0, f.turn, 0)
        local pivot = if f.pitch < 0 then q.ball else HEEL
        local sole = flat * F(pivot) * A(f.pitch, 0, 0) * F(-pivot)
        local foot = sole * F(0, q.ankle, 0)
        pose[q.foot] = foot
        local hang = if f.pitch < 0 then f.pitch * (1 - f.down) * 0.6 else f.pitch
        pose[q.toe] = flat.Rotation * A(hang, 0, 0) + (sole * q.ball)
        -- Hips come down until both ankles are within reach.
        local hip = pelvis * q.hip
        local gap = foot.Position - hip
        local reach = q.a + q.b - 0.2 -- never quite straight, or the knee would snap
        local room = math.sqrt(math.max(4, reach * reach - gap.X * gap.X - gap.Z * gap.Z))
        sink = math.max(sink, -gap.Y - room)
    end
    local down = V(0, -sink, 0)
    pelvis += down
    pose.Pelvis = pelvis

    for _, i in ipairs(SIDES) do
        local q = leg[i]
        local foot = pose[q.foot]
        local hip, ankle = pelvis * q.hip, foot.Position
        local line = ankle - hip
        local d = math.clamp(line.Magnitude, math.abs(q.a - q.b) + 0.1, q.a + q.b - 0.01)
        local dir = line.Unit
        local ahead = pelvis.LookVector + foot.LookVector
        local bend = ahead - dir * ahead:Dot(dir)
        bend = if bend.Magnitude > 0.05 then bend.Unit else (pelvis.LookVector - dir * pelvis.LookVector:Dot(dir)).Unit
        local along = (q.a * q.a - q.b * q.b + d * d) / (2 * d)
        local knee = hip + dir * along + bend * math.sqrt(math.max(0, q.a * q.a - along * along))
        local hinge = dir:Cross(bend)
        pose[q.thigh] = basis(hip, knee - hip, hinge) * q.undoThigh
        pose[q.shin] = basis(knee, ankle - knee, hinge) * q.undoShin
    end

    local body, head = pose.body, pose.head
    local spine = pelvis.Rotation:Lerp(body.Rotation, 0.5) + pelvis * between("Pelvis", "Spine")
    local torso = body.Rotation + spine * between("Spine", "Torso")
    local neck = torso.Rotation:Lerp(head.Rotation, 0.5) + torso * between("Torso", "Neck")
    pose.Spine, pose.Torso, pose.Neck = spine, torso, neck
    pose.Head = head.Rotation + neck * between("Neck", "Head")
    for _, i in ipairs(SIDES) do
        local q = leg[i]
        local arm = pose[if i < 0 then "arm-1" else "arm1"].Rotation
        local shoulder = torso.Rotation:Lerp(arm, 0.3) + torso * between("Torso", q.shoulder)
        local upper = arm + shoulder * between(q.shoulder, q.upper)
        local fore = pose[if i < 0 then "hand-1" else "hand1"].Rotation * ELBOW + upper * between(q.upper, q.fore)
        pose[q.shoulder], pose[q.upper], pose[q.fore] = shoulder, upper, fore
        pose[q.hand] = fore * F(between(q.fore, q.hand))
    end
    for _, p in ipairs(pistons) do
        local upper = pose[p.upper]
        local top, low = upper * p.top, pose[p.lower] * p.low
        local turn = (basis(top, low - top, upper.RightVector) * p.undo).Rotation
        pose[p.sleeve] = turn + top
        pose[p.rod] = turn + low
        if p.mid then
            pose[p.mid] = turn + (top + low) / 2
        end
    end
end

return Hero
