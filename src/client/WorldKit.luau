--!strict
-- Thư viện kết cấu môi trường tái sử dụng & LOD cho cả 3 chiến trường (Thượng Hải, New York, Vịnh Hạ Long).
-- Tương thích 100% với Roblox Studio và Lune headless (không cần asset upload để hiển thị rõ trong place QA).
local WorldKit = {}

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromHex
local steel = Enum.Material.Metal
local glow = Enum.Material.Neon
local concrete = Enum.Material.Concrete
local slate = Enum.Material.Slate
local grass = Enum.Material.Grass

WorldKit.V = V
WorldKit.F = F
WorldKit.A = A
WorldKit.rgb = rgb
WorldKit.mat = { steel = steel, glow = glow, concrete = concrete, slate = slate, grass = grass }

-- The colours of the maps were chosen for a light without shadows and reflections. Under real light a wall of 5 % white is a hole:
-- real concrete, brick and paint give back 15 to 40 %. Dark ones are lifted, light ones stay, and the hue remains.
function WorldKit.paint(c: Color3): Color3
    local h, s, v = c:ToHSV()
    return Color3.fromHSV(h, s * (0.55 + 0.35 * v), 0.3 + 0.7 * v)
end
-- Neon at full value burns out to a flat yellow or white; at six tenths it keeps its colour and still glows.
WorldKit.raw = false -- true while something is built whose colours are already right for real light
function WorldKit.lamp(c: Color3): Color3
    return Color3.new(c.R * 0.6, c.G * 0.6, c.B * 0.6)
end
function WorldKit.box(
    parent: Instance,
    size: Vector3,
    cf: CFrame,
    color: Color3,
    material: Enum.Material?,
    shape: string?,
    alpha: number?,
    canCollide: boolean?
): Part
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide = canCollide == true
    p.CanQuery = canCollide == true
    p.CanTouch = false
    p.CastShadow = material ~= glow and size.X * size.Y * size.Z > 700 and size.Y > 5 -- what is big throws a shadow, small things do not pay for one
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Material = material or steel
    p.Color = if material == glow then WorldKit.lamp(color) elseif WorldKit.raw then color else WorldKit.paint(color)
    p.Size = size
    p.CFrame = cf
    if alpha then
        p.Transparency = alpha
    end
    if shape == "Ball" then
        p.Shape = Enum.PartType.Ball
    elseif shape == "Tube" then
        p.Shape = Enum.PartType.Cylinder
    end
    p.Parent = parent
    return p
end

function WorldKit.ring(parent: Instance, color: Color3, r: number): Part
    local p = WorldKit.box(parent, V(0.16, r * 2, r * 2), F(0, -80, 0), color, glow, "Tube", 0.67, false)
    return p
end

function WorldKit.placeRing(p: Part, x: number, z: number, h: number)
    p.CFrame = F(x, h, z) * A(0, 0, math.pi / 2)
end

-- Đặt marker chuẩn (Part vô hình, tên cố định) để Claude / gameplay đọc tọa độ & hướng trực tiếp trong Workspace
function WorldKit.addMarker(parent: Instance, name: string, x: number, y: number, z: number, dx: number, dy: number, dz: number): Part
    local p = WorldKit.box(parent, V(1.2, 1.2, 1.2), CFrame.lookAt(V(x, y, z), V(x + dx, y + dy, z + dz)), rgb("42f5ff"), glow, nil, 1, false)
    p.Name = name
    return p
end

-- Biển chỉ dẫn 3D thế giới thực (AlwaysOnTop=false để không che HUD)
function WorldKit.tag3d(parent: Instance, adornee: BasePart, text: string, color: Color3, yOff: number, maxDist: number)
    pcall(function()
        local bb = Instance.new("BillboardGui")
        bb.Adornee = adornee
        bb.AlwaysOnTop = false
        bb.MaxDistance = math.min(maxDist, 130) -- a hint for who is near, not a board across the picture
        bb.Size = UDim2.fromOffset(150, 18)
        bb.StudsOffset = V(0, yOff, 0)
        bb.Parent = parent
        local lbl = Instance.new("TextLabel")
        lbl.BackgroundColor3 = rgb("08131f")
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.fromScale(1, 1)
        lbl.Font = Enum.Font.GothamBold
        lbl.Text = text
        lbl.TextColor3 = color
        lbl.TextSize = 11
        lbl.TextStrokeTransparency = 0.45
        lbl.Parent = bb
    end)
