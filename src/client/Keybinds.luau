--!strict
-- Quản lý đổi phím PC (conflict-safe), bảng ánh xạ đa thiết bị và tùy chọn trợ năng cục bộ.
local Keybinds = {}

export type ActionName =
    "Guard"
    | "Dash"
    | "Gun"
    | "Pin"
    | "Finish"
    | "Vent"
    | "Repair"
    | "Skill"
    | "Target"
    | "Ping"
    | "Cockpit"
    | "Burst"
    | "Cannon"
    | "Slow"
    | "Lite"

export type Settings = {
    reduceFx: boolean,
    subtitles: boolean,
    holdRepeat: boolean,
    hudScale: number,
    lang: string,
    sense: number,
    rumble: boolean,
    side: boolean,
}

export type Store = {
    actionToKey: { [string]: string },
    keyToAction: { [string]: string },
    settings: Settings,
}

local DEFAULTS: { { action: string, key: string, vi: string, en: string } } = {
    { action = "Guard", key = "Q", vi = "Đỡ / Parry", en = "Guard / Parry" },
    { action = "Dash", key = "LeftShift", vi = "Lướt né", en = "Dash Dodge" },
    { action = "Gun", key = "E", vi = "Pháo chính", en = "Main Cannon" },
    { action = "Pin", key = "F", vi = "Ghìm / Kéo", en = "Pin / Pull" },
    { action = "Finish", key = "R", vi = "Kết liễu", en = "Finisher" },
    { action = "Vent", key = "X", vi = "Xả nhiệt", en = "Vent Heat" },
    { action = "Repair", key = "H", vi = "Sửa chữa", en = "Repair" },
    { action = "Skill", key = "K", vi = "Kỹ năng vai trò", en = "Role Skill" },
    { action = "Target", key = "B", vi = "Đổi điểm ngắm", en = "Cycle Part" },
    { action = "Ping", key = "Z", vi = "Liên lạc nhanh", en = "Quick Ping" },
    { action = "Cockpit", key = "V", vi = "Góc buồng lái", en = "Cockpit View" },
    { action = "Burst", key = "J", vi = "Bùng lò (Burst)", en = "Reactor Burst" },
    { action = "Cannon", key = "Y", vi = "Pháo Ray", en = "Rail Cannon" },
    { action = "Slow", key = "T", vi = "Làm chậm (Tập)", en = "Slow-Mo (Train)" },
    { action = "Lite", key = "L", vi = "Đổi Lite/Cinema", en = "Toggle Lite" },
}

-- Phím hệ thống không cho gán đè để bảo toàn di chuyển & Emergency Reactor Protocol
local RESERVED: { [string]: boolean } = {
    W = true,
    A = true,
    S = true,
    D = true,
    G = true,
    C = true,
    Tab = true,
    Return = true,
    Escape = true,
    One = true,
    Two = true,
    Unknown = true,
}

local SHORT_NAMES: { [string]: string } = {
    LeftShift = "Shift",
    RightShift = "RShift",
    LeftControl = "Ctrl",
    RightControl = "RCtrl",
    LeftAlt = "Alt",
    Space = "Space",
    Return = "Enter",
    Backquote = "`",
}

function Keybinds.list()
    return DEFAULTS
end

function Keybinds.shortKey(keyName: string): string
    return SHORT_NAMES[keyName] or keyName
end

function Keybinds.isReserved(keyName: string): boolean
    return RESERVED[keyName] == true
end

local function rebuildReverse(store: Store)
    table.clear(store.keyToAction)
    for act, k in pairs(store.actionToKey) do
        store.keyToAction[k] = act
    end
end

function Keybinds.new(): Store
    local s: Store = {
        actionToKey = {},
        keyToAction = {},
        settings = {
            reduceFx = false,
            subtitles = true,
            holdRepeat = false,
            hudScale = 1.0,
            lang = "vi",
            sense = 2,
            rumble = true,
            side = false,
        },
    }
    Keybinds.reset(s)
    return s
end

function Keybinds.reset(store: Store)
    table.clear(store.actionToKey)
    for _, item in ipairs(DEFAULTS) do
        store.actionToKey[item.action] = item.key
    end
    rebuildReverse(store)
end

