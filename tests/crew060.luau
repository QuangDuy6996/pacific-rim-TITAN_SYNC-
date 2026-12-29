-- The people of the hangar: bones keep their length, a foot on the floor does not slide, hands do not jump, a tool ends on the metal.
-- lune run tests/crew060        Logic only. How it looks is seen in Studio.
local Stage = require("./rc_stage")
local V, F = Stage.rb.Vector3.new, Stage.rb.CFrame.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 25 then print("FAIL", if type(what) == "function" then what() else what) end
    end
end
local W = Stage.new()
local Crew, Body, Data = W.load("HangarCrew"), W.load("WorkerBody"), W.load("WorkerMesh")
-- ---- the meshes: every number points at something
local serde = require("@lune/serde")
local abc = {}
for i, c in string.split("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", "") do abc[string.byte(c)] = i - 1 end
local function decode(text)
    local out = buffer.create(#text // 4 * 3)
    local at = 0
    for i = 1, #text, 4 do
        local a, b, c, d = string.byte(text, i, i + 3)
        local n = (abc[a] or 0) * 262144 + (abc[b] or 0) * 4096 + (abc[c] or 0) * 64 + (abc[d] or 0)
        buffer.writeu8(out, at, n // 65536) buffer.writeu8(out, at + 1, n // 256 % 256) buffer.writeu8(out, at + 2, n % 256)
        at += 3
    end
    return out
end
for _, look in { "Crew", "Welder", "Suit" } do
    for level = 0, 1 do
        local raw = decode(Data[look .. level])
        local verts, normals, tris = buffer.readu16(raw, 0), buffer.readu16(raw, 2), buffer.readu16(raw, 4)
        check(tris > 900 and tris < 3200, `{look}{level}: {tris} triangles`)
        local at, tall = 6, 0
        for i = 0, verts - 1 do tall = math.max(tall, buffer.readi16(raw, at + i * 6 + 2) * 2 / 16384) end
        check(tall > 1.75 and tall < 1.95, `{look}{level} is {tall} m tall`)
        at += verts * 6
        for i = 0, verts - 1 do check(buffer.readu8(raw, at + i * 3) < #Data.order and buffer.readu8(raw, at + i * 3 + 1) < #Data.order, "a bone that is not there") end
        at += verts * 3 + normals * 3
        for i = 0, tris * 3 - 1 do check(buffer.readu16(raw, at + i * 2) < verts and buffer.readu16(raw, at + tris * 6 + i * 2) < normals, "a corner that is not there") end
        for i = 0, tris - 1 do check(buffer.readu8(raw, at + tris * 12 + i) <= 10, "a colour that is not there") end
    end
end
-- ---- every act of every trade
local R, L = Body.rest, Crew.lengths
local LONG = { { "Arm", "Fore", L[1] }, { "Fore", "Hand", L[2] }, { "Leg", "Shin", L[3] }, { "Shin", "Foot", L[4] } }
local crew = Crew.new(W.workspace, F(0, 0, 0))
crew:wake()
local w = crew:add("Lead", V(0, 0, 0), 0, "Idle")
local acts = {}
for name in Crew.acts do table.insert(acts, name) end
table.sort(acts)
local pose, last = {}, nil
local function look(label, dt, walking)
    for _, l in LONG do
        for _, s in { "L", "R" } do
            local far = (pose[l[2] .. s].Position - pose[l[1] .. s].Position).Magnitude
            check(math.abs(far - l[3]) < 0.004, function() return `{label}: {l[1]}{s} is {far} long, not {l[3]}` end)
        end
    end
    for j, cf in pose do
        local p = cf.Position
        check(p.X == p.X and math.abs(p.X) < 1 and p.Y > 0.03 and p.Y < 2.1 and math.abs(p.Z) < 1.2, function() return `{label}: {j} at {p}` end)
        if last then
            local v = (p - last[j]).Magnitude / dt
            check(v < (if walking == "Run" then 9 elseif walking then 7 else 6), function() return `{label}: {j} at {v} m/s` end)
        end
    end
    last = {}
    for j, cf in pose do last[j] = cf.Position end
end
for _, act in acts do
    if act == "Walk" or act == "Run" then continue end
    w.act, w.after, w.pace = act, act, 0
    for n = 1, 260 do
        crew.shape(w, n / 60, 1 / 60, pose)
        look(act, 1 / 60)
    end
end
-- ---- walking: the foot that carries stays where it is
for _, speed in { 0.45, 0.72, 1.0, 1.4, 2.4 } do
    for _, act in { if speed > 1.6 then "Run" else "Walk", "Carry" } do
        if act == "Carry" and speed > 1.1 then continue end
        w.act, w.after, w.pace, w.stepping, last = act, act, speed, 1, nil
        local worst, down, was = 0, 0, {}
        for n = 1, 400 do
            crew.shape(w, n / 60, 1 / 60, pose)
            look(`{act} {speed}`, 1 / 60, act)
            local way = n / 60 * speed / w.scale -- how far the body has gone, in metres
            local low = 0
            for _, s in { "L", "R" } do
                local p = pose["Foot" .. s].Position
                local on = p.Y - R.FootR.Y < 0.012
                if on then low += 1 end
                if n > 60 and on and was[s] then worst = math.max(worst, math.abs((p.Z - way) - was[s])) end
                was[s] = if on then p.Z - way else nil
            end
            if low > 0 then down += 1 end
        end
        check(worst < 0.012, `{act} {speed}: a standing foot slides {worst} m a frame`)
        check(speed > 1.6 or down > 300, `{act} {speed}: in the air too often, {down} of 400`)
    end
end
-- ---- the tool on the metal, from many sides and heights
w.pace, w.stepping = 0, 0
local worst = 0
for _, act in { "Weld", "Grind", "Wrench", "Bolt", "Connect", "Kneel", "Wipe", "Inspect" } do
    for i = 0, 11 do
        for _, high in if act == "Kneel" then { 0.35, 0.5, 0.65 } else { 0.55, 0.7, 0.85 } do
            local a = i / 12 * math.pi * 2
            local out, touch = V(math.sin(a), 0.2, math.cos(a)), V(3 + i, 5 + high, 2)
            local at, yaw = Crew.spot(touch, out, 5, act)
            crew:stand(w, at, yaw, act)
            w.yaw, w.touch, w.hold, last = yaw, touch, 0, nil
            for n = 1, 90 do
                crew.shape(w, n / 60, 1 / 60, pose)
                look(`{act} at the metal`, 1 / 60)
            end
            worst = math.max(worst, w.short)
            check(w.short < 0.05 + 0.3 * 0.56 * (if act == "Wipe" or act == "Inspect" then 1 else 0.4), `{act}, {high} studs up: the tool ends {w.short} studs before the metal`)
        end
    end
end
-- ---- a full house: who is left out disappears, nobody is moved for nothing
local list = {}
for name in Body.trades do table.insert(list, name) end
table.sort(list)
for i = 1, 59 do crew:add(list[i % #list + 1], V(i % 8 * 3, 0, i // 8 * 3), 0, acts[i % #acts + 1]) end
for i, o in crew.list do if i % 3 == 0 then crew:go(o, { o.at + V(4, 0, 0), o.at + V(4, 3, 0), o.at + V(4, 3, 5) }, 0.9, "Tablet", 1) end end
local clock = os.clock()
for _ = 1, 120 do crew:step(1 / 60, V(0, 4, -12), V(0, 0, 1)) end
local ms = (os.clock() - clock) / 120 * 1000
check(crew.seen > 8, `only {crew.seen} drawn`)
crew.most = 16
for _ = 1, 30 do crew:step(1 / 60, V(0, 4, -12), V(0, 0, 1)) end
local shown = 0
for _, o in crew.list do if not o.gone then shown += 1 end end
check(shown == 16, `{shown} people instead of 16`)
crew:Destroy()
print(string.format("tool to metal at most %.3f studs; %d people cost %.2f ms a frame here", worst, #crew.list, ms))
print(string.format("crew060: %d of %d right", count - fails, count))
if fails > 0 then error("crew060 failed") end
