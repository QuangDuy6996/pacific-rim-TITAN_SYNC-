# BÁO CÁO BÀN GIAO TỔNG THỂ ALPHA 0.9.0 — PROJECT LIVING EARTH (`GEMINI_HANDOFF090`)

- **Worktree độc lập:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090`
- **Nhánh Git:** `feature/gemini-world090` (tách từ mốc `1a126b3` của `feature/world080`, giữ nguyên toàn bộ tài sản gốc, KHÔNG push GitHub, KHÔNG publish, KHÔNG upload Cloud, KHÔNG chỉnh sửa worktree/nhánh của Claude, Codex, DeepSeek hay `master`).
- **Checkpoint chung:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\AI_SHARED\checkpoints\GEMINI090.md`

---

## 1. Tóm Tắt Những Gì Đã Giải Quyết Tận Gốc Ở Alpha 0.9.0
1. **Khắc phục P0 lỗi 52 Mesh thật (`GEMINI_REAL_IMPORT090.md`):**
   - Tìm ra nguyên nhân gốc làm mất `ny_empire_state`, `ny_blvd` (NY) và `sh_crosswalk_signals` (SH): `TITAN_CITY_LOCAL080/build_preview.cjs` mở `6–7` `EditableMesh` mutable đồng thời vượt trần ~5 slot còn lại của client. Đã khắc phục bằng **Super-Atlas `≤ 2` FixedSize `EditableMesh` / bản đồ** (`NY = 2`, `SH = 1`, `HK = 1`, `HL = 1`) + `unloadAll()` đồng bộ trước khi đổi map → **7/7 quận NY & 6/6 quận SH tải đủ, `0` lỗi mesh budget!**
   - Tìm ra nguyên nhân gốc khiến công trình bay `+5..39u`: đỉnh lạc dưới đất trong GLB gốc + trôi đáy sau vertex clustering (`ny_empire_state.bin min.Y = +7.03u / p05 = +13.06u`, `ny_blvd p05 = +11.07u`, `sh_decimated p05 = +8.91u`) + nguy cơ tràn `int16` ở `±1023.96u`. Đã khắc phục bằng **neo đáy theo phân vị mật độ `p04/p06` + chân móng `-0.6u` + định dạng nhị phân thích ứng `W090` (float32 min/scale + uint16)**.
   - Xuất đồng bộ **13 GLB tối ưu `< 5k` tris grounded `Y=0`** (`art/world090/optimized_glbs/`, gitignored nhưng tái sinh trong 25s bằng `tools/p0_build_world090_real_pipeline.py`) + **5 tệp `W090` super-chunk** (`art/world090/local_preview/*.w090bin`).
2. **Kiểm toán đủ 24 ZIP Downloads + 148 GLB gốc CC0 (`GEMINI_ASSET_AUDIT090.md`):** Phân tách minh bạch cả **7 trạng thái pipeline** (`SOURCE_GLB` → `OPTIMIZED_GLB` → `ROBLOX_IMPORT_READY` → `ROBLOX_UPLOADED` → `RUNTIME_MESHPART` → `LOCAL_EDITABLEMESH_PREVIEW` → `FALLBACK`) trong `src/shared/World090AssetManifest.luau`.
3. **Nâng cấp lõi Môi trường, Đại dương, Phá hủy `0..9` + 22 Prop, Giao thông, Dân thường, Thời tiết 10 Preset & Hợp đồng Claude 13 Sự Kiện:**
   - `src/client/CityMeshPipeline090.luau`
   - `src/client/ProgressiveDestruction090.luau` (10 thành phần, trạng thái `0..9`, hư hại đúng từng tầng, 22 loại vật thể đường phố)
   - `src/client/WorldCombatContract090.luau` (13 sự kiện chuẩn 0.9.0 + tương thích ngược v0.7/v0.8 + khử trùng `eventId`)
   - `src/client/World090StreamingManager.luau` (4 map, 10 preset thời tiết riêng màu từng map, 3 profile `LITE/BALANCED/CINEMA`, LOD0..LOD3 hysteresis, tối đa 1 map trong RAM)
4. **Build QA Độc Lập & Kiểm Thử:** `build/TitanSync_World090_QA.rbxlx` (`1,514,070` bytes, XML `<roblox version="4">`, nhúng đủ 4 map + 5 super-chunk `W090` + HUD QA tương tác).

---

