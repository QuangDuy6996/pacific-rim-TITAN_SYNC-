# TITAN SYNC — BÀN GIAO GEMINI → CODEX (TÍCH HỢP & NGHIỆM THU 0.6.0)

- **Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD060`
- **Nhánh Git:** `feature/gemini-world060` (tạo từ checkpoint `6fd6ddb` của `feature/world050`)
- **Tình trạng cách ly:** Tuyệt đối không chạm `TITAN_CODEX`, `TITAN_INTEGRATION050`, `TITAN_WORLD050`, `TITAN_ASSETLAB060`, `TITAN_CLAUDE`, `TITAN_MECH050`, `TITAN_RC040`, `TITAN_QA040`. Không `git push`, không merge `master`, không publish Roblox.

---

## 1. Danh Mục 7 Module Mới (Không Đụng File Cốt Lõi Của Codex)

Tất cả đều nằm trong `TITAN_WORLD060/src/client/` dưới hậu tố `060`, sẵn sàng để Codex cherry-pick hoặc merge sạch mà **không gây xung đột file chung**:
1. `src/client/LocalizedDestruction060.luau` — Phá hủy theo ô mặt dựng `0..6`, lịch sử tích lũy, đồ thị chịu lực hướng sự kiện, sập tuần tự có cảnh báo `1.35s`, chặn cascade (`MAX_CASCADE_DEPTH=2`), 0 ghost colliders.
2. `src/client/StreetProps060.luau` — Phản ứng riêng cho 7 loại vật thể đường phố (đèn, tín hiệu, biển, rào chắn, cây, trụ cứu hỏa phun 12s, biến áp sập lưới điện).
3. `src/client/VehicleCrush060.luau` — Biến dạng xe 5 trạng thái (`0..4`), cháy chọn lọc, 6 chế độ va chạm, tự vòng tránh đống đổ nát.
4. `src/client/SurfaceDamage060.luau` — Dấu chân / nứt chạy / hố đáp / rãnh trượt trên 8 chất liệu mặt đường (bể cố định 0 GC).
5. `src/client/CivilianDirector060.luau` — Sơ tán dân cư, hầm trú ẩn, trường nguy hiểm, cứu hộ (`Lite 32 / Balanced 90 / Cinema 180`, 0 xuyên đổ nát, không yếu tố bạo lực).
6. `src/client/HollywoodVFX060.luau` — VFX 8 nhóm × 6 pha, gió môi trường, lưới điện khu vực tắt dần + đèn đỏ dự phòng, 11 preset thời tiết/đại dương, 18 nhóm âm thanh không gian có độ trễ tốc độ âm thanh.
7. `src/client/WorldCombatAdapter060.luau` — Bộ định tuyến 19 sự kiện & 14 trường trừu tượng theo `WORLD_COMBAT_CONTRACT060.md`, kèm `MockEventEmitter`, spatial grid `40×40` và snapshot nén đồng bộ mạng.

---

## 2. Giao Thức Đồng Bộ Mạng Đề Xuất Cho Codex

- **Host / Server Authority:** Chỉ đồng bộ gói sự kiện `CombatWorldEventPayload` (14 trường nhẹ) khi xảy ra va chạm, và gửi gói nén `adapter:exportSnapshot()` cho người chơi vào muộn (Late-Join) hoặc khi chuyển pha trận.
- **Tuyệt đối không** đồng bộ `CFrame` từng mảnh vỡ qua RemoteEvent (toàn bộ vật lý mảnh vỡ / VFX chạy cục bộ xác định trên client).
- Đã kiểm thử tự động đồng bộ 2-client (`T25`) và Late-Join sau sập nhà + mất điện (`T26`) với **100% PASS**.

---

## 3. Hai File Roblox XML QA Độc Lập Cho Codex Nghiệm Thu Trong Studio

1. [`build/TitanSync_World060_QA.rbxlx`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/build/TitanSync_World060_QA.rbxlx) (`283.9 KB`, XML `<roblox version="4">`, 180 Parts, 4 phân khu Shanghai / New York / Ha Long / Container Port + 7 module World060).
2. [`build/TitanSync_DestructionLab060.rbxlx`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/build/TitanSync_DestructionLab060.rbxlx) (`151.9 KB`, XML `<roblox version="4">`, 4 khối kiến trúc + cầu vượt + giao thông + dân cư + **Studio-Only Debug HUD** chọn loại va chạm, cấp robot, thời tiết, slow-motion, reset và bảng telemetry sống).

---

## 4. Bằng Chứng Kiểm Thử Tự Động (Trước Khi Gửi Codex)

- `lune run tests/world060_destruction_t01_t30`: **30/30 PASS (0 FAIL)** (`reports/world060_t01_t30_results.json`)
- `lune run tests/world050_destruction_stress`: **10/10 PASS (0 FAIL)** (`runtimeAlloc=0, leaked=0`)
- `python -X utf8 tools/build.py`: **EXIT 0** (biên dịch 24 KLOC, 76 nguồn nhúng, toàn bộ bài kiểm thử cốt lõi + `perf_leak` + `hud_ui` + `anim_fx` + `client_systems` đều PASS).
- **Chưa kiểm thử thực tế trong Roblox Studio Play Mode** (Codex vui lòng mở 2 file `.rbxlx` trên trong Studio để đo FPS thực tế trên Intel UHD Graphics và kiểm tra thị giác trực tiếp).
