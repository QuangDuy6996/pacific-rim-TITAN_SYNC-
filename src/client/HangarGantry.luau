--!strict
-- Hangar V5: the two service towers that close round the machine, seven decks each, and the bridge the pilots walk to the head. Eight places to work at,
-- from the soles to the visor. Flaps reach from every deck to the metal of the machine that really stands there; before it leaves they fold, the towers
-- roll apart and the bridge draws back.
local V, F, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M, CYL = Enum.Material, Enum.PartType.Cylinder
local G = {}
G.__index = G
G.levels = { 2.0, 5.5, 9.0, 12.5, 15.65, 18.45, 21.25 } -- ankles, shins, knees, hips, reactor, arms, shoulders; the eighth is the bridge. Heights where all four machines have metal
G.bridge = 24.4
G.reach = 2 -- how far a lens has to stay away from the decks on the side of the machine
G.inner, G.outer, G.front, G.back, G.roll = 10.6, 18.6, -3.4, 6.4, 7
local STEEL, DARK, PALE, YELLOW, RUST, BLACK, DECK = C3(70, 78, 86), C3(34, 38, 43), C3(120, 126, 130), C3(176, 128, 34), C3(104, 58, 40), C3(18, 20, 22), C3(30, 32, 35)
local WARM, COLD = C3(255, 196, 120), C3(150, 205, 235)

local function smooth(x: number): number
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
local function bar(list: { any }, a: Vector3, b: Vector3, r: number, color: Color3, mat: Enum.Material?)
    local d = b - a
    table.insert(list, { V(r, r, d.Magnitude), CFrame.lookAt((a + b) / 2, b, if math.abs(d.Unit.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0)), color, mat or M.Metal })
end