end

-- Bộ 4 trụ neo tiêu chuẩn gameplay tại (-62,-55), (62,-55), (-62,55), (62,55)
function WorldKit.buildPylons(root: Instance, accent: Color3, tagText: string): { Model }
    local dark = rgb("132132")
    local pale = rgb("7d95aa")
    local pins: { Model } = {}
    for _, sz in ipairs({ -1, 1 }) do
        for _, x in ipairs({ -62, 62 }) do
            local post = Instance.new("Model")
            post.Name = "MooringPylon"
            post.Parent = root
            -- a mooring bollard for a machine of 2 000 tons: stepped concrete foot, cast body, worn rings, the cable of the last ship still on it
            local tube = "Tube"
            local up = A(0, 0, math.pi / 2)
            WorldKit.box(post, V(1.6, 15, 15), F(x, 0.5, sz * 55) * up, rgb("77797a"), concrete, tube)
            WorldKit.box(post, V(1.4, 11.6, 11.6), F(x, 1.9, sz * 55) * up, rgb("8b8c8a"), concrete, tube)
            WorldKit.box(post, V(8, 6.6, 6.6), F(x, 6, sz * 55) * up, rgb("4a4f52"), steel, tube)
            WorldKit.box(post, V(1.1, 7.6, 7.6), F(x, 3.2, sz * 55) * up, dark, steel, tube)
            WorldKit.box(post, V(1.5, 7.1, 7.1), F(x, 7.4, sz * 55) * up, rgb("b3752c"), steel, tube)
            for k = 0, 3 do WorldKit.box(post, V(0.5, 7.3, 7.3), F(x, 4.3 + k * 0.52, sz * 55) * A(0, k * 0.7, 0.05) * up, rgb("5d5648"), Enum.Material.Fabric, tube) end
            for k = 0, 5 do
                local a = k * math.pi / 3
                WorldKit.box(post, V(0.9, 1, 0.9), F(x + math.cos(a) * 6.6, 1.5, sz * 55 + math.sin(a) * 6.6), dark, steel)
                WorldKit.box(post, V(0.8, 0.5, 0.35), F(x + math.cos(a) * 3.55, 8.6, sz * 55 + math.sin(a) * 3.55) * A(0, -a + math.pi / 2, 0), accent, glow)
            end
            WorldKit.box(post, V(2.1, 9, 9), F(x, 10.6, sz * 55) * up, rgb("5a6063"), steel, tube)
            local cap = WorldKit.box(post, V(0.5, 5.4, 5.4), F(x, 11.8, sz * 55) * up, pale, steel, tube)
            WorldKit.tag3d(post, cap, tagText, accent, 3.4, 200)
            table.insert(pins, post)
        end
    end
    return pins
end

