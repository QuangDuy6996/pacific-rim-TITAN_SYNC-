# TITAN SYNC ALPHA 0.8.0 — ROBLOX ASSET IMPORT & VISUAL PARITY GUIDE (M03)

## 1. Tại sao đồ họa `TitanSync_HaLong.rbxlx` hiện bị tụt chất lượng so với Blender Render?
Phân tích trực tiếp `TITAN_HALONG_INTEGRATED/Bay.inc` và `live.json` chỉ rõ **4 nguyên nhân kỹ thuật gốc**:
1. **Dùng `LOD2` (~18% tam giác) thay vì `LOD0/LOD1`:** Mọi vách đá tầng, khe nứt, hốc chân sóng bị lược bỏ trước khi vào Roblox.
2. **Dùng `EditableMesh` chỉ có Vertex Color phẳng — KHÔNG có `SurfaceAppearance` PBR:** Mất hoàn toàn `BaseColorMap`, `NormalMap`, `RoughnessMap`, `MetalnessMap`, và `AO`. Ánh sáng mặt trời/đêm không tạo được nổi khối vách đá ướt hay chi tiết lớp địa tầng.
3. **Gom 6 đảo vào 1 khối `EditableMesh` (`Gemini_Karst_1`, `Gemini_Karst_2`):**
   - `Bay.inc` nạp toạ độ thế giới trực tiếp vào `AddVertex(pos3)` rồi lại gán `piece.CFrame = CFrame.new((lo+hi)*0.5)` → gây **lệch gốc toạ độ (double-offset origin)**!
   - Kích thước bounding box 440×150×492u khiến frustum culling kém hiệu quả và `CanCollide = false`.
4. **Ảnh chụp MCP (`HaLong_MCP_HUD.jpg`) bị lỗi viewport 3D trắng:** Chỉ thấy ScreenGui HUD, chưa phải bằng chứng 3D thực tế trong Play.

---

## 2. Chuẩn Pipeline Blender 5.3 -> Roblox Studio (Bắt buộc từ 0.8.0)

| Thông số | Quy chuẩn 0.8.0 | Mục đích |
|---|---|---|
| **Tỷ lệ chuẩn** | `1 unit = 1 Roblox stud` (`Titan_Gipsy = 27.0u`, `Leatherback = 26.3u`, `SEA = 13.02u`) | Không scale lệch giữa Blender và Roblox |
| **Pivot / Origin** | Bottom-Center `(0, 0, 0)` riêng cho **từng** đảo/công trình (KHÔNG gom cụm 6 đảo!) | Tránh lỗi double-offset & bật frustum culling chuẩn |
| **Trục xuất GLB** | `export_yup = True`, `export_apply = True`, `export_normals = True`, `export_texcoords = True` | Khớp hệ trục Y-Up của Roblox Studio |
| **Bộ Map PBR 4 kênh** | `*_BaseColor.png` (đã tích hợp AO), `*_Normal.png`, `*_Roughness.png`, `*_Metalness.png` | Dùng cho `SurfaceAppearance` (AlphaMode=Overlay/Opaque) |
| **LOD & Collision** | `*_LOD0.glb` (100%), `*_LOD1.glb` (~45%), `*_LOD2.glb` (~18%), `*_COL.glb` (12 tris convex) | Đạt 60 FPS Intel UHD / 30 FPS Mobile mà vẫn giữ chi tiết cận cảnh |
| **Kiểm tra khép kín** | Round-trip re-import GLB (`0 NaN/Inf`, `verts > 0`, `UVs >= 1`) | Chặn mesh hỏng trước khi bàn giao Studio |

---

## 3. Quy trình nạp vào Roblox Studio (Dành cho Codex / Người dùng có quyền Upload)

> **CHÍNH SÁCH AN TOÀN:** Gemini **KHÔNG** tự ý upload asset lên Roblox Cloud (`IMPORT_READY`, `BLOCKED_UPLOAD_POLICY`). Toàn bộ file `.glb`, bộ 4 PNG PBR và `manifest.json` đã sẵn sàng tại đĩa cục bộ.

### Bước 1: Bulk Import Mesh
1. Mở Roblox Studio → **Asset Manager** → **Bulk Import** → chọn thư mục `art/world080_overhaul/exports/halong24/` (ưu tiên `*_LOD0.glb` cho 8 đảo cận chiến & `*_LOD1.glb` cho 16 đảo trung/hậu cảnh).
2. Thiết lập Import:
   - `Scale Unit`: Stud (1:1)
   - `Import as Single Mesh`: Checked (cho từng đảo riêng lẻ)
   - `Invert Negative Faces`: Unchecked (đã chuẩn outward normal trong Blender)
   - `CollisionFidelity`: `Hull` hoặc ghép riêng `*_COL.glb` với `Transparency = 1`, `CanCollide = true`, còn mesh hiển thị `CanCollide = false`.

### Bước 2: Gắn `SurfaceAppearance` PBR (Khắc phục hoàn toàn lỗi "khối đất sét phẳng")
Với từng `MeshPart` đá vôi Hạ Long, chèn child `SurfaceAppearance`:
- `ColorMap`: `HaLong_Limestone_BaseColor.png` (hoặc biến thể `WetTidal` / `Canopy`)
- `NormalMap`: `HaLong_Limestone_Normal.png`
- `RoughnessMap`: `HaLong_Limestone_Roughness.png`
- `MetalnessMap`: `HaLong_Limestone_Metalness.png`

### Bước 3: Ánh sáng & Nước đồng bộ
- `Terrain Water` mặt nước đặt đúng `Y = 13.02` (`HaLongWaterCalibration080.SEA_LEVEL`).
- `Lighting.Technology = Future` (hoặc `ShadowMap` ở mức Lite), `Atmosphere.Density <= 0.28` để không mù trắng silhouette đảo.
- Khởi chạy `HaLongOcean080` + `WeatherSystem080` + `WorldCombatAdapter080`.
