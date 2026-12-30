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

## Alpha 0.2.0 • ai/codex
- Đã sao lưu Git đủ bốn nhánh ở ../pre020-64cfe40.bundle. Master vẫn ở 64cfe40.
- f111612 tích hợp Claude 1fdc46c và Gemini 4194502. Giữ hai phần nhật ký, tạo lại place và báo cáo.
- e441807 hướng dẫn Nghiền theo ghế, ngôn ngữ và thiết bị. Studio Solo ép pha 2, bắn lõi và đỡ thành công. Hai cặp Dual dùng Kick loại ghế trái và phải khi giữ G, cả hai chuyển Solo rồi Critical, Lock, Normal.
- 4e534cf bỏ cập nhật kích thước thanh HUD đã ổn định. Build kiểm tra 20 script. Chưa đo FPS. Xem NEXT_SESSION.md.
Studio 4e534cf Dual PASS Left and Right at t=13.07, heat=39.7. See reports/studio020.txt.
## Claude • Bổ sung theo MASTER_PROMPT • 28/12/2026
- Nền: fast-forward ai/claude lên ai/codex 4e534cf (Alpha 0.2.0) rồi làm tiếp. Không sửa src/client.
- Cân bằng nhịp trận (BALANCE.md), Razorback trượt đà, chấn động Aerial Punisher, Crush chờ sự cố và cứu hộ, phòng tập lặp đòn đỡ trượt, đánh đổi chuyên môn.
- Test mới tests/bots.luau và tests/pacing.luau. tools/build.py đạt, gồm Lune. Chưa thử Studio trên các thay đổi này.
- Codex: Host.server.luau thêm u.missed trong leave() và gọi B.drill khi bắt đầu phòng tập. Thử Studio: phòng tập sau một trận thua; cảm giác nhịp trận 12 phút.
- Gemini: mô tả chuyên môn trên HUD chưa nêu cái giá; Skill Tactical có thể trả "Thiếu pin"; e.skidUntil > s.t là lúc Razorback trượt; s.drill cho biết đòn đang tập.
- Còn thiếu ngoài phần Claude: thang độ khó và mục tiêu phụ riêng từng nhiệm vụ, bù trễ combo, ba robot có vũ khí riêng (song đao, khiên tên lửa), lưu bền tùy chọn đổi phím, kho bền và giao dịch.
- Gemini 67cc9fd (chưa gộp vào đây) đã có đổi phím, cảnh ngắn và Codex ở client. CodexData còn ghi boss 3400 HP: cần đổi thành 5000 và thêm đòn Nghiền; hồ sơ quái nên nêu thêm Gore, Lash, Slam và Razorback trượt đà khi húc hụt.

## Alpha 0.1.4 • Giai đoạn 2 Chuyển động, Hoạt ảnh, Hiệu ứng & Tối ưu (ai/gemini)
1. Mốc 2.1 (commit `5a81f47`): Xây `src/client/AnimMath.luau` (profile 6 khung nặng/nhẹ, IK chân 2 đoạn, khóa bàn chân, giảm chấn cơ khí, đường cong chiến đấu 4 pha, Trauma camera có giới hạn & tắt rung, phân bậc LOD) + unit test `tests/anim_fx.luau`.
2. Mốc 2.2 (commit `29a52de`): Nâng cấp `src/client/Rig.luau` tách hông/thân/vai/tay, piston co giãn, Raycast địa hình có fallback an toàn cho Lune, phản ứng hư hại tay/chân/ngực, đèn năng lượng theo trạng thái lò, hoạt ảnh đầy đủ và giáp vỡ/lộ lõi quái vật.
3. Mốc 2.3 (commit `734bb21`): Nâng cấp `src/client/Effects.luau` (Object Pooling cố định 44 Part + 1 lệnh `BulkMoveTo`, tia lửa va chạm/Parry/phá giáp, khói/hơi nước xả nhiệt/quá nhiệt, lóe nòng Plasma & sóng xung kích, bụi/nước bắn bước chân) + nối Trauma camera có tùy chọn tắt rung qua `Hud.reduceFx()` trong `Play.client.luau`.
4. Mốc 2.4 (commit `7807354`): Tích hợp LOD theo khoảng cách (Lite/Cinema), loại bỏ cấp phát table mỗi khung hình trong `Rig.draw`, dọn tham chiếu `Rig.destroy()` khi tái đấu và viết `tests/perf_leak.luau`.
5. Mốc 2.5 — Polish & Tối ưu sâu (commit `c606ad7`): Chuẩn hóa tọa độ `AnimMath.yawBasis` sửa lệch dấu trục X trong `Effects.luau`; nâng cấp nghiêng thân theo vận tốc thực, góc mũi bàn chân tự nhiên, phản lực chạm/đỡ đòn, đèn báo loại đòn trên quái vật, tối ưu `LOD 2`; bổ sung vệt phản lực `Dash`, xung kích `Overdrive`/`Critical`, hạt `Repair`, biến thiên pitch âm thanh; thêm UI dirty-check `setText`, 3 thanh chỉ số khung máy Hangar, nút đóng `✕` trên Kho/Menu/Signals, báo tầm đánh, cảnh báo chi phí PIN, hit-flash viền nhẹ, đồng hồ FPS thực tế (EMA), phân biệt tia `Burst`/`Gun`, Dynamic FOV an toàn và kẹp độ cao camera `Y >= 4.5`.
6. Mốc 2.6 — Mở rộng Client theo MASTER_PROMPT V4.0 (commits `9135c94`, `6be2c84`): Xây `Keybinds.luau` (đổi 15 phím PC có hoán đổi xung đột, bảo vệ `WASD/G/C/Tab`, bảng ánh xạ đa thiết bị, trợ năng Phụ đề / Giữ để đấm / Giảm hiệu ứng / Cỡ HUD), `CodexData.luau` (hồ sơ Bến 07 + 3 quái mở dần & cố vấn Loadout), `Cinematic.luau` (4 khoảnh khắc điện ảnh cục bộ tự hủy khi quái báo đòn + nút bỏ qua), `HudModals.luau` (tách modal gọn dưới giới hạn 200 upvalues Luau VM), máy đo độ lệch nhịp Parry + bảng Phòng tập (`mode == 9`), phụ đề âm thanh/biến cố trong `Effects.luau`, và unit test `tests/client_systems.luau`.
7. Bằng chứng mô phỏng ngoại tuyến sau Mốc 2.6: `luau-analyze` trên 6 module thuần Luau (0 lỗi), 3 bộ unit test `hud_ui`/`anim_fx`/`client_systems` đạt, `../kit/python.exe -X utf8 tools/build.py` đạt (7 KLOC → 254 KB bytecode, 23/23 script khớp nguồn, `edit view 727 parts`, 2 lượt `lune run tests/check` đạt), `lune run tests/perf_leak` đạt 10 trận liên tiếp (0 `Instance.new` trong 300f chiến đấu, Part cố định 702/779, Connection cố định 119).
8. Phần còn dở & bước tiếp theo: Chưa nghiệm thu trực quan và chưa đo FPS thực tế (60 PC / 30 Mobile) trong Roblox Studio. Các tùy chọn đổi phím/trợ năng hiện lưu theo phiên client. Chờ Codex tích hợp (lưu ý tổng script nhúng tăng lên 23) và chạy thử Studio trên `build/TitanSync.rbxlx`; xem chi tiết tại `reports/GEMINI_PROGRESS.md`.

## Claude • Phần còn thiếu theo MASTER_PROMPT • 28/12/2026
- Gộp ai/gemini 67cc9fd vào ai/claude (c6d4a51). Xung đột chỉ ở PROGRESS.md và hai tệp sinh tự động. tools/build.py chạy bài thử song song, khoảng 30 giây, thêm perf_leak và các bài của Gemini.
- 0e35a07 độ khó, mục tiêu phụ, biến thể địa hình, trần thưởng. 48da4bc song đao và khiên tên lửa. 1dbbf96 bù trễ. 9de878e hồ sơ có phiên bản, lưu tùy chọn. 9a34422 trao đổi, tắt mặc định.
- Bài thử mới: missions, tiers, weapons, latency, record, trade; check thêm đổi phím qua lần vào lại và trao đổi qua lệnh thật. tools/build.py đạt. Tất cả là mô phỏng Luau/Lune, chưa thử Studio.
- Lỗi tìm được khi thử: máy chủ chậm khóa lại món sau khi giao dịch đã xong làm món kẹt mãi (hiện ở lịch xen kẽ 1638). Đã vá ở Journal và Trade, chạy lại 48.000 lịch đạt.
- Nhịp trận sau khi thêm vũ khí (trung vị): bot mới 997 giây, 21/24 thắng; thường 730 giây; giỏi 504 giây.

