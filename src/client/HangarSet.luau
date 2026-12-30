--!strict
-- Live Hangar V5: the bay a machine stands in between two missions. Local frame: the machine stands at the middle and looks along -Z at the gate.
-- Everything is parts of the engine, built once. What can move has a name in self.move and is placed by HangarLive; the rest never costs a frame.
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local FAR = F(0, -400, 0)
local S = {}
S.__index = S
S.home = F(0, 0, 1500) -- far from every battlefield
S.gate = -64
S.roof = 58
S.hatch = V(20, 60, 17) -- half width, height and half depth of the hole in the roof: the machine leaves through it

local STEEL, DARK, PALE, YELLOW, RUST, GREY, BLACK = C3(70, 78, 86), C3(34, 38, 43), C3(120, 126, 130), C3(176, 128, 34), C3(104, 58, 40), C3(92, 94, 95), C3(18, 20, 22)
S.colors = { yellow = YELLOW, steel = STEEL, dark = DARK }

function S.new(parent: Instance): any
    local root = Instance.new("Folder")
    root.Name = "LiveHangar"
    local self: any = setmetatable({ root = root, home = S.home, count = 0, lights = {}, movers = {}, from = {}, to = {}, screens = {}, beacons = {}, steam = {}, guides = {}, sparks = {}, hoses = {}, clock = 0, gate = 0, clamp = 1 }, S)
    local H = S.home
    local group: Instance = root
    -- Paint that has stood here for years: strong colours lose a quarter, dark steel is lifted so that the lamps find it.
    local function worn(c: Color3, mat: Enum.Material): Color3
        if mat == M.Neon then return c end
        local h, s, v = c:ToHSV()
        if s > 0.55 and v > 0.3 then return Color3.fromHSV(h, s * 0.72, v * 0.8) end
        return if v < 0.45 then Color3.fromHSV(h, s, math.min(0.6, v * 1.7)) else c
    end
    local function put(kind: string, size: Vector3, at: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?): BasePart
        local p = Instance.new(kind) :: any
        if shape then p.Shape = shape end
        p.Size, p.CFrame, p.Color, p.Material = size, H * at, worn(color, mat), mat
        p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
        p.CastShadow = size.X * size.Y * size.Z > 6
        p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
        p.Parent = group
        self.count += 1
        return p
    end
    local function box(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, mat: Enum.Material?, turn: CFrame?): BasePart
        return put("Part", V(w, h, d), F(x, y, z) * (turn or F()), color, mat or M.Metal)
    end
    -- a bar between two points: round or square
    local function bar(a: Vector3, b: Vector3, r: number, color: Color3, mat: Enum.Material?, round: boolean?): BasePart
        local mid, d = (a + b) / 2, b - a
        local cf = CFrame.lookAt(mid, b, if math.abs(d.Unit.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0))
        if round then
            return put("Part", V(d.Magnitude, r, r), cf * A(0, math.pi / 2, 0), color, mat or M.Metal, Enum.PartType.Cylinder)
        end
        return put("Part", V(r, r, d.Magnitude), cf, color, mat or M.Metal)
    end
    local function lamp(at: Vector3, to: Vector3, color: Color3, bright: number, range: number, angle: number, shadow: boolean, w: number): BasePart
        local p = put("Part", V(w, 0.35, w * 0.5), CFrame.lookAt(at, to) * A(-math.pi / 2, 0, 0), color, M.Neon)
        p.CastShadow = false
        local l = Instance.new("SpotLight")
        l.Face, l.Color, l.Brightness, l.Range, l.Angle, l.Shadows = Enum.NormalId.Top, color, bright, range, angle, shadow
        l.Parent = p
        box(at.X, at.Y + 0.35, at.Z, w + 0.5, 0.5, w * 0.5 + 0.5, BLACK)
        table.insert(self.lights, { part = p, light = l, bright = bright, color = color })
        return p
    end

    self.make = { put = put, box = box, bar = bar, lamp = lamp } -- for what stands in here: HangarGantry, HangarDress

    -- ---- floor: slabs of different age, the turntable, trenches with grating, painted lanes that traffic has worn ----------------------------------
    local r = Random.new(7)
    for ix = -2, 2 do
        for iz = -2, 2 do
            local g = 58 + r:NextInteger(-7, 7)
            box(ix * 27, -1.5, iz * 27 + 2, 26.8, 3, 26.8, C3(g, g + 2, g + 3), M.Concrete)
        end
    end
    put("Part", V(0.5, 25, 25), F(0, -0.12, 0) * A(0, 0, math.pi / 2), C3(50, 53, 57), M.Metal, Enum.PartType.Cylinder)
    put("Part", V(0.4, 27, 27), F(0, -0.14, 0) * A(0, 0, math.pi / 2), YELLOW:Lerp(DARK, 0.45), M.Metal, Enum.PartType.Cylinder)
    for _, x in { -14.6, 14.6 } do
        box(x, 0.02, 0, 1.6, 0.06, 118, BLACK, M.DiamondPlate) -- cable trench
        for i = -9, 9 do
            if r:NextNumber() > 0.16 then box(x + (if x < 0 then 1.5 else -1.5), 0.03, i * 6.3, 0.35, 0.05, r:NextNumber(3.2, 5.4), YELLOW:Lerp(GREY, r:NextNumber(0.1, 0.6)), M.Concrete) end
        end
    end
    for i = -5, 5 do -- hazard teeth before the gate
        local p = box(i * 4.4, 0.03, S.gate + 9, 2.2, 0.05, 5, if i % 2 == 0 then YELLOW:Lerp(GREY, 0.3) else BLACK, M.Concrete, A(0, 0.5, 0))
        p.CastShadow = false
    end
    for i = 1, 7 do -- water and oil on the slabs: the lamps show in it
        local p = put("Part", V(0.05, r:NextNumber(4, 11), r:NextNumber(3, 8)), F(r:NextNumber(-34, 34), 0.03, r:NextNumber(-48, 24)) * A(0, r:NextNumber(0, 3), 0) * A(0, 0, math.pi / 2), C3(22, 26, 30), M.SmoothPlastic, Enum.PartType.Cylinder)
        p.Reflectance, p.Transparency, p.CastShadow = 0.16, 0.35, false
    end

    -- ---- walls: columns, plates, pipes, cable trays, louvres ------------------------------------------------------------------------------------
    for _, s in { -1, 1 } do
        for i = -4, 4 do
            local z = i * 14.5
            box(s * 57, 29, z, 1.2, 58, 5.2, DARK) -- web
            box(s * 54.4, 29, z, 0.7, 58, 3.2, STEEL) -- flange
            box(s * 54.0, 1.4, z, 1.4, 2.8, 4.2, YELLOW:Lerp(RUST, 0.35))
            local strip = box(s * 53.9, 33, z, 0.25, 15, 0.35, C3(150, 205, 235), M.Neon) -- a tube lamp on every column: the depth of the place
            strip.CastShadow = false
            if i % 2 == 0 then
                local l = Instance.new("PointLight")
                l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = strip.Color, 40, 1.1, false, strip
                table.insert(self.lights, { part = strip, light = l, bright = 1.1, color = strip.Color })
            end
            if i < 4 then
                for k = 0, 3 do
                    local tone = r:NextNumber(0.75, 1.15)
                    box(s * 58.6, 7 + k * 14, z + 7.25, 0.8, 13.6, 13.4, C3(48 * tone, 54 * tone, 60 * tone), if r:NextNumber() > 0.8 then M.DiamondPlate else M.Metal)
                end
                if i % 2 == 0 then
                    for k = 0, 5 do box(s * 57.9, 40 + k * 0.95, z + 7.25, 0.6, 0.35, 9, PALE, M.Metal, A(0, 0, s * 0.5)) end -- louvres
                    box(s * 57.7, 42.4, z + 7.25, 0.3, 6.8, 10, BLACK)
                end
                bar(V(s * 55.6, 33 + (i % 3) * 5, z), V(s * 55.6, 33 + (i % 3) * 5 + 9, z + 14.5), 0.5, DARK) -- bracing
            end
        end
        for k, y in { 9, 10.3, 24, 25.6, 37 } do
            bar(V(s * (55.2 - (k % 2) * 0.8), y, -60), V(s * (55.2 - (k % 2) * 0.8), y, 60), if k == 3 then 1.4 else 0.75, if k == 1 then C3(120, 44, 34) elseif k == 3 then PALE elseif k == 5 then C3(52, 88, 98) else GREY, M.Metal, true)
        end
        box(s * 54.6, 28, 0, 1.8, 0.2, 120, DARK, M.DiamondPlate) -- cable tray
        for k = 0, 2 do bar(V(s * (54.1 + k * 0.5), 28.3, -60), V(s * (54.1 + k * 0.5), 28.3, 60), 0.28, if k == 1 then C3(30, 30, 32) else C3(120, 72, 28), M.SmoothPlastic, true) end
        -- galleries: decks, posts, two rails, stairs between them
        for g, y in { 13, 24.5 } do
            box(s * 48, y, 6, 9, 0.5, 92, C3(32, 34, 37), M.Metal)
            box(s * 43.6, y - 0.5, 6, 0.5, 1.2, 92, YELLOW:Lerp(RUST, 0.3))
            for i = -5, 5 do
                box(s * 43.6, y + 1.0, 6 + i * 9, 0.14, 1.6, 0.14, YELLOW)
                bar(V(s * 52.5, y - 5.5, 6 + i * 9), V(s * 45, y - 0.4, 6 + i * 9), 0.4, DARK)
            end
            bar(V(s * 43.6, y + 1.8, -40), V(s * 43.6, y + 1.8, 52), 0.16, YELLOW, M.Metal, true)
            bar(V(s * 43.6, y + 1.1, -40), V(s * 43.6, y + 1.1, 52), 0.1, YELLOW, M.Metal, true)
            for i = -1, 1 do -- working lamps under the deck: warm pools on the floor
                local p = box(s * 45.4, y - 0.5, 6 + i * 28, 2.4, 0.2, 0.7, C3(255, 196, 120), M.Neon)
                if g == 1 then
                    local l = Instance.new("PointLight")
                    l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = C3(255, 178, 96), 26, 1.5, false, p
                    table.insert(self.lights, { part = p, light = l, bright = 1.5, color = p.Color })
                end
            end
        end
        for k = 0, 13 do box(s * (41.5 - k * 0.02), 0.7 + k * 0.93, 34 - k * 1.3, 2.4, 0.16, 1.0, GREY, M.DiamondPlate) end
        bar(V(s * 40.2, 1.6, 35), V(s * 40.2, 14.6, 16.8), 0.14, YELLOW, M.Metal, true)
        -- lift: shaft and cage
        for _, dx in { -2, 2 } do for _, dz in { -2, 2 } do box(s * 40 + dx, 15, -32 + dz, 0.35, 30, 0.35, YELLOW:Lerp(DARK, 0.4)) end end
        for k = 1, 5 do bar(V(s * 40 - 2, k * 5.4, -34), V(s * 40 + 2, k * 5.4 + 3, -34), 0.18, DARK) end
    end
    -- the wall behind, with the control room looking at the machine
    for i = -3, 3 do
        local hole = if i > 1 then 44 else 0 -- the way to the next bay: HangarNext
        box(i * 16, 29 + hole / 2, 62 - (if i > 1 then 0.4 else 0), 15.6, 58 - hole, 1, C3(46 + (i % 2) * 7, 52 + (i % 2) * 7, 58 + (i % 2) * 7), M.Metal)
        box(i * 16 + 8, 29 + (if i == 2 then 22 else 0), 61, 0.9, if i == 2 then 14 else 58, 2.4, DARK)
        if i == 2 then continue end
        local strip = box(i * 16 + 8, 14, 59.7, 0.35, 16, 0.25, C3(150, 205, 235), M.Neon)
        strip.CastShadow = false
        if i % 2 ~= 0 then
            local l = Instance.new("PointLight")
            l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = strip.Color, 40, 1.0, false, strip
            table.insert(self.lights, { part = strip, light = l, bright = 1.0, color = strip.Color })
        end
    end
    box(0, 28, 56, 34, 10, 10, C3(44, 50, 56))
    box(0, 28.6, 50.8, 31, 5.4, 0.3, C3(120, 170, 190), M.Glass).Transparency = 0.45
    box(0, 28.4, 54.5, 30, 5, 0.3, C3(20, 32, 40))
    for i = -3, 3 do -- what the crew up there is looking at
        local p = box(i * 4.2, 28.5, 54.2, 3.4, 1.9, 0.12, if i % 3 == 0 then C3(255, 150, 60) else C3(70, 190, 215), M.Neon)
        p.CastShadow = false
        table.insert(self.screens, { part = p, base = p.Color, phase = i * 1.3 })
        box(i * 4.2, 26.0, 52.6, 3.2, 0.9, 1.4, DARK)
    end
    -- ---- roof: trusses, runway of the crane, ventilators ------------------------------------------------------------------------------------------
    for i = -3, 3 do
        local z = i * 18
        for _, s in { -1, 1 } do -- the one in the middle ends at the hatch
            local from = if i == 0 then 21.5 else 0
            bar(V(s * 57, 56, z), V(s * from, 56, z), 1.1, DARK)
            bar(V(s * 57, 51.5, z), V(s * from, 51.5, z), 0.9, DARK)
            if i == 0 then bar(V(s * from, 51.5, z), V(s * from, 58, z), 0.9, DARK) end
        end
        for k = -5, 4 do
            local x = k * 11.4
            if i == 0 and x > -30 and x < 20 then continue end
            bar(V(x, if k % 2 == 0 then 51.5 else 56, z), V(x + 11.4, if k % 2 == 0 then 56 else 51.5, z), 0.55, STEEL)
        end
    end
    local wide, deep = S.hatch.X, S.hatch.Z
    for _, s in { -1, 1 } do
        box(s * (wide + (59 - wide) / 2), 59, 0, 59 - wide, 1.4, 126, C3(30, 34, 38), M.Metal)
        box(0, 59, s * (deep + (63 - deep) / 2), wide * 2, 1.4, 63 - deep, C3(30, 34, 38), M.Metal)
        -- the frame of the hatch, its guide lamps, the rails the leaves run on
        box(0, 57.9, s * (deep + 0.6), wide * 2 + 2.4, 1.9, 1.2, YELLOW:Lerp(RUST, 0.3))
        box(s * (wide + 0.6), 57.9, 0, 1.2, 1.9, deep * 2, YELLOW:Lerp(RUST, 0.3))
        for _, g in { box(0, 58.4, s * (deep - 0.05), wide * 2 - 2, 0.3, 0.2, BLACK, M.Neon), box(s * (wide - 0.05), 58.4, 0, 0.2, 0.3, deep * 2 - 2, BLACK, M.Neon) } do
            g.CastShadow = false
            table.insert(self.guides, g)
        end
        box(0, 60, s * (deep + 1.4), wide * 4 + 4, 0.6, 0.7, PALE)
        for _, d in { -1, 1 } do box(d * (wide * 2 + 1.6), 60.6, s * (deep + 1.4), 2.2, 1.8, 2.2, DARK) end -- the drives
        -- seen from above: a wall round the edge, ventilators, lamps for the crews
        box(s * 58.6, 62.6, 0, 0.8, 6, 126, C3(44, 48, 53))
        box(0, 62.6, s * 62.6, 118, 6, 0.8, C3(44, 48, 53))
        for _, z in { -46, -30, 32, 48 } do box(s * 47, 61.4, z, 6, 3.4, 5, C3(74, 80, 84)) end
        for _, z in { -61, 61 } do
            bar(V(s * 57, 62, z), V(s * 57, 72, z), 0.4, DARK)
            box(s * 57, 72.2, z, 0.7, 0.7, 0.7, C3(255, 50, 40), M.Neon)
        end
    end
    for _, x in { -36, 36 } do box(x, 49.6, 0, 1.6, 1.8, 122, YELLOW:Lerp(RUST, 0.25)) end
    for _, x in { -24, 24 } do
        put("Part", V(1.2, 11, 11), F(x, 57.6, 18) * A(0, 0, math.pi / 2), BLACK, M.Metal, Enum.PartType.Cylinder)
    end
    -- lamps that a reason hangs there for: four banks over the machine, a cold wash from the gate, two at its feet
    lamp(V(-22, 50, -19), V(-1, 14, 0), C3(255, 244, 228), 2.8, 60, 58, true, 7)
    lamp(V(22, 50, -15), V(1, 14, 0), C3(255, 240, 220), 2.2, 60, 56, false, 7)
    lamp(V(-24, 49, 17), V(0, 20, 0), C3(170, 200, 255), 2.4, 60, 56, false, 6)
    lamp(V(24, 49, 17), V(0, 20, 0), C3(170, 200, 255), 2.4, 60, 56, false, 6)
    lamp(V(-17, 1.2, -13), V(0, 15, 0), C3(255, 176, 100), 1.5, 34, 58, false, 2.4)
    lamp(V(17, 1.2, -13), V(0, 15, 0), C3(255, 176, 100), 1.5, 34, 58, false, 2.4)

    -- ---- the frame that holds the machine: two towers behind it, braced, with the service risers ------------------------------------------------------
    for _, s in { -1, 1 } do
        for _, dx in { 0, 4 } do for _, dz in { 0, 4 } do box(s * (10 + dx), 17.5, 8.5 + dz, 0.6, 35, 0.6, YELLOW:Lerp(RUST, 0.45)) end end
        for k = 0, 6 do
            local y = 1.5 + k * 5
            bar(V(s * 10, y, 8.5), V(s * 14, y + 5, 8.5), 0.3, DARK)
            bar(V(s * 10, y + 5, 12.5), V(s * 14, y, 12.5), 0.3, DARK)
            box(s * 12, y, 10.5, 4.6, 0.25, 4.6, DARK, M.DiamondPlate)
        end
        box(s * 12, 0.8, 10.5, 6, 1.6, 6, C3(60, 62, 64), M.Concrete)
        for k = 0, 2 do bar(V(s * (14.9 + k * 0.5), 0.5, 11), V(s * (14.9 + k * 0.5), 34, 11), 0.4, if k == 0 then C3(130, 50, 36) elseif k == 1 then PALE else C3(56, 92, 104), M.Metal, true) end
    end
    box(0, 35, 10.5, 30, 1.6, 2.2, YELLOW:Lerp(RUST, 0.45))
    box(0, 30, 11.6, 24, 1.0, 1.4, DARK)

    -- ---- things people left standing: carts, crates, drums, reels, generators ------------------------------------------------------------------------
    for i, p in { { -30, -24 }, { 33, -12 }, { 37, 14 }, { -38, 8 } } do
        local x, z = p[1], p[2]
        local t = A(0, i * 1.1, 0)
        put("Part", V(2.6, 0.2, 1.3), F(x, 1.0, z) * t, C3(150, 40, 32), M.Metal)
        put("Part", V(2.6, 0.2, 1.3), F(x, 0.45, z) * t, C3(120, 34, 30), M.Metal)
        put("Part", V(2.2, 0.3, 0.9), F(x, 1.25, z) * t, GREY, M.Metal)
        for k = 1, 2 do put("Part", V(1.5, 1.5, 1.5) * r:NextNumber(0.8, 1.5), F(x + 4 + k * 0.4, k * 1.3 - 0.4, z + 2 + k * 0.5) * A(0, k * 0.5 + i, 0), if k == 1 then C3(74, 82, 62) else C3(86, 78, 60), M.Metal) end
        for k = 0, 2 do put("Part", V(1.5, 0.95, 0.95), F(x - 3 + k * 1.05, 0.75, z + 3) * A(0, 0, math.pi / 2), if (k + i) % 3 == 0 then C3(150, 60, 30) else C3(44, 72, 92), M.Metal, Enum.PartType.Cylinder) end
    end
    for _, s in { -1, 1 } do -- power units beside the feet
        box(s * 21, 1.5, 15, 4.6, 3, 7, C3(84, 92, 82))
        box(s * 18.6, 1.7, 15, 0.2, 1.8, 5.4, BLACK)
        for k = 0, 3 do box(s * 18.55, 2.3, 13 + k * 1.2, 0.12, 0.3, 0.5, if k == 0 then C3(255, 80, 50) else C3(80, 230, 140), M.Neon) end
        put("Part", V(0.8, 2.6, 2.6), F(s * 21, 3.4, 17) * A(0, 0, math.pi / 2), C3(30, 30, 32), M.SmoothPlastic, Enum.PartType.Cylinder)
    end

    -- ---- what moves -------------------------------------------------------------------------------------------------------------------------------------
    local function mover(name: string, list: { { any } }): any
        local g = { name = name, parts = {}, cf = nil :: CFrame? }
        for _, b in list do
            local p = put("Part", b[1], FAR, b[3], b[4] or M.Metal, b[5])
            table.insert(g.parts, { p, b[2] })
        end
        self.movers[name] = g
        return g
    end
    self.mover = mover
    for _, s in { "L", "R" } do
        local k = if s == "L" then -1 else 1
        local inner, outer = {}, {}
        for i = 0, 5 do -- the leaves are frames with plates, ribs and a row of bolts at the seam
            table.insert(inner, { V(23.6, 7.4, 1.1), F(k * 12, 4 + i * 7.9, 0), C3(66 + (i % 2) * 8, 72 + (i % 2) * 8, 78 + (i % 2) * 8) })
            table.insert(inner, { V(24, 0.6, 1.9), F(k * 12, 8 + i * 7.9, 0), DARK })
            table.insert(inner, { V(1.2, 1.2, 2.2), F(k * 0.9, 4 + i * 7.9, 0), YELLOW })
            table.insert(outer, { V(24, 7.6, 1.8), F(k * 12.2, 4 + i * 7.9, 0), C3(48, 52, 57), if i % 3 == 1 then M.DiamondPlate else M.Metal })
        end
        table.insert(inner, { V(0.8, 48, 2), F(k * 6, 24, 0.2), DARK })
        table.insert(inner, { V(0.8, 48, 2), F(k * 17, 24, 0.2), DARK })
        for i = 0, 3 do table.insert(outer, { V(24, 0.9, 0.7), F(k * 12.2, 9 + i * 10, 1.1) * A(0, 0, k * 0.35), YELLOW:Lerp(BLACK, 0.2) }) end
        mover("Inner" .. s, inner)
        mover("Outer" .. s, outer)
        -- the arm that holds the shoulder: beam, elbow, pad
        mover("Clamp" .. s, {
            { V(1.6, 1.8, 7), F(0, 0, 3.5), YELLOW:Lerp(RUST, 0.25) }, { V(2.4, 2.6, 1.6), F(0, 0, 7), DARK }, { V(3, 2.4, 0.9), F(0, 0, -0.2), C3(40, 42, 44), M.Rubber },
            { V(0.6, 0.6, 5.4), F(0.9, 1.1, 3.6), PALE }, { V(0.6, 0.6, 5.4), F(-0.9, 1.1, 3.6), PALE }, { V(0.5, 3.4, 0.5), F(1.3, -0.4, 0.2), PALE }, { V(0.5, 3.4, 0.5), F(-1.3, -0.4, 0.2), PALE },
        })
        mover("FootLock" .. s, { { V(1.4, 2.2, 6), F(k * 1.2, 1.1, 0), YELLOW:Lerp(RUST, 0.3) }, { V(2.2, 0.9, 1.4), F(0, 1.9, -1.6), DARK }, { V(2.2, 0.9, 1.4), F(0, 1.9, 1.6), DARK }, { V(3.2, 0.5, 0.5), F(k * 3, 1.2, 0), PALE } })
        mover("Lift" .. s, { { V(4, 0.3, 4), F(0, 0, 0), GREY, M.DiamondPlate }, { V(4, 0.14, 0.14), F(0, 1.7, -2), YELLOW }, { V(0.14, 0.14, 4), F(2, 1.7, 0), YELLOW }, { V(0.14, 0.14, 4), F(-2, 1.7, 0), YELLOW }, { V(4, 0.3, 4), F(0, 4, 0), DARK } })
        -- forklift: body, cabin posts, mast, forks, load
        mover("Fork" .. s, {
            { V(2.2, 1.3, 3.4), F(0, 1.0, 0.4), YELLOW }, { V(2.0, 0.9, 1.0), F(0, 1.7, 1.9), DARK }, { V(1.9, 0.12, 1.9), F(0, 3.4, 0.2), DARK }, { V(0.14, 1.8, 0.14), F(0.9, 2.5, -0.7), DARK }, { V(0.14, 1.8, 0.14), F(-0.9, 2.5, -0.7), DARK },
            { V(0.2, 3.6, 0.25), F(0.6, 2, -1.6), STEEL }, { V(0.2, 3.6, 0.25), F(-0.6, 2, -1.6), STEEL }, { V(0.3, 0.12, 2.2), F(0.5, 0.5, -2.7), PALE }, { V(0.3, 0.12, 2.2), F(-0.5, 0.5, -2.7), PALE }, { V(1.8, 1.5, 1.8), F(0, 1.3, -2.8), if s == "L" then C3(84, 92, 70) else C3(120, 66, 40) },
            { V(2.4, 0.9, 0.9), F(0, 0.45, -0.9), BLACK, M.Rubber, Enum.PartType.Cylinder }, { V(2.4, 0.9, 0.9), F(0, 0.45, 1.6), BLACK, M.Rubber, Enum.PartType.Cylinder }, { V(0.5, 0.3, 0.3), F(0, 3.6, 0.2), C3(255, 160, 40), M.Neon },
        })
        mover("Mast" .. s, { { V(1, 1.7, 1.7), F(), YELLOW:Lerp(RUST, 0.3) } }) -- the arm rides up and down on it
        box(k * 16, 0.3, -11, 4, 0.6, 4, DARK)
        for _, part in { "Base", "Upper", "Fore", "Tool" } do -- a machine arm: turret, two links, the head with its burner
            mover("Arm" .. s .. part, if part == "Base" then { { V(2.4, 1.6, 2.4), F(0, 0, 0), DARK }, { V(1.5, 1.8, 1.5), F(0, 1.4, 0), YELLOW } }
                elseif part == "Upper" then { { V(1.0, 1.0, 1), F(0, 0, -0.5), YELLOW }, { V(0.4, 0.4, 0.8), F(0, 0.75, -0.45), PALE } }
                elseif part == "Fore" then { { V(0.75, 0.75, 1), F(0, 0, -0.5), YELLOW:Lerp(PALE, 0.2) }, { V(0.3, 0.3, 0.7), F(0, 0.55, -0.4), C3(30, 30, 32) } }
                else { { V(0.7, 0.7, 0.9), F(0, 0, 0), DARK }, { V(0.28, 0.28, 1.1), F(0, 0, -0.8), PALE }, { V(0.5, 0.12, 0.12), F(0, 0.42, -0.4), C3(90, 220, 255), M.Neon } })
        end
    end
    -- the two leaves of the roof. They lie over the hole and run outwards on top of the roof.
    for _, s in { "L", "R" } do
        local k = if s == "L" then -1 else 1
        local list = { { V(1, 1.5, deep * 2 + 1), F(k * 0.55, 60.6, 0), YELLOW:Lerp(RUST, 0.2) }, { V(1, 1.5, deep * 2 + 1), F(k * (wide - 0.1), 60.6, 0), DARK } }
        for i = -1, 1 do table.insert(list, { V(wide - 0.4, 0.5, deep * 2 / 3 - 0.2), F(k * wide / 2, 61.2, i * deep * 2 / 3), C3(62 + (i % 2) * 8, 68 + (i % 2) * 8, 74 + (i % 2) * 8) }) end
        for i = -2, 2 do table.insert(list, { V(wide - 1, 1.1, 0.6), F(k * wide / 2, 60.4, i * deep / 2.05), DARK }) end
        for i = -1, 1, 2 do
            table.insert(list, { V(wide - 1, 0.12, 0.7), F(k * wide / 2, 61.5, i * (deep - 1)), YELLOW:Lerp(BLACK, 0.15) })
            table.insert(list, { V(0.5, 0.5, 0.5), F(k * 1.2, 61.7, i * (deep - 1)), C3(255, 120, 40), M.Neon })
        end
        mover("Roof" .. s, list)
    end
    -- what comes in through the hole: a cold light on the machine and the air it stands in
    local high = put("Part", V(1, 1, 1), F(0, 63.5, -3), BLACK, M.Metal)
    high.Transparency, high.CastShadow = 1, false
    local shaft = Instance.new("SpotLight")
    shaft.Face, shaft.Color, shaft.Range, shaft.Angle, shaft.Brightness, shaft.Shadows, shaft.Parent = Enum.NormalId.Bottom, C3(196, 216, 255), 60, 44, 0, true, high
    local ends = {}
    for i, y in { -4, -58 } do
        ends[i] = Instance.new("Attachment")
        ends[i].Position, ends[i].Parent = V(0, y, 2), high
    end
    local haze = Instance.new("Beam")
    haze.Attachment0, haze.Attachment1, haze.Width0, haze.Width1, haze.FaceCamera, haze.Segments = ends[1], ends[2], 30, 36, true, 1
    haze.Color, haze.LightEmission, haze.LightInfluence, haze.Transparency, haze.Enabled, haze.Parent = ColorSequence.new(C3(176, 200, 240)), 1, 0, NumberSequence.new(1), false, high
    self.shaft, self.haze, self.tops = shaft, haze, {}
    for i, p in { { -34, -34 }, { 34, -34 }, { 34, 34 } } do -- floods on the roof: the crews have to see what they lift
        local from = V(p[1], 63.5, p[2])
        local b = put("Part", V(3, 0.5, 1.6), CFrame.lookAt(from, V(0, 82, 0)) * A(-math.pi / 2, 0, 0), C3(255, 236, 206), M.Neon)
        b.CastShadow = false
        box(p[1], 61.6, p[2], 0.6, 3.6, 0.6, DARK)
        local l = Instance.new("SpotLight")
        l.Face, l.Color, l.Range, l.Angle, l.Brightness, l.Shadows, l.Parent = Enum.NormalId.Top, if i == 3 then C3(150, 190, 255) else C3(255, 232, 200), 60, 80, 0, false, b
        table.insert(self.tops, l)
        local near = Instance.new("PointLight")
        near.Color, near.Range, near.Brightness, near.Shadows, near.Parent = l.Color, 46, 0, false, b
        table.insert(self.tops, near)
    end
    -- the low platform under its feet: it goes down into the floor before the machine walks
    mover("Plinth", { { V(15, 0.5, 11), F(0, 0.25, -0.4), C3(44, 47, 51), M.Metal }, { V(15.4, 0.34, 0.5), F(0, 0.2, -6.0), YELLOW:Lerp(BLACK, 0.15) }, { V(15.4, 0.34, 0.5), F(0, 0.2, 5.2), YELLOW:Lerp(BLACK, 0.15) }, { V(0.5, 0.34, 11), F(-7.5, 0.2, -0.4), YELLOW:Lerp(BLACK, 0.15) }, { V(0.5, 0.34, 11), F(7.5, 0.2, -0.4), YELLOW:Lerp(BLACK, 0.15) }, { V(0.3, 0.06, 10.8), F(0, 0.5, -0.4), BLACK } })
    mover("Sled", { { V(20, 0.7, 13), F(0, 0.35, 0), DARK, M.DiamondPlate }, { V(20.4, 0.4, 0.8), F(0, 0.4, -6.4), YELLOW }, { V(20.4, 0.4, 0.8), F(0, 0.4, 6.4), YELLOW }, { V(1.2, 0.9, 12), F(-9.6, 0.5, 0), YELLOW:Lerp(RUST, 0.4) }, { V(1.2, 0.9, 12), F(9.6, 0.5, 0), YELLOW:Lerp(RUST, 0.4) } })
    for i = 1, 4 do -- hanging work platforms: a deck, two rails, a tool box, two ropes
        mover("Cradle" .. i, {
            { V(4.6, 0.22, 1.5), F(0, 0, 0), C3(32, 34, 37), M.Metal }, { V(4.6, 0.12, 0.12), F(0, 1.05, 0.72), YELLOW }, { V(4.6, 0.1, 0.1), F(0, 0.6, 0.72), YELLOW }, { V(4.6, 0.12, 0.12), F(0, 0.6, -0.72), YELLOW },
            { V(0.12, 1.1, 1.5), F(2.25, 0.55, 0), YELLOW }, { V(0.12, 1.1, 1.5), F(-2.25, 0.55, 0), YELLOW }, { V(0.7, 0.45, 0.45), F(1.6, 0.34, 0.4), C3(150, 40, 32) }, { V(4.9, 0.3, 0.3), F(0, 1.35, 0), DARK },
        })
        for k = 1, 2 do mover(`Rope{i}{k}`, { { V(1, 0.09, 0.09), F(0, 0, 0), C3(26, 26, 28), M.Metal, Enum.PartType.Cylinder } }) end
    end
    mover("Bridge", { { V(72, 2, 1.4), F(0, 0, -2), YELLOW:Lerp(RUST, 0.15) }, { V(72, 2, 1.4), F(0, 0, 2), YELLOW:Lerp(RUST, 0.15) }, { V(2.4, 1.4, 6.4), F(-36, -0.5, 0), DARK }, { V(2.4, 1.4, 6.4), F(36, -0.5, 0), DARK } })
    mover("Trolley", { { V(4, 1.5, 5), F(0, 0.6, 0), DARK }, { V(3, 1.1, 1.1), F(0, 1.7, 0), GREY, M.Metal, Enum.PartType.Cylinder }, { V(0.5, 0.5, 0.5), F(1.6, -0.3, 2), C3(255, 120, 40), M.Neon } })
    for i = 1, 2 do mover("Sling" .. i, { { V(1, 0.16, 0.16), F(0, 0, 0), C3(34, 34, 36), M.Metal, Enum.PartType.Cylinder } }) end
    mover("Hook", { { V(1.5, 1.1, 0.9), F(0, 0.9, 0), YELLOW }, { V(0.5, 0.9, 0.4), F(0, 0, 0), DARK }, { V(3.4, 0.35, 0.35), F(0, -0.6, 0), DARK } })
    for k = 1, 2 do mover("Fall" .. k, { { V(1, 0.12, 0.12), F(0, 0, 0), C3(26, 26, 28), M.Metal, Enum.PartType.Cylinder } }) end
    for i, x in { -24, 24 } do
        local blades = {}
        for k = 0, 4 do table.insert(blades, { V(1.1, 0.12, 4.6), A(0, k * math.pi * 2 / 5, 0) * F(0, 0, -2.6) * A(0, 0, 0.4), GREY }) end
        mover("Fan" .. i, blades)
    end
    -- hoses hang between two points: a few straight pieces each
    for i = 1, 4 do
        local list = {}
        for k = 1, 7 do table.insert(list, { V(1, if i < 3 then 0.42 else 0.26, if i < 3 then 0.42 else 0.26), F(), if i % 2 == 1 then C3(28, 28, 30) else C3(122, 62, 30), M.SmoothPlastic, Enum.PartType.Cylinder }) end
        mover("Hose" .. i, list)
        self.hoses[i] = { a = V(0, 0, 0), b = V(0, 0, 0), slack = 2 }
    end
    for i, p in { { -44, 36, -40 }, { 44, 36, -40 }, { -27, 50.6, S.gate + 3 }, { 27, 50.6, S.gate + 3 } } do
        local b = box(p[1], p[2], p[3], 1.1, 1.1, 1.1, C3(120, 60, 16), M.Neon)
        local l = Instance.new("PointLight")
        l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = C3(255, 120, 30), 30, 0, false, b
        self.beacons[i] = { part = b, light = l, phase = i * 1.4 }
    end
    -- the frame of the gate and what stands outside it: an apron under rain light, far lamps, the dark
    group = root
    for _, s in { -1, 1 } do box(s * 41, 29, S.gate, 34, 58, 2.6, C3(52, 57, 62)) box(s * 25.4, 26, S.gate + 1.6, 2.4, 52, 2.4, YELLOW:Lerp(RUST, 0.4)) end
    box(0, 54, S.gate, 54, 9, 2.8, C3(52, 57, 62))
    box(0, -1.4, S.gate - 42, 120, 2.8, 82, C3(48, 51, 54), M.Concrete)
    for i = 1, 5 do
        for _, s in { -1, 1 } do
            local p = box(s * 20, 0.3, S.gate - 4 - i * 13, 0.8, 0.5, 0.8, C3(120, 210, 255), M.Neon)
            p.CastShadow = false
        end
    end
    local wash = box(0, 34, S.gate - 60, 40, 0.5, 6, C3(120, 160, 210), M.Neon)
    -- the flood lamp that the crew hangs next to whatever it is working on
    mover("Flood", { { V(1.5, 1, 0.7), F(0, 0, 0.4), YELLOW:Lerp(BLACK, 0.3) }, { V(1.3, 0.8, 0.12), F(), C3(255, 244, 222), M.Neon }, { V(0.16, 3, 0.16), F(0, -1.9, 0.5), DARK } })
    local flood = Instance.new("SpotLight")
    flood.Color, flood.Range, flood.Angle, flood.Brightness, flood.Shadows, flood.Face = C3(255, 236, 206), 30, 84, 0, false, Enum.NormalId.Front
    flood.Parent = self.movers.Flood.parts[2][1]
    self.flood = flood
    local cold = Instance.new("SpotLight")
    cold.Face, cold.Color, cold.Brightness, cold.Range, cold.Angle, cold.Shadows = Enum.NormalId.Back, C3(150, 190, 240), 0, 60, 100, false
    cold.Parent = wash
    self.cold = cold

    -- steam and sparks from a fixed set of places that are moved to where they are needed
    local function jet(texture: string, color: Color3, a: number, b: number, life: number, speed: number, spread: number, fall: number, light: number, clear: number): (BasePart, ParticleEmitter)
        local p = put("Part", V(0.6, 0.6, 0.6), FAR, BLACK, M.Metal)
        p.Transparency, p.CastShadow = 1, false
        local e = Instance.new("ParticleEmitter")
        e.Texture, e.Color, e.LightEmission, e.Enabled, e.EmissionDirection = texture, ColorSequence.new(color), light, false, Enum.NormalId.Front
        e.Size, e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }), NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(1, 1) })
        e.Lifetime, e.Speed, e.SpreadAngle, e.Acceleration, e.Drag = NumberRange.new(life * 0.6, life), NumberRange.new(speed * 0.6, speed), Vector2.new(spread, spread), V(0, fall, 0), 1.2
        e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-40, 40)
        e.Parent = p
        return p, e
    end
    for i = 1, 14 do
        if i <= 8 then
        local p, e = jet("rbxasset://textures/particles/smoke_main.dds", C3(196, 206, 212), 0.8, 5, 1.7, 9, 14, 3, 0.15, 0.72)
        self.steam[i] = { part = p, jet = e, off = 0 }
        end
        local q, f = jet("rbxasset://textures/particles/sparkles_main.dds", C3(255, 208, 130), 0.22, 0.05, 0.75, 15, 34, -42, 1, 0)
        local l = Instance.new("PointLight")
        l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = C3(190, 224, 255), 11, 0, false, q
        self.sparks[i] = { part = q, jet = f, light = l, on = 0 }
    end
    for i = 1, 6 do self.steam[i].home = ({ F(-15.5, 0.4, 4), F(15.5, 0.4, -6), F(-54, 12, -20), F(54, 12, 14), F(-9, 0.5, 14), F(9, 0.5, 14) })[i] * A(math.pi / 2, 0, 0) end
    self:roof_(0, false)
    root.Parent = parent
    return self
