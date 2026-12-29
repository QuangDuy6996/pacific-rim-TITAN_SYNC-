-- M43: Đóng gói 4 Place QA V2 mở trực tiếp trong Roblox Studio + xuất CSV so sánh Roblox Native V2 vs Blender V2:
--   build/QA_Shanghai_V2.rbxlx
--   build/QA_NewYork_V2.rbxlx
--   build/QA_HaLong_V2.rbxlx
--   build/TitanSync_WorldLab_V2.rbxlx
-- Gắn trực tiếp Atmosphere, BloomEffect, ColorCorrectionEffect, SunRaysEffect vào Lighting của từng file .rbxlx!
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

local baseBytes = fs.readFile("build/TitanSync.rbxlx")
local template = rb.deserializePlace(baseBytes)
local clientFolder = template:GetService("StarterPlayer").StarterPlayerScripts.Bridge

local function makeEnv()
    local allParts = {}
    local allLights = {}
    local lightingFX = {}
    local created = 0

    local function makeNode(kind: string)
        created += 1
        local obj: any = {
            ClassName = kind, Name = kind, Children = {},
            Transparency = 0, CanCollide = false, CastShadow = false, Reflectance = 0,
            Material = rb.Enum.Material.Metal, Shape = rb.Enum.PartType.Block,
            Size = rb.Vector3.new(1, 1, 1), CFrame = rb.CFrame.new(), Color = rb.Color3.new(1, 1, 1),
            Enabled = true, Shadows = false, Volume = 0,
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
            rawset(self, "dead", true)
            for _, c in ipairs(self.Children) do if c.Destroy then c:Destroy() end end
        end
        function obj:PivotTo(cf) rawset(self, "cf", cf) end
        function obj:FindFirstChild(nm)
            for _, c in ipairs(self.Children) do if c.Name == nm then return c end end
            return nil
        end
        if kind == "Part" then table.insert(allParts, obj)
        elseif kind == "PointLight" or kind == "SpotLight" or kind == "SurfaceLight" then table.insert(allLights, obj)
        elseif kind == "Atmosphere" or kind == "BloomEffect" or kind == "ColorCorrectionEffect" or kind == "SunRaysEffect" then
            table.insert(lightingFX, obj)
        end
        return obj
    end

    local ws: any = { Name = "Workspace", Children = {}, Terrain = { Name = "Terrain", Children = {}, FindFirstChild = function() return nil end } }
    function ws:FindFirstChild(nm)
        for _, c in ipairs(self.Children) do if c.Name == nm then return c end end
        return nil
    end
    local lighting: any = { Name = "Lighting", Children = {} }
    function lighting:FindFirstChild(nm)
        for _, c in ipairs(self.Children) do if c.Name == nm then return c end end
        return nil
    end
    local gameObj: any = { Lighting = lighting }
    function gameObj:GetService(k: string) return self[k] or {} end

    local env: any = {
        game = gameObj, workspace = ws, Instance = { new = makeNode },
        Random = { new = function() return { NextNumber = function(_, a, b) return (a + b) * 0.5 end, NextInteger = function(_, a, b) return math.floor((a + b) * 0.5) end } end },
        task = { spawn = function(f, ...) f(...) end },
    }
    for _, k in { "CFrame", "Vector3", "Vector2", "Color3", "Enum", "UDim", "UDim2", "ColorSequence", "NumberSequence", "NumberRange" } do
        env[k] = rb[k]
    end
    local loaded = {}
    local function req(item: any)
        if loaded[item.Name] then return loaded[item.Name] end
        local opt = table.clone(env)
        opt.script = item
        local mod = luau.load(item.Source, { debugName = item.Name, environment = opt, injectGlobals = true })()
        loaded[item.Name] = mod
        return mod
    end
    env.require = req

    local function collectVisible()
        local vis = {}
        local shadowP, shadowL = 0, 0
        for _, l in ipairs(allLights) do if l.Shadows then shadowL += 1 end end
        for _, p in ipairs(allParts) do
            local cur = p
            local alive = rawget(p, "_parent") ~= nil
            while cur and alive do
                if rawget(cur, "dead") then alive = false; break end
                cur = rawget(cur, "_parent")
            end
            if alive then
                if p.CastShadow then shadowP += 1 end
                if (p.Transparency or 0) < 0.92 then table.insert(vis, p) end
            end
        end
        return vis, shadowP, shadowL, #allParts, lightingFX
    end

    return { ws = ws, lighting = lighting, req = req, collectVisible = collectVisible }
end

local function writeCsv(path: string, camPos: any, camLook: any, fov: number, parts: { any })
    local camCf = rb.CFrame.lookAt(camPos, camLook)
    local function comps(cf) return table.concat({ cf:GetComponents() }, ",") end
    local lines = { comps(camCf) .. "," .. tostring(fov) }
    for _, p in ipairs(parts) do
        local s, c = p.Size, p.Color
        local neon = if p.Material == rb.Enum.Material.Neon then 1 else 0
        local shape = if p.Shape == rb.Enum.PartType.Ball then 1 elseif p.Shape == rb.Enum.PartType.Cylinder then 2 else 0
        table.insert(lines, comps(p.CFrame) .. "," .. table.concat({ s.X, s.Y, s.Z, c.R, c.G, c.B, neon, shape, p.Transparency or 0 }, ","))
    end
    fs.writeFile(path, table.concat(lines, "\n"))
end

local function writePlaceV2(outPath: string, tagMap: string, camPos: any, camLook: any, fov: number, parts: { any }, lighting: any, fxList: { any }, markers: { any }?, isWorldLab: boolean?)
    local place = rb.deserializePlace(baseBytes)
    local world = place:GetService("Workspace")
    for _, nm in { "TS_EditOnly", "World050_DefaultMap", "QA_WorldMarkers", "WorldLab_Enabled" } do
        local old = world:FindFirstChild(nm)
        if old then old:Destroy() end
    end
    local defVal = rb.Instance.new("StringValue")
    defVal.Name = "World050_DefaultMap"
    defVal.Value = tagMap
    defVal.Parent = world
    if isWorldLab then
        local labFlag = rb.Instance.new("BoolValue")
        labFlag.Name = "WorldLab_Enabled"
        labFlag.Value = true
        labFlag.Parent = world
    end

    local L = place:GetService("Lighting")
    for _, prop in { "ClockTime", "Brightness", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "Ambient", "OutdoorAmbient", "FogColor", "FogStart", "FogEnd" } do
        if lighting[prop] ~= nil then L[prop] = lighting[prop] end
    end
    for _, nm in { "TS_WorldAtmosphere", "TS_WorldBloom", "TS_WorldCC", "TS_WorldSunRays" } do
        local old = L:FindFirstChild(nm)
        if old then old:Destroy() end
    end
    for _, srcFx in ipairs(fxList) do
        local ok, fx = pcall(function() return rb.Instance.new(srcFx.ClassName) end)
        if ok and fx then
            fx.Name = srcFx.Name
            for _, k in { "Density", "Offset", "Color", "Decay", "Glare", "Haze", "Enabled", "Intensity", "Size", "Threshold", "Contrast", "Saturation", "TintColor", "Spread" } do
                if srcFx[k] ~= nil then
                    pcall(function() (fx :: any)[k] = srcFx[k] end)
                end
            end
            fx.Parent = L
        end
    end

    local editModel = rb.Instance.new("Model")
    editModel.Name = "TS_EditOnly"
    editModel.Parent = world
    for i, src in ipairs(parts) do
        local p = rb.Instance.new("Part")
        p.Name = tagMap .. "_V2_" .. i
        p.Anchored = true
        p.CanCollide = src.CanCollide == true
        p.CanTouch = false
        p.CastShadow = false
        p.Size = src.Size
        p.CFrame = src.CFrame
        p.Color = src.Color
        p.Material = src.Material
        p.Shape = src.Shape
        p.Transparency = src.Transparency or 0
        p.Reflectance = src.Reflectance or 0
        p.Parent = editModel
    end

    if markers then
        local mkF = rb.Instance.new("Folder")
        mkF.Name = "QA_WorldMarkers"
        mkF.Parent = world
        for _, mk in ipairs(markers) do
            local m = rb.Instance.new("Part")
            m.Name = mk.name
            m.Anchored = true; m.CanCollide = false; m.CanTouch = false; m.CastShadow = false; m.Transparency = 1
            m.Size = rb.Vector3.new(2, 2, 2)
            m.CFrame = rb.CFrame.lookAt(rb.Vector3.new(mk.x, mk.y, mk.z), rb.Vector3.new(mk.x + mk.dirX, mk.y + mk.dirY, mk.z + mk.dirZ))
            m.Parent = mkF
        end
    end

    local camera = world:FindFirstChildOfClass("Camera") or rb.Instance.new("Camera")
    camera.Parent = world
    world.CurrentCamera = camera
    camera.CFrame = rb.CFrame.lookAt(camPos, camLook)
    camera.Focus = rb.CFrame.new(camLook)
    camera.FieldOfView = fov

    local bytes = rb.serializePlace(place, true)
    local verify = rb.deserializePlace(bytes)
    assert(#verify:GetService("Workspace").TS_EditOnly:GetChildren() == #parts, "Roundtrip failed: " .. outPath)
    fs.writeFile(outPath, bytes)
    print(string.format("PASS V2 QA place %s (%s): %d parts, %d Lighting FX", outPath, tagMap, #parts, #fxList))
end

local V = rb.Vector3.new
local metrics: any = {}

-- 1. SHANGHAI V2 + TitanSync_WorldLab_V2
do
    local e = makeEnv()
    local Meta = e.req(clientFolder.WorldMeta)
    local SH = e.req(clientFolder.WorldShanghai)
    local CitySim = e.req(clientFolder.CitySimulation)
    SH.build(e.ws, true)
    local sim = CitySim.new(e.ws)
    sim.Step(0.6, V(0, 20, 90), "Cinema")
    local vis, sp, sl, tot, fx = e.collectVisible()
    writeCsv("art/world_rebuild_v2/roblox/shanghai_roblox_v2.csv", V(15, 22, 134), V(-4, 30, -260), 64, vis)
    writePlaceV2("build/QA_Shanghai_V2.rbxlx", "Shanghai", V(15, 22, 134), V(-4, 30, -260), 64, vis, e.lighting, fx, Meta.get("Shanghai").markers, false)
    writePlaceV2("build/TitanSync_WorldLab_V2.rbxlx", "Shanghai", V(15, 22, 134), V(-4, 30, -260), 64, vis, e.lighting, fx, Meta.get("Shanghai").markers, true)
    metrics.Shanghai_V2 = { totalParts = tot, visibleParts = #vis, shadowParts = sp, shadowLights = sl, lightingFX = #fx }
end

-- 2. HA LONG V2
do
    local e = makeEnv()
    local Meta = e.req(clientFolder.WorldMeta)
    local HL = e.req(clientFolder.WorldHaLong)
    HL.build(e.ws, true)
    local vis, sp, sl, tot, fx = e.collectVisible()
    writeCsv("art/world_rebuild_v2/roblox/halong_roblox_v2.csv", V(16, 22, 108), V(4, 24, -155), 64, vis)
    writePlaceV2("build/QA_HaLong_V2.rbxlx", "HaLong", V(16, 22, 108), V(4, 24, -155), 64, vis, e.lighting, fx, Meta.get("HaLong").markers, false)
    metrics.HaLong_V2 = { totalParts = tot, visibleParts = #vis, shadowParts = sp, shadowLights = sl, lightingFX = #fx }
end

-- 3. NEW YORK V2
do
    local e = makeEnv()
    local Meta = e.req(clientFolder.WorldMeta)
    local NY = e.req(clientFolder.WorldNewYork)
    local CitySim = e.req(clientFolder.CitySimulation)
    NY.build(e.ws, true)
    local sim = CitySim.new(e.ws)
    sim.SetAlertState("Evacuating")
    sim.Step(0.6, V(16, 22, 114), "Cinema")
    local vis, sp, sl, tot, fx = e.collectVisible()
    writeCsv("art/world_rebuild_v2/roblox/newyork_roblox_v2.csv", V(16, 22, 114), V(-4, 34, -290), 64, vis)
    writePlaceV2("build/QA_NewYork_V2.rbxlx", "NewYork", V(16, 22, 114), V(-4, 34, -290), 64, vis, e.lighting, fx, Meta.get("NewYork").markers, false)
    metrics.NewYork_V2 = { totalParts = tot, visibleParts = #vis, shadowParts = sp, shadowLights = sl, lightingFX = #fx }
end

fs.writeFile("art/world_rebuild_v2/roblox/roblox_v2_metrics.json", serde.encode("json", metrics, true))
print("PASS export_world_v2_qa: 4 V2 QA .rbxlx places + 3 Roblox CSVs exported!")