### Cho Codex và Gemini
- Lệnh mới qua Command, cùng dạng (k, v, w): Tier, Option, Bind, TradeAsk, TradePick, TradeOk, TradeStop. Frame có thêm tier, options, sync, deal. RemoteEvent không đổi.
- Đã sửa tệp client của Gemini: Hud (nút độ khó, dòng mục tiêu phụ, gọi SaveOption/SaveBind, reload), Play (lưu và nạp tùy chọn, tên lửa bay), Keybinds (load, indexOf), CodexData (bỏ số HP cũ, thêm đòn Nghiền), Port (ngập rìa theo s.flood).
- Codex thử Studio: nút nhiệm vụ hai dòng trong ô cao 42 có bị cắt không, tên lửa và nhát chém thứ hai, ping thật, đổi phím rồi vào lại. Số script nhúng là 28.
- Gemini: giao diện trao đổi đọc d.deal {rev, phase, name, mine, theirs, yes, wait}; hiển thị m.load (tên lửa đã nạp); hoạt ảnh nhát chém thứ hai.

### Còn dở
1. Thử Studio toàn bộ phần trên, sau đó tới người thật và thiết bị thật.
2. DataStore thật: các bước ở DATA_RECOVERY.md. Giữ persist và Trade.enabled tắt tới lúc đó.
3. Đưa trần thưởng mới vào tools/economy.py.
4. Ngoài phạm vi đợt này: ghép party theo mạng, hangar đi bộ, bang hội, xếp hạng, sự kiện mùa, boss nhiều máy chủ.
Alpha 0.3.0 integration 6a9ccea. HUD key swap, reset, both seats, gamepad and touch regression PASS.

Alpha 0.3.0 • ai/codex • 6a9ccea gộp d7dda19 gồm 67cc9fd. b9362f3 sửa phím HUD.
Đạt 18 bộ Luau, Lune trước và sau dựng cảnh, 28 script, kiểm tra 10 trận. Xem reports/tests.txt.
StudioMCP chưa thấy phiên Studio. Chưa chạy Studio 0.3.0. Mở build/TitanSync.rbxlx, kiểm tra đổi Q/E, Nghiền, Dual và mất ghế trên các bản QA mới. Không dùng kết quả Studio 0.2.0 thay thế. Giữ persist và Trade tắt.
Alpha 0.3.0 a8aa276 Studio MCP BossQA Solo PASS (reports/studio030.txt). Dual and Drop pending.
Alpha 0.3.0 DualQA local server and two Studio clients PASS Left + Right. Synthetic hold and release target 2, heat 39.7.
Drop run 1: pair 2 PASS Right removed. Pair 1 Right did not log HELD before cooldown. No CUT, inconclusive.
DropWarmQA: allow 12s client warmup, keep gameplay window intact, bound cooling checks relative to deadline. QA scripts compile.
Alpha 0.3.0 Studio PASS Dual and DropWarmQA (4 local clients, automated G, Kick each seat in separate pairs, survivors Solo 39.7). See reports/studio030.txt. Real network loss and reconnect pending.
Alpha 0.4.0 QA 1: Studio MCP Edit DropWarmQA, Battle.step p95 microseconds, seed 1, two pilots per bot chassis. Pump tie and Rail majority. 6 wins. Not rendering FPS. See reports/perf040.txt.
QA 2: tools/economy.py uses mission/tier caps. Uniform 8 modes x 3 tiers x bonus 0..5 synthetic only. NumPy 2.2.6 in ../qa040-deps. 216 rows, rewards040 and full build PASS.
QA 3: Gemini M1 cfc5e83, Lune rejoin now replaces Player instance, injects stale command, obsolete epoch and delayed leave. Full build PASS.
QA 4: Harbor votes, endings, economy, full build PASS. Studio MCP Edit ephemeral modules from integrated source, 6/6 bot wins. reports/perf040-integrated.txt.
QA 5: Gemini M2 4161ddb + convoy outcome VI/EN instead of cart distance after Hit. HUD and build PASS.

## Claude • Alpha 0.4.0 • Cảng Đêm phía máy chủ
- Nền 8cceb9f. bdac2e8: lựa chọn cứu đoàn xe giây 45, trụ neo đúng 75 cho mọi khung (Striker từng nhận 103). a82b97f: bài thử bỏ phiếu, Rail, thưởng, thua, tái đấu, mất ghế.
- tools/build.py đạt; harbor040, pacing, stories, squad, combat, boss, missions đạt. Mô phỏng, chưa thử Studio.
- Còn dở: Codex thêm harbor040 vào build, build lại place, thử Studio theo danh sách trong reports/CLAUDE_040.md. Gemini hiển thị s.convoy. Hunt + Rail: đã sửa (`14bfdd3`), pháo ray cộng `s.breaks` theo số mảng còn nguyên, không cộng thống kê cá nhân (`tests/harbor040`).

Alpha 0.4.0 • ai/codex • máy chủ Claude a82b97f và HUD Gemini 4161ddb, sửa báo cáo đoàn xe 46eb40f.
Đạt build và 20 bộ Luau, Lune, 10 trận kiểm tra cấp phát. Xem reports/tests.txt. Chạy từ TITAN_CODEX với kit trong PATH, ../kit/python.exe -X utf8 tools/build.py.
MCP Edit đo riêng Battle.step bằng bot trên module tạm 1/2/4 máy, mỗi tuyến một seed. Xem reports/perf040-integrated.txt. Không phải FPS hay QA nhiều client.
Cần xem git log HEAD..ai/gemini trước khi lấy mốc Port. Thử Play trên bản mới, mạng thật, độ trễ, HUD hai ghế và đo thiết bị. Không dùng kết quả Studio 0.3.0 thay thế. Giữ persist và Trade tắt.
Gemini M3 a8f693b Port integrated. Full build PASS 28 scripts, 10 rounds Lite/Cinema 760/837 parts and 120 connections. Verify visual clarity and FPS in Play.

Alpha 0.4.0 Dock 07: camera 2.8s, chặn cảnh lúc khẩn cấp, bỏ góc Finish trùng và tránh vector tên lửa bằng 0. Build + Lune PASS. Chờ Studio Play.

Dock 07 Blender 5.3 — 90 frames 30fps, ảnh frame 72. Chưa nhập mesh vào Studio. Gemini thử tích hợp, Codex duyệt.
Phân công QA tạm thời trong reports/GEMINI_DELEGATE040.md. Chờ Gemini nhận việc.

