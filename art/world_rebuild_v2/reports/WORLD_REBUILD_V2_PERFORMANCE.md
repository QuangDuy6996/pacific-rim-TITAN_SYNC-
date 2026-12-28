# TITAN SYNC — WORLD REBUILD V2: BÁO CÁO HIỆU NĂNG & NGÂN SÁCH TÀI NGUYÊN
**Cấu hình máy phát triển:** Intel Core i5-12450H | Intel UHD Graphics | RAM 16 GB | Windows  
**Mục tiêu thiết kế:** 60 FPS ổn định trên PC phổ thông • 30 FPS ổn định trên Mobile

> [!WARNING]
> **Trung thực đo đạc FPS:**
> Chưa thực hiện đo FPS trực tiếp bên trong Roblox Studio Live Profiler / Mobile Emulator trong phiên này (do 2 phiên `RobloxStudioBeta` đang hoạt động riêng trên máy và không kết nối MCP). **Không tự bịa số FPS.** Toàn bộ bảng dưới đây là **số liệu kiểm đếm thực tế từ CLI (Lune, Luau, Blender)** kèm danh sách bài đo Studio cần Codex / người dùng chạy nghiệm thu.

---

## 1. Kiểm đếm Thực tế Các Bản Roblox QA V2 (`.rbxlx` — Measured via Lune)

Nguồn đo: `art/world_rebuild_v2/roblox/roblox_v2_metrics.json` và `tools/build.py` (`perf_leak` + `world_matrix050`).

| Place QA V2 | Tổng Part | Part Hiển thị | Part Đổ bóng (`CastShadow`) | Đèn Đổ bóng | Hiệu ứng Lighting | Runtime `Instance.new` (300f combat) | Rò rỉ qua 30x Rematch |
|---|---:|---:|---:|---:|---:|---:|---:|
| `build/QA_Shanghai_V2.rbxlx` | 1,112 | 1,098 | 0 | 0 | 4 (`Atmosphere`, `Bloom`, `CC`, `SunRays`) | **0** | **0** |
| `build/QA_HaLong_V2.rbxlx` | 487 | 475 | 0 | 0 | 4 (`Atmosphere`, `Bloom`, `CC`, `SunRays`) | **0** | **0** |
| `build/QA_NewYork_V2.rbxlx` | 957 | 942 | 0 | 0 | 4 (`Atmosphere`, `Bloom`, `CC`, `SunRays`) | **0** | **0** |
| `build/TitanSync_WorldLab_V2.rbxlx` | 1,112 | 1,098 | 0 | 0 | 4 (`Atmosphere`, `Bloom`, `CC`, `SunRays`) | **0** | **0** |

- **Kiểm tra bộ nhớ & kết nối (`perf_leak` trong `tools/build.py`):** 10 vòng lặp Lite/Cinema liên tiếp → `0 runtime Instance.new` trong 300 khung hình chiến đấu, `parts = 1142/1219`, `connections = 121` ổn định tuyệt đối.
- **Kiểm tra Ma trận 2,160 tổ hợp (`tests/world_matrix050.luau`):** `PASS = 1,908`, `FILTERED_DESIGN = 252`, `FAIL = 0`, `runtimeNew = 0`; 100x đổi thời tiết/thời gian, 50x chu kỳ phá hủy/dọn mảnh vỡ, 30x tái đấu sạch hoàn toàn.

---

## 2. Ngân sách Mesh & Texture Blender V2 (Tối ưu cho Intel UHD & Mobile)

- **Độ phân giải Texture PBR:** Chuẩn hóa toàn bộ 38 bản đồ PBR ở mức **`512×512 PNG`** (~150–450 KB/map) thay vì 4K lãng phí VRAM, giữ sắc nét ở góc nhìn gameplay/người đi bộ nhưng tiết kiệm ~85% bộ nhớ GPU trên thiết bị Mobile 3–4 GB RAM.
- **Mức tam giác Hero Mesh & LOD1:**
  - Tổng tam giác **11 Hero Landmarks ở LOD0:** `27,882 tris` (trung bình `2,535 tris`/landmark; lớn nhất là `BrooklynBridge_V2` = `6,684 tris`, vẫn thấp hơn rất nhiều giới hạn `10,000 tris` của Roblox `MeshPart`).
  - Tổng tam giác **11 Hero Landmarks ở LOD1 (Decimate 0.42):** `11,698 tris` (**giảm 58.0%** khi ở xa!).
  - **Collision Proxy (`_COL.fbx`):** chỉ **12 tris/asset** (132 tris tổng cộng cho cả 11 công trình) giúp giảm tối đa tải Broadphase Physics của Roblox Engine.
- **Tối ưu Chế độ Lite trong `WorldKit.applyAtmosphereFX`:**
  - Khi `lite == true`, hệ thống tự động tắt `BloomEffect`, tắt `SunRaysEffect`, tắt `Clouds`, đặt `Atmosphere.Glare = 0`, tắt hạt mưa 3 lớp (`ParticleEmitter.Enabled = false`), giữ nguyên ánh sáng định hướng và tầm nhìn mục tiêu rõ ràng!

---

## 3. Hạng mục Đo Hiệu năng Thực tế Còn Chờ trong Roblox Studio

Để xác nhận đạt chuẩn **PC 60 FPS / Mobile 30 FPS**, Codex / người dùng cần mở từng place `build/QA_*_V2.rbxlx` trong Studio và đo bằng `MicroProfiler` + `Shift+F5` theo biểu mẫu:
1. **PC Desktop (1920×1080 & 1366×768):** đo 60 giây đi dọc tuyến chơi ở cả `Cinema` và `Lite`, ghi `Avg FPS`, `Frame Time p95 (ms)`, `Draw Calls`, `GPU Memory (MB)`.
2. **Mobile Emulator (844×390 iPhone / 800×360 Android):** đo 60 giây ở preset `Lite`, xác nhận `FPS ≥ 30` và không giật khung hình khi bật/tắt mưa, blackout hoặc phá hủy công trình.
3. **Rematch Soak Test trong Studio:** chạy 3 ván tái đấu liên tiếp, xác nhận `Instance Count` và `Lua Heap` không trôi tăng.
