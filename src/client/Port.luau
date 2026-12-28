--!strict
local V = Vector3.new
local F = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromHex
local glow = Enum.Material.Neon
local steel = Enum.Material.Metal
local pale = rgb("aec9d0")
local white = rgb("f2fbff")
local dark = rgb("172739")
local amber = rgb("ff9e38")
local cyan = rgb("43f8ed")
local W: any = {}

-- Nhãn 3D song ngữ VI/EN tĩnh (AlwaysOnTop=false để không bao giờ che vòng báo đòn hay HUD, vẫn rõ ở Lite).
local function tag3d(parent: Instance, adornee: BasePart, text: string, accent: Color3, yOff: number, maxDist: number)
    local gui = Instance.new("BillboardGui")
    gui.Name = "LandmarkTag"
    gui.Adornee = adornee
    gui.Size = UDim2.fromOffset(172, 26)
    gui.StudsOffset = V(0, yOff, 0)
    gui.MaxDistance = maxDist
    gui.AlwaysOnTop = false
    gui.LightInfluence = 0
    gui.Parent = parent

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BorderSizePixel = 0
    bg.BackgroundColor3 = rgb("071320")
    bg.BackgroundTransparency = 0.18
    bg.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 5)
    corner.Parent = bg
    local stroke = Instance.new("UIStroke")
    stroke.Color = accent
    stroke.Thickness = 1.4
    stroke.Transparency = 0.15
    stroke.Parent = bg

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBlack
    lbl.TextSize = 11
    lbl.TextColor3 = white
    lbl.TextStrokeTransparency = 0.35
    lbl.Text = text
    lbl.Parent = bg
end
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
-- The one real light of a chassis, without shadows. Nil where the engine has no lights.
function W.spot(host: Part): any
    local ok, spot = pcall(function()
        local s = Instance.new("SpotLight")
        s.Face = Enum.NormalId.Front
        s.Color = rgb("dff6ff")
        s.Brightness = 2.6
        s.Range = 60
        s.Angle = 54
        s.Shadows = false
        s.Parent = host
        return s
    end)
    return if ok then spot else nil
end
function W.ring(parent: Instance, color: Color3, r: number)
    local p = W.box(parent, V(0.16, r * 2, r * 2), F(0, -80, 0), color, glow, "Tube")
    p.Transparency = 0.67
    return p
end
function W.place(p: Part, x: number, z: number, h: number)
    p.CFrame = F(x, h, z) * A(0, 0, math.pi / 2)
end
-- Preset ánh sáng cho 3 bối cảnh (NightHarbor mặc định gameplay; CoastalSunset & UrbanBreach là concept độc lập)
function W.applyPreset(name: string)
    local L = game:GetService("Lighting")
    if name == "CoastalSunset" then
        L.ClockTime = 17.6
        L.Brightness = 2.6
        L.Ambient = rgb("8c6854")
        L.OutdoorAmbient = rgb("c48a62")
        L.FogColor = rgb("a87458")
        L.FogStart = 180
        L.FogEnd = 780
    elseif name == "UrbanBreach" then
        L.ClockTime = 20.8
        L.Brightness = 2.1
        L.Ambient = rgb("6a7890")
        L.OutdoorAmbient = rgb("8496ad")
        L.FogColor = rgb("354258")
        L.FogStart = 140
        L.FogEnd = 560
    else
        L.ClockTime = 5.95
        L.Brightness = 2.25
        L.Ambient = rgb("8ba3ba")
        L.OutdoorAmbient = rgb("a4b8ca")
        L.FogColor = rgb("445f7e")
        L.FogStart = 145
        L.FogEnd = 620
    end
end

