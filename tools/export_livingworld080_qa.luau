--!strict
-- tools/export_livingworld080_qa.luau
-- TITAN SYNC ALPHA 0.8.0 — UNIFIED 6-MAP LIVING WORLD & DYNAMIC WARFARE STUDIO QA EXPORTER
-- Run via Lune: lune run tools/export_livingworld080_qa
-- Exports: build/TitanSync_LivingWorld080_QA.rbxlx (XML <roblox version="4">)
-- Embeds ALL 6 Maps (Shanghai, NewYork, HaLong, Tokyo, HongKong, SanFrancisco) + ALL Alpha 0.8.0 Modules!

local rb = require("@lune/roblox")
local fs = require("@lune/fs")

local game = rb.Instance.new("DataModel")
local ws = game:GetService("Workspace")
local rs = game:GetService("ReplicatedStorage")
local sp = game:GetService("StarterPlayer")
local sps = sp:FindFirstChild("StarterPlayerScripts") or rb.Instance.new("StarterPlayerScripts")
sps.Parent = sp
local lighting = game:GetService("Lighting")
lighting.ClockTime = 5.95
lighting.Brightness = 2.15

-- 1. Embed Shared 070 + 080 Modules under ReplicatedStorage.Titan
local titanFolder = rb.Instance.new("Folder")
titanFolder.Name = "Titan"
titanFolder.Parent = rs

local sharedMods = {
	{ "CityArenaContract070",  "src/shared/CityArenaContract070.luau" },
	{ "StreetAssetCatalog070", "src/shared/StreetAssetCatalog070.luau" },
	{ "WorldTools070",         "src/shared/WorldTools070.luau" },
	{ "WorldAssetManifest070", "src/shared/WorldAssetManifest070.luau" },
	{ "WorldDirector080",      "src/shared/WorldDirector080.luau" },
	{ "DynamicMissions080",    "src/shared/DynamicMissions080.luau" },
	{ "WorldHeightQuery080",   "src/shared/WorldHeightQuery080.luau" },
}
for _, sm in ipairs(sharedMods) do
	local m = rb.Instance.new("ModuleScript")
	m.Name = sm[1]
	m.Source = fs.readFile(sm[2])
	m.Parent = titanFolder
end

-- 2. Embed Client 070 + 080 Living World Modules under StarterPlayerScripts.LivingWorld080Modules
local clientFolder = rb.Instance.new("Folder")
clientFolder.Name = "LivingWorld080Modules"
clientFolder.Parent = sps

local clientMods = {
	{ "WorldKit",              "src/client/WorldKit.luau" },
	{ "WorldMeta",             "src/client/WorldMeta.luau" },
	{ "LightingZones",         "src/client/LightingZones.luau" },
	{ "OceanController",       "src/client/OceanController.luau" },
	{ "CityOcclusion070",      "src/client/CityOcclusion070.luau" },
	{ "WorldShanghai",         "src/client/WorldShanghai.luau" },
	{ "WorldNewYork",          "src/client/WorldNewYork.luau" },
	{ "WorldHaLong",           "src/client/WorldHaLong.luau" },
	{ "WorldTokyo080",         "src/client/WorldTokyo080.luau" },
	{ "WorldHongKong080",      "src/client/WorldHongKong080.luau" },
	{ "WorldSanFrancisco080",  "src/client/WorldSanFrancisco080.luau" },
	{ "WeatherLighting070",    "src/client/WeatherLighting070.luau" },
	{ "CinematicVFX070",       "src/client/CinematicVFX070.luau" },
	{ "WorldCombatAdapter070", "src/client/WorldCombatAdapter070.luau" },
	{ "PowerGrid080",          "src/client/PowerGrid080.luau" },
	{ "UrbanFlood080",         "src/client/UrbanFlood080.luau" },
	{ "DisasterSystem080",     "src/client/DisasterSystem080.luau" },
	{ "MilitarySupport080",    "src/client/MilitarySupport080.luau" },
	{ "RescueEvacuation080",   "src/client/RescueEvacuation080.luau" },
	{ "OceanGen2_080",         "src/client/OceanGen2_080.luau" },
	{ "Ecosystem080",          "src/client/Ecosystem080.luau" },
	{ "Aftermath080",          "src/client/Aftermath080.luau" },
	{ "InteriorUnderground080","src/client/InteriorUnderground080.luau" },
	{ "DestructionGen2_080",   "src/client/DestructionGen2_080.luau" },
	{ "EnvAudio080",           "src/client/EnvAudio080.luau" },
	{ "ArtDirection080",       "src/client/ArtDirection080.luau" },
	{ "AdaptiveQuality080",    "src/client/AdaptiveQuality080.luau" },
}
for _, cm in ipairs(clientMods) do
	local m = rb.Instance.new("ModuleScript")
	m.Name = cm[1]
	m.Source = fs.readFile(cm[2])
	m.Parent = clientFolder
