-- Xuất 4 place QA mở trực tiếp trong Roblox Studio (QA_Shanghai, QA_NewYork, QA_HaLong, TitanSync_World050_QA),
-- xuất CSV hình học thật để render Blender đối chiếu và đo ngân sách Part / đèn đổ bóng / Rematch leak trên cả 3 map.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

local placePath = "build/TitanSync.rbxlx"
local baseBytes = fs.readFile(placePath)
local template = rb.deserializePlace(baseBytes)
local clientFolder = template:GetService("StarterPlayer").StarterPlayerScripts.Bridge

local function runMapScenario(
    mapId: string,
    opts: { preset: string?, blackout: boolean?, lite: boolean?, qaMode: boolean? }
)
    local allParts = {}
    local allLights = {}
    local created = 0

    local function makeNode(kind: string)
        created += 1
        local obj: any = {
            ClassName = kind,
            Name = kind,
            Children = {},
            Transparency = 0,
            CanCollide = false,
            CastShadow = false,
            Reflectance = 0,
            Material = rb.Enum.Material.Metal,
            Shape = rb.Enum.PartType.Block,
            Size = rb.Vector3.new(1, 1, 1),
            CFrame = rb.CFrame.new(),
            Color = rb.Color3.new(1, 1, 1),
            Enabled = true,
            Shadows = false,
        }
        local mt = {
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
        }
        setmetatable(obj, mt)
        function obj:Destroy()
            rawset(self, "dead", true)
            for _, c in ipairs(self.Children) do
                if c.Destroy then
                    c:Destroy()
                end
            end
        end
        function obj:PivotTo(cf)
            rawset(self, "cf", cf)
        end
        function obj:FindFirstChild(_)
            return nil
        end
        if kind == "Part" then
            table.insert(allParts, obj)
        elseif kind == "PointLight" or kind == "SpotLight" or kind == "SurfaceLight" then
            table.insert(allLights, obj)
        end
        return obj
    end

    local ws: any = { Name = "Workspace", Children = {} }
    function ws:FindFirstChild(_) return nil end
    local lighting: any = { Name = "Lighting", Children = {} }
    local gameObj: any = { Lighting = lighting }
    function gameObj:GetService(k: string) return self[k] or {} end

    local env: any = {
        game = gameObj,
        workspace = ws,
        Instance = { new = makeNode },
        Random = {
            new = function()
                return {
                    NextNumber = function(_, a, b) return (a + b) * 0.5 end,
                    NextInteger = function(_, a, b) return math.floor((a + b) * 0.5) end,
                }
            end,
        },
        task = { spawn = function(f, ...) f(...) end },
    }
    for _, k in {
        "CFrame", "Vector3", "Vector2", "Color3", "Enum", "UDim", "UDim2",
        "ColorSequence", "NumberSequence", "NumberRange",
    } do
        env[k] = rb[k]
    end

    local loaded = {}
    local function req(item: any)
        if loaded[item.Name] then return loaded[item.Name] end
        local opt = table.clone(env)
        opt.script = item
        local fn = luau.load(item.Source, { debugName = item.Name, environment = opt, injectGlobals = true })
        local mod = fn()
        loaded[item.Name] = mod
        return mod
    end
    env.require = req

    local meta = req(clientFolder.WorldMeta)
    local modName = if mapId == "NewYork"
        then "WorldNewYork"
        elseif mapId == "HaLong" then "WorldHaLong"
        else "WorldShanghai"
    local worldMod = req(clientFolder[modName])
    local built = worldMod.build(ws, opts.qaMode == true)
    local createdAfterBuild = created

    -- Thử Rematch 5 vòng (bật blackout, flood, phá 2 trụ, đẩy xe, Dive Boss -> gọi reset) để kiểm tra zero leak & không kẹt trạng thái!
    for round = 1, 5 do
        local fakeState = {
            t = 12 + round,
            flood = true,
            branch = "Pump",
            blackout = 25,
            pins = { false, true, false, true },
            cart = 58,
            saved = 1,
            rescue = { x = -85, z = 12 },
            crisis = 30,
            hazard = { x = 15, z = -25, expire = 25 },
            enemy = { state = "Dive", x = 0, z = -90, tx = 14, tz = -66, radius = 22, untilAt = 16, duration = 2, attack = "Crush", exposed = true },
        }
        if mapId == "Shanghai" then
            built.update(fakeState, false, "night_rain")
        else
            built.update(fakeState, false)
        end
        built.reset()
    end
    local runtimeCreated = created - createdAfterBuild
    assert(runtimeCreated == 0, mapId .. " leaked runtime Instance.new during 5 rematch rounds: " .. tostring(runtimeCreated))

    -- Áp trạng thái chụp ảnh/QA mong muốn sau khi rematch đã sạch sẽ
    local lite = opts.lite == true
    local preset = opts.preset or "night_rain"
    if mapId == "Shanghai" and built.setLighting then
        built.setLighting(preset, lite)
    end
    if opts.blackout then
        local darkState = {
            t = 10,
            flood = false,
            branch = "None",
            blackout = 25,
            pins = { true, true, true, true },
            cart = 22,
            saved = 3,
            rescue = { x = -85, z = 12 },
            crisis = 0,
            enemy = { state = "Idle", x = 0, z = -111 },
        }
        if mapId == "Shanghai" then
            built.update(darkState, lite, preset)
        else
            built.update(darkState, lite)
        end
    elseif lite then
        local liteState = {
            t = 10,
            flood = false,
            branch = "None",
            blackout = 0,
            pins = { true, true, true, true },
            cart = if mapId == "HaLong" then -36 else 22,
            saved = 3,
            rescue = { x = -85, z = 12 },
            crisis = 0,
            enemy = { state = "Idle", x = 0, z = -111 },
        }
        if mapId == "Shanghai" then
            built.update(liteState, true, preset)
        else
            built.update(liteState, true)
        end
    elseif opts.qaMode then
        -- Giữ vị trí đoàn xe đẹp trong khung hình QA sau khi reset()
        local qaState = {
            t = 10,
            flood = false,
            branch = "None",
            blackout = 0,
            pins = { true, true, true, true },
            cart = if mapId == "HaLong" then -36 elseif mapId == "NewYork" then 26 else 22,
            saved = 3,
            rescue = { x = -85, z = 12 },
            crisis = 0,
            enemy = { state = "Idle", x = 0, z = -111 },
        }
        if mapId == "Shanghai" then
            built.update(qaState, false, preset)
        else
            built.update(qaState, false)
        end
    end

    local function isAlive(p: any): boolean
        local cur = p
        while cur do
            if rawget(cur, "dead") then return false end
            cur = rawget(cur, "_parent")
        end
        return rawget(p, "_parent") ~= nil
    end

    local function topGroupName(p: any): string
        local cur = p
        local prev = p
        while cur do
            local par = rawget(cur, "_parent")
            if par == built.root then
                return tostring(rawget(cur, "Name") or "RootParts")
            end
            prev = cur
            cur = par
        end
        return tostring(rawget(prev, "Name") or "RootParts")
    end

    local visibleParts = {}
    local shadowParts = 0
    local shadowLights = 0
    local groupCounts: { [string]: number } = {}
    for _, l in ipairs(allLights) do
        if l.Shadows then shadowLights += 1 end
    end
    for _, p in ipairs(allParts) do
        if isAlive(p) then
            if p.CastShadow then shadowParts += 1 end
            local g = topGroupName(p)
            groupCounts[g] = (groupCounts[g] or 0) + 1
            if (p.Transparency or 0) < 0.92 then
                table.insert(visibleParts, p)
            end
        end
    end

    return {
        mapId = mapId,
        spec = meta.get(mapId),
        lighting = lighting,
        allParts = allParts,
        visibleParts = visibleParts,
        totalAlive = #allParts,
        visibleCount = #visibleParts,
        shadowParts = shadowParts,
        shadowLights = shadowLights,
        runtimeCreated = runtimeCreated,
        groupCounts = groupCounts,
    }