## Alpha 0.4.0 • ai/gemini • Trải nghiệm người mới, phím động & độ rõ Cảng Đêm (nền 8cceb9f)
1. Đồng bộ nhánh `ai/gemini` lên Alpha 0.3.0 (`8cceb9f`) bằng `git merge --ff-only 8cceb9f`.
2. Mốc 1 (commit `cfc5e83`): Chỉnh `src/client/HudTutorial.luau` sang đúng ranh giới 0–15 / 15–45 / 45–90s, ưu tiên nguy hiểm (giữ nguyên sửa lỗi `Crush` 0.3.0), đúng vai trò Solo/Left/Right và phím động (`Target`, `Repair`, `Guard`, `Dash`, `Gun`, `Pin`, `Vent`); bổ sung test TDD ranh giới 15/45/90s, 2 ngôn ngữ, 3 thiết bị trong `tests/hud_ui.luau`.
3. Mốc 2 (commit `4161ddb`): Bổ sung `Keybinds.inputLabel`, `formatRoleCard`, `formatReportTip` (chỉ dùng phím tay cầm thực sự có trong `Play.client.luau`), thay toàn bộ nhắc phím cố định trên `Hud.luau`/`HudLocale.luau` (Menu 20 nút, hồi chiêu `SỬA`/`KỸ NĂNG`, `Parry`, `Lộ lõi`, mục tiêu viện binh/pháo ray/mất điện/đoàn xe, nút ngữ cảnh, bỏ phiếu Đợt 3, tổng kết); bổ sung 4 điểm trụ neo `■` trên radar và test đổi phím/reset trong `tests/client_systems.luau`.
4. Mốc 3 (commit `a8f693b`): Nâng độ rõ 4 trụ neo (giữ nguyên tọa độ va chạm server `±62, ±55`), hành lang đường xe sơ tán (`z=90`), cổng thoát (`x=96`) và đoàn xe trong `src/client/Port.luau` bằng hình dạng chữ thập/mũi tên sát sàn (`y≤0.12`, không che vòng báo đòn `y=2.35`), tương phản cao ở cả `Lite`/`blackout` và nhãn 3D `BillboardGui` VI/EN (`AlwaysOnTop=false`).
5. Bằng chứng kiểm thử CLI ngoại tuyến (chưa chạy Studio): `luau-analyze` (0 lỗi), `luau tests/hud_ui.luau` đạt, `luau tests/client_systems.luau` đạt, `../kit/python.exe -X utf8 tools/build.py` đạt toàn bộ (10 KLOC → 338 KB, 28/28 script khớp nguồn, `edit view 777 parts`), `lune run tests/perf_leak` đạt 10 trận Lite/Cinema (`0 runtime Instance.new`, `parts=760/837`, `connections=120`).
6. Phần còn dở & bàn giao Codex: Chưa thử trực quan trên Roblox Studio, màn hình nhỏ thật và tay cầm thật. Hai tệp sinh tự động `build/TitanSync.rbxlx` và `reports/tests.txt` thay đổi sau build nhưng giữ chưa commit theo đúng `GEMINI_040.md`. Xem chi tiết và đề nghị trường dữ liệu đẩy quái khỏi đoàn xe tại `reports/GEMINI_040.md`.

## Alpha 0.4.0 • ai/gemini • Advanced Client (HUD, Locomotion, Boss Visuals, VFX, Harbor & Performance)
1. Mốc A (`f6094db`): Hoàn thiện `Hud.luau`, `HudLocale.luau`, `HudTutorial.luau`, `HudModals.luau` — bổ sung thanh Poise Boss, chỉ thị Khựng (`m.reel`) / Tên lửa Bastion (`m.load`) / Chuỗi 3 đòn (`m.chain`), đồng bộ toàn bộ 7 trạng thái `s.convoy.state` với `Locale.convoyResult` khớp Codex `46eb40f` (không suy diễn `s.pins`), phản hồi `Perfect Dodge`, trạng thái Phòng tập `s.drill`, đánh đổi chuyên môn Hangar và chế độ `High Contrast` cục bộ.
2. Mốc B (`e02bbc4`): Nâng cấp `AnimMath.luau` và `Rig.luau` — song đao Striker (`bladeEchoCurve` trễ `0.14s`, hủy khi đỡ), sức nặng đòn kết chuỗi 3, phản ứng khựng & cạn pin, `lodTierHysteresis` (±12 studs); phía Quái/Boss bổ sung gầm chuyển pha Leviathan 1.4s, giơ hai tay + lõi `exposed`/`struck` cho `Crush`, trượt đà Razorback (`e.skidUntil`), nhảy né (`e.hopUntil`), đèn `e.unblockable` và lắc đầu Poise cao.
3. Mốc C (`99804a6`): Nâng cấp `Effects.luau` (bể hạt ưu tiên 2 tầng không để bụi trang trí ghi đè hiệu ứng chiến đấu, thêm VFX/phụ đề Perfect Dodge, Boss Roar, Crush, Razorback skid, sự kiện đoàn xe), `Port.luau` (`ColorCorrectionEffect` tắt trên Lite, 4 đèn khẩn cấp sàn khi `blackout`, đổi màu mép ngập `X=±70`, màu vòng báo `unblockable`/`Crush`), và sửa tối thiểu `Play.client.luau` (`safeDt`, `lodCache` hysteresis, xóa `repeatAction` chống kẹt giữ nút đánh).
4. Mốc D (`a55abfc`) & Tự rà soát Giai đoạn 14 (`0339e41`): Bổ sung test đối xứng 100% VI↔EN, 7 trạng thái đoàn xe, 11 độ phân giải không chồng lấn (`tests/hud_ui.luau`), test biên `NaN`/`±inf`/`dt` lớn & LOD hysteresis (`tests/anim_fx.luau`), stress test 30 lượt tái đấu kèm 6 lượt Dual→Solo (`tests/perf_stress30.luau`); phát hiện và sửa 5 lỗi (chồng lấn `vote`/`emergency`, `clamp(+inf)` & `lodTier(NaN)`, kẹt `roarUntil` khi tua Replay, ghi đè độ mờ gốc khi chưa bật `High Contrast`, và dọn `lodCache` khi rời trận).
5. Bằng chứng mô phỏng CLI ngoại tuyến (CHƯA chạy Roblox Studio): `luau-analyze` (0 lỗi), `hud_ui`/`anim_fx`/`client_systems` PASS, `../kit/python.exe -X utf8 tools/build.py` PASS (`10 KLOC → 362 KB`, `28/28` script khớp nguồn, `edit view 777 parts`), `lune run tests/perf_leak` PASS (10 lượt, `0 runtime Instance.new`, `parts=764/841`, `connections=121`), `lune run tests/perf_stress30` PASS (30 lượt / 3.600f chiến đấu, `0 runtime Instance.new`, `parts=764/841`, `connections=121`, `wall=4.31s`).
6. Phần còn dở & bước tiếp theo: Chưa nghiệm thu trực quan và chưa đo FPS thực tế (60 PC / 30 Mobile) trên Roblox Studio; khi Codex gộp với `ai/codex` (`ea6d8cf`), lưu ý giữ camera `Intro` Bến 07 mới của Codex trong `Play.client.luau` và chỉ đổi tham số `dt` thành `safeDt`. Xem đầy đủ tại `reports/GEMINI_040_ADVANCED.md`, `reports/GEMINI_040_PERFORMANCE.md`, và `reports/GEMINI_040_STUDIO_CHECKLIST.md`.

## Alpha 0.4.0 QA • qa/gemini040 (`../TITAN_QA040`, nền `579ba2d`)
1. Tích hợp thử lần lượt Claude `14bfdd3` (`c515797`) và Gemini `11e446e` (`36b0a4a`), giải quyết thủ công 5 xung đột (giữ camera Dock 07 + chặn cinematic khẩn cấp + guard tên lửa `ea6d8cf`, giữ `safeDt`/`lodCache`, `Locale.convoyResult` và toàn bộ client mới).
2. Mốc `6092361`: Tinh chỉnh camera mở Dock 07 (thấy rõ chân & bệ nhả khóa), hòa mềm `FirstBreak`/`Finish`, giảm roll buồng lái `±0.008 rad`, tăng nhẹ ánh sáng sàn Cảng Đêm, và **sửa lỗi động học `AnimMath.strikeCurveInto`** (hông xoay trước vai ở Pha 2, khớp mốc chạm server `m.when`); bổ sung test TDD trong `tests/anim_fx.luau` và `tests/client_systems.luau`.
3. Mốc `5618cc3`: Dựng biến thể robot + nhà chứa Dock 07 + Armature 23 khớp + 4 piston `STRETCH_TO` + hoạt ảnh 3 giây có trọng lượng bằng Blender 5.3 (`tools/dock07_qa040.py`, `art/Dock07_QA040.blend`), kiểm định mesh `0` lỗi (`14.840` tris mech, `5.244` tris bay), xuất cục bộ `.glb`/`.fbx` và render ảnh trước/sau + `dock07_qa040_3s.mp4`.
4. Kiểm thử CLI đạt 100% (`luau-analyze`, `tools/build.py` `28/28` script + `harbor040` + `rewards040` + `check` + `perf_leak`, và `lune run tests/perf_stress30` 30 lượt `0 runtime Instance.new`, `parts=764/841`, `conn=121`). Chưa thử Roblox Studio / MCP. Xem bàn giao duyệt cuối tại `reports/GEMINI_QA040.md` và `reports/CODEX_REVIEW_040.md`.