-- Đoàn xe sơ tán tiêu chuẩn (di chuyển dọc Z=90 theo s.cart; cập nhật từng Part để chuẩn cả Studio lẫn Lune headless)
function WorldKit.buildConvoy(root: Instance, label: string?): { model: Model, setPos: (number, number, number) -> () }
    local dark = rgb("162436")
    local amber = rgb("ffb447")
    local white = rgb("f2f8ff")
    local cart = Instance.new("Model")
    cart.Name = "EvacConvoy"
    cart.Parent = root
    local pieces: { { part: Part, off: CFrame } } = {}
    local function add(size: Vector3, off: CFrame, col: Color3, mat: Enum.Material?): Part
        local p = WorldKit.box(cart, size, F(-40, 2.5, 90) * off, col, mat)
        table.insert(pieces, { part = p, off = off })
        return p
    end
    local lead: Part? = nil
    local boat = label ~= nil and string.find(label, "TÀU") ~= nil
    for j = -1, 1 do
        local x = j * 12
        local hull: Part
        if boat then -- an evacuation boat: hull with a raised bow, cabin, awning, lamps
            hull = add(V(8.6, 1.9, 3.7), F(x - 0.4, 0.5, 0), rgb("c9cdc8"), Enum.Material.Wood)
            add(V(3, 1.7, 2.6), F(x + 4.4, 0.85, 0) * A(0, math.pi / 4, 0.1), rgb("c9cdc8"), Enum.Material.Wood)
            add(V(8.7, 0.35, 3.8), F(x - 0.4, 1.3, 0), rgb("8a3b2c"), Enum.Material.Wood)
            add(V(3.6, 2, 2.9), F(x - 1.4, 2.4, 0), rgb("e6e2d4"), Enum.Material.Wood)
            add(V(3.7, 0.7, 3), F(x - 1.4, 2.7, 0), rgb("22303a"), Enum.Material.Glass)
            add(V(6.4, 0.2, 3.5), F(x - 1, 3.6, 0), rgb("35688a"), Enum.Material.Fabric)
            add(V(0.16, 2.6, 0.16), F(x + 0.8, 4.8, 0), dark)
        else -- an eight wheeled evacuation bus of the fleet: cab, windows, roof rack, wheels
            hull = add(V(9.2, 2.6, 3.7), F(x, 0.7, 0), rgb("c98a2e"))
            add(V(9.3, 0.85, 3.8), F(x - 0.2, 1.35, 0), rgb("1f2a33"), Enum.Material.Glass)
            add(V(9.0, 0.3, 3.5), F(x, 2.15, 0), rgb("dfe3e2"))
            add(V(9.3, 0.4, 3.8), F(x, 0.2, 0), rgb("e4e6e2"))
            add(V(3.4, 0.5, 2.6), F(x - 1.6, 2.5, 0), dark)
            add(V(0.5, 1, 3.6), F(x + 4.6, -0.2, 0), dark)
            for _, wx in { -3, -1.6, 2.9 } do add(V(4, 1.3, 1.3), F(x + wx, -0.75, 0) * A(0, math.pi / 2, 0), rgb("17191b"), Enum.Material.Rubber).Shape = Enum.PartType.Cylinder end
        end
        add(V(0.16, 0.35, 0.6), F(x + (if boat then 5.4 else 4.7), 0.4, 1.2), white, glow)
        add(V(0.16, 0.35, 0.6), F(x + (if boat then 5.4 else 4.7), 0.4, -1.2), white, glow)
        add(V(0.9, 0.3, 0.5), F(x + (if boat then -1.4 else 2.6), if boat then 3.9 else 2.45, 0), amber, glow)
        if j == 0 then
            lead = hull
        end
    end
    if lead and label then
        WorldKit.tag3d(cart, lead, label, amber, 5.8, 210)
    end
    local function setPos(x: number, y: number, z: number)
        local base = F(x, y, z)
        for _, item in ipairs(pieces) do
            item.part.CFrame = base * item.off
        end
    end
    return { model = cart, setPos = setPos }
end

-- Hệ thống mưa 3 lớp chiều sâu (tự tắt ở chế độ Lite)
function WorldKit.buildRain3Layers(root: Instance): { ParticleEmitter }
    local layers: { ParticleEmitter } = {}
    local pale = rgb("a8c4dc")
    local dark = rgb("101b29")
    for _, cfg in ipairs({
        { y = 54, span = 150, speed = 96, size = 0.13, life = 0.60, rate = 110 },
        { y = 68, span = 250, speed = 82, size = 0.17, life = 0.82, rate = 150 },
        { y = 84, span = 360, speed = 68, size = 0.22, life = 1.05, rate = 95 },
    }) do
        local host = WorldKit.box(root, V(cfg.span, 1, cfg.span), F(0, cfg.y, 0), dark, nil, nil, 1)
        local pe = Instance.new("ParticleEmitter")
        pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        pe.Color = ColorSequence.new(pale)
        pe.Speed = NumberRange.new(cfg.speed)
        pe.Size = NumberSequence.new(cfg.size)
        pe.Lifetime = NumberRange.new(cfg.life)
        pe.Rate = cfg.rate
        pe.EmissionDirection = Enum.NormalId.Bottom
        pe.Parent = host
        table.insert(layers, pe)
    end
    return layers
