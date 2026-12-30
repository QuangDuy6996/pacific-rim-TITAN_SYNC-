# CLAUDE 090 • Kiểm toán model robot và Kaiju

Số lấy từ `assets_local/game/*/mech.json` và các tệp ảnh kèm theo ngày 30/12/2026. Trạng thái Studio lấy từ dòng `[TITAN] build … meshes … missing none` khi chơi.

| Model | Vai trong game | Khớp | Tam giác LOD0 / 1 / 2 | Lưới LOD0 | Bộ ảnh (màu, pháp tuyến, kim loại, nhám) | Vết hư riêng | Đã Play trong Studio ở 0.9.0 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Gipsy | Khung 1 | 118 | 67.960 / 27.378 / 12.337 | 14 | 2 bộ, đủ | 24 | Có |
| Striker | Khung 2 | 54 | 65.957 / 25.944 / 9.753 | 7 | 4 bộ, đủ | 24 | Xem `CLAUDE_QA090.md` |
| Atlas | Khung 3 | 52 | 61.987 / 24.983 / 8.983 | 4 | 3 bộ, đủ | 24 | Xem `CLAUDE_QA090.md` |
| Hunter | Khung 4 | 57 | 61.943 / 24.935 / 9.065 | 5 | 3 bộ, đủ | 24 | Xem `CLAUDE_QA090.md` |
| Leatherback | RAZORBACK | 47 | 63.772 / 28.343 / 10.460 | 7 | 1 bộ, đủ | thịt, vết cắt, xương | Có |
| Otachi | VENOMJAW và LEVIATHAN | 33 | 65.563 / 28.758 / 11.175 | 7 | 1 bộ, đủ | thịt, vết cắt, xương | Xem `CLAUDE_QA090.md` |
| Phi công | Buồng lái, sảnh | 41 | 16.602 / 7.000 / 2.200 | 1 | 1 bộ, đủ | không cần | Có |

- **Giới hạn Roblox:** không lưới nào quá 20.000 tam giác. Lưới lớn nhất là Atlas, 19.095.
- **Va chạm:** thân thật không chặn vật lý. Máy chủ tính bằng khối va chạm riêng (`hull`, 18 đến 22 khối mỗi model). Đây là chủ ý, để đòn đánh không phụ thuộc máy khách.
- **Nạp vào Roblox:** dựng từ dữ liệu cục bộ bằng `EditableMesh` và `EditableImage`. Chưa có Asset ID nào, vì chưa được phép tải lên.

## Lỗi và phần còn thiếu

1. Khung 5 và 6 (HALO, ANCHOR) **chưa có model chi tiết**, vẫn là robot dựng từ khối.
2. Trùm LEVIATHAN dùng lại Otachi, phóng to 1,38 lần và tối màu hơn. Chưa có model trùm riêng.
3. Phi công đôi khi mất khuôn mặt vì hết bộ nhớ `EditableMesh`, hay gặp khi bản đồ cũng dùng nhiều `EditableMesh`.
4. Hư hại từ nhẹ tới nặng là tấm giáp bị dịch, vết dán và hiệu ứng, chưa phải lưới riêng cho từng mức.

## Quyền phát hành

Gói Pacific Rim 1.2 không kèm giấy phép. Gói cũ ghi CC-BY-4.0 cho tệp, nhưng thiết kế nhân vật thuộc hãng phim. **Chỉ dùng thử cục bộ.** Trước khi phát hành phải thay thiết kế hoặc xin phép. Tệp gốc còn nguyên, không nằm trong Git.
