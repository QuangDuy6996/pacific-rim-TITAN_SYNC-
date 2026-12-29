-- Kiểm thử sức chịu đựng & rò rỉ tài nguyên qua 30 lượt tái đấu liên tiếp trên mô phỏng Lune
-- (xen kẽ Solo/Dual, Lite/Cinema, ngắt kết nối đồng đội, chiến đấu đủ đòn) — KHÔNG thay thế đo FPS Roblox Studio.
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
local lastSeq = 0
function remote:FireServer(e, num, ...)
    local realSeq = num + seqOffset
    if realSeq > lastSeq then
        lastSeq = realSeq
    end
    self.OnServerEvent.fire(players.LocalPlayer, e, realSeq, ...)
end
local function nextHostSeq(): number
    lastSeq += 1
    seqOffset = lastSeq
    return lastSeq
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

local function removePilot(p)
    for i, m in ipairs(players.members) do
        if m == p then
            table.remove(players.members, i)
            break
        end
    end
    players.PlayerRemoving.fire(p)
end

execute(host.Host)
local a = pilot(1)
players.LocalPlayer = a
execute(client.Play)

-- Kiểm tra chính xác quy tắc độ sâu mặt nước WaterFx (tuyệt đối không bắn nước trên nền khô!)
local WaterFx = execute(client.WaterFx)
assert(WaterFx.waterDepthAt(nil, 100, 0) == 0, "Nil state has zero water depth")
assert(WaterFx.waterDepthAt({ flood = false, branch = "Pump" }, 0, 0) == 0, "Dry center road has zero water")
assert(WaterFx.waterDepthAt({ flood = false, branch = "Pump" }, 90, 0) == 0, "Dry flank when not flooded has zero water")
assert(WaterFx.waterDepthAt({ flood = true, branch = "" }, 85, 0) == 2.0, "Flooded flank |x|>=68 has depth 2.0")
assert(WaterFx.waterDepthAt({ flood = false, branch = "Rail" }, -75, 0) == 2.0, "Rail branch flooded flank has depth 2.0")
assert(WaterFx.waterDepthAt({ flood = false, branch = "Pump" }, 160, 0) == 4.5, "Open harbor water outside dock has depth 4.5")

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

-- No model here: the client passes the film by itself after three seconds, so the match is waited for, not timed.
local function battle(frames)
    for _ = 1, frames do
        loop(1)
        if a.data.s then break end
    end
    loop(30)
end

loop(35)
local baseConnections = totalConnections
local baseLobbyParts = aliveParts()
local battlePartsFirst = 0
local totalRenderFrames = 0
local tStart = os.clock()

-- 30 lượt tái đấu liên tiếp (mỗi 5 lượt ghép Dual với phi công thứ 2 rồi ngắt kết nối giữa trận)
for round = 1, 30 do
    press("L") -- Xen kẽ Lite / Cinema

    local partner = nil
    if round % 5 == 0 then
        partner = pilot(100 + round)
        loop(10) -- the lobby speaks five times a second
        -- Ghép Dual cùng khung: Pilot 1 (a) sang Left (1 lần Seat), partner sang Right (2 lần Seat)
        cmd(a, nextHostSeq(), "Seat")
        cmd(partner, 1, "Seat")
        cmd(partner, 2, "Seat")
        loop(3)
        cmd(partner, 3, "Join")
        press("Return")
        battle(400)
        assert(a.data.s and a.data.s.status == "Play" and a.data.dual and a.data.seat == "Left", "Round " .. round .. " failed to enter Dual battle")
    else
        press("Return")
        battle(270)
        assert(a.data.s and a.data.s.status == "Play", "Round " .. round .. " failed to enter Solo battle")
    end

    -- Nếu là vòng Dual, ngắt kết nối partner giữa trận để kiểm tra bàn giao Dual -> Solo không leak Rig/UI
    if partner then
        removePilot(partner)
        loop(12)
        assert(a.data.s and a.data.seat == "Solo", "Round " .. round .. " Dual dropout must hand over to Solo")
    end

    local instBefore = stage.made
    for step = 1, 120 do
        if step == 15 or step == 75 then
            press("E")
        elseif step == 30 or step == 90 then
            press("Q")
        elseif step == 45 then
            press("LeftShift")
        elseif step == 60 then
            press("F")
        elseif step == 85 then
            press("B")
        elseif step == 105 then
            press("X")
        end
        runner.Heartbeat.fire(1 / 30)
        runner.render(1 / 30)
        totalRenderFrames += 1
    end
    local instDelta = stage.made - instBefore
    assert(instDelta == 0, string.format("Runtime Instance.new leak at round %d: %d", round, instDelta))

    local inBattleParts = aliveParts()
    if round == 1 then
        battlePartsFirst = inBattleParts
    else
        assert(
            inBattleParts == battlePartsFirst,
            string.format("Part leak at round %d: %d vs %d", round, inBattleParts, battlePartsFirst)
        )
    end

    cmd(a, nextHostSeq(), "Home")
    loop(45)
    assert(not a.data.s, "Failed to return to lobby at round " .. round)
    -- Nếu vừa rời trận Dual (a từng đặt Seat=Left), xoay lại 2 bước về Solo cho các vòng sau
    if partner then
        cmd(a, nextHostSeq(), "Seat")
        cmd(a, nextHostSeq(), "Seat")
        loop(3)
    end
    assert(
        aliveParts() == baseLobbyParts,
        string.format("Lobby part drift at round %d: %d vs %d", round, aliveParts(), baseLobbyParts)
    )
end

local elapsed = os.clock() - tStart
assert(
    totalConnections == baseConnections,
    string.format("Connection leak across 30 rounds: %d vs %d", totalConnections, baseConnections)
)
print(
    string.format(
        "PASS perf_stress30 (Lune CLI simulation, NOT Studio FPS): 30 rounds (incl. 6 Dual->Solo dropouts), 0 runtime Instance.new across %d combat frames, parts=%d/%d, connections=%d, wall=%.2fs",
        totalRenderFrames,
        baseLobbyParts,
        battlePartsFirst,
        totalConnections,
        elapsed
    )
)
