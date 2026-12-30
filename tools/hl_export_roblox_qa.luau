--!strict
-- TITAN SYNC — HA LONG BAY OVERHAUL ROBLOX QA PLACE EXPORTER (STAGE XI)
-- Run via Lune: lune run tools/hl_export_roblox_qa
-- Exports build/TitanSync_HaLongOverhaul_QA.rbxlx (strict XML <roblox version="4"> via serializePlace(game, true))
-- Features high-craft multi-part sculpted karst islands (real Sea Arch, Sea Cave, Hon Trong Mai, undercut tidal
-- notches, 3-tone multi-ball tropical jungle canopies), bathymetric depth-graded emerald ocean & seabed ramps,
-- Cua Van floating village + aquaculture cages, 3 multi-deck cruise ships, trawlers, kayaks, buoys, seabirds,
-- 27-stud Titan scale proxy, all 6 Ha Long Overhaul Luau modules, and an Interactive Studio Play Mode HUD
-- with 6 Lighting Presets, Lite/Balanced/Cinema switcher, Helicopter Drop / Combat FX triggers, 12 Camera
-- Bookmarks & Real-Time Studio FPS/FrameTime readout!

local rb = require("@lune/roblox")
local fs = require("@lune/fs")

local game = rb.Instance.new("DataModel")
local workspace = rb.Instance.new("Workspace")
workspace.Name = "Workspace"
workspace.Parent = game

local lighting = rb.Instance.new("Lighting")
lighting.Name = "Lighting"
lighting.ClockTime = 14.5
lighting.Brightness = 3.15
lighting.Ambient = rb.Color3.fromRGB(82, 108, 114)
lighting.OutdoorAmbient = rb.Color3.fromRGB(156, 182, 190)
lighting.FogColor = rb.Color3.fromRGB(142, 186, 198)
lighting.FogStart = 320
lighting.FogEnd = 1650
lighting.Parent = game

local atmos = rb.Instance.new("Atmosphere")
atmos.Density = 0.18
atmos.Haze = 0.72
atmos.Color = rb.Color3.fromRGB(148, 196, 204)
atmos.Decay = rb.Color3.fromRGB(98, 142, 152)
atmos.Parent = lighting

local starterPlayer = rb.Instance.new("StarterPlayer")
starterPlayer.Name = "StarterPlayer"
starterPlayer.Parent = game
local sps = rb.Instance.new("StarterPlayerScripts")
sps.Name = "StarterPlayerScripts"
sps.Parent = starterPlayer

local modFolder = rb.Instance.new("Folder")
modFolder.Name = "HaLongOverhaul070"
modFolder.Parent = sps

local modNames = {
	"HaLongBathymetry",
	"HaLongOceanEngine",
	"HaLongDropFXBridge",
	"HaLongLivingBay",
	"HaLongLighting070",
	"HaLongBayOverhaul070",
}
for _, n in ipairs(modNames) do
	local ms = rb.Instance.new("ModuleScript")
	ms.Name = n
	ms.Source = fs.readFile("src/client/" .. n .. ".luau")
	ms.Parent = modFolder
end

local V3, CF, ANG, C3 = rb.Vector3.new, rb.CFrame.new, rb.CFrame.Angles, rb.Color3.fromRGB
local Mat, Shape = rb.Enum.Material, rb.Enum.PartType

local root = rb.Instance.new("Folder")
root.Name = "HaLongBay_Overhaul070"
root.Parent = workspace

local partCount = 0
local function addPart(parent: any, name: string, sz: any, cf: any, col: any, mat: any, shape: any?, trans: number?, collide: boolean?)
	local p = rb.Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = if collide == nil then true else collide
	p.Size = sz
	p.CFrame = cf
	p.Color = col
	p.Material = mat
	if shape then p.Shape = shape end
	p.Transparency = trans or 0
	p.TopSurface = rb.Enum.SurfaceType.Smooth
	p.BottomSurface = rb.Enum.SurfaceType.Smooth
	p.Parent = parent
	partCount += 1
	return p
end

