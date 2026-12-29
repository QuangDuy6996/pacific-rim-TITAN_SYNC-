# PHÂN TÍCH VIDEO THAM CHIẾU CHIẾN ĐẤU 050

Dữ liệu thô: `references/combat050/video_analysis/9291.json`, `9346.json`. Ảnh ghép và khung chính chỉ để trên máy, không vào Git.

## 1. Hai video

| | 9291 | 9346 |
|---|---|---|
| Kích thước | 1038 × 576 | 1024 × 576 |
| Tốc độ file | 30 fps | 23,976 fps |
| Khung, thời lượng | 8.430 khung, 281 s | 1.739 khung, 72,5 s |
| Số cảnh | 239 | 59 |
| Khung lặp | 2.308 (phim 24 fps chép sang 30 fps) | 88 |

Cả hai là bản dựng lại từ cùng một trận đánh ở cảng trong phim.

**Cách đo:** chương trình tìm chỗ cắt cảnh theo độ khác nhau giữa các khung, còn mốc thời gian đọc bằng mắt trên từng khung. Sai số mốc khoảng ±1 khung (0,04 s). Góc nghiêng và độ nhấp nhô là ước lượng trên ảnh 2D, sai số khoảng ±5° và ±3 %.

**Không đo được:** góc từng khớp trong không gian ba chiều, vị trí trọng tâm chính xác và lực. Cảnh rất ngắn, máy quay luôn chuyển động, mưa và nước che thân. Hai video **không có cảnh nào cho thấy rõ cơ cấu phản lực ở khuỷu tay Gipsy**, nên cú đấm phản lực trong game là thiết kế của dự án, dựa trên phản lực của robot ba tay và đòn búa.

## 2. Số đo và cách dùng

| Đoạn | Đo được | Trong game (`MechMoves`) | Lý do khác nhau |
|---|---|---|---|
| Chạy, 9346 1,33–3,67 s | 1,47 s mỗi bước; hạ 0,61 s, lên 0,84 s; nhấp nhô 13 % | Bước chậm 1,2 s, nhanh 0,74 s; nhấp nhô nhỏ hơn nhiều | Đúng khoảng nhịp trong yêu cầu trước; nhấp nhô 13 % làm người chơi khó ngắm |
| Bàn chân đáp, 9346 17,18 s | Rơi 0,17–0,35 s, lắng 0,5 s | Lò xo gối 1,7 Hz, lắng khoảng 0,5 s | Khớp |
| Đòn búa, 9291 2:53 | Lửa đỉnh sau 0,25 s, tắt 0,5 s; chạm sau khoảng 0,9 s | `HammerFist` chạm 0,85 s; `Smash` 0,95 s | Khớp |
| Phản lực, 9291 42,4 s | Lửa đi trước cú đánh 0,4 s, cháy 1,9 s | `Rocket`: mồi 0,50, cháy 0,70, chạm 1,05, tắt 1,24 | Lửa đi trước 0,35 s; cháy ngắn hơn để không giống robot đang bay |
| Pháo tay, 9291 36,6 s | Nòng trượt 0,8 s | `PlasmaReady`: mở 0,18, khóa 1,20 | Thêm thời gian vì bàn tay phải tách ra thật |
| Plasma, 9346 53 s | Đầy 0,55 s, giữ 0,45 s, tắt 1,9 s | `PlasmaCharge` tới `PlasmaReady` 0,54 s; tia 0,77 s | Tắt nhanh hơn để trả quyền điều khiển |
| Bệ ngực, 9346 27 s | Đèn → giáp sau 0,25 s → ống sau 0,42 s → ổn định sau 0,56 s | `ChestBarrage`: đèn 0,02, giáp 0,25, ống 0,40, khóa 0,98, bắn 1,55 | Cùng thứ tự và nhịp |
| Kiếm, 9346 54,5 s | Trượt ra 1,2 s | `BladeDraw` khóa ở 0,50 s | Nhanh hơn vì là vũ khí cận chiến |

**Tốc độ thật và quay chậm:** nhịp bước, thời gian rơi và lửa trong cùng một video khớp nhau, nên các đoạn trên được coi là chạy đúng tốc độ. Phần lớn khung lặp ở 9291 là do đổi 24 sang 30 fps, không phải quay chậm.

## 3. Điều rút ra

1. Robot nặng không phải vì chậm đều. Nó lấy đà lâu, đánh nhanh trong 0,15–0,25 s, rồi lắng lâu hơn lúc đánh.
2. Ánh sáng luôn báo trước máy móc, máy móc báo trước lực.
3. Mỗi cú đánh kéo cả thân. Đòn búa gập thân khoảng 80°, cánh tay chỉ là phần cuối.
4. Phần lớn cảm giác va chạm đến từ một khung sáng mạnh ngay lúc chạm, sau đó là khói tan chậm.
5. Giáp mở theo từng tấm, không cùng lúc.

## 4. Cơ khí và sinh cơ học dùng để dựng

