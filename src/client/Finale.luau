--!strict
-- The last seconds of a fight, told once: Victory, HeavyVictory, Defeat, Extraction. The server has already decided; nothing here waits for it or changes it.
-- The bodies are the ones that fought, with the wounds they have. The crews that brought the machine come back for it. Any key ends the scene.
local P = script.Parent
local Air, Deployment, City = require(P.DropAir) :: any, require(P.Deployment) :: any, require(P.CityLife) :: any
local V, F = Vector3.new, CFrame.new
local E: any = {}
E.__index = E

local function ease(k: number): number
    k = math.clamp(k, 0, 1)
    return k * k * (3 - 2 * k)
end
E.words = {
    Victory = { "MỤC TIÊU ĐÃ GỤC", "TARGET DOWN", "Tổ bay đang tới đón", "Recovery crews inbound" },
    HeavyVictory = { "THẮNG • HƯ HẠI NẶNG", "VICTORY • HEAVY DAMAGE", "Máy quỵ gối, lò giảm tải, chờ cẩu về nhà chứa", "Machine kneels, reactor throttled, awaiting lift" },
    Defeat = { "MẤT TÍN HIỆU", "SIGNAL LOST", "Buồng lái còn phản hồi, tổ cứu hộ xuất phát", "Cockpit still answering, rescue crews launched" },
    Extraction = { "RÚT LUI KHẨN CẤP", "EMERGENCY EXTRACTION", "Nhiệm vụ không giữ được, đưa máy ra khỏi vùng nguy hiểm", "Mission lost, pulling the machine out" },
} :: { [string]: { string } }

-- What the end looks like. hp: 0..1 of the pilot's machine.
function E.kind(status: string, hp: number): string
    if status == "Win" then return if hp < 0.38 then "HeavyVictory" else "Victory" end
    return if hp <= 0 then "Defeat" else "Extraction"
end
-- shots: { seconds, fov, function(k 0..1, s) -> place, look } ; s: me, foe (Vector3 on the ground), f, r (forward, right), h (height of the machine), head, chest
local SHOTS = {
    Victory = {
        -- far enough for the whole machine, crest included, between the two bars
        { 2.8, 50, function(k, s) return s.me:Lerp(s.foe, 0.35) + s.r * (48 - 5 * k) * s.h / 27 - s.f * (9 - 5 * k) + V(0, 3.6 + k, 0), s.me:Lerp(s.foe, 0.42) + V(0, s.h * 0.5, 0) end },
        { 2.4, 38, function(k, s) return s.head + s.f * (13 - 2 * k) + s.r * (7 - 3 * k) - V(0, 3.5, 0), s.head - V(0, 0.8, 0) end },
        { 3.6, 54, function(k, s) return s.me + s.f * (6 + 9 * k) - s.r * (31 - 3 * k) + V(0, 3 + 4 * ease(k), 0), s.me + V(0, s.h * (0.62 + 0.2 * ease(k)), 0) end },
    },
    HeavyVictory = {
        { 3, 50, function(k, s) return s.me + s.f * (27 - 4 * k) + s.r * 19 + V(0, 2.6, 0), s.me + V(0, s.h * (0.55 - 0.16 * ease(k * 1.3)), 0) end },
        { 2.4, 40, function(k, s) return s.chest + s.f * (18 - 2 * k) - s.r * (9 - 2 * k) - V(0, 2, 0), s.chest + V(0, 1, 0) end },
        { 4, 56, function(k, s) return s.me - s.f * (27 + 4 * k) + s.r * 15 + V(0, 9 + 12 * ease(k), 0), s.me + V(0, s.h * (0.6 + 0.25 * ease(k)), 0) end },
    },
    Defeat = {
        { 2.6, 50, function(k, s) return s.chest + s.r * (17 - 2 * k) + s.f * 9 + V(0, 1.6 - s.chest.Y + 0.6, 0), s.chest end },
        { 2.2, 40, function(k, s) return s.head + s.r * (8 - k) + s.f * 6 + V(0, 3.2, 0), s.head end },
        { 4, 58, function(k, s) return s.me - s.f * (16 + 6 * k) + s.r * 16 + V(0, 16 + 14 * ease(k), 0), s.me + V(0, 7 + 6 * k, 0) end },
    },
    Extraction = {
        { 2.6, 50, function(k, s) return s.me + s.f * (9 - 3 * k) + s.r * 25 + V(0, 3.4, 0), s.me + V(0, s.h * 0.6, 0) end },
        { 5, 56, function(k, s) return s.me - s.f * (24 + 7 * k) - s.r * 15 + V(0, 7 + 15 * ease(k), 0), s.me + V(0, s.h * (0.6 + 0.3 * ease(k)), 0) end },
    },
} :: { [string]: { any } }
E.shots = SHOTS
-- machine: which move the body plays, and when
local MOVES = { Victory = { { 1.9, "Triumph" } }, HeavyVictory = { { 0.25, "Kneel" } }, Defeat = {}, Extraction = { { 0.2, "Vent" } } } :: { [string]: { any } }

