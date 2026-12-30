# Alpha 0.7.0 • Xuất kích qua cửa trời

Người làm: Claude, nhánh `qa/claude-master060`. Mẫu quay tham khảo: `1798594567699…mp4`. Cửa trời là yêu cầu thêm của chủ dự án.

## Trình tự bản đầy đủ
Robot đứng nguyên tại chỗ từ đầu đến khi được nhấc lên. Cửa ngang đóng suốt cảnh.

| Đoạn | Việc xảy ra |
|---|---|
| Found, Clear | Báo ghép trận, công nhân rút, sàn thao tác lùi |
| Sync, Startup | Phi công khóa ủng, đồng bộ, máy khởi động theo từng mẫu |
| Launch, −2,0 đến 1,8 giây | Mái hai cánh trượt hết, đèn dẫn và luồng sáng quét thân |
| 1,0 đến 2,6 | Sáu trực thăng hạ cáp |
| 2,7 | Móc khóa vào thân |
| 2,8 đến 3,7 | Cáp căng dần, nhận tải |
| 3,7 | Kẹp đỡ nhả. Trước đó không bao giờ nhả |
| 4,4 đến 8,4 | Nhấc thẳng đứng, vượt mái rồi mới bay ngang |
| Drop | Bay tới nơi, thả, nén gối, sóng nước hoặc bụi, chuyển máy quay sang trận |

Lịch nằm trong `src/shared/PrepPlan.luau` (`P.sky`, `P.states`). Bản đầy đủ không quá 40 giây, bản rút gọn dùng `sky.Short`, đấu lại chỉ tối màn hình. Nút bỏ qua vẫn như cũ. Máy chủ chỉ bắt đầu trận khi mọi người xem xong hoặc bỏ qua, chờ tối đa 46 giây, nên không ai bị đánh khi chưa có quyền điều khiển.

`WALK` trong `Deployment` là đoạn đi sau khi tiếp đất, giữ nguyên.

## Đã kiểm bằng mô phỏng
- `hangar060` trên bốn robot: 566.785, 402.223, 458.006, 406.349 phép kiểm, đạt hết. Kiểm: không bước đi, cửa ngang đóng, không nhấc trước khi mái mở, kẹp chỉ nhả sau khi cáp đủ tải, thân, vai và vũ khí cách mép cửa trời ít nhất 9,0 stud, gọi dừng ở bốn thời điểm đều dọn sạch.
- `hangar050` 7.927/7.927, `mech050 drop` 307/307, `hangar_v3` 11/11.

## Đã xem trong Studio Play (Roblox)
- Nhiệm vụ 03 (Hạ Long) chọn từ hangar, không dùng F3: mái mở, trực thăng, móc, nhấc thẳng, vượt mái, bay, xuống nước, quỳ, đứng dậy, vào trận. HUD hiện 60 FPS.
- Nhiệm vụ 01 (Thượng Hải): trọn cảnh. Lần xem đó robot bị tối khoảng 2 giây đầu đoạn thả. Đã thêm ánh sáng bù (`DropScene:fill`) nhưng **chưa xem lại**.

## Chưa xem trong Studio
Bản rút gọn, bỏ qua giữa lúc đang nhấc, đấu lại, nhiệm vụ 07, hai máy khách thật.
