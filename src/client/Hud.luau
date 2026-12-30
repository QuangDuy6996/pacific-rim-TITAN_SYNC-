--!strict
local C = require(game.ReplicatedStorage.Titan.Config)
local Locale = require(script.Parent.HudLocale)
local Theme = require(script.Parent.HudTheme)
local Tutorial = require(script.Parent.HudTutorial)
local Keybinds = require(script.Parent.Keybinds)
local CodexData = require(script.Parent.CodexData)
local makeModals = require(script.Parent.HudModals)
local UIS = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")

local col = Theme.color
local box = Theme.box
local panel = Theme.panel
local label = Theme.label
local badge = Theme.badge
local gauge = Theme.gauge

local function hexColor(n: number): Color3
    return Color3.fromRGB(
        bit32.band(bit32.rshift(n, 16), 255),
        bit32.band(bit32.rshift(n, 8), 255),
        bit32.band(n, 255)
    )
end

local function make(callback: any, beginHold: any, keyStore: any?)
    local keysStore: Keybinds.Store = keyStore or Keybinds.new()
    local function boundKey(action: string): string
        return Keybinds.keyFor(keysStore, action)
    end
    local screen = Instance.new("ScreenGui")
    screen.Enabled = false
    screen.ResetOnSpawn = false
    screen.IgnoreGuiInset = true
    screen.Name = "TitanOS"
    screen.DisplayOrder = 12
    screen.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")

    -- Tùy chọn UI cục bộ (không làm thay đổi giao thức server)
    local ui: any = {
        lang = keysStore.settings.lang,
        reduceFx = keysStore.settings.reduceFx,
        subtitles = keysStore.settings.subtitles,
        holdRepeat = keysStore.settings.holdRepeat,
        highContrast = false,
        appliedContrast = false,
        hudScale = keysStore.settings.hudScale,
        codexOpen = false,
        codexTab = 1,
        settingsOpen = false,
        listeningAction = "" :: string,
        settingsNote = "",
        lastData = nil :: any,
        lastState = nil :: any,
        pulseClock = 0,
        radarAngle = 0,
        lastEpoch = -1,
        prevDamage = 0,
        prevBlock = 0,
        prevDodge = 0,
        prevCombo = 0,
        prevBreaks = 0,
        prevNotice = "",
        lastConvoyState = "",
        feedbackText = "",
        feedbackColor = col.cyan,
        feedbackTimer = 0,
        dmgPopText = "",
        dmgPopTimer = 0,
        subText = "",
        subTimer = 0,
        parryStreak = 0,
        parryBest = 0,
        parryMsg = "",
        parryColor = col.muted,
        replayStart = 0,
        replayMax = 1,
        edgeMode = "",
        edgeAlpha = 1,
        lite = true,
        active = false,
        watching = false,
        hitFlash = 0,
        lastMechHit = -1,
        avgDt = 1 / 60,
        fpsTimer = 0,
        cinActive = false,
        cinTitle = "",
        cinSub = "",
    }
    local tutProgress = Tutorial.new()
    -- Cache chuỗi UI tránh gán lặp .Text mỗi khung mạng (tối ưu CPU Mobile/Intel UHD)
    local textCache: { [any]: string } = {}
    local function setText(obj: any, value: string)
        if textCache[obj] ~= value then
            textCache[obj] = value
            obj.Text = value
        end
    end

    local function T(key: string): string
        return Locale.t(ui.lang, key)
    end
    local function TF(key: string, ...: any): string
        return Locale.fmt(ui.lang, key, ...)
    end

    local canvas = box(screen, 0, 0, 1280, 720, col.ink, 1)
    canvas.AnchorPoint = Vector2.new(0.5, 0.5)
    canvas.Position = UDim2.fromScale(0.5, 0.5)
    local scale = Instance.new("UIScale")
    scale.Parent = canvas
    local function resize()
        local v = screen.AbsoluteSize
        local base = math.max(0.1, math.min(v.X / 1280, v.Y / 720))
        scale.Scale = base * ui.hudScale
    end
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()

    local paint: (d: any, state: any) -> ()

    local function dispatch(k: string, v: number?)
        if k == "UiLang" then
            ui.lang = if ui.lang == "vi" then "en" else "vi"
            keysStore.settings.lang = ui.lang
            callback("SaveOption", 7)
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiFx" then
            ui.reduceFx = not ui.reduceFx
            keysStore.settings.reduceFx = ui.reduceFx
            callback("SaveOption", 1)
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiSubtitles" then
            ui.subtitles = not ui.subtitles
            keysStore.settings.subtitles = ui.subtitles
            callback("SaveOption", 2)
            if not ui.subtitles then
                ui.subTimer = 0
            end
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiHoldRepeat" then
            ui.holdRepeat = not ui.holdRepeat
            keysStore.settings.holdRepeat = ui.holdRepeat
            callback("SaveOption", 3)
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiContrast" then
            ui.highContrast = not ui.highContrast
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiScale" then
            ui.hudScale = if ui.hudScale < 0.95 then 1.0 elseif ui.hudScale < 1.05 then 1.08 else 0.9
            keysStore.settings.hudScale = ui.hudScale
            callback("SaveOption", 6)
            resize()
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiSense" or k == "UiRumble" or k == "UiSide" then
            local set = keysStore.settings
            if k == "UiSense" then set.sense = set.sense % 3 + 1 elseif k == "UiRumble" then set.rumble = not set.rumble else set.side = not set.side end
            callback("SaveOption", if k == "UiSense" then 8 elseif k == "UiRumble" then 9 else 10)
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiAnalysis" then
            ui.analysisOpen = not ui.analysisOpen
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiSkipTut" then
            Tutorial.skip(tutProgress)
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiCodex" then
            ui.codexOpen = not ui.codexOpen
            if ui.codexOpen then
                ui.settingsOpen = false
                ui.listeningAction = ""
                if ui.lastState and ui.lastState.bag then
                    callback("Bag", 0)
                end
            end
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiCodexTab" then
            ui.codexTab = math.clamp(v or 1, 1, CodexData.count())
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiSettings" then
            ui.settingsOpen = not ui.settingsOpen
            ui.listeningAction = ""
            ui.settingsNote = ""
            if ui.settingsOpen then
                ui.codexOpen = false
                if ui.lastState and ui.lastState.bag then
                    callback("Bag", 0)
                end
                if ui.lastState and ui.lastState.menu then
                    callback("Menu", 0)
                end
            end
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "UiRebind" then
            local list = Keybinds.list()
            local item = list[v or 0]
            if item then
                ui.listeningAction = item.action
                ui.settingsNote = T("settingsListening")
                if ui.lastData and ui.lastState then
                    paint(ui.lastData, ui.lastState)
                end
            end
            return
        elseif k == "UiResetKeys" then
            Keybinds.reset(keysStore)
            callback("SaveBind", 0)
            ui.listeningAction = ""
            ui.settingsNote = T("settingsReset")
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return
        elseif k == "Bag" then
            ui.codexOpen = false
            ui.settingsOpen = false
            ui.listeningAction = ""
        end
        callback(k, v or 0)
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
        variant: string?
    ): (TextButton, UIStroke)
        return Theme.button(parent, x, y, w, h, value, k, v, variant, dispatch, beginHold)
    end

    -- =========================================================================
    -- 1. HANGAR & MÀN HÌNH CHÍNH
    -- =========================================================================
    local lobby = panel(canvas, 32, 60, 476, 620, col.cyan, 0.08, 10, "left")
    local lobbyHeader = label(lobby, 22, 12, 432, 20, T("stationHeader"), 12, col.cyan)
    local lobbyTitle = label(lobby, 22, 34, 306, 48, T("title"), 42, col.light)
    local frameBadge, frameBadgeText, frameBadgeStroke = badge(lobby, 336, 44, 118, 28, "MK I", col.cyan, col.light)
    local credits = label(lobby, 22, 86, 432, 24, "", 14, col.muted)
    box(lobby, 22, 112, 432, 1, col.cyan, 0.72)

    local frameBtn = button(lobby, 22, 122, 432, 48, "", "Frame", 0, "secondary")
    local frameAccent = box(frameBtn, 0, 6, 5, 36, col.cyan, 0, 2)
    local seatBtn = button(lobby, 22, 178, 120, 44, "", "Seat", 0, "secondary")
    local specBtn = button(lobby, 148, 178, 146, 44, "", "Role", 0, "secondary")
    ui.mapBtn = button(lobby, 300, 178, 154, 44, "", "Map", 0, "secondary")
    local modeBtn = button(lobby, 22, 230, 300, 42, "", "Contract", 0, "secondary")
    ui.tierBtn = button(lobby, 330, 230, 124, 42, "", "Tier", 0, "secondary")

    local infoBox = box(lobby, 22, 276, 432, 50, col.glass, 0.35, 6)
    Theme.stroke(infoBox, col.amber, 1, 0.72)
    local info = label(infoBox, 10, 2, 412, 28, "", 12, col.amber)
    local specLabels: { TextLabel } = {}
    local specBars: { Frame } = {}
    local specKeys = { "statHull", "statSpd", "statPwr" }
    local specColors = { col.emerald, col.cyan, col.amber }
    for i = 1, 3 do
        local sx = 10 + (i - 1) * 140
        specLabels[i] = label(infoBox, sx, 31, 38, 16, T(specKeys[i]), 10, col.muted)
        local track = box(infoBox, sx + 40, 36, 92, 6, col.panel, 0.25, 3)
        specBars[i] = box(track, 0, 0, 46, 6, specColors[i], 0, 3)
    end

    local slots: { TextButton } = {}
    local slotStrokes: { UIStroke } = {}
    for i = 1, 6 do
        local sb, sst = button(
            lobby,
            22 + ((i - 1) % 3) * 146,
            332 + math.floor((i - 1) / 3) * 50,
            138,
            44,
            "",
            "Kit",
            i,
            "secondary"
        )
        sb.TextSize = 13
        slots[i] = sb
        slotStrokes[i] = sst
    end

    local mass = label(lobby, 22, 436, 278, 20, "", 13, col.muted)
    local massGauge = gauge(lobby, 22, 460, 278, 8, col.cyan, nil)
    local presetBtn = button(lobby, 310, 436, 144, 36, T("presetBtn"), "Preset", 0, "secondary")
    local start = button(lobby, 22, 488, 432, 58, T("launchReady"), "Join", 0, "primary")

    -- Dải tùy chọn nhanh trong Hangar
    local fxBtn = button(lobby, 22, 560, 140, 38, T("fxOn"), "UiFx", 0, "ghost")
    local scaleBtn = button(lobby, 168, 560, 140, 38, TF("scaleLabel", 100), "UiScale", 0, "ghost")
    local handBtn = button(lobby, 314, 560, 140, 38, T("handBtn"), "Hand", 0, "ghost")

    -- Thanh sự kiện thế giới
    local communityPanel = panel(canvas, 528, 16, 418, 40, col.cyan, 0.16, 8)
    local community = label(communityPanel, 10, 4, 398, 20, "", 13, col.cyan, "center")
    local worldGauge = gauge(communityPanel, 18, 27, 382, 6, col.cyan, nil)

    -- Panel Hồ sơ Pilot (Phải)
    local right = panel(canvas, 960, 60, 288, 266, col.cyan, 0.12, 10, "top")
    local profileTitle = label(right, 16, 12, 256, 22, T("profileTitle"), 14, col.cyan)
    local profile = label(right, 16, 36, 256, 114, "", 14, col.light)
    local bagBtn = button(right, 16, 160, 122, 40, T("bagBtn"), "Bag", 0, "secondary")
    local photoBtn = button(right, 148, 160, 124, 40, T("photoBtn"), "Photo", 0, "secondary")
    local codexBtn = button(right, 16, 210, 122, 40, T("codexBtn"), "UiCodex", 0, "secondary")
    local settingsBtn = button(right, 148, 210, 124, 40, T("settingsBtn"), "UiSettings", 0, "ghost")
    settingsBtn.TextSize = 12

    -- Panel đội hình tại sảnh + Cố vấn Loadout (Dưới phải)
    local pilotsPanel = panel(canvas, 528, 562, 720, 120, col.cyan, 0.14, 10, "left")
    local pilots = label(pilotsPanel, 16, 8, 688, 52, "", 14, col.light, "center")
    local loadoutTip = label(pilotsPanel, 16, 62, 688, 26, "", 13, col.amber, "center")
    local pilotsHint = label(pilotsPanel, 16, 90, 688, 22, T("pilotsHint"), 12, col.muted, "center")

    -- Cửa sổ nổi Codex & Đổi phím/Trợ năng tách module riêng (tránh giới hạn 200 upvalues của Luau VM)
    local modals = makeModals(canvas, keysStore, dispatch, beginHold, setText)

    -- Panel Kho đồ (Giữa khi mở) — gom vào bảng bagUi gọn upvalue
    local bag = panel(canvas, 528, 66, 418, 488, col.amber, 0.06, 10, "top")
    local bagClose = button(bag, 368, 8, 34, 26, "×", "Bag", 0, "ghost")
    bagClose.TextSize = 13
    local bagCard = box(bag, 16, 52, 386, 66, col.glass, 0.25, 6)
    Theme.stroke(bagCard, col.cyan, 1, 0.6)
    local bagUi = {
        panel = bag,
        title = label(bag, 16, 12, 344, 22, "", 15, col.amber),
        gauge = gauge(bag, 16, 38, 386, 6, col.amber, nil),
        item = label(bagCard, 12, 8, 362, 50, "", 15, col.light),
        nextBtn = button(bag, 16, 128, 188, 42, T("bagNext"), "NextItem", 0, "secondary"),
        equipBtn = button(bag, 214, 128, 188, 42, T("bagEquip"), "Equip", 0, "primary"),
        craftBtn = button(bag, 16, 178, 188, 42, T("bagCraft"), "Craft", 0, "secondary"),
        recycleBtn = button(bag, 214, 178, 188, 42, T("bagRecycle"), "Recycle", 0, "danger"),
        tuneBtn = button(bag, 16, 228, 188, 42, T("bagTune"), "Tune", 0, "secondary"),
        evolveBtn = button(bag, 214, 228, 188, 42, T("bagEvolve"), "Evolve", 0, "secondary"),
        fuseBtn = button(bag, 16, 278, 386, 40, T("bagFuse"), "Fuse", 0, "secondary"),
        odds = label(bag, 16, 326, 386, 66, T("bagOdds"), 12, col.muted),
        note = label(bag, 16, 398, 386, 78, T("bagNote"), 13, col.amber),
    }

    -- =========================================================================
    -- 2. HUD CHIẾN ĐẤU
    -- =========================================================================
    local hud = box(canvas, 0, 0, 1280, 720, col.ink, 1)

    -- Viền buồng lái 4 cạnh báo Overdrive / Critical / Lock / Low HP (không che giữa màn hình)
    local edges: { Frame } = {
        box(hud, 0, 0, 1280, 5, col.cyan, 1),
        box(hud, 0, 715, 1280, 5, col.cyan, 1),
        box(hud, 0, 0, 5, 720, col.cyan, 1),
        box(hud, 1275, 0, 5, 720, col.cyan, 1),
    }

    -- Khung điện ảnh khi xem Replay
    local replayTop = box(hud, 0, 0, 1280, 44, col.ink, 0.16)
    local replayBot = box(hud, 0, 672, 1280, 48, col.ink, 0.16)
    local replayTag = label(replayTop, 24, 8, 320, 28, T("replayBadge"), 16, col.red)
    local replayInfo = label(replayTop, 360, 8, 896, 28, "", 14, col.light, "right")
    local replayTrack = box(replayBot, 280, 20, 720, 8, col.slate, 0.4, 4)
    local replayFill = box(replayTrack, 0, 0, 0, 8, col.cyan, 0, 4)
    local replayClock = label(replayBot, 1014, 10, 160, 28, "00:00", 14, col.light)
    ui.replayAngle = button(replayBot, 24, 8, 146, 32, "", "Angle", 0, "secondary")
    ui.replayStill = button(replayBot, 178, 8, 92, 32, "", "Still", 0, "secondary")
    ui.replayEnd = button(replayBot, 1166, 8, 92, 32, "", "EndWatch", 0, "ghost")
    ui.replayAngle.TextSize, ui.replayStill.TextSize, ui.replayEnd.TextSize = 12, 12, 12

    -- Header Boss & Nhiệm vụ (Top Center, gồm thanh Poise mất thăng bằng)
    local header, headerStroke = panel(hud, 325, 12, 630, 106, col.cyan, 0.42, 8, "top")
    local enemy = label(header, 16, 6, 598, 22, "", 18, col.light, "center")
    local bossGauge = gauge(header, 18, 32, 594, 10, col.red, nil)
    local phaseTick70 = box(bossGauge.bg, math.floor(594 * 0.7), -1, 2, 12, col.light, 0.35)
    local phaseTick35 = box(bossGauge.bg, math.floor(594 * 0.35), -1, 2, 12, col.amber, 0.25)
    phaseTick70.ZIndex = 3
    phaseTick35.ZIndex = 3
    ui.poiseGauge = gauge(header, 18, 45, 594, 4, col.amber, nil)
    ui.poiseGauge.bg.Visible = false
    local mission = label(header, 12, 54, 606, 20, "", 13, col.muted, "center")
    local objective = label(header, 12, 76, 606, 24, "", 14, col.amber, "center")

    -- Banner Cảnh báo Đòn / Overdrive / Emergency Critical / Lock / Đoàn xe
    local alertPanel, alertStroke = panel(hud, 350, 124, 580, 48, col.cyan, 0.14, 8)
    local alert = label(alertPanel, 12, 5, 556, 28, "", 19, col.cyan, "center")
    alert.TextStrokeTransparency = 0.28
    local alertTrack = box(alertPanel, 18, 36, 544, 6, col.glass, 0.4, 3)
    local alertFill = box(alertTrack, 0, 0, 0, 6, col.amber, 0, 3)

    -- Pop-up Phản hồi Chiến đấu (Parry / Perfect Dodge / Combo / Phá giáp / Đoàn xe)
    local feedbackBox, feedbackStroke = panel(hud, 410, 178, 460, 34, col.cyan, 0.12, 6)
    local feedbackLabel = label(feedbackBox, 10, 3, 440, 28, "", 15, col.cyan, "center")
    feedbackLabel.TextStrokeTransparency = 0.25

    -- Thanh Phụ đề Âm thanh / Biến cố (Mục 04 Trợ năng — đặt dưới feedbackBox, không chồng lấn)
    local subBar = panel(hud, 340, 218, 600, 28, col.cyan, 0.22, 6)
    local subLabel = label(subBar, 10, 2, 580, 24, "", 12, col.light, "center")
    subBar.Visible = false

    -- Hộp Phòng tập Phản đòn & Đo độ lệch nhịp Parry (gom bảng trainUi)
    local trainBox, trainStroke = panel(hud, 24, 58, 290, 172, col.cyan, 0.12, 8, "left")
    local trainSpeedBtn = button(trainBox, 14, 32, 262, 30, T("trainSlowOff"), "Slow", 0, "secondary")
    trainSpeedBtn.TextSize = 12
    local trainCourseBtn = button(trainBox, 14, 66, 178, 30, "", "Course", 0, "primary")
    local trainLevelBtn = button(trainBox, 198, 66, 78, 30, "", "Level", 0, "secondary")
    trainCourseBtn.TextSize, trainLevelBtn.TextSize = 12, 12
    local trainUi = {
        box = trainBox,
        stroke = trainStroke,
        title = label(trainBox, 14, 8, 264, 20, T("trainTitle"), 13, col.cyan),
        speedBtn = trainSpeedBtn,
        courseBtn = trainCourseBtn,
        levelBtn = trainLevelBtn,
        streak = label(trainBox, 14, 102, 264, 20, "", 13, col.amber),
        timing = label(trainBox, 14, 126, 264, 38, T("trainWait"), 12, col.light),
    }
    trainBox.Visible = false

    -- Khung Điện ảnh ngắn có nút Bỏ qua cục bộ (gom bảng cinUi)
    local cinTop = box(hud, 0, 0, 1280, 36, col.ink, 0.12)
    local cinBot = box(hud, 0, 654, 1280, 66, col.ink, 0.12)
    cinTop.ZIndex = 9
    cinBot.ZIndex = 9
    cinTop.Visible = false
    cinBot.Visible = false
    local cinUi = {
        top = cinTop,
        bot = cinBot,
        title = label(cinBot, 32, 8, 860, 28, "", 20, col.cyan),
        sub = label(cinBot, 32, 36, 860, 22, "", 13, col.light),
        skipBtn = button(cinBot, 1086, 14, 162, 38, T("cinSkip"), "CinSkip", 0, "ghost"),
    }

    -- Hộp Hướng dẫn 90 giây đầu (có nút Bỏ qua)
    local tutBox, tutStroke = panel(hud, 24, 58, 290, 146, col.cyan, 0.38, 8, "left")
    local tutPhase = label(tutBox, 14, 8, 196, 18, "", 11, col.cyan)
    local tutSkipBtn = button(tutBox, 212, 6, 70, 24, T("tutSkip"), "UiSkipTut", 0, "ghost")
    tutSkipBtn.TextSize = 11
    local tutTitle = label(tutBox, 14, 28, 264, 22, "", 15, col.light)
    local tutBody = label(tutBox, 14, 52, 264, 60, "", 13, col.muted)
    local tutMeta = label(tutBox, 14, 114, 264, 16, "", 11, col.amber)
    local tutTrack = box(tutBox, 14, 134, 262, 5, col.glass, 0.4, 2)
    local tutFill = box(tutTrack, 0, 0, 0, 5, col.cyan, 0, 2)

    -- Cụm Chỉ số Sinh tồn Buồng lái (Readout)
    local readout, readoutStroke = panel(hud, 24, 444, 300, 204, col.cyan, 0.42, 8, "left")
    local roleBadge, roleBadgeText, roleBadgeStroke = badge(readout, 14, 10, 96, 22, "SOLO", col.cyan, col.ink)
    local callsign = label(readout, 116, 10, 172, 22, "", 13, col.light)
    local linkStatus = label(readout, 14, 33, 146, 16, "", 11, col.muted)
    ui.combatExtra = label(readout, 160, 33, 128, 16, "", 11, col.amber, "right")

    local barNames = { "barHp", "barEnergy", "barHeat", "barSync" }
    local barColors = { col.emerald, col.blue, col.amber, col.cyan }
    local barMarkers: { number? } = { 0.2, 0.3, 0.8, 0.7 }
    local barLabels: { TextLabel } = {}
    local barValues: { TextLabel } = {}
    local barGauges: { any } = {}
    for i = 1, 4 do
        local y = 56 + (i - 1) * 26
        barLabels[i] = label(readout, 14, y - 4, 54, 20, T(barNames[i]), 12, col.light)
        barGauges[i] = gauge(readout, 70, y, 166, 11, barColors[i], barMarkers[i])
        barValues[i] = label(readout, 240, y - 4, 48, 20, "", 13, col.light, "right")
    end

    -- Tình trạng 3 bộ phận & hồi chiêu + chi phí pin
    local partFrame = box(readout, 14, 158, 272, 19, col.glass, 0.45, 4)
    local parts = label(partFrame, 6, 0, 260, 18, "", 11, col.light, "center")
    local cooldowns = label(readout, 14, 178, 272, 13, "", 10, col.muted, "center")
    local energyHint = label(readout, 14, 191, 272, 12, "", 10, col.cyan, "center")

    -- Thẻ Mục tiêu & Giáp (Top Right)
    local targetBox, targetStroke = panel(hud, 966, 62, 290, 82, col.cyan, 0.42, 8, "top")
    local targetName = label(targetBox, 12, 8, 186, 22, "", 15, col.light)
    local dmgPop = label(targetBox, 200, 6, 78, 24, "", 16, col.amber, "right")
    local armorGauge = gauge(targetBox, 12, 34, 266, 8, col.amber, nil)
    local targetMeta = label(targetBox, 12, 48, 266, 28, "", 12, col.muted)

    -- Radar tròn + Cảnh báo hướng nguy hiểm
    local chartWrap = box(hud, 1062, 152, 194, 226, col.ink, 1)
    local chart = box(chartWrap, 3, 0, 188, 188, col.panel, 0.16, 94)
    local chartStroke = Theme.stroke(chart, col.cyan, 1.5, 0.45)
    -- Vòng đồng tâm & trục tọa độ
    local innerRing = box(chart, 44, 44, 100, 100, col.ink, 1, 50)
    Theme.stroke(innerRing, col.cyan, 1, 0.72)
    box(chart, 94, 8, 1, 172, col.cyan, 0.78)
    box(chart, 8, 94, 172, 1, col.cyan, 0.78)
    -- Tia quét radar (tắt khi Lite/ReduceFx)
    local sweep = box(chart, 93, 94, 2, 84, col.cyan, 0.55)
    sweep.AnchorPoint = Vector2.new(0.5, 0)
    sweep.Position = UDim2.fromOffset(94, 94)

    -- Chỉ thị hướng nguy hiểm trên vành radar
    local threatArrow = label(chart, 82, 0, 24, 24, "▲", 18, col.red, "center")
    threatArrow.Visible = false
    threatArrow.ZIndex = 5

    local marks: { TextLabel } = {}
    for i, v in ipairs({ "•", "•", "•", "•", "✚", "P", "!", "■", "◆", "×", "▲", "■", "■", "■", "■" }) do
        local mcol = if i == 11
            then col.light
            elseif i == 9 or i == 10 then col.red
            elseif i >= 12 then col.amber
            elseif i == 7 or i == 8 then col.amber
            elseif i == 5 or i == 6 then col.emerald
            else col.cyan
        marks[i] = label(chart, 0, 0, 22, 22, v, if i >= 12 then 13 elseif i == 11 then 17 else 18, mcol, "center")
        marks[i].ZIndex = if i >= 9 and i <= 11 then 4 else 3
    end
    local function mark(i: number, x: number, z: number, on: boolean)
        marks[i].Visible = on
        if not on then
            return
        end
        local rx, rz = x * 0.54, z * 0.54
        local dist = math.sqrt(rx * rx + rz * rz)
        if dist > 80 then
            rx = rx / dist * 80
            rz = rz / dist * 80
        end
        marks[i].Position = UDim2.fromOffset(83 + rx, 83 + rz)
    end
    local radarLegend = label(chartWrap, 0, 194, 194, 28, T("radarLegend"), 11, col.muted, "center")

    -- Thẻ Vai trò & Phím nhanh (Bottom Right trên PC)
    local keysBox, keysStroke = panel(hud, 962, 488, 294, 158, col.cyan, 0.42, 8, "top")
    local keys = label(keysBox, 14, 12, 266, 136, "", 14, col.light)
    keys.TextStrokeTransparency = 0.4

    -- Thanh gợi ý điều khiển đáy màn hình (PC / Gamepad)
    local hintBar = panel(hud, 24, 664, 1232, 38, col.cyan, 0.42, 6)
    local hint = label(hintBar, 12, 2, 1208, 34, "", 13, col.light, "center")

    -- Bỏ phiếu Đợt 3 (y=286..460, tách biệt hoàn toàn khỏi emergency y=488..644)
    local vote = panel(hud, 350, 286, 580, 174, col.amber, 0.05, 10, "top")
    local vtitle = label(vote, 16, 10, 548, 28, "", 17, col.amber, "center")
    local vtrack = box(vote, 24, 42, 532, 6, col.glass, 0.4, 3)
    local vfill = box(vtrack, 0, 0, 532, 6, col.amber, 0, 3)
    local vPump = button(vote, 20, 58, 264, 88, T("votePump"), "Pump", 0, "primary")
    local vRail = button(vote, 296, 58, 264, 88, T("voteRail"), "Rail", 0, "secondary")
    local vStatus = label(vote, 20, 148, 540, 20, "", 12, col.cyan, "center")

    -- Điều khiển cảm ứng Mobile / Tablet
    local touch = box(hud, 0, 0, 1280, 720, col.ink, 1)
    local stick = box(touch, 54, 474, 170, 170, col.panel, 0.38, 85)
    Theme.stroke(stick, col.cyan, 1.5, 0.45)
    local nub = box(stick, 60, 60, 50, 50, col.cyan, 0.18, 25)
    Theme.stroke(nub, col.light, 1, 0.4)
    local joy: any = nil
    local axis = Vector2.zero
    local function drag(ob: InputObject)
        local offset = (
            Vector2.new(ob.Position.X, ob.Position.Y)
            - stick.AbsolutePosition
            - stick.AbsoluteSize / 2
        ) / (scale.Scale * 64)
        axis = if offset.Magnitude > 1 then offset.Unit else offset
        nub.Position = UDim2.fromOffset(60 + axis.X * 56, 60 + axis.Y * 56)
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
            nub.Position = UDim2.fromOffset(60, 60)
        end
    end)
    local main: { TextButton } = {}
    for j = 1, 4 do
        local mb = button(
            touch,
            1004 + (j - 1) % 2 * 120,
            474 + math.floor((j - 1) / 2) * 92,
            110,
            84,
            "",
            "Pad",
            j,
            if j == 1 then "primary" else "secondary"
        )
        mb.TextSize = 15
        main[j] = mb
    end

    -- Bảng Lệnh nhanh (TAB / D-Pad Up) — nhãn động theo ánh xạ phím thực & thiết bị
    local menu = panel(hud, 330, 198, 620, 326, col.cyan, 0.05, 10, "top")
    local menuClose = button(menu, 582, 6, 30, 24, "×", "Menu", 0, "ghost")
    menuClose.TextSize = 12
    menuClose.ZIndex = 4
    local actions = {
        { "Đấm trái", "L-Punch", "Left", false },
        { "Đấm phải", "R-Punch", "Right", false },
        { "Đỡ", "Guard", "Guard", true },
        { "Lướt", "Dash", "Dash", true },
        { "Ghìm", "Pin", "Pin", true },
        { "Kéo", "Pull", "Pull", true },
        { "Pháo", "Cannon", "Gun", true },
        { "Kết liễu", "Finish", "Finish", true },
        { "Tản nhiệt", "Vent", "Vent", true },
        { "Sửa", "Repair", "Repair", true },
        { "Kỹ năng", "Skill", "Skill", true },
        { "Đổi đích", "Target", "Target", true },
        { "Overdrive", "Overdrive", "Drive", true },
        { "Khẩn cấp", "Emergency", "Emergency", true },
        { "Burst", "Burst", "Burst", true },
        { "Pháo ray", "Railgun", "Cannon", true },
        { "Liên lạc", "Ping", "Ping", true },
        { "Chậm", "Slow-Mo", "Slow", true },
        { "Buồng lái", "Cockpit", "Cockpit", true },
        { "Về sảnh", "Hangar", "Home", false },
    }
    ui.menuActions = actions
    ui.menuBtns = {}
    for j, a in ipairs(actions) do
        local ab = button(
            menu,
            14 + (j - 1) % 4 * 150,
            14 + math.floor((j - 1) / 4) * 52,
            142,
            44,
            a[1],
            a[3],
            0,
            if a[3] == "Home" then "danger" else "secondary"
        )
        ab.TextSize = 13
        ui.menuBtns[j] = ab
    end
    -- Dải chỉnh nhanh trong menu chiến đấu (gồm nút mở Đổi phím & Trợ năng)
    local mFxBtn = button(menu, 14, 276, 144, 36, T("fxOn"), "UiFx", 0, "ghost")
    local mScaleBtn = button(menu, 164, 276, 144, 36, TF("scaleLabel", 100), "UiScale", 0, "ghost")
    local mHandBtn = button(menu, 314, 276, 144, 36, T("handBtn"), "Hand", 0, "ghost")
    local mSetBtn = button(menu, 464, 276, 142, 36, T("settingsBtn"), "UiSettings", 0, "primary")
    mFxBtn.TextSize = 11
    mScaleBtn.TextSize = 11
    mHandBtn.TextSize = 11
    mSetBtn.TextSize = 11

    -- Bánh xe tín hiệu liên lạc nhanh (Z)
    local signals = panel(hud, 344, 260, 592, 132, col.cyan, 0.05, 10, "top")
    local signalsClose = button(signals, 554, 6, 30, 24, "×", "Ping", 0, "ghost")
    signalsClose.TextSize = 12
    signalsClose.ZIndex = 4
    for j, a in ipairs(C.pings :: { string }) do
        button(signals, 14 + (j - 1) % 3 * 190, 16 + math.floor((j - 1) / 3) * 52, 182, 44, a, "Signal", j, "secondary")
    end

    -- Nút Ngữ cảnh (Overdrive / Burst / Finish)
    local context = button(hud, 464, 584, 352, 54, "", "Context", 0, "primary")

    -- Khung Giao thức Khẩn cấp (Emergency Reactor Protocol)
    local emergency, emgStroke = panel(hud, 384, 488, 512, 156, col.amber, 0.05, 10, "top")
    local emgTitle = label(emergency, 14, 8, 484, 22, "", 16, col.amber, "center")
    local emgSub = label(emergency, 14, 30, 484, 18, T("emgEffect"), 12, col.light, "center")
    local emgAction = label(emergency, 14, 48, 484, 20, "", 13, col.cyan, "center")
    local emgWinTrack = box(emergency, 18, 70, 476, 6, col.glass, 0.4, 3)
    local emgWinFill = box(emgWinTrack, 0, 0, 476, 6, col.red, 0, 3)
    local emgHoldTrack = box(emergency, 18, 80, 476, 5, col.glass, 0.4, 2)
    local emgHoldFill = box(emgHoldTrack, 0, 0, 0, 5, col.cyan, 0, 2)

    local hold = button(emergency, 18, 92, 476, 52, "", "Emergency", 0, "primary")
    local port = button(emergency, 18, 92, 232, 52, T("emgPort"), "Emergency", -1, "primary")
    local starboard = button(emergency, 262, 92, 232, 52, T("emgStarboard"), "Emergency", 1, "primary")

    -- Các nút tiện ích trên cùng + Đồng hồ FPS thực tế (hỗ trợ đo hiệu năng Studio)
    local menuKey = button(hud, 1116, 14, 140, 34, T("menuBtn"), "Menu", 0, "ghost")
    local options = button(canvas, 24, 14, 122, 34, T("liteLabel"), "Lite", 0, "ghost")
    local langBtn = button(canvas, 152, 14, 48, 34, T("langBtn"), "UiLang", 0, "ghost")
    local fpsBox = box(canvas, 206, 14, 86, 34, col.panel, 0.25, 6)
    Theme.stroke(fpsBox, col.cyan, 1, 0.72)
    local fpsLabel = label(fpsBox, 4, 0, 78, 34, "-- FPS", 12, col.cyan, "center")
    local back = button(canvas, 1046, 646, 198, 48, T("backPhoto"), "Photo", 0, "primary")
    -- Phòng xem mẫu 360°: kéo để xoay, lăn để tới gần, xem xuyên giáp, thử từng động tác
    ui.viewBar = box(canvas, 36, 646, 640, 48, col.ink, 0.3, 8)
    ui.viewRay = button(ui.viewBar, 8, 7, 150, 34, "", "XRay", 0, "secondary")
    ui.viewPrev = button(ui.viewBar, 170, 7, 40, 34, "◀", "Motion", -1, "secondary")
    ui.viewName = label(ui.viewBar, 214, 7, 176, 34, "", 13, col.light, "center")
    ui.viewNext = button(ui.viewBar, 394, 7, 40, 34, "▶", "Motion", 1, "secondary")
    ui.viewHint = label(ui.viewBar, 446, 7, 186, 34, "", 11, col.muted)
    ui.viewRay.TextSize = 12

    -- =========================================================================
    -- 3. MÀN HÌNH KẾT QUẢ & REPLAY
    -- =========================================================================
    local report, reportStroke = panel(canvas, 216, 76, 848, 568, col.cyan, 0.04, 12, "top")
    local reportAccent = box(report, 0, 0, 848, 5, col.cyan, 0, 2)
    local result = label(report, 24, 18, 800, 52, "", 40, col.cyan, "center")
    local resultReason = label(report, 24, 72, 800, 26, "", 16, col.light, "center")
    local resultMeta = label(report, 24, 104, 800, 24, "", 14, col.muted, "center")
    box(report, 28, 138, 792, 1, col.cyan, 0.72)

    -- Cột trái: Thẻ chiến công Pilot
    local statGrid = box(report, 28, 154, 386, 262, col.glass, 0.35, 8)
    Theme.stroke(statGrid, col.cyan, 1, 0.72)
    local statCards: { { title: TextLabel, value: TextLabel } } = {}
    local statKeys = { "statDamage", "statBlock", "statBreak", "statCombo", "statAid" }
    for i = 1, 5 do
        local c = (i - 1) % 3
        local r = math.floor((i - 1) / 3)
        local w = if r == 1 then 178 else 116
        local x = if r == 1 then 12 + c * 184 else 12 + c * 122
        local card = box(statGrid, x, 12 + r * 84, w, 74, col.panel, 0.12, 6)
        Theme.stroke(card, col.cyan, 1, 0.78)
        statCards[i] = {
            title = label(card, 6, 8, w - 12, 18, T(statKeys[i]), 11, col.muted, "center"),
            value = label(card, 6, 30, w - 12, 34, "0", 24, col.light, "center"),
        }
    end
    local partnerBox = box(statGrid, 12, 186, 362, 64, col.panel, 0.14, 6)
    Theme.stroke(partnerBox, col.amber, 1, 0.65)
    local partnerTitle = label(partnerBox, 12, 8, 338, 18, T("partnerTitle"), 12, col.amber)
    local partnerLine = label(partnerBox, 12, 30, 338, 24, "", 14, col.light)

    -- Cột phải: Phần thưởng & Phân tích chiến thuật
    local rewardCard = box(report, 434, 154, 386, 120, col.glass, 0.3, 8)
    Theme.stroke(rewardCard, col.amber, 1.2, 0.5)
    local rewardTitle = label(rewardCard, 14, 10, 358, 20, T("rewardTitle"), 12, col.amber)
    local rewardText = label(rewardCard, 14, 36, 358, 72, "", 20, col.light)

    local tipCard = box(report, 434, 286, 386, 130, col.glass, 0.35, 8)
    Theme.stroke(tipCard, col.cyan, 1, 0.68)
    local tipTitle = label(tipCard, 14, 10, 358, 20, T("tipTitle"), 12, col.cyan)
    local tipText = label(tipCard, 14, 34, 358, 86, "", 14, col.light)

    -- Hàng nút kết trận
    local again = button(report, 28, 436, 386, 54, T("btnAgain"), "Again", 0, "primary")
    local swap = button(report, 434, 436, 386, 54, T("btnSwap"), "Swap", 0, "secondary")
    local replayBtn = button(report, 28, 500, 386, 48, T("btnReplay"), "Replay", 0, "secondary")
    local homeBtn = button(report, 434, 500, 386, 48, T("btnHome"), "Home", 0, "ghost")
    report.Name, homeBtn.Name, again.Name = "Report", "HomeBtn", "AgainBtn"
    ui.analysis = (require(script.Parent.HudReport) :: any).new(report)
    ui.analysisBtn = button(report, 676, 18, 148, 34, "", "UiAnalysis", 0, "secondary")
    ui.analysisBtn.TextSize, ui.analysisBtn.Name = 12, "AnalysisBtn"

    -- Toast thông báo ngắn (cuối màn hình, dưới HUD)
    local toast = label(canvas, 240, 666, 800, 38, "", 18, col.amber, "center")
    toast.TextStrokeTransparency = 0.22
    toast.ZIndex = 10

    ui.contrastPanels = { lobby, right, pilotsPanel, header, alertPanel, feedbackBox, subBar, tutBox, readout, targetBox, keysBox, vote, emergency, report }
    ui.contrastBaseAlpha = {}
    for idx, p in ipairs(ui.contrastPanels) do
        ui.contrastBaseAlpha[idx] = p.BackgroundTransparency
    end
    ui.contrastStrokes = { headerStroke, alertStroke, feedbackStroke, tutStroke, readoutStroke, targetStroke, keysStroke, emgStroke, reportStroke }
    ui.contrastBaseStroke = {}
    for idx, st in ipairs(ui.contrastStrokes) do
        ui.contrastBaseStroke[idx] = { st.Thickness, st.Transparency }
    end

    -- =========================================================================
    -- HELPERS CẬP NHẬT THANH GAUGE & HOẠT ẢNH MƯỢT (ZERO-ALLOCATION)
    -- =========================================================================
    local function setGaugeTarget(g: any, ratio: number, fillColor: Color3?)
        g.target = math.clamp(ratio, 0, 1)
        if fillColor then
            g.fill.BackgroundColor3 = fillColor
        end
        if ui.reduceFx or ui.lite then
            g.shown = g.target
            g.trailRatio = g.target
            g.fill.Size = UDim2.fromOffset(math.floor(g.width * g.shown + 0.5), g.height)
            g.trail.Size = UDim2.fromOffset(math.floor(g.width * g.trailRatio + 0.5), g.height)
        end
    end

    local function stepGauge(g: any, dt: number)
        local target = g.target or 0
        if g.settled and g.shown == target and g.trailRatio == target then
            return
        end
        if math.abs(g.shown - target) > 0.002 then
            g.shown += (target - g.shown) * math.min(1, dt * 14)
        else
            g.shown = target
        end
        if g.trailRatio > g.shown + 0.002 then
            g.trailRatio = math.max(g.shown, g.trailRatio - dt * 0.45)
        else
            g.trailRatio = g.shown
        end
        g.fill.Size = UDim2.fromOffset(math.floor(g.width * g.shown + 0.5), g.height)
        g.trail.Size = UDim2.fromOffset(math.floor(g.width * g.trailRatio + 0.5), g.height)
        g.settled = g.shown == target and g.trailRatio == target
    end

    local function triggerFeedback(text: string, color: Color3)
        ui.feedbackText = text
        ui.feedbackColor = color
        ui.feedbackTimer = 1.9
        feedbackLabel.Text = text
        feedbackLabel.TextColor3 = color
        feedbackStroke.Color = color
        feedbackBox.Visible = true
    end

    local function setEdges(color: Color3, alpha: number)
        for _, e in ipairs(edges) do
            e.BackgroundColor3 = color
            e.BackgroundTransparency = alpha
        end
    end

    local padLocaleMap: { [string]: string } = {
        Left = "padLeft",
        Right = "padRight",
        Guard = "padGuard",
        Dash = "padDash",
        Pin = "padPin",
        Pull = "padPull",
        Gun = "padGun",
        Target = "padTarget",
    }

    local ctxLocaleMap: { [string]: string } = {
        Finish = "ctxFinish",
        Drive = "ctxDrive",
        Burst = "ctxBurst",
        Emergency = "ctxEmergency",
    }

    -- =========================================================================
    -- HÀM CẬP NHẬT CHÍNH TỪ TRẠNG THÁI SERVER
    -- =========================================================================
    paint = function(d: any, state: any)
        screen.Enabled = true
        ui.lastData = d
        ui.lastState = state
        ui.lite = state.lite == true
        ui.watching = state.watch == true

        local s = d.s
        local home = not s
        local ended = s and s.status ~= "Play" and not state.watch
        local final = ended and not state.finale -- the last scene plays first
        local gameOn = not home and not ended
        ui.active = gameOn

        -- Reset bộ đếm phản hồi khi sang trận mới
        if d.epoch ~= ui.lastEpoch then
            ui.lastEpoch = d.epoch
            ui.prevDamage = 0
            ui.prevBlock = 0
            ui.prevDodge = 0
            ui.prevCombo = 0
            ui.prevBreaks = 0
            ui.prevNotice = ""
            ui.lastConvoyState = ""
            ui.feedbackTimer = 0
            ui.dmgPopTimer = 0
            ui.subTimer = 0
            ui.parryStreak = 0
            ui.parryMsg = ""
            ui.replayStart = 0
            ui.replayMax = 1
            Tutorial.resetForEpoch(tutProgress, d.epoch)
        end

        lobby.Visible = home and not state.photo and not state.stage -- stage: the bay shows a repair or a launch
        right.Visible = lobby.Visible
        pilotsPanel.Visible = lobby.Visible
        communityPanel.Visible = lobby.Visible
        bagUi.panel.Visible = lobby.Visible and state.bag
        back.Visible = home and state.photo and not state.stage
        ui.viewBar.Visible = back.Visible
        if back.Visible then
            setText(ui.viewRay, T(if state.xray then "viewRayOn" else "viewRay"))
            setText(ui.viewName, if state.motion then state.motion[1] else T("viewMotion"))
            setText(ui.viewHint, T("viewHint"))
        end
        report.Visible = final == true
        hud.Visible = gameOn

        modals.updateCodex(lobby.Visible and ui.codexOpen and not state.bag and not ui.settingsOpen, ui.lang, d.codex or 0, ui.codexTab)
        modals.updateSettings(
            ui.settingsOpen and not state.photo and not state.watch,
            ui.lang,
            ui.subtitles,
            ui.holdRepeat,
            ui.reduceFx,
            ui.highContrast,
            ui.hudScale,
            ui.listeningAction,
            ui.settingsNote
        )

        -- Áp dụng chế độ Tương phản cao cục bộ (Accessibility — giữ nguyên độ mờ gốc khi tắt)
        if ui.appliedContrast ~= ui.highContrast then
            ui.appliedContrast = ui.highContrast
            for idx, p in ipairs(ui.contrastPanels) do
                p.BackgroundTransparency = if ui.highContrast then 0.02 else ui.contrastBaseAlpha[idx]
            end
            for idx, st in ipairs(ui.contrastStrokes) do
                local orig = ui.contrastBaseStroke[idx]
                st.Thickness = if ui.highContrast then 2.0 else orig[1]
                st.Transparency = if ui.highContrast then 0.1 else orig[2]
            end
        end

        local padNow = UIS.TouchEnabled and not UIS.KeyboardEnabled
        local devNow = if padNow then "touch" elseif UIS.GamepadEnabled then "gamepad" else "pc"

        options.Visible = not state.photo and not state.watch
        langBtn.Visible = options.Visible
        fpsBox.Visible = options.Visible
        local liteText = if devNow == "pc"
            then TF(if state.lite then "liteLabel" else "cinemaLabel", boundKey("Lite"))
            else T(if state.lite then "litePlain" else "cinemaPlain")
        setText(options, liteText)
        setText(langBtn, T("langBtn"))
        setText(back, if devNow == "pc" then T("backPhoto") .. "  /  " .. boundKey("Cockpit") else T("backPhoto"))

        -- Cập nhật nhãn đa ngôn ngữ các nút tùy chọn (có dirty-check)
        local fxText = if ui.reduceFx then T("fxOff") else T("fxOn")
        local scaleText = TF("scaleLabel", math.floor(ui.hudScale * 100 + 0.5))
        local handText = if state.hand then T("handLeft") else T("handRight")
        setText(fxBtn, fxText)
        setText(scaleBtn, scaleText)
        setText(handBtn, handText)
        setText(mFxBtn, fxText)
        setText(mScaleBtn, scaleText)
        setText(mHandBtn, handText)
        setText(mSetBtn, T("settingsBtn"))

        local toastStr = if state.confirm then T("confirmPrefix") .. state.confirm else d.msg
        setText(toast, toastStr)
        toast.Visible = toastStr ~= "" and not state.watch

        if home then
            lobbyHeader.Text = T("stationHeader")
            lobbyTitle.Text = T("title")
            presetBtn.Text = T("presetBtn")
            setText(bagBtn, T("bagBtn"))
            setText(photoBtn, if devNow == "pc" then T("photoBtn") .. " / " .. boundKey("Cockpit") else T("photoBtn"))
            setText(codexBtn, T("codexBtn"))
            setText(settingsBtn, T("settingsBtn"))
            profileTitle.Text = T("profileTitle")
            pilotsHint.Text = T("pilotsHint")
            setText(loadoutTip, CodexData.recommendLoadout(d.contract, d.frame, ui.lang))
            setText(bagUi.nextBtn, T("bagNext"))
            setText(bagUi.equipBtn, T("bagEquip"))
            setText(bagUi.craftBtn, T("bagCraft"))
            setText(bagUi.recycleBtn, T("bagRecycle"))
            setText(bagUi.tuneBtn, T("bagTune"))
            setText(bagUi.evolveBtn, T("bagEvolve"))
            setText(bagUi.fuseBtn, T("bagFuse"))
            setText(bagUi.odds, T("bagOdds"))
            setText(bagUi.note, T("bagNote"))

            local f = C.frames[d.frame]
            local fCol = hexColor(f.color)
            frameAccent.BackgroundColor3 = fCol
            frameBadge.BackgroundColor3 = fCol
            frameBadgeStroke.Color = fCol
            frameBadgeText.Text = "MK " .. C.serial[d.frame] .. " • " .. f.gun
            frameBadgeText.TextColor3 = col.ink

            community.Text = TF(
                "worldBanner",
                if d.world.cloud then T("worldCloud") else T("worldLocal"),
                d.world.amount,
                d.world.goal
            )
            setGaugeTarget(worldGauge, d.world.amount / math.max(1, d.world.goal), col.cyan)

            frameBtn.Text = f.name .. "   ›"
            seatBtn.Text = d.pref .. "  ›"
            specBtn.Text = C.roles[d.role] .. "  ›"
            ui.mapBtn.Text = (if ui.lang == "en" then "MAP" else "BẢN ĐỒ") .. "\n" .. (C.mapNames[d.map or C.map[d.contract]] or "") .. "  ›"
            local aim = C.missions[d.contract]
            modeBtn.Text = "0" .. d.contract .. "  /  " .. C.modes[d.contract] .. "   ›"
                .. (if aim.side then "\n★ " .. (if ui.lang == "en" then aim.en else aim.text) else "")
            local level = C.tiers[d.tier or 1]
            ui.tierBtn.Text = (if ui.lang == "en" then level.en else level.name) .. "  ›"
            local roleTradeoff = if d.role == 1
                then (if ui.lang == "en" then "+20% dmg / +15% taken" else "+20% công / +15% sát thương nhận")
                elseif d.role == 2 then (if ui.lang == "en" then "-45% taken / -15% dmg" else "-45% sát thương nhận / -15% công")
                elseif d.role == 3 then (if ui.lang == "en" then "Expose core 6s / 20 PWR" else "Mở lõi 6s / tốn 20 PIN")
                else (if ui.lang == "en" then "-30 Heat +55 HP / 30s CD" else "-30 Nhiệt +55 HP / hồi 30s")
            setText(
                info,
                C.info[d.contract] .. " • " .. C.perk[d.frame] .. " • " .. C.roles[d.role] .. " (" .. roleTradeoff .. ")"
            )
            local specRatios = {
                math.clamp(f.hp / 670, 0.2, 1),
                math.clamp(f.speed / 39, 0.2, 1),
                math.clamp(f.power / 1.2, 0.2, 1),
            }
            for i = 1, 3 do
                setText(specLabels[i], T(specKeys[i]))
                specBars[i].Size = UDim2.fromOffset(math.floor(92 * specRatios[i] + 0.5), 6)
            end
            credits.Text = TF(
                "creditsLine",
                d.credits,
                d.scrap,
                if d.transient then T("sessionMode") else T("testMode")
            )
            for i, b in ipairs(slots) do
                local isAlt = C.alt(d.kit, i)
                b.Text = C.slots[i][1] .. "\n" .. C.slots[i][if isAlt then 3 else 2]
                b.BackgroundColor3 = if isAlt then col.slateHi else col.slate
                slotStrokes[i].Color = if isAlt then col.amber else col.cyan
                slotStrokes[i].Transparency = if isAlt then 0.25 else 0.75
            end
            local loadCost = C.costOf(d.kit)
            mass.Text = TF("massLine", loadCost, f.mass, f.hp, f.speed)
            setGaugeTarget(
                massGauge,
                loadCost / math.max(1, f.mass),
                if loadCost >= f.mass then col.amber else col.cyan
            )
            start.Text = if d.busy
                then T("launchBusy")
                elseif d.ready then TF("launchCancel", d.countdown)
                else T("launchReady")
            start.BackgroundColor3 = if d.busy then col.slate elseif d.ready then col.amber else col.cyan

            profile.Text = TF(
                "profileBody",
                d.wins,
                d.rank,
                d.solo,
                d.bond,
                math.min(3, d.weekly),
                d.codex,
                if d.legacy then TF("profilePrev", d.legacy.route, d.legacy.wave) else T("profileDefault")
            )
            setText(bagUi.title, TF("bagTitle", d.owned))
            setGaugeTarget(bagUi.gauge, d.owned / 80, if d.owned >= 70 then col.red else col.amber)
            setText(bagUi.item, d.item)

            local lines = {}
            for _, a in ipairs(d.team) do
                table.insert(
                    lines,
                    "["
                        .. a[2]
                        .. "] "
                        .. a[1]
                        .. " • MK "
                        .. C.serial[a[3]]
                        .. " (Kit "
                        .. a[4]
                        .. ")"
                        .. (if a[5] then " ✓" else "")
                )
            end
            pilots.Text = table.concat(lines, "   |   ")
            return
        end

        if final then
            local st = d.stat
            local won = s.status == "Win"
            local accent = if won then col.cyan else col.red
            reportAccent.BackgroundColor3 = accent
            reportStroke.Color = accent
            result.Text = if won then T("winTitle") else T("lossTitle")
            result.TextColor3 = accent
            resultReason.Text = s.tip

            local branchLabel = if s.branch == "Pump"
                then T("branchPump")
                elseif s.branch == "Rail" then T("branchRail")
                else T("branchNone")
            local branchImpact = if s.branch == "Pump"
                then T("branchPumpImpact")
                elseif s.branch == "Rail" then T("branchRailImpact")
                else T("branchNoneImpact")
            local missionPins = C.missions[s.mode] and C.missions[s.mode].pins
            local startPins, triggeredPins = 0, 0
            for j = 1, 4 do
                local hadPin = if missionPins then missionPins[j] == true else true
                if hadPin then
                    startPins += 1
                    if s.pins and s.pins[j] == false then
                        triggeredPins += 1
                    end
                end
            end
            local convoyPct = math.clamp(math.floor(((s.cart or -86) + 86) / 176 * 100 + 0.5), 0, 100)
            resultMeta.Text = string.format(
                "%s  •  %d/5  •  %s  •  %02d:%02d",
                C.modes[s.mode] .. " (" .. (if ui.lang == "en" then C.tiers[s.tier].en else C.tiers[s.tier].name) .. ")",
                s.wave,
                branchLabel,
                math.floor(s.t / 60),
                math.floor(s.t % 60)
            )

            local statVals = { st.damage, st.block, st.breaks, st.combo, st.aid }
            for i = 1, 5 do
                statCards[i].title.Text = T(statKeys[i])
                statCards[i].value.Text = tostring(statVals[i])
            end

            partnerBox.Visible = d.other ~= nil
            if d.other then
                partnerTitle.Text = T("partnerTitle")
                partnerLine.Text = TF("partnerLine", d.other.damage, d.other.block, d.other.breaks or 0)
            end

            rewardTitle.Text = T("rewardTitle")
            rewardText.Text = (if d.reward and d.reward ~= "" then d.reward else "...")
                .. (if C.missions[s.mode].side
                    then "\n" .. (if s.side.ok and won then "★ " else "× ") .. (if ui.lang == "en" then C.missions[s.mode].en else C.missions[s.mode].text)
                    else "")
            tipTitle.Text = T("tipTitle")
            tipText.Text = branchImpact
                .. "\n"
                .. TF(
                    "reportHarborLine",
                    Locale.convoyResult(ui.lang, if s.mode == 1 and s.convoy then s.convoy.state else nil, convoyPct),
                    s.saved or 0,
                    triggeredPins,
                    startPins
                )
                .. "\n"
                .. Keybinds.formatReportTip(keysStore, st.block, st.breaks, devNow, ui.lang)

            swap.Visible = d.dual
            swap.Text = if d.swap then T("btnSwapWait") else T("btnSwap")
            again.Size = UDim2.fromOffset(if d.dual then 386 else 792, 54)
            again.Text = if d.ready then T("btnAgainReady") else T("btnAgain")
            replayBtn.Text = T("btnReplay")
            ui.analysis.show(ui.analysisOpen == true, d, ui.lang)
            setText(ui.analysisBtn, T(if ui.analysisOpen then "anaClose" else "anaOpen"))
            homeBtn.Text = T("btnHome")
            return
        end

        -- =====================================================================
        -- CHIẾN ĐẤU TRỰC TIẾP & REPLAY
        -- =====================================================================
        local m, e, t = s.mechs[d.index], s.enemy, s.t
        local pad = UIS.TouchEnabled and not UIS.KeyboardEnabled
        local device = if pad then "touch" elseif UIS.GamepadEnabled then "gamepad" else "pc"

        -- Replay UI overlay (ẩn HUD chiến đấu để không chồng lấn letterbox)
        replayTop.Visible = state.watch
        replayBot.Visible = state.watch
        header.Visible = not state.watch
        readout.Visible = not state.watch
        targetBox.Visible = not state.watch
        chartWrap.Visible = not state.watch
        if state.watch then
            if ui.replayStart == 0 or t < ui.replayStart then
                ui.replayStart = t
                ui.replayMax = math.max(6, ui.replayMax)
            end
            local rel = math.max(0, t - ui.replayStart)
            if rel > ui.replayMax then
                ui.replayMax = rel
            end
            replayTag.Text = T("replayBadge")
            setText(ui.replayAngle, T("angle" .. (state.angle or "Side")))
            setText(ui.replayStill, T(if state.still then "replayGo" else "replayStop"))
            setText(ui.replayEnd, T("replayEnd"))
            replayInfo.Text = TF("phaseFmt", C.foes[e.kind].name, math.max(0, math.ceil(e.hp)), math.ceil(e.max), e.phase)
                .. "  •  "
                .. C.modes[s.mode]
            replayFill.Size = UDim2.fromOffset(math.floor(720 * math.clamp(rel / math.max(0.1, ui.replayMax), 0, 1)), 8)
            replayClock.Text = string.format("%02d:%02d", math.floor(t / 60), math.floor(t % 60))
        else
            ui.replayStart = 0
        end

        -- Theo dõi sự kiện chiến đấu để bật Pop-up phản hồi tức thì & Hit-flash viền
        if not state.watch and m.hit and m.hit > 0 and m.hit ~= ui.lastMechHit then
            ui.lastMechHit = m.hit
            if not ui.reduceFx then
                ui.hitFlash = 0.24
            end
        end
        if not state.watch and d.stat then
            local st = d.stat
            if st.damage > ui.prevDamage then
                local delta = st.damage - ui.prevDamage
                ui.dmgPopText = "+" .. tostring(delta)
                ui.dmgPopTimer = 0.85
                dmgPop.Text = ui.dmgPopText
                dmgPop.Visible = true
            end
            if st.combo > ui.prevCombo then
                local cname = if s.notice and s.notice ~= "" then s.notice else "COMBO"
                triggerFeedback(TF("fbCombo", cname), col.cyan)
            elseif st.breaks > ui.prevBreaks then
                triggerFeedback(T("fbBreak"), col.amber)
            elseif st.block > ui.prevBlock then
                if (m.counter or 0) > t then
                    triggerFeedback(
                        TF(
                            "fbParry",
                            Keybinds.inputLabel(keysStore, "Pin", device, ui.lang),
                            Keybinds.inputLabel(keysStore, "Gun", device, ui.lang)
                        ),
                        col.cyan
                    )
                else
                    triggerFeedback(T("fbBlock"), col.emerald)
                end
            elseif (st.dodge or 0) > ui.prevDodge then
                triggerFeedback(T("fbPerfectDodge"), col.overdrive)
            elseif (m.counter or 0) > t and ui.feedbackTimer <= 0.1 then
                triggerFeedback(TF("fbCounter", math.max(0, m.counter - t)), col.cyan)
            end
            ui.prevDamage = st.damage
            ui.prevBlock = st.block
            ui.prevDodge = st.dodge or 0
            ui.prevCombo = st.combo
            ui.prevBreaks = st.breaks
            ui.prevNotice = s.notice or ""
        end
        -- Phản hồi tức thì theo trạng thái đoàn xe xác thực từ server (s.convoy.state)
        local convoy = s.convoy
        local cState = if convoy then convoy.state else ""
        if not state.watch and cState ~= "" and cState ~= ui.lastConvoyState then
            if cState == "Saved" then
                triggerFeedback(T("fbConvoySaved"), col.emerald)
            elseif cState == "Pin" then
                triggerFeedback(T("fbConvoyPin"), col.amber)
            elseif cState == "Hit" then
                triggerFeedback(T("fbConvoyHit"), col.red)
            end
            ui.lastConvoyState = cState
        end
        feedbackBox.Visible = ui.feedbackTimer > 0 and not state.watch and not state.menu and not state.signals

        -- Cập nhật Radar & Chỉ thị hướng nguy hiểm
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
        local pinCoords = { { -62, -55 }, { 62, -55 }, { -62, 55 }, { 62, 55 } }
        for j = 1, 4 do
            mark(11 + j, pinCoords[j][1], pinCoords[j][2], s.pins ~= nil and s.pins[j] == true)
        end
        radarLegend.Text = T("radarLegend")
        sweep.Visible = not ui.lite and not ui.reduceFx

        local threat = e.hp > 0 and (e.state == "Wind" or e.state == "Dive")
        local hazardThreat = s.hazard and s.hazard.expire > t
        local addThreat = s.add ~= nil
        local convoyThreat = convoy ~= nil and (cState == "Come" or cState == "Threat")
        if threat or hazardThreat or addThreat or convoyThreat then
            local tx = if threat
                then (e.tx or e.x)
                elseif convoyThreat then (convoy.x or s.cart or 0)
                elseif addThreat then s.add.x
                else s.hazard.x
            local tz = if threat
                then (e.tz or e.z)
                elseif convoyThreat then (convoy.z or 90)
                elseif addThreat then s.add.z
                else s.hazard.z
            local ang = math.atan2(tx - m.x, -(tz - m.z))
            threatArrow.Visible = true
            threatArrow.Position = UDim2.fromOffset(82 + math.sin(ang) * 82, 82 - math.cos(ang) * 82)
            threatArrow.Rotation = math.deg(ang)
            local isUnblock = threat and (e.attack == "Shock" or e.unblockable == true)
            threatArrow.TextColor3 = if isUnblock or hazardThreat then col.critical else col.amber
            chartStroke.Color = threatArrow.TextColor3
        else
            threatArrow.Visible = false
            chartStroke.Color = col.cyan
        end

        -- Tương thích bố cục PC / Mobile / Gamepad (không chồng lấn)
        touch.Visible = pad and not state.watch
        local learning = tutBox.Visible or state.menu or s.t < 25 -- the list of keys leaves the picture once they are known; the menu brings it back
        keysBox.Visible = not pad and not state.watch and learning
        hintBar.Visible = keysBox.Visible
        menuKey.Visible = not state.watch
        setText(
            menuKey,
            if device == "pc"
                then "TAB • " .. T("menuBtn")
                elseif device == "gamepad" then "D-Pad ↑ • " .. T("menuBtn")
                else T("menuBtn")
        )
        readout.Position = if pad then UDim2.fromOffset(18, 56) else UDim2.fromOffset(if keysStore.settings.side then 956 else 24, 444)
        keysBox.Position = UDim2.fromOffset(if keysStore.settings.side then 24 else 962, 488)
        tutBox.Position = if pad then UDim2.fromOffset(18, 266) else UDim2.fromOffset(24, 58)
        trainUi.box.Position = tutBox.Position
        menu.Visible = state.menu and not state.watch and not ui.settingsOpen
        if menu.Visible then
            local isEn = ui.lang == "en"
            for j, a in ipairs(ui.menuActions) do
                local cap = if isEn then a[2] else a[1]
                if a[4] and device == "pc" then
                    setText(ui.menuBtns[j], cap .. " [" .. Keybinds.inputLabel(keysStore, a[3], "pc", ui.lang) .. "]")
                elseif a[4] and device == "gamepad" then
                    local gKey = Keybinds.inputLabel(keysStore, a[3], "gamepad", ui.lang)
                    setText(ui.menuBtns[j], if gKey ~= "D-Pad ↑" then cap .. " [" .. gKey .. "]" else cap)
                else
                    setText(ui.menuBtns[j], cap)
                end
            end
        end
        signals.Visible = state.signals and not state.watch and not ui.settingsOpen

        -- Phòng tập phản đòn & Máy đo độ lệch nhịp Parry (Mục 08)
        trainUi.box.Visible = s.mode == 9 and not state.watch and not state.menu and not state.signals and not ui.settingsOpen
        if trainUi.box.Visible then
            setText(trainUi.title, T("trainTitle"))
            local slowTag = Keybinds.inputLabel(keysStore, "Slow", device, ui.lang)
            setText(trainUi.speedBtn, TF(if s.slow then "trainSlowOn" else "trainSlowOff", slowTag))
            local course = s.course or 1
            setText(trainUi.courseBtn, TF("trainCourse", T("trainCourse" .. course)))
            setText(trainUi.levelBtn, TF("trainLevel", s.level or 1))
            setText(
                trainUi.streak,
                if course == 1 then TF("trainStreak", ui.parryStreak, ui.parryBest)
                    elseif course == 4 or course == 5 then TF("trainHarm", s.last or 0)
                    else TF("trainDone", s.done or 0)
            )
            local drillText = if s.drill
                then TF("trainDrillFmt", s.drill.attack or "Rush", s.clean or 0)
                elseif course ~= 1 then T("trainTip" .. course)
                elseif ui.parryMsg ~= "" then ui.parryMsg
                else T("trainWait")
            setText(trainUi.timing, drillText)
            trainUi.timing.TextColor3 = if s.drill then col.cyan else ui.parryColor
            trainUi.stroke.Color = if ui.parryStreak >= 3 then col.emerald else col.cyan
        end

        -- Phụ đề âm thanh & biến cố (Mục 04)
        subBar.Visible = ui.subtitles
            and ui.subTimer > 0
            and not state.watch
            and not state.menu
            and not state.signals
            and not vote.Visible
            and not ui.settingsOpen
            and not ui.cinActive
        if subBar.Visible then
            setText(subLabel, ui.subText)
        end

        -- Bỏ phiếu Đợt 3
        local wasVoting = vote.Visible
        vote.Visible = s.voting > t and not state.watch and not state.menu and not state.signals and not ui.settingsOpen
        if vote.Visible then
            local left = math.max(0, s.voting - t)
            vtitle.Text = TF("voteTitle", math.ceil(left))
            vfill.Size = UDim2.fromOffset(math.floor(532 * math.clamp(left / C.tune.vote, 0, 1)), 6)
            vPump.Text = TF("votePump", if device == "pc" then "1 • " else "")
            vRail.Text = TF("voteRail", if device == "pc" then "2 • " else "")
            vStatus.Text = if d.vote then TF("voteChosen", d.vote) else ""
            if not wasVoting and UIS.GamepadEnabled then
                Gui.SelectedObject = vPump
            end
        end

        -- Header Boss & Nhiệm vụ (kèm thanh Poise mất thăng bằng)
        enemy.Text = TF("phaseFmt", C.foes[e.kind].name, math.max(0, math.ceil(e.hp)), math.ceil(e.max), e.phase)
        setGaugeTarget(bossGauge, e.hp / math.max(1, e.max), if e.opened > t then col.amber else col.red)
        local hasPoise = e.poiseMax ~= nil and e.poiseMax > 0 and e.hp > 0
        ui.poiseGauge.bg.Visible = hasPoise
        if hasPoise then
            local pRatio = (e.poise or 0) / math.max(1, e.poiseMax)
            setGaugeTarget(ui.poiseGauge, pRatio, if pRatio >= 0.75 then col.overdrive else col.amber)
        end
        phaseTick70.Visible = e.kind == 3
        phaseTick35.Visible = e.kind == 3
        mission.Text = TF(
            "missionFmt",
            C.modes[s.mode],
            s.wave,
            math.ceil(s.core),
            math.floor(t / 60),
            math.floor(t % 60),
            s.saved
        )
        local livePins = 0
        if s.pins then
            for j = 1, 4 do
                if s.pins[j] == true then
                    livePins += 1
                end
            end
        end
        local convoyPct = math.clamp(math.floor(((s.cart or -86) + 86) / 176 * 100 + 0.5), 0, 100)
        objective.Text = if cState == "Threat"
            then TF("objConvoyThreat", math.max(0, math.ceil((convoy.untilAt or t) - t)))
            elseif cState == "Come" then TF("objConvoyCome", math.max(0, math.ceil((convoy.untilAt or t) - t)))
            elseif s.add then TF("objAdd", Keybinds.inputLabel(keysStore, "Gun", device, ui.lang), math.ceil(s.add.hp))
            elseif s.crisis > t then TF("objCrisis", math.ceil(s.crisis - t))
            elseif (s.blackout or 0) > t then TF("objBlackout", math.ceil(s.blackout - t))
            elseif s.rail and s.wave == 5 then TF("objRailReady", Keybinds.inputLabel(keysStore, "Cannon", device, ui.lang))
            elseif s.expiry > t then s.notice
            elseif (s.mode == 5 or (s.mode == 1 and s.wave == 1)) and (s.cart or 90) < 90 then TF("objConvoy", convoyPct, livePins)
            else C.info[s.mode]
                .. (if C.missions[s.mode].side
                    then "  ★ "
                        .. (if ui.lang == "en" then C.missions[s.mode].en else C.missions[s.mode].text)
                        .. (if s.side.ok then " ✓" else "")
                    else "")

        -- Alert Banner & Trạng thái Overdrive / Emergency / Lock / Threat / Convoy
        local alertMsg = ""
        local alertCol = col.cyan
        local alertRatio = 0
        ui.edgeMode = ""
        if state.watch then
            alertMsg = ""
        elseif m.hp <= 0 then
            alertMsg = TF("downedAlert", math.max(0, math.ceil((m.revive or 0) - t)))
            alertCol = col.critical
            alertRatio = math.clamp(((m.revive or 0) - t) / C.tune.rescue, 0, 1)
            ui.edgeMode = "Danger"
        elseif threat then
            local rem = math.max(0, (e.untilAt or 0) - t)
            local dur = math.max(0.5, e.duration or 1.65)
            local unblockable = e.attack == "Shock" or e.unblockable == true
            if e.attack == "Crush" then
                alertMsg = (if ui.lang == "en" then "CRUSH " else "NGHIỀN ")
                    .. Tutorial.crush(ui.lang == "en", d.seat, device, e.exposed, e.struck, boundKey)
                    .. string.format(" %.1fs", rem)
                alertCol = if e.struck then col.emerald elseif e.exposed then col.overdrive else col.critical
                ui.edgeMode = if e.struck then "Overdrive" else "Danger"
            elseif unblockable then
                alertMsg = TF("unblockableFmt", e.attack, if device == "pc" then boundKey("Dash") elseif device == "gamepad" then "LB" else T("padDash"), rem)
                alertCol = col.critical
                ui.edgeMode = "Danger"
            else
                alertMsg = TF("blockableFmt", e.attack, if device == "pc" then boundKey("Guard") elseif device == "gamepad" then "LT" else T("padGuard"), rem)
                alertCol = col.amber
            end
            alertRatio = math.clamp(1 - rem / dur, 0, 1)
        elseif cState == "Threat" or cState == "Come" then
            local rem = math.max(0, (convoy.untilAt or t) - t)
            alertMsg = TF(if cState == "Threat" then "convoyBannerThreat" else "convoyBannerCome", math.ceil(rem))
            alertCol = if cState == "Threat" then col.critical else col.amber
            alertRatio = math.clamp(rem / (if cState == "Threat" then 12 else 9), 0, 1)
        elseif m.mode == "Critical" then
            local rem = math.max(0, (m.untilAt or 0) - t)
            alertMsg = TF("criticalBanner", rem)
            alertCol = col.amber
            alertRatio = math.clamp(rem / C.tune.critical, 0, 1)
            ui.edgeMode = "Critical"
        elseif m.mode == "Lock" then
            local rem = math.max(0, (m.untilAt or 0) - t)
            alertMsg = TF("lockBanner", rem)
            alertCol = col.red
            alertRatio = math.clamp(rem / C.tune.lock, 0, 1)
            ui.edgeMode = "Danger"
        elseif (m.od or 0) > t then
            local rem = math.max(0, m.od - t)
            alertMsg = TF("overdriveBanner", rem)
            alertCol = col.overdrive
            alertRatio = math.clamp(rem / C.tune.overdrive, 0, 1)
            ui.edgeMode = "Overdrive"
        elseif m.mode == "Hot" then
            alertMsg = T("hotBanner")
            alertCol = col.red
            alertRatio = math.clamp((m.heat - 50) / 50, 0, 1)
            ui.edgeMode = "Danger"
        elseif m.mode == "Vent" then
            alertMsg = T("ventBanner")
            alertCol = col.cyan
            alertRatio = math.clamp(((m.untilAt or 0) - t) / 1.5, 0, 1)
        elseif (m.pinned or 0) > t then
            alertMsg = T("pinnedBanner")
            alertCol = col.emerald
            alertRatio = math.clamp((m.pinned - t) / 1.5, 0, 1)
        elseif (s.blackout or 0) > t then
            local rem = math.max(0, s.blackout - t)
            alertMsg = TF("blackoutBanner", math.ceil(rem))
            alertCol = col.amber
            alertRatio = math.clamp(rem / 12, 0, 1)
        end

        if ui.edgeMode == "" and m.hp > 0 and m.hp <= m.max * 0.2 then
            ui.edgeMode = "LowHp"
        end
        if ui.edgeMode == "" then
            setEdges(col.cyan, 1)
        end

        alertPanel.Visible = alertMsg ~= "" and not state.menu and not state.signals
        if alertPanel.Visible then
            alert.Text = alertMsg
            alert.TextColor3 = alertCol
            alertStroke.Color = alertCol
            alertFill.BackgroundColor3 = alertCol
            alertFill.Size = UDim2.fromOffset(math.floor(544 * alertRatio), 6)
        end

        -- Vai trò Left / Right / Solo nổi bật
        local seatCol = if d.seat == "Right"
            then col.amber
            elseif d.seat == "Left" then col.blue
            else col.cyan
        local seatLabel = if d.seat == "Right"
            then T("seatRight")
            elseif d.seat == "Left" then T("seatLeft")
            else T("seatSolo")
        local seatDesc = if d.seat == "Right"
            then T("seatRightDesc")
            elseif d.seat == "Left" then T("seatLeftDesc")
            else T("seatSoloDesc")
        roleBadge.BackgroundColor3 = seatCol
        roleBadgeStroke.Color = seatCol
        roleBadgeText.Text = seatLabel
        roleBadgeText.TextColor3 = col.ink
        callsign.Text = C.roles[d.role] .. " • " .. seatDesc
        readoutStroke.Color = seatCol
        keysStroke.Color = seatCol

        local linkText = if d.dual
            then "● " .. T("dualLinked")
            elseif d.other then "⚠ " .. T("dualTakeover")
            else "● " .. T("seatSolo")
        linkStatus.Text = linkText
        linkStatus.TextColor3 = if d.dual then col.emerald elseif d.other then col.amber else col.muted

        -- Chỉ thị trạng thái chiến đấu bổ sung từ dữ liệu thực: Khựng (reel), Tên lửa Bastion (load), Chuỗi 3 đòn (chain)
        local extraText = ""
        local extraCol = col.amber
        local arms = C.arms and C.arms[m.frame]
        if (m.reel or 0) > t then
            extraText = T("reelTag")
            extraCol = col.red
        elseif arms and arms.missiles then
            local loaded = math.clamp(m.load or 0, 0, arms.load or 3)
            local maxLoad = arms.load or 3
            local pips = string.rep("●", loaded) .. string.rep("○", maxLoad - loaded)
            extraText = TF("missileReady", pips, loaded, maxLoad)
            extraCol = if loaded >= maxLoad then col.overdrive elseif loaded > 0 then col.amber else col.muted
        elseif (m.chain or 0) >= 3 then
            extraText = T("chainFinisher")
            extraCol = col.overdrive
        elseif (m.chain or 0) == 2 then
            extraText = TF("chainTag", 2)
            extraCol = col.cyan
        end
        setText(ui.combatExtra, extraText)
        ui.combatExtra.TextColor3 = extraCol

        -- 4 thanh chỉ số (HP / Energy / Heat / Sync)
        local hpRatio = m.hp / math.max(1, m.max)
        local hpCol = if hpRatio <= 0.2 then col.critical elseif hpRatio <= 0.45 then col.amber else col.emerald
        local energyCol = if m.energy < 20 then col.red elseif m.energy < 30 then col.amber else col.blue
        local heatCol = if m.heat >= 80 or m.mode == "Hot" or m.mode == "Lock"
            then col.critical
            elseif m.heat >= 50 then col.amber
            else col.cyanSoft
        local syncCol = if m.sync >= 100
            then col.overdrive
            elseif m.sync >= 70 then col.cyan
            else col.blue

        local values = { m.hp, m.energy, m.heat, m.sync }
        local ratios = { hpRatio, m.energy / 100, m.heat / 100, m.sync / 100 }
        local gColors = { hpCol, energyCol, heatCol, syncCol }
        for i = 1, 4 do
            barLabels[i].Text = T(barNames[i])
            setGaugeTarget(barGauges[i], ratios[i], gColors[i])
            barValues[i].Text = tostring(math.ceil(values[i]))
            barValues[i].TextColor3 = if (i == 1 and hpRatio <= 0.2) or (i == 3 and m.heat >= 80)
                then col.red
                elseif i == 4 and m.sync >= 100 then col.overdrive
                else col.light
        end

        -- Bộ phận, Hồi chiêu & Cảnh báo chi phí PIN trước khi bấm
        local minPart = math.min(m.arm, m.leg, m.chest)
        setText(parts, TF("partsLine", math.ceil(m.arm), math.ceil(m.leg), math.ceil(m.chest)))
        parts.TextColor3 = if minPart < 30 then col.amber else col.light
        local aidCd = math.max(0, math.ceil((m.aid or 0) - t))
        local skillCd = math.max(0, math.ceil((m.skill or 0) - t))
        setText(
            cooldowns,
            TF(
                "cdLine",
                Keybinds.inputLabel(keysStore, "Repair", device, ui.lang),
                if aidCd == 0 then T("cdReady") else aidCd .. "s",
                Keybinds.inputLabel(keysStore, "Skill", device, ui.lang),
                if skillCd == 0 then T("cdReady") else skillCd .. "s"
            )
        )
        local pinMsg = if m.energy < 20
            then T("pinCostNone")
            elseif m.energy < 30 then T("pinCostLow")
            else T("pinCostOk")
        setText(energyHint, pinMsg)
        energyHint.TextColor3 = if m.energy < 20 then col.red elseif m.energy < 30 then col.amber else col.muted

        -- Thẻ mục tiêu, giáp bộ phận & trạng thái tầm đánh rõ ràng
        local plateHp = math.max(0, math.ceil(e.plates[m.target] or 0))
        local maxPlate = if e.kind == 3 and e.phase >= 2
            then (if m.target == 1 then 170 else 130)
            else (if m.target == 1 then 130 elseif m.target == 2 then 110 else 105)
        local foeDist = math.floor(math.sqrt((e.x - m.x) ^ 2 + (e.z - m.z) ^ 2))
        setText(
            targetName,
            C.parts[m.target] .. "  •  " .. (if plateHp > 0 then TF("armorLeft", plateHp) else T("armorBroken"))
        )
        local soft = e.opened > t or (e.tender == m.target and (e.tenderUntil or 0) > t) -- the core stands open, or the part aimed at gives way
        setGaugeTarget(armorGauge, plateHp / maxPlate, if soft then col.cyan else col.amber)
        targetStroke.Color = if soft then col.cyan else col.slateHi
        local rangeText = if foeDist <= 38
            then T("rangeMelee")
            elseif foeDist <= 78 then T("rangePull")
            elseif foeDist <= 230 then T("rangeGun")
            else T("rangeOut")
        setText(
            targetMeta,
            foeDist
                .. " studs  •  "
                .. (if e.opened > t
                    then TF("coreOpen", Keybinds.inputLabel(keysStore, "Burst", device, ui.lang))
                    else rangeText)
        )
        targetMeta.TextColor3 = if e.opened > t
            then col.cyan
            elseif foeDist <= 38 then col.emerald
            elseif foeDist <= 78 then col.amber
            elseif foeDist <= 230 then col.muted
            else col.red

        -- Gợi ý phím PC (động theo bảng đổi phím) / Gamepad & thẻ vai trò
        setText(hint, if UIS.GamepadEnabled then T("hintGamepad") else Keybinds.formatPcHint(keysStore, ui.lang))
        setText(keys, Keybinds.formatRoleCard(keysStore, d.seat, device, ui.lang))

        -- Bố cục Mobile cảm ứng (nhãn tiếng Việt/Anh rõ ràng + đổi tay)
        state.pads = if d.seat == "Right"
            then { "Right", "Gun", "Pull", "Target" }
            elseif d.seat == "Left" then { "Left", "Guard", "Dash", "Pin" }
            else { "Right", "Guard", "Gun", "Dash" }
        for i, b in ipairs(main) do
            local keyName = state.pads[i]
            b.Text = T(padLocaleMap[keyName] or keyName)
            b.Position = UDim2.fromOffset(
                (if state.hand then 46 else 1004) + (i - 1) % 2 * 120,
                474 + math.floor((i - 1) / 2) * 92
            )
        end
        stick.Visible = d.seat ~= "Right"
        stick.Position = UDim2.fromOffset(if state.hand then 1056 else 54, 474)

        -- Hành động ngữ cảnh & Giao thức Khẩn cấp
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
            local rightSeat = d.seat == "Right"
            local at = if d.seat == "Solo" then m.stableAt or m.rightAt else m.stableAt
            local ready = at ~= nil and t >= at
            local winLeft = math.max(0, m.window - t)
            emgTitle.Text = TF("emgHeader", winLeft)
            emgSub.Text = T("emgEffect")
            emgAction.Text = if rightSeat
                then (if ready then T("emgRightReady") else T("emgRightWait"))
                elseif d.seat == "Left" then (if ready then T("emgLeftReady") else T("emgLeftWait"))
                else (if ready then T("emgSoloReady") else T("emgSoloWait"))
            emgWinFill.Size = UDim2.fromOffset(math.floor(476 * math.clamp(winLeft / C.tune.emergencyWindow, 0, 1)), 6)
            local holdRatio = if ready
                then 1
                elseif at then math.clamp(1 - (at - t) / C.tune.emergencyHold, 0, 1)
                else 0
            emgHoldFill.Size = UDim2.fromOffset(math.floor(476 * holdRatio), 5)
            emgStroke.Color = if ready then col.cyan else col.amber

            hold.Visible, port.Visible, starboard.Visible = not rightSeat, rightSeat, rightSeat
            hold.Text = if ready
                then (if d.seat == "Solo" then T("emgHoldRelease") else T("emgHoldKeep"))
                elseif at then TF("emgHoldCount", math.max(0, at - t))
                else T("emgHoldStart")
            hold.BackgroundColor3 = if ready then col.cyan else col.amber
            port.Text = T("emgPort")
            starboard.Text = T("emgStarboard")
            port.BackgroundColor3 = if ready then col.cyan else col.amber
            starboard.BackgroundColor3 = port.BackgroundColor3
        end

        if context.Visible then
            local ctxName = T(ctxLocaleMap[state.use] or state.use)
            if device == "touch" then
                context.Text = "›  " .. ctxName
            else
                local keyHint = if device == "gamepad"
                    then "Y"
                    elseif state.use == "Emergency" then "G"
                    elseif state.use == "Finish" then boundKey("Finish")
                    else "C"
                context.Text = "›  " .. ctxName .. "  [" .. keyHint .. "]"
            end
        end

        -- Hướng dẫn 90 giây đầu (tự động thích nghi tình huống & thiết bị, ẩn khi đang bỏ phiếu hoặc menu)
        local tv = Tutorial.evaluate(tutProgress, ui.lang, device, d, state.watch, boundKey)
        tutBox.Visible = tv.visible and not state.menu and not state.signals
        if tutBox.Visible then
            tutPhase.Text = tv.phase
            tutSkipBtn.Text = T("tutSkip")
            tutTitle.Text = tv.title
            tutBody.Text = tv.body
            tutMeta.Text = tv.progressText
            tutFill.Size = UDim2.fromOffset(math.floor(262 * (1 - tv.ratio)), 5)
            local tCol = if tv.urgent then col.amber else col.cyan
            tutStroke.Color = tCol
            tutPhase.TextColor3 = tCol
            tutFill.BackgroundColor3 = tCol
        end
    end

    -- =========================================================================
    -- BƯỚC HOẠT ẢNH MƯỢT MỖI KHUNG HÌNH (TỐI ƯU LITE / REDUCE FX)
    -- =========================================================================
    local function step(dt: number)
        ui.pulseClock += dt
        -- Đo FPS trung bình trượt thực tế (cập nhật text mỗi 0.35s để tiết kiệm CPU)
        if dt > 0.0005 and dt < 0.5 then
            ui.avgDt += (dt - ui.avgDt) * 0.12
        end
        ui.fpsTimer += dt
        if ui.fpsTimer >= 0.35 then
            ui.fpsTimer = 0
            local fps = math.clamp(math.floor(1 / math.max(0.004, ui.avgDt) + 0.5), 1, 240)
            setText(fpsLabel, tostring(fps) .. " FPS")
            fpsLabel.TextColor3 = if fps >= 50 then col.emerald elseif fps >= 28 then col.amber else col.red
        end

        if ui.feedbackTimer > 0 then
            ui.feedbackTimer = math.max(0, ui.feedbackTimer - dt)
            if ui.feedbackTimer == 0 then
                feedbackBox.Visible = false
            end
        end

        if ui.dmgPopTimer > 0 then
            ui.dmgPopTimer = math.max(0, ui.dmgPopTimer - dt)
            if ui.dmgPopTimer == 0 then
                dmgPop.Visible = false
            end
        end

        if ui.subTimer > 0 then
            ui.subTimer = math.max(0, ui.subTimer - dt)
            if ui.subTimer == 0 then
                subBar.Visible = false
            end
        end

        if not ui.active then
            return
        end

        if not ui.lite and not ui.reduceFx then
            stepGauge(bossGauge, dt)
            if ui.poiseGauge.bg.Visible then
                stepGauge(ui.poiseGauge, dt)
            end
            stepGauge(armorGauge, dt)
            for i = 1, 4 do
                stepGauge(barGauges[i], dt)
            end
            ui.radarAngle = (ui.radarAngle + dt * 90) % 360
            sweep.Rotation = ui.radarAngle
        end

        -- Hiệu ứng viền buồng lái (Hit-flash ưu tiên ngắn -> Overdrive / Critical / Danger / LowHp)
        if ui.hitFlash > 0 and not ui.watching then
            ui.hitFlash = math.max(0, ui.hitFlash - dt)
            setEdges(col.critical, 0.15 + (1 - ui.hitFlash / 0.24) * 0.75)
            if ui.hitFlash == 0 and ui.edgeMode == "" then
                setEdges(col.cyan, 1)
            end
        elseif ui.edgeMode ~= "" and not ui.watching then
            local wave = if ui.reduceFx then 0.5 else 0.5 + 0.5 * math.sin(ui.pulseClock * 6)
            if ui.edgeMode == "Overdrive" then
                setEdges(col.overdrive, 0.12 + wave * 0.35)
            elseif ui.edgeMode == "Critical" then
                setEdges(col.amber, 0.08 + wave * 0.32)
            elseif ui.edgeMode == "Danger" then
                setEdges(col.critical, 0.14 + wave * 0.42)
            elseif ui.edgeMode == "LowHp" then
                setEdges(col.red, 0.45 + wave * 0.4)
            end
        end
    end

    local function pushSubtitle(key: string)
        if not ui.subtitles or key == "" then
            return
        end
        ui.subText = T(key)
        ui.subTimer = 2.6
        setText(subLabel, ui.subText)
    end

    local function recordGuard(remUntilImpact: number?)
        if not remUntilImpact then
            return
        end
        if remUntilImpact >= 0 and remUntilImpact <= 0.45 then
            local ms = math.floor(remUntilImpact * 1000 + 0.5)
            ui.parryStreak += 1
            if ui.parryStreak > ui.parryBest then
                ui.parryBest = ui.parryStreak
            end
            ui.parryMsg = TF("parryPerfect", ms)
            ui.parryColor = col.emerald
            triggerFeedback(ui.parryMsg, col.emerald)
        elseif remUntilImpact > 0.45 then
            local earlyMs = math.floor((remUntilImpact - 0.45) * 1000 + 0.5)
            ui.parryStreak = 0
            ui.parryMsg = TF("parryEarly", earlyMs)
            ui.parryColor = col.amber
            triggerFeedback(ui.parryMsg, col.amber)
        end
    end

    local function setCinematic(active: boolean, titleVi: string, titleEn: string, subVi: string, subEn: string)
        ui.cinActive = active
        cinUi.top.Visible = active
        cinUi.bot.Visible = active
        if active then
            local isEn = ui.lang == "en"
            setText(cinUi.title, if isEn then titleEn else titleVi)
            setText(cinUi.sub, if isEn then subEn else subVi)
            setText(cinUi.skipBtn, T("cinSkip"))
        end
    end

    local function captureKey(keyName: string): boolean
        if not ui.settingsOpen or ui.listeningAction == "" then
            return false
        end
        if keyName == "Escape" then
            ui.listeningAction = ""
            ui.settingsNote = ""
            if ui.lastData and ui.lastState then
                paint(ui.lastData, ui.lastState)
            end
            return true
        end
        local action = ui.listeningAction
        local ok, reason = Keybinds.rebind(keysStore, action, keyName)
        if ok then
            ui.listeningAction = ""
            ui.settingsNote = if reason == "Swapped" then T("settingsSwapped") else T("settingsBound")
            callback("SaveBind", Keybinds.indexOf(action))
        else
            ui.settingsNote = T("settingsReserved")
        end
        if ui.lastData and ui.lastState then
            paint(ui.lastData, ui.lastState)
        end
        return true
    end

    return {
        paint = paint,
        step = step,
        reduceFx = function(): boolean
            return ui.reduceFx
        end,
        holdRepeat = function(): boolean
            return ui.holdRepeat
        end,
        pushSubtitle = pushSubtitle,
        recordGuard = recordGuard,
        setCinematic = setCinematic,
        captureKey = captureKey,
        -- Saved settings arrived from the server.
        reload = function()
            for k, v in pairs(keysStore.settings :: any) do
                ui[k] = v
            end
            resize()
        end,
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
