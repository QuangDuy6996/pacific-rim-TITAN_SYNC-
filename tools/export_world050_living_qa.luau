--!strict
-- TITAN SYNC — WORLD050 LIVING CITIES & DESTRUCTION ROBLOX QA PLACE EXPORTER (M10 / M26)
-- Runs via Lune: lune run tools/export_world050_living_qa
-- Exports build/QA_Shanghai_LivingDestruction.rbxlx containing:
--   - All 8 new Living City / Traffic / 5-State Destruction Luau modules in StarterPlayerScripts/WorldLiving050
--   - Full active Shanghai Combat Avenue snapshot (24 destructible buildings in mixed STATE 0..4, 108 rush-hour vehicles,
--     streetlamps, elevated highway, footprints, active fires/smoke & TS01 scale proxy H=27 studs!)
--   - Exact Roblox CSV snapshot reports/world050/comparison/shanghai_living_roblox.csv for honest Blender vs Roblox plate!

local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

local baseBytes = fs.readFile("build/TitanSync.rbxlx")
local allParts: { any } = {}
local allLights: { any } = {}

local function makeNode(kind: string)
	local obj: any = {
		ClassName = kind, Name = kind, Children = {},
		Transparency = 0, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Anchored = true,
		Material = rb.Enum.Material.Metal, Shape = rb.Enum.PartType.Block,
		Size = rb.Vector3.new(1, 1, 1), CFrame = rb.CFrame.new(), Color = rb.Color3.new(1, 1, 1),
		Enabled = true, Brightness = 0, Range = 24, Shadows = false,
	}
	setmetatable(obj, {
		__newindex = function(self, k, v)
			if k == "Parent" then
				rawset(self, "_parent", v)
				if v and type(v) == "table" and v.Children then table.insert(v.Children, self) end
			else
				rawset(self, k, v)
			end
		end,
		__index = function(self, k)
			if k == "Parent" then return rawget(self, "_parent") end
			return nil
		end,
	})
	function obj:Destroy()
		rawset(self, "_dead", true)
		for _, c in ipairs(self.Children) do if c.Destroy then c:Destroy() end end
	end
	function obj:FindFirstChild(n: string)
		for _, c in ipairs(self.Children) do if c.Name == n then return c end end
		return nil
	end
	if kind == "Part" then table.insert(allParts, obj)
	elseif kind == "PointLight" or kind == "SpotLight" then table.insert(allLights, obj) end
	return obj
end

local ws: any = makeNode("Workspace")
local env: any = {
	game = { Workspace = ws, GetService = function(_, _) return {} end },
	workspace = ws,
	Instance = { new = makeNode },
}
for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum" } do
	env[k] = rb[k]
end

local names = {
	"DestructionConfig", "TrafficGraph", "VehiclePool", "TrafficController",
	"FireSmokeController", "EnvironmentalFX", "WaterDisplacement", "WorldDestructionSystem",
}
local modMap: { [string]: any } = {}
for _, n in ipairs(names) do
	modMap[n] = { Name = n, Parent = modMap, Source = fs.readFile("src/client/" .. n .. ".luau") }
end

local loaded: { [string]: any } = {}
local function req(m: any)
	if loaded[m.Name] then return loaded[m.Name] end
	local opt = table.clone(env); opt.script = m
	local res = luau.load(m.Source, { debugName = m.Name, environment = opt, injectGlobals = true })()
	loaded[m.Name] = res
	return res
end
env.require = req

local WorldDestructionSystem = req(modMap.WorldDestructionSystem)

-- Build active Shanghai Combat District in Cinema tier with mixed STATE 0..4 destruction & rush-hour traffic!
local sys = WorldDestructionSystem.new(ws, "Shanghai", -2.2, "Cinema")
local mats = { "GlassCurtain", "ReinforcedConcrete", "SteelFrame" }
for i = 1, 24 do
	local side = if i % 2 == 0 then 1 else -1
	local z = -110 + math.floor((i - 1) / 2) * 20
	local h = 48 + (i % 4) * 14
	sys:RegisterCityBlock(string.format("SH_%02d", i), mats[(i % 3) + 1] :: any, rb.Vector3.new(side * 34, h * 0.5, z), rb.Vector3.new(22, h, 18))
end

-- Add wet asphalt avenue + elevated highway flyover + TS01 scale proxy (H=27 studs)
local envModel = makeNode("Model"); envModel.Name = "QA_ShanghaiRoadAndProxy"; envModel.Parent = ws
local function addBox(nm: string, sz: any, pos: any, hex: string, neon: boolean?)
	local p = makeNode("Part")
	p.Name = nm; p.Size = sz; p.CFrame = rb.CFrame.new(pos); p.Color = rb.Color3.fromHex(hex)
	p.Material = if neon then rb.Enum.Material.Neon else rb.Enum.Material.Metal
	p.Parent = envModel
