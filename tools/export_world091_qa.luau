--!strict
-- tools/export_world091_qa.luau
-- Builds standalone Alpha 0.9.1 QA Place: build/TitanSync_World091_QA.rbxlx (XML <roblox version="4">)
-- Also updates build/TitanSync_World090_QA.rbxlx so legacy QA links get all 0.9.1 fixes!
-- Features (AI_SHARED/GEMINI_WORLD091.md Items 1–5):
--   * Hardened CityMeshPipeline090 (separated Runnable / FullMesh / FullPreview / FullPBR verdicts,
--     exact 1-state per district, async race guard, temp-mesh cleanup, Cloud transform & PBR support)
--   * Separate World091FullDetailCatalog (all 129 split NY/SH GLBs + 148 CC0 HL/HK GLBs)
--   * All 5 UV-baked grounded W090 EditableMesh preview super-chunks (<=2 slots/map)
--   * 4 Playable Hero Corridors (Times Square, Bund Waterfront, Kowloon/TST, Ha Long Karst Foot & Pier)
--   * Interactive In-Game QA HUD showing Map, Build Hash, separated Verdicts, RealMesh/Preview/Fallback/Error counts,
--     per-district single-state audit, Frame p95 & Memory Before/After map switch, Landmark Focus buttons
--     (ny_empire_state, ny_blvd, sh_crosswalk_signals, Kowloon, Ha Long Foot), Sidewalk 2.1u & Locked Over-Shoulder
--     Before/After cameras, live 30x NY<->SH switch verifier, and WorldCombatContract090 signal test triggers!

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local buildHash = "091-local"
local okGit, gitRes = pcall(function() return process.exec("git", { "rev-parse", "--short", "HEAD" }) end)
if okGit and gitRes and gitRes.ok then
	buildHash = string.gsub(gitRes.stdout, "%s+", "")
end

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

local hashVal = roblox.Instance.new("StringValue")
hashVal.Name = "BuildHash"
hashVal.Value = buildHash
hashVal.Parent = pkg

local function embed(parent: any, name: string, relPath: string)
	local m = roblox.Instance.new("ModuleScript")
	m.Name = name
	m.Source = fs.readFile(relPath)
	m.Parent = parent
end

-- Shared modules (including 129+148 Full-Detail Cloud Catalog & RequiredManifest!)
embed(sharedF, "WorldHeightQuery080", "src/shared/WorldHeightQuery080.luau")
embed(sharedF, "HongKongManifest080", "src/shared/HongKongManifest080.luau")
embed(sharedF, "World090AssetManifest", "src/shared/World090AssetManifest.luau")
embed(sharedF, "World091FullDetailCatalog", "src/shared/World091FullDetailCatalog.luau")
embed(sharedF, "World092RequiredManifest", "src/shared/World092RequiredManifest.luau")
embed(sharedF, "CityArenaContract070", "src/shared/CityArenaContract070.luau")

-- Client environment, ocean, destruction, Hero Corridors, QA camera/HUD, BudgetGovernor & hardened pipeline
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
embed(clientF, "HeroCorridor091", "src/client/HeroCorridor091.luau")
embed(clientF, "World091QaCameraRig", "src/client/World091QaCameraRig.luau")
embed(clientF, "World092BudgetGovernor", "src/client/World092BudgetGovernor.luau")
embed(clientF, "World092CorridorProbe", "src/client/World092CorridorProbe.luau")
embed(clientF, "WorldNewYork", "src/client/WorldNewYork.luau")
embed(clientF, "WorldShanghai", "src/client/WorldShanghai.luau")
embed(clientF, "WorldHongKong080", "src/client/WorldHongKong080.luau")
embed(clientF, "WorldHaLong", "src/client/WorldHaLong.luau")
embed(clientF, "CityMeshPipeline090", "src/client/CityMeshPipeline090.luau")
embed(clientF, "WorldCombatContract090", "src/client/WorldCombatContract090.luau")
embed(clientF, "World090StreamingManager", "src/client/World090StreamingManager.luau")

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
	{ id = "HK_Chunk_A", map = "HongKong", file = "art/world090/local_preview/HK_Chunk_A.w090bin", districts = "HK_StarFerry,HK_Pier7,HK_Footbridge,HK_Shopfront,HK_MonsterCourtyard,HK_Bus,HK_Taxi,HK_FacetTower" },
	{ id = "HL_Chunk_A", map = "HaLong",   file = "art/world090/local_preview/HL_Chunk_A.w090bin", districts = "HL_FishingBoat,HL_NavBuoy,HL_HarborPylon,HL_CuaVan,HL_Sampan,HL_Karst_01,HL_Karst_02,HL_Karst_03,HL_Karst_04,HL_Karst_05,HL_Karst_06,HL_Karst_07,HL_Karst_08" },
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

