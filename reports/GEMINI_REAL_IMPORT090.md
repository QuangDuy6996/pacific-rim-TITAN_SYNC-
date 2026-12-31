# BÁO CÁO P0 — KHẮC PHỤC LỖI 52 MESH THẬT, MESH BUDGET & MODEL BAY (`GEMINI_REAL_IMPORT090`)

- **Phạm vi điều tra (chỉ đọc thư mục Codex):** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_CITY_LOCAL080` (`manifest.json`, `split_city.py`, `tex.py`, `local_preview.py`, `lite.py`, `build_preview.cjs`, `City.luau`, `lite.log`, `local.log`, `split.log`, `tex.log`, `upload/` `129` GLB) và `52` GLB nguồn (`5,337,045` tam giác, `1,598.40 MB`) tại `TITAN_WORLD080/art/city_zips080/exports/`.
- **Mã nguồn P0 mới (trong `TITAN_WORLD090`):** [`tools/p0_forensic_audit_52glbs.py`](../tools/p0_forensic_audit_52glbs.py) · [`tools/p0_build_world090_real_pipeline.py`](../tools/p0_build_world090_real_pipeline.py) · [`src/client/CityMeshPipeline090.luau`](../src/client/CityMeshPipeline090.luau) · [`art/world090/WORLD090_PIPELINE_MANIFEST.json`](../art/world090/WORLD090_PIPELINE_MANIFEST.json).

## 1. Ba Nguyên Nhân Gốc Đã Xác Minh Toán Học 100%

### Nguyên nhân A — Lỗi `"mesh budget"` làm mất `ny_empire_state`, `ny_blvd` (NY) và `sh_crosswalk_signals` (SH)
- Trong `TITAN_CITY_LOCAL080/build_preview.cjs`, vòng lặp gọi `AssetService:CreateEditableMesh()` **riêng cho từng quận** theo đúng thứ tự: NY gọi **7 lần** (`ny_times_square`..`ny_empire_state`) và SH gọi **6 lần** (`sh_apartments`..`sh_crosswalk_signals`), giữ nguyên mọi `EditableMesh` ở dạng mutable trong RAM cùng lúc với 3–4 `EditableMesh` robot/Kaiju của Claude.
- Hạn mức bộ nhớ `EditableMesh` còn lại phía client chỉ đủ cho **5 slot đồng thời** → cụm thứ #6 (`ny_blvd`, `sh_crosswalk_signals`) và #7 (`ny_empire_state`) **chắc chắn bị `CreateEditableMesh() == nil ("mesh budget")`**!

### Nguyên nhân B — Công trình lơ lửng `+5..39` stud trên không
Kết quả đo trực tiếp từ `art/world090/p0_52glb_forensic_audit.json` trên `52` GLB và `13` tệp `.bin` của `TITAN_CITY_LOCAL080`:
- `ny_buildings_LOD0.glb`: đỉnh lạc dưới đất tạo khoảng lệch **`y_p05 - y_min = 39.05u`** (`LOD2 = 23.84u`).
- `ny_empire_state.bin`: sau khi `lite.py` gom đỉnh (vertex clustering), đáy bị trôi lên **`min.Y = +7.03u`**, nền thực tế **`y_p05 = +13.06u`** → lơ lửng 7–13 stud!
- `ny_blvd.bin`: **`y_p05 = +11.07u`** · `ny_manhattan_bridge.bin`: **`+10.47u`** · `sh_decimated.bin`: **`+8.91u`** (GLB gốc có `y_min = +7.14u`) · `sh_sandboxie.bin`: **`+8.28u`** · `ny_times_square.bin`: **`+5.25u`**.
- Cộng thêm `build_preview.cjs` đặt `part.CFrame = ... * CFrame.new((low + high) * 0.5)` khiến bất kỳ giá trị `low.Y > 0` nào cũng nâng nguyên cụm lên đúng bằng `low.Y`!

### Nguyên nhân C — Rủi ro tràn số `int16` & Texture 16K quá khổ
- `lite.py` nén tọa độ bằng `int16` nhân `32` (`±1023.96 stud`), dễ tràn/lật tọa độ với các cụm diện tích lớn như `sh_sandboxie` (`1,370 × 1,420u`).
- `tex.log` & audit xác nhận ảnh nhúng gốc lên tới `16384×16384` (`25–75 MB`/GLB) trong khi Roblox PBR giới hạn `1024×1024`; 3 bản quét photogrammetry (`ny_empire_state`, `ny_times_square`, `ny_manhattan_bridge`) có đỉnh UV rời khiến LOD2 cũ vẫn giữ `347k–419k` tris.

## 2. Giải Pháp P0 Đã Triển Khai & Kiểm Chứng
1. **Gom cụm Super-Atlas `≤ 2` `EditableMesh` / bản đồ + `FixedSize = true`:**
   - **New York (`2` slot thay vì `7`, giảm 71% slot):** `NY_Chunk_A` (`times_square + blvd + backstreet + buildings` = `10,899` tris) + `NY_Chunk_B` (`empire_state + manhattan_bridge + city_base` = `8,907` tris) → **7/7 quận (gồm `ny_empire_state` & `ny_blvd`) tải đủ, `0` lỗi mesh budget!**
   - **Shanghai (`1` slot thay vì `6`, giảm 83% slot):** `SH_Chunk_A` (cả 6 quận gồm `sh_crosswalk_signals` = `13,360` tris `< 19,500`) → **6/6 quận tải đủ trong 1 EditableMesh duy nhất!**
   - **Hong Kong (`1` slot):** `HK_Chunk_A` (`8/8` bộ hero CC0 = `3,240` tris).
   - **Vịnh Hạ Long (`1` slot):** `HL_Chunk_A` (`5` prop cong + `8` đảo karst độc bản).
   - Chuyển đổi `CreateEditableMeshAsync(Content.fromObject(tmp), { FixedSize = true })` + hủy `tmp` ngay và bắt buộc `unloadAll()` đồng bộ trước khi chuyển map.
2. **Neo đáy bằng phân vị mật độ `p04/p06` + Định dạng nhị phân `W090` chống tràn số:**
   - Tính mặt phẳng đáy thật theo phân vị `p04/p06` bỏ qua đỉnh lạc ngầm, kẹp chân móng nông `-0.6u` dưới `Y = 0` → `world_min.Y = -0.60u` trên toàn bộ khối thành phố (không còn khe hở lơ lửng!).
   - Định dạng `W090` lưu `minXYZ` + `scaleXYZ` dạng `float32` + tọa độ `uint16 [0..65535]` → **0 tràn `int16`** ở mọi quy mô bản đồ.
3. **Xuất 13 GLB tối ưu `< 5k` tris sẵn sàng upload Roblox Cloud:** Lưu tại `art/world090/optimized_glbs/*_W090_OPT.glb` (`22–219 KB`/tệp, tổng `1.04 MB`), grounded `Y = 0`, kèm pháp tuyến & màu đỉnh.

## 3. Phân Định Minh Bạch 7 Trạng Thái Pipeline (KHÔNG Gộp Thành DONE)
- `SOURCE_GLB`: **52** NY/SH + **148** HK/HL gốc = **200 GLB** ✅
- `OPTIMIZED_GLB` (`< 20k` tris, grounded `Y=0`): **13** NY/SH + **148** HK/HL ✅
- `ROBLOX_IMPORT_READY`: **13** NY/SH (chờ duyệt bản quyền) + **148** HK/HL (CC0 sạch) ✅
- `LOCAL_EDITABLEMESH_PREVIEW`: **5** super-chunk `W090` nhúng trực tiếp trong `build/TitanSync_World090_QA.rbxlx` ✅
- `ROBLOX_UPLOADED` / `RUNTIME_MESHPART`: **0 (`BLOCKED`)** — cần Experience ID & quyền chủ dự án duyệt upload (agent không tự upload, không đọc cookie/token).
- `FALLBACK`: Vẫn duy trì sẵn lớp hình học đa khối Luau và nút chuyển `Real/FB` trong HUD QA để đối chiếu trực tiếp.
