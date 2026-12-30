-- The warning on the ground closes in time, says which blow it is, and the maps' own discs stay away. lune run tests/telegraph090
local Lib, rb = require("../tools/mech_run050"), require("@lune/roblox")
local luau, fs = require("@lune/luau"), require("@lune/fs")
local last = {}
local env = { Vector3 = rb.Vector3, CFrame = rb.CFrame, Color3 = rb.Color3, Enum = rb.Enum, Instance = { new = function() return {} end },
    workspace = { BulkMoveTo = function(_, parts, at) last.parts, last.at = parts, table.clone(at) end } }
local T = luau.load(fs.readFile("src/client/Telegraph.luau"), { environment = env })()
local W = T.new({})
local e = { hp = 10, state = "Wind", attack = "Rush", tx = 5, tz = -7, x = 0, z = 0, radius = 20, duration = 1, untilAt = 3 }
local s = { enemy = e, t = 2, pins = { true } }
local function radius(i) local p = last.at[i].Position return math.sqrt((p.X - 5) ^ 2 + (p.Z + 7) ^ 2) end
W:step(s, 2, 0.6)
assert(math.abs(radius(1) - 20) < 0.01 and math.abs(radius(40) - 20) < 0.01, "starts as wide as the blow")
W:step(s, 2.5, 0.6)
assert(math.abs(radius(1) - 20) < 0.01 and math.abs(radius(40) - 10) < 0.01, "half the time, half the way")
local red = last.parts[1].Color
W:step(s, 2.9, 0.6)
assert(last.parts[40].Color ~= red and radius(40) < 2.1, "about to land")
e.unblockable = true W:step(s, 2.9, 0.6)
assert(last.parts[1].Color ~= red, "a blow that cannot be blocked has another colour")
e.state = "Chase" W:step(s, 3.1, 0.6)
assert(last.at[1].Position.Y < -100 and last.at[56].Position.Y < -100, "gone with the blow")
local h = T.hide(s)
assert(h.enemy.radius < 0.1 and h.enemy.tx == 5 and h.pins == s.pins and h.t == 2 and e.radius == 20, "the maps see the same match with a blow of no size")
assert(T.hide(nil) == nil)
print("PASS telegraph090: closes in time, two colours, leaves with the blow, maps draw nothing")
