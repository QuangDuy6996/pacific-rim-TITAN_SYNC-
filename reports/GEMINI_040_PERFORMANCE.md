# TITAN SYNC V4.0 — ALPHA 0.4.0 CLIENT PERFORMANCE REPORT (`ai/gemini`)

- **Phiên bản / Nhánh:** Alpha 0.4.0 / `ai/gemini`
- **Cấu hình mục tiêu tham chiếu:** Intel Core i5-12450H, Intel UHD Graphics, RAM 16 GB, Windows (mục tiêu PC 60 FPS, Mobile 30 FPS)
- **Tuyên bố trung thực:** Toàn bộ số liệu dưới đây được đo trong **môi trường mô phỏng CLI ngoại tuyến (Luau / Rojo / Lune)**, **KHÔNG phải số liệu đo FPS thực tế trong Roblox Studio hoặc trên thiết bị di động**. Không suy diễn FPS Roblox từ thời gian thực thi Lune.

---

## 1. Các hạng mục tối ưu đã triển khai trong Alpha 0.4.0

1. **Priority Static Object Pooling (`src/client/Effects.luau`):**
   - Toàn bộ VFX chiến đấu dùng bể tĩnh khởi tạo 1 lần (`32` tia lửa + `12` đám khói/bụi/hơi nước + `1` sóng xung kích) cập nhật bằng **1 lệnh `workspace:BulkMoveTo` duy nhất** mỗi khung hình.
   - Cơ chế `pickSlot` phân tầng độ ưu tiên (`prio = 1` bụi/khói trang trí, `prio = 2` Parry/Perfect Dodge/Armor Break/Boss Roar/Crush/Convoy): khi bể đầy, hiệu ứng trang trí tự hủy sớm và **tuyệt đối không ghi đè tín hiệu chiến đấu quan trọng**.
   - **0 `Instance.new`**, **0 `Destroy()`**, **0 `:Connect()`** trong vòng lặp render chiến đấu.
2. **LOD có vùng trễ ±12 studs (`AnimMath.lodTierHysteresis` + `Play.client.luau`):**
   - Ngưỡng phân bậc: `LOD 0` (Cinema gần `< 95` hoặc `< 110` cho máy người chơi cục bộ, cập nhật đủ tốc độ + Raycast chân + IK 2D), `LOD 1` (trung bình `95..185`, tiết giảm tần suất cập nhật `30 Hz`), `LOD 2` (xa `> 185` hoặc chế độ `Lite`/`ReduceFx`, bỏ qua Raycast và hiệu ứng phụ).
   - Vùng trễ `±12 studs` ngăn hiện tượng nhảy bậc LOD liên tục ở ranh giới khoảng cách; `lodCache` được xóa sạch (`table.clear`) mỗi khi rời trận.
   - Bảo vệ đầu vào xấu: `NaN` và `+math.huge` tự thoái lui về `LOD 2`.
3. **Zero-Allocation trong vòng lặp hoạt ảnh (`src/client/Rig.luau` & `AnimMath.luau`):**
   - Tái sử dụng `strikeBuf`, `pose` table, `RaycastParams`, và cache `lastLightKey` / `lastPlateState` để không cấp phát bảng mới hoặc ghi lặp `.Color`/`.Transparency` khi trạng thái không đổi.
   - Đã sửa kẹp `safeDt <= 0.1s` trong `Play.client.luau` ngăn vật lý lò xo/camera bùng nổ khi gặp khung hình giật (`lag spike`).
4. **Tối ưu cập nhật HUD & Render (`src/client/Hud.luau` & `Port.luau`):**
   - Cache `textCache` (`setText`) chỉ ghi thuộc tính `.Text` khi nội dung thay đổi; bỏ qua cập nhật kích thước thanh gauge đã ổn định; chỉ ghi độ mờ/viền `High Contrast` khi người chơi chuyển trạng thái (cache `ui.appliedContrast`).
   - `ColorCorrectionEffect` mới trong `Port.luau` và `particles` mưa tự tắt hoàn toàn ở chế độ `Lite`; `FogEnd` điều chỉnh hợp lý theo `blackout`/`lite`.