function G.new(set: any): any
    local self: any = setmetatable({ set = set, open = { L = 0, R = 0 }, speed = { L = 0, R = 0 }, fold = 0, out = 0, flaps = {}, clock = 0, lamps = {}, goal = { L = 0, R = 0, fold = 0, out = 0 }, lowest = { L = 1, R = 1 } }, G)
    for _, side in { "L", "R" } do
        local s = if side == "L" then -1 else 1
        local w: { any } = {}
        local function box(x: number, y: number, z: number, a: number, b: number, c: number, color: Color3, mat: Enum.Material?, turn: CFrame?, shape: any)
            table.insert(w, { V(a, b, c), F(s * x, y, z) * (turn or F()), color, mat or M.Metal, shape })
        end
        local x0, x1, z0, z1 = G.inner, G.outer, G.front, G.back
        local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
        -- wheels on a rail, a heavy foot, four columns, a head frame with the hoist
        for _, z in { z0 + 0.5, z1 - 0.5 } do
            box(mx, 0.35, z, x1 - x0 + 1, 0.5, 0.9, YELLOW:Lerp(RUST, 0.35))
            for _, x in { x0 + 0.6, mx, x1 - 0.6 } do box(x, 0.3, z, 0.7, 0.7, 0.7, BLACK, M.Metal, A(0, math.pi / 2, 0), CYL) end
            for _, x in { x0 + 0.25, x1 - 0.25 } do box(x, 14.2, z, 0.5, 28, 0.5, YELLOW:Lerp(RUST, 0.3)) end
            box(mx, 28.2, z, x1 - x0, 0.7, 0.5, YELLOW:Lerp(RUST, 0.3))
        end
        box(mx, 28.3, mz, 0.6, 0.6, z1 - z0, DARK)
        box(x0 + 1.4, 27.4, mz - 1.5, 1.4, 1, 1.2, STEEL)
        for k, y in G.levels do
            local tall = (G.levels[k + 1] or 27.9) - y
            box(mx, y - 0.12, mz, x1 - x0, 0.22, z1 - z0, DECK, M.Metal)
            box(mx, y - 0.32, z0 + 0.1, x1 - x0, 0.36, 0.2, YELLOW:Lerp(RUST, 0.25))
            box(x0 + 0.1, y - 0.32, mz, 0.2, 0.36, z1 - z0, YELLOW:Lerp(RUST, 0.25))
            -- rails in front and at the outside; at the machine only short pieces, the flaps are between them
            bar(w, V(s * x0, y + 0.62, z0 + 0.08), V(s * x1, y + 0.62, z0 + 0.08), 0.07, YELLOW)
            bar(w, V(s * x0, y + 0.34, z0 + 0.08), V(s * x1, y + 0.34, z0 + 0.08), 0.05, YELLOW)
            bar(w, V(s * (x1 - 0.08), y + 0.62, z0), V(s * (x1 - 0.08), y + 0.62, z1), 0.07, YELLOW)
            for i = 0, 3 do box(x0 + i * 2.65, y + 0.3, z0 + 0.08, 0.07, 0.65, 0.07, YELLOW) end
            box(mx, y + 0.04, z0 + 0.16, x1 - x0, 0.16, 0.04, C3(150, 40, 30)) -- toe board
            -- cross braces at the back and the outside, stairs along the outside
            if k < #G.levels then
                bar(w, V(s * (if k % 2 == 0 then x0 else x1), y, z1 - 0.2), V(s * (if k % 2 == 0 then x1 else x0), y + tall, z1 - 0.2), 0.22, DARK)
                local up = k % 2 == 1
                local a, b = V(s * (x1 - 1.1), y, if up then z0 + 1.2 else z1 - 1.4), V(s * (x1 - 1.1), y + tall, if up then z1 - 1.4 else z0 + 1.2)
                local d = b - a
                table.insert(w, { V(1.2, 0.12, d.Magnitude), CFrame.lookAt((a + b) / 2, b), C3(38, 40, 42), M.Metal })
                bar(w, a + V(-s * 0.6, 0.6, 0), b + V(-s * 0.6, 0.6, 0), 0.06, YELLOW)
            end
            -- a work lamp under every deck, warm at one side and cold at the other
            table.insert(w, { V(2.2, 0.1, 0.25), F(s * (x0 + 2.4), y - 0.3, z0 + 0.9), if k % 2 == 0 then COLD else WARM, M.Neon, light = if k == 2 or k == 5 or k == 7 then 1 else nil })
            -- what people leave on a deck
            if k % 3 == 1 then
                box(x0 + 5.0, y + 0.22, z1 - 1, 1.0, 0.44, 0.6, C3(150, 40, 32))
                box(x0 + 5.0, y + 0.47, z1 - 1, 0.9, 0.06, 0.5, DARK)
                box(x0 + 3.4, y + 0.3, z1 - 0.8, 0.6, 0.32, 0.32, C3(56, 92, 70), M.Metal, A(0, 0, math.pi / 2), CYL)
                box(x0 + 3.0, y + 0.3, z1 - 0.8, 0.6, 0.32, 0.32, C3(150, 76, 34), M.Metal, A(0, 0, math.pi / 2), CYL)
            elseif k % 3 == 2 then
                box(x0 + 4.4, y + 0.34, z1 - 0.9, 0.35, 0.7, 0.7, C3(170, 96, 34), M.Metal, A(0, 0.4, 0), CYL)
                box(x0 + 4.4, y + 0.34, z1 - 0.9, 0.42, 0.42, 0.42, BLACK, M.Metal, A(0, 0.4, 0), CYL)
                box(x0 + 2.2, y + 0.2, z1 - 0.9, 0.7, 0.4, 0.5, C3(74, 82, 62))
            else -- a control desk
                box(x0 + 3.2, y + 0.3, z1 - 0.8, 1.2, 0.6, 0.4, DARK)
                table.insert(w, { V(1.0, 0.5, 0.05), F(s * (x0 + 3.2), y + 0.85, z1 - 0.72) * A(-0.2, 0, 0), C3(70, 190, 215), M.Neon })
            end
            -- hoses and pipes climb at the outer columns
        end
        for i = 0, 2 do table.insert(w, { V(27, 0.24, 0.24), F(s * (x1 - 0.7 + i * 0.3), 14, z1 + 0.25) * A(0, 0, math.pi / 2), if i == 0 then C3(130, 50, 36) elseif i == 1 then PALE else C3(56, 92, 104), M.Metal, CYL }) end
        local g = set.mover("Wing" .. side, w)
        for i, d in w do
            if d.light then
                local l = Instance.new("PointLight")
                l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = d[3], 15, 1.5, false, g.parts[i][1]
                table.insert(set.lights, { part = g.parts[i][1], light = l, bright = 1.5, color = d[3] })
            end
        end
        -- one flap for each deck and each half of it; the length is set when a machine stands there
        for k in G.levels do
            for half = 1, 2 do
                local name = `Flap{side}{k}{half}`
                set.mover(name, { { V(1, 0.14, 2.1), F(), DECK, M.Metal }, { V(1, 0.06, 0.06), F(), YELLOW }, { V(0.12, 0.2, 2.1), F(), YELLOW:Lerp(BLACK, 0.2) } })
                self.flaps[name] = { name = name, s = s, side = side, k = k, y = G.levels[k], z = if half == 1 then 0 else 4.2, long = 0, up = 1 }
            end
        end
        local lamp = set.mover("WingLamp" .. side, { { V(0.5, 0.5, 0.5), F(s * (x0 + 0.3), 28.9, z0 + 0.5), C3(120, 60, 16), M.Neon } })
        local l = Instance.new("PointLight")
        l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = C3(255, 130, 34), 22, 0, false, lamp.parts[1][1]
        self.lamps[side] = { part = lamp.parts[1][1], light = l }
        set:put("Wing" .. side, F())
        set:put("WingLamp" .. side, F())
    end
    -- rails the towers roll on
    for _, z in { G.front + 0.5, G.back - 0.5 } do
        for _, s in { -1, 1 } do set.make.box(s * 18, 0.04, z, 17, 0.1, 0.35, PALE) end
    end
    -- ---- the bridge: from the control room to the back of the head. The far half stands, the near half slides into it.
    local y = G.bridge
    local mk = set.make
    local function span(add: (Vector3, CFrame, Color3, Enum.Material) -> (), z0: number, z1: number, wide: number, low: number)
        local mid, long = (z0 + z1) / 2, z1 - z0
        add(V(wide, 0.2, long), F(0, y - 0.1 - low, mid), DECK, M.Metal)
        for _, s in { -1, 1 } do
            add(V(0.18, 0.5, long), F(s * wide / 2, y - 0.3 - low, mid), YELLOW:Lerp(RUST, 0.25), M.Metal)
            add(V(0.07, 0.07, long), F(s * wide / 2, y + 0.66 - low, mid), YELLOW, M.Metal)
            add(V(0.05, 0.05, long), F(s * wide / 2, y + 0.36 - low, mid), YELLOW, M.Metal)
            add(V(0.06, 0.06, long), F(s * (wide / 2 - 0.12), y + 0.02 - low, mid), COLD, M.Neon)
            for i = 0, math.floor(long / 2.4) do add(V(0.07, 0.7, 0.07), F(s * wide / 2, y + 0.33 - low, z0 + 0.1 + i * 2.4), YELLOW, M.Metal) end
        end
        for i = 0, math.floor(long / 3) - 1 do add(V(wide * 1.25, 0.14, 0.14), F(0, y - 0.62 - low, z0 + 1.5 + i * 3) * A(0, 0, if i % 2 == 0 then 0.32 else -0.32), DARK, M.Metal) end
    end
    span(function(size, cf, color, mat) mk.put("Part", size, cf, color, mat) end, 21, 51, 3, 0.22)
    for _, s in { -1, 1 } do
        mk.box(s * 1.5, y / 2, 30, 0.6, y, 0.6, DARK)
        mk.box(s * 1.5, y / 2, 44, 0.6, y, 0.6, DARK)
    end
    mk.box(0, y + 1.2, 50.7, 2.2, 2.4, 0.3, BLACK)
    mk.box(0, y + 2.5, 50.6, 2.6, 0.2, 0.3, COLD, M.Neon)
    local near: { any } = {}
    span(function(size, cf, color, mat) table.insert(near, { size, cf, color, mat }) end, 4.6, 21.6, 2.3, 0)
    for i = 0, 3 do -- the folding tunnel that closes on the hatch
        for _, s in { -1, 1 } do table.insert(near, { V(0.12, 2 - i * 0.06, 0.3), F(s * (1.05 - i * 0.03), y + 0.95, 4.5 - i * 0.36), if i % 2 == 0 then BLACK else C3(52, 55, 60), M.Rubber }) end
        table.insert(near, { V(2.2 - i * 0.06, 0.12, 0.3), F(0, y + 1.95 - i * 0.03, 4.5 - i * 0.36), if i % 2 == 0 then BLACK else C3(52, 55, 60), M.Rubber })
    end
    table.insert(near, { V(2.4, 0.14, 0.14), F(0, y + 2.08, 4.9), WARM, M.Neon })
    local g = set.mover("Bridge8", near)
    local l = Instance.new("PointLight")
    l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = WARM, 14, 1.7, false, g.parts[#g.parts][1]
    table.insert(set.lights, { part = g.parts[#g.parts][1], light = l, bright = 1.7, color = WARM })
    set:put("Bridge8", F())
    return self
end

-- Where the tower of a side is now, seen from where it stands closed.
function G:shift(side: string): Vector3
    return V((if side == "L" then -1 else 1) * G.roll * self.open[side], 0, 0)
end
-- ---- the shape of the machine as the decks see it: slices through the outside points of every joint, at five heights over each deck ------------------------
local HIGH = { 0.15, 0.56, 0.7, 0.86, 1.2 }
local function envelope(list: { any }): { any } -- points { along, out }: the outer line over `along`
    table.sort(list, function(a, b) return a[1] < b[1] end)
    local line: { any } = {}
    for _, p in list do
        while #line >= 2 do
            local a, b = line[#line - 1], line[#line]
            if (b[1] - a[1]) * (p[2] - a[2]) - (b[2] - a[2]) * (p[1] - a[1]) < 0 then break end
            table.remove(line)
        end
        table.insert(line, p)
    end
    return line
end
local function read(line: { any }, along: number): number?
    for i = 2, #line do
        local a, b = line[i - 1], line[i]
        if along >= a[1] and along <= b[1] then return a[2] + (b[2] - a[2]) * (if b[1] - a[1] > 1e-6 then (along - a[1]) / (b[1] - a[1]) else 0) end
    end
    return nil
end
-- points: { [joint]: { Vector3 } } in the bay's frame. out(kind, k, i, along) -> how far out the metal is there, and whose it is. kind: "L", "R", "Back" or "Front".
function G.measure(points: { [string]: { Vector3 } }, pause: (() -> ())?): any
    local lines: { [string]: any } = {}
    for joint, list in points do
        for k, y in G.levels do
            for i, h in HIGH do
                local at = y + h
                local cut = {}
                for m = 1, #list - 1 do
                    local a = list[m]
                    for n = m + 1, #list do
                        local b = list[n]
                        if (a.Y - at) * (b.Y - at) < 0 then
                            local u = (at - a.Y) / (b.Y - a.Y)
                            table.insert(cut, { a.X + (b.X - a.X) * u, a.Z + (b.Z - a.Z) * u })
                        end
                    end
                end
                if #cut > 2 then
                    for kind, s in { L = -1, R = 1, Back = 0, Front = 2 } :: { [string]: number } do
                        local flat = table.create(#cut)
                        for n, c in cut do flat[n] = if s == 0 then { c[1], c[2] } elseif s == 2 then { c[1], -c[2] } else { c[2], c[1] * s } end
                        local key = `{kind}{k}.{i}`
                        lines[key] = lines[key] or {}
                        table.insert(lines[key], { joint = joint, line = envelope(flat) })
                    end
                end
            end
            if pause then pause() end
        end
    end
    return function(kind: string, k: number, i: number, along: number): (number, string?)
        local best, who = -1e9, nil
        for _, l in lines[`{kind}{k}.{i}`] or {} do
            local x = read(l.line, along)
            if x and x > best then best, who = x, l.joint end
        end
        return best, who
    end
end
-- Finds for every half of every deck the metal that can be reached from it, sets the flaps, and returns the places:
-- { side, s, k, half, joint, at, out, rest }. Halves without metal keep their flap folded.
-- Second: places on the front, where nobody stands but where covers and clamps sit.
function G:fit(points: { [string]: { Vector3 } }, pause: (() -> ())?): ({ any }, { any })
    local out = G.measure(points, pause)
    local new: { [any]: any } = {}
    local list = {}
    local function widest(kind: string, k: number, along: number, wide: number, low: boolean?): number
        local x = -1e9
        for i = 1, if low then 1 else #HIGH do for _, d in { -wide, 0, wide } do x = math.max(x, (out(kind, k, i, along + d))) end end
        return x
    end
    -- the best height to touch at this place, or nothing when something above or below sticks out further than an arm can go round
    local function touch(kind: string, k: number, along: number): (number?, number, string?)
        local full = widest(kind, k, along, 0.3)
        for _, i in { 3, 2, 4 } do
            local x, joint = out(kind, k, i, along)
            if joint and full - x < 0.16 then return x, HIGH[i], joint end
        end
        return nil, 0, nil
    end
    for k, y in G.levels do
        for _, side in { "L", "R" } do
            local s = if side == "L" then -1 else 1
            local one, two = self.flaps[`Flap{side}{k}1`], self.flaps[`Flap{side}{k}2`]
            new[one], new[two] = { 0, one.z }, { 0, two.z }
            if pause then pause() end
            local free = G.back - 1.2 - 1.05
            -- behind the machine
            local best, score = nil, -1e9
            for x = if k == 7 then 1.4 else 0.6, 4.2, 0.4 do
                local z, h, joint = touch("Back", k, s * x)
                if z and z > -1.5 then
                    local front = -1e9
                    for u = x - 0.5, 8.5, 0.5 do front = math.max(front, widest("Back", k, s * u, 0, true)) end
                    local zed = math.max(front + 1.2, z + 0.55)
                    local q = -math.abs(x - 2.2) - math.abs(zed - z - 1) * 0.6
                    if zed <= G.back - 1.2 and z + 0.5 >= zed - 1.0 and q > score then best, score = { x, z, h, joint, zed }, q end
                end
            end
            if best then
                local zed = math.max(best[5], G.front + 1.2)
                new[two] = { G.inner - (best[1] - 0.5), zed }
                free = zed - 1.1
                table.insert(list, { side = side, s = s, k = k, half = 2, joint = best[4], at = V(s * best[1], y + best[3], best[2]), out = V(0, 0, 1), rest = V(s * (G.inner + 1.7), y, zed) })
            end
            -- beside it
            best, score = nil, -1e9
            for z = G.front + 1.2, math.min(2.4, free - 1.05), 0.4 do
                local x, h, joint = touch(side, k, z)
                if x and x > 1.2 then
                    local edge = widest(side, k, z, 0.95, true) -- the flap ends before the metal at its own height
                    for _, d in { -0.5, 0.5 } do edge = math.max(edge, widest(side, k, z + d, 0, true)) end
                    edge = math.max(edge + 0.14, x - 0.1)
                    local q = x - math.abs(z + 0.4) * 0.3
                    if q > score and edge < x + 0.3 then best, score = { x, z, h, joint, edge }, q end
                end
            end
            if best then
                new[one] = { math.max(0, G.inner - best[5]), best[2] }
                table.insert(list, { side = side, s = s, k = k, half = 1, joint = best[4], at = V(s * best[1], y + best[3], best[2]), out = V(s, 0, 0), rest = V(s * (G.inner + 1.7), y, best[2]) })
            end
        end
    end
    local front = {}
    for k = 2, 7 do
        for _, x in { -2.6, -1.5, 1.5, 2.6 } do
            for _, i in { 2, 4 } do
                local z, joint = out("Front", k, i, x)
                local l, r, low, high = out("Front", k, i, x - 0.45), out("Front", k, i, x + 0.45), out("Front", k, 1, x), out("Front", k, 5, x)
                -- a place for a plate: metal on all sides of it, and no edge between
                if joint and z > 0 and math.abs(r - l) < 0.9 and math.abs(high - low) < 1.2 and math.abs((l + r) / 2 - z) < 0.3 then
                    table.insert(front, { k = k, joint = joint, at = V(x, G.levels[k] + HIGH[i], -z), out = V(l - r, (low - high) * 0.857, -0.9).Unit })
                end
            end
        end
    end
    for _, flap in self.flaps do
        local g = self.set.movers[flap.name]
        flap.long, flap.zed = new[flap][1], new[flap][2]
        local long = math.max(flap.long, 0.4)
        g.parts[1][1].Size, g.parts[1][2] = V(long, 0.14, 2.1), F(-flap.s * long / 2, 0, 0)
        g.parts[2][1].Size, g.parts[2][2] = V(long, 0.06, 0.06), F(-flap.s * long / 2, 0.6, if flap.z > 1 then 1.02 else -1.02)
        g.parts[3][2] = F(-flap.s * long, 0.02, 0)
        g.cf = nil
    end
    table.sort(list, function(a, b) return if a.k ~= b.k then a.k < b.k elseif a.side ~= b.side then a.side < b.side else a.half < b.half end)
    return list, front
end
-- goal: L, R 0 closed .. 1 rolled away; fold 0 flaps down .. 1 up; out 0 bridge at the head .. 1 drawn back. Heavy things: they start and stop slowly.
function G:step(dt: number, moving: ((string, Vector3) -> ())?)
    self.clock += dt
    local set, goal = self.set, self.goal
    local up = if self.open.L > 0.01 or self.open.R > 0.01 then 1 else goal.fold -- a flap comes down only when its tower stands at the machine
    self.fold += math.clamp(up - self.fold, -dt / 1.6, dt / 1.6)
    self.out += math.clamp(goal.out - self.out, -dt / 2.6, dt / 2.6)
    -- every flap goes up on its own, from the top deck to the lowest, but not while somebody is on it (load: HangarPeople says so)
    self.lowest.L, self.lowest.R = 1, 1
    for _, flap in self.flaps do
        local k = if flap.long <= 0 then 1 else math.max(if flap.block then 1 else 0, smooth(self.fold * 2.2 - (7 - flap.k) * 0.17 - (if flap.z > 1 then 0.08 else 0)))
        if flap.load and k > flap.up then k = flap.up end
        flap.up += math.clamp(k - flap.up, -dt / 0.9, dt / 0.75)
        self.lowest[flap.side] = math.min(self.lowest[flap.side], flap.up)
    end
    for _, side in { "L", "R" } do
        local s = if side == "L" then -1 else 1
        local want = if goal[side] > self.open[side] and self.lowest[side] < 0.9 then self.open[side] else goal[side] -- never with a flap down
        local d = want - self.open[side]
        local v = self.speed[side]
        local top = math.clamp(math.sqrt(math.abs(d) * 2 * 0.4), 0, 0.42) * (if d < 0 then -1 else 1) -- brakes in time
        local before = v
        v += math.clamp(top - v, -0.5 * dt, 0.5 * dt)
        if math.abs(d) < 0.002 and math.abs(v) < 0.03 then
            if math.abs(before) > 0 and moving then moving("stop", V(s * (G.inner + G.roll * want), 1, 3)) end
            self.open[side], v = want, 0
        else
            if before == 0 and math.abs(v) > 0 and moving then moving("start", V(s * (G.inner + G.roll * self.open[side]), 1, 3)) end
            self.open[side] += v * dt
        end
        local jolt = (v - before) / math.max(dt, 1e-3)
        self.lean = (self.lean or { L = 0, R = 0 })
        self.lean[side] += (jolt * 0.010 - self.lean[side]) * (1 - math.exp(-7 * dt))
        self.speed[side] = v
        local cf = F(self:shift(side)) * A(0, 0, s * self.lean[side])
        set:put("Wing" .. side, cf)
        set:put("WingLamp" .. side, cf)
        local lamp = self.lamps[side]
        local on = if v ~= 0 or self.fold > 0.02 and self.fold < 0.98 then (0.5 + 0.5 * math.sin(self.clock * 9 + s)) ^ 2 else 0
        lamp.light.Brightness = 4 * on
        lamp.part.Color = C3(110, 52, 14):Lerp(C3(255, 150, 60), on)
        for _, flap in self.flaps do
            if flap.side == side then
                set:put(flap.name, cf * F(s * G.inner, flap.y - 0.08, flap.zed or flap.z) * A(0, 0, -s * 1.52 * smooth(flap.up)))
            end
        end
    end
    set:put("Bridge8", F(0, 0, 16.2 * smooth(self.out)))
end
-- At once, without a picture of the way there. away: the towers have already rolled off.
function G:set_(away: boolean)
    local n = if away then 1 else 0
    self.open.L, self.open.R, self.fold, self.out = n, n, n, n
    self.speed.L, self.speed.R = 0, 0
    self.goal.L, self.goal.R, self.goal.fold, self.goal.out = n, n, n, n
    for _, flap in self.flaps do flap.up, flap.load, flap.block = if away or flap.long <= 0 then 1 else 0, nil, nil end
end
-- Everything stands still: nothing of it has to be placed.
function G:still(): boolean
    return self.speed.L == 0 and self.speed.R == 0
end
return G
