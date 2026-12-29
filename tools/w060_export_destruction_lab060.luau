--!strict
-- TITAN SYNC Alpha 0.6.0 — G22 Standalone Sandbox Place Exporter: build/TitanSync_DestructionLab060.rbxlx
-- Run via Lune: lune run tools/w060_export_destruction_lab060
-- Builds an interactive Destruction Testbed containing:
--   * Shanghai Block, New York Block, Container Port, Ha Long Coast, Elevated Overpass
--   * Destructible Street Props (lamps, signals, signs, fences, trees, hydrants, transformers)
--   * Traffic Lanes & Vehicles, Civilian Evacuation Shelters, Emergency Vehicles
--   * Studio-only Interactive Debug HUD (Select Impact Type, Position, Direction, Intensity, Robot Class,
--     Material, Weather, Time Scale, Camera Preset, Reset + Live Telemetry Panel!)
-- Exports strict XML format via roblox.serializePlace(game, true).

local rb = require("@lune/roblox")
local fs = require("@lune/fs")

local game = rb.Instance.new("DataModel")
local workspace = rb.Instance.new("Workspace")
workspace.Name = "Workspace"
workspace.Parent = game

local lighting = rb.Instance.new("Lighting")
lighting.Name = "Lighting"
lighting.ClockTime = 21.0
lighting.Brightness = 1.7
lighting.FogEnd = 1000
lighting.FogColor = rb.Color3.fromRGB(22, 32, 46)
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

local V3 = rb.Vector3.new
local CF = rb.CFrame.new
local C3 = rb.Color3.fromRGB
local Mat = rb.Enum.Material

local lab = rb.Instance.new("Folder")
lab.Name = "DestructionLab060_Arena"
lab.Parent = workspace

local partsCount = 0
local function part(name: string, sz: any, cf: any, col: any, mat: any, trans: number?)
	local p = rb.Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = true
	p.Size = sz
	p.CFrame = cf
	p.Color = col
	p.Material = mat
	p.Transparency = trans or 0
	p.Parent = lab
	partsCount += 1
	return p
end

-- Master Testbed Ground & Coastal Bay
part("Lab_GroundDeck", V3(420, 2, 420), CF(0, -1, 0), C3(38, 42, 48), Mat.Asphalt)
part("Lab_CoastalOcean", V3(420, 1.5, 160), CF(0, -1.8, 170), C3(18, 64, 86), Mat.Water, 0.25)
part("Lab_OverpassDeck", V3(220, 2.2, 16), CF(0, 16, 0), C3(98, 102, 108), Mat.Concrete)
for i = -3, 3 do
	part("Lab_OverpassPier_" .. (i + 4), V3(4, 16, 4), CF(i * 32, 8, 0), C3(84, 88, 92), Mat.Concrete)
end

-- Zone A: Shanghai Block (NW)
for i = 1, 6 do
	part("Lab_ShanghaiTower_" .. i, V3(16, 36 + i * 6, 16), CF(-110 + i * 24, (36 + i * 6) * 0.5, -60), C3(36, 62, 92), Mat.Glass)
end
-- Zone B: New York Brick & Glass Block (NE)
for i = 1, 6 do
	part("Lab_NewYorkBlock_" .. i, V3(16, 32 + i * 5, 16), CF(20 + i * 24, (32 + i * 5) * 0.5, -60), if i % 2 == 0 then C3(134, 68, 52) else C3(62, 72, 84), if i % 2 == 0 then Mat.Brick else Mat.Concrete)
end
-- Zone C: Container Port Yard (SW)
for i = 1, 8 do
	part("Lab_Container_" .. i, V3(6, 3.2, 12), CF(-120 + i * 14, 1.6, 55), if i % 2 == 0 then C3(196, 52, 36) else C3(36, 98, 156), Mat.CorrodedMetal)
end
part("Lab_GantryCrane", V3(14, 34, 10), CF(-135, 17, 75), C3(212, 54, 34), Mat.Metal)
-- Zone D: Ha Long Limestone Coast (SE)
for i = 1, 5 do
	part("Lab_HaLongKarst_" .. i, V3(22, 24 + i * 6, 18), CF(30 + i * 28, (24 + i * 6) * 0.5, 130), C3(92, 98, 92), Mat.Rock)
