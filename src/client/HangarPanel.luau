--!strict
-- What the bay tells the pilot: the report of the last fight, how the repair goes, and the steps before a match. Every number comes from the server's data.
local P = script.Parent
local Titan = game:GetService("ReplicatedStorage"):WaitForChild("Titan")
local C, Parts = require(Titan.Config) :: any, require(Titan.MechParts) :: any
local Theme, Plan = require(P.HudTheme) :: any, require(P.RepairPlan) :: any
local col = Theme.color
local M = {}
M.maps = { Shanghai = "THƯỢNG HẢI", NewYork = "NEW YORK", HaLong = "VỊNH HẠ LONG" } :: { [string]: string }
M.cinema = { [0] = "BỎ QUA", "CHƠI LẠI NHANH", "NGẮN", "ĐẦY ĐỦ" } :: { [number]: string }
local RESULT = { Win = { "CHIẾN THẮNG", col.emerald }, Loss = { "THẤT BẠI", col.red }, Lost = { "THẤT BẠI", col.red }, Lose = { "THẤT BẠI", col.red }, Left = { "RÚT KHỎI TRẬN", col.amber } } :: { [string]: any }
local STATE = { "MỚI", "XÂY XÁT", "HỎNG VỪA", "HỎNG NẶNG", "NGUY KỊCH", "MẤT CHỨC NĂNG" }
local PHASE = { Found = "ĐÃ TÌM THẤY TRẬN", Clear = "THU GIÀN • THÁO ỐNG CẤP", Sync = "ĐỒNG BỘ THẦN KINH", Startup = "KHỞI ĐỘNG", Launch = "XUẤT KÍCH", RoofOpening = "MỞ CỬA TRỜI", CableLowering = "TRỰC THĂNG HẠ CÁP", CableAttached = "KHÓA MÓC TREO", LoadTransfer = "CHUYỂN TẢI LÊN CÁP", VerticalLift = "NHẤC THẲNG ĐỨNG", RoofClear = "ĐÃ QUA MÁI", Drop = "TRIỂN KHAI", Done = "SẴN SÀNG" } :: { [string]: string }

local function heat(v: number): Color3
    return if v > 0.9 then col.emerald elseif v > 0.7 then col.cyan elseif v > 0.45 then col.amber elseif v > 0.2 then col.red else col.critical
