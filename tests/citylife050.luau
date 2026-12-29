-- The city that breaks, without the engine: layout, cars and lamps under feet, the five states of a house, thirty matches, no part left over.
-- lune run tests/citylife050        Logic only. How it looks is seen in Studio.
local Stage = require("./rc_stage")
local V = Stage.rb.Vector3.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 15 then print("FAIL", what) end
    end
end
local W = Stage.new()
local Life, Dress = W.load("CityLife"), W.load("CityDress")
local function finite(cf) local x = cf.Position return x.X == x.X and x.Y == x.Y and x.Z == x.Z and x.Magnitude < 5000 end
local root = W.node and W.node("Folder") or { ClassName = "Folder" }
local lit = 0
local cities = {
    NewYork = function() return Dress.newYork(root) end,
    Shanghai = function() return Dress.shanghai(root, function(_, p) lit += 1 return p end) end,
}
for name, build in cities do
    local before = #W.parts
    local life = build()
    local made = #W.parts - before
    local houses, n = {}, 0
    for id, h in life.houses do
        houses[id] = h
        n += 1
        check(#h.lower > 1 and #h.upper > 1, `{name} {id} has two halves`)
        check(h.split > 4 and h.split < h.h, `{name} {id} breaks between ground and roof`)
        for _, s in { { 0, 47, 24 }, { 0, -111, 18 }, { 0, 82, 24 }, { -86, 90, 6 }, { 90, 90, 6 } } do -- where machines start, turn, and where the convoy drives
            check(math.abs(s[1] - h.x) > h.w / 2 + s[3] or math.abs(s[2] - h.z) > h.d / 2 + s[3], `{name} {id} stands clear of {s[1]},{s[2]}`)
        end
    end
    print(string.format("%s: %d parts, %d houses, %d things that break, %d cars on the road", name, made, n, #life.props, #life.moving))
    check(n >= 6, name .. " has six houses that fall")
    check(made < 7000, name .. " stays under 7000 parts")
    check(#life.props > 40 and #life.moving >= 8, name .. " lives")

    -- cars drive on their lanes and stop for a machine
    local c = life.moving[1]
    local lane = life.lanes[c.lane]
    for _ = 1, 60 do life:step(1 / 60, {}) end
    local a = c.along
    for _ = 1, 60 do life:step(1 / 60, {}) end
    check(c.along ~= a, name .. " traffic moves")
    local wayX, wayZ = lane[3] - lane[1], lane[4] - lane[2]
    local long = math.sqrt(wayX ^ 2 + wayZ ^ 2)
    local function block() return { { id = "m1", x = lane[1] + wayX * c.along + wayX / long * 12, z = lane[2] + wayZ * c.along + wayZ / long * 12, r = 5 } } end
    local still = block()
    for _ = 1, 240 do life:step(1 / 60, still) end
    a = c.along
    for _ = 1, 60 do life:step(1 / 60, still) end
    check(math.abs(c.along - a) * long < 0.5, name .. " a car stops for a machine: " .. math.abs(c.along - a) * long)

    -- a foot flattens a car once, a lamp falls away from it
    local car, lamp
    for _, p in life.props do
        if p.kind == "Car" then car = car or p elseif p.kind == "Lamp" then lamp = lamp or p end
    end
    life:tread(car.x, car.z, 2.6)
    check(car.state == 3 and car.parts[1][1].Size.Y < car.sizes[1].Y * 0.5, name .. " car is flat")
    local flat = car.parts[1][1].Size
    life:tread(car.x, car.z, 2.6)
    check(car.parts[1][1].Size == flat, name .. " a flat car does not get flatter")
    life:tread(lamp.x - 1, lamp.z, 2.6)
    for _ = 1, 120 do life:step(1 / 60, {}) end
    check(lamp.state == 2 and lamp.parts[2][1].CFrame.UpVector.Y < 0.2, name .. " lamp lies on the ground")
    -- a great blow throws what is near and comes to rest
    life:hit(V(car.x, 6, car.z + 6), V(0, 0, -1), 1.5, 40)
    for _ = 1, 360 do life:step(1 / 60, {}) end
    for _, p in life.props do
        check(p.state ~= 1, name .. " everything comes to rest: " .. p.kind)
        for _, e in p.parts do check(finite(e[1].CFrame), name .. " a place that exists") end
    end

    -- each house through its states, in order, and only ever forward
    for id, h in houses do
        local seen, last = {}, h.state
        for _ = 1, 24 do
            life:strike(h, V(h.x + h.w / 2, 12, h.z), V(-1, 0, 0), 18)
            check(h.state >= last, `{name} {id} never heals in a fight`)
            last = h.state
            seen[h.state] = true
            for _ = 1, 30 do life:step(1 / 60, {}) end
        end
        check(h.state == 4 and seen[1] and seen[2] and seen[3], `{name} {id} goes through every state`)
        for _ = 1, 480 do life:step(1 / 60, {}) end
        local top = -1e9
        for _, set in { h.lower, h.upper } do
            for _, p in set do
                check(finite(p.CFrame), `{name} {id} finite`)
                if p.Size.Y > 15 then top = math.max(top, p.CFrame.Position.Y + p.Size.Y / 2) end
            end
        end
        check(top < h.split * 0.35, `{name} {id} is down: {top}`)
    end
    -- two blows in the same moment are one
    life:reset()
    local h = houses[next(houses)]
    life:strike(h, V(h.x, 12, h.z + h.d / 2), V(0, 0, -1), 20)
    local d = h.damage
    life:strike(h, V(h.x, 12, h.z + h.d / 2), V(0, 0, -1), 20)
    check(h.damage == d and d > 0, name .. " one blow counts once")

    -- thirty matches: whole again every time, nothing left over
    life:reset()
    local function alive() local k = 0 for _, p in W.parts do if not p.dead then k += 1 end end return k end
    local first, home = alive(), {}
    for id, x in houses do home[id] = x.lower[2].CFrame end
    for round = 1, 30 do
        for i = 1, 40 do
            local z = 60 - i * 5
            life:step(1 / 30, { { id = "m1", x = 40 + i, z = z, r = 5 }, { id = "foe", x = 70 + i * 0.6, z = z - 8, r = 6 } })
        end
        for _, x in houses do life:strike(x, V(x.x + x.w / 2, 10, x.z), V(-1, 0, 0), 150) end
        for _ = 1, 20 do life:step(1 / 30, {}) end
        life:reset()
        table.clear(life.heard)
    end
    check(alive() == first, `{name} no part is left over after thirty matches: {first} -> {alive()}`)
    for id, x in houses do
        check(x.state == 0 and x.damage == 0 and #x.wounds == 0, `{name} {id} is whole`)
        check((x.lower[2].CFrame.Position - home[id].Position).Magnitude < 1e-3, `{name} {id} stands where it stood`)
    end
    for _, p in life.props do check(p.state == 0, name .. " " .. p.kind .. " is whole") end
    life:Destroy()
end
check(lit > 5, "lamps that the blackout can switch off")
print(string.format("%s citylife050: %d/%d", if fails == 0 then "PASS" else "FAIL", count - fails, count))
if fails > 0 then require("@lune/process").exit(1) end
