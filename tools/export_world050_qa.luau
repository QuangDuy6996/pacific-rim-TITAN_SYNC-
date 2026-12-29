-- Đóng gói đủ 6 Place QA mở trực tiếp trong Roblox Studio (Mục 25: 01..06):
--   01. build/TitanSync_WorldLab050.rbxlx (World Lab R01–R10 + toàn bộ 3 map + CitySim + Destruction + Ocean + Weather)
--   02. build/QA_Shanghai.rbxlx
--   03. build/QA_NewYork.rbxlx
--   04. build/QA_HaLong.rbxlx
--   05. build/QA_Hangar.rbxlx (Hangar 3D M01–M10 + 10 khu vực căn cứ N01–N10)
--   06. build/QA_Destruction.rbxlx (Sandbox phá hủy 6 cấp độ F01–F10 đang kích hoạt nổ/sụp đổ + mảnh vỡ pool)
-- Đồng thời xuất toàn bộ CSV cho ảnh render & video Nhóm T + 10 Prototype Nhóm D và đo ngân sách Part CLI!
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
        function obj:FindFirstChild(_) return nil end
        if kind == "Part" then table.insert(allParts, obj)
        elseif kind == "PointLight" or kind == "SpotLight" or kind == "SurfaceLight" then table.insert(allLights, obj) end
        return obj
    end

    local ws: any = { Name = "Workspace", Children = {} }
    function ws:FindFirstChild(_) return nil end
    local lighting: any = { Name = "Lighting", Children = {} }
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
        return vis, shadowP, shadowL, #allParts, created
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

