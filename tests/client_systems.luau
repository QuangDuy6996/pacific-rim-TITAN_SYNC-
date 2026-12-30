--!strict
-- Unit test thuần Luau cho Keybinds (đổi phím, hoán đổi xung đột, bảo vệ phím hệ thống),
-- CodexData (mở khóa dần, song ngữ, cố vấn Loadout) và Cinematic (4 cảnh, tự hủy khi có đòn, bỏ qua).
local Keybinds = require("../src/client/Keybinds")
local Codex = require("../src/client/CodexData")
local Cinematic = require("../src/client/Cinematic")

-- 1. Keybinds: mặc định, đổi phím, hoán đổi phím trùng và bảo vệ phím hệ thống
local kb = Keybinds.new()
assert(Keybinds.actionForKey(kb, "Q") == "Guard", "Default Q is Guard")
assert(Keybinds.actionForKey(kb, "LeftShift") == "Dash", "Default LeftShift is Dash")

-- Không cho gán đè phím hệ thống G (Emergency) hay W (di chuyển)
local okRes, reasonRes = Keybinds.rebind(kb, "Guard", "G")
assert(not okRes and reasonRes == "ReservedKey", "Must protect Emergency key G")
local okMove, _ = Keybinds.rebind(kb, "Guard", "W")
assert(not okMove, "Must protect movement key W")

-- Đổi phím sang phím trống
local okFree, rFree = Keybinds.rebind(kb, "Guard", "Space")
assert(okFree and rFree == "Bound", "Rebind Guard to Space")
assert(Keybinds.actionForKey(kb, "Space") == "Guard" and Keybinds.actionForKey(kb, "Q") == nil)

-- Đổi phím trùng (Dash -> E vốn là Gun) phải hoán đổi sạch sẽ không mất phím
local okSwap, rSwap = Keybinds.rebind(kb, "Dash", "E")
assert(okSwap and rSwap == "Swapped", "Must swap conflicting keys cleanly")
assert(Keybinds.actionForKey(kb, "E") == "Dash" and Keybinds.actionForKey(kb, "LeftShift") == "Gun")

-- Chuỗi gợi ý tự phản ánh phím mới
local hintVi = Keybinds.formatPcHint(kb, "vi")
assert(string.find(hintVi, "Space Đỡ") ~= nil, "Dynamic hint must reflect Space Guard")
assert(string.find(hintVi, "E Lướt") ~= nil, "Dynamic hint must reflect E Dash")

-- Đặt lại mặc định
Keybinds.reset(kb)
assert(Keybinds.actionForKey(kb, "Q") == "Guard" and Keybinds.actionForKey(kb, "E") == "Gun")

-- 1b. Kiểm tra inputLabel, formatRoleCard và formatReportTip cho PC / Gamepad / Touch (không gán phím tay cầm chưa có)
assert(Keybinds.rebind(kb, "Guard", "Space"))
assert(Keybinds.rebind(kb, "Repair", "U"))
assert(Keybinds.rebind(kb, "Target", "N"))
assert(Keybinds.rebind(kb, "Pin", "P"))
assert(Keybinds.rebind(kb, "Burst", "M"))
assert(Keybinds.inputLabel(kb, "Repair", "pc", "vi") == "U", "PC Repair uses rebound key U")
assert(Keybinds.inputLabel(kb, "Repair", "gamepad", "vi") == "B", "Gamepad Repair is B")
assert(Keybinds.inputLabel(kb, "Skill", "gamepad", "vi") == "D-Pad ↑", "Unmapped gamepad action must fall back to menu D-Pad ↑")
assert(Keybinds.inputLabel(kb, "Cannon", "gamepad", "en") == "D-Pad ↑", "Unmapped gamepad Cannon must not invent button")
assert(Keybinds.inputLabel(kb, "Guard", "touch", "vi") == "ĐỠ", "Touch Guard label has no PC key")

local roleSolo = Keybinds.formatRoleCard(kb, "Solo", "pc", "vi")
assert(string.find(roleSolo, "Space") ~= nil and string.find(roleSolo, "P") ~= nil and string.find(roleSolo, "N") ~= nil and string.find(roleSolo, "M") ~= nil, "Solo role card must reflect all rebound PC keys")
assert(string.find(roleSolo, "Q Đỡ") == nil and string.find(roleSolo, "F Ghìm") == nil, "Solo role card must not keep hardcoded Q/F")

