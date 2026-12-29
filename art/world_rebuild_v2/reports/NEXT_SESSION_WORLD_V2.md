# NEXT SESSION — WORLD REBUILD V2 (TITAN_WORLD050 / feature/world050)

## 1. Trạng thái hiện tại đã hoàn thành
Toàn bộ chiến dịch **Environment Rebuild V2** cho 3 chiến trường cốt lõi (**Thượng Hải**, **Vịnh Hạ Long**, **New York**) đã hoàn tất từ M00 đến M50 trong worktree `TITAN_WORLD050` (nhánh `feature/world050`):
- **Thượng Hải (`8.5/10` Blender V2 / `6.3/10` Roblox Native Fallback):** `Shanghai_Rebuild_V2.blend`, 6 góc Cycles, `Shanghai_Before_After.png`, `Shanghai_Blender_Roblox.png`, `Shanghai_Gameplay_V2.mp4`, 4 hero LOD0/LOD1/COL, `build/QA_Shanghai_V2.rbxlx`.
- **Vịnh Hạ Long (`8.3/10` Blender V2 / `5.8/10` Roblox Native Fallback):** `HaLong_Rebuild_V2.blend`, 6 góc Cycles, `HaLong_Before_After.png`, `HaLong_Blender_Roblox.png`, `HaLong_Gameplay_V2.mp4`, 3 hero LOD0/LOD1/COL, `build/QA_HaLong_V2.rbxlx`.
- **New York (`8.9/10` Blender V2 / `6.0/10` Roblox Native Fallback):** `NewYork_Rebuild_V2.blend`, 6 góc Cycles, `NewYork_Before_After.png`, `NewYork_Blender_Roblox.png`, `NewYork_Gameplay_V2.mp4`, 4 hero LOD0/LOD1/COL, `build/QA_NewYork_V2.rbxlx`.
- **Thư viện chung & World Lab:** `Environment_Asset_Library_V2.blend`, 38 texture PBR `512×512`, `build/TitanSync_WorldLab_V2.rbxlx`, 100% PASS toàn bộ kiểm thử `tools/build.py`, `world050.luau`, `world_matrix050.luau`.

## 2. Bước tiếp theo ưu tiên cho phiên sau
1. **Upload & Import Asset thật vào Roblox Studio (chờ lệnh cho phép của người dùng):**
   - Dùng gói `art/world_rebuild_v2/exports/*_LOD0.glb` và `art/world_rebuild_v2/textures/v2_*.png` upload vào tài khoản Roblox → gắn `MeshId` + `SurfaceAppearance` vào `WorldShanghai.luau`, `WorldHaLong.luau`, `WorldNewYork.luau` để đưa chất lượng thực tế trong Roblox Studio lên ngang chuẩn Blender V2 (`≥ 8.0/10`).
2. **Đo hiệu năng thực tế trong Roblox Studio:**
   - Mở `QA_Shanghai_V2.rbxlx`, `QA_HaLong_V2.rbxlx`, `QA_NewYork_V2.rbxlx` đo `Avg FPS`, `p95 frame time (ms)` trên PC (1920×1080) và Mobile Emulator (844×390 Lite).
3. **Tinh chỉnh nhỏ phát hiện từ tự kiểm ảnh:**
   - Kéo sâu chân móng cầu Đông của `BrooklynBridge_V2` từ `Z = -1` xuống `Z = -6` cho ngập hoàn toàn dưới mặt sông East River (`Z = -4`).
   - Nâng cấp vòng bọt chân Hòn Trống Mái sang viền bọt mềm có alpha gradient khi đưa vào `SurfaceAppearance` / `Decal` của Roblox.
   - Đợi hợp nhất rig Jaeger/Kaiju của Claude thay thế khối scale proxy trong các bản QA.
