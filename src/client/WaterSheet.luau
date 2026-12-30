--!strict
--!native
-- The surface of the sea round the fight, as a field of heights: what moves in the water lifts it ahead, sinks it behind, and the waves run out by themselves and go on
-- after the body has turned. The sheet lies a little under the water of the terrain, so only what is really raised is seen. Part of BodyWater, which feeds it.
-- Pure numbers without an engine (tests/water080.luau); one mesh with one, made once and moved, never made again.
local W: any = {}
W.__index = W
local V, F = Vector3.new, CFrame.new
local N, STEP = 38, 3 -- cells a side, studs a cell: 114 studs
local PACE, FADE, TICK = 15, 1.1, 1 / 30 -- how fast a wave runs, how fast it dies, one step
local HIGH = 5.5
local LOW = 0.3 -- how deep under the terrain's water the sheet rests
local W1 = N + 1

function W.new(parent: Instance?): any
    local self: any = setmetatable({ h = table.create(W1 * W1, 0), v = table.create(W1 * W1, 0), foam = table.create(W1 * W1, 0), shown = table.create(W1 * W1, 0), x = 0, z = 0, level = 0, left = 0, alive = 0 }, W)
    if parent then self:make(parent) end
    return self
end
local function at(i: number, j: number): number
    return j * W1 + i + 1
end
function W:clear()
    for i = 1, W1 * W1 do self.h[i], self.v[i], self.foam[i] = 0, 0, 0 end
    self.alive = 0
end
-- Keeps the fight in the middle: the window moves by whole cells and what lies in it stays where it is in the world.
function W:centre(x: number, z: number, level: number)
    self.level = level
    local di, dj = math.round((x - self.x) / STEP), math.round((z - self.z) / STEP)
    if math.abs(di) < 4 and math.abs(dj) < 4 then return end
    self.x += di * STEP
    self.z += dj * STEP
    if math.abs(di) > N or math.abs(dj) > N then self:clear() return end
    for _, name in { "h", "v", "foam" } do
        local old, new = self[name], table.create(W1 * W1, 0)
        for j = math.max(1, -dj), math.min(N - 1, N - dj) do -- the rim stays at rest: nothing works on it, and what is left there would grow
            for i = math.max(1, -di), math.min(N - 1, N - di) do new[at(i, j)] = old[at(i + di, j + dj)] end
        end
        self[name] = new
    end
    self.all = true
end
-- Something of radius r that goes through the water at (vx, vz) studs a second: the water piles up before it and falls away behind.
function W:drive(x: number, z: number, vx: number, vz: number, r: number, dt: number)
    local fast = math.sqrt(vx * vx + vz * vz)
    if fast < 0.6 then return end
    local ux, uz = vx / fast, vz / fast
    local crest = math.min(2.8, 0.14 * fast) * math.clamp(r / 3.5, 0.35, 1.3)
    local soon = 1 - math.exp(-9 * dt)
    local reach = r + STEP
    local ci, cj, n = (x - self.x) / STEP + N / 2, (z - self.z) / STEP + N / 2, math.ceil(reach / STEP) + 1
    for j = math.max(1, math.floor(cj) - n), math.min(N - 1, math.ceil(cj) + n) do
        for i = math.max(1, math.floor(ci) - n), math.min(N - 1, math.ceil(ci) + n) do
            local dx, dz = (i - ci) * STEP, (j - cj) * STEP
            local d = math.sqrt(dx * dx + dz * dz)
            if d < reach + STEP then
                local along = (dx * ux + dz * uz) / reach
                local k = at(i, j)
                local want = along * (1 - (d / (reach + STEP)) ^ 2) * 2.6 * crest
                if want * self.h[k] < 0 or math.abs(want) > math.abs(self.h[k]) then self.h[k] += (want - self.h[k]) * soon end -- the body holds the water up; it does not pump it
            end
        end
    end
    self.alive = 6
end
-- Something falls in (force above 0) : a hole, and the rim that runs away from it.
function W:drop(x: number, z: number, force: number, r: number)
    local ci, cj, n = (x - self.x) / STEP + N / 2, (z - self.z) / STEP + N / 2, math.ceil(r * 1.6 / STEP) + 1
    for j = math.max(1, math.floor(cj) - n), math.min(N - 1, math.ceil(cj) + n) do
        for i = math.max(1, math.floor(ci) - n), math.min(N - 1, math.ceil(ci) + n) do
            local d = math.sqrt((i - ci) ^ 2 + (j - cj) ^ 2) * STEP / r
            local k = at(i, j)
            self.h[k] = math.clamp(self.h[k] + force * (if d < 1 then -(1 - d * d) else math.max(0, (d - 1) * (1.6 - d) * 6)), -HIGH, HIGH)
            if d < 1.6 then self.foam[k] = math.min(1, self.foam[k] + force * 0.3) end
        end
    end
    self.alive = 6