-- ctx: cam(cf, fov), sound() -> MechSound or nil
function E.new(ctx: any): any
    return setmetatable({ ctx = ctx, on = false, kind = "", t = 0 }, E)
end
function E.long(kind: string, short: boolean?): number
    local n = 0
    for i, s in SHOTS[kind] do
        if not short or i ~= 2 or #SHOTS[kind] < 3 then n += s[1] end
    end
    return n
end
function E:start(kind: string, o: any)
    self:stop()
    self.on, self.over, self.kind, self.t, self.done, self.less, self.short = true, false, kind, 0, 0, o.less == true, o.short == true
    self.list = {}
    for i, s in SHOTS[kind] do
        if not self.short or i ~= 2 or #SHOTS[kind] < 3 then table.insert(self.list, s) end
    end
    self.long = E.long(kind, self.short)
    self.signs = {} -- what is written in the air for the pilot does not belong in the picture
    if self.ctx.gui then
        for _, x in workspace:GetDescendants() do
            if x:IsA("BillboardGui") and x.Enabled then
                x.Enabled = false
                table.insert(self.signs, x)
            end
        end
    end
    self:title(E.words[kind])
end
-- Two bars and two lines over the whole screen, and how to leave.
function E:title(w: { string }?)
    if self.gui then
        self.gui:Destroy()
        self.gui = nil
    end
    local host = self.ctx.gui
    if not w or not host then return end
    local gui = Instance.new("ScreenGui")
    gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "TitanFinale", true, 40, false
    local function bar(y: number)
        local b = Instance.new("Frame")
        b.BackgroundColor3, b.BorderSizePixel = Color3.new(0, 0, 0), 0
        b.AnchorPoint, b.Position, b.Size, b.Parent = Vector2.new(0, y), UDim2.fromScale(0, y), UDim2.fromScale(1, 0.095), gui
        return b
    end
    bar(0)
    local low = bar(1)
    local function line(text: string, size: number, at: UDim2, color: Color3, right: boolean?)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency, l.Text, l.TextSize, l.TextColor3 = 1, text, size, color
        l.Font = if size > 13 then Enum.Font.GothamBold else Enum.Font.Gotham
        l.TextXAlignment = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
        l.Position, l.Size, l.Parent = at, UDim2.new(0.6, 0, 0, size + 6), low
        return l
    end
    local en = self.ctx.lang ~= nil and self.ctx.lang() == "en"
    local lens = workspace.CurrentCamera
    local tall = (if lens then lens.ViewportSize.Y else 720) * 0.095 -- a phone's bar holds smaller words
    line(if en then w[2] else w[1], math.min(20, math.floor(tall * 0.36)), UDim2.new(0.03, 0, 0.12, 0), Color3.fromRGB(236, 240, 242))
    line(if en then w[4] else w[3], math.min(13, math.floor(tall * 0.27)), UDim2.new(0.03, 0, 0.56, 0), Color3.fromRGB(160, 170, 178))
    local b = Instance.new("TextButton")
    b.Name, b.Text, b.TextSize, b.Font, b.TextColor3 = "Pass", if en then "SKIP" else "BỎ QUA", 14, Enum.Font.GothamBold, Color3.fromRGB(210, 218, 222)
    b.BackgroundTransparency, b.AnchorPoint, b.Position, b.Size, b.Parent = 1, Vector2.new(1, 0.5), UDim2.fromScale(0.98, 0.5), UDim2.new(0, 120, 1, 0), low
    b.Activated:Connect(function() self:skip() end)
    gui.Parent = host
    self.gui = gui