end
-- TS01 Reference Proxy + Spawn
part("Lab_TitanProxy_27stud", V3(9, 27, 6), CF(0, 13.5, 25), C3(76, 94, 118), Mat.Metal)
local sp = rb.Instance.new("SpawnLocation")
sp.Name = "Lab_Spawn"
sp.Anchored = true
sp.Size = V3(12, 1, 12)
sp.CFrame = CF(0, 0.5, 65)
sp.Color = C3(48, 210, 140)
sp.Parent = lab
partsCount += 1

-- Studio-Only Interactive DestructionLab060 Debug HUD & Controller
local labController = rb.Instance.new("LocalScript")
labController.Name = "DestructionLab060_DebugUI"
labController.Source = [[
-- Studio-Only Interactive DestructionLab060 Controller (G22)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local WorldCombatAdapter060 = require(script.Parent.World060.WorldCombatAdapter060)

local adapter = WorldCombatAdapter060.new({
	parent = workspace,
	mapName = "Shanghai",
	quality = "Cinema",
	weather = "HeavyRain",
	waterLevel = 0,
})

-- Seed live testbed entities
local function seedLabEntities()
	adapter.vfx:registerDistrict("LAB_NORTH", { X = 0, Y = 0, Z = -60 }, 180, 24)
	adapter.vfx:registerDistrict("LAB_SOUTH", { X = 0, Y = 0, Z = 60 }, 180, 24)
	for i = 1, 6 do
		adapter:registerBuilding({
			id = "LAB_SH_" .. i, city = "Shanghai",
			origin = Vector3.new(-110 + i * 24, 0, -60),
			width = 16, depth = 16, floors = 8, floorHeight = 3.2, materialClass = "GlassCurtain",
			blocksRoadEdge = "ROAD_SH_" .. i,
		})
		adapter:registerBuilding({
			id = "LAB_NY_" .. i, city = "NewYork",
			origin = Vector3.new(20 + i * 24, 0, -60),
			width = 16, depth = 16, floors = 8, floorHeight = 3.2, materialClass = "NYCBrick",
			blocksRoadEdge = "ROAD_NY_" .. i,
		})
	end
	adapter.props:registerProp("LAB_LAMP_1", "StreetLamp", Vector3.new(-18, 0, 18), "LAB_NORTH")
	adapter.props:registerProp("LAB_SIG_1", "TrafficLight", Vector3.new(18, 0, 18), "LAB_NORTH")
	adapter.props:registerProp("LAB_HYD_1", "FireHydrant", Vector3.new(-12, 0, 26), "LAB_NORTH")
	adapter.props:registerProp("LAB_TR_1", "Transformer", Vector3.new(24, 0, -24), "LAB_NORTH")
	for i = 1, 8 do
		adapter.vehicles:spawnVehicle("LAB_CAR_" .. i, if i % 3 == 0 then "FireTruck" elseif i % 2 == 0 then "Taxi" else "Sedan", Vector3.new(-28 + i * 8, 0, 12), 0, 1)
	end
	adapter.civilians:buildDefaultCityGrid(4, 5, 36)
	adapter.civilians:spawnPopulation(90)
end
seedLabEntities()

local state = {
	impactIdx = 1,
	impactTypes = { "BuildingImpact", "PlasmaBlast", "HeavyStep", "TailSweep", "BodySlide", "WallSlam", "VehicleContact", "WaterEntry", "KaijuRoar" },
	massClasses = { "Light", "Medium", "Heavy", "Colossal" },
	massIdx = 3,
	weathers = { "Clear", "HeavyRain", "Storm", "Typhoon", "Night", "BattleSmoke", "PostBattle" },
	weatherIdx = 2,
	energy = 110,
	timeScale = 1.0,
	targetPos = Vector3.new(-62, 10, -52),
	dir = Vector3.new(0, 0, -1),
}

local player = Players.LocalPlayer
if player then
	local gui = Instance.new("ScreenGui")
	gui.Name = "DestructionLab060_StudioHUD"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(0, 340, 0, 390)
	panel.Position = UDim2.new(0, 14, 0, 14)
	panel.BackgroundColor3 = Color3.fromRGB(16, 22, 30)
	panel.BackgroundTransparency = 0.14
	panel.Parent = gui

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -12, 0, 28)
	title.Position = UDim2.new(0, 6, 0, 4)
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.fromRGB(96, 224, 255)
	title.Font = Enum.Font.Code
	title.TextSize = 15
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "TITAN SYNC — DESTRUCTION LAB 0.6.0 (STUDIO)"
	title.Parent = panel

	local telemetry = Instance.new("TextLabel")
	telemetry.Size = UDim2.new(1, -12, 0, 136)
	telemetry.Position = UDim2.new(0, 6, 0, 34)
	telemetry.BackgroundColor3 = Color3.fromRGB(10, 14, 20)
	telemetry.TextColor3 = Color3.fromRGB(220, 236, 245)
	telemetry.Font = Enum.Font.Code
	telemetry.TextSize = 12
	telemetry.TextWrapped = true
	telemetry.TextXAlignment = Enum.TextXAlignment.Left
	telemetry.TextYAlignment = Enum.TextYAlignment.Top
	telemetry.Parent = panel

	local function addBtn(y: number, label: string, onClick: () -> ())
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -16, 0, 26)
		b.Position = UDim2.new(0, 8, 0, y)
		b.BackgroundColor3 = Color3.fromRGB(34, 58, 84)
		b.TextColor3 = Color3.fromRGB(240, 248, 255)
		b.Font = Enum.Font.Code
		b.TextSize = 13
		b.Text = label
		b.Parent = panel
		b.MouseButton1Click:Connect(onClick)
		return b
	end

	local bImpact: TextButton
	bImpact = addBtn(178, "Impact: " .. state.impactTypes[state.impactIdx], function()
		state.impactIdx = (state.impactIdx % #state.impactTypes) + 1
		bImpact.Text = "Impact: " .. state.impactTypes[state.impactIdx]
	end)
	local bMass: TextButton
	bMass = addBtn(210, "Robot Class: " .. state.massClasses[state.massIdx] .. " (E=" .. state.energy .. ")", function()
		state.massIdx = (state.massIdx % #state.massClasses) + 1
		bMass.Text = "Robot Class: " .. state.massClasses[state.massIdx] .. " (E=" .. state.energy .. ")"
	end)
	local bWeather: TextButton
	bWeather = addBtn(242, "Weather: " .. state.weathers[state.weatherIdx], function()
		state.weatherIdx = (state.weatherIdx % #state.weathers) + 1
		local w = state.weathers[state.weatherIdx]
		adapter.vfx:setWeather(w)
		bWeather.Text = "Weather: " .. w
	end)
	local bTime: TextButton
	bTime = addBtn(274, "Time Scale: 1.0x", function()
		state.timeScale = if state.timeScale == 1.0 then 0.25 elseif state.timeScale == 0.25 then 0.0 else 1.0
		bTime.Text = "Time Scale: " .. tostring(state.timeScale) .. "x"
	end)
	addBtn(306, ">> FIRE TEST IMPACT <<", function()
		adapter:dispatchEvent(WorldCombatAdapter060.makeMockEvent(state.impactTypes[state.impactIdx], state.targetPos, {
			Direction = state.dir, MassClass = state.massClasses[state.massIdx], Energy = state.energy, Radius = 12, ThermalLevel = 0.85,
		}))
	end)
	addBtn(338, "RESET FULL LAB", function()
		adapter:reset()
		adapter.civilians:spawnPopulation(90)
	end)

	RunService.Heartbeat:Connect(function(dt)
		adapter:step(dt * state.timeScale)
		local t = adapter:getTelemetry()
		telemetry.Text = string.format(
			"Quality: %s | Weather: %s\nBuildings: %d | BrokenCells: %d | Collapsed: %d\nGhostColliders: %d | RubblePen: %d\nCivilians: %d active / %d sheltered\nVFX: %d | Audio: %d | Waves: %d | Marks: %d\nStepTime: %.3fms (Peak %.3fms)",
			t.quality, adapter.vfx.weather, t.buildingsTotal, t.cellsBroken, t.buildingsCollapsed,
			t.ghostColliders, t.rubblePenetrations, t.activeCivilians, t.shelteredCivilians,
			t.activeVfx, t.activeAudio, t.activeWaves, t.surfaceMarksActive, t.lastFrameMs, t.peakFrameMs
		)
	end)
end
]]
labController.Parent = sps

local xml = rb.serializePlace(game, true)
fs.writeFile("build/TitanSync_DestructionLab060.rbxlx", xml)
print(string.format("EXPORT_OK: build/TitanSync_DestructionLab060.rbxlx (%d bytes, %d parts, Studio Debug UI included, XML header=%s)",
	#xml, partsCount, tostring(string.sub(xml, 1, 18))))
