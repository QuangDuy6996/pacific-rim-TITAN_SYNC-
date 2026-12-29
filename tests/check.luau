-- Headless contract exercise, not a substitute for engine tests.
-- SEED=n replays another match. The default keeps the build repeatable.
math.randomseed(tonumber(require("@lune/process").env.SEED) or 7)
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local root = rb.deserializePlace(fs.readFile("build/TitanSync.rbxlx"))
local client = root:GetService("StarterPlayer").StarterPlayerScripts.Bridge
local host = root:GetService("ServerScriptService").Authority
local shared = root:GetService("ReplicatedStorage")
local count = 0
for _, item in root:GetDescendants() do
    if item:IsA("LuaSourceContainer") then
        luau.load(item.Source)
        count += 1
    end
end
print("PASS place roundtrip, embedded sources", count)
local function signal()
    local s = {}
    function s:Connect(cb)
        local prev = self.fire
        self.fire = function(...)
            if prev then prev(...) end
            cb(...)
        end
    end
    return s
end
-- Instances and the workspace are those of the other tests: parents, children and property types behave as in the engine.
local stage = require("./rc_stage").new()
local node, registry, ws = stage.node, stage.parts, stage.workspace
local runner = { Heartbeat = signal() }
function runner:BindToRenderStep(n, r, cb)
    self.render = cb
end
local controller = {
    InputBegan = signal(),
    InputChanged = signal(),
    InputEnded = signal(),
    WindowFocusReleased = signal(),
    TouchEnabled = false,
    KeyboardEnabled = true,
}
function controller:IsKeyDown()
    return false
end
function controller:GetFocusedTextBox()
    return nil
end
local remote = { OnServerEvent = signal() }
local frames = { OnClientEvent = signal() }
local rep = { Command = remote, Frame = frames, Titan = shared.Titan }
local book = setmetatable({}, { __index = function(_, k) return shared.Titan[k] end })
function book:WaitForChild(k)
    return shared.Titan[k]
end
function rep:WaitForChild(k)
    return if k == "Titan" then book else self
end
function rep:FindFirstChild()
    return nil
end
local players = { PlayerAdded = signal(), PlayerRemoving = signal(), members = {} }
function players:GetPlayers()
    return self.members
end
local uuid = 0
local game = {
    Players = players,
    RunService = runner,
    Lighting = node("Lighting"),
    ReplicatedStorage = rep,
    UserInputService = controller,
    GuiService = {},
    HttpService = {
        GenerateGUID = function()
            uuid += 1
            return "id" .. uuid
        end,
    },
}
function game:GetService(k)
    return self[k]
end
local env = {
    game = game,
    workspace = ws,
    Instance = { new = node },
    Random = {
        new = function()
            return {
                NextNumber = function(_, x, y)
                    return ((x or 0) + (y or 1)) / 2
                end,
                NextInteger = function(_, x, y)
                    return math.floor((x + y) / 2)
                end,
            }
        end,
    },
    task = {
        spawn = function(f, ...)
            f(...)
        end,
        wait = function()
            error("memory records must never yield")
        end,
    },
}
for _, k in
    {
        "CFrame",
        "Vector3",
        "Vector2",
        "Color3",
        "Enum",
        "UDim",
        "UDim2",
        "ColorSequence",
        "NumberSequence",
        "NumberSequenceKeypoint",
        "ColorSequenceKeypoint",
        "NumberRange",
        "Rect",
        "Font",
    }
do
    env[k] = rb[k]
end
local modules = {}
local function execute(item)
    if modules[item.Name] then
        return modules[item.Name]
    end
    local options = table.clone(env)
    options.script = item
    local v = luau.load(item.Source, { debugName = item.Name, environment = options, injectGlobals = true })()
    if item.Name == "Trade" then
        -- Keep the instance the host builds so the test can flip its switch.
        local build = v
        v = function(...)
            local made = build(...)
            modules.TradeSwitch = made
            return made
        end
    end
    modules[item.Name] = v
    return v
end
env.require = execute
function frames:FireClient(p, d)
    p.data = d
    if p == players.LocalPlayer then
        self.OnClientEvent.fire(d)
    end
end
local base = 0
function remote:FireServer(e, num, ...)
    self.OnServerEvent.fire(players.LocalPlayer, e, num + base, ...)
