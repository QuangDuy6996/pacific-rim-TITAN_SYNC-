-- The beat of a punch as it is played: key, first motion, wind-up, drive, contact, the server's harm, the way back. lune run tests/weight080
-- Real server rules set the time of the harm, the real motion code draws it. A picture of the numbers, not of Studio.
local Lib, rb = require("../tools/mech_run050"), require("@lune/roblox")
local V, H = rb.Vector3.new, 1 / 120
local C = require("../src/shared/Config")
local B = require("../src/server/Battle")(C, require("../src/server/Reactor")(C), require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local Loco, Moves, Acts = Lib.load("HeavyLocomotion"), Lib.load("MechMoves"), Lib.load("MechActs")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
-- key -> seconds until the server takes the harm off the foe; nil when nobody stands there
local function server(frame, act, far)
    local s = B.new({ { frame = frame, kit = 0 } }, 1, 5)
    B.register(s, 1)
    s.serial, s.nextCrisis = 2, 1e9
    local m, e = s.mechs[1], s.enemy
    m.freeTill, m.energy = 1e9, 100
    m.x, m.z, e.x, e.z = 0, 0, 0, -far
    e.hp, e.max, e.ready, e.evadeAt, e.state = 1e6, 1e6, 1e9, 1e9, "Chase"
    e.plates = { 1e6, 1e6, 1e6 }
    local from = s.t
    B.act(s, 1, 1, "Solo", act, 1)
    local lands = (m.when or s.t) - from
    for _ = 1, 240 do
        e.ready, e.evadeAt = 1e9, 1e9
        B.step(s, H)
        if e.hp < 1e6 then return lands, s.t - from end
    end
    return lands, nil
end
local rows = {}
for frame, name in { "Gipsy", "Striker", "Atlas", "Hunter" } do
    for _, act in { "Left", "Right" } do
        local lands, harm = server(frame, act, 20)
        local _, miss = server(frame, act, 95)
        check(harm, `{name} {act}: no harm at arm's length`)
        check(not miss, `{name} {act}: harm at 95 studs`)
        for chain = 0, 3 do
            local move = Acts.act(name, act, chain, "")
            local touch = Acts.lands(lands, Moves[move].contact)
            check(math.abs(touch - (harm or 0)) <= 0.035, `{name} {move} at {chain}: touches at {touch}, harm at {harm}`)
        end
        local move, side = Acts.act(name, act, 0, "")
        local contact = Acts.lands(lands, Moves[move].contact)
        for _, hits in { true, false } do
            local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
            local o = { x = 0, z = 0, yaw = 0, wary = 1 }
            for _ = 1, 240 do L:step(H, o) end
            local rest = {}
            for k, cf in L.pose do rest[k] = cf end
            L:play(Moves[move], contact, side)
            local first, back, deep, stop, told, last, done, still = nil, 0, math.huge, 0, false, nil, nil, 0
            for n = 1, 480 do
                local t = n * H
                if hits and not told and t >= contact then
                    told = true
                    L:impact(1, side)
                end
                L:step(H, o)
                for _, k in { "Hand_L", "Hand_R", "Pelvis", "Torso" } do
                    if not first and (L.pose[k].Position - rest[k].Position).Magnitude > 0.15 then first = t end
                end
                local hand = L.pose["Hand_" .. side].Position
                local ahead = -hand.Z
                if t < contact and ahead < deep then deep, back = ahead, t end
                if last and L.action then
                    if (L.action.t - last) / H < 0.3 then stop += H end
                end
                last = L.action and L.action.t
                if not L.action and not done then done = t end
            end
            check(first and first <= 0.1, `{name} {move}: the machine answers the key after {first}`)
            if hits then check(stop >= 0.04 and stop <= 0.105, `{name} {move}: pressed together for {stop} s`)
            else check(stop == 0, `{name} {move}: stops in the air, {stop} s`) end
            check(harm and math.abs(harm - lands) <= 0.035, `{name} {move}: harm {harm}, picture {lands}`)
            if hits then table.insert(rows, { name = name, act = act, move = move, first = first or 0, wind = back, drive = contact - back, stop = stop, harm = harm or 0, after = (done or 4) - contact }) end
        end
    end
end
print("machine  key    move            first  wind-up  drive  pressed  harm   way back")
for _, r in rows do print(string.format("%-8s %-6s %-15s %.2f   %.2f     %.2f   %.2f     %.2f   %.2f", r.name, r.act, r.move, r.first, r.wind, r.drive, r.stop, r.harm, r.after)) end
print(`weight080: {count - fails} of {count} right`)
assert(fails == 0)