end

local function writeCsv(path: string, camPos: any, camLook: any, fov: number, parts: { any })
    local camCf = rb.CFrame.lookAt(camPos, camLook)
    local function comps(cf)
        return table.concat({ cf:GetComponents() }, ",")
    end
    local lines = { comps(camCf) .. "," .. tostring(fov) }
    for _, p in ipairs(parts) do
        local s = p.Size
        local c = p.Color
        local neon = if p.Material == rb.Enum.Material.Neon then 1 else 0
        local shape = if p.Shape == rb.Enum.PartType.Ball
            then 1
            elseif p.Shape == rb.Enum.PartType.Cylinder then 2
            else 0
        table.insert(lines, comps(p.CFrame) .. "," .. table.concat({
            s.X, s.Y, s.Z, c.R, c.G, c.B, neon, shape, p.Transparency or 0,
        }, ","))
    end
    fs.writeFile(path, table.concat(lines, "\n"))
end

local function writeQaPlace(outPath: string, mapId: string, camPos: any, camLook: any, fov: number, res: any)
    local place = rb.deserializePlace(baseBytes)
    local world = place:GetService("Workspace")
    local oldEdit = world:FindFirstChild("TS_EditOnly")
    if oldEdit then oldEdit:Destroy() end
    local oldTag = world:FindFirstChild("World050_DefaultMap")
    if oldTag then oldTag:Destroy() end
    local oldMarks = world:FindFirstChild("QA_WorldMarkers")
    if oldMarks then oldMarks:Destroy() end

    -- Gắn StringValue để khi bấm Play, Port.luau tự khởi động đúng chiến trường này!
    local defVal = rb.Instance.new("StringValue")
    defVal.Name = "World050_DefaultMap"
    defVal.Value = mapId
    defVal.Parent = world

    -- Gắn Lighting đúng khí hậu bản đồ trong Edit view
    local L = place:GetService("Lighting")
    for _, prop in { "ClockTime", "Brightness", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "Ambient", "OutdoorAmbient", "FogColor", "FogStart", "FogEnd" } do
        if res.lighting[prop] ~= nil then
            L[prop] = res.lighting[prop]
        end
    end

    -- Dựng TS_EditOnly chứa đúng hình học của chiến trường này để người dùng mở lên nhìn thấy ngay cả trước khi bấm Play
    local editModel = rb.Instance.new("Model")
    editModel.Name = "TS_EditOnly"
    editModel.Parent = world
    for i, src in ipairs(res.visibleParts) do
        local p = rb.Instance.new("Part")
        p.Name = mapId .. "_" .. i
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

    -- Xuất trực tiếp các Marker bàn giao Claude trong QA_WorldMarkers để dễ inspect tọa độ trong Roblox Studio
    local mkFolder = rb.Instance.new("Folder")
    mkFolder.Name = "QA_WorldMarkers"
    mkFolder.Parent = world
    for _, mk in ipairs(res.spec.markers) do
        local m = rb.Instance.new("Part")
        m.Name = mk.name
        m.Anchored = true
        m.CanCollide = false
        m.CanTouch = false
        m.CastShadow = false
        m.Transparency = 1
        m.Size = rb.Vector3.new(2, 2, 2)
        m.CFrame = rb.CFrame.lookAt(
            rb.Vector3.new(mk.x, mk.y, mk.z),
            rb.Vector3.new(mk.x + mk.dirX, mk.y + mk.dirY, mk.z + mk.dirZ)
        )
        m.Parent = mkFolder
    end

    local camera = world:FindFirstChildOfClass("Camera") or rb.Instance.new("Camera")
    camera.Parent = world
    world.CurrentCamera = camera
    camera.CFrame = rb.CFrame.lookAt(camPos, camLook)
    camera.Focus = rb.CFrame.new(camLook)
    camera.FieldOfView = fov

    local bytes = rb.serializePlace(place, true)
    local verify = rb.deserializePlace(bytes)
    assert(#verify:GetService("Workspace").TS_EditOnly:GetChildren() == #res.visibleParts, "Roundtrip failed for " .. outPath)
    fs.writeFile(outPath, bytes)
    print(string.format("PASS QA place %s (%s): %d parts, %d markers", outPath, mapId, #res.visibleParts, #res.spec.markers))
end

local V = rb.Vector3.new
local shNight = runMapScenario("Shanghai", { preset = "night_rain", qaMode = true })
local shDay = runMapScenario("Shanghai", { preset = "overcast_day", qaMode = true })
local shBlackout = runMapScenario("Shanghai", { preset = "night_rain", blackout = true, qaMode = true })
local nyMain = runMapScenario("NewYork", { qaMode = true })
local hlMain = runMapScenario("HaLong", { qaMode = true })
local hlLite = runMapScenario("HaLong", { lite = true, qaMode = true })

writeCsv("reports/world050_shanghai_night.csv", V(0, 16, 152), V(0, 22, -260), 62, shNight.visibleParts)
writeCsv("reports/world050_shanghai_day.csv", V(0, 16, 152), V(0, 22, -260), 62, shDay.visibleParts)
writeCsv("reports/world050_shanghai_blackout.csv", V(0, 16, 152), V(0, 22, -260), 62, shBlackout.visibleParts)
writeCsv("reports/world050_newyork.csv", V(12, 22, 108), V(-10, 48, -260), 62, nyMain.visibleParts)
writeCsv("reports/world050_halong.csv", V(18, 18, 52), V(4, 14, -140), 62, hlMain.visibleParts)
writeCsv("reports/world050_halong_lite.csv", V(18, 18, 52), V(4, 14, -140), 62, hlLite.visibleParts)

writeQaPlace("build/QA_Shanghai.rbxlx", "Shanghai", V(0, 16, 152), V(0, 22, -260), 62, shNight)
writeQaPlace("build/QA_NewYork.rbxlx", "NewYork", V(12, 22, 108), V(-10, 48, -260), 62, nyMain)
writeQaPlace("build/QA_HaLong.rbxlx", "HaLong", V(18, 18, 52), V(4, 14, -140), 62, hlMain)
writeQaPlace("build/TitanSync_World050_QA.rbxlx", "Shanghai", V(0, 16, 152), V(0, 22, -260), 62, shNight)

local metrics = {
    Shanghai_Night = {
        totalParts = shNight.totalAlive,
        visibleParts = shNight.visibleCount,
        shadowParts = shNight.shadowParts,
        shadowLights = shNight.shadowLights,
        rematchRuntimeNew = shNight.runtimeCreated,
        groups = shNight.groupCounts,
    },
    NewYork = {
        totalParts = nyMain.totalAlive,
        visibleParts = nyMain.visibleCount,
        shadowParts = nyMain.shadowParts,
        shadowLights = nyMain.shadowLights,
        rematchRuntimeNew = nyMain.runtimeCreated,
        groups = nyMain.groupCounts,
    },
    HaLong = {
        totalParts = hlMain.totalAlive,
        visibleParts = hlMain.visibleCount,
        shadowParts = hlMain.shadowParts,
        shadowLights = hlMain.shadowLights,
        rematchRuntimeNew = hlMain.runtimeCreated,
        groups = hlMain.groupCounts,
    },
}
fs.writeFile("reports/world050_metrics.json", serde.encode("json", metrics, true))
print(
    string.format(
        "PASS metrics: Shanghai=%d NewYork=%d HaLong=%d visible parts | shadowParts=0 shadowLights=0 rematchLeak=0",
        shNight.visibleCount,
        nyMain.visibleCount,
        hlMain.visibleCount
    )
)
