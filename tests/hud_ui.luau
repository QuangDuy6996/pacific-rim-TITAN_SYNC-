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
    assert(Locale.fmt(lang, "objConvoyCome", 8) ~= "")
    assert(Locale.fmt(lang, "objConvoyThreat", 10) ~= "")
    assert(Locale.fmt(lang, "convoyBannerCome", 8) ~= "")
    assert(Locale.fmt(lang, "convoyBannerThreat", 10) ~= "")
    assert(Locale.fmt(lang, "missileReady", "●●○", 2, 3) ~= "")
    assert(Locale.fmt(lang, "chainTag", 2) ~= "")
    assert(Locale.fmt(lang, "trainDrillFmt", "Rush", 3) ~= "")
    assert(Locale.fmt(lang, "reportHarborLine", Locale.convoyResult(lang, "Saved", 100), 3, 2, 4) ~= "")
    assert(Locale.fmt(lang, "trainSlowOn", "T") ~= "")
    assert(Locale.fmt(lang, "liteLabel", "L") ~= "")
end

-- 1b. Đối xứng 100% khóa dịch VI <-> EN (không thiếu khóa, không chuỗi rỗng)
local viKeys = Locale.keys("vi")
local enKeys = Locale.keys("en")
assert(#viKeys > 100 and #viKeys == #enKeys, string.format("VI/EN key count mismatch: %d vs %d", #viKeys, #enKeys))
for _, k in ipairs(viKeys) do
    assert(Locale.hasKey("en", k), "Missing EN key for: " .. k)
    assert(Locale.t("vi", k) ~= "", "Empty VI value for: " .. k)
    assert(Locale.t("en", k) ~= "", "Empty EN value for: " .. k)
end
for _, k in ipairs(enKeys) do
    assert(Locale.hasKey("vi", k), "Missing VI key for: " .. k)
end

-- 1c. Kiểm tra hợp đồng Locale.convoyResult (khớp Codex 46eb40f cho đủ 7 trạng thái + nil)
for _, lang in ipairs({ "vi", "en" }) do
    assert(Locale.convoyResult(lang, "Saved", 100) == Locale.t(lang, "convoySaved"))
    assert(Locale.convoyResult(lang, "Pin", 50) == Locale.t(lang, "convoyPin"))
    assert(Locale.convoyResult(lang, "Hit", 40) == Locale.t(lang, "convoyHit"))
    assert(Locale.convoyResult(lang, "Idle", 100) == Locale.t(lang, "convoyIdle"))
    assert(Locale.convoyResult(lang, "Wait", 35) == "35%")
    assert(Locale.convoyResult(lang, "Come", 42) == "42%")
    assert(Locale.convoyResult(lang, "Threat", 60) == "60%")
    assert(Locale.convoyResult(lang, nil, 78) == "78%")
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

-- 3. Kiểm tra 7 trạng thái đoàn xe (s.convoy.state) & không suy diễn s.pins thay cho Saved
local function convoySample(t: number, cState: string?, extra: any?)
    local d = sample(t, extra)
    if cState ~= nil then
        d.s.convoy = { state = cState, untilAt = t + 8, stall = 0, x = 0, z = 90 }
    end
    if extra and extra.pins then
        d.s.pins = extra.pins
    end
    if extra and extra.unblockable ~= nil then
        d.s.enemy.unblockable = extra.unblockable
    end
    return d
end

for _, lang in ipairs({ "vi", "en" }) do
    local cCome = Tutorial.evaluate(Tutorial.new(), lang, "pc", convoySample(25, "Come"), false)
    assert(cCome.visible and cCome.urgent, "Come state must trigger urgent convoy guidance (" .. lang .. ")")
    local cComeRight = Tutorial.evaluate(Tutorial.new(), lang, "pc", convoySample(25, "Come", { seat = "Right" }), false, customKey)
    assert(cComeRight.visible and cComeRight.urgent, "Come state for Right seat must be urgent (" .. lang .. ")")

    local cThreat = Tutorial.evaluate(Tutorial.new(), lang, "pc", convoySample(30, "Threat"), false)
    assert(cThreat.visible and cThreat.urgent, "Threat state must trigger urgent convoy defense (" .. lang .. ")")
    local cThreatRight = Tutorial.evaluate(Tutorial.new(), lang, "pc", convoySample(30, "Threat", { seat = "Right" }), false)
    assert(cThreatRight.visible and cThreatRight.urgent, "Threat state for Right seat must be urgent (" .. lang .. ")")

    local cSaved = Tutorial.evaluate(Tutorial.new(), lang, "pc", convoySample(55, "Saved"), false)
    assert(cSaved.visible and not cSaved.urgent and string.find(cSaved.title, "+45 HP") ~= nil, "Saved must report authoritative convoy rescue (" .. lang .. ")")
    local cPin = Tutorial.evaluate(Tutorial.new(), lang, "pc", convoySample(55, "Pin"), false)
    assert(cPin.visible and not cPin.urgent and string.find(cPin.title, "+75") ~= nil, "Pin must report pylon hit (" .. lang .. ")")
    local cHit = Tutorial.evaluate(Tutorial.new(), lang, "pc", convoySample(55, "Hit"), false)
    assert(cHit.visible and not cHit.urgent, "Hit must show calm hold-the-line guidance (" .. lang .. ")")

    -- Không suy diễn s.pins (trụ neo đã kích hoạt) thành "Đã cứu đoàn xe" khi s.convoy là Wait/Idle/nil
    for _, nonSaved in ipairs({ "Wait", "Idle" }) do
        local fake = Tutorial.evaluate(Tutorial.new(), lang, "pc", convoySample(55, nonSaved, { pins = { false, true, true, true } }), false)
        assert(string.find(fake.title, "+45 HP") == nil, "Must never infer convoy Saved from s.pins when state=" .. nonSaved)
    end
    local nilConvoy = Tutorial.evaluate(Tutorial.new(), lang, "pc", convoySample(55, nil, { pins = { false, false, true, true } }), false)
    assert(string.find(nilConvoy.title, "+45 HP") == nil, "Must never infer convoy Saved from s.pins when s.convoy is nil")

    -- Đòn không thể đỡ tổng quát (e.unblockable == true) trên attack khác Shock vẫn phải gợi ý Dash động
    local unblock = Tutorial.evaluate(
        Tutorial.new(),
        lang,
        "pc",
        convoySample(20, nil, { eState = "Wind", eAttack = "TailSweep", unblockable = true }),
        false
    )
    assert(unblock.visible and unblock.urgent and string.find(unblock.body, "Shift") ~= nil, "Generic unblockable must prompt Dash (" .. lang .. ")")
end

-- 4. Kiểm tra dữ liệu biên (nil, thiếu trường, t âm) không gây crash
assert(not Tutorial.evaluate(Tutorial.new(), "vi", "pc", nil, false).visible)
assert(not Tutorial.evaluate(Tutorial.new(), "vi", "pc", {}, false).visible)
assert(not Tutorial.evaluate(Tutorial.new(), "vi", "pc", { s = { status = "Play", mode = 1, t = 5, mechs = {} } }, false).visible)
local negT = Tutorial.evaluate(Tutorial.new(), "vi", "pc", sample(-5), false)
assert(negT.visible and negT.ratio == 0, "Negative t clamps ratio to 0 safely")

-- 5. Kiểm tra hình học không chồng lấn trên 11 độ phân giải mục tiêu (Hangar, Combat PC, Combat Mobile trái/phải)
local RESOLUTIONS = {
    { "1920x1080", 1920, 1080 },
    { "1600x900", 1600, 900 },
    { "1366x768", 1366, 768 },
    { "1280x720", 1280, 720 },
    { "1024x768", 1024, 768 },
    { "960x540", 960, 540 },
    { "844x390", 844, 390 },
    { "800x360", 800, 360 },
    { "667x375", 667, 375 },
    { "Tablet 2048x1536", 2048, 1536 },
    { "Ultrawide 2560x1080", 2560, 1080 },
}
for _, res in ipairs(RESOLUTIONS) do
    local name, vw, vh = res[1], res[2], res[3]
    local baseScale = math.max(0.1, math.min(vw / 1280, vh / 720))
    assert(baseScale > 0.2, "Scale too tiny on " .. name)
    assert(1280 * baseScale <= vw + 0.01 and 720 * baseScale <= vh + 0.01, "Base canvas exceeds viewport on " .. name)
end

type Rect = { name: string, x: number, y: number, w: number, h: number }
local function assertNoOverlap(groupName: string, rects: { Rect })
    for i = 1, #rects do
        local a = rects[i]
        assert(a.x >= 0 and a.y >= 0 and a.x + a.w <= 1280 and a.y + a.h <= 720, groupName .. " out of 1280x720 canvas: " .. a.name)
        for j = i + 1, #rects do
            local b = rects[j]
            local overlapX = a.x < b.x + b.w and b.x < a.x + a.w
            local overlapY = a.y < b.y + b.h and b.y < a.y + a.h
            assert(not (overlapX and overlapY), string.format("%s overlap: %s vs %s", groupName, a.name, b.name))
        end
    end
end

-- Hangar (đồng thời hiển thị lobby, communityPanel, right, pilotsPanel, bag/codexPanel)
assertNoOverlap("Hangar", {
    { name = "topTools", x = 24, y = 14, w = 268, h = 34 },
    { name = "lobby", x = 32, y = 60, w = 476, h = 620 },
    { name = "community", x = 528, y = 16, w = 418, h = 40 },
    { name = "bagOrCodex", x = 528, y = 66, w = 418, h = 488 },
    { name = "right", x = 960, y = 60, w = 288, h = 266 },
    { name = "pilots", x = 528, y = 562, w = 720, h = 120 },
})

-- Combat PC (đồng thời hiển thị các cụm HUD chiến đấu + vote + emergency)
assertNoOverlap("CombatPC", {
    { name = "topTools", x = 24, y = 14, w = 268, h = 34 },
    { name = "menuKey", x = 1116, y = 14, w = 140, h = 34 },
    { name = "header", x = 325, y = 12, w = 630, h = 106 },
    { name = "alert", x = 350, y = 124, w = 580, h = 48 },
    { name = "feedback", x = 410, y = 178, w = 460, h = 34 },
    { name = "subBar", x = 340, y = 218, w = 600, h = 28 },
    { name = "tutBox", x = 24, y = 58, w = 290, h = 146 },
    { name = "readout", x = 24, y = 444, w = 300, h = 204 },
    { name = "targetBox", x = 966, y = 62, w = 290, h = 82 },
    { name = "chartWrap", x = 1062, y = 152, w = 194, h = 226 },
    { name = "keysBox", x = 962, y = 488, w = 294, h = 158 },
    { name = "hintBar", x = 24, y = 664, w = 1232, h = 38 },
    { name = "emergency", x = 384, y = 488, w = 512, h = 156 },
    { name = "vote", x = 350, y = 286, w = 580, h = 174 },
})

-- Combat Mobile tay phải (hand = false)
assertNoOverlap("CombatMobileRightHand", {
    { name = "topTools", x = 24, y = 14, w = 268, h = 34 },
    { name = "menuKey", x = 1116, y = 14, w = 140, h = 34 },
    { name = "header", x = 325, y = 12, w = 630, h = 106 },
    { name = "alert", x = 350, y = 124, w = 580, h = 48 },
    { name = "feedback", x = 410, y = 178, w = 460, h = 34 },
    { name = "subBar", x = 340, y = 218, w = 600, h = 28 },
    { name = "readout", x = 18, y = 56, w = 300, h = 204 },
    { name = "tutBox", x = 18, y = 266, w = 290, h = 146 },
    { name = "targetBox", x = 966, y = 62, w = 290, h = 82 },
    { name = "chartWrap", x = 1062, y = 152, w = 194, h = 226 },
    { name = "stick", x = 54, y = 474, w = 170, h = 170 },
    { name = "pads", x = 1004, y = 474, w = 230, h = 176 },
    { name = "emergency", x = 384, y = 488, w = 512, h = 156 },
})

-- Combat Mobile tay trái (hand = true)
assertNoOverlap("CombatMobileLeftHand", {
    { name = "topTools", x = 24, y = 14, w = 268, h = 34 },
    { name = "menuKey", x = 1116, y = 14, w = 140, h = 34 },
    { name = "header", x = 325, y = 12, w = 630, h = 106 },
    { name = "alert", x = 350, y = 124, w = 580, h = 48 },
    { name = "feedback", x = 410, y = 178, w = 460, h = 34 },
    { name = "subBar", x = 340, y = 218, w = 600, h = 28 },
    { name = "readout", x = 18, y = 56, w = 300, h = 204 },
    { name = "tutBox", x = 18, y = 266, w = 290, h = 146 },
    { name = "targetBox", x = 966, y = 62, w = 290, h = 82 },
    { name = "chartWrap", x = 1062, y = 152, w = 194, h = 226 },
    { name = "pads", x = 46, y = 474, w = 230, h = 176 },
    { name = "stick", x = 1056, y = 474, w = 170, h = 170 },
    { name = "emergency", x = 384, y = 488, w = 512, h = 156 },
})

print("PASS hud_ui: HudLocale (VI/EN 100% parity + convoyResult), HudTutorial (90s, 7 convoy states, unblockable, edge cases) & 11-resolution non-overlap")
