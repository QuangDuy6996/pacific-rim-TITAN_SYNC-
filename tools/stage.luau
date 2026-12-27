-- Bake a removable Studio edit view, using the exact same transforms as the real client.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local file = "build/TitanSync.rbxlx"
local place = rb.deserializePlace(fs.readFile(file))
local world = place:GetService("Workspace")
local old = world:FindFirstChild("TS_EditOnly")
if old then
    old:Destroy()
end
local model = rb.Instance.new("Model")
model.Name = "TS_EditOnly"
model.Parent = world
local camera = world:FindFirstChildOfClass("Camera") or rb.Instance.new("Camera")
camera.Parent = world
world.CurrentCamera = camera
local n = 0
for _, line in string.split(fs.readFile("reports/duel.csv"), "\n") do
    if #line == 0 then
        continue
    end
    local row = {}
    for _, x in string.split(line, ",") do
        table.insert(row, tonumber(x))
    end
    local cf = rb.CFrame.new(table.unpack(row, 1, 12))
    if #row == 13 then
        camera.CFrame = cf
        camera.Focus = cf * rb.CFrame.new(0, 0, -65)
        camera.FieldOfView = row[13]
    elseif cf.Position.Y >= -5 then
        local p = rb.Instance.new("Part")
        p.Name = "Harbor_" .. n
        p.Anchored = true
        p.CanCollide = false
        p.CanTouch = false
        p.CastShadow = false
        p.Size = rb.Vector3.new(row[13], row[14], row[15])
        p.CFrame = cf
        p.Color = rb.Color3.new(row[16], row[17], row[18])
        p.Material = if row[19] == 1 then rb.Enum.Material.Neon else rb.Enum.Material.Metal
        p.Shape = ({ rb.Enum.PartType.Block, rb.Enum.PartType.Ball, rb.Enum.PartType.Cylinder })[row[20] + 1]
        if row[20] == 2 then
            p.Transparency = 0.62
        end
        p.Parent = model
        n += 1
    end
end
assert(n > 300)
local bytes = rb.serializePlace(place, true)
local check = rb.deserializePlace(bytes)
assert(#check:GetService("Workspace").TS_EditOnly:GetChildren() == n)
fs.writeFile(file, bytes)
print("PASS edit view", n, "parts")