end

-- Place a mover. cf is in the local frame of the bay.
function S:put(name: string, cf: CFrame)
    local g = self.movers[name]
    if g and g.cf ~= cf then
        g.cf = cf
        local at = self.home * cf
        for _, p in g.parts do
            table.insert(self.from, p[1])
            table.insert(self.to, at * p[2])
        end
    end
end
-- open: 0..1 of the two leaves. ready: the way is free, the guide lamps say so.
function S:roof_(open: number, ready: boolean)
    if self.open == open and self.free == ready then return end
    self.open, self.free = open, ready
    for i, s in { "L", "R" } do self:put("Roof" .. s, F((if i == 1 then -1 else 1) * (S.hatch.X + 0.6) * open, 0, 0)) end
    self.shaft.Brightness = 9 * open
    for i, l in self.tops do l.Brightness = (if i % 2 == 0 then 1.6 else 6) * open end
    self.haze.Enabled = open > 0.02
    self.haze.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - 0.13 * open), NumberSequenceKeypoint.new(0.6, 1 - 0.07 * open), NumberSequenceKeypoint.new(1, 1) })
    local c = if ready then C3(90, 255, 160) elseif open > 0 then C3(255, 150, 50) else C3(46, 40, 34)
    for _, g in self.guides do g.Color = c end
