# Kết quả kiểm tra 0.1.1 trên Windows

- Bộ kiểm thử trong reports/tests.txt đạt sau khi build lại. Luau biên dịch 15 script, phân tích kiểu 7 module. Lune chạy trước và sau khi tạo cảnh Edit. Công cụ đối chiếu 15 nội dung nhúng với nguồn.
- tests/highlights.luau kiểm tra chọn đoạn có combo và cứu hộ trước cuối trận, giới hạn thời lượng, xem lại, xóa lịch sử khi sang trận mới và trận ngắn.
- Studio Play, một máy khách, Vanguard Solo, Cảng Đêm. Thấy hangar, radar, cảnh báo Rush và vùng sát thương. E giảm HP Razorback từ 570 xuống 527. Studio thông báo tự chuyển ánh sáng sang Voxel. Log có lỗi HTTP của dịch vụ xã hội Roblox. Chưa đo hiệu năng hoặc thử mạng nhiều máy.
- Điểm replay thử nghiệm tính trên hiệu số thống kê trong 6–8 giây. Mỗi sát thương cộng 1, đỡ 100, phá giáp 250, combo 400, hỗ trợ 500, cứu trạm 500. Cộng cả ghế đồng lái khi có thống kê ở hai đầu đoạn. Nếu không có điểm, phát phần cuối hiện có. Camera dùng lại cảnh cục bộ. Chưa dựng bản sao cảnh riêng.

## Lịch sử 0.1.0
Dữ liệu gốc trong Git 068196b, reports/tests.txt. Đã chạy bằng máy Linux. Không dùng Studio, GPU laptop, mạng thật, API thật hoặc người thật.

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

## Kiểm chứng replay 0.1.1 trong Studio
Trận Solo 94 giây, thua ở đợt 1. Xem pha nổi bật mở góc máy khác, hiển thị REPLAY 1× ở giây 02 rồi tự trở về báo cáo. Số liệu hiển thị trước và sau đều là 43 sát thương và +20 CR.

## Alpha 0.1.2
Trước sửa, tests/sim.luau báo heat extended the emergency deadline. Sau sửa, tools/build.py đạt, xem reports/tests.txt. Đã thử ngưỡng chồng nhau, đúng hạn, chờ 20 giây và vượt lại, chuyển Dual sang Solo và yêu cầu lặp. Chưa nghiệm thu bản mới trong Studio.

## Alpha 0.1.3 • Dual trong Studio • 28/12/2026

Máy Windows, Studio Server & Clients, 2 client cục bộ trên cùng máy. Xem reports/dual-studio.txt. Tạo bản riêng bằng python tools/dual_studio.py sau tools/build.py. Mở build/DualQA.rbxlx và chọn Server & Clients với 2 client. Không phát hành bản QA.

Lần đầu máy chủ lỗi cú pháp do mã xuống dòng của bộ tạo QA. Đã sửa và thêm kiểm tra biên dịch. Lần chạy tiếp theo ghép Left và Right cùng máy số 1. Bản QA đặt 100 nhiệt và 30 pin, trì hoãn quái, rồi hai client gọi beginHold và endHold qua RemoteEvent thật. Ghế phải chọn hướng chân. Server ghi Hot ở 3,067s, Critical ở 3,867s, Lock ở 9,867s và Normal ở 12,900s, nhiệt 40. Cả hai client báo TS_DUAL_PASS.

Chưa thử hai người bấm phím đồng thời, thiết bị cảm ứng thật, mạng ngoài hoặc rớt mạng thật. Kiểm thử Luau/Lune bổ sung cho mất focus, hủy giữ, lệch hướng, tiếp quản, chết và khóa làm mát. Sau lượt Studio chỉ thay đổi test và tài liệu, không thay đổi mã runtime.

## Alpha 0.1.4 • Mất đồng lái trong lúc giữ G

Lune tái hiện mất lệnh nhả G của Left khi Right rời trước nhịp Heartbeat kế tiếp. Sau sửa, tests/check.luau xác nhận chuyển quyền tức thời, giữ nguyên hạn, chặn lệnh Hold từ người vừa trở lại khi Solo còn giữ và trả ghế khi hủy giữ. Cả hai lần chạy trong tools/build.py đều đạt.

Tạo bản thử riêng bằng python tools/drop_studio.py sau khi build. Mở build/DropQA.rbxlx cục bộ trong Studio, chọn Server & Clients với 4 client. Bản QA dùng callback bàn phím G với dữ liệu giả, đặt nhiệt lên 100 và dùng Player:Kick trên một client mỗi cặp khi server đã nhận cả hai Hold. Chỉ chạy trong Studio. Không phát hành bản QA.

Lượt đầu chưa đủ bốn client sẵn sàng. Sau khi thêm bước chờ riêng trong QA, hai cặp cùng qua kiểm thử. Mốc giây lấy theo thời gian mô phỏng của máy chủ trong reports/drop-studio.txt.

| Máy | Ghế ngắt | Ghế còn lại | Critical | Lock | Normal |
|---|---|---|---|---|---|
| 1 | Left | Right → Solo | 4,667 | 10,667 | 13,700 |
| 2 | Right | Left → Solo | 4,467 | 10,467 | 13,500 |

Hạn chung ban đầu 6,067 giây. Cả hai giữ nguyên mã lần 1, nhả thành công trước hạn và trở về 40 nhiệt trên máy chủ. Không thử mất sóng Wi-Fi, timeout đường truyền, thao tác người thật hay kết nối lại trong Studio. Claude Code báo phiên hết hạn, chưa có đánh giá độc lập.
