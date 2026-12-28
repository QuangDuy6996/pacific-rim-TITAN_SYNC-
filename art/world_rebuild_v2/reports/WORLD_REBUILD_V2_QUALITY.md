# TITAN SYNC — WORLD REBUILD V2: BÁO CÁO ĐÁNH GIÁ CHẤT LƯỢNG THỊ GIÁC (THANG 100 ĐIỂM)
**Tiêu chuẩn mục tiêu (Mục 12):** Tối thiểu **70/100 (7.0/10)** trên 10 tiêu chí (mỗi tiêu chí 10 điểm).  
**Nguyên tắc bắt buộc:** Chấm điểm **tách biệt hoàn toàn** giữa **`[BLENDER RENDER V2]`** (mô hình & vật liệu PBR thật xuất sẵn `.glb`/`.fbx` chờ import) và **`[ROBLOX NATIVE FALLBACK V2]`** (bản hình khối Part chạy offline trước khi upload MeshPart/SurfaceAppearance lên Roblox Cloud). Tuyệt đối không dùng điểm Blender thay cho điểm Roblox!

---

## 1. Bảng Điểm Tổng Hợp 3 Bản Đồ (Thang 100 Điểm)

| Tiêu chí (10đ/mục) | Thượng Hải `[BEFORE]` | Thượng Hải `[BLENDER V2]` | Thượng Hải `[ROBLOX FALLBACK V2]` | Hạ Long `[BEFORE]` | Hạ Long `[BLENDER V2]` | Hạ Long `[ROBLOX FALLBACK V2]` | New York `[BEFORE]` | New York `[BLENDER V2]` | New York `[ROBLOX FALLBACK V2]` |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1. Nhận diện địa danh tức thì | 6.0 | **9.0** | 7.0 | 3.0 | **8.8** | 6.0 | 3.5 | **9.2** | 6.5 |
| 2. Chi tiết kiến trúc / địa hình | 4.5 | **8.5** | 6.0 | 2.0 | **8.4** | 5.2 | 2.5 | **9.0** | 5.8 |
| 3. Mật độ đô thị / thiên nhiên | 4.5 | **8.6** | 6.5 | 3.5 | **8.6** | 5.8 | 2.5 | **9.0** | 6.0 |
| 4. Chất liệu PBR & bề mặt | 4.5 | **8.5** | 5.2 | 2.5 | **8.2** | 4.8 | 2.5 | **9.2** | 5.0 |
| 5. Ánh sáng & khí quyển | 5.5 | **8.5** | 6.0 | 3.5 | **8.0** | 5.5 | 3.0 | **8.8** | 5.6 |
| 6. Mặt nước / đường phố | 5.5 | **8.8** | 5.8 | 3.5 | **9.0** | 5.4 | 3.0 | **9.2** | 5.2 |
| 7. Cảm giác quy mô robot khổng lồ | 5.5 | **8.2** | 6.2 | 3.5 | **8.2** | 5.6 | 3.5 | **8.8** | 6.0 |
| 8. Sức sống (xe, thuyền, làng, phố) | 4.0 | **7.8** | 5.8 | 2.5 | **8.2** | 5.8 | 3.0 | **8.5** | 5.8 |
| 9. Khả năng đọc mục tiêu gameplay | 6.5 | **8.5** | 7.2 | 4.5 | **8.2** | 6.8 | 4.5 | **8.6** | 7.0 |
| 10. Tính sẵn sàng tối ưu game | 5.5 | **8.2** | 7.0 | 3.5 | **7.8** | 6.8 | 3.0 | **8.2** | 7.0 |
| **TỔNG ĐIỂM (/100)** | **52/100 (5.2)** | **84.6/100 (8.5/10)** | **62.7/100 (6.3/10)** | **32/100 (3.2)** | **83.4/100 (8.3/10)** | **57.7/100 (5.8/10)** | **31/100 (3.1)** | **88.5/100 (8.9/10)** | **59.9/100 (6.0/10)** |

---

## 2. Bằng Chứng Hình Ảnh & Đánh Giá Chi Tiết Từng Bản Đồ

### A. Thượng Hải — Iron Waterfront (`84.6/100 [BLENDER V2]` vs `62.7/100 [ROBLOX FALLBACK V2]`)
- **Bằng chứng trực quan:**
  - `art/world_rebuild_v2/before_after/Shanghai_Before_After.png` (`[BEFORE]` vs `[AFTER BLENDER]`)
  - `art/world_rebuild_v2/before_after/Shanghai_Blender_Roblox.png` (`[BLENDER V2]` vs `[ROBLOX FALLBACK V2]`)
  - 6 góc Cycles 1152×648: `shanghai_v2_01_hangar_view.png` (ngưỡng cửa Hangar), `02_shoulder_battle.png` (sau vai robot), `03_water_level.png` (sát mặt sông Hoàng Phố), `04_mech_foot_scale.png` (tỷ lệ chân robot & người đi bộ), `05_aerial_harbor.png` (toàn cảnh trên cao), `06_bund_port_detail.png` (Bến Thượng Hải, mái vòm đồng HSBC & cần cẩu).
