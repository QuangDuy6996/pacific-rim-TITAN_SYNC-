--!strict
-- Cửa sổ nổi Codex (Lịch sử Bến 07 + 3 Quái vật mở dần) và Cửa sổ Đổi phím & Trợ năng (Mục 04 & 08).
local Theme = require(script.Parent.HudTheme)
local Locale = require(script.Parent.HudLocale)
local Keybinds = require(script.Parent.Keybinds)
local CodexData = require(script.Parent.CodexData)

local col = Theme.color
local box = Theme.box
local panel = Theme.panel
local label = Theme.label

local TAB_NAMES = { "BẾN 07", "RAZOR", "VENOM", "LEVIATHAN" }

local function makeModals(
    canvas: Frame,
    keysStore: Keybinds.Store,
    dispatch: (string, number?) -> (),
    beginHold: any,
    setText: (any, string) -> ()
)
    local function btn(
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

    -- 1. Cửa sổ Codex trong Hangar (cùng vùng giữa sạch với Kho đồ)
    local codexPanel = panel(canvas, 528, 66, 418, 488, col.cyan, 0.05, 10, "top")
    local codexTitle = label(codexPanel, 16, 12, 344, 22, "", 14, col.cyan)
    local codexClose = btn(codexPanel, 368, 8, 34, 26, "×", "UiCodex", 0, "ghost")
    codexClose.TextSize = 13

    local codexTabs: { TextButton } = {}
    for i = 1, 4 do
        local tb = btn(codexPanel, 16 + (i - 1) * 98, 42, 92, 32, TAB_NAMES[i], "UiCodexTab", i, "secondary")
        tb.TextSize = 11
        codexTabs[i] = tb
    end
    local codexCode = label(codexPanel, 16, 82, 386, 18, "", 11, col.amber)
    local codexName = label(codexPanel, 16, 100, 386, 26, "", 17, col.light)
    local codexThreat = label(codexPanel, 16, 126, 386, 20, "", 11, col.red)
    local codexSummary = label(codexPanel, 16, 152, 386, 86, "", 13, col.light)
    local codexWeakBox = box(codexPanel, 16, 244, 386, 114, col.glass, 0.3, 6)
    Theme.stroke(codexWeakBox, col.amber, 1, 0.65)
    local codexWeakHead = label(codexWeakBox, 10, 6, 366, 18, "", 11, col.amber)
    local codexWeakBody = label(codexWeakBox, 10, 26, 366, 82, "", 12, col.light)
    local codexCntBox = box(codexPanel, 16, 366, 386, 108, col.glass, 0.3, 6)
    Theme.stroke(codexCntBox, col.cyan, 1, 0.65)
    local codexCntHead = label(codexCntBox, 10, 6, 366, 18, "", 11, col.cyan)
    local codexCntBody = label(codexCntBox, 10, 26, 366, 76, "", 12, col.light)
    local codexLockedLbl = label(codexPanel, 24, 160, 370, 160, "", 14, col.muted, "center")
    codexPanel.Visible = false

    -- 2. Cửa sổ Đổi phím & Trợ năng dùng chung cho Hangar & Chiến đấu
    local settingsModal = panel(canvas, 310, 94, 660, 532, col.cyan, 0.04, 12, "top")
    settingsModal.ZIndex = 12
    local setTitle = label(settingsModal, 20, 12, 420, 24, "", 16, col.cyan)
    local setResetBtn = btn(settingsModal, 468, 8, 134, 30, "", "UiResetKeys", 0, "secondary")
    setResetBtn.TextSize = 12
    local setCloseBtn = btn(settingsModal, 612, 8, 34, 30, "×", "UiSettings", 0, "ghost")
    setCloseBtn.TextSize = 13

    local setSubBtn = btn(settingsModal, 20, 48, 120, 34, "", "UiSubtitles", 0, "secondary")
    local setHoldBtn = btn(settingsModal, 146, 48, 120, 34, "", "UiHoldRepeat", 0, "secondary")
    local setFxBtn = btn(settingsModal, 272, 48, 120, 34, "", "UiFx", 0, "secondary")
    local setContrastBtn = btn(settingsModal, 398, 48, 120, 34, "", "UiContrast", 0, "secondary")
    local setScaleBtn = btn(settingsModal, 524, 48, 116, 34, "", "UiScale", 0, "secondary")
    setSubBtn.TextSize = 10
    setHoldBtn.TextSize = 10
    setFxBtn.TextSize = 10
    setContrastBtn.TextSize = 10
    setScaleBtn.TextSize = 10
    local setSenseBtn = btn(settingsModal, 20, 88, 200, 34, "", "UiSense", 0, "secondary")
    local setRumbleBtn = btn(settingsModal, 230, 88, 200, 34, "", "UiRumble", 0, "secondary")
    local setSideBtn = btn(settingsModal, 440, 88, 200, 34, "", "UiSide", 0, "secondary")
    setSenseBtn.TextSize, setRumbleBtn.TextSize, setSideBtn.TextSize = 11, 11, 11

    local setNoteLbl = label(settingsModal, 20, 126, 620, 18, "", 12, col.amber, "center")
    local rebindBtns: { TextButton } = {}
    local rebindStrokes: { UIStroke } = {}
    local kbList = Keybinds.list()
    for i = 1, #kbList do
        local c = (i - 1) % 3
        local r = math.floor((i - 1) / 3)
        local rb, rst = btn(settingsModal, 20 + c * 210, 148 + r * 48, 200, 40, "", "UiRebind", i, "secondary")
        rb.TextSize = 12
        rebindBtns[i] = rb
        rebindStrokes[i] = rst
    end
    local refMapBox = box(settingsModal, 20, 396, 620, 120, col.glass, 0.35, 8)
    Theme.stroke(refMapBox, col.cyan, 1, 0.72)
    local refMapTitle = label(refMapBox, 12, 8, 596, 18, "", 12, col.cyan)
    local refMapBody = label(refMapBox, 12, 30, 596, 84, "", 12, col.light)
    settingsModal.Visible = false

    local function updateCodex(visible: boolean, lang: string, codexLevel: number, tabIdx: number)
        codexPanel.Visible = visible
        if not visible then
            return
        end
        setText(codexTitle, Locale.fmt(lang, "codexTitle", codexLevel))
        local entries = CodexData.entries()
        local isEn = lang == "en"
        for i, ent in ipairs(entries) do
            local unlocked = CodexData.isUnlocked(ent, codexLevel)
            local activeTab = i == tabIdx
            codexTabs[i].BackgroundColor3 = if activeTab then col.cyan else col.slate
            codexTabs[i].TextColor3 = if activeTab then col.ink else col.light
            setText(codexTabs[i], (if unlocked then "" else "🔒 ") .. TAB_NAMES[i])
        end
        local cur = entries[tabIdx] or entries[1]
        local open = CodexData.isUnlocked(cur, codexLevel)
        codexCode.Visible = open
        codexName.Visible = open
        codexThreat.Visible = open
        codexSummary.Visible = open
        codexWeakBox.Visible = open
        codexCntBox.Visible = open
        codexLockedLbl.Visible = not open
        if open then
            setText(codexCode, cur.code)
            setText(codexName, if isEn then cur.titleEn else cur.titleVi)
            setText(codexThreat, if isEn then cur.threatEn else cur.threatVi)
            setText(codexSummary, if isEn then cur.summaryEn else cur.summaryVi)
            setText(codexWeakHead, Locale.t(lang, "codexWeakness"))
            setText(codexWeakBody, if isEn then cur.weaknessEn else cur.weaknessVi)
            setText(codexCntHead, Locale.t(lang, "codexCounter"))
            setText(codexCntBody, if isEn then cur.counterEn else cur.counterVi)
        else
            setText(codexLockedLbl, Locale.t(lang, "codexLocked"))
        end
    end

    local function updateSettings(
        visible: boolean,
        lang: string,
        subtitles: boolean,
        holdRepeat: boolean,
        reduceFx: boolean,
        highContrast: boolean,
        hudScale: number,
        listeningAction: string,
        note: string
    )
        settingsModal.Visible = visible
        if not visible then
            return
        end
        setText(setTitle, Locale.t(lang, "settingsTitle"))
        setText(setResetBtn, Locale.t(lang, "settingsReset"))
        setText(setSubBtn, if subtitles then Locale.t(lang, "subOn") else Locale.t(lang, "subOff"))
        setText(setHoldBtn, if holdRepeat then Locale.t(lang, "holdOn") else Locale.t(lang, "holdOff"))
        setText(setFxBtn, if reduceFx then Locale.t(lang, "fxOff") else Locale.t(lang, "fxOn"))
        setText(setContrastBtn, if highContrast then Locale.t(lang, "contrastOn") else Locale.t(lang, "contrastOff"))
        setText(setScaleBtn, Locale.fmt(lang, "scaleLabel", math.floor(hudScale * 100 + 0.5)))
        setText(setSenseBtn, Locale.t(lang, "sense" .. keysStore.settings.sense))
        setText(setRumbleBtn, Locale.t(lang, if keysStore.settings.rumble then "rumbleOn" else "rumbleOff"))
        setText(setSideBtn, Locale.t(lang, if keysStore.settings.side then "sideRight" else "sideLeft"))
        setText(setNoteLbl, note)
        setText(refMapTitle, Locale.t(lang, "refMapTitle"))
        setText(refMapBody, Locale.t(lang, "refMapBody"))
        local isEn = lang == "en"
        for i, item in ipairs(kbList) do
            local listening = listeningAction == item.action
            local cap = if isEn then item.en else item.vi
            local kTxt = if listening then "..." else Keybinds.keyFor(keysStore, item.action)
            setText(rebindBtns[i], cap .. "  [" .. kTxt .. "]")
            rebindStrokes[i].Color = if listening then col.amber else col.cyan
            rebindStrokes[i].Transparency = if listening then 0.1 else 0.72
        end
    end

    return {
        updateCodex = updateCodex,
        updateSettings = updateSettings,
    }
end

return makeModals