end
function W:tick()
    local h, v, foam = self.h, self.v, self.foam
    local rest = if self.alive < 2 then 0.9 else 0.998 -- the last of it lies down before the sheet is put away
    local c, keep, dry = (PACE / STEP) ^ 2 * TICK, math.exp(-FADE * TICK), math.exp(-0.42 * TICK)
    for j = 1, N - 1 do
        local edgeJ = math.min(j, N - j)
        for i = 1, N - 1 do
            local k = j * W1 + i + 1
            local e = math.min(edgeJ, i, N - i)
            v[k] = (v[k] + (h[k - 1] + h[k + 1] + h[k - W1] + h[k + W1] - 4 * h[k]) * c) * (if e < 5 then keep * (0.8 + e * 0.04) else keep) -- the rim swallows, so nothing comes back from a sea that has no wall there
        end
    end
    for k = 1, W1 * W1 do
        local y = math.clamp(h[k] + v[k] * TICK, -HIGH, HIGH)
        h[k] = y * rest
        foam[k] = math.min(1, foam[k] * dry + math.max(0, y - 0.7) * TICK * 1.6)
    end
end
function W:step(dt: number)
    if self.alive <= 0 then return end
    self.alive -= dt
    self.left = math.min(self.left + dt, 4 * TICK)
    local new = false
    while self.left >= TICK do
        self.left -= TICK
        self:tick()
        new = true
    end
    if self.alive <= 0 then self:clear() new = true end
    if new and self.mesh then self:show() end
end
-- How much higher the sea stands here than at rest.
function W:height(x: number, z: number): number
    local i, j = (x - self.x) / STEP + N / 2, (z - self.z) / STEP + N / 2
    if i < 0 or j < 0 or i >= N or j >= N then return 0 end
    local a, b = math.floor(i), math.floor(j)
    local u, w = i - a, j - b
    local h = self.h
    return (h[at(a, b)] * (1 - u) + h[at(a + 1, b)] * u) * (1 - w) + (h[at(a, b + 1)] * (1 - u) + h[at(a + 1, b + 1)] * u) * w
end

-- ---- with an engine ---------------------------------------------------------------------------------------------------------------------------------------
local DEEP, FOAM = Color3.fromRGB(58, 122, 114), Color3.fromRGB(214, 228, 226) -- a crest lets the light through: paler than the sea under it
function W:make(parent: Instance)
    local ok, Assets = pcall(function() return game:GetService("AssetService") :: any end)
    if not ok or typeof(Assets) ~= "Instance" then return end
    task.spawn(function()
        local fine, why = pcall(require(script.Parent.MeshTurn) :: any, function()
            local mesh = Assets:CreateEditableMesh()
            if not mesh then error("no room for a mesh") end
            local ids, tints = {}, {}
            for j = 0, N do
                for i = 0, N do
                    local k = at(i, j)
                    ids[k] = mesh:AddVertex(V((i - N / 2) * STEP, if k == 1 then HIGH + 1 elseif k == W1 * W1 then -HIGH - 1 else 0, (j - N / 2) * STEP)) -- two corners tell the engine how high it may ever be
                    tints[k] = mesh:AddColor(DEEP, 0)
                end
            end
            for j = 0, N - 1 do
                for i = 0, N - 1 do
                    local a, b, c, d = at(i, j), at(i + 1, j), at(i, j + 1), at(i + 1, j + 1)
                    for _, t in { { a, c, b }, { b, c, d } } do
                        mesh:SetFaceColors(mesh:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]]), { tints[t[1]], tints[t[2]], tints[t[3]] })
                    end
                end
            end
            local loose = mesh
            mesh = Assets:CreateEditableMeshAsync((Content :: any).fromObject(loose), { FixedSize = true })
            loose:Destroy()
            if not mesh then error("no room for the finished mesh") end
            ids, tints = mesh:GetVertices(), mesh:GetColors() -- in the order they were made
            local part = Assets:CreateMeshPartAsync((Content :: any).fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
            part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = "WaterSheet", true, false, false, false, false
            part.Material, part.Color, part.Reflectance = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), 0.08
            part.Transparency = 0.02 -- only then does the engine heed how clear each point is (tried in Studio; glass turns black)
            part.CFrame = F(0, -300, 0)
            if not parent.Parent then part:Destroy() mesh:Destroy() return nil end
            part.Parent = parent
            part.Destroying:Once(function() mesh:Destroy() end)
            self.mesh, self.part, self.ids, self.tints, self.all = mesh, part, ids, tints, true
            return part
        end, function() return parent.Parent == nil end)
        if not fine then warn("WaterSheet: " .. tostring(why)) end
    end)
end
function W:show()
    local mesh, h, shown, foam = self.mesh, self.h, self.shown, self.foam
    if self.alive <= 0 then
        self.part.CFrame = F(0, -300, 0)
        return
    end
    self.part.CFrame = F(self.x, self.level - LOW, self.z)
    for j = 0, N do
        for i = 0, N do
            local k = j * W1 + i + 1
            if self.all or math.abs(h[k] - shown[k]) > 0.04 then
                shown[k] = h[k]
                mesh:SetPosition(self.ids[k], V((i - N / 2) * STEP, h[k], (j - N / 2) * STEP))
                mesh:SetColor(self.tints[k], DEEP:Lerp(FOAM, foam[k] * 0.85))
                mesh:SetColorAlpha(self.tints[k], math.clamp((h[k] - LOW - 0.1) / 1.1, 0, 0.55 + 0.4 * foam[k])) -- a low wave melts into the sea, no hard edge
            end
        end
    end
    self.all = false
end
return W
