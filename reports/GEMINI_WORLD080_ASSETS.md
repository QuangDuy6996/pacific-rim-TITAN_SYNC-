# TITAN SYNC ALPHA 0.8.0 — END-TO-END ASSET & GRAPHICS PARITY AUDIT (M01)

- **Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080`
- **Branch:** `feature/world080` (Base `bf96eae`)
- **Ngày kiểm kê:** 2026-12-30
- **Chính sách trung thực:** Phân biệt rõ `BLENDER_ONLY`, `EXPORTED`, `IMPORT_READY`, `IMPORTED`, `RUNTIME_VERIFIED`, `PLACEHOLDER`, `BROKEN`, `BLOCKED`. Không quy đổi ảnh Blender Render thành Roblox Studio Play.

---

## 1. CHẨN ĐOÁN GỐC LỆCH ĐỒ HỌA: BLENDER vs `TitanSync_HaLong.rbxlx`

Đã kiểm tra trực tiếp `TITAN_HALONG_INTEGRATED/Bay.inc`, `build.cjs`, `live.json`, `CODEX_HALONG_INTEGRATED.md`, `HaLong_MCP_HUD.jpg` (chỉ đọc):

| Hạng mục | Thực trạng trong `TitanSync_HaLong.rbxlx` | Nguyên nhân gốc | Cách khắc phục trong 0.8.0 (`feature/world080`) |
|---|---|---|---|
| **Hình học Đảo Karst** | Chỉ 12 đảo bản `LOD2` (~18% tam giác), gom thành **2 cụm `EditableMesh`** (`Gemini_Karst_1`, `Gemini_Karst_2`, 6 đảo/cụm, kích thước `437×119×412u` & `440×150×492u`) | `build.cjs` bóc riêng `LOD2` GLB, chỉ lấy `POSITION + indices`, gom 6 đảo để né giới hạn EditableMesh | **M04:** Nâng lên **24 đảo karst độc bản** (`HaLong_24Karst_Master.blend`), xuất đủ `LOD0/LOD1/LOD2/COL` với **pivot đáy-tâm riêng từng đảo** (không gom cụm 6 đảo) |
| **Chất liệu & Ánh sáng** | `EditableMesh` chỉ tô **vertex color phẳng 4 màu** + `Enum.Material.Limestone`, **0 UV, 0 NormalMap, 0 RoughnessMap, 0 MetalnessMap, 0 AO** | `EditableMesh` Roblox không hỗ trợ `SurfaceAppearance` PBR đầy đủ | **M03 + M04:** Xuất bộ 4 map PBR PNG (`BaseColor+AO`, `Normal`, `Roughness`, `Metalness`) + UV box-projection chuẩn gắn `SurfaceAppearance` khi Bulk Import |
| **Lệch gốc toạ độ & Va chạm** | `Bay.inc` dòng 29 cộng sẵn toạ độ thế giới vào vertex (`AddVertex(pos3)`), rồi dòng 51 lại gán `piece.CFrame = CFrame.new((lo+hi)*0.5)` (**double-offset origin**!) và `CanCollide = false` | Đóng gói cụm 6 đảo dùng chung 1 CFrame trung tâm | Xuất từng đảo ở gốc `(0,0,0)` + file `*_COL.glb` 12-tri riêng (`CanCollide=true`, `Transparency=1`) + bảng vị trí `HaLong24Manifest` |
| **Mực nước & Tỷ lệ** | `live.json`: `Terrain Water Y = 13.015625`, `Titan_Gipsy H = 27.000u` (**48.2% ngập**), `Leatherback H = 26.283u` (**49.5% ngập**) | Đúng vùng ngang hông 45–55% nhưng vòng cảnh báo & camera chưa hiệu chuẩn theo độ sâu biến thiên | **M06 + M07:** `HaLongWaterCalibration080.luau` khóa `SEA = 13.02u`, địa hình đáy 4 vùng sâu (3u→24u), camera `>= SEA+4.0`, warning ring nổi `SEA+0.65` |
| **Ảnh kiểm chứng MCP** | `HaLong_MCP_HUD.jpg` hiển thị **nền trắng trơn chỉ có ScreenGui HUD** | Lỗi chụp viewport 3D (chưa ghi hình thế giới 3D thực tế) | **M22:** Gắn nhãn rõ `NOT VERIFIED (3D Viewport Capture Error)` — không công nhận là nghiệm thu 3D |

---

## 2. KIỂM KÊ TOÀN BỘ TÀI NGUYÊN HIỆN CÓ (35 `.blend` · 199 `.glb` · 235 `.png`)

| Nhóm tài nguyên | Đường dẫn chính | .blend | .glb | PBR PNG | Luau Runtime | Trạng thái hiện tại | Khuyết điểm / Hành động 0.8.0 |
|---|---|---:|---:|---:|---|---|---|
| **Ha Long Karst 12 (0.7.0)** | `art/halong_overhaul/` | 2 | 48 | — | `WorldHaLong.luau` | `IMPORTED` (LOD2 EditableMesh) / `IMPORT_READY` (LOD0-2) | Nâng cấp lên **24 đảo độc bản + 4-map PBR** (M04) |
| **Ha Long Rebuild V2 / 060** | `art/world_rebuild_v2/`, `art/world060/` | 3 | 4 | — | `HaLongBathymetry`, `HaLongOceanEngine` | `EXPORTED` | Thay bằng `HaLongWaterCalibration080` + `HaLongOcean080` + `HaLongLivingBay080` (M05–M07) |
| **Shanghai City & Modular** | `art/world070/`, `art/city_street070/`, `art/world060/` | 5 | 28 | — | `WorldShanghai.luau`, `StreetAssetCatalog070` | `IMPORT_READY` (chưa upload Roblox Cloud) | Bổ sung **32 biến thể mô-đun** (`ShanghaiModularCatalog080.luau`) + mặt đứng sâu + Cầu Nam Phổ (M08) |
| **New York Manhattan** | `art/world070/`, `art/city_street070/`, `art/world060/` | 5 | 12 | — | `WorldNewYork.luau` | `IMPORT_READY` | Nâng cấp Times Square, Cầu Brooklyn, thang thoát hiểm, tháp nước mái, cửa tàu điện ngầm, sự kiện vỡ ống nước/mất điện (M09) |
| **Hangar V3 (Legacy)** | `art/hangar_v3/` | 2 | 18 | — | `HangarFacility.luau` | `EXPORTED` (đã bàn giao Claude cho Hangar chính) | Giữ nguyên Hangar chính của Claude; dựng riêng **`SupportHangar080.luau` + `SupportHangar080.blend`** kèm 7 Anchor phụ trợ (M16) |
| **World080 LivingWorld Packs** | `art/world080/` | 5 | 60 | — | `MilitarySupport080`, `InteriorUnderground080`, `WorldTokyo/HK/SF080` | `IMPORT_READY` / `RUNTIME_VERIFIED` (Lune CLI) | Tái sử dụng trực tiếp trong hệ thống 0.8.0 |
| **S1 Pre-Fractured + Destruction** | `art/world070/S1_PreFractured_Library070.blend` | 1 | 8 | — | `DestructionGen2_080.luau` | `IMPORT_READY` | Nâng cấp lên đồ thị kết cấu 8 phần, mức 0..7 (`StructuralDestruction080.luau`) + `PropPhysics080.luau` (M10–M11) |
| **World050 Legacy Kits** | `art/world050/`, `art/world050_cities/` | 8 | 19 | — | `WorldKit.luau` | `PLACEHOLDER` (cũ) | Giữ nguyên làm nền tương thích ngược, không dùng cho Hero Showcase |
| **Dock07 / Stride040** | `art/Dock07*.blend`, `art/Stride040.blend` | 3 | 1 | — | — | `BLENDER_ONLY` | Giữ nguyên gốc làm tham chiếu lịch sử |

---

## 3. DANH MỤC TÀI NGUYÊN MỚI PHẢI HOÀN THIỆN TRONG 0.8.0 (M04–M21)

| Mốc | Asset / Module mới | Đầu ra bắt buộc | Trạng thái mục tiêu |
|---|---|---|---|
| **M03** | `tools/w080_pipeline_lib.py` + `IMPORT_GUIDE_ROBLOX.md` | Pipeline PBR 4-map + LOD0/1/2/COL + round-trip check | `RUNTIME_VERIFIED` |
| **M04** | `art/world080_overhaul/HaLong_24Karst_Master.blend` + 96 GLBs + 4-map PBR | 24 đảo karst độc bản, pivot riêng, 0 lỗi round-trip | `IMPORT_READY` (Upload Cloud: `BLOCKED` by policy) |
| **M05–M07** | `HaLongLivingBay080.luau`, `HaLongWaterCalibration080.luau`, `HaLongOcean080.luau` | Làng chài, tàu thuyền né nguy hiểm, mực nước `13.02u` (48%), 10 phản ứng nước | `RUNTIME_VERIFIED` (Lune CLI) + `IMPORT_READY` (Studio) |
| **M08–M09** | `ShanghaiModularCatalog080.luau`, nâng cấp `WorldShanghai.luau` & `WorldNewYork.luau` | ≥32 biến thể Thượng Hải + cụm Manhattan/Brooklyn/Times Square sâu lớp | `RUNTIME_VERIFIED` (Lune CLI) |
| **M10–M15** | `StructuralDestruction080`, `PropPhysics080`, `TrafficDirector080`, `CivilianCrowd080`, `WeatherSystem080` (12 preset), `TimedVFX080` | Phá hủy 8 phần cấp 0..7, 13 prop × 4 mức lực, 12 thời tiết, timeline sập 0s→15s | `RUNTIME_VERIFIED` (Lune CLI) |
| **M16–M18** | `SupportHangar080.luau` + `SupportHangar080.blend` (7 Anchors), `WorldCombatAdapter080.luau` (15+26 events), `PerfManager080.luau` | Hangar phụ trợ, đồng bộ Claude `CombatWorld` + `Blocks`, tối ưu Intel UHD | `RUNTIME_VERIFIED` (Lune CLI) + `IMPORT_READY` |
| **M19–M21** | `build/TitanSync_World080_MasterQA.rbxlx`, `tests/world080_overhaul_stress.luau`, 3× 12-Shot Polish Boards + Hangar Render | Place QA hoàn chỉnh, Stress 30/30/100/100/100/20/10, 36+ ảnh kiểm định trực tiếp | `BLENDER RENDER` + `RUNTIME_VERIFIED` (Lune CLI), Studio Play: `NOT VERIFIED` (3 Studio đang chạy ngoài phiên) |