local function writePlace(outPath: string, tagMap: string, camPos: any, camLook: any, fov: number, parts: { any }, lighting: any, markers: { any }?, isWorldLab: boolean?)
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

    local editModel = rb.Instance.new("Model")
    editModel.Name = "TS_EditOnly"
    editModel.Parent = world
    for i, src in ipairs(parts) do
        local p = rb.Instance.new("Part")
        p.Name = tagMap .. "_" .. i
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
    print(string.format("PASS QA place %s (%s): %d parts", outPath, tagMap, #parts))
end

local V = rb.Vector3.new
local metrics: any = {}

-- 1. SHANGHAI (Night + Sunset + Overcast Day + Blackout + CitySim + Destroyed sandbox!)
do
    local e = makeEnv()
    local Meta = e.req(clientFolder.WorldMeta)
    local SH = e.req(clientFolder.WorldShanghai)
    local CitySim = e.req(clientFolder.CitySimulation)
    local Dest = e.req(clientFolder.DestructionController)

    local built = SH.build(e.ws, true)
    local sim = CitySim.new(e.ws)
    sim.Step(0.6, V(0, 20, 90), "Cinema")
    local visNight, sp, sl, tot = e.collectVisible()
    writeCsv("reports/world050_shanghai_night.csv", V(0, 16, 152), V(0, 22, -260), 62, visNight)
    writePlace("build/QA_Shanghai.rbxlx", "Shanghai", V(0, 16, 152), V(0, 22, -260), 62, visNight, e.lighting, Meta.get("Shanghai").markers, false)
    writePlace("build/TitanSync_WorldLab050.rbxlx", "Shanghai", V(0, 16, 152), V(0, 22, -260), 62, visNight, e.lighting, Meta.get("Shanghai").markers, true)
    writePlace("build/TitanSync_World050_QA.rbxlx", "Shanghai", V(0, 16, 152), V(0, 22, -260), 62, visNight, e.lighting, Meta.get("Shanghai").markers, false)
    metrics.Shanghai_Living = { totalParts = tot, visibleParts = #visNight, shadowParts = sp, shadowLights = sl }

    -- Sunset & Day & Blackout CSVs
    built.setLighting("sunset", false)
    writeCsv("reports/world050_shanghai_sunset.csv", V(0, 16, 152), V(0, 22, -260), 62, (e.collectVisible()))
    built.setLighting("overcast_day", false)
    writeCsv("reports/world050_shanghai_day.csv", V(0, 16, 152), V(0, 22, -260), 62, (e.collectVisible()))
    built.setLighting("night_rain", false)
    built.setZonePower("Docks", false)
    built.setZonePower("Bridge", false)
    writeCsv("reports/world050_shanghai_blackout.csv", V(0, 16, 152), V(0, 22, -260), 62, (e.collectVisible()))
    built.reset()

    -- Sandbox Phá hủy (QA_Destruction.rbxlx): phá sập các tòa nhà The Bund + container + trụ đèn + bắn mảnh vỡ khói bụi!
    local dest = Dest.new(e.ws)
    dest.Register(built.destructibles)
    dest.SetBuildingDamage("SH_Bund_CustomsHouse", 4, V(-100, 22, 95), "Cinema")
    dest.CollapseBuilding("SH_Bund_DomeHall", V(-100, 22, 95), "Cinema")
    dest.ApplyImpact(V(-164, 7, -24), V(1, 0, 0), 160, 60, V(-100, 22, 95), "Cinema")
    dest.ApplyImpact(V(-88, 5, 79), V(1, 0, 0), 90, 25, V(-100, 22, 95), "Cinema")
    for _ = 1, 14 do dest.Step(0.04) end
    local visDest, dsp, dsl, dtot = e.collectVisible()
    writeCsv("reports/world050_shanghai_destroyed.csv", V(-84, 28, 108), V(-172, 16, 18), 64, visDest)
    writePlace("build/QA_Destruction.rbxlx", "Shanghai", V(-84, 28, 108), V(-172, 16, 18), 64, visDest, e.lighting, Meta.get("Shanghai").markers, true)
    metrics.QA_Destruction = { totalParts = dtot, visibleParts = #visDest, shadowParts = dsp, shadowLights = dsl, damagePct = dest.GetCityDamageReport().damagePercent }
end

-- 2. NEW YORK (Evacuation + Post-Battle + CitySim)
do
    local e = makeEnv()
    local Meta = e.req(clientFolder.WorldMeta)
    local NY = e.req(clientFolder.WorldNewYork)
    local CitySim = e.req(clientFolder.CitySimulation)
    local built = NY.build(e.ws, true)
    local sim = CitySim.new(e.ws)
    sim.SetAlertState("Evacuating")
    sim.Step(0.6, V(14, 22, 114), "Cinema")
    local vis, sp, sl, tot = e.collectVisible()
    writeCsv("reports/world050_newyork.csv", V(14, 22, 114), V(-12, 34, -220), 68, vis)
    writePlace("build/QA_NewYork.rbxlx", "NewYork", V(14, 22, 114), V(-12, 34, -220), 68, vis, e.lighting, Meta.get("NewYork").markers, false)
    metrics.NewYork_Living = { totalParts = tot, visibleParts = #vis, shadowParts = sp, shadowLights = sl }

    built.setCityPhase("post_battle", false)
    writeCsv("reports/world050_newyork_postbattle.csv", V(-38, 24, 116), V(38, 20, 42), 68, (e.collectVisible()))
end

-- 3. VỊNH HẠ LONG (20 biến thể karst + Làng nổi + Dawn Mist / Lite / Storm)
do
    local e = makeEnv()
    local Meta = e.req(clientFolder.WorldMeta)
    local HL = e.req(clientFolder.WorldHaLong)
    local built = HL.build(e.ws, true)
    local vis, sp, sl, tot = e.collectVisible()
    writeCsv("reports/world050_halong.csv", V(14, 22, 104), V(8, 18, -140), 66, vis)
    writePlace("build/QA_HaLong.rbxlx", "HaLong", V(14, 22, 104), V(8, 18, -140), 66, vis, e.lighting, Meta.get("HaLong").markers, false)
    metrics.HaLong_20Karst = { totalParts = tot, visibleParts = #vis, shadowParts = sp, shadowLights = sl }

    built.setWeather("sea_storm", false)
    writeCsv("reports/world050_halong_storm.csv", V(14, 22, 104), V(8, 18, -140), 66, (e.collectVisible()))
    built.setWeather("dawn_mist", true)
    writeCsv("reports/world050_halong_lite.csv", V(14, 22, 104), V(8, 18, -140), 66, (e.collectVisible()))
end

-- 4. HANGAR 3D & 10 KHU VỰC CĂN CỨ NGOÀI TRẬN (build/QA_Hangar.rbxlx)
do
    local e = makeEnv()
    local HF = e.req(clientFolder.HangarFacility)
    local built = HF.build(e.ws, true, true)
    built.OpenHangarDoors()
    local vis, sp, sl, tot = e.collectVisible()
    writeCsv("reports/world050_hangar3d.csv", V(28, 22, 34), V(0, 14, -18), 64, vis)
    writePlace("build/QA_Hangar.rbxlx", "Shanghai", V(28, 22, 34), V(0, 14, -18), 64, vis, { ClockTime = 6.0, Brightness = 2.0 }, nil, false)
    metrics.QA_Hangar3D = { totalParts = tot, visibleParts = #vis, shadowParts = sp, shadowLights = sl, baseRooms = built.GetState().baseRoomCount }
end

-- 5. 10 PROTOTYPE MỞ RỘNG NHÓM D (xuất CSV để Blender render 10 ảnh xem trước!)
do
    local e = makeEnv()
    local Protos = e.req(clientFolder.WorldPrototypes)
    metrics.Prototypes_D = {}
    for _, sp in ipairs(Protos.LIST) do
        local pe = makeEnv()
        local P = pe.req(clientFolder.WorldPrototypes)
        P.build(pe.ws, sp.id, true)
        local vis = pe.collectVisible()
        writeCsv("reports/world050_proto_" .. sp.id .. ".csv", V(18, 24, 118), V(0, 32, -260), 66, vis)
        metrics.Prototypes_D[sp.id] = #vis
    end
end

fs.writeFile("reports/world050_metrics.json", serde.encode("json", metrics, true))
print("PASS export_world050_qa: 6 QA .rbxlx places + all scene & 10 prototype CSVs exported!")