end
-- A rope or a link between two points; the mover is one piece of length 1 along X (or Z when long is given).
function S:rope(name: string, a: Vector3, b: Vector3, r: number)
    local g = self.movers[name]
    local d = b - a
    if not g or d.Magnitude < 0.05 then return end
    local cf = CFrame.lookAt((a + b) / 2, b, if math.abs(d.Unit.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0)) * A(0, math.pi / 2, 0)
    local p = g.parts[1][1]
    if math.abs(p.Size.X - d.Magnitude) > 0.02 then p.Size = V(d.Magnitude, r, r) end
    self:put(name, cf)
end
function S:hose(i: number, a: Vector3, b: Vector3, slack: number)
    local h, g = self.hoses[i], self.movers["Hose" .. i]
    if (h.a - a).Magnitude < 0.02 and (h.b - b).Magnitude < 0.02 and h.slack == slack then return end
    h.a, h.b, h.slack = a, b, slack
    local n = #g.parts
    local function at(k: number): Vector3
        local u = k / n
        local p = a:Lerp(b, u) - V(0, slack * 4 * u * (1 - u), 0)
        return V(p.X, math.max(0.2, p.Y), p.Z)
    end
    for k, p in g.parts do
        local p0, p1 = at(k - 1), at(k)
        local long = (p1 - p0).Magnitude + 0.12
        if math.abs(p[1].Size.X - long) > 0.03 then p[1].Size = V(long, p[1].Size.Y, p[1].Size.Z) end
        table.insert(self.from, p[1])
        table.insert(self.to, self.home * (CFrame.lookAt((p0 + p1) / 2, p1 + V(0, 1e-3, 0)) * A(0, math.pi / 2, 0)))
    end