end
-- on(key, value): "Home", "Skip", "Focus" (part name), "PrepSkip", "Cinema"
function M.new(on: (string, any) -> ()): any
    local gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ZIndexBehavior = "TitanHangar", false, true, 14, Enum.ZIndexBehavior.Sibling
    local dark = Instance.new("Frame")
    dark.Size, dark.BackgroundColor3, dark.BackgroundTransparency, dark.BorderSizePixel, dark.Active, dark.Parent = UDim2.fromScale(1, 1), Color3.new(0, 0, 0), 1, 0, false, gui
    local function sheet(anchor: Vector2): Frame
        local f = Theme.box(gui, 0, 0, 1280, 720, col.ink, 1)
        f.AnchorPoint, f.Position = anchor, UDim2.fromScale(anchor.X, anchor.Y)
        return f
    end
    local left, mid = sheet(Vector2.new(0, 0.5)), sheet(Vector2.new(0.5, 0.5))
    left.Name, mid.Name = "Left", "Mid"
    local scales = {}
    for _, f in { left, mid } do
        local s = Instance.new("UIScale")
        s.Parent = f
        table.insert(scales, s)
    end
    local function click(k: string, v: any?): (string, any) -> ()
        return function() on(k, v) end
    end

    -- the report
    local rep = Theme.panel(left, 28, 44, 430, 632, col.cyan, 0.16, 8, "left")
    Theme.label(rep, 20, 12, 390, 16, "POST-BATTLE DIAGNOSTICS", 12, col.cyan)
    Theme.label(rep, 20, 30, 300, 30, "CHẨN ĐOÁN SAU TRẬN", 23, col.light)
    local result = Theme.label(rep, 20, 62, 390, 18, "", 13, col.muted)
    local whole = Theme.label(rep, 316, 26, 94, 36, "", 28, col.light, "right")
    local rows = {}
    for i = 1, 8 do
        local y = 88 + (i - 1) * 43
        local b = Theme.button(rep, 18, y, 394, 39, "", "Focus", i, "ghost", function() end, nil) :: TextButton
        b.AutoButtonColor = true
        local name = Theme.label(b, 12, 3, 170, 18, "", 13, col.light)
        local state = Theme.label(b, 182, 3, 140, 18, "", 11, col.muted)
        local num = Theme.label(b, 326, 3, 56, 18, "", 14, col.light, "right")
        local g = Theme.box(b, 12, 26, 370, 5, col.glass, 0.2, 2)
        local was = Theme.box(g, 0, 0, 0, 5, col.red, 0.45, 2)
        local fill = Theme.box(g, 0, 0, 0, 5, col.cyan, 0, 2)
        rows[i] = { b = b, name = name, state = state, num = num, was = was, fill = fill, part = nil :: string? }
        b.Activated:Connect(function() on("Focus", rows[i].part) end)
    end
    local more = Theme.label(rep, 20, 434, 390, 16, "", 11, col.dim)
    local job = Theme.box(rep, 18, 454, 394, 100, col.glass, 0.35, 6)
    local jobTitle = Theme.label(job, 12, 8, 280, 18, "", 14, col.amber)
    local jobTime = Theme.label(job, 292, 8, 90, 18, "", 13, col.light, "right")
    local jobStep = Theme.label(job, 12, 28, 370, 18, "", 13, col.light)
    local dots = {}
    for i = 1, 6 do dots[i] = Theme.box(job, 12 + (i - 1) * 62, 52, 56, 5, col.slate, 0, 2) end
    local total = Theme.box(job, 12, 80, 370, 8, col.glass, 0, 3)
    local totalFill = Theme.box(total, 0, 0, 0, 8, col.cyan, 0, 3)
    Theme.label(job, 12, 62, 370, 14, "TOÀN BỘ", 10, col.dim)
    rep.Name = "Report"
    local finish = Theme.button(rep, 18, 566, 192, 48, "HOÀN TẤT NGAY", "Skip", 0, "secondary", click("Skip"), nil) :: TextButton
    local home = Theme.button(rep, 220, 566, 192, 48, "VỀ SẢNH", "Home", 0, "primary", click("Home"), nil) :: TextButton
    finish.Name, home.Name = "Finish", "Home"

    -- the lobby while the crew still works: one small line to come back to it
    local chip = Theme.button(mid, 520, 640, 240, 42, "", "Open", 0, "secondary", click("Open"), nil) :: TextButton
    local cinema = Theme.button(mid, 528, 64, 220, 34, "", "Cinema", 0, "ghost", click("Cinema"), nil) :: TextButton

    -- before a match
    local card = Theme.panel(mid, 340, 250, 600, 200, col.cyan, 0.1, 8, "top")
    local cardTop = Theme.label(card, 0, 18, 600, 18, "MATCH FOUND", 13, col.cyan, "center")
    local cardTitle = Theme.label(card, 0, 38, 600, 44, "ĐÃ TÌM THẤY TRẬN", 34, col.light, "center")
    local cardMap = Theme.label(card, 0, 94, 600, 22, "", 17, col.amber, "center")
    local cardWho = Theme.label(card, 0, 122, 600, 20, "", 14, col.light, "center")
    local cardMate = Theme.label(card, 0, 148, 600, 20, "", 13, col.muted, "center")
    local strip = Theme.box(mid, 390, 628, 500, 58, col.panel, 0.25, 8)
    local stripText = Theme.label(strip, 18, 8, 300, 20, "", 14, col.light)
    local stripBar = Theme.box(strip, 18, 36, 340, 6, col.glass, 0, 3)
    local stripFill = Theme.box(stripBar, 0, 0, 0, 6, col.cyan, 0, 3)
    local pass = Theme.button(strip, 378, 9, 108, 40, "BỎ QUA", "PrepSkip", 0, "secondary", click("PrepSkip"), nil) :: TextButton
    chip.Name, cinema.Name, strip.Name, pass.Name = "Chip", "Cinema", "Strip", "Pass"
    -- two minds, one machine: how far each pilot is, as the server says
    local sync = Theme.box(mid, 290, 470, 700, 130, col.panel, 0.3, 8)
    Theme.stroke(sync, col.cyan, 1, 0.6)
    local minds = {}
    for i = 1, 2 do
        local x = if i == 1 then 24 else 364
        minds[i] = { name = Theme.label(sync, x, 14, 312, 20, "", 15, col.light, if i == 1 then "left" else "right"), state = Theme.label(sync, x, 36, 312, 16, "", 12, col.muted, if i == 1 then "left" else "right"), bars = {} :: { Frame } }
        for k = 1, 16 do minds[i].bars[k] = Theme.box(sync, x + (k - 1) * 19.6, 66, 15, 26, col.slate, 0, 2) end
    end
    local bridge = Theme.label(sync, 0, 102, 700, 18, "", 13, col.cyan, "center")
    local ready = Theme.panel(mid, 533, 150, 400, 84, col.emerald, 0.12, 8, "top")
    Theme.label(ready, 0, 14, 400, 34, "SYSTEM READY", 28, col.emerald, "center")
    Theme.label(ready, 0, 52, 400, 18, "HỆ THỐNG SẴN SÀNG", 13, col.light, "center")

    gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local self: any = { gui = gui, order = nil, rev = nil }
    -- v: what HangarLive:step returned. o: { home, focus, cinema, chat = names }. Returns true while the lobby menu has to stand back.
    function self.show(v: any, o: any): boolean
        local size = workspace.CurrentCamera.ViewportSize
        local k = math.max(0.45, math.min(size.X / 1280, size.Y / 720))
        for _, s in scales do s.Scale = k end
        local prep = v and v.state == "Prep"
        local snap = v and v.snap
        local working = snap ~= nil and (v.state == "Repair" or v.state == "Return" or v.state == "Check")
        rep.Visible = working and not o.home and not o.photo
        chip.Visible = working and o.home and not o.photo
        cinema.Visible = not prep and not working and not o.photo and v ~= nil and v.state == "Idle"
        cinema.Text = "TRƯỚC TRẬN: " .. M.cinema[o.cinema]
        ready.Visible = v ~= nil and v.state == "Ready" and not o.photo
        card.Visible = prep and v.phase == "Found"
        strip.Visible = prep
        sync.Visible = prep and v.phase == "Sync"
        dark.BackgroundTransparency = 1 - (if v and v.dark then v.dark else 0)
        if working then
            if self.rev ~= snap.MatchId then
                self.rev = snap.MatchId
                self.order = {}
                for part, p in snap.PartDamage do table.insert(self.order, { part, p.Integrity / math.max(1, p.MaximumIntegrity), #p.MissingPanels }) end
                table.sort(self.order, function(a, b) -- worst first; equal ones by name, or the sort has no order to follow
                    local x, y = a[2] - a[3] * 0.2, b[2] - b[3] * 0.2
                    return if x ~= y then x < y else a[1] < b[1]
                end)
                local r = RESULT[snap.MatchResult] or RESULT.Left
                result.Text = `{r[1]}  •  {string.upper(C.modes[snap.MissionId] or "")}  •  {M.maps[snap.MapId] or ""}`
                result.TextColor3 = r[2]
            end
            local heal = if v.now then v.now.heal else {}
            local sum, n = 0, 0
            for i, r in rows do
                local e = self.order[i]
                r.b.Visible, r.part = e ~= nil, e and e[1]
                if e then
                    local now = if v.state == "Check" then 1 else Plan.health(snap, e[1], heal[e[1]] or 0)
                    r.name.Text = Parts.name[e[1]] or e[1]
                    r.num.Text = `{math.floor(now * 100 + 0.5)}%`
                    r.state.Text = if now >= 0.995 then "ĐÃ SỬA" elseif e[3] > 0 and (heal[e[1]] or 0) < 1 then "MẤT TẤM GIÁP" else STATE[Parts.level(now * 100)]
                    r.was.Size, r.fill.Size = UDim2.fromOffset(370 * e[2], 5), UDim2.fromOffset(370 * now, 5)
                    r.fill.BackgroundColor3, r.num.TextColor3 = heat(now), heat(now)
                    local busy = v.now and v.now.current and v.now.current.Part == e[1]
                    r.b.BackgroundColor3 = if o.focus == e[1] then col.slateHi elseif busy then col.slate else col.panel
                end
            end
            for _, e in self.order do
                sum += if v.state == "Check" then 1 else Plan.health(snap, e[1], heal[e[1]] or 0)
                n += 1
            end
            local all = (sum + #Parts.list - n) / #Parts.list
            whole.Text, whole.TextColor3 = `{math.floor(all * 100 + 0.5)}%`, heat(all)
            more.Text = if #self.order > 8 then `+{#self.order - 8} bộ phận khác xây xát nhẹ` elseif #self.order == 0 then "Không có hư hại" else "Chạm vào một bộ phận để xem gần"
            local now = v.now
            local cur = now and now.current
            local w = cur and (now.work or Plan.work[cur.Work])
            jobTitle.Text = if v.state == "Return" then "ĐƯA MÁY VỀ KHOANG" elseif v.state == "Check" then "KIỂM TRA SAU SỬA CHỮA" elseif w then `{w.title}  •  {string.upper(Parts.name[cur.Part] or cur.Part)}` else ""
            jobStep.Text = if w then w.steps[now.stepIndex] elseif v.state == "Return" then "Khóa kẹp, nối ống cấp" else "Thử chuyển động phần vừa thay"
            jobTime.Text = if now then `{math.ceil(now.left)} giây` else ""
            for i, dot in dots do
                dot.BackgroundColor3 = if v.state == "Check" or (now and now.stepIndex and i < now.stepIndex) then col.emerald elseif now and now.stepIndex == i then col.amber else col.slate
            end
            totalFill.Size = UDim2.fromOffset(370 * (if v.state == "Check" then 1 elseif now then 1 - now.left / math.max(0.1, now.total) else 0), 8)
            chip.Text = if now then `ĐANG SỬA • {math.ceil(now.left)} GIÂY` else "ĐANG KIỂM TRA"
        end
        if prep then
            local p = v.prep
            cardMap.Text = `{M.maps[p.map] or p.map}  •  {string.upper(C.modes[p.mission] or "")}`
            cardWho.Text = C.frames[p.robot].name
            cardMate.Text = if p.partner then `Đồng phi công: {p.partner}` elseif p.of > 1 then `{p.of} phi công trong trận` else "Một phi công"
            stripText.Text = if p.wait then `ĐANG CHỜ ĐỒNG ĐỘI • {p.done}/{p.of}` else PHASE[v.sky or ""] or PHASE[v.phase] or ""
            pass.Visible = not p.wait
            stripFill.Size = UDim2.fromOffset(340 * math.clamp(v.at / math.max(0.1, p.long), 0, 1), 6)
            if v.phase == "Sync" then
                for i, m in minds do
                    local there = i == 1 or p.partner ~= nil
                    local level = if i == 1 then v.k elseif p.partner == nil then 0 elseif p.mate == "Lost" then 0 elseif p.mate == "Done" then 1 else math.min(1, v.k * 1.04)
                    m.name.Text = if i == 1 then o.name else p.partner or "ĐIỀU KHIỂN ĐƠN"
                    m.state.Text = if i == 1 then (if v.k > 0.96 then "ĐÃ ĐỒNG BỘ" else "ĐANG ĐỒNG BỘ") elseif not there then "Máy tự cân bằng nửa còn lại" elseif p.mate == "Lost" then "MẤT KẾT NỐI • CHUYỂN SANG ĐƠN" elseif p.mate == "Done" then "SẴN SÀNG" else "ĐANG ĐỒNG BỘ"
                    for q, b in m.bars do b.BackgroundColor3 = if q / 16 <= level + 0.001 then (if i == 1 then col.cyan else col.amber) else col.slate end
                end
                bridge.Text = if v.k > 0.96 then "LIÊN KẾT ỔN ĐỊNH" else `CÂN BẰNG LIÊN KẾT  {math.floor(v.k * 100)}%`
            end
        end
        return prep or (working and not o.home) or (v ~= nil and v.state == "Ready" and not o.home)
    end
    function self.hide()
        for _, f in { rep, chip, cinema, card, strip, sync, ready } do f.Visible = false end
        dark.BackgroundTransparency = 1
    end
    self.hide()
    return self
end
return M
