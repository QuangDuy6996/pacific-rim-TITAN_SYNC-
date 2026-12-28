-- Every frame and specialisation can finish the story.
local Bots = require("./bots")
for frame = 1, #Bots.C.frames do
    for role = 1, #Bots.C.roles do
        local s = Bots.run("thuong", frame, 900 + frame * 10 + role, role)
        assert(s.status == "Win", "frame " .. frame .. " role " .. role .. ": " .. s.tip)
    end
end
print("PASS all " .. #Bots.C.frames * #Bots.C.roles .. " frame and specialisation pairs finish")
