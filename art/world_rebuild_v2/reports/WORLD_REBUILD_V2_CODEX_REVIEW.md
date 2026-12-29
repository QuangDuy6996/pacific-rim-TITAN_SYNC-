# TITAN SYNC — WORLD REBUILD V2: BÁO CÁO BÀN GIAO CHO CODEX NGHIỆM THU
**Người thực hiện:** Gemini (Trưởng nhóm Môi trường & Thế giới 3D)  
**Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050` | **Nhánh:** `feature/world050`

---

## 1. Xác nhận Bảo vệ Quyền Sở hữu & Không Xung đột

- **KHÔNG chỉnh sửa bất kỳ tệp nào thuộc Claude hoặc Codex:**
  - Nguyên vẹn 100%: `Battle.luau`, `Rig.luau`, `HeroRig.luau`, `AnimMath.luau`, `Effects.luau`, `Cinematic.luau`, `Record.luau`, `Trade.luau`, `Journal.luau`, `Play.client.luau`, `Port.luau`, `Hud.luau`, `src/server/*`, `tools/build.py`.
  - Nguyên vẹn 100% ảnh gốc đối chứng tại `..\World050_4ee7339\`.
  - Không đụng vào 2 tiến trình `RobloxStudioBeta` đang mở trên máy; không `git push`, không merge `master`, không upload/publish Roblox.
- **Chỉ nâng cấp 4 module môi trường độc lập thuộc phạm vi World:**
  - `src/client/WorldKit.luau` (thêm `applyAtmosphereFX`, `addVariedWindows`, `addOrganicTree`)
  - `src/client/WorldShanghai.luau`, `src/client/WorldHaLong.luau`, `src/client/WorldNewYork.luau` (nâng cấp hình khối native V2 + Lighting FX, giữ nguyên 100% tọa độ spawn `(0, 47)`, đoàn xe `Z=90`, Boss `(0, -111)`, 4 trụ neo `(±62, ±55)`, 27 markers cho Claude và chữ ký API `build/update/reset`).

---

## 2. Kết quả Kiểm thử Tự động (100% PASS)

1. `..\kit\python.exe -X utf8 tools/build.py`: **PASS 100%** (51 nguồn nhúng, tất cả kiểm thử combat/networking/HUD/AnimMath/perf_leak PASS — `0 runtime Instance.new` trong 300f combat).
2. `..\kit\luau.exe tests/world050.luau`: **PASS** (3 bản đồ, 27 markers, 6 bài thử hình học không gian NYC, tầm nhìn 3 tín hiệu đoàn xe Thượng Hải, tầm nhìn khe đảo sóng Leviathan & mặt nước Hạ Long).
3. `lune run tests/world_matrix050`: **PASS** (`PASS = 1,908`, `FILTERED_DESIGN = 252`, `FAIL = 0`, `runtimeNew = 0`, 100x đổi thời tiết/giờ, 50x phá hủy, 30x tái đấu sạch).
4. `lune run tools/export_world_v2_qa`: **PASS round-trip** xuất 4 place QA V2 mở ngay trong Studio kèm 4 `Lighting FX` (`Atmosphere`, `BloomEffect`, `ColorCorrectionEffect`, `SunRaysEffect`):
   - `build/QA_Shanghai_V2.rbxlx` (`1,098 visible parts`)
   - `build/QA_HaLong_V2.rbxlx` (`475 visible parts`)
   - `build/QA_NewYork_V2.rbxlx` (`942 visible parts`)
   - `build/TitanSync_WorldLab_V2.rbxlx` (`1,098 visible parts`, bật sẵn `WorldLab_Enabled`)
5. **Blender 5.3 Round-Trip Export/Import Audit:** **PASS 11/11 Hero Assets** (`ShanghaiTower_V2`, `OrientalPearl_V2`, `SWFC_V2`, `JinMao_V2`, `HaLong_GateArch_V2`, `HaLong_OverhangCliff_V2`, `HaLong_HonTrongMai_V2`, `OneWTC_V2`, `BrooklynBridge_V2`, `Manhattan_BrownstoneBlock_V2`, `Manhattan_ArtDecoSetback_V2`), tất cả `≤ 6,684 tris` (chuẩn Roblox ≤ 10,000 tris), kèm đủ `LOD1` (-58% tris) & `COL` (12 tris).

---

## 3. Danh mục Sản phẩm Nghiệm thu cho Codex & Quản lý Dự án

- **4 file nguồn Blender V2:**
  - `art/world_rebuild_v2/blender/Shanghai_Rebuild_V2.blend`
  - `art/world_rebuild_v2/blender/HaLong_Rebuild_V2.blend`
  - `art/world_rebuild_v2/blender/NewYork_Rebuild_V2.blend`
  - `art/world_rebuild_v2/blender/Environment_Asset_Library_V2.blend`
- **3 tấm So sánh Trước/Sau (`World050_4ee7339` vs `Rebuild V2`):**
  - `art/world_rebuild_v2/before_after/Shanghai_Before_After.png`
  - `art/world_rebuild_v2/before_after/HaLong_Before_After.png`
  - `art/world_rebuild_v2/before_after/NewYork_Before_After.png`
- **3 tấm Đối chứng `Blender V2` vs `Roblox Native Fallback V2`:**
  - `art/world_rebuild_v2/before_after/Shanghai_Blender_Roblox.png`
  - `art/world_rebuild_v2/before_after/HaLong_Blender_Roblox.png`
  - `art/world_rebuild_v2/before_after/NewYork_Blender_Roblox.png`
- **18 ảnh render Cycles 1152×648 (6 góc/map):** `art/world_rebuild_v2/blender/{shanghai,halong,newyork}_v2_01..06.png`
- **3 Video Walkthrough MP4:**
  - `art/world_rebuild_v2/videos/Shanghai_Gameplay_V2.mp4`
  - `art/world_rebuild_v2/videos/HaLong_Gameplay_V2.mp4`
  - `art/world_rebuild_v2/videos/NewYork_Gameplay_V2.mp4`
- **Gói Export sẵn sàng Import Studio:** `art/world_rebuild_v2/exports/{shanghai,halong,newyork}/*` + 38 bản đồ PBR `art/world_rebuild_v2/textures/v2_*.png`.

---

## 4. Hạng mục Đề xuất Codex Thực hiện trong Bước Tiếp theo

1. Mở 4 place `build/QA_*_V2.rbxlx` trong Roblox Studio riêng, kiểm tra Play, chụp ảnh `[ROBLOX STUDIO PLAY]` thực tế và đo `MicroProfiler` PC / Mobile Emulator.
2. Khi người dùng cho phép upload tài sản Roblox Cloud, dùng Asset Manager kéo 11 tệp `*_LOD0.glb` + 38 texture `SurfaceAppearance` theo hướng dẫn trong `WORLD_REBUILD_V2_IMPORT.md` để thay thế lớp hình khối fallback bằng đồ họa PBR đầy đủ.
3. Khớp vị trí đặt rig Jaeger / Kaiju mới của Claude với 27 marker cố định (`QA_WorldMarkers`) trong cả 3 chiến trường.
