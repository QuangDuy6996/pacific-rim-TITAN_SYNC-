# GEMINI_080_BASELINE — Kiểm Kê Hiện Trạng Trước Alpha 0.8.0

- **Ngày kiểm kê:** 2026-12-30
- **Worktree Alpha 0.8.0:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_LIVINGWORLD080`
- **Nhánh:** `feature/gemini-livingworld080` (tạo từ HEAD đã xác minh **`da63f58`** của `TITAN_HALONG_OCEAN`)
- **Nhánh Claude tham chiếu (chỉ đọc):** `TITAN_MASTER060` (`qa/claude-master060` @ `f703c00` — bàn giao Alpha 0.6.0, không chỉnh sửa)
- **Tình trạng tiến trình máy chủ cục bộ:** `RobloxStudioBeta` đang mở 2 tiến trình (`PID 21244`, `PID 32660` → **KHÔNG chạm Studio**); Blender 5.3 đang rảnh.
- **Kiểm kê tài sản kế thừa trong worktree:** `30 .blend`, `139 .glb`, `383 .png`, `29 .mp4`, `9 .rbxlx` QA.

## 1. Bảng Phân Loại Chức Năng Hiện Có (Đối Chiếu Trực Tiếp Mã Nguồn)

| Hệ thống / Thành phần | Tệp nguồn / Tài sản chính | Trạng thái | Kiểm chứng | Ghi chú cho Alpha 0.8.0 |
| :--- | :--- | :---: | :---: | :--- |
| **3 Bản đồ chính trong phố & vịnh (SH, NY, HL)** | `WorldShanghai.luau`, `WorldNewYork.luau`, `WorldHaLong.luau`, `CityArenaContract070.luau` | `IMPLEMENTED` | `CLI_VERIFIED` | Đủ đại lộ 76u, 2 đường vòng 38u, cầu vượt 38u, tiền tố `World_*`; chờ Studio Play. |
| **Camera Occlusion riêng client** | `CityOcclusion070.luau` | `IMPLEMENTED` | `CLI_VERIFIED` | `LocalTransparencyModifier`, 0 runtime alloc. |
| **Phá hủy 0.7.0 (8 trạng thái/9 vùng, xe 8 trạng thái, 5 prop)** | `WorldCombatAdapter070.luau`, `LocalizedDestruction060.luau` | `IMPLEMENTED` | `CLI_VERIFIED` | Nâng cấp thành Phá hủy Thế hệ 2 (`DestructionGen2_080`: nghiêng có điều kiện, budget throttle, nội thất lộ khi vỡ). |
| **Giao thông 3 tầng & Dân thường 10 hành vi** | `WorldCombatAdapter070.luau`, `CitySimulation.luau` | `IMPLEMENTED` | `CLI_VERIFIED` | Mở rộng sang Cứu hộ quy mô lớn (`RescueEvacuation080`) & phản ứng ngập/mất điện. |
| **Thời tiết 10 preset & 20 VFX chất liệu** | `WeatherLighting070.luau`, `CinematicVFX070.luau` | `IMPLEMENTED` | `CLI_VERIFIED` | Tích hợp vào `WorldDirector080`, `DisasterSystem080` & `ArtDirection080`. |
| **Đại dương Vịnh Hạ Long (độ sâu 27u, 8 pha drop + UrbanLanding)** | `HaLongBathymetry`, `HaLongOceanEngine`, `HaLongDropFXBridge` | `IMPLEMENTED` | `CLI_VERIFIED` | Mở rộng `OceanGen2_080` (sóng phản xạ bờ, đục vùng cảng, đẩy nước khi vật lộn). |
| **40 nhóm Đường phố & Công cụ sinh/kiểm định** | `StreetAssetCatalog070.luau`, `WorldTools070.luau` | `IMPLEMENTED` | `CLI_VERIFIED` | Giữ nguyên, tái sử dụng trong ma trận 120+ trạng thái 0.8.0. |
| **Blender Modular 070 + 3 Bảng 12 góc** | `ModularWorld070_Pack.blend`, 24 GLB (`12-tri COL`), 3 boards | `IMPLEMENTED` | `CLI_VERIFIED` | Mở rộng lên 20 góc/map, thêm 10 quân đội hỗ trợ + 4 nội thất + HTML catalog. |
| **World Director thời gian thực (`NORMAL..AFTERMATH`)** | *(mới 0.8.0)* `src/shared/WorldDirector080.luau` | `NOT_STARTED` | — | Ưu tiên P1 (`080-M02`). |
| **Mạng điện mất điện lan tỏa (`POWERED..RESTORING`)** | *(mới 0.8.0)* `src/client/PowerGrid080.luau` | `PARTIAL` | `CLI_VERIFIED` | Mới có zone tắt/bật cơ bản ở 0.5/0.6; cần máy trạng thái 5 cấp lan truyền & nguồn bệnh viện. |
| **Ngập lụt thành phố động + API độ sâu cho Claude** | *(mới 0.8.0)* `src/client/UrbanFlood080.luau` | `NOT_STARTED` | — | Ưu tiên P1 (`080-M02`). |
| **15 Thiên tai có báo trước & bản Lite** | *(mới 0.8.0)* `src/client/DisasterSystem080.luau` | `NOT_STARTED` | — | Ưu tiên P1/P2 (`080-M02`). |
| **Quân đội hỗ trợ môi trường (10 loại + Blender)** | *(mới 0.8.0)* `MilitarySupport080.luau`, `MilitarySupport080_Pack.blend` | `NOT_STARTED` | — | Ưu tiên P2 (`080-M03`, `080-M07`). |
| **Cứu hộ & sơ tán (9 khu + 8 vai NPC)** | *(mới 0.8.0)* `src/client/RescueEvacuation080.luau` | `PARTIAL` | `CLI_VERIFIED` | Nâng từ sơ tán cơ bản lên 9 khu cứu hộ + 8 vai trò NPC + crowd LOD. |
| **Hệ sinh thái môi trường (Hạ Long & Đô thị)** | *(mới 0.8.0)* `src/client/Ecosystem080.luau` | `PARTIAL` | `CLI_VERIFIED` | Đã có chim biển ở QA Hạ Long; cần đàn cá, rong, chim mái nhà, hơi nước, cửa cuốn. |
| **Thế giới dưới lòng đất & Nội thất 4 loại tòa nhà** | *(mới 0.8.0)* `InteriorUnderground080.luau`, `InteriorUnderground080_Pack.blend` | `NOT_STARTED` | — | Ưu tiên P2 (`080-M04`, `080-M07`). |
| **20 Nhiệm vụ môi trường động (VI + EN)** | *(mới 0.8.0)* `src/shared/DynamicMissions080.luau` | `NOT_STARTED` | — | Ưu tiên P1 (`080-M04`), chỉ đề xuất thưởng, không sửa server. |
| **Thế giới sau trận (Aftermath) & Báo cáo đề xuất** | *(mới 0.8.0)* `src/client/Aftermath080.luau` | `NOT_STARTED` | — | Ưu tiên P2 (`080-M03`), không ghi DataStore. |
| **Âm thanh môi trường 3D & Occlusion/Underwater** | *(mới 0.8.0)* `src/client/EnvAudio080.luau` | `PARTIAL` | `CLI_VERIFIED` | Nâng cấp từ `EnvAudio.luau` lên hệ thống spatial, giới hạn số kênh, ưu tiên & dưới nước. |
| **Tối ưu 4 tầng `ULTRA_LITE..CINEMA` + Hysteresis** | *(mới 0.8.0)* `src/client/AdaptiveQuality080.luau` | `PARTIAL` | `CLI_VERIFIED` | Nâng cấp từ 3 tầng lên 4 tầng + thang giảm 7 bước có hysteresis. |
| **3 Bản đồ mới: Tokyo, Hong Kong, San Francisco (+ IK Slope API)** | `WorldTokyo080`, `WorldHongKong080`, `WorldSanFrancisco080`, `WorldHeightQuery080` | `NOT_STARTED` | — | Ưu tiên P3 (`080-M05`, `080-M08`) sau khi nền P0–P2 vững chắc. |
| **Kiểm thử trực tiếp Roblox Studio Play / FPS thật** | `build/TitanSync_World070_MasterQA.rbxlx` → `TitanSync_LivingWorld080_QA.rbxlx` | `BLOCKED` | `PENDING_STUDIO` | 2 phiên Studio (`21244`, `32660`) đang hoạt động; không chiếm quyền Studio, bàn giao QA place cho Codex/Chủ dự án. |

## 2. Lỗi Cũ Cần Giữ Sạch
- Không phát hiện lỗi hồi quy trên `da63f58` (`15/15` World070, `8/8` CityStreet070, `18/18` HaLong, `30/30` T01–T30, `tools/build.py` EXIT 0).
- Luôn tuân thủ khóa `build/TitanSync.rbxlx` & `reports/tests.txt` không commit, `0` `git push`, `0` sửa file Claude.
