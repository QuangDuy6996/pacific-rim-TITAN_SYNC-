-- The bay next door: the shutter covers the hole when shut and is gone when open, the machine is loaded only in quiet, leaves only behind a closed shutter,
-- and one that the engine has no room for leaves the shutter shut.
-- lune run tests/next070
local Stage = require("./rc_stage")
local V, F = Stage.rb.Vector3.new, Stage.rb.CFrame.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 30 then print("FAIL " .. what) end
    end
end
local W = Stage.new()
local Next, Set = W.load("HangarNext"), W.load("HangarSet")
local d, each = Next.door, Next.door.high / Next.slats
for k = 0, 20 do
    local open = k / 20
    for y = 0.5, d.high - 0.5, 0.5 do
        local covered = false
        for i = 1, Next.slats do if math.abs(Next.slat(i, open).Y - y) <= each / 2 + 0.05 then covered = true end end
        check(covered == (y > open * d.high - 0.05) or math.abs(y - open * d.high) < 0.6, `open {open}: height {y} covered {covered}`)
    end
    for i = 1, Next.slats do check(Next.slat(i, open).Y + each / 2 < 58, "a slat comes through the roof") end
end
-- when the machine comes and goes; the loading itself needs the engine and is played here
local set = Set.new(W.workspace or workspace)
local bay = Next.build(set)
local gone, seen = 0, nil
function bay:load(name)
    self.name, self.burn = name, V(35, 15, 80)
    self.body = { Destroy = function() gone += 1 seen = self.open end }
end
local function run(seconds, calm, name) for _ = 1, seconds * 30 do bay:step(1 / 30, calm, name, {}) end end
run(2, true, "Atlas")
check(bay.body == nil and bay.open == 0, "loaded before it is quiet")
run(8, true, "Atlas")
check(bay.body ~= nil and bay.open == 1, `not open after ten quiet seconds: {bay.open}`)
run(1, false, "Atlas")
check(gone == 0 and bay.open < 1, "the machine vanishes before the shutter is down")
run(5, false, "Atlas")
check(gone == 1 and seen == 0 and bay.open == 0, "the machine stays after the shutter is down")
run(10, true, "Hunter")
check(bay.name == "Hunter" and bay.open == 1, "nobody comes back")
run(6, true, "Gipsy")
check(gone == 2 and seen == 0, "another machine is swapped in sight")
bay:leave()
bay.failed = true
run(20, true, "Gipsy")
check(bay.body == nil and bay.open == 0, "the shutter opens on an empty bay")
print(`next070: {count - fails} of {count} right`)
if fails > 0 then error("next070 failed") end
