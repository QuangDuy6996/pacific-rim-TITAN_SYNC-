--!strict
-- Fronts of buildings at their true scale: one storey is 1.2 studs next to a machine of 27. Bricks, panes and lit rooms are painted here, pixel by pixel,
-- and laid on the bodies as tiles, so they cost no mesh budget and move with the wall when it falls. No assets. Without an engine ready() is false and the maps keep their simple windows.
local F_: any = { cache = {}, kept = {}, shine = Color3.new(2, 2, 2) }
local V2 = Vector2.new
local N = 256
local floor = math.floor

local function assets(): any
    local ok, a = pcall(function() return game:GetService("AssetService") end)
    return if ok and typeof(a) == "Instance" then a else nil
end
function F_.ready(): boolean
    return assets() ~= nil and F_.off ~= true
end

-- wide, high: studs one tile covers. cols, rows: windows in it. pane: share of a cell the window takes. wall, glass: colours. lit: share of rooms with light on.
F_.kinds = {
    Glass = { wide = 18, high = 19.2, cols = 12, rows = 16, pane = { 0.9, 0.78 }, wall = { 96, 104, 110 }, glass = { 34, 48, 58 }, lit = 0.07, run = 3, warm = { 255, 226, 178 } },
    Office = { wide = 18, high = 14.4, cols = 10, rows = 12, pane = { 0.72, 0.5 }, wall = { 148, 143, 134 }, glass = { 30, 38, 44 }, lit = 0.12, run = 2, warm = { 255, 218, 160 } },
    Stone = { wide = 16, high = 13, cols = 8, rows = 8, pane = { 0.46, 0.68 }, wall = { 158, 146, 124 }, glass = { 32, 34, 36 }, lit = 0.2, run = 1, warm = { 255, 205, 136 }, frame = true },
    Brick = { wide = 16, high = 13, cols = 8, rows = 9, pane = { 0.44, 0.6 }, wall = { 124, 70, 54 }, glass = { 28, 32, 36 }, lit = 0.2, run = 1, warm = { 255, 208, 142 }, frame = true, brick = true },
    Flats = { wide = 18, high = 14.4, cols = 9, rows = 12, pane = { 0.8, 0.52 }, wall = { 166, 160, 150 }, glass = { 40, 46, 50 }, lit = 0.26, run = 1, warm = { 255, 214, 158 }, rail = true },
} :: { [string]: any }

