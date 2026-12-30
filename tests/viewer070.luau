-- The viewer of the bay, the angles of the replay, the page after the match, the shaking pad: the parts of it that are numbers. lune run tests/viewer070
local Lib, Stage = require("../tools/mech_run050"), require("./rc_stage")
local fs = require("@lune/fs")
local Parts = require("../src/shared/MechParts")
local count, bad = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        bad += 1
        if bad < 20 then print("FAIL " .. what) end
    end
end
local W = Stage.new()
local Viewer, Acts, Rumble, Match = W.load("Viewer"), W.load("MechActs"), W.load("Rumble"), W.load("MatchReport")
do -- the lens stays at its distance, above the floor of the bay, and turns all the way round
    local o = Viewer.new(33, 15, 40)
    local seen = {}
    for i = 1, 4000 do
        if i % 3 == 0 then Viewer.drag(o, (i * 37) % 61 - 20, (i * 53) % 47 - 23, Viewer.senses[i % 3 + 1]) end
        if i % 7 == 0 then Viewer.zoom(o, if i % 2 == 0 then 1 else -1) end
        Viewer.step(o, 1 / 60, true)
        local x, y, z = Viewer.off(o)
        local r = math.sqrt(x * x + y * y + z * z)
        check(r > 14.9 and r < 40.1 and 13.4 + y > 1.2, `lens at {x} {y} {z}`)
        seen[math.floor((math.atan2(x, z) + math.pi) / (2 * math.pi) * 8)] = true
    end
    for i = 0, 7 do check(seen[i] ~= nil, `never seen from {i * 45} degrees`) end
    local before = o.yaw
    for _ = 1, 600 do Viewer.step(o, 1 / 60, false) end
    check(o.yaw == before, "it turns although nobody asked")
end
do -- every angle of the replay: lens above ground, outside both bodies, and both before it
    local o = Viewer.new(46, 16, 90)
    local angle = "Side"
    for _ = 1, 4 do angle = Viewer.next(angle) end
    check(angle == "Side", "the angles do not come round")
    for dist = 14, 200, 6 do
        for turn = 0, 6 do
            local fx, fz = math.sin(turn), -math.cos(turn)
            local c, e = { 5, 14, -8 }, { 5 + fx * dist, 9, -8 + fz * dist }
            for _, a in { "Front", "Foe", "Free" } do
                o.yaw, o.tilt = turn * 0.9, 0.2
                local p, look, fov = Viewer.replay(a, o, c, e, fx, fz)
                local tag = `{a} at {dist}`
                check(p[2] >= 3 and fov > 40 and fov < 70, `{tag}: lens at {p[2]}, field {fov}`)
                local lx, ly, lz = look[1] - p[1], look[2] - p[2], look[3] - p[3]
                local ll = math.sqrt(lx * lx + ly * ly + lz * lz)
                for name, b in { mech = c, foe = e } do
                    local dx, dy, dz = b[1] - p[1], 10 - p[2], b[3] - p[3]
                    local d = math.sqrt(dx * dx + dy * dy + dz * dz)
                    if a ~= "Free" then check(math.sqrt(dx * dx + dz * dz) > 12, `{tag}: {name} is {d} from the lens`) end
                    if a == "Foe" or a == "Front" and name == "mech" then check((dx * lx + dy * ly + dz * lz) / d / ll > 0.5, `{tag}: {name} is not in the picture`) end
                end
            end
        end
    end
    check(Viewer.replay("Side", o, { 0, 14, 0 }, { 0, 9, -50 }, 0, -1) == nil, "Side belongs to CameraRig")
end
do -- every motion a machine offers exists, with its own weapons first and none twice
    local Moves = {}
    for _, name in { "MechMoves", "ReactMoves", "ThrowMoves", "ClinchMoves" } do
        for k, v in W.load(name) do Moves[k] = v end
    end
    for frame, name in Acts.mechs do
        local list, seen = Viewer.motions(frame), {}
        check(#list >= 14, `{name}: only {#list} motions`)
        for _, m in list do
            check(type(Moves[m[1]]) == "table", `{name}: no motion {m[1]}`)
            check(m[2] == "L" or m[2] == "R", `{name}: {m[1]} on side {m[2]}`)
            check(not seen[m[1] .. m[2]], `{name}: {m[1]} twice`)
            seen[m[1] .. m[2]] = true
        end
    end
    check(#Viewer.motions(99) > 5, "an unknown frame still has what all can do")
end
do -- the pad
    local calls, last = 0, { 0, 0 }
    local r = Rumble.new(function(big, k) calls += 1 last[if big then 1 else 2] = k end)
    Rumble.hit(r, 0.8)
    local peak = 0
    for i = 1, 120 do
        local big, small = Rumble.step(r, 1 / 60, true)
        check(big >= 0 and big <= 1 and small >= 0 and small <= 1, "a motor out of range")
        peak = math.max(peak, big)
    end
    check(peak > 0.6 and last[1] == 0 and last[2] == 0, `peak {peak}, left running at {last[1]} {last[2]}`)
    check(calls < 60, `{calls} calls for one blow`)
    Rumble.hit(r, 1)
    Rumble.step(r, 1 / 60, true)
    Rumble.step(r, 1 / 60, false)
    check(last[1] == 0 and last[2] == 0, "switched off and still shaking")
end
do -- the page after the match
    local parts = {}
    for _, n in Parts.list do parts[n] = 100 end
    check(#Match.harm(parts, Parts.list, 8) == 0 and #Match.harm(nil, Parts.list, 8) == 0, "a whole machine has no wounds")
    parts.LeftKnee, parts.Chest, parts.Head = 0, 33.4, 89
    local h = Match.harm(parts, Parts.list, 8)
    check(#h == 3 and h[1][1] == "LeftKnee" and h[2][2] == 33 and h[3][1] == "Head", "the worst comes first")
    for _, n in Parts.list do parts[n] = 10 end
    check(#Match.harm(parts, Parts.list, 8) == 8, "eight rows at most")
    local function st(more) local s = { damage = 0, block = 0, aid = 0, combo = 0, breaks = 0, dodge = 0, parry = 0 } for k, v in more do s[k] = v end return s end
    local good, letter = Match.duo(st({ damage = 1500, combo = 14 }), st({ block = 9, parry = 4, combo = 14, aid = 3 }), 600)
    local alone = Match.duo(st({ damage = 4000 }), st({}), 600)
    check(good >= 85 and letter == "S" and alone < 5, `{good} {letter}, alone {alone}`)
    check(Match.duo(st({}), st({}), 0) == 0, "nobody did anything")
    check(Match.value(st({ damage = 600 }), "rate", 120) == 300 and Match.value({}, "parry", 0) == 0, "rows")
end
-- both languages know every new word
local text = fs.readFile("src/client/HudLocale.luau")
for _, k in { "angleFree", "viewHint", "sense3", "sideRight", "anaDuo", "ana_rate", "trainTip4", "trainCourse5" } do
    local _, n = string.gsub(text, k .. " = ", "")
    check(n == 2, `{k} is there {n} times`)
end
print(`viewer070: {count - bad} of {count} right`)
if bad > 0 then error("viewer070 failed") end
