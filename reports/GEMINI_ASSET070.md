# GEMINI_ASSET070 — Thư Viện Asset Blender 5.3, GLB LOD0–2/COL & Kiểm Định Mesh

## 1. Bộ Mô-Đun Kiến Trúc & Đường Phố Mới Alpha 0.7.0 (`art/world070/ModularWorld070_Pack.blend`)
Dựng bằng Blender 5.3 (`tools/world070_master_blender.py`), có bevel cạnh giữ vật liệu riêng, UV box-projected, PBR đa vật liệu và xuất đủ **4 cấp (`LOD0`, `LOD1 ~42%`, `LOD2 ~18%`, `COL 12 tris`) = 24 file `.glb`** tại `art/world070/exports/modular070/`, kiểm định tự động trong **`art/world070/world070_asset_audit.json`**:

| Tên Asset | Vật liệu | UV | NaN Verts | LOD0 (tris) | LOD1 (tris) | LOD2 (tris) | COL (tris / bytes) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `W070_SH_TowerCrane` | 4 | `true` | `0` | `1,628` | `682` | `260` | `12` (`1.5 KB`) |
| `W070_SH_SkybridgeGlass` | 3 | `true` | `0` | `484` | `202` | `76` | `12` (`1.5 KB`) |
| `W070_NY_LocalLaw11Scaffolding` | 3 | `true` | `0` | `1,192` | `500` | `214` | `12` (`1.5 KB`) |
| `W070_NY_RooftopWaterTower` | 2 | `true` | `0` | `1,160` | `486` | `180` | `12` (`1.5 KB`) |
| `W070_Urban_FireHydrantCluster` | 4 | `true` | `0` | `920` | `386` | `164` | `12` (`1.5 KB`) |
| `W070_DamagedFacadeModule` | 3 | `true` | `0` | `836` | `350` | `150` | `12` (`1.5 KB`) |

- **Ảnh kiểm định studio `[BLENDER RENDER]`:** `renders/world070_master/ModularWorld070_Showcase.png` (đã mở kiểm tra trực tiếp bằng `read_file` sau vòng polish sửa khung hình cần trục tháp, vật liệu bevel và `COL 12 tris`).

## 2. Kiểm Kê Tổng Tài Sản 3D Sẵn Có Trong Worktree `TITAN_HALONG_OCEAN`
- **3 cảnh Blender chính:** `art/city_street070/Shanghai_CityArena070.blend`, `art/city_street070/NewYork_CityArena070.blend`, `art/halong_overhaul/blender/HaLong_BayOverhaul_Master.blend` (+ `HaLong_KarstLibrary12.blend`).
- **48 GLB Đảo Karst Hạ Long:** `art/halong_overhaul/exports/glb/` (`12` đảo × `LOD0/LOD1/LOD2/COL`, `allValid=True`).
- **8 GLB Tiền Nứt Phá Hủy:** `art/world070/exports/s1_fractured/` (`4` khối khung thép H-beam × `LOD0/LOD1`).
- **24 GLB Modular 070 Mới:** `art/world070/exports/modular070/` (`6` mô-đun × `LOD0/LOD1/LOD2/COL`).
- **Bảng 12 góc nhìn kiểm định 3 bản đồ `[BLENDER RENDER]`:**
  - `renders/world070_master/Shanghai_12Shot_Board070.png` (`1940×872`)
  - `renders/world070_master/NewYork_12Shot_Board070.png` (`1940×872`)
  - `renders/world070_master/HaLong_12Shot_Board070.png` (`1940×872`)
- **Thư viện tham khảo chỉ đọc từ `TITAN_ASSETLAB060`:** `15 .blend`, `1,820 .glb` (chỉ đọc, chưa upload Roblox Cloud theo chính sách an toàn).
- **Danh mục đăng ký sẵn ID Roblox:** `src/shared/WorldAssetManifest070.luau` + `src/shared/StreetAssetCatalog070.luau` (40 nhóm).
