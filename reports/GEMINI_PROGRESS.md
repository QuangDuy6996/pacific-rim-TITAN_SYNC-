# BÁO CÁO TIẾN ĐỘ GIAI ĐOẠN 1 • TITAN GEMINI (Alpha 0.1.4)

- **Nhánh Git:** `ai/gemini` (worktree `TITAN_GEMINI`)
- **Ngày cập nhật:** 28/12/2026
- **Trạng thái Giai đoạn 1 (UI/UX & HUD):** Hoàn thành triển khai và kiểm thử mô phỏng (CLI/Luau/Lune); chờ kiểm thử trực quan trên Roblox Studio và rà soát tích hợp từ Codex trước khi chuyển sang Giai đoạn 2.

---

## 1. Công việc đã hoàn thành (12/12 hạng mục Giai đoạn 1)

1. **Hangar & Màn hình chính:** Tái cấu trúc bảng điều khiển Sci-Fi công nghiệp (`lobby`, `right`, `communityPanel`, `pilotsPanel`, `bag`), vạch màu đại diện từng khung máy (`C.frames[d.frame].color`), badge `MK • GUN`, thanh tải trọng (Mass gauge), thanh tiến độ Khe Nứt cộng đồng, thẻ trạng thái 6 ô trang bị nổi bật khi đổi cấu hình alt, dải tùy chọn nhanh (`HIỆU ỨNG`, `CỠ HUD`, `Đổi tay Mobile`, `VI/EN`, `LITE/CINEMA`).
2. **Typography, khoảng cách, bố cục, biểu tượng & hoạt ảnh:** Xây dựng hệ thống design token tập trung trong `HudTheme.luau` (kính mờ tối, viền cyan/amber/red, bo góc nhất quán, phân cấp chữ rõ nét). Hoạt ảnh thanh máu/giáp/tài nguyên mượt (ghost trail) chạy theo `dt` trong `hud.step(dt)` không dùng `TweenService` và không tạo `Instance` mới trong vòng lặp.
3. **Thanh HP (VỎ), Energy (PIN), Heat (NHIỆT), Sync:** Nâng cấp 4 thanh gauge có vạch mốc chiến thuật (VỎ 20% Emergency, PIN 30% Pháo, NHIỆT 80% cảnh báo, SYNC 70% mở combo), tự đổi màu theo ngưỡng nguy hiểm, hiển thị rõ tình trạng 3 bộ phận (`TAY / CHÂN / LÒ`) và hồi chiêu `H SỬA / K KỸ NĂNG`.
4. **Radar & Cảnh báo hướng nguy hiểm:** Radar tròn 188×188 với vòng đồng tâm, trục tọa độ, tia quét (tự tắt ở Lite/Giảm hiệu ứng), giới hạn tọa độ trong vành tròn, và mũi tên chỉ hướng nguy hiểm (`threatArrow`) xoay theo góc tương đối tới đòn đánh (`Wind/Dive`), vùng axit (`s.hazard`) hoặc viện binh (`s.add`).
5. **Làm nổi bật Overdrive & Emergency:** Viền buồng lái 4 cạnh (mỏng 5px, không che vùng chiến đấu giữa màn hình) phát sáng theo trạng thái (`Overdrive`, `Critical`, `Lock/Hot`, `Low HP <=20%`, giảm nhịp nháy khi bật Giảm hiệu ứng). Banner trung tâm trên có thanh tiến trình đếm ngược thời gian. Khung Emergency hiển thị thanh đếm ngược cửa sổ 3s, thanh tiến độ giữ 0,5s, nêu rõ lợi ích/hậu quả và nút riêng cho Solo/Left/Right.
6. **Hiển thị rõ vai trò Left, Right và Solo:** Role Badge màu riêng (`SOLO` Cyan, `GHẾ TRÁI` Xanh lam, `GHẾ PHẢI` Hổ phách), trạng thái liên kết (`DUAL ĐỒNG BỘ` / `TIẾP QUẢN SOLO`), và thẻ hướng dẫn phím theo ghế.
7. **Phản hồi chiến đấu:** Bắt sự kiện từ trạng thái server (không sửa server) để hiển thị pop-up phản hồi tức thì cho `PARRY` / `ĐỠ ĐÒN`, `PHÁ GIÁP`, `COMBO` (5 combo), cửa sổ phản công, trạng thái `ĐANG GHÌM`, `LỘ LÕI`, và số sát thương bật gọn (`+XX`) bên thẻ mục tiêu.
8. **Giao diện Kết quả & Replay:** Màn hình kết quả 2 cột chuyên nghiệp (lưới 5 thẻ chiến công Pilot + hộp Đồng lái, hộp Phần thưởng, hộp Phân tích chiến thuật, mở rộng nút `TÁI ĐẤU` cân đối khi đánh Solo). Chế độ Replay có khung letterbox điện ảnh trên/dưới (`● REC ▶ REPLAY 1×`, thông tin Boss/Đợt, thanh tiến trình) và ẩn HUD chiến đấu để không chồng lấn.
9. **Hướng dẫn người mới 90 giây đầu (`HudTutorial.luau`):** Chia 3 chặng (0–18s Xuất kích, 18–48s Đỡ & Phá giáp, 48–90s Trụ neo & Cứu hộ), ưu tiên tình huống thực tế (quái chuẩn bị húc `Wind`, đòn `Shock` không thể đỡ, cửa sổ `counter`, nhiệt cao `>=70`), tự thích nghi nhãn theo PC / Mobile / Gamepad và ghế lái, theo dõi checklist 4 bước, có nút **BỎ QUA ✕**, tự ẩn sau 90 giây, khi Replay hoặc trong phòng tập (`mode == 9`).
10. **Không chồng lấn & bảo vệ vùng chiến đấu:** Đảm bảo khoảng đệm 10–20px giữa mọi panel ở Hangar; giữ trống vùng trung tâm chiến đấu (X: 340..940, Y: 165..520); tách riêng tọa độ `readout` và `tutBox` cho PC vs Mobile (không đè Joystick hay 4 nút cảm ứng ở cả chế độ tay phải và tay trái); tự ẩn banner/feedback khi mở Menu hoặc Bảng tín hiệu.
11. **Tương thích PC, Mobile, Tablet và Gamepad:** Hỗ trợ đổi tay Mobile trái/phải, nhãn nút cảm ứng tiếng Việt/Anh dễ hiểu, thanh gợi ý phím tự đổi theo PC/Gamepad, tự động focus `Gui.SelectedObject` cho Hangar, Kết quả, Menu và Bỏ phiếu Đợt 3.
12. **Tiếng Việt mặc định + chuẩn bị tiếng Anh (`HudLocale.luau`):** Toàn bộ chuỗi UI tách khỏi layout, có nút chuyển nhanh `VI / EN` ngay trên thanh trên cùng.

