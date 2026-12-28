# TITAN SYNC — WORLD REBUILD V2: BÁO CÁO EXPORT & IMPORT ROBLOX
**Worktree:** `TITAN_WORLD050` | **Nhánh:** `feature/world050` | **Công cụ:** Blender 5.3.1 + Lune + Rojo

> [!IMPORTANT]
> **Trạng thái Trung thực về Import Roblox:**
> - Toàn bộ **11 tài sản Hero Landmark V2** đã được xuất cục bộ đầy đủ **LOD0 (`.glb` + `.fbx`), LOD1 (`.fbx` decimated ~42%), Collision Proxy (`_COL.fbx` 12 tris)** và **38 bản đồ PBR `512×512`** (`BaseColor`, `Normal`, `Roughness`, `Metalness`, `Emissive`) sẵn sàng kéo thẳng vào Roblox Studio Asset Manager.
> - **Đã kiểm chứng Round-Trip cục bộ:** tái nhập trực tiếp `ShanghaiTower_V2_LOD0.glb`, `HaLong_HonTrongMai_V2_LOD0.glb`, `OneWTC_V2_LOD0.glb` và toàn bộ 11 asset vào `Environment_Asset_Library_V2.blend` — 100% PASS (đúng trục Y-up, đúng tỷ lệ studs, 0 lỗi topology).
> - **Chưa upload lên Roblox Cloud:** Hiện tại trên máy có 2 phiên `RobloxStudioBeta` đang mở và không kết nối Roblox Studio MCP; theo đúng quy tắc an toàn, tuyệt đối không tự ý chiếm phiên Studio đang chạy hay upload asset lên tài khoản Roblox khi chưa có lệnh trực tiếp của người quản lý dự án.
> - **Bản QA chạy ngay offline trong Studio:** 4 file `.rbxlx` (`build/QA_Shanghai_V2.rbxlx`, `build/QA_HaLong_V2.rbxlx`, `build/QA_NewYork_V2.rbxlx`, `build/TitanSync_WorldLab_V2.rbxlx`) đã được nâng cấp bằng **Roblox Native V2 Geometry** (cửa sổ đa tầng ngẫu nhiên, cụm đảo đá hữu cơ cầu/trụ không còn hộp chữ nhật, cầu thang thoát hiểm, tháp nước gỗ NYC, `Atmosphere`, `BloomEffect`, `ColorCorrectionEffect`, `SunRaysEffect`) để mở và bấm Play kiểm thử ngay lập tức!

---

## 1. Danh mục 11 Hero Mesh V2 đã xuất & Kiểm định Giới hạn Roblox (≤ 10,000 Tris)

Nguồn kiểm định tự động: `art/world_rebuild_v2/exports/asset_library_v2_manifest.json` và `art/world_rebuild_v2/blender/Environment_Asset_Library_V2.blend`.

| Bản đồ | Tên Asset | LOD0 Tris | LOD1 Tris (-58%) | COL Tris | Kích thước Roblox (Studs X×Y×Z) | Vật liệu | Đạt chuẩn ≤10k | Tệp xuất cục bộ |
|---|---|---:|---:|---:|---|---:|:---:|---|
| Thượng Hải | `ShanghaiTower_V2` | 1,626 | 682 | 12 | `56.0 × 56.0 × 220.48` | 4 | PASS | `exports/shanghai/ShanghaiTower_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |
| Thượng Hải | `OrientalPearl_V2` | 5,592 | 2,348 | 12 | `48.0 × 48.0 × 194.50` | 6 | PASS | `exports/shanghai/OrientalPearl_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |
| Thượng Hải | `SWFC_V2` | 352 | 147 | 12 | `42.0 × 42.0 × 175.25` | 3 | PASS | `exports/shanghai/SWFC_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |
| Thượng Hải | `JinMao_V2` | 1,124 | 472 | 12 | `36.0 × 36.0 × 181.25` | 3 | PASS | `exports/shanghai/JinMao_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |
| Vịnh Hạ Long | `HaLong_GateArch_V2` | 3,688 | 1,548 | 12 | `77.72 × 60.40 × 82.19` | 1 | PASS | `exports/halong/HaLong_GateArch_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |
| Vịnh Hạ Long | `HaLong_OverhangCliff_V2` | 3,240 | 1,360 | 12 | `89.12 × 58.13 × 102.16` | 1 | PASS | `exports/halong/HaLong_OverhangCliff_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |
| Vịnh Hạ Long | `HaLong_HonTrongMai_V2` | 3,136 | 1,317 | 12 | `48.34 × 17.00 × 38.70` | 1 | PASS | `exports/halong/HaLong_HonTrongMai_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |
| New York | `OneWTC_V2` | 1,572 | 660 | 12 | `43.30 × 43.30 × 220.40` | 5 | PASS | `exports/newyork/OneWTC_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |
| New York | `BrooklynBridge_V2` | 6,684 | 2,807 | 12 | `236.00 × 31.40 × 82.20` | 5 | PASS | `exports/newyork/BrooklynBridge_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |
| New York | `Manhattan_BrownstoneBlock_V2` | 1,020 | 428 | 12 | `57.37 × 44.20 × 99.30` | 5 | PASS | `exports/newyork/Manhattan_BrownstoneBlock_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |
| New York | `Manhattan_ArtDecoSetback_V2` | 808 | 339 | 12 | `60.87 × 53.20 × 124.50` | 6 | PASS | `exports/newyork/Manhattan_ArtDecoSetback_V2_{LOD0.glb,LOD0.fbx,LOD1.fbx,COL.fbx}` |

