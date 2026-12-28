-- Match length against MASTER_PROMPT 02 (10-15 minutes), using the bot profiles.
local Bots = require("./bots")
local r = {}
for _, name in { "moi", "thuong", "gioi" } do
    local x = Bots.survey(name, 4)
    r[name] = x
    print(string.format("     %-7s thang %d/%d  p10 %d  giua %d  p90 %d  boss %d", name, x.wins, x.total, x.low, x.median, x.high, x.boss))
end
assert(r.thuong.median >= 600 and r.thuong.median <= 900, "average pilot outside 10-15 minutes")
assert(r.thuong.wins == r.thuong.total and r.gioi.wins == r.gioi.total)
assert(r.moi.wins >= r.moi.total * 0.75, "new pilots lose too often")
assert(r.gioi.median >= 420 and r.gioi.median < r.thuong.median, "skill should shorten the match")
print("PASS pacing: average pilot 10-15 minutes, new pilots mostly win")

-- Every frame and specialisation can finish the story.
for frame = 1, #Bots.C.frames do
    for role = 1, #Bots.C.roles do
        local s = Bots.run("thuong", frame, 900 + frame * 10 + role, role)
        assert(s.status == "Win", "frame " .. frame .. " role " .. role .. ": " .. s.tip)
    end
end
print("PASS all " .. #Bots.C.frames * #Bots.C.roles .. " frame and specialisation pairs finish")
