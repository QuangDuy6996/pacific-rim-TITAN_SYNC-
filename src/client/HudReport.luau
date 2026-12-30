--!strict
-- The second page of the report: where the machine was hurt, what each pilot did, how well two of them worked together.
local P = script.Parent
local Theme, Locale, Match = require(P.HudTheme) :: any, require(P.HudLocale) :: any, require(P.MatchReport) :: any
local Parts = require(game:GetService("ReplicatedStorage"):WaitForChild("Titan").MechParts) :: any
local col = Theme.color
local H = {}
local TINT = { col.emerald, col.cyan, col.amber, col.amber, col.red, col.critical }
function H.new(report: Instance): any
    local page = Theme.box(report, 20, 144, 808, 282, col.panel, 0, 8)
    page.Visible, page.ZIndex = false, 3
    local headHarm = Theme.label(page, 14, 10, 360, 18, "", 12, col.cyan)
    local headPilot = Theme.label(page, 424, 10, 170, 18, "", 12, col.cyan)
    local you, mate = Theme.label(page, 596, 10, 94, 18, "", 12, col.light, "right"), Theme.label(page, 700, 10, 94, 18, "", 12, col.amber, "right")
    local harm, rows = {}, {}
    for i = 1, 8 do
        local y = 34 + (i - 1) * 26
        local bar = Theme.box(page, 170, y + 7, 170, 7, col.glass, 0.2, 2)
        harm[i] = { name = Theme.label(page, 14, y, 150, 20, "", 13, col.light), bar = bar, fill = Theme.box(bar, 0, 0, 0, 7, col.red, 0, 2), num = Theme.label(page, 346, y, 44, 20, "", 13, col.light, "right") }
        rows[i] = { name = Theme.label(page, 424, y, 180, 20, "", 13, col.muted), you = Theme.label(page, 610, y, 80, 20, "", 14, col.light, "right"), mate = Theme.label(page, 714, y, 80, 20, "", 14, col.amber, "right") }
    end
    local duo = Theme.label(page, 14, 250, 780, 22, "", 15, col.cyan, "center")
    for _, d in page:GetDescendants() do if d:IsA("GuiObject") then d.ZIndex = 4 end end
    local self: any = { page = page }
    -- d: the frame after the match. Returns nothing; hidden unless open.
    function self.show(open: boolean, d: any, lang: string)
        page.Visible = open
        if not open then return end
        local s = d.s
        local told = Parts.unpack(s.mechs[d.index].dmg)
        local list = Match.harm(told and told.parts, Parts.list, 8)
        headHarm.Text = Locale.t(lang, if #list == 0 then "anaWhole" else "anaHarm")
        headPilot.Text, you.Text, mate.Text = Locale.t(lang, "anaPilot"), Locale.t(lang, "anaYou"), if d.other then Locale.t(lang, "anaMate") else ""
        for i, h in harm do
            local r = list[i]
            h.name.Visible, h.bar.Visible, h.num.Visible = r ~= nil, r ~= nil, r ~= nil
            if r then
                h.name.Text, h.num.Text = if lang == "en" then r[1] else Parts.name[r[1]], r[2] .. "%"
                h.fill.Size, h.fill.BackgroundColor3 = UDim2.fromOffset(170 * r[2] / 100, 7), TINT[Parts.level(r[2])]
            end
        end
        for i, row in Match.rows do
            local r = rows[i]
            r.name.Text, r.you.Text = Locale.t(lang, "ana_" .. row), tostring(Match.value(d.stat, row, s.t))
            r.mate.Text = if d.other then tostring(Match.value(d.other, row, s.t)) else ""
        end
        duo.Visible = d.other ~= nil
        if d.other then
            local n, letter = Match.duo(d.stat, d.other, s.t)
            duo.Text = Locale.fmt(lang, "anaDuo", letter, n)
        end
    end
    return self
end
return H