end
local function pilot(n)
    local p = {
        UserId = n,
        DisplayName = "Pilot" .. n,
        GetNetworkPing = function()
            return 0.05
        end,
        WaitForChild = function(_, k)
            return node(k)
        end,
    }
    table.insert(players.members, p)
    players.PlayerAdded.fire(p)
    return p
end
execute(host.Host)
local a = pilot(1)
players.LocalPlayer = a
execute(client.Play)
local function loop(n)
    for i = 1, n do
        runner.Heartbeat.fire(1 / 30)
        runner.render(1 / 30)
    end
end
local function press(name)
    controller.InputBegan.fire({ KeyCode = rb.Enum.KeyCode[name] }, false)
end
local function cmd(p, n, k, v, w)
    remote.OnServerEvent.fire(p, p.data.epoch, n, k, v or 0, w or 0)
end
loop(35)
assert(a.data.frame == 1)
local function snapshot(name)
    if not fs.isDir("reports") then
        fs.writeDir("reports")
    end
    local function coords(cf)
        return table.concat({ cf:GetComponents() }, ",")
    end
    local list = { coords(ws.CurrentCamera.CFrame) .. "," .. ws.CurrentCamera.FieldOfView }
    for _, x in registry do
        if x.Parent and not x.Parent.dead and (x.Transparency or 0) < 0.8 then
            local t = x.Size
            table.insert(list, coords(x.CFrame) .. "," .. table.concat({
                t.X,
                t.Y,
                t.Z,
                x.Color.R,
                x.Color.G,
                x.Color.B,
                if x.Material == rb.Enum.Material.Neon then 1 else 0,
                if x.Shape == rb.Enum.PartType.Ball
                    then 1
                    elseif x.Shape == rb.Enum.PartType.Cylinder then 2
                    else 0,
            }, ","))
        end
    end
    if require("@lune/process").env.EXPORT_SCENE then
        fs.writeFile("reports/" .. name .. ".csv", table.concat(list, "\n"))
    end
end
snapshot("lobby")
-- There is no converted model in this place, so the client cannot show the film before the match: it has to say so by itself, soon.
local function start(most)
    press("Return")
    for i = 1, most * 30 do
        loop(1)
        if a.data.s and a.data.s.status == "Play" then return i / 30 end
    end
    error("the match did not start")
end
local waited = start(9)
assert(waited > 3, "the film was not offered at all")
print(string.format("PASS a client without models leaves the film by itself, match after %.1f s", waited))
loop(30)
assert(a.data.seat == "Solo" and a.data.s.enemy.kind == 1)
snapshot("duel")
press("E")
loop(30)
assert(a.data.stat.damage > 0)
press("Q")
loop(20)
controller.TouchEnabled = true
controller.KeyboardEnabled = false
loop(16)
controller.TouchEnabled = false
controller.KeyboardEnabled = true
print("PASS lobby -> Solo, camera, rig transforms, ranged damage, desktop/touch HUD")
local reactor = a.data.s.mechs[1]
reactor.heat = 100
loop(5)
press("G")
loop(3)
assert(reactor.stabilizer == 1)
controller.WindowFocusReleased.fire()
assert(not reactor.stabilizer and not reactor.used)
local g = { KeyCode = rb.Enum.KeyCode.G, UserInputType = rb.Enum.UserInputType.Keyboard }
controller.InputBegan.fire(g, false)
loop(17)
controller.InputEnded.fire(g)
assert(reactor.mode == "Critical" and reactor.used)
print("PASS Solo keyboard hold, focus cancellation, re-hold and release")
for _ = 1, 30 * 300 do
    if a.data.s.status ~= "Play" then
        break
    end
    loop(1)
end
assert(a.data.s.status == "Loss")
print("PASS unattended defeat + report", math.floor(a.data.s.t))
-- The practice room replays, slowed, a blow that got through in the match just lost.
cmd(a, 40000, "Home")
loop(46)
for i = 1, 8 do
    cmd(a, 40000 + i, "Contract")
    loop(2)
