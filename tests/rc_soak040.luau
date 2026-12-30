-- Whole matches through the real client, from the lobby to the report, the replay and the rematch.
-- Run: lune run tests/rc_soak040 [mode ... | mode@Map ... | dual]      No arguments: all nine modes and one match in Dual, two minutes.
-- A bot presses the keys a pilot would press and sees only what the client was sent. Not Studio, no frame rates.
local Stage = require("./rc_stage")
local rb = Stage.rb
local gKey = { KeyCode = rb.Enum.KeyCode.G, UserInputType = rb.Enum.UserInputType.Keyboard }
local RATE = 1 / 30

local function client(server, id, hero)
    local P: any = { down = {} }
    P.W = Stage.play(server, id, nil, function(w)
        if hero then
            Stage.hero(w)
        end
        local make = w.load("Hud")
        w.loaded.Hud = function(act, hold, keys)
            local hud = make(act, hold, keys)
            local paint = hud.paint
            hud.paint = function(d, ...)
                P.d = d
                return paint(d, ...)
            end
            P.act = act
            return hud
        end
    end)
    return P
end

-- Nothing on the screen may show a missing or impossible value, and nothing may leave the numbers.
local function inspect(P, when)
    for _, n in P.W.nodes do
        local text = rawget(n, "Text")
        if not n.dead and type(text) == "string" then
            for _, bad in { "%f[%a]nil%f[%A]", "%f[%a]nan%f[%A]", "%f[%a]inf%f[%A]", "table: ", "function: " } do
                assert(not string.find(text, bad), ("%s: a label reads '%s'"):format(when, text))
            end
        end
    end
    local p = P.W.workspace.CurrentCamera.CFrame.Position
    assert(p.X == p.X and p.Magnitude < 5000, when .. ": the camera is lost")
    for _, part in P.W.parts do
        local cf = rawget(part, "CFrame")
        if cf and not part.dead then
            assert(cf.X == cf.X and cf.Y == cf.Y and cf.Z == cf.Z, when .. ": a part is lost")
        end
    end
end