---

## 2. Tệp đã tạo và chỉnh sửa

- **Tạo mới:**
  - `src/client/HudLocale.luau` — Bộ từ điển song ngữ VI/EN và hàm định dạng chuỗi an toàn.
  - `src/client/HudTheme.luau` — Bảng màu Sci-Fi công nghiệp và hàm dựng component UI chuẩn.
  - `src/client/HudTutorial.luau` — Máy trạng thái hướng dẫn 90 giây đầu theo tình huống & thiết bị.
  - `tests/hud_ui.luau` — Unit test Luau cho `HudLocale` (VI/EN & format string) và `HudTutorial` (90s, thiết bị, tình huống khẩn cấp, bỏ qua).
- **Chỉnh sửa:**
  - `src/client/Hud.luau` — Nâng cấp toàn diện Hangar, HUD chiến đấu, Radar, Emergency/Overdrive, Phản hồi chiến đấu, Báo cáo, Replay và Hướng dẫn 90s.
  - `src/client/Play.client.luau` — Thêm đúng 3 dòng gọi `if hud and hud.step then hud.step(dt) end` trong `update(dt)`.
  - `build/TitanSync.rbxlx` & `reports/tests.txt` — Tạo lại bởi `tools/build.py` (18 script khớp nguồn tuyệt đối).

---

## 3. Kết quả kiểm thử

> **Lưu ý phân biệt môi trường:** Toàn bộ kiểm thử dưới đây chạy bằng **mô phỏng ngoại tuyến (CLI Luau, Rojo, Lune)** trên Windows. **Chưa chạy nghiệm thu trực quan trong Roblox Studio hay trên điện thoại/tay cầm thật.**