-- Restores a saved layout given as key names in list() order. Incomplete layouts are ignored.
function Keybinds.load(store: Store, names: { string }): boolean
    local seen: { [string]: boolean } = {}
    for i = 1, #DEFAULTS do
        local n = names[i]
        if not n or RESERVED[n] or seen[n] then
            return false
        end
        seen[n] = true
    end
    for i, item in ipairs(DEFAULTS) do
        store.actionToKey[item.action] = names[i]
    end
    rebuildReverse(store)
    return true
end

function Keybinds.indexOf(action: string): number
    for i, item in ipairs(DEFAULTS) do
        if item.action == action then
            return i
        end
    end
    return 0
end

function Keybinds.rebind(store: Store, action: string, newKey: string): (boolean, string)
    if not store.actionToKey[action] then
        return false, "InvalidAction"
    end
    if newKey == "" or RESERVED[newKey] then
        return false, "ReservedKey"
    end
    local oldKey = store.actionToKey[action]
    if oldKey == newKey then
        return true, "Unchanged"
    end
    -- Nếu phím mới đang gắn cho hành động khác, tự động hoán đổi sạch sẽ (không bao giờ mất phím)
    local otherAction = store.keyToAction[newKey]
    if otherAction and otherAction ~= action then
        store.actionToKey[otherAction] = oldKey
    end
    store.actionToKey[action] = newKey
    rebuildReverse(store)
    return true, if otherAction then "Swapped" else "Bound"
end

function Keybinds.actionForKey(store: Store, keyName: string): string?
    return store.keyToAction[keyName]
end

function Keybinds.keyFor(store: Store, action: string): string
    return Keybinds.shortKey(store.actionToKey[action] or "?")
end

local PC_FIXED: { [string]: string } = {
    Drive = "C",
    Context = "C",
    Emergency = "G",
    Menu = "Tab",
    Pump = "1",
    Rail = "2",
    Left = "LMB",
    Right = "RMB",
}

-- Chỉ ánh xạ các phím tay cầm THỰC SỰ CÓ trong Play.client.luau; hành động khác dẫn về D-Pad ↑ (Bảng lệnh).
local GAMEPAD_REAL: { [string]: string } = {
    Left = "RT",
    Right = "RT",
    Guard = "LT",
    Gun = "RB",
    Dash = "LB",
    Pin = "X",
    Pull = "X",
    Repair = "B",
    Drive = "Y",
    Emergency = "Y",
    Context = "Y",
    Menu = "D-Pad ↑",
    Target = "D-Pad →",
    Vent = "D-Pad ←",
    Ping = "D-Pad ↓",
}

local TOUCH_VI: { [string]: string } = {
    Left = "ĐẤM TRÁI",
    Right = "ĐẤM PHẢI",
    Guard = "ĐỠ",
    Dash = "LƯỚT",
    Pin = "GHÌM",
    Pull = "KÉO",
    Gun = "PHÁO",
    Target = "ĐIỂM YẾU",
    Menu = "LỆNH",
}

local TOUCH_EN: { [string]: string } = {
    Left = "L-PUNCH",
    Right = "R-PUNCH",
    Guard = "GUARD",
    Dash = "DASH",
    Pin = "PIN",
    Pull = "PULL",
    Gun = "CANNON",
    Target = "TARGET",
    Menu = "CMD",
}

function Keybinds.inputLabel(store: Store, action: string, device: string, lang: string): string
    if device == "gamepad" then
        return GAMEPAD_REAL[action] or "D-Pad ↑"
    elseif device == "touch" then
        local map = if lang == "en" then TOUCH_EN else TOUCH_VI
        return map[action] or (if lang == "en" then "CMD" else "LỆNH")
    end
    if store.actionToKey[action] then
        return Keybinds.keyFor(store, action)
    end
    if action == "Pull" then
        return Keybinds.keyFor(store, "Pin")
    end
    return PC_FIXED[action] or "?"
end

