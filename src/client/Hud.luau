--!strict
local C = require(game.ReplicatedStorage.Titan.Config)
local UIS = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local rgb = Color3.fromHex
local ink, slate, cyan, light, muted, gold, red =
    rgb("061522"), rgb("122b3b"), rgb("54f2d6"), rgb("eefaff"), rgb("a1bacc"), rgb("ffb653"), rgb("ff6363")
local function make(callback: any, beginHold: any)
    local screen = Instance.new("ScreenGui")
    screen.Enabled = false
    screen.ResetOnSpawn = false
    screen.IgnoreGuiInset = true
    screen.Name = "TitanOS"
    screen.DisplayOrder = 12
    screen.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
    local function box(
        parent: Instance,
        x: number,
        y: number,
        w: number,
        h: number,
        color: Color3?,
        alpha: number?
    ): Frame
        local f = Instance.new("Frame")
        f.Position = UDim2.fromOffset(x, y)
        f.Size = UDim2.fromOffset(w, h)
        f.BorderSizePixel = 0
        f.BackgroundColor3 = color or ink
        f.BackgroundTransparency = alpha or 0
        f.Parent = parent
        return f
    end
    local canvas = box(screen, 0, 0, 1280, 720, ink, 1)
    canvas.AnchorPoint = Vector2.new(0.5, 0.5)
    canvas.Position = UDim2.fromScale(0.5, 0.5)
    local scale = Instance.new("UIScale")
    scale.Parent = canvas
    local function resize()
        local v = screen.AbsoluteSize
        scale.Scale = math.max(0.1, math.min(v.X / 1280, v.Y / 720))
    end
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    local function label(
        parent: Instance,
        x: number,
        y: number,
        w: number,
        h: number,
        value: string,
        size: number,
        col: Color3?,
        center: boolean?
    ): TextLabel
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Position = UDim2.fromOffset(x, y)
        l.Size = UDim2.fromOffset(w, h)
        l.Font = if size > 21 then Enum.Font.GothamBlack else Enum.Font.GothamBold
        l.TextSize = size
        l.TextColor3 = col or light
        l.Text = value
        l.TextWrapped = true
        l.TextXAlignment = if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
        l.Parent = parent
        return l
    end
    local function button(
        parent: Instance,
        x: number,
        y: number,
        w: number,
        h: number,
        value: string,
        k: string,
        v: number?,
        primary: boolean?
    ): TextButton
        local b = Instance.new("TextButton")
        b.Position = UDim2.fromOffset(x, y)
        b.Size = UDim2.fromOffset(w, h)
        b.BorderSizePixel = 0
        b.BackgroundColor3 = if primary then cyan else slate
        b.Font = Enum.Font.GothamBold
        b.TextSize = if h > 49 then 19 else 16
        b.TextColor3 = if primary then ink else light
        b.Text = value
        b.TextWrapped = true
        b.Parent = parent
        if k == "Emergency" then
            b.InputBegan:Connect(function(o)
                if o.UserInputType == Enum.UserInputType.Touch or o.UserInputType == Enum.UserInputType.MouseButton1 then
                    beginHold(o, v or 0)
                end
            end)
        else
            b.Activated:Connect(function()
                callback(k, v or 0)
            end)
        end
        return b
    end
    local lobby = box(canvas, 42, 68, 465, 602, ink, 0.07)
    box(lobby, 0, 0, 5, 602, cyan)
    label(lobby, 26, 10, 411, 33, "ĐÔNG HẢI   /   TRẠM 07     +     04.01", 15, cyan)
    label(lobby, 24, 42, 430, 60, "TITAN SYNC", 49, light)
    local credits = label(lobby, 27, 103, 419, 29, "", 16, muted)
    local frame = button(lobby, 26, 146, 412, 52, "", "Frame")
    local seat = button(lobby, 26, 206, 193, 50, "", "Seat")
    local spec = button(lobby, 227, 206, 211, 50, "", "Role")
    local mode = button(lobby, 26, 264, 412, 47, "", "Contract")
    local info = label(lobby, 27, 315, 414, 49, "", 16, gold)
    local slots: { TextButton } = {}
    for i = 1, 6 do
        slots[i] =
            button(lobby, 26 + ((i - 1) % 3) * 139, 371 + math.floor((i - 1) / 3) * 48, 134, 44, "", "Kit", i)
    end
    local mass = label(lobby, 27, 470, 262, 33, "", 15, muted)
    button(lobby, 298, 467, 140, 36, "ĐỔI PRESET", "Preset")
    local start = button(lobby, 26, 516, 412, 62, "XUẤT KÍCH    →", "Join", 0, true)
    local right = box(canvas, 965, 68, 278, 185, ink, 0.12)
    local profile = label(right, 17, 7, 250, 122, "", 16, light)
    button(right, 12, 136, 120, 38, "KHO ĐỒ", "Bag")
    button(right, 138, 136, 128, 38, "ẢNH  /  V", "Photo")
    local community = label(canvas, 523, 30, 550, 42, "", 17, cyan, true)
    button(right, 12, 191, 254, 40, "Đổi tay điều khiển mobile", "Hand")
    local pilots = label(canvas, 535, 581, 700, 84, "", 17, light, true)
    local bag = box(canvas, 540, 72, 401, 535, ink, 0.02)
    local bagInfo = label(bag, 20, 10, 359, 219, "", 17, light)
    button(bag, 20, 235, 174, 43, "Món kế tiếp  ›", "NextItem")
    button(bag, 202, 235, 178, 43, "Lắp / tháo màu", "Equip")
    button(bag, 20, 286, 174, 45, "Rèn Rare A", "Craft")
    button(bag, 202, 286, 178, 45, "Tháo rã", "Recycle")
    button(bag, 20, 338, 174, 45, "Tăng Grade", "Tune")
    button(bag, 202, 338, 178, 45, "Tiến hóa", "Evolve")
    button(bag, 20, 391, 360, 40, "Hợp nhất ba món   /   90 CR", "Fuse")
    label(
        bag,
        20,
        438,
        360,
        82,
        "Rèn 120 CR + 45 phế liệu • Tăng Grade 50–180 CR / tiến hóa 300 CR + 18 phế liệu. Thao tác sẽ tiêu vật phẩm. Nhấn lại để xác nhận.",
        15,
        gold
    )
    local hud = box(canvas, 0, 0, 1280, 720, ink, 1)
    local header = box(hud, 342, 22, 596, 88, ink, 0.12)
    local enemy = label(header, 14, 6, 568, 28, "", 20, light, true)
    box(header, 18, 40, 560, 7, slate)
    local health = box(header, 18, 40, 560, 7, red)
    local mission = label(header, 7, 51, 582, 33, "", 15, muted, true)
    local objective = label(hud, 244, 113, 792, 29, "", 18, gold, true)
    local alert = label(hud, 205, 145, 870, 47, "", 26, cyan, true)
    alert.TextStrokeTransparency = 0.28
    local readout = box(hud, 36, 456, 300, 191, ink, 0.1)
    local callsign = label(readout, 13, 3, 279, 34, "", 17, cyan)
    local bars: { any } = {}
    for i, k in ipairs({ "VỎ", "PIN", "NHIỆT", "SYNC" }) do
        local y = 16 + 28 * i
        label(readout, 12, y - 6, 83, 23, k, 14, light)
        box(readout, 83, y, 154, 10, slate)
        bars[i] = {
            box(readout, 83, y, 154, 10, ({ cyan, light, gold, cyan })[i]),
            label(readout, 246, y - 7, 55, 26, "", 14, light),
        }
    end
    local parts = label(readout, 12, 146, 285, 38, "", 14, muted)
    local hintBar = box(hud, 28, 660, 1224, 41, ink, 0.12)
    local hint = label(hintBar, 7, 1, 1210, 39, "", 15, light, true)
    local keys = label(hud, 894, 488, 340, 142, "", 17, light, true)
    keys.TextStrokeTransparency = 0.32
    local chart = box(hud, 1054, 149, 182, 188, ink, 0.18)
    for j = 1, 3 do
        box(chart, 45 * j, 0, 1, 188, slate)
        box(chart, 0, 47 * j, 182, 1, slate)
    end
    local marks: { TextLabel } = {}
    for i, v in ipairs({ "•", "•", "•", "•", "✚", "P", "!", "▰", "◆", "×", "▲" }) do
        marks[i] = label(
            chart,
            0,
            0,
            24,
            24,
            v,
            if i == 11 then 18 else 20,
            if i == 11 then light elseif i == 9 or i == 10 then red elseif i == 7 or i == 8 then gold else cyan,
            true
        )
    end
    local function mark(i: number, x: number, z: number, on: boolean)
        marks[i].Visible = on
        marks[i].Position = UDim2.fromOffset(79 + x * 0.54, 82 + z * 0.54)
    end
    label(chart, 0, 188, 182, 38, "▲ Máy   ◆ Quái   ✚ Cứu", 14, light, true)
    local target = label(hud, 969, 65, 275, 77, "", 16, light, true)
    target.TextStrokeTransparency = 0.35
    local vote = box(hud, 368, 356, 544, 150, ink, 0.05)
    local vtitle = label(vote, 0, 6, 544, 40, "", 18, gold, true)
    button(vote, 12, 52, 255, 83, "1    TRẠM BƠM\nĐường khô + hồi máu", "Pump", 0, true)
    button(vote, 277, 52, 255, 83, "2    PHÁO RAY\nNgập hai bên + phá giáp", "Rail")
    local touch = box(hud, 0, 0, 1280, 720, ink, 1)
    local stick = box(touch, 60, 476, 164, 164, ink, 0.42)
    Instance.new("UICorner", stick).CornerRadius = UDim.new(1, 0)
    local nub = box(stick, 59, 59, 46, 46, cyan, 0.18)
    Instance.new("UICorner", nub).CornerRadius = UDim.new(1, 0)
    local joy: any = nil
    local axis = Vector2.zero
    local function drag(ob: InputObject)
        local offset = (
            Vector2.new(ob.Position.X, ob.Position.Y)
            - stick.AbsolutePosition
            - stick.AbsoluteSize / 2
        ) / (scale.Scale * 62)
        axis = if offset.Magnitude > 1 then offset.Unit else offset
        nub.Position = UDim2.fromOffset(59 + axis.X * 55, 59 + axis.Y * 55)
    end
    stick.Active = true
    stick.InputBegan:Connect(function(o)
        if o.UserInputType == Enum.UserInputType.Touch then
            joy = o
            drag(o)
        end
    end)
    UIS.InputChanged:Connect(function(o)
        if o == joy then
            drag(o)
        end
    end)
    UIS.InputEnded:Connect(function(o)
        if o == joy then
            joy = nil
            axis = Vector2.zero
            nub.Position = UDim2.fromOffset(59, 59)
        end
    end)
    local main: { TextButton } = {}
    for j = 1, 4 do
        main[j] = button(
            touch,
            994 + (j - 1) % 2 * 113,
            476 + math.floor((j - 1) / 2) * 91,
            105,
            83,
            "",
            "Pad",
            j,
            j == 1
        )
    end
    local menu = box(hud, 340, 220, 600, 276, ink, 0.04)
    local actions = {
        { "Đấm trái", "Left" },
        { "Đấm phải", "Right" },
        { "Đỡ", "Guard" },
        { "Lướt", "Dash" },
        { "Ghìm", "Pin" },
        { "Kéo", "Pull" },
        { "Pháo", "Gun" },
        { "Kết liễu", "Finish" },
        { "Tản nhiệt", "Vent" },
        { "Sửa", "Repair" },
        { "Kỹ năng", "Skill" },
        { "Đổi đích", "Target" },
        { "Overdrive", "Drive" },
        { "Giữ khẩn cấp", "Emergency" },
        { "Burst", "Burst" },
        { "Pháo ray", "Cannon" },
        { "Liên lạc", "Ping" },
        { "Chậm", "Slow" },
        { "Buồng lái", "Cockpit" },
        { "Về sảnh", "Home" },
    }
    for j, a in ipairs(actions) do
        button(menu, 10 + (j - 1) % 4 * 146, 11 + math.floor((j - 1) / 4) * 51, 141, 46, a[1], a[2])
    end
    local signals = box(hud, 350, 267, 580, 122, ink, 0.04)
    for j, a in ipairs(C.pings :: { string }) do
        button(signals, 10 + (j - 1) % 3 * 188, 12 + math.floor((j - 1) / 3) * 51, 180, 46, a, "Signal", j)
    end
    local context = button(hud, 473, 575, 334, 59, "", "Context", 0, true)
    local emergency = box(hud, 407, 506, 466, 132, ink, 0.06)
    local prompt = label(emergency, 5, 0, 456, 65, "", 17, gold, true)
    local hold = button(emergency, 10, 68, 446, 54, "", "Emergency", 0, true)
    local port = button(emergency, 10, 68, 218, 54, "◀  CHÂN", "Emergency", -1, true)
    local starboard = button(emergency, 238, 68, 218, 54, "ĐUÔI  ▶", "Emergency", 1, true)
    local menuKey = button(hud, 1090, 24, 148, 40, "TAB   /   LỆNH", "Menu")
    local options = button(canvas, 153, 16, 173, 38, "LITE     /    L", "Lite")
    local back = button(canvas, 1032, 640, 190, 51, "TRỞ VỀ    V", "Photo")
    local report = box(canvas, 304, 99, 672, 531, ink, 0.035)
    box(report, 0, 0, 672, 5, cyan)
    local result = label(report, 16, 26, 640, 72, "", 42, cyan, true)
    local summary = label(report, 26, 105, 620, 252, "", 20, light, true)
    local again = button(report, 23, 379, 301, 61, "TÁI ĐẤU", "Again", 0, true)
    local swap = button(report, 337, 379, 311, 61, "ĐỔI GHẾ", "Swap")
    button(report, 23, 453, 301, 51, "XEM PHA NỔI BẬT", "Replay")
    button(report, 337, 453, 311, 51, "HANGAR", "Home")
    local toast = label(canvas, 234, 665, 805, 44, "", 21, gold, true)
    toast.TextStrokeTransparency = 0.24
    local function paint(d: any, state: any)
        screen.Enabled = true
        local s = d.s
        local home = not s
        local final = s and s.status ~= "Play" and not state.watch
        local gameOn = not home and not final
        lobby.Visible = home and not state.photo
        right.Visible = lobby.Visible
        pilots.Visible = lobby.Visible
        community.Visible = lobby.Visible
        bag.Visible = lobby.Visible and state.bag
        back.Visible = home and state.photo
        report.Visible = final == true
        hud.Visible = gameOn
        options.Visible = not state.photo
        options.Text = if state.lite then "LITE    /    L" else "CINEMA    /    L"
        toast.Text = if state.confirm then "Nhấn lại để xác nhận • " .. state.confirm else d.msg
        if home then
            local f = C.frames[d.frame]
            community.Text = string.format(
                "KHE NỨT    /    %s     •     %d    /    %d",
                if d.world.cloud then "CỘNG ĐỒNG" else "PHIÊN THỬ",
                d.world.amount,
                d.world.goal
            )
            frame.Text = f.name .. "    ›"
            seat.Text = d.pref .. "   ›"
            spec.Text = C.roles[d.role] .. "   ›"
            mode.Text = "0" .. d.contract .. "   /   " .. C.modes[d.contract] .. "     ›"
            info.Text = C.info[d.contract] .. "\n" .. C.perk[d.frame]
            credits.Text = string.format(
                "%d CR    /    %d phế liệu    •    %s",
                d.credits,
                d.scrap,
                if d.transient then "THỬ THEO PHIÊN" else "TEST"
            )
            for i, b in ipairs(slots) do
                b.Text = C.slots[i][1] .. "\n" .. C.slots[i][if C.alt(d.kit, i) then 3 else 2]
            end
            mass.Text = string.format(
                "TẢI  %d/%d   •   %d HP   /   %d studs/s",
                C.costOf(d.kit),
                f.mass,
                f.hp,
                f.speed
            )
            start.Text = if d.busy
                then "TRẬN ĐANG DIỄN RA"
                elseif d.ready then "HỦY SẴN SÀNG    /    " .. d.countdown
                else "XUẤT KÍCH     →     ENTER"
            profile.Text = string.format(
                "HỒ SƠ    /    %d trận thắng\nMáy %d   •   Solo %d   •   Bond %d\nTuần %d/3   •   Codex %d/3\n%s",
                d.wins,
                d.rank,
                d.solo,
                d.bond,
                math.min(3, d.weekly),
                d.codex,
                if d.legacy
                    then "Lần trước  /  " .. d.legacy.route .. "  •  Đợt " .. d.legacy.wave
                    else "Hai ghế • Một thân máy"
            )
            bagInfo.Text = string.format(
                "KHO  /  %d trên 80     •     %s\n\nRơi miễn phí khi thắng\nCommon 68%% • Rare 24%% • Epic 6,5%%\nLegendary 1,2%% • Mythic 0,25%%\nRiftborn 0,05%%   /   Đặc tính 5%%\nGrade C B A S S+   45/30/17/6/2%%",
                d.owned,
                d.item
            )
            local lines = {}
            for _, a in ipairs(d.team) do
                table.insert(
                    lines,
                    a[1]
                        .. "  /  "
                        .. a[2]
                        .. "  •  MK "
                        .. C.serial[a[3]]
                        .. "  /  bộ "
                        .. a[4]
                        .. (if a[5] then " ✓" else "")
                )
            end
            pilots.Text = table.concat(lines, "     ")
                .. "\nDual cần cùng máy và bộ đồ, chọn Left + Right. Thiếu ghế sẽ lái Solo."
            return
        end
        if final then
            local st = d.stat
            result.Text = if s.status == "Win" then "CẢNG AN TOÀN" else "MẤT TÍN HIỆU"
            result.TextColor3 = if s.status == "Win" then cyan else red
            summary.Text = string.format(
                "%s\nĐợt %d    /    %s    /    %ds\n\n%d sát thương    •    %d đỡ    •    %d hỗ trợ\n%d phối hợp    •    %d phá giáp\n%s\n%s\n%s",
                s.tip,
                s.wave,
                s.branch,
                math.floor(s.t),
                st.damage,
                st.block,
                st.aid,
                st.combo,
                st.breaks,
                if d.other
                    then "Đồng lái   /   "
                        .. d.other.damage
                        .. " sát thương   •   "
                        .. d.other.block
                        .. " đỡ"
                    else "",
                d.reward,
                if st.block < 2
                    then "Gợi ý • Nhấn Q khi vòng vàng gần tâm"
                    else "Gợi ý • Sau đỡ chuẩn, nhấn F để phản công"
            )
            swap.Visible = d.dual
            swap.Text = if d.swap then "CHỜ ĐỒNG LÁI" else "ĐỔI GHẾ"
            again.Text = if d.ready then "ĐÃ SẴN SÀNG" else "TÁI ĐẤU"
            return
        end
        local m, e, t = s.mechs[d.index], s.enemy, s.t
        for i = 1, 4 do
            local ally = s.mechs[i]
            mark(i, if ally then ally.x else 0, if ally then ally.z else 0, ally ~= nil and i ~= d.index)
        end
        mark(5, s.rescue.x, s.rescue.z, s.saved < 3)
        mark(6, -87, 95, s.branch == "Pump")
        mark(7, 80, -85, s.crisis > t)
        mark(8, s.cart, 90, s.cart < 90)
        mark(9, e.x, e.z, e.hp > 0)
        mark(10, if s.add then s.add.x else 0, if s.add then s.add.z else 0, s.add ~= nil)
        mark(11, m.x, m.z, true)
        marks[11].Rotation = math.deg(m.yaw)
        local pad = UIS.TouchEnabled and not UIS.KeyboardEnabled
        touch.Visible = pad and not state.watch
        keys.Visible = not pad
        hintBar.Visible = not pad
        readout.Position = if pad then UDim2.fromOffset(24, 64) else UDim2.fromOffset(36, 456)
        menu.Visible = state.menu and not state.watch
        signals.Visible = state.signals and not state.watch
        vote.Visible = s.voting > t
        vtitle.Text = "CHIA NGUỒN ĐIỆN    /    " .. math.ceil(s.voting - t) .. "s    " .. (d.vote or "")
        enemy.Text = C.foes[e.kind].name .. "    /    " .. math.ceil(e.hp) .. "    •    PHA 0" .. e.phase
        health.Size = UDim2.fromOffset(560 * e.hp / e.max, 7)
        mission.Text = string.format(
            "%s   /   ĐỢT %d • 5       LÕI %d%%       %02d:%02d       CỨU %d/3",
            C.modes[s.mode],
            s.wave,
            math.ceil(s.core),
            math.floor(t / 60),
            math.floor(t % 60),
            s.saved
        )
        objective.Text = if s.add
            then "VIỆN BINH   /   E bắn trong 110 studs  •  " .. s.add.hp .. " HP"
            elseif s.crisis > t then "SỰ CỐ ĐIỆN  /  Đến vòng cam phía đông bắc • "
                .. math.ceil(s.crisis - t)
                .. "s"
            elseif s.rail and s.wave == 5 then "Y   /   BẮN PHÁO RAY"
            elseif s.expiry > t then s.notice
            elseif s.serial == 1 and t < 16 then "W áp sát • Q đỡ khi còn 0,4 giây • E bắn xa"
            elseif
                s.serial == 1 and t < 32
            then "F ghìm rồi đấm • Dưới 38 studs mới đánh trúng"
            elseif
                s.serial == 1 and t < 55
            then "H sửa máy • Đi theo ▲ đến dấu ✚ để cứu hộ"
            else C.info[s.mode]
        local threat = e.hp > 0 and (e.state == "Wind" or e.state == "Dive")
        alert.Text = if state.watch
            then "▶   REPLAY   /   1×"
            elseif m.hp <= 0 then "MẤT ĐỘNG LỰC  /  " .. math.max(0, math.ceil(m.revive - t))
            elseif threat then string.format(
                "%s     %.1f",
                if e.attack == "Shock" then "NÉ • KHÔNG THỂ ĐỠ" else e.attack .. "  /  Q",
                math.max(0, e.untilAt - t)
            )
            elseif m.mode ~= "Normal" then m.mode
            elseif m.od > t then "OVERDRIVE"
            else ""
        alert.TextColor3 = if threat then gold else cyan
        callsign.Text = d.seat .. "    /    " .. C.roles[d.role]
        for i, value in ipairs({ m.hp, m.energy, m.heat, m.sync }) do
            bars[i][1].Size = UDim2.fromOffset(154 * value / (if i == 1 then m.max else 100), 10)
            bars[i][2].Text = tostring(math.ceil(value))
        end
        bars[3][1].BackgroundColor3 = if m.heat >= 80 then red else gold
        parts.Text = string.format(
            "Tay %d  •  Chân %d  •  Lò %d\nH sửa %ds    /    K kỹ năng %ds",
            math.ceil(m.arm),
            math.ceil(m.leg),
            math.ceil(m.chest),
            math.max(0, math.ceil(m.aid - t)),
            math.max(0, math.ceil(m.skill - t))
        )
        target.Text = C.parts[m.target]
            .. "  /  "
            .. math.max(0, math.ceil(e.plates[m.target]))
            .. " giáp\n"
            .. math.floor(math.sqrt((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2))
            .. " studs  •  "
            .. (if e.opened > t then "LỘ LÕI" else "B khóa điểm")
        hint.Text = if UIS.GamepadEnabled
            then "LS di chuyển   •   RT đấm   LT đỡ   RB bắn   LB lướt   X ghìm   Y phối hợp   B sửa   D-pad ↑ lệnh"
            else "WASD  bước   •   Q  đỡ   •   Shift  lướt   •   Chuột  đấm   •   E  pháo   •   F  ghìm/kéo   •   R  kết liễu   •   X  xả   •   C  Sync   •   G  khẩn cấp   •   Z  ping   •   V  camera"
        keys.Text = if d.seat == "Right"
            then "RIGHT   /   E bắn • F kéo\nB đổi điểm ngắm • R kết liễu"
            elseif
                d.seat == "Left"
            then "LEFT   /   Giữ khoảng cách <38\nQ đỡ • F ghìm • Chuột trái đấm"
            else "F ghìm → đấm phá giáp\nQ đỡ chuẩn → F phản công\nB đổi điểm • J bùng lò"
        state.pads = if d.seat == "Right"
            then { "Right", "Gun", "Pull", "Target" }
            elseif d.seat == "Left" then { "Left", "Guard", "Dash", "Pin" }
            else { "Right", "Guard", "Gun", "Dash" }
        for i, b in ipairs(main) do
            b.Text = state.pads[i]
            b.Position = UDim2.fromOffset(
                (if state.hand then 56 else 994) + (i - 1) % 2 * 113,
                476 + math.floor((i - 1) / 2) * 91
            )
        end
        stick.Visible = d.seat ~= "Right"
        stick.Position = UDim2.fromOffset(if state.hand then 1050 else 60, 476)
        state.use = if m.window > t
            then "Emergency"
            elseif m.ask ~= "" then m.ask
            elseif e.hp <= e.max * 0.12 and e.hp > 0 then "Finish"
            elseif m.sync >= 100 then "Drive"
            elseif e.opened > t then "Burst"
            else ""
        emergency.Visible = state.use == "Emergency" and not state.watch
        context.Visible = state.use ~= "" and not emergency.Visible and not state.watch
        if emergency.Visible then
            local right = d.seat == "Right"
            local at = if d.seat == "Solo" then m.stableAt or m.rightAt else m.stableAt
            local ready = at and t >= at
            local action = if right then (if ready then "NHẢ G + A/D hoặc nhả nút hướng" else "Giữ G + A/D hoặc nút hướng • chờ trái")
                elseif d.seat == "Left" then (if ready then "Ổn định • tiếp tục giữ chờ ghế phải" else "Ghế trái • giữ G để ổn định")
                else (if ready then "NHẢ NGAY" else "Solo • giữ G rồi nhả khi ổn định")
            prompt.Text = string.format("%.1fs • +30 pin • 6s tăng lực → 3s khóa\n%s", m.window-t, action)
            hold.Visible, port.Visible, starboard.Visible = not right, right, right
            hold.Text = if ready then (if d.seat == "Solo" then "NHẢ" else "GIỮ TIẾP")
                elseif at then string.format("GIỮ %.1fs", at-t) else "GIỮ 0,5s"
            port.BackgroundColor3 = if ready then cyan else gold
            starboard.BackgroundColor3 = port.BackgroundColor3
        end
        context.Text = "›   "
            .. state.use
            .. "   /   "
            .. (if state.use == "Emergency" then "G" elseif state.use == "Finish" then "R" else "C")
    end
    return {
        paint = paint,
        axis = function()
            return axis
        end,
        select = function(page: string)
            if UIS.GamepadEnabled then
                Gui.SelectedObject = if page == "Home"
                    then start
                    elseif page == "Report" then again
                    else menuKey
            end
        end,
    }
end
return make