| Phép thử | Lệnh chạy | Kết quả |
|---|---|---|
| Phân tích kiểu Luau module mới | `luau-analyze src/client/HudLocale.luau src/client/HudTutorial.luau` | **ĐẠT** (0 lỗi, 0 cảnh báo) |
| Unit test Locale & Tutorial | `luau tests/hud_ui.luau` | **ĐẠT** (`PASS hud_ui`) |
| Biên dịch & phân tích dự án | `../kit/python.exe -X utf8 tools/build.py` (`luau-compile`, `luau-analyze`) | **ĐẠT** (5 KLOC → 179 KB bytecode) |
| Mô phỏng chiến đấu, Squad, Kinh tế, Highlights | `luau tests/sim.luau tests/squad.luau tests/ledger.luau tests/highlights.luau` | **ĐẠT** toàn bộ |
| Đóng gói Rojo & đối chiếu nguồn | `rojo build -o build/TitanSync.rbxlx` | **ĐẠT** (18/18 script trùng khớp 100%) |
| Mô phỏng Client/Server, Dual, Dropout, Touch HUD, Replay | `lune run tests/check` (trước và sau `tools/stage`) | **ĐẠT** cả 2 lượt (`PASS edit view 726 parts`, Win 5 waves, Rematch) |

- **Lỗi đã phát hiện và khắc phục trong phiên:**
  - Phát hiện `invalid option '%P' to 'format'` khi hiển thị banner `Overdrive` / `Critical` do dấu `%` literal trong chuỗi `+15%` / `+25%` chưa escape thành `%%`. Đã sửa ở cả `vi` và `en`, đồng thời bổ sung kiểm tra toàn bộ chuỗi format vào `tests/hud_ui.luau`.
  - Phát hiện thanh letterbox `replayTop` có thể chạm mép trên của `header` khi xem Replay. Đã ẩn HUD chiến đấu (`header`, `readout`, `targetBox`, `chartWrap`) trong lúc phát Replay và hiển thị thông tin Boss/Đợt gọn trên `replayTop`.

---

## 4. Lỗi / hạn chế còn tồn tại

- Chưa mở `build/TitanSync.rbxlx` trong **Roblox Studio** để kiểm tra trực quan độ sắc nét font chữ, khoảng cách thực tế trên màn hình 16:9 / 19.5:9 Mobile / Tablet và thao tác tay cầm thật.
- Các nút tùy chọn cục bộ (`VI/EN`, `HIỆU ỨNG`, `CỠ HUD`, `Bỏ qua hướng dẫn`) hiện lưu theo phiên client, chưa nối lưu hồ sơ bền (thuộc phạm vi Profiles/Server sau này).
- Chưa đo FPS p95 thực tế trên phần cứng i5-12450H / Intel UHD Graphics trong Studio (sẽ thực hiện ở Giai đoạn 3).

---

## 5. Mã commit trên nhánh `ai/gemini`

- `82e4d17` — `Add HudLocale, HudTheme, HudTutorial modules and hud_ui tests`
- `db23677` — `Phase 1: upgrade Sci-Fi Hangar, HUD, Radar, Emergency/Overdrive, Report and Replay`
- *(Commit kế tiếp ngay sau file này ghi nhận tài liệu tiến độ `reports/GEMINI_PROGRESS.md` và `PROGRESS.md`)*

---

## 6. Điểm cần Codex kiểm tra tích hợp

1. **Thay đổi duy nhất trong `src/client/Play.client.luau` (dòng 295–297):**
   ```luau
   if hud and hud.step then
       hud.step(dt)
   end
   ```
   - Không sửa `Port.luau`, không sửa bất kỳ tệp `src/server/*` hay `src/shared/*`, không thay đổi giao thức `RemoteEvent` (`Command` / `Frame`).
2. **Ba module mới trong `src/client/`:** `HudLocale.luau`, `HudTheme.luau`, `HudTutorial.luau` — đã được Rojo đóng gói tự động vào `StarterPlayerScripts.Bridge` (tổng số script nhúng tăng từ 15 lên 18). Nhờ Codex lưu ý nếu có script QA (`tools/dual_studio.py`, `tools/drop_studio.py`) hoặc check kiểm tra cứng số lượng script = 15.
3. **Đề xuất thêm `tests/hud_ui.luau` và `luau-analyze` cho `HudLocale` / `HudTutorial`** vào `tools/build.py` khi Codex hợp nhất (Gemini giữ nguyên `tools/build.py` để tránh xung đột với Codex).
4. **Hạng mục cần kiểm tra trên Studio:** Chạy Play Solo + 2-client Dual trên `build/TitanSync.rbxlx` để xác nhận trực quan Hangar, HUD, Emergency hold 2 ghế, Replay letterbox và chế độ mô phỏng Mobile Emulator.

