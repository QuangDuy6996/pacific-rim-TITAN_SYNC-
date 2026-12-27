local new = require("../src/client/Highlights")
local h = new()
local function sample(t, combo, saved)
    h.record({s = {t = t, saved = saved}, stat = {damage = t, block = 0, breaks = 0, combo = combo, aid = 0}})
end
for t = 0, 40 do
    sample(t, if t >= 10 then 1 else 0, if t >= 14 then 1 else 0)
end
local clip = h.clip()
assert(#clip == 9 and clip[1].s.t < 10 and clip[9].s.t >= 14)
table.clear(clip)
assert(#h.clip() == 9)
h = new()
assert(#h.clip() == 0)
sample(0, 0, 0)
sample(1, 0, 0)
assert(#h.clip() == 2)
print("PASS highlights: selection, duration, repeated viewing, reset and short match")