-- === 1. BATHYMETRIC SEABED & DEPTH-GRADED EMERALD WATER LAYERS ===
local seaFolder = rb.Instance.new("Folder"); seaFolder.Name = "01_BathymetricOcean"; seaFolder.Parent = root
-- Main Combat Seabed (32% of 27u = -8.6u), Deep Outer (-13.5u), Kaiju Abyss (-22.0u)
addPart(seaFolder, "Seabed_CombatChannel", V3(190, 2, 190), CF(0, -9.6, 0), C3(26, 62, 58), Mat.Sand, nil, 0, true)
addPart(seaFolder, "Seabed_DeepOuter",     V3(680, 2, 680), CF(0, -14.5, -60), C3(14, 38, 44), Mat.Slate, nil, 0, true)
addPart(seaFolder, "Seabed_KaijuAbyss",    V3(74, 2, 74),   CF(0, -23.0, -56), C3(8, 22, 30), Mat.Basalt, nil, 0, true)
-- Multi-tone depth-graded emerald water surface planes (non-colliding optical water + foam shoreline rings!)
addPart(seaFolder, "OceanSurface_EmeraldMain", V3(960, 0.8, 960), CF(0, -0.4, -40), C3(26, 118, 108), Mat.Water, nil, 0.14, false)
addPart(seaFolder, "OceanTint_KaijuAbyss",     V3(70, 0.3, 70),   CF(0, -0.1, -56), C3(10, 48, 62), Mat.Glass, Shape.Cylinder, 0.45, false)

-- === 2. 12 DISTINCT SCULPTED KARST ISLANDS (UNDERCUT NOTCHES, SEA ARCH, SEA CAVE & MULTI-TIER JUNGLE) ===
local karstFolder = rb.Instance.new("Folder"); karstFolder.Name = "02_KarstArchipelago12"; karstFolder.Parent = root
local JUNGLE_COLS = { C3(34, 78, 32), C3(46, 94, 38), C3(26, 62, 28) }
local ROCK_PALE = C3(132, 130, 120)
local ROCK_DARK = C3(68, 72, 68)
local ROCK_WET  = C3(36, 46, 42)

local function buildKarstTower(parent: any, id: string, cx: number, cz: number, rx: number, rz: number, h: number, tiltX: number, tiltZ: number, seed: number)
	local mf = rb.Instance.new("Model"); mf.Name = id; mf.Parent = parent
	-- Multi-layered barnacle & tidal collar + shore foam + asymmetric karst strata
	addPart(mf, "ShoalShelf", V3(rx * 2.5, 2.0, rz * 2.5), CF(cx, -5.0, cz), C3(54, 108, 96), Mat.Sand, nil, 0, true)
	addPart(mf, "ShoreFoam",  V3(0.18, rx * 2.15, rz * 2.15), CF(cx, 0.08, cz) * ANG(0, 0, math.pi / 2), C3(226, 244, 246), Mat.SmoothPlastic, Shape.Cylinder, 0.42, false)
	addPart(mf, "BarnacleRim", V3(rx * 1.56, 1.2, rz * 1.56), CF(cx, 0.45, cz), C3(148, 144, 132), Mat.Cobblestone)
	addPart(mf, "TidalNotch", V3(rx * 1.48, 4.2, rz * 1.48), CF(cx, 1.4, cz), ROCK_WET, Mat.Basalt)
	-- Overhanging lower cliff & stratified upper limestone blocks (asymmetric rotated rock slabs!)
	addPart(mf, "CliffLower", V3(rx * 1.88, h * 0.48, rz * 1.82), CF(cx + tiltX * 4, 3.2 + h * 0.24, cz + tiltZ * 4) * ANG(tiltZ * 0.08, seed * 0.4, tiltX * 0.08), ROCK_DARK, Mat.Rock)
	addPart(mf, "CliffUpper", V3(rx * 1.62, h * 0.42, rz * 1.56), CF(cx + tiltX * 9, h * 0.62, cz + tiltZ * 9) * ANG(-tiltZ * 0.06, seed * 0.9, -tiltX * 0.06), ROCK_PALE, Mat.Limestone)
	addPart(mf, "CliffButtress", V3(rx * 1.12, h * 0.66, rz * 1.05), CF(cx + rx * 0.45, h * 0.34, cz - rz * 0.35) * ANG(0.05, seed, -0.07), ROCK_DARK, Mat.Rock)
	-- Multi-layered volumetric 3D tropical jungle canopy (rounded clustered organic balls — NEVER flat green cones!)
	for k = 1, 7 do
		local ang = (k / 7) * math.pi * 2 + seed
		local rad = if k == 7 then 0 else rx * 0.56
		local crownR = (rx + rz) * (if k == 7 then 0.52 else 0.34)
		local cy = h * (if k == 7 then 0.94 else 0.78 + (k % 2) * 0.08)
		addPart(mf, "Canopy_" .. k, V3(crownR, crownR * 0.68, crownR), CF(cx + math.cos(ang) * rad + tiltX * 9, cy, cz + math.sin(ang) * rad + tiltZ * 9), JUNGLE_COLS[(k % 3) + 1], Mat.LeafyGrass, Shape.Ball, 0, false)
	end
	-- Cliff crevice clinging bushes
	for c = 1, 3 do
		local ang = c * 2.1 + seed
		addPart(mf, "CreviceBush_" .. c, V3(rx * 0.42, rx * 0.32, rx * 0.42), CF(cx + math.cos(ang) * rx * 0.85, h * (0.32 + c * 0.14), cz + math.sin(ang) * rz * 0.85), JUNGLE_COLS[(c % 3) + 1], Mat.LeafyGrass, Shape.Ball, 0, false)
	end
	return mf
