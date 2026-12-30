# M02 REFERENCE LIBRARY — VỊNH HẠ LONG (`references/080/HaLong/`)
> Tag: `REFERENCE` — Dùng nghiên cứu hình khối, địa chất, thảm thực vật, ánh sáng, quy mô thực tế. Toàn bộ asset 3D được dựng mới nguyên bản cho TITAN SYNC.

## 1. Nguồn tham khảo ngoài đời thực (24 điểm đối chiếu địa danh & kiến trúc)
| ID | Địa danh / Chủ đề | Góc nhìn | Nguồn tham khảo công khai | Quyết định thiết kế áp dụng vào 0.8.0 |
|---|---|---|---|---|
| HL-01 | Hòn Trống Mái (Đỉnh thắt đáy) | Ngang tầm mặt nước | VietnamNet / UNESCO Ha Long Photography | Đảo #01–#02: eo đá bị sóng bào mòn mạnh sát mực nước `Y=13.02u`, phần đỉnh loe rộng |
| HL-02 | Hòn Ti Tốp (Bãi cát hình trăng khuyết & chòi quan sát) | Toàn cảnh trên cao | VNGuide / Ha Long Drone Survey | Đảo #03: dốc đá thoải một bên có bãi cát nông (`depth=3.5u`) + chòi/bến neo phía nam |
| HL-03 | Hang Luồn (Vòm đá xuyên thủy) | Ngang mặt nước hướng vào vòm | Ha Long Bay Cave Reference | Đảo #04–#05: khoét vòm xuyên núi cao >22u đủ rộng cho tàu cá & sóng đi qua |
| HL-04 | Hang Sửng Sốt (Cửa hang vách dựng) | Cận cảnh vách đá | Ha Long Karst Geomorphology | Đảo #06: vách đá vôi đứng dựng phân lớp địa tầng ngang rõ, hốc hang tối tạo chiều sâu |
| HL-05 | Bái Tử Long (Dãy đảo sống lưng dài) | Góc đường chân trời | Ha Long Aerial Panorama | Đảo #17–#24: các dãy karst liên hoàn tầng xa, màu xanh-xám mờ theo chiều sâu khí quyển |
| HL-06 | Làng chài Cửa Vạn | Trên cao & mặt nước | VNGuide Cultural Heritage | Nhà bè kết phao thùng nhựa/gỗ ghép cụm trong vịnh kín sóng, mái tôn/ngói có dây neo & cầu phao |
| HL-07 | Rừng nhiệt đới bám đỉnh & khe đá | Cận cảnh thảm thực vật | Tropical Karst Ecology | Độ dốc `< 38°` mọc tán rừng đậm, `38°–62°` bụi cây + dây leo buông rủ, `> 62°` đá trần lộ vân |
| HL-08 | Ngấn triều ướt & hà biển (Tidal Notch) | Cận cảnh chân đảo | Coastal Limestone Erosion | Dải đá tối ướt bóng (`Roughness 0.24`, `Y = SEA - 1.5 .. SEA + 3.2`) + viền bọt trắng liên tục |
| HL-09 | Du thuyền gỗ & tàu sắt Vịnh Hạ Long | Mặt nước ngang hông mech | Ha Long Cruise Fleet Refs | Tỷ lệ tàu dài 18–26u (bằng 0.7–0.95× chiều cao Titan 27u) để nổi bật kích thước khổng lồ |
| HL-10 | Sương sớm & hoàng hôn vịnh | Toàn cảnh góc rộng | iStock / Ha Long Dawn & Dusk | Giữ `Atmosphere.Density <= 0.28`, tránh màn sương trắng đục làm mất silhouette đảo |
| HL-11..24 | Tham chiếu bổ sung từ thư viện cục bộ `references/world050/halong/` & `references/halong_overhaul/` | Đủ 6 nhóm góc nhìn (Toàn cảnh, Chân trời, Mặt nước, Địa chất, Đêm, Giông) | Kho tham khảo cục bộ đã kiểm kê | 24 đảo xếp bố cục bất đối xứng: 8 đảo tiền/cận chiến, 8 đảo trung cảnh, 8 đảo hậu cảnh chân trời |

## 2. Phân tích trực tiếp Video Downloads (`1798555067058`, `1798594567650`, `1798594567699`)
- **`1798594567699` @ `00:10`:** Robot lội nước sâu ngang hông/ngực (~48–52% chiều cao), sóng mũi (bow wave) đẩy bọt trắng cao về phía trước, đèn pha vai rọi xuyên sương đêm, đường chân trời thành phố sáng thấp. → Áp dụng vào **M06 (`SEA = 13.02u` trên mech 27u = 48.2%)** và **M07 (`WalkPush` + `RunVWake`)**.
- **`1798594567650` @ `00:04–00:06`:** Nước biển xanh lục bảo tối xuyên sáng ở đỉnh sóng, màn bụi nước bùng lên bao quanh chân khi va chạm mạnh, ánh sáng ngược giữ đường viền giáp cực sắc. → Áp dụng vào **`HaLongOcean080`** và preset **`SeaStorm` / `UrbanNight`**.
- **`1798555067058` @ `00:10`:** Bức tường nước bất đối xứng dựng cao hơn hông mech kèm bọt khí dày khi tiếp nước từ trực thăng. → Áp dụng vào **`HelicopterDropMistAndSurge`**.
