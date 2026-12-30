--!strict
-- TITAN SYNC ALPHA 0.8.0 — M19 MASTER QA PLACE GENERATOR
-- Builds build/TitanSync_World080_MasterQA.rbxlx (XML <roblox version="4"> via roblox.serializePlace(game, true))
-- Embeds ALL World 0.8.0 modules + a Studio-only Interactive World080 Master QA Panel:
--   * Switch 3 hero maps (HaLong, Shanghai, NewYork) + Auxiliary SupportHangar080
--   * Switch all 12 WeatherSystem080 presets
--   * Test waves/water calibration (SEA=13.02u), building destruction (Levels 0..7),
--     prop physics (13 props), helicopter mech drop, Kaiju throw
--   * Toggle Traffic, Civilians, LOD overlay, Quality tiers (Lite/Balanced/Cinema/Ultra)
--   * Switch Free / Ground / MechShoulder cameras
--   * Live telemetry HUD (part/mesh count, active VFX/ocean pools, frame time ms)

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Instance = roblox.Instance

local game = Instance.new("DataModel")
local ws = game:GetService("Workspace")
local rep = game:GetService("ReplicatedStorage")
local lighting = game:GetService("Lighting")
local sp = game:GetService("StarterPlayer")
local sps = sp:FindFirstChild("StarterPlayerScripts") or Instance.new("StarterPlayerScripts")
sps.Parent = sp

-- Default clean coastal lighting (zero whiteout fog!)
lighting.ClockTime = 8.4
lighting.Brightness = 2.25
lighting.EnvironmentDiffuseScale = 0.65
lighting.EnvironmentSpecularScale = 0.65
local atmo = Instance.new("Atmosphere")
atmo.Density = 0.28
atmo.Parent = lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.18
bloom.Parent = lighting

local sharedFolder = Instance.new("Folder")
sharedFolder.Name = "shared"
sharedFolder.Parent = rep

local clientFolder = Instance.new("Folder")
clientFolder.Name = "client"
clientFolder.Parent = rep

local function addModule(parent: any, name: string, filePath: string)
	if not fs.isFile(filePath) then
		error("Missing module for MasterQA: " .. filePath)
	end
	local ms = Instance.new("ModuleScript")
	ms.Name = name
	ms.Source = fs.readFile(filePath)
	ms.Parent = parent
end

-- Embed core shared modules
local sharedModules = {
	{ "WorldMeta", "src/client/WorldMeta.luau" },
}
for _, item in ipairs(sharedModules) do
	if fs.isFile(item[2]) then
		addModule(sharedFolder, item[1], item[2])
	end
end

-- Embed all World 0.8.0 client modules + 3 maps
local clientModules = {
	{ "WorldKit", "src/client/WorldKit.luau" },
	{ "WorldMeta", "src/client/WorldMeta.luau" },
	{ "CityOcclusion070", "src/client/CityOcclusion070.luau" },
	{ "HaLongWaterCalibration080", "src/client/HaLongWaterCalibration080.luau" },
	{ "ShanghaiModularCatalog080", "src/client/ShanghaiModularCatalog080.luau" },
	{ "WorldHaLong", "src/client/WorldHaLong.luau" },
	{ "WorldShanghai", "src/client/WorldShanghai.luau" },
	{ "WorldNewYork", "src/client/WorldNewYork.luau" },
	{ "HaLongLivingBay080", "src/client/HaLongLivingBay080.luau" },
	{ "HaLongOcean080", "src/client/HaLongOcean080.luau" },
	{ "StructuralDestruction080", "src/client/StructuralDestruction080.luau" },
	{ "PropPhysics080", "src/client/PropPhysics080.luau" },
	{ "TrafficDirector080", "src/client/TrafficDirector080.luau" },
	{ "CivilianCrowd080", "src/client/CivilianCrowd080.luau" },
	{ "WeatherSystem080", "src/client/WeatherSystem080.luau" },
	{ "TimedVFX080", "src/client/TimedVFX080.luau" },
	{ "SupportHangar080", "src/client/SupportHangar080.luau" },
	{ "WorldCombatAdapter080", "src/client/WorldCombatAdapter080.luau" },
	{ "PerfManager080", "src/client/PerfManager080.luau" },
}
for _, item in ipairs(clientModules) do
	addModule(clientFolder, item[1], item[2])
end