end

-- 3. Default SpawnLocation
local spawnLoc = rb.Instance.new("SpawnLocation")
spawnLoc.Name = "LivingWorld080_Spawn"
spawnLoc.Anchored = true; spawnLoc.CanCollide = false; spawnLoc.Transparency = 0.85
spawnLoc.Size = rb.Vector3.new(12, 1, 12); spawnLoc.CFrame = rb.CFrame.new(0, 0.5, 47)
spawnLoc.Parent = ws

-- 4. Interactive Studio Playtest Controller HUD (6 Maps + WorldDirector + 15 Disasters + Blackout + Flood + 20 Missions + 4 Tiers + Live Studio FPS)
local runner = rb.Instance.new("LocalScript")
runner.Name = "LivingWorld080_PlaytestHUD"
runner.Source = [[
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local titan = RS:WaitForChild("Titan")
local mods = script.Parent:WaitForChild("LivingWorld080Modules")

local Director080 = require(titan:WaitForChild("WorldDirector080"))
local Missions080 = require(titan:WaitForChild("DynamicMissions080"))
local HeightQ080  = require(titan:WaitForChild("WorldHeightQuery080"))

local WorldSH = require(mods:WaitForChild("WorldShanghai"))
local WorldNY = require(mods:WaitForChild("WorldNewYork"))
local WorldHL = require(mods:WaitForChild("WorldHaLong"))
local WorldTK = require(mods:WaitForChild("WorldTokyo080"))
local WorldHK = require(mods:WaitForChild("WorldHongKong080"))
local WorldSF = require(mods:WaitForChild("WorldSanFrancisco080"))

local PowerGrid080 = require(mods:WaitForChild("PowerGrid080"))
local Flood080     = require(mods:WaitForChild("UrbanFlood080"))
local Disasters080 = require(mods:WaitForChild("DisasterSystem080"))
local Military080  = require(mods:WaitForChild("MilitarySupport080"))
local Rescue080    = require(mods:WaitForChild("RescueEvacuation080"))
local Aftermath080 = require(mods:WaitForChild("Aftermath080"))
local Quality080   = require(mods:WaitForChild("AdaptiveQuality080"))

local MAPS = { "Shanghai", "NewYork", "HaLong", "Tokyo", "HongKong", "SanFrancisco" }
local TIERS = { "CINEMA", "BALANCED", "LITE", "ULTRA_LITE" }
local mapIdx, tierIdx, disIdx = 1, 2, 1

local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable

local worldHandle: any = nil
local director = Director080.new({ seed = 8080, quality = "BALANCED", mapName = "Shanghai" })
local power = PowerGrid080.new()
local flood = Flood080.new("Shanghai")
local disasters = Disasters080.new({ quality = "BALANCED", powerGrid = power, urbanFlood = flood })
local military = Military080.new("Shanghai")
local rescue = Rescue080.new(48)
local missions = Missions080.new()
local aftermath = Aftermath080.new("Shanghai")
local qualityCtrl = Quality080.new({ initialTier = "BALANCED", autoScale = true })

local curCamPos = Vector3.new(14, 24, 86)
local curCamLook = Vector3.new(0, 14, 0)

local function mountMap(idx: number)
	mapIdx = idx
	local m = MAPS[mapIdx]
	if worldHandle then
		if worldHandle.occlusion then worldHandle.occlusion:destroy() end
		if worldHandle.root then worldHandle.root:Destroy() end
		worldHandle = nil
	end
	if m == "Shanghai" then worldHandle = WorldSH.build(workspace, false)
	elseif m == "NewYork" then worldHandle = WorldNY.build(workspace, false)
	elseif m == "HaLong" then worldHandle = WorldHL.build(workspace, false)
	elseif m == "Tokyo" then worldHandle = WorldTK.build(workspace, false)
	elseif m == "HongKong" then worldHandle = WorldHK.build(workspace, false)
	else worldHandle = WorldSF.build(workspace, false) end
	director:reset(8080 + idx); director.mapName = m
	power:reset(); flood:reset(); disasters:reset(); military:reset(); rescue:reset(); missions:reset(); aftermath:reset()
	missions:startMission("M01_ProtectConvoy")
	local hS = HeightQ080.sample(m :: any, 0, 52)
	curCamPos = Vector3.new(16, hS.height + 24, 86)
	curCamLook = Vector3.new(0, hS.height + 12, -18)
end

local gui = Instance.new("ScreenGui"); gui.Name = "LivingWorld080_QAHUD"; gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 384, 0, 316); panel.Position = UDim2.new(0, 14, 0, 14)
panel.BackgroundColor3 = Color3.fromRGB(12, 19, 30); panel.BackgroundTransparency = 0.14
panel.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 22); title.Position = UDim2.new(0, 8, 0, 6)
title.BackgroundTransparency = 1; title.TextColor3 = Color3.fromRGB(64, 230, 255)
title.Font = Enum.Font.GothamBold; title.TextSize = 14; title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "TITAN SYNC 0.8.0 — LIVING WORLD & DYNAMIC WARFARE QA"
title.Parent = panel

