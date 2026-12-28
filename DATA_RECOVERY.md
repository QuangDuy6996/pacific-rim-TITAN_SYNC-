# Dữ liệu thử nghiệm
Mặc định Profiles.persist, Operations.cloud, Trade.enabled và Journal.enabled đều tắt. Khi tắt, hồ sơ nằm trong RAM máy chủ: giữ được khi người chơi ra vào cùng máy chủ, mất khi máy chủ dừng. Không dùng để giữ vật phẩm có giá trị. Không kết nối API Studio với universe đang phục vụ người chơi.

## Hồ sơ (Record.luau)
- schemaVersion 2. Hồ sơ bản 1 được sao nguyên vào `backup:1:<id>` một lần rồi mới chuyển. Vật phẩm hỏng hoặc trùng UUID chuyển vào mục `aside`, không xóa.
- Đọc thất bại, dữ liệu lạ hoặc bản mới hơn máy chủ: không ghi gì, người chơi vào chế độ tập, thử mở lại mỗi 20 giây ở sảnh.
- Khóa phiên 150 giây, gia hạn mỗi 60 giây hoặc mỗi lần ghi. Mỗi lần mở có mã mới, nên máy chủ cũ đã mất khóa không ghi được dù đồng hồ sai.
- Giữ 200 biên nhận gần nhất. Yêu cầu cũ hơn biên nhận đã bỏ bị từ chối: có thể mất một lần nhận, không thể nhận hai lần.
- Tùy chọn, khung máy, kit, vai trò và ghế nằm trong `prefs`, trường sai trở về mặc định.

## Trao đổi (Trade.luau, Journal.luau, Deals.luau)
- Bình thường, bản trong hồ sơ chủ là bản thật. Khi trao đổi, `item:<uid>` là bản thật và bản trong hồ sơ bị khóa bằng mã giao dịch. Lần ghi khóa món cũng lưu mã vào `trades`, nên hồ sơ luôn biết giao dịch nào còn dở.
- Thứ tự: ghi PREPARING, khóa hai món theo UUID, quyết định COMMIT hoặc ABORT một lần, cập nhật hai hồ sơ, mở khóa.
- Khôi phục chạy khi mở hồ sơ và mỗi lần gia hạn, kể cả khi công tắc tắt. Giao dịch chưa quyết định thành ABORT, đã COMMIT thì làm nốt.
- Món có `lock = "quarantine"`: UUID đã thuộc người khác. So `item:<uid>`, mục `history` và nhật ký `trade:<id>` rồi xử lý tay. Không tự mở khóa khi chưa rõ trạng thái.

## Bắt buộc trước khi bật
1. Chạy trong universe thử riêng với DataStore thật: hai máy chủ, tắt máy giữa chừng, mất phản hồi, hạn mức yêu cầu. Kết quả hiện có chỉ là mô phỏng trên kho RAM.
2. Kiểm tra DataStoreGetOptions.UseCache, GetNetworkPing và BindToClose hoạt động đúng như mã giả định.
3. Đọc lại chính sách trao đổi của Roblox và ghi ngày kiểm tra. Chỉ đổi món miễn phí nguồn Earned.
4. Có giao diện hiện đủ hai món, cảnh báo và nút xác nhận hai lượt.
