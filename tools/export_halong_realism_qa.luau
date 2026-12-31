--!strict
-- TITAN SYNC ALPHA 0.8.0 — G5 STANDALONE HA LONG REALISM QA PLACE BUILDER
-- Generates build/TitanSync_HaLongRealism_QA.rbxlx (XML <roblox version="4">)
-- Matched comparison rig: 03 Defense | Solo | Lite & Cinema toggle | Razorback + Gipsy (27u / 26.3u at SEA=13.02u = 48-50% waist-deep!)
-- Interactive Studio QA Panel:
--   * Matched comparison cameras: Shoulder | Waterline Horizon | Wide Bay
--   * Automated 24-sec action sequence: Idle -> Walk -> Sharp Turn -> Whiff Punch (0 splash!) -> Hit/Sweep -> Block -> Fall in Water
--   * Toggle Lite vs Cinema (proving wave crests, bow surge & wake ribbons remain crisp in Lite!)
--   * Live telemetry: frameTime p95 (ms), pool parts, active waves/foams/drops, contacts/s, effects/s, runtime Instance.new = 0!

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

lighting.ClockTime = 8.4
lighting.Brightness = 2.25
lighting.EnvironmentDiffuseScale = 0.65
lighting.EnvironmentSpecularScale = 0.68
local atmo = Instance.new("Atmosphere")
atmo.Density = 0.25
atmo.Parent = lighting

local clientFolder = Instance.new("Folder")
clientFolder.Name = "client"
clientFolder.Parent = rep

local mods = {
	{ "WorldKit", "src/client/WorldKit.luau" },
	{ "WorldMeta", "src/client/WorldMeta.luau" },
	{ "HaLongWaterCalibration080", "src/client/HaLongWaterCalibration080.luau" },
	{ "HaLongLivingBay080", "src/client/HaLongLivingBay080.luau" },
	{ "HaLongOcean080", "src/client/HaLongOcean080.luau" },
	{ "HaLongHeroBayProps080", "src/client/HaLongHeroBayProps080.luau" },
	{ "HaLongDynamicWater080", "src/client/HaLongDynamicWater080.luau" },
	{ "WeatherSystem080", "src/client/WeatherSystem080.luau" },
	{ "WorldHaLong", "src/client/WorldHaLong.luau" },
}
for _, item in ipairs(mods) do
	local ms = Instance.new("ModuleScript")
	ms.Name = item[1]
	ms.Source = fs.readFile(item[2])
	ms.Parent = clientFolder
end