QA d153531 integrated on ai/codex. New Claude commits reviewed separately.

QA d153531 + Claude 123aa00. Sửa hướng vung tay và chân LOD, build PASS, 24 trận random + 30 lượt stress PASS. Stride040 là thử nghiệm IK 4 bước trên rig cũ, còn nhiễu. Đối chiếu gaitSample khi gộp 8c3354a.

## Alpha 0.5.0 → 0.6.0 • World Rebuild V2 (`TITAN_WORLD050`, nhánh `feature/world050`)
1. **Nghiên cứu 90 góc ảnh thật & Thư viện 38 Texture PBR `512×512`** (`art/world_rebuild_v2/references/REF_{Shanghai,NewYork,HaLong}.md`, `textures/v2_*.png`).
2. **Thượng Hải Rebuild V2 (`84.6/100 [BLENDER V2]` / `62.7/100 [ROBLOX FALLBACK V2]`):** `Shanghai_Rebuild_V2.blend` (Shanghai Tower xoắn 120° vỏ kép, Oriental Pearl 3 cầu hồng-tím, SWFC vát hình thang, Jin Mao 11 tầng, 28 cao ốc cửa sổ ngẫu nhiên, Bến Thượng Hải + mái vòm đồng HSBC, 2 cần cẩu giàn trên ray, tàu hàng, sàn bê tông ướt phản chiếu sông Hoàng Phố, mây bão & Mist Pass), 6 ảnh Cycles, `Shanghai_Before_After.png`, `Shanghai_Blender_Roblox.png`, `Shanghai_Gameplay_V2.mp4`, 4 hero LOD0/LOD1/COL.
3. **Vịnh Hạ Long Rebuild V2 (`83.4/100 [BLENDER V2]` / `57.7/100 [ROBLOX FALLBACK V2]`):** `HaLong_Rebuild_V2.blend` (32 đảo đá vôi karst điêu khắc hữu cơ có chân khoét sóng + đỉnh vòm phủ thảm rừng rậm, Hòn Trống Mái tách khe mỏ, làng chài nổi Cửa Vạn, 5 thuyền buồm gỗ, mặt nước xanh ngọc sóng gợn, sóng & vây Leviathan hữu cơ, sương bình minh 3 lớp), 6 ảnh Cycles, `HaLong_Before_After.png`, `HaLong_Blender_Roblox.png`, `HaLong_Gameplay_V2.mp4`, 3 hero LOD0/LOD1/COL.
4. **New York Rebuild V2 (`88.5/100 [BLENDER V2]` / `59.9/100 [ROBLOX FALLBACK V2]`):** `NewYork_Rebuild_V2.blend` (One WTC 8 mặt tam giác vát, Cầu Brooklyn 2 vòm nhọn Gothic + 4 cáp treo parabol, 34 tòa nhà Lower Manhattan 5 phong cách, cầu thang thoát hiểm sắt zic-zac, tháp nước gỗ NYC, HVAC, Subway xanh lá, nhựa đường ướt phản chiếu, taxi vàng/xe buýt MTA/FDNY/cứu thương), 6 ảnh Cycles, `NewYork_Before_After.png`, `NewYork_Blender_Roblox.png`, `NewYork_Gameplay_V2.mp4`, 4 hero LOD0/LOD1/COL.
5. **Thư viện chung & Nâng cấp Roblox QA V2:** `Environment_Asset_Library_V2.blend` (11/11 asset ≤ 6,684 tris đạt chuẩn ≤ 10k Roblox, kèm LOD1 -58% & COL 12 tris), nâng cấp `WorldKit`/`WorldShanghai`/`WorldHaLong`/`WorldNewYork` (`Atmosphere`, `BloomEffect`, `ColorCorrectionEffect`, `SunRaysEffect`, cửa sổ đa ô ngẫu nhiên, đảo hữu cơ cầu/trụ) và xuất 4 place QA V2 (`build/QA_Shanghai_V2.rbxlx`, `build/QA_HaLong_V2.rbxlx`, `build/QA_NewYork_V2.rbxlx`, `build/TitanSync_WorldLab_V2.rbxlx`).
6. **Kiểm thử CLI ngoại tuyến (CHƯA chạy Roblox Studio live / chưa đo FPS Studio):** `tools/build.py` PASS (51 nguồn nhúng, `perf_leak` `0 runtime Instance.new`), `luau tests/world050.luau` PASS, `lune run tests/world_matrix050` PASS (`1,908 PASS / 252 FILTERED / 0 FAIL / runtimeNew=0`).
7. **Phần còn dở & bước tiếp theo:** Chờ người dùng cho phép upload 11 `.glb` + 38 PBR `SurfaceAppearance` lên Roblox Cloud để đưa chất lượng thực tế trong Roblox Studio lên ngang chuẩn Blender V2 (`≥ 8.0/10`), đo MicroProfiler PC 60 FPS / Mobile 30 FPS trong Studio, kéo chân móng Đông Cầu Brooklyn từ `Z=-1` xuống `Z=-6`. Xem đủ 6 báo cáo tại `art/world_rebuild_v2/reports/`.

## Alpha 0.5.0 • Industrial Hangar & Maintenance V3.0 — SHATTERDOCK 07 (`TITAN_WORLD050`, nhánh `feature/world050`)
1. **Tham chiếu thị giác & 12 PBR công nghiệp (`c902c38`):** Trích xuất 169 frame chuẩn tỷ lệ từ 4 video nguồn A/B/C/D + 4 contact sheet + 6 bảng tham chiếu (`art/hangar_v3/references/REF_01..06_*.png`), nghiên cứu 10 nhóm công trình ngoài đời (`reports/HANGAR_V3_REFERENCES.md`), và dựng 12 bộ vật liệu PBR `512×512` (`50` map `m01..m12`) kèm bảng kiểm chứng 3 ánh sáng (`MaterialLibrary_V3_3Lights.png`).
2. **Shatterdock 07 & HERO SHOT 01 (`86/100 [BLENDER RENDER V3]` / `62/100 [ROBLOX NATIVE FALLBACK V3]`):** Dựng cảnh đầy đủ 12 khu chức năng A–L tại `art/hangar_v3/blender/Shatterdock07_V3.blend` (nhập read-only TS01 `H=27.0` đã loại bỏ `Icosphere` thừa và chuẩn hóa theo `evaluated_depsgraph_get()`, 6 tầng sàn lưới + cầu thang zic-zac + lan can vàng tróc sơn, 4 tay hàn 6-DOF KUKA, 240 tia lửa rơi + 44 tia nảy sàn, 2 cầu trục dầm đôi treo giáp vai, 16 kỹ sư PPE `1.08u`, phòng điều khiển kính nghiêng, cổng thép 32w×34h). Đã hoàn tất 4 ảnh + 2×2 showcase (`HeroShot01_2x2_Showcase.png`), 10/10 cảnh bắt buộc (`SCENE_01..10`, đã sửa góc thông thoáng `SCENE_06` & `SCENE_08`), video hoạt ảnh cố định góc máy `art/hangar_v3/videos/WeldingCycle_V3.mp4` (`48 frames @ 24fps`), tấm so sánh trung thực `HeroShot01_Blender_vs_Roblox.png`, và bộ `HangarV3_ModularKit.blend` (6 bộ asset có đủ `LOD0`/`LOD1` [-55%..-58%]/`COL` [12 tris] + Round-Trip GLB PASS 100%).
3. **10 Module Luau Hangar V3 độc lập & Place QA (`build/QA_Hangar_V3.rbxlx`):** Triển khai `IndustrialLighting`, `WeldingFX`, `IndustrialArm`, `RepairCrane`, `ServicePlatform`, `PowerConnector`, `HangarDoor`, `MaintenanceWorkers`, `HangarEnvironment` (khớp 100% 7 hàm & 16 sự kiện `MAINTENANCE_CONTRACT050.md` + Mục 16 API), và `MaintenanceBridge` (đủ 6 clip mô phỏng + `DeploymentEnvironment` khớp 100% `DEPLOYMENT_CONTRACT050.md`). Xuất `build/QA_Hangar_V3.rbxlx` (`258 Parts`, `10 modules`, `333 KB`, `0` file Claude/Codex bị sửa).
4. **Bằng chứng kiểm thử mô phỏng (CHƯA chạy Roblox Studio Live / chưa đo FPS Studio):**
   - `..\kit\python.exe -X utf8 tools/build.py`: **PASS** (`Compiled 18 KLOC`, `61 embedded sources`, toàn bộ Combat/Boss/Dual/Solo/Reactor/HUD/AnimFX/`perf_leak` PASS).
   - `..\kit\luau.exe tests/world050.luau`: **PASS** (3 bản đồ, 27 marker, LOS Thượng Hải/New York/Hạ Long).
   - `lune run tests/hangar_v3`: **11/11 PASS (0 FAIL)** (`30× Repair`, `30× Startup`, `30× Gate`, `30× Skip`, Mech Swap 4 con, Dual Drop + Disconnect, `Cinema/Balanced/Lite`, `runtimeAlloc=0`, `leaked=0`).
   - `lune run tests/world_matrix050`: **PASS** (`Matrix 2160: PASS=1908 FILTERED_DESIGN=252 FAIL=0 runtimeNew=0`).
