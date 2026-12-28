--!strict
local V = Vector3.new
local F = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromHex
local glow = Enum.Material.Neon
local steel = Enum.Material.Metal
local pale = rgb("aec9d0")
local dark = rgb("172739")
local amber = rgb("ff9e38")
local cyan = rgb("43f8ed")
local W: any = {}
function W.box(
    parent: Instance,
    size: Vector3,
    cf: CFrame,
    col: Color3,
    mat: Enum.Material?,
    shape: string?
): Part
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.CastShadow = false
    p.Size = size
    p.CFrame = cf
    p.Color = col
    p.Material = mat or steel
    if shape == "Ball" then
        p.Shape = Enum.PartType.Ball
    elseif shape == "Tube" then
        p.Shape = Enum.PartType.Cylinder
    end
    p.Parent = parent
    return p
end
function W.ring(parent: Instance, color: Color3, r: number)
    local p = W.box(parent, V(0.16, r * 2, r * 2), F(0, -80, 0), color, glow, "Tube")
    p.Transparency = 0.67
    return p
end
function W.place(p: Part, x: number, z: number, h: number)
    p.CFrame = F(x, h, z) * A(0, 0, math.pi / 2)
end
function W.build()
    local L = game:GetService("Lighting")
    L.ClockTime = 5.9
    L.Brightness = 2
    L.EnvironmentDiffuseScale = 0.48
    L.EnvironmentSpecularScale = 0.65
    L.Ambient = rgb("8197ad")
    L.OutdoorAmbient = rgb("9badbe")
    L.FogColor = rgb("405977")
    L.FogStart = 135
    L.FogEnd = 600
    local bloom = Instance.new("BloomEffect")
    bloom.Intensity = 0.4
    bloom.Size = 22
    bloom.Threshold = 1.25
    bloom.Parent = L
    local root = Instance.new("Folder")
    root.Name = "Bến 07  •  Đông Hải"
    root.Parent = workspace
    local rand = Random.new(709)
    local function box(
        x: number,
        y: number,
        z: number,
        w: number,
        h: number,
        d: number,
        color: Color3,
        lit: boolean?,
        angle: number?
    ): Part
        return W.box(root, V(w, h, d), F(x, y, z) * A(0, 0, angle or 0), color, if lit then glow else steel)
    end
    box(0, -5, 0, 1600, 5, 1600, rgb("113952")).Reflectance = 0.21
    box(0, -1.5, 0, 302, 3, 318, rgb("263948")).Reflectance = 0.08
    for i = -6, 6 do
        box(i * 23, 0.02, 0, 0.17, 0.05, 317, dark)
        box(0, 0.02, i * 24, 300, 0.05, 0.16, dark)
    end
    local pins: { any } = {}
    local floods: { any } = {}
    local lamps: { any } = {}
    local bridge: { any } = {}
    for _, sign in ipairs({ -1, 1 }) do
        for _, x in ipairs({ 70, 139 }) do
            box(sign * x, 0.04, 0, 0.6, 0.08, 309, if x == 70 then pale else amber)
            for i = -6, 6 do
                box(sign * (x + 1), 0.06, 24 * i, 1.5, 0.09, 8, if x == 70 then amber else cyan, true)
            end
        end
        for i = -5, 5 do
            box(sign * 22, 0.06, 28 * i, 0.48, 0.09, 14, pale)
            box(sign * 155, 1, i * 28, 5, 3, 25, dark)
            box(sign * 154, 3, i * 28, 2, 0.5, 8, amber, true)
            local bx = sign * rand:NextNumber(230, 340)
            local ht = rand:NextNumber(65, 205)
            box(bx, ht / 2 - 5, i * 57, 46, ht, 46, dark)
            for j = 1, 6 do
                box(
                    bx - sign * 23,
                    ht * j / 8,
                    i * 57,
                    1,
                    1.3,
                    rand:NextNumber(16, 39),
                    if j % 4 == 0 then amber else pale,
                    true
                )
            end
            for _, endSign in ipairs({ -1, 1 }) do
                local height = rand:NextNumber(42, 168)
                box(i * 51, height / 2 - 6, endSign * 290, 46, height, 50, rgb("1b2f45"))
                box(
                    i * 51 + 12,
                    height / 2 - 6,
                    endSign * 265,
                    2,
                    height,
                    1,
                    if i % 3 == 0 then cyan else pale,
                    true
                )
                box(i * 51, height - 5, endSign * 290, 12, 1, 12, amber, true)
            end
        end
        for _, z in ipairs({ -100, 104 }) do
            local x = sign * 182
            box(x, 23, z, 11, 51, 15, dark)
            box(x, 50, z, 16, 8, 15, amber)
            box(x - sign * 8, 50, z, 1, 4, 12, cyan, true)
            box(x - sign * 22, 60, z, 102, 5, 5, rgb("e47833"), false, -sign * 0.2)
            box(x, 67, z, 4, 27, 5, amber)
            box(x, 81, z, 3, 2, 3, amber, true)
            box(x - sign * 64, 50, z, 0.45, 43, 0.45, pale)
            box(x - sign * 64, 29, z, 3, 3, 3, amber)
            table.insert(lamps, box(x - sign * 12, 55, z, 16, 1, 6, pale, true))
        end
        for i = -4, 4 do
            for j = 1, rand:NextInteger(1, 3) do
                local color = ({ rgb("b45338"), rgb("0e6572"), rgb("354559") })[rand:NextInteger(1, 3)]
                box(sign * 165, j * 7 - 4, i * 24, 10, 6.8, 22, color)
                box(sign * 159.9, j * 7 - 3, i * 24, 0.15, 1, 15, pale)
            end
        end
        for _, x in ipairs({ -62, 62 }) do
            local post = Instance.new("Model")
            post.Parent = root
            W.box(post, V(8, 11, 8), F(x, 5, sign * 55), dark)
            W.box(post, V(9, 1, 9), F(x, 9, sign * 55), amber, glow)
            W.box(post, V(12, 1, 12), F(x, 1, sign * 55), pale)
            table.insert(pins, post)
        end
        local water = box(sign * 110, 1, 0, 80, 2, 316, rgb("169fc3"))
        water.Transparency = 1
        table.insert(floods, water)
        table.insert(bridge, box(sign * 108, -1, -205, 35, 4, 100, dark))
    end
    for j = -4, 4 do
        box(0, 0.06, 34 * j, 1, 0.1, 10, amber)
    end
    for i = -2, 2 do
        box(i * 5, 6, 152, 4, 12, 7, dark)
        box(i * 5, 7, 148, 2, 9, 1, cyan, true)
    end
    local cart = Instance.new("Model")
    cart.Parent = root
    for j = -1, 1 do
        W.box(cart, V(9, 3.4, 4), F(j * 12, 2, 0), rgb("ffb339"))
        W.box(cart, V(5, 2, 3.9), F(j * 12, 4, 0), dark)
        W.box(cart, V(1, 0.6, 4), F(j * 12 + 2, 5, 0), amber, glow)
    end
    local rain = box(0, 66, 0, 230, 1, 230, dark)
    rain.Transparency = 1
    local particles = Instance.new("ParticleEmitter")
    particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    particles.Color = ColorSequence.new(pale)
    particles.Speed = NumberRange.new(85)
    particles.Size = NumberSequence.new(0.16)
    particles.Lifetime = NumberRange.new(0.75)
    particles.Rate = 270
    particles.EmissionDirection = Enum.NormalId.Bottom
    particles.Parent = rain
    local evac = W.ring(root, cyan, 18)
    local pump = W.ring(root, cyan, 17)
    local alert = W.ring(root, amber, 23)
    local acid = W.ring(root, rgb("c1ff37"), 23)
    local tele = W.ring(root, rgb("ff334f"), 1)
    local inner = W.ring(root, amber, 1)
    local last = 0
    return function(s: any, lite: boolean)
        particles.Enabled = not lite
        local t = if s then s.t else 0
        if s and (s.enemy.state == "Wind" or s.enemy.state == "Dive") then
            local e = s.enemy
            local r = e.radius * 2
            tele.Size = V(0.15, r, r)
            W.place(tele, e.tx, e.tz, 2.35)
            local v = math.clamp((e.untilAt - t) / e.duration, 0.02, 1) * r
            inner.Size = V(0.2, v, v)
            W.place(inner, e.tx, e.tz, 2.52)
            tele.Color = if e.attack == "Shock" then rgb("d74fff") else rgb("f82746")
        else
            W.place(tele, 0, 0, -30)
            W.place(inner, 0, 0, -30)
        end
        if t > last and t - last < 0.16 then
            return
        end
        last = t
        for i, p in ipairs(pins) do
            p.Parent = if not s or s.pins[i] then root else nil
        end
        for _, p in ipairs(floods) do
            p.Transparency = if s and (s.flood or s.branch == "Rail") then 0.34 else 1
        end
        for _, p in ipairs(bridge) do
            p.Transparency = if s and s.branch == "Rail" then 1 else 0
        end
        for _, p in ipairs(lamps) do
            p.Transparency = if s and s.blackout > t then 1 else 0
        end
        L.Brightness = if s and s.blackout > t then 0.6 else 2
        cart:PivotTo(F(if s then s.cart else -40, 2.5, 90))
        W.place(
            evac,
            if s then s.rescue.x else 0,
            if s then s.rescue.z else 0,
            if s and s.saved < 3 then 2.1 else -40
        )
        W.place(pump, -87, 95, if s and s.branch == "Pump" then 0.22 else -30)
        W.place(alert, 80, -85, if s and s.crisis > t then 2.1 else -30)
        local h = if s then s.hazard else nil
        W.place(acid, if h then h.x else 0, if h then h.z else 0, if h and h.expire > t then 2.13 else -30)
    end
end
return W
