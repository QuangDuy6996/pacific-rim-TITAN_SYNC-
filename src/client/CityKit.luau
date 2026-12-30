--!strict
-- Streets, roofs, yards, lamps and towers for the city maps, in the scale of the machines: 2.94 m to a stud, a storey 1.2, a car 1.6 long, a street lamp 3 to 4 high.
local Kit = require(script.Parent.WorldKit)
local Facade = require(script.Parent.Facade) :: any
local V, F, A, rgb = Kit.V, Kit.F, Kit.A, Kit.rgb
local M = Enum.Material
local C: any = {}
local TUBE = A(0, 0, math.pi / 2)

function C.new(parent: Instance): any
    return { parent = parent, count = { 0 }, lights = 0 }
end
local WALL = { Glass = rgb("3a4c58"), Office = rgb("948f86"), Stone = rgb("9e927c"), Brick = rgb("7c4636"), Flats = rgb("a6a096") } :: { [string]: Color3 }

-- One body with a front on every side.
function C.block(c: any, kind: string, cf: CFrame, size: Vector3): BasePart
    local p = Kit.box(c.parent, size, cf, WALL[kind], M.Concrete)
    c.count[1] += 1
    Facade.dress(p, kind, c.count[1])
    return p
end
-- What stands on roofs: a parapet, stair house, coolers, tanks, a mast with its red lamp.
function C.roof(c: any, x: number, y: number, z: number, w: number, d: number, r: Random, mast: boolean?)
    local p = c.parent
    Kit.box(p, V(w + 0.5, 0.7, d + 0.5), F(x, y + 0.35, z), rgb("6c6c69"), M.Concrete)
    Kit.box(p, V(w * 0.3, 2.4, d * 0.26), F(x + w * r:NextNumber(-0.25, 0.25), y + 1.8, z + d * r:NextNumber(-0.25, 0.25)), rgb("77777a"), M.Concrete)
    for _ = 1, r:NextInteger(2, 4) do
        Kit.box(p, V(r:NextNumber(1.4, 3), 1.2, r:NextNumber(1.4, 2.6)), F(x + w * r:NextNumber(-0.38, 0.38), y + 1.2, z + d * r:NextNumber(-0.38, 0.38)), rgb("8d9497"), M.Metal)
    end
    if mast then
        local h = r:NextNumber(7, 15)
        Kit.box(p, V(0.35, h, 0.35), F(x, y + h / 2, z), rgb("8d9497"), M.Metal)
        Kit.box(p, V(0.6, 0.6, 0.6), F(x, y + h, z), rgb("ff4a3a"), M.Neon)
    end
end
-- A tower of one to three stages on a base. style: a kind of wall, or nil for any.
function C.tower(c: any, x: number, z: number, w: number, h: number, d: number, style: string?, seed: number)
    local r = Random.new(seed)
    local kind = style or ({ "Glass", "Office", "Glass", "Flats", "Stone" })[r:NextInteger(1, 5)]
    local base = math.min(9, h * 0.16)
    C.block(c, if kind == "Glass" then "Office" else kind, F(x, base / 2, z), V(w + 3, base, d + 3))
    Kit.box(c.parent, V(w + 4, 0.6, d + 4), F(x, base + 0.3, z), rgb("77756f"), M.Concrete)
    local stages = if h > 95 then r:NextInteger(2, 3) elseif h > 55 then r:NextInteger(1, 2) else 1
    local y, ww, dd = base, w, d
    for s = 1, stages do
        local part = if stages == 1 then 1 elseif s == 1 then 0.62 elseif stages == 2 then 0.38 elseif s == 2 then 0.25 else 0.13
        local hh = (h - base) * part
        C.block(c, kind, F(x, y + hh / 2, z), V(ww, hh, dd))
        y += hh
        if s < stages then
            Kit.box(c.parent, V(ww + 0.7, 0.8, dd + 0.7), F(x, y + 0.2, z), rgb("77756f"), M.Concrete)
            ww, dd = ww * r:NextNumber(0.72, 0.86), dd * r:NextNumber(0.72, 0.86)
        end
    end
    C.roof(c, x, y, z, ww, dd, r, h > 70)
end

-- ---- the ground ---------------------------------------------------------------------------------------------------------------------------------------
-- Slabs poured at different times, joints between them, patches, stains and standing water.
function C.yard(c: any, x0: number, x1: number, z0: number, z1: number, step: number, tone: number, material: Enum.Material, seed: number)
    local r = Random.new(seed)
    for x = x0 + step / 2, x1 - step / 2 + 0.01, step do
        for z = z0 + step / 2, z1 - step / 2 + 0.01, step do
            local g = tone + r:NextInteger(-9, 9)
            Kit.box(c.parent, V(step - 0.12, 0.5, step - 0.12), F(x, -0.24 + r:NextNumber(0, 0.03), z), Color3.fromRGB(g, g, g - 3), material)
        end
    end
end
function C.puddles(c: any, x0: number, x1: number, z0: number, z1: number, many: number, seed: number)
    local r = Random.new(seed)
    for i = 1, many do
        local x, z, s = r:NextNumber(x0, x1), r:NextNumber(z0, z1), r:NextNumber(4, 13)
        for k = 1, 3 do
            local p = Kit.box(c.parent, V(0.06, s * r:NextNumber(0.6, 1.1), s * r:NextNumber(0.22, 0.45)), F(x + r:NextNumber(-0.4, 0.4) * s, 0.03 + k * 0.004, z + r:NextNumber(-0.4, 0.4) * s) * A(0, i + k, 0) * TUBE, rgb("46525c"), M.SmoothPlastic, "Tube", 0.66) -- a film of water: the road shows through, the sky lies on it
            p.Reflectance, p.CastShadow = 0.34, false
        end
    end
