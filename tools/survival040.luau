-- How long should Survival last? Compares relief at 330, 450 and 600 s without touching the game: the number is
-- swapped in memory in a copy of Battle. Bot pilots from tests/claude_pilots.luau, a model and not player data.
-- lune run tools/survival040 [seconds] [seeds] [tier] [pilot ...]     One process per time keeps it quick.
local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local args = process.args
local HOLD, SEEDS, TIER = tonumber(args[1]) or 330, tonumber(args[2]) or 4, tonumber(args[3]) or 1
local PAUSE = 20 -- seconds between two matches

local loaded = {}
local function load(path)
    if loaded[path] == nil then
        local text = fs.readFile(path)
        if path == "src/server/Battle.luau" then
            local n
            text, n = text:gsub("%f[%d]330%f[%D]", tostring(HOLD))
            assert(n == 2, "Battle no longer holds the relief time in two places: " .. n)
        end
        loaded[path] = luau.load(text, {
            debugName = path, injectGlobals = true, codegenEnabled = true,
            environment = { require = function(name)
                return load((name:gsub("^%.%./", "")) .. ".luau")
            end },
        })()
    end
    return loaded[path]
end
local P = load("tests/claude_pilots.luau")
local kinds = {}
for i = 4, #args do
    table.insert(kinds, args[i])
end
if #kinds == 0 then
    kinds = { "moi", "thuong", "gioi", "thien thu" }
end
for _, kind in kinds do
    local n, wins, cr, time, cores, waves, times, tips = 0, 0, 0, 0, 0, 0, {}, {}
    for seed = 1, SEEDS do
        for frame = 1, #P.C.frames do
            for _, dual in { false, true } do
                local r, s = P.play({ kind = kind, mode = 6, tier = TIER, frames = { frame }, dual = dual, seed = seed * 101 + frame })
                n += 1
                wins += if r.win then 1 else 0
                cr += r.cr
                time += r.t + PAUSE
                cores += if r.win then 1 else 0
                waves += s.score
                table.insert(times, r.t)
                if not r.win then
                    tips[r.tip] = (tips[r.tip] or 0) + 1
                end
            end
        end
    end
    table.sort(times)
    local why = {}
    for k, v in tips do
        table.insert(why, v .. "x " .. k)
    end
    print(("%d s | muc %d | %-10s | thang %3d/%d (%3.0f%%) | trung vi %4.0f s | %5.0f CR/gio | %4.1f luot rut/gio | ha %.1f quai | %s"):format(
        HOLD, TIER, kind, wins, n, wins / n * 100, times[math.ceil(n / 2)], cr / time * 3600, cores / time * 3600, waves / n, table.concat(why, "; ")))
end
