# BÁO CÁO HIỆU NĂNG, BỘ NHỚ & TỐI ƯU INTEL UHD 0.9.0 (`GEMINI_PERFORMANCE090`)

- **Phần cứng đo thực tế:** `Intel Core i5-12450H / Intel UHD Graphics / 16GB RAM / Windows`
- **Tệp dữ liệu gốc:** [`reports/world090_bench_cli.json`](world090_bench_cli.json) · [`reports/hongkong080_bench_cli.json`](hongkong080_bench_cli.json) · [`reports/halong_water_g5_bench_cli.json`](halong_water_g5_bench_cli.json) · [`art/world090/WORLD090_PIPELINE_MANIFEST.json`](../art/world090/WORLD090_PIPELINE_MANIFEST.json).
- **Cảnh báo trung thực (Section 17):** Mọi số liệu `ms` dưới đây mang nhãn **`[SIMULATION / CLI]`** (Lune runtime) và **KHÔNG dùng để suy ra FPS thực tế trong Roblox Studio**; FPS/MicroProfiler Studio thực chờ chạy trên `build/TitanSync_World090_QA.rbxlx`.

## 1. Ngân Sách EditableMesh & Bộ Nhớ Sau Khắc Phục P0 (`CityMeshPipeline090`)

| Bản đồ | Trước P0 (`TITAN_CITY_LOCAL080`) | Sau P0 (`TITAN_WORLD090`) | Tổng đỉnh / tam giác preview | Ước tính Mesh RAM | Kết quả tải quận |
|---|---|---|---|---:|---|
| **New York** | **7** EditableMesh mutable (vượt trần → mất `ny_empire_state`, `ny_blvd`) | **2** FixedSize super-chunks (`NY_Chunk_A`, `NY_Chunk_B`) | `14,109` v / `19,806` tris | `~1,011 KB` | **7/7 quận PASS** |
| **Shanghai** | **6** EditableMesh mutable (vượt trần → mất `sh_crosswalk_signals`) | **1** FixedSize super-chunk (`SH_Chunk_A`) | `8,819` v / `13,360` tris | `~648 KB` | **6/6 quận PASS** |
| **Hong Kong** | Chưa có local EditableMesh preview | **1** FixedSize super-chunk (`HK_Chunk_A`) | `5,660` v / `3,240` tris | `~322 KB` | **8/8 bộ CC0 PASS** |
| **Vịnh Hạ Long** | 20 voxel cũ + 12 EditableMesh lệch pivot | **1** FixedSize super-chunk (`HL_Chunk_A`) | `4,709` v / `8,788` tris | `~375 KB` | **13/13 (5 prop + 8 karst) PASS** |

- **Bất biến RAM (`World090StreamingManager`):** Tuyệt đối **chỉ 1 bản đồ trong RAM tại một thời điểm** (`mapsLoadedCount <= 1`), gọi `unloadAll()` đồng bộ trước khi tải map tiếp theo → qua **30× chuyển 4 bản đồ liên tục**, **`leakedInstances = 0 (28,945 / 28,945)`**, **`0 runtime Instance.new`** trong 100 va chạm + 540 khung mô phỏng!

## 2. Số Liệu Benchmark 3 Profile (`[SIMULATION — LUNE CLI]`, KHÔNG PHẢI ROBLOX STUDIO FPS)
- `tests/world090_living_earth_suite.luau` (`30×` đổi map + `100` va chạm + `180` khung/profile kèm nước động + phá hủy + giao thông):
  - **LITE:** `p50 = 1.350 ms`, `p95 = 5.526 ms`, `runtimeInstancesCreated = 0`, `shadows = false`, `maxParticles = 32`, `LOD0 < 110u`.
  - **BALANCED:** `p50 = 1.342 ms`, `p95 = 6.795 ms`, `runtimeInstancesCreated = 0`, `maxParticles = 84`, `LOD0 < 180u`.
  - **CINEMA:** `p50 = 1.069 ms`, `p95 = 5.444 ms`, `runtimeInstancesCreated = 0`, `maxParticles = 160`, `LOD0 < 260u`.
  *(Ghi chú: Trong phiên đo trên máy đang có tiến trình `blender PID 37776` & `RobloxStudioBeta PID 34084` của phiên khác chạy song song; khi đo riêng từng hệ thống lúc CPU rảnh ở `halong_water_g5` & `hongkong080`, `p95` đạt `1.09–2.95 ms`.)*
- `tools/build.py`: **EXIT 0** (`133` nguồn nhúng, `perf_leak` 10 vòng Lite/Cinema `0 runtime Instance.new`, `connections = 121`).
