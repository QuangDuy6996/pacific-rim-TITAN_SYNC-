# THAM CHIẾU GIAO THÔNG ĐÔ THỊ, TỶ LỆ ROBOT & ĐỐI CHIẾU CHẤT LƯỢNG NỀN (M04–M05)

## 1. Phân Tích 3 Video Gameplay Trong Downloads (`GameplayScale_ContactSheet.png`)
- **Video 1 (`V1_WaterCityNight` — 576×1024, 38.3s):** Robot đi xuyên vùng nước sâu giữa cảng/thành phố mưa đêm. Tòa nhà xung quanh cao gấp **1.5–4.5× chiều cao robot**; mặt nước + bầu trời chiếm ~55% khung hình tạo cảm giác không gian cực thoáng; đèn pha robot & đèn cửa sổ thành phố tạo tương phản mạnh trên nền tối ẩm ướt.
- **Video 2 (`V2_UrbanWalkDusk` — 576×576, 11.7s):** Robot bước đi trên đại lộ hoàng hôn. Xe ô tô dài `~3.2–4.2 studs` nằm chỉ ngang cổ chân robot (`H = 27.0 studs`), xe buýt cao `~2.2 studs` chỉ tới nửa ống chân, đèn đường cao `~6–7 studs` ngang đầu gối robot — **đây chính là thước đo tỷ lệ vàng khiến robot trông nặng hàng nghìn tấn!**
- **Video 3 (`V3_HangarLaunch` — 830×576, 19.5s):** Chuyển cảnh từ nhà chứa công nghiệp ra đường phố và đại dương, camera thấp làm nổi bật kích thước vai và sải bước.

## 2. Bảng Tỷ Lệ Quy Chuẩn (`H_robot = 27.0 studs ≈ 79 m` — `1 stud ≈ 2.9 m` quy mô công trình)
| Đối tượng | Kích thước chuẩn (studs) | Tỷ lệ so với Robot (`27u`) | Ghi chú |
|---|---:|---|---|
| **Hero Mech (TS01 / Gipsy)** | Cao `27.0`, rộng vai `18–22` | `1.00 H` | Khớp 100% hợp đồng `MAINTENANCE_CONTRACT050.md` |
| **Người đi bộ / Kỹ sư** | Cao `1.05–1.35` | `~0.04 H` | Luôn thấy rõ cạnh vỉa hè, trạm xe buýt |
| **Sedan / Taxi / Cảnh sát** | Dài `3.8–4.4`, rộng `1.8`, cao `1.3` | Ngang bàn chân | Đạp lên sẽ móp bẹp & vỡ kính |
| **Xe buýt / Xe cứu hỏa / Container** | Dài `8.5–11.5`, rộng `2.4`, cao `2.4–2.9` | Nửa ống chân | Cần làn đường rộng `>= 4.0 studs/làn` |
| **Đại lộ chính (6 làn + vỉa hè)** | Rộng `32–42` studs | `1.5×` rộng vai robot | Đủ chỗ 2 robot giao chiến & xoay người 180° |
| **Đèn đường / Biển báo / Đèn giao thông** | Cao `6.5–8.5` | Ngang gối robot | Rung lắc khi bước chân, đổ gãy khi bị quét đuôi |
| **Nhà trung tầng / Chung cư** | Cao `24–48` | `0.9–1.8 H` | Tòa gạch NYC / chung cư Thượng Hải |
| **Cao ốc chiến đấu / Tháp văn phòng** | Cao `50–105` | `1.9–3.9 H` | 5 trạng thái phá hủy `STATE 0..4` |
| **Siêu tháp Landmark (Shanghai Tower / One WTC)** | Cao `145–210` | `5.5–7.8 H` | Mốc định vị đường chân trời toàn bản đồ |

## 3. Đối Chiếu Chất Lượng Hiện Tại (Baseline M04) Trước Khi Nâng Cấp
| Hạng mục | World Rebuild V2 (`a5c4930`) | Hạn chế cần khắc phục ở đợt này | Mục tiêu đợt Living Cities & Destruction |
|---|---|---|---|
| **Mật độ thành phố** | ~30–40 công trình/map | Chưa đủ mật độ 3 lớp (60–150 cao tầng + 150–450 trung tầng + 300–800 nền) | Đạt đầy đủ mật độ biểu kiến 3 lớp bằng instancing & merged skyline |
| **Kiến trúc chi tiết** | Mặt ngoài khá tốt nhưng rỗng ruột | Chưa có khung thép lõi/mặt sàn bên trong để phá hủy, thiếu cầu vượt đa tầng & hầm/bãi đỗ | 20–30 biến thể/thành phố có lõi thép + sàn + HVAC + cầu vượt + mặt dựng nhiều lớp |
| **Giao thông sống** | 8 xe chạy thẳng 1 chiều | Thiếu lane graph 2 chiều, đèn đỏ thật, giữ khoảng cách, đổi tuyến khi đường sập, 60–120 xe | `TrafficGraph` + `TrafficController` + `VehiclePool` + `VehicleDamage` (16 loại phương tiện, 60–120 xe Cinema) |
| **Phá hủy 5 trạng thái** | Thu nhỏ/nghiêng Part đơn giản | Chưa có 5 state `0..4` pre-fractured lộ khung thép, chưa có 6 vùng va chạm, chưa đồng bộ 2 client & rejoin | `DestructionConfig` + `BuildingDamage` + `DebrisPool` + `FireSmokeController` + pre-fractured Blender meshes + đồng bộ multiplayer/rejoin |
| **Tương tác bước chân/chiến đấu** | Chưa nối đủ 7 tình huống | Thiếu vết nứt đường, xe bẹp khi đạp, vai cọ vỡ kính, ngã chuỗi điểm tiếp xúc, quét đuôi | `EnvironmentalFX` + `WaterDisplacement` + `WORLD_MECH_CONTRACT050.md` |
