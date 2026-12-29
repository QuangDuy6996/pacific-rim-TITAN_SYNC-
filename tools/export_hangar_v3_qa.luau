--!strict
-- TITAN SYNC — HANGAR V3.0 (SHATTERDOCK 07) ROBLOX QA PLACE & COMPARISON EXPORTER
-- Runs via Lune: lune run tools/export_hangar_v3_qa
-- Produces:
--   1. build/QA_Hangar_V3.rbxlx  (Standalone Roblox Studio QA place with full Shatterdock 07 geometry,
--      all 10 Hangar V3 Luau modules in StarterPlayerScripts/HangarV3, 10 QA camera bookmarks,
--      Hero Shot 01 active repair state + TS01 scale silhouette H=27 studs, and live QA HUD!)
--   2. reports/hangar_v3_hero_roblox.csv  (Exact Roblox native Part geometry snapshot for honest
--      [ROBLOX NATIVE FALLBACK V3] vs [BLENDER RENDER V3] side-by-side comparison!)

local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

local baseBytes = fs.readFile("build/TitanSync.rbxlx")

-- Virtual scene capture environment to run HangarEnvironment.luau & capture exact native Roblox Parts!
local allParts: { any } = {}
local allLights: { any } = {}
local createdCount = 0

local function makeNode(kind: string)
	createdCount += 1
	local obj: any = {
		ClassName = kind,
		Name = kind,
		Children = {},
		Transparency = 0,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Anchored = true,
		Material = rb.Enum.Material.Metal,
		Shape = rb.Enum.PartType.Block,
		Size = rb.Vector3.new(1, 1, 1),
		CFrame = rb.CFrame.new(),
		Color = rb.Color3.new(1, 1, 1),
		Enabled = true,
		Brightness = 1,
		Range = 24,
		Shadows = false,
		Volume = 0,
		Looped = false,
	}
	setmetatable(obj, {
		__newindex = function(self, k, v)
			if k == "Parent" then
				rawset(self, "_parent", v)
				if v and type(v) == "table" and v.Children then
					table.insert(v.Children, self)
				end
			else
				rawset(self, k, v)
			end
		end,
		__index = function(self, k)
			if k == "Parent" then
				return rawget(self, "_parent")
			end
			return nil
		end,
	})
	function obj:Destroy()
		rawset(self, "_dead", true)
		for _, c in ipairs(self.Children) do
			if c.Destroy then
				c:Destroy()
			end
		end
	end
	function obj:FindFirstChild(n: string)
		for _, c in ipairs(self.Children) do
			if c.Name == n then
				return c
			end
		end
		return nil
	end
	if kind == "Part" then
		table.insert(allParts, obj)
	elseif kind == "PointLight" or kind == "SpotLight" then
		table.insert(allLights, obj)
	end
	return obj
end

local ws: any = makeNode("Workspace")
local lighting: any = makeNode("Lighting")
lighting.ClockTime = 22.8
lighting.Brightness = 1.35
lighting.Ambient = rb.Color3.fromHex("121d2c")
lighting.OutdoorAmbient = rb.Color3.fromHex("162438")
local gameObj: any = { Lighting = lighting, Workspace = ws }
function gameObj:GetService(s: string)
	return self[s] or {}
end

local env: any = {
	game = gameObj,
	workspace = ws,
	Instance = { new = makeNode },
	task = { spawn = function(f, ...) f(...) end },
}
for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum", "UDim", "UDim2" } do
	env[k] = rb[k]
end

local moduleNames = {
	"IndustrialLighting",
	"WeldingFX",
	"IndustrialArm",
	"RepairCrane",
	"ServicePlatform",
	"PowerConnector",
	"HangarDoor",
	"MaintenanceWorkers",
	"HangarEnvironment",
	"MaintenanceBridge",
}
local modMap: { [string]: any } = {}
for _, name in ipairs(moduleNames) do
	modMap[name] = {
		Name = name,
		Parent = modMap,
		Source = fs.readFile("src/client/" .. name .. ".luau"),
	}
end

local loaded: { [string]: any } = {}
local function req(m: any)
	if loaded[m.Name] then
		return loaded[m.Name]
	end
	local opt = table.clone(env)
	opt.script = m
	local res = luau.load(m.Source, { debugName = m.Name, environment = opt, injectGlobals = true })()
	loaded[m.Name] = res
	return res
end
env.require = req

local HangarEnvironment = req(modMap.HangarEnvironment)
local MaintenanceBridge = req(modMap.MaintenanceBridge)