function Keybinds.formatRoleCard(store: Store, seat: string, device: string, lang: string): string
    local en = lang == "en"
    local gun = Keybinds.inputLabel(store, "Gun", device, lang)
    local pin = Keybinds.inputLabel(store, "Pin", device, lang)
    local target = Keybinds.inputLabel(store, "Target", device, lang)
    local fin = Keybinds.inputLabel(store, "Finish", device, lang)
    local burst = Keybinds.inputLabel(store, "Burst", device, lang)
    local guard = Keybinds.inputLabel(store, "Guard", device, lang)
    local dash = Keybinds.inputLabel(store, "Dash", device, lang)
    local punch = if device == "gamepad" then "RT" else (if en then "LMB" else "Chuột trái")

    if seat == "Right" then
        if en then
            return string.format("RIGHT SEAT • WEAPONS\n%s Gun • %s Pull • %s Target\n%s Finish • %s Burst", gun, pin, target, fin, burst)
        end
        return string.format("GHẾ PHẢI • HỎA LỰC\n%s Pháo • %s Kéo • %s Điểm yếu\n%s Kết liễu • %s Bùng lò", gun, pin, target, fin, burst)
    elseif seat == "Left" then
        if en then
            return string.format("LEFT SEAT • DEFENSE\nKeep <38 studs • %s Guard\n%s Dash • %s Pin • %s Punch", guard, dash, pin, punch)
        end
        return string.format("GHẾ TRÁI • PHÒNG THỦ\nGiữ tầm <38 studs • %s Đỡ\n%s Lướt • %s Ghìm • %s Đấm", guard, dash, pin, punch)
    end
    if en then
        return string.format("SOLO COMBO CHAINS\n%s Pin → Punch (Armor Break)\n%s Parry → %s/%s Counter\n%s Target • %s Burst", pin, guard, pin, gun, target, burst)
    end
    return string.format("CHUỖI PHỐI HỢP SOLO\n%s Ghìm → Đấm (Phá giáp)\n%s Đỡ chuẩn → %s/%s Phản công\n%s Khóa điểm • %s Bùng lò", pin, guard, pin, gun, target, burst)
end

function Keybinds.formatReportTip(store: Store, blocks: number, breaks: number, device: string, lang: string): string
    local en = lang == "en"
    local guard = Keybinds.inputLabel(store, "Guard", device, lang)
    local target = Keybinds.inputLabel(store, "Target", device, lang)
    local pin = Keybinds.inputLabel(store, "Pin", device, lang)
    if blocks < 2 then
        if en then
            return string.format("Tip: Press %s as the warning ring closes to trigger Parry and open a counter window.", guard)
        end
        return string.format("Mẹo: Nhấn %s khi vòng cảnh báo vàng khép gần tâm để kích hoạt Parry và mở phản công.", guard)
    elseif breaks < 1 then
        if en then
            return string.format("Tip: Press %s to cycle parts and chain %s Pin + Punch to shatter armor quickly.", target, pin)
        end
        return string.format("Mẹo: Nhấn %s chuyển mục tiêu sang Ngực/Chân và dùng %s Ghìm + Đấm để phá giáp nhanh.", target, pin)
    end
    if en then
        return string.format("Tip: Chain %s Parry → %s Pull → Aerial Strike to build Sync rapidly for Overdrive.", guard, pin)
    end
    return string.format("Mẹo: Duy trì chuỗi %s Đỡ chuẩn → %s Kéo ngược → Đấm trên không để tối đa hóa Sync & Overdrive.", guard, pin)
end

function Keybinds.formatPcHint(store: Store, lang: string): string
    local g = Keybinds.keyFor(store, "Guard")
    local d = Keybinds.keyFor(store, "Dash")
    local gun = Keybinds.keyFor(store, "Gun")
    local p = Keybinds.keyFor(store, "Pin")
    local f = Keybinds.keyFor(store, "Finish")
    local v = Keybinds.keyFor(store, "Vent")
    local z = Keybinds.keyFor(store, "Ping")
    local cam = Keybinds.keyFor(store, "Cockpit")
    if lang == "en" then
        return string.format(
            "WASD Move • %s Guard • %s Dash • Mouse Punch • %s Gun • %s Pin/Pull • %s Finish • %s Vent • C Sync • G Emergency • %s Ping • %s Cockpit",
            g, d, gun, p, f, v, z, cam
        )
    end
    return string.format(
        "WASD Bước • %s Đỡ • %s Lướt • Chuột Đấm • %s Pháo • %s Ghìm/Kéo • %s Kết liễu • %s Xả nhiệt • C Sync • G Khẩn cấp • %s Ping • %s Buồng lái",
        g, d, gun, p, f, v, z, cam
    )
end

return Keybinds