-- Studio-only Master QA Control Panel LocalScript
local qaClient = Instance.new("LocalScript")
qaClient.Name = "World080_MasterQA_Controller"
qaClient.Source = [[
--!strict
-- TITAN SYNC ALPHA 0.8.0 — STUDIO MASTER QA PANEL (M19)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local clientDir = ReplicatedStorage:WaitForChild("client")
local WorldHaLong = require(clientDir:WaitForChild("WorldHaLong"))
local WorldShanghai = require(clientDir:WaitForChild("WorldShanghai"))
local WorldNewYork = require(clientDir:WaitForChild("WorldNewYork"))
local SupportHangar = require(clientDir:WaitForChild("SupportHangar080"))
local WeatherSys = require(clientDir:WaitForChild("WeatherSystem080"))
local Adapter080 = require(clientDir:WaitForChild("WorldCombatAdapter080"))
local PerfMgr = require(clientDir:WaitForChild("PerfManager080"))

local weather = WeatherSys.new()
local adapter = Adapter080.new({ mapId = "HaLong" })
local perf = PerfMgr.new("Balanced")

local currentWorld: any = nil
local currentMap = "HaLong"
local weatherIdx = 1
local qualityList = { "Lite", "Balanced", "Cinema", "Ultra" }
local qualityIdx = 2
local camModes = { "MechShoulder", "Ground", "Free" }
local camIdx = 1
local trafficEnabled = true
local civEnabled = true
local lodEnabled = true
local eventSeq = 0

local function loadMap(mapId: string)
	if currentWorld and currentWorld.root then
		currentWorld.root:Destroy()
	end
	perf:cleanupForMapSwitch()
	adapter:reset()
	currentMap = mapId
	adapter:setMap(mapId)
	if mapId == "HaLong" then
		currentWorld = WorldHaLong.build(workspace, true)
	elseif mapId == "Shanghai" then
		currentWorld = WorldShanghai.build(workspace, true)
	elseif mapId == "NewYork" then
		currentWorld = WorldNewYork.build(workspace, true)
	else
		currentWorld = SupportHangar.build(workspace, Vector3.zero)
	end
	-- Register sample destructible & props for interactive QA tests
	adapter.destruction:registerBuilding("QA_Tower01", Vector3.new(38, 42, -16), Vector3.new(28, 84, 24), "Glass", true)
	adapter.props:registerProp("QA_Car01", "Car", Vector3.new(10, 1, 14))
	adapter.props:registerProp("QA_Pole01", "UtilityPole", Vector3.new(-14, 1, 10))
end

local function applyCameraMode()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local mode = camModes[camIdx]
	if mode == "Free" then
		cam.CameraType = Enum.CameraType.Custom
	elseif mode == "Ground" then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(Vector3.new(-22, 6, 62), Vector3.new(0, 16, -20))
	else
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(Vector3.new(-18, 25, 42), Vector3.new(0, 18, -60))
	end
end

-- Build compact dark-glass Studio QA UI
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "TITAN_World080_MasterQA"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(310, 440)
panel.Position = UDim2.fromOffset(14, 14)
panel.BackgroundColor3 = Color3.fromRGB(14, 20, 28)
panel.BackgroundTransparency = 0.14
panel.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 26)
title.Position = UDim2.fromOffset(8, 6)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(90, 232, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "TITAN WORLD 0.8.0 — MASTER QA PANEL"
title.Parent = panel

local stats = Instance.new("TextLabel")
stats.Size = UDim2.new(1, -16, 0, 56)
stats.Position = UDim2.fromOffset(8, 34)
stats.BackgroundColor3 = Color3.fromRGB(22, 32, 44)
stats.TextColor3 = Color3.fromRGB(220, 236, 248)
stats.Font = Enum.Font.Code
stats.TextSize = 11
stats.TextWrapped = true
stats.TextXAlignment = Enum.TextXAlignment.Left
stats.TextYAlignment = Enum.TextYAlignment.Top
stats.Parent = panel

local function addBtn(row: number, col: number, cols: number, label: string, onClick: () -> ())
	local w = math.floor((294 - (cols - 1) * 6) / cols)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(w, 28)
	b.Position = UDim2.fromOffset(8 + (col - 1) * (w + 6), 98 + (row - 1) * 33)
	b.BackgroundColor3 = Color3.fromRGB(32, 52, 74)
	b.TextColor3 = Color3.fromRGB(238, 248, 255)
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 11
	b.Text = label
	b.Parent = panel
	b.MouseButton1Click:Connect(onClick)
	return b
end

addBtn(1, 1, 3, "Ha Long", function() loadMap("HaLong") end)
addBtn(1, 2, 3, "Shanghai", function() loadMap("Shanghai") end)
addBtn(1, 3, 3, "New York", function() loadMap("NewYork") end)
addBtn(2, 1, 2, "Support Hangar", function() loadMap("SupportHangar") end)
addBtn(2, 2, 2, "Next Weather (12)", function()
	weatherIdx = (weatherIdx % #WeatherSys.PRESET_ORDER) + 1
	local pid = WeatherSys.PRESET_ORDER[weatherIdx]
	local p = weather:apply(pid, qualityList[qualityIdx])
	adapter.ocean:setSeaState(p.seaState)
	adapter.traffic:setWeatherContext(p.trafficSpeedScale, p.streetLampsOn)
end)
addBtn(3, 1, 2, "Test Wave Surge", function()
	eventSeq += 1
	adapter:emit({ eventId = "QA_W_" .. eventSeq, eventType = "WaterEntry", position = Vector3.new(0, 13.02, 0), velocity = 30, massClass = "Heavy", radius = 16, confirmed = true })
end)
addBtn(3, 2, 2, "Hit Building (0..7)", function()
	eventSeq += 1
	adapter:emit({ eventId = "QA_B_" .. eventSeq, eventType = "BuildingImpact", buildingId = "QA_Tower01", position = Vector3.new(24, 18, -16), direction = Vector3.new(1, 0, 0), impulse = 220, radius = 16, confirmed = true })
end)
addBtn(4, 1, 2, "Crush Prop (Car/Pole)", function()
	eventSeq += 1
	adapter:emit({ eventId = "QA_P_" .. eventSeq, eventType = "HeavyStep", propId = if eventSeq % 2 == 0 then "QA_Car01" else "QA_Pole01", position = Vector3.new(10, 1, 14), impulse = 190, radius = 12, confirmed = true })
end)
addBtn(4, 2, 2, "Mech Heli Drop", function()
	eventSeq += 1
	adapter:emit({ eventId = "QA_D_" .. eventSeq, eventType = "DeploymentDrop", position = Vector3.new(0, 13.02, 8), velocity = 36, massClass = "Colossal", radius = 20, confirmed = true })
end)
addBtn(5, 1, 2, "Kaiju Throw", function()
	eventSeq += 1
	adapter:emit({ eventId = "QA_K_" .. eventSeq, eventType = "GrappleThrow", buildingId = "QA_Tower01", position = Vector3.new(24, 34, -16), direction = Vector3.new(1, 0, 0), velocity = 34, massClass = "Colossal", radius = 18, confirmed = true })
end)
addBtn(5, 2, 2, "Run 8 Scenarios", function()
	local r = adapter:run8CombatScenarios()
	print("[World080 QA] 8 Scenarios:", r.passed, "/", r.total)
end)
addBtn(6, 1, 3, "Toggle Traffic", function() trafficEnabled = not trafficEnabled end)
addBtn(6, 2, 3, "Toggle Civs", function() civEnabled = not civEnabled end)
addBtn(6, 3, 3, "Toggle LOD", function() lodEnabled = not lodEnabled end)
addBtn(7, 1, 2, "Cycle Quality", function()
	qualityIdx = (qualityIdx % #qualityList) + 1
	local b = perf:setQuality(qualityList[qualityIdx] :: any)
	adapter.vfx:setPoolCap(b.vfxPoolCap)
	adapter.ocean:setPoolCap(b.oceanPoolCap)
end)
addBtn(7, 2, 2, "Cycle Camera", function()
	camIdx = (camIdx % #camModes) + 1
	applyCameraMode()
end)
addBtn(8, 1, 1, "Reset Map / Rematch", function() loadMap(currentMap) end)

loadMap("HaLong")
weather:apply("Dawn", "Balanced")
applyCameraMode()

local acc = 0
RunService.RenderStepped:Connect(function(dt)
	weather:step(dt)
	adapter.ocean:step(dt)
	adapter.livingBay:step(dt)
	adapter.vfx:step(dt)
	if trafficEnabled then adapter.traffic:step(dt) end
	if civEnabled then adapter.crowd:step(dt) end
	acc += dt
	if acc >= 0.25 then
		acc = 0
		local parts = 0
		local meshes = 0
		if currentWorld and currentWorld.root then
			for _, d in ipairs(currentWorld.root:GetDescendants()) do
				if d:IsA("MeshPart") then meshes += 1
				elseif d:IsA("BasePart") then parts += 1 end
			end
		end
		local vm = adapter.vfx:getMetrics()
		local om = adapter.ocean:getMetrics()
		stats.Text = string.format(
			"Map: %s | Weather: %s | Q: %s | Cam: %s\nParts: %d | Meshes: %d | VFX: %d/%d | WaterFX: %d/%d\nFrameTime: %.1f ms | LOD:%s Trf:%s Civ:%s",
			currentMap, weather.currentId, perf.tier, camModes[camIdx],
			parts, meshes, vm.activeEmitters, vm.poolCap, om.activeEffects, om.poolCap,
			dt * 1000, tostring(lodEnabled), tostring(trafficEnabled), tostring(civEnabled)
		)
	end
end)
]]
qaClient.Parent = sps

-- Metadata marker in Workspace
local meta = Instance.new("Folder")
meta.Name = "World080_MasterQA_Info"
meta:SetAttribute("BuildVersion", "Alpha 0.8.0-M19")
meta:SetAttribute("Maps", "HaLong,Shanghai,NewYork,SupportHangar")
meta:SetAttribute("WeatherPresets", 12)
meta:SetAttribute("StudioPlayStatus", "READY_FOR_STUDIO_OPEN")
meta.Parent = ws

if not fs.isDir("build") then
	fs.writeDir("build")
end
local outPath = "build/TitanSync_World080_MasterQA.rbxlx"
local xml = roblox.serializePlace(game, true)
fs.writeFile(outPath, xml)
print(string.format("M19_MASTER_QA_WRITTEN: %s (%d bytes, xml_header=%s)", outPath, #xml, string.sub(xml, 1, 20)))
