--!strict
-- TITAN SYNC Alpha 0.6.0 — Standalone QA Place Exporter: build/TitanSync_World060_QA.rbxlx
-- Run via Lune: lune run tools/w060_export_world060_qa
-- Embeds ALL 7 World060 Luau modules into StarterPlayerScripts/World060 + builds 4 multi-layer showcase districts
-- (Shanghai Pudong, Lower Manhattan New York, Ha Long Bay Karst, Industrial Container Port) with localized
-- damage buildings, street props, vehicles, civilian staging shelters & TS01 27-stud scale reference proxies.
-- Exports strict XML format via roblox.serializePlace(game, true).

local rb = require("@lune/roblox")
local fs = require("@lune/fs")

local game = rb.Instance.new("DataModel")
local workspace = rb.Instance.new("Workspace")
workspace.Name = "Workspace"
workspace.Parent = game

local lighting = rb.Instance.new("Lighting")
lighting.Name = "Lighting"
lighting.ClockTime = 20.5
lighting.Brightness = 1.65
lighting.FogEnd = 1200
lighting.FogColor = rb.Color3.fromRGB(24, 34, 48)
lighting.Parent = game

local starterPlayer = rb.Instance.new("StarterPlayer")
starterPlayer.Name = "StarterPlayer"
starterPlayer.Parent = game
local sps = rb.Instance.new("StarterPlayerScripts")
sps.Name = "StarterPlayerScripts"
sps.Parent = starterPlayer

local modFolder = rb.Instance.new("Folder")
modFolder.Name = "World060"
modFolder.Parent = sps

local modNames = {
	"LocalizedDestruction060",
	"StreetProps060",
	"VehicleCrush060",
	"SurfaceDamage060",
	"CivilianDirector060",
	"HollywoodVFX060",
	"WorldCombatAdapter060",
}
for _, name in ipairs(modNames) do
	local ms = rb.Instance.new("ModuleScript")
	ms.Name = name
	ms.Source = fs.readFile("src/client/" .. name .. ".luau")
	ms.Parent = modFolder
end

local function makePart(parent: any, name: string, size: any, cf: any, color: any, mat: any, trans: number?)
	local p = rb.Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.Transparency = trans or 0
	p.Parent = parent
	return p
end

local V3 = rb.Vector3.new
local CF = rb.CFrame.new
local C3 = rb.Color3.fromRGB
local Mat = rb.Enum.Material

local worldRoot = rb.Instance.new("Folder")
worldRoot.Name = "World060_4Maps_Showcase"
worldRoot.Parent = workspace

local totalParts = 0
local function addZoneBase(name: string, ox: number, oz: number, groundColor: any, hasWater: boolean)
	local zf = rb.Instance.new("Folder")
	zf.Name = name
	zf.Parent = worldRoot
	makePart(zf, "GroundDeck", V3(220, 2, 220), CF(ox, -1, oz), groundColor, Mat.Asphalt)
	totalParts += 1
	if hasWater then
		makePart(zf, "WaterPlane", V3(280, 1.5, 280), CF(ox, -2.1, oz), C3(18, 56, 78), Mat.Water, 0.25)
		totalParts += 1
	end
	-- TS01 27-stud scale reference Titan proxy
	makePart(zf, "TitanScaleProxy_27stud", V3(9, 27, 6), CF(ox, 13.5, oz), C3(76, 94, 118), Mat.Metal)
	makePart(zf, "TitanCoreVisor", V3(2.8, 2.2, 6.4), CF(ox, 20.5, oz), C3(255, 165, 62), Mat.Neon)
	totalParts += 2
	-- SpawnLocation for Studio inspection
	local sp = rb.Instance.new("SpawnLocation")
	sp.Name = name .. "_Spawn"
	sp.Anchored = true
	sp.Size = V3(10, 1, 10)
	sp.CFrame = CF(ox, 0.5, oz + 55)
	sp.Color = C3(40, 180, 255)
	sp.Parent = zf
	totalParts += 1
	return zf
end

-- 1. SHANGHAI PUDONG (Origin 0, 0)
local sh = addZoneBase("Zone01_Shanghai", 0, 0, C3(34, 38, 44), true)
for i = 1, 16 do
	local side = if i % 2 == 0 then 1 else -1
	local z = -70 + math.floor((i - 1) / 2) * 20
	local h = 38 + (i % 4) * 16
	makePart(sh, "SH_Tower_" .. i, V3(16, h, 16), CF(side * 34, h * 0.5, z), C3(38, 60, 86), Mat.Glass)
	makePart(sh, "SH_Podium_" .. i, V3(18, 6, 18), CF(side * 34, 3, z), C3(68, 74, 82), Mat.Concrete)
	makePart(sh, "SH_Lamp_" .. i, V3(0.5, 7, 0.5), CF(side * 16, 3.5, z), C3(54, 60, 68), Mat.Metal)
	totalParts += 3
