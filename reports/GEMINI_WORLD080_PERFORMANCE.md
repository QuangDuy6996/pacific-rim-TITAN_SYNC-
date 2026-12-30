# TITAN SYNC ALPHA 0.8.0 — PERFORMANCE ENGINEERING & BENCHMARK REPORT (M18 + M20)

- **Worktree / Branch:** `TITAN_WORLD080` / `feature/world080` (`fca65cc`)
- **Máy đo chuẩn:** Intel Core i5-12450H · Intel UHD Graphics · RAM 16 GB · Windows
- **CHÍNH SÁCH TRUNG THỰC HIỆU NĂNG:**
  - Mọi con số đo phía dưới là **`[CLI_SIMULATION]`** chạy khi Blender IDLE (0 tiến trình render nền).
  - **KHÔNG** quy đổi thời gian chạy CLI thành FPS Roblox Studio!
  - Hiệu năng **`ROBLOX STUDIO PLAY` FPS thực tế:** **`NOT VERIFIED`** (3 phiên `RobloxStudioBeta` bên ngoài `PID 22096/32660/34760` đang mở — bị cấm chạm vào).

---

## 1. Kiến trúc Tối ưu M18 (`src/client/PerfManager080.luau`)

| Cơ chế | Triển khai thực tế | Tác dụng trên Intel UHD / Mobile |
|---|---|---|
| **Spatial Partition Chunk Grid** | Chia lưới ô `64u × 64u` (`chunkKeyFor`) | Rút ngắn tìm kiếm cụm đối tượng theo vùng |
| **LOD Hysteresis** | 4 mức `LOD0 / LOD1 / LOD2 / Culled` kèm biên trễ `14..24u` | Chặn nhấp nháy mesh khi camera đứng sát ranh giới LOD |
| **Close-Up Hero Detail Guard** | Khóa `LOD0` cho vật thể Hero trong bán kính `<= 90u` | Bảo toàn chi tiết cận cảnh ngay cả khi hạ cấp chất lượng |
| **Strict Object/VFX Pooling** | Ép trần cố định trên `HaLongOcean080` (`24..84`), `TimedVFX080` (`32..128`), `StructuralDestruction080` (`45..160`) | Loại bỏ `Instance.new` liên tục và tăng trưởng bộ nhớ vô hạn |
| **Zero-Humanoid Crowds** | `CivilianCrowd080` dùng cụm mô phỏng (`humanoidCount = 0`) | Giảm đột biến CPU của Humanoid physics trên Mobile/iGPU |
| **Batching & Table Reuse** | Dùng `scratchParts` / `scratchCFrames` + `workspace:BulkMoveTo` | Giảm GC churn mỗi khung hình |
| **Distant Tick Throttling & Spread Load** | Cập nhật vật thể xa mỗi `0.05..0.25s`, nạp dần `6..18` tác vụ/khung | Tránh khựng khung hình khi đổi bản đồ |

---

## 2. Ngân sách 4 Mức Chất Lượng (`Lite / Balanced / Cinema / Ultra`)

| Thông số | Lite (Mobile / iGPU thấp) | Balanced (Intel UHD chuẩn) | Cinema (PC tầm trung) | Ultra (PC mạnh) |
|---|---:|---:|---:|---:|
| `LOD0 -> LOD1 -> LOD2` (studs) | `110 / 260 / 540` | `165 / 360 / 760` | `230 / 480 / 980` | `290 / 600 / 1250` |
| `VFX Pool Cap` | `32` | `64` | `96` | `128` |
| `Debris Pool Cap` | `45` | `85` | `120` | `160` |
| `Ocean FX Pool Cap` | `24` | `48` | `64` | `84` |
| `Max Dynamic Lights` | `8` | `16` | `28` | `40` |
| `Distant Tick Interval` | `0.25 s` | `0.14 s` | `0.08 s` | `0.05 s` |

---

