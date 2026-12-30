# GEMINI_080_NEWMAPS — 3 Bản Đồ Mới (Tokyo · Hong Kong · San Francisco) & API Độ Cao IK

> Chỉ triển khai sau khi 3 bản đồ cốt lõi (Thượng Hải, New York, Vịnh Hạ Long) và toàn bộ hệ thống nền P0–P2 vượt qua kiểm thử 100%.

## 1. Bảng Đối Chiếu 3 Thành Phố Mới (Tất Cả Đều Mang Tiền Tố `World_` Cho `CameraClear.luau`)

| Bản đồ | Module Luau & Tiền tố `World_*` | Cảnh Blender 5.3 | Bảng 20 góc `[BLENDER_RENDER]` | Điểm nhấn địa lý & gameplay |
| :--- | :--- | :--- | :--- | :--- |
| **Tokyo** | `WorldTokyo080.luau` (`World_Tokyo_ShibuyaShinjuku`) | `art/world080/Tokyo_City080.blend` | `renders/world080/Tokyo_20Shot_Board080.png` | Giao lộ chéo Shibuya `80u`, cầu tàu điện Yamanote gầm thoáng `38.5u` có đoàn tàu 4 toa, cao ốc Shinjuku + phố Izakaya thấp, công viên hoa anh đào, cảng vịnh Tokyo; hỗ trợ cả **Ngày** & **Đêm mưa**. |
| **Hong Kong** | `WorldHongKong080.luau` (`World_HongKong_VictoriaHarbour`) | `art/world080/HongKong_City080.blend` | `renders/world080/HongKong_20Shot_Board080.png` | Chiến trường liên hoàn **Biển nông Victoria Harbour (`Z<-85`) → Bến phà Star Ferry xanh-trắng → Đại lộ cao ốc mật độ cực cao (`78u`) + Cầu đi bộ trên cao (`38.5u`) → Đồi núi Victoria Peak bậc thang**. |
| **San Francisco** | `WorldSanFrancisco080.luau` (`World_SanFrancisco_BayHills`) | `art/world080/SanFrancisco_City080.blend` | `renders/world080/SanFrancisco_20Shot_Board080.png` | Địa hình **dốc thật liên tục** leo từ cầu cảng `Y=0` lên đồi phố `Y=+24.5u` (`~9.9°`), nhà Victorian đa sắc bám dốc không hở móng, ray xe điện cáp, tháp tài chính, **cầu treo cam quốc tế** nguyên bản & sương biển mỏng (`fog ≤ 0.36`). |

## 2. Giao Diện Dữ Liệu Độ Cao & Pháp Tuyến Cho Hệ Thống IK Của Claude (`WorldHeightQuery080.luau`)
- **Hàm gọi (`0` lỗi `luau-analyze`):** `WorldHeightQuery080.sample(mapId, x, z)` trả về `{ height, nx, ny, nz, slopeDeg, waterDepth, surface }`.
- **Kiểm chứng CLI (`L80_16` PASS):**
  - San Francisco: Cầu cảng `Z=-100` → `Y=0.0u`; Giữa dốc phố `Z=+20` → **`Y=14.0u`, `slopeDeg=9.9°`**, vector pháp tuyến chuẩn hóa `|n| = 1.000`.
  - Hong Kong: Mặt vịnh `Z=-110` → `waterDepth=10.4u`; Đại lộ `Z=0` → `Y=0.0u`; Sườn đồi `Z=+145` → `Y=9.5u`.
- **Tấm so sánh 3 thành phố mới:** `renders/world080/ThreeNewCities_Showcase080.png` + Video flythrough `renders/world080/LivingWorld080_NewCities_Flythrough.mp4` `[BLENDER_RENDER]`.
- **Trạng thái tích hợp:** Đã nhúng đầy đủ vào Place QA `build/TitanSync_LivingWorld080_QA.rbxlx` (`PENDING_STUDIO` để kiểm tra Play Mode thật).
