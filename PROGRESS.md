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
5. Mốc `23a0549` (Visual Target Update — Roblox Client): Phân tích trực tiếp 3 video tham khảo (`reports/GEMINI_VIDEO_REFERENCE040.md`); xây `src/client/WaterFx.luau` (5 tình huống mặt nước 100% pooled, 0 nước trên nền khô), `src/client/CameraRig.luau` (5 chế độ + Buồng lái 3D khóa roll `±0.008 rad`), nâng cấp `Rig.luau` (đèn pha SpotLight + chùm sáng mưa, đèn hàng hải/lưng/khẩn cấp, `gaitSample` nhấc gót/nghiêng hông/vung tay ngược chân + `decelSpring`), `Port.luau` (mưa 3 lớp, sét xa dịu, mốc quy mô 3 tầng, 3 preset bối cảnh) và `Cinematic.luau` (7-shot Dock 07).
6. Mốc `d8fefd0` (Visual Target Update — Blender 5.3 Hero Mech): Dựng `art/HeroMech_TS01.blend` & `art/Hangar_Dock07_QA040.blend` (28 khớp tách riêng, mặt sau chi tiết tản nhiệt 6 cánh + cáp cao su + ống thủy lực, 6 piston 2 điểm, nắm đấm 5 ngón, bàn chân 3 khối phân đoạn, 10 vật liệu PBR + 5 texture PNG tương thích Roblox `art/textures/`, 4 actions `Idle/Walk/PunchGuard/Launch`, kiểm định `15.044` tris / `0` lỗi scale-pivot-normals-clipping, xuất cục bộ `.glb`/`.fbx`, 11 ảnh đánh giá `art/renders_hero040/` đã tự duyệt và sửa 3 lỗi thẩm mỹ).
7. Kiểm thử CLI đạt 100% (`tools/build.py` `11 KLOC → 390 KB`, `30/30` script, `edit view 830 parts`, `harbor040` + `rewards040` + `hud_ui` + `anim_fx` + `client_systems` + `check` + `perf_leak`, và `lune run tests/perf_stress30` 30 lượt `0 runtime Instance.new`, `parts=863/940`, `conn=121`). Chưa thử Roblox Studio / MCP. Xem đủ 6 báo cáo bàn giao trong `reports/CODEX_REVIEW_040.md`.

QA d153531 integrated on ai/codex. New Claude commits reviewed separately.

QA d153531 + Claude 123aa00. Sửa hướng vung tay và chân LOD, build PASS, 24 trận random + 30 lượt stress PASS. Stride040 là thử nghiệm IK 4 bước trên rig cũ, còn nhiễu. Đối chiếu gaitSample khi gộp 8c3354a.

## Claude • Alpha 0.4.0 • Gameplay nâng cao (M0–M20)
- 729219c, 78641f9, 71aae2e, 123aa00, d8dee98: 13 nhóm lỗi chiến đấu, AI chia mục tiêu, Razorback húc trụ, đòn kết chuỗi, Elimination 660 giây, tối ưu Battle.step.
- Đạt: tools/build.py 101 PASS, harbor040, claude_regression040, claude_combat040, claude_ai040, claude_dual040 (Host thật trên Lune), claude_balance040 96/96, claude_stress040 1000/1000. Gộp khô với ai/codex 2e6c4ae và qa/gemini040 d153531 đạt 115 PASS. Tất cả là mô phỏng, chưa thử Studio.
- Còn dở: thưởng Survival quá nhanh, băng thông khung trận, ngưỡng đóng góp. Cần quyết định trước khi sửa.
- Bước tiếp: Codex đọc reports/CLAUDE_CODEX_REVIEW040.md, Gemini đọc reports/CLAUDE_CLIENT_CONTRACT040.md.

## Claude • RC 0.4.0 (qa/claude-rc040, worktree ../TITAN_RC040)
- Theo dõi từng mục trong reports/CLAUDE_RC040.md.
- Mục 1 xong: gộp 7236a13 và 8c3354a.
- Mục 2 xong: dáng đi khóa chân, chuyển động mượt giữa các gói mạng, đèn, nước, buồng lái, vòng báo đòn. tools/build.py 171 PASS, perf_stress30 đạt. Tất cả là mô phỏng, chưa thử Studio.
- Mục 3 xong: Hero RC 61 bộ phận, loader tùy chọn có fallback, cảnh nhả khóa, video art/renders_rc040/HeroRC_preview.mp4. tools/build.py 179 PASS.
- Mục 4 xong: sửa khựng khi rớt gói ở 250 ms, phiên cũ không còn giữ G, chơi trọn 9 chế độ và Dual qua client thật, so sánh Survival 330/450/600 giây (chưa đổi mặc định). tools/build.py 187 PASS.
- Mục 5 xong: build 187 PASS, claude_dual040, perf_stress30, stress 100 trận và rc_soak040 đủ 9 chế độ đều đạt. Có place RC040QA tự lái cho Studio, đã chạy khô.
- Mục 6 xong: tóm tắt cho Codex ở đầu reports/CLAUDE_RC040.md. Gộp thử với ai/codex 225e0fd không xung đột.
- Còn dở: chưa thử Studio, máy thật và mạng thật. Mesh Hero chưa nhập vì phải tải lên tài khoản.
- Bước tiếp: Codex chạy build/RC040QA.rbxlx trong Studio, xem thời gian khung rồi quyết định gộp. Chủ dự án chọn thời gian Survival.

## Claude • TS01 050 • 29/12/2026
- Nhánh qa/claude-mech050. Đấm khớp lúc trúng, dừng không lùi chân, sửa lỗi mưa chặn client. Build 189 PASS (mô phỏng). Studio Solo: đi, đỡ, đấm chạy được với mesh thật. Chi tiết và việc còn dở: reports/CLAUDE_MECH050.md.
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

## Alpha 0.5.0 • tích hợp Claude + Gemini (`qa/claude-integration050`)
- **Đã xong:** vòng chơi Solo chạy trọn trong Roblox Studio Play, từ sảnh tới sửa chữa và trận kế tiếp. Chi tiết: `reports/MASTER_PROGRESS050.md`, `reports/MASTER_CHECKLIST050.md`.
- **Mô phỏng:** `tools/build.py` đạt toàn bộ, thoát mã 0. Bộ 30 lượt tái đấu (`perf_stress30`) đã vào bản dựng.
- **Studio:** `reports/STUDIO_QA050.md`, số đo ở `reports/PERFORMANCE050.md`.
- **Còn dở:** hai client thật, điện thoại, âm thanh chưa nghe đánh giá, Hạ Long chưa giữ 60 FPS.
- **Bước tiếp theo:** `reports/NEXT_SESSION050.md`.

