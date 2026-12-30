# GEMINI_INTEGRATION070 — Hợp Đồng Tích Hợp Với Claude & Codex (0 Chỉnh Sửa File Lõi)

## 1. Cam Kết Cách Ly Mã Nguồn Tuyệt Đối
- **0 dòng chỉnh sửa** trên toàn bộ danh sách file của Claude & Codex: `Battle.luau`, `Host.server.luau`, `HeavyLocomotion.luau`, `MechActor.luau`, `PilotActor.luau`, `PilotMoves.luau`, `CockpitLive.luau`, `Deployment.luau`, `DropScene.luau`, `DropAir.luau`, `Play.client.luau`, `CombatWorld.luau`, `Config.luau`, `tools/build.py`.
- **0 thay đổi giao thức `RemoteEvent`** và **0 thay đổi thư mục worktree khác** (`TITAN_CLAUDE`, `TITAN_CODEX`, `TITAN_MASTER060`, `TITAN_WORLD060`, `TITAN_ASSETLAB060`).
- **Tương thích `CameraClear.luau`:** Giữ nguyên tiền tố thư mục bản đồ `World_Shanghai_Dock07`, `World_NewYork_Manhattan`, `World_HaLong_Bay`; giữ thông thoáng 4 vị trí pylon `{±62, ±55}` và tuyến đoàn xe `Z=90`.

## 2. Điểm Nối Đề Xuất Cho Claude (`CombatWorld.luau` & `DropAir.luau`)
1. **Nối thẳng `WorldCombatAdapter070` qua `CombatWorld.attach(adapter)`:**
   - `WorldCombatAdapter070` triển khai sẵn cả hàm chuẩn Alpha 0.7.0 `adapter:dispatch(evType, payload15Fields)` (đủ 11 sự kiện PHẦN 10 + 15 trường + `confirmed == true` gate + chống trùng `eventId` + chống spam ghì tường `0.22s`) **LẪN** cầu tương thích ngược `adapter:dispatchEvent(legacyPayload)` khớp trực tiếp `CombatWorld.luau` hiện tại của Claude (`W70_06` PASS).
2. **Dùng hợp đồng địa hình phố `src/shared/CityArenaContract070.luau`:**
   - Claude đọc `CityArenaContract070.get(mapName)` để lấy 6 điểm đáp thông trời `R ≥ 28u`, danh sách collider công trình, đường dẫn đi vòng khi tòa nhà sập (`findPath(mapName, fromNode, toNode, blockedEdges, 34)`).
3. **Dùng cầu trực thăng thả robot `HaLongDropFXBridge.luau`:**
   - Giữ nguyên `CONTRACT_STAGES` = **8 pha hàng hải chuẩn** (`AI_SHARED/NEXT_STEPS.md`) và hỗ trợ thêm pha **`UrbanLanding`** cho màn đáp xuống phố Thượng Hải / New York (`W70_11` PASS).
4. **Hải chiến mở rộng trên `HaLongOceanEngine.luau`:**
   - Gọi `ocean:onMechWaterFall(pos, dir, mass)`, `ocean:onKaijuDive(pos, dir, speed)`, `ocean:onKaijuEmerge(pos, dir, mass)` từ sự kiện gameplay.

## 3. Kiểm Định Chéo Hồi Quy
- `tools/build.py`: **EXIT 0** (nhúng `90` nguồn, toàn bộ Combat/Boss/Solo/Dual/Reactor/HUD/AnimFX/`perf_leak` PASS).
- `tests/world050.luau`: **PASS** (3 map, 27 marker, NYC 3-geometry, Shanghai 3-signal LOS, HaLong wave-reveal LOS).
- `tests/city_street070.luau`: **8/8 PASS**; `tests/world070_master_suite.luau`: **15/15 PASS**; `tests/halong_ocean_overhaul.luau`: **18/18 PASS**; `tests/world060_destruction_t01_t30.luau`: **30/30 PASS**; `tests/allmaps070_integration.luau`: **PASS**; `tests/overnight070_benchmark_edges.luau`: **8/8 PASS**.