---

## 7. Công việc tiếp theo (Giai đoạn 2 — ĐÃ HOÀN THÀNH TRIỂN KHAI & KIỂM THỬ MÔ PHỎNG)

# BÁO CÁO TIẾN ĐỘ GIAI ĐOẠN 2 • TITAN GEMINI (Alpha 0.1.4)

- **Nhánh Git:** `ai/gemini` (giữ nguyên toàn bộ các commit Giai đoạn 1: `82e4d17`, `db23677`, `4194502`).
- **Trạng thái:** Hoàn thành cả 4 mốc **2.1, 2.2, 2.3, 2.4** và vượt toàn bộ kiểm thử mô phỏng ngoại tuyến (Luau CLI, Rojo, Lune). **Chưa kiểm thử trực quan và chưa đo FPS thực tế trên Roblox Studio / phần cứng đích.**

---

## 2.1. Hệ thống chuyển động (`AnimMath.luau` + `tests/anim_fx.luau`)
- **Commit:** `5a81f47` — `Phase 2.1: add AnimMath (IK2D, foot lock, spring, 4-phase strike, trauma, LOD) and unit tests`
- **Hoàn thành:**
  - Thư viện toán học chuyển động thuần Luau `src/client/AnimMath.luau` (không phụ thuộc Engine, đạt `luau-analyze` 0 lỗi).
  - Profile khối lượng riêng cho 6 khung máy (từ `Striker` nhẹ `0.80` bước dài, xoay nhanh tới `Bastion` nặng `1.35` bước ngắn, nhún sâu, thân trễ).
  - Giải IK chân 2 đoạn (`solveLeg2D`) kẹp tầm chống `NaN`, đầu gối gập chuẩn về hướng `-Z`.
  - Khóa bàn chân (`updateFootLock`) chống trượt trong pha trụ và tư thế chịu lực (`Guard`, `Pin`, `Gun`, `Burst`, `Pull`).
  - Giảm chấn cơ khí bậc 2 (`springStep`), đường cong chiến đấu 4 pha (`strikeCurve` / `strikeCurveInto`: Lấy đà → Bùng lực → Theo đà → Hồi thế + giật lùi pháo), rung camera theo `Trauma` bị khóa biên độ (`<= 1.15 studs`, `<= 1.26°`) và tự về `0` khi tắt rung, cùng hàm phân bậc `lodTier`.
  - Unit test `tests/anim_fx.luau` kiểm chứng đủ 7 nhóm tính năng.

## 2.2. Nâng cấp Robot & Quái vật (`Rig.luau`)
- **Commit:** `29a52de` — `Phase 2.2: upgrade Rig with pelvis/torso separation, IK terrain raycast, pistons, damage and reactor lights`
- **Hoàn thành:**
  - Tách khớp `pelvis` (hông dẫn chuyển động, chịu lực nhún tiếp đất & xoay trước khi đấm) khỏi `body` (thân trên có độ trễ quán tính theo khối lượng khung máy), `head`, vai (`arm`) và cánh tay (`hand`).
  - Tách khớp `piston-1`/`piston1` trượt cơ khí theo góc gập gối thực tế.
  - IK thích ứng địa hình bằng `workspace:Raycast` (chỉ chạy ở LOD 0 với 1 `RaycastParams` tái sử dụng lọc vào bến cảng; tự fallback an toàn về `y = 0` trong môi trường mô phỏng Lune không có `Raycast`).
  - Hoạt ảnh đồng bộ theo `start`/`when`/`ready` của server cho đầy đủ hành động: đấm trái/phải, bắn pháo (có giật lùi), đỡ khiên, lướt nghiêng thân, ghìm, kéo, bùng lò `Burst`, kết liễu `Finish` và xả nhiệt `Vent`.
  - Phản ứng trực quan khi hư hại bộ phận (`arm < 30` tay sệ + rung nhẹ, `leg < 25` dáng khập khiễng, `chest < 30` đèn ngực chập chờn) và đèn Neon phản ứng theo trạng thái lò (`Overdrive`, `Critical`, `Hot`/`Lock`, `Vent`, `hp <= 0`).
  - Quái vật (`Razorback`, `Venomjaw`, `Leviathan`) hiển thị trực quan giáp vỡ từng bộ phận (`plates[1..3] <= 0`), lõi sáng rực khi `opened > t`, tập tễnh khi `limp > t`, giảm quất đuôi khi `tail > t`, hất tung `air > t` và vặn cột sống theo `hit`.

