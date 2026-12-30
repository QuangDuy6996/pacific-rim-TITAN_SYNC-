--!strict
-- The two cities as places: which houses stand where, what lies on the ground, who drives. Used by WorldNewYork and WorldShanghai when the engine can paint fronts.
local Kit = require(script.Parent.WorldKit)
local City = require(script.Parent.CityKit) :: any
local Life = require(script.Parent.CityLife) :: any
local Land = require(script.Parent.WorldTerrain) :: any
local Facade = require(script.Parent.Facade) :: any
local V, F, A, rgb = Kit.V, Kit.F, Kit.A, Kit.rgb
local M = Enum.Material
local D: any = {}

function D.ready(): boolean
    return Facade.ready() and Land.ready()
end

-- A house that can fall: a lower and an upper half, each with its own front, ledges, a roof with its gear.
local function house(c: any, houses: { any }, id: string, kind: string, x: number, z: number, w: number, h: number, d: number, face: number, tank: boolean?)
    local r = Random.new(math.floor(math.abs(x * 3 + z * 7)) + 5)
    local split = math.floor(h * 0.42 / 1.2) * 1.2
    local lower, upper = {}, {}
    local own = Instance.new("Model")
    own.Name = "House_" .. id
    own.Parent = c.parent
    local sub = { parent = own, count = c.count, lights = 0 }
    local ground = 4.2
    -- the shops on the street
    local shop = Kit.box(own, V(w + 0.3, ground, d + 0.3), F(x, ground / 2, z), if kind == "Glass" then rgb("3d4448") else rgb("6d665c"), M.Granite)
    table.insert(lower, shop)
    for i = 0, math.floor(d / 5.2) - 1 do
        local sz = z - d / 2 + 2.8 + i * 5.2
        local open = r:NextNumber() < 0.6
        local col = if open then ({ rgb("ffdca0"), rgb("ffe9c8"), rgb("d8ecff") })[r:NextInteger(1, 3)] else rgb("1b2024")
        local p = Kit.box(own, V(0.3, 2.3, 3.9), F(x + face * (w / 2 + 0.1), 1.5, sz), col, if open then M.Neon else M.Glass)
        if open then p.Color = Color3.new(p.Color.R * 0.62, p.Color.G * 0.6, p.Color.B * 0.56) end
        table.insert(lower, p)
        table.insert(lower, Kit.box(own, V(1.1, 0.12, 4.3), F(x + face * (w / 2 + 0.6), 2.95, sz) * A(0, 0, -face * 0.22), ({ rgb("6e2a24"), rgb("28463a"), rgb("2a3f58"), rgb("7a6238") })[r:NextInteger(1, 4)], M.Fabric))
    end
    table.insert(lower, City.block(sub, kind, F(x, (ground + split) / 2, z), V(w, split - ground, d)))
    table.insert(lower, Kit.box(own, V(w + 1, 0.5, d + 1), F(x, ground + 0.2, z), rgb("8a8478"), M.Concrete))
    local n = #own:GetChildren()
    local top, ww, dd = split, w, d
    local parts = if h > 95 then { 0.56, 0.28, 0.16 } elseif h > 70 then { 0.7, 0.3 } else { 1 }
    for i, share in parts do
        local hh = (h - split) * share
        City.block(sub, kind, F(x, top + hh / 2, z), V(ww, hh, dd))
        top += hh
        if i < #parts then
            Kit.box(own, V(ww + 0.9, 0.7, dd + 0.9), F(x, top, z), rgb("7f7a6f"), M.Concrete)
            ww, dd = ww * 0.8, dd * 0.78
        end
    end
    City.roof(sub, x, top, z, ww, dd, r, h > 100)
    if tank then
        local tx, tz = x + face * ww * 0.26, z - dd * 0.24
        for _, o in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do Kit.box(own, V(0.22, 3.4, 0.22), F(tx + o[1], top + 1.7, tz + o[2]), rgb("4a4540"), M.CorrodedMetal) end
        Kit.box(own, V(3.4, 3.4, 3.4), F(tx, top + 5, tz) * A(0, 0, math.pi / 2), rgb("6e4b33"), M.WoodPlanks, "Tube")
        Kit.box(own, V(0.7, 3.6, 3.6), F(tx, top + 7, tz) * A(0, 0, math.pi / 2), rgb("4a3527"), M.WoodPlanks, "Tube")
    end
    for i, p in own:GetChildren() do
        if i > n and p:IsA("BasePart") then table.insert(upper, p) end
    end
    if kind == "Brick" then -- fire escapes hang on the street side
        for fl = 1, math.floor((split - ground) / 2.4) - 1 do
            local y = ground + fl * 2.4
            for _, off in { -d * 0.24, d * 0.2 } do
                table.insert(lower, Kit.box(own, V(1, 0.08, 4), F(x + face * (w / 2 + 0.55), y, z + off), rgb("26292b"), M.Metal))
                table.insert(lower, Kit.box(own, V(0.06, 0.7, 4), F(x + face * (w / 2 + 1), y + 0.4, z + off), rgb("26292b"), M.Metal))
                table.insert(lower, Kit.box(own, V(0.5, 0.08, 3.6), F(x + face * (w / 2 + 0.55), y + 1.2, z + off) * A((if fl % 2 == 0 then 1 else -1) * 0.6, 0, 0), rgb("26292b"), M.Metal))
            end
        end
    end
    local function dress(p: BasePart) -- the front of a piece that is left when a wall breaks
        c.count[1] += 1
        Facade.dress(p, kind, c.count[1])
    end
    table.insert(houses, { id = id, kind = kind, x = x, z = z, w = w, h = h, d = d, split = split, lower = lower, upper = upper, dress = dress })