## Alpha 0.6.0 • Claude • Nhân vật, chiến đấu, điện ảnh (`TITAN_MASTER060`, nhánh `qa/claude-master060`, nền `51e3d01`)
### P1 • Phản ứng trúng đòn (`421ce8d`, `0cdc701`)
- 60 phản ứng theo hướng cho robot, 17 cho Kaiju. Đòn được chọn theo điểm chạm, hướng đẩy, lực và bộ phận do máy chủ gửi (`m.blow`, `e.blow`).
- Mô phỏng: `mech060_react` 2646/2646 trên cả bốn robot, `kaiju060_react` 172/172 và 191/191.
- Studio Play (Gipsy với Leatherback, LITE, HUD hiện 60 FPS): đã xem trúng đòn theo hướng, chống tay, ngã ba hướng, ngồi dậy.
### P2 • Thăng bằng (`3dc0d7f`)
- STABLE, UNSTABLE, STAGGER, KNEEL, FALLING, GROUNDED, RECOVERING tính trên máy chủ, có 5 giây miễn nhiễm sau khi đứng dậy.
- Mô phỏng: `impact060` đạt, 16 bộ cân bằng đạt.
### P3 • Hư hại và mất bộ phận
- Robot mất tối đa một tay mỗi trận. Đòn bên mất tay thành cú húc vai, đỡ bằng một tay lọt nhiều sát thương hơn. Gối gãy thì quỳ 3,4 giây, vẫn đánh được, sau đó đi khập khiễng tới khi sửa. Chân robot KHÔNG đứt rời: đây là lựa chọn thiết kế, chưa làm phần cụt chân.
- Kaiju đứt đuôi, đứt một chi trước. Mất đuôi thì không quật đuôi được nữa, mất chi trước thì chậm và đập yếu hơn.
- Mặt cắt kín hai bên (`tools/mech_cut060.py`), chi đứt rơi, nảy, trượt rồi nằm lại; vết thương nằm đúng điểm chạm, dịch xanh giảm hoặc tắt bằng thuộc tính `Fluid` của người chơi.
- Mô phỏng: `mech060_limbs` đạt trên sáu mẫu, `mech050_damage` 6942/6942, `tools/build.py` thoát mã 0.
- Studio Play: đã xem Gipsy mất tay trái và tay phải, gãy gối, húc vai; Leatherback đứt chi trước; Otachi đứt đuôi và cánh tay. Các cảnh này được gọi bằng lệnh QA, chưa thấy trong một trận đánh tự nhiên.
- Hạn chế: Studio hết bộ nhớ EditableMesh nên Otachi chạy LOD2 khi Leatherback còn được nạp. Cánh, sừng, vuốt chưa tách riêng.
### P4 • Vật lộn hai chiều, vũ khí dí sát, đòn kết liễu (máy chủ `73f94bc`, phần nhìn thấy ở commit này)
- Kaiju giữ robot theo ba kiểu: kẹp vai, cắn tay, đuôi quấn eo. Người chơi thoát bằng cách đấm trái, phải luân phiên; bấm đúng nhịp thì lật ngược thế; pháo bắn dí sát được khi tay pháo còn rảnh; chậm quá thì bị ném. Mỗi lần giữ cách nhau ít nhất 17 giây.
- Robot giữ Kaiju: chụp chi trước, khóa hàm, ghì vai, rồi vật qua hông.
- 10 kiểu kết liễu, máy chủ chọn theo tình huống có thật (tường, nước, quái đang ngã, còn một tay, hai phi công). Bàn tay, hàm và đuôi bám đúng vào thân đối phương bằng IK hai phía.
- Mô phỏng: `clinch060` 9/9, `mech060_clinch` đạt trên bốn robot, `mech060_react` 2646/2646, `tools/build.py` thoát mã 0.
- Studio Play (Gipsy, LITE, gọi bằng lệnh QA): đã xem kẹp vai, ném, vùng thoát, cắn tay, đuôi quấn, khóa hàm, vật qua hông, pháo dí sát, kết liễu plasma và kết liễu một tay. Chưa xem trong Studio: lật ngược thế, sáu kiểu kết liễu còn lại, ba robot kia.
### P5 • Kaiju đổi chiến thuật (`73f94bc`)
- Mất đuôi hoặc chi thì đổi đòn, bị thương nặng thì rút lui lần hai hoặc phản đòn, bị đánh dồn vào một điểm thì che, hụt nhiều thì đánh nhử. Mọi quyết định chỉ dựa trên những gì đã xảy ra, không đọc phím người chơi.
- Mô phỏng: `ai060` 4/4. Người chơi tầm trung thắng 335/336 trận, trước đây 336/336. Người mới ở Hard khoảng 52 %, trước đây khoảng 57 %. Bot kiểm thử được dạy thêm cách trả lời khi bị giữ.
### P6 • Phi công và buồng lái
- Phi công mới dựng hoàn toàn trong Blender (`tools/pilot_*060.py`, `art/pilot060/`): tỉ lệ người lớn, tay năm ngón, giáp nhiều lớp, mũ kính phản chiếu, bốn màu áo. Bản Hero 64 000, Gameplay 18 000, LOD1 7 000, LOD2 2 200 tam giác, 41 khớp.
- Buồng lái nhiều lớp (`CockpitSet`): khung thân, cửa kính, bàn sáu đèn trạng thái, bệ có giảm chấn, càng đỡ lưng, vòng khóa tay kiểu cần nối, bàn đạp, ống, hơi nước, tia lửa. Hai phi công đánh theo vai: người bên ra đòn đi trước 0,07 giây, người kia kéo cần lò khi bắn pháo.
- Góc nhìn buồng lái trong trận (`CockpitLive`, phím V tới chế độ Cockpit, tắt trong LITE): phi công làm theo đòn của máy, đi bộ đúng nhịp chân, ngả theo thân máy, giật khi trúng đòn, mất đồng bộ khi Sync tụt. Khi quái áp sát, ống kính lùi lại để nó không chui qua kính.
- Thiếu bộ nhớ ảnh trong Studio thì dùng ảnh nhỏ trước, giữ nguyên hình khối, rồi mới hạ LOD.
- Nhãn phiên bản ở sảnh đổi thành ALPHA 0.6.0.
- Mô phỏng: `pilot060` 2667119/2667119, `cockpit060` 103908/103908 (phần gắn vào cánh tay được phép tới 6,5 độ cách tâm nhìn, phần cố định 13 độ), `finale050` 95064/95064, `tools/build.py` thoát mã 0. Lần dựng đầu báo lỗi `rc_hero040` vì camera lùi áp dụng cho cả robot dự phòng; đã sửa, không đổi bài thử.
- Studio Play (Gipsy với Leatherback, một người): đã xem cảnh vào buồng lái trong luồng thật và góc nhìn buồng lái khi đấm, bắn, đi, đỡ; HUD hiện khoảng 60 FPS. Chưa xem: hai phi công trong trận thật, ba màu áo kia trong game, cảnh mất đồng bộ.
- Hạn chế: bản dựng trong Git không kèm dữ liệu phi công (`assets_local/`), khi thiếu thì hiện hình người bằng khối. `Pilot060.blend` 17 MB chỉ lưu trên máy.
### P7 • Hangar V5 và công nhân
- Khoang mới quanh robot: hai tháp bảy tầng sàn có cánh lật ôm sát từng máy (`HangarGantry` đo từ hình thật), cẩu trục, bốn sàn treo, hai tay máy hàn, kho phụ tùng, xe nâng, thang máy, dây và ống (`HangarDress`, `HangarSet`).
- Công nhân có hình thật (`tools/worker060.py`, ba dáng, một dải màu cho mỗi nghề), 9 nghề, dụng cụ chạm đúng bề mặt kim loại và đi theo khi kim loại nhúc nhích. Đếm trong Studio: 16 người ở Lite, 63 người ở Cinema.
- Tạo mesh lần lượt từng cái một (`MeshTurn`), ảnh phụ của Gipsy thu nhỏ và khắc lại đinh tán vào ảnh màu, công nhân được trả bộ nhớ khi rời khoang; nhờ vậy phi công mới hiện được cả trong cảnh vào buồng lái lẫn trong trận.
- Mô phỏng: `crew060` 1394043/1394043, `hangar060` đạt trên bốn robot (480263, 314656, 371354, 324602 phép kiểm).
### P8 • Nhả khóa cơ khí
- Người rút hết trong 3,7 giây, cánh sàn gập, cáp bật ra và võng có quán tính, tháp tách ở giây 7, tấm che, kẹp, chốt rơi thật: có trọng lượng, nảy, trượt, xoay, kêu và tung bụi khi chạm sàn. Tối đa 36 mảnh cùng lúc ở Cinema. Bản Rút gọn và Bỏ qua vẫn còn.
- Khởi động riêng từng máy (Full, Short, Emergency) giữ từ 0.5.0.
- Studio Play (Gipsy): 60 FPS trên máy này ở cả Lite và Cinema trong khoang; đã xem thả khóa, vào buồng lái, khởi động, bước ra, bản Rút gọn, trở về bằng xe trượt và 36 giây sửa. Ba máy còn lại mới kiểm bằng mô phỏng.
### P9 • Nước quanh cơ thể
- `BodyWater`: sóng mũi, vệt chân, bọt, tia, cột nước khi ngã, bong bóng khi chìm. Nước chảy khỏi thân theo thứ tự vai, ngực, tay, hông, bàn tay (khô sau 2,1 / 4,7 / 4,1 / 7,7 / 8,2 giây). Dùng chung cho robot và Kaiju, tối đa ba thân, Lite giảm hạt. Phát sự kiện `WaterEntry`, `WaterExit` cho phần thế giới của Gemini.
- Mô phỏng: `water060` 66153/66153. `tools/build.py` thoát mã 0 (9 phút 19 giây, chạy trong bản sao đúng bằng nội dung commit này).
- Studio Play (bản đồ Hạ Long, Gipsy với Leatherback): đã xem đi, lướt, ngã xuống biển, đứng dậy và nước chảy khỏi thân. Bản hạt dày đầu tiên đo 30 đến 37 FPS trong lúc quay màn hình. Bản đã giảm hạt đo trên máy này, Cinema: 60 FPS khi đứng và đi, 48 FPS lúc ngã và mất tay (đang có một bản dựng khác chạy cùng lúc).
### P10 • Trở về và sửa chữa theo đúng hư hại
- Máy mất tay thì về khoang thiếu tay, vai còn tóe lửa. Máy chủ gộp cả cánh tay thành một việc đứng đầu (`Work = "Limb"`). Cẩu lấy tay mới từ kho, đưa qua đầu máy, hạ cạnh vai, trượt vào ổ; hai thợ hàn quanh khớp, nhả móc, cuối cùng thử nắm đúng tay vừa thay.
- Lõi lò hỏng nặng thì được rút ra theo trục, cẩu lên, đưa lõi khác vào (Gipsy và Hunter có khớp Turbine; Striker, Atlas xả hơi và hàn như cũ). Vũ khí mở đúng loại: kiếm đốt bung từng đốt, mô-đun plasma mở nòng. Lúc về cổng có đèn rọi.
- Bấm hoàn tất ngay lúc nào máy cũng nguyên vẹn. Không đổi thời gian tối đa (45 giây) và không tốn gì.
- Mô phỏng: `repair060` đạt trên bốn robot; tay mới không chạm thân hay sàn treo, không nhảy khi nhả móc. `tools/build.py` thoát mã 0 (bản sao đúng nội dung commit này).
- Studio Play (Gipsy, Cinema, hư hại gọi bằng lệnh QA): đã xem trọn cảnh lắp tay trái, rút lõi, cẩu tấm ngực, bung kiếm, mở nòng plasma. Chưa xem: tay phải và ba robot còn lại.
- Chân gãy gối vẫn sửa bằng việc `Leg`, chân không bao giờ đứt rời.

