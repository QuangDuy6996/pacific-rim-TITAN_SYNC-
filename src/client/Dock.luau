--!strict
-- The bay that holds the chassis for the launch shot: a jaw on each ankle, an arm on each shoulder and their lamps.
-- Every part is made once and parked out of sight. They stand where the match put the chassis, let go while the
-- camera looks, and are gone when the shot ends or is cut short. The match itself never waits for them.
local W = require(script.Parent.Port)

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local steel = Color3.fromHex("31465a")
local frame = Color3.fromHex("1b2a3b")
local locked = Color3.fromHex("ffa53a")
local free = Color3.fromHex("52ffa0")
local AWAY = F(0, -200, 0)

local Dock = {}
Dock.release = 0.2 -- share of the shot after which the locks open
Dock.clear = 0.46 -- jaws and arms are fully open

-- Share k of a latch opening: quick, a little too far, then at rest.
local function snap(k: number): number
    local c = math.clamp(k, 0, 1)
    return 1 - (1 - c) ^ 3 * math.cos(c * 6)
end
local function smooth(k: number): number
    local c = math.clamp(k, 0, 1)
    return c * c * (3 - 2 * c)
end

function Dock.new()
    local folder = Instance.new("Folder")
    folder.Name = "Dock"
    folder.Parent = workspace
    local parts: { BasePart } = {}
    local frames: { CFrame } = {}
    local sizes: { Vector3 } = {}
    local lamps: { BasePart } = {}
    local rows: { any } = {}
    local function add(group: string, side: number, x: number, y: number, z: number, a: number, b: number, c: number, col: Color3, lamp: boolean?)
        local p = W.box(folder, V(a, b, c), AWAY, col, if lamp then Enum.Material.Neon else nil)
        table.insert(parts, p)
        table.insert(frames, AWAY)
        table.insert(sizes, p.Size)
        table.insert(rows, { group = group, side = side, at = F(side * x, y, z) })
        if lamp then
            table.insert(lamps, p)
        end
    end
    for _, i in ipairs({ -1, 1 }) do
        add("rail", i, 8.2, 0.5, 0, 3, 1, 13, frame)
        add("jaw", i, 6.3, 3.1, 0, 0.9, 2.8, 6.4, steel) -- along the shin
        add("jaw", i, 5.0, 3.1, -3.5, 3.2, 1.5, 0.9, steel) -- hooks before and behind the ankle
        add("jaw", i, 5.0, 3.1, 3.3, 3.2, 1.5, 0.9, steel)
        add("jaw", i, 7.2, 2.1, 0, 1.7, 1.2, 2.6, frame)
        add("jaw", i, 6.8, 4.3, 0, 0.3, 0.5, 4.6, locked, true)
        add("mast", i, 18.2, 11.5, -3, 1.8, 23, 2.4, frame)
        add("mast", i, 18.2, 21.5, -1.5, 2.2, 0.6, 0.6, locked, true)
        add("arm", i, 14.4, 18.6, 0, 6.4, 1.2, 1.8, steel)
        add("arm", i, 11.4, 18.6, 0.6, 0.8, 3.6, 4.6, frame)
    end
    local shown, open, scale = false, false, 1

    -- u is the progress of the shot, nil when there is none. x, z, yaw is where the chassis was locked in.
    return function(u: number?, x: number, z: number, yaw: number, size: number)
        if not u then
            if shown then
                shown = false
                for i in ipairs(parts) do
                    frames[i] = AWAY
                end
                workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
            end
            return
        end
        if not shown or size ~= scale then
            scale = size
            for i, p in ipairs(parts) do
                p.Size = sizes[i] * size
            end
            open = true -- forces the lamps back to locked
        end
        local now = u >= Dock.release
        if now ~= open or not shown then
            open = now
            for _, p in ipairs(lamps) do
                p.Color = if now then free else locked
            end
        end
        shown = true
        local swing = snap((u - Dock.release) / (Dock.clear - Dock.release)) * 1.25
        local pull = smooth((u - Dock.release) / (Dock.clear - Dock.release)) * 5
        local fold = smooth((u - Dock.clear) / (0.92 - Dock.clear))
        local base = F(x, 0, z) * A(0, -yaw, 0)
        for i, row in ipairs(rows) do
            local side, cf = row.side, row.at
            if row.group == "jaw" then
                cf = F(side * 7.6, 1, 0) * A(0, 0, -side * swing) * F(-side * 7.6, -1, 0) * cf
            elseif row.group == "arm" then
                cf = F(side * pull, 0, 0) * cf
            end
            -- Then the whole bay sinks into the deck, masts first and outwards.
            local drop = if row.group == "jaw" or row.group == "rail" then fold * 9 else fold * 25
            cf = F(side * fold * (if drop > 9 then 5 else 1), -drop, 0) * cf
            frames[i] = base * (cf.Rotation + cf.Position * size)
        end
        workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
    end
end

return Dock