local function match(mode, pair, place)
    math.randomseed(mode)
    local fancy = mode % 2 == 1 -- odd modes: Cinema and the imported hero, even ones: Lite and the built-in chassis
    local server = Stage.server()
    local C, crew = server.C, { client(server, 1, fancy) }
    if pair then
        crew[2] = client(server, 2, fancy)
    end
    local function run(seconds, each)
        for _ = 1, math.floor(seconds / RATE + 0.5) do
            server.beat(1 / 60)
            server.beat(1 / 60)
            for _, P in crew do
                P.W.run.render(RATE)
            end
            if each then
                each()
            end
        end
    end
    run(1.2)
    for _ = 2, mode do
        crew[1].act("Contract") -- the lobby shares one contract
        run(0.3)
    end
    for _ = 1, if place then 3 else 0 do
        if crew[1].d.map ~= place then crew[1].act("Map") end
        run(0.3)
    end
    for _, P in crew do
        assert(not place or P.d.map == place, "the pilots see different places")
        if fancy then
            P.W.press("L")
        end
    end
    if pair then
        crew[1].act("Seat")
        crew[2].act("Seat")
        run(0.1)
        crew[2].act("Seat")
        run(0.3)
    end
    for _, P in crew do
        P.W.press("Return")
    end
    run(if pair then 7 else 1)
    local s = server.s
    assert(s and s.status == "Play" and s.mode == mode, "no match in mode " .. mode)
    assert(s.map == (place or C.map[mode]) and s.town.map == s.map and crew[#crew].d.s.map == s.map, "another place than the one picked")
    assert(#s.mechs == 1 and (not pair or crew[2].W.pilot.data.seat == "Right"), "no pair")

    -- In Dual each command goes to the seat that owns it.
    local function who(k)
        return if pair and C.right[k] then crew[2] else crew[1]
    end
    local function act(k)
        who(k).act(k)
    end
    local function steer(x, z)
        local P = crew[1]
        local q = P.d.s
        local m, e = q.mechs[P.d.index], q.enemy
        local fx, fz = e.x - m.x, e.z - m.z
        local n = math.max(0.01, math.sqrt(fx * fx + fz * fz))
        fx, fz = fx / n, fz / n
        local ahead, right = x * fx + z * fz, z * fx - x * fz
        for k, on in { W = ahead > 0.4, S = ahead < -0.4, D = right > 0.4, A = right < -0.4 } do
            if P.down[k] ~= on then
                P.down[k] = on
                P.W.key(k, on)
            end
        end
    end
    local seen, n, answered, held, broken = {}, 0, -1, false, 0
    local function pilot()
        local q = crew[1].d.s
        if not q or q.status ~= "Play" then
            return
        end
        n += 1
        local m, e, t = q.mechs[crew[1].d.index], q.enemy, q.t
        seen["foe " .. e.kind] = true
        seen[e.state] = true
        seen[m.mode] = true
        seen.convoy = seen.convoy or (q.convoy and q.convoy.state == "Come")
        seen.crisis = seen.crisis or q.crisis > t
        seen.vote = seen.vote or q.voting > t
        local off = 0
        for _, plate in e.plates do
            off += if plate <= 0 then 1 else 0
        end
        broken = math.max(broken, off)
        if n % 60 == 0 then
            for i, P in crew do
                inspect(P, ("mode %d, %.0f s, pilot %d"):format(mode, t, i))
            end
        end
        local dx, dz = e.x - m.x, e.z - m.z
        local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
        local x, z = 0, 0
        if d > 26 then
            x, z = dx / d, dz / d
        end
        local function toward(px, pz)
            local ax, az = px - m.x, pz - m.z
            local len = math.max(1, math.sqrt(ax * ax + az * az))
            x, z = ax / len, az / len
            return len
        end
        if q.crisis > t then
            toward(80, -85)
        elseif q.mode == 4 and q.saved < 3 and (q.wave == 5 or e.hp <= 0) then
            toward(q.rescue.x, q.rescue.z)
        elseif q.mode == 5 and q.cart < 90 then
            if toward(q.cart, 62) < 12 then
                x, z = 0, 0
            end
        elseif q.add then
            if toward(q.add.x, q.add.z) <= 100 then
                x, z = 0, 0
                if n % 30 == 0 then
                    act("Gun")
                end
            end
        elseif e.hp > 0 and e.x ^ 2 + (e.z - 144) ^ 2 < 60 ^ 2 and d < 40 then
            toward(e.x, math.min(140, e.z + 24))
        end
        steer(x, z)
        if q.voting > t and n % 30 == 0 then
            for _, P in crew do
                P.W.press(if mode % 2 == 0 then "One" else "Two")
            end
        end
        if m.hp < m.max - 100 and n % 15 == 0 then
            crew[1].W.press("H")
        end
        if not held and m.window > t then
            held = true
            for _, P in crew do
                P.W.uis.InputBegan.fire(gKey, false)
            end
        elseif held and (m.window <= t or (m.stableAt and t >= m.stableAt)) then
            held = false
            if pair then
                crew[2].W.key("D", true) -- Right picks the side while letting go
            end
            for i = #crew, 1, -1 do
                crew[i].W.uis.InputEnded.fire(gKey, false)
            end
            if pair then
                crew[2].W.key("D", false)
            end
        end
        if q.wave == 5 and q.branch == "Rail" and n % 30 == 0 then
            act("Cannon")
        end
        local threat = e.hp > 0 and (e.state == "Wind" or e.state == "Dive")
        local inside = (m.x - (e.tx or 0)) ^ 2 + (m.z - (e.tz or 0)) ^ 2 < ((e.radius or 0) + 3) ^ 2
        if threat and inside and e.untilAt - t < 0.35 and answered ~= e.untilAt then
            answered = e.untilAt
            if e.unblockable then
                steer(m.x - e.tx, m.z - e.tz)
                crew[1].W.press("LeftShift")
            else
                crew[1].W.press("Q")
            end
        elseif e.hp > 0 and n % 9 == 0 and not (threat and inside) then
            if q.mode == 7 and e.plates[m.target] <= 0 then
                act("Target")
            end
            if m.sync >= 100 and m.mode == "Normal" then
                for _, P in crew do
                    P.act("Drive")
                end
            elseif e.opened > t and m.energy >= 40 and m.heat < 65 and m.mode == "Normal" then
                for _, P in crew do
                    P.act("Burst")
                end
            elseif d > 33 then
                if m.energy >= 50 then
                    act("Gun")
                end
            elseif m.counter > t then
                act("Pull")
            else
                act(if m.chainKey == "Right" then "Left" else "Right")
            end
        end
    end
    while s.status == "Play" and s.t < (if mode == 9 then 60 else 1200) do
        run(1, pilot)
    end
    local name = C.modes[mode]
    if mode == 9 then
        assert(seen.Wind and seen.Normal, "the training foe never attacks")
        print(("     %s: %.0f s"):format(name, s.t))
        return
    end
    assert(s.status == "Win", ("%s ends in %s after %.0f s: %s"):format(name, s.status, s.t, s.tip))
    for _, k in { "Hot", "Lock", "Critical", "Stun", "Recover", "vote", "foe 1", "foe 2", "foe 3", "crisis" } do
        -- Survival ends before its Leviathan. A pair that happens to stand at the station ends a crisis at once.
        assert(seen[k] or (mode == 6 and k == "foe 3") or (pair and k == "crisis"), ("%s never showed %s, %.0f s"):format(name, k, s.t))
    end
    assert(mode ~= 1 or seen.convoy, "no convoy")
    assert(mode ~= 4 or s.saved >= 3, "nobody saved")
    assert(mode ~= 5 or s.cart >= 90, "the cart stands still")
    assert(mode ~= 7 or broken == 3, "plates left after a hunt")

    -- The report, the replay, back, and once more.
    run(2)
    for _, P in crew do
        assert(P.d.s.status == "Win", "no report")
        inspect(P, name .. " report")
        P.act("Replay")
    end
    run(3, function()
        for _, P in crew do
            P.W.workspace.CurrentCamera.CFrame.Position:Abs()
        end
    end)
    for _, P in crew do
        inspect(P, name .. " replay")
    end
    run(9)
    for _, P in crew do
        P.act("Again")
    end
    run(4)
    assert(server.s ~= s and server.s.status == "Play" and server.s.map == s.map and #server.s.mechs == 1, "no rematch after " .. name)
    for _, P in crew do
        inspect(P, name .. " rematch")
    end
    print(("     %s%s: won in %.0f s"):format(name, if pair then " in Dual" else "", s.t))
end

local list = require("@lune/process").args
if #list == 0 then
    list = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "dual" }
end
local done = {}
for _, a in list do
    local mode, place = string.match(a, "^(%d)@(%a+)$")
    match(tonumber(mode or a) or 2, a == "dual", place)
    table.insert(done, a)
end
print("PASS whole matches through the real client: " .. table.concat(done, ", "))