end
loop(10)
assert(a.data.contract == 9)
cmd(a, 40009, "Join")
loop(60)
local drill = a.data.s.drill
assert(drill and a.data.s.slow and a.data.s.enemy.kind == drill.kind, "practice did not rehearse the miss")
cmd(a, 40010, "Home")
loop(46)
cmd(a, 40011, "Contract")
loop(6)
assert(a.data.contract == 1)
print("PASS practice rehearses the missed blow", drill.attack)
cmd(a, 50000, "Home")
loop(46)
-- Options survive leaving the server and drive the real client after coming back.
local kc = rb.Enum.KeyCode
local defaults = execute(host.Record)(execute(shared.Titan.Config), execute(host.Inventory)).binds
for i, item in execute(client.Keybinds).list() do
    assert(kc[item.key].Value == defaults[i], "server and client disagree on key " .. item.action)
end
cmd(a, 50001, "Bind", 1, kc.P.Value)
cmd(a, 50002, "Option", 6, 3)
cmd(a, 50003, "Bind", 2, kc.W.Value)
cmd(a, 50004, "Role")
loop(150)
players.PlayerRemoving.fire(a)
loop(3)
players.PlayerAdded.fire(a)
loop(10)
assert(a.data.options and a.data.options.scale == 3 and a.data.options.binds[1] == kc.P.Value)
assert(a.data.options.binds[2] == defaults[2] and a.data.role == 2 and a.data.transient)
loop(150)
assert(not a.data.options, "options should not be resent forever")
start(9)
loop(10)
press("Q")
loop(1)
assert(a.data.s.mechs[1].guard == 0, "old key still bound")
press("P")
loop(1)
assert(a.data.s.mechs[1].guard > a.data.s.t, "restored key does not work")
print("PASS rebinding, HUD size and role survive leaving and rejoining")
cmd(a, 50000, "Home")
loop(46)
for i, v in { { "Bind", 0, 0 }, { "Option", 6, 2 }, { "Role" }, { "Role" }, { "Role" } } do
    cmd(a, 50000 + i, v[1], v[2], v[3])
    loop(2)
end
-- Rejoin once more so the client drops the test layout too.
loop(150)
players.PlayerRemoving.fire(a)
loop(3)
players.PlayerAdded.fire(a)
loop(10)
assert(a.data.role == 1 and a.data.options.binds[1] == defaults[1])
local b = pilot(2)
loop(10)
-- Trading through real commands. Refused while the switch is off.
do
    local vault = modules.Profiles.db.mem
    for id, uid in { "core-a", "core-b" } do
        table.insert(vault["pilot:" .. id].items, 1, { uid = uid, tier = id, grade = 1, trait = false, origin = "Earned", rerolls = 0, version = 1 })
    end
    local n = 100
    local function both(k, x, y)
        for _, p in { a, b } do
            n += 1
            cmd(p, 50010 + n, k, if p == a then x else y or x)
        end
        loop(10)
    end
    both("Option", 1, 1)
    loop(150)
    both("TradeAsk", 2, 1)
    assert(not a.data.deal and a.data.msg == "Trao đổi đang tắt", a.data.msg)
    local trade = modules.TradeSwitch
    trade.enabled = true
    both("TradeAsk", 2, 1)
    assert(a.data.deal and a.data.deal.name == "Pilot2")
    both("TradePick", 1)
    assert(a.data.deal.mine.uid == "core-a" and a.data.deal.theirs.uid == "core-b")
    both("TradeOk", a.data.deal.rev)
    assert(a.data.deal.phase == "Count")
    loop(100)
    both("TradeOk", a.data.deal.rev)
    assert(not a.data.deal and a.data.msg == "Đã đổi xong", a.data.msg)
    local one, two = vault["pilot:1"], vault["pilot:2"]
    assert(one.items[1].uid == "core-b" and two.items[1].uid == "core-a" and not one.items[1].lock)
    assert(vault["item:core-a"].owner == 2 and not next(one.trades) and not next(two.trades))
    both("TradeAsk", 2, 1)
    cmd(a, 50010 + n + 1, "TradeStop")
    loop(8)
    assert(not a.data.deal and not b.data.deal)
    trade.enabled = false
    print("PASS trading is off by default, full exchange through commands when allowed")
