# BẢNG THAM CHIẾU THỰC TẾ 10 GÓC — NEW YORK (ALPHA 0.7.0)

- **Nguồn thực tế đối chiếu:** Nghiên cứu Web thực tế (Midtown & Lower Manhattan street canyon tỷ lệ `H/W = 3–5`, luật giật cấp 1916, Local Law 11 sidewalk sheds/giàn giáo công trường, tháp nước gỗ tuyết tùng trên mái, lối xuống tàu điện quả cầu xanh/đỏ, cầu thang thoát hiểm sắt zic-zac) + kho ảnh `references/world050/newyork/REFERENCES.md` + đối chiếu video street combat.

| Góc nghiên cứu | Quan sát thực tế & tỷ lệ chuẩn (`27u` Titan) | Áp dụng trực tiếp vào `WorldNewYork` & Blender 070 |
|---|---|---|
| 1. Toàn cảnh | Mạng đường dạng lưới chữ nhật, giao lộ dày đặc, One WTC vát 8 mặt tam giác & Cầu Brooklyn vòm Gothic ở East River | 11 khối Manhattan so le trong khu chiến đấu + 2 đường vòng Tây/Đông `X=±98u` + Công viên nhỏ `NY_PocketPark_West (-60, 14)` + One WTC + Cầu Brooklyn |
| 2. Mặt đường | Nhựa đường sẫm có nắp cống bốc hơi nước, vạch tim kép vàng, vạch qua đường trắng đậm, vũng nước phản chiếu taxi vàng | Sàn nhựa đường ướt có vạch chuẩn NYC, nắp cống hơi nước mềm mịn, trụ cứu hỏa đỏ góc phố |
| 3. Kiến trúc | Xen kẽ nhà gạch đỏ/brownstone có cầu thang sắt zic-zac, tòa đá vôi giật cấp 1916 và tháp kính Midtown | Phân tầng chiều cao rõ: cao hơn robot (`64–100u`), ngang vai (`24–30u`), thấp dưới gối (`4–7u` giàn giáo/ki-ốt/lối Subway) |
| 4. Vật liệu | Gạch nung trầm, đá vôi xám ấm, thép cầu thang thoát hiểm tối màu, gỗ tuyết tùng tháp nước, thép giàn giáo & bạt công trình | PBR brick masonry, weathered limestone, dark iron fire-escape, cedar wood tank, wet asphalt, reflective glass |
| 5. Tỷ lệ | Tỷ lệ hẻm phố `H/W` mạnh tạo cảm giác bị bao quanh khi đứng trên đại lộ | Đại lộ chính `76–80u` mặt tiền-đến-mặt tiền (`X=±40u`), đủ vượt 2 chiều `Robot 25.4u + Boss 32u` và đủ độ cao áp chế |
| 6. Ánh sáng | Nắng xiên khe nhà lúc hoàng hôn / đèn đường hổ phách + đèn cửa hàng tầng trệt ấm + đèn đỏ/xanh xe cứu hỏa & NYPD | 10 preset ánh sáng trong `WeatherLighting070.luau` giữ rõ hình khối robot giữa hẻm phố tối |
| 7. Chi tiết nhỏ | Giàn giáo vỉa hè Local Law 11, tháp nước mái, lối Subway quả cầu xanh, taxi vàng, xe buýt MTA, FDNY, biển quảng cáo | Bổ sung giàn giáo công trường (`NY_ScaffoldingBay`), ki-ốt báo thấp hơn gối, biển quảng cáo nguyên bản, đầy đủ 4 loại xe |
| 8. Mật độ | Khối nhà bám sát vỉa hè, giao lộ so le tạo góc rẽ và hẻm nhánh liên hoàn | Không khoét rỗng tâm, giữ `NY_PocketPark_West` + hẻm Đông `Z=-18` làm đường vòng chiến thuật |
| 9. Góc tầm thấp | Giàn giáo vỉa hè, biển Subway và đầu xe taxi tạo tầng cận cảnh ngay mắt người đi bộ / cổ chân robot | Kiểm chứng trực tiếp trong `NewYork_12Shot_Board070.png` (ô #2 `StreetLevel`) |
| 10. Góc tầm đầu robot | Nhìn ngang các tầng cầu thang sắt, cửa sổ văn phòng sáng tối xen kẽ và biển quảng cáo góc phố | Kiểm chứng trực tiếp trong `NewYork_12Shot_Board070.png` (ô #3 `MechHeadHeight`) |