local function paint(kind: string): any
    local k = F_.kinds[kind]
    local color, glow = buffer.create(N * N * 4), buffer.create(N * N * 4)
    local r = Random.new(#kind * 77 + k.cols)
    local rooms = {}
    for row = 0, k.rows - 1 do
        rooms[row] = {}
        local col = 0
        while col < k.cols do
            local on = r:NextNumber() < k.lit
            local many = if on then r:NextInteger(1, k.run) else 1
            local level = if on then 0.18 + 0.75 * r:NextNumber() ^ 1.6 else 0
            local cool = r:NextNumber() < 0.24
            for c = col, math.min(k.cols - 1, col + many - 1) do rooms[row][c] = { level, cool, r:NextNumber(0.75, 1.2), r:NextNumber() < 0.35 } end
            col += many
        end
    end
    local cw, ch = N / k.cols, N / k.rows
    for y = 0, N - 1 do
        local row = math.min(k.rows - 1, floor(y / ch))
        local fy = (y - row * ch) / ch
        for x = 0, N - 1 do
            local col = math.min(k.cols - 1, floor(x / cw))
            local fx = (x - col * cw) / cw
            local dx, dy = math.abs(fx - 0.5) * 2, math.abs(fy - 0.5) * 2
            local at = (y * N + x) * 4
            local dirt = 0.9 + 0.12 * math.noise(x / 21, y / 34, 3.3) + 0.08 * math.noise(x / 5, y / 5, 9.1)
            local cr, cg, cb, lit = 0, 0, 0, false
            if dx < k.pane[1] and dy < k.pane[2] then
                local room = rooms[row][col]
                local level = room[1]
                if level > 0 then
                    local w = k.warm
                    local top = 0.72 + 0.28 * (1 - fy) -- lamps hang from the ceiling
                    if room[4] and dx > k.pane[1] * 0.45 then top *= 0.45 end -- a curtain
                    local a = level * top
                    if room[2] then cr, cg, cb = 188 * a, 214 * a, 236 * a else cr, cg, cb = w[1] * a, w[2] * a, w[3] * a end
                    lit = true
                else
                    local s = room[3] * (1.12 - 0.3 * fy)
                    cr, cg, cb = k.glass[1] * s, k.glass[2] * s, k.glass[3] * s
                end
                if dx > k.pane[1] - 0.09 and kind ~= "Glass" then cr, cg, cb, lit = cr * 0.35, cg * 0.35, cb * 0.35, false end -- the frame lies in shadow
            else
                local s = dirt
                if k.brick then
                    local line = floor(y / 4)
                    local bx = (x + (line % 2) * 5) % 10
                    if y % 4 == 0 or bx == 0 then s *= 1.16 else s *= 0.9 + 0.2 * math.noise(line * 3.7, floor((x + (line % 2) * 5) / 10) * 5.1, 1.7) end
                end
                cr, cg, cb = k.wall[1] * s, k.wall[2] * s, k.wall[3] * s
                if k.frame and dx < k.pane[1] + 0.16 and (fy > 0.5 + k.pane[2] / 2 and fy < 0.5 + k.pane[2] / 2 + 0.09) then cr, cg, cb = 172 * dirt, 164 * dirt, 148 * dirt end -- a sill
                if fy > 0.95 then cr, cg, cb = cr * 0.72, cg * 0.72, cb * 0.72 end -- the shadow line of every storey
                if k.rail and fy > 0.72 and fy < 0.95 then cr, cg, cb = cr * 0.86, cg * 0.87, cb * 0.9 end
            end
            local ink = math.clamp(floor(cb), 0, 255) * 65536 + math.clamp(floor(cg), 0, 255) * 256 + math.clamp(floor(cr), 0, 255)
            buffer.writeu32(color, at, 0xFF000000 + ink)
            buffer.writeu32(glow, at, if lit then 0xFF000000 + ink else 0)
        end
    end
    return { wall = color, rooms = glow }
end
-- The pictures of one kind of wall, painted once for the whole client.
local function skin(kind: string): any
    local a = assets()
    local maps: any = {}
    for slot, b in paint(kind) do
        local image = a:CreateEditableImage({ Size = V2(N, N) })
        if not image then error("picture budget reached at " .. kind) end
        image:WritePixelsBuffer(Vector2.zero, V2(N, N), b)
        maps[slot] = Content.fromObject(image)
        table.insert(F_.kept, image) -- a picture nobody holds is thrown away and the wall goes blank
    end
    return maps
end
local SIDES = { "Front", "Back", "Left", "Right" }
local function lay(p: BasePart, kind: string, maps: any, n: number)
    local k = F_.kinds[kind]
    for i, side in SIDES do
        local w = if i <= 2 then p.Size.X else p.Size.Z
        -- whole windows only: the front is stretched by a few per cent instead of cutting one in half
        local cols, rows = math.max(1, math.round(w / k.wide * k.cols)), math.max(1, math.round(p.Size.Y / k.high * k.rows))
        for layer, picture in { maps.wall, maps.rooms } do
            local t: any = Instance.new("Texture")
            t.Face = (Enum.NormalId :: any)[side]
            t.StudsPerTileU, t.StudsPerTileV = w / cols * k.cols, p.Size.Y / rows * k.rows
            t.OffsetStudsU, t.OffsetStudsV = (n * 5 + i * 3) % k.cols * w / cols, (n * 7 + i) % k.rows * p.Size.Y / rows
            t.ZIndex = layer
            t.TextureContent = picture
            if layer == 2 then t.Color3 = F_.shine end -- brighter than white: rooms with the light on stay bright when the street is dark
            t.Parent = p
        end
    end
end
-- Four fronts for a body. The first of its kind waits a few frames until the pictures are painted.
function F_.dress(p: BasePart, kind: string, n: number)
    if not F_.ready() then return end
    local have = F_.cache[kind]
    if type(have) == "table" and have.maps then
        pcall(lay, p, kind, have.maps, n)
        return
    end
    if have == false then return end
    if have then
        table.insert(have.wait, { p, n })
        return
    end
    have = { wait = { { p, n } } }
    F_.cache[kind] = have
    task.spawn(function()
        task.wait()
        local ok, maps = pcall(skin, kind)
        if not ok then
            warn("Facade " .. kind .. ": " .. tostring(maps))
            F_.cache[kind] = false
            return
        end
        have.maps = maps
        for _, w in have.wait do -- a front that cannot be hung leaves a plain wall, never a missing city
            local fine, why = pcall(function() if w[1].Parent then lay(w[1], kind, maps, w[2]) end end)
            if not fine then
                warn("Facade " .. kind .. ": " .. tostring(why))
                break
            end
        end
        have.wait = nil
    end)
end
return F_
