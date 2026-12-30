--!strict
-- TITAN SYNC — PILOT_LIFT_CITY.md STANDALONE ROBLOX STUDIO PLAYTEST QA PLACE EXPORTER
-- Run via Lune: lune run tools/export_city_street070_qa
-- Exports: build/TitanSync_CityStreet070_QA.rbxlx (XML <roblox version="4">)
-- Features inside Roblox Studio Play Mode (F5):
--   * Full live WorldShanghai + WorldNewYork in-street arenas (with World_* folder prefix)
--   * 1-Click Switch: Shanghai In-Street <-> New York In-Street
--   * 1-Click 5-Step Guided Playtest Sequence:
--       [1] Drop Point (0,47) w/ close facades, cars & lamps at boots
--       [2] Chase across 2 Intersections
--       [3] Wall-Pin Rear Camera Occlusion Test (CityOcclusion070 fades blocking facade live!)
--       [4] Floor-Specific Wall Slam (localized damage + directional car/lamp/glass/civilian physics)
--       [5] Structural Collapse + Post-Collapse Flanking Loop Detour + Rematch Reset
--   * Lite / Cinema Toggle + Live Studio p95 FrameTime & FPS HUD!

local rb = require("@lune/roblox")
local fs = require("@lune/fs")

local game = rb.Instance.new("DataModel")
local ws = game:GetService("Workspace")
local rs = game:GetService("ReplicatedStorage")
local sps = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts") or rb.Instance.new("StarterPlayerScripts")
sps.Parent = game:GetService("StarterPlayer")
local lighting = game:GetService("Lighting")
lighting.ClockTime = 5.95
lighting.Brightness = 2.2

-- Embed Shared Contract under ReplicatedStorage.Titan (matches Play.client.luau convention!)
local titanFolder = rb.Instance.new("Folder")
titanFolder.Name = "Titan"
titanFolder.Parent = rs
local contractMod = rb.Instance.new("ModuleScript")
contractMod.Name = "CityArenaContract070"
contractMod.Source = fs.readFile("src/shared/CityArenaContract070.luau")
contractMod.Parent = titanFolder

-- Embed all City Street & Destruction Client Modules under StarterPlayerScripts
local clientFolder = rb.Instance.new("Folder")
clientFolder.Name = "CityStreet070Modules"
clientFolder.Parent = sps

local modFiles = {
	{ "WorldKit",                "src/client/WorldKit.luau" },
	{ "WorldMeta",               "src/client/WorldMeta.luau" },
	{ "CityOcclusion070",        "src/client/CityOcclusion070.luau" },
	{ "WorldShanghai",           "src/client/WorldShanghai.luau" },
	{ "WorldNewYork",            "src/client/WorldNewYork.luau" },
	{ "CitySimulation",          "src/client/CitySimulation.luau" },
	{ "LocalizedDestruction060", "src/client/LocalizedDestruction060.luau" },
	{ "StreetProps060",          "src/client/StreetProps060.luau" },
	{ "VehicleCrush060",         "src/client/VehicleCrush060.luau" },
	{ "SurfaceDamage060",        "src/client/SurfaceDamage060.luau" },
	{ "CivilianDirector060",     "src/client/CivilianDirector060.luau" },
	{ "HollywoodVFX060",         "src/client/HollywoodVFX060.luau" },
	{ "WorldCombatAdapter060",   "src/client/WorldCombatAdapter060.luau" },
}
for _, mf in ipairs(modFiles) do
	local m = rb.Instance.new("ModuleScript")
	m.Name = mf[1]
	m.Source = fs.readFile(mf[2])
	m.Parent = clientFolder
end

-- Minimal SpawnLocation inside Shanghai Drop Point (0, 2, 47) so Studio camera opens right inside the street canyon!
local spawnLoc = rb.Instance.new("SpawnLocation")
spawnLoc.Name = "DropSpawn_InStreet"
spawnLoc.Anchored = true
spawnLoc.CanCollide = false
spawnLoc.Transparency = 0.85
spawnLoc.Size = rb.Vector3.new(12, 1, 12)
spawnLoc.CFrame = rb.CFrame.new(0, 0.5, 47)
spawnLoc.Parent = ws