end
-- A strip of paint that traffic has worn: short pieces, some of them gone.
function C.line(c: any, from: Vector3, to: Vector3, wide: number, color: Color3, dash: number, gap: number, seed: number)
    local r = Random.new(seed)
    local d = to - from
    local cf = CFrame.lookAt(from, to)
    local t = 0
    while t < d.Magnitude do
        local l = math.min(dash, d.Magnitude - t)
        if r:NextNumber() > 0.08 then
            local p = Kit.box(c.parent, V(wide, 0.05, l), cf * F(0, 0.035, -(t + l / 2)), color, M.Concrete, nil, r:NextNumber(0.05, 0.4))
            p.CastShadow = false
        end
        t += dash + gap
    end
end

-- ---- things of the street: every one is a prop that can be broken: { kind, x, z, r, parts } --------------------------------------------------------------
local CAR = { rgb("b9bcbd"), rgb("2b2e31"), rgb("7f2a25"), rgb("2f4d6b"), rgb("d8d6cf"), rgb("5a5e60"), rgb("c08a24") }
function C.car(c: any, x: number, z: number, yaw: number, seed: number, long: number?): any
    local cf = F(x, 0, z) * A(0, yaw, 0)
    local l = long or 1.65
    local color = CAR[seed % #CAR + 1]
    local parts = {}
    local function add(size: Vector3, off: CFrame, col: Color3, m: Enum.Material?): Part
        local p = Kit.box(c.parent, size, cf * off, col, m or M.Metal)
        table.insert(parts, { p, off })
        return p
    end
    if l > 3 then -- a bus or a lorry
        add(V(0.95, 1.05, l), F(0, 0.72, 0), color)
        add(V(0.98, 0.34, l * 0.9), F(0, 0.92, 0), rgb("1a2126"), M.Glass)
    else
        add(V(0.72, 0.3, l), F(0, 0.33, 0), color)
        add(V(0.64, 0.26, l * 0.52), F(0, 0.58, 0.05), rgb("1a2126"), M.Glass)
    end
    add(V(0.8, 0.22, l * 0.78), F(0, 0.16, 0), rgb("121314"), M.Rubber)
    add(V(0.62, 0.08, 0.06), F(0, 0.36, -l / 2), rgb("fff0d0"), M.Neon)
    add(V(0.62, 0.08, 0.06), F(0, 0.38, l / 2), rgb("ff2a1a"), M.Neon)
    return { kind = "Car", x = x, z = z, r = l / 2 + 0.4, parts = parts, cf = cf }
end
function C.lamp(c: any, x: number, z: number, side: number, lit: boolean, tall: number?): any
    local h = tall or 5
    local cf = F(x, 0, z) * A(0, if side > 0 then 0 else math.pi, 0)
    local parts = {}
    local function add(size: Vector3, off: CFrame, col: Color3, m: Enum.Material?): Part
        local p = Kit.box(c.parent, size, cf * off, col, m or M.Metal)
        table.insert(parts, { p, off })
        return p
    end
    local k = h / 5
    add(V(0.5 * k, 0.5, 0.5 * k), F(0, 0.25, 0), rgb("6f716f"), M.Concrete)
    add(V(0.2 * k, h, 0.2 * k), F(0, h / 2, 0), rgb("5b6164"))
    add(V(1.7 * k, 0.14 * k, 0.14 * k), F(0.8 * k, h, 0), rgb("5b6164"))
    local head = add(V(0.9 * k, 0.14 * k, 0.4 * k), F(1.4 * k, h - 0.1 * k, 0), rgb("ffe2b0"), M.Neon)
    if lit then
        local l = Instance.new("SpotLight")
        l.Face, l.Color, l.Range, l.Angle, l.Brightness, l.Shadows, l.Parent = Enum.NormalId.Bottom, Color3.fromRGB(255, 214, 158), math.min(60, h * 3.4), 128, 2.6, false, head
        c.lights += 1
    end
    return { kind = "Lamp", x = x, z = z, r = 0.8 * k, parts = parts, cf = cf, tall = h }
end
local BOX = { rgb("8f3b2c"), rgb("24566b"), rgb("5c6467"), rgb("a8742b"), rgb("3c5a43"), rgb("7a7466") }
-- A forty foot container is 4.1 studs long and 0.88 high. up: how many lie on each other.
function C.container(c: any, x: number, z: number, yaw: number, up: number, seed: number): any
    local cf = F(x, 0, z) * A(0, yaw, 0)
    local parts = {}
    for i = 0, up - 1 do
        local col = BOX[(seed + i * 2) % #BOX + 1]
        local shift = ((seed * 7 + i * 3) % 5 - 2) * 0.03
        local p = Kit.box(c.parent, V(0.84, 0.86, 4.15), cf * F(shift, 0.44 + i * 0.88, shift), col, M.Metal)
        table.insert(parts, { p, F(shift, 0.44 + i * 0.88, shift) })
        local e = Kit.box(c.parent, V(0.88, 0.9, 0.12), cf * F(shift, 0.44 + i * 0.88, -2.05 + shift), rgb("3b3e40"), M.Metal)
        table.insert(parts, { e, F(shift, 0.44 + i * 0.88, -2.05 + shift) })
    end
    return { kind = "Container", x = x, z = z, r = 2, parts = parts, cf = cf, tall = up * 0.88 }
end
return C