## 2.3. Hiệu ứng chiến đấu & Trauma Camera (`Effects.luau`, `Hud.luau`, `Play.client.luau`)
- **Commit:** `734bb21` — `Phase 2.3: upgrade Effects with static pooling + BulkMoveTo and capped Trauma camera shake`
- **Hoàn thành:**
  - Viết lại `src/client/Effects.luau` theo kiến trúc **Object Pooling cố định (44 Part tĩnh)** gom vào 1 lệnh `workspace:BulkMoveTo` duy nhất mỗi frame (tự bỏ qua khi rảnh).
  - Đầy đủ hiệu ứng: tia lửa kim loại khi va chạm, tia lửa cyan + sóng Parry khi `m.counter` mở, nổ mảnh giáp + sóng vàng khi `s.breaks` tăng, khói/hơi nước xả nhiệt (`Vent`) và quá nhiệt (`Hot`/`Lock`), lóe đầu nòng Plasma (`muzzle`) và sóng xung kích, bụi sàn khô & nước bắn vùng ngập (`branch == "Rail"`, `|x| > 70`), tia điện/khói hư hại bộ phận, bọt khí axit (`s.hazard`), sóng lặn trồi Leviathan (`Dive`) và nổ tia lửa trụ neo (`s.pins`).
  - Tiết chế độ trong suốt (`Transparency >= 0.48`) và giảm mạnh hạt ở `Lite` / `HIỆU ỨNG: GIẢM` để không che vòng báo đòn và tín hiệu chiến đấu.
  - Nối getter `hud.reduceFx()` và hệ thống rung camera có giới hạn (`AnimMath.traumaStep`) vào `Play.client.luau` — tắt rung hoàn toàn khi bật `Lite`, `HIỆU ỨNG: GIẢM` hoặc khi xem Replay.

## 2.4. Tối ưu LOD, Zero-Allocation & Kiểm tra rò rỉ (`AnimMath.luau`, `Rig.luau`, `Play.client.luau`, `tests/perf_leak.luau`)
- **Commit:** `7807354` — `Phase 2.4: add distance LOD, zero-allocation draw loop, clean Rig disposal and 10-round leak test`
- **Hoàn thành:**
  - Tích hợp LOD 3 bậc theo khoảng cách camera & chế độ `Lite`/`Cinema` trong `Play.client.luau` (LOD 0 chạy full 60 Hz + Raycast; LOD 1/2 giảm nhịp cập nhật ~30 Hz và bỏ Raycast phụ).
  - Loại bỏ cấp phát table trong vòng lặp `Rig.draw` (`SIDES` hằng số, `strikeCurveInto` ghi trực tiếp vào buffer cấp phát sẵn) và thêm `Rig.destroy()` dọn sạch tham chiếu khi hủy/tái đấu.
  - Bổ sung kiểm thử rò rỉ `tests/perf_leak.luau` chạy 10 lượt vào trận / chiến đấu / về Hangar liên tiếp xen kẽ `Lite` và `Cinema`.

## 2.5. Đợt rà soát sâu, sửa lỗi hình học & hoàn thiện tỉ mỉ (Polish Pass)
- **Commit:** `c606ad7` — `Polish Phase 1-2: fix yawBasis FX coords, directional lean, UI dirty-check, Hangar stats, range/pin/FPS and dynamic FOV`
- **Các lỗi đã tự phát hiện & sửa triệt để:**
  - Sửa lệch dấu trục X khi xoay `m.yaw` trong `Effects.luau` (vị trí bước chân & lóe đầu nòng Plasma) bằng hàm cơ sở chuẩn `AnimMath.yawBasis(yaw)` khớp tuyệt đối với `CFrame.Angles(0, -yaw, 0)`, kèm unit test trong `tests/anim_fx.luau`.
