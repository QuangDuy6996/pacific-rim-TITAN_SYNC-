-- Kiểm thử rò rỉ đối tượng (Part), rò rỉ kết nối sự kiện (Connection) và zero Instance.new trong vòng lặp render
-- qua 10 lượt vào trận / chiến đấu / về sảnh liên tiếp trên mô phỏng Lune (không thay thế đo FPS Studio).
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local root = rb.deserializePlace(fs.readFile("build/TitanSync.rbxlx"))
local client = root:GetService("StarterPlayer").StarterPlayerScripts.Bridge
local host = root:GetService("ServerScriptService").Authority
local shared = root:GetService("ReplicatedStorage")

local totalConnections = 0
local function signal()
    local s = { count = 0 }
    function s:Connect(cb)
        self.count += 1
        totalConnections += 1
        local prev = self.fire
        self.fire = function(...)
            if prev then
                prev(...)
            end
            cb(...)
        end
    end
    return s
end

-- Instances come from the stage of the other suites (parents, children, property types as in the engine); here they are counted.
local stage = require("./rc_stage").new()
local registry, ws = stage.parts, stage.workspace
local function node(kind)
    local x = stage.node(kind)
    for _, k in { "Activated", "InputBegan", "InputEnded" } do
        local s = x[k]
        local connect = s.Connect
        s.Connect = function(...)
            totalConnections += 1
            return connect(...)
        end
    end
    return x
end

local runner = { Heartbeat = signal() }
function runner:BindToRenderStep(_, _, cb)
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
    },
}
for _, k in {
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
} do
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
local seqOffset = 0
function remote:FireServer(e, num, ...)
    self.OnServerEvent.fire(players.LocalPlayer, e, num + seqOffset, ...)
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
    for _ = 1, n do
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
local function aliveParts(): number
    local n = 0
    for _, p in ipairs(registry) do
        if not p.dead and (not p.Parent or not p.Parent.dead) then
            n += 1
        end
    end
    return n
end

loop(35)
local baseConnections = totalConnections
local baseLobbyParts = aliveParts()
local battlePartsFirst = 0

-- Chạy 10 trận liên tiếp xen kẽ Lite và Cinema, kiểm tra zero Part leak & zero Connection leak
for round = 1, 10 do
    -- Đổi xen kẽ Lite / Cinema bằng phím L
    press("L")
    press("Return")
    for _ = 1, 270 do -- no model here: the client passes the film by itself after three seconds
        loop(1)
        if a.data.s then break end
    end
    loop(30)
    assert(a.data.s and a.data.s.status == "Play", "Round " .. round .. " failed to enter battle")

    -- Đo số Instance.new trong 300 khung hình chiến đấu ổn định (đánh, đỡ, xả nhiệt, bước chân)
    local instBefore = stage.made
    for step = 1, 300 do
        if step == 20 or step == 120 or step == 220 then
            press("E")
        elseif step == 50 or step == 160 then
            press("Q")
        elseif step == 90 then
            press("X")
        elseif step == 190 then
            press("F")
        end
        runner.Heartbeat.fire(1 / 30)
        runner.render(1 / 30)
    end
    local instDelta = stage.made - instBefore
    assert(instDelta == 0, "Runtime Instance.new leak during steady combat: " .. tostring(instDelta))

    local inBattleParts = aliveParts()
    if round == 1 then
        battlePartsFirst = inBattleParts
    else
        assert(
            inBattleParts == battlePartsFirst,
            string.format("Part leak at round %d: %d vs %d", round, inBattleParts, battlePartsFirst)
        )
    end

    -- Rời trận về Hangar và đồng bộ seqOffset cho các lệnh client ở vòng sau
    local homeSeq = round * 10000
    cmd(a, homeSeq, "Home")
    seqOffset = homeSeq
    loop(45)
    assert(not a.data.s, "Failed to return to lobby at round " .. round)
    assert(aliveParts() == baseLobbyParts, "Lobby part count drifted after round " .. round)
end

assert(
    totalConnections == baseConnections,
    string.format("Connection leak across 10 rounds: %d vs %d", totalConnections, baseConnections)
)
print(
    string.format(
        "PASS perf_leak: 10 rounds Lite/Cinema, 0 runtime Instance.new in 300f combat, parts=%d/%d, connections=%d",
        baseLobbyParts,
        battlePartsFirst,
        totalConnections
    )
)
