# TITAN SYNC ALPHA 0.8.0 — VISUAL QA & SELF-CRITIQUE REPORT (M04, M16, M21)

- **Worktree / Branch:** `TITAN_WORLD080` / `feature/world080`
- **NHÃN NGUỒN HÌNH ẢNH BẮT BUỘC:**
  - Mọi ảnh kiểm định dưới đây là **`[BLENDER RENDER]`** (Cycles CPU `--threads 4`, AgX, Denoiser OpenImageDenoise).
  - **`ROBLOX STUDIO PLAY`:** **`NOT VERIFIED`** (bị chặn upload Cloud theo chính sách & chưa nghiệm thu 3D trong Studio; ảnh `TITAN_HALONG_INTEGRATED/HaLong_MCP_HUD.jpg` trước đây là lỗi viewport trắng chỉ thấy HUD — không tính là đạt).

---

## 1. Vòng Kiểm Định 1 → 2: Vịnh Hạ Long 24 Đảo Karst (`M04_HaLong24_Verify.png`)
| Hạng mục | Vòng 1 (Lỗi phát hiện khi mở ảnh) | Hành động sửa trong Vòng 2 | Kết quả kiểm định Vòng 2 (`[BLENDER RENDER]`) |
|---|---|---|---|
| **Ánh sáng bầu trời** | Nishita `Strength = 0.72` cháy trắng bầu trời & loá mặt biển | Hiệu chuẩn lại `Strength = 0.085`, `sun_elevation = 12.5°`, `AgX` | **ĐẠT:** Bầu trời hoàng hôn dịu, phản xạ mặt nước xanh ngọc rõ nét |
| **Chất liệu đá vôi** | Tiling `scale=0.045` trên map 256px lộ vệt sọc lặp | Nâng lên `384×384` PBR phi tuần hoàn + vệt nước mưa dọc + `scale=0.015` | **ĐẠT:** Vách đá hữu cơ có rêu, ngấn triều ướt và phân tầng tự nhiên |
| **Thảm thực vật** | 6 khối cầu xếp chồng lộ dạng trên đỉnh | Phân bổ 8–18 cụm tán lá ôm dốc theo pháp tuyến mặt trên (`normal.z > 0.26`) | **ĐẠT:** Phủ tán rừng tự nhiên dọc đỉnh & khe đá |
| **Du thuyền & Tỷ lệ** | 3 hộp trắng chồng đơn giản | Dựng thân tàu mũi nhọn, kính cabin tối, boong gỗ, ống khói + mech 27u ngập 48.2% | **ĐẠT:** Rõ tỷ lệ du thuyền `26u` vs Titan `27u` vs đảo `62–172u` |

---

## 2. Kiểm Định M16 Auxiliary Support Hangar (`M16_SupportHangar080_Hero.png`)
- **Nguồn:** `[BLENDER RENDER]` (`art/world080_overhaul/SupportHangar080.blend`, `SupportHangar080_LOD0.glb`, round-trip PASS `v16008_p8228`).
- **Đánh giá trực tiếp:** Rõ ray cẩu vàng 200T, giàn giáo 3 tầng, tay piston thủy lực mạ crôm hai bên vai, tia lửa hàn cam tương phản thép xanh lạnh, tháp điều khiển kính và 7 Anchor độc lập (`DoesNotOverrideMainHangar = true`).

---

## 3. Vòng Kiểm Định M21: 3 Bảng 12-Shot Polish (36 góc: Hạ Long, Thượng Hải, New York)
- **Tệp ảnh kiểm chứng (`[BLENDER RENDER]`):**
  - [M21_HaLong_12Shots_Board.png](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD080/art/world080_overhaul/renders/M21_HaLong_12Shots_Board.png)
  - [M21_Shanghai_12Shots_Board.png](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD080/art/world080_overhaul/renders/M21_Shanghai_12Shots_Board.png)
  - [M21_NewYork_12Shots_Board.png](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD080/art/world080_overhaul/renders/M21_NewYork_12Shots_Board.png)
- **Lỗi phát hiện ở Vòng 1 & Đã sửa sạch ở Vòng 2:**
  - *Ha Long Shot #4 (`04_Material`):* Vòng 1 camera đứng sát khe tối của đảo `HL24_05` → Vòng 2 lùi ra `(-78, 66, 18)` thấy rõ bề mặt đá vôi nắng chiếu + thảm xanh.
  - *Shanghai & New York Shots `02/04/05/06/07/08/10/11/12`:* Vòng 1 đặt tọa độ `X = ±35..85` xuyên vào bên trong các khối cao ốc dày đặc → Vòng 2 khóa toàn bộ góc phố trong hành lang đại lộ mở `X ∈ [-9..9]` và góc trên cao `Z >= 125`. **Kết quả kiểm định trực tiếp Vòng 2: 36/36 góc rõ ràng, `0` góc xuyên tường**, thể hiện rõ chiến đấu giữa hẻm phố, xe cộ, thang thoát hiểm, ánh sáng ngày/đêm/mưa/hậu chiến!
- **Bước nâng cấp tiếp theo ngay lập tức:** Tích hợp **15 bộ model 3D thật New York & Thượng Hải** theo chỉ thị bổ sung `AI_SHARED/GEMINI_CITY_ZIPS080.txt` (giữ chi tiết & texture sát model gốc 1:1).
