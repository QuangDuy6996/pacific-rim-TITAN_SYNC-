# BÁO CÁO HIỆU NĂNG MÔI TRƯỜNG — WORLD050 (NHÓM Q: Q01–Q10)

> **Tuyên bố trung thực:** Các số liệu dưới đây đo trực tiếp bằng công cụ CLI/Lune (`tools/build.py`, `tests/perf_leak.luau`, `tests/world_matrix050.luau`, `tools/export_world050_qa.luau`). **Chưa đo FPS thực tế / frame time p95 trên PC hoặc Mobile Emulator trong Roblox Studio** do phiên làm việc không kết nối Roblox MCP (Studio đang mở tiến trình riêng).

## 1. Ngân sách 3 Preset Đồ họa (`src/client/WorldOptimizer.luau`)

| Thông số | `Cinema` | `Balanced` | `Lite` |
| :--- | :---: | :---: | :---: |
| Distance Culling (`Q02`) | `620u` | `440u` | `300u` |
| LOD Near / Mid (Hysteresis `±18u`, `Q03`) | `180u / 340u` | `135u / 260u` | `95u / 190u` |
| Trần Debris / Khói Pool (`Q05`) | `40 / 14` | `22 / 8` | `8 / 3` |
| Trần Vòng sóng / Vệt nước Pool (`Q05`) | `16 / 12` | `10 / 8` | `6 / 4` |
| Tỷ lệ Particle mưa (`Q06`) | `100%` | `55%` | `0%` (tắt mưa giữ rõ đòn) |
| Đèn đổ bóng `Shadows=true` (`Q07`) | **0** | **0** | **0** |
| Phương tiện / Nhóm dân cư / Đơn vị bay | `8 / 6 / 4` | `5 / 4 / 2` | `3 / 2 / 1` |
| Kênh âm thanh ambient đồng thời | `≤ 4` | `≤ 3` | `≤ 2` |

## 2. Kiểm đếm Thực tế Các Bản QA (CLI / Lune)

| Bản đồ / Place QA | Part hiển thị | `CastShadow=true` | Đèn đổ bóng | Rò rỉ `Instance.new` (Rematch / Stress) | So với Dock 07 gốc (`780` Parts) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Dock 07 gốc (`225e0fd`)** | `780` | `0` | `0` | — | Gốc |
| **Thượng Hải + CitySim** (`QA_Shanghai` / `WorldLab050`) | `~555` | `0` | `0` | **0** (100× reset & 10 vòng `perf_leak`) | **-29%** |
| **New York + CitySim** (`QA_NewYork`) | `~558` | `0` | `0` | **0** | **-28%** |
| **Vịnh Hạ Long 20 đảo + Làng nổi** (`QA_HaLong`) | `330` | `0` | `0` | **0** | **-58%** |
| **Hangar 3D + 10 Phòng Căn cứ** (`QA_Hangar`) | `< 220` | `0` | `0` | **0** | Siêu nhẹ |
| **Sandbox Phá hủy + Pool 54 mảnh vỡ** (`QA_Destruction`) | `~609` | `0` | `0` | **0** (50× sụp đổ + reset) | **-22%** |
| **10 Prototype Nhóm D (`D01`–`D10`)** | `35 – 65 / map` | `0` | `0` | **0** (build + `Destroy` sạch) | Prototype siêu nhẹ |

## 3. Chiến lược tối ưu khi lên bản sản xuất
- Cụm tốn Part nhất là dải cửa sổ trên `Manhattan_Building` (New York) và `Lujiazui_Skyline` (Thượng Hải): đã chuẩn bị sẵn **Texture Atlas PBR** (`art/world050/textures/ts_glass_tower_albedo.png` & `emissive.png`) và **150 module `.glb`** để sau khi người dùng cho phép upload asset, mỗi tòa nhà giảm từ ~25 Part xuống **1 MeshPart duy nhất**.
- Trạng thái đo FPS mục tiêu (PC 60 FPS / Mobile 30 FPS): **NOT TESTED** (chờ chạy thực tế trên Roblox Studio & Mobile Emulator).
