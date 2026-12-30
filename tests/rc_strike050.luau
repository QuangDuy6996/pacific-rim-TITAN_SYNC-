-- The fist, the chest and the server's hit come together, and a stop never walks backwards.
-- lune run tests/rc_strike050   Real client on the real server with stand-in meshes. Nothing here is a Studio result.
local Stage = require("./rc_stage")
local V = Stage.rb.Vector3.new

local function open()
    local G = Stage.game({ hero = true })
    local list, rows, parts = G.W.load("HeroParts"), {}, {}
    for _, row in list.parts do
        rows[row[2]] = rows[row[2]] or row
    end
    for _, p in G.chassis() do
        parts[p.Name or ""] = p
    end
    local function joint(name)
        local row, at = rows[name], list.joints[name]
        local cf = parts[row[1]].CFrame
        return cf * -((V(row[4], row[5], row[6]) - V(at[1], at[2], at[3])) * list.studs), cf
    end
    return G, joint
end

for _, side in { "Right", "Left" } do
    local G, joint = open()
    G.place(0, 16, 0, 0)
    G.act(side)
    local hand = if side == "Right" then "Hand_R" else "Hand_L"
    local far, at, when, chest, hp = -math.huge, 0, nil, 0, G.e.hp
    G.run(1.6, function()
        if G.m.action == side then
            when = G.m.when
        end
        local ahead = joint("Torso").Z - joint(hand).Z
        if ahead > far then
            far, at = ahead, G.s.t
        end
        if when and math.abs(G.s.t - when) < 0.02 then
            local _, cf = joint("Torso")
            chest = math.max(chest, math.abs(math.deg(math.atan2(-cf.LookVector.X, -cf.LookVector.Z))))
        end
    end)
    assert(when and G.e.hp < hp, side .. " never landed")
    assert(math.abs(at - when) < 0.07, `{side}: hand furthest {at - when} s from the hit`)
    assert(chest > 20, `{side}: chest turned only {chest} degrees at the hit`)
    print(`PASS {side}: hand furthest {string.format("%+.3f", at - when)} s from the hit, chest turned {string.format("%.1f", chest)} degrees by then`)
end

local worst, wide = 0, 0
for n = 0, 11 do -- stops at many points of the stride
    local G, joint = open()
    G.place(0, 60, 0, -60)
    local hold = 0.8 + n * 0.05
    local lead, back = math.huge, 0
    G.run(hold + 2.2, function(i)
        G.W.key("W", i / 60 < hold)
        if i / 60 > hold + 0.35 and G.m.walk < 3 then -- once the body has stopped; a heavy one runs on a little
            local front = math.min(joint("Foot_L").Z, joint("Foot_R").Z)
            lead = math.min(lead, front)
            back = math.max(back, front - lead)
        end
    end)
    worst = math.max(worst, back)
    wide = math.max(wide, math.abs(joint("Foot_L").Z - joint("Foot_R").Z))
end
assert(worst < 0.6, `the braking foot went back {worst} studs`)
assert(wide < 7.5, `feet {wide} studs apart after a stop`)
print(`PASS 12 stops: braking foot moves back at most {string.format("%.2f", worst)} studs, feet at most {string.format("%.1f", wide)} apart`)
