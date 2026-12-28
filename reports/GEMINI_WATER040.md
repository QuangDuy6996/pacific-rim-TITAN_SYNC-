# TITAN SYNC Alpha 0.4.0 — Hệ thống Tương tác Mặt nước, Đèn pha & Mưa (`qa/gemini040`)

- **Cảm hứng tham khảo:** Video 1 (robot di chuyển trong nước ngập ban đêm, chùm đèn pha xuyên mưa, sóng/wake & tia sét xa).
- **Mã nguồn chính:** `src/client/WaterFx.luau` (mới), `src/client/Rig.luau`, `src/client/Port.luau`, `src/client/Play.client.luau` (`23a0549`).

---

## 1. Hệ thống Tương tác Mặt nước (`src/client/WaterFx.luau`)

### A. Kiểm soát độ ngập thực — Tuyệt đối không tạo nước bắn trên nền khô
- Hàm `WaterFx.waterDepthAt(s, x, z)` đọc trực tiếp dữ liệu môi trường thực từ server:
  - **Nền khô trục giữa** (`|x| < 68` và trong cầu cảng): `depth = 0` → không phát bất kỳ vòng sóng hay giọt nước nào.
  - **Hai mép cảng ngập nước** (`(s.flood == true or s.branch == "Rail") and |x| >= 68`): `depth = 2.0`.
  - **Mặt biển ngoài cầu cảng** (`|x| > 148 or |z| > 156`): `depth = 4.5`.
- Đã khóa hồi quy toàn bộ 6 trường hợp `waterDepthAt` trong `tests/perf_stress30.luau`.

### B. 5 tình huống phản ứng mặt nước (100% Static Object Pooling + 1 `BulkMoveTo`)
| Trạng thái | Phản ứng mặt nước | Chế độ Lite / ReduceFX |
| :--- | :--- | :--- |
| **Đứng yên ngập nước** (`walk < 0.15`) | Vòng sóng nhỏ lan chậm quanh 2 bàn chân theo độ ngập | Giảm tần suất gần 1/2 (`1.35s`) |
| **Bước chân** (`step` đổi pha) | Vòng sóng lan + bọt + tia nước bắn lệch 2 bên theo hướng bước + giọt nước rơi xuống khi nhấc chân đối diện | Giữ vòng sóng chính + 2 giọt, tắt giọt rơi phụ |
| **Chạy nhanh** (`walk >= 0.45`) | Vệt bọt wake chữ V phía sau 2 chân, mật độ tỷ lệ vận tốc | Tắt wake phụ, chỉ giữ vòng bước |
| **Dash** (`m.dash > simNow`) | Vệt nước kéo dài + sóng tách mạnh 2 bên theo hướng lướt | Giữ vòng tách sóng + 2 tia bọt |
| **Ngã & Boss Leviathan trồi lên** (`Dive` ↔ nổi / `m.hp <= 0`) | Sóng xung kích mặt nước bán kính lớn + tia nước bắn 360° suy giảm tự nhiên | Giữ sóng xung kích + 4–6 tia chính |

- **Ngân sách đối tượng cố định:** `8` vòng sóng (`RingSlot`) + `24` hạt bọt/tia nước (`DropSlot`) = `32` Part tạo 1 lần duy nhất (`0 runtime Instance.new` xuyên suốt 30 lượt / 3.600 khung hình).

## 2. Đèn pha, Đèn tín hiệu & Mưa 3 lớp (`Rig.luau` + `Port.luau`)

- **Hệ thống đèn gắn cứng vào `Rig.luau` (0 cấp phát runtime):**
  - **Headlights:** 1 `SpotLight` chính không đổ bóng (`Shadows = false`, `Range = 60`, `Angle = 54°`) + chóa đèn ngực + 2 chùm sáng nón bán trong suốt xuyên mưa đêm (tắt hoàn toàn ở `Lite` và `LOD 2`, tiết giảm ở `LOD 1`).
  - **Shoulder lights:** 2 cụm đèn vai trước.
  - **Navigation lights:** đèn hàng hải đỏ mạn trái / xanh lá mạn phải trên tháp lưng.
  - **Rear identification & Emergency warning lights:** dải đèn cyan sau lưng rõ nét cho góc nhìn gameplay + đèn cảnh báo vai/lưng đổi cam-đỏ khi `Critical`/`Hot`/`Lock` hoặc bộ phận `< 30%`.
- **Mưa 3 lớp chiều sâu (`Port.luau`):** `rainNear` (tốc độ 96, nhỏ nét), `rainMid` (tốc độ 82), `rainFar` (tốc độ 68, tán rộng) không che HUD, tự tắt hoàn toàn ở `Lite`; kèm chớp sét xa dịu nhẹ chu kỳ `16s` (`+0.45 Brightness` trong `0.24s`, tắt ở `Lite`/`blackout`).
- **Quy mô thế giới 3 tầng (`Port.luau`, ngoài vùng va chạm gameplay `|x|>155` / `|z|>168`):** xe tải tiếp vận, cột đèn cao áp dọc bến, tàu hàng lớn, tàu cứu hộ, cầu vượt cao tốc phía Bắc, giàn khoan công nghiệp xa, và hàm `W.applyPreset("NightHarbor" | "CoastalSunset" | "UrbanBreach")` cho 3 bối cảnh concept.

## 3. Kiểm thử & Lưu ý cho Codex
- **Đã đạt (CLI/Lune):** `tools/build.py`, `perf_leak` (10 lượt) và `perf_stress30` (30 lượt, `0 runtime Instance.new`, `parts=863/940`, `connections=121`).
- **Chưa kiểm chứng trên Studio:** Cảm nhận trực quan độ trong suốt chùm đèn pha trong sương/mưa đêm, cường độ mưa 3 lớp và chi phí GPU/fill-rate thực tế trên `Intel UHD Graphics`.