end
players.PlayerRemoving.fire(b)
loop(3)
players.PlayerAdded.fire(b)
players.PlayerRemoving.fire(a)
loop(3)
players.PlayerAdded.fire(a)
loop(10)
cmd(a, 50011, "Seat")
cmd(b, 1, "Seat")
cmd(b, 2, "Seat")
base = 50012
cmd(a, 50012, "Join")
cmd(b, 3, "Join")
loop(200)
assert(a.data.seat == "Left" and b.data.seat == "Right")
cmd(b, 4, "Gun")
loop(18)
assert(a.data.other.damage > 0)
cmd(b, 5, "Move", 0 / 0, 0)
local core = a.data.s.mechs[1]
core.heat = 100
loop(5)
local deadline = core.window
controller.InputBegan.fire(g, false)
cmd(b, 6, "Hold", core.attempt)
loop(17)
assert(core.stabilizer == 1 and core.releasePilot == 2)
local stale = b
players.PlayerRemoving.fire(stale)
table.remove(players.members, assert(table.find(players.members, stale)))
b = pilot(2)
cmd(stale, 999999, "Hold", core.attempt)
players.PlayerRemoving.fire(stale)
remote.OnServerEvent.fire(b, a.data.epoch - 1, 999998, "Hold", core.attempt, 0)
loop(3)
assert(b.data and b.data.epoch == a.data.epoch, "late leave removed new connection")
cmd(b, 1, "Hold", core.attempt)
loop(4)
assert(a.data.seat == "Solo" and not core.releasePilot, "rejoin interrupted Solo hold")
controller.WindowFocusReleased.fire()
loop(5)
assert(a.data.seat == "Left" and b.data.seat == "Right")
controller.InputBegan.fire(g, false)
cmd(b, 2, "Hold", core.attempt)
loop(17)
assert(core.stabilizer == 1 and core.releasePilot == 2)
players.PlayerRemoving.fire(b)
assert(core.stabilizer == 1 and not core.releasePilot and core.window == deadline)
controller.InputEnded.fire(g)
assert(core.used, "Solo release lost between PlayerRemoving and Heartbeat")
loop(8)
assert(a.data.seat == "Solo" and not a.data.dual)
players.PlayerAdded.fire(b)
loop(45)
assert(a.data.seat == "Left")
print("PASS preserved Solo hold on rejoin, immediate G release before Heartbeat")
print("PASS dual pairing, cross-seat damage, NaN rejection, dropout and rejoin")
-- Retire the simulated second seat, complete the remainder of a live match through real client input.
players.PlayerRemoving.fire(b)
loop(10)
function controller:IsKeyDown(key)
    local s = a.data.s
    if not s then
        return false
    end
    local e, m = s.enemy, s.mechs[1]
    return key == rb.Enum.KeyCode.W and (e.x - m.x) ^ 2 + (e.z - m.z) ^ 2 > 23 ^ 2
end
local function punch()
    controller.InputBegan.fire(
        { KeyCode = { Name = "Unknown" }, UserInputType = rb.Enum.UserInputType.MouseButton2 },
        false
    )
end
for n = 1, 40000 do
    local s = a.data.s
    if not s or s.status ~= "Play" then
        break
    end
    local e, m = s.enemy, s.mechs[1]
    if s.voting > s.t and n % 12 == 0 then
        press("Two")
    end
    if s.rail and s.wave == 5 and n % 15 == 0 then
        press("Y")
    end
    if m.hp < m.max - 80 and n % 18 == 0 then
        press("H")
    end
    if (e.state == "Wind" or e.state == "Dive") and e.untilAt - s.t < 0.38 and n % 4 == 0 then
        press("Q")
    elseif n % 17 == 0 and e.hp > 0 then
        if (e.x - m.x) ^ 2 + (e.z - m.z) ^ 2 > 33 ^ 2 then
            press("E")
        else
            punch()
        end
    end
    runner.Heartbeat.fire(1 / 30)
    if n % 3 == 0 then
        runner.render(0.1)
    end
end
print(a.data.s.status, a.data.s.wave, a.data.reward, a.data.s.t)
assert(a.data.s.status == "Win" and a.data.s.branch == "Rail" and #a.data.reward > 0)
local old = a.data.epoch
cmd(a, 90000, "Again")
loop(110)
assert(a.data.epoch > old and a.data.s and a.data.s.wave == 1)
print("PASS five-wave client/server bridge, reward receipt, rematch")
