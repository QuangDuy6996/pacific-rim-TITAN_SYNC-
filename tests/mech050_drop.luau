-- The ocean drop without the engine: order and times of events, one and two robots, skip at any moment, a broken or slow environment, a partner who leaves.
-- lune run tests/mech050_drop [record:<Model> <out.json>]
local process, rb, fs, serde = require("@lune/process"), require("@lune/roblox"), require("@lune/fs"), require("@lune/serde")
local Lib = require("../tools/mech_run050")
local V = rb.Vector3.new
local Loco = Lib.load("HeavyLocomotion")
local Styles = Lib.load("MechStyles", { CreatureLocomotion = {} })
local Moves = Lib.load("MechMoves")
local said = {}
local Deploy = Lib.load("Deployment", { MechMoves = Moves })
local SEA, BED = 0, -7
local fails, count = 0, 0
local function check(ok, what)
    count += 1
    if not ok then
        fails += 1
        if fails < 15 then print("FAIL", what) end
    end
end
local function scene(names, change)
    local list, robots = {}, {}
    for i, name in names do
        local L = Loco.new(Lib.spec(name), Styles[name], Lib.scale, 0, 0, 0)
        L.ground = function() return BED, V(0, 1, 0) end
        robots[i] = { id = i, model = name, loco = L, spot = V(i * 26 - 13, 0, 40) }
    end
    local opts = { map = "HaLong", quality = "Balanced", waterY = SEA, yaw = 0.7, mine = 1, robots = robots, gameCamera = function() return rb.CFrame.lookAt(V(19, 22, 76), V(13, 11, 34)) end, on = function(e, d) table.insert(list, { e, d }) end, spawn = function(f, ...) coroutine.wrap(f)(...) end }
    for k, v in change or {} do opts[k] = v end
    local D = Deploy.new(opts)
    D:Start()
    return D, list, robots
end
local function names(list) local o = {} for i, e in list do o[i] = e[1] end return table.concat(o, " ") end

