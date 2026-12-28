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