end

-- Khối robot màu tối đúng tỷ lệ (cao 25.5, vai 18) CHỈ dùng cho place QA/chụp ảnh kiểm tra silhouette (không đụng rig của Claude)
function WorldKit.buildDarkRobotProxy(parent: Instance, x: number, y: number, z: number, yaw: number?): Model
    local m = Instance.new("Model")
    m.Name = "QA_RobotProxy_Dark"
    m.Parent = parent
    local base = F(x, y, z) * A(0, -(yaw or 0), 0)
    local darkArmor = rgb("1b2430")
    local gunmetal = rgb("2c3a4a")
    local cyan = rgb("3ee8ff")
    local amber = rgb("ff9d3b")
    -- Hai bàn chân, ống chân, đùi, hông, thân, 2 vai rộng 18, đầu nhỏ & đèn nhận diện
    for _, s in ipairs({ -1, 1 }) do
        WorldKit.box(m, V(4.0, 2.2, 6.2), base * F(s * 3.0, 1.1, -0.4), darkArmor)
        WorldKit.box(m, V(3.4, 6.4, 3.8), base * F(s * 3.0, 5.2, 0), gunmetal)
        WorldKit.box(m, V(3.6, 5.4, 4.0), base * F(s * 3.0, 10.2, 0), darkArmor)
        WorldKit.box(m, V(4.2, 4.2, 5.2), base * F(s * 7.2, 19.2, 0), gunmetal)
        WorldKit.box(m, V(3.4, 9.6, 3.6), base * F(s * 7.8, 13.4, -0.4), darkArmor)
        WorldKit.box(m, V(1.6, 0.5, 0.4), base * F(s * 7.2, 20.6, 2.7), amber, glow)
    end
    WorldKit.box(m, V(8.4, 3.2, 5.2), base * F(0, 13.0, 0), gunmetal)
    WorldKit.box(m, V(10.8, 7.6, 6.4), base * F(0, 18.2, 0), darkArmor)
    WorldKit.box(m, V(2.4, 2.4, 0.5), base * F(0, 18.2, -3.4), cyan, glow)
    WorldKit.box(m, V(4.2, 0.7, 0.4), base * F(0, 19.6, 3.4), cyan, glow)
    WorldKit.box(m, V(3.6, 3.0, 3.6), base * F(0, 23.6, -0.3), darkArmor)
    WorldKit.box(m, V(2.6, 0.55, 0.4), base * F(0, 23.8, -2.2), cyan, glow)
    return m
end

-- Hệ thống Atmosphere / Bloom / ColorCorrection / SunRays / Clouds tương thích cả Studio & Lune headless
function WorldKit.applyAtmosphereFX(cfg: {
    density: number,
    offset: number?,
    color: Color3,
    decay: Color3,
    glare: number?,
    haze: number?,
    bloomIntensity: number?,
    contrast: number?,
    saturation: number?,
    tint: Color3?,
    sunRays: number?,
    cloudCover: number?,
    cloudColor: Color3?,
    lite: boolean?,
})
    pcall(function()
        local L = game:GetService("Lighting")
        if not L or not L.FindFirstChild then return end
        local function ensure(cls: string, name: string): any
            local ex = L:FindFirstChild(name)
            if ex then return ex end
            local inst = Instance.new(cls)
            inst.Name = name
            inst.Parent = L
            return inst
        end
        local atm = ensure("Atmosphere", "TS_WorldAtmosphere")
        atm.Density = cfg.density
        atm.Offset = cfg.offset or 0.15
        atm.Color = cfg.color
        atm.Decay = cfg.decay
        atm.Glare = if cfg.lite then 0 else (cfg.glare or 0.15)
        atm.Haze = cfg.haze or 1.4

        local bloom = ensure("BloomEffect", "TS_WorldBloom")
        bloom.Enabled = not cfg.lite
        bloom.Intensity = math.min(0.32, cfg.bloomIntensity or 0.18)
        bloom.Size = 18
        bloom.Threshold = 1.15

        local cc = ensure("ColorCorrectionEffect", "TS_WorldCC")
        cc.Enabled = true
        cc.Contrast = cfg.contrast or 0.08
        cc.Saturation = cfg.saturation or 0.06
        cc.TintColor = cfg.tint or Color3.new(1, 1, 1)

        local rays = ensure("SunRaysEffect", "TS_WorldSunRays")
        local rVal = if cfg.lite then 0 else (cfg.sunRays or 0)
        rays.Enabled = rVal > 0.01
        rays.Intensity = math.min(0.18, rVal)
        rays.Spread = 0.65

        if workspace and (workspace :: any).Terrain then
            local terrain = (workspace :: any).Terrain
            if terrain.FindFirstChild then
                local cl = terrain:FindFirstChild("TS_WorldClouds") or Instance.new("Clouds")
                cl.Name = "TS_WorldClouds"
                cl.Enabled = true
                cl.Cover = cfg.cloudCover or 0.52
                cl.Density = 0.65
                cl.Color = cfg.cloudColor or Color3.fromRGB(160, 175, 195)
                cl.Parent = terrain
            end
        end
    end)
