--!strict
-- Hangar V5: what makes the hall a place of work and not a box. A store of parts under the left gallery, a spare forearm on its stand, a reactor core on the
-- test bench, a cannon module and a rack of blade links waiting to be fitted, desks, gas bottles, screens against the glare of welding, cables on the floor.
-- Built once with the makers of HangarSet, nothing in here moves.
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M, CYL = Enum.Material, Enum.PartType.Cylinder
local STEEL, DARK, PALE, YELLOW, RUST, BLACK = C3(70, 78, 86), C3(34, 38, 43), C3(120, 126, 130), C3(176, 128, 34), C3(104, 58, 40), C3(18, 20, 22)
local D = {}
-- places the repair takes its spare parts from (bay frame)
D.store = { arm = V(31, 9.5, 33), core = V(-30, 5.2, 36), cannon = V(29, 2.6, 21), blade = V(-29.5, 3.2, 20), plates = V(-32, 3, 26) }

function D.build(set: any)
    local mk = set.make
    local put, box, bar = mk.put, mk.box, mk.bar
    local r = Random.new(23)
    local function cyl(x: number, y: number, z: number, long: number, wide: number, color: Color3, turn: CFrame?, mat: Enum.Material?): BasePart
        return put("Part", V(long, wide, wide), F(x, y, z) * (turn or F()), color, mat or M.Metal, CYL)
    end
    local UP, ALONG = A(0, 0, math.pi / 2), A(0, math.pi / 2, 0)
    -- ---- the store: racks under the left gallery and boxes nobody has sorted for years
    for i = 0, 6 do
        local z = -34 + i * 11.5
        for _, dz in { 0, 8.6 } do for _, dx in { 0, 3.2 } do box(-53 + dx, 5.4, z + dz, 0.28, 10.8, 0.28, C3(160, 74, 32)) end end
        for k = 0, 2 do
            local y = 0.9 + k * 3.7
            box(-51.4, y, z + 4.3, 3.6, 0.22, 9, STEEL)
            local at = z + 0.6
            while at < z + 7.6 do
                local w, h = r:NextNumber(0.9, 2.1), r:NextNumber(0.7, 2.3)
                local tone = r:NextInteger(1, 5)
                local color = if tone == 1 then C3(74, 82, 62) elseif tone == 2 then C3(122, 72, 34) elseif tone == 3 then C3(58, 76, 96) elseif tone == 4 then C3(132, 130, 122) else C3(48, 52, 58)
                if tone == 5 then cyl(-51.4, y + 0.1 + w / 2, at + w / 2, 2.4, w, color) else box(-51.4 + r:NextNumber(-0.3, 0.3), y + 0.11 + h / 2, at + w / 2, r:NextNumber(1.6, 2.8), h, w, color, M.Metal) end
                at += w + r:NextNumber(0.15, 0.9)
            end
        end
    end
    for i = 0, 5 do -- bottles in their cage, chained
        for k = 0, 1 do cyl(52.5 - k * 0.75, 1.5, -30 + i * 0.8, 2.8, 0.66, if (i + k) % 3 == 0 then C3(150, 48, 36) elseif (i + k) % 3 == 1 then C3(52, 104, 72) else PALE, UP) end
    end
    bar(V(51.2, 1.9, -30.6), V(51.2, 1.9, -25.4), 0.08, STEEL, M.Metal)
    -- ---- a spare forearm on its stand: rings, pistons, the open wrist with its cables
    local x, y, z = D.store.arm.X, D.store.arm.Y, D.store.arm.Z
    for _, s in { -1, 1 } do
        box(x + s * 2.6, y / 2 - 1, z, 0.6, y - 1.6, 0.6, YELLOW:Lerp(RUST, 0.3))
        box(x + s * 2.6, 0.3, z, 1.2, 0.6, 5.4, DARK)
        bar(V(x + s * 2.6, 0.4, z - 2.4), V(x + s * 2.6, y - 2.6, z), 0.3, DARK)
        bar(V(x + s * 2.6, 0.4, z + 2.4), V(x + s * 2.6, y - 2.6, z), 0.3, DARK)
    end
    box(x, y - 1.9, z, 6, 0.5, 1.2, YELLOW:Lerp(RUST, 0.3))
    cyl(x, y + 1.6, z, 2.1, 2.7, C3(52, 60, 70), UP)
    cyl(x, y - 0.6, z, 2.6, 3.0, C3(44, 60, 78), UP)
    cyl(x, y - 3.2, z, 2.8, 2.6, C3(44, 60, 78), UP)
    cyl(x, y - 5.0, z, 1.0, 2.1, STEEL, UP)
    cyl(x, y + 2.9, z, 0.7, 1.7, PALE, UP)
    for k = 0, 5 do
        local a = k * math.pi / 3
        cyl(x + math.sin(a) * 1.35, y + 1.4, z + math.cos(a) * 1.35, 3.4, 0.34, PALE, UP)
        cyl(x + math.sin(a) * 0.55, y - 6, z + math.cos(a) * 0.55, 1.6 + (k % 3) * 0.5, 0.16, if k % 2 == 0 then C3(160, 70, 34) else BLACK, A(math.cos(a) * 0.2, 0, math.pi / 2 + math.sin(a) * 0.2), M.Rubber)
    end
    for k = 0, 2 do box(x - 1.3 + k * 1.3, y - 1.9, z - 1.45, 0.9, 3.2, 0.35, C3(58, 78, 98), M.Metal, A(0.05, 0, 0)) end
    for _, s in { -1, 1 } do bar(V(x + s * 0.9, y + 3.3, z), V(x + s * 0.2, 49, z), 0.14, BLACK) end
    -- ---- a reactor core on the test bench: it runs
    x, y, z = D.store.core.X, D.store.core.Y, D.store.core.Z
    box(x, 1.1, z, 7, 2.2, 5.4, DARK)
    box(x, 2.3, z, 7.4, 0.25, 5.8, YELLOW:Lerp(RUST, 0.3))
    cyl(x, y, z, 2.2, 5.2, C3(46, 50, 56), ALONG)
    cyl(x, y, z - 1.12, 0.3, 4.4, STEEL, ALONG)
    cyl(x, y, z - 1.2, 0.3, 3.5, BLACK, ALONG)
    for k = 0, 8 do box(x, y, z - 1.36, 0.34, 3.2, 0.16, C3(96, 100, 104), M.Metal, A(0, 0, k * math.pi / 9)) end
    local core = cyl(x, y, z - 1.3, 0.3, 2.6, C3(255, 112, 36), ALONG, M.Neon)
    cyl(x, y, z - 1.44, 0.2, 0.9, DARK, ALONG)
    for k = 0, 7 do
        local a = k * math.pi / 4
        cyl(x + math.sin(a) * 2.35, y + math.cos(a) * 2.35, z, 2.8, 0.42, if k % 2 == 0 then PALE else C3(130, 70, 36), ALONG)
    end
    for _, s in { -1, 1 } do
        bar(V(x + s * 3.3, 2.4, z), V(x + s * 2.0, y - 1.6, z), 0.6, DARK)
        for k = 0, 2 do bar(V(x + s * 3.2, 1.2 + k * 0.4, z + 2.4), V(x + s * (7 + k), 0.2, z + 6 + k), 0.24, if k == 1 then C3(150, 62, 34) else BLACK, M.Rubber, true) end
    end
    local glow = Instance.new("PointLight")
    glow.Color, glow.Range, glow.Brightness, glow.Shadows, glow.Parent = C3(255, 120, 44), 24, 2.2, false, core
    table.insert(set.lights, { part = core, light = glow, bright = 2.2, color = core.Color })
    -- ---- the cannon module on its trolley, the links of a blade in their rack
    x, y, z = D.store.cannon.X, D.store.cannon.Y, D.store.cannon.Z
    box(x, 0.9, z, 3.2, 0.4, 6, C3(150, 40, 32))
    for _, s in { -1, 1 } do for _, e in { -1, 1 } do cyl(x + s * 1.4, 0.45, z + e * 2.2, 0.4, 0.9, BLACK, nil, M.Rubber) end end
    cyl(x, y, z, 4.6, 2.0, C3(58, 64, 72), ALONG)
    cyl(x, y, z - 2.9, 1.4, 2.4, C3(44, 48, 54), ALONG)
    cyl(x, y, z - 3.62, 0.1, 1.5, C3(90, 190, 255), ALONG, M.Neon)
    for k = 0, 4 do cyl(x, y, z - 1.6 + k * 0.9, 0.3, 2.3, if k % 2 == 0 then PALE else C3(150, 100, 44), ALONG) end
    x, y, z = D.store.blade.X, D.store.blade.Y, D.store.blade.Z
    for _, e in { -1, 1 } do box(x, 2.6, z + e * 3.4, 0.4, 5.2, 0.4, YELLOW:Lerp(RUST, 0.3)) box(x, 0.2, z + e * 3.4, 3, 0.4, 0.8, DARK) end
    box(x, 5.0, z, 0.4, 0.4, 7.2, YELLOW:Lerp(RUST, 0.3))
    for k = 0, 6 do
        local at = z - 2.7 + k * 0.9
        box(x, 3.6, at, 1.5 - k * 0.09, 2.2, 0.2, C3(168, 174, 180), M.Metal, A(0, 0, 0.12))
        box(x + 0.6 - k * 0.04, 3.5, at, 0.12, 2.1, 0.1, C3(220, 226, 230))
        bar(V(x, 4.8, at), V(x, 4.5, at), 0.12, BLACK)
    end
    for _, s in { -1, 1 } do -- the power units shake: each hangs in a frame on springs, so that the floor and the machine do not
        for _, e in { -1, 1 } do
            box(s * 21 + e * 2.9, 1.5, 15, 0.4, 0.5, 8, YELLOW:Lerp(BLACK, 0.15))
            for k = -1, 1, 2 do
                cyl(s * 21 + e * 2.9, 0.75, 15 + k * 3.4, 1.0, 0.6, PALE, UP)
                cyl(s * 21 + e * 2.9, 0.75, 15 + k * 3.4, 0.24, 0.8, DARK, UP)
                cyl(s * 21 + e * 2.9, 0.15, 15 + k * 3.4, 0.3, 1.2, BLACK, UP, M.Rubber)
            end
        end
    end
    -- ---- desks before the machine, screens against the glare, boards of tools, lines on the floor
    for _, s in { -1, 1 } do
        box(s * 21, 0.32, -21, 2.2, 0.64, 0.8, C3(48, 54, 60), M.Metal, A(0, s * -0.75, 0))
        box(s * 21, 0.68, -21, 2.4, 0.08, 1.0, DARK, M.Metal, A(0, s * -0.75, 0))
        for k = -1, 1 do
            local p = put("Part", V(0.66, 0.4, 0.04), F(s * 21, 0.98, -21) * A(0, s * -0.75, 0) * F(k * 0.74, 0, 0.3) * A(0.12, 0, 0), if k == 0 then C3(255, 150, 60) else C3(70, 190, 215), M.Neon)
            p.CastShadow = false
            table.insert(set.screens, { part = p, base = p.Color, phase = s * 3 + k })
        end
        local screen = box(s * 27, 2.2, -14.5, 0.1, 3.4, 5, C3(170, 74, 24), M.Glass, A(0, s * 0.3, 0))
        screen.Transparency = 0.35
        for _, e in { -1, 1 } do box(s * 27, 2.1, -14.5 + e * 2.5, 0.16, 4, 0.16, YELLOW, M.Metal) end
        for k = 0, 3 do bar(V(s * 14.6, 0.12, -14 + k * 7), V(s * (5.5 + k * 0.7), 0.12, -7.5 + k * 3.4), if k % 2 == 0 then 0.26 else 0.16, if k == 1 then C3(150, 62, 34) else BLACK, M.Rubber, true) end
    end
    for i = 0, 3 do -- a big number, as in every yard that has more than one
        local w = box(-13 + i * 1.5, 41, 61.2, 1.1, 0.3, 0.2, C3(196, 200, 200), M.Metal)
        w.CastShadow = false
    end
    for _, d in { { -7.6, 0 }, { 7.2, 1 } } :: { any } do
        local cx = d[1]
        if d[2] == 0 then
            for _, e in { { 0, 3.4, 4.8, 0.9 }, { 0, -3.4, 4.8, 0.9 }, { -2, 0, 0.9, 7.6 }, { 2, 0, 0.9, 7.6 } } do box(cx + e[1], 42 + e[2], 61.2, e[3], e[4], 0.2, C3(190, 194, 194)) end
        else
            box(cx, 45.4, 61.2, 4.8, 0.9, 0.2, C3(190, 194, 194))
            box(cx + 0.5, 41.6, 61.2, 0.9, 7.4, 0.2, C3(190, 194, 194), M.Metal, A(0, 0, -0.28))
        end
    end
    for i = -2, 2 do -- chains and hooks nobody uses today
        local cx, cz = i * 9 + 3, 30 + (i % 2) * 8
        bar(V(cx, 51, cz), V(cx, 40 - (i % 3) * 3, cz), 0.16, STEEL)
        box(cx, 39.4 - (i % 3) * 3, cz, 0.5, 0.9, 0.3, YELLOW)
    end
end
return D