---

## 2. Số liệu đo thực tế (Mô phỏng CLI / Lune — KHÔNG thay thế đo Studio)

### So sánh trước (mốc M3 `ab928eb`) và sau đợt nâng cấp Advanced (`0339e41`)

| Chỉ số đo (Lune headless mock) | Trước đợt Advanced (`ab928eb`) | Sau đợt Advanced (`0339e41`) | Ghi chú kỹ thuật |
| :--- | :---: | :---: | :--- |
| Kích thước bytecode biên dịch | `10 KLOC → 338 KB` | `10 KLOC → 362 KB` | Tăng +24 KB cho tính năng Boss/Convoy/VFX/LOD/HUD mới |
| Số script nhúng `TitanSync.rbxlx` | `28 / 28` | `28 / 28` | Không tăng số script hay kết nối mạng |
| Số Part tĩnh cảnh biên tập (`edit view`) | `777` | `777` | Không tăng Part tĩnh vượt ngân sách |
| `perf_leak` (10 lượt Lite/Cinema): `Instance.new` trong 300f chiến đấu | `0` | **`0`** | Không cấp phát Instance mới lúc chiến đấu |
| `perf_leak` (10 lượt): `Part` tại sảnh / trong trận | `760 / 837` | `764 / 841` | +4 Part đèn khẩn cấp mặt sàn (`emergencyLamps`), cố định 100% qua mọi lượt (0 leak) |
| `perf_leak` (10 lượt): tổng `Connection` | `120` | `121` | +1 kết nối nút `High Contrast` trong Settings, cố định 100% qua mọi lượt (0 leak) |
| `perf_stress30` (30 lượt liên tiếp, gồm 6 lượt Dual → Solo dropout): `Instance.new` qua 3.600f | *(chưa có bài test)* | **`0`** | Không rò rỉ Part (`764/841` cố định lượt 1..30) và Connection (`121` cố định lượt 1..30), tổng thời gian mô phỏng CLI `4.31s` |

---

## 3. Các hạng mục CHƯA đo được & Nguy cơ hiệu năng còn lại

1. **Chưa đo FPS thực tế & Frametime p95 trên Roblox Studio:**
   - Chưa đo được thời gian GPU (fill-rate mưa + `BloomEffect` + `ColorCorrectionEffect` + `Neon` + `BillboardGui` 3D) trên **Intel UHD Graphics (i5-12450H)** và giả lập **Mobile 800×360 / 844×390**.
   - **Khuyến nghị kiểm chứng:** Codex chạy `tools/studio_perf040.py` hoặc đồng hồ FPS tích hợp sẵn trên HUD (`fpsLabel`, góc trên bên trái) tại Đợt 1 (đoàn xe + mưa + 4 trụ neo), Đợt 3 (ngập nước/mất điện), và Đợt 5 (Boss Leviathan pha 2–3 + Crush + tên lửa) ở cả `Lite` và `Cinema`.
2. **Nguy cơ overdraw GPU trên thiết bị yếu:**
   - Khi mở cùng lúc nhiều bảng kính mờ trên `Cinema` hoặc đứng sát 4 `BillboardGui` trụ neo + 2 bảng đoàn xe/cổng thoát có thể làm tăng nhẹ chi phí draw-call UI 3D trên máy yếu (đã giới hạn `MaxDistance` 130–240 studs và `AlwaysOnTop = false` để giảm tải).
3. **Chưa kiểm chứng Raycast địa hình thực tế trên địa hình Roblox:**
   - Môi trường Lune mock không có `workspace:Raycast` (chỉ kiểm chứng nhánh fallback an toàn qua `pcall`). Cần kiểm chứng trong Studio rằng `RaycastParams` loại trừ chính `Rig` và hiệu ứng hoạt động ổn định, không gây giật ở `LOD 0` khi có 4 Mech cùng chiến đấu.