### P11 • Hợp đồng sự kiện với thế giới của Gemini
- `src/client/CombatWorld.luau`: 20 loại sự kiện, luôn đủ 15 trường. Đòn máy chủ xác nhận (`confirmed = true`) có mã giống nhau ở mọi máy; bước chân, bọt nước, mảnh rơi là chi tiết riêng từng máy. `World.attach(adapter)` dịch sang đúng 14 trường của Gemini và tắt phần nhà cũ để không vỡ hai lần.
- Hợp đồng: `reports/COMBAT_WORLD_CONTRACT060.md`. Chưa nối bộ của Gemini vào bản chơi vì thế giới 0.6.0 còn ở nhánh khác.
- Mô phỏng: `world060` đạt 5524/5524; chạy cùng bộ `WorldCombatAdapter060` thật ở `f0df43a` thì 275 trên 275 sự kiện được nhận.
- Studio Play: sự kiện có chảy trong trận thật (bước chân, ngã, đấm, đuôi, nước, mảnh rơi), bảng đếm nằm ở thuộc tính `WorldQA.Told` khi thử trong Studio.
- Lỗi tự gây rồi sửa: nâng ngưỡng tiếng rơi làm đuôi Otachi rơi không tiếng, `mech060_limbs` bắt được. Nay lần chạm đất đầu luôn được báo, các lần nảy sau mới cần đủ mạnh.

