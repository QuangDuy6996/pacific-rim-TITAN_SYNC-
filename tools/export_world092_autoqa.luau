--!strict
-- tools/export_world092_autoqa.luau
-- Builds standalone Alpha 0.9.2 Auto-Run QA Place: build/TitanSync_World092_AutoQA.rbxlx (XML <roblox version="4">)
-- Item 1, 3 & 4 (AI_SHARED/GEMINI_WORLD092.md):
--   * Auto-runs on Studio Play (F5) with ZERO clicks:
--       Phase 1 (0..4.5s): NewYork Times Square Hero Corridor (Sidewalk 2.1u -> Shoulder Locked -> EmpireSt -> NY Blvd)
--       Phase 2 (4.5..9s): Shanghai Bund Waterfront Hero Corridor (Sidewalk 2.1u -> Shoulder Locked -> SH Crosswalk)
--       Measures & logs: Building Foot Height, Playable Road Clearance, Over-Shoulder Occlusion %,
--       Frame Time p50/p95 (ms), Memory Before/After (MB), and Mesh Counts by Exact Type + Visible Source!
--   * Fixed Display Mode Switcher (AUTO_BEST -> PREVIEW_HIDDEN -> FALLBACK_ONLY -> PREVIEW_VISIBLE) persisting across maps!
--   * Separated 30x Switch Stability vs Real Mesh Acceptance verdicts!
--   * Live "Actor Budget" button demonstrating Environment Tier degradation (Tier 3 -> Tier 1, 0 env EditableMesh slots)!

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local buildHash = "092-local"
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
game:GetService("TextChatService").ChatVersion = roblox.Enum.ChatVersion.TextChatService -- the legacy chat ignores SetCoreGuiEnabled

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

-- Shared modules (including independent World092RequiredManifest & 129+148 World091FullDetailCatalog!)
embed(sharedF, "WorldHeightQuery080", "src/shared/WorldHeightQuery080.luau")
embed(sharedF, "HongKongManifest080", "src/shared/HongKongManifest080.luau")
embed(sharedF, "World090AssetManifest", "src/shared/World090AssetManifest.luau")
embed(sharedF, "World091FullDetailCatalog", "src/shared/World091FullDetailCatalog.luau")
embed(sharedF, "World092RequiredManifest", "src/shared/World092RequiredManifest.luau")
embed(sharedF, "CityArenaContract070", "src/shared/CityArenaContract070.luau")

-- Client modules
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
	for i = 1, #raw do out[i] = string.format("%02x", string.byte(raw, i)) end
	return table.concat(out)
end

