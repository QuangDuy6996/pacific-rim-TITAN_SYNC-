# BÁO CÁO MA TRẬN KIỂM THỬ QUY MÔ LỚN — WORLD050 (NHÓM S: S01–S10)

**Lệnh chạy thực tế:** `lune run tests/world_matrix050`, `luau tests/world050.luau`, `../kit/python.exe -X utf8 tools/build.py`  
**Tệp dữ liệu JSON đầu ra:** `reports/world050_matrix_result.json`

## 1. Ma trận 2,160 Tổ hợp Lý thuyết
`3 bản đồ (Shanghai, NewYork, HaLong) × 3 preset (Cinema, Balanced, Lite) × 5 thời tiết × 4 thời điểm × 4 mức hư hại × 3 mật độ giao thông = 2,160 tổ hợp`

| Trạng thái | Số lượng | Chi tiết |
| :--- | :---: | :--- |
| **PASS (CLI / Lune)** | **1,908** | Toàn bộ tổ hợp hợp lệ đều vượt kiểm tra nước/bề mặt/budget/weather/lighting với `0` lỗi & `0 runtime Instance.new` |
| **FILTERED_BY_DESIGN** | **252** | Các tổ hợp không hợp lệ theo thiết kế bản đồ (vd: `SeaStorm` trên hẻm phố khô New York, hoặc `MorningMist` vào lúc `CityNight`) |
| **FAIL** | **0** | Không có lỗi nào |
| **NOT_TESTED (Studio)** | Toàn bộ FPS / thị giác trực tiếp trên Roblox Studio | Chưa chạy trực tiếp trong Roblox Studio / Mobile Emulator do phiên này không có Roblox MCP |

## 2. Bảng Trạng Thái Hạng Mục S01–S10 & Stress Tests

| Hạng mục | Mô tả | Trạng thái | Ghi chú bằng chứng |
| :--- | :--- | :---: | :--- |
| **S01–S06** | 27 Marker, Spawn, chiều rộng đường, khoảng hở robot (quay 90°/180°, vung tay 24u), tuyến đoàn xe `Z=90`, tầm nhìn Boss | **PASS** | `luau tests/world050.luau` |
| **S07** | Reset sau phá hủy (**50 lần** nổ + sụp đổ + `ResetDestruction`) | **PASS** | Khôi phục `intact == totalStructures`, `damagePercent == 0`, `0 leak` |
| **S08** | **100×** reset map, **100×** chuyển thời tiết, **100×** chuyển thời gian/blackout | **PASS** | `0 runtime Instance.new`, `activeLoops <= 4` |
| **S09** | Rò rỉ bộ nhớ & kết nối (**30 vòng rematch** trong `world_matrix050` + **10 vòng** trong `perf_leak`) | **PASS** | `0 runtime Instance.new`, `connections = 121` cố định |
| **S10** | Hồi quy toàn hệ thống + dt bất thường (`0`, `0.0001`, `0.5`, `-1`, `NaN`, `Inf`) + 51 script `tools/build.py` | **PASS** | 24 bộ test Luau + `tests/check` + `claude_dual040` + `perf_leak` |
| **Hangar / Bridge / Lab / D01–D10** | Hangar 7 trạng thái & 6 API & 10 phòng, `WorldBridge` 13 API, `WorldLabUI` R01–R10, 10 Prototype D01–D10 | **PASS** | Toàn bộ assert vượt qua trong `tests/world_matrix050.luau` |
| **Roblox Studio & Mobile Emulator** | Đo FPS p95, kiểm tra camera thực tế với rig Claude trong Studio | **NOT TESTED** | Chuyển Codex nghiệm thu trên 6 file `.rbxlx` đã dựng sẵn |
