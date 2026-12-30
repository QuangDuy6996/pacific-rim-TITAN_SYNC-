# TITAN SYNC — LIVING CIVILIAN EVACUATION & EMERGENCY ROUTING 0.6.0 (G12–G13)

- **Worktree / Nhánh:** `TITAN_WORLD060` (`feature/gemini-world060`)
- **Module triển khai:** [`CivilianDirector060.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/src/client/CivilianDirector060.luau)
- **Nguyên tắc nội dung an toàn:** Tập trung hoàn toàn vào **sơ tán khẩn cấp, tránh nguy hiểm, tìm đường tới hầm trú ẩn và điều phối cứu hộ**. Tuyệt đối không mô tả thương tích bạo lực hay hình ảnh nhạy cảm.

---

## 1. Kiến Trúc 6 Thành Phần

1. **`EvacuationGraph`:** Đồ thị nút đường phố & giao lộ (`buildDefaultCityGrid`), tự động cập nhật trạng thái `blocked = true` khi có sập công trình hoặc mảnh vỡ chặn đường.
2. **`ShelterRegistry`:** Đăng ký các hầm trú ẩn ngoại vi có sức chứa (`shelterCapacity`) và cân bằng tải (`shelterOccupancy`) khi phân luồng sơ tán.
3. **`DangerField`:** Lưu trữ các nguồn nguy hiểm tạm thời (bước chân Titan, nổ Plasma, tiếng gầm Kaiju) kèm suy giảm `ttl`, cộng trọng số tránh né `55.0×` vào thuật toán Dijkstra tìm đường an toàn nhất.
4. **`CrowdSimulation`:** 6 vai trò sinh hoạt (`Commuter`, `Shopper`, `DockWorker`, `Tourist`, `HarborStaff`, `FirstResponder`) với tốc độ đa dạng (`3.2..5.6 studs/s`) và độ trễ phản ứng tự nhiên (`0.15..1.25s`), chuyển trạng thái mượt:
   `PRE_BATTLE_ROUTINE → ALERTED → FLEEING / REROUTING → SHELTERED`
5. **`EmergencyRouting`:** Điều phối 4 loại đơn vị cứu hộ (`Ambulance`, `FireTruck`, `PoliceEscort`, `CoastGuardBoat`) tiến tới vành đai an toàn quanh khu đổ nát.
6. **Hệ thống Sự kiện Môi trường:** Phát 4 sự kiện chuẩn: `CivilianEvacuated`, `ShelterReached`, `EvacuationRouteBlocked`, `RescueVehicleArrived`.

---

## 2. Ngân Sách Theo Chất Lượng (`Lite / Balanced / Cinema`)

| Tier | Số lượng dân cư tối đa | Đơn vị cứu hộ tối đa | Tần suất cập nhật mục tiêu |
|---|---|---|---|
| `Lite` | `32` (đạt đúng khung 15–50) | `4` | `10 Hz` |
| `Balanced` | `90` (đạt đúng khung 50–120) | `8` | `20 Hz` |
| `Cinema` | `180` (đạt đúng khung 100–300) | `14` | `30 Hz` |

---

## 3. Bằng Chứng Kiểm Thử (`T18`, `T29`)

- **`T18` (Sơ tán & né đống đổ nát giữa giao lộ):** `evac = 83`, `sheltered = 90`, **`rubblePenetrations = 0`** (tuyệt đối không có người dân nào đi xuyên qua đống đổ nát!).
- **`T29` (Phân tầng cấu hình):** `LiteCiv = 32`, `CinemaCiv = 180` — tự động cắt giảm sạch khi chuyển xuống tier thấp.
- Video minh họa dòng người chạy vòng tránh đống đổ nát tới hầm trú ẩn: `renders/world060/videos/16_CivilianEvacuation.mp4`.
