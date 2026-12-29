-- Poses of many moves for tools/mech_sheet060.py. MOVES="Name Name<Before ..." SHOTS=8 lune run tools/mech_sheet060 <model> <out.json>
local Lib, fs, process, serde = require("./mech_run050"), require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local name, out, n = process.args[1], process.args[2], tonumber(process.env.SHOTS or 8)
local Loco = Lib.load("HeavyLocomotion")
local Styles, Moves = Lib.load("MechStyles", { CreatureLocomotion = Lib.load("CreatureLocomotion", { HeavyLocomotion = Loco }) }), Lib.load("MechMoves")
for k, m in Lib.load("KaijuMoves") do Moves[k] = m end
for k, m in Lib.load("ReactMoves").moves do Moves[k] = m end
for k, m in Lib.load("KaijuReact").moves do Moves[k] = m end
local HOME = { x = 0, z = 0, yaw = 0 }
local order, rows = {}, {}
for j in Lib.spec(name).joints do table.insert(order, j) end
table.sort(order)
for one in string.gmatch(process.env.MOVES, "%S+") do
    local move, before = string.match(one, "^(%w+)<?(%w*)$")
    local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
    for _ = 1, 20 do L:step(1 / 60, HOME) end
    if before ~= "" then
        L:play(Moves[before])
        for _ = 1, Moves[before].long * 60 do L:step(1 / 60, HOME) end
    end
    L:play(Moves[move])
    local t, long, shots = 0, Moves[move].long, {}
    for i = 1, n do
        local at = long * (i - 0.5) / n
        local pose
        while t < at do pose = L:step(1 / 60, HOME) t += 1 / 60 end
        local row = {}
        for k, j in order do
            local c = { pose[j]:GetComponents() }
            for q = 1, 12 do c[q] = math.round(c[q] * 1e4) / 1e4 end
            row[k] = c
        end
        table.insert(shots, { t = at, j = row })
    end
    table.insert(rows, { name = move, shots = shots })
end
fs.writeFile(out, serde.encode("json", { model = name, scale = Lib.scale, joints = order, rows = rows }))