-- Interactive Studio Playtest Runner LocalScript
local runner = rb.Instance.new("LocalScript")
runner.Name = "CityStreet070_PlaytestHUD"
runner.Source = [[
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local mods = script.Parent:WaitForChild("CityStreet070Modules")

local Contract = require(RS:WaitForChild("Titan"):WaitForChild("CityArenaContract070"))
local WorldShanghai = require(mods:WaitForChild("WorldShanghai"))
local WorldNewYork = require(mods:WaitForChild("WorldNewYork"))
local CitySimulation = require(mods:WaitForChild("CitySimulation"))
local Adapter = require(mods:WaitForChild("WorldCombatAdapter060"))

local V3 = Vector3.new
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable

local activeCity = "Shanghai"
local quality = "Cinema"
local stepIdx = 1
local worldHandle: any = nil
local simHandle: any = nil
local adapterHandle: any = nil

-- Simple 27u Titan & 34u Boss visual markers so Playtest shows exact real scale in-street!
local actorFolder = Instance.new("Folder"); actorFolder.Name = "PlaytestActors"; actorFolder.Parent = workspace
local mech = Instance.new("Part")
mech.Name = "TitanProxy_27u"; mech.Anchored = true; mech.CanCollide = false
mech.Size = V3(16.4, 27.0, 9.0); mech.Color = Color3.fromRGB(48, 130, 175); mech.Material = Enum.Material.Metal
mech.Parent = actorFolder
local boss = Instance.new("Part")
boss.Name = "BossProxy_34u"; boss.Anchored = true; boss.CanCollide = false
boss.Size = V3(30.0, 34.4, 28.0); boss.Color = Color3.fromRGB(140, 42, 62); boss.Material = Enum.Material.Slate
boss.Parent = actorFolder

local curMechPos = V3(0, 13.5, 47)
local curBossPos = V3(0, 17.2, -18)
local curCamPos = V3(10, 22, 78)
local curCamLook = V3(0, 14, 15)

local function mountCity(city: string)
	if adapterHandle then adapterHandle:destroy(); adapterHandle = nil end
	if simHandle and simHandle.root then simHandle.root:Destroy(); simHandle = nil end
	if worldHandle then
		if worldHandle.occlusion then worldHandle.occlusion:destroy() end
		if worldHandle.root then worldHandle.root:Destroy() end
		worldHandle = nil
	end
	activeCity = city
	worldHandle = if city == "NewYork" then WorldNewYork.build(workspace, false) else WorldShanghai.build(workspace, false)
	simHandle = CitySimulation.new(workspace, city)
	adapterHandle = Adapter.new({ parent = workspace, mapName = city, quality = quality, weather = "HeavyRain" })
	worldHandle.attachCombatAdapter(adapterHandle)
	stepIdx = 1
	curMechPos = V3(0, 13.5, 47)
	curBossPos = V3(0, 17.2, -16)
	curCamPos = V3(8, 20, 82)
	curCamLook = V3(0, 13, 18)
	mech.CFrame = CFrame.new(curMechPos)
	boss.CFrame = CFrame.new(curBossPos)
end

local STEPS = {
	"1. Drop Point (0,47) — Facades, Cars & Lamps at Boots",
	"2. Chase Through 2 Intersections",
	"3. Wall-Pin Rear Camera (Client Occluder Fade)",
	"4. Floor-3 Wall Slam (Localized Breach + Force FX)",
	"5. Collapse + Flanking Loop Detour + Reset",
}

local statusLabel: TextLabel
local function runStep(idx: number)
	stepIdx = idx
	local isSH = activeCity == "Shanghai"
	local targetId = if isSH then "SH_Blk_CanyonSW" else "NY_Blk_EastDrop"
	local edgeId = if isSH then "SH_E_CentralMid" else "NY_E_CentralMid"
	if idx == 1 then
		worldHandle.reset(); adapterHandle:reset(); simHandle.Reset()
		curMechPos = V3(0, 13.5, 47); curBossPos = V3(0, 17.2, -18)
		curCamPos = V3(8, 18, 76); curCamLook = V3(0, 12, 22)
		adapterHandle:dispatchEvent(Adapter.makeMockEvent("LandingImpact", V3(0, 0, 47), { Energy = 75, Radius = 14 }))
		simHandle.ApplyForceImpulse(V3(0, 1, 47), V3(1, 0, -0.3), 55, 42)
	elseif idx == 2 then
		curMechPos = V3(0, 13.5, -44); curBossPos = V3(0, 17.2, -111)
		curCamPos = V3(12, 24, -10); curCamLook = V3(0, 16, -90)
	elseif idx == 3 then
		-- Wall-Pin: camera sits behind building so CityOcclusion070 fades blocking facade live!
		curMechPos = if isSH then V3(-34, 13.5, 28) else V3(34, 13.5, 31)
		curBossPos = if isSH then V3(10, 17.2, 20) else V3(-10, 17.2, 22)
		curCamPos  = if isSH then V3(-70, 22, 42) else V3(72, 22, 44)
		curCamLook = curBossPos
	elseif idx == 4 then
		local slamPos = if isSH then V3(-40, 12, 28) else V3(40, 12, 31)
		local slamDir = if isSH then V3(-1, 0, 0) else V3(1, 0, 0)
		curMechPos = if isSH then V3(-22, 13.5, 28) else V3(22, 13.5, 31)
		curBossPos = slamPos + V3(0, 4, 0)
		curCamPos  = if isSH then V3(18, 22, 54) else V3(-18, 22, 54)
		curCamLook = slamPos
		adapterHandle:dispatchEvent(Adapter.makeMockEvent("WallSlam", slamPos, { Energy = 135, Radius = 14, Direction = slamDir }))
		simHandle.ApplyForceImpulse(slamPos, slamDir, 125, 48)
		worldHandle.setBuildingState(targetId, 0.45, false)
	elseif idx == 5 then
		local slamPos = if isSH then V3(-40, 10, 28) else V3(40, 10, 31)
		worldHandle.setBuildingState(targetId, 1.0, true)
		simHandle.NotifyCollapse(targetId, edgeId, slamPos.X, slamPos.Z)
		local path = Contract.findPath(activeCity, if isSH then "SH_N_Drop" else "NY_N_Drop", if isSH then "SH_N_BundC" else "NY_N_NorthC", { [edgeId] = true }, 34)
		curMechPos = if isSH then V3(-96, 13.5, -20) else V3(-98, 13.5, -18)
		curBossPos = V3(0, 17.2, -111)
		curCamPos  = if isSH then V3(-96, 26, 26) else V3(-98, 26, 28)
		curCamLook = V3(-78, 14, -70)
		statusLabel.Text = string.format("%s | Detour nodes=%d (Loop Clear!)", STEPS[idx], if path then #path else 0)
	end
	mech.CFrame = CFrame.new(curMechPos)
	boss.CFrame = CFrame.new(curBossPos)
	if idx ~= 5 then statusLabel.Text = activeCity .. " — " .. STEPS[idx] end
end

-- Build Clean Studio QA HUD
local gui = Instance.new("ScreenGui")
gui.Name = "CityStreet070_QAHUD"; gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 340, 0, 224); panel.Position = UDim2.new(0, 14, 0, 14)
panel.BackgroundColor3 = Color3.fromRGB(14, 22, 32); panel.BackgroundTransparency = 0.14
panel.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 24); title.Position = UDim2.new(0, 8, 0, 6)
title.BackgroundTransparency = 1; title.TextColor3 = Color3.fromRGB(64, 228, 255)
title.Font = Enum.Font.GothamBold; title.TextSize = 14; title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "TITAN SYNC — CITY STREET 070 QA"
title.Parent = panel

statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -16, 0, 32); statusLabel.Position = UDim2.new(0, 8, 0, 30)
statusLabel.BackgroundTransparency = 1; statusLabel.TextColor3 = Color3.fromRGB(235, 244, 255)
statusLabel.Font = Enum.Font.Gotham; statusLabel.TextSize = 12; statusLabel.TextWrapped = true
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = panel

