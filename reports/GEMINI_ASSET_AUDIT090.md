# BÁO CÁO KIỂM TOÁN TOÀN BỘ 24 ZIP DOWNLOADS & 148 GLB GỐC CC0 (`GEMINI_ASSET_AUDIT090`)

- **Worktree / Nhánh:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090` (`feature/gemini-world090`)
- **Manifest nguồn máy đọc:** [`src/shared/World090AssetManifest.luau`](../src/shared/World090AssetManifest.luau) · [`art/world090/p0_52glb_forensic_audit.json`](../art/world090/p0_52glb_forensic_audit.json) · [`art/hongkong080/hk0_zip_audit.json`](../art/hongkong080/hk0_zip_audit.json) · [`art/hongkong080/hk0_blender_eval.json`](../art/hongkong080/hk0_blender_eval.json).
- **An toàn giải nén:** Toàn bộ **24/24 ZIP** trong `C:\Users\QUANG DUY\Downloads` đều kiểm CRC PASS, `0` zip-slip, `0` symlink, `0` chạy script đính kèm; toàn bộ tệp chưa rõ giấy phép được giải nén vào staging ngoài Git (`staging_city_zips080/` bị gitignore và `C:\Users\QUANG DUY\Documents\TITAN_SYNC\_HK080_STAGING` ngoài repo).

## 1. Tổng Hợp 24 Gói ZIP Người Dùng Cung Cấp (8 NY · 7 Shanghai · 9 Hong Kong)

| Nhóm | Tổng ZIP | CRC PASS | Có file License | Quyết định xử lý | Trạng thái 7 bước hiện tại |
|---|---:|---:|---:|---|---|
| **New York (8 ZIP)** | 8 | 8/8 | **0/8** (`UNKNOWN_INTERNAL_QA_ONLY`) | Dùng 7 cụm (loại `ny_manhattan_base` tránh chồng nền; đã xóa `batmanCharMAIN` khỏi `ny_empire_state`); gom vào **2 super-chunk** `NY_Chunk_A` & `NY_Chunk_B` + xuất 7 GLB tối ưu `<5k` tris grounded `Y=0`. | `SOURCE_GLB` ✅ · `OPTIMIZED_GLB` ✅ · `ROBLOX_IMPORT_READY` ✅ · `LOCAL_EDITABLEMESH_PREVIEW` ✅ · `ROBLOX_UPLOADED` ❌ · `RUNTIME_MESHPART` ❌ |
| **Shanghai (7 ZIP)** | 7 | 7/7 | **0/7** (`UNKNOWN_INTERNAL_QA_ONLY`) | Dùng 6 cụm (loại trường đua F1 `sh_circuit_2018` khỏi trung tâm); gom vào **1 super-chunk** `SH_Chunk_A` + xuất 6 GLB tối ưu `<5k` tris grounded `Y=0`. | `SOURCE_GLB` ✅ · `OPTIMIZED_GLB` ✅ · `ROBLOX_IMPORT_READY` ✅ · `LOCAL_EDITABLEMESH_PREVIEW` ✅ · `ROBLOX_UPLOADED` ❌ · `RUNTIME_MESHPART` ❌ |
| **Hong Kong (9 ZIP)** | 9 | 9/9 | **0/9** (`8 UNKNOWN`, `1 COMMERCIAL_IP` Transformers) | Giữ nguyên ngoài Git làm tham chiếu tỷ lệ/ánh sáng (`hk08` loại vì đường dẫn MTL hỏng `C:\Users\jacks\...`; `hk04` ASCII FBX 802 block & `hk06/hk07` DAE→GLB kiểm định sạch ngoài Git); dựng thay thế bằng **8 bộ asset gốc CC0 (`32 GLB`)** gom vào `HK_Chunk_A`. | 9 ZIP: `SOURCE_GLB` (Reference Only) · 8 bộ HK gốc CC0: `ROBLOX_IMPORT_READY` + `LOCAL_EDITABLEMESH_PREVIEW` ✅ |

## 2. Thư Viện Tài Nguyên Gốc Sạch Bản Quyền (100% Original Blender 5.3 + CC0 1.0 Poly Haven / ambientCG)
- **Vịnh Hạ Long:** `24` đảo karst độc bản (`96 GLB`) + `5` bộ prop cong anh hùng (`20 GLB`) + `13` bộ asset/PBR 100% CC0 1.0 (`art/halong_realism_g1/ASSETS_LICENSES.json`).
- **Hong Kong:** `8` bộ asset gốc (`32 GLB` `LOD0/LOD1/LOD2/COL 12 tris`) + `5` bộ PBR đô thị 100% CC0 1.0 Poly Haven (`art/hongkong080/HK_CC0_PBR_LICENSES.json`).
- **Tổng tài sản gốc sạch bản quyền sẵn sàng upload:** **`148` tệp GLB** + **`18` bộ vật liệu PBR CC0 1.0** (`0` vi phạm bản quyền).
- **Khuyến nghị trước khi upload công khai:** Chủ dự án cần xác nhận quyền phát hành đối với 13 cụm NY/SH (`UNKNOWN_INTERNAL_QA_ONLY`) trước khi bấm Upload lên Experience công khai; 148 GLB gốc CC0 (Hạ Long + Hong Kong) hoàn toàn sạch bản quyền để upload ngay khi cấp Experience ID.
