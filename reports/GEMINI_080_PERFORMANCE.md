# GEMINI_080_PERFORMANCE — Hiệu Năng 4 Tầng, Adaptive Quality & Benchmark CLI

> **PHÂN BIỆT TRUNG THỰC:** Toàn bộ số đo dưới đây là **`CLI_SIMULATION`** (Lune trên CPU Intel Core i5-12450H / 16GB RAM khi Blender rảnh, `reports/livingworld080_benchmark.json`). **KHÔNG suy diễn hay giả định thành FPS Roblox Studio thật (`PENDING_STUDIO`)!**

## 1. Hệ Thống 4 Preset & Tự Động Giảm Tải Có Hysteresis (`AdaptiveQuality080.luau`, `L80_15` PASS)
- **4 preset mục tiêu Intel UHD / Mobile:** `ULTRA_LITE` (mục tiêu `33.3ms`), `LITE` (`25.0ms`), `BALANCED` (`18.0ms`), `CINEMA` (`16.6ms`).
- **Thang giảm tuần tự 7 bước khi quá tải kéo dài (`≥ 3.0s` liên tục vượt `1.18× target`):**
  `1. SecondaryParticles` → `2. FarPropsDensity` → `3. FarTrafficCadence` → `4. FoliageDetail` → `5. SecondaryReflections` → `6. DebrisDetail` → `7. SmallAssetCullDist`.
- **Phục hồi chậm có Hysteresis (`≥ 6.0s` liên tục dưới `0.78× target`):** Ngăn hiện tượng chất lượng bật tắt giật cục; cam kết cứng **`gameplayParityIntact = true`, `telegraphsPreserved = true`, `missionsPreserved = true`**.

## 2. Kết Quả Benchmark Mô Phỏng CLI — 8 Hệ Thống 0.8.0 Chạy Đồng Thời (300f/mức)

| Mức đồ họa | `p50` (ms) | `p95` (ms) | `p99` (ms) | Trung bình (ms) | Runtime `Instance.new` | Rò rỉ (`leaked`) | Nhãn kiểm chứng |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **ULTRA_LITE** | `0.193` | `0.383` | `0.452` | `0.217` | `0` | `0` | `CLI_SIMULATION` |
| **LITE** | `0.202` | `0.408` | `0.516` | `0.238` | `0` | `0` | `CLI_SIMULATION` |
| **BALANCED** | `0.195` | `0.380` | `0.457` | `0.220` | `0` | `0` | `CLI_SIMULATION` |
| **CINEMA** | `0.189` | `0.294` | `0.396` | `0.200` | `0` | `0` | `CLI_SIMULATION` |

- **Tổng kiểm toán bộ nhớ qua 18 bài test + 144 tổ hợp + 30× reset + 30× đổi 6 map:** `allocTotal = 18,594`, `destroyTotal = 18,592` (2 root mock), **`leakedInstances = 0`**.
- **Hồi quy `tools/build.py` (`perf_leak`):** `10` vòng `Lite/Cinema` 300f chiến đấu → `0 runtime Instance.new`, `parts = 1487/1564`, `connections = 121`.
- **Cần đo thực tế (`PENDING_STUDIO`):** Mở `build/TitanSync_LivingWorld080_QA.rbxlx` trong phiên Studio riêng để ghi `ROBLOX_PLAY` FPS/p95 thật trên Intel UHD Graphics.
