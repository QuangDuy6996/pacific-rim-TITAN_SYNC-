--!strict
-- tools/export_hongkong080_qa.luau
-- Builds standalone Roblox XML place: build/TitanSync_HongKong080_QA.rbxlx (XML <roblox version="4">)
-- Includes:
--   * Full World_HongKong_VictoriaHarbour (Central Pier 7, Victoria Harbour, Kowloon Across Water,
--     78u Wet Left-Hand Avenue, Glass Footbridge 38.5u clear, Relocated Quarry Bay Monster Courtyard, Victoria Peak)
--   * Embedded runtime modules: WorldKit, WorldHongKong080, HongKongLivingCity080, HaLongDynamicWater080,
--     StructuralDestruction080, WorldHeightQuery080, HongKongManifest080
--   * Interactive Studio QA HUD + 36s automated HK2/HK6 showcase reel:
--     Pier -> Wet Road -> Footbridge -> High-Rise Intersection -> Grapple Podium Hit -> 3 Lighting Presets -> Lite/Cinema + Live p50/p95 FPS!

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local game = roblox.Instance.new("DataModel")
local workspace = game:GetService("Workspace")
local rs = game:GetService("ReplicatedStorage")
local sps = game:GetService("StarterPlayer")
local spsScripts = roblox.Instance.new("StarterPlayerScripts")
spsScripts.Parent = sps
local lighting = game:GetService("Lighting")

-- Default HK Post-Rain Night Harbour lighting baked into place
lighting.ClockTime = 20.55
lighting.Brightness = 1.85
lighting.Ambient = roblox.Color3.fromRGB(104, 124, 142)
lighting.OutdoorAmbient = roblox.Color3.fromRGB(124, 146, 166)
lighting.FogColor = roblox.Color3.fromRGB(38, 61, 82)
lighting.FogStart = 160
lighting.FogEnd = 820

local atmo = roblox.Instance.new("Atmosphere")
atmo.Name = "HK080_Atmosphere"
atmo.Density = 0.28
atmo.Color = roblox.Color3.fromRGB(60, 92, 118)
atmo.Decay = roblox.Color3.fromRGB(28, 45, 62)
atmo.Parent = lighting

local bloom = roblox.Instance.new("BloomEffect")
bloom.Name = "HK080_Bloom"
bloom.Intensity = 0.22
bloom.Threshold = 1.28
bloom.Size = 16
bloom.Parent = lighting

-- Embed required Luau modules cleanly into ReplicatedStorage.TitanSyncHK080
local pkg = roblox.Instance.new("Folder")
pkg.Name = "TitanSyncHK080"
pkg.Parent = rs

local clientFolder = roblox.Instance.new("Folder")
clientFolder.Name = "client"
clientFolder.Parent = pkg

local sharedFolder = roblox.Instance.new("Folder")
sharedFolder.Name = "shared"
sharedFolder.Parent = pkg

local function embedModule(parent: any, name: string, relPath: string)
	local ms = roblox.Instance.new("ModuleScript")
	ms.Name = name
	ms.Source = fs.readFile(relPath)
	ms.Parent = parent
end

embedModule(clientFolder, "WorldKit", "src/client/WorldKit.luau")
embedModule(clientFolder, "StructuralDestruction080", "src/client/StructuralDestruction080.luau")
embedModule(clientFolder, "HaLongWaterCalibration080", "src/client/HaLongWaterCalibration080.luau")
embedModule(clientFolder, "HaLongDynamicWater080", "src/client/HaLongDynamicWater080.luau")
embedModule(clientFolder, "HongKongLivingCity080", "src/client/HongKongLivingCity080.luau")
embedModule(clientFolder, "WorldHongKong080", "src/client/WorldHongKong080.luau")
embedModule(sharedFolder, "WorldHeightQuery080", "src/shared/WorldHeightQuery080.luau")
embedModule(sharedFolder, "HongKongManifest080", "src/shared/HongKongManifest080.luau")

-- Static Edit-Mode Preview Anchor (so opening in Roblox Studio Edit View immediately shows the Pier/Harbour/Avenue!)
local preview = roblox.Instance.new("Folder")
preview.Name = "HK080_EditPreview_AutoClearedOnPlay"
preview.Parent = workspace

local function addPreviewPart(name: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, col: any, mat: any)
	local p = roblox.Instance.new("Part")
	p.Name = name
	p.Size = roblox.Vector3.new(sx, sy, sz)
	p.CFrame = roblox.CFrame.new(x, y, z)
	p.Color = col
	p.Material = mat
	p.Anchored = true
	p.Parent = preview
end