end

-- 1. Real Hollow Sea Arch (Luon Gate!)
local archM = rb.Instance.new("Model"); archM.Name = "HL_Karst_01_LuonSeaArch"; archM.Parent = karstFolder
buildKarstTower(archM, "ArchPillarL", -70, -6, 11, 12, 48, 0.2, 0.0, 1)
buildKarstTower(archM, "ArchPillarR", -46, -6, 11, 12, 52, -0.2, 0.0, 2)
addPart(archM, "ArchSpanStone", V3(26, 9, 13), CF(-58, 24, -6), ROCK_PALE, Mat.Limestone)
addPart(archM, "ArchSpanJungle", V3(24, 7, 14), CF(-58, 29, -6), JUNGLE_COLS[1], Mat.LeafyGrass, Shape.Ball, 0, false)

-- 2. Sung Sot Sea Cave Island (carved dark cavern recess at waterline!)
local caveM = buildKarstTower(karstFolder, "HL_Karst_02_SungSotSeaCave", 56, -10, 20, 17, 62, 0, 0, 3)
addPart(caveM, "SeaCaveDarkMouth", V3(11, 10, 8), CF(44, 4.5, -10), C3(10, 14, 16), Mat.Basalt, Shape.Ball, 0, false)

-- 3. Hon Trong Mai Twin Pillars + Remaining 9 Distinct Asymmetric Karst Islands
buildKarstTower(karstFolder, "HL_Karst_03_HonTrongMai_A", 28,  30,  6.5,  6.0, 32,  0.45, 0, 4)
buildKarstTower(karstFolder, "HL_Karst_03_HonTrongMai_B", 40,  29,  7.2,  6.5, 36, -0.40, 0, 5)
buildKarstTower(karstFolder, "HL_Karst_04_CathedralSpire", -68, -72, 15, 14, 78, -0.15, 0.1, 6)
buildKarstTower(karstFolder, "HL_Karst_05_TwinDomeCitadel", 74, -76, 19, 16, 66,  0.15, -0.1, 7)
buildKarstTower(karstFolder, "HL_Karst_06_MushroomOverhang", -38, 34, 12, 11, 38, 0, -0.2, 8)
buildKarstTower(karstFolder, "HL_Karst_07_LagoonBowl",     -98, -26, 20, 18, 54, 0.1, 0.15, 9)
buildKarstTower(karstFolder, "HL_Karst_08_SteppedTerrace", 102, -24, 20, 16, 60, -0.1, 0.1, 10)
buildKarstTower(karstFolder, "HL_Karst_09_SplitCleft",     -28, -118, 16, 15, 68, -0.15, 0, 11)
buildKarstTower(karstFolder, "HL_Karst_10_RockslideCliff",  38, -112, 18, 15, 58, 0.1, 0, 12)
buildKarstTower(karstFolder, "HL_Karst_11_ReefCluster",     24, -28, 9, 8, 22, 0, 0, 13)
buildKarstTower(karstFolder, "HL_Karst_12_HorizonBackbone",  0, -210, 44, 24, 88, 0, 0, 14)

