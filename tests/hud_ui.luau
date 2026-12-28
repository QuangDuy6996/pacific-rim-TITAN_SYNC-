--!strict
-- Kiểm thử đơn vị cho HudLocale và HudTutorial (thuần Luau, không cần Roblox Studio).
local Locale = require("../src/client/HudLocale")
local Tutorial = require("../src/client/HudTutorial")

-- 1. Kiểm tra song ngữ VI / EN và định dạng chuỗi
assert(Locale.t("vi", "title") == "TITAN SYNC")
assert(Locale.t("en", "title") == "TITAN SYNC")
assert(Locale.t("vi", "seatLeft") ~= Locale.t("en", "seatLeft"))
assert(string.find(Locale.fmt("vi", "phaseFmt", "LEVIATHAN", 1200, 3400, 2), "LEVIATHAN") ~= nil)
assert(string.find(Locale.fmt("en", "phaseFmt", "LEVIATHAN", 1200, 3400, 2), "PHASE 02") ~= nil)
assert(Locale.t("fr", "title") == "TITAN SYNC", "fallback to vi")

for _, lang in ipairs({ "vi", "en" }) do
    assert(Locale.fmt(lang, "overdriveBanner", 7.5) ~= "")
    assert(Locale.fmt(lang, "criticalBanner", 5.2) ~= "")
    assert(Locale.fmt(lang, "lockBanner", 2.8) ~= "")
    assert(Locale.fmt(lang, "scaleLabel", 100) ~= "")
    assert(Locale.fmt(lang, "partsLine", 100, 80, 90) ~= "")
    assert(Locale.fmt(lang, "missionFmt", "Cảng Đêm", 1, 100, 1, 5, 2) ~= "")
    assert(Locale.fmt(lang, "emgHeader", 2.4) ~= "")
    assert(Locale.fmt(lang, "blockableFmt", "Rush", "E", 0.6) ~= "")
    assert(Locale.fmt(lang, "unblockableFmt", "Shock", "Shift", 1.1) ~= "")
    assert(Locale.fmt(lang, "partnerLine", 320, 4, 2) ~= "")
    assert(Locale.fmt(lang, "fbCombo", "Pin & Execute") ~= "")
end

-- 2. Kiểm tra hướng dẫn 90 giây đầu theo thời gian, tình huống, ghế và thiết bị
local p = Tutorial.new()
local function sample(t: number, opts: any?)
    local o = opts or {}
    return {
        epoch = o.epoch or 1,
        seat = o.seat or "Solo",
        index = 1,
        stat = { damage = o.damage or 0, block = o.block or 0, breaks = o.breaks or 0, combo = o.combo or 0 },
        s = {
            status = "Play",
            mode = o.mode or 1,
            t = t,
            saved = o.saved or 0,
            mechs = {
                {
                    x = o.x or 0,
                    z = o.z or 47,
                    heat = o.heat or 10,
                    counter = o.counter or 0,
                    mode = o.mechMode or "Normal",
                },
            },
            enemy = {
                x = 0,
                z = -48,
                hp = 500,
                state = o.eState or "Chase",
                attack = o.eAttack or "Rush",
            },
        },
    }
end

local v1 = Tutorial.evaluate(p, "vi", "pc", sample(5), false)
assert(v1.visible and string.find(v1.body, "WASD") ~= nil, "PC 0-18s must mention WASD")

local vTouch = Tutorial.evaluate(p, "vi", "touch", sample(5), false)
assert(vTouch.visible and string.find(vTouch.body, "Cần trái") ~= nil, "Touch must use touch wording")

local vPad = Tutorial.evaluate(p, "en", "gamepad", sample(5), false)
assert(vPad.visible and string.find(vPad.body, "LS") ~= nil, "Gamepad EN must mention LS")

-- Tình huống ưu tiên: quái đang chuẩn bị húc (Wind)
local vWind = Tutorial.evaluate(p, "vi", "pc", sample(10, { eState = "Wind", eAttack = "Rush" }), false)
assert(vWind.visible and vWind.urgent and string.find(vWind.body, "Q") ~= nil, "Wind must prompt Q guard")

-- Tình huống ưu tiên: đòn Shock không thể đỡ
local vShock = Tutorial.evaluate(p, "vi", "pc", sample(10, { eState = "Wind", eAttack = "Shock" }), false)
assert(vShock.visible and vShock.urgent and string.find(vShock.body, "Shift") ~= nil, "Shock must prompt Shift dash")

-- Tình huống ưu tiên: cửa sổ phản công
local vCounter = Tutorial.evaluate(p, "vi", "pc", sample(22, { counter = 23 }), false)
assert(vCounter.visible and vCounter.urgent and string.find(vCounter.body, "F") ~= nil, "Counter window prompt")

-- Tình huống ưu tiên: nhiệt cao >= 70
local vHeat = Tutorial.evaluate(p, "vi", "pc", sample(25, { heat = 75 }), false)
assert(vHeat.visible and vHeat.urgent and string.find(vHeat.body, "X") ~= nil, "High heat must prompt vent")

-- Giai đoạn 48-90s: trụ neo & cứu hộ
local vLate = Tutorial.evaluate(p, "vi", "pc", sample(60, { x = 20, z = 10, damage = 50, block = 1, breaks = 1 }), false)
assert(vLate.visible and string.find(vLate.progressText, "4/4") ~= nil, "Checklist should reach 4/4")

-- Tự ẩn sau 90 giây, khi đang Replay hoặc phòng tập mode 9
assert(not Tutorial.evaluate(p, "vi", "pc", sample(90), false).visible, "Hide at >= 90s")
assert(not Tutorial.evaluate(p, "vi", "pc", sample(10), true).visible, "Hide in replay")
assert(not Tutorial.evaluate(p, "vi", "pc", sample(10, { mode = 9 }), false).visible, "Hide in practice mode")

-- Bỏ qua hướng dẫn
assert(Tutorial.crush(true,"Left","pc",true,false) == "Hold Q")
assert(Tutorial.crush(true,"Right","gamepad",true,false) == "Fire RB")
assert(Tutorial.crush(false,"Solo","touch",true,false) == "Bắn PHÁO + Giữ ĐỠ")
assert(Tutorial.crush(true,"Solo","pc",true,true) == "Hold Q")
assert(Tutorial.evaluate(p,"en","pc",sample(12,{eState="Wind",eAttack="Crush",seat="Right"}),false).title == "Wait for core")
local Keys = require("../src/client/Keybinds")
local store = Keys.new()
local function keyFor(action: string)
    return Keys.keyFor(store, action)
end
assert(Keys.rebind(store, "Gun", "Q"))
assert(Tutorial.crush(true,"Solo","pc",true,false,keyFor) == "Fire Q + Hold E")
assert(Tutorial.crush(false,"Left","pc",true,false,keyFor) == "Giữ E")
assert(Tutorial.crush(true,"Right","pc",true,false,keyFor) == "Fire Q")
assert(Tutorial.crush(true,"Solo","gamepad",true,false,keyFor) == "Fire RB + Hold LT")
assert(Tutorial.crush(false,"Solo","touch",true,false,keyFor) == "Bắn PHÁO + Giữ ĐỠ")
Keys.reset(store)
assert(Tutorial.crush(true,"Solo","pc",true,false,keyFor) == "Fire E + Hold Q")
Tutorial.skip(p)
assert(not Tutorial.evaluate(p, "vi", "pc", sample(10), false).visible, "Hide after skip")

print("PASS hud_ui: HudLocale (VI/EN) and HudTutorial (90s, devices, situations, skip)")