- **Nâng cấp chi tiết & tối ưu bổ sung:**
  - **Hoạt ảnh (`Rig.luau`):** Nghiêng thân đúng theo vector vận tốc tiến/lùi/lướt ngang (`vx, vz`), xoay góc mũi bàn chân tự nhiên khi nhấc bước và phẳng tuyệt đối khi chạm đất, phản lực nảy tay khi chạm đòn & đẩy khiên khi đỡ, đổi màu đèn sống lưng/mắt quái vật theo loại đòn sắp ra (`Rush` cam, `Shock` tím, `Acid` xanh lục), tối ưu đường đi nhẹ cho `LOD 2`.
  - **Hiệu ứng (`Effects.luau`):** Thêm vệt phản lực `Dash` sau lưng mech, xung kích bùng sáng khi kích hoạt `Overdrive`/`Critical`, hạt xanh ngọc khi `Repair`, và biến thiên pitch âm thanh bước chân/va chạm.
  - **UI/UX & Hiệu năng HUD (`Hud.luau`, `HudLocale.luau`):** Thêm cơ chế dirty-check `setText` tránh gán lặp `.Text` mỗi gói mạng; thêm 3 thanh so sánh trực quan `GIÁP / TỐC / LỰC` trên Hangar; thêm nút đóng `✕` trực tiếp cho Kho đồ, Menu lệnh và Bảng tín hiệu; hiển thị trạng thái **tầm đánh** (`CẬN CHIẾN <=38 / TẦM KÉO <=78 / TẦM PHÁO <=230 / NGOÀI TẦM`) trên thẻ mục tiêu; báo trước **chi phí PIN** (`LƯỚT 20 • PHÁO 30`); hit-flash viền đỏ nhẹ khi nhận đòn (tự tắt khi bật Giảm hiệu ứng); và **đồng hồ FPS thực tế** đo bằng trung bình trượt EMA của `dt` (cập nhật mỗi 0,35s) để hỗ trợ nghiệm thu trực tiếp trên Studio.
  - **Camera & Vũ khí (`Play.client.luau`):** Phân biệt chùm `Gun` (cyan, dày 1,35) với `Reactor Burst` (cam-vàng, dày 2,35); thêm Dynamic FOV tinh tế (`64,5°` khi Dash, `63°` khi Overdrive/Critical, khóa cứng `61°` ở Lite/Giảm hiệu ứng); kẹp độ cao camera `Y >= 4,5` chống tụt xuống sàn.
- **Kiểm thử xác nhận lại:** `luau-analyze` (0 lỗi), `tests/anim_fx.luau` (PASS + `yawBasis`), `tests/hud_ui.luau` (PASS), `tools/build.py` (PASS, 6 KLOC → 222 KB, 19/19 script khớp nguồn), `lune run tests/perf_leak` (PASS 10 trận liên tiếp, `0 runtime Instance.new`, `parts=702/779`, `connections=88`).

## 2.6. Mở rộng tính năng Client theo MASTER_PROMPT V4.0 (Mục 03, 04, 06.03, 06.07, 08)
- **Commits:**
  - `9135c94` — `Add Keybinds, CodexData, Cinematic, HudModals modules and client_systems unit tests`
  - `6be2c84` — `Integrate Keybinds remapping, Accessibility, Codex, Loadout Advisor, Subtitles, Parry Meter and Safe Cinematics`