5. **Phần còn dở & bước tiếp theo:** Chờ Codex mở `build/QA_Hangar_V3.rbxlx` kiểm thử trực tiếp trong Roblox Studio, nối thử `HangarEnvironment.luau` với `MechMaintenance.luau` của Claude, đo FPS thực tế bằng Studio MicroProfiler trên Intel UHD (`Cinema/Balanced/Lite`), và phê duyệt upload 6 bộ MeshPart + 12 PBR `SurfaceAppearance` lên Asset Manager (tách riêng 1 tầng catwalk `<5.5k tris` và 1 kỹ sư đơn `~1.5k tris` khi upload). Xem đủ 6 báo cáo tại `reports/HANGAR_V3_{PROGRESS,REFERENCES,QUALITY,PERFORMANCE,CODEX_HANDOFF,NEXT_SESSION}.md`.

## Alpha 0.5.0 → 0.6.0 • Living High-Density Cities & Large-Scale Destruction (M01–M32, `TITAN_WORLD050`, nhánh `feature/world050`)
1. **Nghiên cứu tham chiếu thực tế (`3ff7fda`, M01–M05):** Tổng hợp tài liệu địa lý/kiến trúc/giao thông/phá hủy ngoài đời + trích xuất 18 khung hình từ 3 video gameplay gốc (`references/world050/GameplayScale_ContactSheet.png` và 5 bảng `references/world050/{shanghai,newyork,halong,destruction,traffic}/REFERENCES.md`).
2. **Thư viện 27 PBR Đô Thị & 3 Thành Phố Mật Độ Cao Blender 5.3 (M06–M14, M30):**
   - `art/world050_cities/textures/` (27 map `512×512`: kính rèm đô thị, ban công dân cư, gạch NYC, nhựa đường ướt, vụn bê tông cốt thép, đá vôi karst).
   - **Thượng Hải (`Shanghai_DenseCity.blend` — `84/100 [BLENDER]` / `58/100 [ROBLOX FALLBACK]`):** 718 công trình biểu kiến 3 lớp + 4 công trình Lục Gia Chủy + cầu vượt 2 tầng Diên An + 108 xe giờ cao điểm + **5 trạng thái phá hủy `STATE 0..4`** có khung thép H-beam & sàn bê tông nội bộ (`ShanghaiTower_State0..4_LOD0.glb/.fbx` + `LOD1.glb` đều `1.784–2.796 tris ≤ 10k`), 10 ảnh Cycles (`SH_01..10`), tấm so sánh trung thực `Shanghai_Living_Blender_vs_Roblox.png`, bảng 2×2 `ThreeCities_LivingDestruction_2x2.png` và video flythrough `reports/world050/videos/Shanghai_LivingDestruction.mp4` (`48 frames @ 24fps`).
   - **New York (`NewYork_DenseCity.blend` — `82/100 [BLENDER]`):** 593 công trình Lower Manhattan (xen kẽ chung cư gạch có cầu thang thoát hiểm sắt + tháp nước gỗ với tháp kính, One WTC, cầu Brooklyn, lối Subway), 58 xe taxi vàng/MTA/FDNY/NYPD, hơi nước mặt đường mềm mịn (`NY_01..06`), xuất `NYC_Brick_State0/2/4_LOD0.glb/.fbx`.
   - **Vịnh Hạ Long (`HaLong_DenseBay.blend` — `80/100 [BLENDER]`):** 111 đảo đá vôi karst điêu khắc hữu cơ + Hòn Trống Mái + sạt lở đá, đô thị Bãi Cháy 192 công trình + Cảng tàu khách, làng chài nổi Cửa Vạn 22 nhà, 56 tàu thuyền có vệt sóng, sóng dịch chuyển nước xanh ngọc quanh robot (`HL_01..06`), xuất `HaLong_HeroKarst_LOD0.glb`.
3. **8 Module Luau Độc Lập, Hợp Đồng Tích Hợp & Place QA (M15–M29):**
   - `src/client/{DestructionConfig,TrafficGraph,VehiclePool,TrafficController,FireSmokeController,EnvironmentalFX,WaterDisplacement,WorldDestructionSystem}.luau` (`0` cấp phát runtime, 3 mức `Lite`/`Balanced`/`Cinema` + Dynamic Quality Scaling, đồng bộ 2 client & Late-Join Snapshot không spam CFrame từng mảnh vỡ, `0` file Claude/Codex bị sửa).
   - Hợp đồng tích hợp `reports/WORLD_MECH_CONTRACT050.md` và Place QA độc lập `build/QA_Shanghai_LivingDestruction.rbxlx` (`515 visibleParts`, `6 lights`, `108` xe pooled, `3` tòa sụp, `8` module nhúng).
4. **Bằng chứng kiểm thử CLI ngoại tuyến (CHƯA chạy Roblox Studio Live / chưa đo FPS Studio):**
   - `..\kit\python.exe -X utf8 tools/build.py`: **PASS** (`21 KLOC → 681 KB`, `69` nguồn nhúng, `edit view 1144 parts`, `perf_leak`: `0 runtime Instance.new`, `parts=1142/1219`, `connections=121`).
   - `..\kit\luau.exe tests/world050.luau`: **PASS**.
   - `lune run tests/hangar_v3`: **11/11 PASS (0 FAIL)**.
   - `lune run tests/world050_destruction_stress`: **10/10 PASS (0 FAIL)** phủ đủ 15 kịch bản Giai đoạn 13 (`runtimeAllocDelta=0`, `leakedAfterDestroy=0`, `ghostColliders=0`, 30× tái đấu, 2-client & Late-Join parity 100%, Hạ Long karst `fires=0`).
   - `lune run tests/world_matrix050`: **PASS** (`1908 PASS / 252 FILTERED / 0 FAIL`).
5. **Phần còn dở & bước tiếp theo:** Chờ Codex mở `build/QA_Shanghai_LivingDestruction.rbxlx` trong Roblox Studio thật để đo FPS / FrameTime / MicroProfiler trên Intel UHD (`Lite`/`Balanced`/`Cinema`), chụp ảnh Play Mode live đối chiếu với `Shanghai_Living_RobloxFallback.png`, phê duyệt upload 9 gói `.glb` + 27 PBR `SurfaceAppearance` lên Roblox Asset Manager, và nối thật sự kiện `WorldDestructionSystem` với `Battle.luau` / `Rig.luau` theo `reports/WORLD_MECH_CONTRACT050.md`. Xem đủ 5 báo cáo tại `reports/WORLD050_{PROGRESS,DESTRUCTION,PERFORMANCE,VISUAL_REVIEW,CODEX_HANDOFF}.md`.
6. **Bàn giao toàn diện cho Claude:** Đã hoàn tất hồ sơ độc lập tại `reports/GEMINI_TO_CLAUDE_HANDOFF.md` (liệt kê đầy đủ đường dẫn tuyệt đối, 17 `.blend`, 115 PBR, toàn bộ `.glb`/`.fbx`, 20 commit, 201 file untracked, bảng test CLI vs Pending Studio, 8 hạn chế còn mở và hướng dẫn rebuild từ đầu). Đóng băng chỉnh sửa phía Gemini trên `TITAN_WORLD050` (`feature/world050`) để tránh xung đột với Claude.