end

local function start(root: Instance, houses: { any }, props: { any }, moving: { any }, lanes: { any }): any
    Kit.raw = false
    return Life.new(root, { props = props, houses = houses, moving = moving, lanes = lanes })
end

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
function D.newYork(root: Instance): any
    Kit.raw = true
    Facade.shine = Color3.new(1.5, 1.4, 1.25)
    local c = City.new(root)
    local r = Random.new(51)
    local houses, props, moving = {}, {}, {}
    Land.water({ color = rgb("1f3a42"), clear = 0.2, mirror = 0.6, wave = 0.12, speed = 7 })
    Land.fill(V(420, -4.6, -60), V(300, 6, 900), M.Water)
    Land.fill(V(-430, -4.6, -60), V(300, 6, 900), M.Water)
    -- the ground: the avenue, the cross street, pavements, and the city going on behind
    Kit.box(root, V(560, 3, 660), F(0, -1.62, -130), rgb("595a5b"), M.Asphalt)
    City.yard(c, -54, 54, -186, 162, 27, 88, M.Asphalt, 3)
    for _, s in { -1, 1 } do
        for _, z in { { -186, 52 }, { 114, 162 } } do
            local mid, long = (z[1] + z[2]) / 2, z[2] - z[1]
            Kit.box(root, V(24, 0.6, long), F(s * 67, 0, mid), rgb("99968e"), M.Pavement)
            Kit.box(root, V(0.5, 0.7, long), F(s * 54.8, 0.02, mid), rgb("9a9890"), M.Concrete)
        end
        City.yard(c, if s < 0 then -152 else 56, if s < 0 then -56 else 152, 56, 110, 27, 86, M.Asphalt, 9)
    end
    local white, yellow = rgb("cfcdc4"), rgb("c79a35")
    for _, x in { -0.55, 0.55 } do
        City.line(c, V(x, 0, 52), V(x, 0, -186), 0.28, yellow, 9, 0.2, 4)
        City.line(c, V(x, 0, 162), V(x, 0, 114), 0.28, yellow, 9, 0.2, 5)
    end
    for _, x in { -43, -32, -21, -10.5, 10.5, 21, 32, 43 } do
        City.line(c, V(x, 0, 52), V(x, 0, -186), 0.24, white, 3.2, 5.6, math.floor(x + 80))
        City.line(c, V(x, 0, 162), V(x, 0, 114), 0.24, white, 3.2, 5.6, math.floor(x + 90))
    end
    for _, z in { 70, 98 } do City.line(c, V(-150, 0, z), V(150, 0, z), 0.24, white, 3.2, 5.6, z) end
    for _, z in { 54, 112 } do
        for x = -52, 52, 2.6 do Kit.box(root, V(1.3, 0.05, 4.6), F(x, 0.04, z), white, M.Concrete, nil, r:NextNumber(0.05, 0.35)) end
    end
    for _ = 1, 26 do -- manholes and patches
        local x, z = r:NextNumber(-50, 50), r:NextNumber(-170, 50)
        Kit.box(root, V(0.05, 1.1, 1.1), F(x, 0.04, z) * A(0, 0, math.pi / 2), rgb("2a2b2c"), M.DiamondPlate, "Tube")
        Kit.box(root, V(r:NextNumber(2, 6), 0.04, r:NextNumber(3, 11)), F(x + 6, 0.03, z + 5), Color3.fromRGB(70, 70, 71), M.Asphalt)
    end
    City.puddles(c, -50, 50, -160, 140, 7, 12)

    house(c, houses, "NY_Block_SW", "Brick", -106, 142, 56, 62, 42, 1, true)
    house(c, houses, "NY_Block_SE", "Stone", 106, 142, 56, 84, 42, -1, true)
    house(c, houses, "NY_Block_NW", "Stone", -110, 16, 62, 92, 56, 1, true)
    house(c, houses, "NY_Block_NE", "Glass", 110, 16, 62, 118, 56, -1)
    house(c, houses, "NY_Block_NW2", "Brick", -108, -52, 56, 58, 58, 1, true)
    house(c, houses, "NY_Block_NE2", "Office", 108, -52, 56, 78, 58, -1, true)
    house(c, houses, "NY_Block_NW3", "Office", -108, -122, 56, 98, 60, 1)
    house(c, houses, "NY_Block_NE3", "Brick", 108, -122, 56, 66, 60, -1, true)
    -- the city behind them: cannot be reached, simple bodies
    local n = 0
    for _, s in { -1, 1 } do
        for z = 150, -340, -58 do
            n += 1
            if z < 60 or z > 112 then City.tower(c, s * (168 + n * 13 % 9), z, 44, 76 + n * 37 % 74, 46, nil, n * 11) end
            City.tower(c, s * (226 + n * 7 % 12), z - 14, 46, 96 + n * 53 % 92, 46, nil, n * 11 + 4)
        end
        for z = -196, -340, -48 do
            n += 1
            City.tower(c, s * (76 + n * 5 % 14), z, 42, 70 + n * 41 % 86, 40, nil, n * 17)
            City.tower(c, s * (122 + n * 5 % 9), z - 8, 40, 92 + n * 29 % 90, 42, nil, n * 17 + 5)
        end
    end
    for i = -5, 5 do
        if math.abs(i) > 0 then City.tower(c, i * 47, -412 - (i * i * 13 % 34), 40, 110 + (i * i * 37) % 80, 38, if i % 2 == 0 then "Glass" else nil, 300 + i) end
    end
    -- One World Trade Center closes the avenue: square foot, eight long triangles, the mast
    local ox, oz = -18, -378
    City.block(c, "Office", F(ox, 9, oz), V(44, 18, 44))
    for k = 0, 10 do
        local u = k / 10
        local w = 42 - 13 * u
        City.block(c, "Glass", F(ox, 18 + 6.4 + k * 12.8, oz) * A(0, u * math.pi / 4, 0), V(w, 12.8, w))
    end
    Kit.box(root, V(30, 3, 30), F(ox, 160, oz), rgb("8d9497"), M.Metal)
    Kit.box(root, V(1.6, 44, 1.6), F(ox, 183, oz), rgb("b9c0c4"), M.Metal)
    Kit.box(root, V(1.6, 1.6, 1.6), F(ox, 206, oz), rgb("ff4a3a"), M.Neon)

    -- the street: lamps, parked and abandoned cars, trees
    for i, z in { 36, 8, -22, -52, -84, -118, -150, 128, 152 } do
        for _, s in { -1, 1 } do table.insert(props, City.lamp(c, s * 57, z + (if s > 0 then 9 else 0), -s, i <= 4 or i == 8, 6)) end
    end
    for i = 1, 26 do
        local s = if i % 2 == 0 then 1 else -1
        table.insert(props, City.car(c, s * 53.4, 44 - i * 7.6 + r:NextNumber(-1, 1), if s > 0 then 0 else math.pi, i * 3, if i % 9 == 0 then 4.4 else nil))
    end
    for i = 1, 22 do -- left where the drivers got out
        table.insert(props, City.car(c, r:NextNumber(-46, 46), r:NextNumber(-165, 30), r:NextNumber(-0.7, 0.7) + (if i % 2 == 0 then math.pi else 0), i * 5, if i % 7 == 0 then 4.4 else nil))
    end
    for i = 1, 7 do table.insert(props, City.car(c, -132 + i * 37 % 260, if i % 2 == 0 then 66 else 104, math.pi / 2 + r:NextNumber(-0.3, 0.3), i * 7, nil)) end
    for _, z in { 22, -8, -38, -68, -98, -134 } do
        for _, s in { -1, 1 } do Kit.addOrganicTree(root, s * 72, 0.2, z, 4.6, rgb("3c4f2c"), rgb("55622f")) end
    end
    local lanes = {}
    for _, s in { -1, 1 } do
        table.insert(lanes, { s * 144, 118, s * 144, -330, 24 })
        table.insert(lanes, { s * 148, -330, s * 148, 118, 21 })
    end
    for i = 1, 16 do table.insert(moving, City.car(c, 0, -90, 0, i * 3 + 1, if i % 6 == 0 then 4.4 else nil)) end
    return start(root, houses, props, moving, lanes)