- **Hạng mục mới đã xây dựng & tích hợp hoàn chỉnh phía Client (0 thay đổi server/Config/Port/RemoteEvent):**
  1. **Đổi phím PC & Trợ năng đầy đủ (`src/client/Keybinds.luau`, `src/client/HudModals.luau` — Mục 04):**
     - Đổi trực tiếp 15 phím chiến đấu PC với hoán đổi xung đột tự động (conflict-safe swap), bảo vệ phím hệ thống (`WASD/G/C/Tab/Enter/Esc`), nút `MẶC ĐỊNH`, và thanh gợi ý phím đáy màn hình tự cập nhật động theo phím mới.
     - Bảng ánh xạ tham chiếu đa thiết bị (PC / Gamepad / Mobile) cùng 5 cờ trợ năng cục bộ: `Phụ đề âm thanh`, `Giữ để đấm (Hold-to-Repeat)` (an toàn tuyệt đối, không chạm Emergency hold `G`), `Giảm hiệu ứng/rung`, `Cỡ HUD (90/100/108%)`, `Thuận tay trái Mobile`, và `VI/EN`.
  2. **Hồ sơ Codex đầy đủ & Cố vấn Loadout (`src/client/CodexData.luau`, `src/client/HudModals.luau` — Mục 06.03 & 08):**
     - Cửa sổ Codex song ngữ VI/EN ngay tại Hangar với 4 mục (`Bến 07 • Đông Hải` luôn mở + mở khóa dần `Razorback`, `Venomjaw`, `Leviathan 3 pha` theo `d.codex` 1..3), hiển thị rõ điểm yếu Ngực/Chân/Đuôi và chiến thuật khắc chế.
     - Dải Cố vấn Loadout chiến thuật tự đề xuất bộ trang bị phù hợp theo nhiệm vụ (1..9) và khung máy đang chọn.
  3. **Khoảnh khắc điện ảnh an toàn (`src/client/Cinematic.luau`, `Play.client.luau`, `Hud.luau` — Mục 03 & 06.07):**
     - 4 cảnh ngắn cục bộ (`Intro` xuất kích Bến 07, `FirstBreak` lần đầu phá giáp, `Finish` kết liễu, `Victory` chiến thắng) kèm dải letterbox + nút `BỎ QUA ✕`.
     - Quy tắc an toàn tuyệt đối: tự hủy ngay lập tức nếu quái vào `Wind`/`Dive`, đang bỏ phiếu hoặc khẩn cấp, hoặc người chơi bấm phím bất kỳ; ở `Lite`/`Giảm hiệu ứng` chỉ hiện tiêu đề ngắn, không giật góc camera.
  4. **Phụ đề âm thanh & biến cố (`Effects.luau`, `Hud.luau` — Mục 04 & 06.02):**
     - Hiển thị thanh phụ đề gọn cho còi báo động Bến 07, đòn `Rush`/`Shock`/`Acid`/`Dive`, Parry, phá giáp, mất điện, ngập nhánh Pháo Ray, bỏ phiếu Đợt 3, xả nhiệt, quá nhiệt và kích hoạt Khẩn cấp (kèm âm báo `warnSfx`).
  5. **Phòng tập & Máy đo độ lệch nhịp Parry (`Hud.luau`, `Play.client.luau` — Mục 08):**
     - Đo chính xác độ lệch thời gian khi bấm Đỡ trong lúc quái `Wind` (`✓ CHUẨN NHỊP PARRY` kèm ms / `◀ HƠI SỚM +ms`), kèm hộp Phòng tập riêng ở `mode == 9` hiển thị tốc độ `0,5× / 1,0× [T]` và chuỗi kỷ lục Parry.
  6. **Tách `HudModals.luau` & gom nhóm UI:** Giải quyết giới hạn 200 upvalue register của Luau VM, giữ `Hud.luau` gọn sạch dễ mở rộng.
- **Kiểm thử xác nhận toàn bộ (mô phỏng ngoại tuyến — chưa chạy Roblox Studio):**
  - `luau-analyze` trên cả 6 module thuần Luau (`AnimMath`, `HudLocale`, `HudTutorial`, `Keybinds`, `CodexData`, `Cinematic`): **ĐẠT** (0 lỗi).
  - `luau tests/hud_ui.luau tests/anim_fx.luau tests/client_systems.luau`: **ĐẠT** cả 3 bộ unit test.
  - `../kit/python.exe -X utf8 tools/build.py`: **ĐẠT** (7 KLOC → 254 KB bytecode; **23/23 script nhúng** khớp nguồn trong `build/TitanSync.rbxlx`; `edit view 727 parts`; cả 2 lượt `lune run tests/check` đạt).
  - `lune run tests/perf_leak`: **ĐẠT** (`10 rounds Lite/Cinema, 0 runtime Instance.new in 300f combat, parts=702/779, connections=119`).
- **Lưu ý cập nhật cho Codex khi tích hợp:** Tổng số script nhúng trong `build/TitanSync.rbxlx` hiện là **23** (thêm `Keybinds.luau`, `CodexData.luau`, `Cinematic.luau`, `HudModals.luau`); `tests/client_systems.luau` kiểm thử độc lập các module này. Các tùy chọn đổi phím & trợ năng hiện lưu theo phiên client, chờ tích hợp vào `Profiles` phía server ở giai đoạn sau.

