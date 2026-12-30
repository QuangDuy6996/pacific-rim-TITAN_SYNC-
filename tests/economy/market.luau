-- One share of the economy runs: luau -O2 --codegen tests/economy/market.luau -a <share> <shares> <seeds per cell>
-- Real matches of the battle code with bot pilots and the real pay of Inventory; tools/economy090.py runs all shares and makes the tables.
local P = require("../claude_pilots")
local C, B = P.C, P.B
local I = require("../../src/server/Inventory")
local G = require("../../src/server/Progress")(I)
local BD = require("../../src/server/BattleDamage")(require("../../src/shared/MechParts"))
local args = { ... }
local share, shares, seeds = tonumber(args[1]) or 0, tonumber(args[2]) or 1, tonumber(args[3]) or 1
local books: { [any]: any } = {}
local seedNow = 0
B.struck = function(_, m, n, group, from, blocked, steady, part) -- as the host does
    books[m] = books[m] or BD.new(seedNow)
    BD.hit(books[m], { amount = n, max = m.max, group = group, attack = from.attack, blocked = blocked, steady = steady, part = part, last = m.hp <= 0, x = from.x, z = from.z, mx = m.x, mz = m.z, yaw = m.yaw })
end
local n = -1
for mode = 1, 9 do -- 9: Survival held for 600 s instead of 330, for comparison only
    local real = if mode == 9 then 6 else mode
    for tier = 1, 3 do
        for _, skill in { "moi", "thuong", "gioi", "toi uu" } do
            for seed = 1, seeds do
                n += 1
                if n % shares ~= share then continue end
                table.clear(books)
                seedNow = seed * 7907 + mode * 131 + tier * 17
                local frame = (seed - 1) % #C.frames + 1
                C.tune.survive = if mode == 9 then 600 else 330
                local r, s = P.play({ kind = skill, frames = { frame }, mode = real, tier = tier, seed = seedNow })
                local p = I.new()
                math.randomseed(seedNow)
                I.apply(p, { kind = "Result", id = "m", at = 1, win = r.win, bonus = s.bonus, cap = B.cap(s), week = 1, foe = s.enemy.kind, frame = frame, item = I.roll("i", math.random), route = s.branch, wave = s.wave })
                assert(p.credits == r.cr, "pay differs from the bot table")
                local book = books[s.mechs[1]] or BD.new(seedNow)
                local q = G.quote(BD.snapshot(book, { MatchId = "m", MechId = frame, PilotIds = { 1 }, MissionId = real, MapId = "", MatchResult = s.status }))
                local xp = G.xp({ win = r.win, side = r.side == true, seconds = math.floor(r.t), tier = tier })
                print(string.format("%d,%d,%s,%d,%d,%.1f,%d,%d,%d,%d,%.0f", mode, tier, skill, seed, if r.win then 1 else 0, r.t, p.credits, p.scrap, xp, q.credits, q.seconds))
            end
        end
    end
end