end
-- Elevated Highway + Traffic Vehicles
makePart(sh, "SH_ElevatedHighway", V3(18, 2.4, 180), CF(0, 16, 0), C3(92, 96, 102), Mat.Concrete)
for i = 1, 12 do
	local col = if i % 3 == 0 then C3(212, 34, 30) elseif i % 3 == 1 then C3(244, 184, 24) else C3(36, 62, 118)
	makePart(sh, "SH_Vehicle_" .. i, V3(2.2, 1.8, 5.2), CF(((i % 3) - 1) * 6, 0.9, -60 + i * 10), col, Mat.Metal)
	totalParts += 1
end

-- 2. LOWER MANHATTAN NEW YORK (Origin 320, 0)
local ny = addZoneBase("Zone02_NewYork", 320, 0, C3(38, 40, 44), true)
for i = 1, 16 do
	local side = if i % 2 == 0 then 1 else -1
	local z = -70 + math.floor((i - 1) / 2) * 20
	local h = 44 + (i % 5) * 14
	local isBrick = i % 3 == 0
	makePart(ny, "NY_Block_" .. i, V3(16, h, 16), CF(320 + side * 32, h * 0.5, z), if isBrick then C3(132, 68, 52) else C3(56, 66, 78), if isBrick then Mat.Brick else Mat.Concrete)
	makePart(ny, "NY_WaterTower_" .. i, V3(3.2, 4.5, 3.2), CF(320 + side * 32, h + 2.25, z), C3(110, 82, 58), Mat.Wood)
	totalParts += 2
end
for i = 1, 10 do
	makePart(ny, "NY_Taxi_" .. i, V3(2.0, 1.5, 4.6), CF(320 + ((i % 2) * 2 - 1) * 5, 0.75, -50 + i * 11), C3(246, 192, 20), Mat.Metal)
	totalParts += 1
end

-- 3. HA LONG BAY KARST & PORT (Origin 0, 320)
local hl = addZoneBase("Zone03_HaLong", 0, 320, C3(76, 82, 74), true)
for i = 1, 12 do
	local ang = (i / 12) * math.pi * 2
	local r = 52 + (i % 3) * 24
	local h = 28 + (i % 4) * 14
	makePart(hl, "HL_KarstIslet_" .. i, V3(24, h, 20), CF(math.cos(ang) * r, h * 0.45, 320 + math.sin(ang) * r), C3(92, 98, 92), Mat.Rock)
	makePart(hl, "HL_FoliageCap_" .. i, V3(22, 4, 18), CF(math.cos(ang) * r, h * 0.92, 320 + math.sin(ang) * r), C3(38, 92, 44), Mat.Grass)
	totalParts += 2
end
for i = 1, 6 do
	makePart(hl, "HL_CruiseBoat_" .. i, V3(4.5, 3.2, 14), CF(-36 + i * 12, 0.4, 320 + 28), C3(230, 234, 238), Mat.SmoothPlastic)
	totalParts += 1
end

-- 4. INDUSTRIAL CONTAINER PORT (Origin 320, 320)
local cp = addZoneBase("Zone04_ContainerPort", 320, 320, C3(54, 58, 62), true)
local cColors = { C3(186, 46, 36), C3(32, 92, 152), C3(224, 148, 28), C3(44, 128, 72) }
for i = 1, 20 do
	local row = math.floor((i - 1) / 5)
	local col = (i - 1) % 5
	makePart(cp, "CP_Container_" .. i, V3(6, 3.2, 12), CF(280 + row * 18, 1.6 + (col % 2) * 3.2, 270 + col * 16), cColors[(i % 4) + 1], Mat.CorrodedMetal)
	totalParts += 1
end
for i = 1, 4 do
	makePart(cp, "CP_STS_GantryCrane_" .. i, V3(12, 34, 8), CF(372, 17, 260 + i * 28), C3(212, 54, 34), Mat.Metal)
	makePart(cp, "CP_GantryBoom_" .. i, V3(34, 2.5, 4), CF(384, 30, 260 + i * 28), C3(212, 54, 34), Mat.Metal)
	totalParts += 2
end

-- Client runner script verifying live module bootstrap inside Studio Play
local boot = rb.Instance.new("LocalScript")
boot.Name = "World060_QA_Bootstrap"
boot.Source = [[
local WorldCombatAdapter060 = require(script.Parent.World060.WorldCombatAdapter060)
local adapter = WorldCombatAdapter060.new({
	parent = workspace,
	mapName = "Shanghai",
	quality = "Balanced",
	weather = "HeavyRain",
	waterLevel = 0,
})
adapter.vfx:registerDistrict("SH_CORE", { X = 0, Y = 0, Z = 0 }, 120, 24)
adapter.civilians:buildDefaultCityGrid(4, 5, 36)
adapter.civilians:spawnPopulation(60)
print("[World060 QA] Bootstrapped 4-Map Showcase & WorldCombatAdapter060 v" .. WorldCombatAdapter060.CONTRACT_VERSION)
]]
boot.Parent = sps

local xml = rb.serializePlace(game, true)
fs.writeFile("build/TitanSync_World060_QA.rbxlx", xml)
print(string.format("EXPORT_OK: build/TitanSync_World060_QA.rbxlx (%d bytes, %d parts, 7 modules, XML header=%s)",
	#xml, totalParts, tostring(string.sub(xml, 1, 18))))