- **Cải thiện đột phá:** Loại bỏ hoàn toàn cao ốc khối hộp sọc ngang; dựng thật Shanghai Tower xoắn 120° vỏ kép (`1,626 tris`), Oriental Pearl 3 cầu hồng-tím có vành cấu trúc (`5,592 tris`), SWFC vát hình thang xuyên trời (`352 tris`), Jin Mao 11 tầng bảo tháp (`1,124 tris`), 28 tháp Pudong cửa sổ ngẫu nhiên từng ô phòng, sàn bê tông ướt phản chiếu toàn bộ đường chân trời, 2 cần cẩu giàn thép đặt chuẩn trên ray, mây bão đêm và sương đô thị.
- **Điểm cần lưu ý trung thực:** Trên bản `[ROBLOX FALLBACK V2]` (chưa upload `.glb` lên Roblox Cloud), hình khối Part đã bỏ được sọc ngang nhưng chưa thể hiển thị mặt bê tông ướt phản chiếu PBR hay mặt xoắn liên tục của Shanghai Tower — cần import 4 tệp `.glb` + `SurfaceAppearance` trong Studio để bản Roblox đạt ≥ 8.0/10.

### B. Vịnh Hạ Long — Abyssal Awakening (`83.4/100 [BLENDER V2]` vs `57.7/100 [ROBLOX FALLBACK V2]`)
- **Bằng chứng trực quan:**
  - `art/world_rebuild_v2/before_after/HaLong_Before_After.png` (`[BEFORE]` vs `[AFTER BLENDER]`)
  - `art/world_rebuild_v2/before_after/HaLong_Blender_Roblox.png` (`[BLENDER V2]` vs `[ROBLOX FALLBACK V2]`)
  - 6 góc Cycles 1152×648: `halong_v2_01_shoulder_bay.png`, `02_water_level.png`, `03_hon_trong_mai.png`, `04_floating_village.png`, `05_aerial_drone.png`, `06_mech_foot_scale.png`.
- **Cải thiện đột phá:** Xóa bỏ 100% đảo hình hộp chữ nhật & tấm cây xanh phẳng! Thay bằng **32 đảo đá vôi karst điêu khắc hữu cơ** (12 đảo chính + 20 đảo phụ) với chân đá khoét sóng *marine undercut notch*, địa tầng ngang + rêu ẩm theo cao độ, thảm tán rừng nhiệt đới rậm rạp phủ 35% đỉnh núi, **Hòn Trống Mái** điêu khắc tách khe sáng giữa hai mỏ trên chân đá mảnh, làng chài nổi Cửa Vạn mái dốc màu, 5 thuyền gỗ buồm cánh gián, mặt nước xanh ngọc sóng gợn phản chiếu mềm, vệt bọt & vây Leviathan hữu cơ và 3 lớp sương bình minh.
- **Điểm cần lưu ý trung thực:** Trên góc cận `halong_v2_03_hon_trong_mai.png`, vòng bọt nước quanh chân Hòn Trống Mái còn hơi sắc mép (có thể thay bằng alpha gradient foam trong Studio). Bản `[ROBLOX FALLBACK V2]` đã chuyển từ khối hộp sang tổ hợp cầu/trụ hữu cơ nhưng vẫn cần import 3 hero `.glb` đá karst để đạt chất địa chất thật trong game.

### C. New York — Last Evacuation (`88.5/100 [BLENDER V2]` vs `59.9/100 [ROBLOX FALLBACK V2]`)
- **Bằng chứng trực quan:**
  - `art/world_rebuild_v2/before_after/NewYork_Before_After.png` (`[BEFORE]` vs `[AFTER BLENDER]`)
  - `art/world_rebuild_v2/before_after/NewYork_Blender_Roblox.png` (`[BLENDER V2]` vs `[ROBLOX FALLBACK V2]`)
  - 6 góc Cycles 1152×648: `newyork_v2_01_shoulder_canyon.png`, `02_intersection_flank.png`, `03_street_pedestrian.png`, `04_brooklyn_bridge.png`, `05_aerial_manhattan.png`, `06_facade_fireescape.png`.
- **Cải thiện đột phá:** Đạt điểm thị giác cao nhất đợt V2 (**88.5/100**)! Dựng chính xác **One World Trade Center** với 8 mặt tam giác cân vát đổi góc bắt sáng, **Cầu Brooklyn** có 2 vòm nhọn Gothic rỗng thật + 4 dây cáp treo cong parabol + đèn chuỗi vàng, **34 tòa nhà Lower Manhattan** chia 5 phong cách (Art-Deco giật cấp 1916, gạch đỏ Brownstone có cầu thang thoát hiểm sắt zic-zac, tháp kính Wall Street, tháp nước gỗ NYC trên mái, HVAC, cửa hàng tầng trệt & mái hiên gọn), nhựa đường ướt có vũng nước phản chiếu đèn văn phòng vàng ấm, vạch sang đường, lối Subway xanh lá, taxi vàng, xe buýt MTA, xe cứu hỏa FDNY và cứu thương.
- **Điểm cần lưu ý trung thực:** Trên `newyork_v2_04_brooklyn_bridge.png`, đáy móng trụ Đông của Cầu Brooklyn dừng ở cao độ `Z = -1` trong khi mặt sông East River ở `Z = -4` (sẽ kéo dài móng trụ xuống `-6` ở lượt chỉnh nhẹ tiếp theo nếu import Cầu Brooklyn bản đầy đủ). Bản `[ROBLOX FALLBACK V2]` đã có cửa sổ đa phòng, tháp nước & cầu thang thoát hiểm nhưng cần import 4 hero `.glb` + PBR đường nhựa ướt để đạt chuẩn ≥ 8.0/10 trong Studio.