local chunkSpecs = {
	{ id = "NY_Chunk_A", map = "NewYork",  file = "art/world090/local_preview/NY_Chunk_A.w090bin", districts = "ny_times_square,ny_blvd,ny_backstreet,ny_buildings" },
	{ id = "NY_Chunk_B", map = "NewYork",  file = "art/world090/local_preview/NY_Chunk_B.w090bin", districts = "ny_empire_state,ny_manhattan_bridge,ny_city_base" },
	{ id = "SH_Chunk_A", map = "Shanghai", file = "art/world090/local_preview/SH_Chunk_A.w090bin", districts = "sh_apartments,sh_holy_trinity,sh_decimated,sh_sandboxie,sh_fire_signals,sh_crosswalk_signals" },
	{ id = "HK_Chunk_A", map = "HongKong", file = "art/world090/local_preview/HK_Chunk_A.w090bin", districts = "HK_StarFerry_DoubleDeck,HK_CentralPier7_Pavilion,HK_GlassFootbridge_38u,HK_ShopfrontPodium_SignCluster,HK_MonsterCourtyard_Block,HK_DoubleDeckerBus_Red,HK_UrbanTaxi_RedSilver,HK_FacetTower_Landmark" },
	{ id = "HL_Chunk_A", map = "HaLong",   file = "art/world090/local_preview/HL_Chunk_A.w090bin", districts = "HL_FishingBoat_Curved,HL_NavBuoy_Weathered,HL_HarborPylon_Weathered,HL_CuaVan_HouseCluster,HL_WoodenSampan,HL_Karst_01,HL_Karst_02,HL_Karst_03,HL_Karst_04,HL_Karst_05,HL_Karst_06,HL_Karst_07,HL_Karst_08" },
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
anchor.Name = "World092_EditViewAnchor"
anchor.Size = roblox.Vector3.new(80, 1, 80)
anchor.CFrame = roblox.CFrame.new(0, -0.5, 0)
anchor.Color = roblox.Color3.fromRGB(34, 44, 56)
anchor.Material = roblox.Enum.Material.Slate
anchor.Anchored = true
anchor.Parent = workspace

local qaScript = roblox.Instance.new("LocalScript")
qaScript.Name = "World092_AutoQA_TimesSquare_Shanghai"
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
local Probe = require(clientF:WaitForChild("World092CorridorProbe"))

local oldAnchor = workspace:FindFirstChild("World092_EditViewAnchor")
if oldAnchor then oldAnchor:Destroy() end

local chunkList = {}
for _, sv in ipairs(chunksF:GetChildren()) do
	if sv:IsA("StringValue") then
		local parts = string.split(sv.Value, "|")
		table.insert(chunkList, {
			chunkId = sv.Name, mapId = parts[1], districts = string.split(parts[2], ","),
			robloxAssetId = nil, w090Hex = parts[3], expectedVerts = 0, expectedTris = 0,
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
local activeShot = QaRig.getCameraForMap("NewYork", "SidewalkGround")
local memBeforeMB, memAfterMB = 0.0, 0.0
local statusBanner = " | AUTO-QA: Running NY Times Square -> SH Bund..."
local autoSummaryLines: { string } = {}
local frameSampler = Probe.newFrameSampler({ warmupDropFrames = 2, maxSamples = 4096 })

local function readMemMB(): number
	local ok, mb = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
	return if ok and type(mb) == "number" then mb else 0.0
end

local function currentSceneRoot(): Instance?
	return if mgr.activeHandle then mgr.activeHandle.root else nil
end

local function mountCurrent(camMode: ("SidewalkGround" | "ShoulderLocked" | "Aerial")?)
	memBeforeMB = readMemMB()
	if water then water:destroy(); water = nil end
	local mapId = maps[mapIdx]
	local res = mgr:loadMap(mapId, presets[preIdx], profiles[proIdx], { enforceManifest = true, useBoundedRetry = true, maxRetries = 2 })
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
	local mp = Instance.new("Part")
	mp.Name = "World092_Titan27u_ReferenceProxy"
	mp.Size = Vector3.new(9, 27, 6)
	mp.Color = Color3.fromRGB(74, 102, 132)
	mp.Material = Enum.Material.Metal
	mp.Anchored = true; mp.CanCollide = false
	mp.CFrame = CFrame.new(QaRig.SHOULDER_MECH_ANCHOR[mapId] or Vector3.new(-14, 13.5, 18))
	mp.Parent = res.handle.root
	activeShot = QaRig.getCameraForMap(mapId, camMode or "ShoulderLocked")
	memAfterMB = readMemMB()
	frameSampler:beginMap(mapId)
end

mountCurrent("SidewalkGround")

local gui = Instance.new("ScreenGui")
gui.Name = "World092_AutoQA_Menu"
pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false) end) -- its hint covers the report
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 960, 0, 356)
panel.Position = UDim2.new(0, 12, 0, 12)
panel.BackgroundColor3 = Color3.fromRGB(10, 16, 24)
panel.BackgroundTransparency = 0.12
panel.Parent = gui
local panelScale = Instance.new("UIScale") -- a window under 984px wide shrinks the panel instead of cutting it
panelScale.Parent = panel

local function makeLabel(y: number, h: number, col: Color3, font: Enum.Font, sz: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -16, 0, h)
	l.Position = UDim2.new(0, 8, 0, y)
	l.BackgroundTransparency = 1
	l.TextColor3 = col
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Font = font; l.TextWrapped = true
	l.TextScaled = true -- never cut: a line that is too long shrinks below its usual size
	local top = Instance.new("UITextSizeConstraint")
	top.MaxTextSize = sz
	top.Parent = l
	l.Parent = panel
	return l
end

local lblHeader = makeLabel(4, 20, Color3.fromRGB(116, 226, 255), Enum.Font.GothamBold, 12)
local lblVerdict = makeLabel(24, 18, Color3.fromRGB(255, 222, 112), Enum.Font.Code, 11)
local lblAssets = makeLabel(42, 30, Color3.fromRGB(146, 244, 178), Enum.Font.Code, 11)
local lblPerf = makeLabel(72, 30, Color3.fromRGB(232, 240, 248), Enum.Font.Code, 11)
local lblProbe = makeLabel(102, 56, Color3.fromRGB(255, 198, 130), Enum.Font.Code, 10)
local lblDistricts = makeLabel(160, 92, Color3.fromRGB(198, 214, 228), Enum.Font.Code, 11)