---

## Tổng hợp kết quả kiểm thử Giai đoạn 2 (Mô phỏng ngoại tuyến)

> **Tuyên bố trung thực về giới hạn kiểm thử:** Mọi kết quả dưới đây chạy trên **Luau CLI, Rojo và Lune headless** trên Windows. **Chưa đo FPS thực tế (60 FPS PC / 30 FPS Mobile) trên Intel UHD Graphics, chưa kiểm thử Raycast thật và cảm nhận hình ảnh trực tiếp trong Roblox Studio.**

| Phép thử | Lệnh chạy | Kết quả |
|---|---|---|
| Phân tích kiểu Luau strict | `luau-analyze src/client/AnimMath.luau src/client/HudLocale.luau src/client/HudTutorial.luau` | **ĐẠT** (0 lỗi, 0 cảnh báo) |
| Unit test toán học chuyển động | `luau tests/anim_fx.luau` | **ĐẠT** (`PASS anim_fx`) |
| Unit test HUD Locale & Tutorial | `luau tests/hud_ui.luau` | **ĐẠT** (`PASS hud_ui`) |
| Build & kiểm thử toàn dự án | `../kit/python.exe -X utf8 tools/build.py` | **ĐẠT** (6 KLOC → 211 KB bytecode; 19/19 script khớp nguồn; `edit view 727 parts`; cả 2 lượt `lune run tests/check` đạt) |
| Kiểm thử rò rỉ 10 trận liên tiếp | `lune run tests/perf_leak` | **ĐẠT** (`0 runtime Instance.new` trong 300 khung chiến đấu/vòng; Part ổn định `702` sảnh / `779` trận; Connection cố định `85`) |

---

## Điểm cần Codex kiểm tra tích hợp & Ghi chú phối hợp với Claude

1. **Tệp đã sửa ngoài phạm vi thuần UI/FX:**
   - `src/client/Play.client.luau`: Nối `AnimMath` (trauma camera + `lodTier`), truyền `s` & `reduceFx` vào `effects(...)`, gọi `disposeRig` và throttle LOD 1/2 ở 30 Hz. Không thay đổi luồng input, `RemoteEvent`, `beginHold`/`endHold`, hay logic Replay.
   - `src/client/Port.luau`, `src/shared/Config.luau`, toàn bộ `src/server/*`: **KHÔNG CHỈNH SỬA**.
2. **Tổng số script nhúng trong `build/TitanSync.rbxlx`:** Tăng từ **18 → 19** (thêm `src/client/AnimMath.luau`). Nhờ Codex cập nhật kiểm tra số lượng script nếu bộ QA của Codex có đối chiếu cố định, và cân nhắc đưa `tests/hud_ui.luau`, `tests/anim_fx.luau`, `tests/perf_leak.luau` vào quy trình kiểm thử tích hợp.
3. **Yêu cầu dữ liệu chiến đấu bổ sung (tùy chọn cho Claude/Codex ở bản sau — hiện không chặn):**
   - Hiệu ứng hiện suy ra `Parry` qua `m.counter`, `Phá giáp` qua `s.breaks`, và hướng trúng đòn từ `m.hit`/`e.hit`. Nếu sau này Claude bổ sung trường sự kiện gọn như `e.hitDir` (góc hướng đòn trúng để vặn cột sống đúng chiều) hoặc `m.parryAt` (mốc thời gian đỡ chuẩn riêng biệt với `m.counter`) thì `Rig.luau` và `Effects.luau` có thể gắn trực tiếp mà không ảnh hưởng cơ chế cũ.
4. **Hạng mục cần nghiệm thu trực tiếp trong Roblox Studio:**
   - Kiểm tra trực quan Giai đoạn 1 (Hangar, HUD, Radar, Emergency 2 ghế, Replay, Mobile Emulator) và Giai đoạn 2 (cảm giác bước chân nặng/nhẹ giữa Striker vs Bastion, Raycast đặt chân trên sàn cảng, piston co giãn, tia lửa/khói/plasma không che vòng báo đòn, rung camera & nút tắt rung).
   - Đo FPS p95 thực tế trên Intel Core i5-12450H / Intel UHD Graphics ở cả chế độ `Lite` và `Cinema` (1, 2 và 4 robot) để làm căn cứ tối ưu cho Giai đoạn 3.

