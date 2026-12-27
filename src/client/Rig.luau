--!strict
local W = require(script.Parent.Port)
local C = require(game.ReplicatedStorage.Titan.Config)
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local dark = Color3.fromHex("142135")
local trim = Color3.fromHex("688299")
local white = Color3.fromHex("e0e8ec")
local amber = Color3.fromHex("ffb447")
local neon = Enum.Material.Neon
local function rig(foe: boolean, id: number, tint: number?)
    local root = Instance.new("Model")
    root.Name = if foe then C.foes[id].name else C.frames[id].name
    root.Parent = workspace
    local accent = Color3.fromHex(string.format("%06x", if foe then C.foes[id].color else C.frames[id].color))
    if not foe and tint and tint > 0 then
        accent = Color3.fromHex(({ "f4ffff", "40b7ff", "be72ff", "ffbb30", "ff4379", "58ff9b" })[tint])
    end
    local parts: { BasePart } = {}
    local offsets: { CFrame } = {}
    local joints: { string } = {}
    local frames: { CFrame } = {}
    local lit = {}
    local function add(
        j: string,
        x: number,
        y: number,
        z: number,
        a: number,
        b: number,
        c: number,
        col: Color3,
        angle: CFrame?,
        light: boolean?,
        shape: string?
    )
        local p = W.box(root, V(a, b, c), F(0, -100, 0), col, if light then neon else nil, shape)
        if light then
            table.insert(lit, p)
        end
        table.insert(parts, p)
        table.insert(offsets, F(x, y, z) * (angle or F()))
        table.insert(joints, j)
    end
    local S = if foe then ({ 1, 1.15, 1.75 })[id] else ({ 1, 0.92, 1.07, 1.02, 0.95, 1.04 })[id]
    if not foe then
        local armor = if id == 1
            then white
            elseif id == 2 then Color3.fromHex("a73329")
            elseif id == 3 then Color3.fromHex("bf8534")
            elseif id == 4 then trim
            elseif id == 5 then white
            else Color3.fromHex("655080")
        add("body", 0, 0, 0, 9, 7.5, 6, dark)
        add("body", 0, 2, -0.3, 12, 4, 6, armor, A(0.1, 0, 0))
        add("body", 0, -3, 0, 6, 3.7, 4, trim)
        add("body", 0, 0.2, -3.4, 4.2, 4.2, 1, dark, A(0, 0, 0.78))
        add("body", 0, 0.2, -4, 2.6, 2.6, 0.55, accent, A(0, 0, 0.78), true)
        add("body", 0, 0.2, -4.3, 1.2, 1.2, 0.36, white, A(0, 0, 0.78), true)
        add("body", 0, 0, 3.1, 4, 6, 2, dark)
        for i = -1, 1 do
            add("body", 0, i * 1.4, 4.2, 3.2, 0.46, 0.26, accent, nil, true)
        end
        add("head", 0, 0, 0, 3.8, 3.2, 3.5, dark)
        add("head", 0, 1, 0, 4, 1.45, 3.8, armor)
        add("head", 0, 0.08, -1.85, 3.7, 0.54, 0.42, accent, nil, true)
        add("head", 0, -1, -1.4, 1.6, 1.3, 1.3, trim)
        add("body", 0, -5, 0, 8, 3, 5, dark)
        for _, i in ipairs({ -1, 1 }) do
            local leg = "hip" .. i
            local shin = "shin" .. i
            local arm = "arm" .. i
            local hand = "hand" .. i
            add("head", i * 1.95, 1.2, 0, 0.48, 3.7, 0.68, armor, A(0.18, 0, -i * 0.14))
            add("body", i * 4, 1, -3.3, 3.4, 0.4, 0.35, accent, A(0, 0, i * 0.24), true)
            add("body", i * 4, 2, 3, 2.3, 7, 2.5, trim, A(-0.21, 0, 0))
            add("body", i * 4, 5.3, 2.3, 1.7, 0.5, 2, accent, nil, true)
            add(leg, 0, -2.7, 0, 3.5, 5.6, 4, trim)
            add(leg, i * 0.4, -2.5, -0.4, 3.65, 4, 4, armor, A(0, 0, 0.08 * i))
            add(shin, 0, 0, 0, 4, 3.5, 4.2, dark)
            add(shin, 0, -0.2, -2, 3.4, 2.9, 1.2, armor, A(-0.26, 0, 0))
            add(shin, 0, -3.1, 0.35, 3.8, 4.8, 4.1, armor)
            add(shin, i * 1.9, -2.5, 0.5, 0.76, 4, 0.76, dark)
            add(shin, i * 1.94, -1, 0.5, 0.55, 2, 0.55, white)
            add("foot" .. i, 0, 0.95, -1.1, 4.7, 2.1, 7, dark)
            add("foot" .. i, 0, 1.7, -2.2, 4.3, 1.6, 4.2, armor, A(-0.16, 0, 0))
            add(arm, 0, -2.3, 0, 3.9, 7, 4, dark)
            add(arm, i * 0.25, 0.35, 0, if id == 3 then 6.5 else 5, 4.3, 6.4, armor, A(0, 0, -i * 0.19))
            add(arm, 0, 0.6, -3.24, 3, 0.57, 0.36, accent, nil, true)
            add(arm, i * 2, -2.3, 0.1, 0.68, 3.2, 2, trim)
            add(hand, 0, -2.5, 0, 4.2, 5, 4.5, armor, A(0, 0, 0.09 * i))
            add(hand, 0, -2.7, -2.33, 1, 3, 0.5, accent, nil, true)
            add(hand, 0, -6, 0, 4.1, 3.6, 4.4, dark)
            for j = -1, 1 do
                add(hand, j * 1.2, -6.8, -2, 1, 1.65, 1, trim)
            end
            if id == 4 then
                add("body", i * 4.8, 5.2, -3, 2.8, 2.8, 15, dark, A(0.12, 0, 0))
                add("body", i * 4.8, 6.1, -10.5, 1.4, 1.4, 0.5, accent, nil, true)
            elseif id == 5 then
                add("body", i * 8, 5, 4, 11, 1.8, 3, white, A(0, 0, i * 0.52))
                add("body", i * 10, 6, 2, 7, 0.62, 0.68, accent, A(0, 0, i * 0.52), true)
            elseif id == 6 then
                for k = -1, 1, 2 do
                    add(hand, i * 2, -6, k * 2, 1, 6, 1.25, accent, A(k * 0.19, 0, 0), true)
                end
            elseif id == 2 then
                add(hand, i * 2.1, -6, -0.4, 0.64, 12, 2, trim, A(0.12, 0, 0))
                add(hand, i * 2.2, -6, -1.4, 0.42, 12, 0.38, accent, A(0.12, 0, 0), true)
            elseif id == 3 and i < 0 then
                add(hand, -2, -3, 0, 2, 11, 8, dark)
                add(hand, -3.1, -3, 0, 0.38, 9, 6, armor)
                add(hand, -3.45, -3, 0, 0.4, 8, 1, accent, nil, true)
            elseif id == 3 then
                for j = -1, 1 do
                    add(arm, j * 1.6, 3.2, 0, 1.2, 1.5, 6, dark)
                    add(arm, j * 1.6, 3.2, -3, 0.96, 1, 0.3, amber, nil, true)
                end
            end
        end
    else
        local shell = if id == 2
            then Color3.fromHex("327e65")
            elseif id == 1 then Color3.fromHex("654355")
            else Color3.fromHex("492450")
        add("body", 0, 0, 0, 13, 11, 22, dark, nil, false, "Ball")
        for j = -2, 2 do
            add("body", 0, 3, j * 3.6, 13 - math.abs(j) * 1.5, 5, 5, shell, A(0.23, 0, 0))
            add("body", 0, 6, j * 3.6, 1.5, if id == 3 then 8 else 5, 2, accent, A(0.54, 0, 0), true)
        end
        add("head", 0, 0, -2, 9, 6, 10, shell, A(0.14, 0, 0))
        add("head", 0, -1.8, -5, 8, 2, 6, dark)
        add("jaw", 0, -0.6, -4, 7, 1.5, 8, trim)
        add("jaw", 0, 0.24, -4, 5, 0.4, 6, accent, nil, true)
        for j = -2, 2 do
            add("head", j * 1.55, -2.8, -7, 0.7, 2.2, 0.7, white, A(0.17, 0, 0))
        end
        for _, i in ipairs({ -1, 1 }) do
            add("head", i * 2.7, 0.7, -7.2, 2.5, 0.85, 0.58, accent, A(0, 0, i * 0.23), true)
            add("head", i * 4, 2, -3, 1.5, 7, 2, white, A(0.8, 0, -i * 0.42))
            for j = -2, 2 do
                add("body", i * 5.3, 0.4, j * 3.4, 2.1, 6, 2.4, shell, A(0.34, 0, i * 0.36))
                add("body", i * 6.35, 0.5, j * 3.4, 0.68, 4, 1, accent, A(0.35, 0, i * 0.38), true)
            end
            if id == 2 then
                add("head", i * 4, -1, -0.5, 4, 5, 5, accent, nil, true, "Ball")
            end
            for _, k in ipairs({ -1, 1 }) do
                local name = "paw" .. i .. k
                add(name, 0, -2, 0, 4.1, 6, 5, shell, A(-0.4, 0, i * 0.27))
                add(name, i, -5, 0.6, 3.4, 5, 3.8, dark, A(0.44, 0, 0))
                for n = -1, 1 do
                    add(name, i + n, -7.4, -1.4, 0.75, 1, 4, white, A(-0.26, 0, 0))
                end
            end
        end
        for j = 1, 6 do
            add("tail" .. j, 0, 0, 2, 6 - j * 0.65, 5 - j * 0.55, 5, shell)
            add("tail" .. j, 0, 2, 2, 1, 3, 1.7, accent, A(0.48, 0, 0), true)
        end
    end
    local pose: any = {}
    local pos: CFrame? = nil
    local function draw(m: any, t: number, dt: number)
        local aim = F(m.x, 0, m.z) * A(0, -m.yaw, 0)
        if not pos or (pos.Position - aim.Position).Magnitude > 45 then
            pos = aim
        end
        local base = (pos :: CFrame):Lerp(aim, math.min(dt * 15, 1))
        pos = base
        local step = m.step
        local hit = if m.hit > 0 then math.clamp(1 - (t - m.hit) / 0.38, 0, 1) else 0
        if not foe then
            local walk = math.min(m.walk / 23, 1)
            local p = if m.action ~= "" then math.clamp((t - m.start) / (m.when - m.start), 0, 1) else 0
            local fall = if m.hp <= 0 then 1 else 0
            local extension = if p < 0.72
                then -p * 0.55
                elseif p < 1 then (p - 0.72) / 0.28
                else math.clamp((m.ready - t) / 0.45, 0, 1)
            local lead = if m.action == "Left" or m.action == "Pin" then -1 else 1
            local bounce = math.sin(t * 2) * 0.15 - math.abs(math.cos(step)) * walk * 0.6 - fall * 6
            local torso = F(0, 17 + bounce, 0)
                * A(
                    -0.12 * walk + hit * 0.23 - fall * 0.68,
                    lead * extension * 0.52 + m.aim * 0.35,
                    walk * 0.055 * math.sin(step)
                )
            pose.body = torso
            pose.head = torso * F(0, 5.4, -0.25) * A(0, m.aim * 0.35, 0)
            for _, i in ipairs({ -1, 1 }) do
                local swing = i * math.sin(step) * walk
                local lift = math.max(0, i * math.cos(step)) * walk * 2
                local foot = V(i * 2.58, lift, 4 * swing)
                local hip = V(i * 2.58, 12 + bounce, 0)
                local knee = (hip + foot) * 0.5
                    + V(0, 0.2, -math.sqrt(math.max(0.35, 40 - ((hip - foot).Magnitude * 0.5) ^ 2)))
                local function bone(a: Vector3, b: Vector3)
                    local v = b - a
                    return F(a) * A(math.atan2(-v.Z, -v.Y), 0, 0)
                end
                pose["hip" .. i] = bone(hip, knee)
                pose["shin" .. i] = bone(knee, foot)
                pose["foot" .. i] = F(foot)
                local punch = if i == lead or m.action == "Burst" then extension else 0
                local guard = if m.guard > t then 1 else 0
                local arm = torso
                    * F(i * 7, 2, 0)
                    * A(0.1 + 0.26 * swing + 1.33 * punch + 0.86 * guard, 0, i * (0.14 + 0.16 * guard))
                pose["arm" .. i] = arm
                pose["hand" .. i] = arm
                    * F(0, -5.1, 0)
                    * A(0.53 - 0.42 * punch + 1.35 * guard, 0, -i * 0.33 * guard)
            end
        else
            local wind = if m.state == "Wind" then 1 else 0
            local height = if m.state == "Dive" then -21 elseif m.hp <= 0 then 1 elseif m.air > t then 16 else 8
            local body = F(0, height + math.sin(t * 3) * 0.26 - wind, 0)
                * A(hit * 0.36 - 0.18 * wind, 0, if m.stun > t then 0.38 else math.sin(step) * 0.068)
            pose.body = body
            pose.head = body * F(0, 1, -9) * A(0.4 * wind + 0.2 * hit, 0.12 * math.sin(t), 0)
            pose.jaw = pose.head * F(0, -2, 0) * A(-0.24 - 0.57 * wind, 0, 0)
            for _, i in ipairs({ -1, 1 }) do
                for _, k in ipairs({ -1, 1 }) do
                    pose["paw" .. i .. k] = body
                        * F(i * 5, 0, k * 5.6)
                        * A(i * k * 0.53 * math.sin(step), 0, 0)
                end
            end
            local tail = body * F(0, 0, 8)
            for j = 1, 6 do
                tail = tail
                    * A(if j < 3 then 0.22 else -0.13, 0.23 * math.sin(t * 2 - j * 0.42) + wind * 0.25, 0)
                pose["tail" .. j] = tail
                tail = tail * F(0, 0, 4)
            end
        end
        for i, j in ipairs(joints) do
            local cf = pose[j] * offsets[i]
            frames[i] = base * (cf.Rotation + cf.Position * S)
        end
        workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    end
    for _, p in ipairs(parts) do
        p.Size *= S
    end
    return { root = root, draw = draw, key = id, lights = lit }
end
return rig
