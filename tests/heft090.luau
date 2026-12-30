-- The weight of a blow, measured: real server rules set the hit, the real motion code draws it. A picture of the numbers, not of Studio.
-- lune run tests/heft090 [Gipsy|Striker|Atlas|Hunter|rules] [csv file]: prints one row for each blow of the string of three, hit and miss, and checks what a heavy body must do.
local fs, process, rb = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local Lib = require("../tools/mech_run050")
local V = rb.Vector3.new
local C = require("../src/shared/Config")
local B = require("../src/server/Battle")(C, require("../src/server/Reactor")(C), require("../src/server/Enemy"), require("../src/server/Boss"), require("../src/shared/Impact"), require("../src/shared/Blocks"))
local Loco, Moves, Acts, Reach = Lib.load("HeavyLocomotion"), Lib.load("MechMoves"), Lib.load("MechActs"), Lib.load("BlowReach")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) })
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then fails += 1 print("FAIL", what) end
end
local function turn(a, b) return math.acos(math.clamp(a.LookVector:Dot(b.LookVector), -1, 1)) end

-- A string of three on the real server, drawn at one frame rate. hits: the foe stands in reach. Returns one row for each blow.
local function string3(frame, first, hits, hz)
    local name, h = ({ "Gipsy", "Striker", "Atlas", "Hunter" })[frame], 1 / hz
    local s = B.new({ { frame = frame, kit = 0 } }, 1, 5)
    B.register(s, 1)
    s.serial, s.nextCrisis = 2, 1e9
    local m, e = s.mechs[1], s.enemy
    m.freeTill, m.x, m.z, m.yaw, e.x, e.z = 1e9, 0, 0, 0, 0, if hits then -24 else -95
    e.max, e.state, e.plates = 1e6, "Chase", { 1e6, 1e6, 1e6 }
    local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
    local there = if hits then -30 else -100
    local foe = Loco.new(Lib.spec("Leatherback"), Styles.Leatherback, Lib.scale, 0, there, math.pi)
    local r = Reach.new()
    for _ = 1, hz * 2 do L:step(h, { x = 0, z = 0, yaw = 0, wary = 1 }) foe:step(h, { x = 0, z = there, yaw = math.pi }) end
    local rows, row, last, key, told = {}, nil, nil, "", 0
    local acts = if first == "Left" then { "Left", "Right", "Left" } else { "Right", "Left", "Right" }
    local done, idle = 0, 0
    for n = 1, hz * 9 do
        e.hp, e.ready, e.evadeAt, e.x, e.z, e.stun, e.poise, m.energy, m.heat = 1e6, 1e9, 1e9, 0, if hits then -24 else -95, 0, 0, 100, 0
        if done < 3 and s.t >= m.ready and not m.pending then
            B.act(s, 1, 1, "Solo", acts[done + 1], 1)
            done += 1
        end
        local now = `{m.action}{m.start}`
        if m.action ~= "" and now ~= key then
            key = now
            local move, side = Acts.act(name, m.action, m.chain, "")
            L:play(Moves[move], Acts.lands(m.when - s.t, Moves[move].contact), side)
            Reach.aim(r, L, foe, false)
            row = { name = name, move = move, side = side, chain = m.chain, from = s.t, lands = m.when - s.t, free = m.ready - s.t, hits = hits, rest = {}, peak = 0, press = 0, over = 0, run = 0, turns = 0, drive = 0, hip = 0, hipAt = 0, chest = 0, chestAt = 0, jump = 0, leap = 0, dip = 0, sag = 0 }
            for k, cf in L.pose do row.rest[k] = cf end
            table.insert(rows, row)
        end
        local was = s.t
        B.step(s, h)
        if e.hp < 1e6 and row and not row.harm then
            row.harm = s.t - row.from
            L:impact(0.9)
        end
        local act = L.action
        local t0 = act and act.t
        local x, z = Reach.step(r, h, L, foe, 0, 0, 0)
        foe:step(h, { x = 0, z = there, yaw = math.pi })
        L:step(h, { x = x, z = z, yaw = 0, wary = 1 })
        if row then
            local t = s.t - row.from
            row.leap = math.max(row.leap, -z)
            local low = 13.6 - L.pose.Pelvis.Position.Y -- against the height it stands at, not where the last blow left it
            if row.seen then row.sag = math.max(row.sag, low) else row.dip = math.max(row.dip, low) end
            local hand, torso, pelvis = L.pose["Hand_" .. row.side], L.pose.Torso, L.pose.Pelvis
            if not row.first and (pelvis.Position - row.rest.Pelvis.Position).Magnitude + (torso.Position - row.rest.Torso.Position).Magnitude > 0.3 then row.first = t end
            if last then
                local v = ((hand.Position - torso.Position) - (last[row.side] - last.torso.Position)).Magnitude / h -- the arm against its own body
                local seen = L.action and L.action.hit and not row.seen
                if seen then row.seen, row.torso, row.fist, row.way = t, torso.Position, hand.Position, (hand.Position - last[row.side]).Unit end
                if not row.seen then
                    if v > row.peak then row.peak, row.peakAt = v, t end
                    local a, b = turn(pelvis, last.pelvis) / h, turn(torso, last.torso) / h
                    if t > 0.08 then
                        if a > row.hip then row.hip, row.hipAt = a, t end
                        if b > row.chest then row.chest, row.chestAt = b, t end
                    end
                else
                    local after = t - row.seen
                    local run = (hand.Position - row.fist):Dot(row.way) -- how far the fist goes on along its own way, and when it turns back
                    if run > row.run and after < 0.5 then row.run, row.turns = run, after end
                    row.over = math.max(row.over, row.torso.Z - torso.Position.Z)
                    if act and L.action == act and act.t - t0 < 0.3 * h then row.press += h end
                end
                row.jump = math.max(row.jump, v)
            end
            if not L.action and not row.back then row.back = t end
            last = { L = L.pose.Hand_L.Position, R = L.pose.Hand_R.Position, torso = torso, pelvis = pelvis }
        end
    end
    return rows
