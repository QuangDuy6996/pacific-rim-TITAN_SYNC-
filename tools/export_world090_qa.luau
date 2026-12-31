--!strict
-- tools/export_world090_qa.luau
-- Builds standalone Alpha 0.9.0 QA Place: build/TitanSync_World090_QA.rbxlx (XML <roblox version="4">)
-- Embeds ALL 4 maps (NewYork, Shanghai, HongKong, HaLong), ALL 5 P0 grounded W090 EditableMesh super-chunks
-- (<= 2 slots/map — solving ny_empire_state, ny_blvd & sh_crosswalk_signals mesh-budget failures!),
-- ProgressiveDestruction090 (0..9 + 22 props), WorldCombatContract090 (13 events), HaLongDynamicWater080,
-- World090StreamingManager (10 presets x 3 profiles), and a full interactive Studio QA HUD!

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local game = roblox.Instance.new("DataModel")
local workspace = game:GetService("Workspace")
local rs = game:GetService("ReplicatedStorage")
local sps = game:GetService("StarterPlayer")
local spsScripts = roblox.Instance.new("StarterPlayerScripts")
spsScripts.Parent = sps
local lighting = game:GetService("Lighting")

lighting.ClockTime = 20.8
lighting.Brightness = 1.85
lighting.Ambient = roblox.Color3.fromRGB(102, 118, 136)
lighting.OutdoorAmbient = roblox.Color3.fromRGB(124, 142, 160)

local pkg = roblox.Instance.new("Folder")
pkg.Name = "TitanSyncWorld090"
pkg.Parent = rs

local clientF = roblox.Instance.new("Folder"); clientF.Name = "client"; clientF.Parent = pkg
local sharedF = roblox.Instance.new("Folder"); sharedF.Name = "shared"; sharedF.Parent = pkg
local chunksF = roblox.Instance.new("Folder"); chunksF.Name = "W090Chunks"; chunksF.Parent = pkg

local function embed(parent: any, name: string, relPath: string)
	local m = roblox.Instance.new("ModuleScript")
	m.Name = name
	m.Source = fs.readFile(relPath)
	m.Parent = parent
end

-- Core shared modules
embed(sharedF, "WorldHeightQuery080", "src/shared/WorldHeightQuery080.luau")
embed(sharedF, "HongKongManifest080", "src/shared/HongKongManifest080.luau")
embed(sharedF, "World090AssetManifest", "src/shared/World090AssetManifest.luau")
embed(sharedF, "CityArenaContract070", "src/shared/CityArenaContract070.luau")

-- Core client environment, ocean, destruction, streaming & P0 pipeline modules
embed(clientF, "WorldKit", "src/client/WorldKit.luau")
embed(clientF, "WorldMeta", "src/client/WorldMeta.luau")
embed(clientF, "CitySimulation", "src/client/CitySimulation.luau")
embed(clientF, "CityOcclusion070", "src/client/CityOcclusion070.luau")
embed(clientF, "ShanghaiModularCatalog080", "src/client/ShanghaiModularCatalog080.luau")
embed(clientF, "StructuralDestruction080", "src/client/StructuralDestruction080.luau")
embed(clientF, "ProgressiveDestruction090", "src/client/ProgressiveDestruction090.luau")
embed(clientF, "HaLongWaterCalibration080", "src/client/HaLongWaterCalibration080.luau")
embed(clientF, "HaLongLivingBay080", "src/client/HaLongLivingBay080.luau")
embed(clientF, "HaLongOcean080", "src/client/HaLongOcean080.luau")
embed(clientF, "HaLongDynamicWater080", "src/client/HaLongDynamicWater080.luau")
embed(clientF, "HaLongHeroBayProps080", "src/client/HaLongHeroBayProps080.luau")
embed(clientF, "HongKongLivingCity080", "src/client/HongKongLivingCity080.luau")
embed(clientF, "WorldNewYork", "src/client/WorldNewYork.luau")
embed(clientF, "WorldShanghai", "src/client/WorldShanghai.luau")
embed(clientF, "WorldHongKong080", "src/client/WorldHongKong080.luau")
embed(clientF, "WorldHaLong", "src/client/WorldHaLong.luau")
embed(clientF, "CityMeshPipeline090", "src/client/CityMeshPipeline090.luau")
embed(clientF, "WorldCombatContract090", "src/client/WorldCombatContract090.luau")
embed(clientF, "World090StreamingManager", "src/client/World090StreamingManager.luau")