end
-- A house may stand where the camera wants to be: it comes nearer to the machine until it is outside.
local function clear(at: Vector3, to: Vector3): Vector3
    local town = City.active
    if not town then return at end
    for i = 0, 9 do
        local p = at:Lerp(to, i * 0.09)
        local free = true
        for _, h in town.houses do
            if h.state < 4 and math.abs(p.X - h.x) < h.w / 2 + 3 and math.abs(p.Z - h.z) < h.d / 2 + 3 and p.Y < h.h + 3 then
                free = false
                break
            end
        end
        if free then return p end
    end
    return at:Lerp(to, 0.8)
end
-- actor, beast: the bodies as drawn. Keeps the last shot when the scene is over, until the pilot leaves.
function E:step(dt: number, actor: any, beast: any)
    if not self.on then return end
    self.t += dt
    local t = self.t
    for i, m in MOVES[self.kind] do
        if t >= m[1] and self.done < i then
            self.done = i
            if actor.ready and actor.play then actor.play(m[2]) end
        end
    end
    local me = V(actor.x, 0, actor.z)
    local foe = if beast then V(beast.x, 0, beast.z) else me + V(0, 0, -20)
    local dir = foe - me
    local f = if dir.Magnitude > 1 then dir.Unit else V(0, 0, -1)
    if actor.ready then
        local y = actor.loco.yaw
        f = V(-math.sin(y), 0, -math.cos(y))
    end
    local size = actor.size or 1
    local pose = actor.ready and actor.loco.pose or {}
    local s = {
        me = me, foe = if (foe - me).Magnitude < 34 then foe else me + f * 24, f = f, r = f:Cross(V(0, 1, 0)), h = 27 * size,
        head = if pose.Head then pose.Head.Position + V(0, 1.4, 0) else me + V(0, 24 * size, 0), chest = if pose.Torso then pose.Torso.Position + V(0, 1.6, 0) else me + V(0, 17 * size, 0),
    }
    local left, i = t, 1
    while i < #self.list and left > self.list[i][1] do
        left -= self.list[i][1]
        i += 1
    end
    local shot = self.list[i]
    local k = left / shot[1]
    if k > 1 then k = 1 + (1 - math.exp(-(k - 1) * 0.5)) * 0.5 end -- a slow drift behind the report
    local at, look = shot[3](k, s)
    at = clear(V(at.X, math.max(if Air.sea and Air.sea() then Air.sea() + 1.5 else 1.4, at.Y), at.Z), me + V(0, 12, 0))
    self.ctx.cam(CFrame.lookAt(at, look), shot[2])

    -- the crews come for it in the last shot
    local last = self.long - self.list[#self.list][1]
    if t > last - 0.4 and actor.ready and pose.Torso then
        if not self.air then
            self.air = Air.new(self.less)
            self.air:Initialize({ wet = false, waterY = 0, robots = {} })
            self.air:come(self.list[#self.list][1] * 0.9)
        end
        local l = Deployment.lift[actor.name] or Deployment.lift.Gipsy
        local hooks = {}
        for n = 1, 4 do
            local back = n > 2
            hooks[n] = pose.Torso * F((if n % 2 == 1 then -1 else 1) * l[1] * size, (if back then l[4] else l[2]) * size, (if back then l[5] else l[3]) * size)
        end
        self.air:fly(dt, hooks, 0, f)
    end
    if t >= self.long and not self.over then
        self.over = true
        self:title(nil)
    end
end
-- The report may be read now: at the end, or when the pilot has seen enough.
function E:skip()
    if self.on and not self.over then
        self.over = true
        self.t = math.max(self.t, self.long)
        self:title(nil)
    end
end
function E:stop()
    if self.air then
        self.air:Destroy()
        self.air = nil
    end
    self:title(nil)
    for _, x in self.signs or {} do x.Enabled = true end
    self.signs = nil
    self.on, self.over = false, false
end
return E