local rolePad = Keybinds.formatRoleCard(kb, "Left", "gamepad", "en")
assert(string.find(rolePad, "LT") ~= nil and string.find(rolePad, "LB") ~= nil and string.find(rolePad, "X") ~= nil, "Gamepad Left card uses real gamepad buttons")
assert(string.find(rolePad, "LMB") == nil and string.find(rolePad, "Shift") == nil, "Gamepad card must not leak PC labels")

local tipBlock = Keybinds.formatReportTip(kb, 0, 0, "pc", "vi")
assert(string.find(tipBlock, "Space") ~= nil and string.find(tipBlock, " Q ") == nil, "Report tip must use rebound Guard key")
local tipBreak = Keybinds.formatReportTip(kb, 3, 0, "pc", "en")
assert(string.find(tipBreak, "N") ~= nil and string.find(tipBreak, "P") ~= nil, "Report break tip must use rebound Target/Pin keys")

Keybinds.reset(kb)
assert(string.find(Keybinds.formatReportTip(kb, 0, 0, "pc", "vi"), "Q") ~= nil, "Reset restores Q in report tip")
assert(Keybinds.inputLabel(kb, "Repair", "pc", "vi") == "H", "Reset restores H for Repair")

-- 2. CodexData: mở khóa dần 0..3 & cố vấn Loadout cho mọi nhiệm vụ
local entries = Codex.entries()
assert(#entries == 4, "Should have dock lore + 3 kaiju entries")
assert(Codex.isUnlocked(entries[1], 0), "Dock 07 log always unlocked")
assert(not Codex.isUnlocked(entries[2], 0) and Codex.isUnlocked(entries[2], 1), "Razorback unlocks at codex 1")
assert(not Codex.isUnlocked(entries[4], 2) and Codex.isUnlocked(entries[4], 3), "Leviathan unlocks at codex 3")
for mode = 1, 9 do
    assert(#Codex.recommendLoadout(mode, 1, "vi") > 10)
    assert(#Codex.recommendLoadout(mode, 2, "en") > 10)
end

-- 3. Cinematic: kích hoạt Intro, tự hủy tức thì khi quái Wind (không che dấu báo đòn), FirstBreak, Skip, Victory
local cin = Cinematic.new()
local s: any = { status = "Play", mode = 1, t = 0.2, breaks = 0, voting = 0 }
local m: any = { window = 0, action = "" }
local e: any = { hp = 500, state = "Chase" }

local kind1, u1 = Cinematic.step(cin, 0.1, 1, s, m, e, false)
assert(kind1 == "Intro" and u1 > 0, "Should trigger Intro at match start")

-- Quái vào Wind -> phải hủy điện ảnh ngay lập tức để bảo vệ dấu báo đòn
e.state = "Wind"
local kindAbort, _ = Cinematic.step(cin, 0.1, 1, s, m, e, false)
assert(kindAbort == "None", "Must immediately abort cinematic on incoming attack")

-- Lần đầu phá giáp khi an toàn -> kích hoạt FirstBreak
e.state = "Chase"
s.t = 12
s.breaks = 1
local kindBreak, _ = Cinematic.step(cin, 0.1, 1, s, m, e, false)
assert(kindBreak == "FirstBreak", "Should trigger FirstBreak on first armor break")

-- Người chơi nhấn Bỏ qua
Cinematic.skip(cin)
local kindSkipped, _ = Cinematic.step(cin, 0.1, 1, s, m, e, false)
assert(kindSkipped == "None", "Skip must end cinematic immediately")

-- Chiến thắng -> kích hoạt Victory
s.status = "Win"
local kindWin, _ = Cinematic.step(cin, 0.1, 1, s, m, e, false)
assert(kindWin == "Victory", "Should trigger Victory on Win")

-- Không bao giờ chạy trong lúc xem Replay
local kindWatch, _ = Cinematic.step(cin, 0.1, 1, s, m, e, true)
assert(kindWatch == "None", "Must not run cinematic during replay")

print("PASS client_systems: Keybinds (rebind/swap/reserved), CodexData (unlock/loadout), Cinematic (safe abort/skip)")

for _,action in {"", "Finish"} do
    local shot = Cinematic.new()
    local pilot = {window=2, action=action}
    local round = {status="Play", mode=1, t=0.1, breaks=0, voting=0}
    assert(Cinematic.step(shot,0.03,1,round,pilot,e,false)=="None")
    pilot.window=0
    assert(Cinematic.step(shot,0.03,1,round,pilot,e,false)=="None")
end

-- Bỏ phiếu Đợt 3 (voting > t) và Thua trận (Loss) đều phải chặn/hủy cinematic tức thì; đổi epoch reset sạch Intro
do
    local shot = Cinematic.new()
    local pilot = { window = 0, action = "" }
    local round = { status = "Play", mode = 1, t = 0.2, breaks = 0, voting = 12 }
    assert(Cinematic.step(shot, 0.05, 1, round, pilot, e, false) == "None", "Vote must block Intro cinematic")
    round.voting = 0
    assert(Cinematic.step(shot, 0.05, 1, round, pilot, e, false) == "None", "Intro stays suppressed after urgent block")
    -- Sang epoch 2 (tái đấu) phải bật lại Intro bình thường, rồi hủy khi Loss
    local k2, u2 = Cinematic.step(shot, 0.1, 2, round, pilot, e, false)
    assert(k2 == "Intro" and u2 > 0, "Rematch epoch 2 must reset and run Intro")
    round.status = "Loss"
    assert(Cinematic.step(shot, 0.05, 2, round, pilot, e, false) == "None", "Loss must abort active cinematic")

    -- Kiểm tra kịch bản 7-shot xuất kích Dock 07
    assert(Cinematic.shotCount() == 7, "Dock 07 intro must define 7 shots")
    assert(Cinematic.shotAt(0.02).name == "DarkHangar")
    assert(Cinematic.shotAt(0.20).name == "ReactorIgnition")
    assert(Cinematic.shotAt(0.35).name == "PilotSync")
    assert(Cinematic.shotAt(0.50).name == "Release")
    assert(Cinematic.shotAt(0.65).name == "Awakening")
    assert(Cinematic.shotAt(0.80).name == "FirstStep")
    assert(Cinematic.shotAt(0.95).name == "Deployment")
end

-- 4. CameraRig: kiểm tra các chế độ camera, chuyển vòng, khóa roll buồng lái <= 0.008 rad và tắt rung khi noMotion
do
    local CameraRig = require("../src/client/CameraRig")
    assert(#CameraRig.modes() == 7, "Must support 7 camera modes")
    local mode: any = "Standard"
    local seen = {}
    for _ = 1, #CameraRig.modes() do
        seen[mode] = true
        mode = CameraRig.nextMode(mode)
    end
    assert(mode == "Standard" and seen.Heavy and seen.Wide and seen.Combat and seen.Cockpit, "Camera cycle must visit every mode")

    local pStd = CameraRig.compute("Standard", 0, 14, 0, 0, -1, 1, 0, 0, 10, -50, 50, "Solo", 0, 1.2, 0.8, false, false, 0.5, 0.4, 0.02, false, false)
    local pHeavy = CameraRig.compute("Heavy", 0, 14, 0, 0, -1, 1, 0, 0, 10, -50, 50, "Solo", 0, 1.2, 0.8, false, false, 0.5, 0.4, 0.02, false, false)
    local pWide = CameraRig.compute("Wide", 0, 14, 0, 0, -1, 1, 0, 0, 10, -50, 50, "Solo", 0, 1.2, 0.8, false, false, 0.5, 0.4, 0.02, false, false)
    local pCockpit = CameraRig.compute("Cockpit", 0, 14, 0, 0, -1, 1, 0, 0, 10, -50, 50, "Solo", 0, 1.2, 0.8, false, false, 1.0, 1.0, 0.5, false, false)
    local pNoMot = CameraRig.compute("Heavy", 0, 14, 0, 0, -1, 1, 0, 0, 10, -50, 50, "Solo", 0, 1.2, 0.8, true, true, 1.0, 1.0, 0.02, false, true)

    assert(pHeavy.pos[2] < pStd.pos[2], "Heavy mode must sit lower to emphasize giant scale")
    assert(pWide.pos[3] > pStd.pos[3], "Wide mode must pull further back for world scale")
    assert(math.abs(pCockpit.roll) <= 0.0081 and pCockpit.fov == 76, "Cockpit must cap roll <= 0.008 rad (anti-nausea)")
    assert(pNoMot.roll == 0 and pNoMot.fov == 58, "Reduce Motion/Lite must disable roll, bob and dynamic FOV")
end