local function btn(txt: string, x: number, y: number, w: number, bg: Color3, cb: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, 26)
	b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = bg
	b.TextColor3 = Color3.fromRGB(244, 248, 255)
	b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.Text = txt
	b.Parent = panel
	b.MouseButton1Click:Connect(cb)
	return b
end

local cNav, cCam, cAct, cWarn = Color3.fromRGB(26, 56, 82), Color3.fromRGB(36, 72, 62), Color3.fromRGB(92, 44, 38), Color3.fromRGB(110, 74, 26)

-- Row 1: Genuine Persistent Display Mode Switcher (replaces misleading Real/FB Transparency toggle!) + Separated 30x Switch vs RealMeshAccept + Actor Budget Hook!
btn("Map Next", 8, 258, 76, cNav, function() mapIdx = (mapIdx % #maps) + 1; statusBanner = ""; mountCurrent("ShoulderLocked") end)
local btnMode: TextButton
btnMode = btn("Mode: AUTO", 88, 258, 126, cWarn, function()
	modeIdx = (modeIdx % #displayModes) + 1
	local m = displayModes[modeIdx]
	local r = mgr:setDisplayMode(m :: any)
	btnMode.Text = "Mode: " .. m
	statusBanner = " | View=" .. tostring(r.visibleSource)
end)
btn("NY<->SH x30", 218, 258, 94, cNav, function()
	local m0 = readMemMB()
	local switchOk, allRealMeshOk = true, true
	for i = 1, 30 do
		mapIdx = if (i % 2) == 1 then 1 else 2
		mountCurrent("ShoulderLocked")
		local tel = mgr.pipeline:getTelemetry(currentSceneRoot())
		if not tel.runnable or tel.counts.error ~= 0 then switchOk = false end
		if not tel.acceptance.realMeshAccepted then allRealMeshOk = false end
	end
	local m1 = readMemMB()
	statusBanner = string.format(" | Switch30x=%s (dMem=%+.1fMB) | RealMeshAccept=%s",
		if switchOk then "PASS" else "FAIL", m1 - m0, if allRealMeshOk then "PASS" else "FAIL(PreviewOnly)")
end)
btn("Actor Budget", 316, 258, 98, cWarn, function()
	local r = mgr:onActorMeshBudgetPressure({ actorId = "Leatherback", reason = "mesh_budget", requestedSlots = 2 })
	statusBanner = string.format(" | EnvDegrade T%d->T%d Freed=%dSlots", r.prevTier, r.newTier, r.freedSlots)
end)
btn("Recover T3", 418, 258, 86, cNav, function()
	if mgr.governor then mgr.governor:recoverTier(3) end
	mgr:setDisplayMode("AUTO_BEST")
	mountCurrent("ShoulderLocked")
	statusBanner = " | EnvRecovered=T3"
end)
btn("Weather", 508, 258, 72, cNav, function() preIdx = (preIdx % #presets) + 1; mgr:setWeather(presets[preIdx]) end)
btn("Profile", 584, 258, 72, cNav, function() proIdx = (proIdx % #profiles) + 1; mgr:setProfile(profiles[proIdx]); if water then water:setLite(profiles[proIdx] == "LITE") end end)
btn("Reset", 660, 258, 62, cNav, function() statusBanner = ""; mountCurrent("ShoulderLocked") end)

-- Row 2: Landmark Focus + Sidewalk 2.1u + Shoulder Locked
local function focusLandmark(key: string, targetMapIdx: number)
	if mapIdx ~= targetMapIdx then mapIdx = targetMapIdx; mountCurrent("ShoulderLocked") end
	local shot = QaRig.getLandmarkCamera(key)
	if shot then activeShot = shot end
end
btn("Focus:EmpireSt", 8, 290, 108, cCam, function() focusLandmark("ny_empire_state", 1) end)
btn("Focus:NY Blvd", 120, 290, 100, cCam, function() focusLandmark("ny_blvd", 1) end)
btn("Focus:SH Cross", 224, 290, 106, cCam, function() focusLandmark("sh_crosswalk_signals", 2) end)
btn("Focus:Kowloon", 334, 290, 100, cCam, function() focusLandmark("hk_kowloon", 3) end)
btn("Focus:HL Foot", 438, 290, 98, cCam, function() focusLandmark("hl_island_foot", 4) end)
btn("Sidewalk 2.1u", 540, 290, 104, cCam, function() activeShot = QaRig.getCameraForMap(maps[mapIdx], "SidewalkGround") end)
btn("Shoulder Lock", 648, 290, 114, cCam, function() activeShot = QaRig.getCameraForMap(maps[mapIdx], "ShoulderLocked") end)

-- Row 3: WorldCombatContract090 Signals
btn("Hit Floor 8", 8, 322, 96, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnStructureImpact({ eventId = "QA92_F8_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(), position = Vector3.new(hc.heroBuildingCenter.X, hc.groundY + 45, hc.heroBuildingCenter.Z), normal = Vector3.new(-1, 0, 0), direction = Vector3.new(1, 0, 0), speed = 28, effectiveMass = 1980, radius = 12, magnitude = 135, material = "Glass", actorId = "Titan", targetId = hc.heroBuildingId, confirmed = true })
end)
btn("Hit Lamp", 108, 322, 86, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnStructureImpact({ eventId = "QA92_LP_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(), position = hc.heroLampPos, normal = Vector3.new(0, 1, 0), direction = Vector3.new(1, 0, 0), speed = 18, effectiveMass = 1800, radius = 6, magnitude = 110, material = "Metal", actorId = "Titan", targetId = hc.heroLampId, confirmed = true })
end)
btn("Car Light", 198, 322, 84, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnVehicleImpact({ eventId = "QA92_CL_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(), position = hc.heroVehiclePos, normal = Vector3.new(0, 1, 0), direction = Vector3.new(1, 0, 0), speed = 8, effectiveMass = 900, radius = 5, magnitude = 22, material = "Metal", actorId = "Titan", targetId = hc.heroVehicleId, confirmed = true })
end)
btn("Car Heavy", 286, 322, 88, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnVehicleImpact({ eventId = "QA92_CH_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(), position = hc.heroVehiclePos, normal = Vector3.new(0, 1, 0), direction = Vector3.new(1, 0, 0), speed = 28, effectiveMass = 1980, radius = 9, magnitude = 160, material = "Metal", actorId = "Titan", targetId = hc.heroVehicleId, confirmed = true })
end)
btn("Step Wave", 378, 322, 90, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnFootContact({ eventId = "QA92_SW_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(), position = hc.heroWaterPos, normal = Vector3.new(0, 1, 0), direction = Vector3.new(0, 0, -1), speed = 14, effectiveMass = 1980, radius = 10, magnitude = 95, material = "Water", actorId = "Titan", confirmed = true })
end)
btn("Water Drop", 472, 322, 94, cAct, function()
	local hc = mgr.activeCorridor; if not hc then return end
	contract:OnActorEnterWater({ eventId = "QA92_WD_" .. tostring(math.floor(os.clock() * 1000)), timestamp = os.clock(), position = hc.heroWaterPos, normal = Vector3.new(0, 1, 0), direction = Vector3.new(0, -1, 0), speed = 42, effectiveMass = 2200, radius = 18, magnitude = 240, material = "Water", actorId = "Titan", confirmed = true })
end)

local t = 0
local hudTick = 0
local autoStage = 1
local stageElapsed = 0
local cam = workspace.CurrentCamera

local function refreshHud()
	if cam then panelScale.Scale = math.clamp(cam.ViewportSize.X / 984, 0.5, 1) end
	local fSum = frameSampler:getSummary()
	local tier = if mgr.governor then mgr.governor.tier else 3
	local sRoot = currentSceneRoot()
	local snap = QaRig.formatHudSnapshot({
		mapId = maps[mapIdx], buildHash = buildHash, preset = presets[preIdx], profile = profiles[proIdx],
		camLabel = activeShot.label, telemetry = mgr.pipeline:getTelemetry(sRoot),
		p50Ms = fSum.frameP50Ms, p95Ms = fSum.frameP95Ms, frameStats = fSum,
		memBeforeMB = memBeforeMB, memAfterMB = memAfterMB,
		modeTag = "QA_DEMO", envTier = tier,
	})
	lblHeader.Text = snap.headerLine .. statusBanner
	lblVerdict.Text = snap.verdictLine
	lblAssets.Text = snap.assetCountLine
	lblPerf.Text = snap.perfMemLine
	lblProbe.Text = if #autoSummaryLines > 0 then table.concat(autoSummaryLines, "\n") else "Running automated Times Square + Shanghai Bund spatial, frame-dt & scene MeshPart probe..."
	lblDistricts.Text = table.concat(snap.districtLines, "\n")
end

print("WORLD092_AUTOQA_REPORT_START | build=" .. buildHash .. " | probe=" .. tostring(Probe.VERSION))

RunService.RenderStepped:Connect(function(dt)
	local t0 = os.clock()
	local simDt = math.min(dt, 0.05) -- ONLY clamps animation/water physics step; dt itself is NEVER clamped for F01 measurement!
	t += simDt
	stageElapsed += dt
	hudTick += 1

	local anchorPos = QaRig.SHOULDER_MECH_ANCHOR[maps[mapIdx]] or Vector3.new(-14, 13.5, 18)
	mgr:stepActive(simDt, t, anchorPos)
	if water then water:step(simDt, { { actorId = "Titan", rigReady = true, height = 27, pose = { Pelvis = anchorPos, Foot_L = anchorPos - Vector3.new(2.4, 13, 0), Foot_R = anchorPos + Vector3.new(2.4, -13, 0) } } }) end
	dest:step(simDt)
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = activeShot.fov
		cam.CFrame = CFrame.lookAt(activeShot.eye, activeShot.target)
	end

	if hudTick % 10 == 0 then
		refreshHud()
	end

	-- F01: Record RAW UNCLAMPED inter-frame `dt` alongside separated Lua callback CPU time `(os.clock() - t0) * 1000`!
	local cbMs = (os.clock() - t0) * 1000.0
	frameSampler:recordFrame(dt, cbMs)

	-- Automated Item 4 sequence: NY Times Square (Sidewalk -> Shoulder -> Probe) -> SH Bund (Sidewalk -> Shoulder -> Probe)!
	if autoStage == 1 and stageElapsed >= 1.5 then
		activeShot = QaRig.getCameraForMap("NewYork", "ShoulderLocked")
		autoStage = 2; stageElapsed = 0
	elseif autoStage == 2 and stageElapsed >= 2.2 then
		local nyStats = frameSampler:finishMap()
		local sRoot = currentSceneRoot()
		local rep, line = Probe.measureCorridor({
			mapId = "NewYork", corridor = mgr.activeCorridor,
			telemetry = mgr.pipeline:getTelemetry(sRoot),
			pipeline = mgr.pipeline, sceneRoot = sRoot, frameStats = nyStats,
			p50Ms = nyStats.frameP50Ms, p95Ms = nyStats.frameP95Ms,
			memBeforeMB = memBeforeMB, memAfterMB = memAfterMB,
			runEnvironment = "STUDIO_PLAY_AUTOQA", buildHash = buildHash,
		})
		print(line); table.insert(autoSummaryLines, Probe.hudSummary(rep))
		mapIdx = 2; mountCurrent("SidewalkGround")
		refreshHud()
		autoStage = 3; stageElapsed = 0
	elseif autoStage == 3 and stageElapsed >= 1.5 then
		activeShot = QaRig.getCameraForMap("Shanghai", "ShoulderLocked")
		autoStage = 4; stageElapsed = 0
	elseif autoStage == 4 and stageElapsed >= 2.2 then
		local shStats = frameSampler:finishMap()
		local sRoot = currentSceneRoot()
		local rep, line = Probe.measureCorridor({
			mapId = "Shanghai", corridor = mgr.activeCorridor,
			telemetry = mgr.pipeline:getTelemetry(sRoot),
			pipeline = mgr.pipeline, sceneRoot = sRoot, frameStats = shStats,
			p50Ms = shStats.frameP50Ms, p95Ms = shStats.frameP95Ms,
			memBeforeMB = memBeforeMB, memAfterMB = memAfterMB,
			runEnvironment = "STUDIO_PLAY_AUTOQA", buildHash = buildHash,
		})
		print(line); table.insert(autoSummaryLines, Probe.hudSummary(rep))
		print("WORLD092_AUTOQA_REPORT_END | corridors=2(NewYork,Shanghai) | build=" .. buildHash)
		statusBanner = " | AUTO-QA COMPLETE (see Output)"
		refreshHud()
		autoStage = 5
	end
end)
]=]
qaScript.Parent = spsScripts

local outPath = "build/TitanSync_World092_AutoQA.rbxlx"
local xml = roblox.serializePlace(game, true)
fs.writeFile(outPath, xml)
print(string.format("WORLD092_AUTOQA_WRITTEN: %s (%d bytes, buildHash=%s, header=%s)", outPath, #xml, buildHash, string.sub(xml, 1, 20)))