### P12 • Bài đấu tổ hợp, xem Play, phim, FPS
- `tests/arena060.luau`: 1.296 trận mô phỏng, mỗi trận 22 giây theo luật máy chủ. Tổ hợp 4 robot × 3 Kaiju × 6 tình trạng (lành, mất tay trái, mất tay phải, gãy gối, Kaiju mất đuôi, mất chi) × Solo/Dual × 3 bản đồ × 3 chuyện (đánh, mất kết nối khi giữ G, bị ghì). Đạt, khoảng 21 giây chạy.
- Kiểm cả hai phía: số hợp lệ, trong sân, không bị khóa quá 6 giây, không ai ra đòn bằng phần đã mất, mọi dòng đòn đọc được, có chuyển động, và thế giới nhận được. Người ở lại luôn cứu được lò khi bạn rời trận (432 lần).
- Studio Play với Striker: đánh, ngã, đứng dậy, bị ghì, mất tay phải, hai kiểu kết liễu đều chạy. Leatherback rơi về LOD2 vì Striker dùng bốn tấm ảnh.
- Trụ neo còn đứng nay là vật cản cho robot và Kaiju (`tests/pylon060.luau`); trước đây đi xuyên qua. Bảng cân bằng 8 nhiệm vụ Solo và Dual vẫn 6/6.
- Khi đổi loài Kaiju, thân hình khối không còn lộ ra lúc mẫu thật đang dựng: con mới trồi lên trong bụi rồi gầm. Nếu nó sắp ra đòn mà mẫu chưa xong thì vẫn hiện thân khối, để không ai bị đánh bởi thứ vô hình. Đã xem trong Studio Play.
- Thêm hai đèn đi theo Kaiju khi nó đứng xa robot; trước đây ban đêm nó đen kịt. Đã xem trong Studio Play.
- Studio Play, gọi bằng lệnh QA: Atlas với Otachi (chuỗi ba đòn, ngã, đứng dậy, bị ghì, đảo thế, bắn dí, kết liễu trên không, dưới đất, dưới nước); Hunter với Leatherback. Bốn robot đều đã ra trận.
- `tools/build.py` thoát mã 0 trong bản sao đúng nội dung này.
- Máy ảnh tránh tường (`src/client/CameraClear.luau`, `tests/camera060.luau` 41.108 phép kiểm đạt). Trước đó lưng dựa nhà kho thì màn hình đen khoảng 15 giây. Ống kính lướt sang vai kia hoặc lên cao; hết chỗ thì khối nhà của bản đồ mờ đi trên màn hình người đó, ống kính luôn cách robot ít nhất 23 studs. Đã xem sáu chỗ quanh và trong nhà kho ở Studio Play.
- Lỗi do chính phần này gây ra, bài cũ bắt được, đã sửa và giữ nguyên bài cũ: `rc_motion040` (thân máy giật 8,98 trên giới hạn 0,5; nay 0,14–0,32, trễ 150 ms là 0,96 trên giới hạn 1) và `rc_client040` (máy ảnh hơi nghiêng khi bật giảm chuyển động; nay thăng bằng tuyệt đối).
- Otachi áp sát thì hình đứng lùi để hàm chạm giáp, không xuyên qua (`AnimMath.standOff`); khoảng cách ở máy chủ không đổi.
- Vòng báo ở Hạ Long nâng lên trên đỉnh sóng (`WorldHaLong.luau`, tệp thuộc phạm vi Gemini, đã ghi trong bàn giao).
- 17 phim trong `build/films060/`, quay ở Studio Play, đã mở xem từng phim. Phim 05 dùng kịch bản thử, không phải hai người thật.
- FPS đo trong Studio, Cinema, một máy khách: khoang 60, Cảng Đêm 60, Hạ Long 60 và thấp nhất 57 khi ngã xuống biển.
- Nhiệm vụ 01, 03, 07 chọn từ hangar không dùng F3 ra đúng Thượng Hải, Hạ Long, Hạ Long. Đấu lại từ bảng báo cáo chạy đúng.
- Cảnh sửa đã xem trong Studio với cả bốn robot: tay mới bằng cẩu, lõi lò, tấm ngực, làm mát, thử máy.
- `tools/build.py` thoát mã 0 trong bản sao đúng nội dung này.

### P13 • Bàn giao
- `reports/CLAUDE_MASTER060.md`, `CLAUDE_CINEMATIC060.md`, `CLAUDE_OCEAN060.md`, `CODEX_HANDOFF060.md`, `NEXT_SESSION060.md`.
- Chưa làm hoặc chưa thử: Dual hai máy khách thật, `DualPilot` hai người, trận dài không lệnh QA, điện thoại, cảnh thả máy 12–15 giây, mẫu hư riêng theo từng mức.
- Bước tiếp theo: `reports/NEXT_SESSION060.md` mục 1.

## Alpha 0.7.0 • Claude

### 070-P1 • Bệ chân phi công
- Mỗi chân một bệ riêng: gót, mũi, khớp tròn, càng kép, thanh truyền, piston, dây mềm, hố máy bên dưới. Dựng bằng Blender (`tools/footrig060.py`), chạy bằng `src/client/FootRig.luau` theo bàn chân thật của phi công.
- Mô phỏng: `footrig060` 676056/676056, `pilot060` 2667119/2667119, `cockpit060` 117508/117508, `finale050` 95064/95064. `tools/build.py` thoát mã 0 (8 phút 39 giây, bản sao đúng nội dung này).
- Studio Play: đã xem bệ chạy đúng nhịp với robot đang đi. Chi tiết: `reports/CLAUDE_070_PILOT.md`.

### 070-P2 • Cửa trời và trực thăng
- Robot đứng nguyên trong kho, mái hai cánh mở, sáu trực thăng hạ cáp, cáp nhận tải rồi kẹp mới nhả, nhấc thẳng đứng, vượt mái mới bay ngang.
- Mô phỏng: `hangar060` đạt trên bốn robot, `hangar050` 7927/7927, `mech050 drop` 307/307. `tools/build.py` thoát mã 0 (cùng lần chạy trên).
- Studio Play: nhiệm vụ 03 từ hangar không F3 đã xem trọn, nhiệm vụ 01 đã xem trước khi thêm ánh sáng bù. Chưa xem bản rút gọn, bỏ qua giữa lúc nhấc, đấu lại, nhiệm vụ 07. Chi tiết: `reports/CLAUDE_070_DEPLOYMENT.md`.
- Bước tiếp: phần 10 và 11, vật lộn hai chiều và va chạm công trình do máy chủ quyết định.

### 070-P3 • Vật lộn hai chiều và va chạm công trình
- Robot và Kaiju ôm, nhấc, quật hông, quật qua vai, húc ép vào nhà. Hướng lấy từ phím đi lúc bấm F. Lực tính từ khối lượng, tay, thế trụ, đầu gối, pin, nhiệt. Thiếu lực thì đẩy lùi hoặc cả hai cùng ngã. Kaiju ném robot theo cùng luật bay.
- Máy chủ quét thể tích giữa hai bước, lấy điểm chạm đầu tiên, tính theo vận tốc pháp tuyến. Tường nứt, vỡ thành hốc, sập khi đủ công. `Pull` không còn tự gây hỏng nhà.
- Mô phỏng: `clash070` 1.859.068/1.859.068, `throw070` đạt trên bốn robot, `clashcity070` 1.676/1.676 và 1.738/1.738 với adapter thật của Gemini (chỉ đọc), `citylife050` 4.640/4.640, `arena060` 5.273.702/5.273.702. `tools/build.py` thoát mã 0 trên bản chép của đúng mã này.
- `arena060` trượt ở lần chạy đầu vì đòi mọi đòn đều có tên trong hợp đồng 0.6.0. `GrappleStart` cố ý không có. Đã sửa bài kiểm theo luật mới, ghi rõ trong commit.
- **Chưa thử trong Studio:** Studio báo "The version of Roblox Studio is out of date", phải đóng hết cửa sổ rồi cập nhật. Commit c40f4f3 ghi nhầm là cần đăng nhập lại. Chưa xem hốc tường, độ cao nhấc, hướng bay, xem lại, tái đấu.
- Chưa có: đạn và cú đấm chưa bị nhà chặn; Dual hai máy thật; thế giới của Gemini chưa nối (cách nối ở `reports/CLAUDE_070_COMBAT.md`).
- Bước tiếp: phần 4, khuôn mặt phi công và bảng trạng thái trong buồng lái; quay phần 7, 10, 11 khi Studio mở được.