local film = string.match(process.args[1] or "", "^record:(%a+)$")
if film then
    local D, list, robots = scene({ film }, { yaw = 0 })
    local order, frames = nil, {}
    local function round(cf) local c = { cf:GetComponents() } for k = 1, 12 do c[k] = math.round(c[k] * 1e4) / 1e4 end return c end
    local x0, z0 = robots[1].spot.X, robots[1].spot.Z
    local n = 0
    while true do
        local out = D:Update(1 / 60)
        if out.control then break end
        n += 1
        if n % 2 == 0 then
            local r = D.robots[1]
            if not order then order = {} for j in r.pose do table.insert(order, j) end table.sort(order) end
            local row, move = {}, rb.CFrame.new(-x0, 0, -z0)
            for i, j in order do row[i] = round(move * r.pose[j]) end
            local lift = {}
            for i, c in D.context.robots[1].lift do lift[i] = { c.X - x0, c.Y, c.Z - z0 } end
            table.insert(frames, { j = row, at = { 0, 0, 0 }, lens = round(move * out.camera), fov = out.fov, light = { r.light.reactor, r.light.visor, r.light.lamps }, lift = lift, root = { r.at.X - x0, r.at.Y, r.at.Z - z0 }, t = D.t, hang = r.phase == "hang" })
        end
    end
    fs.writeFile(process.args[2], serde.encode("json", { model = film, script = "drop", scale = Lib.scale, rate = 30, joints = order, frames = frames, sea = SEA, bed = BED }))
    local s = {}
    for _, e in list do table.insert(s, string.format("%.2f %s", e[2].time, e[1])) end
    print(#frames, "frames;", table.concat(s, ", "))
    return
end

local ONE = "TransportStart Approach PrepareRelease Release WaterEntry GroundContact Compression Recovery Activation FirstStep GameplayStart Cleanup"
-- whole scene, every robot, several frame rates
for _, name in { "Gipsy", "Striker", "Atlas", "Hunter" } do
    local k = 0
    for _, rate in if name == "Gipsy" then { 15, 60, 120, 0 } else { 30 } do
        local D, list, robots = scene({ name })
        local L = robots[1].loco
        local under, bad, near, wet, jump, slide, last, held = 0, false, 1e9, 1e9, 0, 0, nil, {}
        while D.state ~= "done" do
            k += 1
            local dt = if rate > 0 then 1 / rate else (if k % 13 == 0 then 0.3 else 0.017)
            local out = D:Update(dt)
            if out.camera then
                local p = out.camera.Position
                if p.X ~= p.X or (D.robots[1].pose.Torso.Position.X ~= D.robots[1].pose.Torso.Position.X) then bad = true end
                wet = math.min(wet, p.Y - SEA)
                for _, j in { "Torso", "Head", "Pelvis", "Hand_L", "Hand_R" } do near = math.min(near, (p - D.robots[1].pose[j].Position).Magnitude) end
                local pel = D.robots[1].pose.Pelvis.Position
                if last then jump = math.max(jump, (pel - last).Magnitude / dt) end
                last = pel
                for i, q in L.limbs do
                    local foot = D.robots[1].pose[q.foot]
                    for _, s in { q.heel, V(0, 0, q.ball.Z) } do under = math.max(under, BED - (foot * (s - q.ankle)).Y) end
                    if D.robots[1].phase == "down" and not q.swing and q.shown == 0 then
                        local at = foot * (q.heel - q.ankle)
                        if held[i] and held[i][1] == q.pos then slide = math.max(slide, ((at - held[i][2]) * V(1, 0, 1)).Magnitude) else held[i] = { q.pos, at } end
                    else held[i] = nil end
                end
            end
            table.clear(L.events)
            if D.t > 40 then bad = true break end
        end
        local tag = `{name} at {rate}`
        check(names(list) == ONE, `{tag}: {names(list)}`)
        check(not bad, `{tag}: a number is lost`)
        check(under < 0.01, `{tag}: sole {under} under the bed`)
        check(slide < 0.02, `{tag}: feet slide {slide}`)
        check(near > 5, `{tag}: camera {near} from the body`)
        check(wet > 0.9, `{tag}: camera {wet} over the water`)
        check(jump < 75, `{tag}: pelvis moves {jump} studs a second`)
        check((L.at - V(13, 0, 40)).Magnitude < 0.6, `{tag}: ends at {L.at}`)
        local want = { TransportStart = 0, Approach = 2, PrepareRelease = 5.6, Release = 6.4, WaterEntry = 7.1, GroundContact = 7.25, Compression = 7.3, Recovery = 8.2, Activation = 9.6, FirstStep = 11.4, GameplayStart = 13.6, Cleanup = 15 }
        for _, e in list do check(math.abs(e[2].time - want[e[1]]) < (if e[1] == "FirstStep" then 0.7 else 0.12) + (if rate == 0 then 0.3 else 1 / rate), `{tag}: {e[1]} at {e[2].time}, contract {want[e[1]]}`) end
        for _, e in list do if e[1] == "WaterEntry" then check(e[2].strength > 0.5 and e[2].strength <= 1 and #e[2].feet == 2, `{tag}: water {e[2].strength}`) end end
    end
end
-- two robots, a full environment that counts
local function env(change)
    local e = { calls = {}, live = 0 }
    for _, m in { "Initialize", "Start", "Update", "HandleEvent", "Skip", "Reset", "Destroy" } do
        e[m] = function(self, ...) self.calls[m] = (self.calls[m] or 0) + 1 if change and change[m] then change[m](self, ...) end end
    end
    return e
end
do
    local e = env({ Update = function(self, _, c) self.n = #c.robots self.lift = c.robots[1].lift[4] end })
    local D, list = scene({ "Gipsy", "Atlas" }, { env = e })
    while D.state ~= "done" do D:Update(1 / 30) end
    local n = {}
    for _, x in list do n[x[1]] = (n[x[1]] or 0) + 1 end
    check(n.Release == 2 and n.WaterEntry == 2 and n.GroundContact == 2 and n.Activation == 2 and n.FirstStep == 2 and n.GameplayStart == 1 and n.Cleanup == 1 and n.TransportStart == 1, `pair: {names(list)}`)
    check(e.calls.Initialize == 1 and e.calls.Start == 1 and e.calls.Destroy == 1 and e.calls.HandleEvent == #list and e.n == 2 and e.lift ~= nil, "pair: environment is called as agreed")
    -- one of the pair leaves at many moments
    for k = 1, 14 do
        local x = env()
        local D2, l2, r2 = scene({ "Gipsy", "Hunter" }, { env = x, mine = 2 })
        for _ = 1, k * 28 do D2:Update(1 / 30) end
        D2:Leave(1)
        check(#D2.robots == 1 or D2.state == "done", "leave: one is left")
        while D2.state ~= "done" and D2.t < 30 do D2:Update(1 / 30) end
        check(l2[#l2][1] == "Cleanup" and (r2[2].loco.at - r2[2].spot).Magnitude < 0.6, `leave at {k}: ends with {l2[#l2][1]} at {r2[2].loco.at}`)
    end
end
-- skip and cancel at many moments, twice, also while loading
for k = 0, 24 do
    local x = env(if k == 0 then { Initialize = function() coroutine.yield() end } else nil)
    local D, list, robots = scene({ "Gipsy" }, { env = x })
    for _ = 1, k * 18 do D:Update(1 / 30) end
    local before = #list
    local was = D.state
    if k % 2 == 0 then D:Skip() D:Skip() else D:Cancel() D:Destroy() end
    if was ~= "done" then check(#list == before + 1 and list[#list][1] == "Cleanup", `skip {k}: then {names(list)}`) check(x.calls.Skip == 1, `skip {k}: environment told {x.calls.Skip}`) end
    check(x.calls.Destroy == 1, `skip {k}: environment destroyed {x.calls.Destroy} times`)
    local L = robots[1].loco
    check(L.action == nil and L.high.x == 0 and L.tilt == nil and (L.at - V(13, 0, 40)).Magnitude < 0.6, `skip {k}: robot at {L.at}`)
    local o = D:Update(1 / 30)
    check(o.done and o.control and o.camera == nil and #list == (if was == "done" then before else before + 1), `skip {k}: silence and control`)
end
-- an environment that breaks in each place, and one that never gets ready
local quiet = warn
for _, m in { "Initialize", "Start", "Update", "HandleEvent" } do
    local x = env({ [m] = function() error("broken on purpose") end })
    local D, list = scene({ "Gipsy" }, { env = x })
    while D.state ~= "done" and D.t < 30 do D:Update(1 / 15) end
    check(names(list) == ONE and x.calls[m] == 1 and x.calls.Destroy == 1, `environment broken in {m}: {names(list)}, called {x.calls[m]}, destroyed {x.calls.Destroy}`)
end
do
    local x = env({ Initialize = function() coroutine.yield() end })
    local D, list = scene({ "Gipsy" }, { env = x })
    local real = 0
    while D.state ~= "done" and real < 30 do D:Update(1 / 15) real += 1 / 15 end
    check(names(list) == ONE and real > 18.5 and real < 19.5, `environment never ready: whole scene in {real} s`)
end
print(`mech050 drop: {count - fails} of {count} right`)
if fails > 0 then process.exit(1) end