| Nguyên lý | Nguồn | Áp dụng |
|---|---|---|
| Lực đấm đi từ chân qua gối, hông, vai, khuỷu tới nắm tay | [Straight right punch](https://www.researchgate.net/publication/281098708_Kinematics_of_Straight_Right_Punch_in_Boxing), [amateur boxers 3D](https://www.researchgate.net/publication/327906831_An_analysis_of_the_three-dimensional_kinetics_and_kinematics_of_maximal_effort_punches_among_amateur_boxers), [elite boxers 2026](https://link.springer.com/article/10.1186/s13102-026-01738-1) | Các rãnh hông, ngực, vai, khuỷu đạt đỉnh lần lượt, không cùng khung |
| Xy lanh máy xúc chạy 0,2–0,3 m/s và giảm chấn ở cuối hành trình | [Scientific Reports](https://www.nature.com/articles/s41598-025-17788-3), [boom cylinder cushion](https://www.researchgate.net/publication/272599579_Research_on_Cushion_of_Boom_Cylinder_in_Hydraulic_Excavator) | Tấm giáp có tốc độ tối đa và chậm dần trước khi khóa |
| Nặng và máy móc, không phải quay chậm | [Art of VFX](https://www.artofvfx.com/pacific-rim-hal-hickel-animation-supervisor-ilm/), [fxguide](https://www.fxguide.com/fxfeatured/monster-mayhem-pacific-rim/) | Đòn nhanh, lấy đà và lắng dài |
| Pít-tông gắn hai đầu, mỗi đầu nhìn về đầu kia | [Blender manual](https://download.blender.org/documentation/htmlI/ch16s10.html) | `pistons` trong `MechStyles` |
| Cơ cấu bốn khâu mở nắp | [Four-bar linkage](https://xed.ch/blog/2021/1022.html) | Cửa ngực xoay quanh trục mép trên |

Không tìm thấy số liệu công bố chi tiết tới mili giây cho võ sĩ hạng nặng. Thời gian trong game suy từ hai video và chỉnh bằng mắt.

## 5. Bản quyền

Không dùng hình, âm thanh, nhạc hay lời thoại của phim. Video chỉ để đo nhịp. Model robot lấy từ gói người dùng cung cấp, **quyền phát hành chưa xác minh**, chỉ dùng thử trên máy.

## Bổ sung cho Alpha 0.5.0: năm nhóm video còn lại

Đo trên khung hình thật bằng bảng ảnh có mốc giờ. Mỗi video được gọi bằng bốn số cuối. Tệp `…700317` trùng từng byte với `…5764`. Không lấy hình, nhạc hay tiếng của video làm tài nguyên game.

| Video | Mốc | Điều thấy được | Đã đưa vào game |
|---|---|---|---|
| 1639 | 0–6,1 s | Nhìn từ trên xuống cáp và vai; robot treo trên biển | `DropAir`, `Deployment`: bốn trực thăng, cáp căng, móc ở vai |
| 1639 | 6,6–12 s | Đứng lên từ nước, rồi đội hình | Đáp xuống, quỳ, đứng dậy; chưa có cảnh đội hình |
| 2361 | 6,3–10,8 s | Lõi tối → đỏ mờ → cam → trắng ấm → xanh, 3 giây | `MechStartup` của Gipsy theo đúng thứ tự màu |
| 2361 | 0–3,3 s | Đèn sàn ấm, đèn trần lạnh, thợ rất nhỏ | Ánh sáng `HangarSet`, thợ đúng tỉ lệ 1,8 m |
| 2412 | 4,4–14 s | Đầu cúi rồi ngẩng, kính mắt sáng sau cùng | Mốc `visor` riêng với thân |
| 2459 | 6,5–17,7 s | Tay máy, trực thăng, pít tông buồng máy | Tay máy nhà chứa, tiếng và khói thủy lực |
| 5764 | 3,2–5,9 s | Kiếm nhiều đốt duỗi thẳng | `BladeDraw`: các đốt bung lần lượt |
| 5764 | 22,4–31 s | Máy quay thấp, sương lạnh, đèn thành phố ấm | Góc máy cảnh kết `HeavyVictory`, `Defeat` |
| 5709 | 2,6–22 s | Đạn plasma áp sát, khuỷu tay phun lửa | `PlasmaShot` tầm gần, `Rocket` |
| 5814 | 3,6–18 s | Bóng robot ngược sáng, đèn ngực đỏ quay chậm | Quạt lõi quay, quầng sáng lên ngực |
| 5814 | 28,8–48 s | Vật nhau trong nước: hai thân dính sát, bọt trắng che nửa hình | Có `Grab`, `BodySlam`, `Tackle`; chưa có cảnh ghì dưới nước riêng |
| 5814 | 51,6–54 s | Robot bị ném qua cầu, xe trong tiền cảnh cho thấy cỡ | Xe và đèn đúng cỡ trong `CityKit` |
| 5814 | 134–168 s | Bãi container, đèn natri cam đối đèn xanh | Bảng màu bến Thượng Hải |
| 5814 | 177–202 s | Nạp plasma sát thân rồi bắn liên tiếp, máu xanh bắn theo hướng nòng | Chuỗi `PlasmaReady` → `PlasmaShot` |

Độ dài cảnh trung vị: 1639 là 1,2 s, 2459 là 1,5 s, 2361 là 2,2 s. Cảnh trong game dài 2–4 s vì người chơi cần thời gian đọc hình.
