# GEMINI_080_CODEX_HANDOFF — Hồ Sơ Bàn Giao Alpha 0.8.0 (Gemini → Codex / Claude)

- **Worktree bàn giao:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_LIVINGWORLD080`
- **Nhánh Git:** `feature/gemini-livingworld080` (tạo từ nền đã xác minh `da63f58`; **chỉ commit cục bộ, 0 `git push`, 0 upload/publish**)
- **Cam kết cách ly tuyệt đối:** **0 dòng sửa** trong `Battle.luau`, `Host.server.luau`, `Play.client.luau`, `Config.luau`, `CombatWorld.luau`, `HeavyLocomotion.luau`, `MechActor.luau`, `PilotActor.luau`, `Deployment.luau`, `DropScene.luau`, `DropAir.luau`, `tools/build.py` và toàn bộ worktree khác (`TITAN_CLAUDE`, `TITAN_CODEX`, `TITAN_MASTER060`, `TITAN_HALONG_OCEAN`).

## 1. Các Điểm Nối Adapter Cho Codex & Claude
1. **`WorldDirector080` (`src/shared/WorldDirector080.luau`):** Nhận dữ liệu trận đấu từ `Host.server.luau` qua `director:updateSignals({ matchTime, bossPhase, cityDamageRatio, dangerLevel, matchEnded, ... })` và trả ra lịch sự kiện seeded có giới hạn ngân sách.
2. **`UrbanFlood080:queryWaterLevel(x, z)`:** API chỉ đọc cho hệ thống di chuyển/âm thanh robot & Kaiju của Claude (không can thiệp tốc độ di chuyển hay sát thương).
3. **`WorldHeightQuery080.sample(mapId, x, z)`:** API độ cao `height`, pháp tuyến đơn vị `(nx, ny, nz)` và độ dốc `slopeDeg` phục vụ hệ thống Foot IK của Claude trên đồi dốc **San Francisco** và chuyển tiếp biển→cảng→đồi của **Hong Kong**.
4. **`DestructionGen2_080:applyConfirmedImpact(ev)` & `WorldCombatAdapter070:dispatchEvent(...)`:** Bắt buộc `confirmed == true` từ server Claude; tự lộ nội thất (`InteriorUnderground080`), nghiêng tòa nhà trước khi sập và thông báo cạnh đường chặn cho AI.
5. **`DynamicMissions080` & `Aftermath080`:** Đều ở chế độ `proposalOnly = true` (không tự cộng tiền, không ghi DataStore); Codex chỉ cần đọc `getRewardProposal()` và `buildProposalReport()` khi gắn vào luồng kết thúc trận.
6. **`MilitarySupport080:onServerSupportVisualEvent(cue)`:** Chỉ nhận tín hiệu hình ảnh/đèn tìm kiếm môi trường từ server, không tính sát thương gameplay.

## 2. File Chơi Thử Độc Lập & Danh Mục Tài Sản
- **Place Roblox Studio QA 6 Map hợp nhất:** `build/TitanSync_LivingWorld080_QA.rbxlx` (`441,888 bytes`, 34 module, XML `<roblox version="4">`).
- **Catalog HTML cục bộ:** `art/world080/ASSET_CATALOG_080.html` (15 asset mới, 60 GLB, `allValidationPass = true`).
- **Đủ 16 báo cáo Alpha 0.8.0:** `reports/GEMINI_080_{BASELINE,PROGRESS,WORLD_DIRECTOR,DISASTER,RESCUE,MILITARY,OCEAN,DESTRUCTION,INTERIOR,MISSIONS,NEWMAPS,AUDIO,PERFORMANCE,TEST_RESULTS,ASSET_CATALOG,CODEX_HANDOFF}.md`.

## 3. Việc Cần Codex / Chủ Dự Án Thực Hiện Tiếp (`PENDING_STUDIO`)
1. Mở `build/TitanSync_LivingWorld080_QA.rbxlx` trong một phiên Roblox Studio riêng (tránh đụng 2 tiến trình Studio `21244`/`32660`), chạy Play Mode kiểm tra trực quan 6 map + 15 thiên tai + mất điện + ngập + 4 tầng Adaptive Quality và đo FPS/p95 thật trên Intel UHD Graphics.
2. Chụp ảnh `ROBLOX_PLAY` thực tế đối chiếu với 6 bảng 20/30 góc `[BLENDER_RENDER]` tại `renders/world080/`.
3. Khi chủ dự án cho phép upload lên Roblox Cloud, tải 60 GLB mới (`art/world080/exports/`) + 72 GLB 0.7.0 (`art/world070/exports/` & `art/halong_overhaul/exports/glb/`) và gán Asset ID.
4. Quyết định chọn điểm nối `WorldDirector080`, `WorldHeightQuery080`, `UrbanFlood080`, `DynamicMissions080` và `Aftermath080` khi gộp Alpha 0.8.0 vào nhánh tích hợp chính (tuyệt đối không ghi đè nhánh Claude).
