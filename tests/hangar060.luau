-- Hangar V5 without the engine, with the real motion of the four machines: the towers find metal at every machine, nobody stands in the air, nothing rolls
-- with a flap down, everybody is away before something falls, every loose piece ends on the floor, the machine leaves without touching anything.
-- lune run tests/hangar060 [machine]        Logic only. How it looks is seen in Studio.
local Stage, Lib, process = require("./rc_stage"), require("../tools/mech_run050"), require("@lune/process")
local V, F = Stage.rb.Vector3.new, Stage.rb.CFrame.new
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 30 then print("FAIL", if type(what) == "function" then what() else what) end
    end
end
local Creature = Lib.load("CreatureLocomotion")
local Loco, Styles, Maint = Lib.load("HeavyLocomotion"), Lib.load("MechStyles", { CreatureLocomotion = Creature }), Lib.maint()
local People = Stage.new().load("HangarPeople")
-- the ways over the floor never go through a tower or the machine
local spots = { V(-4, 0, -17), V(9, 0, -20), V(-43, 0, -18), V(34, 0, 9.5), V(-31, 0, -21), V(31, 0, 30.6), V(-28.6, 0, 31.9), V(-34.8, 0, 38), V(27, 0, -27), V(-10, 0, -7) }
for _, a in spots do
    for _, b in spots do
        if a ~= b then
            local at = a
            local way = People.route(a, b)
            for _, p in way do
                check(not People.hits(at, p), function() return `from {a} to {b}: through something between {at} and {p}` end)
                at = p
            end
            check(at == b, "a way that does not arrive")
        end
    end