local fpsLabel = Instance.new("TextLabel")
fpsLabel.Size = UDim2.new(1, -16, 0, 20); fpsLabel.Position = UDim2.new(0, 8, 0, 196)
fpsLabel.BackgroundTransparency = 1; fpsLabel.TextColor3 = Color3.fromRGB(120, 245, 168)
fpsLabel.Font = Enum.Font.Code; fpsLabel.TextSize = 12; fpsLabel.TextXAlignment = Enum.TextXAlignment.Left
fpsLabel.Text = "Studio FPS: -- | p95: --ms | Faded: 0"
fpsLabel.Parent = panel

local function mkBtn(txt: string, y: number, x: number, w: number, fn: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, 26); b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = Color3.fromRGB(28, 46, 66); b.TextColor3 = Color3.fromRGB(240, 248, 255)
	b.Font = Enum.Font.GothamSemibold; b.TextSize = 12; b.Text = txt
	b.Parent = panel
	b.MouseButton1Click:Connect(fn)
	return b
end

mkBtn("City: Shanghai / NewYork", 66, 8, 160, function()
	mountCity(if activeCity == "Shanghai" then "NewYork" else "Shanghai")
	runStep(1)
end)
local qBtn: TextButton
qBtn = mkBtn("Quality: Cinema", 66, 174, 158, function()
	quality = if quality == "Cinema" then "Lite" else "Cinema"
	qBtn.Text = "Quality: " .. quality
	if adapterHandle then adapterHandle:setQuality(quality) end
end)
mkBtn("Next Playtest Step (1->5)", 98, 8, 324, function()
	runStep((stepIdx % 5) + 1)
end)
mkBtn("Step 3: Wall-Pin Fade", 130, 8, 160, function() runStep(3) end)
mkBtn("Step 5: Collapse+Loop", 130, 174, 158, function() runStep(5) end)
mkBtn("Reset Arena (Rematch)", 162, 8, 324, function() runStep(1) end)