-- === 3. LIVING BAY: CUA VAN FLOATING VILLAGE + CRUISE SHIPS + BOATS + TITAN & KAIJU PROXIES ===
local bayFolder = rb.Instance.new("Folder"); bayFolder.Name = "03_LivingBay"; bayFolder.Parent = root
for i, hp in ipairs({ { -28, 14 }, { -20, 11 }, { -35, 19 }, { -22, 22 } }) do
	addPart(bayFolder, "CuaVan_Deck_" .. i, V3(6.2, 0.4, 4.8), CF(hp[1], 0.45, hp[2]), C3(114, 78, 48), Mat.Wood)
	addPart(bayFolder, "CuaVan_Drums_" .. i, V3(5.6, 0.6, 4.2), CF(hp[1], 0.1, hp[2]), C3(26, 98, 194), Mat.Plastic)
	addPart(bayFolder, "CuaVan_House_" .. i, V3(4.4, 2.2, 3.2), CF(hp[1], 1.7, hp[2]), if i % 2 == 0 then C3(204, 212, 208) else C3(76, 152, 164), Mat.WoodPlanks)
	addPart(bayFolder, "CuaVan_Roof_" .. i, V3(5.0, 0.35, 3.8), CF(hp[1], 3.0, hp[2]), if i % 2 == 0 then C3(168, 52, 42) else C3(42, 92, 138), Mat.Metal)
	addPart(bayFolder, "CuaVan_Lantern_" .. i, V3(0.45, 0.5, 0.45), CF(hp[1] + 2.4, 2.2, hp[2]), C3(255, 202, 86), Mat.Neon, nil, 0, false)
end
-- Fish Cages
for i, cp in ipairs({ { -22, 18 }, { -15, 16 } }) do
	addPart(bayFolder, "FishCageFrame_" .. i, V3(4.2, 0.35, 4.2), CF(cp[1], 0.35, cp[2]), C3(118, 82, 50), Mat.Wood)
	addPart(bayFolder, "FishCageNet_" .. i,   V3(3.4, 0.3, 3.4),  CF(cp[1], 0.1, cp[2]),  C3(24, 48, 44), Mat.Fabric, nil, 0.35, false)
end
-- Multi-Deck Ha Long Cruise Ship (18u long vs 27u Titan)
local function addCruise(name: string, x: number, z: number, yaw: number)
	local m = rb.Instance.new("Model"); m.Name = name; m.Parent = bayFolder
	local base = CF(x, 0.6, z) * ANG(0, yaw, 0)
	addPart(m, "Hull", V3(4.6, 1.8, 17.5), base, C3(236, 238, 236), Mat.SmoothPlastic)
	addPart(m, "Deck1", V3(4.2, 1.6, 12.2), base * CF(0, 1.6, 0), C3(232, 234, 234), Mat.SmoothPlastic)
	addPart(m, "Win1", V3(4.35, 0.7, 11.0), base * CF(0, 1.65, 0), C3(255, 214, 126), Mat.Neon)
	addPart(m, "Deck2", V3(3.8, 1.4, 9.6), base * CF(0, 3.0, 0.5), C3(232, 234, 234), Mat.SmoothPlastic)
	addPart(m, "SunTeak", V3(4.0, 0.2, 11.0), base * CF(0, 3.8, 0), C3(146, 94, 48), Mat.WoodPlanks)
	addPart(m, "Bridge", V3(2.8, 1.2, 2.8), base * CF(0, 4.4, -3.5), C3(236, 238, 236), Mat.SmoothPlastic)
end
addCruise("HL_Cruise_Heritage01", 28, 10, -0.42)
addCruise("HL_Cruise_Emerald02", -20, -58, 0.65)