local ls = Instance.new("LocalScript")
ls.Name = "HaLongRealism_G5_QAController"
ls.Source = [[
--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local cdir = ReplicatedStorage:WaitForChild("client")
local WaterCal = require(cdir:WaitForChild("HaLongWaterCalibration080"))
local HeroProps = require(cdir:WaitForChild("HaLongHeroBayProps080"))
local DynWater = require(cdir:WaitForChild("HaLongDynamicWater080"))
local WeatherSys = require(cdir:WaitForChild("WeatherSystem080"))

local SEA = WaterCal.SEA_LEVEL
local weather = WeatherSys.new()
local heroBay = HeroProps.buildHeroCorner(workspace, SEA)
local dynWater = DynWater.new(workspace, {
	lite = true, -- starts in baseline comparison mode: 03 Defense, Solo, Lite, Razorback!
	seaLevel = SEA,
	onBoatWave = function(orig, amp, spd)
		heroBay.notifyWavePulse(orig, amp, spd)
	end,
})

-- Fill Roblox Terrain ocean & seabed when running inside Studio Play (exact SEA = 13.02u, 48.2% Titan / 49.5% Kaiju!)
pcall(function()
	local t = workspace.Terrain
	t:Clear()
	t:FillBlock(CFrame.new(0, -4, 0), Vector3.new(900, 8, 900), Enum.Material.Sand)
	t:FillBlock(CFrame.new(0, SEA * 0.5, 0), Vector3.new(900, SEA, 900), Enum.Material.Water)
	t.WaterColor = DynWater.WATER_LOOK.terrainColor
	t.WaterTransparency = DynWater.WATER_LOOK.terrainTransparency
	t.WaterReflectance = DynWater.WATER_LOOK.terrainReflectance
	t.WaterWaveSize = DynWater.WATER_LOOK.terrainWaveSize
	t.WaterWaveSpeed = DynWater.WATER_LOOK.terrainWaveSpeed
end)

-- Proxy 27u Titan & 26.3u Razorback stand-in actors for interactive QA verification (zero combat logic mutation!)
local function makeActorBox(name: string, col: Color3, h: number, pos: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.Size = Vector3.new(9.5, h, 6.2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, h * 0.5, 0))
	p.Color = col
	p.Material = Enum.Material.Metal
	p.Parent = workspace
	return p
end

local titanPart = makeActorBox("QA_Titan_Gipsy_27u", Color3.fromRGB(48, 72, 92), 27.0, Vector3.new(0, 0, 12))
local kaijuPart = makeActorBox("QA_Kaiju_Razorback_26_3u", Color3.fromRGB(36, 48, 52), 26.3, Vector3.new(0, 0, -46))

local isLite = true
local camIdx = 1
local camDefs = {
	{ name = "Shoulder", pos = Vector3.new(-16, SEA + 19.5, 48), look = Vector3.new(12, SEA + 14, -38) },
	{ name = "Waterline", pos = Vector3.new(-28, SEA + 3.8, 44), look = Vector3.new(10, SEA + 6.5, -14) },
	{ name = "WideBay", pos = Vector3.new(-86, SEA + 52, 142), look = Vector3.new(0, SEA + 10, -22) },
}

local function applyCam()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local d = camDefs[camIdx]
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(WaterCal.clampCameraPosition(d.pos, 0, 1.0), d.look)
end

-- Automated 24s comparison reel: Idle -> Walk -> SharpTurn -> WhiffPunch -> HitSweep -> Block -> FallInWater
local reelPlaying = true
local reelT = 0
local dtSamples = {}
local gui = Instance.new("ScreenGui")
gui.Name = "TITAN_HaLongRealism_QA"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(340, 265)
panel.Position = UDim2.fromOffset(14, 14)
panel.BackgroundColor3 = Color3.fromRGB(12, 20, 26)
panel.BackgroundTransparency = 0.14
panel.Parent = gui

local lbl = Instance.new("TextLabel")
lbl.Size = UDim2.new(1, -16, 0, 92)
lbl.Position = UDim2.fromOffset(8, 8)
lbl.BackgroundColor3 = Color3.fromRGB(20, 34, 42)
lbl.TextColor3 = Color3.fromRGB(232, 248, 246)
lbl.Font = Enum.Font.Code
lbl.TextSize = 11
lbl.TextWrapped = true
lbl.TextXAlignment = Enum.TextXAlignment.Left
lbl.TextYAlignment = Enum.TextYAlignment.Top
lbl.Parent = panel

local function addBtn(r: number, c: number, cols: number, txt: string, fn: () -> ())
	local w = math.floor((324 - (cols - 1) * 6) / cols)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(w, 28)
	b.Position = UDim2.fromOffset(8 + (c - 1) * (w + 6), 108 + (r - 1) * 34)
	b.BackgroundColor3 = Color3.fromRGB(28, 62, 74)
	b.TextColor3 = Color3.fromRGB(240, 250, 250)
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 11
	b.Text = txt
	b.Parent = panel
	b.MouseButton1Click:Connect(fn)
end

addBtn(1, 1, 2, "Toggle Lite / Cinema", function() isLite = not isLite; dynWater:setLite(isLite) end)
addBtn(1, 2, 2, "Cycle 3 Matched Cams", function() camIdx = (camIdx % 3) + 1; applyCam() end)
addBtn(2, 1, 2, "Restart 24s Test Reel", function() reelT = 0; reelPlaying = true; dynWater:reset() end)
addBtn(2, 2, 2, "Trigger Fall Splash", function()
	dynWater:onExternalEvent({ eventId = "QA_FALL_" .. math.floor(reelT * 100), kind = "Fall", position = Vector3.new(0, SEA, 0), impulse = 2.6, waterLevel = SEA, rigReady = true })
end)
addBtn(3, 1, 2, "Test Air Whiff (0 Splash)", function()
	dynWater:onExternalEvent({ eventId = "QA_AIR_" .. math.floor(reelT * 100), kind = "Punch", position = Vector3.new(0, SEA + 8.5, 0), impulse = 2.0, waterLevel = SEA, rigReady = true })
end)
addBtn(3, 2, 2, "Reset / Rematch", function() dynWater:reset(); reelT = 0 end)

weather:apply("Dawn", "Lite")
applyCam()

local lastStepIdx = -1
local acc = 0
RunService.RenderStepped:Connect(function(dt)
	table.insert(dtSamples, dt * 1000)
	if #dtSamples > 120 then table.remove(dtSamples, 1) end
	if reelPlaying then
		reelT = (reelT + dt) % 24.0
	end
	local phase = "Idle"
	local tx, tz = 0, 12
	local handY = SEA + 5.5
	local stepImp = 0
	if reelT < 3 then
		phase = "01_Idle"
	elseif reelT < 8 then
		phase = "02_Walk_Submerged"
		local u = (reelT - 3) / 5
		tz = 12 - u * 42
		local sIdx = math.floor(reelT * 1.4)
		if sIdx ~= lastStepIdx then lastStepIdx = sIdx; stepImp = 0.85 end
	elseif reelT < 11.5 then
		phase = "03_SharpTurn"
		local ang = (reelT - 8) * 1.8
		tx = math.sin(ang) * 16
		tz = -30 + math.cos(ang) * 12
	elseif reelT < 14.5 then
		phase = "04_AirWhiffPunch"
		tx, tz = 14, -22
		handY = SEA + 9.0 -- mid-air: ZERO splash!
	elseif reelT < 17.5 then
		phase = "05_WaterSweepHit"
		tx, tz = 8, -26
		handY = SEA - 0.8 -- waterline sweep: curved trajectory sheet!
	elseif reelT < 20.5 then
		phase = "06_BlockAndBrace"
		tx, tz = 4, -24
	else
		phase = "07_FallInWater"
		tx, tz = 0, -18
		if math.abs(reelT - 20.7) < 0.08 then
			dynWater:onExternalEvent({ eventId = "REEL_FALL_" .. math.floor(reelT * 10), kind = "Fall", position = Vector3.new(tx, SEA, tz), impulse = 2.8, waterLevel = SEA, rigReady = true })
		end
	end

	titanPart.CFrame = CFrame.new(tx, 13.5, tz)
	dynWater:step(dt, {
		{
			actorId = "Titan_Gipsy", rigReady = true, height = 27.0,
			stepImpulse = stepImp, stepPos = Vector3.new(tx, 0.5, tz),
			actionKind = if phase == "04_AirWhiffPunch" then "WhiffPunch" else phase,
			pose = {
				Pelvis = Vector3.new(tx, 13.5, tz),
				Torso = Vector3.new(tx, 18.0, tz),
				Foot_L = Vector3.new(tx - 2.4, 0.6, tz),
				Foot_R = Vector3.new(tx + 2.4, 1.4, tz),
				Hand_R = Vector3.new(tx + 6.5 + math.sin(reelT * 10) * 4, handY, tz - 4),
			},
		},
		{
			actorId = "Kaiju_Razorback", rigReady = true, height = 26.3,
			pose = {
				Pelvis = Vector3.new(0, 12.8, -46),
				Torso = Vector3.new(0, 16.5, -46),
				Foot_L = Vector3.new(-3.0, 0.4, -46),
				Tail = Vector3.new(math.sin(reelT * 3) * 14, SEA - 0.5, -56),
			},
		},
	})
	heroBay.step(dt, 1.0)

	acc += dt
	if acc >= 0.25 then
		acc = 0
		local sorted = table.clone(dtSamples)
		table.sort(sorted)
		local p95 = sorted[math.max(1, math.floor(#sorted * 0.95))] or 0
		local m = dynWater:getMetrics()
		lbl.Text = string.format(
			"HALONG REALISM G1-G5 | 03 Defense Solo | %s | Cam:%s\nPhase: %s (%.1fs/24s) | SmokeTex:%s | ReadyMute:%s\nPool:%d | Waves:%d Foam:%d Drop:%d | InstNew:%d\nContacts/s:%.1f Fx/s:%.1f | SubFoot:%d | p95:%.2fms",
			if isLite then "LITE" else "CINEMA", camDefs[camIdx].name, phase, reelT,
			tostring(m.usesSmokeTexture), tostring(m.waterFxMutedForReadyRig),
			m.poolTotalParts, m.activeWaves, m.activeFoams, m.activeDrops, m.runtimeInstancesCreated,
			m.contactsPerSec, m.effectsPerSec, m.submergedFootPulses, p95
		)
	end
end)
]]
ls.Parent = sps

local info = Instance.new("Folder")
info.Name = "HaLongRealism_QA_Info"
info:SetAttribute("Benchmark", "03_Defense_Solo_Lite_Razorback")
info:SetAttribute("SeaLevel", 13.02)
info:SetAttribute("SubmersionTarget", "45-55pct")
info.Parent = ws

if not fs.isDir("build") then fs.writeDir("build") end
local outPath = "build/TitanSync_HaLongRealism_QA.rbxlx"
local xml = roblox.serializePlace(game, true)
fs.writeFile(outPath, xml)
print(string.format("G5_HALONG_QA_WRITTEN: %s (%d bytes, xml_header=%s)", outPath, #xml, string.sub(xml, 1, 20)))