local anchor = roblox.Instance.new("Part")
anchor.Name = "World091_EditViewAnchor"
anchor.Size = roblox.Vector3.new(80, 1, 80)
anchor.CFrame = roblox.CFrame.new(0, -0.5, 0)
anchor.Color = roblox.Color3.fromRGB(34, 44, 56)
anchor.Material = roblox.Enum.Material.Slate
anchor.Anchored = true
anchor.Parent = workspace

-- Full Alpha 0.9.1 In-Game Studio QA Controller (Items 3, 4 & 5!)
local qaScript = roblox.Instance.new("LocalScript")
qaScript.Name = "World091_VisualInspection_QA_Controller"
qaScript.Source = [=[
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Stats = game:GetService("Stats")

local pkg = RS:WaitForChild("TitanSyncWorld090")
local clientF = pkg:WaitForChild("client")
local chunksF = pkg:WaitForChild("W090Chunks")
local buildHash = (pkg:WaitForChild("BuildHash") :: StringValue).Value

local Streaming = require(clientF:WaitForChild("World090StreamingManager"))
local DynWater = require(clientF:WaitForChild("HaLongDynamicWater080"))
local Contract = require(clientF:WaitForChild("WorldCombatContract090"))
local ProgDest = require(clientF:WaitForChild("ProgressiveDestruction090"))
local QaRig = require(clientF:WaitForChild("World091QaCameraRig"))

local oldAnchor = workspace:FindFirstChild("World091_EditViewAnchor")
if oldAnchor then oldAnchor:Destroy() end

local chunkList = {}
for _, sv in ipairs(chunksF:GetChildren()) do
	if sv:IsA("StringValue") then
		local parts = string.split(sv.Value, "|")
		table.insert(chunkList, {
			chunkId = sv.Name,
			mapId = parts[1],
			districts = string.split(parts[2], ","),
			robloxAssetId = nil,
			w090Hex = parts[3],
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
local displayModes = { "AUTO_BEST", "PREVIEW_HIDDEN", "FALLBACK_ONLY", "PREVIEW_VISIBLE" }
local mapIdx, preIdx, proIdx, modeIdx = 1, 5, 2, 1
local mechProxy: Part? = nil
local activeShot = QaRig.getCameraForMap("NewYork", "ShoulderLocked")
local memBeforeMB, memAfterMB = 0.0, 0.0
local stressBanner = ""

local function readMemMB(): number
	local ok, mb = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
	return if ok and type(mb) == "number" then mb else 0.0
end

local function mountCurrent(keepCameraMode: ("SidewalkGround" | "ShoulderLocked" | "Aerial")?)
	memBeforeMB = readMemMB()
	if water then water:destroy(); water = nil end
	local mapId = maps[mapIdx]
	local res = mgr:loadMap(mapId, presets[preIdx], profiles[proIdx])
	local seaY = if mapId == "HaLong" then 13.02 elseif mapId == "HongKong" then -0.35 else -2.2
	water = DynWater.new(res.handle.root, { seaLevel = seaY, lite = (profiles[proIdx] == "LITE") })
	contract.water = water
	contract.hkLiving = res.handle.living
	contract.corridor = res.corridor

	dest:resetAll()
	if res.corridor then
		local hc = res.corridor
		dest:registerBuilding(hc.heroBuildingId, mapId, hc.heroBuildingCenter, hc.heroBuildingSize, 6.0)
		dest:registerProp(hc.heroLampId, "StreetLamp", hc.heroLampPos)
		dest:registerProp(hc.heroVehicleId, if mapId == "HaLong" then "Boat" else "Taxi", hc.heroVehiclePos)
	end

	-- Locked reference 27u Titan silhouette (stationary so ShoulderLocked Before/After shots match 1:1!)
	local mp = Instance.new("Part")
	mp.Name = "World091_Titan27u_ReferenceProxy"
	mp.Size = Vector3.new(11, 27, 7)
	mp.Color = Color3.fromRGB(74, 102, 132)
	mp.Material = Enum.Material.Metal
	mp.Anchored = true
	mp.CanCollide = false
	mp.CFrame = CFrame.new(QaRig.SHOULDER_MECH_ANCHOR[mapId] or Vector3.new(-4, 13.5, 8))
	mp.Parent = res.handle.root
	mechProxy = mp

	activeShot = QaRig.getCameraForMap(mapId, keepCameraMode or "ShoulderLocked")
	memAfterMB = readMemMB()
end

mountCurrent("ShoulderLocked")

-- Alpha 0.9.1 Comprehensive In-Game QA HUD
local gui = Instance.new("ScreenGui")
gui.Name = "World091_QA_Menu"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 790, 0, 272)
panel.Position = UDim2.new(0, 12, 0, 12)
panel.BackgroundColor3 = Color3.fromRGB(10, 16, 24)
panel.BackgroundTransparency = 0.14
panel.Parent = gui

local function makeLabel(y: number, h: number, col: Color3, font: Enum.Font, sz: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -16, 0, h)
	l.Position = UDim2.new(0, 8, 0, y)
	l.BackgroundTransparency = 1
	l.TextColor3 = col
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Font = font
	l.TextSize = sz
	l.TextWrapped = true
	l.Parent = panel
	return l
end

local lblHeader = makeLabel(4, 20, Color3.fromRGB(116, 226, 255), Enum.Font.GothamBold, 13)
local lblVerdict = makeLabel(24, 18, Color3.fromRGB(255, 222, 112), Enum.Font.Code, 12)
local lblAssets = makeLabel(42, 18, Color3.fromRGB(146, 244, 178), Enum.Font.Code, 12)
local lblPerf = makeLabel(60, 18, Color3.fromRGB(232, 240, 248), Enum.Font.Code, 12)
local lblDistricts = makeLabel(80, 92, Color3.fromRGB(198, 214, 228), Enum.Font.Code, 11)

local function btn(txt: string, x: number, y: number, w: number, bg: Color3, cb: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, 26)
	b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = bg
	b.TextColor3 = Color3.fromRGB(244, 248, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Text = txt
	b.Parent = panel
	b.MouseButton1Click:Connect(cb)
end

local cNav = Color3.fromRGB(26, 56, 82)
local cCam = Color3.fromRGB(36, 72, 62)
local cAct = Color3.fromRGB(92, 44, 38)

-- Row 1: Map Switch, 30x NY<->SH Stress (Separated Switch vs RealMeshAccept!), Weather, Profile, Genuine Persistent Display Mode, Reset
btn("Map Next", 8, 176, 80, cNav, function() mapIdx = (mapIdx % #maps) + 1; stressBanner = ""; mountCurrent("ShoulderLocked") end)
btn("NY<->SH x30", 92, 176, 94, cNav, function()
	local m0 = readMemMB()
	local switchOk, realMeshOk = true, true
	for i = 1, 30 do
		mapIdx = if (i % 2) == 1 then 1 else 2
		mountCurrent("ShoulderLocked")
		local tel = mgr.pipeline:getTelemetry()
		local need = if mapIdx == 1 then 7 else 6
		if not tel.runnable or tel.counts.error ~= 0 or (tel.counts.realMesh + tel.counts.preview) ~= need then switchOk = false end
		if not tel.acceptance.realMeshAccepted then realMeshOk = false end
	end
	local m1 = readMemMB()
	stressBanner = string.format(" | Switch30x=%s (dMem=%+.1fMB) | RealMeshAccept=%s",
		if switchOk then "PASS(7NY/6SH)" else "FAIL", m1 - m0, if realMeshOk then "PASS" else "FAIL(0_Cloud)")
end)
btn("Weather", 190, 176, 78, cNav, function() preIdx = (preIdx % #presets) + 1; mgr:setWeather(presets[preIdx]) end)
btn("Profile", 272, 176, 76, cNav, function() proIdx = (proIdx % #profiles) + 1; mgr:setProfile(profiles[proIdx]); if water then water:setLite(profiles[proIdx] == "LITE") end end)
local btnMode: TextButton
btnMode = btn("Mode: AUTO", 352, 176, 134, Color3.fromRGB(110, 74, 26), function()
	modeIdx = (modeIdx % #displayModes) + 1
	local m = displayModes[modeIdx]
	local r = mgr:setDisplayMode(m :: any)
	btnMode.Text = "Mode: " .. m
	stressBanner = " | View=" .. tostring(r.visibleSource)
end)
btn("Reset", 490, 176, 62, cNav, function() stressBanner = ""; mountCurrent("ShoulderLocked") end)

-- Row 2: Landmark Focus (ny_empire_state, ny_blvd, sh_crosswalk_signals, Kowloon, HL Foot) + Sidewalk 2.1u & Locked Shoulder!
local function focusLandmark(key: string, targetMapIdx: number)
	if mapIdx ~= targetMapIdx then mapIdx = targetMapIdx; mountCurrent("ShoulderLocked") end
	local shot = QaRig.getLandmarkCamera(key)
	if shot then activeShot = shot end
end
btn("Focus:EmpireSt", 8, 206, 108, cCam, function() focusLandmark("ny_empire_state", 1) end)
btn("Focus:NY Blvd", 120, 206, 102, cCam, function() focusLandmark("ny_blvd", 1) end)
btn("Focus:SH Cross", 226, 206, 108, cCam, function() focusLandmark("sh_crosswalk_signals", 2) end)
btn("Focus:Kowloon", 338, 206, 100, cCam, function() focusLandmark("hk_kowloon", 3) end)
btn("Focus:HL Foot", 442, 206, 98, cCam, function() focusLandmark("hl_island_foot", 4) end)
btn("Sidewalk 2.1u", 544, 206, 104, cCam, function() activeShot = QaRig.getCameraForMap(maps[mapIdx], "SidewalkGround") end)
btn("Shoulder Lock", 652, 206, 128, cCam, function() activeShot = QaRig.getCameraForMap(maps[mapIdx], "ShoulderLocked") end)

-- Row 3: WorldCombatContract090 Signals (Floor 8, Lamp, Light/Heavy Car, Step Wave, Water Drop)
btn("Hit Floor 8", 8, 238, 96, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnStructureImpact({
		eventId = "QA091_FL8_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(),
		position = Vector3.new(hc.heroBuildingCenter.X, hc.groundY + 45, hc.heroBuildingCenter.Z),
		normal = Vector3.new(-1, 0, 0), direction = Vector3.new(1, 0, 0), speed = 28, effectiveMass = 1980,
		radius = 12, magnitude = 135, material = "Glass", actorId = "Titan", targetId = hc.heroBuildingId, confirmed = true,
	})
end)
btn("Hit Lamp", 108, 238, 86, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnStructureImpact({
		eventId = "QA091_LAMP_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(),
		position = hc.heroLampPos, normal = Vector3.new(0, 1, 0), direction = Vector3.new(1, 0, 0), speed = 18,
		effectiveMass = 1800, radius = 6, magnitude = 110, material = "Metal", actorId = "Titan", targetId = hc.heroLampId, confirmed = true,
	})
end)
btn("Car Light", 198, 238, 84, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnVehicleImpact({
		eventId = "QA091_CARL_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(),
		position = hc.heroVehiclePos, normal = Vector3.new(0, 1, 0), direction = Vector3.new(1, 0, 0), speed = 8,
		effectiveMass = 900, radius = 5, magnitude = 22, material = "Metal", actorId = "Titan", targetId = hc.heroVehicleId, confirmed = true,
	})
end)
btn("Car Heavy", 286, 238, 88, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnVehicleImpact({
		eventId = "QA091_CARH_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(),
		position = hc.heroVehiclePos, normal = Vector3.new(0, 1, 0), direction = Vector3.new(1, 0, 0), speed = 28,
		effectiveMass = 1980, radius = 9, magnitude = 160, material = "Metal", actorId = "Titan", targetId = hc.heroVehicleId, confirmed = true,
	})
end)
btn("Step Wave", 378, 238, 90, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnFootContact({
		eventId = "QA091_STEP_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(),
		position = hc.heroWaterPos, normal = Vector3.new(0, 1, 0), direction = Vector3.new(0, 0, -1), speed = 14,
		effectiveMass = 1980, radius = 10, magnitude = 95, material = "Water", actorId = "Titan", confirmed = true,
	})
end)
btn("Water Drop", 472, 238, 94, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnActorEnterWater({
		eventId = "QA091_DROP_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(),
		position = hc.heroWaterPos, normal = Vector3.new(0, 1, 0), direction = Vector3.new(0, -1, 0), speed = 42,
		effectiveMass = 2200, radius = 18, magnitude = 240, material = "Water", actorId = "Titan", confirmed = true,
	})
end)
btn("Aerial Cam", 570, 238, 92, cCam, function() activeShot = QaRig.getCameraForMap(maps[mapIdx], "Aerial") end)

local samples: { number } = {}
local t = 0
local cam = workspace.CurrentCamera
RunService.RenderStepped:Connect(function(dt)
	local t0 = os.clock()
	t += math.min(dt, 0.05)
	local anchorPos = QaRig.SHOULDER_MECH_ANCHOR[maps[mapIdx]] or Vector3.new(-4, 13.5, 8)
	mgr:stepActive(dt, t, anchorPos)
	if water then water:step(dt, { { actorId = "Titan", rigReady = true, height = 27, pose = { Pelvis = anchorPos, Foot_L = anchorPos - Vector3.new(2.4, 13, 0), Foot_R = anchorPos + Vector3.new(2.4, -13, 0) } } }) end
	dest:step(dt)
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = activeShot.fov
		cam.CFrame = CFrame.lookAt(activeShot.eye, activeShot.target)
	end

	local ms = (os.clock() - t0) * 1000
	table.insert(samples, ms)
	if #samples > 180 then table.remove(samples, 1) end
	if #samples % 10 == 0 then
		local c = table.clone(samples); table.sort(c)
		local p50, p95 = c[math.max(1, #c // 2)], c[math.max(1, math.floor(#c * 0.95))]
		local snap = QaRig.formatHudSnapshot({
			mapId = maps[mapIdx], buildHash = buildHash, preset = presets[preIdx], profile = profiles[proIdx],
			camLabel = activeShot.label, telemetry = mgr.pipeline:getTelemetry(),
			p50Ms = p50, p95Ms = p95, memBeforeMB = memBeforeMB, memAfterMB = memAfterMB, modeTag = "QA_DEMO",
		})
		lblHeader.Text = snap.headerLine .. stressBanner
		lblVerdict.Text = snap.verdictLine
		lblAssets.Text = snap.assetCountLine
		lblPerf.Text = snap.perfMemLine
		lblDistricts.Text = table.concat(snap.districtLines, "\n")
	end
end)
]=]
qaScript.Parent = spsScripts

local xml = roblox.serializePlace(game, true)
for _, outPath in ipairs({ "build/TitanSync_World091_QA.rbxlx", "build/TitanSync_World090_QA.rbxlx" }) do
	fs.writeFile(outPath, xml)
	print(string.format("WORLD091_QA_WRITTEN: %s (%d bytes, buildHash=%s, header=%s)", outPath, #xml, buildHash, string.sub(xml, 1, 20)))
end
