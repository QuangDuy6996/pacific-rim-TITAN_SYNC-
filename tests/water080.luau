-- The field of waves: a body that walks lifts the sea before it and sinks it behind, a fall makes a hole and a ring that runs out, the sea comes to rest again.
-- lune run tests/water080        Logic only. How it looks is seen in Studio.
local Stage = require("./rc_stage")
local Sheet = Stage.new().load("WaterSheet")
local dt = 1 / 60
local function top(s)
    local m = 0
    for _, y in s.h do
        assert(y == y and math.abs(y) <= 5.5, "a height of " .. tostring(y))
        m = math.max(m, math.abs(y))
    end
    return m
end
for _, pace in { 6, 14, 34 } do -- a walk, a run, a dash
    local s, x = Sheet.new(), 0
    s:centre(0, 0, 13)
    for _ = 1, 4 * 60 do
        x += pace * dt
        s:centre(x, 0, 13)
        s:drive(x, 0, pace, 0, 3.5, dt)
        s:step(dt)
    end
    local front, back = -9, 9
    for d = 1, 12 do front, back = math.max(front, s:height(x + d, 0)), math.min(back, s:height(x - d, 0)) end
    print(string.format("pace %d: %.2f before, %.2f behind, most %.2f", pace, front, back, top(s)))
    assert(front > 0.25 and back < -0.2, "no wave before the body, or no trough behind it")
    for _ = 1, 3 * 60 do s:step(dt) end -- it has stopped: the water goes on
    assert(top(s) < front, "the sea does not calm")
    for _ = 1, 8 * 60 do s:step(dt) end
    assert(top(s) == 0 and s.alive <= 0, "still working on a sea at rest")
end
local s = Sheet.new()
s:centre(0, 0, 13)
s:drop(0, 0, 2.5, 7)
assert(s:height(0, 0) < -1.5 and s:height(9, 0) > 0.2, "no hole with a rim")
local far = 0
for _ = 1, 150 do
    s:step(dt)
    far = math.max(far, s:height(27, 0))
end
assert(far > 0.05, "the ring does not run out: " .. far)
local h = s:height(12, 0)
s:centre(12, 6, 13) -- the window moves, the sea does not
assert(math.abs(s:height(12, 0) - h) < 1e-9, "the wave went with the camera")
s:centre(4000, 0, 13)
assert(top(s) == 0)
local t0 = os.clock()
for _ = 1, 300 do s:tick() end
print(string.format("PASS water080: ring %.2f high at 27 studs, one step %.2f ms", far, (os.clock() - t0) / 0.3))