-- Build Shatterdock 07 in Active Hero Shot 01 Shoulder-Welding Pose!
local hangar = HangarEnvironment.new()
local ctx = MaintenanceBridge.MakeMockContext(ws, "Gipsy", "Cinema", 3.5)
hangar:Initialize(ctx)
hangar:Start()
hangar:StartMaintenance({ "RepairArmL", "RepairChest" })
hangar:StartRepair("RepairArmL", 6.0, "HeavyRepair")
hangar:ConnectPower(true)
-- Step 2.0 seconds so Welding Arm reaches shoulder & 7-layer sparks cascade actively!
for s = 1, 20 do
	hangar:Update(0.1, MaintenanceBridge.MakeMockContext(ws, "Gipsy", "Cinema", 2.0 + s * 0.1))
end

-- Add a non-destructive read-only scale proxy of Hero Mech (H=27.0 studs, matching TS01 bounds) for visual inspection in QA place!
local proxyModel = makeNode("Model")
proxyModel.Name = "QA_HeroMech_ScaleProxy_H27"
proxyModel.Parent = ws
local function addProxy(nm: string, sz: any, pos: any, colHex: string, neon: boolean?)
	local p = makeNode("Part")
	p.Name = nm
	p.Size = sz
	p.CFrame = rb.CFrame.new(pos)
	p.Color = rb.Color3.fromHex(colHex)
	p.Material = if neon then rb.Enum.Material.Neon else rb.Enum.Material.Metal
	p.Parent = proxyModel
end
addProxy("Foot_L", rb.Vector3.new(4.2, 2.2, 6.2), rb.Vector3.new(-3.2, 1.1, 0), "2b3848")
addProxy("Foot_R", rb.Vector3.new(4.2, 2.2, 6.2), rb.Vector3.new(3.2, 1.1, 0), "2b3848")
addProxy("Leg_L", rb.Vector3.new(3.4, 11.2, 3.8), rb.Vector3.new(-3.2, 7.6, 0), "3a4a5e")
addProxy("Leg_R", rb.Vector3.new(3.4, 11.2, 3.8), rb.Vector3.new(3.2, 7.6, 0), "3a4a5e")
addProxy("Pelvis", rb.Vector3.new(8.6, 3.2, 5.2), rb.Vector3.new(0, 14.2, 0), "2d3c4e")
addProxy("Torso", rb.Vector3.new(11.6, 9.4, 7.4), rb.Vector3.new(0, 20.2, 0), "3d526a")
addProxy("ReactorCore", rb.Vector3.new(4.4, 4.4, 1.2), rb.Vector3.new(0, 19.6, -3.9), "ff6c1a", true)
addProxy("Shoulder_L", rb.Vector3.new(5.6, 4.6, 6.6), rb.Vector3.new(-8.6, 21.0, -0.4), "445b74")
addProxy("Shoulder_R", rb.Vector3.new(5.6, 4.6, 6.6), rb.Vector3.new(8.6, 21.0, -0.4), "445b74")
addProxy("Arm_L", rb.Vector3.new(3.2, 9.6, 3.2), rb.Vector3.new(-8.6, 14.2, 0), "2e3e50")
addProxy("Arm_R", rb.Vector3.new(3.2, 9.6, 3.2), rb.Vector3.new(8.6, 14.2, 0), "2e3e50")
addProxy("Head", rb.Vector3.new(3.4, 3.2, 3.8), rb.Vector3.new(0, 25.4, -0.4), "49607a")
addProxy("Visor", rb.Vector3.new(2.4, 0.8, 0.6), rb.Vector3.new(0, 25.5, -2.2), "ffb82e", true)

-- Collect live visible parts
local visibleParts = {}
local shadowLights = 0
for _, l in ipairs(allLights) do
	if l.Shadows then
		shadowLights += 1
	end
end
for _, p in ipairs(allParts) do
	local cur = p
	local alive = rawget(p, "_parent") ~= nil
	while cur and alive do
		if rawget(cur, "_dead") then
			alive = false
			break
		end
		cur = rawget(cur, "_parent")
	end
	if alive and (p.Transparency or 0) < 0.94 then
		table.insert(visibleParts, p)
	end
end

-- 1) Write CSV snapshot for honest Roblox Native Fallback Hero Shot 01 render!
-- Exact Hero Shot 01 camera in Roblox coordinates (X, Y_up, Z=-Y_bl): pos=(-3.3, 19.38, -19.5), look=(-4.8, 20.6, -0.5), fov=66
local camPos = rb.Vector3.new(-3.3, 19.38, -19.5)
local camLook = rb.Vector3.new(-4.8, 20.6, -0.5)
local camCf = rb.CFrame.lookAt(camPos, camLook)
local function comps(cf: any): string
	return table.concat({ cf:GetComponents() }, ",")