addPreviewPart("VictoriaHarbour_Preview", 1600, 4, 800, 0, -2.35, -485, roblox.Color3.fromRGB(14, 62, 76), roblox.Enum.Material.SmoothPlastic)
addPreviewPart("CentralAvenue_Preview", 78, 0.2, 210, 0, 0.05, 20, roblox.Color3.fromRGB(22, 30, 38), roblox.Enum.Material.SmoothPlastic)
addPreviewPart("CentralPier7_Preview", 54, 8.8, 22, -54, 4.4, -71, roblox.Color3.fromRGB(220, 228, 222), roblox.Enum.Material.Concrete)
addPreviewPart("FacetTower_Preview", 34, 122, 34, 58, 61, -20, roblox.Color3.fromRGB(34, 72, 98), roblox.Enum.Material.Metal)
addPreviewPart("CentralGlass_Preview", 34, 104, 34, -58, 52, -20, roblox.Color3.fromRGB(28, 61, 82), roblox.Enum.Material.Metal)
addPreviewPart("GlassFootbridge_Preview", 84, 5.0, 6.4, 0, 41.5, 8, roblox.Color3.fromRGB(168, 220, 232), roblox.Enum.Material.Glass)
addPreviewPart("MonsterCourtyard_Preview", 38, 76, 52, 134, 38, 12, roblox.Color3.fromRGB(106, 98, 88), roblox.Enum.Material.Concrete)