-- Embed all 5 grounded W090 EditableMesh super-chunk binaries (<= 2 slots per map!)
local function bytesToHex(raw: string): string
	local out = table.create(#raw)
	for i = 1, #raw do
		out[i] = string.format("%02x", string.byte(raw, i))
	end
	return table.concat(out)
end

local chunkSpecs = {
	{ id = "NY_Chunk_A", map = "NewYork",  file = "art/world090/local_preview/NY_Chunk_A.w090bin", districts = "ny_times_square,ny_blvd,ny_backstreet,ny_buildings" },
	{ id = "NY_Chunk_B", map = "NewYork",  file = "art/world090/local_preview/NY_Chunk_B.w090bin", districts = "ny_empire_state,ny_manhattan_bridge,ny_city_base" },
	{ id = "SH_Chunk_A", map = "Shanghai", file = "art/world090/local_preview/SH_Chunk_A.w090bin", districts = "sh_apartments,sh_holy_trinity,sh_decimated,sh_sandboxie,sh_fire_signals,sh_crosswalk_signals" },
	{ id = "HK_Chunk_A", map = "HongKong", file = "art/world090/local_preview/HK_Chunk_A.w090bin", districts = "HK_StarFerry,HK_CentralPier7,HK_GlassFootbridge,HK_Shopfront,HK_MonsterCourtyard,HK_Bus,HK_Taxi,HK_FacetTower" },
	{ id = "HL_Chunk_A", map = "HaLong",   file = "art/world090/local_preview/HL_Chunk_A.w090bin", districts = "HL_FishingBoat,HL_NavBuoy,HL_HarborPylon,HL_CuaVan,HL_Sampan,HL_Karst_01..08" },
}

for _, cs in ipairs(chunkSpecs) do
	if fs.isFile(cs.file) then
		local raw = fs.readFile(cs.file)
		local sv = roblox.Instance.new("StringValue")
		sv.Name = cs.id
		sv.Value = cs.map .. "|" .. cs.districts .. "|" .. bytesToHex(raw)
		sv.Parent = chunksF
	end
end

-- Studio Edit-View Anchor
local anchor = roblox.Instance.new("Part")
anchor.Name = "World090_EditViewAnchor"
anchor.Size = roblox.Vector3.new(80, 1, 80)
anchor.CFrame = roblox.CFrame.new(0, -0.5, 0)
anchor.Color = roblox.Color3.fromRGB(34, 44, 56)
anchor.Material = roblox.Enum.Material.Slate
anchor.Anchored = true
anchor.Parent = workspace

-- Full Studio Play QA Harness (Section 18)
local qaScript = roblox.Instance.new("LocalScript")
qaScript.Name = "World090_LivingEarth_QA_Controller"
qaScript.Source = [[
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local pkg = RS:WaitForChild("TitanSyncWorld090")
local clientF = pkg:WaitForChild("client")
local chunksF = pkg:WaitForChild("W090Chunks")

local Streaming = require(clientF:WaitForChild("World090StreamingManager"))
local DynWater = require(clientF:WaitForChild("HaLongDynamicWater080"))
local Contract = require(clientF:WaitForChild("WorldCombatContract090"))
local ProgDest = require(clientF:WaitForChild("ProgressiveDestruction090"))

local oldAnchor = workspace:FindFirstChild("World090_EditViewAnchor")
if oldAnchor then oldAnchor:Destroy() end

-- Build chunk descriptor registry from embedded W090Chunks StringValues
local chunkList = {}
for _, sv in ipairs(chunksF:GetChildren()) do
	if sv:IsA("StringValue") then
		local parts = string.split(sv.Value, "|")
		local mapId, distCsv, hex = parts[1], parts[2], parts[3]
		table.insert(chunkList, {
			chunkId = sv.Name,
			mapId = mapId,
			districts = string.split(distCsv, ","),
			robloxAssetId = nil,
			w090Hex = hex,
			expectedVerts = 0,
			expectedTris = 0,
		})
	end
end

local mgr = Streaming.new(workspace, chunkList)
local dest = ProgDest.new(120)
local water: any = nil
local contract = Contract.new({ destruction = dest })

local maps = Streaming.MAPS
local presets = Streaming.PRESETS
local profiles = Streaming.PROFILES
local mapIdx, preIdx, proIdx, camIdx = 1, 5, 2, 1
local showRealPreview = true
local mechProxy: Part? = nil

local CAMS = {
	{ id = "01_Overview",    eye = Vector3.new(-110, 88, -155), tgt = Vector3.new(0, 22, 0) },
	{ id = "02_EyeLevel",    eye = Vector3.new(-18, 4.5, -52),  tgt = Vector3.new(6, 12, 18) },
	{ id = "03_Shoulder",    eye = Vector3.new(-22, 22, -46),   tgt = Vector3.new(6, 16, 26) },
	{ id = "04_LowUp",       eye = Vector3.new(14, 3.2, -16),   tgt = Vector3.new(48, 52, -18) },
	{ id = "05_StreetWater", eye = Vector3.new(-32, 5.0, -92),  tgt = Vector3.new(0, 14, -22) },
	{ id = "06_Closeup",     eye = Vector3.new(-32, 6.0, -64),  tgt = Vector3.new(-42, 4.0, -76) },
	{ id = "07_CombatZone",  eye = Vector3.new(-42, 28, 12),    tgt = Vector3.new(10, 15, -18) },
	{ id = "08_TrafficBoat", eye = Vector3.new(24, 14, -68),    tgt = Vector3.new(-8, 4, -108) },
}

local function mountCurrent()
	if water then water:destroy(); water = nil end
	local mapId = maps[mapIdx]
	local res = mgr:loadMap(mapId, presets[preIdx], profiles[proIdx])
	local seaY = if mapId == "HaLong" then 13.02 elseif mapId == "HongKong" then -0.35 else -2.2
	water = DynWater.new(res.handle.root, { seaLevel = seaY, lite = (profiles[proIdx] == "LITE") })
	contract.water = water
	contract.hkLiving = res.handle.living
	dest:resetAll()
	dest:registerBuilding("HeroTower_01", mapId, Vector3.new(58, 48, -20), Vector3.new(34, 96, 34), 6.0)
	dest:registerProp("HeroTaxi_01", "Taxi", Vector3.new(10, 1, 0))
	dest:registerProp("HeroLamp_01", "StreetLamp", Vector3.new(-36, 0, 0))

	local mp = Instance.new("Part")
	mp.Name = "World090_Titan27u_Proxy"
	mp.Size = Vector3.new(12, 27, 8)
	mp.Color = Color3.fromRGB(70, 96, 124)
	mp.Material = Enum.Material.Metal
	mp.Anchored = true
	mp.CanCollide = false
	mp.CFrame = CFrame.new(-4, 13.5, -24)
	mp.Parent = res.handle.root
	mechProxy = mp
end

mountCurrent()

-- Interactive QA Menu HUD
local gui = Instance.new("ScreenGui")
gui.Name = "World090_QA_Menu"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 680, 0, 118)
panel.Position = UDim2.new(0, 12, 0, 12)
panel.BackgroundColor3 = Color3.fromRGB(12, 18, 26)
panel.BackgroundTransparency = 0.18
panel.Parent = gui

local hdr = Instance.new("TextLabel")
hdr.Size = UDim2.new(1, -16, 0, 24)
hdr.Position = UDim2.new(0, 8, 0, 4)
hdr.BackgroundTransparency = 1
hdr.TextColor3 = Color3.fromRGB(116, 224, 255)
hdr.TextXAlignment = Enum.TextXAlignment.Left
hdr.Font = Enum.Font.GothamBold
hdr.TextSize = 14
hdr.Text = "TITAN SYNC 0.9.0 LIVING EARTH QA | P0 <=2 EditableMesh Slots/Map | 4 Maps x 10 Weather x 3 Profiles"
hdr.Parent = panel

local stat = Instance.new("TextLabel")
stat.Size = UDim2.new(1, -16, 0, 24)
stat.Position = UDim2.new(0, 8, 0, 28)
stat.BackgroundTransparency = 1
stat.TextColor3 = Color3.fromRGB(238, 244, 250)
stat.TextXAlignment = Enum.TextXAlignment.Left
stat.Font = Enum.Font.Code
stat.TextSize = 12
stat.Text = "Initializing telemetry..."
stat.Parent = panel

local function btn(txt: string, x: number, w: number, cb: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, 30)
	b.Position = UDim2.new(0, x, 0, 76)
	b.BackgroundColor3 = Color3.fromRGB(28, 54, 78)
	b.TextColor3 = Color3.fromRGB(242, 248, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Text = txt
	b.Parent = panel
	b.MouseButton1Click:Connect(cb)
end

btn("Map Next", 8, 76, function() mapIdx = (mapIdx % #maps) + 1; mountCurrent() end)
btn("Weather", 88, 76, function() preIdx = (preIdx % #presets) + 1; mgr:setWeather(presets[preIdx]) end)
btn("Profile", 168, 72, function() proIdx = (proIdx % #profiles) + 1; mgr:setProfile(profiles[proIdx]); if water then water:setLite(profiles[proIdx] == "LITE") end end)
btn("Cam 1..8", 244, 74, function() camIdx = (camIdx % #CAMS) + 1 end)
btn("Real/FB", 322, 68, function()
	showRealPreview = not showRealPreview
	for _, p in ipairs(mgr.pipeline.liveParts) do if p:IsA("BasePart") then p.Transparency = if showRealPreview then 0 else 1 end end
end)
btn("Fl8 Punch", 394, 74, function()
	contract:OnStructureImpact({
		eventId = "QA_FL8_" .. tostring(math.floor(os.clock() * 1000)),
		timestamp = os.clock(), position = Vector3.new(41, 45, -20), normal = Vector3.new(-1, 0, 0),
		direction = Vector3.new(1, 0, 0), speed = 30, effectiveMass = 1900, radius = 12,
		magnitude = 140, material = "Glass", actorId = "Titan", targetId = "HeroTower_01", confirmed = true,
	})
end)
btn("WaterDrop", 472, 78, function()
	contract:OnActorEnterWater({
		eventId = "QA_DROP_" .. tostring(math.floor(os.clock() * 1000)),
		timestamp = os.clock(), position = Vector3.new(0, 12, -92), normal = Vector3.new(0, 1, 0),
		direction = Vector3.new(0, -1, 0), speed = 42, effectiveMass = 2200, radius = 18,
		magnitude = 240, material = "Water", actorId = "Titan", confirmed = true,
	})
end)
btn("Reset", 554, 58, function() mountCurrent() end)

local samples: { number } = {}
local t = 0
local cam = workspace.CurrentCamera
RunService.RenderStepped:Connect(function(dt)
	local t0 = os.clock()
	t += math.min(dt, 0.05)
	local pos = Vector3.new(math.sin(t * 0.45) * 8, 13.5, -24 + math.cos(t * 0.3) * 28)
	if mechProxy then mechProxy.CFrame = CFrame.new(pos) end
	mgr:stepActive(dt, t, pos)
	if water then water:step(dt, { { actorId = "Titan", rigReady = true, height = 27, pose = { Pelvis = pos, Foot_L = pos - Vector3.new(2.4, 13, 0), Foot_R = pos + Vector3.new(2.4, -13, 0) } } }) end
	dest:step(dt)
	if cam then cam.CameraType = Enum.CameraType.Scriptable; cam.CFrame = CFrame.lookAt(CAMS[camIdx].eye, CAMS[camIdx].tgt) end

	local ms = (os.clock() - t0) * 1000
	table.insert(samples, ms)
	if #samples > 180 then table.remove(samples, 1) end
	if #samples % 15 == 0 then
		local c = table.clone(samples); table.sort(c)
		local p50, p95 = c[math.max(1, #c // 2)], c[math.max(1, math.floor(#c * 0.95))]
		local tel = mgr.pipeline:getTelemetry()
		stat.Text = string.format("Map=%s | %s | %s | Slots=%d/%d Dist=%d Mem=%dKB | p50=%.2fms p95=%.2fms FPS~%.0f",
			maps[mapIdx], presets[preIdx], profiles[proIdx], tel.liveSlots, tel.maxSlotsCap, tel.loadedDistricts, tel.estimatedMeshMemKB, p50, p95, if dt > 0 then 1 / dt else 60)
	end
end)
]]
qaScript.Parent = spsScripts

local outPath = "build/TitanSync_World090_QA.rbxlx"
local xml = roblox.serializePlace(game, true)
fs.writeFile(outPath, xml)
print(string.format("WORLD090_QA_WRITTEN: %s (%d bytes, header=%s)", outPath, #xml, string.sub(xml, 1, 20)))