end
local only = process.args[1]
for frame, name in { "Gipsy", "Striker", "Atlas", "Hunter" } do
    if only and only ~= name then continue end
    local W = Stage.new()
    local Live, Prep = W.load("HangarLive"), W.load("PrepPlan")
    local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
    local actor
    actor = { ready = true, name = name, loco = L, gear = {}, body = { inside = function() end }, bay = Maint.new(L, function() end), reset = function() end, told = function() end, show = function() end,
        damage = { level = {}, gone = {}, seat = {}, set = function() end, mount = function() end, where = function(_, part) return if L.rest.Forearm_L and part == "LeftForearm" then "Forearm_L" elseif part == "LeftShoulder" then "Shoulder_L" elseif part == "RightShoulder" then "Shoulder_R" else "Torso", F(0, 0, if part == "Reactor" then -2.6 else 0) end } }
    local lens = nil
    local heard = {}
    local bay = Live.new({ view = function(p) lens = p end, send = function() end, sound = function() return { play = function(_, n) heard[n] = (heard[n] or 0) + 1 end } end })
    local dt = 1 / 30
    local data = { frame = frame, bay = nil, prep = nil }
    local options = { less = name ~= "Gipsy", lite = false, home = false } -- one machine with everything, the others as a weaker device shows them
    local g, crew, people, rel
    local was = {}
    local function each(label)
        local view = bay:step(data, actor, dt, options)
        g, crew, people, rel = bay.gantry, bay.crew, bay.people, bay.rel
        for _, s in { "L", "R" } do
            check(g.open[s] < 0.011 or g.lowest[s] > 0.89 or label == "start", function() return `{label}: tower {s} rolls with its flaps down` end)
        end
        if lens and not options.home then
            local p = bay:local3(lens)
            check(not (g.open.L < 0.01 and math.abs(p.X) > g.inner - 0.4 and math.abs(p.X) < g.outer + 0.3 and p.Z > g.front - 0.3 and p.Z < g.back + 0.3 and p.Y < 29), function() return `{label}: the lens is inside a tower, {p}` end)
        end
        for _, h in people.hands do
            local w = h.w
            check(math.abs(w.at.Y - g.levels[h.k]) < 0.02, function() return `{label}: {w.trade} at {w.at} is not on deck {h.k}` end)
            local x = math.abs(w.at.X) - math.abs(g:shift(h.side).X)
            local flap = g.flaps[`Flap{h.side}{h.k}{h.half}`]
            local k = flap.up
            check(x > g.inner - 0.05 or (x > g.inner - flap.long - 0.02 and k < 0.35), function() return `{label}: {w.trade} on deck {h.k}{h.side}{h.half} stands in the air, {x} of {g.inner - flap.long}, flap {k}` end)
            if w.touch and w.hold > 0.98 and not w.gone and w.short then check(w.short < 0.3, function() return `{label}: the tool of {w.trade} on deck {h.k}{h.side}{h.half} ({w.act}) ends {w.short} before the metal` end) end
        end
        for n, w in crew.list do
            if n <= 8 then continue end -- they hang on the crane
            local old = was[w]
            if old then check((w.at - old).Magnitude < 5.4 * dt + 0.01 or label == "start" or label == "return", function() return `{label}: {w.trade} jumps {(w.at - old).Magnitude}` end) end
            was[w] = w.at
        end
        for i, b in rel.bits do
            if b.state ~= "off" then check(b.at.X == b.at.X and b.at.Y > 0.03 and b.at.Magnitude < 60, function() return `{label}: piece {i} at {b.at}` end) end
        end
        for i, r in rel.ropes do
            if not r.fresh then
                local sum = 0
                for k = 2, r.n do sum += (r.p[k] - r.p[k - 1]).Magnitude end
                check(sum < r.long * (r.n - 1) * 1.35 + 0.5, function() return `{label}: cable {i} is {sum} long, not {r.long * (r.n - 1)}` end)
            end
        end
        return view
    end
    for _ = 1, 40 do each("start") end
    table.clear(was)
    local places = 0
    for _, h in people.hands do if h.place then places += 1 end end
    check(places >= 18, `{name}: only {places} places at the metal`)
    local worked = {}
    for _ = 1, 30 * (if options.less then 16 else 36) do
        each("idle")
        for i, h in people.hands do if h.state == "work" and (h.w.hold > 0.9 or h.w.gone) then worked[i] = true end end
    end
    local n = 0
    for _ in worked do n += 1 end
    check(n >= places - 2 - (if options.less then 3 else 0), `{name}: {n} of {places} have worked`)
    local held = 0
    for _, b in rel.bits do if b.state == "held" then held += 1 end end
    check(held == #rel.bits and held == (if options.less then 22 else 40), `{name}: {held} pieces hold`)
    -- ---- the bay lets go
    data.prep = { id = 1, at = 0, kind = "Full", robot = frame, map = "NewYork", mission = 1 }
    local lone = 0
    local clear, apart, last = nil, nil, nil
    local long = Prep.long("Full", frame) - 13.6
    for i = 1, math.floor(long / dt) do
        local t = i * dt
        data.prep.at = t
        each("release")
        local phase = Prep.at("Full", frame, t)
        local close = 0
        for _, r in people.posts do
            local p = r.w.at
            if p.Y < 1 and math.abs(p.X) < 13.5 and p.Z > -42 and p.Z < 9 then close += 1 if t > 6.3 then check(false, `{r.w.trade} is still at {p}, wants {r.safe}`) end end
        end
        if close == 0 and not clear then clear = t end
        if g.open.L == 1 and g.open.R == 1 and not apart then apart = t end
        local fly = 0
        for _, b in rel.bits do if b.state == "fall" or b.state == "held" then fly += 1 end end
        if fly == 0 and not last then last = t end
        lone = math.max(lone, rel.moving or 0)
        if phase ~= "Found" and phase ~= "Clear" and phase ~= "Sync" then -- the machine moves: nothing of the bay may be where it is
            for joint, hull in L.hull do
                local cf = bay:frame(joint)
                if cf then
                    for _, q in hull do
                        local p = cf * q
                        for _, s in { "L", "R" } do
                            local x = math.abs(p.X) - math.abs(g:shift(s).X)
                            if (p.X < 0) == (s == "L") then check(not (x > g.inner and x < g.outer and p.Z > g.front and p.Z < g.back and p.Y < 28), function() return `{name} {phase}: {joint} goes through tower {s} at {p}` end) end
                        end
                    end
                end
            end
        end
    end
    check(clear and clear < 6.2, `{name}: the floor is clear after {clear} s`)
    check(apart and apart < 9, `{name}: the towers are apart after {apart} s`)
    check(last and last < long - 1, `{name}: the last piece lies still after {last} s`)
    check((heard.BitLight or 0) + (heard.BitHeavy or 0) > 20 and (heard.TowerStop or 0) == 2 and (heard.WireOff or 0) == #rel.ropes and (heard.FlapUp or 0) == 7, function() return `{name}: heard {heard.BitLight} {heard.BitHeavy} {heard.TowerStop} {heard.WireOff} {heard.FlapUp}` end)
    print(string.format("%-8s %d places, floor clear %.1f s, towers apart %.1f s, last piece still %.1f s, most in the air at once %d, walks out at %.1f s", name, places, clear or -1, apart or -1, last or -1, lone, long - 3.4))
    -- ---- back again, then a rematch: free from the first moment
    bay:leave()
    data.prep = nil
    table.clear(was)
    for _ = 1, 60 do each("start") end
    check(g.open.L == 0 and g.fold < 0.6, `{name}: after a match the towers stand at the machine again`)
    table.clear(was)
    data.prep = { id = 2, at = 0, kind = "Rematch", robot = frame, map = "NewYork", mission = 1 }
    bay:step(data, actor, dt, options)
    table.clear(was)
    for i = 1, 60 do data.prep.at = i * dt each("rematch") end
    check(g.open.L == 1 and g.open.R == 1, `{name}: a rematch finds the machine free`)
end
print(string.format("hangar060: %d of %d right", count - fails, count))
if fails > 0 then error("hangar060 failed") end