## 3. So sánh Phương pháp Render Đại dương Hạ Long (M07 — `HaLongOcean080.RENDER_METHOD_COMPARISON`)

| Phương pháp | Vai trò trong 0.8.0 | Độ đẹp (1–10) | Trọng số CPU/iGPU | Phản chiếu bầu trời | Lõm/đẩy nước cục bộ | Kết luận chọn |
|---|---|---:|---:|:---:|:---:|---|
| **`TerrainWater`** | **Mặt biển chính (`Y=13.02u`)** | `8.6` | Thấp (`1.8`) | Có | Không | **CHỌN LÀM NỀN CHÍNH** trong Roblox Studio |
| **`PooledParticleLayers`** | **Tầng tương tác chiến đấu (10 hành động)** | `8.8` | Rất thấp (`1.1`) | Không | Có (bọt, cột, vòng sóng) | **CHỌN KẾT HỢP** cùng `TerrainWater` |
| **`SkinnedEditableMesh`** | Dự phòng sóng cục bộ / vết lõm downwash | `7.4` | Trung bình (`3.2`) | Kém (thiếu PBR normal) | Có | Dự phòng cục bộ — không dùng làm mặt biển toàn map |

---

## 4. Kết quả Stress Test & Benchmark `[CLI_SIMULATION]` (Blender IDLE — `reports/world080_overhaul_bench_cli.json`)

| Bài kiểm tra Stress (M20) | Chỉ tiêu bắt buộc | Kết quả thực đo | Trạng thái |
|---|---|---|---|
| **Đổi bản đồ liên tiếp** | 30 lần (`HaLong / Shanghai / NewYork`) | `30/30`, **`0` root rò rỉ**, `1910.6 ms` tổng CLI | `PASS` (`CLI_SIMULATION`) |
| **Tái đấu / Reset trận** | 30 lần liên tiếp | `30/30` trạng thái phá hủy/prop/nước khôi phục sạch | `PASS` (`CLI_SIMULATION`) |
| **Va chạm công trình** | 100 cú đấm/ném (8 bộ phận, cấp 0..7) | `100/100`, **`3.31 ms`** tổng CLI, debris `56/120` | `PASS` (`CLI_SIMULATION`) |
| **Rơi / tác động nước** | 100 cú (10 hành động nước) | `100/100`, active `48/48`, evicted `46`, mist tối đa `0.420` | `PASS` (`CLI_SIMULATION`) |
| **Phá prop nhỏ/vừa** | 100 cú qua đủ 13 loại prop × 4 mức lực | `100/100`, **`0` vụ nổ vô lý** | `PASS` (`CLI_SIMULATION`) |
| **Chuyển thời tiết** | 20 lần qua đủ 12 preset | `20/20`, night rim tối thiểu `0.62` | `PASS` (`CLI_SIMULATION`) |
| **Đổi mức đồ họa** | 10 lần qua 4 mức (`Lite..Ultra`) | `10/10`, Close-Up Hero khóa `LOD0` | `PASS` (`CLI_SIMULATION`) |
| **Hồi quy `tests/perf_leak`** | 10 vòng Lite/Cinema, 300 khung chiến đấu | `0 runtime Instance.new`, `parts=1513/1590`, `connections=121` | `PASS` (`CLI_SIMULATION`) |
| **Hồi quy `LivingWorld080`** | 18/18 bài (ma trận 144 tổ hợp + 4-tier) | **`18/18 PASS`**, `leaked=0 (18867/18867)` | `PASS` (`CLI_SIMULATION`) |
| **Hồi quy `World070`** | 15/15 bài | **`15/15 PASS`**, `leaked=0 (3184/3184)` | `PASS` (`CLI_SIMULATION`) |
| **Roblox Studio Play FPS** | Đo thực tế trên Studio Play (60 FPS PC / 30 FPS Mobile) | Chưa mở Studio do 3 phiên ngoài đang chạy | **`NOT VERIFIED`** |