end
-- A machine arm on a turret at `base`, its burner at `tip` looking along `way`: two links and an elbow that stays on the upper side.
function S:arm(side: string, base: Vector3, tip: Vector3, way: Vector3)
    local a, b = 8.2, 7.4
    local root = base + V(0, 2.2, 0)
    local wrist = tip - way.Unit * 1.5
    local line = wrist - root
    local d = math.clamp(line.Magnitude, 1.5, (a + b) * 0.995)
    local dir = line.Unit
    wrist = root + dir * d
    local up = V(0, 1, 0) - dir * dir.Y
    up = if up.Magnitude > 0.05 then up.Unit else V(0, 0, 1)
    local along = (a * a - b * b + d * d) / (2 * d)
    local elbow = root + dir * along + up * math.sqrt(math.max(0, a * a - along * along))
    self:put("Arm" .. side .. "Base", CFrame.lookAt(base, base + V(line.X, 0, line.Z + 1e-3)))
    for name, link in { Upper = { root, elbow, 1.1 }, Fore = { elbow, wrist, 0.75 } } :: { [string]: any } do
        local g = self.movers["Arm" .. side .. name]
        local long = (link[2] - link[1]).Magnitude
        local p = g.parts[1]
        if math.abs(p[1].Size.Z - long) > 0.05 then
            p[1].Size = V(link[3], link[3], long)
            p[2] = F(0, 0, -long / 2)
            g.parts[2][1].Size, g.parts[2][2] = V(0.35, 0.35, long * 0.7), F(0, link[3] * 0.75, -long * 0.45)
        end
        self:put("Arm" .. side .. name, CFrame.lookAt(link[1], link[2], up + V(0, 0.01, 0)))
    end
    self:put("Arm" .. side .. "Tool", CFrame.lookAt(tip - way.Unit * 1.3, tip))
