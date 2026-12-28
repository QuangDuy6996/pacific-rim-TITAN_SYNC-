--!strict
-- Bảng màu & thành phần UI Sci-Fi công nghiệp chuẩn cho TITAN SYNC.
local rgb = Color3.fromHex

local Theme: any = {}

Theme.color = {
    ink = rgb("050f19"),
    panel = rgb("091928"),
    glass = rgb("112a40"),
    slate = rgb("16354d"),
    slateHi = rgb("1f4969"),
    cyan = rgb("4ef4dc"),
    cyanSoft = rgb("23a9a1"),
    blue = rgb("3b9cff"),
    emerald = rgb("47e89b"),
    light = rgb("eefaff"),
    muted = rgb("95b3c7"),
    dim = rgb("5c7b91"),
    amber = rgb("ffb648"),
    red = rgb("ff4f5e"),
    critical = rgb("ff2c46"),
    overdrive = rgb("79f7ff"),
}

function Theme.corner(parent: Instance, radius: number): UICorner
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = parent
    return c
end

function Theme.stroke(parent: Instance, color: Color3, thickness: number?, transparency: number?): UIStroke
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0.55
    s.Parent = parent
    return s
end

function Theme.box(
    parent: Instance,
    x: number,
    y: number,
    w: number,
    h: number,
    color: Color3?,
    alpha: number?,
    radius: number?
): Frame
    local f = Instance.new("Frame")
    f.Position = UDim2.fromOffset(x, y)
    f.Size = UDim2.fromOffset(w, h)
    f.BorderSizePixel = 0
    f.BackgroundColor3 = color or Theme.color.panel
    f.BackgroundTransparency = alpha or 0
    f.Parent = parent
    if radius and radius > 0 then
        Theme.corner(f, radius)
    end
    return f
end

function Theme.panel(
    parent: Instance,
    x: number,
    y: number,
    w: number,
    h: number,
    accent: Color3?,
    alpha: number?,
    radius: number?,
    accentSide: string?
): (Frame, UIStroke)
    local f = Theme.box(parent, x, y, w, h, Theme.color.panel, alpha or 0.12, radius or 8)
    local st = Theme.stroke(f, accent or Theme.color.cyan, 1.2, 0.58)
    if accentSide == "left" then
        Theme.box(f, 0, 0, 4, h, accent or Theme.color.cyan, 0.05, 2)
    elseif accentSide == "top" then
        Theme.box(f, 0, 0, w, 3, accent or Theme.color.cyan, 0.05, 2)
    end
    return f, st
end

function Theme.label(
    parent: Instance,
    x: number,
    y: number,
    w: number,
    h: number,
    value: string,
    size: number,
    col: Color3?,
    align: string?
): TextLabel
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Position = UDim2.fromOffset(x, y)
    l.Size = UDim2.fromOffset(w, h)
    l.Font = if size >= 24 then Enum.Font.GothamBlack else Enum.Font.GothamBold
    l.TextSize = size
    l.TextColor3 = col or Theme.color.light
    l.Text = value
    l.TextWrapped = true
    l.TextXAlignment = if align == "center"
        then Enum.TextXAlignment.Center
        elseif align == "right" then Enum.TextXAlignment.Right
        else Enum.TextXAlignment.Left
    l.Parent = parent
    return l
end

function Theme.badge(
    parent: Instance,
    x: number,
    y: number,
    w: number,
    h: number,
    value: string,
    bgColor: Color3,
    textColor: Color3?
): (Frame, TextLabel, UIStroke)
    local f = Theme.box(parent, x, y, w, h, bgColor, 0.16, 4)
    local st = Theme.stroke(f, bgColor, 1, 0.35)
    local l = Theme.label(f, 4, 0, w - 8, h, value, 12, textColor or Theme.color.light, "center")
    return f, l, st
end

function Theme.button(
    parent: Instance,
    x: number,
    y: number,
    w: number,
    h: number,
    value: string,
    k: string,
    v: number?,
    variant: string?,
    onAction: any,
    beginHold: any
): (TextButton, UIStroke)
    local isPrimary = variant == "primary"
    local isDanger = variant == "danger"
    local isGhost = variant == "ghost"
    local b = Instance.new("TextButton")
    b.Position = UDim2.fromOffset(x, y)
    b.Size = UDim2.fromOffset(w, h)
    b.BorderSizePixel = 0
    b.BackgroundColor3 = if isPrimary
        then Theme.color.cyan
        elseif isDanger then Theme.color.red
        elseif isGhost then Theme.color.panel
        else Theme.color.slate
    b.BackgroundTransparency = if isGhost then 0.2 else 0
    b.Font = if isPrimary or h >= 48 then Enum.Font.GothamBlack else Enum.Font.GothamBold
    b.TextSize = if h >= 52 then 18 elseif h >= 42 then 15 else 13
    b.TextColor3 = if isPrimary then Theme.color.ink else Theme.color.light
    b.Text = value
    b.TextWrapped = true
    b.Parent = parent
    Theme.corner(b, 6)
    local st = Theme.stroke(
        b,
        if isPrimary
            then Theme.color.light
            elseif isDanger then Theme.color.red
            else Theme.color.cyan,
        1,
        if isPrimary then 0.55 elseif isDanger then 0.3 else 0.72
    )
    if k == "Emergency" then
        b.InputBegan:Connect(function(o)
            if o.UserInputType == Enum.UserInputType.Touch or o.UserInputType == Enum.UserInputType.MouseButton1 then
                beginHold(o, v or 0)
            end
        end)
    else
        b.Activated:Connect(function()
            onAction(k, v or 0)
        end)
    end
    return b, st
end

function Theme.gauge(
    parent: Instance,
    x: number,
    y: number,
    w: number,
    h: number,
    fillColor: Color3,
    markerRatio: number?
): any
    local bg = Theme.box(parent, x, y, w, h, Theme.color.glass, 0.25, 3)
    local st = Theme.stroke(bg, Theme.color.light, 1, 0.82)
    local trail = Theme.box(bg, 0, 0, w, h, Theme.color.light, 0.55, 3)
    local fill = Theme.box(bg, 0, 0, w, h, fillColor, 0, 3)
    if markerRatio then
        local tick = Theme.box(bg, math.floor(w * markerRatio), -1, 2, h + 2, Theme.color.amber, 0.2)
        tick.ZIndex = 3
    end
    return {
        bg = bg,
        stroke = st,
        trail = trail,
        fill = fill,
        width = w,
        height = h,
        shown = 1,
        trailRatio = 1,
    }
end

return Theme
