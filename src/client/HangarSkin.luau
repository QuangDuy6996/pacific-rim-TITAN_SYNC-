--!strict
-- The surfaces of the bay: seams, rivets, rust that ran down, chipped paint, cracked and oily concrete. Painted here pixel by pixel as clear overlays,
-- so three pictures do for every colour of steel in the place. No assets. Without an engine nothing happens and the plain parts stay.
local V2 = Vector2.new
local N = 256
local floor, noise = math.floor, math.noise
local S: any = { kept = {} }

local function smooth(a: number, b: number, x: number): number
    local k = math.clamp((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)
end
-- noise that meets itself at the edges of the tile
local function soft(x: number, y: number, step: number, seed: number): number
    local u, v = x / N, y / N
    local a, b = noise(x / step, y / step, seed), noise((x - N) / step, y / step, seed)
    local c, d = noise(x / step, (y - N) / step, seed), noise((x - N) / step, (y - N) / step, seed)
    return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v
end

-- Each returns ink (r, g, b) and how much of the part's own colour it covers.
local function plate(x: number, y: number): (number, number, number, number)
    -- two tall sheets side by side, each with a pressed rib; seam, bright lip, rivets, and rust below them
    local row = floor(x / 128)
    local px, py = x % 128, y
    local ex, ey = math.min(px, 128 - px), math.min(py, N - py)
    if math.abs(px - 64) < 5 and ey > 26 then return if px < 61 then 176 else 10, if px < 61 then 184 else 11, if px < 61 then 192 else 13, if px < 61 then 0.12 else 0.34 end
    if ex < 1.5 or ey < 1.5 then return 8, 9, 11, 0.85 end
    if (px >= 2 and px < 3.5) or (py >= 2 and py < 3.5) then return 190, 198, 205, 0.22 end
    local rx, ry = (px % 16) - 8, (py % 16) - 8
    if (ey < 12 and ey > 4 and rx * rx + (ey - 8) ^ 2 < 5) or (ex < 12 and ex > 4 and ry * ry + (ex - 8) ^ 2 < 5) then
        return if (ey < 12 and rx + ey - 8 < 0) or (ex < 12 and ry + ex - 8 < 0) then 176 else 14, if rx + ry < 0 then 180 else 16, 24, 0.5
    end
    local run = smooth(0.18, 0.6, noise(floor(x / 3) * 0.71, row * 3.1, 4.2) + 0.25) * (1 - smooth(8, 130, py)) * smooth(-0.35, 0.3, soft(x, y, 9, 2.2))
    if run > 0.12 then return 92, 50, 26, 0.62 * run end
    local dirt = smooth(-0.1, 0.55, soft(x, y, 38, 7.7) + 0.35 * soft(x, y, 9, 1.3) + 0.35 * (py / N - 0.5))
    local tone = noise(row * 5.3, row * 7.1, 9.5) -- no two sheets of one age
    if soft(x, y * 7 % N, 5, 8.8) > 0.56 then return 170, 176, 182, 0.2 end -- scratches
    return 12, 13, 15, math.clamp(0.42 * dirt + 0.18 * tone, 0, 0.6)
end
local function paint(x: number, y: number): (number, number, number, number)
    -- rolled steel under paint: chips with a dark rim, dust in the hollows
    local chip = soft(x, y, 17, 3.1) + 0.55 * soft(x, y, 5, 6.4)
    if chip > 0.52 then return 58, 62, 68, 0.85 end
    if chip > 0.47 then return 214, 208, 190, 0.35 end
    if y % 128 < 1.6 then return 20, 20, 22, 0.55 end
    local dirt = smooth(-0.15, 0.6, soft(x, y, 30, 5.9) + 0.4 * soft(x, y, 7, 0.7))
    if (y + 20) % 128 < 9 and x % 32 < 7 and ((x % 32) - 3) ^ 2 + ((y + 20) % 128 - 4) ^ 2 < 8 then return 10, 11, 13, 0.55 end -- bolts
    return 6, 8, 12, 0.42 * dirt * dirt
end
local function slab(x: number, y: number): (number, number, number, number)
    -- a poured floor: cracks, oil, tyre rubber, worn light spots
    local crack = math.abs(soft(x, y, 46, 2.7) + 0.22 * soft(x, y, 11, 8.1))
    if crack < 0.008 and soft(x, y, 60, 6.6) > 0 then return 12, 12, 13, 0.75 end
    local oil = soft(x, y, 33, 4.4) + 0.3 * soft(x, y, 8, 3.8)
    if oil > 0.42 then return 9, 10, 12, 0.35 + 0.4 * smooth(0.42, 0.6, oil) end
    local tyre = math.min(math.abs(x - 60 - 5 * noise(y / 50, 1.2)), math.abs(x - 170 - 5 * noise(y / 50, 7.2)))
    if tyre < 9 and (y + floor(tyre / 3) * 3) % 8 > 1 then return 14, 14, 15, 0.26 * smooth(-0.4, 0.3, soft(x, y, 25, 9.9)) end
    local worn = soft(x, y, 28, 1.9)
    if worn > 0.22 then return 168, 166, 160, 0.3 * smooth(0.22, 0.6, worn) end
    return 18, 18, 20, 0.12 + 0.24 * smooth(-0.3, 0.5, soft(x, y, 6, 5.2))
end
S.kinds = { Plate = { plate, 15 }, Paint = { paint, 6 }, Slab = { slab, 15 } } :: { [string]: any }

function S.pixels(kind: string, rest: (() -> ())?): buffer
    local b, f = buffer.create(N * N * 4), S.kinds[kind][1]
    for y = 0, N - 1 do
        if rest and y % 6 == 0 then rest() end -- a few rows a frame: nobody feels it
        for x = 0, N - 1 do
            local r, g, bl, a = f(x, y)
            buffer.writeu32(b, (y * N + x) * 4, floor(math.clamp(a, 0, 1) * 255) * 16777216 + floor(bl) * 65536 + floor(g) * 256 + floor(r))
        end
    end
    return b
end

local FACES = { { "Front", 1, 2, 0, 0, -1 }, { "Back", 1, 2, 0, 0, 1 }, { "Left", 3, 2, -1, 0, 0 }, { "Right", 3, 2, 1, 0, 0 }, { "Top", 1, 3, 0, 1, 0 }, { "Bottom", 1, 3, 0, -1, 0 } }
-- Which picture a part takes, or none.
function S.pick(p: BasePart): string?
    local m = p.Material
    if m == Enum.Material.Concrete then return if p.Size.X * p.Size.Z > 60 then "Slab" else nil end
    if m ~= Enum.Material.Metal or p.Transparency > 0.05 or (p :: any).Shape == Enum.PartType.Cylinder or (p :: any).Shape == Enum.PartType.Ball then return nil end
    local a, b, c = p.Size.X, p.Size.Y, p.Size.Z
    local mid = a + b + c - math.max(a, b, c) - math.min(a, b, c)
    return if mid >= 4 then "Plate" elseif mid >= 0.8 and math.max(a, b, c) >= 3 then "Paint" else nil
end
-- Lays the pictures on everything big enough under root. home: the middle of the bay; a face that looks out of the building gets none.
function S.dress(root: Instance, home: CFrame): number
    local ok, a = pcall(function() return game:GetService("AssetService") end)
    if not ok or typeof(a) ~= "Instance" then return 0 end
    local maps: any = {}
    for kind in S.kinds do
        local fine, image = pcall(function() return (a :: any):CreateEditableImage({ Size = V2(N, N) }) end)
        if not fine or not image then return 0 end -- no room for pictures: the bay stays as it is
        image:WritePixelsBuffer(Vector2.zero, V2(N, N), S.pixels(kind, task.wait))
        table.insert(S.kept, image)
        maps[kind] = (Content :: any).fromObject(image)
        task.wait()
    end
    local n = 0
    for i, p in root:GetDescendants() do
        if not p:IsA("BasePart") then continue end
        local kind = S.pick(p)
        if not kind then continue end
        local size, at, wide = { p.Size.X, p.Size.Y, p.Size.Z }, home:PointToObjectSpace(p.Position) - Vector3.new(0, 29, 0), S.kinds[kind][2]
        for _, f in FACES do
            local u, v = size[f[2]], size[f[3]]
            if u < 0.8 or v < 0.8 or u * v < 4 or (kind == "Slab" and f[1] ~= "Top") then continue end
            local out = home:VectorToObjectSpace(p.CFrame:VectorToWorldSpace(Vector3.new(f[4], f[5], f[6])))
            if (math.abs(at.X) > 53 and out.X * at.X > 30) or (math.abs(at.Z) > 58 and out.Z * at.Z > 30) or (math.abs(at.Y) > 28 and out.Y * at.Y > 15 and kind ~= "Slab") then continue end
            local t: any = Instance.new("Texture")
            t.Face, t.StudsPerTileU, t.StudsPerTileV = (Enum.NormalId :: any)[f[1]], wide, wide
            t.OffsetStudsU, t.OffsetStudsV = (i * 3.7) % wide, (i * 5.3) % wide
            t.TextureContent = maps[kind]
            t.Parent = p
            n += 1
        end
        if i % 400 == 0 then task.wait() end
    end
    return n
end
return S