mountCity("Shanghai")
runStep(1)

local frameMs: { number } = {}
RunService.RenderStepped:Connect(function(dt: number)
	table.insert(frameMs, dt * 1000)
	if #frameMs > 120 then table.remove(frameMs, 1) end
	if adapterHandle then adapterHandle:step(dt) end
	if simHandle then simHandle.Step(dt, curCamPos, quality) end
	local faded = 0
	if worldHandle and worldHandle.occlusion then
		faded = worldHandle.occlusion:step(dt, curCamPos, curMechPos, curBossPos)
	end
	cam.CFrame = CFrame.lookAt(curCamPos, curCamLook)
	if #frameMs >= 20 then
		local sorted = table.clone(frameMs); table.sort(sorted)
		local p95 = sorted[math.ceil(#sorted * 0.95)]
		fpsLabel.Text = string.format("Studio FPS: %d | p95: %.1fms | %s | Faded: %d",
			math.floor(1000 / math.max(1, sorted[math.ceil(#sorted * 0.5)])), p95, quality, faded)
	end
end)
]]
runner.Parent = sps

local xml = rb.serializePlace(game, true)
assert(string.sub(xml, 1, 19) == '<roblox version="4"', "Expected XML <roblox version=\"4\">")
fs.writeFile("build/TitanSync_CityStreet070_QA.rbxlx", xml)
print(string.format("CITYSTREET070_EXPORT_OK: build/TitanSync_CityStreet070_QA.rbxlx (%d bytes, %d modules, XML=%s)",
	#xml, #modFiles + 1, string.sub(xml, 1, 19)))
