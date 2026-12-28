-- How far the skin of each planted foot or hand is from the ground, from the real mesh: lune run tools/mech_touch050 <Model> [script]
local fs, process, serde, rb = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local Lib = require("./mech_run050")
local name, script = process.args[1], process.args[2] or "walk"
local dir = `assets_local/game/{name}/`
local spec = serde.decode("json", fs.readFile(dir .. "mech.json"))
local raw = buffer.fromstring(fs.readFile(dir .. "lod2.bin"))
local K = Lib.scale
local parts = {} -- side of limb -> vertices {rest point, joints, weights}
local function group(joint)
    for _, k in { "Foot", "Toe", "Hand", "Index", "Middle", "Ring", "Thumb", "Pinky" } do
        if string.sub(joint, 1, #k) == k then return (if k == "Foot" or k == "Toe" then "Foot" else "Hand") .. string.sub(joint, -2) end
    end
    return nil
end
for _, row in spec.lods[3] do
    for i = 0, row.verts - 1 do
        local p = rb.Vector3.new(buffer.readf32(raw, row.at + i * 12), buffer.readf32(raw, row.at + i * 12 + 4), buffer.readf32(raw, row.at + i * 12 + 8)) * K
        local v = { p }
        for k = 0, 3 do
            local w = buffer.readu8(raw, row.at + row.verts * 16 + i * 4 + k)
            if w > 0 then table.insert(v, { spec.order[buffer.readu8(raw, row.at + row.verts * 12 + i * 4 + k) + 1], w / 255 }) end
        end
        local g = v[2] and group(v[2][1])
        if g then
            parts[g] = parts[g] or {}
            table.insert(parts[g], v)
        end
    end
end
local rest = {}
for j, p in spec.joints do rest[j] = rb.Vector3.new(p[1], p[2], p[3]) * K end
local seen = {}
local n = 0
Lib.run(name, script, 60, function(_, L, pose)
    n += 1
    if n % 6 ~= 0 then return end
    for _, q in L.limbs do
        if not q.swing and not q.lifted then
            local low = 1e9
            for _, v in parts[q.foot] or {} do
                local y = 0
                for i = 2, #v do
                    local cf = pose[v[i][1]]
                    y += (cf * (v[1] - rest[v[i][1]])).Y * v[i][2]
                end
                low = math.min(low, y)
            end
            local s = seen[q.foot] or { 1e9, -1e9, 0, 0 }
            seen[q.foot] = { math.min(s[1], low), math.max(s[2], low), s[3] + low, s[4] + 1 }
        end
    end
end)
for k, s in seen do print(string.format("%s %s %s: lowest skin %.2f to %.2f studs, mean %.2f", name, script, k, s[1], s[2], s[3] / s[4])) end