## 2. Danh Mục Đủ 15 Báo Cáo Chuyên Đề Alpha 0.9.0 (`TITAN_WORLD090/reports/`)
1. [`WORLD_COMBAT_CONTRACT090.md`](WORLD_COMBAT_CONTRACT090.md)
2. [`GEMINI_ASSET_AUDIT090.md`](GEMINI_ASSET_AUDIT090.md)
3. [`GEMINI_REAL_IMPORT090.md`](GEMINI_REAL_IMPORT090.md)
4. [`GEMINI_NEWYORK090.md`](GEMINI_NEWYORK090.md)
5. [`GEMINI_SHANGHAI090.md`](GEMINI_SHANGHAI090.md)
6. [`GEMINI_HONGKONG090.md`](GEMINI_HONGKONG090.md)
7. [`GEMINI_HALONG090.md`](GEMINI_HALONG090.md)
8. [`GEMINI_OCEAN090.md`](GEMINI_OCEAN090.md)
9. [`GEMINI_DESTRUCTION090.md`](GEMINI_DESTRUCTION090.md)
10. [`GEMINI_TRAFFIC090.md`](GEMINI_TRAFFIC090.md)
11. [`GEMINI_CIVILIAN090.md`](GEMINI_CIVILIAN090.md)
12. [`GEMINI_LIGHTING090.md`](GEMINI_LIGHTING090.md)
13. [`GEMINI_PERFORMANCE090.md`](GEMINI_PERFORMANCE090.md)
14. [`GEMINI_STUDIO_QA090.md`](GEMINI_STUDIO_QA090.md)
15. [`GEMINI_HANDOFF090.md`](GEMINI_HANDOFF090.md) (tài liệu này)

---

## 3. Hướng Dẫn Codex & Claude Tích Hợp (Không Cần Đọc Lại Lịch Sử Chat)
1. **Kiểm thử nhanh CLI trong `TITAN_WORLD090`:**
   ```powershell
   cd "C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090"
   $env:PATH = "C:\Users\QUANG DUY\Documents\TITAN_SYNC\kit;" + $env:PATH
   lune run tests/world090_living_earth_suite.luau
   & "C:\Program Files\Blender Foundation\Blender 5.3\5.3\python\bin\python.exe" -X utf8 tools/build.py
   ```
2. **Mở nghiệm thu Roblox Studio Play:** Mở trực tiếp `build/TitanSync_World090_QA.rbxlx` trong phiên Studio riêng (không đóng `PID 34084`), bấm **F5**, duyệt đủ 4 map (`Map Next`), xác nhận `ny_empire_state`/`ny_blvd`/`sh_crosswalk_signals` tải sạch không lơ lửng, đo FPS MicroProfiler trên 3 profile `LITE/BALANCED/CINEMA` và chụp ảnh Play thật.
3. **Upload Cloud khi có Experience ID & quyền duyệt:**
   - **Sạch bản quyền upload ngay:** `148` GLB gốc CC0 (`art/halong_overhaul/exports/glb/`, `art/halong_realism_g1/exports/`, `art/hongkong080/exports/`) + `18` bộ PBR CC0 1.0 (`art/halong_realism_g1/ASSETS_LICENSES.json`, `art/hongkong080/HK_CC0_PBR_LICENSES.json`).
   - **Chờ chủ dự án duyệt bản quyền trước khi upload công khai:** `13` cụm NY/SH (`art/world090/optimized_glbs/`, tái sinh qua `tools/p0_build_world090_real_pipeline.py`).
4. **Nối Claude Combat → Environment:** Gắn `src/client/WorldCombatContract090.luau` theo mẫu trong [`reports/WORLD_COMBAT_CONTRACT090.md`](WORLD_COMBAT_CONTRACT090.md) (tương thích cả 13 sự kiện 0.9.0 và lệnh `dispatch` v0.7/v0.8 cũ).

## 4. Blocker Trung Thực Còn Mở
- `ROBLOX_STUDIO_PLAY_PENDING`: Chưa có Roblox MCP trong phiên & `RobloxStudioBeta PID 34084` đang mở bản của Claude → chưa chụp ảnh Play Mode / FPS Studio thật.
- `CLOUD_UPLOAD_BLOCKED`: Chờ Experience ID & chủ dự án phê duyệt upload `rbxassetid://` (tuyệt đối không tự upload hay đọc cookie/token).
