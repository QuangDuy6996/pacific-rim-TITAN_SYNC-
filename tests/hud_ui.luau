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
    assert(Locale.fmt(lang, "cdLine", "U", "RDY", "K", "5s") ~= "")
    assert(Locale.fmt(lang, "coreOpen", "J") ~= "")
    assert(Locale.fmt(lang, "lockPart", "B") ~= "")
    assert(Locale.fmt(lang, "fbParry", "F", "E") ~= "")
    assert(Locale.fmt(lang, "votePump", "1 • ") ~= "")
    assert(Locale.fmt(lang, "voteRail", "2 • ") ~= "")
    assert(Locale.fmt(lang, "objAdd", "E", 90) ~= "")
    assert(Locale.fmt(lang, "objCrisis", 15) ~= "")
    assert(Locale.fmt(lang, "objBlackout", 10) ~= "")
    assert(Locale.fmt(lang, "objRailReady", "Y") ~= "")
    assert(Locale.fmt(lang, "objConvoy", 55, 3) ~= "")
    local hit = Locale.convoyResult(lang, "Hit", 100)
    assert(hit == (if lang == "en" then "hit" else "bị đánh"))
    assert(Locale.convoyResult(lang, nil, 75) == "75%")
    assert(string.find(Locale.fmt(lang, "reportHarborLine", hit, 3, 2, 4), hit, 1, true))
    assert(Locale.fmt(lang, "trainSlowOn", "T") ~= "")
    assert(Locale.fmt(lang, "liteLabel", "L") ~= "")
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
assert(v1.visible and string.find(v1.phase, "01 / 03") ~= nil and string.find(v1.body, "WASD") ~= nil, "PC 0-15s must be phase 01 and mention WASD")

-- Kiểm tra chính xác các mốc ranh giới 15 / 45 / 90 giây cho cả 2 ngôn ngữ và 3 kiểu nhập
for _, lang in ipairs({ "vi", "en" }) do
    for _, dev in ipairs({ "pc", "touch", "gamepad" }) do
        local pBound = Tutorial.new()
        local b0 = Tutorial.evaluate(pBound, lang, dev, sample(0), false)
        local b14 = Tutorial.evaluate(pBound, lang, dev, sample(14.99), false)
        local b15 = Tutorial.evaluate(pBound, lang, dev, sample(15.0), false)
        local b44 = Tutorial.evaluate(pBound, lang, dev, sample(44.99), false)
        local b45 = Tutorial.evaluate(pBound, lang, dev, sample(45.0), false)
        local b89 = Tutorial.evaluate(pBound, lang, dev, sample(89.99), false)
        local b90 = Tutorial.evaluate(pBound, lang, dev, sample(90.0), false)
        assert(b0.visible and string.find(b0.phase, "01 / 03") ~= nil, "t=0 must be 01/03")
        assert(b14.visible and string.find(b14.phase, "01 / 03") ~= nil, "t=14.99 must be 01/03")
        assert(b15.visible and string.find(b15.phase, "02 / 03") ~= nil, "t=15.0 must switch to 02/03")
        assert(b44.visible and string.find(b44.phase, "02 / 03") ~= nil, "t=44.99 must remain 02/03")
        assert(b45.visible and string.find(b45.phase, "03 / 03") ~= nil, "t=45.0 must switch to 03/03")
        assert(b89.visible and string.find(b89.phase, "03 / 03") ~= nil, "t=89.99 must remain 03/03")
        assert(not b90.visible, "t=90.0 must hide tutorial")
    end
end

-- Kiểm tra đúng vai trò Solo / Left / Right ở từng giai đoạn & phím động
local Keys040 = require("../src/client/Keybinds")
local customStore = Keys040.new()
assert(Keys040.rebind(customStore, "Repair", "U"))
assert(Keys040.rebind(customStore, "Target", "N"))
assert(Keys040.rebind(customStore, "Guard", "Space"))
assert(Keys040.rebind(customStore, "Dash", "LeftControl"))
assert(Keys040.rebind(customStore, "Pin", "P"))
assert(Keys040.rebind(customStore, "Vent", "M"))
local function customKey(a: string): string
    return Keys040.keyFor(customStore, a)
end

-- Ghế Left ở 0-15s không được gợi ý bắn Pháo (E)
local vLeft0 = Tutorial.evaluate(Tutorial.new(), "vi", "pc", sample(5, { seat = "Left" }), false, customKey)
assert(vLeft0.visible and string.find(vLeft0.body, "WASD") ~= nil and string.find(vLeft0.body, "Pháo") == nil, "Left seat 0-15s must not tell player to fire cannon")