end

-- ---------------------------------------------------------------------------------------------------------------------------------------------------------
function D.shanghai(root: Instance, light: (string, Part) -> Part): any
    Kit.raw = true
    Facade.shine = Color3.new(2.5, 2.3, 2)
    local c = City.new(root)
    local r = Random.new(88)
    local houses, props, moving = {}, {}, {}
    Land.water({ color = rgb("20343c"), clear = 0.12, mirror = 0.75, wave = 0.16, speed = 8 })
    Land.fill(V(0, -5.4, -330), V(1500, 6, 344), M.Water)
    Land.fill(V(455, -5.4, 20), V(590, 6, 360), M.Water)
    -- the yard of the dock: poured slabs, rails of the cranes, painted lanes, water that stands
    City.yard(c, -151, 151, -158, 158, 25.2, 112, M.Concrete, 21)
    Kit.box(root, V(304, 2.6, 3), F(0, -0.9, -158.5), rgb("5b5e5d"), M.Concrete)
    for _, s in { -1, 1 } do
        for _, x in { 143, 150 } do
            Kit.box(root, V(0.9, 0.06, 316), F(s * x, 0.02, 0), rgb("4b4a46"), M.Concrete)
            Kit.box(root, V(0.22, 0.2, 316), F(s * x, 0.1, 0), rgb("6e6257"), M.CorrodedMetal)
        end
        City.line(c, V(s * 70, 0, 154), V(s * 70, 0, -154), 0.5, rgb("b98a2e"), 9, 0.3, 31)
        City.line(c, V(s * 34, 0, 76), V(s * 34, 0, -150), 0.26, rgb("b9b7ae"), 4, 4, 33)
    end
    for _, z in { 80, 100 } do City.line(c, V(-150, 0, z), V(150, 0, z), 0.34, rgb("c9c7be"), 7, 0.4, z) end
    City.line(c, V(-150, 0, 90), V(150, 0, 90), 0.26, rgb("b98a2e"), 4, 4, 41)
    for x = -110, 110, 44 do
        for k = 0, 5 do Kit.box(root, V(0.5, 0.05, 8), F(x + k * 1.7, 0.035, -20) * A(0, 0.7, 0), rgb("b98a2e"), M.Concrete, nil, 0.25) end
    end
    City.puddles(c, -120, 120, -140, 130, 26, 7)
    for i = 1, 18 do Kit.box(root, V(1.6, 0.05, 1.6), F(r:NextNumber(-120, 120), 0.04, r:NextNumber(-140, 120)), rgb("3a3c3d"), M.DiamondPlate) end

    -- the two sides of the yard, where the server has its walls (shared/Blocks)
    house(c, houses, "SH_Lane_NW", "Brick", -110, 16, 62, 44, 56, 1, true)
    house(c, houses, "SH_Office_NE", "Glass", 110, 16, 62, 92, 56, -1)
    house(c, houses, "SH_Bank_NW2", "Stone", -108, -52, 56, 58, 58, 1, true)
    house(c, houses, "SH_Office_NE2", "Office", 108, -52, 56, 68, 58, -1, true)
    house(c, houses, "SH_Lane_NW3", "Brick", -108, -122, 56, 40, 60, 1, true)
    house(c, houses, "SH_Office_NE3", "Glass", 108, -122, 56, 84, 60, -1)
    -- single containers where the fight is
    for i = 0, 15 do -- stacks on the quay to the south, beside the gate
        table.insert(props, City.container(c, (if i % 2 == 0 then -1 else 1) * (92 + i // 4 * 11), 114 + i // 2 % 2 * 6, 0, 1 + i * 7 % 3, i))
    end
    for i, p in { { -58, -64, 0.4, 2 }, { 52, -78, -0.3, 1 }, { -46, 18, 1.2, 1 }, { 60, 12, 0.2, 2 }, { 40, -128, 1.5, 3 }, { -34, -138, 0.1, 2 }, { 78, 118, 0.8, 1 }, { -82, 122, 0.3, 2 } } do
        table.insert(props, City.container(c, p[1], p[2], p[3], p[4], i * 5))
    end
    for i, z in { 66, 30, -6, -42, -78, -114, -146, 118 } do
        for _, s in { -1, 1 } do table.insert(props, City.lamp(c, s * (if z < 46 then 76 else 88), z, -s, i <= 5, 13)) end
    end
    for i = 1, 14 do
        local s = if i % 2 == 0 then 1 else -1
        table.insert(props, City.car(c, s * r:NextNumber(66, 74), r:NextNumber(-140, 60), r:NextNumber(-0.4, 0.4), i * 5, if i % 3 == 0 then 4.8 else nil))
    end

    -- the Bund: stone banks of the twenties along the water front, the custom house with its clock
    local names = { { "SH_Bund_1", -100, 40, 30, "Stone" }, { "SH_Bund_2", -56, 38, 25, "Stone" }, { "SH_Bund_DomeHall", -12, 44, 26, "Stone" }, { "SH_Bund_CustomsHouse", 40, 44, 34, "Stone" }, { "SH_Bund_5", 88, 40, 28, "Brick" }, { "SH_Bund_6", 134, 40, 32, "Stone" } }
    for _, b in names do house(c, houses, b[1], b[5], -186, b[2], 34, b[4], b[3], 1) end
    City.block(c, "Stone", F(-184, 42, 40), V(13, 18, 13))
    Kit.box(root, V(15, 1, 15), F(-184, 51, 40), rgb("8a8478"), M.Concrete)
    light("Residential", Kit.box(root, V(0.4, 5.6, 5.6), F(-177.2, 45, 40), rgb("ffe2a8"), M.Neon, "Tube"))
    Kit.box(root, V(12, 9, 12), F(-184, 55, 40), rgb("3f5f55"), M.CorrodedMetal, "Ball")
    Kit.box(root, V(24, 15, 24), F(-186, 25, -12), rgb("48655b"), M.CorrodedMetal, "Ball")
    Kit.box(root, V(170, 3, 340), F(-240, -1.62, 10), rgb("4a4a4a"), M.Pavement)
    for i = 1, 14 do
        City.tower(c, -232 - (i % 2) * 48, 170 - i * 25, 32, 52 + i * 47 % 96, 22, nil, 500 + i)
    end
    -- Lujiazui across the river
    Kit.box(root, V(1360, 6, 190), F(0, -1.4, -480), rgb("3a3d3e"), M.Concrete)
    local spots = { { -345, 98 }, { -292, 126 }, { -238, 114 }, { -192, 96 }, { -88, 118 }, { -64, 134, -470 }, { 8, 102, -404 }, { 14, 128, -486 }, { 84, 116 }, { 188, 132 }, { 238, 110 }, { 294, 96 }, { 346, 86 }, { -268, 142, -486 }, { -160, 138, -486 }, { 110, 146, -492 }, { 216, 130, -486 }, { 312, 108, -480 }, { -400, 88 }, { 400, 92 }, { -330, 110, -480 }, { 60, 84, -400 }, { -110, 78, -402 } }
    for i, b in spots do City.tower(c, b[1], b[3] or -424, 32 + i * 7 % 9, b[2], 32 + i * 5 % 7, if i % 3 ~= 0 then "Glass" else nil, 700 + i) end
    for tier = 0, 9 do -- Jin Mao: a pagoda of steel, the steps get shorter upwards
        local w = 33 - tier * 2.1 - (tier * tier) * 0.09
        local h = 19 - tier * 1.35
        local y = tier * 19 - 1.35 * tier * (tier - 1) / 2
        City.block(c, "Office", F(-26, y + h / 2, -432), V(w, h, w))
        Kit.box(root, V(w + 1.4, 0.8, w + 1.4), F(-26, y + h, -432), rgb("9aa2a4"), M.Metal)
        light("FinancialDistrict", Kit.box(root, V(w + 0.6, 0.3, w + 0.6), F(-26, y + h - 0.8, -432), rgb("ffcf8a"), M.Neon))
    end
    Kit.box(root, V(1.6, 26, 1.6), F(-26, 146, -432), rgb("9aa2a4"), M.Metal)
    for k = 0, 9 do -- the World Financial Center: a square that becomes a blade, the opening at the top
        local u = k / 9
        City.block(c, "Glass", F(44, 7.5 + k * 15, -416), V(37 - 2 * u, 15, 33 - 22 * u))
    end
    for _, s in { -1, 1 } do City.block(c, "Glass", F(44 + s * 13.5, 160, -416), V(8, 20, 10)) end
    City.block(c, "Glass", F(44, 173, -416), V(35, 6, 9.5))
    for k = 0, 13 do -- Shanghai Tower turns as it rises
        local u = k / 13
        City.block(c, "Glass", F(128, 7.5 + k * 15, -424) * A(0, u * 1.9, 0), V(42 - 20 * u, 15, 38 - 18 * u))
    end
    light("FinancialDistrict", Kit.box(root, V(15, 3, 13), F(128, 212, -424) * A(0, 1.95, 0), rgb("cfe6ff"), M.Neon))
    local lanes = { { -164, 172, -164, -150, 17 }, { -160, -150, -160, 172, 15 } }
    for i = 1, 8 do table.insert(moving, City.car(c, 0, -90, 0, i * 3 + 2, if i % 4 == 0 then 4.4 else nil)) end
    return start(root, houses, props, moving, lanes)
end
return D
