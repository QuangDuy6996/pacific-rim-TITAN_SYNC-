# BÁO CÁO KIỂM THỬ QA & HƯỚNG DẪN CHẠY ROBLOX STUDIO PLAY (`GEMINI_STUDIO_QA090`)

- **Bản build QA độc lập 0.9.0:** [`build/TitanSync_World090_QA.rbxlx`](../build/TitanSync_World090_QA.rbxlx) (`1,514,070` bytes, chuẩn XML `<roblox version="4">`, tạo bằng [`tools/export_world090_qa.luau`](../tools/export_world090_qa.luau)).
- **Trạng thái kiểm định trung thực (Section 18 & 19):**
  - `[SIMULATION / CLI]`: **PASS 100%** (`world090_living_earth_suite` **7/7 PASS**, `hongkong080_master_suite` **6/6 PASS**, `halong_realism_g1_g5` **6/6 PASS**, `livingworld080_master_suite` **18/18 PASS**, `world070_master_suite` **15/15 PASS**, `world050` **PASS**, `tools/build.py` **EXIT 0** với `133` nguồn nhúng).
  - `[LOCAL EDITABLEMESH PREVIEW]`: Nhúng đầy đủ 5 super-chunk `W090` (`NY_Chunk_A`, `NY_Chunk_B`, `SH_Chunk_A`, `HK_Chunk_A`, `HL_Chunk_A`) và giải mã hợp lệ trong `W090_T01` (`0` tràn số, `0` vượt slot).
  - `[ROBLOX STUDIO PLAY]`: **`PENDING / BLOCKED`** — Phiên làm việc hiện không có Roblox Studio MCP và phiên `RobloxStudioBeta PID 34084` đang chạy `TITAN_CLAUDE_INTEGRATION080` của Claude (không được đóng hay chiếm dụng). **Tuyệt đối không ghi Studio PASS khi chưa chạy Play thật.**

## 1. Hướng Dẫn Chạy Nghiệm Thu Trực Tiếp Trên `build/TitanSync_World090_QA.rbxlx`
1. Mở trực tiếp `build/TitanSync_World090_QA.rbxlx` bằng một phiên Roblox Studio riêng (không đóng phiên của Claude).
2. Bấm **Play (F5)** → thanh **World090 QA Menu** hiện ở góc trên trái cung cấp đầy đủ công cụ kiểm thử:
   - **`Map Next`:** Chuyển lần lượt **NewYork → Shanghai → HongKong → HaLong** (kiểm tra trên dòng telemetry `Slots=2/2` ở NY, `Slots=1/2` ở SH/HK/HL, xác nhận `ny_empire_state`, `ny_blvd`, `sh_crosswalk_signals` xuất hiện đầy đủ và không còn khối lơ lửng!).
   - **`Weather`:** Duyệt đủ 10 preset (`ClearMorning..EmergencyBlackout`), kiểm tra độ rõ silhouette robot & tông màu riêng từng map.
   - **`Profile`:** Chuyển `LITE / BALANCED / CINEMA` và đọc trực tiếp `p50/p95 ms` + `FPS` thật từ Heartbeat & MicroProfiler (`Ctrl+F6`).
   - **`Real/FB`:** Bật/tắt lớp `W090_EditablePreview_*` để đối chiếu trực tiếp mesh thật với lớp fallback đa khối trên cùng góc máy.
   - **`Cam 1..8`:** Chụp ảnh Play thật các góc tiêu chuẩn (Overview, Eye-Level, Shoulder, Low-Up, Street/Water, Closeup, Combat Zone, Traffic/Boat) để đối chiếu với các bảng `[BLENDER RENDER]`.
   - **`Fl8 Punch` / `WaterDrop` / `Reset`:** Kiểm tra phá hủy đúng tầng 8, sóng nước vương miện và dọn sạch không tăng bộ nhớ.

## 2. Bảng Đối Chiếu Hình Ảnh Blender Hiện Có vs Ảnh Play Chờ Chụp

| Bản đồ | Ảnh `[BLENDER RENDER]` đã kiểm định trực tiếp | Ảnh `[ROBLOX STUDIO PLAY]` | Khoảng cách chất lượng cần chú ý sau khi nhập |
|---|---|---|---|
| **New York** | `NewYork_12Shot_Polish080.png`, `Z4_NewYork_6Shots_Board.png` | `[PENDING]` | `Local EditableMesh Preview` dùng màu đỉnh (`COLOR_0`) nên thiếu bóng gương/normal PBR của `SurfaceAppearance` cho tới khi duyệt upload `*_W090_OPT.glb`. |
| **Shanghai** | `Shanghai_12Shot_Polish080.png`, `Z4_Shanghai_6Shots_Board.png` | `[PENDING]` | Giống NY: cần upload Cloud + `SurfaceAppearance` để giữ phản xạ kính Lục Gia Chủy ngang chuẩn Blender. |
| **Hong Kong** | `HK2_4HeroFrames_Board.png`, `HK3_3LightingPresets_Strip.png`, `HK2_BeforeAfter_CentralHarbour.png` | `[PENDING]` | 8 bộ asset gốc CC0 (`32 GLB`) + 5 PBR CC0 đã sẵn sàng upload Cloud để thay thế fallback/vertex-color preview. |
| **Vịnh Hạ Long** | `HaLong_12Shot_Polish080.png`, `G2_G4_HaLong_3Angles_Board.png`, `G4_HaLong_Water_Dynamics_BlenderPreview.mp4` | `[PENDING]` | 24 đảo karst + 5 bộ prop cong CC0 (`116 GLB`) đã sẵn sàng upload Cloud; lưới nước động `HaLongDynamicWater080` chạy ngay trong Play. |