-- Ghế Right ở 0-15s phải dùng phím Target động (N, không hardcode B)
local vRight0 = Tutorial.evaluate(Tutorial.new(), "en", "pc", sample(5, { seat = "Right" }), false, customKey)
assert(vRight0.visible and string.find(vRight0.body, "N") ~= nil and string.find(vRight0.body, " and B ") == nil, "Right seat 0-15s must use dynamic Target bind")
local vRightPad = Tutorial.evaluate(Tutorial.new(), "vi", "gamepad", sample(5, { seat = "Right" }), false, customKey)
assert(vRightPad.visible and string.find(vRightPad.body, "D-Pad →") ~= nil and string.find(vRightPad.body, "RB") ~= nil, "Right seat gamepad 0-15s must show D-Pad → and RB")

-- Ghế Right ở 15-45s không được gợi ý Ghìm (Pin của Left), phải dùng phím kéo/bắn
local vRightMid = Tutorial.evaluate(Tutorial.new(), "vi", "pc", sample(20, { seat = "Right" }), false, customKey)
assert(vRightMid.visible and string.find(vRightMid.body, "Ghìm") == nil and string.find(vRightMid.body, "P") ~= nil, "Right seat 15-45s must not prompt Left Pin")

-- Giai đoạn 45-90s phải nhắc trụ neo + đoàn xe và dùng phím Repair động (không hardcode H!)
local vLatePc = Tutorial.evaluate(Tutorial.new(), "vi", "pc", sample(50), false, customKey)
assert(vLatePc.visible and string.find(vLatePc.body, "U") ~= nil and string.find(vLatePc.body, "H để sửa") == nil, "45-90s PC must use dynamic Repair key U instead of hardcoded H")
assert(string.find(vLatePc.body, "trụ neo") ~= nil and string.find(vLatePc.body, "đoàn xe") ~= nil, "45-90s must mention mooring pylons and convoy")
local vLateEnPad = Tutorial.evaluate(Tutorial.new(), "en", "gamepad", sample(50), false, customKey)
assert(vLateEnPad.visible and string.find(vLateEnPad.body, "B to repair") ~= nil, "45-90s Gamepad must prompt B to repair")
local vLateTouch = Tutorial.evaluate(Tutorial.new(), "vi", "touch", sample(50), false, customKey)
assert(vLateTouch.visible and string.find(vLateTouch.body, "LỆNH") ~= nil and string.find(vLateTouch.body, "H để") == nil, "45-90s Touch must prompt menu repair, not H")

-- Reset keybinds trả về H
Keys040.reset(customStore)
local vLateReset = Tutorial.evaluate(Tutorial.new(), "vi", "pc", sample(50), false, customKey)
assert(string.find(vLateReset.body, "H") ~= nil, "After reset Repair key returns to H")

local vTouch = Tutorial.evaluate(p, "vi", "touch", sample(5), false)
assert(vTouch.visible and string.find(vTouch.body, "Cần trái") ~= nil, "Touch must use touch wording")

local vPad = Tutorial.evaluate(p, "en", "gamepad", sample(5), false)
assert(vPad.visible and string.find(vPad.body, "LS") ~= nil, "Gamepad EN must mention LS")

-- Tình huống ưu tiên: quái đang chuẩn bị húc (Wind) dùng phím động
local vWind = Tutorial.evaluate(p, "vi", "pc", sample(10, { eState = "Wind", eAttack = "Rush" }), false)
assert(vWind.visible and vWind.urgent and string.find(vWind.body, "Q") ~= nil, "Wind must prompt Q guard")
assert(Keys040.rebind(customStore, "Guard", "Space"))
local vWindCustom = Tutorial.evaluate(Tutorial.new(), "vi", "pc", sample(55, { eState = "Wind", eAttack = "Rush" }), false, customKey)
assert(vWindCustom.visible and vWindCustom.urgent and string.find(vWindCustom.body, "Space") ~= nil, "Wind at t=55s must prioritize dynamic Guard key Space")

-- Tình huống ưu tiên: đòn Shock không thể đỡ dùng phím động
local vShock = Tutorial.evaluate(p, "vi", "pc", sample(10, { eState = "Wind", eAttack = "Shock" }), false)
assert(vShock.visible and vShock.urgent and string.find(vShock.body, "Shift") ~= nil, "Shock must prompt Shift dash")

-- Tình huống ưu tiên: cửa sổ phản công
local vCounter = Tutorial.evaluate(p, "vi", "pc", sample(22, { counter = 23 }), false)
assert(vCounter.visible and vCounter.urgent and string.find(vCounter.body, "F") ~= nil, "Counter window prompt")

-- Tình huống ưu tiên: nhiệt cao >= 70
local vHeat = Tutorial.evaluate(p, "vi", "pc", sample(25, { heat = 75 }), false)
assert(vHeat.visible and vHeat.urgent and string.find(vHeat.body, "X") ~= nil, "High heat must prompt vent")

-- Giai đoạn 45-90s: trụ neo, đoàn xe & cứu hộ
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
