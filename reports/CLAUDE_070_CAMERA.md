# Alpha 0.7.0 • Camera, phòng tập, xem mẫu, sau trận (phần 14, 15, 16)

Trạng thái: xong mã và mô phỏng. **Chưa xem trong Roblox Studio.**

## Camera

| Yêu cầu | Chế độ trong game | Mới ở 0.7.0 |
|---|---|---|
| Góc thứ ba | CHUẨN, TOÀN CẢNH | |
| Vai phải, vai trái | SÁT VAI PHẢI, SÁT VAI TRÁI | Có |
| Góc thấp | GÓC THẤP KHỔNG LỒ | |
| Khóa mục tiêu | CHIẾN ĐẤU BÁM ĐÍCH | |
| Buồng lái | BUỒNG LÁI 3D | |
| Xem lại | Bên hông, thấp phía trước, vai đối thủ, tự do | Ba góc sau |
| Kết liễu | `Finale`, bỏ qua được | |

- Phím V đổi góc. Góc vai tự lùi khi đối thủ áp sát hoặc quá lớn.
- `CameraClear` có từ trước: né tường, đổi vai, nhìn từ trên xuống, làm trong tường khi không còn chỗ. Đòn quật mở rộng khung hình.
- `tests/camera070.luau` thử 6 góc với ba cỡ đối thủ, cự ly 16 đến 200 stud: đối thủ luôn trong khung, không bị cắt đầu. Từ 20 stud trở ra, thân robot không che đối thủ.

## Phòng tập (nhiệm vụ 9)

Nút BÀI đổi năm bài: phản đòn, đánh trả, vật lộn, thử vũ khí, đấu tự do. Nút CẤP đổi ba mức độ nhanh của đối thủ. Bài vật lộn và thử vũ khí có đối thủ đứng yên, không chết, và báo sát thương của đòn vừa đánh. Phòng tập vẫn không trả thưởng như trước.

Trường mới trong frame: `s.course` (0 ngoài phòng tập, 1 đến 5), `s.level` (1 đến 3), `s.done`, `s.last`. Lệnh mới: `Course`, `Level`, chỉ có tác dụng ở nhiệm vụ 9.

## Xem mẫu trong hangar

Nút chụp ảnh ở sảnh mở chế độ xem 360°. Kéo để xoay, lăn hoặc hai ngón để tới gần.

- **X:** nhìn xuyên giáp, hiện khung xương và 24 bộ phận tô màu theo mức hỏng. Dùng được cả lúc đang sửa.
- **Trái, phải:** robot diễn từng động tác của riêng nó. Giàn đỡ lùi ra trước, thoát thì trở lại.

## Sau trận

- Nút PHÂN TÍCH: tám bộ phận hỏng nặng nhất, tám chỉ số của từng phi công, điểm phối hợp của hai người (0 đến 100). Điểm này chỉ để xem, không đổi phần thưởng.
- Xem lại có dừng hình (Space) và thoát (Enter).

## Cài đặt mới

Độ nhạy xoay, rung tay cầm, chỉ số máy bên trái hoặc phải. Lưu ở cuối danh sách `Record.options` (vị trí 8, 9, 10: `sense`, `rumble`, `side`). Hồ sơ cũ không có ba trường này thì dùng mặc định. Tay thuận, cỡ HUD, giảm hiệu ứng đã có từ trước.

## Sửa chữa sau trận (phần 16)

Đã đủ từ 0.6.0: giữ nguyên hư hại khi về, tay mất vẫn mất, cẩu tay mới, tháo giáp, hàn, thử, nút hoàn tất ngay. 0.7.0 sửa hai chỗ:

1. Robot gãy một chân hoặc một gối luôn được xe đỡ đưa vào và treo giữ, dù phần còn lại còn tốt. Trước đây nó tự đi vào.
2. Khi tháp đang chạy vào, thợ không còn đứng sẵn giữa không trung.

Lúc soát lại còn tìm ra một lỗi của chính phần rung tay cầm: rời trận đúng lúc đang rung thì máy rung không dừng. Đã sửa, `client070` có phép thử.

## Đối chiếu phần 15

| Tính năng | Tình trạng |
|---|---|
| Tập vật lộn, tập phản đòn, thử vũ khí, đối thủ chỉnh được | Mới, phòng tập |
| Thử động tác, xem 360°, xem xuyên giáp | Mới, trong hangar |
| Phân tích hư hại, báo cáo từng phi công, điểm phối hợp | Mới, trang PHÂN TÍCH |
| Xem lại nhiều góc | Mới, bốn góc |
| Đoạn hay tự động | Có từ trước, `Highlights`, dùng cho nút xem lại |
| Cảnh kết liễu bỏ qua được | Có từ trước, `Finale` |
| Chụp ảnh tại chỗ | Có từ trước, ẩn HUD. Lưu ảnh bằng công cụ của Roblox hoặc máy |
| Độ nhạy camera, rung tay cầm | Mới |
| Tay thuận, giảm hiệu ứng, tay cầm | Có từ trước |
| Vị trí HUD | Chỉ đổi được bảng chỉ số máy sang trái hoặc phải |

## Chưa có

- Nút xem xuyên giáp trên màn hình cảm ứng lúc đang sửa (chỉ có phím X).
- Tên động tác trong chế độ xem còn là tiếng Anh.
- Rung tay cầm chưa thử với tay cầm thật.