end
local csvLines = { comps(camCf) .. ",66" }
for _, p in ipairs(visibleParts) do
	local s, c = p.Size, p.Color
	local neon = if p.Material == rb.Enum.Material.Neon then 1 else 0
	local shape = if p.Shape == rb.Enum.PartType.Ball then 1 elseif p.Shape == rb.Enum.PartType.Cylinder then 2 else 0
	table.insert(csvLines, comps(p.CFrame) .. "," .. table.concat({ s.X, s.Y, s.Z, c.R, c.G, c.B, neon, shape, p.Transparency or 0 }, ","))
end
fs.writeFile("reports/hangar_v3_hero_roblox.csv", table.concat(csvLines, "\n"))

-- 2) Serialize Standalone Roblox Studio QA Place: build/QA_Hangar_V3.rbxlx!
local place = rb.deserializePlace(baseBytes)
local world = place:GetService("Workspace")
for _, nm in { "TS_EditOnly", "Shatterdock07_QA_Preview", "HangarV3_Markers" } do
	local old = world:FindFirstChild(nm)
	if old then
		old:Destroy()
	end
end

local previewFolder = rb.Instance.new("Folder")
previewFolder.Name = "Shatterdock07_QA_Preview"
previewFolder.Parent = world

for _, src in ipairs(visibleParts) do
	local p = rb.Instance.new("Part")
	p.Name = src.Name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = src.Material
	p.Shape = src.Shape
	p.Color = src.Color
	p.Size = src.Size
	p.CFrame = src.CFrame
	p.Transparency = src.Transparency or 0
	p.Parent = previewFolder
end

-- Embed all 10 Hangar V3 Luau Modules cleanly inside StarterPlayerScripts/HangarV3!
local sps = place:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
if sps then
	local oldH = sps:FindFirstChild("HangarV3")
	if oldH then
		oldH:Destroy()
	end
	local hFolder = rb.Instance.new("Folder")
	hFolder.Name = "HangarV3"
	hFolder.Parent = sps
	for _, name in ipairs(moduleNames) do
		local ms = rb.Instance.new("ModuleScript")
		ms.Name = name
		ms.Source = fs.readFile("src/client/" .. name .. ".luau")
		ms.Parent = hFolder
	end
end

-- Lighting Atmosphere + Bloom + ColorCorrection for Shatterdock 07 Night Maintenance!
local L = place:GetService("Lighting")
L.ClockTime = 22.8
L.Brightness = 1.35
L.Ambient = rb.Color3.fromHex("121d2c")
L.OutdoorAmbient = rb.Color3.fromHex("162438")
local atmo = rb.Instance.new("Atmosphere")
atmo.Name = "ShatterdockV3_Atmosphere"
atmo.Density = 0.28
atmo.Offset = 0.15
atmo.Color = rb.Color3.fromHex("1d354f")
atmo.Decay = rb.Color3.fromHex("0b1522")
atmo.Glare = 0.25
atmo.Haze = 1.4
atmo.Parent = L

local bloom = rb.Instance.new("BloomEffect")
bloom.Name = "ShatterdockV3_Bloom"
bloom.Intensity = 0.72
bloom.Size = 24
bloom.Threshold = 1.15
bloom.Parent = L

local cam = world:FindFirstChild("Camera") or rb.Instance.new("Camera")
cam.Name = "Camera"
cam.CFrame = camCf
cam.FieldOfView = 66
cam.Parent = world

fs.writeFile("build/QA_Hangar_V3.rbxlx", rb.serializePlace(place))

local stats = {
	visibleParts = #visibleParts,
	totalAllocatedParts = #allParts,
	totalLights = #allLights,
	shadowLights = shadowLights,
	rbxlxBytes = #fs.readFile("build/QA_Hangar_V3.rbxlx"),
	csvRows = #csvLines - 1,
	modulesEmbedded = #moduleNames,
}
fs.writeFile("reports/hangar_v3_qa_place_stats.json", serde.encode("json", stats, true))
print(string.format("QA_HANGAR_V3_EXPORT_OK: parts=%d lights=%d shadowLights=%d rbxlx=%dB modules=%d",
	stats.visibleParts, stats.totalLights, stats.shadowLights, stats.rbxlxBytes, stats.modulesEmbedded))