### 070-P4 • Phi công, buồng lái và kho bên cạnh
- Phi công có khuôn mặt thật (9.912 tam giác, bốn kiểu mặt, tóc, mí, mắt, hàm cử động), kính mũ trong suốt có vệt sáng phản chiếu. Phòng máy yếu hoặc hết chỗ mesh thì giữ kính tối như cũ.
- Buồng lái có bảng trạng thái 14 bộ phận và ba đồng hồ kim lấy từ dữ liệu hư hại thật, sáng lên khi bắn, phi công ghì khi máy ngã và ngồi lại khi đứng dậy.
- Hangar có khoang bên cạnh sau cửa chớp: một robot khác đang tháo giáp để hàn. Chỉ nạp khi hangar yên và không ở mức LITE. Phần 6 (khởi động riêng từng robot) đã đủ từ 0.6.0, không sửa.
- Mô phỏng: `cockpit060` 128.412/128.412, `pilot060` 3.481.487/3.481.487, `footrig060` 712.856/712.856, `finale050` 95.064/95.064, `face070` 46.317/46.317, `next070` 1.960/1.960, `crew060` 1.394.043/1.394.043. `tools/build.py` thoát mã 0, 233 dòng PASS.
- `finale050` trượt ở lần đầu vì buồng lái có 559 phần, giới hạn 520. Đã bớt đèn, dây và vạch đồng hồ trong cảnh phim, không sửa bài kiểm.
- **Chưa thử trong Studio** (Studio đòi cập nhật). Ảnh khuôn mặt đã xem là ảnh Blender. Chưa đo bộ nhớ mesh của khoang bên cạnh trong máy thật.
- Bước tiếp: phần 8 và 9, đòn đánh theo tình huống, trượt chân, cản nước.

### 070-P5 • Bước đi nặng, đòn đánh theo tình huống
- Máy chủ chọn thế đánh theo tình huống thật (`m.form`): quái nằm thì giẫm, áp sát thì chỏ hoặc gối, vừa đỡ thì phản đòn. Sát thương, tầm và thời gian không đổi.
- Đòn đi đúng tới thân quái đang được vẽ: khoảng hở lúc trúng từ 5 đến 9 stud xuống phần lớn dưới 1 stud. Đỡ trúng lúc và né hoàn hảo có động tác riêng.
- Trượt chân khi phanh gấp hoặc bị đánh mạnh, đi trong nước chậm và nặng hơn. Sửa ba lỗi cũ: chân giật, hông rơi, cú giẫm đi xuyên thân.
- Mô phỏng: `blow070` 838, 730, 748, 784 và 217 đạt hết, `heavy070` 240/240, `actor070` 3.162/3.162 trên cả bốn robot, `arena060` 5.273.702/5.273.702, `world_matrix050` đạt.
- `tools/build.py` thoát mã 1 ở lần chạy đầu vì `arena060` không biết động tác `Parry` nằm trong `MechMoves`. Đã thêm bảng đó vào bài kiểm. Chạy lại riêng `arena060` và hai bài thế giới chưa kịp chạy trên đúng bản sao đó: đạt.
- **Chưa thử trong Studio.** Bước tới 20 stud chưa xem bằng camera thật.
- Bước tiếp: phần 12 và 13, hư hại thân máy và trí tuệ của quái.

### 070-P6 • Hư hại thân máy, trí tuệ quái và trùm
- Robot có thêm kính nứt, piston gãy lủng lẳng, bàn tay rũ, vũ khí kẹt, hơi nước khi quá nhiệt. Kaiju kéo lê chân khi vỡ giáp chân. Vết thương xoay theo thân.
- Quái chọn đòn theo khoảng cách, chi hỏng, nước và nhà sập, chỉ dùng thứ ai cũng nhìn thấy. Trùm lộ một chỗ khác nhau ở mỗi pha sau đòn lớn (`e.tender`, `e.tenderUntil`).
- Sửa ba lỗi cũ về đường đi: quái đứng yên khi robot tựa tường bên kia nhà, trùm kẹt giữa trụ và nhà, robot bị đẩy vào trong nhà ở mép bản đồ.
- Mô phỏng: `ai070` đạt (360 lần tìm đường), `wound070` 3.756/3.756, `clash070` 1.859.056/1.859.056. `tools/build.py` thoát mã 0 trên bản chép của đúng mã này, 242 dòng PASS, 9 phút 16 giây.
- Cân bằng gần như không đổi: người mới thắng 43 → 42 trên 48 trận, hai mức kia vẫn thắng hết.
- **Chưa thử trong Studio.** Không làm gãy sừng vì mẫu không có sừng tách rời.
- Bước tiếp: phần 14, 15, 16, camera, phòng tập, xem mẫu, báo cáo sau trận, sửa chữa.

### 070-P7 • Camera, phòng tập, xem mẫu, sau trận
- Thêm góc sát vai phải và vai trái (tổng bảy góc, phím V), bốn góc xem lại có dừng hình và thoát ngay.
- Phòng tập có năm bài và ba cấp. Hangar có chế độ xem 360°, xem xuyên giáp (X), diễn từng động tác. Sau trận có trang phân tích và điểm phối hợp, không đổi phần thưởng.
- Cài đặt mới: độ nhạy xoay, rung tay cầm, đổi bên bảng chỉ số. Lưu ở cuối `Record.options`, hồ sơ cũ vẫn đọc được.
- Sửa hai lỗi cũ: robot gãy chân tự đi vào khoang sửa, thợ đứng giữa không trung khi tháp chưa tới.
- Mô phỏng: `camera070`, `train070`, `client070` đạt, `viewer070` 6.645/6.645, `repair060` đạt trên bốn robot. `tools/build.py`: thoát mã 0 sau 12 phút 24 giây, 255 dòng PASS, không phép thử nào hỏng
- **Chưa thử trong Studio.** Rung tay cầm chưa thử với tay cầm thật. Chi tiết: `reports/CLAUDE_070_CAMERA.md`.
- Bước tiếp: phần 18, 19, 20.

