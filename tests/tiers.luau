-- Can each difficulty be finished? Bots model relative pressure, not real pilots.
local Bots = require("./bots")
local wins = {}
for tier = 1, #Bots.C.tiers do
    for _, name in { "moi", "thuong", "gioi" } do
        local won, total = 0, 0
        for frame = 1, #Bots.C.frames do
            for seed = 1, 2 do
                local s = Bots.run(name, frame, seed * 53 + frame, 4, nil, tier)
                total += 1
                won += if s.status == "Win" then 1 else 0
            end
        end
        wins[name .. tier] = won / total
        print(string.format("     %-8s %-7s thang %d/%d", Bots.C.tiers[tier].name, name, won, total))
    end
end
assert(wins.gioi3 >= 0.5, "nightmare must stay winnable")
assert(wins.moi1 >= 0.7, "normal must suit new pilots")
assert(wins.moi1 >= wins.moi2 and wins.moi2 > wins.moi3, "tiers must actually get harder")
print("PASS every tier can be finished by a skilled pilot")
