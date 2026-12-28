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
