# GEMINI_080_RESCUE — Cứu Hộ Quy Mô Lớn, Sơ Tán & Thế Giới Sau Trận

## 1. Hệ Thống Cứu Hộ & Sơ Tán (`src/client/RescueEvacuation080.luau`)
- **9 khu vực chức năng:** `AssemblyPoint`, `ReliefCenter`, `FieldHospital`, `Helipad`, `FireStation`, `UndergroundShelter`, `RescuePier`, `EmergencyExit`, `PriorityRescueLane`.
- **8 vai trò NPC:** `Civilian`, `OfficeWorker`, `FactoryWorker`, `RescueOperative`, `Firefighter`, `Medic`, `Coordinator`, `AmbulanceDriver` (tuyệt đối không tạo cảnh thương tích đồ họa).
- **Crowd LOD 3 tầng & Đổi tuyến khi bị chặn (`L80_06` PASS):**
  - `Near (< 85u)` cập nhật mỗi khung hình, `Mid (85–165u)` mỗi 2 khung, `Far (≥ 165u)` mỗi 4 khung theo cụm.
  - Khi khu `AssemblyPoint` bị vùng sập chặn, hệ thống tự chuyển hướng `15` NPC sang khu trú ẩn kế tiếp (`rerouted = 15`), đạt **`64/64` NPC sơ tán an toàn (`SHELTERED`)**.

## 2. Hệ Sinh Thái Môi Trường Sống (`src/client/Ecosystem080.luau`)
- **Hạ Long (`Maritime`, 30 tác nhân):** Đàn cá, chim biển (giật mình bay tán loạn khi có rung chấn `startled = 3`), thuyền câu, thuyền du lịch, ngư dân, lưới, phao, cây rung gió, lá rơi, rong vùng nông.
- **Đô thị (`Urban`, 24 tác nhân):** Chim mái nhà bay khi có rung chấn (`startled = 3`), giấy/lá bay gió, hơi nước nắp cống, quạt HVAC mái, biển quảng cáo nguyên bản, **cửa cuốn cửa hàng tự đóng khi sơ tán (`shuttersClosed = true`)**, chu kỳ bật/tắt đèn căn hộ — cập nhật theo khoảng cách camera (`L80_08` PASS).

## 3. Thế Giới Sau Trận (`src/client/Aftermath080.luau`, `L80_12` PASS)
- Giữ nguyên công trình hỏng/mảnh vỡ/ngập đang rút; khói giảm dần về `0.65 → 0.18`; điều 2 trực thăng cứu hộ + 3 xe cứu hỏa (`rescueUnitsOnScene = 5`) cùng đèn khẩn cấp & khôi phục một phần lưới điện (`powerZonesRestoring >= 1`).
- Xuất báo cáo **chỉ đề xuất** (`proposalOnlyNoDataStoreWrite = true`) gồm: số công trình hư hại/sập, khu vực được bảo vệ, dân sơ tán, xe hư hại, nhiệm vụ phụ hoàn thành và tổng diện tích bị ảnh hưởng (`sqU`) — **không ghi DataStore**.
