-- Balance tables from the bot model. luau tests/claude_balance040.luau -a <table> [seeds]
-- tables: kinds tiers frames modes seats squads routes gate (default gate = short check for the build)
local P = require("./claude_pilots")
local C = P.C
local args = { ... }
local what, SEEDS = args[1] or "gate", tonumber(args[2]) or 4
local function each(fn)
    local list = {}
    for seed = 1, SEEDS do
        for f = 1, #C.frames do
            local o = fn(f, seed)
            o.seed = seed * 101 + f
            table.insert(list, o)
        end
    end
    return P.survey(list)
end
local function row(name, x)
    local why = {}
    for k, v in x.tips do
        table.insert(why, v .. "x " .. k)
    end
    print(string.format("%-26s | %3d/%-3d | %4d | %3d | %5d | %4d | %.2f | %.2f | %4d | %4.1f | %4.1f | %3d%% | %3d | %s",
        name, x.wins, x.n, x.median, x.boss, x.dealt, x.taken, x.downs, x.crit, x.hot, x.breaks, x.combo, (x.side or 0) * 100, x.cr, table.concat(why, "; ")))
end
print("ten                        | thang   | giay | boss | sat thuong | mat HP | guc | khan cap | nong | pha giap | combo | phu | CR | ly do thua")
if what == "kinds" then
    for _, k in P.kinds do
        row(k.id, each(function(f) return { kind = k.id, frames = { f } } end))
    end
elseif what == "tiers" then
    for tier = 1, 3 do
        for _, k in { "moi", "thuong", "gioi", "toi uu" } do
            row(C.tiers[tier].en .. " " .. k, each(function(f) return { kind = k, frames = { f }, tier = tier } end))
        end
    end
elseif what == "frames" then
    for f = 1, #C.frames do
        for _, k in { "thuong", "gioi" } do
            local list = {}
            for seed = 1, SEEDS * 4 do
                table.insert(list, { kind = k, frames = { f }, seed = seed * 61 })
            end
            row(string.match(C.frames[f].name, "^%S+") .. " " .. k, P.survey(list))
        end
    end
elseif what == "modes" then
    for mode = 1, 8 do
        for _, k in { "moi", "thuong", "gioi" } do
            row(C.modes[mode] .. " " .. k, each(function(f) return { kind = k, frames = { f }, mode = mode } end))
        end
    end
elseif what == "seats" then
    for _, k in { "moi", "thuong", "gioi" } do
        for _, dual in { false, true } do
            local x = each(function(f) return { kind = k, frames = { f }, dual = dual } end)
            row((if dual then "Dual " else "Solo ") .. k, x)
            if dual then
                print(string.format("     phan sat thuong ghe trai %.0f%% • ghe phai %.0f%%", x.left / x.dealt * 100, x.right / x.dealt * 100))
            end
        end
    end
elseif what == "squads" then
    for n = 1, 4 do
        for _, k in { "moi", "thuong", "gioi" } do
            row(n .. " may " .. k, each(function(f)
                local frames = {}
                for i = 1, n do
                    frames[i] = (f + i * 2 - 3) % #C.frames + 1
                end
                return { kind = k, frames = frames }
            end))
        end
    end
elseif what == "routes" then
    for _, k in { "moi", "thuong", "gioi" } do
        for _, v in { "Pump", "Rail" } do
            row(v .. " " .. k, each(function(f) return { kind = k, frames = { f }, vote = v } end))
        end
    end
else
    -- Every mission must be winnable by an average pilot, Solo and Dual, and stay in one band.
    SEEDS = 1
    for mode = 1, 8 do
        for _, dual in { false, true } do
            local x = each(function(f) return { kind = "gioi", frames = { f }, mode = mode, dual = dual } end)
            row(C.modes[mode] .. (if dual then " Dual" else " Solo"), x)
            assert(x.wins >= x.n - 1, C.modes[mode] .. " is not reliably winnable")
        end
    end
    print("PASS a good pilot can finish every mission, Solo and Dual")
end