### 070-P8 • Kiểm thử cuối, ảnh minh chứng, bàn giao
- `rematch070`: 30 trận đấu lại liên tiếp, mỗi trận bỏ dở ở một chỗ khó, trận sau luôn sạch, số vật thể giữ nguyên 8.278.
- `clash070` thêm gãy gối, đối thủ tựa tường, mép nước, mất phi công lúc đang nhấc.
- `tools/town_run070.luau` và `tools/town_reel070.py` dựng lại cú quật vào nhà bằng Blender từ mã game thật. Đã xem ba thế: quật hông làm thủng tường, quật qua vai, húc ép.
- Dựng phim húc ép mới lộ ra một lỗi thật: hình Kaiju lệch khỏi chỗ máy chủ tới 55 stud và không về lại. `MechActor` đo chiều dài mõm đúng một lần nhưng bằng tư thế của khung hình trước, nên nếu Kaiju vừa được dời chỗ thì số đo dài thêm đúng quãng dời. Giờ đo bằng tư thế của chính khung hình đó. `actor070` có phép thử, hỏng trên mã cũ (vẽ ở 84,6 thay vì 56), đạt trên mã mới. Lỗi chỉ xảy ra khi Kaiju bị dời xa ngay sau khung hình đầu tiên. Trong phim thử là do kịch bản đặt lại chỗ, chưa thấy trong trận thật.
- 23 trên 24 mục ảnh minh chứng: 20 mục có ảnh Studio, 3 mục chỉ có ảnh Blender (14, 15, 21). Thiếu ảnh xem lại. 25 bảng khung có dấu thời gian của 16 video. Tất cả ngoài Git.
- Bàn giao: `reports/CLAUDE_070_TESTS.md`, `reports/CLAUDE_070_HANDOFF.md`.
- **Còn chặn:** Studio đòi cập nhật. Bước tiếp khi Studio mở được: xem lần lượt các dòng "Chưa thử" trong `CLAUDE_070_TESTS.md`, đầu tiên là nhiệm vụ 06 với bốn lệnh `Throw Toss`, `Over Toss`, `Ram Toss`, `Foe Toss`.

### 070-P9 • Kaiju bị quật bay đúng đường của máy chủ
- Lúc bị lật ngửa, Kaiju quay quanh điểm dưới chân nên văng ngược ra sau gần bằng chiều cao thân. Khi bị quật qua vai, nó rơi chậm hơn đường bay của máy chủ 14 stud và đè lên robot. Giờ hai động tác bị ném bay (có `lands`) quay quanh ngực, đổi tâm có làm mượt.
- Đo bằng `tools/town_run070`: quật qua vai lệch lớn nhất 19,3 xuống 8,7 stud, bằng lúc đứng yên. Quật hông 14,7 xuống 12,7. Không khớp nào lún sâu hơn.
- `kaiju060_react` có phép thử mới: ngực văng 20,2 stud trên mã cũ, dưới 7 trên mã mới.
- `tools/build.py` thoát mã 0 sau 10 phút, 255 dòng PASS.
- Còn: lúc đứng dậy sau cú quật, thân vẫn trượt khoảng 10 stud trong 0,05 giây. Lỗi này có từ trước.

### 070-P10 • Robot có quán tính: tăng tốc, phanh, xoay và cắm chân như cỗ máy nặng
- Trước: sau 0,2 giây đã chạy 82% tốc độ, buông cần là gần như đứng ngay, xoay 90 độ trong nửa giây. Đó là nguồn chính của cảm giác nhẹ.
- Giờ `Config.tune.fight`: `gather` 2,2/giây (khoảng một giây để đạt tốc độ), `settle` 3,0/giây (trôi thêm khi buông cần), `swing` 1,6 rad/giây (nửa tốc độ xoay cũ), `footing` 0,3 (lúc vung đòn chỉ còn 30% tốc độ, trước là 61%). Độ lớn tốc độ đổi chậm, hướng đổi nhanh. Quay ngược chiều thì phải dừng trước.
- Hai lỗi cũ lộ ra khi nhịp trận đổi, đã sửa tận gốc: cú đẩy lùi của đòn đánh và cú đánh trúng Kaiju đang trượt không kiểm tra tường. Nếu cùng nhịp đó thân bị ném, bước dọn tường bị bỏ qua, nên thân lún 3,5 đến 7 stud vào nhà. Giờ cả hai dừng ở mặt tường.
- Phép thử: `inertia070` mới, 8/8 (hỏng 3 trên mã cũ). `rc_motion040`, `rc_net040`, `rc_strike050` chờ lâu hơn trước khi đo vì robot cần thời gian đạt tốc độ, ngưỡng giữ nguyên. Độ rung lúc đi ngang 0,34, bản cũ 0,36.
- `tools/build.py` thoát mã 0 sau 9 phút, 255 dòng PASS. Nhịp trận vẫn 10 đến 15 phút, người mới vẫn thắng 24/24.
- Chưa thử trong Studio. Chưa đo cảm giác tay cầm thật.

---

## Nhánh thế giới (Gemini, review/alpha080-world a236d38), nhập ở M1 của bản tích hợp 0.8.0

Mọi kết quả trong phần này là mô phỏng CLI hoặc ảnh Blender, trừ khi ghi rõ Play.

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