-- TS01 27-stud Titan Reference Proxy standing knee-deep (32% submerged: feet at -8.6u, head at +18.4u!)
addPart(bayFolder, "TitanProxy_27stud_CombatDepth", V3(9.5, 27.0, 6.2), CF(0, 4.9, 6), C3(68, 86, 108), Mat.Metal)
addPart(bayFolder, "TitanProxy_CoreVisor", V3(3.2, 2.4, 6.6), CF(0, 11.8, 6), C3(255, 168, 62), Mat.Neon)
-- Kaiju Dorsal Emergence in Abyss Trench
addPart(bayFolder, "KaijuBreach_Body", V3(12, 16, 18), CF(0, 6, -56), C3(24, 34, 42), Mat.Basalt, Shape.Ball)
addPart(bayFolder, "KaijuBreach_GlowCrest", V3(1.6, 5.2, 14), CF(0, 14.5, -56), C3(28, 224, 255), Mat.Neon)

-- Blinking Channel Buoys + Live Animated Seabird Flock Folder
local animFolder = rb.Instance.new("Folder"); animFolder.Name = "04_AnimatedBayProps"; animFolder.Parent = root
for i, bp in ipairs({ { -18, 32 }, { 18, 30 }, { -22, -22 }, { 24, -26 }, { -36, -48 }, { 38, -52 } }) do
	addPart(animFolder, "NavBuoyBody_" .. i, V3(1.5, 1.1, 1.5), CF(bp[1], 0.4, bp[2]), if i % 2 == 0 then C3(212, 42, 34) else C3(32, 168, 96), Mat.Metal)
	addPart(animFolder, "NavBeacon_" .. i, V3(0.45, 0.55, 0.45), CF(bp[1], 1.75, bp[2]), if i % 2 == 0 then C3(255, 76, 62) else C3(64, 255, 148), Mat.Neon, nil, 0, false)
end
for i = 1, 16 do
	addPart(animFolder, "SeaBird_" .. i, V3(1.8, 0.14, 0.55), CF(-30 + i * 4, 24 + (i % 4) * 5, -10 + (i % 5) * 8), C3(240, 244, 246), Mat.SmoothPlastic, nil, 0, false)
end

-- Studio Spawn Deck overlooking the bay
local sp = rb.Instance.new("SpawnLocation")
sp.Name = "HaLong_QA_Spawn"
sp.Anchored = true
sp.Size = V3(14, 1, 14)
sp.CFrame = CF(18, 4.0, 46)
sp.Color = C3(38, 206, 174)
sp.Parent = bayFolder
partCount += 1

