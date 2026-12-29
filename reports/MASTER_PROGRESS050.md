# Tiến độ Alpha 0.5.0

Nhánh `qa/claude-integration050`, thư mục `TITAN_INTEGRATION050`. Chưa hợp nhất vào `master`, chưa push, chưa phát hành, chưa tải tài sản nào lên Roblox.

## Kết quả

Một vòng chơi Solo hoàn chỉnh đã chạy trong Roblox Studio Play: sảnh → chọn robot → ghép trận → buồng lái → khởi động → thả bằng trực thăng → đánh → cảnh kết → báo cáo → về nhà chứa với đúng vết hỏng → sửa đúng chỗ hỏng → trận kế tiếp.

`tools/build.py` đạt toàn bộ, thoát mã 0.

## Điểm tự chấm: 70/100, chưa đạt mục tiêu 80

Đây là đánh giá của người làm, chưa phải nghiệm thu độc lập.

| Hạng mục | Điểm | Lý do trừ |
|---|---|---|
| Model | 9/12 | Quái cạnh Gipsy phải dùng LOD thấp; trùm dùng tạm thân Otachi |
| Chuyển động | 11/15 | Đòn của ba robot sau chưa trau chuốt bằng Gipsy |
| Chiến đấu | 8/12 | Thiếu vật nhau dưới nước, trên không, dùng môi trường |
| Nhà chứa | 7/10 | Thợ còn ít vai và động tác |
| Phim trước trận | 8/10 | Một kiểu xuất kích |
| Hư hại, sửa chữa | 9/10 | Bẩn mới đổi màu sơn, chưa có vết riêng |
| Bản đồ | 7/10 | Chi tiết gần mặt đất còn thưa |
| Giao thông, phá hủy | 4/7 | Chưa có người đi bộ, nhà chưa cản robot |
| Máy quay, âm thanh | 2/4 | Âm thanh chưa được nghe đánh giá |
| Hiệu năng | 3/5 | Hạ Long 52–59 FPS, chưa đo điện thoại |
| Nhiều người chơi | 2/5 | Hai client mới thử bằng mô phỏng |

## Các vòng cải thiện ở phần yếu

1. Bản đồ: khối thô của bản Gemini → nhà đúng tỉ lệ có mặt tiền → nhà sập theo hướng đòn. Ảnh `maps_before`, `maps_after_*`, `play_09`.
2. Dáng chiến đấu: gù, tay buông → thế thủ khi gần quái → mọi robot giơ tay thủ đúng kiểu. Ảnh `play_18`, `play_21` đến `play_23`.
3. Hạ Long: sóng và máy quay chìm dưới nước → theo mực nước thật → máy ướt khi về khoang. Ảnh `play_15`.

Chi tiết từng giai đoạn: `MASTER_CHECKLIST050.md`. Việc tiếp theo: `NEXT_SESSION050.md`.