end

local out = { "machine,move,step,hit,first_ms,hip_peak_ms,chest_peak_ms,arm_peak_ms,seen_ms,harm_ms,free_ms,arm_peak_studs_s,torso_on_studs,fist_on_studs,fist_turns_ms,back_ms" }
print("machine  move          step hit  first  hip  chest  arm | touch  harm  free | arm peak  over   run turns  back")
for frame, name in { "Gipsy", "Striker", "Atlas", "Hunter" } do
    if process.args[1] and process.args[1] ~= name then continue end
    for _, first in { "Left", "Right" } do
        for _, hits in { true, false } do
            for _, r in string3(frame, first, hits, 120) do
                local ms = function(x) return if x then math.round(x * 1000) else -1 end
                print(string.format("%-8s %-13s %d   %-4s %4d %5d %5d %5d | %4d %5d %5d | %5.0f   %5.2f %5.2f  %4d  %4d", r.name, r.move, r.chain, if hits then "hit" else "miss", ms(r.first), ms(r.hipAt), ms(r.chestAt), ms(r.peakAt), ms(r.seen), ms(r.harm), ms(r.free), r.peak, r.over, r.run, ms(r.turns), ms(r.back)))
                table.insert(out, table.concat({ r.name, r.move, r.chain, if hits then "hit" else "miss", ms(r.first), ms(r.hipAt), ms(r.chestAt), ms(r.peakAt), ms(r.seen), ms(r.harm), ms(r.free), math.round(r.peak), string.format("%.2f", r.over), string.format("%.2f", r.run), ms(r.turns), ms(r.back) }, ","))
                local at = `{r.name} {r.move} {r.chain} {if hits then "hit" else "miss"}`
                check(r.first and r.first <= 0.1, `{at}: the body answers the key after {r.first}`)
                check(r.seen and math.abs(r.seen - r.lands) <= 0.035, `{at}: touches at {r.seen}, the server at {r.lands}`)
                check(hits or r.leap <= 5.01, `{at}: leaps {r.leap} studs at the empty air`)
                check(r.dip < 7.5, `{at}: the hips drop {r.dip} studs in the lunge`) -- the back foot stands while the body goes up to 16 studs forward
                check(r.sag < 4.5, `{at}: the hips drop {r.sag} studs after it`)
                check(r.peak < 300, `{at}: the arm jumps, {r.peak} studs/s`)
                if not Moves[r.move].blade then check(r.hipAt <= r.chestAt - 0.02, `{at}: hips at {r.hipAt}, chest at {r.chestAt}: no force passes upward`) end
                check((r.harm ~= nil) == hits, `{at}: harm {r.harm}`)
            end
        end
    end