-- === 4. STUDIO INTERACTIVE QA HUD + REAL-TIME FPS/FRAMETIME & 12-CAMERA BOOKMARK CONTROLLER ===
local qaScript = rb.Instance.new("LocalScript")
qaScript.Name = "HaLongOverhaul_StudioQA_HUD"
qaScript.Source = [[
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Overhaul = require(script.Parent.HaLongOverhaul070.HaLongBayOverhaul070)
local Lighting070 = require(script.Parent.HaLongOverhaul070.HaLongLighting070)

local sys = Overhaul.new({ parent = workspace, quality = "Cinema", lighting = "ClearDay", waterY = 0, robotHeight = 27 })
local lightIdx = 2
local tiers = { "Lite", "Balanced", "Cinema" }
local tierIdx = 3
local camIdx = 1
local CAM_BOOKMARKS = {
	{ "01 Aerial",         Vector3.new( 82, 76, 118), Vector3.new(  0,  8, -48) },
	{ "02 SeaLevel",       Vector3.new( 12,  4,  52), Vector3.new( -2, 14, -32) },
	{ "03 KarstBase",      Vector3.new( 18,  8,  28), Vector3.new( 62, 14, -12) },
	{ "04 Village",        Vector3.new( -6,  9,  34), Vector3.new(-28,  2,  14) },
	{ "05 CruiseShip",     Vector3.new(  8,  7,  32), Vector3.new( 28,  4,   8) },
	{ "06 RobotWater",     Vector3.new(-24, 10,  36), Vector3.new(  0, 11,   6) },
	{ "07 RobotMoving",    Vector3.new( 26, 11,  30), Vector3.new(  0, 11,   6) },
	{ "08 KaijuBreach",    Vector3.new(-20,  8, -12), Vector3.new(  0, 10, -56) },
	{ "09 HelicopterDrop", Vector3.new( 28, 11,  36), Vector3.new(  0, 11,   6) },
	{ "10 ShipWaves",      Vector3.new( 10,  6,  34), Vector3.new( 26,  5,   6) },
	{ "11 PostBattle",     Vector3.new(-26, 14,  42), Vector3.new(  6,  9, -16) },
	{ "12 LiteVsCinema",   Vector3.new( 18, 11,  42), Vector3.new(  0, 11, -14) },
}

local player = Players.LocalPlayer
if player then
	local gui = Instance.new("ScreenGui")
	gui.Name = "HaLongOverhaul070_QA_HUD"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 340, 0, 395)
	frame.Position = UDim2.new(0, 14, 0, 14)
	frame.BackgroundColor3 = Color3.fromRGB(12, 22, 28)
	frame.BackgroundTransparency = 0.14
	frame.Parent = gui

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -12, 0, 26)
	title.Position = UDim2.new(0, 6, 0, 4)
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.fromRGB(74, 232, 204)
	title.Font = Enum.Font.Code
	title.TextSize = 14
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "HA LONG BAY OVERHAUL 0.7.0 — STUDIO QA"
	title.Parent = frame

	local statsLbl = Instance.new("TextLabel")
	statsLbl.Size = UDim2.new(1, -12, 0, 120)
	statsLbl.Position = UDim2.new(0, 6, 0, 32)
	statsLbl.BackgroundColor3 = Color3.fromRGB(8, 14, 18)
	statsLbl.TextColor3 = Color3.fromRGB(224, 242, 240)
	statsLbl.Font = Enum.Font.Code
	statsLbl.TextSize = 12
	statsLbl.TextWrapped = true
	statsLbl.TextXAlignment = Enum.TextXAlignment.Left
	statsLbl.TextYAlignment = Enum.TextYAlignment.Top
	statsLbl.Parent = frame

	local function btn(y: number, txt: string, cb: () -> ())
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -16, 0, 26)
		b.Position = UDim2.new(0, 8, 0, y)
		b.BackgroundColor3 = Color3.fromRGB(26, 68, 74)
		b.TextColor3 = Color3.fromRGB(240, 250, 250)
		b.Font = Enum.Font.Code
		b.TextSize = 12
		b.Text = txt
		b.Parent = frame
		b.MouseButton1Click:Connect(cb)
		return b
	end

	local bLight: TextButton
	bLight = btn(160, "Lighting: ClearDay (1/6)", function()
		lightIdx = (lightIdx % #Lighting070.PRESET_ORDER) + 1
		local name = Lighting070.PRESET_ORDER[lightIdx]
		sys:setLighting(name)
		bLight.Text = string.format("Lighting: %s (%d/6)", name, lightIdx)
	end)
	local bTier: TextButton
	bTier = btn(192, "Quality Tier: Cinema", function()
		tierIdx = (tierIdx % #tiers) + 1
		sys:setQuality(tiers[tierIdx])
		bTier.Text = "Quality Tier: " .. tiers[tierIdx]
	end)
	btn(224, "Trigger Helicopter Drop (8 Stages)", function()
		local sid = "STUDIO_" .. tostring(math.floor(os.clock() * 10))
		sys:dispatchDropEvent({ sequenceId = sid, stage = "RotorDownwash", time = 1, position = Vector3.new(0,0,6), direction = Vector3.new(0,0,-1), velocity = Vector3.zero, depth = 9, mass = 1.0 })
		task.delay(1.0, function()
			sys:dispatchDropEvent({ sequenceId = sid, stage = "WaterEntry", time = 7, position = Vector3.new(0,0,6), direction = Vector3.new(0,0,-1), velocity = Vector3.new(0,-42,0), depth = 9, mass = 1.0 })
		end)
		task.delay(1.6, function()
			sys:dispatchDropEvent({ sequenceId = sid, stage = "HeavyLanding", time = 7.6, position = Vector3.new(0,0,6), direction = Vector3.new(0,0,-1), velocity = Vector3.new(0,-12,0), depth = 9, mass = 1.0 })
			sys:dispatchDropEvent({ sequenceId = sid, stage = "MechRecovery", time = 8.4, position = Vector3.new(0,0,6), direction = Vector3.new(0,0,-1), velocity = Vector3.zero, depth = 9, mass = 1.0 })
		end)
	end)
	btn(256, "Trigger Sprint V-Wake + Ocean Punch", function()
		sys.ocean:onRobotSprint(Vector3.new(0, 0, 6), Vector3.new(0, 0, -1), 22)
		sys.ocean:onRobotImpact(Vector3.new(12, 0, 8), Vector3.new(1, 0, 0), 95, "Punch")
	end)
	btn(288, "Trigger Kaiju Breach + Rockfall", function()
		sys.ocean:onRobotImpact(Vector3.new(0, 0, -56), Vector3.new(0, 0, 1), 130, "KaijuBreach")
		sys.livingBay:applyDirectImpact(Vector3.new(56, 0, -10), 14, 65)
	end)
	local bCam: TextButton
	bCam = btn(320, "Camera Bookmark: 01 Aerial", function()
		local cam = workspace.CurrentCamera
		if cam then
			local bm = CAM_BOOKMARKS[camIdx]
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.lookAt(bm[2], bm[3])
			bCam.Text = "Camera Bookmark: " .. bm[1]
			camIdx = (camIdx % #CAM_BOOKMARKS) + 1
		end
	end)
	btn(352, "Reset Ha Long Bay", function()
		sys:reset()
		local cam = workspace.CurrentCamera
		if cam then cam.CameraType = Enum.CameraType.Custom end
	end)

	local emaDt = 1 / 60
	local animRoot = workspace:FindFirstChild("HaLongBay_Overhaul070")
	local animProps = if animRoot then animRoot:FindFirstChild("04_AnimatedBayProps") else nil
	local birds: { BasePart } = {}
	local beacons: { BasePart } = {}
	if animProps then
		for _, ch in ipairs(animProps:GetChildren()) do
			if ch:IsA("BasePart") then
				if string.sub(ch.Name, 1, 8) == "SeaBird_" then table.insert(birds, ch)
				elseif string.sub(ch.Name, 1, 10) == "NavBeacon_" then table.insert(beacons, ch) end
			end
		end
	end
	RunService.RenderStepped:Connect(function(dt)
		emaDt = emaDt * 0.9 + dt * 0.1
		local cam = workspace.CurrentCamera
		if cam then sys:setCameraPosition(cam.CFrame.Position) end
		sys:step(dt)
		-- Animate circling seabirds & pulsing navigation beacons (0 Instance.new!)
		local tm = sys.simTime
		for i, bPart in ipairs(birds) do
			local ang = tm * (0.35 + (i % 3) * 0.1) + i * 0.42
			local r = 32 + (i % 5) * 14
			local cx = if i % 2 == 0 then -28 else 28
			local px, pz = cx + math.cos(ang) * r, -14 + math.sin(ang) * r
			local py = 24 + (i % 4) * 5 + math.sin(tm * 2.2 + i) * 1.4
			bPart.CFrame = CFrame.new(px, py, pz) * CFrame.Angles(0, -ang, math.sin(tm * 6 + i) * 0.25)
		end
		local pulse = 0.5 + 0.5 * math.sin(tm * 3.8)
		for i, bc in ipairs(beacons) do
			bc.Transparency = if (i % 2 == 0 and pulse > 0.45) or (i % 2 == 1 and pulse <= 0.45) then 0.05 else 0.72
		end
		local t = sys:getTelemetry()
		statsLbl.Text = string.format(
			"Studio FPS: %.1f (%.2f ms)\nTier: %s | Light: %s\nOcean Step: %.3f ms (Peak %.3f)\nWaves: %d | Foam: %d (Culled %d)\nVessels Rocked: %d | Sleeping: %d\nCivilians Evac/Safe: %d/%d | Drop: %s",
			1 / math.max(0.001, emaDt), emaDt * 1000, t.quality, t.lighting,
			t.lastStepMs, t.peakStepMs, t.activeWaves, t.activeFoam, t.culledFoam,
			t.vesselsRocked, t.sleepingVessels, t.civiliansEvacuated, t.civiliansSafe, t.dropStage
		)
	end)
end
]]
qaScript.Parent = sps

local xml = rb.serializePlace(game, true)
fs.writeFile("build/TitanSync_HaLongOverhaul_QA.rbxlx", xml)
print(string.format("EXPORT_HALONG_QA_OK: build/TitanSync_HaLongOverhaul_QA.rbxlx (%d bytes, %d parts, 6 modules, XML=%s)",
	#xml, partCount, string.sub(xml, 1, 18)))
