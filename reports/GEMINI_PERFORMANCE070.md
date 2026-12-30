# GEMINI_PERFORMANCE070 — Hiệu Năng, Stress Test & So Sánh Lite/Balanced/Cinema

> **LƯU Ý TRUNG THỰC:** Toàn bộ số liệu dưới đây là **`[MÔ PHỎNG CLI — LUNE]`** đo khi Blender rảnh CPU trên máy phát triển **Intel Core i5-12450H / Intel UHD Graphics / 16 GB RAM** (`reports/world070_benchmark.json`). **CHƯA có số đo FPS / FrameTime thực tế trên Roblox Studio Play Mode (`[CHỜ ROBLOX STUDIO PLAY]`)**.

## 1. Benchmark Mô Phỏng CLI — `WorldCombatAdapter070` (300 khung hình / mức)

| Mức chất lượng | Pool VFX | `p50` (ms) | `p95` (ms) | `p99` (ms) | Trung bình (ms) | Runtime `Instance.new` | Rò rỉ (`leaked`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Lite** | 72 | `0.328` | `0.468` | `0.522` | `0.331` | `0` | `0` |
| **Balanced** | 156 | `0.229` | `0.449` | `0.523` | `0.267` | `0` | `0` |
| **Cinema** | 280 | `0.279` | `0.529` | `0.654` | `0.318` | `0` | `0` |

## 2. Benchmark Hồi Quy Toàn Hệ Thống (`[MÔ PHỎNG CLI]`, CPU rảnh)
- **`tests/city_street070.luau` (8/8 PASS):**
  - Shanghai: `Lite p95 = 0.154ms` / `Cinema p95 = 0.317ms`.
  - New York: `Lite p95 = 0.272ms` / `Cinema p95 = 0.358ms`.
- **`tests/overnight070_benchmark_edges.luau` (8/8 PASS):**
  - Ha Long Ocean: `Lite p95 = 1.367ms`, `Balanced p95 = 1.725ms`, `Cinema p95 = 2.331ms`.
- **`tests/world070_master_suite.luau` (`W70_14`, `W70_15` — 15/15 PASS):**
  - Stress tổng hợp: **6 tòa nhà sập đồng thời + 60 phương tiện + 120 dân sơ tán + 20 sóng đại dương + lửa/khói dày** → **`runtimeAlloc = 0`**, **`leaked = 0 (3184/3184)`**.
- **`tools/build.py` (`perf_leak`):** 10 vòng `Lite/Cinema` chiến đấu 300f → `0 runtime Instance.new`, `parts = 1487/1564`, `connections = 121`.

## 3. Tính Nhất Quán Gameplay Giữa Lite & Cinema (`W70_12`)
- **Xác minh tự động:** `WorldTools070.verifyQualityParity(liteSnap, cinemaSnap)` trả về **`PASS` 100%** — cùng chuỗi va chạm tạo đúng trạng thái phá hủy (`Intact..Rubble`) và cờ chặn đường giống hệt nhau trên cả `Lite` và `Cinema`. Chỉ giảm mật độ hạt VFX và tần suất hiệu ứng phụ.

## 4. Việc Cần Đo Thực Tế Trong Roblox Studio (`[CHỜ ROBLOX STUDIO PLAY]`)
- Mở `build/TitanSync_World070_MasterQA.rbxlx` trong phiên Studio riêng (khi PID `32660` rảnh) và đo bằng MicroProfiler + HUD FPS tích hợp cho 3 map × 3 mức (`Lite / Balanced / Cinema`) trên Intel UHD Graphics để chốt mục tiêu `60 FPS PC / 30 FPS Mobile`.