end
-- What the picture may never change: one contact for each blow the server lets through, none for one taken back, at any frame rate, however fast the keys come.
if not process.args[1] or process.args[1] == "rules" then
    for frame, name in { "Gipsy", "Striker", "Atlas", "Hunter" } do
        for _, hz in { 20, 30, 60, 144 } do
            for _, way in { "mash", "guard", "away" } do
                local s, h = B.new({ { frame = frame, kit = 0 } }, 1, 5), 1 / hz
                B.register(s, 1)
                s.serial, s.nextCrisis = 2, 1e9
                local m, e = s.mechs[1], s.enemy
                m.freeTill, m.x, m.z, m.yaw, e.max, e.state = 1e9, 0, 0, 0, 1e6, "Chase"
                local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
                for _ = 1, hz do L:step(h, { x = 0, z = 0, yaw = 0, wary = 1 }) end
                local key, press, harms, seen, blows, worst, due, back = "", 0, 0, 0, 0, 0, 0, 0
                for n = 1, hz * 8 do
                    e.hp, e.ready, e.evadeAt, e.x, e.z, e.stun, m.energy, m.heat, m.hp = 1e6, 1e9, 1e9, 0, if way == "away" and m.pending then -95 else -24, 0, 100, 0, m.max
                    if way == "mash" or (not m.pending and s.t >= m.ready) then
                        press += 1
                        B.act(s, 1, 1, "Solo", if press % 2 == 0 then "Left" else "Right", 1)
                    end
                    if m.action ~= "" and `{m.action}{m.start}` ~= key then
                        key, blows, due = `{m.action}{m.start}`, blows + 1, m.when
                        local move, side = Acts.act(name, m.action, m.chain, "")
                        L:play(Moves[move], Acts.lands(m.when - s.t, Moves[move].contact), side)
                    end
                    if way == "guard" and m.pending and s.t > m.start + 0.1 and s.t < m.commit then
                        m.shieldReady = 0
                        B.guard(s, m, 1)
                        if not m.pending then back += 1 L:stop() end
                    end
                    B.step(s, h)
                    if e.hp < 1e6 then harms += 1 L:impact(0.9) end
                    L:step(h, { x = 0, z = 0, yaw = 0, wary = 1 })
                    for _, v in L.events do
                        if v.kind == "contact" then seen += 1 worst = math.max(worst, math.abs(s.t - due)) end
                    end
                    table.clear(L.events)
                end
                local at = `{name} {way} at {hz} frames`
                check(blows > 3, `{at}: only {blows} blows`)
                if way == "guard" then check(blows - back <= 1 and seen == 0 and harms == 0, `{at}: {back} of {blows} taken back, {seen} seen, {harms} harms`)
                else
                    check(math.abs(seen - blows) <= 1, `{at}: {blows} blows, {seen} contacts`)
                    check(worst <= 1.5 * h + 0.01, `{at}: a contact {worst} s from the server's`)
                    check(if way == "away" then harms == 0 else math.abs(harms - blows) <= 1 or name == "Striker", `{at}: {blows} blows, {harms} harms`)
                end
            end
        end
    end
end
-- One heavy blow four ways: into a whole plate, into a bare body, into nothing, and into nothing with the guard or the walk straight after it.
if not process.args[1] or process.args[1] == "rules" then
    for frame, name in { "Gipsy", "Striker", "Atlas", "Hunter" } do
        for _, act in { "Left", "Right" } do
            local move, side = Acts.act(name, act, 3, "")
            local at, far = `{name} {move}`, {}
            for _, way in { "plate", "bare", "miss", "guard", "walk", "feint" } do
                for _, hz in { 30, 60 } do
                    local h, z = 1 / hz, 0
                    local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
                    for _ = 1, hz do L:step(h, { x = 0, z = 0, yaw = 0, wary = 1 }) end
                    L:play(Moves[move], 0.4725, side)
                    local told, mark, reach, back, last, under, jump = false, nil, 0, 0, nil, 0, 0
                    for n = 1, hz * 2 do
                        local t = n * h
                        if not told and t >= 0.4725 and (way == "plate" or way == "bare") then told = true L:impact(0.9, nil, way == "plate") end
                        if way == "feint" and not told and t >= 0.24 then told = true L:stop() end
                        if way == "walk" and t > 0.5 then z -= math.min(1, (t - 0.5) / 1.5) * 9 * h end
                        L:step(h, { x = 0, z = z, yaw = 0, wary = 1, guard = (way == "guard" and t > 0.5) or (way == "feint" and told) })
                        local chest = L.pose.Torso.Position.Z - z
                        if L.action and L.action.hit then
                            mark = mark or chest
                            if t < 0.4725 + 0.3 then reach, back = math.max(reach, mark - chest), math.max(back, chest - mark) end
                        end
                        for _, k in { "Hand_L", "Hand_R", "Forearm_L", "Forearm_R", "Torso", "Pelvis" } do
                            local p = L.pose[k].Position
                            if last then jump = math.max(jump, (p - last[k]).Magnitude / h) end
                        end
                        last = {}
                        for k, cf in L.pose do last[k] = cf.Position end
                        for _, q in L.limbs do
                            local foot = L.pose[q.foot]
                            under = math.min(under, (foot * (V(0, 0, q.ball.Z) - q.ankle)).Y, (foot * (q.heel - q.ankle)).Y)
                        end
                    end
                    check(under > -0.03, `{at} {way} at {hz}: a sole {under} under the ground`)
                    check(jump < 300, `{at} {way} at {hz}: a joint jumps, {jump} studs/s`)
                    if way == "feint" then check(L.guard > 0.9 and not L.action, `{at} {way} at {hz}: the guard is not up`) end
                    far[way] = reach
                    far[way .. "Back"] = back
                end
            end
            print(string.format("%-20s chest: miss goes on %.2f studs, a body lets it %.2f and throws it back %.2f, a plate %.2f", at, far.miss, far.bare, far.bareBack, far.plateBack))
            check(far.miss > far.bare + 0.3 and far.plateBack > far.bareBack + 0.1, `{at}: a plate, a body and the empty air feel the same`)
        end
    end
end
if process.args[2] then fs.writeFile(process.args[2], table.concat(out, "\n") .. "\n") end
print(`heft090 {process.args[1] or "all"}: {count - fails} of {count} right`)
if fails > 0 then process.exit(1) end
