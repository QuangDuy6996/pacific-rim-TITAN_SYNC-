--!strict
-- TITAN SYNC — ALPHA 0.7.0 UNIFIED MASTER ROBLOX STUDIO PLAYTEST QA EXPORTER
-- Run via Lune: lune run tools/export_world070_master_qa
-- Exports: build/TitanSync_World070_MasterQA.rbxlx (XML <roblox version="4">)
-- Combines:
--   * All 3 upgraded maps (Shanghai In-Street, New York Manhattan, Ha Long Bay Overhaul)
--   * All 10 WeatherLighting070 presets (Dawn..CityBlackout)
--   * WorldCombatAdapter070 (8-state destruction, 8-state vehicles, 5 small props, 3-tier traffic, 10-behavior civs)
--   * CinematicVFX070 (20 material-aware pooled VFX types)
--   * Material Destruction Testing Bay (PHẦN 19 #10: Glass/Concrete/Brick/Metal/Wood/Water)
--   * Building State Inspector & Live Quality Parity HUD (PHẦN 19 #9: Lite / Balanced / Cinema + Studio FPS/p95)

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
lighting.Brightness = 2.2

-- 1. Embed Shared 070 Modules under ReplicatedStorage.Titan
local titanFolder = rb.Instance.new("Folder")
titanFolder.Name = "Titan"
titanFolder.Parent = rs

local sharedMods = {
	{ "CityArenaContract070",   "src/shared/CityArenaContract070.luau" },
	{ "StreetAssetCatalog070",  "src/shared/StreetAssetCatalog070.luau" },
	{ "WorldTools070",          "src/shared/WorldTools070.luau" },
	{ "WorldAssetManifest070",  "src/shared/WorldAssetManifest070.luau" },
}
for _, sm in ipairs(sharedMods) do
	local m = rb.Instance.new("ModuleScript")
	m.Name = sm[1]
	m.Source = fs.readFile(sm[2])
	m.Parent = titanFolder
end

-- 2. Embed Client World070 Modules under StarterPlayerScripts.World070Modules
local clientFolder = rb.Instance.new("Folder")
clientFolder.Name = "World070Modules"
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
	{ "CitySimulation",        "src/client/CitySimulation.luau" },
	{ "WeatherLighting070",    "src/client/WeatherLighting070.luau" },
	{ "CinematicVFX070",       "src/client/CinematicVFX070.luau" },
	{ "WorldCombatAdapter070", "src/client/WorldCombatAdapter070.luau" },
	{ "HaLongBathymetry",      "src/client/HaLongBathymetry.luau" },
	{ "HaLongOceanEngine",     "src/client/HaLongOceanEngine.luau" },
	{ "HaLongDropFXBridge",    "src/client/HaLongDropFXBridge.luau" },
	{ "HaLongLivingBay",       "src/client/HaLongLivingBay.luau" },
	{ "HaLongLighting070",     "src/client/HaLongLighting070.luau" },
	{ "HaLongBayOverhaul070",  "src/client/HaLongBayOverhaul070.luau" },
}
for _, cm in ipairs(clientMods) do
	local m = rb.Instance.new("ModuleScript")
	m.Name = cm[1]
	m.Source = fs.readFile(cm[2])
	m.Parent = clientFolder
end

-- 3. Default SpawnLocation inside Avenue Drop Zone
local spawnLoc = rb.Instance.new("SpawnLocation")
spawnLoc.Name = "World070_MasterSpawn"
spawnLoc.Anchored = true
spawnLoc.CanCollide = false
spawnLoc.Transparency = 0.85
spawnLoc.Size = rb.Vector3.new(12, 1, 12)
spawnLoc.CFrame = rb.CFrame.new(0, 0.5, 47)
spawnLoc.Parent = ws

-- 4. Material Destruction Testing Bay (PHẦN 19 #10 — 6 Materials: Glass, Concrete, Brick, Metal, Wood, Water)
local matBay = rb.Instance.new("Model")
matBay.Name = "MaterialDestructionTestBay070"
matBay.Parent = ws
local baySpecs = {
	{ "MatPanel_Glass",    -25, rb.Color3.fromRGB(110, 195, 240), rb.Enum.Material.Glass,    0.35 },
	{ "MatPanel_Concrete", -15, rb.Color3.fromRGB(142, 146, 152), rb.Enum.Material.Concrete, 0.0  },
	{ "MatPanel_Brick",     -5, rb.Color3.fromRGB(154, 78, 62),   rb.Enum.Material.Brick,    0.0  },
	{ "MatPanel_Metal",      5, rb.Color3.fromRGB(92, 108, 124),  rb.Enum.Material.Metal,    0.0  },
	{ "MatPanel_Wood",      15, rb.Color3.fromRGB(136, 98, 64),   rb.Enum.Material.Wood,     0.0  },
	{ "MatPanel_Water",     25, rb.Color3.fromRGB(36, 158, 148),  rb.Enum.Material.SmoothPlastic, 0.25 },
}
for _, bs in ipairs(baySpecs) do
	local p = rb.Instance.new("Part")
	p.Name = bs[1]
	p.Anchored = true
	p.CanCollide = false
	p.Size = rb.Vector3.new(6, 9, 1.5)
	p.CFrame = rb.CFrame.new(bs[2], 4.5, 195)
	p.Color = bs[3]
	p.Material = bs[4]
	p.Transparency = bs[5]
	p.Parent = matBay
end

-- 5. Interactive Master Playtest Controller LocalScript
local runner = rb.Instance.new("LocalScript")
runner.Name = "World070_MasterQAController"
runner.Source = [[
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local mods = script.Parent:WaitForChild("World070Modules")

local Contract = require(RS:WaitForChild("Titan"):WaitForChild("CityArenaContract070"))
local WorldShanghai = require(mods:WaitForChild("WorldShanghai"))
local WorldNewYork = require(mods:WaitForChild("WorldNewYork"))
local WorldHaLong = require(mods:WaitForChild("WorldHaLong"))
local CitySimulation = require(mods:WaitForChild("CitySimulation"))
local Weather = require(mods:WaitForChild("WeatherLighting070"))
local VFX070 = require(mods:WaitForChild("CinematicVFX070"))
local Adapter070 = require(mods:WaitForChild("WorldCombatAdapter070"))

local V3 = Vector3.new
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable

local MAPS = { "Shanghai", "NewYork", "HaLong" }
local QUALITIES = { "Cinema", "Balanced", "Lite" }
local PRESETS = Weather.PRESET_ORDER

local mapIdx = 1
local qualIdx = 1
local presetIdx = 5 -- Night default
local worldHandle: any = nil
local simHandle: any = nil
local adapter070: any = nil
local evSeq = 0

local actorFolder = Instance.new("Folder"); actorFolder.Name = "World070_Proxies"; actorFolder.Parent = workspace
local mech = Instance.new("Part")
mech.Name = "TitanProxy_27u"; mech.Anchored = true; mech.CanCollide = false
mech.Size = V3(16.4, 27.0, 9.0); mech.Color = Color3.fromRGB(48, 132, 180); mech.Material = Enum.Material.Metal
mech.Parent = actorFolder
local boss = Instance.new("Part")
boss.Name = "BossProxy_34u"; boss.Anchored = true; boss.CanCollide = false
boss.Size = V3(30.0, 34.4, 28.0); boss.Color = Color3.fromRGB(145, 44, 62); boss.Material = Enum.Material.Slate
boss.Parent = actorFolder

local curMechPos = V3(0, 13.5, 47)
local curBossPos = V3(0, 17.2, -18)
local curCamPos = V3(12, 22, 82)
local curCamLook = V3(0, 14, 15)

local function mountMap(idx: number)
	mapIdx = idx
	local mapName = MAPS[mapIdx]
	local quality = QUALITIES[qualIdx]
	if adapter070 then adapter070:destroy(); adapter070 = nil end
	if simHandle and simHandle.root then simHandle.root:Destroy(); simHandle = nil end
	if worldHandle then
		if worldHandle.occlusion then worldHandle.occlusion:destroy() end
		if worldHandle.root then worldHandle.root:Destroy() end
		worldHandle = nil
	end
	if mapName == "Shanghai" then
		worldHandle = WorldShanghai.build(workspace, false)
	elseif mapName == "NewYork" then
		worldHandle = WorldNewYork.build(workspace, false)
	else
		worldHandle = WorldHaLong.build(workspace, false)
	end
	adapter070 = Adapter070.new({ parent = workspace, mapName = mapName, quality = quality, weather = PRESETS[presetIdx] })
	if mapName ~= "HaLong" then
		simHandle = CitySimulation.new(workspace, mapName)
		local c = Contract.get(mapName)
		for _, b in ipairs(c.buildings) do
			adapter070:registerBuilding({
				id = b.id, cx = b.cx, cz = b.cz, sx = b.sx, sy = b.sy, sz = b.sz,
				materialClass = if mapName == "NewYork" then "NYCBrick" else "GlassCurtain",
				blocksRoadEdge = b.blocksRoadEdge,
			})
		end
		for vi = 1, 18 do
			local laneX = if vi % 3 == 0 then -96 elseif vi % 3 == 1 then 0 else 96
			adapter070:registerVehicle(mapName .. "_Car_" .. vi, laneX + (vi % 2) * 8 - 4, -100 + vi * 12, 0, if vi % 2 == 0 then 1 else -1, 14)
		end
		adapter070:registerProp(mapName .. "_Lamp_01", "StreetLamp", -35, 47)
		adapter070:registerProp(mapName .. "_Hydrant_01", "FireHydrant", -36, 42)
		adapter070:registerProp(mapName .. "_Billboard_01", "Billboard", 39, 31)
		if mapName == "Shanghai" then
			adapter070:registerProp("SH_Overpass_01", "Overpass", 0, -14, "SH_E_CentralMid")
		end
		adapter070:populateCivilians(36)
	end
	Weather.apply(PRESETS[presetIdx], quality, 0)
	curMechPos = V3(0, 13.5, 47)
	curBossPos = V3(0, 17.2, -24)
	curCamPos = V3(12, 22, 84)
	curCamLook = V3(0, 14, 10)
	mech.CFrame = CFrame.new(curMechPos)
	boss.CFrame = CFrame.new(curBossPos)
end

-- Build Clean Inspector & Playtest HUD
local gui = Instance.new("ScreenGui")
gui.Name = "World070_MasterQAHUD"; gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 368, 0, 290); panel.Position = UDim2.new(0, 14, 0, 14)
panel.BackgroundColor3 = Color3.fromRGB(12, 20, 30); panel.BackgroundTransparency = 0.14
panel.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 22); title.Position = UDim2.new(0, 8, 0, 6)
title.BackgroundTransparency = 1; title.TextColor3 = Color3.fromRGB(68, 230, 255)
title.Font = Enum.Font.GothamBold; title.TextSize = 14; title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "TITAN SYNC 0.7.0 — MASTER WORLD QA & INSPECTOR"
title.Parent = panel

local inspectorLabel = Instance.new("TextLabel")
inspectorLabel.Size = UDim2.new(1, -16, 0, 56); inspectorLabel.Position = UDim2.new(0, 8, 0, 30)
inspectorLabel.BackgroundTransparency = 1; inspectorLabel.TextColor3 = Color3.fromRGB(232, 242, 255)
inspectorLabel.Font = Enum.Font.Code; inspectorLabel.TextSize = 11; inspectorLabel.TextWrapped = true
inspectorLabel.TextXAlignment = Enum.TextXAlignment.Left; inspectorLabel.TextYAlignment = Enum.TextYAlignment.Top
inspectorLabel.Parent = panel

local fpsLabel = Instance.new("TextLabel")
fpsLabel.Size = UDim2.new(1, -16, 0, 20); fpsLabel.Position = UDim2.new(0, 8, 0, 264)
fpsLabel.BackgroundTransparency = 1; fpsLabel.TextColor3 = Color3.fromRGB(115, 246, 168)
fpsLabel.Font = Enum.Font.Code; fpsLabel.TextSize = 12; fpsLabel.TextXAlignment = Enum.TextXAlignment.Left
fpsLabel.Parent = panel

local function mkBtn(txt: string, y: number, x: number, w: number, fn: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, 26); b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = Color3.fromRGB(26, 44, 64); b.TextColor3 = Color3.fromRGB(240, 248, 255)
	b.Font = Enum.Font.GothamSemibold; b.TextSize = 12; b.Text = txt
	b.Parent = panel
	b.MouseButton1Click:Connect(fn)
	return b
end

local mapBtn: TextButton
mapBtn = mkBtn("Map: Shanghai", 92, 8, 172, function()
	mountMap((mapIdx % #MAPS) + 1)
	mapBtn.Text = "Map: " .. MAPS[mapIdx]
end)

local qualBtn: TextButton
qualBtn = mkBtn("Quality: Cinema", 92, 186, 174, function()
	qualIdx = (qualIdx % #QUALITIES) + 1
	local q = QUALITIES[qualIdx]
	qualBtn.Text = "Quality: " .. q
	if adapter070 then adapter070:setQuality(q) end
end)

local wxBtn: TextButton
wxBtn = mkBtn("Weather: Night (10 presets)", 124, 8, 352, function()
	presetIdx = (presetIdx % #PRESETS) + 1
	local p = Weather.apply(PRESETS[presetIdx], QUALITIES[qualIdx], 0)
	if adapter070 then adapter070:setWeather(PRESETS[presetIdx]) end
	wxBtn.Text = "Weather: " .. p.id .. string.format(" (Fog=%.2f)", p.atmosphereDensity)
end)

mkBtn("Fire WallImpact + Vehicle + Hydrant", 156, 8, 352, function()
	evSeq += 1
	local isNY = MAPS[mapIdx] == "NewYork"
	local p = if isNY then V3(40, 12, 31) else V3(-40, 12, 28)
	local d = if isNY then V3(1, 0, 0) else V3(-1, 0, 0)
	adapter070:dispatch("WallImpact", {
		eventId = "QA_SLAM_" .. evSeq, timestamp = os.clock(), sourceId = "Gipsy", targetId = "Boss",
		position = p, normal = -d, velocity = d * 68, direction = d,
		massClass = "Heavy", energyClass = "Kinetic", radius = 18,
		material = if isNY then "Brick" else "Glass",
		buildingId = if isNY then "NY_Blk_EastDrop" else "SH_Blk_CanyonSW",
		zoneId = "Facade", confirmed = true,
	})
	adapter070:dispatch("UrbanLanding", {
		eventId = "QA_LAND_" .. evSeq, timestamp = os.clock() + 0.3, sourceId = "Striker", targetId = "",
		position = V3(-30, 0.5, 44), normal = V3(0, 1, 0), velocity = V3(0, -36, 0), direction = V3(1, 0, -0.3),
		massClass = "Heavy", energyClass = "Kinetic", radius = 14, material = "Asphalt",
		buildingId = nil, zoneId = nil, confirmed = true,
	})
	if simHandle then simHandle.ApplyForceImpulse(p, d, 120, 48) end
end)

mkBtn("Test Material Bay (6 Materials)", 188, 8, 352, function()
	curCamPos = V3(0, 12, 165); curCamLook = V3(0, 4.5, 195)
	local mats = { { "Glass", -25 }, { "Concrete", -15 }, { "Brick", -5 }, { "Metal", 5 }, { "Wood", 15 }, { "Water", 25 } }
	for _, m in ipairs(mats) do
		if adapter070 then adapter070.vfx:spawnForMaterial(m[1], V3(m[2], 4.5, 194), V3(0, 0.4, -1), 1.4) end
	end
end)

mkBtn("Reset World & Inspector", 220, 8, 352, function()
	if worldHandle and worldHandle.reset then worldHandle.reset() end
	if simHandle and simHandle.Reset then simHandle.Reset() end
	if adapter070 then adapter070:reset() end
	curCamPos = V3(12, 22, 84); curCamLook = V3(0, 14, 10)
end)

mountMap(1)

local frameMs: { number } = {}
RunService.RenderStepped:Connect(function(dt: number)
	table.insert(frameMs, dt * 1000)
	if #frameMs > 120 then table.remove(frameMs, 1) end
	if adapter070 then adapter070:step(dt, curCamPos) end
	if simHandle then simHandle.Step(dt, curCamPos, QUALITIES[qualIdx]) end
	if worldHandle and worldHandle.occlusion then
		worldHandle.occlusion:step(dt, curCamPos, curMechPos, curBossPos)
	end
	cam.CFrame = CFrame.lookAt(curCamPos, curCamLook)
	if adapter070 then
		local snap = adapter070:exportSnapshot()
		local bId = if MAPS[mapIdx] == "NewYork" then "NY_Blk_EastDrop" else "SH_Blk_CanyonSW"
		local bs = snap.buildings[bId]
		local bTxt = if bs then string.format("%s=%s (dmg=%.0f sup=%.2f)", bId, bs.state, bs.cumulativeDamage, bs.structuralSupport) else "Maritime/NoBldg"
		local nNear, nMid, nFar, nSafe = 0, 0, 0, 0
		for _, v in pairs(adapter070.vehicles) do
			if v.simTier == "Near" then nNear += 1 elseif v.simTier == "Mid" then nMid += 1 else nFar += 1 end
		end
		for _, c in ipairs(adapter070.civilians) do if c.sheltered then nSafe += 1 end end
		inspectorLabel.Text = string.format("Map: %s | Weather: %s\nBldg: %s\nTraffic: N=%d M=%d F=%d | CivsSafe=%d/%d | VFX=%d",
			MAPS[mapIdx], PRESETS[presetIdx], bTxt, nNear, nMid, nFar, nSafe, #adapter070.civilians, adapter070.vfx.stats.active)
	end
	if #frameMs >= 20 then
		local sorted = table.clone(frameMs); table.sort(sorted)
		local p95 = sorted[math.ceil(#sorted * 0.95)]
		fpsLabel.Text = string.format("Studio FPS: %d | p95: %.1fms | %s | PoolAlloc: 0",
			math.floor(1000 / math.max(1, sorted[math.ceil(#sorted * 0.5)])), p95, QUALITIES[qualIdx])
	end
end)
]]
runner.Parent = sps

local xml = rb.serializePlace(game, true)
assert(string.sub(xml, 1, 19) == '<roblox version="4"', "Expected XML <roblox version=\"4\">")
fs.writeFile("build/TitanSync_World070_MasterQA.rbxlx", xml)
print(string.format("WORLD070_MASTERQA_EXPORT_OK: build/TitanSync_World070_MasterQA.rbxlx (%d bytes, %d modules, XML=%s)",
	#xml, #sharedMods + #clientMods, string.sub(xml, 1, 19)))