function W.build()
    local L = game:GetService("Lighting")
    L.ClockTime = 5.95
    L.Brightness = 2.25
    L.EnvironmentDiffuseScale = 0.56
    L.EnvironmentSpecularScale = 0.72
    L.Ambient = rgb("8ba3ba")
    L.OutdoorAmbient = rgb("a4b8ca")
    L.FogColor = rgb("445f7e")
    L.FogStart = 145
    L.FogEnd = 620
    local bloom = Instance.new("BloomEffect")
    bloom.Intensity = 0.38
    bloom.Size = 20
    bloom.Threshold = 1.25
    bloom.Parent = L
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Brightness = 0.04
    cc.Contrast = 0.07
    cc.Saturation = 0.06
    cc.TintColor = rgb("edf7ff")
    cc.Parent = L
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
    local floodEdges: { any } = {}
    local emergencyLamps: { any } = {}
    local lamps: { any } = {}
    local bridge: { any } = {}
    for _, sign in ipairs({ -1, 1 }) do
        for _, x in ipairs({ 70, 139 }) do
            box(sign * x, 0.04, 0, 0.6, 0.08, 309, if x == 70 then pale else amber)
            for i = -6, 6 do
                local strip = box(sign * (x + 1), 0.06, 24 * i, 1.5, 0.09, 8, if x == 70 then amber else cyan, true)
                if x == 70 then
                    table.insert(floodEdges, strip)
                end
            end
        end
        for _, ez in ipairs({ -56, 56 }) do
            local emgLight = box(sign * 24, 0.09, ez, 2.2, 0.1, 12, amber, true)
            emgLight.Transparency = 0.85
            table.insert(emergencyLamps, emgLight)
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
            -- Giữ nguyên tọa độ va chạm server: (-62,-55), (62,-55), (-62,55), (62,55).
            -- Đế chữ thập thấp (y=0.12) nằm rất thấp dưới vòng báo đòn (y=2.35) nhưng dễ nhận ra từ xa kể cả ở Lite.
            local post = Instance.new("Model")
            post.Name = "MooringPylon"
            post.Parent = root
            W.box(post, V(8, 11, 8), F(x, 5, sign * 55), dark)
            W.box(post, V(9.2, 1.2, 9.2), F(x, 9.2, sign * 55), amber, glow)
            W.box(post, V(8.8, 0.9, 8.8), F(x, 4.4, sign * 55), white, glow)
            W.box(post, V(12, 1, 12), F(x, 0.8, sign * 55), pale)
            W.box(post, V(15.5, 0.12, 2.2), F(x, 0.12, sign * 55), amber, glow)
            W.box(post, V(2.2, 0.12, 15.5), F(x, 0.12, sign * 55), amber, glow)
            local cap = W.box(post, V(3.4, 2.2, 3.4), F(x, 11.8, sign * 55), amber, glow, "Tube")
            tag3d(post, cap, "■ TRỤ NEO / PYLON +75", amber, 3.4, 200)
            table.insert(pins, post)
        end
        local water = box(sign * 110, 1, 0, 80, 2, 316, rgb("169fc3"))
        water.Transparency = 1
        table.insert(floods, water)
        table.insert(bridge, box(sign * 108, -1, -205, 35, 4, 100, dark))
    end
    -- Hành lang đường xe sơ tán dọc Z=90 (từ X=-102 đến cửa thoát X=+96), độ cao sát sàn (y=0.07..0.10) không che vòng báo đòn
    for _, edgeZ in ipairs({ 83.6, 96.4 }) do
        box(-3, 0.08, edgeZ, 202, 0.08, 0.9, amber, true)
        box(-3, 0.07, edgeZ + (if edgeZ < 90 then -1.1 else 1.1), 202, 0.06, 0.55, white)
    end
    for cx = -86, 82, 24 do
        -- Mũi tên chữ V hướng về phía Đông (+X) dẫn về cửa thoát
        W.box(root, V(4.4, 0.08, 1.0), F(cx, 0.08, 88.6) * A(0, -0.58, 0), amber, glow)
        W.box(root, V(4.4, 0.08, 1.0), F(cx, 0.08, 91.4) * A(0, 0.58, 0), amber, glow)
    end
    -- Cổng thoát sơ tán tại X=+96, Z=90 (hai trụ nằm ngoài làn xe, không cản di chuyển)
    local exitGate = Instance.new("Model")
    exitGate.Name = "ConvoyExitGate"
    exitGate.Parent = root
    for _, gz in ipairs({ 80.5, 99.5 }) do
        W.box(exitGate, V(3.6, 14, 3.6), F(96, 7, gz), dark)
        W.box(exitGate, V(4.1, 1.6, 4.1), F(96, 12.2, gz), cyan, glow)
        W.box(exitGate, V(4.0, 1.0, 4.0), F(96, 4.0, gz), amber, glow)
    end
    local exitBeam = W.box(exitGate, V(2.4, 1.8, 22), F(96, 14.5, 90), dark)
    W.box(exitGate, V(2.7, 0.6, 18), F(96, 14.5, 90), cyan, glow)
    tag3d(exitGate, exitBeam, "▸ CỬA THOÁT / EXIT", cyan, 3.2, 220)

    for j = -4, 4 do
        box(0, 0.06, 34 * j, 1, 0.1, 10, amber)
    end
    for i = -2, 2 do
        box(i * 5, 6, 152, 4, 12, 7, dark)
        box(i * 5, 7, 148, 2, 9, 1, cyan, true)
    end
    local cart = Instance.new("Model")
    cart.Name = "EvacConvoy"
    cart.Parent = root
    local leadCart: Part? = nil
    for j = -1, 1 do
        local hull = W.box(cart, V(9.4, 3.4, 4.4), F(j * 12, 2, 0), rgb("ffb339"))
        W.box(cart, V(5.2, 2.0, 4.1), F(j * 12, 4.1, 0), dark)
        W.box(cart, V(7.6, 0.35, 1.2), F(j * 12, 5.25, 0), white, glow)
        W.box(cart, V(1.3, 0.75, 4.4), F(j * 12 + 2.1, 5.2, 0), amber, glow)
        -- Đèn pha trắng phía mũi xe (+X) tăng nhận diện hướng chạy trong mưa đêm & mất điện
        W.box(cart, V(0.5, 1.0, 3.4), F(j * 12 + 4.85, 2.1, 0), white, glow)
        if j == 0 then
            leadCart = hull
        end
    end
    if leadCart then
        tag3d(cart, leadCart, "▰ ĐOÀN XE / CONVOY →", amber, 5.8, 210)
    end
    -- Mốc tỷ lệ quy mô 3 tầng (ngoài hoàn toàn vùng va chạm gameplay |x|>155 hoặc |z|>168 để tôn chiều cao khổng lồ):
    -- 1) Xe tải tiếp vận & cột đèn đường cao áp dọc mép cảng (Midground)
    for _, sx in ipairs({ -1, 1 }) do
        for _, tz in ipairs({ -66, 36 }) do
            box(sx * 161, 2.2, tz, 4.4, 3.6, 11.5, rgb("35485b"))
            box(sx * 161, 2.4, tz - 6.6, 4.1, 3.2, 3.4, amber)
            box(sx * 161, 1.8, tz - 8.4, 3.2, 0.7, 0.4, white, true)
        end
        for _, lz in ipairs({ -122, -38, 42, 124 }) do
            box(sx * 157, 13, lz, 0.85, 26, 0.85, dark)
            box(sx * 155, 25.5, lz, 4.5, 0.7, 1.1, pale, true)
        end
    end
    -- 2) Tàu hàng cỡ lớn ngoài khơi & Tàu cứu hộ bến (Scale landmarks, Video 1)
    box(236, 4.5, -142, 26, 14, 96, rgb("203447"))
    box(236, 16, -108, 20, 12, 18, pale)
    box(236, 20, -108, 16, 2.2, 18.4, amber, true)
    box(-198, 2.6, 148, 12, 6.5, 36, rgb("d45b2a"))
    box(-198, 7.6, 144, 8, 5, 10, white)
    box(-198, 10.6, 144, 3, 1.2, 3, cyan, true)
    -- 3) Đường cao tốc trên cao phía Bắc & Giàn khoan công nghiệp xa (Background skyline)
    box(0, 26, -242, 420, 3.5, 18, dark)
    box(0, 28.4, -233.5, 420, 0.9, 0.8, amber, true)
    for hx = -180, 180, 60 do
        box(hx, 10, -242, 6, 30, 6, rgb("1a2d40"))
    end
    box(292, 22, 136, 34, 6, 34, dark)
    box(292, 42, 136, 6, 36, 6, amber)
    box(292, 61, 136, 8, 2, 8, cyan, true)

    -- Hệ thống mưa 3 lớp chiều sâu (Gần / Trung / Xa — không che HUD, tự tắt ở Lite)
    local function makeRainLayer(y: number, span: number, speed: number, size: number, life: number, rate: number): ParticleEmitter
        local host = box(0, y, 0, span, 1, span, dark)
        host.Transparency = 1
        local pe = Instance.new("ParticleEmitter")
        pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        pe.Color = ColorSequence.new(pale)
        pe.Speed = NumberRange.new(speed)
        pe.Size = NumberSequence.new(size)
        pe.Lifetime = NumberRange.new(life)
        pe.Rate = rate
        pe.EmissionDirection = Enum.NormalId.Bottom
        pe.Parent = host
        return pe
    end
    local rainNear = makeRainLayer(54, 150, 96, 0.13, 0.60, 120)
    local rainMid = makeRainLayer(68, 250, 82, 0.17, 0.82, 170)
    local rainFar = makeRainLayer(84, 360, 68, 0.22, 1.05, 110)

    local evac = W.ring(root, cyan, 18)
    local pump = W.ring(root, cyan, 17)
    local alert = W.ring(root, amber, 23)
    local acid = W.ring(root, rgb("c1ff37"), 23)
    local tele = W.ring(root, rgb("ff334f"), 1)
    local inner = W.ring(root, amber, 1)
    local last = 0
    return function(s: any, lite: boolean, now: number?)
        local rainOn = not lite
        rainNear.Enabled = rainOn
        rainMid.Enabled = rainOn
        rainFar.Enabled = rainOn
        cc.Enabled = rainOn
        local t = if s then s.t else 0
        if s and (s.enemy.state == "Wind" or s.enemy.state == "Dive") then
            local e = s.enemy
            local r = e.radius * 2
            tele.Size = V(0.15, r, r)
            W.place(tele, e.tx, e.tz, 2.35)
            -- Vòng trong khép theo thời gian vẽ mượt giữa hai gói tin, không giật theo nhịp mạng
            local v = math.clamp((e.untilAt - (now or t)) / e.duration, 0.02, 1) * r
            inner.Size = V(0.2, v, v)
            W.place(inner, e.tx, e.tz, 2.52)
            tele.Color = if e.attack == "Crush" and e.exposed
                then cyan
                elseif e.attack == "Shock" or e.unblockable == true then rgb("d74fff")
                else rgb("f82746")
            inner.Color = if e.attack == "Crush" and e.struck then rgb("49f0a0") else amber
        else
            W.place(tele, 0, 0, -30)
            W.place(inner, 0, 0, -30)
        end
        if t > last and t - last < 0.16 then
            return
        end
        last = t
        local flooded = s ~= nil and (s.flood == true or s.branch == "Rail")
        local darkNow = s ~= nil and (s.blackout or 0) > t
        for i, p in ipairs(pins) do
            p.Parent = if not s or s.pins[i] then root else nil
        end
        for _, p in ipairs(floods) do
            p.Transparency = if flooded then 0.34 else 1
        end
        for _, p in ipairs(floodEdges) do
            p.Color = if flooded then cyan else amber
        end
        for _, p in ipairs(bridge) do
            p.Transparency = if s and s.branch == "Rail" then 1 else 0
        end
        for _, p in ipairs(lamps) do
            p.Transparency = if darkNow then 1 else 0
        end
        for _, p in ipairs(emergencyLamps) do
            p.Transparency = if darkNow then 0.08 else 0.85
        end
        -- Chớp sét xa dịu nhẹ (chu kỳ 16s, 0.24s rất nhẹ để không gây nhấp nháy khó chịu, tắt trên Lite)
        local stormFlash = if not lite and not darkNow and (t % 16) < 0.24 then 0.45 else 0
        L.Brightness = (if darkNow then 0.75 else 2.25) + stormFlash
        L.FogEnd = if darkNow then 400 elseif lite then 660 else 600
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