local info = Instance.new("TextLabel")
info.Size = UDim2.new(1, -16, 0, 68); info.Position = UDim2.new(0, 8, 0, 30)
info.BackgroundTransparency = 1; info.TextColor3 = Color3.fromRGB(232, 244, 255)
info.Font = Enum.Font.Code; info.TextSize = 11; info.TextWrapped = true
info.TextXAlignment = Enum.TextXAlignment.Left; info.TextYAlignment = Enum.TextYAlignment.Top
info.Parent = panel

local fpsLbl = Instance.new("TextLabel")
fpsLbl.Size = UDim2.new(1, -16, 0, 20); fpsLbl.Position = UDim2.new(0, 8, 0, 290)
fpsLbl.BackgroundTransparency = 1; fpsLbl.TextColor3 = Color3.fromRGB(120, 248, 168)
fpsLbl.Font = Enum.Font.Code; fpsLbl.TextSize = 12; fpsLbl.TextXAlignment = Enum.TextXAlignment.Left
fpsLbl.Parent = panel

local function mkBtn(txt: string, y: number, x: number, w: number, fn: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, 26); b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = Color3.fromRGB(24, 42, 64); b.TextColor3 = Color3.fromRGB(242, 248, 255)
	b.Font = Enum.Font.GothamSemibold; b.TextSize = 12; b.Text = txt; b.Parent = panel
	b.MouseButton1Click:Connect(fn)
	return b
end