## Alpha 0.6.0 • Hollywood Environment & Dynamic Destruction (`TITAN_WORLD060`, nhánh `feature/gemini-world060`, nền `6fd6ddb`)
1. **Kiểm kê & Tích hợp AssetLab060 lên 4 Bản Đồ (`G00–G03`):**
   - Khởi tạo worktree độc lập `TITAN_WORLD060` (`feature/gemini-world060`), tuyệt đối không chạm các worktree/nhánh của Claude và Codex.
   - Tích hợp trực tiếp tài sản 3D đa khối từ `TITAN_ASSETLAB060` (`a8a5b05`) vào 4 cảnh Blender đầy đủ: `art/world060/blender/{Shanghai,NewYork,HaLong,ContainerPort}_World060.blend` + tinh chỉnh hình ảnh Pass 2 (`tools/w060_polish_4maps.py`), xuất 28 góc render (`7` góc/map), 4 Contact Sheets và 6 tấm hero (`01_Shanghai_BeforeAfter.png`, `02_NewYork_BeforeAfter.png`, `03_HaLong_BeforeAfter.png`, `ContainerPort_BeforeAfter.png`, `04_StreetDetail.png`, `05_TrafficAndCrowd.png`) [BLENDER RENDER].
2. **7 Module Luau World060 Độc Lập (`G04–G21`):**
   - `src/client/LocalizedDestruction060.luau`: Phá hủy theo ô mặt dựng `0..6`, lịch sử tích lũy, đồ thị chịu lực hướng sự kiện, cảnh báo sập `1.35s`, chặn cascade (`MAX_CASCADE_DEPTH=2`), `0` ghost colliders, bể marker cố định `0` runtime `Instance.new`.
   - `src/client/StreetProps060.luau`: Phản ứng riêng cho 7 loại vật thể đường phố (`StreetLamp`, `TrafficLight`, `StreetSign`, `BarrierFence`, `Tree`, `FireHydrant` phun `12s`, `Transformer` sập điện khu vực).
   - `src/client/VehicleCrush060.luau`: Biến dạng xe 5 trạng thái (`0..4`), cháy chọn lọc, 6 chế độ va chạm, tự vòng tránh đống đổ nát.
   - `src/client/SurfaceDamage060.luau`: Dấu chân / nứt chạy / hố đáp / rãnh trượt trên 8 chất liệu mặt đường (bể cố định).
   - `src/client/CivilianDirector060.luau`: Sơ tán dân cư, hầm trú ẩn, trường nguy hiểm, cứu hộ (`Lite 32 / Balanced 90 / Cinema 180`, `rubblePenetrations=0`, tập trung sơ tán an toàn).
   - `src/client/HollywoodVFX060.luau`: VFX 8 nhóm × 6 pha, gió môi trường, lưới điện khu vực tắt dần + đèn đỏ dự phòng, 11 preset thời tiết/đại dương (mưa dập lửa, sóng ven biển), 18 nhóm âm thanh không gian có độ trễ tốc độ âm thanh.
   - `src/client/WorldCombatAdapter060.luau`: Hợp đồng 19 sự kiện & 14 trường trừu tượng (`reports/WORLD_COMBAT_CONTRACT060.md`), `MockEventEmitter`, spatial grid `40×40`, adaptive quality scaling và đồng bộ snapshot nén 2-client / Late-Join.
3. **2 File Roblox XML QA & 16 Video Phá Hủy G24 (`G22`, `G24`):**
   - Xuất `build/TitanSync_World060_QA.rbxlx` (`283.9 KB` XML, 180 Parts, 4 phân khu, 7 module) và `build/TitanSync_DestructionLab060.rbxlx` (`151.9 KB` XML, Studio-Only Interactive Debug UI + Live Telemetry).
   - Xuất 16 video minh họa phá hủy & đô thị sống tại `renders/world060/videos/06_StreetLightCollision.mp4 .. 21_FullCityDestructionShowcase.mp4` [BLENDER RENDER].
4. **Bằng chứng kiểm thử CLI ngoại tuyến (CHƯA chạy Roblox Studio Live / chưa đo FPS Studio):**
   - `lune run tests/world060_destruction_t01_t30`: **30/30 PASS (0 FAIL)** (`reports/world060_t01_t30_results.json`), `T24: 20 damaged buildings = 3.191ms/step`, `T28: 30x rematch runtimeAllocDelta=0`, `T30: combatNewInstances=0, leaked=0`.
   - `lune run tests/world050_destruction_stress`: **10/10 PASS (0 FAIL)** (`runtimeAlloc=0, leaked=0`).
   - `..\kit\python.exe -X utf8 tools/build.py`: **EXIT 0** (`24 KLOC → 763 KB`, `76` nguồn nhúng, toàn bộ bộ test cốt lõi + `perf_leak` PASS).
5. **Bàn giao đủ 11 báo cáo G26:** Xem tại `reports/{WORLD060_PROGRESS,ASSETLAB_INTEGRATION060,DESTRUCTION060,TRAFFIC060,CIVILIAN060,ENVIRONMENT_VFX060,WORLD_PERFORMANCE060,WORLD_COMBAT_CONTRACT060,GEMINI_TO_CLAUDE060,GEMINI_TO_CODEX060,NEXT_SESSION060}.md`.
6. **Phần còn dở & bước tiếp theo:** Chờ Codex / Chủ dự án mở 2 file `.rbxlx` mới trong Roblox Studio để đo FPS thực tế trên Intel UHD Graphics, duyệt upload mesh `.glb` + PBR từ `TITAN_ASSETLAB060` lên Roblox Cloud, và nối sự kiện chiến đấu thật từ nhánh Claude theo `WORLD_COMBAT_CONTRACT060.md`.

## Alpha 0.7.0 • Ha Long Bay Environment & Ocean Overhaul (`TITAN_HALONG_OCEAN`, nhánh `feature/gemini-halong-ocean`, nền `f0df43a`)
1. **Nghiên cứu thực tế & Contact Sheet (`I`, commit `8fcc14c`):** Lập chỉ mục 50 ảnh mở Wikimedia Commons Hạ Long (`references/halong_ocean/REF_HALONG_BAY_SHEET_01.png`, `HALONG_RESEARCH.md`) + phân tích vật lý 11 từ khóa (địa chất karst, rãnh triều, hang biển, làng chài Cửa Vạn, du thuyền, rotor downwash NWE, splash crown & Worthington jet, sóng mũi chữ V Kelvin, bọt khí dưới nước).
2. **Thư viện 12 Biến thể Đảo Đá Vôi Blender 5.3 + PBR + LOD0/LOD1 (`II`, `IX`, `XI`):**
   - `art/halong_overhaul/blender/HaLong_KarstLibrary12.blend` (12 đảo karst bất đối xứng có rãnh khoét sóng triều thật, vòm xuyên núi Hang Luồn, cửa hang biển, Hòn Trống Mái, đảo nấm, cụm đá ngầm, dãy hậu cảnh + tán rừng nhiệt đới răng cưa nhiều tầng) và 24 file `.glb` LOD0/LOD1 + 10 map PBR `512×512`.
   - `art/halong_overhaul/blender/HaLong_BayOverhaul_Master.blend` với đại dương Gerstner đa tầng phân màu theo độ sâu đáy biển, làng chài Cửa Vạn + lồng nuôi cá + 3 du thuyền + thuyền gỗ/kayak/phao/chim biển + 6 preset ánh sáng (`Dawn`, `ClearDay`, `Sunset`, `Overcast`, `Thunderstorm`, `Night`, chống sương trắng đục) + 12 góc nghiệm thu & ảnh Trước/Sau (`renders/halong_overhaul/HaLong_12Shots_VerificationSheet.png`, `HaLong_6LightingPresets_Sheet.png`, `BeforeAfter_01/02/06`).
