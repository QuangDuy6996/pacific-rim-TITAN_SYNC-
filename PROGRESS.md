# Alpha 0.1.1 — 28/12/2026
1. Khôi phục Git 068196b, kiểm tra đọc ghi và chạy thành công tools/build.py trên Windows với bộ công cụ cục bộ ../../kit. Giữ nguyên PROJECT.bundle gốc.
2. Replay 6–8 giây theo điểm hành động, giới hạn hai đoạn lưu. Kiểm thử highlights và build đạt, 15 script trùng khớp.
3. Studio trên Windows mở TitanSync.rbxlx, tự chuyển Compatibility sang Voxel. Play Solo vào Cảng Đêm. Pháo E hạ Razorback từ 570 xuống 527 HP. Nhật ký có HttpError của dịch vụ xã hội Roblox. Chưa thử Dual trên engine.

Để build lại từ thư mục chứa README.md, đóng place rồi chạy PowerShell
```powershell
$env:Path = "$(Resolve-Path ../../kit);$env:Path"
../../kit/python.exe -X utf8 tools/build.py
```
4. Studio Solo thua ở giây 94, báo cáo 43 sát thương, +20 CR. Nút Xem pha nổi bật đã đưa camera về đầu trận ở giây 02 với REPLAY 1×.
## Alpha 0.1.2
Mục 07. Tái hiện lỗi quá nhiệt ở giây 12,9 kéo dài cơ hội đã mở ở giây 10. Hạn cố định giây 13, được thử lại khi vượt ngưỡng mới từ giây 33. Cấu hình trong Config.tune. Đã kiểm thử mô phỏng, chưa thử lại Studio. Trong các worktree mở từ TITAN_AI.cmd, dùng python -X utf8 tools/build.py. Cần tiếp tục cơ chế giữ và nhả hai ghế.

## Alpha 0.1.3
1. Reactor và Host xử lý giữ/nhả trên server, mã theo lần vượt ngưỡng. Luau analyze Reactor/Battle và sim, squad đạt. Chưa nối HUD ở mốc này.
2. G/C/Y và nút cảm ứng dùng Hold, Release, Drop. HUD hiển thị hướng, thời gian giữ và hậu quả. tools/build.py đạt, 15 script khớp. Chờ Studio.
3. Studio đã khởi chạy Server và hai client. Lần đầu lỗi ký tự xuống dòng trong script QA. Đã sửa và thêm luau-compile cho Host/Play QA. Ẩn HUD tới frame đầu. Khóa Repair/Skill khi làm mát. Build và test regression đạt.
4. Lần chạy lại Studio thành công cả hai ghế, reports/dual-studio.txt. Bổ sung test mất focus, chết, ghế phải tiếp quản, chạy lại build đạt 15 script. Claude Code từ chối hai lần do hết phiên, chưa có review. Cần thử thao tác tay hai người.

## Alpha 0.1.4
1. Tái hiện bằng Lune trên 9d2c8f5. Nhả G giữa PlayerRemoving và Heartbeat vẫn bị xử lý theo ghế Left, làm mất lần nhả hợp lệ. Claude Code từ chối xác thực do hết phiên.
2. Host chuyển Solo ngay trong PlayerRemoving và Home, xóa hướng di chuyển cũ, bảo toàn lượt giữ khi đồng lái trở lại. tools/build.py đạt cả trước và sau tạo cảnh. Xem reports/tests.txt.
3. tools/drop_studio.py tạo riêng DropQA cho Studio, kiểm tra cú pháp Host và Play đạt. Chưa đánh dấu kết quả trước khi có log.
4. Lượt Studio đầu chỉ hai client kịp vào trước hạn xuất kích, chưa thử được ngắt kết nối. Bộ QA nay chờ đủ bốn client. Không thay đổi thời gian ghép đội của bản chính.
5. Studio 4 client. Cả hai hướng chuyển Dual sang Solo đạt, dữ liệu ở reports/drop-studio.txt. Claude Code chưa xác thực sau hai lần thử. Đã dừng phiên QA.

## Claude • Phần A chiến đấu • 28/12/2026
- Commit 032504e. Tệp: src/server/Battle.luau, src/shared/Config.luau, tests/combat.luau (mới), tools/build.py (thêm combat.luau), BALANCE.md.
- Đã sửa khi kiểm thử: poise của parry không bao giờ được cộng; né hoàn hảo gần như không kịp Counter Launch; lệnh bấm đầu hitstun bị bỏ.
- tools/build.py đạt (mô phỏng Luau/Lune, chưa thử Studio). Không đổi giao thức mạng, Reactor hoặc client.

## Claude • Phần B AI quái • 28/12/2026
- Tệp: src/server/Enemy.luau (mới), Battle.luau, tests/enemy.luau (mới), tools/build.py.
- Cần Codex lưu ý: Battle nhận thêm tham số Enemy; một dòng trong Host.server.luau và phần require của tests/sim, squad, combat đổi theo. Giao thức Command/Frame và client không đổi.
- Đã sửa khi kiểm thử: quái sát tường đổi hướng mỗi tick nên rung tại chỗ.
- tools/build.py đạt. Chi phí bước mô phỏng đo bằng CLI khoảng 5 µs mỗi trận 4 máy, chưa đo trong Studio. Mỗi trận hiện chỉ có một quái chính và một viện binh.