end
-- i: one of eight burners. on: 0..1
function S:spark(i: number, at: CFrame?, on: number)
    local s = self.sparks[i]
    s.on = on
    if at then s.part.CFrame = self.home * at end
end
function S:puff(i: number, at: CFrame, many: number)
    local s = self.steam[i]
    s.part.CFrame = self.home * at
    s.jet:Emit(many)
end
-- A handful of sparks at once, where metal meets the floor.
function S:burst(i: number, at: CFrame, many: number)
    local s = self.sparks[i]
    if s.on > 0.02 then return end -- it is burning somewhere else
    s.part.CFrame = self.home * at
    s.jet:Emit(many)
end
-- power: 0..1 of the main lamps. alarm: 0..1. less: reduced effects.
function S:step(dt: number, power: number, alarm: number, less: boolean)
    self.clock += dt
    local t = self.clock
    for _, l in self.lights do
        local b = l.bright * power
        if math.abs(l.light.Brightness - b) > 0.02 then
            l.light.Brightness = b
            l.part.Color = l.color:Lerp(BLACK, 1 - math.clamp(0.15 + power, 0, 1))
        end
    end
    for _, b in self.beacons do
        local k = alarm * (0.5 + 0.5 * math.sin(t * 6 + b.phase)) ^ 3
        b.light.Brightness = 5 * k
        b.part.Color = C3(110, 52, 14):Lerp(C3(255, 150, 60), k)
    end
    for _, s in self.screens do -- the pictures up there change now and then, not in a rhythm of one
        s.part.Color = s.base:Lerp(BLACK, 0.25 + 0.2 * math.noise(t * 0.7, s.phase))
    end
    for _, s in self.sparks do
        local on = s.on > 0.02
        s.jet.Enabled = on
        s.jet.Rate = if less then 14 else 44 * s.on
        s.light.Brightness = if on and not less then 3.2 * s.on * (0.45 + 0.55 * math.random()) else 0
    end
    for i, s in self.steam do
        if s.home and not less then
            s.off -= dt
            if s.off <= 0 then
                s.off = 3 + 7 * math.random()
                s.part.CFrame = self.home * s.home
                s.jet:Emit(7 + i % 3 * 3)
            end
        end
    end
    self.cold.Brightness = 7 * self.gate
    self:put("Fan1", F(-24, 57, 18) * A(0, t * 1.1, 0))
    self:put("Fan2", F(24, 57, 18) * A(0, -t * 0.9, 0))
    if #self.from > 0 then
        workspace:BulkMoveTo(self.from, self.to, Enum.BulkMoveMode.FireCFrameChanged)
        table.clear(self.from)
        table.clear(self.to)
    end
end
function S:Destroy()
    self.root:Destroy()
end
return S
