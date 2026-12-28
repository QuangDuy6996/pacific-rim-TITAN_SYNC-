-- The playable sequence of TS01, as the game really moves it: stand, walk about three steps, stop, guard, heavy punch, recover.
-- lune run tools/mech_sequence050 <out.json> [seconds the walk key is held]
-- Real client, real server, real keys, stand-in meshes. The file has the shape tools/hero_rc040.py reads.
-- It also prints what can be measured: landings, how far a planted foot drifts, and the frame of contact against m.when.
local Stage = require("../tests/rc_stage")
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local V = Stage.rb.Vector3.new
local WALK = tonumber(process.args[2]) or 0.9

local function round(v)
    return math.round(v * 1e5) / 1e5
end
local G = Stage.game({ hero = true, cinema = true })
G.place(0, 42, 0, 0)
local list = G.W.load("HeroParts")
local K, first, parts = list.studs, {}, {}
for _, row in list.parts do
    first[row[2]] = first[row[2]] or row
end
for _, p in G.chassis() do
    parts[p.Name or ""] = p
end

local START, STOP = 0.5, 0.5 + WALK
local GUARD, OPEN = STOP + 1.1, STOP + 2.1
local PUNCH = OPEN + 0.35
local held = false
local frames, thrown, contact, reach = {}, false, nil, { at = 0, far = -math.huge }
local down, falls, worst = {}, {}, 0
G.run(PUNCH + 2.2, function(i)
    local t = i / 60
    G.W.key("W", t > START and t < STOP)
    if not held and t >= GUARD then
        held = true
        G.act("Guard")
    end
    if not thrown and t >= PUNCH then
        thrown = true
        G.act("Right")
    end
    if G.m.action == "Right" and not contact then
        contact = G.m.when
    end
    local joints = {}
    for joint, row in first do
        local p, at = parts[row[1]], list.joints[joint]
        local cf = p.CFrame
        local pos = cf * -((V(row[4], row[5], row[6]) - V(at[1], at[2], at[3])) * K)
        local c = { cf:GetComponents() }
        local out = { round(pos.X), round(pos.Y), round(pos.Z) }
        for n = 4, 12 do
            out[n] = round(c[n])
        end
        joints[joint] = out
    end
    -- A foot counts as down while its ankle is at its lowest height and the sole is flat.
    for _, side in { "L", "R" } do
        local j = joints["Foot_" .. side]
        local flat = j[8] > 0.9995 and j[2] < list.joints["Foot_" .. side][2] * K + 0.03
        local was = down[side]
        if flat and not was then
            down[side] = { x = j[1], z = j[3], t = t }
            table.insert(falls, { side = side, t = t, z = j[3] })
        elseif flat then
            worst = math.max(worst, math.sqrt((j[1] - was.x) ^ 2 + (j[3] - was.z) ^ 2))
        else
            down[side] = nil
        end
    end
    if thrown then
        local far = joints.Torso[3] - joints.Hand_R[3]
        if far > reach.far then
            reach.far, reach.at = far, G.s.t
        end
    end
    if i % 2 == 0 then
        local cam = {}
        for n, v in { G.cam.CFrame:GetComponents() } do
            cam[n] = round(v)
        end
        cam[13] = round(G.cam.FieldOfView)
        table.insert(frames, { joints = joints, cam = cam, action = G.m.action, guard = G.m.guard > G.s.t, t = round(G.s.t), foe = { round(G.e.x), round(G.e.z) } })
    end
end)
fs.writeFile(process.args[1], serde.encode("json", { studs = K, clips = { Sequence = frames }, contact = contact }))
print(`frames {#frames}, pilot stops at z = {round(G.m.z)}, foe at z = {round(G.e.z)}, foe hp {round(G.e.hp)}/{G.e.max}`)
for n, f in falls do
    print(`landing {n}: {f.side} at {string.format("%.2f", f.t)} s, z = {string.format("%.2f", f.z)}`)
end
print(`worst drift of a flat foot {string.format("%.4f", worst)} studs`)
print(`server contact {contact and string.format("%.3f", contact)}, hand furthest at {string.format("%.3f", reach.at)} (server clock)`)
