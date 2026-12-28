-- Writes the hero's joints and the player's camera, as the game really moves them, for tools/hero_rc040.py.
-- lune run tools/hero_motion <out.json>
-- Real client, real server and real keys, with a stand-in for the meshes. Thirty frames a second, studs.
local Stage = require("../tests/rc_stage")
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local V = Stage.rb.Vector3.new
local clips = {}

local function round(v)
    return math.round(v * 1e5) / 1e5
end
local function record(name, G, seconds, each)
    local list, K = G.W.load("HeroParts"), G.W.load("HeroParts").studs
    local first = {} -- one part per joint is enough to read the joint back
    for _, row in list.parts do
        first[row[2]] = first[row[2]] or row
    end
    local parts = {}
    for _, p in G.chassis() do
        parts[p.Name or ""] = p
    end
    local frames = {}
    G.run(seconds, function(i)
        if each then
            each(i / 60)
        end
        if i % 2 == 1 then
            return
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
        local cam = {}
        for n, v in { G.cam.CFrame:GetComponents() } do
            cam[n] = round(v)
        end
        cam[13] = round(G.cam.FieldOfView)
        table.insert(frames, { joints = joints, cam = cam, action = G.m.action, t = round(G.s.t) })
    end)
    clips[name] = frames
end

-- Walk: from a standstill to full speed towards the foe, more than four steps, then a stop.
do
    local G = Stage.game({ hero = true, cinema = true })
    G.place(0, 75, 0, -75)
    record("Walk", G, 5.2, function(t)
        G.W.key("W", t > 0.5 and t < 4)
    end)
end
-- Punch: a right blow, the arm all the way back, then a left one.
do
    local G = Stage.game({ hero = true, cinema = true })
    G.place(0, 9, 0, -12)
    local thrown = 0
    record("Punch", G, 3.4, function(t)
        if thrown == 0 and t > 0.4 then
            thrown = 1
            G.act("Right")
        elseif thrown == 1 and t > 2 then
            thrown = 2
            G.act("Left")
        end
    end)
end
-- Launch: the first seconds of a match.
do
    local G = Stage.game({ hero = true, cinema = true, start = 0.55 })
    record("Launch", G, 2.4)
end
fs.writeFile(process.args[1], serde.encode("json", { studs = 2.42, clips = clips }))
for name, frames in clips do
    local seen = {}
    for _, f in frames do
        seen[f.action] = (seen[f.action] or 0) + 1
    end
    print(name, #frames, serde.encode("json", seen))
end
