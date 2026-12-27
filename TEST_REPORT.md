# Kết quả kiểm tra 0.1.0
Dữ liệu gốc trong reports/tests.txt. Đã chạy bằng máy Linux. Không dùng Studio, GPU laptop, mạng thật, API thật hoặc người thật.

- Biên dịch Luau tất cả tệp nguồn. Phân tích kiểu bằng luau-analyze cho Config, Battle, Reactor, Inventory, Journal, Season. Các module Roblox gọi engine chỉ kiểm tra cú pháp và chạy trong mô phỏng. Dùng kiểu any cho nhiều trạng thái động.
- Rojo đóng gói, Lune giải tuần tự và chạy 14 script/module dưới lớp mô phỏng dịch vụ. Công cụ so nội dung từng script nhúng với tệp gốc. Cảnh Edit 726 khối gồm cả mô hình tĩnh. Phần giao diện được kiểm tra bằng đối tượng giả, không đo vùng chạm hay chồng chữ.
- Bot Solo đi hết 6 khung × 2 lựa chọn, 490–685 giây. Kịch bản bot nhanh ở tests/check khoảng 419 giây. Mục tiêu 600–900 giây chưa ổn định. Bài thử 30 vòng với 1, 2, 4 máy và hai ghế/máy, 10 lượt mỗi cấu hình, kiểm tra trạng thái, tài nguyên và hòa phiếu. Số trận thắng không đại diện tỷ lệ thắng thực.
- tests/check thử vào sảnh, nhấn Enter, bắn, camera, vẽ HUD và chuyển nhánh cảm ứng, thua do đứng im, Dual, chuyển ghế khi rời và vào lại, hoàn thành trận với một người tiếp quản, kết toán và tái đấu. Dịch vụ và sự kiện giả lập, camera preview chạy với phép biến đổi Lune. Chưa thử kết nối 8 thiết bị hoặc độ trễ thật.
- tests/ledger gửi 200 lần cho 4 sự kiện, kiểm tra UID sau tháo rã, khóa màu đang trang bị, cấp vật phẩm, giới hạn thử thách và 20 tình huống dừng sau thao tác ghi nhật ký. Đây là kiểm tra lưu trữ giả, chưa kiểm tra cạnh tranh thật. Xem DATA_RECOVERY.md.
- Thông số máy đích do chủ dự án cung cấp. Đã tìm thấy Git, Node.js, VS Code, Blender khi kiểm tra máy Windows. Chưa xác nhận vị trí Studio. Không thay đổi máy.

## Test thủ công cần chạy
1. Play → xuất kích → theo dõi Output và xác nhận nhìn thấy Vanguard cùng Razorback. Thử né, đỡ, tản nhiệt, khẩn cấp khi dưới 20%.
2. Thử 2 client cùng chọn máy, Left và Right. Đo độ trễ phối hợp, rời ghế, vào lại cùng máy chủ và kiểm tra lệnh cũ. Thử chuyển sang Solo trong khi đề nghị khẩn cấp.
3. Thử 2 nhánh đợt 3, ghi lại ảnh trước và sau ngập, kiểm tra boss, thắng, thua, xem lại, xác nhận kho chỉ thay đổi một lần. Thử mở bảng lệnh trên thiết bị nhỏ.
4. Đo 10 trận ở từng mức Lite/Cinema, tốc độ khung hình p95, mạng 50/150/250 ms, mất gói, số đối tượng sau tái đấu. Mục tiêu 30 FPS trên máy yếu và 60 FPS trên PC tham chiếu.