-- Client Playtest Bootstrap + HUD + 36s Automated HK2/HK6 Showcase Reel
local runner = roblox.Instance.new("LocalScript")
runner.Name = "HK080_StudioQA_Runner"
runner.Source = [[
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local pkg = RS:WaitForChild("TitanSyncHK080")
local clientMod = pkg:WaitForChild("client")
local sharedMod = pkg:WaitForChild("shared")

local WorldHK = require(clientMod:WaitForChild("WorldHongKong080"))
local DynWater = require(clientMod:WaitForChild("HaLongDynamicWater080"))
local Manifest = require(sharedMod:WaitForChild("HongKongManifest080"))

local oldPreview = workspace:FindFirstChild("HK080_EditPreview_AutoClearedOnPlay")
if oldPreview then oldPreview:Destroy() end

local mapHandle = WorldHK.build(workspace, false)
local water = DynWater.new(mapHandle.root, { seaLevel = -0.35, lite = false })
if mapHandle.living then mapHandle.living.waterAdapter = water end

-- Giant-Mech (27u) & Kaiju (32u) playtest proxies moving along the 36s HK2 route
local actorsFolder = Instance.new("Folder")
actorsFolder.Name = "HK080_QA_Actors"
actorsFolder.Parent = mapHandle.root

local mech = Instance.new("Part")
mech.Name = "Titan_27u_Proxy"
mech.Size = Vector3.new(12, 27, 8)
mech.Color = Color3.fromRGB(64, 86, 112)
mech.Material = Enum.Material.Metal
mech.Anchored = true
mech.CanCollide = false
mech.CFrame = CFrame.new(-4, 13.5, -96)
mech.Parent = actorsFolder

local kaiju = Instance.new("Part")
kaiju.Name = "Kaiju_32u_Proxy"
kaiju.Size = Vector3.new(14, 26, 16)
kaiju.Color = Color3.fromRGB(36, 52, 56)
kaiju.Material = Enum.Material.Slate
kaiju.Anchored = true
kaiju.CanCollide = false
kaiju.CFrame = CFrame.new(6, 13, 28)
kaiju.Parent = actorsFolder

-- Studio QA HUD (Preset / Lite / Camera / Trigger Impact / Live p50 & p95 Frame Time)
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "HK080_QA_HUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local bar = Instance.new("Frame")
bar.Size = UDim2.new(0, 560, 0, 108)
bar.Position = UDim2.new(0, 14, 0, 14)
bar.BackgroundColor3 = Color3.fromRGB(14, 20, 28)
bar.BackgroundTransparency = 0.22
bar.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -16, 0, 26)
title.Position = UDim2.new(0, 8, 0, 4)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(122, 224, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Text = "TITAN SYNC HK080 QA | World_HongKong_VictoriaHarbour | Fallback=" .. tostring(Manifest.getRuntimeFallbackMode())
title.Parent = bar

local statsLbl = Instance.new("TextLabel")
statsLbl.Size = UDim2.new(1, -16, 0, 22)
statsLbl.Position = UDim2.new(0, 8, 0, 30)
statsLbl.BackgroundTransparency = 1
statsLbl.TextColor3 = Color3.fromRGB(235, 242, 248)
statsLbl.TextXAlignment = Enum.TextXAlignment.Left
statsLbl.Font = Enum.Font.Code
statsLbl.TextSize = 13
statsLbl.Text = "Measuring Studio Play p50/p95..."
statsLbl.Parent = bar

local presets = { "night_harbour", "evening", "day" }
local presetIdx = 1
local liteMode = false
local camIdx = 1
local autoReel = true
local cams = mapHandle.heroCameras

local function mkBtn(txt: string, x: number, w: number, cb: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, 32)
	b.Position = UDim2.new(0, x, 0, 62)
	b.BackgroundColor3 = Color3.fromRGB(30, 56, 78)
	b.TextColor3 = Color3.fromRGB(240, 246, 252)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.Text = txt
	b.Parent = bar
	b.MouseButton1Click:Connect(cb)
	return b
end

mkBtn("Preset", 8, 84, function()
	presetIdx = (presetIdx % #presets) + 1
	mapHandle.applyLighting(presets[presetIdx], liteMode)
end)
mkBtn("Lite/Cin", 98, 88, function()
	liteMode = not liteMode
	mapHandle.applyLighting(presets[presetIdx], liteMode)
	water:setLite(liteMode)
end)
mkBtn("Cam Next", 192, 92, function()
	autoReel = false
	camIdx = (camIdx % #cams) + 1
end)
mkBtn("Podium Hit", 290, 96, function()
	mapHandle.applyImpact({
		eventId = "HUD_HIT_" .. tostring(math.floor(os.clock() * 1000)),
		buildingId = "HK_FacetTower_E",
		position = Vector3.new(40, 12, -20),
		direction = Vector3.new(1, 0, 0),
		impulse = 165,
		confirmed = true,
	})
end)
mkBtn("Reset", 392, 74, function()
	mapHandle.reset()
	autoReel = true
end)
mkBtn("AutoReel", 472, 80, function()
	autoReel = not autoReel
end)

local samples: { number } = {}
local t = 0
local didAutoHit = false
local cam = workspace.CurrentCamera

RunService.RenderStepped:Connect(function(dt)
	local t0 = os.clock()
	t += math.min(dt, 0.05)
	local cycle = t % 36.0
	if cycle < 0.2 then didAutoHit = false end

	-- Continuous HK2 path: Harbour Pier (Z=-96) -> Wet Road (Z=-50) -> Under Glass Footbridge (Z=+8) -> Intersection (Z=+36)
	local mz = -96 + math.min(1.0, cycle / 24.0) * 132
	local mx = -4 + math.sin(cycle * 0.45) * 6.0
	local pos = Vector3.new(mx, 13.5, mz)
	mech.CFrame = CFrame.new(pos)
	local vel = Vector3.new(math.cos(cycle * 0.45) * 2.7, 0, 5.5)

	-- Unified water interaction ONLY when in Victoria Harbour (Z < -80)
	local waterActors = {}
	if mz < -80 then
		table.insert(waterActors, {
			actorId = "Titan",
			rigReady = true,
			height = 27.0,
			pose = {
				Pelvis = pos,
				Foot_L = pos + Vector3.new(-2.4, -13.0, 0),
				Foot_R = pos + Vector3.new(2.4, -13.0, 0),
			},
			stepImpulse = if math.floor(cycle * 2) ~= math.floor((cycle - dt) * 2) then 0.65 else 0,
		})
	end
	water:step(dt, waterActors)
	mapHandle.update(dt, liteMode, pos)

	if cycle > 24.0 and not didAutoHit then
		didAutoHit = true
		mapHandle.applyImpact({
			eventId = "AUTO_REEL_PODIUM_HIT_" .. tostring(math.floor(t)),
			buildingId = "HK_FacetTower_E",
			position = Vector3.new(40, 12, -20),
			direction = Vector3.new(1, 0, 0),
			impulse = 170,
			confirmed = true,
		})
	end

	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		local idx = if autoReel then (math.floor(cycle / 6.0) % #cams) + 1 else camIdx
		local c = cams[idx]
		cam.CFrame = CFrame.lookAt(c.eye, c.target)
	end

	local ms = (os.clock() - t0) * 1000
	table.insert(samples, ms)
	if #samples > 180 then table.remove(samples, 1) end
	if #samples % 15 == 0 then
		local copy = table.clone(samples)
		table.sort(copy)
		local p50 = copy[math.max(1, math.floor(#copy * 0.5))]
		local p95 = copy[math.max(1, math.floor(#copy * 0.95))]
		statsLbl.Text = string.format("Preset=%s | Mode=%s | Cam=%s | Step p50=%.2fms p95=%.2fms | FPS~%.0f",
			presets[presetIdx], if liteMode then "Lite" else "Cinema", cams[if autoReel then (math.floor(cycle / 6.0) % #cams) + 1 else camIdx].id,
			p50, p95, if dt > 0 then 1 / dt else 60)
	end
end)
]]
runner.Parent = spsScripts

local outPath = "build/TitanSync_HongKong080_QA.rbxlx"
local xml = roblox.serializePlace(game, true)
fs.writeFile(outPath, xml)
local header = string.sub(xml, 1, 20)
print(string.format("HK080_QA_WRITTEN: %s (%d bytes, header=%s)", outPath, #xml, header))