## Claude • Phần C boss • 28/12/2026
- Tệp: src/server/Boss.luau (mới), Battle.luau, Config.luau, Host.server.luau (một dòng), tests/boss.luau (mới), tools/build.py.
- tools/build.py đạt, gồm Lune trước và sau tạo cảnh. tests/boss.luau: ba pha, giáp, nhịp Nghiền, hai ghế, Solo, hai máy chia việc, sáu khung Solo thắng boss mà không phá đòn (307–399 giây riêng boss).
- Chưa thử Studio, chưa thử người thật.

### Còn dở và bước tiếp theo
1. Studio: nhìn vòng báo và thông báo của Nghiền, thử Q/E hai ghế với độ trễ, cảm giác cú né nhảy của quái (client đang nội suy vị trí, chưa có hoạt ảnh riêng).
2. Gemini: tên đòn mới Gore, Lash, Slam, Crush đang hiện nguyên tên tiếng Anh. Crush nên có chỉ dẫn hai tay riêng trên HUD, đọc e.state == "Wind", e.attack == "Crush" và e.exposed.
3. Cân bằng thời lượng trận sau khi có dữ liệu người chơi.
4. Khi gộp với ai/gemini: xung đột dự kiến ở build/TitanSync.rbxlx, reports/tests.txt, PROGRESS.md. Giữ cả hai phần tài liệu rồi chạy lại tools/build.py. Thêm tests/hud_ui.luau vào danh sách test.
## Alpha 0.1.4 • Giai đoạn 1 UI/UX & HUD (ai/gemini)
1. Tạo 3 module nền UI (`src/client/HudLocale.luau`, `src/client/HudTheme.luau`, `src/client/HudTutorial.luau`) và unit test `tests/hud_ui.luau` (commit `82e4d17`).
2. Nâng cấp toàn diện `src/client/Hud.luau` (Hangar, 4 thanh chỉ số có vạch mốc & ghost trail, Radar tròn kèm mũi tên chỉ hướng nguy hiểm, viền buồng lái Overdrive/Emergency/Lock, thẻ vai trò Left/Right/Solo, phản hồi Parry/Combo/Phá giáp, Kết quả 2 cột & Replay letterbox, Hướng dẫn 90 giây đầu có nút Bỏ qua, song ngữ VI/EN, tối ưu PC/Mobile/Gamepad/Lite) và nối `hud.step(dt)` trong `src/client/Play.client.luau` (commit `db23677`).
3. Bằng chứng mô phỏng ngoại tuyến: `luau-analyze` trên `HudLocale`/`HudTutorial` đạt (0 lỗi), `luau tests/hud_ui.luau` đạt, `../kit/python.exe -X utf8 tools/build.py` đạt toàn bộ (5 KLOC biên dịch 179 KB, 18/18 script khớp nguồn trong `build/TitanSync.rbxlx`, cả 2 lượt `lune run tests/check` đạt). Xem chi tiết tại `reports/GEMINI_PROGRESS.md` và `reports/tests.txt`.
4. Phần còn dở & bước tiếp theo: Chưa kiểm tra trực quan trong Roblox Studio hay trên điện thoại/tay cầm thật. Chờ Codex kiểm tra tích hợp Giai đoạn 1 (đặc biệt 3 dòng nối `hud.step(dt)` trong `Play.client.luau` và số script nhúng tăng 15 → 18) trước khi triển khai Giai đoạn 2 (`Rig.luau` và `Effects.luau`).
Alpha 0.2.0 integration 1fdc46c + 4194502. tools/build.py PASS (Lune, Rojo).
HUD Crush VI/EN by seat and device. Build, hud_ui, Boss, combat, enemy and Lune PASS.
Studio e441807 isolated copies: Solo Crush PASS, four local clients DROP PASS both seats. Skip settled HUD gauge writes. Rebuilt tests PASS.

## Claude • Bổ sung theo MASTER_PROMPT • 28/12/2026
- Nền: fast-forward ai/claude lên ai/codex 4e534cf (Alpha 0.2.0) rồi làm tiếp. Không sửa src/client.
- Cân bằng nhịp trận (BALANCE.md), Razorback trượt đà, chấn động Aerial Punisher, Crush chờ sự cố và cứu hộ, phòng tập lặp đòn đỡ trượt, đánh đổi chuyên môn.
- Test mới tests/bots.luau và tests/pacing.luau. tools/build.py đạt, gồm Lune. Chưa thử Studio trên các thay đổi này.
- Codex: Host.server.luau thêm u.missed trong leave() và gọi B.drill khi bắt đầu phòng tập. Thử Studio: phòng tập sau một trận thua; cảm giác nhịp trận 12 phút.
- Gemini: mô tả chuyên môn trên HUD chưa nêu cái giá; Skill Tactical có thể trả "Thiếu pin"; e.skidUntil > s.t là lúc Razorback trượt; s.drill cho biết đòn đang tập.
- Còn thiếu ngoài phần Claude: thang độ khó và mục tiêu phụ riêng từng nhiệm vụ, bù trễ combo, ba robot có vũ khí riêng (song đao, khiên tên lửa), lưu bền tùy chọn đổi phím, kho bền và giao dịch.
- Gemini 67cc9fd (chưa gộp vào đây) đã có đổi phím, cảnh ngắn và Codex ở client. CodexData còn ghi boss 3400 HP: cần đổi thành 5000 và thêm đòn Nghiền; hồ sơ quái nên nêu thêm Gore, Lash, Slam và Razorback trượt đà khi húc hụt.