end
addBox("WetAvenue", rb.Vector3.new(360, 1, 320), rb.Vector3.new(0, -0.5, 0), "151b22")
addBox("ElevatedHighway", rb.Vector3.new(340, 1.5, 16), rb.Vector3.new(0, 14.2, -46), "333b44")
addBox("HighwayLED", rb.Vector3.new(340, 0.35, 16.4), rb.Vector3.new(0, 13.9, -46), "22d8ff", true)
-- TS01 Scale Proxy at (-2.5, 0, 18)
addBox("Proxy_Legs", rb.Vector3.new(8.2, 13.0, 4.6), rb.Vector3.new(-2.5, 6.5, 18), "2e3f52")
addBox("Proxy_Torso", rb.Vector3.new(12.2, 10.2, 7.2), rb.Vector3.new(-2.5, 18.2, 18), "3c5268")
addBox("Proxy_Core", rb.Vector3.new(4.2, 4.2, 1.2), rb.Vector3.new(-2.5, 18.4, 21.8), "ff6e1c", true)
addBox("Proxy_Head", rb.Vector3.new(3.6, 3.4, 3.6), rb.Vector3.new(-2.5, 25.3, 18), "4b647d")

-- Simulate live combat impact so QA Place opens directly on an active living destruction scene!
sys:OnMechFootstep(rb.Vector3.new(-2.5, 0, 18), true, 1.2)
sys:OnPunchThrough(rb.Vector3.new(-30, 22, 10), rb.Vector3.new(-1, 0, 0), 1.6)
sys:OnKnockbackIntoBuilding(rb.Vector3.new(30, 8, -10), rb.Vector3.new(85, 0, 0), 1.8)
sys:OnKnockbackIntoBuilding(rb.Vector3.new(30, 8, -10), rb.Vector3.new(85, 0, 0), 1.8)
for _ = 1, 20 do
	sys:Update(0.1, rb.Vector3.new(4, 14, 62))
end

local visParts = {}
for _, p in ipairs(allParts) do
	local cur = p
	local alive = rawget(p, "_parent") ~= nil
	while cur and alive do
		if rawget(cur, "_dead") then alive = false; break end
		cur = rawget(cur, "_parent")
	end
	if alive and (p.Transparency or 0) < 0.94 then
		table.insert(visParts, p)
	end
end

-- Save CSV snapshot for honest Roblox fallback comparison
local camPos = rb.Vector3.new(4, 12, 62)
local camLook = rb.Vector3.new(-2, 22, -12)
local camCf = rb.CFrame.lookAt(camPos, camLook)
local function comps(cf: any): string return table.concat({ cf:GetComponents() }, ",") end
local lines = { comps(camCf) .. ",64" }
for _, p in ipairs(visParts) do
	local s, c = p.Size, p.Color
	local neon = if p.Material == rb.Enum.Material.Neon then 1 else 0
	local shape = if p.Shape == rb.Enum.PartType.Ball then 1 else 0
	table.insert(lines, comps(p.CFrame) .. "," .. table.concat({ s.X, s.Y, s.Z, c.R, c.G, c.B, neon, shape, p.Transparency or 0 }, ","))
end
fs.writeFile("reports/world050/comparison/shanghai_living_roblox.csv", table.concat(lines, "\n"))

-- Serialize standalone build/QA_Shanghai_LivingDestruction.rbxlx!
local place = rb.deserializePlace(baseBytes)
local world = place:GetService("Workspace")
for _, nm in { "TS_EditOnly", "Shanghai_LivingDestruction_QA" } do
	local old = world:FindFirstChild(nm)
	if old then old:Destroy() end
end
local preview = rb.Instance.new("Folder")
preview.Name = "Shanghai_LivingDestruction_QA"
preview.Parent = world
for _, src in ipairs(visParts) do
	local p = rb.Instance.new("Part")
	p.Name = src.Name; p.Anchored = true; p.CanCollide = src.CanCollide == true
	p.CanQuery = p.CanCollide; p.CanTouch = false; p.CastShadow = false
	p.Material = src.Material; p.Shape = src.Shape; p.Color = src.Color
	p.Size = src.Size; p.CFrame = src.CFrame; p.Transparency = src.Transparency or 0
	p.Parent = preview
end

local sps = place:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
if sps then
	local oldF = sps:FindFirstChild("WorldLiving050")
	if oldF then oldF:Destroy() end
	local f = rb.Instance.new("Folder"); f.Name = "WorldLiving050"; f.Parent = sps
	for _, n in ipairs(names) do
		local ms = rb.Instance.new("ModuleScript")
		ms.Name = n
		ms.Source = fs.readFile("src/client/" .. n .. ".luau")
		ms.Parent = f
	end
end

local L = place:GetService("Lighting")
L.ClockTime = 22.5; L.Brightness = 1.4
L.Ambient = rb.Color3.fromHex("142236"); L.OutdoorAmbient = rb.Color3.fromHex("1b2f4a")
local cam = world:FindFirstChild("Camera") or rb.Instance.new("Camera")
cam.Name = "Camera"; cam.CFrame = camCf; cam.FieldOfView = 64; cam.Parent = world

fs.writeFile("build/QA_Shanghai_LivingDestruction.rbxlx", rb.serializePlace(place))
local st = {
	visibleParts = #visParts,
	lights = #allLights,
	modules = #names,
	rbxlxBytes = #fs.readFile("build/QA_Shanghai_LivingDestruction.rbxlx"),
	audit = sys:GetAudit(),
}
fs.writeFile("reports/world050/performance/qa_shanghai_living_stats.json", serde.encode("json", st, true))
print(string.format("QA_LIVING_SHANGHAI_OK: parts=%d lights=%d rbxlx=%dB traffic=%d collapsed=%d",
	st.visibleParts, st.lights, st.rbxlxBytes, st.audit.trafficActive, st.audit.collapsed))