end

-- Cụm cửa sổ đa tầng ngẫu nhiên (KHÔNG dùng thanh ngang phát sáng đồng đều!)
function WorldKit.addVariedWindows(
    parent: Instance,
    cx: number,
    yBase: number,
    cz: number,
    width: number,
    height: number,
    depth: number,
    faceAxis: "Z" | "X",
    faceSign: number,
    seed: number,
    warmCol: Color3,
    coolCol: Color3,
    outLights: { Part }?
): { Part }
    local created: { Part } = {}
    local floors = math.min(12, math.max(3, math.floor(height / 8.5)))
    local span = if faceAxis == "Z" then width else depth
    local cols = math.min(5, math.max(2, math.floor(span / 8.0)))
    local cellW = (span * 0.82) / cols
    local cellH = (height * 0.84) / floors
    local hash = seed * 131
    for fl = 1, floors do
        local fy = yBase + 3.0 + (fl - 0.5) * cellH
        for col = 1, cols do
            hash = (hash * 1103515245 + 12345) % 2147483647
            local r = (hash % 1000) / 1000
            if r < 0.44 then
                local off = -span * 0.41 + (col - 0.5) * cellW
                local winCol = if r < 0.28 then warmCol else coolCol
                local pw = cellW * (0.52 + (r * 0.25))
                local ph = math.min(2.6, cellH * 0.42)
                local p: Part
                if faceAxis == "Z" then
                    p = WorldKit.box(parent, V(pw, ph, 0.45), F(cx + off, fy, cz + faceSign * (depth * 0.5 + 0.18)), winCol, glow)
                else
                    p = WorldKit.box(parent, V(0.45, ph, pw), F(cx + faceSign * (width * 0.5 + 0.18), fy, cz + off), winCol, glow)
                end
                table.insert(created, p)
                if outLights then
                    table.insert(outLights, p)
                end
            end
        end
    end
    return created
end

-- Cây tán cụm hữu cơ 3D (nhiều tán cầu lệch tâm, KHÔNG phải tấm phẳng!)
function WorldKit.addOrganicTree(parent: Instance, x: number, y: number, z: number, h: number, leafCol: Color3, leafAlt: Color3?)
    local trunkCol = rgb("3d2d20")
    WorldKit.box(parent, V(0.9, h * 0.48, 0.9), F(x, y + h * 0.24, z), trunkCol, Enum.Material.Wood, "Tube")
    local alt = leafAlt or leafCol
    local puffs = {
        { 0, h * 0.72, 0, h * 0.48, leafCol },
        { -h * 0.16, h * 0.58, h * 0.12, h * 0.36, alt },
        { h * 0.17, h * 0.60, -h * 0.10, h * 0.35, leafCol },
        { 0.05, h * 0.62, h * 0.16, h * 0.32, alt },
    }
    for _, pf in ipairs(puffs) do
        WorldKit.box(parent, V(pf[4], pf[4] * 0.82, pf[4]), F(x + pf[1], y + pf[2], z + pf[3]), pf[5], grass, "Ball")
    end
end

return WorldKit