local mapBtn: TextButton
mapBtn = mkBtn("Map (6): Shanghai", 104, 8, 180, function()
	mountMap((mapIdx % #MAPS) + 1); mapBtn.Text = "Map (6): " .. MAPS[mapIdx]
end)
local tierBtn: TextButton
tierBtn = mkBtn("Tier: BALANCED", 104, 194, 182, function()
	tierIdx = (tierIdx % #TIERS) + 1
	local t = TIERS[tierIdx] :: any
	tierBtn.Text = "Tier: " .. t
	director:setQuality(t); disasters:setQuality(t); qualityCtrl:setTier(t)
end)
mkBtn("Trigger Next Disaster (15)", 136, 8, 180, function()
	local id = Disasters080.ALL_15_IDS[disIdx]
	disIdx = (disIdx % #Disasters080.ALL_15_IDS) + 1
	disasters:trigger(id)
	director:updateSignals({ bossPhase = 2, dangerLevel = 0.72, cityDamageRatio = 0.36 })
end)
mkBtn("City Blackout + Flood", 136, 194, 182, function()
	power:triggerCityWideBlackout("Downtown")
	flood:setStormSurge(5.8, 0.9)
	rescue:issueEvacuationAlert(true)
end)
mkBtn("Military Recon + Rescue", 168, 8, 180, function()
	military:onServerSupportVisualEvent({ kind = "SearchlightSweep", x = 0, z = 0 })
	rescue:issueEvacuationAlert(true)
end)
mkBtn("Enter Aftermath", 168, 194, 182, function()
	director:updateSignals({ matchEnded = true, rescueProgress = 0.8 })
	aftermath:enterAftermath({ damagedBuildings = 4, collapsedBuildings = 1, protectedZones = 5, civiliansEvacuated = rescue.stats.sheltered, civiliansTotal = rescue.stats.totalNpcs, damagedVehicles = 9, sideMissionsCompleted = 3 }, power, flood, rescue)
end)
mkBtn("Reset All 0.8.0 Systems", 200, 8, 368, function() mountMap(mapIdx) end)

mountMap(1)

RunService.RenderStepped:Connect(function(dt: number)
	qualityCtrl:recordFrame(dt * 1000, dt)
	director:step(dt); power:step(dt); flood:step(dt); disasters:step(dt)
	military:step(dt, 0, 0); rescue:step(dt, curCamPos.X, curCamPos.Z)
	missions:step(dt); aftermath:step(dt)
	cam.CFrame = CFrame.lookAt(curCamPos, curCamLook)
	local pOn, pTot = power:getPoweredCount()
	local qSlope = HeightQ080.sample(MAPS[mapIdx] :: any, 0, 20)
	info.Text = string.format("Map: %s (Slope=%.1fdeg Y=%.1fu) | State: %s\nPower: %d/%d | Flood: %s (%.1fu) | Disasters: %d\nRescue: %d/%d safe | MilLights: %d | Aftermath: %s",
		MAPS[mapIdx], qSlope.slopeDeg, qSlope.height, director.state,
		pOn, pTot, flood:getGlobalState(), flood:queryWaterLevel(0, -100).depth, disasters:activeCount(),
		rescue.stats.sheltered, rescue.stats.totalNpcs, military.stats.searchlightsOn, tostring(aftermath.active))
	local tel = qualityCtrl:computeTelemetry({ sourceTag = "ROBLOX_PLAY" })
	if tel.samples >= 10 then
		fpsLbl.Text = string.format("Studio FPS: %d | p95: %.1fms | %s (RedLvl=%d)",
			math.floor(1000 / math.max(1, tel.p50Ms)), tel.p95Ms, tel.tier, tel.reductionLevel)
	end
end)
]]
runner.Parent = sps

local xml = rb.serializePlace(game, true)
assert(string.sub(xml, 1, 19) == '<roblox version="4"', "Expected XML <roblox version=\"4\">")
fs.writeFile("build/TitanSync_LivingWorld080_QA.rbxlx", xml)
print(string.format("LIVINGWORLD080_QA_EXPORT_OK: build/TitanSync_LivingWorld080_QA.rbxlx (%d bytes, %d modules, XML=%s)",
	#xml, #sharedMods + #clientMods, string.sub(xml, 1, 19)))
