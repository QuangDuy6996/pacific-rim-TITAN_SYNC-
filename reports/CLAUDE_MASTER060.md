# TITAN SYNC 0.6.0 • Báo cáo tổng của Claude

Nhánh `qa/claude-master060`, thư mục `TITAN_MASTER060`, nền `51e3d01`. Chưa gộp `master`, chưa đẩy lên mạng, chưa phát hành, chưa tải tài sản lên đâu.

**Kết luận:** một người chơi đi trọn vòng khoang, xuất kích, trận, thắng, về, sửa, đấu lại trong Studio Play với cả hệ chiến đấu mới. Chưa có hai người chơi thật trên hai máy khách, và quyền dùng các mẫu Pacific Rim chưa được xác minh nên chưa thể phát hành.

## Tình trạng theo mục của bản chỉ đạo
| Mục | Tình trạng | Ghi chú |
|---|---|---|
| M00 Sao lưu, kiểm kê | Xong | `BACKUP_20261229_2200_PRE060` |
| M01 Phim tham khảo | Xong | Chỉ dùng để quan sát, không đưa vào sản phẩm |
| M02 Mẫu và biến thể | **Một phần** | Có mặt cắt tay, đuôi, chi; mức chi tiết thấp của Otachi và Gipsy còn lỗi nhìn thấy; chưa có mẫu riêng cho từng mức hư |
| M03 Hangar V5 | Xong | |
| M04 Công nhân | Xong | 16 người ở Lite, 63 ở Cinema |
| M05 Nhả khóa cơ khí | Xong | |
| M06 Phi công mới | Xong | |
| M07 Buồng lái | Xong | Dual mới xem bằng kịch bản thử |
| M08 Khởi động từng robot | Giữ từ 0.5.0 | |
| M09 Di chuyển nặng | Xong | Bàn chân khóa trên đất |
| M10–M12 Phản ứng, 60 động tác, thăng bằng | Xong | |
| M13 Hư hại robot | **Một phần** | Tay đứt được, gối gãy được. Chân không đứt rời, là lựa chọn để người chơi không mất điều khiển |
| M14 Hư hại Kaiju | **Một phần** | Đuôi và chi trước đứt được. Cánh, sừng, vuốt chưa tách riêng |
| M15 AI thích nghi | Xong | Không đọc phím người chơi |
| M16 Ghì hai chiều | Xong | |
| M17 Vũ khí, 10 kết liễu | Xong | `DualPilot` mới thử bằng mô phỏng |
| M18 Nước quanh thân | Xong | |
| M19 Hợp đồng thế giới | Xong phía Claude | Chưa nối thế giới 0.6.0 của Gemini vào bản chơi |
| M20 Về và sửa | Xong | Đã xem cả bốn robot trong Studio |
| M21 Kiểm thử, phim | Xong trừ Dual thật và điện thoại | 1.296 tổ hợp, 17 phim |

## Bằng chứng
| Việc | Kết quả | Loại |
|---|---|---|
| `tools/build.py` đủ bộ | Thoát mã 0 trên đúng mã này, khoảng 7 phút | Mô phỏng |
| `arena060`: 1.296 trận, 22.862 đòn đánh ra, 4.429 đòn nhận, 395 lần ngã, 1.254 lần ghì, 436 tay mất | Đạt. Lâu nhất không đứng được: 5,5 giây | Mô phỏng |
| Cân bằng 8 nhiệm vụ, Solo và Dual | 6/6 | Mô phỏng bot |
| Nhiệm vụ 01, 03, 07 chọn từ hangar, không dùng F3 | Đúng bản đồ: Thượng Hải, Hạ Long, Hạ Long | Studio Play |
| Đấu lại từ bảng báo cáo | Cảnh ngắn, vào trận mới với vỏ đầy | Studio Play |
| Bốn robot, hai mẫu Kaiju, ghì, đảo thế, kết liễu, mất tay, mất đuôi | Đã xem | Studio Play, gọi bằng lệnh QA |
| Sửa: tay mới bằng cẩu, lò, tấm ngực, làm mát, thử máy | Đã xem với Gipsy (tay trái), Striker, Atlas, Hunter (tay phải) | Studio Play |
| FPS mức Cinema, một máy khách, i5-12450H, đồ họa tích hợp | Khoang 60; Cảng Đêm 60; Hạ Long 60, thấp nhất 57 khi ngã xuống biển. Cảnh sửa gần 35–60 khi máy đang bận dựng, chưa đo lúc rảnh | Đo trong Studio |

FPS trên là đo ngắn 4 giây mỗi cảnh, không có chương trình nặng khác chạy. Khi máy đang bận dựng bản khác, cảnh ngã xuống biển từng xuống 48.

## Lỗi tìm ra khi xem Play, đã sửa
1. Lưng dựa nhà kho thì máy ảnh đứng trong tường, màn hình đen khoảng 15 giây. Nay có `CameraClear`. Robot vẫn đi vào được trong nhà kho ở mép sân vì máy chủ không có va chạm nhà; lúc đó nhà mờ đi.
2. Mõm Otachi xuyên qua robot khi áp sát. Nay hình Otachi đứng lùi cho hàm chạm giáp; khoảng cách ở máy chủ không đổi.
3. Sóng Hạ Long cắt vòng báo nguy hiểm.
4. Robot và Kaiju đi xuyên trụ neo.
5. Khi đổi Kaiju, thân khối lộ ra trước mẫu thật.

## Phim
`build/films060/01` tới `17`, quay trong Studio Play. Cách dàn cảnh từng phim ở `CLAUDE_CINEMATIC060.md`.

## Còn thiếu
Dual hai máy khách thật; trận dài không dùng lệnh QA; điện thoại; cảnh thả máy 12–15 giây theo `NEXT_STEPS`; mẫu hư riêng trong Blender. Thứ tự làm tiếp ở `NEXT_SESSION060.md`.