## Alpha 0.8.0 • Living World & Dynamic Warfare (`TITAN_LIVINGWORLD080`, nhánh `feature/gemini-livingworld080`, gốc `da63f58`, 30/12/2026, commit cục bộ KHÔNG push)
1. **080-M01 (`0957b2e` — Kiểm kê & Nghiên cứu thị giác):** Tạo worktree độc lập `TITAN_LIVINGWORLD080` (`feature/gemini-livingworld080`), lập bảng kiểm kê thực trạng `reports/GEMINI_080_BASELINE.md`, nghiên cứu 16 chủ đề thiên tai/cứu hộ/mất điện/ngập & 3 thành phố mới (`references/world080/REF_080_{VISUAL_RESEARCH,NEWCITIES}.md`).
2. **080-M02 (`81ea954` — Lõi Thế Giới Thời Gian Thực P1):** `src/shared/WorldDirector080.luau` (8 trạng thái `NORMAL..AFTERMATH`, 13 tín hiệu, seed tái lập & budget theo tầng), `PowerGrid080.luau` (5 trạng thái mất điện lan tỏa + Bệnh viện giữ `EMERGENCY_POWER`, ambient ≥ 86), `UrbanFlood080.luau` (6 trạng thái ngập + API `queryWaterLevel` chỉ đọc cho Claude), `DisasterSystem080.luau` (15 thiên tai có báo trước, hồi phục, bản Lite & giới hạn mù/rung).
3. **080-M03 (`34c08a0` — Lực Lượng Hỗ Trợ, Cứu Hộ, Ocean Gen-2, Hệ Sinh Thái & Aftermath):** `MilitarySupport080.luau` (10 đơn vị hỗ trợ tách biệt trực thăng Claude + rút lui vùng sập + adapter chỉ hiển thị), `RescueEvacuation080.luau` (9 khu cứu hộ, 8 vai NPC, crowd LOD 3 tầng, đổi tuyến khi bị chặn), `OceanGen2_080.luau` (sóng phản xạ bờ, đục vùng cảng, đẩy nước vật lộn & tràn bờ), `Ecosystem080.luau` (Hạ Long & Đô thị), `Aftermath080.luau` (đề xuất sau trận `proposalOnly`, không ghi DataStore).
4. **080-M04 (`eaabc86` — Nội Thất/Ngầm, Phá Hủy Gen-2, 20 Nhiệm Vụ, Âm Thanh 3D, ArtDirection & Adaptive Quality):** `InteriorUnderground080.luau` (4 bộ nội thất lazy-reveal + 9 khu ngầm), `DestructionGen2_080.luau` (nghiêng có điều kiện theo hướng lực + chặn 1-hit sập + budget FX), `DynamicMissions080.luau` (20 nhiệm vụ VI+EN chỉ đề xuất CR), `EnvAudio080.luau` (26 âm 3D, tranh quyền ưu tiên, dưới nước & occlusion), `ArtDirection080.luau` (6 bảng màu chống nhựa/chống chói), `AdaptiveQuality080.luau` (4 tầng `ULTRA_LITE..CINEMA` + thang giảm 7 bước có hysteresis).
5. **080-M05 (`fd0c9c7` — 3 Thành Phố Mới & Place QA 6 Map):** `WorldHeightQuery080.luau` (API độ cao/pháp tuyến dốc San Francisco & chuyển tiếp biển→đồi Hong Kong cho IK Claude), `WorldTokyo080.luau`, `WorldHongKong080.luau`, `WorldSanFrancisco080.luau` (đều giữ tiền tố `World_*`) và Place QA 6 map `build/TitanSync_LivingWorld080_QA.rbxlx` (`441.9 KB`, 34 module, XML `<roblox version="4">`).
6. **080-M06 (`574b200` — Ma Trận 144 Trạng Thái, Stress & CLI Benchmark):** `tests/livingworld080_master_suite.luau` **18/18 PASS** (`144/144` tổ hợp trạng thái, 30× reset, 30× đổi 6 map, `0` runtime alloc, `leaked = 0 (18592/18592)`, `CLI_SIMULATION`: `ULTRA_LITE p95=0.383ms / LITE p95=0.408ms / BALANCED p95=0.380ms / CINEMA p95=0.294ms`), `world070_master_suite` **15/15 PASS**, `tools/build.py` **EXIT 0** (`perf_leak` PASS).
7. **080-M07 (`52c0f66` — Blender 5.3 Asset Pipeline & HTML Catalog):** `MilitarySupport080_Pack.blend` (10 đơn vị) + `InteriorUnderground080_Pack.blend` (5 bộ), xuất **60 GLB** (`LOD0/1/2/COL 12 tris`, `allValidationPass = true` trong `asset_audit_080.json`), 15 thumbnail + 2 ảnh showcase (đã sửa khung toàn cảnh 10/10) + Catalog HTML `art/world080/ASSET_CATALOG_080.html`.
8. **080-M08 & 080-M09 (3 Cảnh Mới, 6 Bảng 20/30 Góc, Video & Đủ 16 Báo Cáo):** Dựng `art/world080/{Tokyo,HongKong,SanFrancisco}_City080.blend`, render & kiểm định trực tiếp `ThreeNewCities_Showcase080.png`, 5 bảng 20 góc (`Shanghai`, `NewYork`, `Tokyo`, `HongKong`, `SanFrancisco` — đã polish 7 góc dốc) + `HaLong_30Shot_Board080.png` (30 góc gồm đủ 10 góc biển) + `LivingWorld080_NewCities_Flythrough.mp4` (`24f @ 24fps` H.264), và hoàn tất đủ **16 báo cáo `reports/GEMINI_080_*.md`**.
9. **Còn dở & bước tiếp theo (`PENDING_STUDIO`):** Chưa mở Play Mode trên Roblox Studio (tránh đụng 2 phiên Studio `21244`/`32660`), chưa đo FPS thực tế Intel UHD và chưa upload GLB lên Roblox Cloud; chờ Codex mở `build/TitanSync_LivingWorld080_QA.rbxlx` nghiệm thu và nối adapter (`WorldDirector080`, `WorldHeightQuery080`, `UrbanFlood080`, `DynamicMissions080`, `Aftermath080`).


## Alpha 0.8.0 • Tích hợp RC1 (`TITAN_CLAUDE_INTEGRATION080`, nhánh `integration/claude080`)
### M1 gộp `review/alpha080-combat` fca8ee2 và `review/alpha080-world` a236d38
- Sáu tệp xung đột giải bằng tay. Khi có engine, nhà cửa là của `CityDress` vì tường trên server (`Blocks`) khớp với nó. Phố rời của Gemini chỉ dựng khi chạy không có engine, nếu dựng cả hai sẽ có tường vô hình. Nước do Terrain, BodyWater và WaterFx vẽ; `HaLongLivingBay080` và `HaLongOcean080` chỉ là số liệu, không vẽ gì.
- Ba bài kiểm của Gemini cần thêm module và kiểu Roblox vào khung giả lập (`city_street070`, `livingworld080_master_suite`, `world080_overhaul_stress`). Không hạ ngưỡng, không bỏ assert.
- `tools/build.py` trong bản sao: exit 0. Hai khung giả lập sửa sau khi bản sao đã chạy được chạy lại riêng, đều đạt. Tất cả là mô phỏng Lune/Luau, chưa phải Studio.
### M2 bản đồ và chuỗi nạp
- Ở menu có nút BẢN ĐỒ. Chủ phòng chọn, máy chủ kiểm và giữ (`Config.maps`, `Host` lệnh `Map`), không đổi được khi đang phóng hoặc đang đánh. Nhiệm vụ mới đặt lại bản đồ mặc định của nó. Hai máy khách Dual đọc cùng `s.map`.
- Trường dữ liệu mới cho Codex và Gemini: `s.map` trong trận và `map` trong sảnh là chuỗi `Shanghai`, `HaLong` hoặc `NewYork`; lệnh `Map` không có tham số. Không đổi hay xóa trường cũ.
- Bản Studio in một dòng khi vào trận: build, bản đồ, nhiệm vụ, mực nước, thân máy thật hay khối, số mesh, thứ thiếu.
- Soak trận trọn qua client thật: 24/24 cặp nhiệm vụ 1–8 với ba bản đồ, exit 0 (mô phỏng).
### M3 Hạ Long
- Biển 13 studs, robot 27, Kaiju ngập ngang hông. `WaterSheet` là lưới sóng 38×38 theo người chơi: thân và chân đẩy nước, ngã và quật tạo gợn. Vẫn một hệ nước, `BodyWater` điều khiển nó. Thuyền và nhà nổi dập dềnh trễ rồi dạt ra.
- 12 đảo mesh của Gemini không vừa ngân sách EditableMesh khi có robot và Kaiju: Razorback từng thành khối hồng. Đảo hiện là terrain. Muốn dùng đảo mesh phải có Asset ID.
### M4 nhịp đòn
- `tests/weight080` đo từ phím tới sát thương cho bốn máy. Phản hồi đầu tiên 0,01–0,03 s, lấy đà 0,23–0,38 s, truyền lực 0,08–0,23 s, nén 0,08 s, về thế 0,72–0,98 s. Đấm hụt không khựng.
- Lỗi đã sửa: cú Jab chạm hình sớm hơn sát thương 0,15 s. Nay lệch không quá 0,035 s ở mọi bước chuỗi.
- Máy chủ cho đòn thường 0,45 s từ phím tới sát thương nên đà 0,35–0,55 s cộng truyền lực 0,14–0,22 s không vừa. Không đổi vì đó là cân bằng trận.
### M5 vật nhau và phá hủy
- Thượng Hải có sáu nhà cứng trong sân (`SH_Lane_*`, `SH_Office_*`, `SH_Bank_NW2`) và bốn hẻm, khớp giữa `Blocks` và `CityDress`. Dải ngập hai bên vì thế hẹp lại: chủ yếu còn từ z 46 trở xuống phía nam.
- Lỗi đã sửa: Kaiju đứng lắc tại chỗ khi trụ neo và tường cùng chắn đường. Có bài thử lại đúng ba vị trí lỗi trong `ai070`.
- `WorldCombatAdapter080` không gắn vào trận. Nó chỉ giữ sổ riêng, không vẽ gì, và nếu gắn sẽ có hai hệ cùng tính một cú va. `clashcity070` cho sự kiện thật chạy qua nó: nhận đúng một lần, không phá nhà khi chưa có xác nhận.
### M6 hangar và thả biển
- Lỗi đã sửa: buồng lái và cảnh khởi động đen trong Studio. Buồng lái đặt cao 420 studs nên engine phải tính lại ánh sáng. Nay nó nằm ngay trên mái.
- Đã xem trong Studio Play: tháo ống, buồng lái, khởi động, trực thăng nhấc thẳng qua mái, thả, chạm nước, vào trận.
- `SupportHangar080` không dựng trong trận: `HangarSet` đã có mái cùng cao độ 58, cần trục, tay máy, chỗ sửa và móc cáp.
### Kiểm M2–M6
- Build đầy đủ trong bản sao: mọi bài đạt trừ `world080_overhaul_stress` 14/15 vì bản sao không có thư mục `art`; trong worktree bài này 15/15. `world050_destruction_stress`, `world_matrix050` và các bài động tới phần M4 chạy riêng sau đó, đều đạt. Đây là mô phỏng.
- Studio Play thật (MCP): Hạ Long và Thượng Hải vào trận, đấm, ghìm; cả đoạn xuất kích; Bỏ qua ở giây 2, 9 và 20 trả đúng camera và HUD.
- Còn thấy: ngay sau khi Bỏ qua, thân máy tối vài giây vì engine tính lại ánh sáng sau khi camera nhảy xa. Mặt phi công có lúc không đủ chỗ mesh khi chọn Hạ Long.
- Tiếp: M7 chạy lại build trọn, M8 đo p50/p95, New York, Dual, tái đấu, M9 báo cáo.