3. **6 Module Luau Hạ Long & Place Roblox XML QA (`III–X`):**
   - `src/client/{HaLongBathymetry,HaLongOceanEngine,HaLongDropFXBridge,HaLongLivingBay,HaLongLighting070,HaLongBayOverhaul070}.luau` — độ sâu chuẩn hóa theo chiều cao robot `27u` (`11.0% / 32.5% / 49.4% / 84.0%`), hợp đồng 8 pha thả trực thăng chống gọi trùng (`AI_SHARED/NEXT_STEPS.md`), phá hủy tàu/nhà bè/cầu phao/vách đá phân cấp không tự nổ, 6 preset ánh sáng, pooling cố định `0` runtime `Instance.new`, culling & ngủ vật thể ở xa.
   - `build/TitanSync_HaLongOverhaul_QA.rbxlx` (`387.0 KB` XML, `273` Parts, 12 đảo đa khối + làng chài + du thuyền + 6 module + HUD QA Studio chọn 6 ánh sáng, `Lite/Balanced/Cinema`, 8 pha thả trực thăng, 7 bookmark camera và đo FPS thật).
4. **Bằng chứng kiểm thử CLI ngoại tuyến (CHƯA chạy Roblox Studio Play Mode do phiên Studio PID 32660 đang bận):**
   - `lune run tests/halong_ocean_overhaul`: **18/18 PASS (0 FAIL)** (`reports/halong_overhaul_tests.json`, `combatAlloc=0`, `leaked=0`, `stepMs=3.117ms`).
   - `lune run tests/world060_destruction_t01_t30`: **30/30 PASS (0 FAIL)**.
   - `..\kit\python.exe -X utf8 tools/build.py`: **EXIT 0** (`26 KLOC → 808 KB`, `82` nguồn nhúng, toàn bộ bộ test hồi quy + `perf_leak` PASS).
5. **Báo cáo đầy đủ:** Xem [`reports/GEMINI_HALONG_OCEAN.md`](reports/GEMINI_HALONG_OCEAN.md).

## Alpha 0.7.0 • Overnight Full-Throttle M1–M5 (`TITAN_HALONG_OCEAN`, nhánh `feature/gemini-halong-ocean`, 30/12/2026)
1. **Mốc 1 (`7532bd3` — Hạ Long 9/10):** Sửa mái nhà bè Cửa Vạn (không còn giao chéo), thêm lốp chống va/dây neo/đèn bến & lan can gỗ/ống khói đôi/cột mái che du thuyền trong `HaLong_BayOverhaul_Master.blend`; xuất đủ `48` GLB (`LOD0/LOD1/LOD2` + `COL` 18 tris, `allValid=True`, `art/halong_overhaul/karst_lod_validation.json`); xuất clip `HaLong_Bay_CinemaFlythrough.mp4` (24f, kiểm định sạch `f01/f12/f24`); nâng `build/TitanSync_HaLongOverhaul_QA.rbxlx` (`437 KB` XML, 315 parts, phao nhấp nháy, 16 chim biển bay thực, 12 bookmark camera).
2. **Mốc 2 (`118e640` — Đại tu Thượng Hải & New York 8.5/10):** `art/world070/Shanghai_Overhaul070.blend` (dọn sạch `100/100` khối lơ lửng, thêm bảng neon & vũng nước phản chiếu) và `art/world070/NewYork_Overhaul070.blend` (thêm mặt tiền ấm, hơi nước mịn không che góc máy & mặt đường ướt), kiểm định `read_file` đạt cả 2 tấm Trước/Sau và 8 góc tại `renders/world070/`.
3. **Mốc 3 (`5aec22c` — Place 4 Map & Manifest):** Tạo `src/shared/WorldAssetManifest070.luau` (12 đảo karst, 19 tài sản đô thị, 18 nhóm âm thanh sẵn sàng dán `rbxassetid://...`), xuất `build/TitanSync_AllMaps070_QA.rbxlx` (`325 KB` XML, 129 parts, 14 module, HUD Studio 4 Map/Lighting/Quality/FX/FPS) và bài test `tests/allmaps070_integration.luau` (**PASS** 40 lần chuyển map, `0` leak, `0` runtime alloc).
4. **Mốc 4 (`3a9e46f` — Tối ưu Intel UHD & Kiểm thử biên):** Bổ sung đường fast-path 0 cấp phát bảng (`sampleFast`, `sampleHeightFast`, `sampleWindXYZ`, hoisted `RECOVERY_DRIP_OFFSETS`) và chặn `NaN/±inf/dt` qua 6 module Luau; chạy `[CLI BENCHMARK]` (300f/tier, CPU rảnh) tại `reports/overnight070_benchmark.json`: **Lite** HL p95 `1.000ms` / SH p95 `0.066ms`, **Balanced** HL p95 `1.232ms` / SH p95 `0.139ms`, **Cinema** HL p95 `1.518ms` / SH p95 `0.173ms`; `overnight070_benchmark_edges` **8/8 PASS** (8/8 pha drop + hủy giữa drop, 19/19 sự kiện combat, `runtimeAlloc=0`, `leaked=0`).
5. **Mốc 5 (Stretch S1–S4):** Dựng 4 module phá hủy tiền nứt khung thép H-beam (`S1_PreFractured_Library070.blend`, `8` GLB LOD0 `<3k tris`/LOD1 `~1k tris`, `allValid=True`); đại tu `ContainerPort_Overhaul070.blend` (sàn ướt phản chiếu, 4 trụ đèn cao áp gắn đất, `ContainerPort070_Flythrough.mp4` 24f); hướng dẫn đồng đội `reports/TEAM_PLAYTEST_GUIDE.md`; toàn bộ hồi quy cuối (`halong_ocean_overhaul` 18/18, `world060_destruction_t01_t30` 30/30, `allmaps070_integration` PASS, `overnight070_benchmark_edges` 8/8, `tools/build.py` EXIT 0) đều đạt.
6. **Còn dở & bước tiếp theo:** `[CHỜ ROBLOX STUDIO PLAY]` chưa đo FPS thực tế trong Roblox Studio và chưa upload `.glb`/PBR lên Roblox Cloud (chờ người dùng hoặc đồng đội mở `TitanSync_AllMaps070_QA.rbxlx` theo `reports/TEAM_PLAYTEST_GUIDE.md`, chụp 12 góc Play thật và dán `rbxassetid://...` vào `WorldAssetManifest070.luau`). Xem nhật ký gọn tại `reports/OVERNIGHT_GEMINI_LOG.md`.

