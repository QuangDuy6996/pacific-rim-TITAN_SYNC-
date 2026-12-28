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

## 7. Công việc tiếp theo (Giai đoạn 2 — Sau khi Codex kiểm tra)

- Nâng cấp hoạt ảnh robot có trọng lượng (`src/client/Rig.luau`): chuyển trọng tâm, độ trễ khớp vai/hông, bước chân chắc chắn, nghiên cứu IK thích ứng địa hình bằng `Raycast` an toàn với mô phỏng.
- Nâng cấp hiệu ứng chiến đấu & môi trường (`src/client/Effects.luau`): tia lửa va chạm, khói/plasma, hư hại từng bộ phận, mưa/nước bắn/sương cảng đêm, rung camera có kiểm soát và tùy chọn tắt.
- Chuẩn bị kiến trúc pooling hiệu ứng và tối ưu `RenderStepped` cho Giai đoạn 3 (mục tiêu 30 FPS thiết bị yếu / 60 FPS PC).