**M7–M9 (30/12/2026)**: build trọn bắt được một lỗi (pylon060 đi vào nhà mới), đã sửa bài thử và chạy lại các bài phía sau, đều đạt. Studio Play thật: Dual cắt trái và cắt phải đạt (máy chủ + 2 client), 10 lần đấu lại không rò, mất tay → chẩn đoán → thay tay đạt, p95 18,4–19,4 ms trên ba bản đồ ở Lite và Cinema. Báo cáo: reports/CLAUDE_INTEGRATION080.md, reports/CODEX_REVIEW080.md. Còn dở: máy đen sau Bỏ qua, phim ném xuống nước, một lượt build liền mạch trên bản cuối. Bước tiếp: 0.9.0 ở TITAN_CLAUDE090.

## Alpha 0.9.0 • Gameplay và kinh tế (`TITAN_CLAUDE090`, nhánh `feature/claude-gameplay090`, từ `1cc98b9`)
- **Chuyển động, vật, camera, AI (P0–P3):** đi rồi mới chạy, bước 0,91–1,15 s, quái nằm và dậy đúng chỗ máy chủ tính, camera vòng quanh máy, Kaiju bậc 2+ phạt cú đấm hụt.
- **Quái khối trong trận (P4):** gốc lỗi là lưới và ảnh Editable dùng chung một ngân sách. Robot nhiều lớp da nay dùng ảnh phụ nhỏ. [ROBLOX STUDIO PLAY] 5/5 robot gặp Leatherback thật; STRIKER và BASTION gặp đủ ba loại quái.
- **Kinh tế (E1–E3, nhận từ DeepSeek):** 19/19 ca R1 bị từ chối; thưởng không mất khi kho lưu im lặng; `Progress.luau` chưa nối; mô phỏng 11.664 trận.
- **Thử bền [ROBLOX STUDIO PLAY]:** 30 đòn, 20 cú vật, 10 tái đấu, 10 lần đổi robot, Dual cắt ghế trái và phải.
- **FPS [ROBLOX STUDIO PLAY]:** p50 khoảng 60 FPS trên ba bản đồ, cả Lite và Cinema.
- **Lỗi do build đầy đủ bắt được, đã sửa:** hông hạ quá thấp làm bàn chân lún một khung hình (`blow070`).
- Hai bài thử đổi cách đo vì máy cố ý nặng hơn, ngưỡng giữ nguyên hoặc theo chỉ thị: `rc_net040`, `mech050_motion skip`.
- Báo cáo: `reports/CLAUDE_*090.md`. Bắt đầu đọc từ `CLAUDE_HANDOFF090.md`.
- **Còn dở:** model riêng cho HALO, ANCHOR và trùm; khối trơn trong khoang; thân máy tối vài giây sau khi bỏ qua phim; phi công có lúc thiếu mặt; chưa thử điện thoại, mạng thật, DataStore thật.
- **Kiểm chứng cuối:** build đầy đủ exit 0 trên `6f8e921`; 5/5 robot đạt lại trong Studio. Chi tiết: `reports/CLAUDE_QA090.md`.
- **Bước tiếp:** Codex gộp nhánh, chọn hướng cho Survival và bậc khó, quyết định nối `Progress`.

## GAME090-P9 và CLAUDE-NIGHT-01 (31/12/2026)
- **P9, bản B `d834ad8`:** hông dẫn ngực và tay, khớp trôi tiếp sau va chạm, trúng bị đẩy ngược, hụt phải ghìm lại. Chạm nhìn thấy trễ hơn máy chủ tối đa 8 ms (bản A 83 ms). Thời điểm trên máy chủ không đổi.
- **Việc đêm:** lệnh QA `Grab` thiếu tên đòn bị từ chối; hết chớp trắng khi nhà kính vỡ; bài thử Dual chờ cả hai client nạp xong.
- [SIMULATION] build đầy đủ exit 0 trên `d834ad8`. [ROBLOX STUDIO PLAY] 30 đòn, 20 cú vật, FPS ba bản đồ, Dual mất ghế trái và phải.
- **Còn dở:** Studio với Striker, Atlas, Hunter, tay hỏng, bấm dồn; nhiều máy thật; điện thoại.
- **Bước tiếp:** Duy Quang chọn A hoặc B, Codex tái kiểm G01–G04. Báo cáo: `AI_SHARED/checkpoints/CLAUDE_GAME090_P9.md`, `CLAUDE_NIGHT_01.md`.
