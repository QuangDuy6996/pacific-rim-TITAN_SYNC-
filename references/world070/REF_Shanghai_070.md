# BẢNG THAM CHIẾU THỰC TẾ 10 GÓC — THƯỢNG HẢI (ALPHA 0.7.0)

- **Nguồn thực tế đối chiếu:** Nghiên cứu Web thực tế (Yan'an Elevated Expressway, Bến Thượng Hải Puxi 400–500m nhìn sang Lục Gia Chủy Pudong, mật độ cao tầng & cầu đi bộ trên cao) + kho 30+ góc ảnh `references/world050/shanghai/REFERENCES.md` + đối chiếu video `1798512195709` (`00:12–00:16` giao chiến cạnh cầu dây văng & đường cao tốc trên cao đêm mưa).

| Góc nghiên cứu | Quan sát thực tế & tỷ lệ chuẩn (`27u` Titan) | Áp dụng trực tiếp vào `WorldShanghai` & Blender 070 |
|---|---|---|
| 1. Toàn cảnh | Phân lớp rõ 3 dải: Puxi phố cổ + khu thương mại + sông Hoàng Phố `400–500m` + chùm tháp Pudong `400–632m` | 8 khu chức năng: Tài chính Lục Gia Chủy, Đại lộ trung tâm `76–80u`, Thương mại, Bờ sông Bund, Cầu vượt đa tầng, Bến Container, Dân cư, Công trường có cần cẩu tháp |
| 2. Mặt đường | Nhựa đường ướt và đá granite vỉa hè phản chiếu như gương dưới ánh đèn neon + dải đèn pha ô tô | Sàn nhựa đường `Reflectance 0.22` + vũng nước phản chiếu `roughness 0.02–0.05` + vạch kẻ kép vàng & vạch qua đường |
| 3. Kiến trúc | Puxi đá granite/sa thạch cổ 3–8 tầng tương phản tháp kính low-E Pudong xoắn/vát, phân tầng rõ khối đế → thân → phòng kỹ thuật mái → ăng-ten | Khối đế thương mại sáng ấm + khung cửa sổ không đồng đều + đèn cảnh báo hàng không đỏ trên đỉnh + tòa đang xây kèm cần cẩu tháp |
| 4. Vật liệu | Đá granite tối màu khi ướt, kính low-E phản xạ neon, bê tông trụ cầu vượt có gờ dọc, thép container ăn mòn | PBR wet asphalt, dark wet granite, low-E glass curtain, brushed aluminum mullions, corrugated painted steel |
| 5. Tỷ lệ | Robot `27u` cao bằng ~7–8 tầng nhà; mặt tiền `X=±40u` tạo hành lang hẹp kịch tính nhưng vẫn vượt 2 chiều `Striker 25.4u + Boss 32u` | Giữ công trình cao hơn robot (`68–92u`), ngang vai (`24–32u`), và thấp dưới gối (`4–8u`: trạm xe buýt, chốt bảo vệ, ki-ốt) |
| 6. Ánh sáng | Đèn xanh lạnh gầm cầu vượt Yan'an + ánh vàng ấm cửa hàng + đèn đỉnh tháp hồng/cyan | 10 preset trong `WeatherLighting070.luau` giữ silhouette robot & Kaiju nổi bật, không che vòng báo đòn |
| 7. Chi tiết nhỏ | Biển neon dọc/ngang, rào chắn, cầu đi bộ kính-thép, taxi xanh ngọc, xe buýt, đèn giao thông, cống thoát nước | 40 nhóm trong `StreetAssetCatalog070.luau` + xe/đèn sát chân robot tại điểm đáp `(0, 47)` |
| 8. Mật độ | Chùm tháp trung cảnh chồng lớp tới chân trời, không lộ rìa bản đồ | 3 tầng LOD (chiến đấu tương tác → trung cảnh instanced → đường chân trời Lục Gia Chủy) |
| 9. Góc tầm thấp | Trụ cầu vượt bê tông lớn tạo khoang bóng đổ kịch tính phía trên đầu xe | `SH_Overpass_MainSpan` tại `Z=-14`, gầm thoáng `38u > Boss 34.43u`, không che 3 điểm đáp thông trời |
| 10. Góc tầm đầu robot | Nhìn ngang tầng 7–8 thấy trực tiếp văn phòng sáng đèn, biển quảng cáo dọc & đường chân trời Lục Gia Chủy phía xa | Kiểm chứng trực tiếp trong `Shanghai_12Shot_Board070.png` (ô #3 `MechHeadHeight`) |
