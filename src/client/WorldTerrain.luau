--!strict
-- Real ground and real water for the battlefields, made of the engine's own voxels: limestone towers that rise out of the bay, the sea, the rivers.
-- Everything is computed here, no assets. Without an engine (command line tests) ready() is false and the maps keep their old solid shapes.
local T: any = {}
local V, F, C3 = Vector3.new, CFrame.new, Color3.fromRGB
local M = Enum.Material
local noise = math.noise
local STEP = 4

local function terrain(): any
    local ok, t = pcall(function() return (workspace :: any).Terrain end)
    if not ok or typeof(t) ~= "Instance" then return nil end
    return t
end
function T.ready(): boolean
    return terrain() ~= nil and T.off ~= true
end
T.swell = nil :: ((number, number) -> number)? -- how much higher the sea stands at a point than at rest, while bodies move in it (BodyWater)
T.sea = nil -- how high the water stands where the machines fight; nil on dry land
function T.clear()
    T.sea = nil
    local t = terrain()
    if t then t:Clear() end
    T.turn = (T.turn or 0) + 1
end
-- look: { color, clear 0..1, mirror 0..1, wave, speed }
function T.water(look: any)
    local t = terrain()
    if not t then return end
    t.WaterColor, t.WaterTransparency, t.WaterReflectance = look.color, look.clear, look.mirror
    t.WaterWaveSize, t.WaterWaveSpeed = look.wave, look.speed
end
function T.tint(list: { [any]: Color3 })
    local t = terrain()
    if not t then return end
    for m, c in list do t:SetMaterialColor(m, c) end
end
-- box: centre, size
function T.fill(at: Vector3, size: Vector3, material: Enum.Material)
    local t = terrain()
    if t then t:FillBlock(F(at), size, material) end
end

-- One tower of limestone, asked at a point: more than 0 is inside, in studs. Undercut by the tide, steep, fluted by rain, round on top.
local function tower(p: any, x: number, y: number, z: number): number
    local dx, dz = (x - p.x) / p.wide, (z - p.z)
    local r = math.sqrt(dx * dx + dz * dz)
    local u = y / p.h
    if u >= 1.05 then return -8 end
    local wall
    if y < 7 then
        wall = 0.8 + 0.2 * math.abs(y - 1.5) / 5.5 -- the notch the sea has cut
    else
        wall = 1.03 - 0.34 * math.clamp(u, 0, 1) ^ 1.5
    end
    local s = p.seed
    local crown = 0.7 + noise(x / 13 + s, z / 13 - s, 0.5) * 0.36 -- the top is broken into heads and gaps, no two at the same height
    if u > crown then
        local k = math.clamp((u - crown) / 0.3, 0, 1)
        wall *= math.sqrt(math.max(0, 1 - k * k))
    end
    local step = math.sin(y / 6.5 + noise(x / 20, z / 20, s) * 6) * 0.035 -- ledges between the beds of the rock
    local rough = noise(x / 24 + s, y / 70, z / 24 - s) * 0.5 + noise(x / 8.6, y / 64 + s, z / 8.6) * 0.36 + noise(x / 5.2 + s, y / 11, z / 5.2) * 0.12 + step
    return p.r * wall * (1 + rough) - r
end
-- list: { { x, z, r, h, seed, wide? } } towers of one island. sea: height of the water. Writes one block of voxels.
function T.island(list: { any }, sea: number)
    local t = terrain()
    if not t then return end
    local lo, hi = V(1e9, 0, 1e9), V(-1e9, 0, -1e9)
    for _, p in list do
        p.wide = p.wide or 1
        local w = p.r * 1.55 + 6
        lo = V(math.min(lo.X, p.x - w * p.wide), -12, math.min(lo.Z, p.z - w))
        hi = V(math.max(hi.X, p.x + w * p.wide), math.max(hi.Y, p.h * 1.06 + 8), math.max(hi.Z, p.z + w))
    end
    local region = Region3.new(lo, hi):ExpandToGrid(STEP)
    local corner, size = region.CFrame.Position - region.Size / 2, region.Size / STEP
    local nx, ny, nz = math.round(size.X), math.round(size.Y), math.round(size.Z)
    local mats, occ = table.create(nx), table.create(nx)
    local function dense(x: number, y: number, z: number): number
        local best = -8
        for _, p in list do best = math.max(best, tower(p, x, y, z)) end
        return best
    end
    for ix = 1, nx do
        local mx, ox = table.create(ny), table.create(ny)
        for iy = 1, ny do mx[iy], ox[iy] = table.create(nz), table.create(nz) end
        local x = corner.X + (ix - 0.5) * STEP
        for iz = 1, nz do
            local z = corner.Z + (iz - 0.5) * STEP
            local above = -8
            for iy = ny, 1, -1 do
                local y = corner.Y + (iy - 0.5) * STEP
                local d = dense(x, y, z)
                local o = math.clamp(d / STEP + 0.5, 0, 1)
                if o <= 0.02 then
                    local wet = math.clamp((sea - (y - STEP / 2)) / STEP, 0, 1)
                    mx[iy][iz], ox[iy][iz] = if wet > 0 then M.Water else M.Air, wet
                else
                    local open = d - above -- how much further out this cell reaches than the one above it: 0 on a cliff, great on a ledge
                    local green = noise(x / 11 + 7, y / 34, z / 11) + noise(x / 6, y / 8, z / 6 + 3) * 0.7
                    local m = M.Limestone
                    if y < sea + 3.5 then m = M.Basalt
                    elseif above <= -0.6 or open > 2.2 then m = M.LeafyGrass
                    elseif green > 0.12 + 0.3 * math.clamp(1 - y / 26, 0, 1) then m = M.LeafyGrass
                    elseif green < -0.42 then m = M.Slate end
                    mx[iy][iz], ox[iy][iz] = m, o
                end
                above = d
            end
        end
        mats[ix], occ[ix] = mx, ox
    end
    t:WriteVoxels(region, STEP, mats, occ)
end
-- Builds the islands one after the other, near ones first, a few milliseconds a frame: nobody waits for the horizon.
function T.islands(groups: { { any } }, sea: number, done: (() -> ())?)
    T.turn = (T.turn or 0) + 1
    local turn = T.turn
    task.spawn(function()
        local began = os.clock()
        for _, g in groups do
            if T.turn ~= turn then return end
            T.island(g, sea)
            if os.clock() - began > 0.012 then
                task.wait()
                began = os.clock()
            end
        end
        if done then done() end
    end)
end
return T