## Alpha 0.7.0 • PILOT_LIFT_CITY — Đấu Trường Thật Trong Phố Thượng Hải & New York (`TITAN_HALONG_OCEAN`, nhánh `feature/gemini-halong-ocean`, 30/12/2026, commit cục bộ KHÔNG push)
1. **C1 (`7c6981d` — Đo kích thước, Hợp đồng & Làm mờ vật che client):** Đối chiếu trực tiếp 5 video nguồn trong `Downloads` (`references/city_street_070/VIDEO_SCALE_AUDIT.md`); đo bề ngang thực từ `TITAN_MASTER060/assets_local` (`Striker + TwinBlades = 25.4u`, `Boss 1.38× Otachi = 32.0u/cao 34.43u`, vượt 2 chiều `≥ 57.4u`); tạo `src/shared/CityArenaContract070.luau` (bàn giao tọa độ, collider, mặt đường, 6 điểm đáp thông trời `R ≥ 28u`, đồ thị đường AI `findPath` tránh đống sập & mã công trình cho Claude/`CombatWorld.attach`), cập nhật `src/client/WorldMeta.luau`, và tạo `src/client/CityOcclusion070.luau` làm mờ tạm vật che `LocalTransparencyModifier` riêng client.
2. **C2 (`48e87ad` — Dựng đấu trường thật trong phố):** Nâng cấp `src/client/WorldShanghai.luau` (8 khối cao ốc thương mại thật đặt trong khu chiến đấu `X=±58/±132`, đại lộ `76–80u`, cầu vượt `SH_Overpass_MainSpan` gầm thoáng `38u`, ngõ `Z=-8`, 2 đường vòng `X=±96`, ô tô/cột đèn ở chân tại điểm đáp `(0,47)`, giữ nguyên `World_Shanghai_Dock07`), `src/client/WorldNewYork.luau` (11 khối so le, đại lộ `76–80u`, công viên nhỏ `NY_PocketPark_West`, hẻm Đông `Z=-18`, 2 lối vòng `X=±98`, taxi vàng/bus/đèn ở chân, giữ nguyên `World_NewYork_Manhattan` và giữ Vịnh Hạ Long là vịnh), và `src/client/CitySimulation.luau` (`ApplyForceImpulse` đẩy xe/cong đèn/vỡ kính/sơ tán dân theo đúng hướng lực, `NotifyCollapse`, `ExportState`/`ApplyState` Dual sync).
3. **C3 (`fd52077` — Kiểm thử 5 bước, Benchmark CLI & Place QA):** Tạo `tests/city_street070.luau` (**8/8 PASS** chuỗi đáp → rượt 2 giao lộ → áp tường làm mờ → đẩy vào tầng 3 hỏng cục bộ → sập đủ ngưỡng → vòng qua `WestLoop`/`EastLoop` → Dual sync → reset sạch, `runtimeAlloc=0`, `leaked=0`), `[CLI BENCHMARK]` 300f/run CPU rảnh (`Shanghai Lite p95=0.382ms / Cinema p95=0.709ms`, `NewYork Lite p95=0.436ms / Cinema p95=0.735ms`), hồi quy đủ 7 bộ (`world050`, `city_street070`, `halong_ocean_overhaul` 18/18, `world060` 30/30, `allmaps070` 40/40, `overnight070` 8/8, `tools/build.py` EXIT 0), và xuất `build/TitanSync_CityStreet070_QA.rbxlx` (`302 KB` XML, 14 module, HUD Playtest 5 bước + đo p95).
4. **C4 (Đối chiếu Trước/Sau & Bàn giao Claude/Codex):** Render đối chiếu cùng góc camera Trước (khoét rỗng) vs Sau (đấu trường phố) và chuỗi 4 bước tại `renders/city_street070/{Shanghai,NewYork}_CityArena_{BeforeAfter,4Steps}.png` (`[BLENDER RENDER]`, đã kiểm định `read_file`); viết báo cáo bàn giao chi tiết `reports/GEMINI_PILOT_LIFT_CITY.md`.
5. **Còn dở & bước tiếp theo:** `[CHỜ ROBLOX STUDIO PLAY]` Mở `build/TitanSync_CityStreet070_QA.rbxlx` để chạy Play Mode thật (do Studio PID 32660 đang bận phiên khác), chụp ảnh Play thật & đo p95 thực trên Intel UHD, và chờ Claude ghép `CityArenaContract070` + `CombatWorld.attach` trên `TITAN_MASTER060` (không tự push theo chỉ thị `PILOT_LIFT_CITY.md`).

## Alpha 0.7.0 • Living World, Urban Warfare & Cinematic Destruction (M070-1 → M070-6, `TITAN_HALONG_OCEAN`, nhánh `feature/gemini-halong-ocean`, 30/12/2026, commit cục bộ KHÔNG push)
1. **M070-1 (`86fcd4a` — Tham chiếu, Danh mục 40 nhóm & Công cụ kiểm định):** Tạo 3 bảng tham chiếu thực tế 10 góc (`references/world070/REF_{Shanghai,NewYork,HaLong}_070.md`), `src/shared/StreetAssetCatalog070.luau` (40/40 nhóm đường phố, `maxLOD0 = 3,400 tris`), và `src/shared/WorldTools070.luau` (sinh phố theo seed, kiểm tra chồng lấn, lộ trình Boss 34u, điểm đáp thông trời, rủi ro che camera, bản đồ mật độ 4×4, kiểm tra nhất quán `Lite === Cinema`).
2. **M070-2 (`57bfa3e` — Thời tiết 10 preset, 20 VFX, Adapter 0.7.0 & Đại dương mở rộng):** Tạo `WeatherLighting070.luau` (10 preset `Dawn..CityBlackout`, `minAmbient=100.7`, `maxFog=0.42`, `minContrast=4.3`), `CinematicVFX070.luau` (20 loại phân nhánh theo chất liệu, 0 runtime alloc), `WorldCombatAdapter070.luau` (11 sự kiện PHẦN 10 + 15 trường + cổng `confirmed==true`/dedup/rate-limit `0.22s`, 8 trạng thái công trình 9 vùng, 8 trạng thái xe, 5 vật thể nhỏ, giao thông 3 tầng Near/Mid/Far, 10 hành vi dân thường 0 xuyên tường, Replay/Dual/CombatWorld bridge), mở rộng `HaLongOceanEngine.luau` (`onMechWaterFall`, `onKaijuDive`, `onKaijuEmerge`) & `HaLongDropFXBridge.luau` (`UrbanLanding` vẫn giữ 8 pha hàng hải chuẩn).
3. **M070-3 (`71be467` — Kiến trúc SH/NY & Place MasterQA):** Nâng cấp `WorldShanghai.luau` (cần trục tháp vàng, cầu đi bộ kính gầm `38u`, nhà xe, đèn hàng không đỏ, trạm buýt) và `WorldNewYork.luau` (giàn giáo Local Law 11, biển quảng cáo Midtown, nhà gạch 3 tầng chiều cao, quầy báo, trụ cứu hỏa); xuất `build/TitanSync_World070_MasterQA.rbxlx` (`394.9 KB` XML `<roblox version="4">`, 22 module, 3 map, 10 thời tiết, bãi thử 6 vật liệu, HUD kiểm tra công trình & FPS).
4. **M070-4 (`1eb7f31` — Kiểm thử 15/15, Stress & Benchmark CLI):** `tests/world070_master_suite.luau` **15/15 PASS** (bao gồm stress 6 tòa sập + 60 xe + 120 dân + 20 sóng biển, `runtimeAlloc=0`, `leaked=0`), benchmark CLI 300f/tier (`reports/world070_benchmark.json`: Lite p95 `0.468ms`, Balanced p95 `0.449ms`, Cinema p95 `0.529ms`), sửa lỗi màu `red` đèn báo mái `WorldShanghai.luau` giúp `tools/build.py` **EXIT 0** (90 nguồn, `perf_leak` PASS).
5. **M070-5 (`c8af534` — Blender 5.3 Modular Pack & 3 Bảng 12 Góc Nhìn):** Dựng `art/world070/ModularWorld070_Pack.blend`, xuất 24 GLB (`6` mô-đun × `LOD0/LOD1/LOD2/COL 12 tris`, `0` NaN, `art/world070/world070_asset_audit.json`), render & kiểm định `read_file` toàn bộ `ModularWorld070_Showcase.png` và 3 bảng 12 góc `renders/world070_master/{Shanghai,NewYork,HaLong}_12Shot_Board070.png` (đã polish sửa COL 12 tris, khung cần trục & góc Pre/Post-Destruction không bị che).
6. **M070-6 (11 Báo Cáo & Bàn Giao):** Hoàn tất đủ 11 báo cáo `reports/GEMINI_{WORLD,URBAN,DESTRUCTION,TRAFFIC,CIVILIAN,OCEAN,WEATHER,PERFORMANCE,ASSET,INTEGRATION,HANDOFF}070.md`.
7. **Còn dở & bước tiếp theo:** `[CHỜ ROBLOX STUDIO PLAY]` Mở `build/TitanSync_World070_MasterQA.rbxlx` trong phiên Studio riêng (tránh đụng PID `32660`) để đo FPS/MicroProfiler thực trên Intel UHD, chụp ảnh Play Mode live và chờ phép upload GLB lên Roblox Cloud; KHÔNG tự `git push`.
