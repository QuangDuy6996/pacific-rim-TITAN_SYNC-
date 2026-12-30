# BẢNG THAM CHIẾU THỰC TẾ 10 GÓC — VỊNH HẠ LONG (ALPHA 0.7.0)

- **Nguồn thực tế đối chiếu:** Nghiên cứu Web thực tế (địa mạo *fenglin* karst đá vôi, rãnh ăn mòn sóng triều chân đảo, hang xuyên núi & vòm đá vào hồ kín *drowned doline*, làng chài nổi Cửa Vạn có nhà bè/lồng cá/nhà trường trên thùng phuy, nước xanh ngọc Vịnh Bắc Bộ) + 50 ảnh Wikimedia Commons (`references/halong_ocean/REF_HALONG_BAY_SHEET_01.png`, `HALONG_RESEARCH.md`).

| Góc nghiên cứu | Quan sát thực tế & tỷ lệ chuẩn (`27u` Titan) | Áp dụng trực tiếp vào `HaLongBayOverhaul070` & Blender 070 |
|---|---|---|
| 1. Toàn cảnh | Hàng trăm đảo karst phân lớp tiền cảnh → trung cảnh → hậu cảnh kéo dài tới đường chân trời | 12 biến thể đảo điêu khắc bất đối xứng (`HL_Karst_01..12`, 48 GLB `LOD0/1/2` + `COL` 18 tris), giữ Vịnh Hạ Long là vịnh mở |
| 2. Mặt biển | Nước xanh ngọc chuyển sắc theo độ sâu từ ngọc lam ven đảo → xanh lục giữa luồng → xanh thẫm vùng sâu | `HaLongBathymetry` hiệu chuẩn theo chiều cao `27u`: ven đảo `10–20%`, chiến đấu `25–40%`, sâu `40–55%`, hố Kaiju `65–85%` |
| 3. Địa hình đá | Vách đá phân tầng nứt dọc, chân đảo bị nước biển khoét lõm (*tidal notch*), vòm xuyên núi Hang Luồn | 12 mesh karst có rãnh khoét sóng thật, vòm Hang Luồn, cửa hang Sửng Sốt, Hòn Trống Mái, đá ngầm |
| 4. Vật liệu | Đá vôi xám vệt rêu đen/xanh, vệt hà biển trắng ở mực triều, gỗ cũ & thùng phuy xanh làng chài, thảm lá nhiệt đới sẫm | 10 texture PBR `512×512` (`art/halong_overhaul/textures/`) + shader phân độ sâu nước |
| 5. Tỷ lệ | Thuyền gỗ/kayak dài `2.4–7u`, du thuyền `18u`, làng chài `6u` đặt cạnh Titan `27u` & đảo cao `55–90u` | Toàn bộ 13 tàu/nhà bè/lồng cá trong `HaLongLivingBay` chuẩn tỷ lệ `27u`, phản ứng sóng thực |
| 6. Ánh sáng | Chống sương trắng đục phủ mù toàn map; giữ trời mở 40% ở luồng giữa | 6 preset chuyên biệt `HaLongLighting070` + 10 preset chung `WeatherLighting070` (`maxAtmos ≤ 0.32`, contrast cao) |
| 7. Chi tiết nhỏ | Dây neo, lốp chống va, đèn bến Cửa Vạn, phao hàng hải nhấp nháy, lan can/ống khói du thuyền, đàn chim biển | Đã hoàn thiện ở `HaLong_BayOverhaul_Master.blend` & `TitanSync_HaLongOverhaul_QA.rbxlx` (`315 parts`) |
| 8. Mật độ | Vịnh rộng cho phép đoán hướng Kaiju lặn/trồi qua khe đảo mà không dày đặc tới mức bít luồng | Bổ sung `onKaijuDive` (vùng xoáy + vệt bọt khí báo trước) & `onKaijuEmerge` (nhô nước + sóng xô tàu) |
| 9. Góc sát mặt biển | Sóng Gerstner đa tầng, bọt trắng chân đảo, sóng chữ V khi robot chạy & 2 đợt sóng thả trực thăng | `HaLongOceanEngine` + `HaLongDropFXBridge` đủ 8 pha thả trực thăng + `onMechWaterFall` |
| 10. Góc tầm đầu robot | Nhìn qua vai Titan thấy làng chài nhỏ dưới chân, du thuyền & vòm đảo lớn phía sau | Kiểm chứng trong `HaLong_12Shot_Board070.png` & clip `HaLong_Bay_CinemaFlythrough.mp4` |