---

## 2. Thư viện 38 Texture PBR (`512×512 PNG`, tương thích Roblox `SurfaceAppearance`)

Thư mục: `art/world_rebuild_v2/textures/` (tạo tự động bằng `tools/v2_build_pbr_textures.py` với NumPy 2.3):
- **Mặt dựng kính cao ốc (3 bộ hoàn chỉnh `albedo`, `normal`, `rough`, `metal`, `emissive`):**
  - `v2_glass_shanghai_*` (kính xanh cyan Lục Gia Chủy + đèn văn phòng ngẫu nhiên từng ô phòng có rèm)
  - `v2_glass_newyork_*` (kính xanh thép Financial District + văn phòng vàng ấm)
  - `v2_glass_bronze_*` (kính đồng hiện đại cho Jin Mao & tháp phụ)
- **Kiến trúc đá & gạch lịch sử (2 bộ `albedo`, `normal`, `rough`, `emissive`):**
  - `v2_stone_bund_*` (đá vôi Bến Thượng Hải & Art-Deco NYC với khung chia ô cửa sổ cổ điển)
  - `v2_brick_nyc_*` (gạch đỏ Brownstone NYC có vệt mưa & đèn ấm từng phòng)
- **Mặt đường, bến cảng, thép công nghiệp, đá vôi Hạ Long & sóng biển:**
  - `v2_wet_asphalt_{albedo,normal,rough}` (nhựa đường ướt vũng nước roughness 0.06, vạch đôi vàng, vết bánh xe)
  - `v2_wet_concrete_{albedo,normal,rough}` (bê tông cảng có khe co giãn & vũng ẩm phản chiếu)
  - `v2_industrial_steel_{albedo,normal,rough,metal}` (thép công nghiệp gunmetal có khớp ghép & gỉ nhẹ theo mép)
  - `v2_karst_limestone_{albedo,normal,rough}` (địa tầng ngang đá vôi Hạ Long, vệt mưa xói dọc, mảng rêu mềm)
  - `v2_ocean_normal`, `v2_ocean_foam` (bản đồ sóng biển đa tầng)

---

## 3. Hướng dẫn 4 bước Import vào Roblox Studio (khi người dùng cho phép upload)

1. Mở `build/TitanSync_WorldLab_V2.rbxlx` (hoặc từng `QA_*_V2.rbxlx`) trong Roblox Studio đã đăng nhập tài khoản.
2. Vào **Avatar / View → Asset Manager → Bulk Import** (hoặc **3D Importer**):
   - Chọn các tệp `*_LOD0.glb` trong `art/world_rebuild_v2/exports/{shanghai,halong,newyork}/`.
   - Bật **Scale Unit = Stud** (`1 unit Blender = 1 stud Roblox`), giữ **Anchored = true**, **CanCollide = false** cho các tháp nền xa (giảm tải vật lý) và chỉ bật `CanCollide = true` cho `*_COL.fbx` ở khu vực va chạm gần.
3. Gắn `SurfaceAppearance` từ 38 tệp trong `art/world_rebuild_v2/textures/` (`ColorMap`, `NormalMap`, `RoughnessMap`, `MetalnessMap`) cho các `MeshPart` vừa import; đối với ánh sáng cửa sổ ban đêm, dùng bản đồ `_emissive.png` ghép với lớp kính phát sáng hoặc `SurfaceGui`/Decal cường độ thấp.
4. Thay thế từng cụm mẫu đại diện trong `Lujiazui_Skyline`, `HaLong_Karst_Islands` hoặc `NYC_Landmarks` theo đúng tọa độ `WorldMeta.luau` để giữ nguyên 100% tuyến đoàn xe `Z=90`, 4 trụ neo `(±62, ±55)`, vùng Boss và các bài thử không gian.
